class_name PlagueKit
extends Kit
## Plaguebringer on the four-kit run (P2-41, spec v1.54): he is worth most far
## off, with time to choose who falls ill and when they burst.
##
## Left: a thorn. In the body it makes them ill; in the eye it kills, or bursts
## whoever is ill already. Right: the sight. Drawn all the way, a thorn goes
## through all of them. Q: spores. E: everyone who is ill bursts. His leap
## leaves a husk behind.

## One after another so many have burst, this one with them.
signal went_off(chain: int)

const SPORES := &"spores"
const BURST := &"burst"
const THORN_SPEED := 150.0
const SOLID := 1

@export var tuning: KitPlagueTuning = preload("res://data/tuning/kits/kit_plague_tuning.tres")

var sighted: bool = false
## How far drawn, 0 to 1.
var drawn: float = 0.0
var eyes: int = 0
var farthest: float = 0.0
var best_chain: int = 0

var _reload: float = 0.0
var _reload_full: float = 0.4
var _thorns: Array[Dictionary] = []
## Whoever is about to burst: {slot, left}.
var _fuses: Array[Dictionary] = []
var _lit: Dictionary[int, float] = {}
## How many bursts it came through to whoever is about to burst now (KitKnack.OUTBREAK).
var _far: Dictionary[int, int] = {}
## Where the last one who burst stood.
var burst_at: Vector3 = Vector3.ZERO
var _chain: int = 0
## This chain is his own doing, not that of the kit by itself.
var _by_him: bool = false
## Burst set it off, and not a thorn of his or a landing.
var _by_burst: bool = false
var _clock: float = 0.0
var _husk_left: float = 0.0
var _decoy_left: float = 0.0
var _auto_left: float = 0.0
var _auto_burst_left: float = 0.0
var _auto_spores_left: float = 0.0
var _auto_look_left: float = 0.0
## The clouds of those who burst (KitKnack.CLOUDS).
var _small: Array[KitCloud] = []


func _set_up() -> void:
	id = &"plague"
	order = [SPORES, BURST]
	keys = {SPORES: &"q", BURST: &"e"}
	run.landing_on.connect(_on_landing)
	taln.went_under.connect(_on_went_under)


func _reset() -> void:
	sighted = false
	drawn = 0.0
	eyes = 0
	farthest = 0.0
	best_chain = 0
	_thorns.clear()
	_fuses.clear()
	_lit.clear()
	_far.clear()
	for old: Node in run.get_children():
		if old is KitCloud:
			old.queue_free()
	_small.clear()
	_husk_left = 0.0
	_decoy_left = 0.0
	_auto_left = 0.0
	_auto_burst_left = 0.0
	_auto_spores_left = 0.0


# --- his buttons -----------------------------------------------------------------

func press(button: StringName) -> void:
	match button:
		RIGHT:
			set_sight(true)
		SPORES:
			if is_ready(SPORES) and throw_spores(camera.ground_point(tuning.spore_range), arts[SPORES]):
				used.emit(SPORES, false)
		BURST:
			if is_ready(BURST):
				if burst_all():
					_by_him = true
					used.emit(BURST, false)
				else:
					run.say(lacks(BURST))


func release(button: StringName) -> void:
	if button == RIGHT:
		set_sight(false)


func let_go() -> void:
	set_sight(false)


func lacks(ability: StringName) -> String:
	return KitText.NONE_ILL if ability == BURST and swarm.get_infected_count() == 0 else ""


func set_sight(on: bool) -> void:
	if on == sighted or (on and (not taln.in_reach() or camera.view != KitCamera.View.BEHIND)):
		return
	sighted = on
	drawn = 0.0
	taln.pace = tuning.sight_pace if on else 1.0
	camera.set_sight(on)
	if on:
		used.emit(RIGHT, false)
		run.sounds.play(&"sight", taln.global_position)
	else:
		run.clock.clear(&"falling")


