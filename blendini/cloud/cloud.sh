#!/usr/bin/env bash
# Blendini in a cloud session: the same Blender version from PyPI, in its own small image, for the build scripts only.
# (The full workshop, with Godot, lint and pictures, is ../blendini.sh; download.blender.org is often closed to clouds.)
#   cloud.sh setup                                    once: starts Docker, downloads the wheels, builds the image
#   cloud.sh build game/assets/town/lots [script.py]  runs the asset's build script; it writes the .blend and the .glb
#   cloud.sh run art/check.py [args]                  any script that imports bpy
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
kit="$(cd "$here/../kit" && pwd)"
root="$here"
while [ "$root" != / ] && [ ! -f "$root/gametools.toml" ]; do root="$(dirname "$root")"; done
[ -f "$root/gametools.toml" ] || root="$(cd "$here/../../../.." && pwd)"
image=blendini-cloud
box() {
	docker run --rm --network none -u "$(id -u):$(id -g)" -e HOME=/tmp -e BLENDINI_CONF=/work/gametools.toml -e BLENDINI_REPO=/work \
		-e PYTHONPATH="/work/${kit#"$root"/}" -v "$root:/work" "$image" "$@"
}
case "${1:-}" in
setup)
	docker info >/dev/null 2>&1 || { (dockerd >/tmp/dockerd.log 2>&1 &); sleep 5; }
	tmp="$(mktemp -d)"
	cp "$here/Dockerfile" "$tmp/"
	python3 -m pip download -q --no-cache-dir --only-binary=:all: --python-version 3.13 --platform manylinux_2_28_x86_64 --platform manylinux2014_x86_64 \
		-d "$tmp" bpy==5.2.3 numpy attrs cattrs cython typing-extensions
	docker build -q --network=host --build-arg HTTP_PROXY="${HTTP_PROXY:-}" --build-arg HTTPS_PROXY="${HTTPS_PROXY:-}" -t "$image" "$tmp"
	rm -rf "$tmp"
	;;
build)
	asset="${2:?an asset folder under the repo}"
	asset="${asset%/}"
	script="${3:-}"
	if [ -z "$script" ]; then
		script="$(cd "$root/$asset/src" && { ls build_all.py 2>/dev/null || ls build_*.py | head -1; })"
	fi
	box python3 -c "
import os
import bpy
SRC = '/work/$asset/src'
path = os.path.join(SRC, '$script')
exec(compile(open(path, encoding='utf-8').read(), path, 'exec'))
"
	;;
run)
	shift
	box python3 "$@"
	;;
*)
	sed -n 2,6p "$0"
	exit 1
	;;
esac
