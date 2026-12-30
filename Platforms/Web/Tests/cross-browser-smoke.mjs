import { chromium, firefox, webkit } from "playwright";

const baseURL = process.env.PUMKIN_WEB_URL ?? "http://127.0.0.1:8765/index.html";
const engines = [
  ["Chromium", chromium],
  ["Firefox", firefox],
  ["WebKit", webkit],
];

// The ghost moves only when the browser draws a frame, and a busy CI machine
// can take longer than any fixed pause to draw one. Hold the input until the
// ghost has moved, and fail only if it never does.
const ghostMovesRightOf = (page, x) =>
  page
    .waitForFunction((from) => Number(document.documentElement.dataset.ghostX) > from, x, { timeout: 10_000 })
    .then(() => true, () => false);

for (const [name, browserType] of engines) {
  const browser = await browserType.launch({ headless: true });
  try {
    const page = await browser.newPage({ viewport: { width: 1_280, height: 800 } });
    const errors = [];
    page.on("pageerror", (error) => {
      console.error(`[${name} pageerror]`, error?.stack ?? error?.message ?? error);
      errors.push(error?.message ?? String(error));
    });
    page.on("console", (message) => {
      console.log(`[${name} console ${message.type()}]`, message.text());
      if (message.type() === "error") errors.push(message.text());
    });
    page.on("requestfailed", (request) => {
      const failText = request.failure()?.errorText ?? "unknown";
      console.error(`[${name} requestfailed]`, request.url(), failText);
      errors.push(`Request failed: ${request.url()} (${failText})`);
    });

    const deadline = Date.now() + 30_000;
    while (true) {
      try {
        await page.goto(baseURL, { waitUntil: "domcontentloaded" });
        break;
      } catch (error) {
        if (Date.now() >= deadline) throw error;
        await page.waitForTimeout(250);
      }
    }
    try {
      await page.waitForFunction(
        () => document.documentElement.dataset.swiftReady === "true" || !!document.documentElement.dataset.swiftError,
        undefined,
        { timeout: 30_000 }
      );
      const swiftError = await page.evaluate(() => document.documentElement.dataset.swiftError);
      if (swiftError) {
        throw new Error(`${name}: Swift initialization failed: ${swiftError}`);
      }
    } catch (err) {
      const phase = await page.evaluate(() => document.documentElement.dataset.swiftPhase).catch(() => "unknown");
      const ready = await page.evaluate(() => document.documentElement.dataset.swiftReady).catch(() => "unknown");
      const swiftError = await page.evaluate(() => document.documentElement.dataset.swiftError).catch(() => "unknown");
      console.error(`[${name} TIMEOUT/ERROR] phase=${phase}, swiftReady=${ready}, swiftError=${swiftError}`);
      console.error(`[${name} TIMEOUT/ERROR] collected errors:`, errors);
      throw err;
    }
    const canvasReady = await page.locator("#game").evaluate(
      (canvas) => canvas.width > 0 && canvas.height > 0
    );
    if (!canvasReady) throw new Error(`${name}: Swift did not size the game canvas`);
    const modeCount = await page.locator(".modes button").count();
    if (modeCount !== 5) throw new Error(`${name}: expected five game modes, found ${modeCount}`);
    // A failed image is `complete` as well; only a decoded one has a width.
    await page.waitForFunction(
      () => [...document.querySelectorAll("img.preload")].every((image) => image.complete && image.naturalWidth > 0),
      undefined,
      { timeout: 15_000 }
    );

    await page.locator("#play").click();
    await page.waitForFunction(() => document.querySelector("#menu").classList.contains("hidden"));
    await page.waitForTimeout(360);
    await page.locator("#game").focus();
    await page.waitForFunction(() => document.documentElement.dataset.ghostX !== undefined);
    const startingX = Number(await page.locator("html").getAttribute("data-ghost-x"));
    await page.keyboard.down("ArrowRight");
    const keyboardMoved = await ghostMovesRightOf(page, startingX);
    await page.keyboard.up("ArrowRight");
    await page.waitForTimeout(160);
    if (!keyboardMoved) throw new Error(`${name}: ArrowRight did not move the ghost`);
    await page.keyboard.press("Space");
    await page.keyboard.press("Enter");

    const box = await page.locator("#game").boundingBox();
    if (!box) throw new Error(`${name}: canvas has no interactive bounds`);
    const ghostX = Number(await page.locator("html").getAttribute("data-ghost-x"));
    const ghostY = Number(await page.locator("html").getAttribute("data-ghost-y"));
    await page.mouse.move(box.x + box.width * ghostX, box.y + box.height * ghostY);
    await page.mouse.down();
    await page.mouse.move(box.x + box.width * Math.min(0.9, ghostX + 0.15), box.y + box.height * ghostY, { steps: 4 });
    // Keep the drag active across several 60 Hz simulation ticks. Real pointer
    // input naturally spans frames; an immediate synthetic release can occur in
    // the same WebKit frame and intentionally clears the direct target.
    const pointerMoved = await ghostMovesRightOf(page, ghostX);
    await page.mouse.up();
    if (!pointerMoved) throw new Error(`${name}: pointer drag did not move the ghost`);

    if (errors.length) throw new Error(`${name}: ${errors.join(" | ")}`);
    console.log(`${name} passed: Wasm load, five modes, assets, keyboard movement, and pointer drag.`);

    // The images come from another host. Without them the game must still run.
    const offline = await browser.newPage({ viewport: { width: 1_280, height: 800 } });
    const crashes = [];
    offline.on("pageerror", (error) => crashes.push(error?.message ?? String(error)));
    await offline.route("https://cloudcdn.pro/**", (route) => route.abort());
    await offline.goto(baseURL, { waitUntil: "domcontentloaded" });
    await offline.waitForFunction(() => document.documentElement.dataset.swiftReady === "true", undefined, { timeout: 30_000 });
    await offline.locator("#play").click();
    await offline.waitForFunction(() => document.documentElement.dataset.ghostX !== undefined);
    await offline.locator("#game").focus();
    const offlineX = Number(await offline.locator("html").getAttribute("data-ghost-x"));
    await offline.keyboard.down("ArrowRight");
    const movesOffline = await ghostMovesRightOf(offline, offlineX);
    await offline.keyboard.up("ArrowRight");
    if (!movesOffline || crashes.length) {
      throw new Error(`${name}: the game stops without its images: ${crashes.join(" | ")}`);
    }
    console.log(`${name} passed: runs without the image host.`);
  } finally {
    await browser.close();
  }
}
