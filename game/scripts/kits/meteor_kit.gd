class_name MeteorKit
extends Kit
## Meteor on the four-kit run (P2-41, spec v1.54): he throws himself, and how
## fast he comes down is how hard he hits. He slides on with most of it,
## comes off stone with a little more, and the next throw adds to what he has.
##
## Left: a strike, harder the faster he goes. Right: the throw. Tapped, he
## leaps to where he looks. Held, he winds up and sees the whole map, and lets
## go to land where he has put the ring. Held as he hits a stone, he hangs
## there and picks the way out. Q: the Cairn.

## He came down, or off a stone, and went on with what he had.
signal kept_speed

const CAIRN := &"cairn"

@export var tuning: KitMeteorTuning = preload("res://data/tuning/kits/kit_meteor_tuning.tres")

## Winding up: seconds, or -1. And what he had as he began.
var wound: float = -1.0
var had: float = 0.0
## Where the ring is, once the map is out: over the ground from him.
var aim: Vector3 = Vector3.ZERO
var aiming: bool = false
## He hangs on a stone: which way is out, how fast he was, for how long yet.
var caught: bool = false
var out_normal: Vector3 = Vector3.ZERO
## In the air because he threw himself (not a leap, not a tower under him).
var thrown: bool = false
var chain: int = 0
var best_chain: int = 0
var bounces: int = 0
var landings: int = 0
var fastest: float = 0.0
## The speed he went under the ground with.
var dive: float = 0.0
## Shift is held: a drop goes through the ground.
var wants_under: bool = false
## Where he left the ground, for the kits that answer to it.
var left_at: Vector3 = Vector3.ZERO

var _down: bool = false
var _pressed_at: float = -9.0
var _dragged: float = 0.0
var _caught_speed: float = 0.0
var _kept_times: int = 0
var _caught_left: float = 0.0
var _strike_left: float = 0.0
var _landed_speed: float = 0.0
var _counted: bool = true
var _clock: float = 0.0
var _trampled: Dictionary[int, float] = {}
var _cairn: KitCairn
var _auto_left: float = 0.0
var _auto_cairn_left: float = 0.0
## The pillars the throw he is shown would bring down: where each would lie.
var _falls: Array[Array] = []
## Going on along the ground (KitKnack.SLIDE): seconds yet. And whether he has hung in the
## air since he left it (KitKnack.HANG).
var _slide_left: float = 0.0
var _has_hung: bool = false
## Until stones come down round him again (KitKnack.STAR).
var _star_left: float = 0.0


func _set_up() -> void:
	id = &"meteor"
	order = [CAIRN]
	# He begins far off from everybody, and it is what gets him there.
	shown_first = &"right"
	keys = {CAIRN: &"q"}
	taln.meets = _meet
	taln.lands = _land
	taln.rose.connect(_on_rose)
	camera.dragged.connect(_on_dragged)


func _reset() -> void:
	wound = -1.0
	caught = false
	thrown = false
	chain = 0
	best_chain = 0
	bounces = 0
	landings = 0
	fastest = 0.0
	_kept_times = 0
	dive = 0.0
	_trampled.clear()
	_slide_left = 0.0
	_has_hung = false
	_star_left = 0.0
	taln.grip = 1.0
	_cairn = null
	_auto_left = 2.0
	_auto_cairn_left = 0.0


## What a blow does at this speed, and how far it reaches.
func damage_at(speed: float) -> float:
	return speed * speed * tuning.damage_share * power()


func radius_at(speed: float) -> float:
	return tuning.radius_base + speed * tuning.radius_share


# --- his buttons -----------------------------------------------------------------

func press(button: StringName) -> void:
	match button:
		RIGHT:
			_push()
		CAIRN:
			if is_ready(CAIRN) and set_cairn(camera.ground_point(tuning.cairn_range)):
				used.emit(CAIRN, false)
				run.feel.gives(CAIRN)


func release(button: StringName) -> void:
	if button == RIGHT:
		_let_fly()


func let_go() -> void:
	_down = false
	_stop_winding()
	if caught:
		_leave(KitTaln.way(camera.yaw))


func _stop_winding() -> void:
	wound = -1.0
	aiming = false
	if camera and camera.view == KitCamera.View.MAP:
		camera.set_view(KitCamera.View.BEHIND)


func _push() -> void:
	_down = true
	_pressed_at = _clock
	_dragged = 0.0
	aiming = false
	if taln.state == KitTaln.State.GROUND:
		_begin_wind()