func _in_hand(delta: float) -> void:
	if sighted and not taln.in_reach():
		set_sight(false)
	if sighted:
		# In the air of a throw time slows, and every thorn is full.
		var falling: bool = taln.state == KitTaln.State.AIR and run.meteor().thrown
		if falling:
			run.clock.slow(&"falling", 0.3)
			drawn = 1.0
		else:
			run.clock.clear(&"falling")
		var perched: bool = run.is_up_high()
		if _reload <= 0.0:
			var was: float = drawn
			drawn = minf(1.0, drawn + delta / tuning.draw_seconds * (2.0 if perched else 1.0))
			if was < 1.0 and drawn >= 1.0:
				run.sounds.play(&"drawn", taln.global_position)
		if perched and drawn >= 1.0 and run.on_a_tower():
			run.combo(&"perch", taln.global_position, 20.0)
	if run.hands.held(LEFT):
		shoot(run.ride.at_neck(run.aim(tuning.thorn_reach)).point)


# --- a thorn ---------------------------------------------------------------------

func hand() -> Vector3:
	var look: Vector3 = KitTaln.way(camera.yaw)
	var right := Vector3(-look.z, 0.0, look.x)
	return taln.global_position + right * (0.12 if sighted else 0.42) + look * 0.5 + Vector3.UP * (1.55 if sighted else 1.3)


func shoot(at: Vector3) -> bool:
	if _reload > 0.0 or not taln.in_reach():
		return false
	var from: Vector3 = hand()
	var dir: Vector3 = (at - from).normalized()
	if dir.is_zero_approx():
		return false
	if sighted and taln.state == KitTaln.State.AIR and run.meteor().thrown:
		run.combo(&"falling", taln.global_position)
	_let_go_thorn(from, dir, drawn >= 1.0, false)
	_reload_full = (tuning.thorn_interval_sighted if sighted else tuning.thorn_interval) / (1.0 + 0.1 * step)
	_reload = _reload_full
	run.feel.gives(&"thorn_full" if drawn >= 1.0 else &"thorn")
	drawn = 0.0
	run.sounds.play(&"thorn", from)
	used.emit(LEFT, false)
	return true


func _let_go_thorn(from: Vector3, dir: Vector3, full: bool, by_itself: bool) -> void:
	var shot: KitHits.Shot = run.hits.shoots(&"thorn_full" if full else &"thorn", from if sighted or by_itself else run.hits.hand(), dir, THORN_SPEED, color(), by_itself)
	if shot and sighted and not by_itself:
		# He looks along it: right before the eye it would be all there is.
		shot.clear = 9.0
	_thorns.append({"at": from, "from": from, "dir": dir, "full": full, "left": tuning.thorn_reach, "met": {}, "auto": by_itself, "shot": shot})


## How soon the next one can go, 0 to 1.
func reload_share() -> float:
	return 1.0 - _reload / maxf(_reload_full, 0.01)


func _tick(delta: float) -> void:
	_clock += delta
	_reload = maxf(0.0, _reload - delta)
	_husk_left = maxf(0.0, _husk_left - delta)
	_decoy_left = maxf(0.0, _decoy_left - delta)
	_fly(delta)
	_burn_fuses(delta)


