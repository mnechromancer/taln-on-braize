class_name FallingStar
extends Node3D
## A full bar of Agony on the lane map (P2-35, spec v1.42, a test, off by
## default): Meteor's next held Heave needs no charge. The whole map opens, he
## points anywhere on it, and he falls there like a star: a strike star_radius
## wide, worth star_outpost_worth landings on an open outpost, and the ground
## burns for star_burn_seconds. Without it a full bar banks itself, since no
## Meteor skill on the lane is a catalyst. A tap still throws a plain Heave and
## keeps the star. While it is on the waves are star_wave_scale times as big.
##
## On with LaneTuning.star_on, or with --star after -- on the command line.
## Ctrl+8 (debug_grant_agony) fills the bar.

## The star is ready, and he fell: at, and how many it struck.
signal became_ready
signal thrown
## He points one, or calls it off.
signal pointing(aiming: bool)
signal fell(at: Vector3, hits: int)
## The ground has stopped burning.
signal burnt_out

const PALETTE: Palette = preload("res://data/art/palette.tres")
const FLAG := "--star"
const HOLD := &"falling_star"
const FIRE_ROLE := &"agony_dark"
const FIRE_LIFT := 0.05
## The scorched floor's opacity. On it burn fires, EDGE of them round the rim
## and INSIDE within it, each three tongues leaping at about FLICKER_RATE and
## leaning LEAN from upright, to face the camera. Three tongues and not lone
## spikes: from above those were taken for enemies.
const FIRE_ALPHA := 0.24
const EDGE := 15
const INSIDE := 8
const TONGUES: Array[Vector3] = [Vector3(-0.62, 0.8, 1.2), Vector3(0.6, 0.75, 1.0), Vector3(0.0, 1.1, 2.0)]
const TONGUE := [Vector2(-0.34, 0.0), Vector2(-0.5, 0.26), Vector2(-0.3, 0.6), Vector2(0.12, 1.0), Vector2(0.2, 0.62), Vector2(0.5, 0.3), Vector2(0.34, 0.0)]
## The bright heart of a tongue, as a share of it.
const HEART := 0.55
const LEAN := 0.7
const FLICKER_RATE := 9.0
## Seconds the fire takes to die down at the end.
const DYING := 2.0
## The streak behind him as he falls: its width at him, and its length.
const STREAK := Vector2(1.3, 16.0)
const BURN_TICK := 0.5
## The light he carries while the star is ready, and falling.
const GLOW_READY := 1.6
const GLOW_FALLING := 7.0
const GLOW_RANGE := 11.0

@export var tuning: LaneTuning
@export var taln: Taln
@export var swarm: SwarmServer
@export var catalysis: Catalysis

var on: bool = false
## The bar is full and the star not yet thrown; he is in the air as one.
var ready_to_fall: bool = false
var falling: bool = false
## Stars fallen this cycle.
var fallen: int = 0
## Where the ground burns, and for how long yet.
var burning_at: Vector3 = Vector3.ZERO
var burn_left: float = 0.0

var _tick_left: float = 0.0
var _heave: Heave
var _impact: Impact
var _fire: MeshInstance3D
var _fire_material := StandardMaterial3D.new()
var _flames: MultiMeshInstance3D
var _flame_spots: PackedVector3Array = []
var _streak: MeshInstance3D
var _glow: OmniLight3D


func _ready() -> void:
	on = tuning.star_on or FLAG in OS.get_cmdline_user_args()
	_build()
	tuning.wave_times = 1.0
	if not on:
		set_process(false)
		set_physics_process(false)
		return
	taln.agony.filled.connect(_on_filled)
	taln.landed.connect(_on_landed)
	taln.loadout.skill_added.connect(func(_skill: SkillDef, _behavior: SkillBehavior) -> void: _watch())
	_watch()


func _exit_tree() -> void:
	if on:
		taln.agony.gain_mult = 1.0