## He goes on with all of it. In words only the first few times in a run: after
## that the gauge round the mark says it (KitHud.KitCross).
func _kept(words: String) -> void:
	_kept_times += 1
	if _kept_times <= tuning.kept_said:
		run.say(words)
	kept_speed.emit()


func _begin_wind() -> void:
	# Right after a landing he still has all of it.
	var clean: bool = taln.since_landing < tuning.clean_window and _landed_speed > 12.0 and not _counted
	if clean:
		_counted = true
		_add_to_chain()
		_kept(KitText.IN_TIME)
	wound = 0.0
	had = _landed_speed if clean else taln.speed()


## How far a throw goes: speeds add as their squares.
func reach(wind: float) -> float:
	var kept: float = had * had if had > taln.body.move_speed + 1.0 else 0.0
	var top: float = taln.body.top_speed
	return minf(top * top, tuning.leap_speed * tuning.leap_speed + kept + wind * tuning.wind_per_second) / taln.body.gravity


## Leaves the ground so that he lands there: farther is higher.
func velocity_to(to: Vector3, from: Vector3 = taln.global_position) -> Vector3:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var dist: float = maxf(flat.length(), tuning.shortest)
	var rise: float = clampf(dist * tuning.apex_share, tuning.apex_least, tuning.apex_most)
	var arc: Array = KitShots.lob(from, from + flat.normalized() * dist + Vector3.UP * (to.y - from.y), rise)
	return arc[0]


func _let_fly() -> void:
	if not _down:
		return
	_down = false
	if caught:
		_leave(KitTaln.way(camera.yaw))
		return
	if wound < 0.0:
		return
	var to: Vector3
	if aiming:
		to = taln.global_position + aim
	else:
		to = camera.ground_point(reach(0.0))
	var bearing: float = KitTaln.bearing_of(to - taln.global_position)
	var was_aiming: bool = aiming
	wound = -1.0
	aiming = false
	camera.set_view(KitCamera.View.BEHIND)
	if was_aiming:
		camera.come_round(bearing)
	throw_to(to)
	used.emit(RIGHT, false)


func throw_to(to: Vector3) -> void:
	to.y = run.top_of(to)
	left_at = taln.global_position
	thrown = true
	taln.launch(velocity_to(to))
	run.sounds.play(&"throw", taln.global_position, 0.5 + minf(0.5, taln.whole_speed() / 60.0), 1.18 - taln.whole_speed() / 160.0)
	run.threw_himself.emit(left_at)


func _on_dragged(by: Vector3) -> void:
	if aiming:
		_dragged += by.length()
		aim += by


## The ring in front of him again, as the wind-up has it.
func recenter() -> void:
	if aiming:
		_dragged = 0.0
		aim = KitTaln.way(camera.yaw)


# --- every frame -----------------------------------------------------------------

func _tick(delta: float) -> void:
	_clock += KitClock.real_delta(delta)
	_strike_left = maxf(0.0, _strike_left - delta)
	_star_left = maxf(0.0, _star_left - delta)
	fastest = maxf(fastest, taln.whole_speed())
	if not taln.is_up() and wound >= 0.0:
		let_go()
	_slide_on(delta)
	if owned:
		_trample()


## The world all but stands still while he hangs there: this counts his seconds.
func _process(delta: float) -> void:
	if caught:
		_caught_left -= KitClock.real_delta(delta)
		if _caught_left <= 0.0:
			_leave(Vector3(taln.velocity.x, 0.0, taln.velocity.z).normalized())


func _in_hand(delta: float) -> void:
	if run.hands.held(LEFT):
		strike()
	_try_hang()
	if _down and wound < 0.0 and not caught and taln.state == KitTaln.State.GROUND:
		_begin_wind()
	if wound >= 0.0:
		wound += delta
		if wound > tuning.wind_after and not aiming:
			var to: Vector3 = camera.ground_point(reach(0.0)) - taln.global_position
			aim = Vector3(to.x, 0.0, to.z)
			aiming = true
			if camera.view == KitCamera.View.BEHIND:
				camera.set_view(KitCamera.View.MAP)
	shows()