func _fly(delta: float) -> void:
	if _thorns.is_empty():
		return
	var space: PhysicsDirectSpaceState3D = taln.get_world_3d().direct_space_state
	var still: Array[Dictionary] = []
	for thorn: Dictionary in _thorns:
		art = 0 if thorn.auto else arts[RIGHT if thorn.full else LEFT]
		var from: Vector3 = thorn.at
		var dir: Vector3 = thorn.dir
		var length: float = minf(thorn.left, THORN_SPEED * delta)
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * length, SOLID)
		query.exclude = [taln.get_rid()]
		var wall: Dictionary = space.intersect_ray(query)
		var stop: float = from.distance_to(wall.position) if not wall.is_empty() else length
		var ring: Dictionary = run.ring_hit(from, dir, stop)
		if not ring.is_empty():
			stop = ring.along
			wall = {"position": from + dir * stop, "collider": ring.stone}
		var gone: bool = not wall.is_empty()
		# An open eye sits on the stone's face: it counts before the stone does.
		for stone: KitFoeStone in run.foe_stones():
			var eye: Dictionary = stone.eye_hit(from, dir, stop + (0.8 if ring.is_empty() else 0.0), 0.1)
			if not eye.is_empty():
				stone.hurt((tuning.thorn_stone_eye_full if thorn.full else tuning.thorn_stone_eye) * power(), from + dir * (eye.along as float))
				stone.shut_eye(eye.which, 0.4)
				_struck_eye(from + dir * (eye.along as float), thorn)
				_felt(&"eye", 0, thorn)
				stop = minf(stop, eye.along)
				gone = true
				wall = {}
		var hits: PackedFloat32Array = swarm.ray_hits(from, dir, stop, 0.04)
		var pierced: Dictionary = {}
		for k in range(0, hits.size(), 3):
			var slot: int = int(hits[k])
			# The eye and the body of one are two hits: the eye counts.
			pierced[slot] = pierced.get(slot, false) or hits[k + 2] > 0.5
		for k in range(0, hits.size(), 3):
			var slot: int = int(hits[k])
			if thorn.met.has(slot):
				continue
			thorn.met[slot] = true
			# Who sees a quick one coming isn't there any more; it flies on.
			if not thorn.full and run.foes.steps_aside(slot, dir):
				continue
			_pierce(slot, pierced[slot], from + dir * hits[k + 1], dir, thorn)
			if not thorn.full:
				stop = hits[k + 1]
				gone = true
				wall = {}
				break
		var to: Vector3 = from + dir * stop
		var shot: KitHits.Shot = thorn.shot
		if shot:
			shot.at(to)
		elif not sighted or from.distance_to(taln.global_position) > 9.0:
			run.fx.streak(from, to, color(), 0.07 if thorn.full else 0.045, 0.22)
		if not wall.is_empty():
			if wall.collider is KitFoeStone:
				(wall.collider as KitFoeStone).hurt(tuning.thorn_stone * (tuning.full_mult if thorn.full else 1.0) * power(), to)
				_felt(&"", 0, thorn)
			if shot:
				run.hits.strikes(shot.kind, to, -dir, color(), false, thorn.auto)
			else:
				run.fx.puff(to, 4, color(), 3.0, 0.1, 0.4)
		thorn.at = to
		thorn.left -= stop
		if not gone and thorn.left > 0.0:
			still.append(thorn)
		elif shot:
			shot.ends(to)
	art = 0
	_thorns = still


func _struck_eye(at: Vector3, thorn: Dictionary) -> void:
	eyes += 1
	var far: float = at.distance_to(thorn.from)
	farthest = maxf(farthest, far)
	run.struck_eye.emit(true)
	if has_way(KitKnack.GAZE) and thorn.full:
		_they_saw(at)
	run.fx.puff(at, 10, KitLook.foe_crack(), 5.0, 0.12, 0.5)
	run.sounds.play(&"eye", taln.global_position)
	if far > 30.0:
		run.pop(KitText.FAR % far, at + Vector3.UP * 0.6)


## A full thorn in an eye: whoever is near enough to see it falls ill.
func _they_saw(at: Vector3) -> void:
	var ill: int = 0
	var radius: float = KitKnack.tuning.gaze_radius
	for slot: int in near(at, radius):
		if swarm.infect_enemy(slot, 1):
			ill += 1
	if ill > 0:
		run.fx.ring(Vector3(at.x, 0.0, at.z), radius, color(), 0.4)
		run.pop(KitText.FELL_ILL % ill, at + Vector3.UP * 1.2)
	run.worth.add(KitTree.key(id, KitKnack.GAZE), ill)
	if ill >= KitKnack.tuning.worth_a_word:
		did.emit(KitKnack.GAZE)


