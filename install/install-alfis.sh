#!/bin/bash
# install-alfis.sh : installs the whole Alfis Odoo 19 stack on a clean Ubuntu 24.04, the same way for test and production.
#
# One run does everything; the only manual actions are starting it and typing the secrets it asks for (access to the private
# repositories, the new administrator password). Safe to run again: every step looks at what exists.
#
#   sudo bash install-alfis.sh                 (asks only for the GitHub token, the administrator password and e-mail)
#   sudo GITHUB_TOKEN=... ALFIS_ADMIN_PASSWORD=... bash install-alfis.sh      (no questions at all)
#
# What it does (the order is the verified order of rights-design/INSTALL-ORDER.md):
#   1  checks the machine (Ubuntu 24.04, root, no Odoo nightly repository)
#   2  Ubuntu packages (PostgreSQL, git, ...)
#   3  Odoo deb and wkhtmltox deb from the public repository Rerum-SIA/alfis-odoo19-stack (Release assets, SHA-256 checked, apt-mark hold)
#   4  OCA modules from the same public repository (pinned commit)
#   5  Alfis modules from the private repositories (token needed)
#   6  Python libraries from the hashed lock file (alfis_eshop/tools/install_python_libs.sh), nothing from the Python package index
#   7  /etc/odoo/odoo.conf from a template (one database only, queue_job channels)
#   8  creates the database and installs the modules in separate runs (eshop, portal, help, address, ldap)
#   9  sets the administrator password, time zone and language, then starts the service
#  10  final check: every version equals the pinned one; report
#
# Settings (environment variables, all optional):
#   ALFIS_DB              database name (default alfis)
#   ALFIS_HOME            where code and data live (default /opt/alfis)
#   ALFIS_BASE_URL        public address, written to web.base.url (for example https://shop.example.com)
#   ALFIS_WORKERS         Odoo workers (default 4)
#   ALFIS_WITH_CLAUDE     1 = also install the optional module alfis_help_claude (default 0)
#   ALFIS_REF             git branch or tag of the private repositories (default main)
#   ALFIS_SOURCE_DIR      a folder that already holds the Alfis repositories (instead of cloning; for a rehearsal)
#   GITHUB_TOKEN          read access to the private repositories (asked if missing and needed; never written to disk)
#   ALFIS_REHEARSAL       1 = rehearsal on a machine that already runs Odoo: only the database steps run, on a NEW database (set ALFIS_DB),
#                         which is neutralized at the end; service, packages and configuration are not touched
#   ALFIS_ADMIN_PASSWORD  new password of the administrator (asked if missing)
#   ALFIS_ADMIN_EMAIL     e-mail address of the administrator login "admin": a role mailbox that does not depend on LDAP
#                         (asked if missing). The administrator stays a local account (login admin), never an LDAP user.
#   ALFIS_COMPANY_NAME    name of the company in Odoo (default: Alfis SIA). The country (Latvia) and the currency (EUR)
#                         are set before the accounting modules install, so that the Latvian chart of accounts loads.
#
# The secrets are never printed and never written into git configuration or the log.

set -euo pipefail
umask 022

# ---------------------------------------------------------------- pins (change only through the test environment)
STACK_REPO="Rerum-SIA/alfis-odoo19-stack"
STACK_COMMIT="eea0f2b3e48dedc1784089989d52d5de0942b3b0"
ODOO_VERSION="19.0.20261210"
ODOO_TAG="odoo-19.0.20261210"
ODOO_DEB="odoo_19.0.20261210_all.deb"
ODOO_SHA256="4d0ce70d8757e6b59cde54514e67f3591e232515f1458e71bffca911be569ce6"
WK_TAG="wkhtmltox-0.12.6.1-3.jammy"
WK_DEB="wkhtmltox_0.12.6.1-3.jammy_amd64.deb"
WK_SHA256="4f723b2691ad8638a9df960e0421d346d7315083e3583a334f33362280ddba15"
WK_VERSION="1:0.12.6.1-3.jammy"

