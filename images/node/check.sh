check_base() {
	local app="${STATE}/node-app"
	mkdir -p "${app}"
	cat > "${app}/index.js" <<'EOF'
const http = require('http');
const crypto = require('crypto');
const digest = crypto.createHash('sha256').update('jerboa-node').digest('hex').slice(0, 12);
const server = http.createServer((req, res) => {
  res.writeHead(200, {'Content-Type': 'application/json'});
  res.end(JSON.stringify({node: process.version, sha: digest}));
});
server.listen(8080, '0.0.0.0', () => console.log('NODE_READY'));
EOF
	cat > "${app}/unikernel.toml" <<EOF
from = "${ref}"

[build]
lang = "node"
entrypoint = "index.js"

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
	expect "${body}" "\"node\":\"v${VERSION}" "node HTTP response"
	remove
}
