# Shared by the scripts: reads images/<name>/image.env.
set -euo pipefail

NAMESPACE="${NAMESPACE:-jerboa}"
REGISTRY="${REGISTRY:-registry.jerboa.dev}"
CDN="${CDN:-https://cdn.registry.jerboa.dev}"
ARTIFACT_INDEX_URL="${ARTIFACT_INDEX_URL:-https://github.com/JerboaVM/jerboa/releases/download/pkg-index/packages.json}"

# load_image <name> [version]: reads images/<name>/image.env and selects one
# of its VERSIONS (the first, the newest, when none is given). Sets name,
# dir, VERSION and the variables of image.env.
load_image() {
	name="$1"
	dir="images/${name}"
	[ -f "${dir}/image.env" ] || { echo "no image ${name}" >&2; exit 1; }
	# shellcheck disable=SC1090,SC1091
	. "${dir}/image.env"
	: "${VERSIONS:?}" "${PLATFORMS:?}" "${DESCRIPTION:?}" "${CATEGORIES:?}"
	[ "${BASE_IMAGE:-0}" = 1 ] || : "${PORTS:?}"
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
# @PACKAGE_VERSION@ by the version of its upstream build artifact: the version,
# with -<PACKAGE_REVISION> when image.env sets one.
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

# fetch_artifact_rootfs <artifact_name> <artifact_version> <platform> <dst_dir>:
# downloads the prebuilt rootfs archive for (name, version, platform) from the
# CI build artifact index, verifies its SHA-256 digest, and unpacks it into
# dst_dir so `jerboa build` can copy it into a raw image via [[copy]].
fetch_artifact_rootfs() {
	local art_name="$1" art_ver="$2" platform="$3" dst="$4"
	local cache="${TMPDIR:-/tmp}/jerboa-artifacts-cache"
	local index="${cache}/packages.json"
	mkdir -p "${cache}" "${dst}"
	if [ ! -s "${index}" ]; then
		curl -fsSL --retry 3 -o "${index}.tmp" "${ARTIFACT_INDEX_URL}"
		mv "${index}.tmp" "${index}"
	fi
	local meta url sha
	meta="$(python3 - "${index}" "${art_name}" "${art_ver}" "${platform}" <<'PY'
import json, sys
idx, name, ver, plat = sys.argv[1:]
d = json.load(open(idx))
entries = d.get("packages", {}).get(name, [])
for e in entries:
    if e.get("version") == ver and e.get("platform") == plat:
        print(e["url"])
        print(e["sha256"])
        sys.exit(0)
sys.exit(f"artifact not found in index: {name}:{ver} ({plat})")
PY
)"
	url="$(printf '%s\n' "${meta}" | sed -n '1p')"
	sha="$(printf '%s\n' "${meta}" | sed -n '2p')"
	local tgz="${cache}/${art_name}-${art_ver}-$(arch_of "${platform}").tar.gz"
	if [ ! -f "${tgz}" ] || [ "$(shasum -a 256 "${tgz}" 2>/dev/null | awk '{print $1}' || sha256sum "${tgz}" | awk '{print $1}')" != "${sha}" ]; then
		curl -fsSL --retry 3 -o "${tgz}.tmp" "${url}"
		local got
		got="$(shasum -a 256 "${tgz}.tmp" 2>/dev/null | awk '{print $1}' || sha256sum "${tgz}.tmp" | awk '{print $1}')"
		if [ "${got}" != "${sha}" ]; then
			rm -f "${tgz}.tmp"
			echo "SHA-256 mismatch for ${url}: got ${got}, want ${sha}" >&2
			exit 1
		fi
		mv "${tgz}.tmp" "${tgz}"
	fi
	tar -xzf "${tgz}" -C "${dst}"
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
