extends "res://tools/checks/p2_41_base.gd"
## Automated checks for the enemies with a trade, the elites and who joins on a
## road whose outpost is down (P2-49, spec v1.64): what the swarm does for one
## with a mind of its own (a plate, a leap, who struck it), each of the five by
## itself, when they come, what the Well pays, and what he is told.
## Run it alone:
##   Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_49_checks.gd
## Exit code is the number of failed checks.

const NORTH := Vector3(0, 0, -1)
const KINETIC := Damage.Type.KINETIC

var foes: KitFoes
var tuning: KitFoesTuning


func _run() -> void:
	await _fresh()
	foes = run.foes
	tuning = foes.tuning
	await _check_plate()
	await _check_plate_thorns()
	await _check_lamp()
	await _check_leap()
	await _check_duelist()
	await _check_student()
	await _check_porter()
	await _check_beneath()
	await _check_poses()
	await _check_waves()
	await _check_won()
	await _check_told()
	_check_words()
	print("")
	print("MANUAL  Whether he can tell the five apart in a crowd, and whether an elite is a fight and not a wait.")


func _clear(at: Vector3 = OPEN) -> void:
	_quiet(at)
	foes.reset()
	run._units.clear()
	await _ticks(2)


## One of them this far in front of him, facing him, once the swarm has turned it.
func _send(type: SwarmType, far: float) -> KitFoes.Foe:
	var foe: KitFoes.Foe = foes.send(type, taln.global_position + NORTH * far)
	swarm.slow_enemy(foe.slot, 0.0, 999.0)
	await _ticks(100 if type.turn_rate > 0.0 else 3)
	return foe


func _hp(foe: KitFoes.Foe) -> float:
	return swarm.get_enemy_hp(foe.slot) if foes._is_there(foe) else 0.0


# --- the shieldbearer ------------------------------------------------------------

func _check_plate() -> void:
	await _clear()
	var type: SwarmType = KitFoes.BEARER
	var foe: KitFoes.Foe = foes.send(type, taln.global_position + NORTH * 10.0, 3.0)
	swarm.slow_enemy(foe.slot, 0.0, 999.0)
	await _ticks(100)
	var weak: float = type.plate_breaks * 0.4
	swarm.strike(foe.slot, weak, KINETIC, NORTH)
	var front: float = _hp(foe)
	swarm.strike(foe.slot, weak, KINETIC, -NORTH)
	var back: float = _hp(foe)
	_check("A weak blow from the front stops at the plate, one from behind doesn't",
			is_equal_approx(front, foe.most) and is_equal_approx(back, foe.most - weak), "%.1f, then %.1f of %.1f" % [front, back, foe.most])
	swarm.strike(foe.slot, type.plate_breaks, KINETIC, NORTH)
	var after: float = _hp(foe)
	_check("A hard one breaks it and loses most of itself doing so", not swarm.has_plate(foe.slot) and after < back
			and after > back - type.plate_breaks * 0.5, "%.1f" % after)
	swarm.strike(foe.slot, 2.0, KINETIC, NORTH)
	_check("Then there is nothing in the way", _hp(foe) < after, "%.1f" % _hp(foe))
	# He walks round it: it keeps its front to him, but not at once.
	await _clear()
	foe = await _send(type, 8.0)
	taln.reset_body(foe.at + NORTH * 8.0)
	await _ticks(2)
	var turning: bool = not swarm.is_covered(foe.slot, -NORTH)
	await _seconds(PI / type.turn_rate + 0.3)
	_check("It turns to him slowly: whoever gets behind it has a moment", turning and swarm.is_covered(foe.slot, -NORTH), "%.1f rad/s" % type.turn_rate)


func _check_plate_thorns() -> void:
	var plague: PlagueKit = run.plague()
	var got: Dictionary[String, float] = {}
	var ill: Dictionary[String, bool] = {}
	for way: String in ["quick", "full", "eye"]:
		await _clear()
		var foe: KitFoes.Foe = await _send(KitFoes.BEARER, 10.0)
		var from: Vector3 = plague.hand()
		var at: Vector3 = swarm.get_enemy_eye(foe.slot) if way == "eye" else foe.at + Vector3.UP * 0.8
		plague._let_go_thorn(from, (at - from).normalized(), way == "full", false)
		await _ticks(12)
		got[way] = _hp(foe) / foe.most
		ill[way] = foes._is_there(foe) and swarm.is_enemy_infected(foe.slot)
	_check("A quick thorn bounces off it, one drawn all the way goes through and makes it ill, one in the eye kills",
			got["quick"] == 1.0 and not ill["quick"] and got["full"] < 1.0 and ill["full"] and got["eye"] == 0.0, str(got))


