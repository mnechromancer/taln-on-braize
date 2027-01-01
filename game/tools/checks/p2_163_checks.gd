extends "res://tools/checks/p2_41_base.gd"
## P2-163 (spec v2.74): an elite that takes one of Taln's plates. Which of them do and
## which don't, what it looks like and is called, what he gets when it is down, that it
## gets away at the end of a run and comes back on the next one tougher and with the
## same name, what is kept, and where there is none of it.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_163_checks.gd

var tuning: KitThiefTuning = KitThief.tuning
var thief: KitThief
var warned: Array[String] = []


func _run() -> void:
	tuning.on = true
	KitWear.tuning.on = true
	await _check_takes()
	await _check_who_doesnt()
	await _check_down()
	await _check_down_on_the_way()
	await _check_shut()
	await _check_gets_away()
	await _check_comes_back()
	await _check_file()
	await _check_nowhere_else()
	print("\nMANUAL  Whether he sees that it is his plate, and whether he goes after it.")


func _new_run(first: StringName = &"meteor", everything: bool = true) -> void:
	await _fresh(first, everything)
	thief = run.thief
	warned.clear()
	run.warned.connect(func(text: String) -> void: warned.append(text))
	for kit in run.owned_kits():
		kit.auto_on = false


## One of theirs beside him, that does nothing by itself.
func _one(kind: StringName, off: float = 6.0) -> KitFoes.Foe:
	var foe: KitFoes.Foe = run.foes.send(KitFoes.ELITES[kind], taln.global_position + Vector3.FORWARD * off, 1.0)
	foe.cool = 1.0e6
	return foe


