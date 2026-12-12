# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
# The official client of the same major version, as the default user.
psql_as() {
	local password="$1"
	shift
	docker run --rm --network host -e PGPASSWORD="${password}" "postgres:${VERSION%%.*}" \
		psql -X -A -t -v ON_ERROR_STOP=1 -h "${ADDR_5432%:*}" -p "${ADDR_5432##*:}" -U postgres -d postgres "$@"
}
sql() { psql_as postgres -c "$1"; }
ready() { expect "$(sql 'select 1')" 1; }
exercise() {
	expect "$(sql 'show server_version')" "${VERSION}" "the version"
	expect "$(sql 'select current_user')" postgres "the superuser"
	if psql_as wrong -c 'select 1' >/dev/null 2>&1; then echo "a wrong password was accepted" >&2; return 1; fi
	sql 'create table t (id serial primary key, v text)' >/dev/null
	sql "insert into t (v) select 'row ' || g from generate_series(1, 1000) g" >/dev/null
	expect "$(sql 'select count(*) from t')" 1000 "the rows"
	# Connections in parallel: each is a backend process of its own.
	local i
	for i in 1 2 3 4; do sql "insert into t (v) values ('parallel $i')" >/dev/null & done
	wait
	expect "$(sql "select count(*) from t where v like 'parallel %'")" 4 "the parallel inserts"
	expect "$(sql 'select count(*) from pg_stat_activity where backend_type = $$autovacuum launcher$$')" 1 "the autovacuum launcher"
	sql "create user app password 'secret'" >/dev/null
	expect "$(docker run --rm --network host -e PGPASSWORD=secret "postgres:${VERSION%%.*}" \
		psql -X -A -t -h "${ADDR_5432%:*}" -p "${ADDR_5432##*:}" -U app -d postgres -c 'select current_user')" app "a new user's login"
}
write_data() { sql "create table kept (v text); insert into kept values ('across VMs')" >/dev/null; }
read_data() { expect "$(sql 'select v from kept')" "across VMs" "the row from before the new VM"; }
