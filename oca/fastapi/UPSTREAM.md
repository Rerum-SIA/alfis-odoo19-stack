# fastapi: upstream and local changes

- Upstream repository: https://github.com/OCA/rest-framework
- Branch: 19.0
- Base commit: `12320e3b056ab01ce2edcda3e14a32c8d7596dbf` (2025-09-26)
- Reviewed up to: `7e32b1c1b5e22ed2fe663208b0c79b02697bfc0f` (2026-11-09): the upstream commits up to here were looked at in the 2026-12-10 audit (decision in the folder docs); the update panel lists only newer ones.
- Pinned: 2026-12-10, together with Odoo 19.0.20261210
- Used by: alfis_eshop B2B API (the web framework of the API; needs endpoint_route_handler)
- Not taken on purpose: new features (docs only if a field is set, openapi docs), licence header; the memory fix and the starlette/fastapi compatibility fixes are already taken

## What differs from upstream

Own Odoo 19 port made before the upstream 19.0 port (merged 2026-04-01). Backports of upstream 18942e8 (app pool keyed by endpoint root path, fixes unauthenticated memory DoS, issue #656), d4c55c2 (real imports instead of TYPE_CHECKING, needed for fastapi>=0.123.7) and 9321d73 (integer status 422, starlette>=0.48). Works with fastapi 0.165.2 / starlette 1.10.0 (python/pylibs.lock).

Files that differ from the base commit (line endings ignored):

- modified: __manifest__.py
- modified: demo/fastapi_endpoint_demo.xml
- modified: dependencies.py
- modified: error_handlers.py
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
