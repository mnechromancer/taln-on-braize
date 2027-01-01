extends "res://tools/checks/p2_41_base.gd"
## P2-95 checks: two ways for each kit to do something it can already, one of them
## his (spec v2.09). What each of the eight does and what it doesn't, when he is
## asked in free play and what comes after, the screen, the HUD, for good at the
## stations he goes back to, the file, and all of it switched off.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_95_checks.gd

var how: KitKnackTuning
var menu: KitMenu
## What said it did something, while each of the eight was tried.
var did: Dictionary[StringName, bool] = {}


func _run() -> void:
	how = KitKnack.tuning
	await _fresh()
	for kit in run.kits:
		kit.did.connect(func(knack: StringName) -> void: did[knack] = true)
	await _check_twice()
	await _check_ahead()
	await _check_clouds()
	await _check_gaze()
	await _check_returns()
	await _check_rubble()
	await _check_last()
	await _check_sick()
	await _check_said()
	await _check_asked()
	await _check_for_good()
	await _check_off()
	_check_words()
	print("\nMANUAL  Each of the eight as it happens, the screen to pick from, its icon beside the kit in the corner.")


func _hand(kit: StringName, knack: StringName) -> void:
	for one in run.kits:
		one.knack = &""
	run.take_kit(run.kit(kit))
	run.kit(kit).knack = knack
	await _ticks(2)


# --- the eight -------------------------------------------------------------------

func _check_twice() -> void:
	await _hand(&"meteor", KitKnack.TWICE)
	var meteor: MeteorKit = run.meteor()
	for knack: StringName in [KitKnack.TWICE, &""] as Array[StringName]:
		meteor.knack = knack
		_quiet()
		await _ticks(2)
		var at := OPEN + Vector3(0.0, 0.0, -14.0)
		meteor.set_cairn(at)
		var cairn: KitCairn = meteor._cairn
		var near: int = _put(run.walker, at + Vector3(3.6, 0.0, 0.0))
		await _ticks(2)
		var landed: int = meteor.landings
		meteor.throw_to(at)
		while meteor.landings == landed:
			await physics_frame
		await _ticks(2)
		var stands: bool = is_instance_valid(cairn) and not cairn.is_queued_for_deletion()
		if knack == &"":
			_check("Without it a Cairn takes one landing", not stands and meteor._cairn == null, "")
			continue
		_check("Twice: it bursts, throws him on and still stands, crooked", stands and cairn.is_cracked and taln.velocity.y > 4.0 and not swarm.is_enemy_alive(near), "%.1f m/s up" % taln.velocity.y)
		taln.reset_body(OPEN)
		await _ticks(2)
		landed = meteor.landings
		meteor.throw_to(at)
		while meteor.landings == landed:
			await physics_frame
		await _ticks(2)
		_check("Twice: the second time it is gone", (not is_instance_valid(cairn) or cairn.is_queued_for_deletion()) and meteor._cairn == null, "")


func _check_ahead() -> void:
	await _hand(&"meteor", KitKnack.AHEAD)
	var meteor: MeteorKit = run.meteor()
	var at := OPEN + Vector3(0.0, 0.0, -16.0)
	var hit := func(far: float) -> Array:
		_quiet()
		var on: int = _put(run.walker, at + Vector3(0.0, 0.0, -9.0))
		var beside: int = _put(run.walker, at + Vector3(4.5, 0.0, -9.0))
		var beyond: int = _put(run.walker, at + Vector3(0.0, 0.0, -how.ahead_far - 3.0))
		await _ticks(2)
		var stood: Dictionary = {on: swarm.get_enemy_position(on), beside: swarm.get_enemy_position(beside), beyond: swarm.get_enemy_position(beyond)}
		var landed: int = meteor.landings
		meteor.throw_to(taln.global_position + Vector3(0.0, 0.0, -far))
		while meteor.landings == landed:
			await physics_frame
		await _ticks(12)
		return ([on, beside, beyond] as Array[int]).map(func(slot: int) -> bool:
			return not swarm.is_enemy_alive(slot) or swarm.get_enemy_position(slot).distance_to(stood[slot]) > 0.8)
	var thrown: Array = await hit.call(16.0)
	_check("Straight on: who stands ahead of his landing is thrown, who stands beside that line isn't", thrown == [true, false, false], "%s, %.1f m/s" % [thrown, meteor._landed_speed])
	meteor.knack = &""
	thrown = await hit.call(16.0)
	_check("Without it nobody so far off is", thrown == [false, false, false], str(thrown))
	meteor.knack = KitKnack.AHEAD
	_quiet()
	var places: Array[Vector3] = run.earth().across(at + Vector3(0.0, 0.0, -7.0), 0.0, 3)
	run.earth().stone = 40.0
	var wall: KitWall = run.earth().raise_wall(places)
	await _ticks(6)
	var landed: int = meteor.landings
	meteor.throw_to(at)
	while meteor.landings == landed:
		await physics_frame
	await _ticks(20)
	_check("Straight on: a wall of his in the way slides on", wall.middle().z < places[1].z - 2.0, "%.1f m" % (places[1].z - wall.middle().z))


