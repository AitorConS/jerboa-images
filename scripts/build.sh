#!/usr/bin/env bash
# Builds images/<name> at one of its versions (the newest by default) for each
# of its platforms, as <name>:<version>-<arch>. Each platform's build context
# stages the verified upstream binary/runtime rootfs under rootfs/ with
# base/rootfs and images/<name>/rootfs overlaid on top, and builds a raw image
# via [[copy]] (no pkgs / pkg_source).
# BUILD_PLATFORMS builds only some of its platforms, for local work.
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/lib.sh
load_image "$1" "${2:-}"

toml="$(unikernel_toml)"
artifact_name="${ARTIFACT_NAME:-${name}}"
artifact_version="${VERSION}${PACKAGE_REVISION:+-${PACKAGE_REVISION}}"

for platform in ${BUILD_PLATFORMS:-${PLATFORMS}}; do
	ref="$(local_ref "${platform}")"
	arch="$(arch_of "${platform}")"
	context="${TMPDIR:-/tmp}/context-${name}-${VERSION}-${arch}"
	rm -rf "${context}"
	mkdir -p "${context}/rootfs"
	echo "::group::build ${ref}"
	fetch_artifact_rootfs "${artifact_name}" "${artifact_version}" "${platform}" "${context}/rootfs"
	# glibc 2.34+ merged libpthread/libdl/librt/libutil into libc.so.6, so ldd on
	# the runtime binary omits them; symlink them beside libc.so.6 so prebuilt
	# native extensions (e.g. manylinux_2_17 Python wheels, Node addons) resolve
	# DT_NEEDED entries for those libraries at runtime.
	for libc in "${context}"/rootfs/lib/*/libc.so.6 "${context}"/rootfs/usr/lib/*/libc.so.6; do
		[ -e "${libc}" ] || continue
		libdir="$(dirname "${libc}")"
		for stub in libpthread.so.0 libdl.so.2 librt.so.1 libutil.so.1; do
			[ -e "${libdir}/${stub}" ] || ln -s libc.so.6 "${libdir}/${stub}"
		done
	done
	cp -R base/rootfs/. "${context}/rootfs/"
	[ ! -d "${dir}/rootfs" ] || cp -R "${dir}/rootfs/." "${context}/rootfs/"
	jerboa build "${context}" -f "${toml}" --platform "${platform}" \
		--name "${name}" --tag "${VERSION}-${arch}" --sbom "sbom-${name}-${VERSION}-${arch}.cdx.json"
	jerboa images inspect "${ref}"
	rm -rf "${context}"
	echo "::endgroup::"
done
