# Python libraries

The Python libraries that are **not** taken from Ubuntu, pinned with hashes. Everything else comes from Ubuntu apt (see `apt-provided.txt`). Rule: Ubuntu first; a library goes here only when Ubuntu's version is too old, missing, or not fixed in time.

| File | Purpose |
|---|---|
| `pylibs.lock` | 16 packages, exact versions and sha256 hashes (Python 3.12, Linux x86_64 wheels) |
| `apt-provided.txt` | the Ubuntu packages the layer relies on, with versions seen on the test server |
| wheelhouse (Release `python-20261210`) | the exact wheels listed in `pylibs.lock` |

The hashes in `pylibs.lock` were compared with the digests PyPI publishes for the same files (2026-12-10).

## Install

```sh
# download the wheels of Release python-20261210 into ./wheelhouse, then (Odoo stopped, as the odoo user):
python3 -m pip install --no-index --find-links ./wheelhouse --no-deps --require-hashes \
    --target ~odoo/.local/lib/python3.12/site-packages -r pylibs.lock
```

`--no-deps` is required: pip would otherwise pull a second `cryptography`, `idna` and others over the Ubuntu ones. Never install `cryptography` with pip.

Also install from Ubuntu: `python3-pycountry` and `python3-rstr` (needed by `schwifty`).

## Update

Only as a separate task, through the test environment first (see `../docs/UPDATE-RULE.md`). A version younger than 7 days waits, unless it is a security fix.