# --- the lamplighter -------------------------------------------------------------

func _check_lamp() -> void:
	await _clear()
	var lamp: KitFoes.Foe = await _send(KitFoes.LAMP, 12.0)
	var near: int = _put(run.walker, lamp.at + Vector3(2.0, 0, 0))
	var off: int = _put(run.walker, lamp.at + Vector3(tuning.boom_radius + 2.0, 0, 0))
	await _ticks(2)
	swarm.strike(lamp.slot, 999.0, KINETIC, Vector3.ZERO)
	await _ticks(3)
	var waited: bool = swarm.is_enemy_alive(near)
	await _seconds(tuning.fuse + 0.1)
	_check("Brought down, it goes off a moment later and takes the others near it along", waited
			and not swarm.is_enemy_alive(near) and swarm.is_enemy_alive(off), "%d fell" % foes.fell.get(&"kit_lamp", 0))
	await _clear()
	var unit: KitUnit = run.add_unit(&"guard", KitRun.GUARD, taln.global_position + NORTH * 14.0)
	unit.is_free = true
	var was: float = unit.hp
	var kills: int = run.kills
	foes.send(KitFoes.LAMP, unit.global_position + NORTH * 3.0)
	await _seconds(2.0)
	var hurt: float = was - (unit.hp if is_instance_valid(unit) else 0.0)
	_check("Beside one of his it goes off by itself, and he gets nothing for it",
			hurt >= tuning.boom_others and run.kills == kills and foes.of_type(KitFoes.LAMP).is_empty(), "%.0f, %d kills" % [hurt, run.kills - kills])
	await _clear()
	var health: float = taln.health.current
	foes.send(KitFoes.LAMP, taln.global_position + NORTH * 3.5)
	await _seconds(2.0)
	_check("And beside him", taln.health.current < health, "%.0f" % (health - taln.health.current))


# --- a leap, and the Duelist -----------------------------------------------------

func _check_leap() -> void:
	await _clear()
	var foe: KitFoes.Foe = await _send(KitFoes.STUDENT, 10.0)
	var to: Vector3 = foe.at + Vector3(4, 0, 0)
	swarm.leap_enemy(foe.slot, to, 0.5, 3.0)
	await _ticks(15)
	var up: float = swarm.get_enemy_position(foe.slot).y
	var going: bool = swarm.is_enemy_leaping(foe.slot)
	await _ticks(20)
	var there: Vector3 = swarm.get_enemy_position(foe.slot)
	_check("Told to leap, one is in the air on its way and comes down where it was told to", going and up > 2.0
			and KitFoes._flat(there, to) < 0.3 and there.y < 0.2, "%.1f m up, %.2f m off" % [up, KitFoes._flat(there, to)])


