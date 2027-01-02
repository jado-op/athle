#!/bin/sh
# Copies the deletion list (src/lib/deletionList.js) out of the database: what a restored backup must not bring
# back. A hash and a time a line, no names. Entries are only added here, and dropped after 90 days (backups live
# 30 at most). Beside the backups, and encrypted on the remote when one is configured.
# Cron (root): */5 * * * * /root/fitness/backend/deploy/deletion-list.sh >> /var/log/fitness-deletion-list.log 2>&1
set -eu
umask 077
CONF=${ATHLE_BACKUP_CONF:-/root/.config/fitness-backup}
DIR=${ATHLE_BACKUP_DIR:-/root/backups/fitness}
LIST="$DIR/deletions.list"
KEEP_DAYS=90
cd "$(dirname "$0")/.."
mkdir -p "$DIR"
exec 9> "$DIR/.deletions.lock"
flock 9
new=$(mktemp "$DIR/.deletions.XXXXXX")
trap 'rm -f "$new" "$new.all" "$new.gpg"' EXIT
docker compose exec -T db sh -c 'psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -At' > "$new" <<'SQL'
SELECT kind || ' ' || "idHash" || ' ' || to_char("at", 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"') FROM "DeletionRecord";
SQL
touch "$LIST"
oldest=$(date -u -d "-$KEEP_DAYS days" +%Y-%m-%dT%H:%M:%S.000Z)
# A damaged line stays, so the restore stops on it instead of losing an entry quietly.
sort -u "$LIST" "$new" | awk -v oldest="$oldest" 'NF != 3 || $3 >= oldest' > "$new.all"
if ! cmp -s "$new.all" "$LIST"; then
  cp "$new.all" "$new"
  mv "$new" "$LIST"
  echo "$(date -u +%FT%TZ) $(wc -l < "$LIST") entries"
fi
# When the list was last read from the database, for the restore to judge how fresh it is.
touch "$DIR/.deletions.checked"
if [ ! -f "$DIR/.deletions.sent" ] || [ "$LIST" -nt "$DIR/.deletions.sent" ]; then
  if [ -f "$CONF/rclone.conf" ] && rclone listremotes --config "$CONF/rclone.conf" 2>/dev/null | grep -q '^blomp:$'; then
    REMOTE=$(cat "$CONF/remote" 2>/dev/null || echo blomp:athleteos-backups)
    gpg --batch --yes --quiet --symmetric --cipher-algo AES256 --passphrase-file "$CONF/passphrase" -o "$new.gpg" "$LIST"
    touch -r "$LIST" "$new.sent"
    rclone copyto "$new.gpg" "${REMOTE}-deletions/deletions.list.gpg" --config "$CONF/rclone.conf" >/dev/null
    mv "$new.sent" "$DIR/.deletions.sent"
  fi
fi
docker compose exec -T db sh -c 'psql -q -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<SQL
DELETE FROM "DeletionRecord" WHERE "at" < now() AT TIME ZONE 'UTC' - interval '$KEEP_DAYS days';
SQL
