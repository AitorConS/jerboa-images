# Minimal BSON/OP_MSG wire-protocol helper in Python stdlib (no pymongo needed).
mongo_cmd() {
	python3 - "$(addr 27017)" "$1" "$2" <<'PY'
import socket, struct, sys

host, port = sys.argv[1].rsplit(":", 1)
db, op = sys.argv[2], sys.argv[3]

def cstr(s):
    return s.encode("utf-8") + b"\x00"

def bson_str(k, v):
    vb = v.encode("utf-8") + b"\x00"
    return b"\x02" + cstr(k) + struct.pack("<i", len(vb)) + vb

def bson_int32(k, v):
    return b"\x10" + cstr(k) + struct.pack("<i", v)

def bson_doc(fields):
    body = b"".join(fields) + b"\x00"
    return struct.pack("<i", len(body) + 4) + body

def bson_arr(k, docs):
    fields = [b"\x03" + cstr(str(i)) + d for i, d in enumerate(docs)]
    return b"\x04" + cstr(k) + bson_doc(fields)

if op == "ping":
    doc = bson_doc([bson_int32("ping", 1), bson_str("$db", db)])
elif op == "insert":
    item = bson_doc([bson_str("_id", "jerboa-1"), bson_str("val", "persisted-ok")])
    doc = bson_doc([bson_str("insert", "items"), bson_arr("documents", [item]), bson_str("$db", db)])
elif op == "find":
    doc = bson_doc([bson_str("find", "items"), bson_str("$db", db)])
else:
    raise SystemExit("unknown op")

# OP_MSG (opcode 2013): flags(0) + kind(0) + doc
payload = struct.pack("<I", 0) + b"\x00" + doc
header = struct.pack("<iiii", 16 + len(payload), 1, 0, 2013)
with socket.create_connection((host, int(port)), timeout=10) as s:
    s.settimeout(10)
    s.sendall(header + payload)
    hdr = b""
    while len(hdr) < 16:
        chunk = s.recv(16 - len(hdr))
        if not chunk:
            raise SystemExit("eof")
        hdr += chunk
    total_len = struct.unpack("<i", hdr[:4])[0]
    rem = b""
    while len(rem) < total_len - 16:
        chunk = s.recv(total_len - 16 - len(rem))
        if not chunk:
            break
        rem += chunk
print(rem.replace(b"\x00", b" ").decode("latin-1"))
PY
}

ready() {
	mongo_cmd admin ping | grep -q 'ok'
}

exercise() {
	local out
	out="$(mongo_cmd admin ping)"
	expect "${out}" "ok" "mongodb ping"
}

write_data() {
	local out
	out="$(mongo_cmd testdb insert)"
	expect "${out}" "ok" "mongodb insert"
}

read_data() {
	local out
	out="$(mongo_cmd testdb find)"
	expect "${out}" "persisted-ok" "mongodb find after restart"
}
