# Update rule

Nothing in this repository is updated automatically.

1. A new Odoo build, OCA module version, wkhtmltox build or Python library set is first taken to a test environment.
2. It must pass the module tests and the full test there.
3. Only then it is added here as a new release or a new commit. The previous one stays.
4. A regular security check (about once a quarter) looks at new upstream security fixes and decides whether to take them.

Files are verified with SHA-256 before use.
