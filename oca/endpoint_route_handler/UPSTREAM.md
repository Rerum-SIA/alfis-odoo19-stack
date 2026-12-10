# endpoint_route_handler: upstream and local changes

- Upstream repository: https://github.com/OCA/web-api
- Branch: 19.0
- Base commit: `481eaf7c2cbac40804a5e53ec82306d12e6b6208` (2025-10-06)
- Reviewed up to: `c1d7720f261e7db71ad79fd3ad5e16def41a9d1a` (2026-12-10): the upstream commits up to here were looked at in the 2026-12-10 audit (decision in the folder docs); the update panel lists only newer ones.
- Pinned: 2026-12-10, together with Odoo 19.0.20261210

## What differs from upstream

Own Odoo 19 port. Backport of upstream ef55d5d (routing map built without a bound request) with its test helper.

Files that differ from the base commit (line endings ignored):

- added: i18n/sv.po
- modified: __manifest__.py
- modified: models/endpoint_route_handler.py
- modified: models/ir_http.py
- modified: readme/CONTRIBUTORS.md
- modified: tests/common.py
- modified: tests/test_endpoint.py
