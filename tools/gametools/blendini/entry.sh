#!/usr/bin/env bash
# The one way Blender, Godot and plain Python art scripts run inside the workshop. Every subcommand prints the exact
# command it runs (the line starting with »). Paths are repo-relative. What differs per game comes from the repo's
# gametools.toml ([blendini] and [lint]) and from extra subcommands in the repo's tools/blendini.d/<name>.sh.
#
# Inside the box the repo is at /work. blendini.sh also runs this straight on a host that has blender and godot on its
# PATH, with BLENDINI_ROOT set to the checkout: the same subcommands, the same » lines.
set -euo pipefail

ROOT="${BLENDINI_ROOT:-/work}"
ON_HOST=0
[ "$ROOT" != "/work" ] && ON_HOST=1
cd "$ROOT"

BLENDINI_DIR="${BLENDINI_DIR:-tools/gametools/blendini}"
TOOLS="$ROOT/${BLENDINI_DIR%/blendini}"
KIT="$ROOT/$BLENDINI_DIR/kit"
CONF="$ROOT/gametools.toml"
export BLENDINI_CONF="$CONF" BLENDINI_REPO="$ROOT"

GODOT_BIN="${GODOT:-godot}"
BLENDER_BIN="${BLENDER:-blender}"
PYTHON_BIN="${PYTHON:-python3}"

say() { printf '\033[36m» %s\033[0m\n' "$*" >&2; }
run() { say "$*"; "$@"; }
die() { printf 'blendini: %s\n' "$*" >&2; exit 2; }

# conf <section> <key> [default]: one scalar from gametools.toml. Enough for the few keys the shell needs; Python
# (the kit, the suite runner) reads the file properly with tomllib.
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

# The Godot this repo pins ([godot] version). The box is built with it; a host's Godot is checked before it is used,
# because a project opened by another version can be rewritten by it.
GODOT_WANTED="$(conf godot version)"
need_godot() {
	[ "$ON_HOST" = 1 ] && [ -n "$GODOT_WANTED" ] || return 0
	local have
	have="$("$GODOT_BIN" --version 2>/dev/null | head -1)"
	case "$have" in
		"$GODOT_WANTED".stable*|"$GODOT_WANTED") ;;
		*) die "this repo is on Godot $GODOT_WANTED ([godot] version in gametools.toml), but $GODOT_BIN is ${have:-missing}" ;;
	esac
}

DEFAULT_PROJECT="$(conf blendini project)"
DEFAULT_PROJECT="${DEFAULT_PROJECT%/}"
EXT_DIR="$(conf blendini commands tools/blendini.d)"

# Python prelude for every Blender call: puts the kit on sys.path so build scripts can `import blendini_kit`.
PRELUDE="import sys; sys.path.insert(0, r'$KIT')"

# Which Godot project a command works on. Many-project repos (one project per slice) name it first; one-project repos
# set [blendini] project and leave it out. Sets PROJ; returns 0 when it used up the first argument.
PROJ=""
take_project() {
	if [ $# -ge 1 ] && [ -f "${1%/}/project.godot" ]; then
		PROJ="${1%/}"
		return 0
	fi
	[ -n "$DEFAULT_PROJECT" ] || die "name a Godot project folder first (gametools.toml sets no [blendini] project)"
	[ -f "$DEFAULT_PROJECT/project.godot" ] || die "[blendini] project = \"$DEFAULT_PROJECT\" has no project.godot"
	PROJ="$DEFAULT_PROJECT"
	return 1
}

# A script path as Godot wants it: res:// paths stay; repo-relative or project-relative paths become res://.
res_path() {
	local proj="$1" s="$2"
	case "$s" in
		res://*) echo "$s" ;;
		*)
			s="${s#"$ROOT"/}"
			s="${s#./}"
			[ "$proj" != "." ] && s="${s#"$proj"/}"
			echo "res://$s"
			;;
	esac
}

