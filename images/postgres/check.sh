# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
# psql on the host when there is one; otherwise the official image's, of the
# same major version, on the host's network (Docker on Linux: Docker Desktop's
# containers do not reach the host's 127.0.0.1).
psql_client() {
	local user="$1" password="$2"
	shift 2
	if command -v psql >/dev/null 2>&1; then
		PGPASSWORD="${password}" psql -X -A -t -v ON_ERROR_STOP=1 \
			-h "${ADDR_5432%:*}" -p "${ADDR_5432##*:}" -U "${user}" -d postgres "$@"
	else
		docker run --rm --network host -e PGPASSWORD="${password}" "postgres:${VERSION%%.*}" \
			psql -X -A -t -v ON_ERROR_STOP=1 -h "${ADDR_5432%:*}" -p "${ADDR_5432##*:}" -U "${user}" -d postgres "$@"
	fi
}
psql_as() { psql_client postgres "$@"; }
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
	expect "$(psql_client app secret -c 'select current_user')" app "a new user's login"
}
write_data() { sql "create table kept (v text); insert into kept values ('across VMs')" >/dev/null; }
read_data() { expect "$(sql 'select v from kept')" "across VMs" "the row from before the new VM"; }

# The official image's variables, on the first run on a new volume; a second
# run with another password changes nothing.
# The passwords hold quotes, spaces and a backslash: the daemon quotes them.
pw1="env 'secret' \"1\" \\ \$x;"
pw2="env 'secret' 2"
ENV=("POSTGRES_PASSWORD=${pw1}" POSTGRES_USER=app POSTGRES_DB=shop)
ENV_AGAIN=("POSTGRES_PASSWORD=${pw2}")
ENV_SECRETS="POSTGRES_PASSWORD"
app_sql() { psql_client app "${1}" -d shop -c "$2"; }
env_ready() { expect "$(app_sql "${pw1}" 'select 1')" 1; }
env_exercise() {
	expect "$(app_sql "${pw1}" 'select current_user, current_database()')" "app|shop" "the new user and database"
	expect "$(app_sql "${pw1}" "select rolsuper from pg_roles where rolname = 'app'")" t "a superuser"
	if sql 'select 1' >/dev/null 2>&1; then echo "postgres/postgres still logs in" >&2; return 1; fi
	app_sql "${pw1}" "create table made (v text); insert into made values ('by the first run')" >/dev/null
}
env_again() {
	expect "$(app_sql "${pw1}" 'select v from made')" "by the first run" "the data of the first run"
	if app_sql "${pw2}" 'select 1' >/dev/null 2>&1; then echo "a second run changed the password" >&2; return 1; fi
}
ENV_REFUSED=($'POSTGRES_PASSWORD=two\nlines')
