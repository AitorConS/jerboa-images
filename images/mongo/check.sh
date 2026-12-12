# Tests for scripts/test.sh (helpers in scripts/checks.sh).
# shellcheck shell=bash
# The official shell of the same line.
js() { docker run --rm --network host "mongo:${VERSION%.*}" mongosh --quiet "mongodb://${ADDR_27017}/app" --eval "$1"; }
ready() { expect "$(js 'db.runCommand({ping: 1}).ok')" 1; }
exercise() {
	expect "$(js 'db.version()')" "${VERSION}" "the version"
	js 'db.t.insertMany([{v: "a"}, {v: "b"}, {v: "c"}])' >/dev/null
	expect "$(js 'db.t.countDocuments()')" 3 "the documents"
	js 'db.t.createIndex({v: 1})' >/dev/null
	expect "$(js 'db.t.getIndexes().length')" 2 "the index"
	expect "$(js 'db.t.aggregate([{$group: {_id: null, n: {$sum: 1}}}]).toArray()[0].n')" 3 "an aggregation"
}
write_data() { js 'db.kept.insertOne({v: "across VMs"})' >/dev/null; }
read_data() { expect "$(js 'db.kept.findOne().v')" "across VMs" "the document from before the new VM"; }
