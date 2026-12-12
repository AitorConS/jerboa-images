# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
# The official client of the same line, as root.
mysql_as() {
	local password="$1"
	shift
	docker run --rm --network host "mysql:${VERSION%.*}" \
		mysql -h "${ADDR_3306%:*}" -P "${ADDR_3306##*:}" -u root -p"${password}" -N -B "$@" 2>/dev/null
}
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
	expect "$(docker run --rm --network host "mysql:${VERSION%.*}" mysql -h "${ADDR_3306%:*}" -P "${ADDR_3306##*:}" \
		-u app -psecret -N -B -e 'select count(*) from app.t' 2>/dev/null)" 3 "a new user's login"
	expect "$(sql "select @@innodb_use_native_aio, @@datadir")" "/var/lib/mysql/" "the configuration"
}
write_data() { sql "create database kept; create table kept.t (v varchar(64)); insert into kept.t values ('across VMs')" >/dev/null; }
read_data() { expect "$(sql 'select v from kept.t')" "across VMs" "the row from before the new VM"; }
