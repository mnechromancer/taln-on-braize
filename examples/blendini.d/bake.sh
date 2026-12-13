# usage: blendini bake <model.blend> [ground_z=<n>|None] [trim] [nocheck]
# Re-export a .blend-only model over its .glb with baked ambient occlusion (friendsloppirates:
# assets/art_kit/bake_blend.py).
[ $# -ge 1 ] || die "usage: blendini bake <model.blend> [ground_z=<n>|None] [trim] [nocheck]"
blend="$1"; shift
[ -f "$blend" ] || die "no such file: $blend"
ground="None"; trim="False"; check="True"
for opt in "$@"; do
	case "$opt" in
		ground_z=*) ground="${opt#ground_z=}" ;;
		trim) trim="True" ;;
		nocheck) check="False" ;;
		*) die "unknown bake option: $opt" ;;
	esac
done
abs_blend="$(cd "$(dirname "$blend")" && pwd)/$(basename "$blend")"
run "$BLENDER_BIN" -b --python-exit-code 1 --python-expr "KIT = r'$ROOT/assets/art_kit'; exec(open(KIT + '/bake_blend.py', encoding='utf-8').read()); print('bake_blend ->', bake_blend(r'$abs_blend', ground_z=$ground, trim=$trim, check=$check))"
