# queue_job: upstream and local changes

- Upstream repository: https://github.com/OCA/queue
- Branch: 19.0
- Base commit: `d2a8e902eef111cee495e96bd8bc903155ba29ae` (2026-01-08)
- Reviewed up to: `6d4d61c1824ce718c64d8f5cb4ebcb06888904e4` (2026-12-08): the upstream commits up to here were looked at in the 2026-12-10 audit (decision in the folder docs); the update panel lists only newer ones.
- Pinned: 2026-12-10, together with Odoo 19.0.20261210
- Used by: all background work: Hansa sync, e-mails, incidents, imports
- Not taken on purpose: features and the 2.x line (jump to 2.7.0 is a separate later project); the five fixes listed above are taken

## What differs from upstream

Upstream 19.0.1.0.1 plus backports of upstream 69b868fa (notify managers holding the group through implication), 415420f5 (runjob: update_env instead of env(user=)), 02d70b6b (no jobrunner in odoo shell) and f845b0b5 (cancel all dependent jobs; adapted by hand without the dependency_ids fields). Added test tests/test_cancel_dependents.py.

Files that differ from the base commit (line endings ignored):

- added: tests/test_cancel_dependents.py
- added: tests/test_subscribe_users_domain.py
- modified: controllers/main.py
- modified: job.py
- modified: jobrunner/__init__.py
- modified: models/queue_job.py
- modified: tests/__init__.py