## A new cycle: no star, no fire.
func reset() -> void:
	fallen = 0
	burn_left = 0.0
	falling = false
	_fire.visible = false
	_flames.visible = false
	_streak.visible = false
	_set_ready(false)


## How many landings this one counts for on an outpost.
func worth() -> float:
	return tuning.star_outpost_worth if falling else 1.0


func _watch() -> void:
	_heave = taln.loadout.get_behavior(&"heave") as Heave
	_impact = taln.loadout.get_behavior(&"impact") as Impact
	# A full bar waits for the star. Another kit's banks itself, as before.
	catalysis.keep(HOLD, _can())
	taln.agony.gain_mult = tuning.star_agony_mult if _can() else 1.0
	tuning.wave_times = tuning.star_wave_scale if _can() else 1.0
	if not _can():
		return
	_heave.star_apex = tuning.star_apex
	_heave.star_gravity = tuning.star_gravity
	_heave.star_ready = ready_to_fall
	if not _heave.star_aimed.is_connected(_on_aimed):
		_heave.star_aimed.connect(_on_aimed)
		_heave.star_thrown.connect(_on_thrown)


func _on_filled() -> void:
	if _can():
		_set_ready(true)
		became_ready.emit()


## Whether he has what a star takes: Heave to throw him, Impact to strike.
func _can() -> bool:
	return _heave != null and _impact != null


func _set_ready(value: bool) -> void:
	ready_to_fall = value
	if _heave:
		_heave.star_ready = value


## While he points, Impact answers with the star's strike, so Heave's ring shows it.
func _on_aimed(aiming: bool) -> void:
	_impact.star_strike = Vector2(tuning.star_damage, tuning.star_radius) if aiming else Vector2.ZERO
	pointing.emit(aiming)


func _on_thrown() -> void:
	falling = true
	_set_ready(false)
	_impact.star_strike = Vector2(tuning.star_damage, tuning.star_radius)
	taln.agony.empty()
	thrown.emit()


func _on_landed(_fall_speed: float, at: Vector3) -> void:
	if not falling:
		return
	fallen += 1
	burning_at = at
	burn_left = tuning.star_burn_seconds
	_tick_left = BURN_TICK
	_fire.global_position = at + Vector3.UP * FIRE_LIFT
	_flames.global_position = at
	var rig: CameraRig = taln.loadout.camera_rig
	if rig:
		rig.add_trauma(tuning.star_trauma)
	# The others who hear the landing still ask what it is worth.
	_after_landing.call_deferred(at)


func _after_landing(at: Vector3) -> void:
	falling = false
	if is_instance_valid(_impact):
		_impact.star_strike = Vector2.ZERO
		fell.emit(at, _impact.last_hits)


func _physics_process(delta: float) -> void:
	if ready_to_fall and not taln.agony.is_locked:
		_set_ready(false)
	if burn_left <= 0.0:
		return
	burn_left = maxf(burn_left - delta, 0.0)
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left += BURN_TICK
		swarm.apply_damage_in_radius(burning_at, tuning.star_burn_radius, tuning.star_burn_damage * BURN_TICK, Damage.Type.VOID)
	if burn_left <= 0.0:
		burnt_out.emit()


func _process(_delta: float) -> void:
	_fire.visible = burn_left > 0.0
	_flames.visible = _fire.visible
	if _fire.visible:
		var left: float = clampf(burn_left / DYING, 0.0, 1.0)
		_fire_material.albedo_color.a = FIRE_ALPHA * left
		for i in _flame_spots.size():
			# Each leaps to its own beat, and turns over as it does.
			var beat: float = burn_left * (FLICKER_RATE + i % 5) + i * 1.7
			var size: float = (0.75 + 0.45 * fposmod(i * 0.618, 1.0)) * left
			var side: float = size * (1.0 if sin(beat * 0.5) > 0.0 else -1.0)
			_flames.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -LEAN)
					* Basis.from_scale(Vector3(side, maxf(size * (0.8 + 0.25 * sin(beat)), 0.01), maxf(size, 0.01))), _flame_spots[i]))
	_streak.visible = falling and taln.velocity.y < 0.0
	if _streak.visible:
		var back: Vector3 = -taln.velocity.normalized()
		var side: Vector3 = back.cross(Vector3.RIGHT).normalized()
		_streak.global_transform = Transform3D(Basis(side.cross(back), back, side).orthonormalized(),
				taln.get_global_transform_interpolated().origin + Vector3.UP + back * STREAK.y * 0.5)
	_glow.light_energy = GLOW_FALLING if falling else (GLOW_READY if ready_to_fall else 0.0)
	_glow.visible = _glow.light_energy > 0.0
	if _glow.visible:
		_glow.global_position = taln.get_global_transform_interpolated().origin + Vector3.UP * 1.5


