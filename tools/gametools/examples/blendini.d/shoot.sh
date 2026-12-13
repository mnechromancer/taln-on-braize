# usage: blendini shoot <out_dir> <tag> [case...]
# Proof pictures from a windowed Godot script, under the virtual screen (friendsloppirates:
# scripts/tools/shoot_zfight.gd).
[ $# -ge 2 ] || die "usage: blendini shoot <out_dir> <tag> [case...]"
take_project || true
import_if_needed "$PROJ"
mkdir -p "$1"
with_display "$GODOT_BIN" --path "$PROJ" --resolution 1280x720 --audio-driver Dummy --script res://scripts/tools/shoot_zfight.gd -- "$@"
