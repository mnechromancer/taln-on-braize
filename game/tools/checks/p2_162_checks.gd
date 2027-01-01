extends "res://tools/checks/p2_41_base.gd"
## P2-162 (spec v2.73): how his army thinks. They share out whom they go for, a
## shield steps between him and a big one (or before the Well), whoever is badly hurt
## goes to a lantern until it is mended, slings throw where nobody's stone is on its
## way, and whoever can steps out from under one of theirs. Whom he has placed stays.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_162_checks.gd

var tuning: KitRanksTuning = KitRanks.tuning
var summon: SummonKit
var ranks: KitRanks


func _run() -> void:
	tuning.on = true
	await _check_shared()
	await _check_before_him()
	await _check_in_his_way()
	await _check_at_the_well()
	await _check_hurt()
	await _check_placed()
	await _check_stones()
	await _check_slings()
	await _check_off()
	print("\nMANUAL  Whether he sees that a shield stands before him, and whether they seem to look after each other.")


## A new run with the Summoner in hand, and nobody called yet.
func _new_run(first: StringName = &"summon", everything: bool = false) -> void:
	await _fresh(first, everything)
	summon = run.summon()
	ranks = summon.ranks
	summon.motes = 0.0


func _beside(right: float, ahead: float) -> Vector3:
	var look: Vector3 = KitTaln.way(camera.yaw)
	return taln.global_position + look * ahead + Vector3(-look.z, 0.0, look.x) * right


## One of his, and it doesn't fall.
func _one(sort: StringName, at: Vector3, sturdy: bool = true) -> KitUnit:
	var unit: KitUnit = summon._stand(sort, at)
	if sturdy:
		unit.max_hp = 1.0e6
		unit.hp = 1.0e6
	return unit


