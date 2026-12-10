#!/bin/bash
# uninstall-alfis.sh : removes the Odoo installation of this server completely, so that install-alfis.sh can be tested
# on a clean machine. It is destructive; it saves what it can first.
#
#   sudo bash uninstall-alfis.sh                (shows what it will remove and asks you to type  REMOVE  )
#   sudo ALFIS_CONFIRM=REMOVE bash uninstall-alfis.sh      (no question)
#
# Saved first, in $BACKUP (default /data/odoo/backup-before-clean-<date>):
#   a pg_dump of EVERY database that belongs to the odoo role, the filestore folders, /etc/odoo, the odoo user's
#   ~/.local (the pip layer) and the apt hold list.
# Removed: the odoo service, the packages odoo and wkhtmltox (with their holds), the databases, the odoo role's data folders
#   (/var/lib/odoo, /var/log/odoo), /etc/odoo, the odoo user's pip layer, /opt/alfis (the code copy made by install-alfis.sh),
#   a leftover policy-rc.d, the Odoo nightly apt source.
# NOT touched: PostgreSQL itself, the user odoo, the source folders /data/odoo/custom-addons and /data/odoo/oca-addons
#   (the git checkouts and the OCA copies), /data/odoo/oca-audit, other software, Zabbix, nginx.
#
# Do not run it on production.

set -euo pipefail
die() { printf '\nSTOPPED: %s\n' "$*" >&2; exit 1; }
info() { printf '   %s\n' "$*"; }

[ "$(id -u)" -eq 0 ] || die "run as root: sudo bash $0"
ALFIS_HOME="${ALFIS_HOME:-/opt/alfis}"
BACKUP="${ALFIS_BACKUP:-/data/odoo/backup-before-clean-$(date +%Y%m%d-%H%M%S)}"
CONF=/etc/odoo/odoo.conf

DBS=$(runuser -u postgres -- psql -tAc "select datname from pg_database d join pg_roles r on r.oid=d.datdba where r.rolname='odoo' and datname not in ('postgres','template0','template1')" 2>/dev/null || true)
DATA_DIR=$(sed -n 's/^data_dir *= *//p' "$CONF" 2>/dev/null | head -1 || true)

echo "This server's Odoo installation will be removed:"
echo "  databases : ${DBS:-none}"
echo "  data dir  : ${DATA_DIR:-/var/lib/odoo} (filestore, sessions)"
echo "  packages  : $(dpkg-query -W -f='${Package} ${Version}  ' odoo wkhtmltox 2>/dev/null || true)"
echo "  code copy : $ALFIS_HOME (made by install-alfis.sh)"
echo "  backup to : $BACKUP"
if [ "${ALFIS_CONFIRM:-}" != "REMOVE" ]; then
  [ -t 0 ] || die "no terminal; set ALFIS_CONFIRM=REMOVE to confirm."
  read -r -p "Type REMOVE to continue: " answer
  [ "$answer" = "REMOVE" ] || die "cancelled."
fi

echo; echo "== 1  Stopping the service"
systemctl stop odoo 2>/dev/null || true
systemctl disable odoo 2>/dev/null || true
pkill -u odoo 2>/dev/null || true
sleep 2

echo "== 2  Saving a backup"
mkdir -p "$BACKUP"; chmod 700 "$BACKUP"
for db in $DBS; do
  info "dump of $db ..."
  runuser -u postgres -- pg_dump -Fc "$db" > "$BACKUP/$db.dump"
done
[ -d /etc/odoo ] && cp -a /etc/odoo "$BACKUP/etc-odoo"
[ -d /var/lib/odoo ] && tar -C /var/lib -czf "$BACKUP/var-lib-odoo.tgz" odoo
if [ -n "$DATA_DIR" ] && [ -d "$DATA_DIR/filestore" ]; then
  tar -C "$DATA_DIR" -czf "$BACKUP/filestore.tgz" filestore
fi
[ -d /var/lib/odoo/.local ] && tar -C /var/lib/odoo -czf "$BACKUP/odoo-user-local.tgz" .local
apt-mark showhold > "$BACKUP/apt-holds.txt"
dpkg-query -W -f='${Package} ${Version}\n' odoo wkhtmltox > "$BACKUP/packages.txt" 2>/dev/null || true
info "saved: $(du -sh "$BACKUP" | cut -f1) in $BACKUP"
for db in $DBS; do
  [ -s "$BACKUP/$db.dump" ] || die "the dump of $db is empty; nothing was removed."
done

echo "== 3  Removing"
for db in $DBS; do
  runuser -u postgres -- dropdb --if-exists "$db" && info "database $db dropped"
done
apt-mark unhold odoo wkhtmltox >/dev/null 2>&1 || true
DEBIAN_FRONTEND=noninteractive apt-get purge -y -q odoo wkhtmltox >/dev/null 2>&1 || true
DEBIAN_FRONTEND=noninteractive apt-get autoremove -y -q >/dev/null 2>&1 || true
rm -rf /etc/odoo /var/lib/odoo /var/log/odoo "$ALFIS_HOME" /usr/sbin/policy-rc.d
[ -n "$DATA_DIR" ] && [ -d "$DATA_DIR/filestore" ] && rm -rf "$DATA_DIR/filestore" "$DATA_DIR/sessions" "$DATA_DIR/addons"
rm -f /etc/apt/sources.list.d/odoo*.list /etc/apt/sources.list.d/odoo*.sources /etc/apt/sources.list.d/*nightly*.list 2>/dev/null || true
rm -rf /root/.local/lib/python3.12/site-packages/pylibs-replaced-* 2>/dev/null || true
getent passwd odoo >/dev/null && install -d -o odoo -g odoo /var/lib/odoo
apt-get update -q >/dev/null 2>&1 || true

echo
echo "Done. The Odoo installation is gone; the saved copy is $BACKUP"
echo "Restore the old databases later with: pg_restore -d <new empty database> $BACKUP/<name>.dump (and unpack filestore.tgz into the data_dir)."
echo "Now run install-alfis.sh."
