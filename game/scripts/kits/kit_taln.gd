class_name KitTaln
extends Taln
## Taln on the four-kit run (P2-41, spec v1.54): the same body with momentum.
## Over a run he slides on what he has left, and steers it. He is thrown by
## calling launch(); in the air he bends his way a little and comes down where
## his speed takes him. What he does when he hits stone at speed, or lands,
## is a kit's to say (Meteor's): without one he stops against it.
##
## He can also go under the map (go_under) and run there, unhurt, until he
## comes up again (rise).
##
## Nothing here reads the keyboard: KitHands sets wish and looks and calls the
## rest, and so do the bots and the checks.

## On his feet, in the air, under the map, or down.
enum State { GROUND, AIR, UNDER, DOWN }

## Flatter than this he can stand on it.
const STANDABLE := 0.6
## The ground is looked for this far under his feet.
const FEEL := 0.12
const LIFT := 0.02
const TURNS := 4
## The ground is at 0 everywhere: so far under it he can only have been pressed through.
const LOWEST := -3.0

## He came down hard enough to count: his whole speed as he hit, and the part
## of it that was a fall.
signal came_down(speed: float, fall: float)
## He ran into stone; kits hear it through meets, this is for looks and sound.
signal met_stone(speed: float, normal: Vector3, stone: Object, bounced: bool)
signal left_ground(speed: float)
signal went_under
signal rose(hits: int)
signal went_down
signal came_back
## Somebody or something got him, from that place.
signal struck(amount: float, from: Vector3)
## Whose it was, by its picture; empty where nobody says.
var struck_by: StringName = &""
## So much of a blow counts (KitStory.taken, PlaySettings.hard).
var takes: float = 1.0
## So many times as fast his Health comes back (KitCycle).
var mends: float = 1.0

## Where he is told to run: flat, no longer than 1.
var wish: Vector3 = Vector3.ZERO
## The way the camera looks (radians, 0 up the lane). While faces_look he turns to it.
var looks: float = 0.0
var faces_look: bool = false
## A kit's hold on his run (sighted he walks): multiplies wish.
var pace: float = 1.0
## How much of the ground's hold on him is left as he slides (KitKnack.SLIDE).
var grip: float = 1.0
## This many times as fast under the map (KitRun: a road whose outpost is down).
var under_pace: float = 1.0
var state: State = State.GROUND
## Seconds since he last stood after a fall, and since he was last hurt.
var since_landing: float = 9.0
var since_hurt: float = 99.0
## Dropping: he turned what was left of a throw straight down.
var dropping: bool = false
var leap_left: float = 0.0
var under_left: float = 0.0
## Going under, 0 to 1.
var depth_share: float = 0.0
## Where he comes back after going down.
var home: Vector3 = Vector3.ZERO
## The ground he may be on (x, z).
var bounds: Rect2 = Rect2()
var swarm: SwarmServer
## A kit's answer to hitting stone: (normal, stone) -> bool, true if it has set velocity.
var meets: Callable
## A kit's answer to a landing: (speed, fall), before he goes on; it may set velocity.
var lands: Callable
## Asked where he comes up from under the map: the KitStone over that place, or null.
var over_him: Callable
## Times he went down this run.
var downs: int = 0
## Where he was under the map when he last came up.
var rose_from: Vector3 = Vector3.ZERO

var body: KitBodyTuning
var _down_left: float = 0.0
var _safe_left: float = 0.0

@onready var _model: Node3D = $Body


func _ready() -> void:
	super._ready()
	body = tuning as KitBodyTuning
	home = global_position
	health.damaged.connect(func(_amount: float, _type: Damage.Type) -> void: since_hurt = 0.0)
	health.depleted.connect(_go_down)


## A blow at him from that place: whoever strikes him says where from, and the HUD
## shows him (KitBlows), with whose picture, if it is more than a bite.
func take_blow(amount: float, from: Vector3, type: Damage.Type = Damage.Type.KINETIC, by: StringName = &"") -> void:
	# Before the blow: it may throw him down, and then somebody asks whose it was.
	var before: StringName = struck_by
	struck_by = by
	var took: float = health.damage(amount * takes, type)
	if took > 0.0:
		struck.emit(took, from)
	else:
		struck_by = before