func _build() -> void:
	_fire = MeshInstance3D.new()
	_fire.top_level = true
	_fire.visible = false
	_fire.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disc := CylinderMesh.new()
	disc.top_radius = tuning.star_burn_radius
	disc.bottom_radius = tuning.star_burn_radius
	disc.height = 0.02
	disc.radial_segments = 14
	_fire.mesh = disc
	_fire_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fire_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fire_material.albedo_color = Color(PALETTE.color(FIRE_ROLE), FIRE_ALPHA)
	# Drawn after PixelView's outline pass, as LandingWeight's craters are.
	_fire_material.render_priority = 1
	_fire.material_override = _fire_material
	add_child(_fire)
	_flames = MultiMeshInstance3D.new()
	_flames.top_level = true
	_flames.visible = false
	_flames.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _burning()
	many.instance_count = EDGE + INSIDE
	for i in EDGE:
		_flame_spots.append(Vector3.RIGHT.rotated(Vector3.UP, i * TAU / EDGE) * tuning.star_burn_radius * 0.94)
	# Spread evenly from the middle out, the same every time.
	for i in INSIDE:
		_flame_spots.append(Vector3.RIGHT.rotated(Vector3.UP, i * TAU * 0.381966) * tuning.star_burn_radius * 0.75 * sqrt((i + 0.5) / INSIDE))
	_flames.multimesh = many
	_flames.material_override = _flat(Color.WHITE)
	add_child(_flames)
	_streak = MeshInstance3D.new()
	_streak.top_level = true
	_streak.visible = false
	_streak.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tail := CylinderMesh.new()
	tail.top_radius = 0.0
	tail.bottom_radius = STREAK.x
	tail.height = STREAK.y
	tail.radial_segments = 6
	_streak.mesh = tail
	_streak.material_override = _flat(PALETTE.color(&"agony_light"))
	add_child(_streak)
	_glow = OmniLight3D.new()
	_glow.top_level = true
	_glow.visible = false
	_glow.light_color = PALETTE.color(&"agony_light")
	_glow.omni_range = GLOW_RANGE
	_glow.shadow_enabled = false
	add_child(_glow)


## One fire, upright and flat: three tongues, each with a bright heart before it.
func _burning() -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in TONGUES.size():
		var tongue: Vector3 = TONGUES[k]
		_tongue(made, tongue, 0.04 * k, PALETTE.color(FIRE_ROLE))
		_tongue(made, Vector3(tongue.x, tongue.y * HEART, tongue.z * HEART), 0.04 * k + 0.02, PALETTE.color(&"agony_light"))
	return made.commit()


## at: where across, how wide, how tall.
func _tongue(made: SurfaceTool, at: Vector3, z: float, color: Color) -> void:
	made.set_color(color)
	for i in TONGUE.size():
		for corner: Vector2 in [Vector2(0.0, 0.25), TONGUE[i], TONGUE[(i + 1) % TONGUE.size()]]:
			made.add_vertex(Vector3(at.x + corner.x * at.y, corner.y * at.z, z))


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


func _unhandled_input(event: InputEvent) -> void:
	if on and OS.is_debug_build() and event.is_action_pressed("debug_grant_agony"):
		taln.agony.add(taln.agony.tuning.meter_max, &"debug")
