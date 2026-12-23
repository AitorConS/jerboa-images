check_base() {
	local app="${STATE}/python-app"
	mkdir -p "${app}"
	cat > "${app}/main.py" <<'EOF'
import ctypes, json, ssl, zlib, sys
from http.server import HTTPServer, BaseHTTPRequestHandler

# Verify glibc 2.34+ compatibility symlinks required by manylinux_2_17 wheels.
for _lib in ("libpthread.so.0", "libdl.so.2", "librt.so.1"):
    ctypes.CDLL(_lib)

class H(BaseHTTPRequestHandler):
    def do_GET(self):
        payload = json.dumps({
            "python": sys.version.split()[0],
            "ssl": ssl.OPENSSL_VERSION,
            "crc": zlib.crc32(b"jerboa"),
        }).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)
    def log_message(self, *args):
        pass

HTTPServer(("0.0.0.0", 8080), H).serve_forever()
EOF
	cat > "${app}/unikernel.toml" <<EOF
from = "${ref}"

[build]
lang = "python"
entrypoint = "main.py"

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
	expect "${body}" "\"python\": \"${VERSION}" "python HTTP response"
	remove
}