func _pierce(slot: int, eye: bool, at: Vector3, dir: Vector3, thorn: Dictionary) -> void:
	var covered: bool = swarm.is_covered(slot, dir)
	if covered and not eye and not thorn.full:
		run.foes.rang(at)
		if not thorn.auto:
			run.struck_eye.emit(false)
		return
	# Over the plate, or drawn all the way and through it: it isn't in the way.
	var push: Vector3 = Vector3.ZERO if covered else dir
	var lit: bool = not eye and run.in_lantern_light(at)
	if lit:
		run.combo(&"lit", at)
	if eye or lit:
		if eye:
			_struck_eye(at, thorn)
		var amount: float = tuning.thorn_eye * power()
		if swarm.is_enemy_infected(slot) and not run.foes.is_plated(slot):
			_chain = 0
			_by_burst = false
			_by_him = not thorn.auto
			burst(slot)
			return
		if eye:
			amount *= run.foes.in_the_light(slot, amount)
		var fell: bool = swarm.strike(slot, amount, Damage.Type.KINETIC, push * tuning.thorn_push)
		run.hits.strikes(&"eye", at, dir, color(), fell, thorn.auto)
		_felt(&"eye", int(fell), thorn)
		return
	if not thorn.auto:
		run.struck_eye.emit(false)
	swarm.infect_enemy(slot, -1)
	swarm.stagger(slot, tuning.thorn_stagger)
	var fell: bool = swarm.strike(slot, tuning.thorn_body * power(), Damage.Type.BLIGHT, push * 3.0)
	_felt(&"", int(fell), thorn)
	if run.hits.tuning.on:
		var front: Vector3 = run.hits.on_body(slot, at, dir)
		run.hits.strikes(&"thorn_full" if thorn.full else &"thorn", front, dir, color(), fell, thorn.auto)
		if not fell:
			run.hits.stays_in(slot, front, dir)
	else:
		run.fx.puff(at, 3, color(), 3.0, 0.1, 0.4)
	run.sounds.play(&"stuck", at)


## One of his thorns struck somebody, or stone. what: empty for the mark alone.
func _felt(what: StringName, down: int, thorn: Dictionary) -> void:
	if not thorn.auto:
		run.feel.blow(what, 1, down)


# --- who bursts ------------------------------------------------------------------

func burst(slot: int) -> void:
	var type: SwarmType = swarm.get_enemy_type(slot)
	if type == null:
		return
	var big: bool = type.mass > run.tuning.big_mass
	var at: Vector3 = swarm.get_enemy_position(slot)
	_chain += 1
	best_chain = maxi(best_chain, _chain)
	_lit[slot] = _clock
	# Who was ill before any of it is the first, and it goes on from there so many times.
	var far: int = _far.get(slot, 0)
	var counted: StringName = run.worth.now(KitTree.key(id, KitKnack.OUTBREAK if far > 0 else BURST) if far > 0 or _by_burst else &"")
	var was: int = art
	art = arts[BURST] if _by_him else 0
	var fell: bool = swarm.strike(slot, tuning.burst_big * power() if big else tuning.burst_damage, Damage.Type.BLIGHT, Vector3.ZERO)
	if _by_him:
		run.feel.blow(&"pop", 1, int(fell), at)
	var chain: float = tuning.burst_chain_big if big else tuning.burst_chain
	var splash: float = tuning.burst_splash_big if big else tuning.burst_splash_radius
	var goes_on: bool = has_way(KitKnack.OUTBREAK) and far < KitKnack.tuning.outbreak_far
	if goes_on:
		chain = maxf(chain, KitKnack.tuning.outbreak_radius)
	_far.erase(slot)
	for other: int in near(at, chain):
		if other == slot:
			continue
		var off: float = swarm.get_enemy_position(other).distance_to(at)
		if swarm.is_enemy_infected(other):
			if _clock - _lit.get(other, -9.0) > 1.0:
				_lit[other] = _clock
				_fuses.append({"slot": other, "left": 0.05 + off * 0.025})
		else:
			if off < splash:
				swarm.strike(other, tuning.burst_splash * power(), Damage.Type.BLIGHT, (swarm.get_enemy_position(other) - at) * 3.0)
			if goes_on:
				_catches(other, far, off)
	run.worth.doing = counted
	art = was
	run.fx.ring(at, splash, color(), 0.3)
	run.fx.puff(at + Vector3.UP * 0.6, 9, color(), 7.0, 0.2, 0.6)
	run.hits.strikes(&"pop", at + Vector3.UP * type.body_height * 0.55, Vector3.UP, color(), false, not _by_him)
	run.hits.dust(&"slides", at, at, 0.4, color().darkened(0.25))
	run.sounds.play(&"pop", at, 1.0, KitSounds.up(_chain - 1))
	burst_at = at
	went_off.emit(_chain)
	if has_way(KitKnack.CLOUDS):
		_leave_cloud(at)
	if _chain > 2:
		run.say(KitText.BURST % _chain)