## Where he throws himself follows the mouse in every picture, and at a tick once more
## for what happens then.
func shows() -> void:
	if aiming:
		var here: Vector3 = KitLook.seen(taln)
		# How long he has drawn back in this picture, not at the last tick.
		var early: float = 0.0 if Engine.is_in_physics_frame() \
				else (1.0 - Engine.get_physics_interpolation_fraction()) * Engine.time_scale / Engine.physics_ticks_per_second
		var most: float = reach(maxf(0.0, wound - early))
		if camera.view == KitCamera.View.OVER:
			var at: Vector3 = camera.aim_point(most) - here
			aim = Vector3(at.x, 0.0, at.z)
		elif _dragged < 1.5 and camera.aim_override == null:
			# Until he moves it, the ring goes out with the wind-up.
			aim = aim.normalized() * most if not aim.is_zero_approx() else KitTaln.way(camera.yaw) * most
		elif camera.aim_override != null:
			var told: Vector3 = (camera.aim_override as Vector3) - here
			aim = Vector3(told.x, 0.0, told.z)
		aim = aim.limit_length(most)


## What a throw would do now, for the line on the ground: the way, whether he
## is aiming, how fast he would land, and which pillars come down.
func foreseen() -> Dictionary:
	if not owned or not taln.is_up() or taln.state == KitTaln.State.UNDER:
		return {}
	var bounce: Callable = _bounce_ahead
	_falls = []
	if caught:
		var way: Dictionary = taln.foresee(_way_out(KitTaln.way(camera.yaw)), bounce)
		way["bold"] = true
		way["falls"] = _falls
		return way
	if aiming:
		var here: Vector3 = KitLook.seen(taln)
		var to: Vector3 = here + aim
		to.y = run.top_of(to)
		var way: Dictionary = taln.foresee(velocity_to(to, here), bounce, 140, here)
		way["bold"] = true
		way["falls"] = _falls
		return way
	if taln.state == KitTaln.State.AIR and thrown:
		var way: Dictionary = taln.foresee(taln.velocity, bounce)
		way["bold"] = false
		way["falls"] = _falls
		return way
	return {}


# --- the strike ------------------------------------------------------------------

func strike() -> bool:
	if _strike_left > 0.0 or not taln.in_reach():
		return false
	_strike_left = tuning.strike_interval / (1.0 + 0.1 * step)
	var look: Vector3 = run.hands.look_flat()
	var amount: float = (tuning.strike_damage + taln.speed() * tuning.strike_speed_damage) * power()
	var hits: int = 0
	var down: int = 0
	var me: Vector3 = taln.global_position
	var where: Array[Vector3] = []
	art = arts[LEFT]
	for slot: int in near(me, tuning.strike_reach):
		var to: Vector3 = swarm.get_enemy_position(slot) - me
		if absf(to.y) < 2.5 and to.dot(look) > Vector2(to.x, to.z).length() * 0.3:
			down += int(swarm.strike(slot, amount, Damage.Type.KINETIC, look * 8.0))
			hits += 1
			where.append(me + to + Vector3.UP * 1.1)
	art = 0
	var stone: KitFoeStone = run.foe_stone_near(me + look * 1.5, 1.6)
	if stone:
		stone.hurt(tuning.strike_stone_damage * power(), me + look * 2.0)
		where.append(me + look * 2.0 + Vector3.UP * 1.2)
	run.hits.swing(me, look, tuning.strike_reach, color())
	run.hits.strikes_all(&"fist", where, look, color())
	run.sounds.play(&"fist" if hits or stone else &"swing", me)
	run.feel.blow(&"fist", hits + int(stone != null), down)
	used.emit(LEFT, false)
	return true


## He holds the button in the air: he stops there and picks where he goes next, once for
## each time he leaves the ground (KitKnack.HANG).
func _try_hang() -> void:
	if not has_way(KitKnack.HANG) or caught or _has_hung or not _down or wound >= 0.0 \
			or taln.state != KitTaln.State.AIR or taln.dropping or _clock - _pressed_at < KitKnack.tuning.hang_after:
		return
	_has_hung = true
	caught = true
	out_normal = Vector3.ZERO
	_caught_speed = maxf(KitKnack.tuning.hang_least, minf(taln.body.top_speed, taln.whole_speed()))
	_caught_left = KitKnack.tuning.hang_seconds
	run.clock.slow(&"caught", tuning.catch_pace)
	run.sounds.play(&"caught", taln.global_position)
	run.fx.puff(taln.global_position + Vector3.UP, 12, color(), 5.0)
	did.emit(KitKnack.HANG)


