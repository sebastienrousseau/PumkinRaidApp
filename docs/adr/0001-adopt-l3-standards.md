<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# ADR 0001: Adopt L3 Repository Standards

- **Status**: Accepted
- **Date**: 2026-12-13

## Context

PumkinRaidApp is part of the `sebastienrousseau` Swift portfolio and targets L3 (Gold / Core Infrastructure) compliance as defined in `AGENTS.md` section 5.

## Decision

Standardize governance, verification, documentation, and supply-chain metadata:

- Declare `tier: L3` and `criticality: core` in `.compliance.yml`.
- Maintain canonical `AGENTS.md`, `.editorconfig`, `.markdownlint-cli2.yaml`, `REUSE.toml`, `KEYS.asc`, and `.github/pull_request_template.md`.
- Maintain `CITATION.cff`, `GOVERNANCE.md`, `SUPPORT.md`, `docs/ARCHITECTURE.md`, `docs/VERIFYING.md`, and `.devcontainer/devcontainer.json`.
- Provide `Makefile` and `GNUmakefile` entry points.

## Consequences

Repository metadata aligns with the L3 standard. Runtime gates that require Swift toolchains, CI runners, signing keys, or external services remain tracked in CI and release workflows.
