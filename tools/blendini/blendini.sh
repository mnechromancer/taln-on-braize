#!/usr/bin/env bash
# Runs the art workshop (a Docker image with Blender 5.2, Godot 4.7.2 and Python+Pillow) on this repo, from Git Bash.
#
#   tools/blendini/blendini.sh versions
#   tools/blendini/blendini.sh build art/blender/<asset>
#   tools/blendini/blendini.sh py art/pixel/<asset>/src/build.py
#   tools/blendini/blendini.sh rebuild-image        (force a fresh build)
#
# The image is built the first time it is needed, and built again by itself whenever the Dockerfile or entry.sh
# changed since (the image carries a label with their fingerprint; Docker's cache makes an entry.sh change quick).
# The repo is mounted at /work, so anything written lands in the checkout you ran this from. Godot's import cache in
# the box is a Docker volume of its own (unbroken-blendini-godot), so the editor's game/.godot is never touched.
# See tools/blendini/setup-windows.md for getting Docker onto a Windows machine.
#
# Without Docker, a host that has blender and godot on its PATH is the workshop itself: entry.sh runs here with the
# checkout as its root, same subcommands, same » lines. BLENDINI_HOST=1 asks for that even when Docker is about.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
IMAGE="${BLENDINI_IMAGE:-unbroken/blendini}"
CACHE="${BLENDINI_CACHE:-unbroken-blendini-godot}"

have_docker() { command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; }
have_host() { command -v blender >/dev/null 2>&1 && command -v godot >/dev/null 2>&1; }
if [ "${BLENDINI_HOST:-0}" = 1 ] || ! have_docker; then
	if have_host; then
		[ "${1:-}" = "rebuild-image" ] && { echo "blendini: no image to rebuild on the host" >&2; exit 0; }
		echo "» BLENDINI_ROOT=$REPO bash $HERE/entry.sh $*" >&2
		BLENDINI_ROOT="$REPO" exec bash "$HERE/entry.sh" "$@"
	fi
	command -v docker >/dev/null 2>&1 || { echo "blendini: neither Docker nor a host blender+godot on PATH. See tools/blendini/setup-windows.md" >&2; exit 1; }
	echo "blendini: Docker is installed but not running. Start Docker Desktop (D:\\Docker\\app\\Docker Desktop.exe) and try again." >&2; exit 1
fi

# The fingerprint of what the image is built from; blendini.ps1 works it out the same way, byte for byte.
SRC="$(cat "$HERE/Dockerfile" "$HERE/entry.sh" | sha1sum | cut -c1-12)"
BUILT="$(docker image inspect -f '{{index .Config.Labels "blendini.src"}}' "$IMAGE" 2>/dev/null || true)"
if [ "${1:-}" = "rebuild-image" ] || [ "$BUILT" != "$SRC" ]; then
	[ -n "$BUILT" ] && [ "${1:-}" != "rebuild-image" ] && echo "blendini: the Dockerfile or entry.sh changed, so the image is built again" >&2
	echo "» docker build --label blendini.src=$SRC -t $IMAGE $HERE" >&2
	docker build --label "blendini.src=$SRC" -t "$IMAGE" "$HERE"
	[ "${1:-}" = "rebuild-image" ] && exit 0
fi

# Docker Desktop on Windows wants a Windows path for the mount, and MSYS must not rewrite the arguments we pass on.
MOUNT="$REPO"
case "$(uname -s)" in
	MINGW*|MSYS*|CYGWIN*) MOUNT="$(cd "$REPO" && pwd -W)" ;;
esac
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'

# The box's own Godot cache: made once, and handed to the box's user (a new volume belongs to root).
if ! docker volume inspect "$CACHE" >/dev/null 2>&1; then
	echo "» docker volume create $CACHE" >&2
	docker volume create "$CACHE" >/dev/null
	docker run --rm --user root --entrypoint chown -v "$CACHE:/cache" "$IMAGE" 1000:1000 /cache
fi

TTY=()
if [ -t 0 ] && [ -t 1 ]; then TTY=(-it); fi

echo "» docker run --rm ${TTY[*]:-} -v $MOUNT:/work -v $CACHE:/work/game/.godot $IMAGE $*" >&2
exec docker run --rm "${TTY[@]}" -v "$MOUNT:/work" -v "$CACHE:/work/game/.godot" "$IMAGE" "$@"