## He goes on along the ground for as long as he holds {space} (KitKnack.SLIDE).
func _slide_on(delta: float) -> void:
	if _slide_left <= 0.0:
		return
	_slide_left -= delta
	if _slide_left <= 0.0 or not run.hands.held(&"space") or taln.state != KitTaln.State.GROUND or taln.speed() < taln.body.move_speed + 1.0:
		_slide_left = 0.0
		taln.grip = 1.0
	elif Engine.get_physics_frames() % 3 == 0:
		run.fx.puff(taln.global_position + Vector3.UP * 0.2, 5, KitLook.PALETTE.color(&"bone"), 5.0, 0.2, 0.4)


## Faster than a run, he goes through them.
func _trample() -> void:
	var speed: float = taln.speed()
	var how: KitKnackTuning = KitKnack.tuning
	var slides: bool = _slide_left > 0.0
	if speed < taln.body.move_speed + tuning.trample_over or not taln.in_reach():
		return
	var me: Vector3 = taln.global_position
	art = arts[KitKnack.SLIDE if slides else KitKnack.HANG if _has_hung else RIGHT]
	var was: StringName = counts_as(KitKnack.SLIDE) if slides else run.worth.doing
	for slot: int in near(me, how.slide_wide if slides else 0.75):
		if _clock - _trampled.get(slot, -9.0) < 0.5:
			continue
		var at: Vector3 = swarm.get_enemy_position(slot)
		if me.y > at.y + 1.8:
			continue
		_trampled[slot] = _clock
		var type: SwarmType = swarm.get_enemy_type(slot)
		var aside: Vector3 = Vector3(at.x - me.x, 0.0, at.z - me.z).normalized() * 6.0
		swarm.strike(slot, damage_at(speed) * (how.slide_share if slides else tuning.trample_share), Damage.Type.KINETIC,
				aside + Vector3(taln.velocity.x, 0.0, taln.velocity.z) * 0.55)
		swarm.lift_enemy(slot, 3.0 + speed * 0.12)
		run.sounds.play(&"bowl", at)
		if type and type.mass > run.tuning.big_mass and not slides:
			taln.velocity.x *= 0.55
			taln.velocity.z *= 0.55
	run.worth.doing = was
	art = 0


# --- stones ----------------------------------------------------------------------

func _bounce_ahead(going: Vector3, normal: Vector3, stone: Object) -> Vector3:
	if run.pillars.would_fall(stone, going):
		_falls.append(KitPillars.line_of(stone as KitStone, Vector3(going.x, 0.0, going.z).normalized()))
	if Vector2(going.x, going.z).length() < taln.body.move_speed + tuning.bounce_over:
		return going - normal * going.dot(normal)
	return _off(going, normal, stone)


## How he leaves a stone he came into with this velocity.
func _off(going: Vector3, normal: Vector3, stone: Object) -> Vector3:
	var speed: float = Vector2(going.x, going.z).length()
	var share: float = tuning.bounce_keep if stone is KitStone or stone is KitBlockBody else tuning.bounce_edge_keep
	if stone is KitBlockBody:
		share *= tuning.bank_keep
	share = minf(share, taln.body.top_speed / maxf(speed, 1.0))
	var flat: Vector3 = Vector3(going.x, 0.0, going.z)
	flat = (flat - normal * 2.0 * flat.dot(normal)) * share
	return Vector3(flat.x, maxf(going.y, tuning.bounce_up + speed * tuning.bounce_up_share), flat.z)


