class_name KitFort
extends Node3D
## A Fortress's body on the four-kit run (P2-63): a column split by what burns
## in it, with nine stones round it. The nine are its Health: KitFoeStone says
## which of them goes over, and it leaves a lit stump. Its halves lean apart as
## it goes, and come down with it. Only how it looks: KitFoeStone is what stands
## there. The models are art/blender/kit_fort's: three of each kind of rock, and
## which rock a map has is its land's, as with the Well's stones (KitLand.well,
## P2-160). KitRound is the one whose nine go round it.

const KINDS: Dictionary[StringName, Array] = {
	&"Slab": [preload("res://art/models/kit_fort_a.glb"), preload("res://art/models/kit_fort_b.glb"), preload("res://art/models/kit_fort_c.glb")],
	&"Horn": [preload("res://art/models/kit_fort_horn_a.glb"), preload("res://art/models/kit_fort_horn_b.glb"), preload("res://art/models/kit_fort_horn_c.glb")],
	&"Stump": [preload("res://art/models/kit_fort_stump_a.glb"), preload("res://art/models/kit_fort_stump_b.glb"), preload("res://art/models/kit_fort_stump_c.glb")],
}
const STONE := &"Fort_Stone"
const LIGHT := &"Fort_Light"
const HALVES: Array[StringName] = [&"Half1", &"Half2"]

var tuning: KitFortTuning
## What kind of rock it is made of, a key of KINDS.
var rock: StringName = &"Slab"
## Every part by its name, and where it hangs while it is whole.
var parts: Dictionary[StringName, MeshInstance3D] = {}
var rest: Dictionary[StringName, Transform3D] = {}
## What is left of its Health, 0 to 1; KitFoeStone says so.
var share: float = 1.0
var stone_look: ShaderMaterial
var crack_look: ShaderMaterial
var light_look: ShaderMaterial

## Those that go over or lie there: {over, speed, axis, lies}, by name.
var _loose: Dictionary[StringName, Dictionary] = {}
var _worn: float = 0.0
var _shake: float = 0.0
var _clock: float = 0.0
var _base: Color
var _rubble := KitRubble.new()
var _down_for: float = -1.0


func set_up(of: KitFortTuning, kind: int, of_rock: StringName = &"Slab") -> void:
	tuning = of
	rock = of_rock if KINDS.has(of_rock) else &"Slab"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_base = KitLook.sides.stone_of_theirs()
	stone_look = KitLook.stone(_base, KitLook.PALETTE.color(&"ground_mid").darkened(tuning.dark))
	stone_look.set_shader_parameter("toned", true)
	stone_look.set_shader_parameter("vein", KitLook.foe_crack())
	stone_look.set_shader_parameter("rim", tuning.rim)
	crack_look = KitLook.glow(KitLook.foe_crack(), KitLook.foe_crack().lerp(Color.WHITE, 0.45))
	light_look = KitLook.glow(KitLook.foe_light(), KitLook.foe_light().lerp(Color.WHITE, 0.5))
	for look: ShaderMaterial in [stone_look, crack_look, light_look]:
		look.set_shader_parameter("eye_room", KitLook.sides.eye_room)
		look.set_shader_parameter("him_room", 0.0)
	var model: Node3D = _model(kind).instantiate()
	add_child(model)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parts[part.name] = part
		part.set_instance_shader_parameter(&"own_middle", part.mesh.get_aabb().get_center())
		rest[part.name] = part.transform
		for i in part.mesh.get_surface_count():
			var made_of := StringName(part.mesh.surface_get_material(i).resource_name)
			part.set_surface_override_material(i, stone_look if made_of == STONE else (light_look if made_of == LIGHT else crack_look))
	reset()


func _model(kind: int) -> PackedScene:
	return KINDS[rock][posmod(kind, KINDS[rock].size())]


## Whole again.
func reset() -> void:
	_rubble.put_back()
	_loose.clear()
	share = 1.0
	_worn = 0.0
	_shake = 0.0
	_down_for = -1.0
	for called: StringName in parts:
		parts[called].transform = rest[called]
		parts[called].visible = true
	light_look.set_shader_parameter("lit", 1.0)
	_cut_for_him(0.0)
	set_process(true)


func struck(left: float) -> void:
	share = left
	_shake = 1.0


