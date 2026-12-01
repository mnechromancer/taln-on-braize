#!/usr/bin/env bash
# The workshop's hands: the one way Blender, Godot and the pixel scripts are run inside it. Every subcommand prints the
# exact command it runs (the line starting with »), so whoever is watching learns what a headless call looks like.
#
#   blendini versions                         what is in the box
#   blendini build <asset dir> [script.py]    rebuild a model from its src/ (build_all.py unless named)
#   blendini run <script.py> [-- args]        run a Blender Python script headless
#   blendini py <script.py> [args]            run a plain Python script (Pillow, numpy): the pixel-art builds
#   blendini check <script.gd> [-- args]      a headless Godot script, by path (models and sprites only, not the slice)
#   blendini import                           let Godot import the project (done by itself whenever an asset changed)
#   blendini blender [args]                   raw Blender, background mode
#   blendini godot [args]                     raw Godot, run in the project folder
#   blendini xvfb <command...>                anything at all, under the virtual screen
#   blendini shell                            a bash prompt in the box
#
# Inside the box the repo is at /work. blendini.sh also runs this straight on a host that has Blender and Godot on its
# PATH, with BLENDINI_ROOT set to the checkout: the same subcommands, the same » lines.
set -euo pipefail
ROOT="${BLENDINI_ROOT:-/work}"
PROJECT=game
cd "$ROOT"
ON_HOST=0
[ "$ROOT" != "/work" ] && ON_HOST=1

say() { printf '\033[36m» %s\033[0m\n' "$*" >&2; }
run() { say "$*"; "$@"; }
die() { printf 'blendini: %s\n' "$*" >&2; exit 2; }

# Godot works from an import cache in .godot/ (git ignores it) and never reads a source asset straight: it reads its own
# imported copy. So before any Godot run, import again whenever an asset is newer than the last import here. In the box
# that cache is a Docker volume of its own, so the Windows editor's cache is never touched.
STAMP="$PROJECT/.godot/blendini_imported"
newer_art() {
	find "$PROJECT" -path "$PROJECT/.godot" -prune -o -type f \
		\( -name '*.glb' -o -name '*.gltf' -o -name '*.png' \) -newer "$STAMP" -print -quit
}
import_if_needed() {
	local why=""
	if [ ! -d "$PROJECT/.godot/imported" ] || [ -z "$(ls -A "$PROJECT/.godot/imported" 2>/dev/null)" ]; then
		why="first Godot run here: importing the project"
	elif [ ! -f "$STAMP" ] || [ -n "$(newer_art)" ]; then
		why="an asset changed since the last import: importing again so Godot sees it"
	fi
	if [ -n "$why" ]; then
		say "$why"
		run godot --headless --path "$PROJECT" --import >/dev/null 2>&1 || true
		touch "$STAMP"
	fi
}

# A virtual screen for the scripts that draw. Godot's Forward+ renderer runs on Mesa's software Vulkan (lavapipe): slow,
# but a still picture is a still picture. A host has a real screen, so there the command just runs.
with_display() {
	if [ "$ON_HOST" = 1 ]; then run "$@"; else run xvfb-run -a -s "-screen 0 1280x720x24" "$@"; fi
}

# Turns a repo path (game/tools/x.gd) into the res:// path Godot wants; leaves res:// paths alone.
res_path() {
	case "$1" in
		res://*) echo "$1" ;;
		$ROOT/$PROJECT/*) echo "res://${1#$ROOT/$PROJECT/}" ;;
		$PROJECT/*) echo "res://${1#$PROJECT/}" ;;
		*) echo "res://${1#./}" ;;
	esac
}

# Where an asset lives: a folder, or the folder of a .blend you point at.
asset_dir() {
	local p="${1%/}"
	[ -f "$p" ] && p="$(dirname "$p")"
	[ -d "$p" ] || die "no such asset folder: $1"
	echo "$p"
}

cmd="${1:-help}"
shift || true

case "$cmd" in
	versions)
		[ "$ON_HOST" = 1 ] && say "on the host, not in the box: $(uname -sm)"
		blender --version | head -1
		godot --version
		python3 -c "import sys, PIL, numpy; print('Python', sys.version.split()[0], '/ Pillow', PIL.__version__, '/ numpy', numpy.__version__)"
		git lfs version
		;;

	build)
		[ $# -ge 1 ] || die "usage: blendini build <asset folder|.blend> [script.py]"
		dir="$(asset_dir "$1")"
		src="$dir/src"
		[ -d "$src" ] || die "$dir has no src/ folder"
		script="${2:-}"
		if [ -z "$script" ]; then
			if [ -f "$src/build_all.py" ]; then
				script="build_all.py"
			else
				mapfile -t builds < <(cd "$src" && ls build_*.py 2>/dev/null)
				[ "${#builds[@]}" -eq 1 ] || die "$src has no build_all.py and ${#builds[@]} build_*.py scripts; name one: ${builds[*]:-none}"
				script="${builds[0]}"
			fi
		fi
		[ -f "$src/$script" ] || die "no $src/$script"
		# The build scripts expect a variable SRC pointing at their folder, then exec themselves.
		abs_src="$(cd "$src" && pwd)"
		run blender -b --python-expr "import os; SRC = r'$abs_src'; exec(open(os.path.join(SRC, '$script'), encoding='utf-8').read())"
		;;

	run)
		[ $# -ge 1 ] || die "usage: blendini run <script.py> [-- args]"
		script="$1"; shift
		[ -f "$script" ] || die "no such script: $script"
		run blender -b --python "$script" "$@"
		;;

	py)
		[ $# -ge 1 ] || die "usage: blendini py <script.py> [args]"
		script="$1"; shift
		[ -f "$script" ] || die "no such script: $script"
		run python3 "$script" "$@"
		;;

	check)
		[ $# -ge 1 ] || die "usage: blendini check <script.gd> [-- args]"
		script="$(res_path "$1")"; shift
		import_if_needed
		run godot --headless --path "$PROJECT" --script "$script" "$@"
		;;

	import)
		run godot --headless --path "$PROJECT" --import
		touch "$STAMP"
		;;

	blender) run blender -b "$@" ;;
	godot) run godot --path "$PROJECT" "$@" ;;
	xvfb) [ $# -ge 1 ] || die "usage: blendini xvfb <command...>"; with_display "$@" ;;
	shell) exec bash ;;

	help|-h|--help)
		sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
		;;

	*)
		die "unknown subcommand '$cmd' (try: blendini help)"
		;;
esac
