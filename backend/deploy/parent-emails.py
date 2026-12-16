#!/usr/bin/env python3
"""Sends due parent emails, and the admin panel's mail, through this server's sendmail (Postfix, DKIM).

Cron (root):
  */10 * * * * /usr/bin/python3 /root/fitness/backend/deploy/parent-emails.py >> /var/log/fitness-parent-emails.log 2>&1
"""
import email.utils
import json
import subprocess
import sys
from datetime import datetime, timezone
from email.message import EmailMessage

CONTAINER = "student-athlete-api-1"
FROM = "ATHLE <noreply@lejacob.dev>"


def script(*args):
    return subprocess.run(["docker", "exec", CONTAINER, "node", "src/scripts/parentEmails.js", *args],
                          check=True, capture_output=True, text=True).stdout


STAMP = "/root/.config/fitness-ops/parent-emails.last"


def stamp(status, sent, failed):
    """One line per run for the admin panel's Server page: time, status, counts (no addresses)."""
    try:
        with open(STAMP, "w") as f:
            f.write(json.dumps({"at": int(datetime.now(timezone.utc).timestamp()), "status": status, "sent": sent, "failed": failed}))
    except OSError:
        pass


def main():
    sent = failed = 0
    for line in script("due").splitlines():
        if not line.strip():
            continue
        m = json.loads(line)
        msg = EmailMessage()
        msg["From"] = m.get("from", FROM)
        if m.get("replyTo"):
            msg["Reply-To"] = m["replyTo"]
        msg["To"] = m["to"]
        msg["Subject"] = m["subject"]
        msg["Date"] = email.utils.formatdate(localtime=False)
        msg["Message-ID"] = email.utils.make_msgid(domain="lejacob.dev")
        if m.get("stop"):
            msg["List-Unsubscribe"] = "<" + m["stop"] + ">"
            msg["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"
        msg.set_content(m["text"])
        if m.get("html"):
            msg.add_alternative(m["html"], subtype="html")
        try:
            subprocess.run(["/usr/sbin/sendmail", "-t", "-f", "noreply@lejacob.dev"], input=msg.as_bytes(), check=True)
        except subprocess.CalledProcessError as err:
            # One failed message never stops the rest of the batch.
            print(f"sendmail failed for one message: {err}", file=sys.stderr)
            if m["kind"] == "admin":
                script("failed", "admin", m["ref"])
            failed += 1
            continue
        script("sent", m["kind"], m.get("ref", m["athleteId"]))
        print(f"{datetime.now(timezone.utc).isoformat()} sent {m['kind']} for {m['athleteId']}", flush=True)
        sent += 1
    stamp("ok", sent, failed)


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as err:
        print(f"{datetime.now(timezone.utc).isoformat()} failed: {err} {err.stderr}", file=sys.stderr)
        stamp("failed", 0, 0)
        sys.exit(1)