## This one of its nine, counted from 0, goes over.
func let_go(which: int) -> void:
	var called := StringName("Stone%d" % (which + 1))
	var out: Vector3 = KitFoeStone.way_of(which)
	_loose[called] = {"over": 0.0, "speed": 0.5, "axis": Vector3.UP.cross(out).normalized(), "lies": 0.0, "from": rest[called]}


func flash(much: float) -> void:
	stone_look.set_shader_parameter("base", _base.lerp(Color.WHITE, much * 0.6))


## Down, nothing of it keeps the camera off any more: what lies between the eye and
## him isn't drawn then (P2-109), as with his own walls.
func _cut_for_him(high: float) -> void:
	for look: ShaderMaterial in [stone_look, crack_look, light_look]:
		look.set_shader_parameter("raised_by_him", high)


## Nothing holds it up any more. The stumps stay where they are.
func come_apart(rng: RandomNumberGenerator) -> void:
	if _down_for >= 0.0:
		return
	_down_for = 0.0
	_cut_for_him(tuning.stumps_high)
	parts[&"Core"].visible = false
	for called: StringName in parts:
		if called != &"Core" and called != &"Stumps" and not _loose.has(called):
			_rubble.let_go(parts[called], global_position, rng)


func _process(delta: float) -> void:
	if tuning == null:
		return
	KitLook.make_room([stone_look, crack_look, light_look], global_position, KitFoeStone.FORT_RADIUS * global_basis.x.length(), delta)
	_clock += delta
	_shake = maxf(0.0, _shake - delta * tuning.still_again)
	_worn = move_toward(_worn, 1.0 - share, delta * 0.8)
	_tip(delta)
	if _down_for >= 0.0:
		_lie(delta)
		return
	var lit: float = lerpf(tuning.lit, tuning.lit_worn, _worn)
	crack_look.set_shader_parameter("lit", lit * (0.9 + 0.1 * sin(_clock * (1.6 + 4.0 * _worn))))
	stone_look.set_shader_parameter("veins", tuning.veins * _worn)
	_stand(delta)


## While it stands.
func _stand(_delta: float) -> void:
	for i in HALVES.size():
		var away: float = -1.0 if i == 0 else 1.0
		var half: MeshInstance3D = parts[HALVES[i]]
		half.basis = Basis.from_euler(Vector3(sin(_clock * 41.0 + i) * _shake * tuning.shake, 0.0,
				away * (tuning.apart * _worn * _worn + absf(sin(_clock * 37.0)) * _shake * tuning.shake)))
	var crown: MeshInstance3D = parts[&"Crown"]
	crown.basis = Basis(Vector3.UP, _clock * tuning.turns * (1.0 + 3.0 * _worn))
	crown.position.y = rest[&"Crown"].origin.y + sin(_clock * 0.9) * tuning.floats


# --- its nine stones -----------------------------------------------------------------

func _tip(delta: float) -> void:
	for called: StringName in _loose:
		var how: Dictionary = _loose[called]
		var part: MeshInstance3D = parts[called]
		if how.over < tuning.over:
			how.speed += tuning.tips * delta
			how.over = minf(how.over + how.speed * delta, tuning.over)
		else:
			how.lies += delta
		var under: float = maxf(0.0, how.lies - tuning.lies) / maxf(tuning.sinks, 0.01)
		part.visible = under < 1.0
		part.transform = Transform3D(Basis(how.axis, how.over) * how.from.basis, how.from.origin + Vector3.DOWN * under * 1.2)


## All of it, once it has fallen.
func _lie(delta: float) -> void:
	_rubble.fall(delta)
	var was: float = _down_for
	_down_for += delta
	crack_look.set_shader_parameter("lit", lerpf(tuning.lit_worn, tuning.lit_down, clampf(_down_for * 0.8, 0.0, 1.0)))
	stone_look.set_shader_parameter("veins", tuning.veins * clampf(1.0 - _down_for, 0.0, 1.0))
	light_look.set_shader_parameter("lit", clampf(1.0 - _down_for * 0.8, 0.0, 1.0))
	if _down_for < tuning.ruin:
		return
	var under: float = (_down_for - tuning.ruin) / maxf(tuning.sinks, 0.01)
	for piece: Dictionary in _rubble.pieces:
		var part: MeshInstance3D = piece.node
		part.global_position.y -= (_down_for - maxf(was, tuning.ruin)) / maxf(tuning.sinks, 0.01) * 2.4
		part.visible = under < 1.0
	# Only the stumps are left, and nothing about them changes.
	if under >= 1.0:
		set_process(false)
