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

# The official image's variables, on the first run on a new volume; a second
# run with another password changes nothing.
# The passwords hold quotes, spaces and a backslash: the daemon quotes them
# in the statements.
root1="env 'root' \"1\" \\ ;"
app1="env 'app' \\\" 1"
root2="env-root-2"
ENV=("MYSQL_ROOT_PASSWORD=${root1}" MYSQL_DATABASE=shop MYSQL_USER=app "MYSQL_PASSWORD=${app1}")
ENV_AGAIN=("MYSQL_ROOT_PASSWORD=${root2}")
ENV_SECRETS="MYSQL_ROOT_PASSWORD MYSQL_PASSWORD"
env_ready() { expect "$(mysql_client root "${root1}" -e 'select 1')" 1; }
env_exercise() {
	expect "$(mysql_client app "${app1}" -e 'select current_user(), database()' shop)" "app@%	shop" "the new user and database"
	if sql 'select 1' >/dev/null 2>&1; then echo "root/root still logs in" >&2; return 1; fi
	mysql_client app "${app1}" -e "create table shop.made (v varchar(64)); insert into shop.made values ('by the first run')" >/dev/null
}
env_again() {
	expect "$(mysql_client app "${app1}" -e 'select v from shop.made')" "by the first run" "the data of the first run"
	if mysql_client root "${root2}" -e 'select 1' >/dev/null 2>&1; then echo "a second run changed the password" >&2; return 1; fi
}
ENV_REFUSED=($'MYSQL_ROOT_PASSWORD=two\nlines')
