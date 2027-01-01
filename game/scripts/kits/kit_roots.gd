class_name KitRoots
extends Node3D
## What hangs under the map of the four-kit run, and is only seen from there
## (P2-112, spec v2.26): nine roots under each Fortress and under the
## Thunderclast while it kneels, nine strands of light under the Well. One goes
## for every ninth that is gone: of a Fortress's Health, of the Well's, and of
## what still keeps the Thunderclast on its knees. Looks only: nobody runs into
## them. The model is art/blender/kit_roots.

const MANY := 9
const STONE := &"Root_Stone"
const LIGHT := &"Root_Light"
## A Fortress it was modelled for is so wide.
const MADE_FOR := 2.4

## Nine of them under one thing.
class Bunch:
	var of: KitFoeStone
	var node: Node3D
	var parts: Array[MeshInstance3D] = []
	var rest: Array[Transform3D] = []
	## Which are there, how long ago one let go (below 0: it hasn't), and how much
	## of it has grown again.
	var there: Array[bool] = []
	var fell: Array[float] = []
	var grown: Array[float] = []
	## The Well's: each its own, since one goes out while the others shine.
	var lights: Array[ShaderMaterial] = []


static var tuning: KitRootsTuning = preload("res://data/tuning/kits/kit_roots_tuning.tres")

var run: KitRun
var bunches: Array[Bunch] = []
var stone_look: ShaderMaterial
var crack_look: ShaderMaterial

var _clock: float = 0.0
## How long he has been down there, and whether one of them has spoken about it.
var _down_for: float = 0.0
var _told: bool = false


func _init(of: KitRun) -> void:
	run = of
	name = "KitRoots"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	if not tuning.on:
		set_process(false)
		return
	var base: Color = KitLook.sides.stone_of_theirs()
	stone_look = KitLook.stone(base, KitLook.PALETTE.color(&"ground_mid").darkened(tuning.dark))
	stone_look.set_shader_parameter("toned", true)
	crack_look = KitLook.glow(KitLook.foe_crack(), KitLook.foe_crack().lerp(Color.WHITE, 0.45))
	for look: ShaderMaterial in [stone_look, crack_look]:
		look.set_shader_parameter("clear", tuning.clear)
	for stone in run.all_stones():
		_hang("Root", stone)
	if run.layout.goal == KitMapLayout.Goal.WELL:
		_hang("Strand", null)
	visible = false


func _hang(what: String, of: KitFoeStone) -> void:
	var bunch := Bunch.new()
	bunch.of = of
	bunch.node = Node3D.new()
	add_child(bunch.node)
	var model: Node3D = (load("res://art/models/kit_roots.glb") as PackedScene).instantiate()
	for i in MANY:
		var part: MeshInstance3D = model.find_child("%s%d" % [what, i + 1], true, false)
		part.owner = null
		part.get_parent().remove_child(part)
		bunch.node.add_child(part)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in part.mesh.get_surface_count():
			var made_of := StringName(part.mesh.surface_get_material(surface).resource_name)
			if made_of == LIGHT:
				bunch.lights.append(_light(i))
			part.set_surface_override_material(surface, stone_look if made_of == STONE else (bunch.lights[-1] if made_of == LIGHT else crack_look))
		bunch.parts.append(part)
		bunch.rest.append(part.transform)
		bunch.there.append(true)
		bunch.fell.append(-1.0)
		bunch.grown.append(1.0)
	model.free()
	bunches.append(bunch)


func _light(which: int) -> ShaderMaterial:
	var look: ShaderMaterial = KitLook.glow(KitLook.PALETTE.color(&"honor"), Color.WHITE)
	look.set_shader_parameter("clear", tuning.clear)
	look.set_shader_parameter("sways", tuning.sway)
	look.set_shader_parameter("sway_speed", tuning.sway_speed)
	look.set_shader_parameter("sway_from", which * 1.7)
	look.set_shader_parameter("dims", tuning.dims)
	look.set_shader_parameter("widens", tuning.widens)
	return look


## The bunch under that stone, or under the Well for null.
func under(stone: KitFoeStone) -> Bunch:
	for bunch in bunches:
		if bunch.of == stone:
			return bunch
	return null


## Whether this one of the nine is still there, counted from 0.
func stays(bunch: Bunch, which: int) -> bool:
	var stone: KitFoeStone = bunch.of
	if stone == null:
		return which < ceili(MANY * run.well_health / maxf(run.tuning.well_health, 1.0))
	if stone.is_down:
		return false
	if not stone.is_breaker:
		return which < stone.nine.size() and stone.nine[which]
	return which < ceili(MANY * keeps_it())


