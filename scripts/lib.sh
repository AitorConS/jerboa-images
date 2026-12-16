# Shared by the scripts: reads images/<name>/image.env.
set -euo pipefail

NAMESPACE="${NAMESPACE:-jerboa}"
REGISTRY="${REGISTRY:-registry.jerboa.dev}"
CDN="${CDN:-https://cdn.registry.jerboa.dev}"

# load_image <name> [version]: reads images/<name>/image.env and selects one
# of its VERSIONS (the first, the newest, when none is given). Sets name,
# dir, VERSION and the variables of image.env.
load_image() {
	name="$1"
	dir="images/${name}"
	[ -f "${dir}/image.env" ] || { echo "no image ${name}" >&2; exit 1; }
	# shellcheck disable=SC1090,SC1091
	. "${dir}/image.env"
	: "${VERSIONS:?}" "${PLATFORMS:?}" "${DESCRIPTION:?}" "${CATEGORIES:?}" "${PORTS:?}"
	# The hub's category slugs (src/categories.ts in jerboa-registry), at most 3.
	local c n=0
	for c in ${CATEGORIES//,/ }; do
		n=$((n + 1))
		case "${c}" in
		databases | web-servers | networking | languages | message-queues | monitoring | security | machine-learning | developer-tools | examples) ;;
		*) echo "${name}: unknown category ${c} (CATEGORIES=${CATEGORIES})" >&2; exit 1 ;;
		esac
	done
	[ "${n}" -ge 1 ] && [ "${n}" -le 3 ] || { echo "${name}: CATEGORIES needs 1 to 3 slugs" >&2; exit 1; }
	VERSION="${2:-${VERSIONS%% *}}"
	case " ${VERSIONS} " in
	*" ${VERSION} "*) ;;
	*) echo "${name} has no version ${VERSION} (VERSIONS=${VERSIONS})" >&2; exit 1 ;;
	esac
}

arch_of() { echo "${1#linux/}"; }

# The local name of the image built for a platform.
local_ref() { echo "${name}:${VERSION}-$(arch_of "$1")"; }

# The unikernel.toml of the selected version: unikernel.<major.minor>.toml or
# unikernel.<major>.toml when the image has one for that line, otherwise
# unikernel.toml. @VERSION@ in it is replaced by the version, and
# @PACKAGE_VERSION@ by the version of its package: the version, with
# -<PACKAGE_REVISION> when image.env sets one (a package rebuilt from the same
# upstream release).
unikernel_toml() {
	local minor="${VERSION%.*}" major="${VERSION%%.*}" src="${dir}/unikernel.toml" out
	if [ -f "${dir}/unikernel.${minor}.toml" ]; then
		src="${dir}/unikernel.${minor}.toml"
	elif [ -f "${dir}/unikernel.${major}.toml" ]; then
		src="${dir}/unikernel.${major}.toml"
	fi
	out="${TMPDIR:-/tmp}/unikernel-${name}-${VERSION}.toml"
	sed -e "s/@PACKAGE_VERSION@/${VERSION}${PACKAGE_REVISION:+-${PACKAGE_REVISION}}/g" -e "s/@VERSION@/${VERSION}/g" "${src}" > "${out}"
	echo "${out}"
}

# The tags that name the selected version besides <version> itself: its
# minor line and its major line when it is the newest of them in VERSIONS
# (VERSIONS lists the newest first), and latest for the first version.
alias_tags() {
	local v minor major seen_minor=" " seen_major=" " tags=()
	for v in ${VERSIONS}; do
		minor="${v%.*}" major="${v%%.*}"
		if [ "${v}" = "${VERSION}" ]; then
			[ "${v}" != "${VERSIONS%% *}" ] || tags+=(latest)
			case "${seen_minor}" in *" ${minor} "*) ;; *) [ "${minor}" = "${v}" ] || tags+=("${minor}") ;; esac
			case "${seen_major}" in *" ${major} "*) ;; *) [ "${major}" = 0 ] || [ "${major}" = "${minor}" ] || tags+=("${major}") ;; esac
		fi
		seen_minor+="${minor} " seen_major+="${major} "
	done
	echo "${tags[@]}"
}

# require_templates <unikernel.toml>: a recipe with [templates] or [init]
# needs Jerboa 0.1.2 or later, CLI and daemon. Jerboa 0.1.1 builds it without
# a word and leaves ${VARIABLES} unrendered in the configuration files.
TEMPLATES_MIN_JERBOA=0.1.2
require_templates() {
	grep -qE '^[[:space:]]*\[(templates|init)\]' "$1" || return 0
	local out cli daemon v
	out="$(jerboa version 2>/dev/null)" || true
	cli="$(awk '/^jerboa CLI:/ {print $NF}' <<<"${out}")"
	daemon="$(awk '/^daemon:/ {print $NF; exit}' <<<"${out}")"
	for v in "${cli}" "${daemon}"; do
		v="${v#v}"
		if [ -z "${v}" ] || [ "$(printf '%s\n%s\n' "${TEMPLATES_MIN_JERBOA}" "${v}" | sort -V | head -n1)" != "${TEMPLATES_MIN_JERBOA}" ]; then
			echo "::error::${name} uses [templates] or [init], which need Jerboa ${TEMPLATES_MIN_JERBOA} or later (CLI ${cli:-unknown}, daemon ${daemon:-unknown}): set JERBOA_RELEASE" >&2
			exit 1
		fi
	done
}