# Godot reads its own imported copies under .godot/, never a .glb or .png directly. Import again whenever a model or
# picture in the project is newer than the last import here (a build, a bake, a branch switch), or checks quietly run
# against the old one. build/, tmp/ and wt/ (exports, scratch and worktrees) are never looked at.
import_if_needed() {
	local proj="$1" stamp="$1/.godot/blendini_imported" why=""
	need_godot
	if [ ! -d "$proj/.godot/imported" ] || [ -z "$(ls -A "$proj/.godot/imported" 2>/dev/null)" ]; then
		why="first Godot run in $proj here: importing the project"
	elif [ ! -f "$stamp" ] || [ -n "$(find "$proj" \( -path "$proj/.git" -o -path "$proj/.godot" -o -path "$proj/build" -o -path "$proj/tmp" -o -path "$proj/wt" \) -prune -o -type f \
			\( -name '*.glb' -o -name '*.gltf' -o -name '*.png' -o -name '*.jpg' -o -name '*.wav' -o -name '*.ogg' -o -name '*.mp3' \) -newer "$stamp" -print -quit)" ]; then
		why="art changed in $proj since the last import: importing again so Godot sees it"
	fi
	if [ -n "$why" ]; then
		say "$why"
		godot_import "$proj" >/dev/null 2>&1 || true
		mkdir -p "$proj/.godot" && touch "$stamp"
	fi
}

# An import that cannot hang the box: a project whose scripts fail to load can leave --import waiting for ever.
godot_import() {
	if command -v timeout >/dev/null 2>&1; then
		run timeout "${BLENDINI_IMPORT_TIMEOUT:-900}" "$GODOT_BIN" --headless --path "$1" --import
	else
		run "$GODOT_BIN" --headless --path "$1" --import
	fi
}

# A virtual screen for scripts that draw. Forward+ runs on Mesa's software Vulkan (lavapipe): slow but correct. A host
# has a real screen, so there the command just runs.
with_display() {
	if [ "$ON_HOST" = 1 ]; then run "$@"; else run xvfb-run -a -s "-screen 0 1280x720x24" "$@"; fi
}

# Where an asset lives: a folder, or the folder of a .blend or .glb you point at.
asset_dir() {
	local p="${1%/}"
	[ -f "$p" ] && p="$(dirname "$p")"
	[ -d "$p" ] || die "no such asset folder: $1"
	echo "$p"
}