func _check_duelist() -> void:
	await _clear()
	var foe: KitFoes.Foe = foes.send(KitFoes.DUELIST, taln.global_position + NORTH * 14.0)
	run.add_unit(&"guard", KitRun.GUARD, foe.at + Vector3(2.0, 0, 0)).is_free = true
	foe.cool = 99.0
	await _seconds(0.7)
	_check("It goes for him past whoever else stands there", foe.at.distance_to(taln.global_position) < 11.5, "%.1f m" % foe.at.distance_to(taln.global_position))
	var dir: Vector3 = (taln.global_position - foe.at).normalized()
	var was: Vector3 = foe.at
	var aside: bool = foes.steps_aside(foe.slot, -dir)
	var twice: bool = foes.steps_aside(foe.slot, -dir)
	await _seconds(tuning.aside_seconds + 0.05)
	var moved: Vector3 = swarm.get_enemy_position(foe.slot) - was
	_check("It steps aside from a quick thorn", aside and absf(moved.dot(Vector3(dir.z, 0, -dir.x))) > tuning.aside * 0.7, "%.1f m" % moved.length())
	await _seconds(tuning.aside_every)
	foe.cool = 0.0
	await _ticks(2)
	var crouched: bool = foe.act == KitFoes.Act.CROUCH and foe.mark != null and foe.mark.visible
	# He is gone from the ring before it comes down.
	await _seconds(tuning.crouch_follows + 0.1)
	var ring: Vector3 = foe.to
	var health: float = taln.health.current
	taln.global_position += Vector3(6, 0, 0)
	await _seconds(tuning.crouch - tuning.crouch_follows + tuning.leap_seconds)
	_check("It crouches with a ring round him, then comes down in that ring: out of it, he isn't touched", crouched
			and foe.act == KitFoes.Act.STUCK and KitFoes._flat(foe.at, ring) < 0.5 and is_equal_approx(health, taln.health.current),
			"%s, %.2f m off, second step aside %s" % [KitFoes.Act.keys()[foe.act], KitFoes._flat(foe.at, ring), twice])
	var hp: float = _hp(foe)
	swarm.strike(foe.slot, 10.0, KINETIC, Vector3.ZERO)
	var stuck: float = hp - _hp(foe)
	var hit: bool = not foes.steps_aside(foe.slot, dir)
	await _seconds(tuning.stuck + 0.1)
	hp = _hp(foe)
	swarm.strike(foe.slot, 10.0, KINETIC, Vector3.ZERO)
	_check("Stuck, it takes three times as much and steps aside from nothing; then it is itself again",
			is_equal_approx(stuck, 10.0 * tuning.stuck_hurt) and hit and is_equal_approx(hp - _hp(foe), 10.0), "%.0f, then %.0f" % [stuck, hp - _hp(foe)])
	await _clear()
	foe = foes.send(KitFoes.DUELIST, taln.global_position + NORTH * 8.0)
	foe.cool = 0.0
	health = taln.health.current
	await _seconds(tuning.crouch + tuning.leap_seconds + 0.1)
	_check("Whoever stays in the ring is hurt", health - taln.health.current > tuning.leap_taln * 0.3, "%.0f" % (health - taln.health.current))
	await _clear()
	foe = foes.send(KitFoes.DUELIST, taln.global_position + NORTH * 8.0)
	foe.cool = 0.0
	await _seconds(0.3)
	var mark: Node3D = foe.mark
	swarm.strike(foe.slot, 9999.0, KINETIC, Vector3.ZERO)
	await _ticks(3)
	_check("Brought down as it crouches, it takes its ring along", mark != null and not mark.visible and foes._foes.is_empty(), "%d left" % foes._foes.size())


# --- the Student -----------------------------------------------------------------

