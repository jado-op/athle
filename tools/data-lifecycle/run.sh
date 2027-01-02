#!/bin/sh
# The simulation against the server code that is live (origin/master), not the one in this checkout.
#   tools/data-lifecycle/run.sh [ref]          HISTORIES=2000 for a longer run
# Needs git and backend/node_modules (npm ci in backend/), here or in NODE_MODULES.
set -eu
REPO=$(cd "$(dirname "$0")/../.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
git -C "$REPO" archive "${1:-origin/master}" backend | tar -x -C "$TMP"
ln -s "${NODE_MODULES:-$REPO/backend/node_modules}" "$TMP/backend/node_modules"
ATHLE_BACKEND="$TMP/backend" node --test "$REPO/tools/data-lifecycle/lifecycle.test.mjs"
