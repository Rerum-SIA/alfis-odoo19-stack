# wkhtmltox

`wkhtmltox` (HTML to PDF, used by Odoo for all PDF reports) is a hand-installed package: there is no apt repository for Ubuntu 24.04. We use the **jammy build** of release 0.12.6.1-3 (patched Qt) on Ubuntu 24.04. The exact `.deb` is stored here as a GitHub Release with its SHA-256.

| Version | Release tag | SHA-256 | Status |
|---|---|---|---|
| 1:0.12.6.1-3.jammy | `wkhtmltox-0.12.6.1-3.jammy` | `4f723b2691ad8638a9df960e0421d346d7315083e3583a334f33362280ddba15` | stored, in use |

The file is identical to the upstream release asset of https://github.com/wkhtmltopdf/packaging/releases/tag/0.12.6.1-3 (same SHA-256, checked 2026-12-10). Licence: LGPL-3.

## Install

```sh
# download wkhtmltox_0.12.6.1-3.jammy_amd64.deb and SHA256SUMS from the Release, then:
sha256sum -c SHA256SUMS
sudo apt-get install ./wkhtmltox_0.12.6.1-3.jammy_amd64.deb
sudo apt-mark hold wkhtmltox
```

Never install a file whose checksum does not match. A different version is a separate task through the test environment (see `../docs/UPDATE-RULE.md`).
