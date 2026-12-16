#!/bin/sh
# Match check.yml and backend/package.json without changing the user's default Node.
set -eu
if ! node -e 'process.exit(process.versions.node.split(".")[0]==="20"?0:1)' 2>/dev/null; then
  if command -v brew >/dev/null 2>&1 && prefix=$(brew --prefix node@20 2>/dev/null); then
    export PATH="$prefix/bin:$PATH"
  fi
fi
if ! node -e 'process.exit(process.versions.node.split(".")[0]==="20"?0:1)' 2>/dev/null; then
  echo "Node 20 required for CI parity. Select it with your version manager or use the Linux checks." >&2
  exit 1
fi
exec "$@"
