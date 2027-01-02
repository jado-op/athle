#!/bin/sh
# The tests that need a real Postgres (locks, foreign keys, races): everything test/ can't show with its fakes.
# Starts a throwaway database in memory on a free local port, migrates it, runs test-db/*.test.js, removes it.
#
#   npm run test:db            needs Docker; never touches another database
set -eu
cd "$(dirname "$0")/.."
name="athle-test-db-$$"
docker run -d --rm --name "$name" --tmpfs /var/lib/postgresql/data -e POSTGRES_PASSWORD=test -e POSTGRES_DB=test \
  -p 127.0.0.1::5432 postgres:16-alpine >/dev/null
trap 'docker rm -f "$name" >/dev/null 2>&1' EXIT
trap 'exit 130' INT; trap 'exit 143' TERM
port=$(docker port "$name" 5432/tcp | sed 's/.*://')
# The image starts once for its own setup and once for real; only the second one listens on TCP.
for _ in $(seq 60); do docker exec "$name" pg_isready -q -h 127.0.0.1 -U postgres && break; sleep 0.5; done
export DATABASE_URL="postgresql://postgres:test@127.0.0.1:$port/test?schema=public" ATHLE_TEST_DB=throwaway
npx prisma migrate deploy >/dev/null
node --test --test-timeout=60000 "$@" test-db/*.test.js
