#!/usr/bin/env bash
# Tests images/<name> at one of its versions (the newest by default) on this
# host's platform, with images/<name>/check.sh:
#   1. boots it on a network, publishes its PORTS on 127.0.0.1 and waits for
#      ready (up to 120 seconds);
#   2. runs exercise: the image's real work, through its own protocol;
#   3. stops it, which must succeed;
#   4. when image.env sets DATA (a directory), boots it with a new volume
#      there (seeded from the package DATA_SEED names, at DATA, when the
#      program cannot initialize an empty one), runs write_data, waits FLUSH_WAIT seconds (15 by default; image.env
#      may set it), ends the VM with jerboa stop --force, without a guest
#      shutdown, and runs read_data in a new VM on the same volume: what was
#      written must still be there;
#   5. when check.sh defines env_exercise: boots it with ENV (an array of
#      KEY=VALUE that check.sh sets, passed as -e; on a new volume at DATA
#      when image.env sets DATA) and runs env_exercise, with env_ready, when
#      check.sh defines it, as the readiness check. The values of the
#      variables ENV_SECRETS names must not show in jerboa inspect or the
#      console. ENV_PORTS, when check.sh sets it, replaces PORTS for this
#      step (a variable that moves the port). When check.sh defines env_again, a new VM on the same volume
#      boots with ENV_AGAIN and env_again checks what the first one set: the
#      configuration of a data volume is made once;
#   6. when check.sh sets ENV_REFUSED (an array of KEY=VALUE, values a
#      variable's pattern or the line-break rule refuses: quotes, ";",
#      line breaks...): jerboa run with each one must fail before a VM
#      starts, naming the variable and never showing the value;
#   7. fails if the guest's console shows a crash: a fault signal, a kernel
#      panic, a failed fork or an unimplemented system call. Lines matching
#      images/<name>/console-allow, or console-allow.<arch> for this host's
#      platform (extended regular expressions, one per line; # starts a
#      comment), are left out: known, harmless gaps of the kernel.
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
# IMAGE_REF tests another image with this image's checks, e.g. a published
# one: IMAGE_REF=jerboa/redis:7.2.16 scripts/test.sh redis.
ref="${IMAGE_REF:-${ref}}"
vm="test-${name}"
volume="test-${name}-data"
logs="$(mktemp)"
# check.sh may keep state between write_data and read_data here, and read the
# console of the VM under test with jerboa logs "${vm}".
STATE="$(mktemp -d)"
export STATE vm ref platform
base_port="${TEST_PORT_BASE:-18000}"

# publish_ports <ports>: publishes each guest port (PORT or PORT/PROTO) on
# 127.0.0.1, from base_port up, and exports ADDR_<port> for check.sh.
publish_ports() {
	local p guest proto host_port i=0
	publish=()
	for p in $1; do
		guest="${p%/*}" proto=tcp
		[ "${guest}" = "${p}" ] || proto="${p#*/}"
		host_port=$((base_port + i))
		publish+=(-p "127.0.0.1:${host_port}:${guest}/${proto}")
		export "ADDR_${guest}=127.0.0.1:${host_port}"
		i=$((i + 1))
	done
}
publish_ports "${PORTS:-}"

jerboa network inspect ci >/dev/null 2>&1 || jerboa network create ci >/dev/null

# A stopping VM cannot be removed yet (a forced stop returns before the VM
# is gone on Linux): retry for a while.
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

# boot [run args...]: runs the image and waits for READY_FN (ready by
# default).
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

# new_volume: a new volume for DATA. A data directory the program cannot
# make itself (initdb cannot run in a unikernel) comes from its package, as
# the README says to do.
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

# no_secrets: the values of the variables ENV_SECRETS names, in ENV and
# ENV_AGAIN, are not in jerboa inspect or the console of the VM.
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
	# A forced stop ends the VM without a guest shutdown: only what the guest
	# has written back by then is on the volume. The test gives it FLUSH_WAIT
	# seconds first, so that data written by the program survives a crash.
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
	# ENV_PORTS: the guest ports the configuration moves the image to.
	[ -z "${ENV_PORTS:-}" ] || publish_ports "${ENV_PORTS}"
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
if [ -n "${ENV_REFUSED+x}" ]; then
	echo "::group::values the configuration cannot take are refused"
	for kv in "${ENV_REFUSED[@]}"; do
		remove || true
		name="${kv%%=*}"
		if out="$(jerboa run "${ref}" --name "${vm}" --network ci ${volume_args[@]+"${volume_args[@]}"} -e "${kv}" 2>&1)"; then
			echo "${name}: a value its pattern refuses started a VM" >&2
			exit 1
		fi
		case "${out}" in
		*"${kv#*=}"*) echo "${name}: the refusal shows the value" >&2; exit 1 ;;
		*"${name}"*) ;;
		*) echo "${name}: the refusal does not name the variable: ${out}" >&2; exit 1 ;;
		esac
		if [ -n "$(jerboa ps | awk -v n="${vm}" '$2 == n')" ]; then
			echo "${name}: a refused run left a VM" >&2
			exit 1
		fi
		echo "refused ${name}: ${out}"
	done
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