## They have so long, and he stays on his feet.
func _stand(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		taln.health.refill()
		await physics_frame


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## How far that one is from standing right between the two, as an angle seen from the first.
func _off_line(unit: KitUnit, from: Vector3, to: Vector3) -> float:
	return absf(angle_difference(KitTaln.bearing_of(unit.global_position - from), KitTaln.bearing_of(to - from)))


func _fell(slot: int) -> void:
	swarm.strike(slot, 1.0e9, Damage.Type.KINETIC, Vector3.ZERO)


func _different(units: Array[KitUnit]) -> int:
	var whom: Dictionary[int, bool] = {}
	for unit in units:
		if unit.after() >= 0:
			whom[unit.after()] = true
	return whom.size()


func _check_shared() -> void:
	await _new_run()
	var many: Array[int] = []
	for how: bool in [false, true]:
		tuning.on = how
		_quiet()
		for unit in summon.army():
			run.lose_unit(unit)
		await _ticks(2)
		var hounds: Array[KitUnit] = []
		for i in 6:
			hounds.append(_one(&"hound", _beside(-2.5 + i, 3.0)))
		for i in 6:
			_put(run.walker, _beside(-6.0 + i * 2.4, 12.0))
		var most: int = 0
		for i in 40:
			await _stand(0.05)
			most = maxi(most, _different(hounds))
		many.append(most)
	_check("six hounds and six of them: each goes for somebody else", many[1] >= 5 and many[1] >= many[0], "%d different, %d before" % [many[1], many[0]])
	_quiet()
	var big: int = _put(run.brute, _beside(0.0, 9.0))
	for i in 3:
		_put(run.walker, _beside(-4.0 + i * 4.0, 13.0))
	var shield: KitUnit = _one(&"shield", _beside(0.0, 5.0))
	await _stand(0.8)
	var at_it: int = summon.army().filter(func(u: KitUnit) -> bool: return u.sort == &"hound" and u.after() == big).size()
	_check("a big one is no hound's while there is somebody else", at_it <= 1, "%d hounds at it" % at_it)
	_check("a big one is worth more to a shield, and less once two are at it", ranks.worth(shield, big) > 0.0 and tuning.big_shield < tuning.crowded * 3.0, "%.1f" % ranks.worth(shield, big))


func _check_before_him() -> void:
	await _new_run()
	var said: Array[KitUnit] = []
	ranks.covered.connect(func(unit: KitUnit) -> void: said.append(unit))
	var one: KitUnit = _one(&"shield", _beside(-2.0, 5.0))
	var two: KitUnit = _one(&"shield", _beside(2.0, 5.0))
	await _stand(1.0)
	_check("with no big one near they stand in his row", said.is_empty() and one.instead == Vector3.INF, "")
	var big: int = _put(run.brute, _beside(16.0, 0.0))
	await _stand(2.0)
	var by: KitUnit = one if ranks.covers.has(one) else two
	var it: Vector3 = swarm.get_enemy_position(big)
	_check("a big one comes near: one shield stands between him and it", ranks.covers.size() == 1 and _off_line(by, taln.global_position, it) < 0.25
			and absf(_flat(by.global_position, taln.global_position) - tuning.cover) < 0.8, "%d of them, %.2f rad off, %.1f m from him" % [
			ranks.covers.size(), _off_line(by, taln.global_position, it), _flat(by.global_position, taln.global_position)])
	_check("it looks at the big one with its shield up", absf(angle_difference(by.face, KitTaln.bearing_of(it - by.global_position))) < 0.3 and ranks.is_covering(by) and said == [by], "")
	taln.global_position = _beside(0.0, -6.0)
	await _stand(1.6)
	_check("he goes on and it goes with him", _off_line(by, taln.global_position, it) < 0.3 and _flat(by.global_position, taln.global_position) < tuning.cover + 1.0,
			"%.2f rad off, %.1f m from him" % [_off_line(by, taln.global_position, it), _flat(by.global_position, taln.global_position)])
	var other: int = _put(run.brute, _beside(-15.0, 0.0))
	await _stand(1.5)
	var whom: Array = ranks.covers.values()
	_check("two big ones, a shield for each", ranks.covers.size() == 2 and whom.has(big) and whom.has(other), "%d" % ranks.covers.size())
	_fell(big)
	_fell(other)
	await _stand(1.5)
	_check("they are gone and the shields go back into his row", ranks.covers.is_empty() and _flat(one.global_position, one.slot_at) < 1.5 and _flat(two.global_position, two.slot_at) < 1.5, "")
	var pack: Dictionary[int, int] = {}
	for i in 3:
		var slot: int = _put(run.runner, _beside(-18.0 + i, 2.0))
		pack[slot] = swarm.get_enemy_serial(slot)
	KitMinds.tuning.on = true
	run.minds._next_jump = 1.0e9
	run.minds._pack_left = 9.0
	run.minds.pack = pack
	await _stand(1.5)
	_check("some come for him in a pack: a shield stands before him there too", ranks.covers.values().has(KitRanks.PACK), "%s" % [ranks.covers.values()])
	# Whoever covers him falls: the other one goes, and nobody asks after the one who isn't there.
	by = one if ranks.is_covering(one) else two
	var next: KitUnit = two if by == one else one
	by.take_damage(1.0e9)
	_check("one that stood before him falls, and is forgotten at once", ranks.covers.is_empty(), "%d" % ranks.covers.size())
	await _stand(1.5)
	_check("the other one goes there", ranks.covers.size() == 1 and ranks.covers.has(next), "%d" % ranks.covers.size())
	# So does one that goes into a giant: he doesn't fall, he is just gone (KitRun.lose_unit).
	run.lose_unit(next)
	_check("one that goes into something bigger is forgotten too", ranks.covers.is_empty(), "%d" % ranks.covers.size())
	KitMinds.tuning.on = false


func _check_in_his_way() -> void:
	await _new_run(&"meteor", true)
	for kit in run.kits:
		kit.auto_on = false
	summon.motes = 0.0
	var shield: KitUnit = _one(&"shield", _beside(3.0, 1.0))
	_put(run.brute, _beside(0.0, 14.0))
	await _stand(1.5)
	_check("with another kit in his hand none steps into what he looks at", not summon.in_hand and ranks.covers.is_empty(), "")
	_put(run.brute, _beside(-14.0, 0.0))
	await _stand(1.8)
	_check("but beside him one does", ranks.covers.has(shield), "")


func _check_at_the_well() -> void:
	await _new_run()
	var at: Vector3 = run.open_near(run.well_at() + Vector3(0.0, 0.0, -11.0))
	var shield: KitUnit = _one(&"shield", at)
	shield.guards_well = true
	shield.order(at, 0.0)
	await _stand(0.5)
	var big: int = _put(run.brute, run.open_near(run.well_at() + Vector3(12.0, 0.0, -9.0)))
	await _stand(3.0)
	var it: Vector3 = swarm.get_enemy_position(big)
	_check("a shield at the Well steps between it and a big one", ranks.at_well.has(shield) and _off_line(shield, run.well_at(), it) < 0.35,
			"%.2f rad off" % _off_line(shield, run.well_at(), it))
	_check("he has said nothing about that, and its place is kept", shield.has_post and shield.guards_well and shield.post.distance_to(at) < 0.01, "")
	_fell(big)
	await _stand(3.0)
	_check("then it goes back there", _flat(shield.global_position, at) < 1.0, "%.1f m off" % _flat(shield.global_position, at))


func _check_hurt() -> void:
	await _new_run()
	var lamp: KitUnit = _one(&"lantern", _beside(-6.0, 0.0))
	var hound: KitUnit = _one(&"hound", _beside(4.0, 5.0), false)
	var bull: KitUnit = _one(&"bull", _beside(6.0, 3.0), false)
	var mended: Array[KitUnit] = []
	ranks.mended.connect(func(unit: KitUnit) -> void: mended.append(unit))
	await _stand(0.6)
	_check("nobody is hurt and nobody kneels", hound.rests_at == null and bull.rests_at == null, "")
	bull.hp = bull.max_hp * 0.2
	swarm.slow_enemy(swarm.spawn(run.walker, _beside(4.0, 12.0), 50.0, 1.0), 0.0, 999.0)
	await _stand(2.6)
	_check("one with little left goes to the lantern", bull.rests_at == lamp and _flat(bull.global_position, lamp.global_position) < tuning.lamp_near + 1.0,
			"%.1f m from it" % _flat(bull.global_position, lamp.global_position))
	_check("the other goes on", hound.rests_at == null and hound.after() >= 0, "")
	# Its place at the lantern may be the one farthest round it.
	for i in 12:
		if bull._card._doing != &"kneel":
			await _stand(0.25)
	_check("it kneels there", bull._card._doing == &"kneel" and bull.rests_at == lamp, bull._card._doing)
	var near: int = _put(run.walker, bull.global_position + Vector3(0.0, 0.0, -1.6))
	var its: float = swarm.get_enemy_hp(near)
	await _stand(1.6)
	_check("whoever comes up to it there is struck", not swarm.is_enemy_alive(near) or swarm.get_enemy_hp(near) < its, "")
	bull.hp = bull.max_hp * (tuning.whole - 0.02)
	await _stand(1.5)
	_check("mended it goes on", bull.rests_at == null and mended == [bull] and ranks.many_mended == 1, "%d" % mended.size())
	bull.hp = bull.max_hp * 0.2
	await _stand(0.5)
	var rested: bool = bull.rests_at == lamp
	run.lose_unit(lamp)
	await _stand(0.6)
	_check("the lantern is gone: it fights on as it is", rested and bull.rests_at == null and bull.instead == Vector3.INF, "")


func _check_placed() -> void:
	await _new_run()
	var lamp: KitUnit = _one(&"lantern", _beside(-4.0, 0.0))
	var shield: KitUnit = _one(&"shield", _beside(4.0, 5.0), false)
	var place: Vector3 = _beside(4.0, 8.0)
	await _ticks(2)
	summon.send(place, place, true)
	lamp.come_back()
	await _stand(1.5)
	shield.hp = shield.max_hp * 0.2
	_put(run.brute, _beside(-14.0, 0.0))
	await _stand(1.0)
	_check("whom he has placed stays, hurt or not", shield.is_placed and not lamp.is_placed and shield.rests_at == null and ranks.covers.is_empty() and _flat(shield.global_position, shield.post) < 1.2, "")
	lamp.order(shield.post + Vector3(4.0, 0.0, 3.0), 0.0)
	lamp.is_placed = true
	await _stand(3.0)
	_check("a lantern beside its place it goes to", shield.rests_at == lamp and shield.is_placed and _flat(shield.global_position, lamp.global_position) < tuning.lamp_near + 1.0, "")
	shield.hp = shield.max_hp
	await _stand(2.0)
	_check("and back after", shield.rests_at == null and _flat(shield.global_position, shield.post) < 1.2, "")
	shield.hp = shield.max_hp * 0.2
	lamp.come_back()
	shield.come_back()
	await _stand(0.6)
	var rests: bool = shield.rests_at != null
	var far_off: Vector3 = _beside(14.0, 14.0)
	shield.order(far_off, 0.0)
	shield.is_placed = true
	await _ticks(2)
	_check("called back it goes to the lantern, sent again it goes there", rests and shield.rests_at == null and shield.home().distance_to(far_off) < 0.01, "")
	run.take_kit(summon)
	shield.come_back()
	shield.hp = shield.max_hp
	var hound: KitUnit = _one(&"hound", _beside(0.0, 5.0))
	var far: int = _put(run.walker, _beside(0.0, 16.0))
	for i in 3:
		_put(run.walker, _beside(-3.0 + i * 3.0, 8.0))
	summon.mark(far)
	await _stand(0.4)
	_check("whom he hit is still the one they all go for", hound.after() == far, "")


func _check_stones() -> void:
	await _new_run()
	var sling: KitUnit = _one(&"sling", _beside(-4.0, 3.0), false)
	var shield: KitUnit = _one(&"shield", _beside(4.0, 3.0), false)
	await _stand(1.5)
	var full: Array[float] = [sling.hp, shield.hp]
	for unit: KitUnit in [sling, shield]:
		run.throw_stone(unit.global_position + Vector3(0.0, 2.0, -14.0), unit.global_position, run.tuning.sling_radius, 0.0, 12.0)
	await _stand(2.6)
	_check("one steps out from under a stone", sling.hp >= full[0] and ranks.many_ducked == 1, "%.0f of %.0f, %d" % [sling.hp, full[0], ranks.many_ducked])
	_check("a shield takes it", shield.hp < full[1], "%.0f of %.0f" % [shield.hp, full[1]])
	await _stand(1.0)
	_check("and it goes back to its place", _flat(sling.global_position, sling.slot_at) < 1.2, "%.1f m" % _flat(sling.global_position, sling.slot_at))
	_check("his own stones send nobody away", run.shots.clear_of(OPEN, 1.0, 9.0) == Vector3.INF, "")


func _check_slings() -> void:
	await _new_run()
	var here: Vector3 = _beside(-8.0, 16.0)
	var there: Vector3 = _beside(8.0, 16.0)
	var a: int = _put(run.walker, here)
	var b: int = _put(run.slinger, there)
	var alone: float = ranks.worth_a_stone(a, here)
	_check("one who throws is worth more of a stone", ranks.worth_a_stone(b, there) > alone, "%.0f, %.0f" % [ranks.worth_a_stone(b, there), alone])
	run.throw_ours(&"shot", _beside(0.0, 0.0), here, 2.0, 0.0, 0.0, 0.0, Color.WHITE, false, &"")
	_check("not where one is on its way already", ranks.worth_a_stone(a, here) < alone - 1.0 and ranks.worth_a_stone(b, there) > 0.0, "%.0f, %.0f before" % [ranks.worth_a_stone(a, here), alone])


func _check_off() -> void:
	await _new_run()
	_check("a new run counts from the start", ranks.many_covered == 0 and ranks.many_mended == 0 and ranks.many_ducked == 0 and ranks.covers.is_empty(), "")
	tuning.on = false
	_one(&"lantern", _beside(-4.0, 0.0))
	var shield: KitUnit = _one(&"shield", _beside(2.0, 5.0), false)
	shield.hp = shield.max_hp * 0.2
	_put(run.brute, _beside(-14.0, 0.0))
	await _stand(1.0)
	_check("switched off nobody does any of it", shield.rests_at == null and ranks.covers.is_empty() and shield.instead == Vector3.INF, "")
	tuning.on = true