## His speed over the ground, and all of it.
func speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func whole_speed() -> float:
	return velocity.length()


func is_up() -> bool:
	return state != State.DOWN


## His Health comes back just now.
func is_mending() -> bool:
	return health.current < tuning.max_health - 0.01 and (state == State.UNDER or (state != State.DOWN and since_hurt > body.mend_delay))


## How near he is to going down: 0 while he has enough, 1 with nothing left.
func last_of_it() -> float:
	return 0.0 if state == State.DOWN else clampf(1.0 - health.current / maxf(tuning.max_health * body.last_share, 0.01), 0.0, 1.0)


## On the map where they can see him, not under it and not down.
func in_reach() -> bool:
	return state == State.GROUND or state == State.AIR


## The way a bearing looks (radians; 0 is up the lane, -Z).
static func way(bearing: float) -> Vector3:
	return Vector3(-sin(bearing), 0.0, -cos(bearing))


static func bearing_of(flat: Vector3) -> float:
	return atan2(-flat.x, -flat.z)


func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		return
	since_landing += delta
	since_hurt += delta
	leap_left = maxf(0.0, leap_left - delta)
	under_left = maxf(0.0, under_left - delta)
	if _safe_left > 0.0:
		_safe_left -= delta
		if _safe_left <= 0.0:
			health.set_invulnerable(&"kit", false)
	if state != State.DOWN and since_hurt > body.mend_delay:
		health.heal(body.mend_rate * mends * delta)
	move_direction = wish * pace
	match state:
		State.DOWN:
			_down_left -= delta
			if _down_left <= 0.0:
				_come_back()
		State.UNDER:
			_run_under(delta)
		State.GROUND:
			_run(delta)
		State.AIR:
			_fly(delta)
	if global_position.y < LOWEST:
		# Something big pressed him through the ground. Nothing down there stops him.
		global_position = room_near(global_position)
		velocity = Vector3.ZERO
		reset_physics_interpolation()
	airborne = state == State.AIR
	launched = airborne
	_face(delta)


# --- on his feet -----------------------------------------------------------------