func _check_clouds() -> void:
	await _hand(&"plague", KitKnack.CLOUDS)
	var plague: PlagueKit = run.plague()
	_quiet()
	await _ticks(2)
	var at := OPEN + Vector3(0.0, 0.0, -12.0)
	var ill: int = _put(run.walker, at)
	swarm.infect_enemy(ill, 1)
	plague.burst(ill)
	await _ticks(2)
	_check("Clouds: whoever bursts leaves one", plague._small.size() == 1 and plague._small[0].is_small and plague._small[0].radius < plague.tuning.spore_radius, "%d" % plague._small.size())
	var later: int = _put(run.walker, at + Vector3(1.0, 0.0, 0.0))
	await _seconds(0.5)
	_check("Clouds: who walks into it falls ill", swarm.is_enemy_infected(later), "")
	for i in 12:
		plague._leave_cloud(OPEN + Vector3(i * 3.0 - 18.0, 0.0, -20.0))
	_check("Clouds: so many at once", plague._small.size() == how.clouds_most, "%d" % plague._small.size())
	plague._small[-1].left = 0.0
	plague._leave_cloud(plague._small[0].position + Vector3(0.5, 0.0, 0.0))
	_check("Clouds: and none in another", plague._small.size() == how.clouds_most - 1, "%d" % plague._small.size())
	await _seconds(how.cloud_seconds + 2.0)
	_check("Clouds: they are gone after a while", plague._small.all(func(one: Variant) -> bool: return not is_instance_valid(one)), "")
	plague.knack = &""
	ill = _put(run.walker, at)
	swarm.infect_enemy(ill, 1)
	plague.burst(ill)
	_check("Without it nobody leaves any", run.get_children().filter(func(one: Node) -> bool: return one is KitCloud and (one as KitCloud).left > 0.0).is_empty(), "")


func _check_gaze() -> void:
	await _hand(&"plague", KitKnack.GAZE)
	var plague: PlagueKit = run.plague()
	for full: bool in [false, true]:
		_quiet()
		await _ticks(2)
		var at := OPEN + Vector3(0.0, 0.0, -14.0)
		var one: int = _put(run.walker, at)
		var close: int = _put(run.walker, at + Vector3(3.0, 0.0, 0.0))
		var off: int = _put(run.walker, at + Vector3(how.gaze_radius + 3.0, 0.0, 0.0))
		await _ticks(2)
		plague._pierce(one, true, at + Vector3.UP * 1.5, Vector3.FORWARD, {"full": full, "auto": false, "from": OPEN})
		if full:
			_check("In the eye: a full thorn, and who stands near falls ill", swarm.is_enemy_infected(close) and not swarm.is_enemy_infected(off), "")
		else:
			_check("In the eye: a quick one does nothing more", not swarm.is_enemy_infected(close), "")


