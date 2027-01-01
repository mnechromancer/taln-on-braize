extends "res://tools/checks/p2_41_base.gd"
## P2-173 checks: the cycle of Desolations (spec v2.84). Fused with lights, the six
## ways he learns from them, what goes from one part of the cycle to the next, a place
## on Roshar that people have been taught for, the hold on Braize, its screens, what is
## kept, and that nothing of it is anywhere else.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_173_checks.gd

var how: KitKnackTuning
var tuning: KitCycleTuning


func _run() -> void:
	how = KitKnack.tuning
	tuning = KitCycle.TUNING
	await _fresh()
	await _check_lights()
	await _check_heals()
	await _check_kinds()
	await _check_slide()
	await _check_hang()
	await _check_upstone()
	await _check_burst()
	await _check_swap()
	await _check_decoy()
	await _check_ways_shown()
	_check_state()
	_check_kept()
	await _check_taught()
	await _check_hold()
	await _check_screens()
	await _check_elsewhere()
	print("\nMANUAL  How the three Fused look and move, each of the six ways as it happens, the screens, a hold until the Well is dark.")


func _with(kit: StringName, ways: Array[StringName]) -> void:
	for one in run.kits:
		one.knack = &""
		one.ways.clear()
	run.fused.reset()
	run.take_kit(run.kit(kit))
	run.kit(kit).ways.assign(ways)
	_quiet()
	await _ticks(3)


