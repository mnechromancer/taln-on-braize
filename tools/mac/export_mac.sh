#!/bin/bash
# The four-kit run as a Mac app (Apple silicon: the swarm library is arm64 only), made on Linux or on a Mac. It is signed for nobody (ad hoc),
# so the first start has to be allowed in System Settings, Privacy & Security.
#   tools/mac/export_mac.sh <out folder>          taln-mac.zip with the app in it
#   tools/mac/export_mac.sh <out folder> linux    the same files as a Linux program, to check them where there is no Mac
#   tools/mac/export_mac.sh <out folder> windows  taln-windows.zip: a folder with the game in it, for Windows
# Needs: Godot 4.8 as `godot` (or GODOT=/path) with its export templates, and game/bin/libswarm.<system>.template_{release,debug}.*
# (for the Mac: tools/mac/cross_mac.sh, for Windows: tools/windows/cross_windows.sh; the debug one is what a Godot editor on
# that system loads, the release one goes in the app).
# It works on a copy: a Mac wants its pictures packed another way (ETC2), and the project's own cache should not change.
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
[ $# -gt 0 ] || { sed -n 2,11p "$0"; exit 1; }
OUT="$(mkdir -p "$1" && cd "$1" && pwd)"
FOR="${2:-mac}"
WORK="${WORK:-$(mktemp -d)}"
VERSION="${VERSION:-$(git log -1 --format='%h')}"   # a bug report says which build it is from
mkdir -p "$WORK/game"
tar cf - --exclude=./.godot -C game . | tar xf - -C "$WORK/game"
cd "$WORK/game"
python3 - "$VERSION" <<'P'
import re, sys
path = "project.godot"
text = open(path, encoding="utf-8").read()
def put(section, line):
    global text
    key = line.split("=")[0]
    text = re.sub(r"(?m)^%s=.*\n" % re.escape(key), "", text)
    head = "[%s]\n" % section
    if head in text:
        text = text.replace(head, head + "\n" + line, 1) if text.split(head, 1)[1][:1] != "\n" else text.replace(head + "\n", head + "\n" + line + "\n", 1)
    else:
        text = text.rstrip("\n") + "\n\n" + head + "\n" + line + "\n"
put("application", 'config/version="%s"' % sys.argv[1])
put("application", 'run/main_scene="res://scenes/kit_run.tscn"')
put("display", "window/size/mode=3")   # the whole screen
put("rendering", "textures/vram_compression/import_etc2_astc=true")
put("editor", "export/convert_text_resources_to_binary=false")   # custom .tres data came out empty that way in 4.7.2
open(path, "w", encoding="utf-8").write(text)
P
cat > export_presets.cfg <<E
[preset.0]

name="mac"
platform="macOS"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter="tools/*"
export_path=""

[preset.0.options]

export/distribution_type=1
binary_format/architecture="universal"
application/bundle_identifier="local.taln.game"
application/short_version="0.1"
application/version="0.1"
application/min_macos_version_x86_64="12.00"
application/min_macos_version_arm64="12.00"
display/high_res=false
codesign/codesign=1
codesign/entitlements/disable_library_validation=true
notarization/notarization=0

[preset.1]

name="linux"
platform="Linux"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter="tools/*"
export_path=""

[preset.1.options]

binary_format/architecture="x86_64"
binary_format/embed_pck=false

[preset.2]

name="windows"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter="tools/*"
export_path=""

[preset.2.options]

binary_format/architecture="x86_64"
binary_format/embed_pck=false
debug/export_console_wrapper=0
texture_format/s3tc_bptc=true
application/modify_resources=true
application/file_version="0.1.0.0"
application/product_version="0.1.0.0"
application/product_name="Taln"
application/file_description="Taln"
E
# The first pass makes the class cache, the second imports with it.
"$GODOT" --headless --editor --quit --path . > import.log 2>&1 || true
"$GODOT" --headless --path . --import >> import.log 2>&1 || "$GODOT" --headless --path . --import >> import.log 2>&1
if [ "$FOR" = linux ]; then
	mkdir -p "$OUT/linux"
	"$GODOT" --headless --path . --export-release linux "$OUT/linux/taln"
elif [ "$FOR" = windows ]; then
	rm -rf "$OUT/Taln"
	mkdir -p "$OUT/Taln"
	"$GODOT" --headless --path . --export-release windows "$OUT/Taln/Taln.exe"
	(cd "$OUT" && rm -f taln-windows.zip && python3 -c "import shutil; shutil.make_archive('taln-windows', 'zip', '.', 'Taln')")
else
	"$GODOT" --headless --path . --export-release mac "$OUT/taln-mac.zip"
fi
ls -l "$OUT"
