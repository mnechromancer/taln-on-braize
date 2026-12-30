extends "res://tools/checks/p2_41_base.gd"
## P2-161 (spec v2.72): what the crowd does about Taln himself. Five close in and
## the others stand round him; one of those crouches, with its ring where he is
## about to be, and jumps; some runners leave the road for him; a stone comes down
## where he is going. His stations come to it one after the other, and whoever has
## a soldier or a wall before it does as ever.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_161_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"
const NEVER := 1.0e9

var tuning: KitMindsTuning = KitMinds.tuning
var minds: KitMinds
var said: Array[String] = []
var came_down: Array[bool] = []


func _run() -> void:
	tuning.on = true
	await _check_round_him()
	await _check_who_doesnt()
	await _check_jump()
	await _check_stopped()
	await _check_how_often()
	await _check_pack()
	await _check_throw()
	await _check_stations()
	await _check_end()
	print("\nMANUAL  Whether he feels them round him, whether a jump can be seen coming, and whether a run is more fun for it.")


func _new_run() -> void:
	await _fresh(&"meteor", false)
	minds = run.minds
	minds._next_jump = NEVER
	minds._next_pack = NEVER
	said.clear()
	came_down.clear()
	run.warned.connect(func(text: String) -> void: said.append(text))
	minds.jumped.connect(func(_at: Vector3, hit: bool) -> void: came_down.append(hit))


## So many round him that far off, with so many times their Health.
func _round(many: int, off: float, tough: float = 50.0) -> void:
	for i in many:
		var way: Vector2 = Vector2.from_angle(TAU * i / many + 0.1) * (off + (i % 3))
		swarm.spawn(run.walker, taln.global_position + Vector3(way.x, 0.0, way.y), tough, 1.0)