## Somebody near who wasn't ill is now, and bursts in a moment (KitKnack.OUTBREAK).
func _catches(other: int, far: int, off: float) -> void:
	if _fuses.size() >= KitKnack.tuning.outbreak_most or not swarm.is_enemy_alive(other) or not swarm.infect_enemy(other, 1):
		return
	_far[other] = far + 1
	_lit[other] = _clock
	_fuses.append({"slot": other, "left": KitKnack.tuning.outbreak_after + off * 0.03})
	if far == 0:
		did.emit(KitKnack.OUTBREAK)


func _burn_fuses(delta: float) -> void:
	if _fuses.is_empty():
		return
	var due: Array[int] = []
	var later: Array[Dictionary] = []
	for fuse: Dictionary in _fuses:
		fuse.left -= delta
		if fuse.left <= 0.0:
			due.append(fuse.slot)
		else:
			later.append(fuse)
	_fuses = later
	for slot: int in due:
		if swarm.is_enemy_alive(slot) and swarm.is_enemy_infected(slot):
			burst(slot)
		else:
			_far.erase(slot)


## Everyone who is ill in a radius, nearest to at first.
func sick(at: Vector3, radius: float) -> Array[int]:
	var out: Array[int] = []
	for slot: int in near(at, radius):
		if swarm.is_enemy_infected(slot):
			out.append(slot)
	out.sort_custom(func(a: int, b: int) -> bool:
		return swarm.get_enemy_position(a).distance_squared_to(at) < swarm.get_enemy_position(b).distance_squared_to(at))
	return out


func burst_all(at: Vector3 = taln.global_position, radius: float = 400.0) -> bool:
	var list: Array[int] = sick(at, radius)
	if list.is_empty():
		return false
	_chain = 0
	_by_burst = true
	_by_him = false
	for i in list.size():
		_lit[list[i]] = _clock
		_fuses.append({"slot": list[i], "left": i * 0.035})
	cool(BURST, tuning.burst_cooldown)
	run.sounds.play(&"burst", taln.global_position)
	return true


## He comes down hard on the sick: they burst before the blow brings them down.
func _on_landing(at: Vector3, radius: float) -> void:
	var list: Array[int] = sick(at, radius)
	if list.is_empty():
		return
	_chain = 0
	_by_burst = false
	_by_him = true
	for slot: int in list:
		if swarm.is_enemy_alive(slot):
			burst(slot)
	run.combo(&"splash", at)


# --- spores and the husk ---------------------------------------------------------

## by: the number of it by his own hand, if it is.
func throw_spores(at: Vector3, by: int = 0) -> bool:
	if not taln.in_reach():
		return false
	at = run.within_map(at, 1.0)
	at.y = 0.0
	cool(SPORES, tuning.spore_cooldown)
	run.shots.toss(&"spores", hand(), at, 0.0, func(there: Vector3) -> void:
		_cloud(there, tuning.spore_radius, tuning.spore_seconds).art = by
		run.fx.ring(there, tuning.spore_radius, color(), 0.4)
		run.hits.strikes(&"spores", there + Vector3.UP * 0.8, Vector3.UP, color(), false, by == 0)
		run.sounds.play(&"spores", there))
	run.sounds.play(&"lob", taln.global_position)
	return true


