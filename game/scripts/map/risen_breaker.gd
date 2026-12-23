class_name RisenBreaker
extends Node3D
## A lane's breaker that gets up (P2-36, spec v1.45, a test, off by default).
## Once its outposts have fallen it rises and walks down the lane to the
## Well, and the waves come out wherever it is. Standing in its ring no longer
## wears it: a landing strikes it as hard as Impact strikes anything, towers
## shoot it first, and the constructs strike at its feet and slow it. A wall
## draws it, and what stands in its way it breaks before it goes on. At the
## Well it strikes the heart until one of them falls.
##
## Its Health is the lane's hold (LaneMap.hold_left) in other units, so the
## HUD, the fall and the end of the cycle read it as they read a breaker that
## stands. It moves the lane's BreakerSite, with the ring, the guard and its
## own body. The lane map makes one for each lane, ticks it and hands it
## landings.
##
## On with LaneTuning.risen_on, or with --walk after -- on the command line.

signal rose(risen: RisenBreaker)
## Something struck it for amount: BY_TALN, BY_TOWER or BY_CONSTRUCT.
signal struck(risen: RisenBreaker, amount: float, by: StringName)

enum State { WAITING, RISING, WALKING, FALLEN }

const FLAG := "--walk"
const BY_TALN := &"taln"
const BY_TOWER := &"tower"
const BY_CONSTRUCT := &"construct"
const PALETTE: Palette = preload("res://data/art/palette.tres")
const MODEL: PackedScene = preload("res://art/models/shelf_breaker.glb")
const BODY_ROLE := &"ground_mid"
const BLOW_ROLE := &"threat"
const BLOW_TIME := 0.25
## The Shelf's breaker at this size stands in the lane's ring; until it rises
## it squats this far into the ground, as a share of its height.
const SIZE := 0.62
const HEIGHT := 7.7
const SQUAT := 0.55
## It walks as a tripod is walked across a floor: tipped onto its feet in
## turn, this long a step (m), tipping and turning this far (radians) and
## lifting this high.
const STEP := 1.9
const TIP := 0.075
const TURN := 0.13
const LIFT := 0.35
## How far a blow throws it back (radians), and how fast that passes.
const JOLT := 0.12
const JOLT_DECAY := 5.0
## Feet nearer Taln than this shake the camera.
const SHAKE_RANGE := 30.0
## From the camera its bowl covers the ground this far behind it, this wide
## (m); with Taln there it goes thin enough to see him through.
const HIDES_AT := 5.6
const HIDES_WIDE := 3.2
const THIN := 0.3
const THIN_RATE := 5.0
## Seconds a landing's amount stays by its name.
const HIT_SHOWN := 1.6

var map: LaneMap
var lane: Region
var tuning: LaneTuning
var state: State = State.WAITING
## What the last landing did to it, while that is shown.
var last_hit: float = 0.0
var hit_left: float = 0.0
## Its pace now (m/s): 0 while something stops it.
var pace: float = 0.0

var _left: float = 0.0
var _blow_left: float = 0.0
var _stride: float = 0.0
var _jolt: float = 0.0
var _body: Node3D
var _skin: StandardMaterial3D = SetupSpot.bright(BODY_ROLE)
var _seams: StandardMaterial3D = SetupSpot.bright(BreakerSite.WAITING_ROLE)
var _flash: FlashRing


static func is_on(lane_tuning: LaneTuning) -> bool:
	return lane_tuning.risen_on or FLAG in OS.get_cmdline_user_args()


func _ready() -> void:
	_body = MODEL.instantiate()
	_body.name = "Body"
	_body.scale = Vector3.ONE * SIZE
	add_child(_body)
	# Drawn after PixelView's outline pass while it is thin, as FlashRing is.
	_skin.render_priority = 1
	_seams.render_priority = 1
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in piece.mesh.get_surface_count():
			var source: Material = piece.mesh.surface_get_material(i)
			var seam: bool = source != null and StringName(source.resource_name) == BreakerSite.SEAM_MATERIAL
			piece.set_surface_override_material(i, _seams if seam else _skin)
	_flash = FlashRing.new()
	_flash.color = PALETTE.color(BLOW_ROLE)
	_flash.time = BLOW_TIME
	add_child(_flash)
	_pose(0.0)