func _ways(one: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if one != &"":
		out.append(one)
	return out


func _one(kind: StringName, at: Vector3, lights: int = 2) -> KitFused.One:
	var one: KitFused.One = run.fused.send(kind, at, 1.0, lights)
	one.cool = 1.0e9
	return one


# --- the Fused ----------------------------------------------------------------------

func _check_lights() -> void:
	await _with(&"meteor", [])
	var one: KitFused.One = _one(&"fused_skater", OPEN + Vector3(0.0, 0.0, -9.0), 3)
	await _ticks(3)
	_check("Lights: it comes with as many as it was given, and most of a blow does nothing", one.left() == 3 and one.does != KitFused.Does.OPEN, "%d" % one.left())
	var hit := func(art: int) -> void:
		swarm.set_striker(0)
		swarm.set_art(art)
		swarm.strike(one.slot, 1.0, Damage.Type.KINETIC, Vector3.ZERO)
		swarm.set_art(0)
	hit.call(0)
	await _ticks(20)
	_check("Lights: nobody's own blow puts one out", one.left() == 3, "")
	hit.call(run.meteor().arts[Kit.LEFT])
	await _ticks(20)
	_check("Lights: a blow of his does", one.left() == 2 and one.out == ([run.meteor().arts[Kit.LEFT]] as Array[int]), "%s" % [one.out])
	hit.call(run.meteor().arts[Kit.LEFT])
	await _ticks(20)
	_check("Lights: the same again doesn't", one.left() == 2, "")
	hit.call(run.meteor().arts[KitKnack.SLIDE])
	await _ticks(20)
	_check("Lights: a way he has learned is another one", one.left() == 1, "%s" % [one.out])
	hit.call(KitFused.UNDER)
	await _ticks(4)
	_check("Lights: with none left it is open", one.does == KitFused.Does.OPEN and one.left() == 0, "")
	var before: float = swarm.get_enemy_hp(one.slot)
	swarm.strike(one.slot, 10.0, Damage.Type.KINETIC, Vector3.ZERO)
	_check("Lights: then it takes more than a blow", before - swarm.get_enemy_hp(one.slot) > 10.0, "%.1f" % (before - swarm.get_enemy_hp(one.slot)))
	one.time = run.fused.tuning.open + 1.0
	await _ticks(3)
	_check("Lights: after a while they are back, one fewer", one.does != KitFused.Does.OPEN and one.left() == 2 and one.out.is_empty(), "%d" % one.left())
	var fell: Array[StringName] = []
	run.fused.fell.connect(func(kind: StringName, _seconds: float) -> void: fell.append(kind))
	swarm.strike(one.slot, 1.0e6, Damage.Type.KINETIC, Vector3.ZERO)
	await _ticks(4)
	_check("Lights: it says so when it is down", fell == ([&"fused_skater"] as Array[StringName]) and run.fused.ones.is_empty(), "%s" % [fell])


func _check_heals() -> void:
	await _with(&"meteor", [])
	var one: KitFused.One = _one(&"fused_skater", OPEN + Vector3(0.0, 0.0, -14.0), 2)
	await _ticks(3)
	swarm.strike(one.slot, one.most * 0.5, Damage.Type.KINETIC, Vector3.ZERO)
	await _ticks(2)
	var hurt: float = swarm.get_enemy_hp(one.slot)
	one.since_light = 99.0
	await _seconds(1.5)
	_check("It heals while one is lit", swarm.get_enemy_hp(one.slot) > hurt + 1.0, "%.0f to %.0f of %.0f" % [hurt, swarm.get_enemy_hp(one.slot), one.most])


func _check_kinds() -> void:
	await _with(&"meteor", [])
	taln.reset_body(OPEN)
	var skater: KitFused.One = _one(&"fused_skater", OPEN + Vector3(0.0, 0.0, -12.0))
	skater.cool = 0.0
	var seen: Dictionary[int, bool] = {}
	for i in 240:
		await physics_frame
		seen[skater.does] = true
	_check("The Skater marks a lane, then comes down it", seen.has(KitFused.Does.MARKS) and seen.has(KitFused.Does.DASH), "%s" % [seen.keys()])
	run.fused.reset()
	_quiet()
	var diver: KitFused.One = _one(&"fused_diver", OPEN + Vector3(0.0, 0.0, -12.0))
	diver.cool = 0.0
	seen.clear()
	for i in 420:
		await physics_frame
		seen[diver.does] = true
	_check("The Diver goes under and comes up", seen.has(KitFused.Does.UNDER) and seen.has(KitFused.Does.COMES) and seen.has(KitFused.Does.DAZED), "%s" % [seen.keys()])
	run.fused.reset()
	_quiet()
	var lifter: KitFused.One = _one(&"fused_lifter", OPEN + Vector3(0.0, 0.0, -9.0))
	lifter.cool = 0.5
	seen.clear()
	var high: float = 0.0
	var above: int = 0
	var gone: int = 0
	var marks: KitEliteMarks = (run.get_node(^"KitHud") as KitHud)._elite_marks
	for i in 700:
		await physics_frame
		seen[lifter.does] = true
		high = maxf(high, swarm.get_enemy_hover(lifter.slot))
		_look_at(run.foes.seen(lifter) * Vector3(1, 0, 1) + Vector3.UP)
		if swarm.get_enemy_hover(lifter.slot) > 1.0 and lifter.is_met:
			above += int(not marks.above().is_empty())
			gone += int(marks._there.is_empty())
	_check("The Lifter hangs in the air, throws up whoever is in its ring and comes down for a while",
			high > 3.0 and seen.has(KitFused.Does.MARKS) and seen.has(KitFused.Does.STANDS), "%.1f m, %s" % [high, seen.keys()])
	_check("While it hangs higher than he can see, its lights are at the edge with a tip up", above > 20 and gone < 30, "%d ticks there, %d without any" % [above, gone])
	_check("Each has its name, what it does and its picture", KitFused.KINDS.keys().all(func(kind: StringName) -> bool: return KitText.FUSED.has(kind) and KitIcons.has(kind)), "")
	_check("Every one of his ways to hit them has a picture", range(1, KitFused.ARTS.size()).all(func(art: int) -> bool: return KitIcons.has(KitFused.icon_of(art))), "")


# --- the six ways -------------------------------------------------------------------

## Down fast with the button held, along the ground through whoever is there.
func _check_slide() -> void:
	for has: bool in [true, false] as Array[bool]:
		await _with(&"meteor", _ways(KitKnack.SLIDE if has else &""))
		var from := OPEN + Vector3(0.0, 0.0, 8.0)
		taln.reset_body(from)
		_look_at(from + Vector3(0.0, 1.0, -20.0))
		var there: Array[int] = []
		for i in 5:
			there.append(_put(run.walker, from + Vector3(0.0, 0.0, -9.0 - i * 1.6)))
		await _ticks(2)
		taln.launch(Vector3(0.0, 14.0, 0.0))
		run.meteor().thrown = true
		await _ticks(20)
		hands.press(&"space")
		await _until_down()
		await _ticks(2)
		var fast: float = taln.speed()
		await _ticks(50)
		var down: int = there.filter(func(slot: int) -> bool: return not swarm.is_enemy_alive(slot)).size()
		hands.release(&"space")
		await _ticks(3)
		if has:
			_check("Slide: he goes on along the ground, through all of them", fast > 14.0 and down >= 4 and from.z - taln.global_position.z > 10.0, "%.1f m/s, %d of 5 down, %.1f m" % [fast, down, from.z - taln.global_position.z])
			_check("Slide: let go and the ground has him again", taln.grip == 1.0 and run.meteor()._slide_left <= 0.0, "")
		else:
			_check("Without it he comes down and stops", fast < 8.0 and down <= 1, "%.1f m/s, %d down" % [fast, down])


func _check_hang() -> void:
	for has: bool in [true, false] as Array[bool]:
		await _with(&"meteor", _ways(KitKnack.HANG if has else &""))
		_look_at(OPEN + Vector3(30.0, 1.0, 0.0))
		taln.launch(Vector3(0.0, 16.0, -3.0))
		run.meteor().thrown = true
		await _ticks(12)
		hands.press(&"right")
		await _ticks(16)
		var hangs: bool = run.meteor().caught
		var slow: float = Engine.time_scale
		hands.release(&"right")
		await _ticks(2)
		if not has:
			_check("Without it he falls on", not hangs, "")
			await _until_down()
			continue
		_check("Hang: he stops there, and the world with him", hangs and slow < 0.5, "%.2f" % slow)
		_check("Hang: he goes where he looks, fast", taln.velocity.x > how.hang_least * 0.7 and absf(taln.velocity.z) < 3.0 and Engine.time_scale > 0.9, "%s" % taln.velocity)
		await _ticks(4)
		hands.press(&"right")
		await _ticks(16)
		_check("Hang: once for each time he leaves the ground", not run.meteor().caught, "")
		hands.release(&"right")
		var one: KitFused.One = _one(&"fused_skater", taln.global_position, 3)
		for i in 200:
			if taln.state != KitTaln.State.AIR:
				break
			swarm.move_enemy(one.slot, (taln.global_position - swarm.get_enemy_position(one.slot)) * Vector3(1.0, 0.0, 1.0))
			await physics_frame
		await _ticks(3)
		_check("Hang: to a Fused that landing is something else than a throw", run.meteor().arts[KitKnack.HANG] in one.out and not run.meteor().arts[Kit.RIGHT] in one.out, "%s" % [one.out])


func _check_upstone() -> void:
	for has: bool in [true, false] as Array[bool]:
		await _with(&"meteor", [])
		run.earth().ways.assign(_ways(KitKnack.STONE if has else &""))
		hands.press(&"under")
		await _ticks(30)
		var slot: int = _put(run.walker, taln.global_position * Vector3(1.0, 0.0, 1.0) + Vector3(4.2, 0.0, 0.0))
		await _ticks(2)
		hands.release(&"under")
		await _ticks(3)
		var struck: bool = not swarm.is_enemy_alive(slot) or swarm.get_enemy_hp(slot) < swarm.get_enemy_hp_full(slot) - 5.0
		_check("Up with stone: spikes all round where he comes up, with any kit in hand" if has else "Without it nobody that far off feels it", struck == has, "")
		await _until_down()


func _check_burst() -> void:
	for has: bool in [true, false] as Array[bool]:
		await _with(&"earth", _ways(KitKnack.BURST if has else &""))
		var earth: EarthKit = run.earth()
		earth.known[EarthKit.PUSH] = true
		earth.stone = 20.0
		_look_at(OPEN + Vector3(0.0, 1.0, -30.0))
		var wall: KitWall = earth.raise_wall(earth.line(OPEN + Vector3(-3.0, 0.0, -4.0), OPEN + Vector3(3.0, 0.0, -4.0)))
		await _ticks(20)
		await _tap(&"e")
		await _ticks(8)
		var goes: bool = wall.is_going()
		var slot: int = _put(run.brute, wall.middle() + Vector3(0.0, 0.0, -3.4))
		var full: float = swarm.get_enemy_hp(slot)
		await _tap(&"e")
		await _ticks(2)
		var gone: bool = wall not in earth.walls or wall.blocks.all(func(block: KitBlock) -> bool: return not is_instance_valid(block) or block._gone)
		if has:
			_check("Burst: pressed again while it slides, a wall flies apart", goes and gone, "%s" % goes)
			_check("Burst: it hurts whoever is near", full - swarm.get_enemy_hp(slot) > how.burst_damage * 0.8 or not swarm.is_enemy_alive(slot), "%.0f" % (full - swarm.get_enemy_hp(slot)))
		else:
			_check("Without it the wall slides on", goes and not gone, "")


func _check_swap() -> void:
	await _with(&"summon", [KitKnack.SWAP])
	var there := OPEN + Vector3(0.0, 0.0, -16.0)
	var unit: KitUnit = run.add_unit(&"shield", SummonKit.UNITS[&"shield"], there)
	unit.order(there, 0.0)
	await _ticks(4)
	there = unit.global_position
	var near: int = _put(run.walker, there + Vector3(1.6, 0.0, 0.0))
	_look_at(there + Vector3.UP)
	await _ticks(3)
	_check("Change places: the soldier he looks at is the one", run.summon().he_looks_at() == unit, "")
	var from: Vector3 = taln.global_position
	await _tap(&"space")
	_check("Change places: they do", taln.global_position.distance_to(there) < 2.0 and unit.global_position.distance_to(from) < 3.0 and taln.state == KitTaln.State.GROUND,
			"%.1f m, %.1f m" % [taln.global_position.distance_to(there), unit.global_position.distance_to(from)])
	_check("Change places: whoever stood round him is struck", not swarm.is_enemy_alive(near) or swarm.get_enemy_hp(near) < swarm.get_enemy_hp_full(near), "")
	_check("Change places: the next leap waits", taln.leap_left > how.swap_cooldown - 0.2, "%.2f" % taln.leap_left)
	taln.leap_left = 0.0
	_look_at(OPEN + Vector3(40.0, 1.0, -16.0))
	await _ticks(2)
	await _tap(&"space")
	_check("Change places: looking at nobody he leaps as ever", taln.state == KitTaln.State.AIR, "")
	await _until_down()


func _check_decoy() -> void:
	for has: bool in [true, false] as Array[bool]:
		await _with(&"meteor", [])
		run.plague().ways.assign(_ways(KitKnack.DECOY if has else &""))
		hands.press(&"under")
		await _ticks(6)
		var husks: Array = run.structures().standing().filter(func(one: Structure) -> bool: return one is KitHusk)
		hands.release(&"under")
		await _ticks(3)
		if not has:
			_check("Without it he leaves nothing", husks.is_empty(), "")
			await _until_down()
			continue
		_check("Husk: he leaves one where he goes under", husks.size() == 1 and (husks[0] as KitHusk).global_position.distance_to(OPEN) < 1.5, "%d" % husks.size())
		var one: KitFused.One = _one(&"fused_skater", OPEN + Vector3(1.5, 0.0, 0.0))
		await _ticks(3)
		(husks[0] as KitHusk).crumble(false)
		await _ticks(3)
		_check("Husk: to a Fused it is something of its own", run.plague().arts[KitKnack.DECOY] in one.out, "%s" % [one.out])
		await _until_down()


func _check_ways_shown() -> void:
	await _with(&"meteor", [KitKnack.SLIDE, KitKnack.HANG])
	run.meteor().knack = KitKnack.TWICE
	var hud := run.get_node(^"KitHud") as KitHud
	await process_frame
	await process_frame
	var cell: Dictionary = hud._kits[run.kits.find(run.meteor())]
	var shown: Array = (cell.ways as Array).filter(func(one: KitIcon) -> bool: return one.visible).map(func(one: KitIcon) -> StringName: return one.shown)
	_check("Beside the kit all of its ways, the one he picked first", shown == [KitKnack.TWICE, KitKnack.SLIDE, KitKnack.HANG], "%s" % [shown])
	var all: Array = []
	for kit: StringName in KitKnack.LEARNED:
		all.append_array(KitKnack.LEARNED[kit])
	_check("Six of them, each with its words and its icon", all.size() == 6 and all.all(func(way: StringName) -> bool: return KitText.KNACKS.has(way) and KitIcons.has(way)), "%d" % all.size())
	var theirs: Array = []
	for kind: StringName in KitCycle.WAYS_FROM:
		theirs.append_array(KitCycle.WAYS_FROM[kind])
	_check("Each is some Fused's", all.all(func(way: StringName) -> bool: return theirs.count(way) == 1), "")
	run.meteor().knack = &""


# --- from one part to the next --------------------------------------------------------

func _check_state() -> void:
	meta.wipe()
	var of: KitCycle.State = KitCycle.fresh(5)
	_check("It begins with a few days, no kit and nothing taught", of.part == KitCycle.Part.TEACH and of.days == tuning.days[0] and of.kits.is_empty() and of.taught() == 0 and KitCycle.wants_kit(of), "")
	for kit in [&"meteor", &"earth"] as Array[StringName]:
		KitCycle.take_kit(of, kit)
	_check("Two kits for the first of them", not KitCycle.wants_kit(of), "")
	KitCycle.teach(of, &"bronze")
	KitCycle.teach(of, &"bronze")
	_check("Twice the same: they know it well, and no better than that", of.knows(&"bronze") == KitCycle.WELL and not KitCycle.can_teach(of, &"bronze"), "")
	KitCycle.teach(of, &"slings")
	_check("After the last day they come", of.days == 0 and of.part == KitCycle.Part.FIGHT, "")
	KitCycle.fought(of, 1.0, [&"fused_skater"] as Array[StringName])
	_check("The place stood: nearly everybody lives", of.people == roundi(tuning.people * tuning.best) and of.lived == ([of.people] as Array[int]) and of.part == KitCycle.Part.AFTER, "%d" % of.people)
	_check("They forget one thing all the same", of.forgets == tuning.forget, "%d" % of.forgets)
	KitCycle.let_go(of, &"masons")
	_check("Nothing goes that nobody knew", of.forgets == tuning.forget, "")
	KitCycle.let_go(of, &"bronze")
	_check("Bronze goes from well known to known", of.forgets == 0 and of.knows(&"bronze") == 1, "")
	KitCycle.after(of)
	_check("He brought one down: three ways to pick from, for kits he has, two of them its own", of.part == KitCycle.Part.WAY and of.offer.size() == KitCycle.WAYS_OFFERED
			and of.offer.all(func(way: StringName) -> bool: return KitKnack.kit_of(way) in of.kits)
			and of.offer.filter(func(way: StringName) -> bool: return way in KitCycle.WAYS_FROM[&"fused_skater"]).size() == 2, "%s" % [of.offer])
	KitCycle.learn(of, of.offer[0])
	_check("Then Braize", of.part == KitCycle.Part.HOLD and of.ways.size() == 1 and of.offer.is_empty(), "")
	var were: int = of.people
	KitCycle.was_held(of, 120.0)
	_check("The longer he held, the more years and people", of.years[0] == KitCycle.years_for(0, 120.0) and KitCycle.years_for(0, 60.0) < of.years[0] and of.people > were and KitCycle.grown(were, 60) < of.people, "%d years, %d to %d" % [of.years[0], were, of.people])
	KitCycle.next_return(of)
	_check("The second one, with a kit more to take", of.at == 1 and of.part == KitCycle.Part.TEACH and KitCycle.wants_kit(of), "")
	_check("Each time they come back sooner", range(1, tuning.years.size()).all(func(i: int) -> bool: return tuning.years[i] < tuning.years[i - 1]), "")
	of.people = 1000
	of.lessons = {&"bronze": 2, &"drill": 2, &"masons": 1}
	KitCycle.fought(of, 0.0, [] as Array[StringName])
	_check("The place fell: a quarter lives, and they forget a lot", of.people == roundi(1000 * tuning.worst) and of.forgets >= 3, "%d, %d" % [of.people, of.forgets])
	of.forgets = 0
	KitCycle.after(of)
	_check("No Fused down: straight to Braize", of.part == KitCycle.Part.HOLD, "")
	of.at = KitCycle.RETURNS - 1
	KitCycle.fought(of, 0.5, [] as Array[StringName])
	_check("After the fifth it is over", of.part == KitCycle.Part.DONE, "")


func _check_kept() -> void:
	meta.wipe()
	var of: KitCycle.State = KitCycle.fresh(9)
	KitCycle.take_kit(of, &"plague")
	KitCycle.take_kit(of, &"summon")
	KitCycle.teach(of, &"letters")
	of.ways.append(KitKnack.SWAP)
	of.lived.append(812)
	KitCycle.keep(of)
	meta.save()
	meta.load_state()
	var back: KitCycle.State = KitCycle.kept()
	_check("It is kept as it was", back != null and back.to_save() == of.to_save(), "%s" % [back.to_save() if back else {}])
	var odd: Dictionary = of.to_save()
	odd["lessons"] = {"letters": 1, "flying": 2}
	odd["ways"] = ["swap", "nothing"]
	odd["at"] = 40
	var safe: KitCycle.State = KitCycle.State.from_save(odd)
	_check("What another build wrote is left out", safe.lessons.keys() == [&"letters"] and safe.ways == ([KitKnack.SWAP] as Array[StringName]) and safe.at == KitCycle.RETURNS - 1, "")
	meta.end_cycle(1234, 500)
	_check("One that is over is gone, and his best stays", KitCycle.kept() == null and meta.cycle_best == 1234 and meta.cycle_times == 1, "")
	meta.end_cycle(900, 500)
	_check("Fewer than that change nothing about it", meta.cycle_best == 1234 and meta.cycle_times == 2, "")
	meta.wipe()
	_check("A wiped file has none", meta.cycle_best == 0 and meta.cycle_times == 0 and meta.cycle.is_empty(), "")


# --- a run of it ----------------------------------------------------------------------

func _begin(of: KitCycle.State) -> void:
	scene = KitMapLayout.scene_of(KitCycle.map_of(of))
	paused = false
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	await process_frame
	var menu := run.get_node(^"KitMenu") as KitMenu
	menu._shut()
	menu.cycle.begin(of)
	await _ticks(10)


func _made(lessons: Dictionary[StringName, int], part: KitCycle.Part = KitCycle.Part.FIGHT) -> KitCycle.State:
	meta.wipe()
	var of: KitCycle.State = KitCycle.fresh(5)
	KitCycle.take_kit(of, &"meteor")
	KitCycle.take_kit(of, &"earth")
	of.lessons = lessons
	of.days = 0
	of.ways.assign([KitKnack.SLIDE])
	of.part = part
	return of


## What a blow of 10 takes off the place.
func _costs() -> float:
	run.well_health = run.tuning.well_health
	run._hurt_well(10.0)
	var gone: float = run.tuning.well_health - run.well_health
	run.well_health = run.tuning.well_health
	return gone


func _check_taught() -> void:
	await _begin(_made({}))
	run._next_wave = 0.0
	await _ticks(5)
	var guards: int = run.units().filter(func(one: KitUnit) -> bool: return one.sort == &"guard").size()
	var hp: float = run.units()[0].max_hp
	var toll: float = _costs()
	var walls: int = run.earth().walls.size()
	_check("The two kits he took, all of what they can do, and the way he learned", run.owned_kits().size() == 2 and run.meteor().has_way(KitKnack.SLIDE) and run.earth().knows(EarthKit.WALK), "")
	_check("Nothing of it is one of his stations", run.story.is_past() and run.cycle != null and meta.stations_held.is_empty(), "")
	var of: KitCycle.State = _made({&"bronze": 1, &"drill": 1, &"masons": 1, &"slings": 1, &"surgeons": 1, &"cellars": 1, &"signals": 1})
	of.people = 2000
	await _begin(of)
	await _seconds(3.0)
	run._next_wave = 0.0
	await _ticks(5)
	var all: Array[KitUnit] = run.units()
	_check("Twice as many people, more guards", all.filter(func(one: KitUnit) -> bool: return one.sort == &"guard").size() >= guards + tuning.drill[0] + 1, "%d, %d before" % [all.filter(func(one: KitUnit) -> bool: return one.sort == &"guard").size(), guards])
	_check("Bronze: they take more", all[0].max_hp > hp * 1.2, "%.0f, %.0f before" % [all[0].max_hp, hp])
	_check("Drill: some of them go with him", run.cycle._with_him.size() == tuning.drill[0] and run.cycle._with_him.all(func(one: KitUnit) -> bool: return one.global_position.distance_to(taln.global_position) < 9.0), "%d" % run.cycle._with_him.size())
	_check("Slings: before what he guards", run.cycle._slings.size() == tuning.slings[0] and run.cycle._slings.all(func(one: KitUnit) -> bool: return one.global_position.distance_to(run.well_at()) < 20.0), "%d" % run.cycle._slings.size())
	_check("Masons: walls on the roads", run.earth().walls.size() >= walls + run.layout.roads.size(), "%d" % run.earth().walls.size())
	_check("Surgeons: his Health is back sooner", taln.mends > 1.0, "%.1f" % taln.mends)
	_check("Cellars: whoever gets in costs less", _costs() < toll * 0.8, "%.1f, %.1f before" % [_costs(), toll])
	_quiet()
	run.cycle._clock = tuning.fused_at[0][0] + 0.1
	await _ticks(3)
	_check("Signal fires: the Fused comes with a light less", run.fused.ones.size() == 1 and run.fused.ones[0].out.size() == 1, "%d" % run.fused.ones.size())
	run.well_health = run.tuning.well_health * 0.5
	run.finish(Cycle.Outcome.HELD)
	await _ticks(5)
	var kept: KitCycle.State = KitCycle.kept()
	_check("Over: half of it stood, and it is kept at once", kept != null and kept.part == KitCycle.Part.AFTER and is_equal_approx(kept.stood, 0.5) and kept.people == KitCycle.lives(2000, 0.5), "%s" % [kept.people if kept else 0])
	_check("Over: none of it is written into the five runs of their own", meta.past_best.is_empty() and meta.stations_held.is_empty(), "")


func _check_hold() -> void:
	await _begin(_made({&"drill": 1}, KitCycle.Part.HOLD))
	var hold: KitHold = run.cycle.hold
	_check("Hold: no Fortress and no Thunderclast", hold != null and run.foe_stones().is_empty() and run.all_stones().all(func(one: KitFoeStone) -> bool: return not one.visible), "")
	_check("Hold: nobody from Roshar is with him", run.units().is_empty() and run.cycle.level(&"drill") == 0, "%d" % run.units().size())
	_check("Hold: he is told to hold", run.aim_text() == KitText.HOLD_AIM and run.cycle.shown().text.contains("year"), run.aim_text())
	await _seconds(4.0)
	_check("Hold: they come", swarm.get_alive_count() > 4, "%d" % swarm.get_alive_count())
	var before: float = run.well_health
	swarm.clear_all()
	await _seconds(2.0)
	_check("Hold: its lights go out by themselves", run.well_health < before - 1.0, "%.0f to %.0f" % [before, run.well_health])
	run.well_health = run.tuning.well_health * 0.5
	run.fused.fell.emit(&"fused_skater", 10.0)
	_check("Hold: a Fused down gives some back", is_equal_approx(run.well_health, run.tuning.well_health * (0.5 + tuning.hold_back / KitWell.MANY)), "%.0f" % run.well_health)
	var first: float = hold.tuning.hold_stone
	hold.seconds = 0.0
	var slow: float = await _drains()
	hold.seconds = 200.0
	var fast: float = await _drains()
	_check("Hold: faster and faster", fast > slow * 1.5, "%.1f and %.1f a second, one each %.0f s at first" % [slow, fast, first])
	hold.seconds = 110.0
	run.well_health = 0.05
	await _ticks(10)
	var kept: KitCycle.State = KitCycle.kept()
	_check("Hold: dark, and so many years have gone by", run.over and kept.part == KitCycle.Part.YEARS and kept.held[0] == 110 and kept.years[0] == KitCycle.years_for(0, 110.0), "%s" % [kept.held])
	_check("Hold: no light goes back on behind it, and it is no run of his stations", meta.lights_out.is_empty() and meta.stations_held.is_empty() and meta.station_marks == 0, "")


func _drains() -> float:
	run.well_health = run.tuning.well_health * 0.5
	run.fused.reset()
	swarm.clear_all()
	var before: float = run.well_health
	await _ticks(30)
	return (before - run.well_health) * 2.0


# --- the screens ------------------------------------------------------------------------

func _check_screens() -> void:
	meta.wipe()
	# Where the first of the five is: the days before it are spent there (P2-174).
	scene = KitMapLayout.scene_of(KitCycle.map_of(KitCycle.fresh(5)))
	run.queue_free()
	await process_frame
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	root.size = Vector2i(1280, 720)
	await _ticks(20)
	var menu := run.get_node(^"KitMenu") as KitMenu
	var screens: KitCycleScreens = menu.cycle
	var tall: Dictionary[StringName, float] = {}
	var see := func() -> void:
		await process_frame
		await process_frame
		tall[menu.asks] = maxf(tall.get(menu.asks, 0.0), (menu._column.get_parent() as Control).size.y)
	var pick := func(index: int) -> void:
		menu._held = 0.0
		menu.press(index)
		await see.call()
	menu.ask_past()
	await see.call()
	_check("On the Roshar screen it comes first", menu.option_texts()[0].contains(KitText.CYCLE_ROW), menu.option_texts()[0])
	await pick.call(0)
	_check("What it is, before he begins", menu.asks == &"cycle", menu.asks)
	var was: int = PlaySettings.hard
	await pick.call(1)
	_check("How hard it is he can set there, and he stays on that row", PlaySettings.hard == (was + 1) % PlaySettings.HARD and menu.asks == &"cycle"
			and menu.option_texts()[1].contains(UiText.HARD[PlaySettings.hard]) and menu._rows[1].has_focus(), menu.option_texts()[1])
	PlaySettings.hard = was
	await pick.call(0)
	_check("Then his first kit", menu.asks == &"cycle_kit" and menu._rows.size() == 4, "%d" % menu._rows.size())
	await pick.call(0)
	await pick.call(1)
	_check("Two kits later, the lessons, at the place itself", menu.asks == &"cycle_teach" and run.cycle != null and run.cycle.days != null, menu.asks)
	for i in 3:
		await pick.call(i)
	var kept: KitCycle.State = KitCycle.kept()
	_check("Three days, three lessons, and the last row goes there", kept.part == KitCycle.Part.FIGHT and kept.taught() == 3 and menu._rows.size() == KitCycle.LESSONS.size() + 2, "%s" % [kept.lessons])
	KitCycle.fought(kept, 0.4, [&"fused_skater"] as Array[StringName])
	screens.go_on(kept)
	await see.call()
	_check("Who lives, and what they forget", menu.asks == &"cycle_after" and menu._rows.size() == kept.lessons.size() + 1, "%d" % menu._rows.size())
	while kept.forgets > 0:
		await pick.call(0)
	await pick.call(0)
	_check("What he has learned", menu.asks == &"cycle_way" and menu._rows.size() == kept.offer.size() + 1, menu.asks)
	await pick.call(0)
	_check("Back to Braize", menu.asks == &"cycle_hold" and kept.ways.size() == 1, menu.asks)
	KitCycle.was_held(kept, 100.0)
	screens.go_on(kept)
	await see.call()
	_check("So many years", menu.asks == &"cycle_years", menu.asks)
	await pick.call(0)
	_check("And the next one, with another kit", menu.asks == &"cycle_kit" and kept.at == 1, menu.asks)
	screens.ask()
	await see.call()
	_check("He can stop and go on later", menu._rows.size() == 4, "%d" % menu._rows.size())
	kept.at = KitCycle.RETURNS - 1
	KitCycle.fought(kept, 0.9, [&"fused_diver"] as Array[StringName])
	meta.end_cycle(kept.people, 700)
	screens.go_on(kept)
	await see.call()
	_check("The end of it", menu.asks == &"cycle_done", menu.asks)
	_check("Each of them fits", tall.values().all(func(high: float) -> bool: return high <= 720.0) and tall.size() >= 9, "%s" % [tall])
	menu._shut()


func _check_elsewhere() -> void:
	scene = KitMapLayout.scene_of(&"two")
	meta.wipe()
	await _fresh()
	_check("In free play there is no cycle, no Fused and no way of theirs", run.cycle == null and run.fused.ones.is_empty() and run.kits.all(func(kit: Kit) -> bool: return kit.ways.is_empty()), "")
	_check("Nobody asks about their ways there", KitKnack.OF.values().all(func(two: Array) -> bool: return not two.any(func(way: StringName) -> bool: return KitCycle.WAYS_FROM.values().any(func(theirs: Array) -> bool: return theirs.has(way)))), "")
