#!/usr/bin/env bash
# Runs Blendini's workshop (a Docker image with Blender 5.2 and Godot) on the repo this folder sits in, from Git Bash, Linux
# or a Mac.
#
#   <here>/blendini.sh versions
#   <here>/blendini.sh help
#   <here>/blendini.sh rebuild-image        (force a fresh build)
#
# The image is built on first use and rebuilt whenever what it is built from changed (the image carries a label with the
# fingerprint). The repo is mounted at /work, so anything written lands in the checkout you ran this from. Repos on the
# same Godot share one image (gametools/blendini:godot-<version>); settings come from the repo's gametools.toml:
#
#   [godot]
#   version = "4.8"           the Godot in the box (a line of godot-versions.txt; default the first one)
#   export_templates = "web"  also put these export templates in the image (its tag then ends in -web)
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

GODOT_WANTED="$(conf godot version "$(awk '!/^#/ && NF { print $1; exit }' "$HERE/godot-versions.txt")")"
TEMPLATES="$(conf godot export_templates)"
IMAGE="${BLENDINI_IMAGE:-$(conf blendini image "gametools/blendini:godot-$GODOT_WANTED${TEMPLATES:+-$TEMPLATES}")}"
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
SRC="$({ cat "$HERE/Dockerfile" "$HERE/entry.sh" "$HERE/godot-versions.txt"; printf '%s' "$GODOT_WANTED $TEMPLATES"; } | sha1sum | cut -c1-12)"
BUILT="$(docker image inspect -f '{{index .Config.Labels "blendini.src"}}' "$IMAGE" 2>/dev/null || true)"
if [ "${1:-}" = "rebuild-image" ] || [ "$BUILT" != "$SRC" ]; then
	[ -n "$BUILT" ] && [ "${1:-}" != "rebuild-image" ] && echo "blendini: the workshop's files changed; rebuilding the image" >&2
	ARGS=(--build-arg "GODOT_VERSION=$GODOT_WANTED" --build-arg "GODOT_TEMPLATES=$TEMPLATES")
	[ -n "${BLENDER_BASE:-}" ] && ARGS+=(--build-arg "BLENDER_BASE=$BLENDER_BASE")
	echo "» docker build --label blendini.src=$SRC ${ARGS[*]} -t $IMAGE $HERE" >&2
	docker build --label "blendini.src=$SRC" "${ARGS[@]}" -t "$IMAGE" "$HERE"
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

# BLENDINI_CPUS caps the box's cores (the MCP server sets it, so background work leaves the desktop usable).
if [ -n "${BLENDINI_CPUS:-}" ]; then TTY+=(--cpus "$BLENDINI_CPUS"); fi

# ${A[@]+...}: bash 3.2 (macOS) treats an empty array as unbound under set -u.
echo "» docker run --rm ${TTY[*]:-} -e BLENDINI_DIR=$REL -v $MOUNT:/work ${VOL[*]:-} $IMAGE $*" >&2
exec docker run --rm ${TTY[@]+"${TTY[@]}"} -e "BLENDINI_DIR=$REL" -v "$MOUNT:/work" ${VOL[@]+"${VOL[@]}"} "$IMAGE" "$@"
