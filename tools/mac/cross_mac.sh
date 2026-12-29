#!/bin/bash
# Builds the swarm library for Macs with Apple silicon on Linux, where there is no Mac: zig's clang stands in for Apple's.
# Out: game/bin/libswarm.macos.template_{release,debug}.arm64.dylib (macOS 12 or later), for tools/mac/export_mac.sh.
#   tools/mac/cross_mac.sh [template_release] [template_debug]      without a name: both
# Needs: git submodule update --init extern/godot-cpp; pip install scons ziglang==0.17.1
# It works in a folder of its own (WORK, or ~/.cache/taln-mac), so the Linux build's objects stay as they are.
set -euo pipefail
cd "$(dirname "$0")/../.."
ROOT="$PWD"
WORK="${WORK:-$HOME/.cache/taln-mac}"
TOOLS="$WORK/osxcross/target/bin"
PYTHON="${PYTHON:-python3}"
TARGETS=("$@")
[ $# -gt 0 ] || TARGETS=(template_release template_debug)
mkdir -p "$TOOLS" "$WORK/zig" "$WORK/src" "$WORK/extern"

# scons calls the compiler by osxcross's names, and without this shell's environment.
wrap() {   # wrap <name> <zig command> [options]
	local name="$1"; shift
	cat > "$TOOLS/arm64-apple-darwin16-$name" <<W
#!/bin/bash
a=()
while [ \$# -gt 0 ]; do
	case "\$1" in
		-arch) shift ;;
		-Wl,-undefined,dynamic_lookup) ;;
		*) a+=("\$1") ;;
	esac
	shift
done
export ZIG_GLOBAL_CACHE_DIR="$WORK/zig" ZIG_LOCAL_CACHE_DIR="$WORK/zig"
exec "$(command -v "$PYTHON")" -m ziglang $* "\${a[@]}"
W
	chmod +x "$TOOLS/arm64-apple-darwin16-$name"
}
CC="-target aarch64-macos.12.0 -mcpu=apple_m1 -fno-sanitize=undefined"
wrap clang cc $CC
wrap clang++ c++ $CC
wrap as cc $CC
wrap ar ar
wrap ranlib ranlib

# Only what git has, so no Linux object gets in; what an earlier run compiled stays.
(cd "$ROOT/src/swarm" && tar cf - *.cpp *.h SConstruct) | (mkdir -p "$WORK/src/swarm" && tar xf - -C "$WORK/src/swarm")
[ -d "$WORK/extern/godot-cpp" ] || (cd "$ROOT/extern" && tar cf - --exclude='*.o' --exclude='*.os' --exclude='*.a' --exclude=.git godot-cpp) | tar xf - -C "$WORK/extern"
mkdir -p "$WORK/game/bin" "$ROOT/game/bin"

for target in "${TARGETS[@]}"; do
	# On Linux scons names the objects .os, which this linker doesn't take: scons compiles, and the last step is made by hand.
	(cd "$WORK/src/swarm" && OSXCROSS_ROOT="$WORK/osxcross" "$PYTHON" -m SCons -Q -k -j"${JOBS:-$(nproc)}" platform=macos arch=arm64 target=$target) > "$WORK/$target.log" 2>&1 || true
	cpp="$WORK/extern/godot-cpp/bin/libgodot-cpp.macos.$target.arm64.a"
	[ -s "$cpp" ] || { tail -20 "$WORK/$target.log"; echo "godot-cpp did not compile"; exit 1; }
	objects=()
	for source in "$WORK"/src/swarm/*.cpp; do
		object="${source%.cpp}.macos.$target.arm64.os"
		[ -s "$object" ] || object="${source%.cpp}.os"
		[ "$object" -nt "$source" ] || { tail -20 "$WORK/$target.log"; echo "$(basename "$source") did not compile"; exit 1; }
		cp "$object" "$WORK/$(basename "${source%.cpp}").$target.o"
		objects+=("$WORK/$(basename "${source%.cpp}").$target.o")
	done
	name="libswarm.macos.$target.arm64.dylib"
	"$TOOLS/arm64-apple-darwin16-clang++" -shared -O3 -Wl,-install_name,@rpath/$name -o "$ROOT/game/bin/$name" "${objects[@]}" "$cpp"
done
ls -l "$ROOT"/game/bin/*.dylib