func _process(delta: float) -> void:
	var hidden: bool = is_up() and map.camera_rig() != null and map.camera_rig().target != null \
			and _gap(map.camera_rig().target.global_position + Vector3.BACK * HIDES_AT) <= HIDES_WIDE
	var alpha: float = move_toward(_skin.albedo_color.a, THIN if hidden else 1.0, THIN_RATE * delta)
	for material: StandardMaterial3D in [_skin, _seams]:
		material.albedo_color.a = alpha
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED


## A new cycle: back at the lane's end, whole.
func reset() -> void:
	state = State.WAITING
	pace = 0.0
	hit_left = 0.0
	_left = 0.0
	_blow_left = 0.0
	_stride = 0.0
	_jolt = 0.0
	_seams.albedo_color = PALETTE.color(BreakerSite.WAITING_ROLE)
	lane.site.global_position = map.site_home(lane)
	lane.site.reset_physics_interpolation()
	_pose(0.0)


## Whether it has got up and not yet fallen.
func is_up() -> bool:
	return state == State.RISING or state == State.WALKING


func is_walking() -> bool:
	return state == State.WALKING


## What is left of it, 0 to 1.
func health_share() -> float:
	return clampf(map.hold_left.get(lane, 0.0) / tuning.breaker_hold_seconds, 0.0, 1.0)


## How far it still has to go to the Well (m).
func way_left() -> float:
	return _gap(map.well_position)


func fall() -> void:
	state = State.FALLEN
	pace = 0.0
	_seams.albedo_color = PALETTE.color(BreakerSite.FALLEN_ROLE)
	_pose(0.0)


## Whether something reach across, at at, reaches it.
func is_reached(at: Vector3, reach: float) -> bool:
	return is_up() and _gap(at) <= reach + tuning.risen_radius


## Something strikes it for amount.
func strike(amount: float, by: StringName) -> void:
	if not is_up() or amount <= 0.0 or Cycle.director().outcome != Cycle.Outcome.NONE:
		return
	struck.emit(self, amount, by)
	map.wear_share(lane, amount / tuning.risen_hp)


## Taln lands at at, falling at fall_speed: Impact's own damage, less the
## farther from its middle, down to risen_edge_share where Impact ends.
## Returns what it did.
func land(at: Vector3, fall_speed: float, impact: Impact) -> float:
	if not is_up() or impact == null:
		return 0.0
	var blow: Vector2 = impact.strike_for(fall_speed)
	var reach: float = blow.y + tuning.risen_radius
	var gap: float = _gap(at)
	if blow.x <= 0.0 or gap > reach:
		return 0.0
	var amount: float = blow.x * lerpf(1.0, tuning.risen_edge_share, gap / reach)
	last_hit = amount
	hit_left = HIT_SHOWN
	_jolt = JOLT
	strike(amount, BY_TALN)
	return amount


## Where a construct of the line stands to strike it: before it, on the
## Well's side, abreast.
func stand_for(across: float) -> Vector3:
	var at: Vector3 = lane.site.global_position
	var home: float = signf(map.well_position.z - at.z)
	return at + Vector3(across * tuning.risen_stand_spread, 0.0, home * tuning.risen_radius)


## The map calls this each physics frame that isn't paused.
func tick(delta: float) -> void:
	hit_left = maxf(hit_left - delta, 0.0)
	_jolt = maxf(_jolt - _jolt * JOLT_DECAY * delta, 0.0)
	match state:
		State.WAITING:
			if map.is_open(lane):
				state = State.RISING
				_left = tuning.risen_rise_seconds
				_shake(1.0)
				rose.emit(self)
		State.RISING:
			_left -= delta
			if _left <= 0.0:
				state = State.WALKING
				_shake(1.0)
		State.WALKING:
			_walk(delta)
	_pose(delta)


