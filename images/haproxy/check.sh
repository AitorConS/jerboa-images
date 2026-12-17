# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
ready() { http 8404 /stats >/dev/null; }
exercise() {
	expect "$(http 80 /)" "HAProxy on Jerboa" "the default response"
	[ "$(http_status 80 /anything-else)" = 503 ]
	expect "$(http 8404 /stats)" "HAProxy version ${VERSION}" "the stats page"
	expect "$(http 8404 /metrics)" "haproxy_process_build_info{version=\"${VERSION}" "the metrics"
}

# haproxy.cfg rendered from the environment.
ENV=(HAPROXY_MAXCONN=123 HAPROXY_TIMEOUT_CLIENT=7s)
env_exercise() {
	expect "$(http 80 /)" "HAProxy on Jerboa" "the default response"
	expect "$(http 8404 /metrics)" "haproxy_process_max_connections 123" "maxconn"
}
# What would add arguments, a comment or another line.
ENV_REFUSED=(
	'HAPROXY_MAXCONN=10 # x'
	'HAPROXY_TIMEOUT_CLIENT="7s"'
	$'HAPROXY_TIMEOUT_SERVER=30s\nlisten x'
)