func _stand(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await physics_frame


## It strikes him, so hard.
func _blow(foe: KitFoes.Foe, amount: float = 20.0) -> void:
	taln.health._hit_invulnerable_left = 0.0
	taln.take_blow(amount, foe.at, Damage.Type.KINETIC, foe.type.id)


func _fell(foe: KitFoes.Foe) -> void:
	swarm.set_enemy_hurt_mult(foe.slot, 1.0)
	swarm.strike(foe.slot, 1.0e9, Damage.Type.KINETIC, Vector3.ZERO)


func _figure(foe: KitFoes.Foe) -> StringName:
	return run.foes.body_of(foe)


func _check_takes() -> void:
	print("It takes one")
	await _new_run()
	var foe: KitFoes.Foe = _one(&"kit_duelist")
	await _stand(0.1)
	_blow(foe, tuning.least - 1.0)
	_check("a scratch takes nothing", thief.foe == null and run.wear.step == 0, "")
	_blow(foe)
	_check("a real blow does: it is on its way", thief.foe == foe and not foe.wears and thief._flying.size() == 1, "")
	_check("he goes on with less on him", run.wear.step == 1, "step %d" % run.wear.step)
	await _stand(tuning.flies + 0.2)
	_check("then it has it on", foe.wears and thief._flying.is_empty() and _figure(foe) == &"kit_duelist_plate", str(_figure(foe)))
	_check("it has a name of its kind's", tuning.names[&"kit_duelist"].has(String(thief.called)), str(thief.called))
	var name: String = KitText.THIEVES[thief.called]
	_check("he is told, by that name", warned.has(KitText.THIEF_TOOK % name), str(warned))
	_check("in under sixty letters, however long the name", KitText.THIEVES.values().all(func(one: String) -> bool:
		return (KitText.THIEF_TOOK % one).length() < 60 and (KitText.THIEF_BACK % one).length() < 60), "")
	_check("Toa'uma says it", run.story.talk.will_say(KitTalk.THIEF_TOOK) or not run.story.is_on(), "")
	await _stand(0.2)
	var hud: KitHud = run.get_node(^"KitHud")
	_check("the bar at the top has its name and the plate", (hud._elites[0].name as Label).text == name and (hud._elites[0].plate as Control).visible,
			(hud._elites[0].name as Label).text)
	var other: KitFoes.Foe = _one(&"kit_student", 5.0)
	await _stand(0.1)
	_blow(other)
	_check("a second one takes nothing", thief.foe == foe and not other.wears and thief._flying.is_empty(), "")
	_check("and is called what it is", hud.name_of(other) == KitText.FOES[&"kit_student"][0], hud.name_of(other))


func _check_who_doesnt() -> void:
	print("Who doesn't")
	await _new_run()
	var porter: KitFoes.Foe = _one(&"kit_porter", 12.0)
	await _stand(0.1)
	_blow(porter)
	_check("the Porter has no hands for it", thief.foe == null, "")
	taln.health._hit_invulnerable_left = 0.0
	taln.take_blow(20.0, taln.global_position + Vector3.LEFT, Damage.Type.KINETIC, &"kit_walker")
	_check("nor does one of the crowd take one", thief.foe == null and not thief.has_taken, "")


func _check_down() -> void:
	print("It is brought down")
	await _new_run()
	var foe: KitFoes.Foe = _one(&"kit_duelist")
	await _stand(0.1)
	_blow(foe)
	await _stand(tuning.flies + 0.2)
	_blow(foe, 40.0)
	var before: float = taln.health.current
	_fell(foe)
	await _stand(0.05)
	_check("nobody has it now, it is on its way back", thief.foe == null and thief._flying.size() == 1, "")
	await _stand(tuning.flies + 0.2)
	_check("all his Health is back", taln.health.current > before and is_equal_approx(taln.health.current, taln.tuning.max_health),
			"%.0f, was %.0f" % [taln.health.current, before])
	_check("he is whole again", run.wear.step == 0 and thief.is_plated, "")
	await process_frame
	_check("the plate is beside his heart", (run.get_node(^"KitHud") as KitHud)._plate.visible, "")
	taln.health._hit_invulnerable_left = 0.0
	taln.take_blow(20.0, taln.global_position + Vector3.LEFT)
	var took: float = taln.tuning.max_health - taln.health.current
	_check("a blow takes less", is_equal_approx(took, 20.0 * tuning.takes), "%.1f of 20" % took)
	var next: KitFoes.Foe = _one(&"kit_duelist", 5.0)
	await _stand(0.1)
	_blow(next)
	_check("one theft a run", thief.foe == null and not next.wears, "")
	taln.health._hit_invulnerable_left = 0.0
	taln.take_blow(1.0e6, taln.global_position + Vector3.LEFT)
	_check("it is gone with him", not thief.is_plated and is_equal_approx(taln.health.get_damage_mult(), 1.0), "")


func _check_down_on_the_way() -> void:
	print("It is down before the plate is there")
	await _new_run()
	var foe: KitFoes.Foe = _one(&"kit_duelist")
	await _stand(0.1)
	_blow(foe)
	await _stand(tuning.flies * 0.4)
	_fell(foe)
	await _stand(0.05)
	_check("the plate turns round", thief._flying.size() == 1 and thief._flying[0].to == null, "")
	await _stand(tuning.flies + 0.2)
	_check("and he has it back", thief.is_plated and thief.has_given and warned.is_empty(), str(warned))


func _check_shut() -> void:
	print("A Student with it on")
	await _new_run()
	var foe: KitFoes.Foe = _one(&"kit_student")
	await _stand(0.1)
	_blow(foe)
	await _stand(tuning.flies + 0.2)
	_check("it wears it", _figure(foe) == &"kit_student_plate" and tuning.names[&"kit_student"].has(String(thief.called)), "")
	swarm.set_striker(Kit.STRIKERS[&"meteor"])
	swarm.strike(foe.slot, run.foes.tuning.learns_at + 5.0, Damage.Type.KINETIC, Vector3.ZERO)
	await _stand(0.1)
	_check("shut to a kit it still does", foe.shut == &"meteor" and run.figures.pictures.find_figure(&"kit_student_plate_meteor") >= 0, "")
	_check("each of its bodies is there", Kit.STRIKERS.keys().all(func(kit: StringName) -> bool:
		return run.figures.pictures.find_figure(StringName("kit_student_plate_%s" % kit)) >= 0), "")


func _check_gets_away() -> void:
	print("It gets away")
	await _new_run()
	var foe: KitFoes.Foe = _one(&"kit_duelist")
	await _stand(0.1)
	_blow(foe)
	await _stand(tuning.flies + 0.2)
	var name: StringName = thief.called
	run._end(Cycle.Outcome.HELD)
	_check("he Holds the run and it is still there: away", thief.got_away and thief.is_leaving(), "")
	_check("that is kept", meta.thief == {"kind": "kit_duelist", "name": String(name), "times": 1}, str(meta.thief))
	await _stand(tuning.ducks + tuning.leaps_for * 0.5)
	var node: Node3D = thief._leaving.get("node")
	_check("one leap, up and off", node != null and node.global_position.y > 2.0, "%.1f m up" % (node.global_position.y if node else 0.0))
	await _stand(tuning.leaps_for + 0.4)
	_check("then nobody sees it any more", not thief.is_leaving(), "")
	_check("the end screen says so", (run.get_node(^"KitMenu") as KitMenu).end_facts().any(func(fact: Array) -> bool: return fact[1] == KitText.END_THIEF % KitText.THIEVES[name]), "")


func _check_comes_back() -> void:
	print("It comes back")
	var was: Dictionary = meta.thief.duplicate()
	await _new_run()
	meta.thief = {"kind": "kit_duelist", "name": "harran", "times": 2}
	thief.begin()
	for i in tuning.with_wave - 1:
		thief.send_wave(taln.global_position + Vector3.FORWARD * 20.0, 1.0)
	_check("not with the first ones", thief.foe == null, str(was))
	_check("the pause can say that it is still out there", thief.told() == KitText.HERE_THIEF_WAITS % "Harran", thief.told())
	thief.send_wave(taln.global_position + Vector3.FORWARD * 20.0, 1.0)
	var foe: KitFoes.Foe = thief.foe
	_check("with wave %d it is there" % tuning.with_wave, foe != null and foe.wears and thief.called == &"harran", "")
	_check("he is told by its name", warned.has(KitText.THIEF_BACK % "Harran"), str(warned))
	var plain: KitFoes.Foe = _one(&"kit_duelist", 30.0)
	_check("tougher for each run it got out of", is_equal_approx(foe.most / plain.most, 1.0 + tuning.tougher_each * 2.0), "%.2f times" % (foe.most / plain.most))
	_check("and quicker to leap", foe.hurry < 1.0, "")
	await _stand(0.1)
	_blow(plain)
	_check("nobody else takes one meanwhile", not plain.wears and thief.foe == foe, "")
	_fell(foe)
	await _stand(tuning.flies + 0.2)
	_check("down, he has it back", thief.is_plated, "")
	run._end(Cycle.Outcome.HELD)
	_check("and nobody has one any more", meta.thief.is_empty() and meta.thief_last == &"harran", "")
	await _new_run()
	meta.thief = {"kind": "kit_duelist", "name": "harran", "times": 2}
	thief.begin()
	run._end(Cycle.Outcome.HELD)
	_check("one that never came stays as it is", meta.thief.get("times") == 2 and not thief.got_away, "")
	await _new_run(&"meteor", false)
	meta.thief = {"kind": "kit_student", "name": "harl", "times": 1}
	thief.begin()
	for i in tuning.with_wave + 2:
		thief.send_wave(taln.global_position + Vector3.FORWARD * 20.0, 1.0)
	_check("a Student waits until he has a second kit", thief.foe == null, "")
	run.plague().owned = true
	thief.send_wave(taln.global_position + Vector3.FORWARD * 20.0, 1.0)
	_check("then it comes", thief.foe != null and thief.foe.type.id == &"kit_student", str(run.owned_kits().size()))
	run._end(Cycle.Outcome.CLOSED)
	_check("where the Well closes it has it still", thief.got_away and meta.thief.get("times") == 2 and not thief.is_leaving(), "")


func _check_file() -> void:
	print("What is kept")
	meta.thief = {"kind": "kit_student", "name": "harl", "times": 3}
	meta.thief_last = &"harl"
	meta.save()
	meta.thief = {}
	meta.load_state()
	_check("the file has it", meta.thief == {"kind": "kit_student", "name": "harl", "times": 3} and meta.thief_last == &"harl", str(meta.thief))
	meta.thief = {"kind": "kit_dragon", "name": "harl", "times": 3}
	meta.save()
	meta.load_state()
	_check("one that nobody knows is dropped", meta.thief.is_empty(), "")


func _check_nowhere_else() -> void:
	print("Where there is none of it")
	await _new_run()
	meta.thief = {"kind": "kit_duelist", "name": "harran", "times": 1}
	run.practice.begin(&"kit_duelist")
	await _stand(0.2)
	var foe: KitFoes.Foe = run.foes.nearest_of(&"kit_duelist")[0]
	_blow(foe)
	_check("not while he practises", thief.foe == null and run.wear.step == 0, "")
	tuning.on = false
	await _new_run()
	foe = _one(&"kit_duelist")
	await _stand(0.1)
	_blow(foe)
	for i in 8:
		thief.send_wave(taln.global_position + Vector3.FORWARD * 20.0, 1.0)
	_check("switched off, nobody takes and nobody comes", thief.foe == null and run.wear.step == 0, "")
	tuning.on = true
	meta.thief = {}
