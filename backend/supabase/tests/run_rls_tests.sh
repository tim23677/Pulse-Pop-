#!/usr/bin/env bash
# Applies the migrations to a throw-away local Postgres (with a stub of the Supabase auth schema) and runs the
# row level security tests, once for each default-privilege behaviour. Needs initdb/pg_ctl/psql (any recent
# Postgres server package). It never connects to a remote database.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
bin="$(ls -d /usr/lib/postgresql/*/bin 2>/dev/null | sort -V | tail -1 || true)"
[ -n "$bin" ] || bin="$(dirname "$(command -v initdb)")"
work="$(mktemp -d)"
as() { if [ "$(id -u)" = 0 ]; then runuser -u postgres -- "$@"; else "$@"; fi; }
stop() { as "$bin/pg_ctl" -D "$work/data" -m immediate stop >/dev/null 2>&1; rm -rf "$work"; }
trap stop EXIT
cp "$here"/*.sql "$here"/../migrations/*.sql "$work/"
chmod 755 "$work"
chmod 644 "$work"/*.sql
[ "$(id -u)" != 0 ] || chown postgres "$work"
cd "$work"
as "$bin/initdb" -D "$work/data" -A trust -U postgres >/dev/null
as "$bin/pg_ctl" -D "$work/data" -o "-k $work -c listen_addresses=''" -l "$work/log" -w start >/dev/null
sql() { as "$bin/psql" -X -q -v ON_ERROR_STOP=1 -h "$work" -U postgres "$@"; }
for variant in legacy explicit; do
  # Roles are cluster-wide: drop them between the two runs.
  sql -d postgres -c "drop database if exists t_legacy" -c "drop role if exists anon, authenticated, test_server" \
    -c "create database t_$variant"
  sql -d "t_$variant" -f stub_auth.sql -f "defaults_$variant.sql" -f 0001_init.sql -f 0002_score_verification.sql -f 0003_names_and_purchases.sql -f 0004_ranked_seeds.sql -f 0005_name_moderation.sql -f 0006_purchase_transfer.sql -f 0007_crash_reports.sql
  [ "$variant" = legacy ] || sql -d "t_$variant" -f server_grants.sql
  echo "== default privileges: $variant"
  sql -d "t_$variant" -o /dev/null -f rls_test.sql 2>&1 | sed -e 's/^psql:[^ ]* NOTICE:  //'
done
echo "RLS tests passed"
