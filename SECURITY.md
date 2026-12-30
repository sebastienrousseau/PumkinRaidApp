<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Security Policy

## Supported versions

Only the newest `0.0.x` release gets fixes.

## Reporting a vulnerability

Report it privately through
[GitHub Security Advisories](https://github.com/sebastienrousseau/PumkinRaidApp/security/advisories/new).
Include the version, the platform, the impact and the steps to reproduce it. Do
not open a public issue.

This project is maintained by one person, as time allows, so no response time
is promised. A confirmed vulnerability is fixed in a new release, whose notes
say so.

## What the game reads

Settings and scores are stored on the device; there is no account and no
analytics SDK. The untrusted inputs are a challenge code somebody pastes and the
saved data, and both are fuzzed. The browser game also loads pictures from
cloudcdn.pro.