func _check_student() -> void:
	await _clear()
	var foe: KitFoes.Foe = await _send(KitFoes.STUDENT, 9.0)
	var meteor: Kit = run.meteor()
	meteor.swarm.strike(foe.slot, tuning.learns_at * 0.6, KINETIC, Vector3.ZERO)
	run.earth().swarm.strike(foe.slot, tuning.learns_at * 0.6, KINETIC, Vector3.ZERO)
	await _ticks(3)
	var open: bool = foe.shut == &""
	meteor.swarm.strike(foe.slot, tuning.learns_at * 0.6, KINETIC, Vector3.ZERO)
	await _ticks(3)
	_check("It counts each kit's blows apart, and shuts to the one that did too much", open and foe.shut == &"meteor", String(foe.shut))
	var hp: float = _hp(foe)
	meteor.swarm.strike(foe.slot, 20.0, KINETIC, Vector3.ZERO)
	var dull: float = hp - _hp(foe)
	hp = _hp(foe)
	run.summon().swarm.strike(foe.slot, 20.0, KINETIC, Vector3.ZERO)
	_check("That kit does next to nothing now, another does what it did", is_equal_approx(dull, 20.0 * tuning.shut_share)
			and is_equal_approx(hp - _hp(foe), 20.0), "%.1f and %.1f" % [dull, hp - _hp(foe)])
	hands.take(run.meteor())
	await _ticks(2)
	var hud: KitHud = run.get_node(^"KitHud")
	var bar: Dictionary = hud._elites[0]
	_check("The HUD shows which, and says what to do while it is in his hand", bar.lock.visible and bar.to.visible and bar.to.shown == &"meteor"
			and (bar.does.visible and bar.does.text == KitText.with_buttons(KitText.STATE_SHUT)) == (run.hand.id == &"meteor") and hud._kits[0].lock.visible and not hud._kits[1].lock.visible,
			"%s, %s" % [bar.to.shown, bar.does.text])
	await _seconds(tuning.shut_seconds)
	hp = _hp(foe)
	meteor.swarm.strike(foe.slot, 20.0, KINETIC, Vector3.ZERO)
	_check("After a while it opens again", foe.shut == &"" and is_equal_approx(hp - _hp(foe), 20.0), "%.1f" % (hp - _hp(foe)))
	# Its own blows through what each kit really does.
	await _clear()
	foe = await _send(KitFoes.STUDENT, 9.0)
	var unit: KitUnit = run.summon()._stand(&"shield", foe.at + Vector3(2.2, 0, 0))
	unit.order(unit.global_position, 0.0)
	var tower := KitTower.new()
	tower.run = run
	tower.sort = &"hammer"
	tower.def = load("res://data/tuning/kits/towers/hammer.tres")
	tower.max_hp = 500.0
	run.structures().add(tower, foe.at + Vector3(-3.4, 0, 0), 0)
	swarm.infect_enemy(foe.slot, 1)
	await _seconds(2.5)
	var taken: Array[float] = []
	for id: StringName in Kit.STRIKERS:
		taken.append(swarm.get_enemy_taken(foe.slot, Kit.STRIKERS[id]))
	_check("What his army, his towers and the disease do counts for their kits", taken[0] == 0.0 and taken[1] > 0.0
			and taken[2] > 0.0 and taken[3] > 0.0, str(taken))
	# A blow from under the map is his hand's, whoever struck last.
	await _clear()
	foe = await _send(KitFoes.STUDENT, 9.0)
	run.earth().swarm.stagger(foe.slot, 0.1)
	taln.global_position = foe.at
	run.hands._below_left = 0.0
	run.hands._strike_up()
	_check("His blow from under the map counts for the kit in his hand", swarm.get_enemy_taken(foe.slot, Kit.STRIKERS[run.hand.id]) > 0.0
			and swarm.get_enemy_taken(foe.slot, Kit.STRIKERS[&"earth"]) == 0.0, String(run.hand.id))
	foe.shut = &"plague"
	foe.shut_left = 5.0
	await _ticks(2)
	_check("Shut to Plaguebringer, it is well again", not swarm.is_enemy_infected(foe.slot), "")


# --- the Porter ------------------------------------------------------------------

func _check_porter() -> void:
	await _clear()
	var foe: KitFoes.Foe = await _send(KitFoes.PORTER, 12.0)
	swarm.strike(foe.slot, 40.0, KINETIC, Vector3.ZERO)
	_check("Its plates let little through", is_equal_approx(foe.most - _hp(foe), 40.0 * tuning.plate_share), "%.1f of 40" % (foe.most - _hp(foe)))
	await _ticks(2)
	swarm.strike(foe.slot, tuning.staggers_at + 5.0, KINETIC, Vector3.ZERO)
	await _ticks(2)
	_check("A hard landing makes it stand still", foe.act == KitFoes.Act.REEL, KitFoes.Act.keys()[foe.act])
	await _seconds(tuning.stagger + 0.1)
	# Thorns low, between its legs.
	var plague: PlagueKit = run.plague()
	var hp: float = _hp(foe)
	var from: Vector3 = plague.hand()
	plague._let_go_thorn(from, (swarm.get_enemy_eye(foe.slot) - from).normalized(), false, false)
	await _ticks(12)
	var low: float = hp - _hp(foe)
	hp = _hp(foe)
	plague._let_go_thorn(from, (foe.at + Vector3(0, 3.4, 0) - from).normalized(), false, false)
	await _ticks(12)
	_check("The light under its belly has no plate over it", is_equal_approx(low, plague.tuning.thorn_eye) and hp - _hp(foe) < 1.0,
			"%.1f low, %.1f on the plates" % [low, hp - _hp(foe)])
	foe.cool = 0.0
	await _seconds(tuning.kneels_opens + 0.2)
	_check("It kneels while he is near and lets some of them out", foe.act == KitFoes.Act.KNEEL and foe.inside == tuning.carries - tuning.lets_out
			and swarm.get_alive_count() == 1 + tuning.lets_out, "%d inside, %d there" % [foe.inside, swarm.get_alive_count()])
	await _seconds(tuning.kneels)
	swarm.strike(foe.slot, 99999.0, KINETIC, Vector3.ZERO)
	await _ticks(3)
	_check("Brought down, it lets out the rest", swarm.get_alive_count() == tuning.carries, "%d there" % swarm.get_alive_count())
	await _clear()
	foe = await _send(KitFoes.PORTER, 12.0)
	var unit: KitUnit = run.add_unit(&"guard", KitRun.GUARD, foe.at + Vector3(1.5, 0, 0))
	unit.is_free = true
	hp = unit.hp
	await _seconds(1.0)
	_check("It treads on whoever is under it", not is_instance_valid(unit) or unit.hp < hp, "")