func _walk(delta: float) -> void:
	pace = 0.0
	_blow_left = maxf(_blow_left - delta, 0.0)
	var at: Vector3 = lane.site.global_position
	var target: Structure = _in_its_way()
	if target == null and way_left() <= map.lane_tuning.well_body_radius + tuning.risen_radius:
		target = map.heart
	if is_instance_valid(target):
		if _blow_left <= 0.0:
			_blow_left = tuning.risen_blow_interval
			_jolt = JOLT
			_flash.show_at(target.global_position, tuning.risen_radius)
			_shake(0.6)
			target.take_damage(tuning.risen_blow)
		return
	var shoving: int = 0
	for ally in map.allies(lane):
		shoving += 1 if _gap(ally.global_position) <= tuning.risen_radius + ally.strike_radius else 0
	pace = tuning.risen_speed / (1.0 + tuning.risen_ally_slow * shoving)
	var wall: SetupWall = _wall_ahead()
	var toward_x: float = wall.global_position.x if wall else map.site_home(lane).x
	at.x = move_toward(at.x, toward_x, tuning.risen_turn_speed * delta)
	at.z = move_toward(at.z, map.well_position.z, pace * delta)
	lane.site.global_position = at
	var before: int = int(_stride)
	_stride += pace * delta / STEP
	if int(_stride) != before:
		_shake(0.35)


## The nearest setup close before it that its body can't pass.
func _in_its_way() -> Structure:
	var best: Structure = null
	var best_ahead: float = tuning.risen_radius + tuning.risen_reach
	for spot in map.spots:
		var setup: Structure = spot.standing if is_instance_valid(spot.standing) else null
		if setup == null:
			continue
		var ahead: float = _ahead(setup.global_position)
		var beside: float = absf(setup.global_position.x - lane.site.global_position.x)
		if ahead >= 0.0 and ahead <= best_ahead and beside <= setup.reach() + tuning.risen_reach:
			best = setup
			best_ahead = ahead
	return best


## The nearest wall before it, close enough to draw it.
func _wall_ahead() -> SetupWall:
	var best: SetupWall = null
	var best_ahead: float = INF
	for spot in map.spots:
		var wall: SetupWall = spot.standing as SetupWall if is_instance_valid(spot.standing) else null
		if wall == null:
			continue
		var ahead: float = _ahead(wall.global_position)
		if ahead >= 0.0 and ahead <= wall.post_pull and ahead < best_ahead:
			best = wall
			best_ahead = ahead
	return best


## How far at is before it on its way to the Well (m, less than 0 behind it).
func _ahead(at: Vector3) -> float:
	var z: float = lane.site.global_position.z
	return (at.z - z) * signf(map.well_position.z - z)


func _gap(at: Vector3) -> float:
	var here: Vector3 = lane.site.global_position
	return Vector2(at.x - here.x, at.z - here.z).length()


func _shake(share: float) -> void:
	var rig: CameraRig = map.camera_rig()
	if rig and rig.target:
		var near: float = 1.0 - clampf(_gap(rig.target.global_position) / SHAKE_RANGE, 0.0, 1.0)
		rig.add_trauma(tuning.risen_trauma * share * near)


func _pose(_delta: float) -> void:
	var down: float = 1.0
	match state:
		State.RISING:
			down = smoothstep(0.0, 1.0, _left / maxf(tuning.risen_rise_seconds, 0.01))
		State.WALKING:
			down = 0.0
		State.FALLEN:
			down = 1.0
	# The beacon marks a breaker that waits; this one would carry it through its middle.
	lane.site.show_beacon(not is_up())
	# Tipped onto one side, then the other; upright as each foot comes down.
	var swing: float = sin(_stride * PI)
	_body.position.y = -HEIGHT * SQUAT * down + absf(swing) * LIFT
	_body.rotation = Vector3(-_jolt, swing * TURN, swing * TIP)