# repository -> clone URL (private)
declare -A REPOS=(
  [alfis_access]="https://github.com/Rerum-SIA/alfis-odoo19-alfis_access.git"
  [hansa_api_backend]="https://github.com/Rerum-SIA/odoo19-hansa_api_backend.git"
  [alfis_eshop]="https://github.com/Rerum-SIA/alfis-odoo19-alfis_eshop.git"
  [alfis_liebherr_portal]="https://github.com/Rerum-SIA/alfis-odoo19-alfis_liebherr_portal.git"
  [alfis_help]="https://github.com/Rerum-SIA/alfis-odoo19-alfis_help.git"
  [alfis_address_ref]="https://github.com/Rerum-SIA/odoo19-alfis_address_ref.git"
  [alfis_ldap_roles]="https://github.com/Rerum-SIA/alfis-odoo19-alfis_ldap_roles.git"
  [alfis_help_claude]="https://github.com/Rerum-SIA/alfis-odoo19-alfis_help_claude.git"
)
MANDATORY_REPOS=(alfis_access hansa_api_backend alfis_eshop alfis_liebherr_portal alfis_help alfis_address_ref alfis_ldap_roles)

ALFIS_HOME="${ALFIS_HOME:-/opt/alfis}"
ALFIS_WORKERS="${ALFIS_WORKERS:-4}"
ALFIS_WITH_CLAUDE="${ALFIS_WITH_CLAUDE:-0}"
REHEARSAL="${ALFIS_REHEARSAL:-0}"
ALFIS_REF="${ALFIS_REF:-main}"
ADDONS="$ALFIS_HOME/custom-addons"
OCA="$ALFIS_HOME/oca-addons"
DATA="$ALFIS_HOME/data"
CONF=/etc/odoo/odoo.conf
LOGDIR="/var/log/odoo/install-$(date +%Y%m%d-%H%M%S)"
WORK=$(mktemp -d)
FAILED=0

trap 'rm -rf "$WORK"' EXIT

say()  { printf '\n== %s\n' "$*"; }
info() { printf '   %s\n' "$*"; }
warn() { printf '   WARNING: %s\n' "$*" >&2; }
die()  { printf '\nSTOPPED: %s\n' "$*" >&2; exit 1; }

ask() { # ask VAR "question" [secret]
  local var=$1 question=$2 secret=${3:-}
  if [ -n "${!var:-}" ]; then return 0; fi
  [ -t 0 ] || die "$var is needed and there is no terminal to ask on; set it in the environment."
  if [ -n "$secret" ]; then
    read -r -s -p "   $question: " "$var"; echo
  else
    read -r -p "   $question: " "$var"
  fi
  [ -n "${!var}" ] || die "$var is empty."
}

as_odoo() { runuser -u odoo -- env HOME=/var/lib/odoo "$@"; }

# ---------------------------------------------------------------- 1. the machine
say "1  Checking the machine"
[ "$(id -u)" -eq 0 ] || die "run as root: sudo bash $0"
. /etc/os-release
[ "${ID:-}" = ubuntu ] && [ "${VERSION_ID:-}" = "24.04" ] || die "this script is for Ubuntu 24.04 LTS (found ${PRETTY_NAME:-unknown})."
[ "$(dpkg --print-architecture)" = amd64 ] || die "only amd64 is supported."
if grep -rqs "nightly.odoo.com" /etc/apt/sources.list /etc/apt/sources.list.d 2>/dev/null; then
  warn "the Odoo nightly repository is configured. Remove it: this server takes Odoo only from the pinned file."
fi
ALFIS_DB="${ALFIS_DB:-alfis}"
[[ "$ALFIS_DB" =~ ^[a-z][a-z0-9_]{1,40}$ ]] || die "the database name must be lower case letters, digits and underscores."
if [ "$REHEARSAL" = 1 ]; then
  [ "$ALFIS_DB" != "$(sed -n 's/^db_name *= *//p' "$CONF" | head -1)" ] || die "rehearsal: the database must not be the one the running service serves."
  info "REHEARSAL: only the database steps run, with the Odoo and the configuration that are already on this server; the new database is neutralized."
fi
info "database: $ALFIS_DB; code and data under $ALFIS_HOME; Odoo $ODOO_VERSION."

if [ "$REHEARSAL" != 1 ]; then # steps 2-7 are the machine; a rehearsal uses the Odoo that is already here
# ---------------------------------------------------------------- 2. Ubuntu packages
say "2  Ubuntu packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q --no-install-recommends ca-certificates curl git rsync openssl postgresql python3 python3-pip >/dev/null
info "done"

