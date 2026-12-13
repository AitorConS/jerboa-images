# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
# mysql on the host when there is one; otherwise the official image's, of the
# same line, on the host's network (Docker on Linux: Docker Desktop's
# containers do not reach the host's 127.0.0.1).
mysql_client() {
	local user="$1" password="$2"
	shift 2
	if command -v mysql >/dev/null 2>&1; then
		mysql --protocol=TCP -h "${ADDR_3306%:*}" -P "${ADDR_3306##*:}" -u "${user}" -p"${password}" -N -B "$@" 2>/dev/null
	else
		docker run --rm --network host "mysql:${VERSION%.*}" \
			mysql -h "${ADDR_3306%:*}" -P "${ADDR_3306##*:}" -u "${user}" -p"${password}" -N -B "$@" 2>/dev/null
	fi
}
mysql_as() { mysql_client root "$@"; }
sql() { mysql_as root -e "$1"; }
ready() { expect "$(sql 'select 1')" 1; }
exercise() {
	expect "$(sql 'select version()')" "${VERSION}" "the version"
	expect "$(sql 'select current_user()')" "root@%" "the account"
	if mysql_as wrong -e 'select 1' >/dev/null; then echo "a wrong password was accepted" >&2; return 1; fi
	# A new server made its own TLS certificate: the client's connection is
	# encrypted.
	expect "$(sql "show session status like 'Ssl_cipher'")" "TLS" "TLS"
	sql "create database app; create table app.t (id int auto_increment primary key, v varchar(64)) engine=InnoDB" >/dev/null
	sql "insert into app.t (v) values ('a'), ('b'), ('c')" >/dev/null
	expect "$(sql 'select count(*) from app.t')" 3 "the rows"
	sql "create user 'app'@'%' identified by 'secret'; grant all on app.* to 'app'@'%'" >/dev/null
	expect "$(mysql_client app secret -e 'select count(*) from app.t')" 3 "a new user's login"
	expect "$(sql "select @@innodb_use_native_aio, @@datadir")" "/var/lib/mysql/" "the configuration"
}
write_data() { sql "create database kept; create table kept.t (v varchar(64)); insert into kept.t values ('across VMs')" >/dev/null; }
read_data() { expect "$(sql 'select v from kept.t')" "across VMs" "the row from before the new VM"; }