func _meet(normal: Vector3, stone: Object) -> bool:
	if not owned:
		return false
	var going: Vector3 = taln.velocity
	var speed: float = taln.speed()
	if speed < taln.body.move_speed + tuning.bounce_over:
		return false
	if taln.state == KitTaln.State.AIR and not thrown:
		return false
	var at: Vector3 = taln.global_position
	if stone is KitFoeStone and speed > 11.0:
		(stone as KitFoeStone).hurt(damage_at(taln.whole_speed()) * tuning.stone_mult, at)
	taln.velocity = _off(going, normal, stone)
	taln.state = KitTaln.State.AIR
	taln.dropping = false
	thrown = true
	bounces += 1
	_add_to_chain()
	if run.pillars.would_fall(stone, going):
		run.pillars.strike(stone as KitStone, going, self)
	elif stone is KitStone:
		(stone as KitStone).light_up(at)
	if stone is KitBlockBody:
		var wall: KitWall = (stone as KitBlockBody).block.wall
		wall.push(-normal, clampf(speed * 0.85, 14.0, 32.0), 34.0, run.earth().arts[EarthKit.PUSH])
		run.combo(&"bank", at)
	run.fx.puff(at + Vector3.UP, 14, KitLook.PALETTE.color(&"bone"), 7.0, 0.24)
	run.fx.ring(at + Vector3.UP * 0.6, 1.6, color(), 0.25)
	run.shake(clampf(speed / 70.0, 0.1, 0.5))
	run.sounds.play(&"bank", at, 0.55 + minf(0.45, speed / 60.0), KitSounds.up(chain - 1))
	if chain > 1:
		_kept(KitText.IN_A_ROW % chain)
	if _cairn and is_instance_valid(_cairn) and stone == _cairn.body:
		_shatter()
	if _down and in_hand:
		# The button is down as he hits: he hangs there and picks the way out.
		caught = true
		# Something may have thrown him up as he was winding for the next one.
		_stop_winding()
		out_normal = normal
		_caught_speed = minf(taln.body.top_speed, taln.speed())
		_caught_left = tuning.catch_seconds
		run.clock.slow(&"caught", tuning.catch_pace)
		run.sounds.play(&"caught", at)
	else:
		run.clock.stop(0.045)
	return true


## Never back into the stone.
func _way_out(look: Vector3) -> Vector3:
	var along: float = look.dot(out_normal)
	if along < 0.12:
		look = (look + out_normal * (0.12 - along)).normalized()
	return look * _caught_speed * tuning.catch_keep + Vector3.UP * maxf(6.0, 4.0 + _caught_speed * 0.24)


func _leave(look: Vector3) -> void:
	if not caught:
		return
	caught = false
	_down = false
	run.clock.clear(&"caught")
	if look.is_zero_approx():
		look = out_normal
	taln.launch(_way_out(look))
	thrown = true
	run.sounds.play(&"throw", taln.global_position, 0.9, 1.06)


## He is thrown back by something that came the other way.
func came_off(velocity: Vector3) -> void:
	taln.launch(velocity)
	thrown = true
	_add_to_chain()


func _add_to_chain() -> void:
	chain += 1
	best_chain = maxi(best_chain, chain)


# --- landing ---------------------------------------------------------------------

func _land(speed: float, _fall: float) -> void:
	if not owned or not thrown:
		thrown = false
		_has_hung = false
		return
	var at: Vector3 = taln.global_position
	var flat := Vector3(taln.velocity.x, 0.0, taln.velocity.z)
	var along: float = flat.length()
	var going: Vector3 = flat.normalized() if along > 0.5 else -taln.global_basis.z
	var reach_of_it: float = radius_at(speed)
	# After he hung in the air it is something else to a Fused.
	var with: int = arts[KitKnack.HANG if _has_hung else RIGHT]
	_has_hung = false
	# Whoever is ill bursts first, or the blow would only bring them down.
	if speed > 9.0:
		run.landing_on.emit(at, reach_of_it)
	art = with
	var was: StringName = run.worth.doing
	if with == arts[KitKnack.HANG]:
		counts_as(KitKnack.HANG)
	elif tuning.radius_base > _made.radius_base:
		run.worth.only_past(KitTree.key(id, KitTree.WIDE), at, reach_of_it * _made.radius_base / tuning.radius_base)
	var hits: int = swarm.blast(at, reach_of_it, damage_at(speed), Damage.Type.KINETIC,
			tuning.push_base + speed * tuning.push_share, 3.0 + speed * 0.16, 2.6)
	run.worth.doing = was
	art = 0
	if speed > 14.0:
		for stone: KitFoeStone in run.foe_stones_within(at, reach_of_it):
			stone.hurt(damage_at(speed) * tuning.stone_mult, at)
	landings += 1
	_landed_speed = speed
	var drops: bool = taln.dropping
	if drops and wants_under:
		# In at full speed, and out with all of it.
		dive = speed
		thrown = false
		taln.velocity = Vector3.ZERO
		_show_landing(at, speed, reach_of_it, hits)
		run.go_under_soon()
		return
	if drops and has_way(KitKnack.SLIDE) and in_hand and run.hands.held(&"space") and speed >= KitKnack.tuning.slide_from:
		_begin_slide(speed)
		_show_landing(at, speed, reach_of_it, hits)
		run.landed_hard.emit(at, speed, hits)
		return
	var on_cairn: bool = _cairn != null and is_instance_valid(_cairn) and _cairn.global_position.distance_to(at) < 2.6
	var early: bool = _down and _clock - _pressed_at < tuning.clean_window + 0.12
	var kept: float = 0.0 if drops else tuning.keep
	if early and not on_cairn:
		kept = minf(1.0, tuning.keep + tuning.clean_keep)
	_counted = early
	var out: float = minf(taln.body.top_speed, speed * (1.05 if on_cairn else kept))
	_show_landing(at, speed, reach_of_it, hits)
	run.clock.stop(clampf((speed - 12.0) * 0.0022 + mini(hits, 12) * 0.003, 0.0, tuning.stop_most))
	run.landed_hard.emit(at, speed, hits)
	if has_way(KitKnack.AHEAD) and speed >= KitKnack.tuning.ahead_from:
		_go_ahead(at, going, speed)
	if has_way(KitKnack.STAR) and speed >= KitKnack.tuning.star_from and _star_left <= 0.0:
		_stars_fall(at, speed, going)
	if on_cairn:
		_shatter()
		_add_to_chain()
		taln.launch(going * out * tuning.cairn_along_share + Vector3.UP * (tuning.cairn_up + speed * tuning.cairn_up_share))
		thrown = true
		return
	var spring: Vector3 = run.springs_off(at, maxf(along, speed * 0.75))
	if not spring.is_zero_approx():
		_add_to_chain()
		taln.launch(spring)
		thrown = true
		return
	taln.velocity = going * out
	thrown = false
	if early:
		_add_to_chain()
		_kept(KitText.IN_TIME)
		wound = 0.0
		had = minf(taln.body.top_speed, speed)
	else:
		chain = 0