func _check_returns() -> void:
	await _hand(&"earth", KitKnack.BACK)
	var earth: EarthKit = run.earth()
	var push := func(ahead: float) -> Array[float]:
		_quiet()
		await _ticks(2)
		earth.stone = 40.0
		var wall: KitWall = earth.raise_wall(earth.across(OPEN + Vector3(0.0, 0.0, -4.0), 0.0, 3))
		await _ticks(6)
		var was: float = wall.middle().z
		wall.push(Vector3.FORWARD, earth.tuning.push_speed, ahead)
		while wall.is_going():
			await physics_frame
		var there: float = wall.middle().z
		await _seconds(2.0)
		return [was, there, wall.middle().z] as Array[float]
	var z: Array[float] = await push.call(12.0)
	_check("There and back: it goes, and it is where it stood again", z[1] < z[0] - 11.0 and absf(z[2] - z[0]) < 0.4, "%.1f, %.1f, %.1f" % z)
	z = await push.call(how.back_from - 1.0)
	_check("There and back: not from two steps off", z[2] < z[0] - 1.0, "%.1f, %.1f, %.1f" % z)
	earth.knack = &""
	z = await push.call(12.0)
	_check("Without it it stays there", absf(z[2] - z[1]) < 0.1, "%.1f, %.1f, %.1f" % z)
	earth.knack = KitKnack.BACK
	_quiet()
	await _ticks(2)
	earth.stone = 40.0
	var wall: KitWall = earth.raise_wall(earth.across(OPEN + Vector3(0.0, 0.0, -4.0), 0.0, 3))
	await _ticks(6)
	wall.push(Vector3.FORWARD, earth.tuning.push_speed, 14.0)
	while wall.is_going():
		await physics_frame
	var stands := OPEN + Vector3(0.0, 0.0, -11.0)
	taln.reset_body(stands)
	var on_it: int = _put(run.walker, OPEN + Vector3(1.0, 0.0, -14.5))
	await _seconds(1.5)
	_check("There and back: it stops short of him, and goes over whoever stands between", wall.middle().z < stands.z - 1.0 and taln.global_position.distance_to(stands) < 0.5 and not wall.is_going() \
			and (not swarm.is_enemy_alive(on_it) or swarm.get_enemy_position(on_it).z > -50.0), "%.1f m before him" % (stands.z - wall.middle().z))


func _check_rubble() -> void:
	await _hand(&"earth", KitKnack.RUBBLE)
	var earth: EarthKit = run.earth()
	for knack: StringName in [KitKnack.RUBBLE, &""] as Array[StringName]:
		earth.knack = knack
		_quiet()
		await _ticks(2)
		earth.stone = 40.0
		var wall: KitWall = earth.raise_wall(earth.across(OPEN + Vector3(0.0, 0.0, -6.0), 0.0, 1))
		await _ticks(6)
		var slot: int = _put(run.walker, OPEN + Vector3(0.0, 0.0, -7.8))
		await _ticks(2)
		wall.blocks[0].take_damage(9999.0)
		await _ticks(3)
		_check("Loose stone: what they break falls on them" if knack != &"" else "Without it it only breaks", swarm.is_enemy_alive(slot) == (knack == &""), "")


func _check_last() -> void:
	await _hand(&"summon", KitKnack.LAST)
	var army: SummonKit = run.summon()
	for knack: StringName in [KitKnack.LAST, &""] as Array[StringName]:
		army.knack = knack
		_quiet()
		await _ticks(2)
		army.motes = 40.0
		army.raise(&"shield")
		await _ticks(3)
		var unit: KitUnit = army.army()[0]
		var slot: int = _put(run.walker, unit.global_position + Vector3(1.6, 0.0, 0.0))
		unit.take_damage(9999.0)
		await _ticks(3)
		_check("Last blow: whoever falls strikes round him" if knack != &"" else "Without it he only falls", swarm.is_enemy_alive(slot) == (knack == &""), "")
	army.knack = KitKnack.LAST
	_quiet()
	await _ticks(2)
	army.motes = 40.0
	army.raise(&"shield")
	await _ticks(3)
	var slot: int = _put(run.walker, army.army()[0].global_position + Vector3(1.6, 0.0, 0.0))
	army.army()[0].crumble(false)
	await _ticks(3)
	_check("Last blow: not when he is only put away", swarm.is_enemy_alive(slot), "")


func _check_sick() -> void:
	await _hand(&"summon", KitKnack.SICK)
	var army: SummonKit = run.summon()
	for knack: StringName in [KitKnack.SICK, &""] as Array[StringName]:
		army.knack = knack
		_quiet()
		await _ticks(2)
		var slot: int = _put(run.brute, OPEN + Vector3(0.0, 0.0, -12.0))
		await _ticks(2)
		_look_at(swarm.get_enemy_position(slot) + Vector3.UP * 0.8)
		await _ticks(2)
		army._bolt_left = 0.0
		army.bolt()
		_check("Sick stones: a bolt makes him ill" if knack != &"" else "Without it a bolt doesn't", swarm.is_enemy_infected(slot) == (knack != &""), "alive %s" % swarm.is_enemy_alive(slot))
		_quiet()
		await _ticks(2)
		army.motes = 40.0
		var sling: KitUnit = army._stand(&"sling", OPEN + Vector3(0.0, 0.0, -2.0))
		slot = _put(run.brute, OPEN + Vector3(0.0, 0.0, -14.0))
		var combos: int = run.combos.size()
		sling._cool = 0.0
		for i in 180:
			await physics_frame
			if swarm.is_enemy_infected(slot):
				break
		_check("Sick stones: so does a sling's stone" if knack != &"" else "Nor a sling's stone", swarm.is_enemy_infected(slot) == (knack != &"") and run.combos.size() == combos, "%d things together" % run.combos.size())