func _check_beneath() -> void:
	await _clear()
	var foe: KitFoes.Foe = await _send(KitFoes.PORTER, 9.0)
	foe.cool = 99.0
	taln.go_under()
	await _seconds(0.4)
	taln.global_position = Vector3(foe.at.x, taln.global_position.y, foe.at.z)
	taln.rise()
	await _ticks(2)
	var lost: float = foe.most - _hp(foe)
	_check("He comes up beneath it: it tips over, and that hurts it", foe.act == KitFoes.Act.TIPPED and lost >= tuning.beneath_damage,
			"%.0f of %.0f" % [lost, foe.most])
	var hp: float = _hp(foe)
	swarm.strike(foe.slot, 40.0, KINETIC, Vector3.ZERO)
	_check("On its side it has no plates", is_equal_approx(hp - _hp(foe), 40.0), "%.0f" % (hp - _hp(foe)))
	await _seconds(tuning.tipped)
	hp = _hp(foe)
	swarm.strike(foe.slot, 40.0, KINETIC, Vector3.ZERO)
	_check("Then it gets up, and has them again", foe.act == KitFoes.Act.WALK and is_equal_approx(hp - _hp(foe), 40.0 * tuning.plate_share),
			"%.0f" % (hp - _hp(foe)))


# --- how they look ---------------------------------------------------------------

func _check_poses() -> void:
	var pictures: FigurePictures = run.figures.pictures
	var missing: Array[String] = []
	for kind: StringName in KitText.FOES:
		var type: SwarmType = load("res://data/swarm/kits/%s.tres" % kind)
		var figure: int = pictures.find_figure(type.figure)
		if type.id != kind or figure < 0 or absf(pictures.get_height(figure) / type.body_height - 1.0) > 0.35:
			missing.append(kind)
	for kit: StringName in Kit.STRIKERS:
		if pictures.find_figure(StringName("kit_student_%s" % kit)) < 0:
			missing.append(kit)
	if pictures.find_figure(KitFoes.BEARER.bare_figure) < 0:
		missing.append("bare")
	_check("Each has a figure about as tall as what a shot can hit, the Student one for every kit", missing.is_empty(), str(missing))
	await _clear()
	var foe: KitFoes.Foe = await _send(KitFoes.DUELIST, 9.0)
	swarm.set_enemy_pose(foe.slot, FigurePictures.DOING_OPEN)
	await _ticks(3)
	_check("One is shown the way it is told to stand", swarm.get_enemy_doing(foe.slot) == FigurePictures.DOING_OPEN, "%d" % swarm.get_enemy_doing(foe.slot))


# --- when they come --------------------------------------------------------------

func _check_waves() -> void:
	await _clear()
	var first: Dictionary[StringName, int] = {}
	var order: Array[StringName] = []
	for wave in range(1, 19):
		var before: Dictionary[StringName, int] = foes.came.duplicate()
		foes.send_wave(wave, OPEN + Vector3(0, 0, -20), OPEN + Vector3(8, 0, -20), 1.0)
		for kind: StringName in foes.came:
			if foes.came[kind] != before.get(kind, 0):
				if not first.has(kind):
					first[kind] = wave
				if KitFoes.ELITES.has(kind):
					order.append(kind)
		swarm.clear_all()
	var waves: Array = first.values()
	var apart: bool = true
	for i in waves.size():
		apart = apart and waves.count(waves[i]) == 1
	_check("One new kind a wave at most, the elites in turn", apart and first.size() == 5 and order.slice(0, 3) == tuning.elites, "%s; %s" % [first, order])
	# On a run with one kit the Student has nothing to teach him.
	for kit in run.kits:
		kit.owned = kit == run.hand
	order.clear()
	foes.reset()
	for wave in range(tuning.elites_from, tuning.elites_from + 12, 3):
		foes.send_wave(wave, OPEN + Vector3(0, 0, -20), OPEN + Vector3(8, 0, -20), 1.0)
	_check("With one kit he never meets the Student", not foes.came.has(&"kit_student") and foes.came.has(&"kit_porter"), str(foes.came))
	for kit in run.kits:
		kit.owned = true
	await _clear()
	var well: float = run.well_health
	foes.send(KitFoes.STUDENT, run.well_at() + Vector3(0, 0, -3.0))
	await _ticks(6)
	_check("An elite that gets there costs the Well what it is worth", is_equal_approx(well - run.well_health, tuning.tolls[&"kit_student"]), "%.0f" % (well - run.well_health))
	run.well_health = well


