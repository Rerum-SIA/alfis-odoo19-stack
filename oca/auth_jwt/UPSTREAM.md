# auth_jwt: upstream and local changes

- Upstream repository: https://github.com/OCA/server-auth
- Branch: 18.0
- Base commit: `a12f4c81a5db3400c64e347880c8e38a7a0d7c0a` (2026-02-20)
- Pinned: 2026-12-10, together with Odoo 19.0.20261210
- Used by: alfis_eshop B2B API (JWT validation, via fastapi_auth_jwt)
- Not taken on purpose: nothing: identical to upstream except our Odoo 19 port

## What differs from upstream

Own Odoo 19 port of the 18.0 module (upstream 19.0 not merged; open PR #844).

Files that differ from the base commit (line endings ignored):

- modified: __manifest__.py
- modified: models/auth_jwt_validator.py
- modified: models/ir_http.py
