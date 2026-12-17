# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
ready() { http 80 / >/dev/null; }
exercise() {
	expect "$(http 80 /)" "Welcome to nginx on Jerboa" "the default page"
	expect "$(curl -fsSI --max-time 10 "http://$(addr 80)/")" "Server: nginx/${VERSION}" "the Server header"
	[ "$(http_status 80 /missing)" = 404 ]
	expect "$(curl -fsSI --max-time 10 "http://$(addr 80)/index.html")" "Content-Type: text/html" "the content type"
}

# nginx.conf rendered from the environment: nginx moves to port 8080, answers
# for the server name, and a 2 KiB body is over the limit set.
ENV=(NGINX_PORT=8080 "NGINX_SERVER_NAME=example.test www.example.test" NGINX_CLIENT_MAX_BODY_SIZE=1k NGINX_WORKER_CONNECTIONS=64)
ENV_PORTS="8080"
env_ready() { http 8080 / >/dev/null; }
env_exercise() {
	expect "$(http 8080 / -H 'Host: example.test')" "Welcome to nginx on Jerboa" "the page on NGINX_PORT for the server name"
	expect "$(http 8080 / -H 'Host: www.example.test')" "Welcome to nginx on Jerboa" "the second server name"
	expect "$(http_status 8080 / -X POST --data-binary "$(head -c 2048 /dev/zero | tr '\0' x)")" 413 "the body size limit"
}
# What would add directives or end the file's syntax.
ENV_REFUSED=(
	'NGINX_SERVER_NAME=_; location /etc { root /; }'
	'NGINX_SERVER_NAME="x"'
	'NGINX_PORT=80 ssl'
	'NGINX_CLIENT_MAX_BODY_SIZE=1m;'
	$'NGINX_WORKER_CONNECTIONS=64\nuser root'
)
