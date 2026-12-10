# Odoo 19 builds

Pinned Odoo 19 nightly builds. The files are attached to GitHub Releases (one release per build, tag `odoo-<version>`), not stored in the git tree.

| Version | Release tag | Odoo source commit (`repos_heads`) | SHA-256 of the `.deb` | Status |
|---|---|---|---|---|
| 19.0.20261210 | `odoo-19.0.20261210` | `5368e945e1837eb1db02429ac84515193f6f4fd4` | `4d0ce70d8757e6b59cde54514e67f3591e232515f1458e71bffca911be569ce6` | stored; not yet tested as the install base |

Each release holds: `odoo_<version>_all.deb`, `odoo_<version>.tar.xz` (source), `.dsc`, `.changes`, `SHA256SUMS`.

Status values: `stored` (archived only), `tested` (passed module tests and the full test on a test environment), `in use` (installed on production). Old releases are never deleted or replaced.
