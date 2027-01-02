#!/bin/sh
# Copies the deletion list (src/lib/deletionList.js) out of the database: what a restored backup must not bring
# back. A hash and a time a line, no names. Entries are only added here, and dropped after 90 days (backups live
# 30 at most). Beside the backups, and encrypted on the remote when one is configured. Also clears what has run out.
#
#   deletion-list.sh          read, tidy up, send to the remote
#   deletion-list.sh local    read only (restore-backup.sh): never waits for the remote
#
# Cron (root): */5 * * * * /root/fitness/backend/deploy/deletion-list.sh >> /var/log/fitness-deletion-list.log 2>&1
set -eu
umask 077
MODE=${1:-all}
CONF=${ATHLE_BACKUP_CONF:-/root/.config/fitness-backup}
DIR=${ATHLE_BACKUP_DIR:-/root/backups/fitness}
LIST="$DIR/deletions.list"
KEEP_DAYS=90
cd "$(dirname "$0")/.."
mkdir -p "$DIR"
REMOTE="$(cat "$CONF/remote" 2>/dev/null || echo blomp:athleteos-backups)-deletions"
say() { echo "$(date -u +%FT%TZ) $*"; }
new=$(mktemp "$DIR/.deletions.XXXXXX")
trap 'rm -f "$new" "$new.old" "$new.all" "$new.sent" "$new.gpg"' EXIT
trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM
if [ "$MODE" != local ]; then
  # One cron run at a time: a slow remote never piles them up.
  exec 8> "$DIR/.deletions.cron.lock"
  flock -n 8 || exit 0
fi
remote_configured() {
  [ -f "$CONF/rclone.conf" ] || return 1
  remotes=$(timeout 30 rclone listremotes --config "$CONF/rclone.conf") || { say "the remote can't be read"; exit 1; }
  echo "$remotes" | grep -q '^blomp:$'
}

# ---- a server that never sent its list (new, or rebuilt after a loss): the remote may hold the only one left, so it
# is merged in before anything is written or sent. Only "there is none" counts as a first run, never an error.
if [ "$MODE" != local ] && [ ! -f "$DIR/.deletions.sent" ] && remote_configured; then
  found=$(timeout 60 rclone lsf "$REMOTE" --include deletions.list.gpg --config "$CONF/rclone.conf" 2>/dev/null) && rc=0 || rc=$?
  # 3 = rclone's "directory not found"
  [ "$rc" = 0 ] || [ "$rc" = 3 ] || { say "the remote list can't be read, nothing written"; exit 1; }
  if [ "$rc" = 0 ] && [ -n "$found" ]; then
    timeout 120 rclone copyto "$REMOTE/deletions.list.gpg" "$new.gpg" --config "$CONF/rclone.conf" >/dev/null \
      && gpg --batch --yes --quiet --decrypt --passphrase-file "$CONF/passphrase" -o "$new.old" "$new.gpg" \
      || { say "the remote list can't be read, nothing written"; exit 1; }
    exec 9> "$DIR/.deletions.lock"
    flock -w 60 9
    # The remote knows since when it is complete; a line written here meanwhile would claim less.
    if [ -f "$LIST" ]; then grep -v '^complete_since ' "$LIST" >> "$new.old" || true; fi
    sort -u "$new.old" > "$new.all"
    mv "$new.all" "$LIST"
    exec 9>&-
    say "took over the remote list"
  fi
fi

# ---- read; a lock of its own, held for seconds
exec 9> "$DIR/.deletions.lock"
flock -w 60 9 || { say "the list is locked"; exit 1; }
timeout 60 docker compose exec -T db sh -c 'psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -At' > "$new" <<'SQL'
SELECT kind || ' ' || "idHash" || ' ' || to_char("at", 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"') FROM "DeletionRecord";
SQL
touch "$LIST"
# Since when the list is complete: deletions before its first run are in no list, and the restore must know.
grep -q '^complete_since ' "$LIST" || echo "complete_since - $(date -u +%Y-%m-%dT%H:%M:%S.000Z)" >> "$new"
oldest=$(date -u -d "-$KEEP_DAYS days" +%Y-%m-%dT%H:%M:%S.000Z)
# A damaged line stays, so the restore stops on it instead of losing an entry quietly.
sort -u "$LIST" "$new" | awk -v oldest="$oldest" 'NF != 3 || $1 == "complete_since" || $3 >= oldest' > "$new.all"
if ! cmp -s "$new.all" "$LIST"; then
  mv "$new.all" "$LIST"
  say "$(grep -vc '^complete_since ' "$LIST" || true) entries"
fi
# When the list was last read from the database, for the restore to judge how fresh it is.
touch "$DIR/.deletions.checked"
cp -p "$LIST" "$new.sent"
exec 9>&-
[ "$MODE" != local ] || exit 0

# ---- tidy up: entries older than any backup, and sign-ins that ran out
timeout 60 docker compose exec -T db sh -c 'psql -q -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<SQL
DELETE FROM "DeletionRecord" WHERE "at" < now() AT TIME ZONE 'UTC' - interval '$KEEP_DAYS days';
DELETE FROM "SignIn" WHERE "expiresAt" < now() AT TIME ZONE 'UTC';
SQL

# ---- the remote copy
if ! cmp -s "$new.sent" "$DIR/.deletions.sent" && remote_configured; then
  gpg --batch --yes --quiet --symmetric --cipher-algo AES256 --passphrase-file "$CONF/passphrase" -o "$new.gpg" "$new.sent"
  timeout 120 rclone copyto "$new.gpg" "$REMOTE/deletions.list.gpg" --config "$CONF/rclone.conf" >/dev/null \
    || { say "the remote copy failed; the next run tries again"; exit 1; }
  mv "$new.sent" "$DIR/.deletions.sent"
fi
