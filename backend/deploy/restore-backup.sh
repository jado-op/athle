#!/bin/sh
# Puts a nightly backup back into the live database, without bringing back what was deleted since:
#
#   sudo sh restore-backup.sh                 # look only: which backup, how old, how fresh the deletion list is
#   sudo sh restore-backup.sh run [file]      # restore the newest backup, or this one
#
# The backup is loaded into a second database and the deletion list replayed there. Until that has worked, the live
# database isn't touched. Then the API stops for a moment and the two change names. The old database is kept under
# the name printed at the end. Everything written after the backup is only in that one; phones send their own data
# again, and whoever signed in after the backup signs in once more.
set -eu
umask 077
MODE=${1:-check}
CONF=${ATHLE_BACKUP_CONF:-/root/.config/fitness-backup}
DIR=${ATHLE_BACKUP_DIR:-/root/backups/fitness}
LIST="$DIR/deletions.list"
MAX_AGE_DAYS=90 # as long as the deletion list reaches back
HERE=$(cd "$(dirname "$0")" && pwd)
STAMP=$(date -u +%Y%m%d%H%M%S)
NEW="restore_$STAMP"
OLD="before_restore_$STAMP"
die() { printf '\nSTOP: %s\n' "$*" >&2; exit 1; }

case "$MODE" in check|run) ;; *) die "use: restore-backup.sh [check|run] [file]";; esac
FILE=${2:-$(ls -t "$DIR"/athleteos-*.sql.gz.gpg 2>/dev/null | head -1)}
[ -n "$FILE" ] && [ -s "$FILE" ] || die "no backup file"
FILE=$(readlink -f "$FILE")
# The age comes from the name (athleteos-20270102T031500Z…), not from the file's own date, which a copy changes.
taken=$(basename "$FILE" | sed -nE 's/^athleteos-([0-9]{4})([0-9]{2})([0-9]{2})T([0-9]{2})([0-9]{2})([0-9]{2})Z\.sql\.gz\.gpg$/\1-\2-\3T\4:\5:\6Z/p')
[ -n "$taken" ] || die "can't read the date in the name of $(basename "$FILE")"
age=$(( ($(date +%s) - $(date -d "$taken" +%s)) / 86400 ))
echo "backup         $(basename "$FILE") ($age days old)"
if [ -f "$LIST" ]; then
  echo "deletion list  $(grep -vc '^complete_since ' "$LIST" || true) entries, last read from the database $(date -u -r "$DIR/.deletions.checked" +%FT%TZ 2>/dev/null || echo unknown)"
else
  echo "deletion list  missing"
fi
[ "$MODE" = run ] || { printf '\nNothing changed. Restore with: sudo sh %s run [file]\n' "$0"; exit 0; }

[ "$age" -lt "$MAX_AGE_DAYS" ] || die "older than the deletion list reaches back: deleted accounts could return"
cd "$HERE/.."
docker compose up -d --wait db >/dev/null 2>&1 || die "the database doesn't start"
sql() { docker compose exec -T db sh -c 'psql -q -v ON_ERROR_STOP=1 -At -U "$POSTGRES_USER" -d "$1"' sh "$1"; }
LIVE=$(docker compose exec -T db sh -c 'printf %s "$POSTGRES_DB"')

# The newest deletions, straight from the live database. Without it (a broken or empty one) the copy has to do.
[ -f "$LIST" ] || die "no deletion list here. After losing the server, put the remote copy at $LIST first (gpg --decrypt); an empty file says there is none"
fresh() { sh "$HERE/deletion-list.sh" local >/dev/null 2>&1; }
fresh || [ "${ACCEPT_LIST_AS_IS:-}" = yes ] \
  || die "the live database can't be read, so the list may miss the last minutes before it broke. Go on with: ACCEPT_LIST_AS_IS=yes"
since=$(sed -nE 's/^complete_since - ([0-9T:-]+)\.[0-9]{3}Z$/\1Z/p' "$LIST" | sort | tail -1)
if [ -z "$since" ] || [ "$(date -d "$taken" +%s)" -lt "$(date -d "$since" +%s)" ]; then
  [ "${ACCEPT_GAP:-}" = yes ] || die "the backup is from before the deletion list (complete since ${since:-never}): an account deleted in between would return. After losing the server, first put the remote copy of the list at $LIST. Otherwise take a newer backup, or go on with: ACCEPT_GAP=yes"
fi

replay() {
  docker compose run --rm -T --no-deps -e RESTORE_DB="$NEW" -e NPM_CONFIG_UPDATE_NOTIFIER=false api sh -c '
    DATABASE_URL=$(printf %s "$DATABASE_URL" | sed -E "s#/[^/?]+(\?|\$)#/$RESTORE_DB\1#"); export DATABASE_URL
    npx prisma migrate deploy </dev/null >/dev/null && node src/scripts/replayDeletions.js' < "$LIST"
}
plain=
stopped=no
# Runs on any failure, Ctrl-C or a dropped connection, and never stops halfway itself.
cleanup() {
  trap - EXIT
  trap '' INT TERM HUP
  [ -z "$plain" ] || rm -f "$plain"
  if [ "$(echo "SELECT 1 FROM pg_database WHERE datname = '$OLD';" | sql postgres 2>/dev/null)" = 1 ]; then
    why="stopped right after switching: the restored database is live, the old one is $OLD"
  else
    echo "DROP DATABASE IF EXISTS \"$NEW\" WITH (FORCE);" | sql postgres >/dev/null 2>&1 || true
    why="restore failed; the live database was not changed (if this came while switching, check that no database $OLD exists)"
  fi
  [ "$stopped" = no ] || docker compose up -d --no-build api >/dev/null 2>&1 || why="$why. The API did NOT start: docker compose up -d api"
  die "$why"
}
trap cleanup EXIT
trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP

echo "loading the backup into $NEW"
echo "CREATE DATABASE \"$NEW\";" | sql postgres
plain=$(mktemp "$DIR/.restore.XXXXXX")
# Decrypted to disk first: in a pipe, a damaged file would load halfway and still look fine.
gpg --batch --quiet --decrypt --passphrase-file "$CONF/passphrase" "$FILE" > "$plain"
gzip -t "$plain"
gunzip -c < "$plain" | docker compose exec -T db sh -c 'psql -q -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$1"' sh "$NEW" >/dev/null
rm -f "$plain"
plain=
replay

echo "switching"
stopped=yes
docker compose stop api >/dev/null 2>&1
# Once more with the API stopped: deletions made while the backup was loading.
fresh || [ "${ACCEPT_LIST_AS_IS:-}" = yes ] || exit 1
replay
sql postgres >/dev/null <<SQL
SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname IN ('$LIVE', '$NEW') AND pid <> pg_backend_pid();
BEGIN;
ALTER DATABASE "$LIVE" RENAME TO "$OLD";
ALTER DATABASE "$NEW" RENAME TO "$LIVE";
COMMIT;
SQL
docker compose up -d --no-build --wait api >/dev/null 2>&1 || { trap - EXIT; die "the restored database is in place, but the API doesn't get ready: docker compose logs --tail 80 api. The old database is $OLD"; }
trap - EXIT
echo "done: the API is ready on the restored database"
echo "The database from before is kept as $OLD. It still holds accounts deleted since, so drop it once you don't need it:"
echo "  docker compose exec db sh -c 'psql -U \"\$POSTGRES_USER\" -d postgres -c \"DROP DATABASE $OLD\"'"