func _run(delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var fast: float = flat.length()
	var run: float = body.move_speed * get_speed_multiplier()
	if fast > run + 0.4:
		# He slides: what he has over a run wears off, and he bends it a little.
		var bearing: float = bearing_of(flat)
		var to: float = angle_difference(bearing, bearing_of(wish)) if not wish.is_zero_approx() else 0.0
		var pushes_back: bool = absf(to) > 2.2
		var most: float = deg_to_rad(body.slide_turn_deg) * delta
		if not pushes_back:
			bearing += clampf(to, -most, most)
		var hold: float = body.slide_grip * grip * (body.slide_brake_mult if pushes_back else 1.0)
		flat = way(bearing) * maxf(run, fast - hold * delta)
	else:
		var rate: float = body.stop_rate if move_direction.is_zero_approx() else body.run_rate
		flat = flat.lerp(move_direction * run, 1.0 - exp(-rate * delta))
	velocity = Vector3(flat.x, 0.0, flat.z)
	global_position.y += LIFT
	_step_onto(velocity * delta)
	_travel(delta)
	if state == State.GROUND:
		_feel_ground()


## Onto anything no taller than a step.
func _step_onto(motion: Vector3) -> void:
	if motion.length_squared() < 0.000001:
		return
	var blocked := KinematicCollision3D.new()
	if not test_move(global_transform, motion, blocked) or blocked.get_normal().y > STANDABLE:
		return
	var up: Transform3D = global_transform.translated(Vector3.UP * body.step_height)
	if not test_move(global_transform, Vector3.UP * body.step_height) \
			and not test_move(up, motion.normalized() * (motion.length() + body.capsule_radius)):
		global_position.y += body.step_height


## Down to the ground, or off an edge.
func _feel_ground() -> void:
	var under := KinematicCollision3D.new()
	var reach: Vector3 = Vector3.DOWN * (body.step_height + FEEL)
	if test_move(global_transform, reach, under) and under.get_normal().y > STANDABLE:
		global_position += under.get_travel()
	else:
		state = State.AIR
		velocity.y = 0.0


# --- in the air ------------------------------------------------------------------

func _fly(delta: float) -> void:
	velocity.y -= body.gravity * _launch_gravity * delta
	if not dropping:
		velocity.x += wish.x * body.air_acceleration * delta
		velocity.z += wish.z * body.air_acceleration * delta
	_travel(delta)


## Off the ground with this velocity (m/s), whoever throws him.
func launch(velocity_in: Vector3, gravity_mult: float = 1.0) -> void:
	if frozen or state == State.DOWN or state == State.UNDER:
		return
	velocity = velocity_in.limit_length(body.top_speed * 1.2)
	_launch_gravity = gravity_mult
	dropping = false
	state = State.AIR
	global_position.y += LIFT * 2.0
	left_ground.emit(whole_speed())
	launched_by.emit(velocity)


## What is left of this throw, straight down.
func drop() -> bool:
	if state != State.AIR or dropping:
		return false
	var had: float = whole_speed()
	dropping = true
	velocity.x *= body.drop_keep
	velocity.z *= body.drop_keep
	velocity.y = -minf(body.top_speed, maxf(body.drop_speed, had * body.drop_speed_share + body.drop_speed_add))
	return true


## Out of there: a leap the way he runs, or away from where he looks.
func leap() -> bool:
	if state != State.GROUND or leap_left > 0.0:
		return false
	var dir: Vector3 = wish.normalized() if not wish.is_zero_approx() else way(looks + PI)
	leap_left = body.leap_cooldown
	keep_safe(body.leap_safe_time)
	var up: float = sqrt(2.0 * body.gravity * body.leap_height)
	launch(dir * (body.leap_distance / (2.0 * up / body.gravity)) + Vector3.UP * up)
	return true


# --- both ------------------------------------------------------------------------

## Moves him by his velocity for this long, bouncing, stopping or landing on
## what he meets on the way.
func _travel(delta: float) -> void:
	var left: float = delta
	for turn in TURNS:
		var motion: Vector3 = velocity * left
		if motion.length_squared() < 0.0000001:
			return
		var hit: KinematicCollision3D = move_and_collide(motion)
		if hit == null:
			break
		left *= clampf(hit.get_remainder().length() / motion.length(), 0.0, 1.0)
		var normal: Vector3 = hit.get_normal()
		if normal.y > STANDABLE:
			if state == State.AIR:
				if velocity.y <= 0.0:
					_land()
					return
			velocity.y = maxf(velocity.y, 0.0)
		elif normal.y < -STANDABLE:
			velocity.y = minf(velocity.y, 0.0)
		else:
			_meet(Vector3(normal.x, 0.0, normal.z).normalized(), hit.get_collider())
			# On an edge too steep to stand on he slides off. He hung there before, for good,
			# and fell faster and faster without falling (P2-109).
			if state == State.AIR:
				velocity = _off_edge(velocity, normal)
		if state == State.DOWN or state == State.UNDER:
			return
	if bounds.has_area():
		_keep_in()


static func _off_edge(going: Vector3, normal: Vector3) -> Vector3:
	return going - normal * minf(going.dot(normal), 0.0)


## Whoever is told may set velocity itself; otherwise he loses what went into the stone.
func _meet(normal: Vector3, stone: Object) -> void:
	var into: float = velocity.dot(normal)
	if into >= 0.0:
		return
	var had: float = whole_speed()
	var answered: bool = meets.is_valid() and meets.call(normal, stone)
	if not answered:
		velocity -= normal * velocity.dot(normal)
	if -into > 2.0 or answered:
		met_stone.emit(had, normal, stone, answered)


func _keep_in() -> void:
	var at: Vector3 = global_position
	var inside := Vector3(clampf(at.x, bounds.position.x, bounds.end.x), at.y, clampf(at.z, bounds.position.y, bounds.end.y))
	if inside.is_equal_approx(at):
		return
	var out: Vector3 = (inside - at).normalized()
	global_position = inside
	_meet(out, null)


func _land() -> void:
	var had: float = whole_speed()
	var fall: float = -velocity.y
	velocity.y = 0.0
	state = State.GROUND
	_launch_gravity = 1.0
	since_landing = 0.0
	if fall >= body.landing_speed:
		if lands.is_valid():
			lands.call(had, fall)
		came_down.emit(had, fall)
		landed.emit(fall, global_position)
	if state == State.GROUND:
		dropping = false


func _face(delta: float) -> void:
	var to: float = rotation.y
	var rate: float = 14.0
	if faces_look and state != State.DOWN:
		to = looks
		rate = 20.0
	elif speed() > 1.0:
		to = bearing_of(velocity)
	elif not wish.is_zero_approx():
		to = bearing_of(wish)
	rotation.y += angle_difference(rotation.y, to) * minf(1.0, delta * rate)


# --- under the map ---------------------------------------------------------------

func go_under() -> bool:
	if state != State.GROUND or under_left > 0.0:
		return false
	state = State.UNDER
	collision_mask = 0
	collision_layer = 0
	health.set_invulnerable(&"under", true)
	if swarm:
		swarm.set_target_untouchable(true)
	went_under.emit()
	return true


## He comes up where he is, on top of the stone if there is one over him, or as
## near as there is room, and throws off whoever stands there.
func rise() -> bool:
	if state != State.UNDER:
		return false
	collision_mask = 1
	collision_layer = 1
	rose_from = global_position
	global_position = _top_of_it(global_position)
	depth_share = 0.0
	_sink(0.0)
	state = State.GROUND
	velocity = Vector3(velocity.x, 0.0, velocity.z).limit_length(body.move_speed)
	health.set_invulnerable(&"under", false)
	keep_safe(0.35)
	under_left = body.under_cooldown
	var hits: int = 0
	if swarm:
		swarm.set_target_untouchable(false)
		swarm.set_striker(0)
		swarm.set_art(KitFused.UNDER)
		hits = swarm.blast(global_position, body.rise_radius, body.rise_damage, Damage.Type.KINETIC,
				body.rise_push, body.rise_push * 0.7, 2.0)
		swarm.stagger_in_radius(global_position, body.rise_radius, body.rise_stagger)
	launch(velocity + Vector3.UP * body.rise_speed)
	rose.emit(hits)
	return true


func _run_under(delta: float) -> void:
	depth_share = minf(1.0, depth_share + delta / maxf(body.under_seconds, 0.01))
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).lerp(wish * body.under_speed * under_pace, 1.0 - exp(-10.0 * delta))
	velocity = flat
	global_position += flat * delta
	if bounds.has_area():
		global_position.x = clampf(global_position.x, bounds.position.x, bounds.end.x)
		global_position.z = clampf(global_position.z, bounds.position.y, bounds.end.y)
	global_position.y = 0.0
	_sink(depth_share)
	health.heal(body.under_mend_rate * delta)


