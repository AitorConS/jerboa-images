check_base() {
	local app="${STATE}/ruby-app"
	mkdir -p "${app}"
	cat > "${app}/app.rb" <<'EOF'
require 'socket'
require 'json'

server = TCPServer.new('0.0.0.0', 8080)
loop do
  client = server.accept
  client.gets
  body = JSON.generate({ ruby: RUBY_VERSION })
  client.write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
  client.close
end
EOF
	cat > "${app}/unikernel.toml" <<EOF
from = "${ref}"

[[copy]]
src = "app.rb"
dst = "/app.rb"

[program]
args = ["/app.rb"]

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
	expect "${body}" "\"ruby\":\"${VERSION}" "ruby HTTP response"
	remove
}
