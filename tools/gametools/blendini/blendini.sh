#!/usr/bin/env bash
# Runs Blendini's workshop (a Docker image with Blender 5.2 and Godot 4.7.2) on the repo this folder sits in, from Git
# Bash or Linux.
#
#   <here>/blendini.sh versions
#   <here>/blendini.sh help
#   <here>/blendini.sh rebuild-image        (force a fresh build)
#
# The image is built on first use and rebuilt whenever the Dockerfile or entry.sh changed (the image carries a label
# with their fingerprint). The repo is mounted at /work, so anything written lands in the checkout you ran this from.
# One image (gametools/blendini) serves every repo; per-game settings come from the repo's gametools.toml:
#
#   [blendini]
#   project = "game"          the default Godot project, for repos with one
#   godot_cache = "volume"    keep the box's Godot import cache in a Docker volume, so the host editor's .godot is
#                             never touched ("shared", the default, uses the checkout's own .godot)
#   image = "..."             another image tag
#
# Without Docker, a host that has blender and godot on its PATH is the workshop itself: entry.sh runs there with the
# checkout as its root, same subcommands, same » lines. BLENDINI_HOST=1 asks for that even when Docker is about.
# See setup-windows.md beside this file for getting Docker onto a Windows machine.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# The repo is the nearest folder above this one that holds a gametools.toml, else the git checkout this sits in.
REPO=""
d="$HERE"
while [ "$d" != "/" ] && [ -n "$d" ]; do
	if [ -f "$d/gametools.toml" ]; then REPO="$d"; break; fi
	d="$(dirname "$d")"
done
if [ -z "$REPO" ]; then
	REPO="$(cd "$HERE" && git rev-parse --show-superproject-working-tree 2>/dev/null || true)"
	[ -n "$REPO" ] || REPO="$(cd "$HERE" && git rev-parse --show-toplevel 2>/dev/null || true)"
	[ -n "$REPO" ] || REPO="$(cd "$HERE/../../.." && pwd)"
fi
case "$HERE" in
	"$REPO"/*) REL="${HERE#"$REPO"/}" ;;
	*) echo "blendini: $HERE is not inside the repo $REPO" >&2; exit 1 ;;
esac
CONF="$REPO/gametools.toml"

conf() {
	local v=""
	if [ -f "$CONF" ]; then
		v="$(awk -v sec="$1" -v key="$2" '
			/^[ \t]*\[/ { cur = $0; gsub(/[ \t\r]/, "", cur); next }
			cur == "[" sec "]" && $0 ~ "^[ \t]*" key "[ \t]*=" {
				sub(/^[^=]*=[ \t]*/, ""); sub(/[ \t\r]*(#.*)?$/, ""); gsub(/^"|"$/, ""); print; exit
			}' "$CONF")"
	fi
	printf '%s\n' "${v:-${3:-}}"
}

IMAGE="${BLENDINI_IMAGE:-$(conf blendini image gametools/blendini)}"
PROJECT="$(conf blendini project)"
PROJECT="${PROJECT%/}"
CACHE_MODE="$(conf blendini godot_cache shared)"
CACHE="${BLENDINI_CACHE:-$(conf blendini cache_volume "gametools-godot-$(basename "$REPO")")}"
DOCKER_HINT="$(conf blendini docker_desktop)"

have_docker() { command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; }
have_host() { command -v "${BLENDER:-blender}" >/dev/null 2>&1 && command -v "${GODOT:-godot}" >/dev/null 2>&1; }
if [ "${BLENDINI_HOST:-0}" = 1 ] || ! have_docker; then
	if have_host || [ "${BLENDINI_HOST:-0}" = 1 ]; then
		[ "${1:-}" = "rebuild-image" ] && { echo "blendini: no image to rebuild on the host" >&2; exit 0; }
		echo "» BLENDINI_ROOT=$REPO BLENDINI_DIR=$REL bash $HERE/entry.sh $*" >&2
		BLENDINI_ROOT="$REPO" BLENDINI_DIR="$REL" exec bash "$HERE/entry.sh" "$@"
	fi
	command -v docker >/dev/null 2>&1 || { echo "blendini: neither Docker nor a host blender+godot on PATH. See $REL/setup-windows.md" >&2; exit 1; }
	echo "blendini: Docker is installed but not running. Start Docker Desktop${DOCKER_HINT:+ ($DOCKER_HINT)} and try again." >&2
	exit 1
fi

# Fingerprint of what the image is built from; blendini.ps1 computes the same bytes.
SRC="$(cat "$HERE/Dockerfile" "$HERE/entry.sh" | sha1sum | cut -c1-12)"
BUILT="$(docker image inspect -f '{{index .Config.Labels "blendini.src"}}' "$IMAGE" 2>/dev/null || true)"
if [ "${1:-}" = "rebuild-image" ] || [ "$BUILT" != "$SRC" ]; then
	[ -n "$BUILT" ] && [ "${1:-}" != "rebuild-image" ] && echo "blendini: Dockerfile or entry.sh changed; rebuilding the image" >&2
	echo "» docker build --label blendini.src=$SRC -t $IMAGE $HERE" >&2
	docker build --label "blendini.src=$SRC" -t "$IMAGE" "$HERE"
	[ "${1:-}" = "rebuild-image" ] && exit 0
fi

# Docker Desktop on Windows wants a Windows path for the mount, and MSYS must not rewrite the arguments.
MOUNT="$REPO"
case "$(uname -s)" in
	MINGW*|MSYS*|CYGWIN*) MOUNT="$(cd "$REPO" && pwd -W)" ;;
esac
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'

# The box's own Godot cache, when asked for: made once, and handed to the box's user (a new volume belongs to root).
VOL=()
if [ "$CACHE_MODE" = "volume" ]; then
	[ -n "$PROJECT" ] || { echo "blendini: godot_cache = \"volume\" needs [blendini] project in gametools.toml" >&2; exit 1; }
	if ! docker volume inspect "$CACHE" >/dev/null 2>&1; then
		echo "» docker volume create $CACHE" >&2
		docker volume create "$CACHE" >/dev/null
		docker run --rm --user root --entrypoint chown -v "$CACHE:/cache" "$IMAGE" 1000:1000 /cache
	fi
	VOL=(-v "$CACHE:/work/$PROJECT/.godot")
fi

TTY=()
if [ -t 0 ] && [ -t 1 ]; then TTY=(-it); fi

echo "» docker run --rm ${TTY[*]:-} -e BLENDINI_DIR=$REL -v $MOUNT:/work ${VOL[*]:-} $IMAGE $*" >&2
exec docker run --rm "${TTY[@]}" -e "BLENDINI_DIR=$REL" -v "$MOUNT:/work" "${VOL[@]}" "$IMAGE" "$@"
