check_base() {
	local app="${STATE}/php-app"
	mkdir -p "${app}/public"
	cat > "${app}/public/index.php" <<'EOF'
<?php
header('Content-Type: application/json');
echo json_encode(['php' => PHP_VERSION, 'openssl' => extension_loaded('openssl')]);
EOF
	cat > "${app}/unikernel.toml" <<EOF
from = "${ref}"

[[copy]]
src = "public"
dst = "/app"

[program]
args = ["-S", "0.0.0.0:8080", "-t", "/app"]

[run]
memory = "256M"
ports = ["8080:8080"]
EOF
	jerboa build "${app}" --platform "${platform}" --name "test-app-${name}" --tag latest
	local port="${TEST_PORT_BASE:-18000}"
	remove || true
	jerboa run "test-app-${name}:latest" --name "${vm}" --network ci -p "127.0.0.1:${port}:8080/tcp"
	wait_for 60 curl -fsS "http://127.0.0.1:${port}/"
	local body
	body="$(curl -fsS "http://127.0.0.1:${port}/")"
	expect "${body}" "\"php\":\"${VERSION}" "php HTTP response"
	remove
}
