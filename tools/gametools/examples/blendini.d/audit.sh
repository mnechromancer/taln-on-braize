# usage: blendini audit <glb|tscn|res://...> [--top= --no-lift --known --suggest --strict ...]
# The z-fight finder (friendsloppirates: scripts/tools/audit_zfight.gd), as a repo subcommand.
[ $# -ge 1 ] || die "usage: blendini audit <glb|tscn|res://...> [flags]"
take_project || true
target="$(res_path "$PROJ" "$1")"; shift
import_if_needed "$PROJ"
run "$GODOT_BIN" --headless --path "$PROJ" --script res://scripts/tools/audit_zfight.gd -- "$target" "$@"
