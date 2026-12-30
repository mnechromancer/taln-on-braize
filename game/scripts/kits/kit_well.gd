class_name KitWell
extends Node3D
## The Well on the four-kit run (P2-41): what they go for. It shows how much of
## it is left; the run keeps the count. On Roshar a town stands there instead.
##
## Nine stones stand round it with its light in them (P2-140, spec v2.54; the model is
## art/blender/kit_well), and one goes dark for each ninth that is gone: first the one
## on the side they came in on. What kind of stones they are is the map's (KitLand.well).
## Looks only: nobody runs into them.

const MANY := 9
const STONE := &"Well_Stone"
## The layer of a stone that has gone dark: the Well's own light doesn't reach it.
const UNLIT := 1 << 1


## One of the nine has gone dark, and so many still have their light.
signal went_dark(left: int)

## One of the nine.
class Stone:
	var node: MeshInstance3D
	var rest: Transform3D
	var light: ShaderMaterial
	var stone: ShaderMaterial
	## How long ago it went dark; below 0 it hasn't.
	var dark: float = -1.0
	## Seconds since it went dark, however far it has gone over.
	var since: float = 0.0
	## It stands up again: dark goes back down.
	var comes_back: bool = false


static var tuning: KitWellTuning = preload("res://data/tuning/kits/kit_well_tuning.tres")

@export var run: KitRun
@export var radius: float = 5.0

var _water: MeshInstance3D
var _water_material: ShaderMaterial
var _light: OmniLight3D
## The whole pool as one light, facing up (Godot's AreaLight3D).
var _pool: AreaLight3D
var _flash: float = 0.0
## Until the next one may go dark.
var _gap: float = 0.0
var stones: Array[Stone] = []
## The houses, where the map has them (KitMapLayout.goal).
var town: KitTown


func _ready() -> void:
	if run.layout.goal != KitMapLayout.Goal.WELL:
		set_process(false)
		if run.layout.goal == KitMapLayout.Goal.TOWN:
			town = KitTown.new(run)
			add_child(town)
		return
	var honor: Color = KitLook.PALETTE.color(&"honor")
	var stone: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(&"ground_mid"), honor, 0.9)
	_water_material = ShaderMaterial.new()
	_water_material.shader = preload("res://shaders/kit_pool.gdshader")
	_water_material.set_shader_parameter("color", honor)
	_water_material.set_shader_parameter("theirs", KitLook.foe_light())
	_water_material.set_shader_parameter("wide", radius * 0.72)
	_water = KitLook.part(KitLook.post(radius * 0.72, radius * 0.72, 0.12, 24), _water_material, Vector3.UP * 0.1)
	add_child(_water)
	if tuning.on:
		_set_stones()
		# Once whoever has something to say about how much is left has said it.
		run.began.connect(func(_first: StringName, _everything: bool) -> void: set_as_is.call_deferred())
	for i in MANY if not tuning.on else 0:
		var angle: float = TAU * i / MANY
		var tall: float = 0.9 + 0.5 * float(i % 3)
		add_child(KitLook.part(KitLook.box(Vector3(1.1, tall, 0.7)), stone,
				Vector3(sin(angle), 0.0, cos(angle)) * radius * 0.86 + Vector3.UP * tall * 0.5, Vector3(0.0, angle, 0.0)))
	_light = OmniLight3D.new()
	_light.light_color = honor
	_light.omni_range = 24.0
	_light.position.y = 3.0
	add_child(_light)
	_pool = AreaLight3D.new()
	_pool.light_color = honor
	_pool.area_size = Vector2.ONE * radius * 1.3
	_pool.area_range = 26.0
	_pool.area_normalize_energy = false
	_pool.rotation.x = PI / 2.0
	_pool.position.y = 0.2
	_pool.visible = false
	add_child(_pool)
	for lamp: Light3D in [_light, _pool]:
		lamp.light_cull_mask &= ~UNLIT
	run.well_hit.connect(func(_amount: float) -> void: _flash = 1.0)


func _set_stones() -> void:
	var kind: StringName = run.layout.land.well if run.layout.land else &"Slab"
	var model: Node3D = (load("res://art/models/kit_well.glb") as PackedScene).instantiate()
	for i in MANY + 1:
		var node: MeshInstance3D = model.find_child("%s%s" % [kind, str(i + 1) if i < MANY else "Rim"], true, false)
		node.owner = null
		node.get_parent().remove_child(node)
		add_child(node)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var one := Stone.new()
		one.node = node
		one.rest = node.transform
		for surface in node.mesh.get_surface_count():
			var look: ShaderMaterial
			if StringName(node.mesh.surface_get_material(surface).resource_name) == STONE:
				look = KitLook.stone(KitLook.PALETTE.color(&"ground_mid"), KitLook.PALETTE.color(&"bone"))
				one.stone = look
				look.set_shader_parameter("toned", true)
			else:
				look = KitLook.glow(KitLook.PALETTE.color(&"honor"), Color.WHITE, tuning.beat)
				look.set_shader_parameter("lit", tuning.lit)
				one.light = look
			look.set_shader_parameter("raised_by_him", node.mesh.get_aabb().end.y)
			look.set_shader_parameter("foot_high", tuning.foot)
			node.set_surface_override_material(surface, look)
		_shade(one, 1.0)
		if i < MANY:
			stones.append(one)
	model.free()


