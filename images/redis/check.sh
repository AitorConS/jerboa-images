# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
ready() { expect "$(resp 6379 PING)" "+PONG"; }
exercise() {
	expect "$(resp 6379 'SET greeting hello' 'GET greeting')" $'+OK\r\n$5\r\nhello'
	expect "$(resp 6379 'INCR counter' 'INCRBY counter 41')" ':42'
	expect "$(resp 6379 'RPUSH list a b c' 'LRANGE list 0 -1')" $'*3\r\n$1\r\na\r\n$1\r\nb\r\n$1\r\nc'
	expect "$(resp 6379 'HSET user name jerboa' 'HGET user name')" $'$6\r\njerboa'
	expect "$(resp 6379 'SET temp x EX 100' 'TTL temp')" ':100'
	expect "$(resp 6379 'DEL greeting' 'EXISTS greeting')" ':0'
	expect "$(resp 6379 'INFO server')" "redis_version:${VERSION}"
}

# redis.conf rendered from the environment: a password (with spaces, a
# single quote, a # and a $) and a memory limit.
ENV=("REDIS_PASSWORD=env redis'pw #1 \$HOME" REDIS_MAXMEMORY=64mb REDIS_MAXMEMORY_POLICY=allkeys-lru)
ENV_SECRETS="REDIS_PASSWORD"
# The inline protocol reads "..." as one argument, as redis.conf does.
# shellcheck disable=SC2016 # $HOME is part of the password
auth='AUTH "env redis'"'"'pw #1 $HOME"'
env_ready() { expect "$(resp 6379 "${auth}" PING)" "+PONG"; }
env_exercise() {
	expect "$(resp 6379 PING)" "-NOAUTH" "the password required"
	expect "$(resp 6379 'AUTH "env redis"' PING)" "-WRONGPASS" "only the whole password"
	expect "$(resp 6379 "${auth}" 'CONFIG GET maxmemory')" "67108864" "maxmemory"
	expect "$(resp 6379 "${auth}" 'CONFIG GET maxmemory-policy')" "allkeys-lru" "maxmemory-policy"
}
# What would end the quoted requirepass (and make redis print the line), add
# arguments, or another directive.
ENV_REFUSED=(
	'REDIS_PASSWORD=p w"x'
	'REDIS_PASSWORD=back\slash'
	$'REDIS_PASSWORD=two\nlines'
	'REDIS_MAXMEMORY=64mb requirepass x'
	'REDIS_MAXMEMORY_POLICY=allkeys-lru"'
)
