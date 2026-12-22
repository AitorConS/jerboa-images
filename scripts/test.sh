#!/usr/bin/env bash
# Tests images/<name> at one of its versions (the newest by default) on this
# host's platform, with images/<name>/check.sh:
#   - For base runtime images (BASE_IMAGE=1): runs check_base, which builds a
#     real sample app on top of the image with `from = "${ref}"` and runs it.
#   - For service images:
#     1. boots it on a network, publishes its PORTS on 127.0.0.1 and waits for
#        ready (up to 120 seconds);
#     2. runs exercise: the image's real work, through its own protocol;
#     3. stops it, which must succeed;
#     4. when image.env sets DATA (a directory), boots it with a new volume
#        there (seeded from the image itself with --seed-image when DATA_SEED
#        is set), runs write_data, waits FLUSH_WAIT seconds (15 by default),
#        ends the VM with jerboa stop --force, and runs read_data in a new VM
#        on the same volume: what was written must still be there;
#     5. when check.sh defines env_exercise: boots it with ENV and verifies
#        template/init configuration and that ENV_SECRETS never leak;
#     6. fails if the guest's console shows a crash, panic, failed fork or
#        unimplemented syscall (except patterns in console-allow).
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/lib.sh
load_image "$1" "${2:-}"
. scripts/checks.sh
# shellcheck disable=SC1090
. "${dir}/check.sh"

case "$(uname -m)" in
x86_64) platform=linux/amd64 ;;
aarch64 | arm64) platform=linux/arm64 ;;
*) echo "unsupported host $(uname -m)" >&2; exit 1 ;;
esac
case " ${PLATFORMS} " in
*" ${platform} "*) ;;
*) echo "${name} is not built for ${platform}: nothing to test"; exit 0 ;;
esac
ref="$(local_ref "${platform}")"
vm="test-${name}"
volume="test-${name}-data"
logs="$(mktemp)"
STATE="$(mktemp -d)"
export STATE vm ref platform
base_port="${TEST_PORT_BASE:-18000}"

publish=()
i=0
for p in ${PORTS:-}; do
	guest="${p%/*}" proto=tcp
	[ "${guest}" = "${p}" ] || proto="${p#*/}"
	host_port=$((base_port + i))
	publish+=(-p "127.0.0.1:${host_port}:${guest}/${proto}")
	export "ADDR_${guest}=127.0.0.1:${host_port}"
	i=$((i + 1))
done

jerboa network inspect ci >/dev/null 2>&1 || jerboa network create ci >/dev/null

remove() {
	local i
	jerboa logs "${vm}" >> "${logs}" 2>/dev/null || true
	jerboa stop "${vm}" >/dev/null 2>&1 || true
	for i in $(seq 30); do
		jerboa rm "${vm}" >/dev/null 2>&1 && return 0
		jerboa ps 2>/dev/null | awk -v n="${vm}" '$2 == n' | grep -q . || return 0
		sleep 1
	done
	echo "could not remove ${vm}" >&2
	return 1
}
cleanup() {
	status=$?
	if [ "${status}" != 0 ]; then
		echo "--- console of ${vm} ---"
		jerboa logs "${vm}" 2>/dev/null | tail -n 80 || tail -n 80 "${logs}"
	fi
	remove || true
	jerboa volume rm "${volume}" >/dev/null 2>&1 || true
	jerboa rmi "test-app-${name}:latest" >/dev/null 2>&1 || true
	rm -rf "${logs}" "${STATE}"
	exit "${status}"
}
trap cleanup EXIT

boot() {
	remove || true
	jerboa run "${ref}" --name "${vm}" --network ci "${publish[@]}" "$@"
	local start=${SECONDS} ready_fn="${READY_FN:-ready}"
	until "${ready_fn}" >/dev/null 2>&1; do
		if [ $((SECONDS - start)) -ge 120 ]; then
			echo "${ref} was not ready within 120 seconds" >&2
			"${ready_fn}" || true
			return 1
		fi
		if ! jerboa ps | awk -v n="${vm}" '$2 == n' | grep -q running; then
			echo "${ref} stopped while starting" >&2
			return 1
		fi
		sleep 1
	done
	echo "ready after $((SECONDS - start))s"
}