# --- what they say ---------------------------------------------------------------

func _check_said() -> void:
	var quiet: Array = []
	for kit: StringName in KitKnack.OF:
		for knack: StringName in KitKnack.OF[kit]:
			if not did.has(knack) or KitTalkText.pieces(StringName("knack." + knack)).size() < 2:
				quiet.append(knack)
	_check("Said: each of the eight says when it did something, and they have a word for it", quiet == [KitKnack.AHEAD, KitKnack.RUBBLE, KitKnack.LAST], "not with only one struck: %s" % [quiet])
	how.worth_a_word = 1
	await _check_ahead()
	await _check_rubble()
	await _check_last()
	how.worth_a_word = 2
	_check("Said: those three with two or more", did.size() == 8, "%d" % did.size())
	await _hand(&"earth", KitKnack.BACK)
	var talk: KitTalk = run.story.talk
	talk._due.clear()
	run.earth().did.emit(KitKnack.BACK)
	var free: int = talk._due.size()
	run.story.station = run.story.tuning.station(&"gates")
	talk._since_remark = INF
	talk._since_call = INF
	run.earth().did.emit(KitKnack.BACK)
	_check("Said: at his stations, not in free play", free == 0 and talk._due.size() == 1 and talk._due[0].name == &"knack.returns", str(talk._due))
	talk._due.clear()
	run.story.station = null


# --- when he picks ---------------------------------------------------------------

func _check_asked() -> void:
	await _fresh()
	menu = run.get_node(^"KitMenu") as KitMenu
	var due: Array[Kit] = []
	var stepped: Array[Kit] = []
	run.progress.knack_due.connect(func(kit: Kit) -> void: due.append(kit))
	run.progress.stepped.connect(func(kit: Kit) -> void: stepped.append(kit))
	_quiet()
	await _ticks(2)
	taln.launch(Vector3(0.0, 12.0, 0.0))
	run.progress.give_next()
	await _ticks(5)
	_check("Not while he is in the air", due.is_empty() and menu.asks == &"" and stepped.is_empty(), "")
	await _until_down()
	await _ticks(4)
	_check("Then he is asked, for the kit in his hand", due.size() == 1 and due[0] == run.hand and menu.asks == &"knack", "%s" % menu.asks)
	var texts: String = " ".join(menu.find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text)) + " ".join(menu._rows.map(func(one: Button) -> String: return one.text))
	_check("Two rows, each with what it does", menu._rows.size() == 2 and texts.contains(KitText.KNACKS[KitKnack.TWICE][1]) and texts.contains(KitText.KNACKS[KitKnack.AHEAD][1]), texts.left(200))
	menu._held = 0.0
	menu.press(1)
	await _ticks(3)
	_check("He has the one he picked, and hits no harder for it", run.meteor().knack == KitKnack.AHEAD and run.meteor().step == 0 and menu.asks == &"" and not paused, run.meteor().knack)
	var hud := run.get_node(^"KitHud") as KitHud
	await process_frame
	await process_frame
	var cell: Dictionary = hud._kits[run.kits.find(run.meteor())]
	_check("Its icon is beside the kit", (cell.ways[0] as Control).visible and (cell.ways[0] as KitIcon).shown == KitKnack.AHEAD, "")
	_check("It is in the run's book", run.progress.book_text().contains("ahead"), run.progress.book_text().right(60))
	var kits: Array[String] = []
	for i in 3:
		run.progress.give_next()
		await _ticks(3)
		kits.append(String(due[-1].id))
		menu._held = 0.0
		menu.press(0)
		await _ticks(3)
	kits.sort()
	_check("Then one for each of the others", kits == (["earth", "plague", "summon"] as Array[String]) and stepped.is_empty(), str(kits))
	run.progress.give_next()
	await _ticks(3)
	_check("After that a kit hits harder", stepped.size() == 1 and due.size() == 4 and menu.asks == &"", "%d" % stepped.size())
	await _fresh()
	_check("The next run begins without any", run.kits.all(func(kit: Kit) -> bool: return kit.knack == &""), "")