func _begin_slide(speed: float) -> void:
	var look: Vector3 = taln.wish.normalized() if not taln.wish.is_zero_approx() else run.hands.look_flat()
	taln.velocity = look * minf(taln.body.top_speed, speed * KitKnack.tuning.slide_keep)
	taln.grip = KitKnack.tuning.slide_grip
	_slide_left = KitKnack.tuning.slide_seconds
	_trampled.clear()
	thrown = false
	_add_to_chain()
	run.sounds.play(&"bowl", taln.global_position)
	did.emit(KitKnack.SLIDE)


## What he came with goes on without him: a line of them is thrown, and a wall of
## his in it slides (KitKnack.AHEAD).
func _go_ahead(at: Vector3, going: Vector3, speed: float) -> void:
	var how: KitKnackTuning = KitKnack.tuning
	var amount: float = damage_at(speed) * how.ahead_share
	var hits: int = 0
	art = arts[RIGHT]
	var was: StringName = counts_as(KitKnack.AHEAD)
	for slot: int in near(at + going * how.ahead_far * 0.5, how.ahead_far * 0.5 + how.ahead_half):
		var to: Vector3 = swarm.get_enemy_position(slot) - at
		var along: float = to.dot(going)
		if to.y > 2.6 or along < 0.0 or along > how.ahead_far or absf(to.x * going.z - to.z * going.x) > how.ahead_half + 0.3:
			continue
		swarm.strike(slot, amount, Damage.Type.KINETIC, going * how.ahead_push)
		swarm.lift_enemy(slot, how.ahead_lift)
		hits += 1
	run.worth.doing = was
	art = 0
	if hits >= how.worth_a_word:
		did.emit(KitKnack.AHEAD)
	var stone: KitFoeStone = null
	for i in ceili(how.ahead_far / how.ahead_half):
		var there: Vector3 = at + going * how.ahead_half * (i + 1.0)
		if stone == null:
			stone = run.foe_stone_near(there, how.ahead_half)
			if stone and stone.gap_to(at) > radius_at(speed):
				stone.hurt(amount * how.ahead_stone, there)
		run.fx.spike(there, color(), i * 0.03)
	for wall in run.earth().walls:
		if wall.is_going() or wall.blocks.is_empty():
			continue
		var to: Vector3 = wall.middle() - at
		var along: float = to.dot(going)
		if along > 0.5 and along < how.ahead_far and absf(to.x * going.z - to.z * going.x) < how.ahead_half + 2.0:
			wall.push(going, clampf(speed * how.ahead_wall, 12.0, 30.0), how.ahead_far * 2.0, run.earth().arts[EarthKit.PUSH])
			run.sounds.play(&"push", wall.middle())


