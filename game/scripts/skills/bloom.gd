class_name Bloom
extends SurgeBehavior
## The Bloom, the Plaguebringer's break (Design Doc §12, P2-30): every
## infected enemy within reach of Taln bursts at once, on his call. Each takes
## base + per_second × min(seconds infected, age_cap) Blight damage and
## splashes splash_mult of that onto every other enemy within splash_radius,
## so a crowd sick for longer, and packed denser, dies harder. The infection
## is spent: what survives (a commander) is clean and must be seeded again.
## Its kills are blight kills, so the Plaguebringer's passive pays them.
##
## Each connected patch of bursts (bursts within link of one another) opens
## one break at its centre, reaching its farthest burst plus the splash, so a
## crowd gathered into one sick mass pays as one big break.
##
## While Bloom is held the disease's own drain stops at drain_floor of an
## enemy's full Health instead of killing: it wears the crowd down and the
## Bloom is the payoff. Overcharge multiplies the damage and the splash.
##
## level_params keys: reach (m), base, per_second, age_cap (s),
## splash_radius (m), splash_mult, link (m), drain_floor (share of Health).

## Every burst's position, and how many breaks it opened.
signal bloomed(at: PackedVector3Array, breaks: int)

@export var flash_color: Color = Color("#9fcb3a")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0
## A burst's disc starts at this share of its splash radius and grows to it.
@export_range(0.0, 1.0, 0.05) var burst_start_scale: float = 0.3

var _floor_pushed: bool = false
var _burst_left: float = 0.0
var _burst_radius: float = 0.0
var _burst_at := PackedVector3Array()
var _burst_material := StandardMaterial3D.new()

@onready var _flash: FlashRing = $Flash
@onready var _bursts: MultiMeshInstance3D = $Bursts


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time
	# The station hands the Loadout its swarm after Taln's skills are added.
	_push_floor.call_deferred()
	level_changed.connect(func(_l: int) -> void: _push_floor())
	_bursts.top_level = true
	_bursts.global_transform = Transform3D.IDENTITY
	_bursts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bursts.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_burst_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_burst_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_burst_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = SkillBehavior.build_ring_mesh(0.0, 1.0, FlashRing.SEGMENTS)
	_bursts.multimesh = mm
	_bursts.material_override = _burst_material
	_bursts.visible = false


func _push_floor() -> void:
	var swarm: SwarmServer = taln.loadout.swarm
	if is_instance_valid(swarm):
		swarm.set_blight_floor(params().drain_floor)
		_floor_pushed = true


func _exit_tree() -> void:
	var swarm: SwarmServer = taln.loadout.swarm if taln and taln.loadout else null
	if _floor_pushed and is_instance_valid(swarm):
		swarm.set_blight_floor(0.0)


func _process(delta: float) -> void:
	if _burst_left <= 0.0:
		return
	_burst_left = maxf(_burst_left - delta, 0.0)
	_draw_bursts()


func _aim_range() -> float:
	return params().reach


func _fire(origin: Vector3, _direction: Vector3, _through_toa_uma: bool, magnitude: float) -> int:
	var swarm: SwarmServer = taln.loadout.swarm
	if swarm == null:
		return 0
	var p: Dictionary = params()
	var splash: float = p.splash_radius * magnitude
	var at: PackedVector3Array = swarm.bloom_in_radius(origin, p.reach, p.base * magnitude, p.per_second * magnitude,
			p.age_cap, splash, p.splash_mult)
	var patches: Array[Dictionary] = patches_of(at, p.link)
	var breaks: BreakPayout = taln.loadout.breaks
	if breaks:
		for patch: Dictionary in patches:
			breaks.open(patch.at, patch.radius + splash)
	_flash.show_at(origin, p.reach)
	_show_bursts(at, splash)
	bloomed.emit(at, patches.size())
	return at.size()


## Groups points whose chains of neighbors lie within link of one another;
## each patch is {at: its centre, radius: its farthest point from the centre,
## count}.
static func patches_of(points: PackedVector3Array, link: float) -> Array[Dictionary]:
	var patches: Array[Dictionary] = []
	if points.is_empty():
		return patches
	var cell: float = maxf(link, 0.01)
	var grid: Dictionary[Vector2i, Array] = {}
	for i in points.size():
		var key := Vector2i(floori(points[i].x / cell), floori(points[i].z / cell))
		if not grid.has(key):
			grid[key] = []
		grid[key].append(i)
	var seen := PackedByteArray()
	seen.resize(points.size())
	for start in points.size():
		if seen[start]:
			continue
		seen[start] = 1
		var members := PackedInt32Array([start])
		var k: int = 0
		while k < members.size():
			var p: Vector3 = points[members[k]]
			k += 1
			var key := Vector2i(floori(p.x / cell), floori(p.z / cell))
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					for j: int in grid.get(key + Vector2i(dx, dz), []):
						if not seen[j] and Vector2(points[j].x - p.x, points[j].z - p.z).length() <= link:
							seen[j] = 1
							members.append(j)
		var center := Vector3.ZERO
		for m in members:
			center += points[m]
		center /= members.size()
		var radius: float = 0.0
		for m in members:
			radius = maxf(radius, Vector2(points[m].x - center.x, points[m].z - center.z).length())
		patches.append({"at": center, "radius": radius, "count": members.size()})
	return patches


func _show_bursts(at: PackedVector3Array, radius: float) -> void:
	_burst_at = at
	_burst_radius = radius
	_burst_left = flash_time if not at.is_empty() else 0.0
	_draw_bursts()


## Placeholder: a disc on each burst, growing to the splash and fading.
func _draw_bursts() -> void:
	var mm: MultiMesh = _bursts.multimesh
	if _burst_left <= 0.0 or flash_time <= 0.0:
		_bursts.visible = false
		mm.instance_count = 0
		return
	var t: float = 1.0 - _burst_left / flash_time
	var r: float = _burst_radius * lerpf(burst_start_scale, 1.0, t)
	if mm.instance_count != _burst_at.size():
		mm.instance_count = _burst_at.size()
	var basis := Basis.from_scale(Vector3(r, 1.0, r))
	for i in _burst_at.size():
		mm.set_instance_transform(i, Transform3D(basis, _burst_at[i] + Vector3.UP * FlashRing.LIFT))
	_burst_material.albedo_color = Color(flash_color, flash_color.a * (1.0 - t))
	_bursts.visible = true
