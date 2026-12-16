#!/usr/bin/env python3
"""Host facts for the ATHLE admin panel's Server page, and the jobs the panel asks for.

Run by uptime.sh (root cron, every 5 minutes) with the health check's result:
  python3 /root/fitness/backend/deploy/ops-report.py <http code> <seconds>
Sends JSON to the API container (src/scripts/opsIngest.js). Never sends file contents, secrets,
addresses or athlete data: sizes, times, counts, states.
"""
import glob
import json
import os
import re
import subprocess
import sys
import time
from datetime import datetime, timezone

CONTAINER = "student-athlete-api-1"
REPO = "/root/fitness"
LOCK = "/root/.config/fitness-ops/ops-jobs.lock"


def run(cmd, timeout=20, stdin=None):
    try:
        r = subprocess.run(cmd, input=stdin, capture_output=True, text=True, timeout=timeout)
        return r.stdout if r.returncode == 0 else ""
    except Exception:
        return ""


EMAIL = re.compile(r"[^\s:/]+@[^\s/]+")


def clean(line):
    """Log lines without addresses or remote paths."""
    line = EMAIL.sub("…", line)
    return re.sub(r"→ \S+", "→ offsite", line)


def tail(path, n=5):
    try:
        with open(path, "rb") as f:
            f.seek(0, 2)
            size = f.tell()
            f.seek(max(0, size - 8192))
            lines = f.read().decode("utf8", "replace").splitlines()
        return [clean(l)[:200] for l in lines[-n:]]
    except OSError:
        return []


def mtime(path):
    try:
        return int(os.path.getmtime(path))
    except OSError:
        return None


def disk():
    out = run(["df", "-P", "-B1", "/", "/var/lib/docker"])
    seen, rows = set(), []
    for line in out.splitlines()[1:]:
        p = line.split()
        if len(p) >= 6 and p[0] not in seen:
            seen.add(p[0])
            rows.append({"mount": p[5], "size": int(p[1]), "used": int(p[2]), "free": int(p[3])})
    return rows


def containers():
    out = run(["docker", "ps", "-a", "--filter", "name=student-athlete", "--format", "{{.Names}}|{{.State}}|{{.Status}}|{{.Image}}"])
    rows = []
    for line in out.splitlines():
        name, state, status, image = (line.split("|") + ["", "", "", ""])[:4]
        info = run(["docker", "inspect", name, "--format", "{{.RestartCount}}|{{.Created}}|{{.State.StartedAt}}"]).strip().split("|")
        rows.append({"name": name, "state": state, "status": status, "image": image,
                     "restarts": int(info[0]) if info and info[0].isdigit() else None,
                     "created": info[1] if len(info) > 1 else None, "started": info[2] if len(info) > 2 else None})
    stats = run(["docker", "stats", "--no-stream", "--format", "{{.Name}}|{{.CPUPerc}}|{{.MemUsage}}"], timeout=30)
    for line in stats.splitlines():
        p = line.split("|")
        for c in rows:
            if c["name"] == p[0] and len(p) == 3:
                c["cpu"], c["mem"] = p[1], p[2]
    return rows


def backups():
    files = sorted(glob.glob("/root/backups/fitness/athleteos-*.gpg"), key=os.path.getmtime, reverse=True)[:20]
    remote = "blomp:" in run(["rclone", "listremotes", "--config", "/root/.config/fitness-backup/rclone.conf"])
    return {
        "files": [{"at": int(os.path.getmtime(f)), "size": os.path.getsize(f)} for f in files],
        "offsite": remote,
        "log": [l for l in tail("/var/log/fitness-backup.log", 6)],
        "restoreTest": tail("/var/log/fitness-restore-test.log", 4),
        "restoreTestAt": mtime("/var/log/fitness-restore-test.log"),
    }


def parent_mail():
    days = {}
    failed = 0
    last = None
    for line in tail("/var/log/fitness-parent-emails.log", 4000):
        m = re.match(r"(\d{4}-\d{2}-\d{2})T[\d:.]+\+00:00 sent (\w+)", line)
        if m:
            key = m.group(1)
            days.setdefault(key, {})
            days[key][m.group(2)] = days[key].get(m.group(2), 0) + 1
            last = m.group(1)
        elif "failed" in line or "Error" in line:
            failed += 1
    queue = run(["postqueue", "-p"]).strip().splitlines()
    qlen = 0
    if queue and "is empty" not in queue[-1]:
        m = re.search(r"in (\d+) Request", queue[-1])
        qlen = int(m.group(1)) if m else 0
    try:
        with open("/root/.config/fitness-ops/parent-emails.last") as f:
            last_run = json.load(f)
    except (OSError, ValueError):
        last_run = None
    return {"days": dict(sorted(days.items())[-14:]), "failedLines": failed, "lastSentDay": last, "queue": qlen, "lastRun": last_run}