func _cloud(at: Vector3, radius: float, seconds: float, is_small: bool = false) -> KitCloud:
	var cloud := KitCloud.new()
	cloud.plague = self
	cloud.radius = radius
	cloud.left = seconds
	cloud.is_small = is_small
	cloud.position = at
	run.add_child(cloud)
	return cloud


## Whoever bursts leaves one behind, a few at a time and not one in another.
func _leave_cloud(at: Vector3) -> void:
	var how: KitKnackTuning = KitKnack.tuning
	_small = _small.filter(func(one: Variant) -> bool: return is_instance_valid(one) and (one as KitCloud).left > 0.0)
	at.y = 0.0
	if _small.size() >= how.clouds_most or _small.any(func(one: KitCloud) -> bool: return one.position.distance_to(at) < how.clouds_apart):
		return
	_small.append(_cloud(at, how.cloud_radius, how.cloud_seconds, true))
	did.emit(KitKnack.CLOUDS)


## He leaps out of there: what they were after stays behind.
func on_leap(at: Vector3) -> void:
	if not in_hand or _husk_left > 0.0:
		return
	_husk_left = tuning.husk_cooldown
	_leave_husk(at, false)
	run.scent.hidden_left = tuning.husk_seconds - 0.2


## He goes under the map: they go for what he leaves there (KitKnack.DECOY).
func _on_went_under() -> void:
	if not owned or not has_way(KitKnack.DECOY) or _decoy_left > 0.0:
		return
	_decoy_left = KitKnack.tuning.decoy_cooldown
	_leave_husk(taln.global_position, true)
	did.emit(KitKnack.DECOY)


func _leave_husk(at: Vector3, by_way: bool) -> void:
	var husk := KitHusk.new()
	husk.plague = self
	husk.by_way = by_way
	husk.pull_radius = tuning.husk_pull
	husk.body_radius = 0.6
	husk.lifetime_left = tuning.husk_seconds
	run.structures().add(husk, at, 1)
	run.fx.puff(at + Vector3.UP, 12, color(), 4.0)


func husk_bursts(at: Vector3, radius: float = tuning.husk_radius, by_way: bool = false) -> void:
	var ill: int = 0
	if by_way:
		art = arts[KitKnack.DECOY]
		var was: StringName = counts_as(KitKnack.DECOY)
		swarm.blast(at, radius, KitKnack.tuning.decoy_damage * power(), Damage.Type.KINETIC, 6.0, 3.0, 2.0)
		run.worth.doing = was
		art = 0
	for slot: int in near(at, radius):
		if swarm.infect_enemy(slot, 1):
			ill += 1
		swarm.stagger(slot, tuning.husk_stagger)
	run.fx.ring(at, radius, color(), 0.35)
	run.fx.puff(at + Vector3.UP, 18, color(), 8.0)
	run.sounds.play(&"husk", at)
	if ill > 0:
		run.pop(KitText.FELL_ILL % ill, at + Vector3.UP * 2.0)


# --- on its own ------------------------------------------------------------------

