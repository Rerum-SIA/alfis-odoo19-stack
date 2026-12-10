# alfis-odoo19-stack

Pinned third-party install files for the Alfis Odoo 19 stack, kept so that test and production installs are repeatable and do not depend on files that disappear upstream.

This repository contains only third-party software with its own licences (Odoo Community, LGPL-3; later OCA modules, AGPL-3 / LGPL-3; wkhtmltox, LGPL-3). Nothing here is secret and nothing here is Alfis business code.

## Why

The Odoo nightly server keeps each daily `.deb` for only about 110 days and then only the last build of each month. A build we tested can therefore disappear. We store the exact build we tested and install that same file everywhere.

## Contents

Large files are attached to GitHub Releases (a release per pinned item). The git tree holds small files.

| Item | Where | Notes |
|---|---|---|
| Odoo 19 nightly build | Release `odoo-19.0.20261210` | `.deb`, source `.tar.xz`, `.dsc`, `.changes` |
| Checksums | `SHA256SUMS` in this tree and in each release | SHA-256 |
| OCA modules at fixed commits | planned | with a list of local changes per module |
| wkhtmltox | planned | hand-installed package, no upstream repository |

## Pinned Odoo build

- Version: `19.0.20261210`
- Odoo source commit (from `odoo/release.py` in the package, `repos_heads`): `5368e945e1837eb1db02429ac84515193f6f4fd4`, branch `19.0`
- SHA-256 of `odoo_19.0.20261210_all.deb`: `4d0ce70d8757e6b59cde54514e67f3591e232515f1458e71bffca911be569ce6`
- Source archive `odoo_19.0.20261210.tar.xz` is included to satisfy the licence (LGPL-3).

## Verify a download

```sh
sha256sum -c SHA256SUMS --ignore-missing
```

Never install a file whose checksum does not match.

## Install (summary)

```sh
curl -LO <release asset URL of odoo_19.0.20261210_all.deb>
sha256sum -c SHA256SUMS --ignore-missing
sudo apt install ./odoo_19.0.20261210_all.deb
sudo apt-mark hold odoo
```

`apt-mark hold` stops system updates from changing the Odoo core without testing. The package depends on Ubuntu packages that apt installs from the Ubuntu archive.

## Update rule

Nothing is updated automatically. A new Odoo build is taken only after it has passed the module tests and the full test on a test environment; then it is added here as a new release and the old one stays.

## Licences

Every file keeps its own upstream licence. This repository does not relicense anything and does not carry any warranty.