## Only what is drawn goes down: he stays on the map's plane, so everything
## that measures from him still does.
func _sink(share: float) -> void:
	_model.position.y = -body.under_depth * smoothstep(0.0, 1.0, share)


## On top of the stone over this place (P2-67), or the nearest room on the ground.
func _top_of_it(at: Vector3) -> Vector3:
	var stone: KitStone = over_him.call(at) if over_him.is_valid() else null
	if stone:
		var spot: Vector3 = stone.stand_on(at, body.capsule_radius)
		spot.y += LIFT * 2.0
		if not test_move(Transform3D(global_basis, spot), Vector3.UP * 0.01, null, 0.001, true):
			return spot
	return room_near(at)


## The nearest place to at where he fits.
func room_near(at: Vector3) -> Vector3:
	at.y = LIFT * 2.0
	for ring in 24:
		var out: float = ring * 0.5
		var spokes: int = 1 if ring == 0 else 12
		for spoke in spokes:
			var spot: Vector3 = at + Vector3(sin(TAU * spoke / spokes), 0.0, cos(TAU * spoke / spokes)) * out
			if bounds.has_area() and not bounds.has_point(Vector2(spot.x, spot.z)):
				continue
			if not test_move(Transform3D(global_basis, spot), Vector3.UP * 0.01, null, 0.001, true):
				return spot
	return at