## Thorns at whoever matters most, if nothing stands between; spores in front
## of a crowd; a burst when the sick are close to him or to the Well. Its
## waits are its own: what he takes in hand is ready.
func help(delta: float) -> void:
	_auto_left -= delta
	_auto_burst_left -= delta
	_auto_spores_left -= delta
	_auto_look_left -= delta
	if _auto_look_left > 0.0 or not taln.in_reach():
		return
	_auto_look_left = 0.25
	if knows(BURST) and _auto_burst_left <= 0.0 and swarm.get_infected_count() >= tuning.auto_burst_at and _burst_helps() \
			and by_itself(BURST, burst_all.bind(taln.global_position, tuning.auto_burst_range)):
		_auto_burst_left = tuning.auto_burst_cooldown
		used.emit(BURST, true)
		return
	if knows(SPORES) and _auto_spores_left <= 0.0 and _spores_help():
		_auto_spores_left = tuning.auto_spore_cooldown
		used.emit(SPORES, true)
		return
	if _auto_left > 0.0:
		return
	var best: int = _thorn_for()
	if best < 0:
		return
	_auto_left = tuning.auto_interval / (1.0 + 0.2 * step)
	var from: Vector3 = _auto_hand()
	_let_go_thorn(from, (_auto_aim(best) - from).normalized(), false, true)
	used.emit(LEFT, true)


func _auto_hand() -> Vector3:
	return taln.global_position + Vector3.UP * 2.1


func _auto_aim(slot: int) -> Vector3:
	var at: Vector3 = swarm.get_enemy_position(slot) + Vector3.UP * 0.7
	return at + swarm.get_enemy_velocity(slot) * (_auto_hand().distance_to(at) / THORN_SPEED)


## Enough are ill, some of them where it matters, and he isn't about to land
## on them himself: his Splash is his.
func _burst_helps() -> bool:
	var sense: KitSense = run.sense
	var ill: Array[int] = sick(taln.global_position, tuning.auto_burst_range)
	if ill.size() < tuning.auto_burst_at:
		return false
	var matter: int = 0
	for slot: int in ill:
		var at: Vector3 = swarm.get_enemy_position(slot)
		if sense.he_lands_on(at, 1.0):
			return false
		if sense.is_behind(at) or at.distance_to(taln.global_position) < sense.tuning.close + 2.0 \
				or at.distance_to(run.well_at()) < tuning.auto_burst_well:
			matter += 1
	return matter > 1 or ill.size() >= tuning.auto_burst_at * 2


func _spores_help() -> bool:
	var sense: KitSense = run.sense
	var me: Vector3 = taln.global_position
	# Not where the cloud would hide from him whoever he looks at.
	var crowd: Dictionary = sense.best_crowd(tuning.auto_spore_from, tuning.auto_spore_to, tuning.spore_radius, tuning.auto_spore_crowd,
			func(at: Vector3) -> bool: return sense.in_lane(at) and at.distance_to(me) < tuning.auto_spore_from_lane,
			func(slot: int) -> bool: return not swarm.is_enemy_infected(slot))
	if crowd.is_empty():
		return false
	# In front of them, so that they walk into it.
	var to: Vector3 = (crowd.at as Vector3) + swarm.get_enemy_velocity(crowd.slot) * tuning.auto_spore_lead
	return by_itself(SPORES, throw_spores.bind(to))


## Whoever matters most and isn't ill yet; first of all whoever he is about
## to land on. -1: nobody it could hit.
func _thorn_for() -> int:
	var sense: KitSense = run.sense
	var from: Vector3 = _auto_hand()
	var slots: PackedInt32Array = near(taln.global_position, tuning.auto_range)
	var list: Array[Dictionary] = []
	for k in range(0, slots.size(), maxi(1, slots.size() / 32)):
		var slot: int = slots[k]
		if swarm.is_enemy_infected(slot):
			continue
		var at: Vector3 = swarm.get_enemy_position(slot)
		var worth: float = sense.worth(slot) + 0.5 * mini(4, swarm.query_count_in_radius(at, tuning.burst_chain))
		if sense.he_lands_on(at, 1.0):
			worth += tuning.auto_landing_worth
		if worth > 0.0:
			list.append({"slot": slot, "worth": worth})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.worth > b.worth)
	for one: Dictionary in list.slice(0, 8):
		if sense.is_clear(from, _auto_aim(one.slot)):
			return one.slot
	return -1


func count_text() -> String:
	var ill: int = swarm.get_infected_count()
	return KitText.ILL % ill if ill > 0 else ""
