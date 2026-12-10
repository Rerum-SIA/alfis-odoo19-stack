# OCA modules

Copies of the OCA modules the stack uses, pinned on 2026-12-10, one folder per module (`oca/<module>/`). All modules are for Odoo 19.

Each module folder contains the module files with the upstream `LICENSE` and `README.rst`, and `UPSTREAM.md`: upstream repository, branch, the commit the copy is based on, and what differs from that commit. Where a change is a backport of an upstream commit, the commit id is named.

Rule: a copy here is changed only after the change was tested in the test environment. Updating to a newer upstream version is a separate task with its own test run; nothing here updates by itself. Line endings are ignored when comparing with upstream.

| Module | Upstream repository | Base commit | Differs from base commit |
|---|---|---|---|
| auth_jwt | OCA/server-auth | `a12f4c81` | code changes (see UPSTREAM.md) |
| document_knowledge | OCA/knowledge | `e5f7c5d4` | translation files only |
| document_page | OCA/knowledge | `a3441dc9` | none |
| document_page_access_group | OCA/knowledge | `5feec07e` | none |
| document_page_tag | OCA/knowledge | `fd4807ca` | none |
| endpoint_route_handler | OCA/web-api | `481eaf7c` | code changes (see UPSTREAM.md) |
| fastapi | OCA/rest-framework | `12320e3b` | code changes (see UPSTREAM.md) |
| fastapi_auth_jwt | OCA/rest-framework | `a8795e19` | code changes (see UPSTREAM.md) |
| fs_storage | OCA/storage | `e1a4d65a` | none |
| helpdesk_mgmt | OCA/helpdesk | `a8c722a0` | translation files only |
| helpdesk_product | OCA/helpdesk | `b8ab09b4` | translation files only |
| helpdesk_type | OCA/helpdesk | `bb94d982` | translation files only |
| product_multi_barcode | OCA/stock-logistics-barcode | `e57881ba` | none |
| product_warranty | OCA/rma | `9def57a4` | translation files only |
| queue_job | OCA/queue | `d2a8e902` | code changes (see UPSTREAM.md) |
| server_environment | OCA/server-env | `2d1e2dbf` | translation files only |
| website_sale_cart_expire | OCA/e-commerce | `dc8a5c62` | none |
| website_sale_product_attribute_value_filter_existing | OCA/e-commerce | `af8bc933` | none |

Notes:
- `translation files only` means the copy was pinned from an older upstream state than the base commit shown, and only `.po` translation files differ.
- `queue_job` is on upstream 19.0.1.0.1 plus backports; moving to 19.0.2.x is a separate later project.
- `fastapi`, `endpoint_route_handler`, `auth_jwt` and `fastapi_auth_jwt` are our own Odoo 19 ports made before (or without) an upstream 19.0 port; see each `UPSTREAM.md`.
