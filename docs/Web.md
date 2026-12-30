# HTML5 / WebAssembly

The web host runs game rules and its frame loop in Swift. JavaScriptKit is used only
as the browser bridge.

Requirements: Swift 6.2 or newer and the matching WebAssembly Swift SDK.

```sh
cd Platforms/Web
./Scripts/build.sh
```

The script builds an optimized Wasm bundle, resolves the pinned browser shim, and
uses Vite to produce the `dist` directory. Serve `dist` over HTTP;
browsers do not load WebAssembly correctly from `file://` URLs.

On macOS, the cross-compilation host must be the open-source Swift.org toolchain,
not Xcode's bundled compiler. Swiftly and the Wasm SDK must have matching versions.

## Player guide and images

`Web/public/` is copied as it is: the sound effects the game loads by name, and
the player guide, published next to the game at
<https://sebastienrousseau.com/PumkinRaidApp/guide.html>.

The five pictures load from cloudcdn.pro; their sources are in `Artwork/`. When
one cannot load, the game draws a plain shape. The game never reads pixels back
from the canvas, so pictures from another host need no `crossorigin` attribute.
