#!/bin/bash
# Builds the swarm library for Windows on Linux, where there is no Windows: MinGW's compiler stands in for Microsoft's.
# Out: game/bin/libswarm.windows.template_{release,debug}.x86_64.dll, for tools/mac/export_mac.sh <folder> windows.
#   tools/windows/cross_windows.sh [template_release] [template_debug]      without a name: the release one, which goes in the game
# Needs: git submodule update --init extern/godot-cpp; pip install scons; apt-get install g++-mingw-w64-x86-64-posix
# On Jamison's PC the debug one is made by Microsoft's compiler (CLAUDE.md, "C++"): don't carry this one over it.
# It works in a folder of its own (WORK, or ~/.cache/taln-windows), so the Linux build's objects stay as they are.
set -euo pipefail
cd "$(dirname "$0")/../.."
ROOT="$PWD"
WORK="${WORK:-$HOME/.cache/taln-windows}"
TARGETS=("$@")
[ $# -gt 0 ] || TARGETS=(template_release)
mkdir -p "$WORK/src/swarm" "$WORK/extern" "$WORK/game/bin" "$ROOT/game/bin"
(cd "$ROOT/src/swarm" && tar cf - *.cpp *.h SConstruct) | tar xf - -C "$WORK/src/swarm"
[ -d "$WORK/extern/godot-cpp" ] || (cd "$ROOT/extern" && tar cf - --exclude='*.o' --exclude='*.os' --exclude='*.a' --exclude=.git godot-cpp) | tar xf - -C "$WORK/extern"
for target in "${TARGETS[@]}"; do
	(cd "$WORK/src/swarm" && "${PYTHON:-python3}" -m SCons -Q -j"${JOBS:-$(nproc)}" platform=windows use_mingw=yes arch=x86_64 target=$target) > "$WORK/$target.log" 2>&1 \
			|| { tail -20 "$WORK/$target.log"; exit 1; }
	cp "$WORK/game/bin/libswarm.windows.$target.x86_64.dll" "$ROOT/game/bin/"
done
ls -l "$ROOT"/game/bin/*.dll