# --- for good --------------------------------------------------------------------

func _check_for_good() -> void:
	menu = run.get_node(^"KitMenu") as KitMenu
	meta.wipe()
	meta.stations_held.assign([&"shelf", &"watch", &"gates"])
	meta.mark_station(&"shelf", false, &"watch")
	_check("Back at a station and it is Closed: nothing", meta.knacks_due.is_empty(), "")
	meta.mark_station(&"shelf", true, &"watch")
	_check("Held: he may pick one for it", meta.knacks_due == ([&"shelf"] as Array[StringName]), str(meta.knacks_due))
	meta.mark_station(&"shelf", true, &"gates")
	_check("Held again without something else: not once more", meta.knacks_due.size() == 1, "")
	menu._go_on()
	var kit: Kit = run.kit(run.story.tuning.station(&"shelf").kit)
	_check("He is asked before the stations' screen, about that station's kit", menu.asks == &"knack" and menu._rows.size() == 2, menu.asks)
	menu._held = 0.0
	menu.press(1)
	_check("It is his", meta.knacks == ({kit.id: KitKnack.OF[kit.id][1]} as Dictionary[StringName, StringName]) and meta.knacks_due.is_empty() and menu.asks == &"story", "%s, %s" % [meta.knacks, menu.asks])
	var texts: String = " ".join(menu.find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text))
	_check("The stations' screen says which", texts.contains(KitText.YOUR_WAYS) and texts.contains(KitText.KNACKS[KitKnack.OF[kit.id][1]][0]), texts.left(200))
	menu._shut()
	var again := Meta.new()
	again.path = meta.path
	again.load_state()
	_check("It is in the file", again.knacks == meta.knacks and again.knacks_due.is_empty(), str(again.knacks))
	again.free()
	meta.knacks_due.assign([&"shelf"])
	menu.ask_knack_for_good()
	_check("Another time he may swap it, and a hasty press keeps what he has", menu._rows[1].has_focus() and menu._rows[1].text.contains(KitText.KNACK_KEPT.trim_prefix("%s")), menu._rows[1].text)
	menu._held = 0.0
	menu.press(0)
	_check("Then it is the other", meta.knacks[kit.id] == KitKnack.OF[kit.id][0], str(meta.knacks))
	menu._shut()
	var bare: Array[KitStation] = run.story.tuning.stations.filter(func(one: KitStation) -> bool: return one.kit == &"")
	_check("A station without a kit of its own is for one that has none yet", not bare.is_empty() and run.story.knack_kit(bare[0].id).id != kit.id, "")
	run.story.station = run.story.tuning.station(&"parting")
	run.progress.begin(&"meteor", false)
	_check("At a station he has it", kit.knack == KitKnack.OF[kit.id][0], kit.knack)
	_check("There nobody asks him", not run.progress.takes_knack(run.earth()), "")
	kit.knack = &""
	run.story.station = run.story.tuning.station(&"night")
	run.progress.begin(&"meteor", true)
	_check("On Roshar he hasn't", kit.knack == &"", kit.knack)
	run.story.station = null
	run.progress.begin(&"meteor", true)
	_check("Nor in free play, where he picks", kit.knack == &"", kit.knack)
	meta.begin_story_again()
	_check("The story begun again: they are gone", meta.knacks.is_empty() and meta.knacks_due.is_empty(), "")


func _check_off() -> void:
	how.on = false
	await _fresh()
	var stepped: Array[Kit] = []
	run.progress.stepped.connect(func(kit: Kit) -> void: stepped.append(kit))
	run.progress.give_next()
	await _ticks(3)
	_check("Switched off a kit hits harder at once", stepped.size() == 1 and run.kits.all(func(kit: Kit) -> bool: return kit.knack == &""), "")
	how.on = true


func _check_words() -> void:
	var ok: bool = KitIcons.has(&"knack")
	for kit: StringName in KitText.NAMES:
		ok = ok and KitKnack.OF[kit].size() == 2 and KitKnack.OF[kit].all(func(id: StringName) -> bool: return KitText.KNACKS.has(id) and KitIcons.has(id))
	_check("Two for each kit, each with its words and its icon", ok, "")
