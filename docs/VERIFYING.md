<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Verifying Commits and Release Tags

Signed commits and tags in PumkinRaidApp verify against the SSH public keys in [KEYS.asc](../KEYS.asc) (Git allowed-signers format).

```sh
git config gpg.format ssh
git config gpg.ssh.allowedSignersFile KEYS.asc
git verify-tag <tag>
```

## Release files

`SHA256SUMS` lists every file of a release, and GitHub holds a build provenance
attestation for each:

```sh
sha256sum --check SHA256SUMS
gh attestation verify <file> --repo sebastienrousseau/PumkinRaidApp
```

`make reproducible` in a checkout of the tag builds the same source archive
again.