def certs():
    rows = []
    for host in ["api.lejacob.dev", "athle.lejacob.dev", "athleteos.lejacob.dev"]:
        pem = run(["openssl", "s_client", "-servername", host, "-connect", "127.0.0.1:443"], stdin="", timeout=10)
        end = run(["openssl", "x509", "-noout", "-enddate", "-issuer"], stdin=pem, timeout=5)
        m = re.search(r"notAfter=(.+)", end)
        issuer = re.search(r"O ?= ?\"?([^,\n\"]+)", end)
        rows.append({"host": host, "notAfter": m.group(1).strip() if m else None, "issuer": issuer.group(1).strip() if issuer else None})
    return rows


def deployed():
    head = run(["git", "-C", REPO, "log", "-1", "--format=%H|%ct|%s"]).strip().split("|", 2)
    created = run(["docker", "inspect", CONTAINER, "--format", "{{.Created}}"]).strip()
    return {"commit": head[0] if head and head[0] else None, "commitAt": int(head[1]) if len(head) > 1 and head[1].isdigit() else None,
            "subject": head[2][:120] if len(head) > 2 else None, "containerCreated": created or None}


def cron():
    return {
        "uptime": int(time.time()),
        "parentEmails": mtime("/root/.config/fitness-ops/parent-emails.last") or mtime("/var/log/fitness-parent-emails.log"),
        "backup": mtime("/var/log/fitness-backup.log"),
        "restoreTest": mtime("/var/log/fitness-restore-test.log"),
    }


def ingest(payload):
    run(["docker", "exec", "-i", CONTAINER, "node", "src/scripts/opsIngest.js", "ingest"], stdin=json.dumps(payload), timeout=60)


JOBS = {
    # The website as on master: pull the deploy checkout, build, publish (website/deploy.sh tests Apache before a restart).
    "website-deploy": ["sh", "-c", f"cd {REPO} && git pull --ff-only 2>&1 && sh website/deploy.sh 2>&1"],
}


def jobs():
    if os.path.exists(LOCK) and time.time() - os.path.getmtime(LOCK) < 1800:
        return
    lines = run(["docker", "exec", CONTAINER, "node", "src/scripts/opsIngest.js", "jobs"], timeout=60).splitlines()
    for line in lines:
        try:
            job = json.loads(line)
        except ValueError:
            continue
        cmd = JOBS.get(job.get("kind"))
        if not cmd:
            continue
        open(LOCK, "w").close()
        try:
            r = subprocess.run(cmd, capture_output=True, text=True, timeout=900)
            status, out = ("done" if r.returncode == 0 else "failed"), (r.stdout + r.stderr)
        except subprocess.TimeoutExpired:
            status, out = "failed", "Stopped after 15 minutes."
        finally:
            os.remove(LOCK) if os.path.exists(LOCK) else None
        run(["docker", "exec", "-i", CONTAINER, "node", "src/scripts/opsIngest.js", "job-done", job["id"], status], stdin=out[-6000:], timeout=60)


def main():
    code = sys.argv[1] if len(sys.argv) > 1 else "000"
    secs = sys.argv[2] if len(sys.argv) > 2 else "0"
    try:
        ms = round(float(secs) * 1000)
    except ValueError:
        ms = None
    payload = {"uptime": {"code": int(code) if code.isdigit() else 0, "ms": ms}}
    minute = datetime.now(timezone.utc).minute
    # The full report every 15 minutes (certificates and stats are slower), the health check every time.
    if minute % 15 < 5:
        payload["host"] = {
            "at": int(time.time()), "disk": disk(), "containers": containers(), "backups": backups(),
            "parentMail": parent_mail(), "certs": certs(), "deployed": deployed(), "cron": cron(),
            "load": os.getloadavg(),
        }
    ingest(payload)
    jobs()


if __name__ == "__main__":
    main()