## They have so long, and he stays on his feet.
func _stand(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		taln.health.refill()
		await physics_frame


func _within(off: float) -> int:
	return swarm.query_count_in_radius(taln.global_position, off)


func _check_round_him() -> void:
	await _new_run()
	tuning.on = false
	_round(20, 5.0)
	await _stand(3.0)
	var before: int = _within(3.2)
	_check("switched off they all go right up to him", before >= 12 and minds.waiting.is_empty(), "%d of 20 within 3.2 m" % before)
	tuning.on = true
	_quiet()
	_round(20, 5.0)
	await _stand(3.0)
	var close: int = _within(2.6)
	var far: Array[float] = []
	var sides: Dictionary[int, bool] = {}
	for slot in minds.waiting:
		var at: Vector3 = swarm.get_enemy_position(slot)
		far.append(KitMinds._flat(at, taln.global_position))
		sides[minds._side(at - taln.global_position)] = true
	_check("five close in and the others wait", close >= 3 and close <= tuning.first + 2 and minds.waiting.size() >= 12, "%d close, %d wait" % [close, minds.waiting.size()])
	_check("round him, not on one side", sides.size() >= 6, "%d sides of %d" % [sides.size(), tuning.sides])
	_check("where he can see them: neither at him nor far off", far.min() > 2.6 and far.max() < tuning.waits + 3.0, "%.1f to %.1f m" % [far.min(), far.max()])
	# One of the five goes: the next one comes.
	for slot in swarm.indices_in_radius(taln.global_position, 2.6):
		swarm.strike(slot, 9999.0, Damage.Type.KINETIC, Vector3.ZERO)
	await _stand(2.0)
	_check("when those are gone the next ones come", _within(2.6) >= 3, "%d close again" % _within(2.6))
	# Away from him: they have the Well to go to.
	var well: float = _mean_to_well()
	taln.reset_body(taln.global_position + Vector3(0.0, 0.0, -40.0))
	await _stand(2.0)
	_check("he goes away, and they go on to the Well", minds.waiting.is_empty() and _mean_to_well() < well - 2.0, "%.1f m, then %.1f" % [well, _mean_to_well()])


func _mean_to_well() -> float:
	var sum: float = 0.0
	var many: int = 0
	for slot: int in run.everyone():
		sum += KitMinds._flat(swarm.get_enemy_position(slot), run.well_at())
		many += 1
	return sum / maxi(many, 1)


func _check_who_doesnt() -> void:
	await _new_run()
	_round(16, 5.0)
	await _stand(1.0)
	var waited: int = minds.waiting.size()
	taln.state = KitTaln.State.UNDER
	await _ticks(10)
	_check("under the map there is nobody to stand round", waited > 5 and minds.waiting.is_empty(), "%d waited, then %d" % [waited, minds.waiting.size()])
	taln.state = KitTaln.State.GROUND
	_quiet()
	# A Duelist and a brute have their own way.
	var brute: int = swarm.spawn(run.brute, taln.global_position + Vector3(4.0, 0.0, 0.0), 5.0, 1.0)
	_round(12, 5.0)
	await _stand(1.0)
	_check("a brute doesn't wait its turn", not minds.waiting.has(brute), "")
	_quiet()
	# Whoever has a wall before it has to do with that.
	run.earth().owned = true
	run.earth().stone = 100.0
	var there: Vector3 = taln.global_position + Vector3(0.0, 0.0, -4.0)
	run.earth().raise_wall([there + Vector3(-1.5, 0.0, 0.0), there, there + Vector3(1.5, 0.0, 0.0)] as Array[Vector3])
	await _ticks(30)
	var slot: int = swarm.spawn(run.walker, there + Vector3(0.0, 0.0, -2.0), 50.0, 1.0)
	_round(16, 5.0)
	await _stand(0.5)
	_check("one with a wall before it has to do with that", run.earth().walls.size() == 1 and not minds.waiting.has(slot) and not minds.waiting.is_empty(),
			"%d walls, %d wait, it %s" % [run.earth().walls.size(), minds.waiting.size(), "waits" if minds.waiting.has(slot) else "doesn't"])


func _check_jump() -> void:
	await _new_run()
	var slot: int = swarm.spawn(run.walker, taln.global_position + Vector3(0.0, 0.0, -4.5), 50.0, 1.0)
	await _ticks(12)
	taln.health.refill()
	var one: KitMinds.One = minds.begin_jump(slot)
	_check("it crouches, with its ring round him", swarm.get_enemy_doing(slot) == FigurePictures.DOING_CROUCH or one.act == KitMinds.Act.CROUCH, "")
	_check("the ring is where he stands, and he is told where to go", KitMinds._flat(one.to, taln.global_position) < 0.3 and one.mark.visible
			and run.clear_of_marks(taln.global_position, 0.5) != null, "%.1f m off" % KitMinds._flat(one.to, taln.global_position))
	var before: float = taln.health.current
	while one.act != KitMinds.Act.OPEN and one.slot >= 0:
		await physics_frame
	_check("he stays, and it comes down on him", came_down == [true] and is_equal_approx(before - taln.health.current, tuning.jump_taln), "%.1f taken" % (before - taln.health.current))
	_check("its ring is gone", one.mark == null and run.clear_of_marks(taln.global_position, 0.5) == null, "")
	var hp: float = swarm.get_enemy_hp(slot)
	swarm.strike(slot, 10.0, Damage.Type.KINETIC, Vector3.ZERO)
	_check("it is down, and a blow counts twice", is_equal_approx(hp - swarm.get_enemy_hp(slot), 10.0 * tuning.open_hurt), "%.0f for 10" % (hp - swarm.get_enemy_hp(slot)))
	await _stand(tuning.open + 0.4)
	hp = swarm.get_enemy_hp(slot)
	swarm.strike(slot, 10.0, Damage.Type.KINETIC, Vector3.ZERO)
	_check("then it is on its feet again", minds.ones.is_empty() and is_equal_approx(hp - swarm.get_enemy_hp(slot), 10.0), "%.0f for 10" % (hp - swarm.get_enemy_hp(slot)))

	# He steps out of it.
	_quiet()
	came_down.clear()
	slot = swarm.spawn(run.walker, taln.global_position + Vector3(0.0, 0.0, -4.5), 50.0, 1.0)
	await _ticks(12)
	one = minds.begin_jump(slot)
	await _seconds(tuning.crouch_follows + 0.05)
	before = taln.health.current
	hands.walk(Vector2(1.0, 0.0))
	while one.act != KitMinds.Act.OPEN and one.slot >= 0:
		await physics_frame
	hands.walk(Vector2.ZERO)
	_check("on foot he is out of it in time", came_down == [false] and is_equal_approx(before, taln.health.current),
			"%.1f m from it, %.1f taken" % [KitMinds._flat(one.to, taln.global_position), before - taln.health.current])
	_check("the first ring has its card, the second jump its line", said.has(KitText.of_well(KitText.MINDS[&"jump"], run.layout)), ", ".join(said))

	# One who isn't there.
	_quiet()
	came_down.clear()
	var ghost: SwarmType = run.walker.duplicate()
	ghost.id = KitStory.NOT_THERE
	ghost.contact_damage = 0.0
	slot = swarm.spawn(ghost, taln.global_position + Vector3(0.0, 0.0, -4.5), 50.0, 1.0)
	await _ticks(6)
	before = taln.health.current
	one = minds.begin_jump(slot)
	while one.act != KitMinds.Act.OPEN and one.slot >= 0:
		await physics_frame
	_check("one who isn't there jumps too, and takes nothing off him", came_down == [false] and is_equal_approx(before, taln.health.current), "")


func _check_stopped() -> void:
	await _new_run()
	var slot: int = swarm.spawn(run.walker, taln.global_position + Vector3(0.0, 0.0, -4.5), 50.0, 1.0)
	await _ticks(12)
	var one: KitMinds.One = minds.begin_jump(slot)
	await _ticks(10)
	swarm.stagger(slot, 0.3)
	await _ticks(3)
	_check("struck while it crouches, it doesn't jump", minds.ones.is_empty() and one.mark == null and came_down.is_empty(), "")
	await _seconds(0.5)
	slot = swarm.spawn(run.walker, taln.global_position + Vector3(0.0, 0.0, -4.5), 1.0, 1.0)
	await _ticks(3)
	one = minds.begin_jump(slot)
	await _ticks(10)
	swarm.strike(slot, 9999.0, Damage.Type.KINETIC, Vector3.ZERO)
	await _ticks(3)
	_check("brought down while it crouches, its ring goes", minds.ones.is_empty() and one.mark == null, "")


func _check_how_often() -> void:
	await _new_run()
	_round(20, 5.0, 500.0)
	await _stand(1.0)
	minds._next_jump = 0.0
	var most: int = 0
	for i in 20 * 60:
		taln.health.refill()
		most = maxi(most, minds.ones.filter(func(one: KitMinds.One) -> bool: return one.act != KitMinds.Act.OPEN).size())
		await physics_frame
	var many: int = minds.jumps
	_check("in 20 seconds in the middle of them some jump, never too many at once", many >= 5 and many <= 11 and most <= tuning.jump_at_once, "%d, %d at once" % [many, most])
	minds.jumps = 0
	run.answer.steps = 6
	await _stand(20.0)
	_check("after good runs more of them do", minds.jumps > many, "%d, then %d" % [many, minds.jumps])
	run.answer.steps = 0


func _check_pack() -> void:
	await _new_run()
	var road: Vector3 = taln.global_position + Vector3(0.0, 0.0, -22.0)
	var put := func(many: int) -> Array[int]:
		var out: Array[int] = []
		for i in many:
			out.append(swarm.spawn(run.runner, road + Vector3((i % 4) * 1.5 - 2.0, 0.0, (i / 4) * -1.5), 50.0, 1.0))
		return out
	var some: Array[int] = put.call(7)
	run.wave = 1
	minds._next_pack = 0.0
	await _ticks(20)
	_check("not in the first waves", minds.pack.is_empty() and minds.packs == 0, "")
	run.wave = tuning.pack_wave
	minds._next_pack = 0.0
	await _ticks(20)
	_check("later some runners turn round for him, not all of them", minds.pack.size() == tuning.pack_most, "%d of %d" % [minds.pack.size(), some.size()])
	_check("he is told the first time", said.has(KitText.of_well(KitText.MINDS[&"pack"], run.layout)), ", ".join(said))
	await _stand(5.0)
	_check("and they get to him", _within(tuning.sees) >= tuning.pack_most - 1, "%d within %.0f m" % [_within(tuning.sees), tuning.sees])
	_quiet()
	minds.packs = 0
	put.call(tuning.pack_least - 1)
	minds._next_pack = 0.0
	await _ticks(20)
	_check("two of them don't", minds.packs == 0, "")
	_quiet()
	put.call(7)
	minds.pack.clear()
	minds._next_pack = 0.0
	await _ticks(20)
	taln.state = KitTaln.State.UNDER
	await _ticks(12)
	_check("under the map they lose him", minds.pack.is_empty(), "")
	taln.state = KitTaln.State.GROUND


func _check_throw() -> void:
	await _new_run()
	var him: Vector3 = taln.global_position
	_check("a stone for somebody who stands is thrown at him", minds.leads(him, 1.5).distance_to(him) < 0.01, "")
	hands.walk(Vector2(1.0, 0.0))
	await _seconds(0.5)
	him = Vector3(taln.global_position.x, 0.0, taln.global_position.z)
	var to: Vector3 = minds.leads(him, 1.0)
	_check("one for somebody who runs is thrown at where he is going", (to - him).dot(taln.velocity) > 0.0 and to.distance_to(him) > 2.5 and to.distance_to(him) <= tuning.throw_leads_most + 0.01, "%.1f m ahead" % to.distance_to(him))
	_check("one for a soldier isn't", minds.leads(him + Vector3(5.0, 0.0, 0.0), 1.0).distance_to(him + Vector3(5.0, 0.0, 0.0)) < 0.01, "")
	hands.walk(Vector2.ZERO)


func _check_stations() -> void:
	await _new_run()
	var knows: Array[String] = []
	for station in run.story.tuning.stations:
		run.story.station = station
		knows.append("%d%d%d" % [int(minds.knows(tuning.jumps_from)), int(minds.knows(tuning.pack_from)), int(minds.knows(tuning.leads_from))])
	run.story.station = null
	_check("at his first station they only stand round him, at the second one they jump, from the third on they do all of it",
			knows[0] == "000" and knows[1] == "100" and knows[2] == "111" and knows[8] == "111", " ".join(knows))
	_check("in free play they do all of it", minds.knows(tuning.jumps_from) and minds.knows(tuning.pack_from) and minds.knows(tuning.leads_from), "")


func _check_end() -> void:
	await _new_run()
	_round(16, 5.0)
	await _stand(1.0)
	var one: KitMinds.One = minds.begin_jump(minds.waiting.keys()[0])
	run._end(Cycle.Outcome.HELD)
	_check("when a run is over nobody waits and no ring is left", minds.waiting.is_empty() and minds.ones.is_empty() and one.mark == null, "")