## How many of the nine still have their light, or are getting it back.
func lit() -> int:
	return stones.reduce(func(sum: int, one: Stone) -> int: return sum + int(one.dark < 0.0 or one.comes_back), 0)


## The one nearest to where they came in goes dark next.
func _next_dark() -> Stone:
	var out: Stone = null
	var near: float = INF
	for one in stones:
		var off: float = one.node.global_position.distance_to(run.got_in_at)
		if (one.dark < 0.0 or one.comes_back) and off < near:
			near = off
			out = one
	return out


func _go_dark(one: Stone) -> void:
	one.dark = maxf(one.dark, 0.0)
	one.comes_back = false
	_gap = tuning.gap
	run.fx.puff(one.node.global_position + Vector3.UP * 0.4, tuning.dust, KitLook.PALETTE.color(&"rock"), 5.0)
	run.sounds.play_later(tuning.heard_after, &"light_out", null)
	run.shake(tuning.shake)
	went_dark.emit(lit())


## Some of the Well has come back (KitOnward): the one that has been dark for the longest
## stands up and has its light again.
func _come_back() -> void:
	var first: Stone = null
	for one in stones:
		if one.dark >= 0.0 and not one.comes_back and (first == null or one.since > first.since):
			first = one
	if first == null:
		return
	first.comes_back = true
	first.dark = minf(first.dark, tuning.burns + tuning.fades + tuning.gives)
	_gap = tuning.gap
	run.sounds.play_later(tuning.heard_after, &"light_back", null)


func _follow(one: Stone, delta: float) -> void:
	if one.dark < 0.0:
		return
	one.since += delta
	var done: float = tuning.burns + tuning.fades + tuning.gives
	if one.dark > done and not one.comes_back:
		return
	one.dark += -delta if one.comes_back else delta
	if one.dark <= 0.0 and one.comes_back:
		_stand_whole(one)
		return
	var honor: Color = KitLook.PALETTE.color(&"honor")
	one.light.set_shader_parameter("color", honor if one.comes_back else honor.lerp(KitLook.foe_light(), clampf(one.dark / maxf(tuning.burns, 0.01) * 2.0, 0.0, 1.0)))
	one.light.set_shader_parameter("lit", tuning.lit)
	var left: float = clampf(1.0 - (one.dark - tuning.burns) / maxf(tuning.fades, 0.01), 0.0, 1.0)
	one.light.set_shader_parameter("left", left)
	_shade(one, left)
	one.node.layers = 1 if left > 0.5 else UNLIT
	# It gives way with a jerk, not slowly.
	var gone: float = clampf(one.dark / tuning.gives, 0.0, 1.0)
	gone = 1.0 - pow(1.0 - gone, 3.0)
	var out: Vector3 = Vector3(one.rest.origin.x, 0.0, one.rest.origin.z).normalized()
	one.node.transform = Transform3D(Basis(Vector3.UP.cross(out).normalized(), deg_to_rad(tuning.leans) * gone) * one.rest.basis, one.rest.origin + Vector3.DOWN * tuning.sinks * gone)


## How dark its stone is, by how much of its light is left: by itself, and under a lamp.
func _shade(one: Stone, left: float) -> void:
	for part: Array in [["base", &"ground_mid", tuning.own_dark, tuning.own], ["albedo", &"bone", tuning.takes_dark, tuning.takes]]:
		var color: Color = KitLook.PALETTE.color(part[1])
		var share: float = lerpf(part[2], part[3], left)
		one.stone.set_shader_parameter(part[0], Color(color.r * share, color.g * share, color.b * share))


## All of it as it is by now, without a show: a new run, or the next place of the whole way.
func set_as_is() -> void:
	for one in stones:
		_stand_whole(one)
	while lit() > stays():
		var one: Stone = _next_dark()
		one.dark = 0.0
		_follow(one, tuning.burns + tuning.fades + tuning.gives)


func _stand_whole(one: Stone) -> void:
	one.dark = -1.0
	one.comes_back = false
	one.since = 0.0
	one.node.transform = one.rest
	one.light.set_shader_parameter("color", KitLook.PALETTE.color(&"honor"))
	one.light.set_shader_parameter("left", 1.0)
	_shade(one, 1.0)
	one.node.layers = 1


## So many of the nine should have their light by what is left of the Well.
func stays() -> int:
	return ceili(MANY * run.well_health / maxf(run.tuning.well_health, 1.0))


## The pool lights what stands round it from below, or the lamp over it does.
func show_pool(on: bool) -> void:
	if _pool:
		_pool.visible = on


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 2.5)
	var share: float = run.well_health / maxf(run.tuning.well_health, 1.0)
	_light.light_energy = (0.4 + 1.6 * share) * (0.3 if _pool.visible else 1.0)
	_pool.light_energy = 0.2 + 0.8 * share
	_water_material.set_shader_parameter("full", share)
	_water_material.set_shader_parameter("struck", _flash)
	_gap = maxf(0.0, _gap - delta)
	for one in stones:
		_follow(one, delta)
	# Where all of it goes at once they go one after the other.
	if (run.hand or run.over) and _gap <= 0.0 and lit() > stays():
		_go_dark(_next_dark())
	elif run.hand and not run.over and _gap <= 0.0 and lit() < stays():
		_come_back()