# --- going down and coming back --------------------------------------------------

## Nobody can hurt him for this long.
func keep_safe(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_safe_left = maxf(_safe_left, seconds)
	health.set_invulnerable(&"kit", true)


## How much of the time he lies there is over.
func down_share() -> float:
	return 1.0 - _down_left / body.down_seconds


func _go_down() -> void:
	if state == State.DOWN:
		return
	state = State.DOWN
	velocity = Vector3.ZERO
	dropping = false
	downs += 1
	_down_left = body.down_seconds
	health.set_invulnerable(&"down", true)
	if swarm:
		swarm.set_target_untouchable(true)
	went_down.emit()


func _come_back() -> void:
	reset_body(home)
	keep_safe(body.back_safe_time)
	came_back.emit()


## On his feet at a place, with everything back.
func reset_body(at: Vector3) -> void:
	state = State.GROUND
	velocity = Vector3.ZERO
	wish = Vector3.ZERO
	dropping = false
	depth_share = 0.0
	_sink(0.0)
	_launch_gravity = 1.0
	leap_left = 0.0
	under_left = 0.0
	since_hurt = 99.0
	collision_mask = 1
	collision_layer = 1
	global_position = at
	reset_physics_interpolation()
	health.set_invulnerable(&"down", false)
	health.set_invulnerable(&"under", false)
	health.refill()
	if swarm:
		swarm.set_target_untouchable(false)


# --- looking ahead ---------------------------------------------------------------

## Where he would go if he left the ground like this: the places on the way
## (one every few frames), the stones he would come off, and where and how
## fast he would land. bounces: how he leaves a stone, (velocity, normal,
## stone) -> velocity; without one he stops there.
func foresee(start: Vector3, bounces: Callable = Callable(), most: int = 140, from: Vector3 = global_position) -> Dictionary:
	const STEP := 1.0 / 20.0
	var at := Transform3D(global_basis, from + Vector3.UP * LIFT * 2.0)
	var going: Vector3 = start
	var path := PackedVector3Array([at.origin])
	var hits := PackedVector3Array()
	var hit := KinematicCollision3D.new()
	for i in most:
		# Half the fall before the step and half after: the arc of a finer step.
		going.y -= body.gravity * STEP * 0.5
		var motion: Vector3 = going * STEP
		going.y -= body.gravity * STEP * 0.5
		if test_move(at, motion, hit):
			at.origin += hit.get_travel()
			var normal: Vector3 = hit.get_normal()
			if normal.y > STANDABLE and going.y <= 0.0:
				break
			var flat: Vector3 = Vector3(normal.x, 0.0, normal.z).normalized()
			if absf(normal.y) <= STANDABLE and going.dot(flat) < 0.0:
				hits.append(at.origin)
				if bounces.is_valid():
					going = bounces.call(going, flat, hit.get_collider())
				else:
					going -= flat * going.dot(flat)
			elif normal.y < 0.0:
				going.y = minf(going.y, 0.0)
			if absf(normal.y) <= STANDABLE:
				going = _off_edge(going, normal)
		else:
			at.origin += motion
			if bounds.has_area() and not bounds.has_point(Vector2(at.origin.x, at.origin.z)):
				var inside := Vector3(clampf(at.origin.x, bounds.position.x, bounds.end.x), at.origin.y,
						clampf(at.origin.z, bounds.position.y, bounds.end.y))
				var out: Vector3 = (inside - at.origin).normalized()
				at.origin = inside
				if going.dot(out) < 0.0:
					hits.append(at.origin)
					if bounces.is_valid():
						going = bounces.call(going, out, null)
					else:
						going -= out * going.dot(out)
		path.append(at.origin)
	path.append(at.origin)
	return {"path": path, "hits": hits, "to": at.origin, "speed": going.length()}