## How much still keeps the Thunderclast on its knees, 1 to 0: it gets up when its
## time is over, or once it has been struck so often.
func keeps_it() -> float:
	if run.breaker_walks:
		return 0.0
	if run.breaker.is_shut:
		return 1.0
	var by_time: float = run.kneels_left() / run.tuning.kneels_most if run.tuning.kneels_most > 0.0 else 1.0
	var by_blows: float = inverse_lerp(run.tuning.rises_at, 1.0, run.breaker.share())
	return clampf(minf(by_time, by_blows), 0.0, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	visible = run.camera().view_camera().global_position.y < -0.05
	crack_look.set_shader_parameter("lit", tuning.lit * (0.86 + 0.14 * sin(_clock * 2.3)))
	for bunch in bunches:
		_follow(bunch, delta)
	_down_for = _down_for + delta if visible else 0.0
	if not visible:
		if _told:
			run.story.talk.leave_it("roots")
		_told = false
	elif not _told and _down_for > tuning.looks:
		_tell()


## What they could say about what he sees from down there: once each time he goes.
func _tell() -> void:
	var talk: KitTalk = run.story.talk
	if not talk.is_quiet():
		return
	for bunch in bunches:
		var pool: StringName = says_of(bunch)
		if pool != &"" and talk.remark(pool, true):
			_told = true
			return


## The pool in the book for this bunch as he sees it now; empty for none.
func says_of(bunch: Bunch) -> StringName:
	var eye: Camera3D = run.camera().view_camera()
	var here: Vector3 = run.taln().global_position
	var off: float = Vector2(bunch.node.position.x - here.x, bunch.node.position.z - here.z).length()
	if off > tuning.sees or not eye.is_position_in_frustum(bunch.node.global_position + Vector3.DOWN * 2.0):
		return &""
	if bunch.of == null:
		return &"roots.well"
	if bunch.of.is_breaker:
		return &"roots.five" if bunch.there.count(true) == 5 else &""
	if bunch.fell.any(func(since: float) -> bool: return since >= 0.0 and since < tuning.just_fell):
		return &"roots.falls"
	return &"roots.fort" if not bunch.of.is_down else &""


func _follow(bunch: Bunch, delta: float) -> void:
	var stone: KitFoeStone = bunch.of
	var at: Vector3 = stone.global_position if stone else run.well_at()
	bunch.node.position = Vector3(at.x, 0.0, at.z)
	if stone:
		bunch.node.scale = Vector3.ONE * (tuning.breaker_size if stone.is_breaker else stone.radius / MADE_FOR)
	var last: int = -1
	for i in MANY:
		var stays_now: bool = stays(bunch, i)
		if stays_now:
			last = i
		if stays_now != bunch.there[i]:
			bunch.there[i] = stays_now
			bunch.fell[i] = -1.0 if stays_now else 0.0
			bunch.grown[i] = 0.0 if stays_now else 1.0
	if not visible and not bunch.fell.any(func(since: float) -> bool: return since >= 0.0):
		return
	for i in MANY:
		_pose(bunch, i, delta, stone != null and stone.is_breaker and i == last and not stone.is_shut)


func _pose(bunch: Bunch, i: int, delta: float, shakes: bool) -> void:
	var part: MeshInstance3D = bunch.parts[i]
	var now: Transform3D = bunch.rest[i]
	if bunch.there[i]:
		bunch.grown[i] = minf(bunch.grown[i] + delta / tuning.grows, 1.0)
		if not bunch.lights.is_empty():
			bunch.lights[i].set_shader_parameter("left", 1.0)
		if shakes:
			now.basis = Basis.from_euler(Vector3(sin(_clock * 43.0) * tuning.shakes, 0.0, sin(_clock * 37.0) * tuning.shakes))
		now.basis = now.basis * Basis.from_scale(Vector3(1.0, maxf(bunch.grown[i], 0.02), 1.0))
		part.visible = true
	elif not bunch.lights.is_empty():
		# Light doesn't sink: it goes out where it hangs.
		bunch.fell[i] += delta
		var left: float = 1.0 - bunch.fell[i] / tuning.goes_out
		bunch.lights[i].set_shader_parameter("left", maxf(left, 0.0))
		part.visible = left > 0.0
	else:
		bunch.fell[i] += delta
		var since: float = bunch.fell[i]
		var deep: float = 0.5 * tuning.sinks * since * since
		var turned: float = tuning.turns * since * (1.0 if i % 2 else -1.0)
		now.basis = Basis.from_euler(Vector3(turned, 0.0, turned * 0.6))
		now.origin.y -= deep
		part.visible = deep < tuning.gone_at
	part.transform = now
