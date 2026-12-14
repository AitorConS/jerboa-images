# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
ready() { http 80 / >/dev/null; }
exercise() {
	expect "$(http 80 /)" "Welcome to nginx on Jerboa" "the default page"
	expect "$(curl -fsSI --max-time 10 "http://$(addr 80)/")" "Server: nginx/${VERSION}" "the Server header"
	[ "$(http_status 80 /missing)" = 404 ]
	expect "$(curl -fsSI --max-time 10 "http://$(addr 80)/index.html")" "Content-Type: text/html" "the content type"
}

# nginx.conf rendered from the environment: a 2 KiB body is over the limit set.
ENV=(NGINX_SERVER_NAME=example.test NGINX_CLIENT_MAX_BODY_SIZE=1k)
env_exercise() {
	expect "$(http 80 / -H 'Host: example.test')" "Welcome to nginx on Jerboa" "the page for the server name"
	expect "$(http_status 80 / -X POST --data-binary "$(head -c 2048 /dev/zero | tr '\0' x)")" 413 "the body size limit"
}
