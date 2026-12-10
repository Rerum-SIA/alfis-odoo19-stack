# endpoint_route_handler: upstream and local changes

- Upstream repository: https://github.com/OCA/web-api
- Branch: 19.0
- Base commit: `481eaf7c2cbac40804a5e53ec82306d12e6b6208` (2025-10-06)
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