# ---------------------------------------------------------------- 3. Odoo and wkhtmltox
say "3  Odoo $ODOO_VERSION and wkhtmltox"
RELEASE_URL="https://github.com/$STACK_REPO/releases/download"
fetch_checked() { # fetch_checked URL FILE SHA256
  curl -fsSL --retry 3 -o "$WORK/$2" "$1" || die "download failed: $1"
  echo "$3  $WORK/$2" | sha256sum -c --status - || die "SHA-256 of $2 does not match the pinned value; the file is NOT installed."
}
installed_version() { dpkg-query -W -f='${Version}' "$1" 2>/dev/null || true; }

# a package that starts a service at install time must not do it before our configuration exists
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; chmod 755 /usr/sbin/policy-rc.d
trap 'rm -f /usr/sbin/policy-rc.d; rm -rf "$WORK"' EXIT

if [ "$(installed_version odoo)" = "$ODOO_VERSION" ]; then
  info "Odoo $ODOO_VERSION is already installed"
elif [ -n "$(installed_version odoo)" ]; then
  die "another Odoo version is installed ($(installed_version odoo)). This script installs on a clean machine; change versions only through the test environment."
else
  fetch_checked "$RELEASE_URL/$ODOO_TAG/$ODOO_DEB" "$ODOO_DEB" "$ODOO_SHA256"
  apt-get install -y -q "$WORK/$ODOO_DEB" >/dev/null
  info "Odoo $ODOO_VERSION installed from the checked file"
fi
apt-mark hold odoo >/dev/null

if [ "$(installed_version wkhtmltox)" = "$WK_VERSION" ]; then
  info "wkhtmltox is already installed"
elif [ -n "$(installed_version wkhtmltox)" ]; then
  die "another wkhtmltox version is installed ($(installed_version wkhtmltox))."
else
  fetch_checked "$RELEASE_URL/$WK_TAG/$WK_DEB" "$WK_DEB" "$WK_SHA256"
  apt-get install -y -q "$WORK/$WK_DEB" >/dev/null
  info "wkhtmltox installed from the checked file"
fi
apt-mark hold wkhtmltox >/dev/null
systemctl stop odoo 2>/dev/null || true
id odoo >/dev/null 2>&1 || die "the user odoo does not exist after the Odoo package install."
install -d -o odoo -g odoo /var/lib/odoo

# ---------------------------------------------------------------- 4. OCA modules
say "4  OCA modules (pinned commit of $STACK_REPO)"
mkdir -p "$OCA" "$ADDONS" "$DATA"
if [ "$(cat "$OCA/.stack-commit" 2>/dev/null || true)" = "$STACK_COMMIT" ]; then
  info "already in place"