## Nine stones come down round where he landed, one after the other (KitKnack.STAR). He
## goes on from there, so more of them come before him, where he sees them.
func _stars_fall(at: Vector3, speed: float, going: Vector3) -> void:
	var how: KitKnackTuning = KitKnack.tuning
	_star_left = how.star_cooldown
	var amount: float = damage_at(speed) * how.star_share
	var turned: float = run.rng.randf() * TAU
	# From before him, high up, so he sees them come.
	var ahead: Vector3 = KitTaln.way(camera.yaw)
	var high: Vector3 = (Vector3.UP + ahead * 0.5 + ahead.cross(Vector3.UP) * 0.3).normalized()
	for i in how.stars:
		var angle: float = turned + i * TAU * 0.382
		var off: float = lerpf(how.star_near, how.star_far, sqrt((i + 0.5) / how.stars))
		var to: Vector3 = run.within_map(at + going * how.star_ahead + Vector3(cos(angle), 0.0, sin(angle)) * off, 0.5)
		to = _somebody_near(to, how.star_finds)
		to.y = 0.0
		var seconds: float = how.star_first + i * how.star_apart
		run.shots.drop(&"star", to + high * how.star_fast * seconds, to, seconds, _star_lands.bind(amount))
	run.sounds.tell(&"comet", 0.7, 0.8)
	did.emit(KitKnack.STAR)


## A stone that would come down beside somebody comes down on them.
func _somebody_near(at: Vector3, within: float) -> Vector3:
	var best: Vector3 = at
	var nearest: float = within
	for slot: int in swarm.indices_in_radius(at, within):
		var there: Vector3 = swarm.get_enemy_position(slot)
		var off: float = Vector2(there.x - at.x, there.z - at.z).length()
		if off < nearest and swarm.get_enemy_hp(slot) > 0.0:
			nearest = off
			best = there
	return best


func _star_lands(to: Vector3, amount: float) -> void:
	var how: KitKnackTuning = KitKnack.tuning
	art = arts[RIGHT]
	var was: StringName = counts_as(KitKnack.STAR)
	swarm.blast(to, how.star_radius, amount, Damage.Type.KINETIC, how.star_push, how.star_lift, 3.0)
	run.worth.doing = was
	art = 0
	for stone: KitFoeStone in run.foe_stones_within(to, how.star_radius):
		stone.hurt(amount * how.star_stone, to)
	run.fx.ring(to, how.star_radius, color(), 0.35)
	run.fx.puff(to + Vector3.UP * 0.3, 14, KitLook.PALETTE.color(&"bone"), 8.0, 0.3)
	run.shake(0.18)
	run.sounds.play(&"comet", to)


func _show_landing(at: Vector3, speed: float, reach_of_it: float, hits: int) -> void:
	var hard: float = clampf((speed - 10.0) / 34.0, 0.0, 1.0)
	run.fx.ring(at, reach_of_it, color(), 0.4)
	var grown: float = run.hits.grown(self)
	# From the second step on there is a ring in the ring.
	if step > 1 and run.hits.tuning.on:
		run.fx.ring(at, reach_of_it * 0.62, color(), 0.3)
	run.fx.puff(at + Vector3.UP * 0.3, int((14 + int(hard * 26.0)) * grown), KitLook.PALETTE.color(&"bone"), 6.0 + hard * 9.0, 0.22 + hard * 0.16)
	run.shake(0.25 + hard * 0.6)
	run.sounds.play(&"land", at, 0.45 + hard * 0.55, 1.22 - hard * 0.4)
	if hits > 1:
		run.pop(KitText.STRUCK % hits, at + Vector3.UP * 2.2)


func _on_rose(_hits: int) -> void:
	if dive <= 0.0:
		return
	var speed: float = dive
	dive = 0.0
	var at: Vector3 = taln.global_position
	var reach_of_it: float = radius_at(speed) * tuning.breach_radius
	var amount: float = damage_at(speed) * tuning.breach_damage
	art = KitFused.UNDER
	var hits: int = swarm.blast(at, reach_of_it, amount, Damage.Type.KINETIC, 14.0, 13.0, 3.0)
	art = 0
	for stone: KitFoeStone in run.foe_stones_within(at, reach_of_it):
		stone.hurt(amount * tuning.stone_mult, at)
	taln.velocity.y = tuning.breach_up
	_show_landing(at, speed, reach_of_it, hits)
	run.combo(&"breach", at)


# --- the Cairn -------------------------------------------------------------------

