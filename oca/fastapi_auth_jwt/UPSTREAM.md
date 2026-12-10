# fastapi_auth_jwt: upstream and local changes

- Upstream repository: https://github.com/OCA/rest-framework
- Branch: 18.0
- Base commit: `a8795e1903c088a614a508cb46e6310724b37ea7` (2026-01-05)
- Pinned: 2026-12-10, together with Odoo 19.0.20261210
- Used by: alfis_eshop B2B API (sign-in of API users)
- Not taken on purpose: nothing: identical to upstream except our Odoo 19 port

## What differs from upstream

Own Odoo 19 port of the 18.0 module (upstream 19.0 not merged; open PR #694). ResPartner is imported directly instead of under TYPE_CHECKING (needed for fastapi>=0.123.7).

Files that differ from the base commit (line endings ignored):

- modified: __manifest__.py
- modified: dependencies.py