usage() {
	cat <<'EOF'
blendini versions                            what is in the box
blendini build <asset> [script.py]           rebuild a scripted asset from its src/ (build_all.py unless named)
blendini export <model.blend> [out.glb] [force]   check conventions, then export a .blend to .glb (beside it by default)
blendini web [project] [debug|release]       export the Web build to <project>/build/web/ (also: blendini export debug)
blendini lint <model.blend>                  check conventions only ([lint] in gametools.toml)
blendini run <script.py> [-- args]           any Blender Python script, headless
blendini py <script.py> [args]               a plain Python script (Pillow, numpy): 2D art builds
blendini test [project | filters and flags]  a project's res://tests/run.gd, or the repo's suites (godot/run_suites.py)
blendini check [project] <script.gd> [args]  any headless Godot script
blendini shot [project] <script.gd> [args]   a windowed Godot script under the virtual screen (pictures)
blendini import [project]                    let Godot import the project (done by itself when art changed)
blendini blender [args]                      raw Blender, background mode
blendini godot [args]                        raw Godot (in the default project, when gametools.toml names one)
blendini xvfb <command...>                   anything, under the virtual screen
blendini shell                               a bash prompt in the box

[project] is a folder holding a project.godot. Leave it out when gametools.toml sets [blendini] project.
EOF
	if [ -d "$ROOT/$EXT_DIR" ]; then
		local f first=1
		for f in "$ROOT/$EXT_DIR"/*.sh; do
			[ -f "$f" ] || continue
			[ "$first" = 1 ] && { printf '\nThis repo adds (%s):\n' "$EXT_DIR"; first=0; }
			printf 'blendini %s\n' "$(sed -n 's/^# usage: blendini //p' "$f" | head -1 | grep . || basename "$f" .sh)"
		done
	fi
}

cmd="${1:-help}"
shift || true

# A repo's own subcommand wins over a built-in one of the same name. The script is sourced, so it can use say, run,
# die, conf, take_project, res_path, import_if_needed, with_display and the *_BIN variables; its arguments are in "$@".
case "$cmd" in
	*[!a-z0-9_-]*) ;;
	*)
		if [ -f "$ROOT/$EXT_DIR/$cmd.sh" ]; then
			# shellcheck disable=SC1090
			source "$ROOT/$EXT_DIR/$cmd.sh"
			exit $?
		fi
		;;
esac

# `blendini export debug` and `export release` are the Web export; `export <model.blend>` is the model.
if [ "$cmd" = export ]; then
	case "${1:-}" in debug|release) cmd=web ;; esac
fi

case "$cmd" in
	versions)
		[ "$ON_HOST" = 1 ] && say "on the host, not in the box: $(uname -sm)"
		[ -f "$TOOLS/VERSION" ] && echo "gametools $(cat "$TOOLS/VERSION")"
		"$BLENDER_BIN" --version | head -1
		"$GODOT_BIN" --version
		"$PYTHON_BIN" - <<'EOF'
import sys
parts = ["Python " + sys.version.split()[0]]
for name, label in (("PIL", "Pillow"), ("numpy", "numpy")):
    try:
        parts.append(label + " " + __import__(name).__version__)
    except Exception:
        parts.append(label + " missing")
print(" / ".join(parts))
EOF
		git lfs version 2>/dev/null || echo "git-lfs missing"
		[ -n "$GODOT_WANTED" ] && echo "this repo is on Godot $GODOT_WANTED"
		for d in "$HOME/.local/share/godot/export_templates" "$HOME/Library/Application Support/Godot/export_templates"; do
			[ -d "$d" ] && echo "export templates: $(ls "$d" | tr '\n' ' ')"
		done
		true
		;;

	build)
		[ $# -ge 1 ] || die "usage: blendini build <asset folder|.glb|.blend> [script.py]"
		dir="$(asset_dir "$1")"
		src="$dir/src"
		[ -d "$src" ] || die "$dir has no src/ folder; use 'export' or 'run' for a hand-made .blend"
		script="${2:-}"
		if [ -z "$script" ]; then
			if [ -f "$src/build_all.py" ]; then
				script="build_all.py"
			else
				builds=()  # no mapfile: a Mac's own bash is 3.2
				while IFS= read -r f; do builds+=("$f"); done < <(cd "$src" && ls build_*.py build.py 2>/dev/null)
				[ "${#builds[@]}" -eq 1 ] || die "$src has no build_all.py and ${#builds[@]} build scripts; name one: ${builds[*]:-none}"
				script="${builds[0]}"
			fi
		fi
		[ -f "$src/$script" ] || die "no $src/$script"
		# Build scripts expect SRC pointing at their folder. compile() keeps file names and line numbers in tracebacks.
		abs_src="$(cd "$src" && pwd)"
		run "$BLENDER_BIN" -b --python-exit-code 1 --python-expr "$PRELUDE; import os; SRC = r'$abs_src'; exec(compile(open(os.path.join(SRC, '$script'), encoding='utf-8').read(), os.path.join(SRC, '$script'), 'exec'))"
		;;

	export|lint)
		[ $# -ge 1 ] || die "usage: blendini $cmd <model.blend>$([ "$cmd" = export ] && echo ' [out.glb] [force]')"
		blend="$1"; shift
		[ -f "$blend" ] || die "no such file: $blend"
		out="None"; force="False"
		for opt in "$@"; do
			case "$opt" in
				force) force="True" ;;
				*.glb) out="r'$ROOT/$opt'" ;;
				*) die "unknown option: $opt" ;;
			esac
		done
		abs_blend="$ROOT/$blend"
		if [ "$cmd" = lint ]; then
			run "$BLENDER_BIN" -b "$abs_blend" --python-exit-code 1 --python-expr "$PRELUDE; import blendini_kit as k; k.lint_or_exit()"
		else
			run "$BLENDER_BIN" -b "$abs_blend" --python-exit-code 1 --python-expr "$PRELUDE; import blendini_kit as k; k.export_glb($out, force=$force)"
		fi
		;;

	web)
		if take_project "$@"; then shift; fi
		mode="${1:-debug}"
		case "$mode" in debug|release) ;; *) die "usage: blendini web [project] [debug|release]" ;; esac
		import_if_needed "$PROJ"
		mkdir -p "$PROJ/build/web"
		touch "$PROJ/build/.gdignore"  # keeps Godot from importing its own export
		run "$GODOT_BIN" --headless --path "$PROJ" "--export-$mode" "$(conf godot web_preset Web)" build/web/index.html
		;;

	run)
		[ $# -ge 1 ] || die "usage: blendini run <script.py> [-- args]"
		script="$1"; shift
		[ -f "$script" ] || die "no such script: $script"
		run "$BLENDER_BIN" -b --python-exit-code 1 --python-expr "$PRELUDE" --python "$script" "$@"
		;;

	py)
		[ $# -ge 1 ] || die "usage: blendini py <script.py> [args]"
		script="$1"; shift
		[ -f "$script" ] || die "no such script: $script"
		run "$PYTHON_BIN" "$script" "$@"
		;;

	test)
		if [ $# -eq 1 ] && [ -f "${1%/}/project.godot" ] && [ -f "${1%/}/tests/run.gd" ]; then
			proj="${1%/}"
			import_if_needed "$proj"
			run "$GODOT_BIN" --headless --path "$proj" -s res://tests/run.gd
		else
			[ -n "$DEFAULT_PROJECT" ] && [ -f "$DEFAULT_PROJECT/project.godot" ] && import_if_needed "$DEFAULT_PROJECT"
			run "$PYTHON_BIN" "$TOOLS/godot/run_suites.py" --root "$ROOT" --godot "$(command -v "$GODOT_BIN")" "$@"
		fi
		;;

	check)
		if take_project "$@"; then shift; fi
		[ $# -ge 1 ] || die "usage: blendini check [project] <script.gd> [args]"
		script="$(res_path "$PROJ" "$1")"; shift
		import_if_needed "$PROJ"
		run "$GODOT_BIN" --headless --path "$PROJ" --script "$script" "$@"
		;;

	shot)
		if take_project "$@"; then shift; fi
		[ $# -ge 1 ] || die "usage: blendini shot [project] <script.gd> [args]"
		script="$(res_path "$PROJ" "$1")"; shift
		import_if_needed "$PROJ"
		with_display "$GODOT_BIN" --path "$PROJ" --resolution "${BLENDINI_SHOT_SIZE:-1280x720}" --audio-driver Dummy --script "$script" "$@"
		;;

	import)
		if take_project "$@"; then shift; fi
		need_godot
		godot_import "$PROJ"
		mkdir -p "$PROJ/.godot" && touch "$PROJ/.godot/blendini_imported"
		;;

	blender) run "$BLENDER_BIN" -b "$@" ;;

	godot)
		case " $* " in
			*" --path "*) run "$GODOT_BIN" "$@" ;;
			*)
				if [ -n "$DEFAULT_PROJECT" ]; then run "$GODOT_BIN" --path "$DEFAULT_PROJECT" "$@"; else run "$GODOT_BIN" "$@"; fi
				;;
		esac
		;;

	xvfb) [ $# -ge 1 ] || die "usage: blendini xvfb <command...>"; with_display "$@" ;;
	shell) exec bash ;;
	help|-h|--help) usage ;;
	*) die "unknown subcommand '$cmd' (try: blendini help)" ;;
esac