else
  git clone -q "https://github.com/$STACK_REPO.git" "$WORK/stack"
  git -C "$WORK/stack" checkout -q "$STACK_COMMIT" || die "the pinned commit $STACK_COMMIT is not in the public repository."
  for module in "$WORK"/stack/oca/*/; do
    rsync -a --delete "$module" "$OCA/$(basename "$module")/"
  done
  echo "$STACK_COMMIT" > "$OCA/.stack-commit"
  info "$(find "$OCA" -mindepth 1 -maxdepth 1 -type d | wc -l) modules copied"
fi

# ---------------------------------------------------------------- 5. Alfis modules
say "5  Alfis modules"
WANT=("${MANDATORY_REPOS[@]}")
[ "$ALFIS_WITH_CLAUDE" = 1 ] && WANT+=(alfis_help_claude)
if [ -n "${ALFIS_SOURCE_DIR:-}" ]; then
  for repo in "${WANT[@]}"; do
    [ -d "$ALFIS_SOURCE_DIR/$repo" ] || die "$ALFIS_SOURCE_DIR/$repo is missing."
    rsync -a --delete --exclude '__pycache__' --exclude '.git' "$ALFIS_SOURCE_DIR/$repo/" "$ADDONS/$repo/"
    info "$repo copied from $ALFIS_SOURCE_DIR (rehearsal copy, no git history)"
  done
else
  ask GITHUB_TOKEN "GitHub token with read access to the private Rerum-SIA repositories" secret
  # the token goes to git through the environment of this process only (not into argv, not into any config file)
  export GIT_CONFIG_COUNT=1
  export GIT_CONFIG_KEY_0="http.https://github.com/.extraheader"
  GIT_CONFIG_VALUE_0="AUTHORIZATION: basic $(printf 'x-access-token:%s' "$GITHUB_TOKEN" | base64 -w0)"
  export GIT_CONFIG_VALUE_0
  export GIT_TERMINAL_PROMPT=0
  for repo in "${WANT[@]}"; do
    if [ -d "$ADDONS/$repo/.git" ]; then
      git -C "$ADDONS/$repo" fetch -q origin "$ALFIS_REF"
      git -C "$ADDONS/$repo" checkout -q FETCH_HEAD
    else
      rm -rf "${ADDONS:?}/$repo"
      git clone -q "${REPOS[$repo]}" "$ADDONS/$repo" || die "cannot clone $repo (is the token valid and allowed to read it?)"
      git -C "$ADDONS/$repo" checkout -q "$ALFIS_REF"
    fi
    info "$repo at $(git -C "$ADDONS/$repo" rev-parse --short HEAD)"
  done
  unset GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 GIT_CONFIG_VALUE_0 GITHUB_TOKEN
fi
chown -R root:root "$ALFIS_HOME"
chmod -R a+rX "$ALFIS_HOME"
chown odoo:odoo "$DATA"

# ---------------------------------------------------------------- 6. Python libraries
say "6  Python libraries from the lock file"
HOME=/var/lib/odoo sh "$ADDONS/alfis_eshop/tools/install_python_libs.sh"

# ---------------------------------------------------------------- 7. odoo.conf
say "7  Configuration $CONF"
if grep -qs "managed by install-alfis.sh" "$CONF"; then
  info "already written by this script; left as it is (edit it by hand for changes)"
else
  [ -f "$CONF" ] && cp -a "$CONF" "$CONF.before-install-alfis"
  ROOT=$((ALFIS_WORKERS - 1)); [ "$ROOT" -ge 1 ] || ROOT=1 # the shared ceiling must stay below the workers
  CHANNELS="root:$ROOT,root.api.io:1,root.api.order:1,root.sftp.io:1,root.master.crud:1,root.attachment.crud:2,root.incident:2"
  [ "$ALFIS_WITH_CLAUDE" = 1 ] && CHANNELS="$CHANNELS,root.alfis_help_chat:1"
  MASTER=$(openssl rand -base64 24)
  mkdir -p /var/log/odoo
  cat > "$CONF" <<EOF
; managed by install-alfis.sh : one database only, written $(date +%F)
[options]
admin_passwd = $MASTER
db_user = odoo
addons_path = $ADDONS,$OCA
data_dir = $DATA
logfile = /var/log/odoo/odoo-server.log
http_interface = 127.0.0.1
proxy_mode = True
; Serve ONLY this database: db_name limits the cron worker and the queue_job runner, dbfilter limits web requests.
db_name = $ALFIS_DB
dbfilter = ^$ALFIS_DB\$
list_db = False
server_wide_modules = base,web,queue_job
workers = $ALFIS_WORKERS
max_cron_threads = 1
limit_time_cpu = 600
limit_time_real = 1800

[queue_job]
channels = $CHANNELS

[alfis_eshop]
heartbeat_file = /var/log/odoo/alfis-heartbeat.log

; Liebherr SFTP: add the line  options = {...}  with the connection data by hand (the password stays only in this file).
[fs_storage.liebherr_sftp]
protocol = sftp
check_connection_method = ls
EOF
  chown root:odoo "$CONF"; chmod 640 "$CONF"
  unset MASTER
  info "written (the database master password is generated and stays only in this file)"
fi
mkdir -p /var/log/odoo "$LOGDIR"
chown odoo:odoo /var/log/odoo "$LOGDIR"

fi
mkdir -p /var/log/odoo "$LOGDIR" "$ALFIS_HOME"; chown odoo:odoo /var/log/odoo "$LOGDIR"

# ---------------------------------------------------------------- 8. database and modules
say "8  Database $ALFIS_DB and modules"
db_exists() { runuser -u postgres -- psql -tAc "select 1 from pg_database where datname='$ALFIS_DB'" | grep -q 1; }
run_odoo() { # run_odoo STEPNAME MODULES [extra odoo options]
  local log="$LOGDIR/$1.log" step=$1 modules=$2
  shift 2
  info "installing $modules ..."
  as_odoo /usr/bin/odoo -c "$CONF" -d "$ALFIS_DB" -i "$modules" --stop-after-init --no-http --workers 0 \
      --without-demo=True --logfile="$log" "$@" || { warn "Odoo stopped with an error; log: $log"; return 1; }
  grep -q "Modules loaded" "$log" || { warn "the log does not end with 'Modules loaded': $log"; return 1; }
  if grep -nE " (ERROR|CRITICAL) " "$log" | head -5 | grep .; then warn "errors in $log"; return 1; fi
  return 0
}
if db_exists; then
  info "database $ALFIS_DB already exists: modules are NOT installed again (upgrades are a separate, tested step)"
else
  # The company must be Latvian (country, EUR) BEFORE the accounting modules install: a database that Odoo creates from
  # the command line has the company "My Company" in US dollars and no country, and then no Latvian chart of accounts.
  run_odoo 0-base base --load-language=lv_LV,lt_LT,et_EE
  export ALFIS_COMPANY_NAME="${ALFIS_COMPANY_NAME:-Alfis SIA}"
  cat > "$WORK/company.py" <<'PYEOF'
import os
company = env.ref("base.main_company")
euro = env.ref("base.EUR")
euro.active = True
company.write({"name": os.environ["ALFIS_COMPANY_NAME"], "country_id": env.ref("base.lv").id, "currency_id": euro.id})
env.cr.commit()
print("COMPANY-OK")
PYEOF
  chmod 644 "$WORK/company.py"
  if runuser -m -u odoo -- env HOME=/var/lib/odoo /usr/bin/odoo shell -c "$CONF" -d "$ALFIS_DB" --no-http < "$WORK/company.py" 2>&1 | grep -q COMPANY-OK; then
    info "company: $ALFIS_COMPANY_NAME, Latvia, EUR"
  else
    warn "could not set the company country and currency; the Latvian chart of accounts would be missing: stop and fix before going on"
  fi
  run_odoo 1-eshop alfis_eshop
  run_odoo 2-portal alfis_liebherr_portal
  if [ "$ALFIS_WITH_CLAUDE" = 1 ]; then run_odoo 3-help alfis_help,alfis_help_claude; else run_odoo 3-help alfis_help; fi
  run_odoo 4-address alfis_address_ref
  run_odoo 5-ldap alfis_ldap_roles
  if [ "$REHEARSAL" = 1 ]; then
    as_odoo /usr/bin/odoo neutralize -c "$CONF" -d "$ALFIS_DB" >/dev/null 2>&1 && info "database neutralized (crons, outgoing mail and external connections off)" || warn "neutralize failed"
  fi
fi

# ---------------------------------------------------------------- 9. administrator and service
say "9  Administrator and service"
ask ALFIS_ADMIN_PASSWORD "New password of the Odoo administrator (login: admin)" secret
ask ALFIS_ADMIN_EMAIL "E-mail address of the administrator (a role mailbox, not a person's LDAP address)"
export ALFIS_ADMIN_PASSWORD ALFIS_ADMIN_EMAIL ALFIS_BASE_URL="${ALFIS_BASE_URL:-}"
cat > "$WORK/admin.py" <<'EOF'
import os
admin = env.ref("base.user_admin")
admin.password = os.environ["ALFIS_ADMIN_PASSWORD"]
admin.email = os.environ["ALFIS_ADMIN_EMAIL"]
admin.tz = "Europe/Riga"
if env["res.lang"].search([("code", "=", "lv_LV"), ("active", "=", True)]):
    admin.lang = "lv_LV"
url = os.environ.get("ALFIS_BASE_URL")
if url:
    env["ir.config_parameter"].sudo().set_param("web.base.url", url)
env.cr.commit()
print("ADMIN-OK")
EOF
chmod 644 "$WORK/admin.py"
if runuser -m -u odoo -- env HOME=/var/lib/odoo /usr/bin/odoo shell -c "$CONF" -d "$ALFIS_DB" --no-http < "$WORK/admin.py" 2>&1 | grep -q ADMIN-OK; then
  info "administrator password, time zone and language set"
else
  warn "could not set the administrator password; the default admin/admin is still valid: do not start the service until it is changed."
  exit 1
fi
unset ALFIS_ADMIN_PASSWORD

# Everything below is decided (INSTALL-ORDER.md, sections d and g) and so done here, not by hand.
if [ ! -f "$ALFIS_HOME/.website-done-$ALFIS_DB" ]; then
  # Translations of modules that load after the shop (the wishlist "Add to cart") are read again now that every view exists.
  info "reloading the shop translations ..."
  as_odoo /usr/bin/odoo -c "$CONF" -d "$ALFIS_DB" -u alfis_eshop --stop-after-init --no-http --workers 0 \
      --logfile="$LOGDIR/6-translations.log" || warn "translation reload failed; see $LOGDIR/6-translations.log"
  cat > "$WORK/website.py" <<'PYEOF'
admin = env.ref("base.user_admin")
env = env(user=admin)
website = env["website"].search([], limit=1)
# 1. theme paptic (the wanted look; installed by the portal, applied here)
theme = env["ir.module.module"].search([("name", "=", "theme_paptic"), ("state", "=", "installed")])
if theme and website.theme_id != theme:
    theme._theme_remove(website)
    website.theme_id = theme
    theme._theme_upgrade_upstream()
    env["theme.utils"].with_context(website_id=website.id)._post_copy(theme)
# 2. website languages (default stays English as on the test environment)
langs = env["res.lang"].with_context(active_test=False).search([("code", "in", ["lv_LV", "lt_LT", "et_EE"])])
langs.filtered(lambda l: not l.active).write({"active": True})
website.language_ids = website.language_ids | langs
# 3. header: short language codes, no call-to-action button (as portal migrations 25, 26, 70)
for xmlid in ("website.header_language_selector_code", "website.header_language_selector_no_text"):
    view = env.ref(xmlid, raise_if_not_found=False)
    if view and not view.active:
        view.write({"active": True})
env["ir.ui.view"].search([("key", "=", "website.header_call_to_action"), ("website_id", "!=", False), ("active", "=", True)]).write({"active": False})
# 4. the three address reference refresh crons are on (owner recommendation, INSTALL-ORDER f.3 a)
crons = env["ir.cron"].sudo().with_context(active_test=False).search([("cron_name", "ilike", "Address Reference")])
print("ADDRESS-CRONS:", crons.mapped("cron_name"))
crons.write({"active": True})
env.cr.commit()
print("WEBSITE-OK")
PYEOF
  chmod 644 "$WORK/website.py"
  if runuser -m -u odoo -- env HOME=/var/lib/odoo /usr/bin/odoo shell -c "$CONF" -d "$ALFIS_DB" --no-http < "$WORK/website.py" 2>&1 | tee "$LOGDIR/7-website.log" | grep -q WEBSITE-OK; then
    info "theme, website languages, header and address refresh crons set"
    touch "$ALFIS_HOME/.website-done-$ALFIS_DB"
  else
    warn "the website setup failed; see $LOGDIR/7-website.log"; FAILED=1
  fi
fi
rm -f /usr/sbin/policy-rc.d
if [ "$REHEARSAL" != 1 ]; then
systemctl enable --now odoo >/dev/null 2>&1 || die "the Odoo service did not start; see journalctl -u odoo."
sleep 5
systemctl is-active --quiet odoo && info "service odoo is running (listens on 127.0.0.1 only; put nginx in front)"
# first load of the address reference data (queue jobs; LT is a download of about 500 MB and takes a while)
if [ ! -f "$ALFIS_HOME/.address-queued-$ALFIS_DB" ]; then
  cat > "$WORK/address.py" <<'PYEOF'
importer = env["alfis.address.ref.importer"].sudo()
importer.cron_import_lv()
importer.cron_import_lt()
importer.cron_import_ee()
env.cr.commit()
print("ADDRESS-QUEUED")
PYEOF
  chmod 644 "$WORK/address.py"
  if runuser -m -u odoo -- env HOME=/var/lib/odoo /usr/bin/odoo shell -c "$CONF" -d "$ALFIS_DB" --no-http < "$WORK/address.py" 2>&1 | grep -q ADDRESS-QUEUED; then
    touch "$ALFIS_HOME/.address-queued-$ALFIS_DB"; info "address reference load queued for LV, LT and EE (runs in the background)"
  else
    warn "could not queue the address reference load; start it in Address Reference -> Refresh Data"
  fi
fi
fi # not a rehearsal

# ---------------------------------------------------------------- 10. final check
say "10  Final check"
check() { # check "what" command...
  local what=$1; shift
  if "$@" >/dev/null 2>&1; then printf '   ok      %s\n' "$what"; else printf '   FAILED  %s\n' "$what"; FAILED=1; fi
}
check "Odoo is $ODOO_VERSION" test "$(installed_version odoo)" = "$ODOO_VERSION"
check "Odoo is on hold" bash -c "apt-mark showhold | grep -qx odoo"
check "wkhtmltox is $WK_VERSION and on hold" bash -c "test \"\$(dpkg-query -W -f='\${Version}' wkhtmltox)\" = '$WK_VERSION' && apt-mark showhold | grep -qx wkhtmltox"
[ "$REHEARSAL" = 1 ] || check "OCA modules are the pinned commit" test "$(cat "$OCA/.stack-commit")" = "$STACK_COMMIT"
check "no Odoo nightly repository" bash -c "! grep -rqs nightly.odoo.com /etc/apt/sources.list /etc/apt/sources.list.d"
cat > "$WORK/final.py" <<'EOF'
from odoo.addons.alfis_eshop.models import python_libs
problems = python_libs.problems()
print("LIBS-PROBLEMS:", len(problems))
for line in problems:
    print("  ", line)
want = ["alfis_access", "hansa_api_backend", "alfis_eshop", "alfis_liebherr_portal", "alfis_help", "alfis_address_ref", "alfis_ldap_roles"]
state = dict(env["ir.module.module"].search([("name", "in", want)]).mapped(lambda m: (m.name, m.state)))
print("MODULES-MISSING:", [n for n in want if state.get(n) != "installed"])
company = env.ref("base.main_company")
print("COMPANY-CHECK:", company.country_id.code, company.currency_id.name, company.chart_template, env.ref("base.user_admin").login)
EOF
chmod 644 "$WORK/final.py"
OUT=$(runuser -m -u odoo -- env HOME=/var/lib/odoo /usr/bin/odoo shell -c "$CONF" -d "$ALFIS_DB" --no-http < "$WORK/final.py" 2>&1 || true)
echo "$OUT" | grep -q "LIBS-PROBLEMS: 0" && printf '   ok      Python libraries equal the lock file\n' || { printf '   FAILED  Python libraries\n'; echo "$OUT" | grep -A8 "LIBS-PROBLEMS" | sed 's/^/           /'; FAILED=1; }
echo "$OUT" | grep -q "COMPANY-CHECK: LV EUR lv admin" && printf '   ok      company is Latvian, EUR, chart of accounts lv, administrator login admin\n' || { printf '   FAILED  company (country, currency, chart of accounts) or administrator login\n'; echo "$OUT" | grep "COMPANY-CHECK" | sed 's/^/           /'; FAILED=1; }
echo "$OUT" | grep -q "MODULES-MISSING: \[\]" && printf '   ok      all mandatory Alfis modules are installed\n' || { printf '   FAILED  modules\n'; echo "$OUT" | grep "MODULES-MISSING" | sed 's/^/           /'; FAILED=1; }

cat <<EOF

Still to do by hand (they need secrets or business data; rights-design/INSTALL-ORDER.md, section d.3-d.5):
Hansa connection (host, company, credentials), then switch on the background tasks; Liebherr SFTP options in $CONF;
reCAPTCHA keys and legal texts; LDAP settings when the directory side is ready; the module cleanup wizard last. Logs of this run: $LOGDIR
EOF
if [ "$FAILED" -ne 0 ]; then
  printf '\nThe final check FAILED. Do not use this server until the lines marked FAILED are explained.\n' >&2
  exit 1
fi
printf '\nInstallation finished and checked.\n'