func set_cairn(at: Vector3) -> bool:
	if not taln.is_up() or run.is_stone_at(at, 1.2):
		return false
	at.y = 0.0
	if _cairn and is_instance_valid(_cairn):
		_cairn.crumble(false)
	_cairn = KitCairn.new()
	_cairn.run = run
	_cairn.lifetime_left = tuning.cairn_seconds
	_cairn.pull_radius = tuning.cairn_pull
	run.structures().add(_cairn, at, 1)
	cool(CAIRN, tuning.cairn_cooldown)
	run.sounds.play(&"cairn", at)
	run.fx.puff(at, 10, color(), 5.0)
	run.hits.rises([at] as Array[Vector3], 0.9)
	run.hits.draws(_cairn, _cairn.pull_radius)
	return true


## One he left here on an earlier run (KitRemains) is as good as a new one, until
## he sets that.
func find_cairn(old: KitCairn) -> void:
	if owned and not (_cairn and is_instance_valid(_cairn)):
		_cairn = old
		old.light()


func _shatter() -> void:
	var at: Vector3 = _cairn.global_position
	var was: StringName = counts_as(KitKnack.TWICE if _cairn.is_cracked else CAIRN)
	# It may take a second landing (KitKnack.TWICE).
	if has_way(KitKnack.TWICE) and not _cairn.is_cracked:
		_cairn.crack()
		did.emit(KitKnack.TWICE)
		_cairn.lifetime_left = maxf(_cairn.lifetime_left, tuning.cairn_seconds)
	else:
		_cairn.burst()
		_cairn = null
	var speed: float = maxf(16.0, taln.whole_speed())
	var amount: float = damage_at(speed) * tuning.cairn_burst_share
	art = arts[CAIRN]
	swarm.blast(at, tuning.cairn_burst_radius, amount, Damage.Type.KINETIC, 14.0, 8.0, 3.0)
	run.worth.doing = was
	art = 0
	for stone: KitFoeStone in run.foe_stones_within(at, tuning.cairn_burst_radius):
		stone.hurt(amount * tuning.stone_mult, at)
	run.fx.ring(at, tuning.cairn_burst_radius, color(), 0.4)
	run.fx.puff(at + Vector3.UP, 30, color(), 11.0, 0.3)
	run.sounds.play(&"shatter", at)


# --- on its own ------------------------------------------------------------------

## A stone where it matters most: never on whoever he aims at or is about to
## land on. If he turns to them while it falls, it hurts them and leaves them
## where they are.
func help(delta: float) -> void:
	_auto_left -= delta
	_auto_cairn_left -= delta
	if _auto_left > 0.0 or taln.state == KitTaln.State.UNDER:
		return
	_auto_left = 0.4
	var sense: KitSense = run.sense
	var crowd: Dictionary = sense.best_crowd(tuning.auto_radius + 1.2, tuning.auto_range, tuning.auto_radius, 1, func(at: Vector3) -> bool:
		return (sense.is_shooting() and sense.in_lane(at, 1.6)) or sense.he_lands_on(at, tuning.auto_radius))
	if crowd.is_empty():
		return
	_auto_left = tuning.auto_interval / (1.0 + 0.2 * step)
	# It takes a while to come down, and they walk on.
	var at: Vector3 = crowd.at
	var from: Vector3 = at + Vector3(4.0, 26.0, 8.0)
	at += swarm.get_enemy_velocity(crowd.slot) * (KitShots.lob(from, at, 0.1)[1] as float)
	run.shots.toss(&"tower", from, at, 0.0, func(to: Vector3) -> void:
		var softly: bool = sense.is_shooting() and sense.in_lane(to, 1.6)
		swarm.blast(to, tuning.auto_radius, tuning.auto_damage * power(), Damage.Type.KINETIC,
				0.0 if softly else tuning.auto_push, 0.0 if softly else tuning.auto_lift, 3.0)
		run.fx.ring(to, tuning.auto_radius, color(), 0.35)
		run.fx.puff(to + Vector3.UP * 0.3, 16, color(), 8.0)
		run.sounds.play(&"comet", to), false, 0.1)
	used.emit(RIGHT, true)


## He left a crowd behind (another kit's throw, a leap): a Cairn keeps them there.
func on_left(at: Vector3) -> void:
	if helps() and knows(CAIRN) and _auto_cairn_left <= 0.0 and near(at, 8.0).size() > 2 \
			and by_itself(CAIRN, set_cairn.bind(at)):
		_auto_cairn_left = tuning.cairn_cooldown
		used.emit(CAIRN, true)
