#!/bin/sh
# Uptime check for api.lejacob.dev/athleteos, every 5 minutes. Emails the
# owner (address in /root/.config/fitness-ops/alert-email, not in the repo)
# when the API is down twice in a row, when it's back, and when the nightly
# backup is missing. One email per change, never a stream.
# Cron (root): */5 * * * * /root/fitness/backend/deploy/uptime.sh
set -u
OPS=/root/.config/fitness-ops
TO=$(cat "$OPS/alert-email")
STATE="$OPS/uptime-state"
# /ready asks the database too; /health only says the process is up.
URL=https://api.lejacob.dev/athle/ready
mail() {
  printf 'From: ATHLE monitor <noreply@lejacob.dev>\nTo: %s\nSubject: %s\n\n%s\n' "$TO" "$1" "$2" | /usr/sbin/sendmail -t -f noreply@lejacob.dev
}
out=$(curl -s -o /dev/null -m 15 -w '%{http_code} %{time_total}' "$URL") || true
[ -n "$out" ] || out="000 0"
code=${out%% *}
secs=${out#* }
prev=$(cat "$STATE" 2>/dev/null || echo up)
if [ "$code" = 200 ]; then
  [ "$prev" = down ] && mail "ATHLE API is back" "$URL answers again ($(date -u +%FT%TZ))."
  echo up > "$STATE"
elif [ "$prev" = up ]; then
  echo maybe > "$STATE"
elif [ "$prev" = maybe ]; then
  mail "ATHLE API is down" "$URL answered $code twice in a row ($(date -u +%FT%TZ)). Check: cd /root/fitness/backend && docker compose ps && docker compose logs --tail 50 api"
  echo down > "$STATE"
fi
# The nightly backup (03:15 UTC) should never be older than 26 hours.
latest=$(ls -t /root/backups/fitness/athleteos-*.gpg 2>/dev/null | head -1)
flag="$OPS/backup-alerted"
if [ -z "$latest" ] || [ -n "$(find "$latest" -mmin +1560)" ]; then
  [ -f "$flag" ] || { mail "ATHLE backup is missing" "No database backup in the last 26 hours. See /var/log/fitness-backup.log"; touch "$flag"; }
else
  rm -f "$flag"
fi
# The list of deleted accounts (deletion-list.sh, every 5 minutes): while it stands still, a restore could bring an
# account back that was deleted since.
list=/root/backups/fitness/.deletions.checked
flag="$OPS/deletions-alerted"
if [ -z "$(find "$list" -mmin -60 2>/dev/null)" ]; then
  [ -f "$flag" ] || { mail "ATHLE deletion list stands still" "Not read from the database for an hour. See /var/log/fitness-deletion-list.log"; touch "$flag"; }
else
  rm -f "$flag"
fi
# Facts for the admin panel's Server page, and the jobs it asks for (website deploy).
python3 "$(dirname "$0")/ops-report.py" "$code" "$secs" >> /var/log/fitness-ops-report.log 2>&1 || true