new_volume() {
	remove || true
	jerboa volume rm "${volume}" >/dev/null 2>&1 || true
	if [ -n "${DATA_SEED:-}" ]; then
		jerboa volume create "${volume}" --size "${DATA_SIZE:-1G}" \
			--seed-image "${ref}" --src "${DATA}" >/dev/null
	else
		jerboa volume create "${volume}" --size "${DATA_SIZE:-1G}" >/dev/null
	fi
}

no_secrets() {
	local name kv shown
	shown="$(jerboa inspect "${vm}"; jerboa logs "${vm}" 2>&1)"
	for name in ${ENV_SECRETS:-}; do
		for kv in "${ENV[@]}" ${ENV_AGAIN[@]+"${ENV_AGAIN[@]}"}; do
			[ "${kv%%=*}" = "${name}" ] || continue
			case "${shown}" in
			*"${kv#*=}"*) echo "the value of ${name} shows in jerboa inspect or the console" >&2; return 1 ;;
			esac
		done
	done
}

if [ "${BASE_IMAGE:-0}" = 1 ]; then
	echo "::group::build and run sample app on top of ${ref}"
	check_base
	echo "base image check passed"
	echo "::endgroup::"
else
	echo "::group::boot and exercise ${ref}"
	boot
	exercise
	echo "exercise passed"
	echo "::endgroup::"

	echo "::group::stop ${ref}"
	jerboa stop "${vm}"
	jerboa logs "${vm}" >> "${logs}" 2>/dev/null || true
	jerboa rm "${vm}" >/dev/null
	echo "::endgroup::"

	if [ -n "${DATA:-}" ]; then
		echo "::group::data in ${DATA} survives a new VM"
		new_volume
		boot -v "${volume}:${DATA}"
		write_data
		sleep "${FLUSH_WAIT:-15}"
		jerboa stop --force "${vm}"
		boot -v "${volume}:${DATA}"
		read_data
		echo "data survived"
		echo "::endgroup::"
	fi
	if declare -F env_exercise >/dev/null; then
		echo "::group::configuration from the environment"
		volume_args=() env_args=() again_args=()
		if [ -n "${DATA:-}" ]; then
			new_volume
			volume_args=(-v "${volume}:${DATA}")
		fi
		for kv in "${ENV[@]}"; do env_args+=(-e "${kv}"); done
		for kv in ${ENV_AGAIN[@]+"${ENV_AGAIN[@]}"}; do again_args+=(-e "${kv}"); done
		READY_FN=ready
		! declare -F env_ready >/dev/null || READY_FN=env_ready
		READY_FN="${READY_FN}" boot ${volume_args[@]+"${volume_args[@]}"} "${env_args[@]}"
		env_exercise
		no_secrets
		if declare -F env_again >/dev/null; then
			jerboa stop "${vm}" >/dev/null
			READY_FN="${READY_FN}" boot ${volume_args[@]+"${volume_args[@]}"} ${again_args[@]+"${again_args[@]}"}
			env_again
			no_secrets
		fi
		echo "configuration from the environment passed"
		echo "::endgroup::"
	fi
	remove
fi

allow="$(mktemp)"
cat "${dir}/console-allow" "${dir}/console-allow.$(arch_of "${platform}")" 2>/dev/null |
	grep -vE '^[[:space:]]*(#|$)' > "${allow}" || true
if [ -s "${allow}" ]; then
	grep -vEf "${allow}" "${logs}" > "${logs}.checked" || true
	mv "${logs}.checked" "${logs}"
fi
rm -f "${allow}"
if grep -nE 'signal (4|6|7|8|11) received|kernel panic|page fault in kernel|fork failed|popen failure|unimplemented (syscall|system call)|core dump' "${logs}"; then
	echo "the console of ${ref} shows a crash or an unsupported call" >&2
	exit 1
fi
echo "${ref} passed"