# --- the road he won -------------------------------------------------------------

func _on_road(road: int) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for structure: Structure in run.structures().standing():
		var unit := structure as KitUnit
		if unit and unit.on_road and unit.road == road and unit.sort != &"guard":
			out[unit.sort] = out.get(unit.sort, 0) + 1
	return out


func _check_won() -> void:
	await _fresh()
	foes = run.foes
	await _clear()
	run.wave = 1
	run._send_guards()
	await _ticks(2)
	var stone: KitFoeStone = run.outposts[0]
	var before: int = _on_road(stone.road).size()
	stone.hurt(stone.hp + 1.0, stone.global_position)
	await _ticks(2)
	var there: Dictionary[StringName, int] = _on_road(stone.road)
	var other: Dictionary[StringName, int] = _on_road(run.outposts[1].road)
	_check("With an outpost down, better ones join that road and no other", before == 0 and there == tuning.won and other.is_empty(), "%s; %s" % [there, other])
	_check("They aren't his army: they take none of its room and no orders", run.summon().army().is_empty(), "%d" % run.summon().army().size())
	var start: float = INF
	for unit in run.units():
		if unit.on_road and unit.sort == &"bull":
			start = unit.global_position.z
	await _seconds(6.0)
	var walked: float = 0.0
	for unit in run.units():
		if unit.on_road and unit.sort == &"bull":
			walked = start - unit.global_position.z
			unit.crumble(true)
	_check("They walk on up the road", walked > 4.0, "%.1f m" % walked)
	await _ticks(2)
	var short: int = _on_road(stone.road).get(&"bull", 0)
	run._send_guards()
	await _ticks(2)
	_check("Who falls is back with the next wave, and nobody twice", short == 0 and _on_road(stone.road) == tuning.won, str(_on_road(stone.road)))


# --- what he is told -------------------------------------------------------------

func _check_told() -> void:
	await _clear()
	meta.kit_hints.clear()
	var hud: KitHud = run.get_node(^"KitHud")
	hud._cards.clear()
	var foe: KitFoes.Foe = await _send(KitFoes.PORTER, 15.0)
	await _ticks(3)
	var cards: int = hud._cards.filter(func(one: Array) -> bool: return one[0] == KitText.FOES[&"kit_porter"][0]).size() \
			+ int(hud._card_name.text == KitText.FOES[&"kit_porter"][0])
	await process_frame
	var bar: Dictionary = hud._elites[0]
	_check("The first of a kind has a card, and an elite a bar with its name", cards == 1 and (bar.cell as Control).visible
			and (bar.name as Label).text == KitText.FOES[&"kit_porter"][0], (bar.name as Label).text)
	foes.reset()
	swarm.clear_all()
	hud._cards.clear()
	hud._card_name.text = ""
	foe = await _send(KitFoes.PORTER, 15.0)
	await _ticks(3)
	_check("The next run says only its name", hud._cards.is_empty() and hud._line.text == KitText.FOES[&"kit_porter"][0], hud._line.text)
	swarm.strike(foe.slot, 99999.0, KINETIC, Vector3.ZERO)
	await _ticks(2)
	await process_frame
	await process_frame
	_check("Its bar goes with it", not (bar.cell as Control).visible, "")


func _check_words() -> void:
	var faults: Array[String] = []
	for kind: StringName in KitText.FOES:
		if not tuning.tolls.has(kind):
			faults.append(kind)
	for kind: StringName in tuning.elites:
		if not KitFoes.ELITES.has(kind) or not KitText.FOES.has(kind):
			faults.append(kind)
	for sort: StringName in tuning.won:
		if not SummonKit.UNITS.has(sort):
			faults.append(sort)
	_check("Every one has a name, a line and what it costs the Well", faults.is_empty() and KitText.FOES.size() == 5, str(faults))
