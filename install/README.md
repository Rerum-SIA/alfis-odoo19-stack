# install

Scripts that install the whole Alfis Odoo 19 stack on a clean Ubuntu 24.04, the same way for test and production.

| File | What it does |
|---|---|
| `install-alfis.sh` | One run installs Odoo, wkhtmltox, the OCA modules, the Alfis modules and the Python libraries from the pinned files, writes the configuration, creates the database and installs the modules. Asks only for a GitHub token (read access to the private Alfis repositories) and the new administrator password. |
| `uninstall-alfis.sh` | Removes the Odoo installation of a TEST machine after saving a dump of every database, the filestore and the configuration. Never run it on production. |

```sh
curl -fsSLO https://raw.githubusercontent.com/Rerum-SIA/alfis-odoo19-stack/main/install/install-alfis.sh
sudo bash install-alfis.sh
```

The pins (Odoo build and SHA-256, wkhtmltox, the commit of this repository for the OCA modules) are written at the top of `install-alfis.sh`. A pin changes only after the test environment (see `../docs/UPDATE-RULE.md`). Secrets are never printed and never stored by the script.

Rehearsal on a machine that already runs Odoo: `sudo ALFIS_REHEARSAL=1 ALFIS_DB=<new name> bash install-alfis.sh` runs only the database steps on a new database and neutralizes it.
