# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
ready() { expect "$(http 80 /)" "Welcome to Caddy on Jerboa"; }
exercise() {
	expect "$(http 80 /)" "Welcome to Caddy on Jerboa" "the default page"
	expect "$(curl -fsSI --max-time 10 "http://$(addr 80)/")" "Server: Caddy" "the Server header"
	[ "$(http_status 80 /missing)" = 404 ] || { echo "no 404 for a missing file" >&2; return 1; }
}
