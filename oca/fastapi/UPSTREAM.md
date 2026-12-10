# fastapi: upstream and local changes

- Upstream repository: https://github.com/OCA/rest-framework
- Branch: 19.0
- Base commit: `12320e3b056ab01ce2edcda3e14a32c8d7596dbf` (2025-09-26)
- Pinned: 2026-12-10, together with Odoo 19.0.20261210

## What differs from upstream

Own Odoo 19 port made before the upstream 19.0 port (merged 2026-04-01). Backport of upstream 18942e8 (app pool keyed by endpoint root path, fixes unauthenticated memory DoS, issue #656).

Files that differ from the base commit (line endings ignored):

- modified: __manifest__.py
- modified: demo/fastapi_endpoint_demo.xml
- modified: dependencies.py
- modified: fastapi_dispatcher.py
- modified: models/__init__.py
- modified: models/fastapi_endpoint.py
- modified: models/fastapi_endpoint_demo.py
- modified: routers/demo_router.py
- modified: security/res_groups.xml
- modified: tests/common.py
- modified: tests/test_fastapi.py
- modified: views/fastapi_endpoint.xml
- modified: views/fastapi_menu.xml
- removed vs upstream: readme/newsfragments/.gitignore
