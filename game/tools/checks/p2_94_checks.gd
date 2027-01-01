extends "res://tools/checks/p2_41_base.gd"
## P2-94 checks: what he leaves on a map of the four-kit run and finds there again
## (spec v2.08). What is kept at the end of a run and what isn't, that it is still
## there from the file, his worn wall, his old Cairn, his soldiers on one knee, the
## bush, a Thunderclast's stones, who may use which, how many at most, where none of
## it is, the small map, the plans and the end screen, what they say about it.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_94_checks.gd

const WALL: Array = [[-18.0, -30.0], [-16.6, -30.0], [-15.2, -30.0], [-13.8, -30.0], [-12.4, -30.0]]
const CAIRN: Array = [-20.0, -40.0]
const BUSH: Array = [-9.0, -44.0]
const MEN: Array = [{"sort": "shield", "at": [-15.0, -48.0], "face": 0.0, "body": 0}, {"sort": "sling", "at": [-12.0, -48.0], "face": 1.0, "body": 1}, {"sort": "hound", "at": [-18.0, -48.0], "face": 0.0, "body": 0}]

var remains: KitRemains
var tuning: KitRemainsTuning


func _run() -> void:
	tuning = KitRemains.tuning
	await _check_first_time()
	await _check_what_stays()
	await _check_file()
	await _check_wall()
	await _check_cairn()
	await _check_soldiers()
	await _check_bush()
	await _check_heap()
	await _check_only_there()
	await _check_most()
	await _check_not_there()
	_check_every_map()
	await _check_shown()
	await _check_words()
	print("\nMANUAL  A worn wall, an old Cairn, his soldiers on one knee, the bush and each Thunderclast's stones, from behind him and on the map.")


## A run on this map with this left there, as this kit or with all four.
func _with(there: Dictionary, first: StringName = &"meteor", everything: bool = true) -> void:
	await _fresh(first, everything)
	remains = run.remains
	meta.left_there.clear()
	if not there.is_empty():
		meta.leave(run.layout.id, there)
	remains.lay_out()
	run.earth().stone = 40.0
	await _ticks(2)


## Nobody there, he stands here, and what he had left is there again.
func _again(at: Vector3) -> void:
	_quiet(at)
	await _ticks(2)
	remains.lay_out()


func _all_of_it() -> Dictionary:
	return {"walls": [{"at": WALL, "face": 0.0}], "cairn": CAIRN, "bush": BUSH, "soldiers": MEN.duplicate(true), "heaps": [{"clast": "", "at": [-2.0, -40.0], "face": 0.4}]}


func _kinds() -> Array:
	return remains.things.map(func(one: KitRemains.Thing) -> StringName: return one.what)


func _check_first_time() -> void:
	await _with({})
	_check("The first time on a map there is nothing", remains.things.is_empty() and remains.what_stays().is_empty() and (run.get_node(^"KitMenu") as KitMenu).stays_facts().is_empty(), str(_kinds()))


func _check_what_stays() -> void:
	var walls: Array[KitWall] = []
	for z: float in [-30.0, -26.0]:
		walls.append(run.earth().raise_wall(run.earth().line(Vector3(-20.0, 0.0, z), Vector3(-12.0, 0.0, z))))
	walls[1].is_auto = true
	run.meteor().set_cairn(Vector3(-20.0, 0.0, -42.0))
	var army: SummonKit = run.summon()
	army.motes = 100.0
	for sort: StringName in [&"shield", &"sling"]:
		army.known[sort] = true
		army.raise(sort)
	await _ticks(20)
	taln.health.current = 1.0
	taln.global_position = Vector3(-8.0, 0.1, -40.0)
	taln._go_down()
	await _ticks(2)
	run.breaker.be(&"")
	run.breaker.is_down = true
	var there: Dictionary = remains.what_stays()
	_check("The wall he raised stays, not one the kit raised by itself", there.walls.size() == 1 and there.walls[0].at.size() == walls[0].blocks.size() and absf(there.walls[0].at[0][1] + 30.0) < 0.1, str(there.get("walls")))
	_check("So do his last Cairn, and where he went down", there.cairn == [-20.0, -42.0] and there.bush == [-8.0, -40.0], "%s, %s" % [there.get("cairn"), there.get("bush")])
	_check("Who stood with him at the end waits there", there.soldiers.size() == 2 and there.soldiers.all(func(one: Dictionary) -> bool: return one.sort in ["shield", "sling"]), str(there.get("soldiers")))
	run.story.station = (load("res://data/tuning/kits/kit_story_tuning.tres") as KitStoryTuning).station(&"muster")
	var falls: bool = not remains.what_stays().has("soldiers")
	run.story.station = null
	_check("Nobody waits where whoever he calls falls within seconds", falls, "")
	_check("A Thunderclast he broke lies near where it fell", there.heaps.size() == 1 and KitRemains._place(there.heaps[0].at).distance_to(run.breaker.global_position) < 30.0, str(there.get("heaps")))
	run.breaker.is_down = false
	_check("One he didn't break doesn't", not remains.what_stays().has("heaps"), "")
	for block: KitBlock in walls[0].blocks.slice(0, 4):
		block.crumble(false)
	run.earth().tick(0.01)
	_check("A wall with too few stones left is none", not remains.what_stays().has("walls"), "%d of %d" % [walls[0].blocks.size(), tuning.wall_least])


## As it is once it has been in the file: a number there is a number, with or without a point.
func _as_kept(what: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(what)))


func _check_file() -> void:
	await _with(_all_of_it())
	var before: String = _as_kept(meta.left_there[run.layout.id])
	meta.load_state()
	_quiet()
	await _ticks(2)
	_check("It is there from the file", _as_kept(meta.left_there.get(run.layout.id, {})) == before, before.left(80))
	remains.lay_out()
	_check("And all of it stands on the map again", _kinds() == [&"wall", &"soldier", &"soldier", &"soldier", &"cairn", &"bush", &"heap"], str(_kinds()))
	_check("What he doesn't use stays as it is", _as_kept(remains.what_stays()) == _as_kept(meta.left_there[run.layout.id]), JSON.stringify(remains.what_stays()).left(120))
	meta.begin_story_again()
	_check("The story begun again: it is gone", meta.left_there.is_empty(), "")


func _check_wall() -> void:
	await _with({"walls": [{"at": WALL, "face": 0.0}]}, &"earth")
	var earth: EarthKit = run.earth()
	await _again(Vector3(-15.2, 0.0, -38.0))
	earth.stone = 20.0
	var stumps: Array = remains.things[0].node.get_children()
	_check("His old wall is a row of stumps he can walk over", stumps.size() == 5 and stumps.all(func(one: MeshInstance3D) -> bool: return one.mesh.get_aabb().end.y < 1.0) and not run.is_stone_at(Vector3(-15.2, 0.0, -30.0), 0.4), "%d" % stumps.size())
	_look_at(Vector3(-15.2, 0.0, -30.0))
	await _ticks(2)
	_check("He is told what it costs to raise it again", earth.hint_text() == KitText.RAISE_AGAIN % 3, earth.hint_text())
	await _tap(&"right")
	await _ticks(2)
	_check("A tap raises it for half the stone, whole", earth.walls.size() == 1 and earth.walls[0].blocks.size() == 5 and absf(earth.stone - 17.0) < 0.2 and earth.walls[0].missing() < 0.01,
			"%d walls, %.1f stone" % [earth.walls.size(), earth.stone])
	_check("The stumps are gone, and it stays as a wall of this run", remains.things.is_empty() and remains.what_stays().walls.size() == 1, str(_kinds()))
	await _again(Vector3(-15.2, 0.0, -38.0))
	earth.stone = 2.0
	_look_at(Vector3(-15.2, 0.0, -30.0))
	await _ticks(2)
	await _tap(&"right")
	await _ticks(2)
	_check("With too little stone it stays down", earth.walls.is_empty() and remains.things.size() == 1, "%.1f stone" % earth.stone)
	earth.stone = 20.0
	_look_at(Vector3(-19.0, 0.0, -33.0))
	await _ticks(2)
	hands.press(&"right")
	await _ticks(2)
	_look_at(Vector3(-11.0, 0.0, -30.6))
	await _ticks(2)
	hands.release(&"right")
	await _ticks(2)
	_check("A line drawn there is a new wall", earth.walls.size() == 1 and remains.of_kind(&"wall").size() == 1, "%d" % earth.walls.size())


func _check_cairn() -> void:
	await _with({"cairn": CAIRN})
	var at: Vector3 = KitRemains._place(CAIRN)
	await _again(at + Vector3(12.0, 0.0, 0.0))
	var walker: int = _put(run.walker, at + Vector3(0.0, 0.0, 6.0), false)
	await _seconds(1.5)
	var cairn := remains.things[0].node as KitCairn
	_check("They don't care for his old Cairn", cairn.pull_radius <= 0.0 and swarm.is_enemy_alive(walker), "%.1f m off" % swarm.get_enemy_position(walker).distance_to(at))
	_check("It is lit once he has Meteor", cairn._ring.visible and run.meteor()._cairn == cairn, "")
	swarm.clear_all()
	var slot: int = _put(run.walker, at + Vector3(2.5, 0.0, 0.0))
	run.meteor().throw_to(at)
	var most: float = 0.0
	await _ticks(20)
	while taln.velocity.y > 0.0:
		await physics_frame
	for i in 90:
		await physics_frame
		most = maxf(most, taln.velocity.y)
	_check("He comes down on it: it bursts and throws him on", not is_instance_valid(cairn) and most > 6.0 and not swarm.is_enemy_alive(slot), "%.1f m/s up" % most)
	_check("Then it is gone", remains.things.is_empty() and not remains.what_stays().has("cairn"), str(_kinds()))
	await _again(at + Vector3(12.0, 0.0, 0.0))
	await _ticks(2)
	run.meteor().set_cairn(at + Vector3(6.0, 0.0, 0.0))
	await _ticks(3)
	_check("A new one takes its place", remains.things.is_empty() and run.structures().count(&"kit_cairn") == 1 and remains.what_stays().cairn == [-14.0, -40.0], str(remains.what_stays()))


func _check_soldiers() -> void:
	await _with({"soldiers": MEN.duplicate(true)}, &"summon")
	var army: SummonKit = run.summon()
	await _again(Vector3(-15.0, 0.0, -36.0))
	await _seconds(1.0)
	_check("His soldiers wait where he left them", army.army().is_empty() and remains.things.size() == 3, str(_kinds()))
	_check("On one knee, gray", not remains.things[0].node is FigureCard or (remains.things[0].node as FigureCard).doing_now() == &"kneel", "")
	taln.global_position = Vector3(-15.0, 0.1, -45.5)
	await _seconds(tuning.wake_seconds + 0.4)
	var up: Array = army.army().map(func(unit: KitUnit) -> StringName: return unit.sort)
	_check("He comes near and they get up, for nothing", up.has(&"shield") and up.has(&"sling") and up.has(&"hound"), str(up))
	_check("Each in the body he had when he was left there (P2-156)",
			army.army().all(func(unit: KitUnit) -> bool: return unit.body == int(unit.sort == &"sling"))
			and (remains._his_soldiers()[1] as Dictionary).get("body") == army.army()[1].body, str(army.army().map(func(unit: KitUnit) -> int: return unit.body)))
	_check("They are with him from then on", remains.things.is_empty(), str(_kinds()))
	_quiet(Vector3(-15.0, 0.0, -36.0))
	army.motes = 100.0
	army.known[&"shield"] = true
	for i in 20:
		army.motes = 100.0
		army.raise(&"shield")
		await _ticks(1)
	remains.lay_out()
	taln.global_position = Vector3(-15.0, 0.1, -45.5)
	await _seconds(tuning.wake_seconds + 0.5)
	_check("With no room for them they wait on", remains.of_kind(&"soldier").size() == 3, "%.1f of %d" % [army.taken(), army.room()])


func _check_bush() -> void:
	await _with({"bush": BUSH}, &"plague")
	var at: Vector3 = KitRemains._place(BUSH)
	await _again(at + Vector3(-16.0, 0.0, 0.0))
	var slots: Array[int] = []
	for i in 4:
		slots.append(_put(run.walker, at + Vector3(3.0 + i, 0.0, 2.0), false))
	var ill: int = 0
	for i in 60 * 5:
		await physics_frame
		ill = maxi(ill, swarm.get_infected_count())
	_check("They go for the bush, and it bursts among them", remains.things.is_empty() and run.structures().count(&"kit_bush") == 0 and ill > 2, "%d ill" % ill)
	_check("It is gone then", not remains.what_stays().has("bush"), "")


func _check_heap() -> void:
	for clast: StringName in KitFoeStone.ICONS:
		await _with({"heaps": [{"clast": String(clast), "at": [-15.0, -44.0], "face": 0.4}]}, &"earth")
		await _again(Vector3(-15.0, 0.0, -30.0))
		run.earth().stone = 10.0
		var heap := remains.things[0].node as KitHeap
		var box := AABB(Vector3.ZERO, Vector3.ZERO)
		var parts: int = 0
		for node: Node in heap.get_children():
			if node is MeshInstance3D:
				box = box.merge((node as MeshInstance3D).transform * (node as MeshInstance3D).mesh.get_aabb())
				parts += 1
		_check("What is left of %s: stones of its own, about as big as what he bumps into" % (clast if clast != &"" else &"the first"),
				parts == KitRemains.HEAPS[clast].size() and box.size.x < 8.0 and box.end.y > 1.4 and box.end.y < 4.5, "%d, %s" % [parts, box])
		await _ticks(3)
		_check("It is stone: nothing goes up there, and he runs into it", run.is_stone_at(Vector3(-15.0, 0.0, -44.0), 0.4), "")
		# Whoever walks there goes round it.
		var slot: int = _put(run.walker, Vector3(-15.0, 0.0, -50.0), false)
		var nearest: float = INF
		for i in 60 * 6:
			await physics_frame
			var there: Vector3 = swarm.get_enemy_position(slot)
			nearest = minf(nearest, Vector2(there.x + 15.0, there.z + 44.0).length())
		var far: float = swarm.get_enemy_position(slot).z
		_check("They go round it and on", nearest > tuning.heap_radius - 0.2 and far > -42.0, "%.1f m near, then at %.1f" % [nearest, far])
		swarm.clear_all()
		var had: float = run.earth().stone
		taln.global_position = Vector3(-15.0, 0.1, -40.4)
		await _ticks(4)
		var got: float = run.earth().stone - had
		await _ticks(30)
		_check("Earthshaper finds stone in it once", absf(got - tuning.heap_stone) < 0.2 and run.earth().stone - had < tuning.heap_stone + 0.5 and remains.of_kind(&"heap").size() == 1, "%.1f" % got)


## Without the kit it is for each of them only stands there.
func _check_only_there() -> void:
	await _with(_all_of_it(), &"meteor", false)
	run.meteor().owned = false
	await _again(Vector3(-15.0, 0.0, -45.5))
	for i in 3:
		_put(run.walker, Vector3(-9.0 + i, 0.0, -46.0), false)
	await _seconds(2.5)
	_check("Without its kit nothing of it does anything", remains.things.size() == 7 and run.units().is_empty() and run.meteor()._cairn == null, str(_kinds()))


func _check_most() -> void:
	await _with(_all_of_it())
	_quiet()
	var walls: Array = []
	for i in 3:
		walls.append({"at": [[-20.0, -20.0 + i * 3.0], [-18.6, -20.0 + i * 3.0], [-17.2, -20.0 + i * 3.0]], "face": 0.0})
	meta.left_there[run.layout.id]["walls"] = walls
	meta.left_there[run.layout.id]["heaps"] = [{"clast": "", "at": [-2.0, -40.0], "face": 0.0}, {"clast": "ram", "at": [-2.0, -30.0], "face": 0.0}, {"clast": "hand", "at": [-2.0, -20.0], "face": 0.0}]
	remains.lay_out()
	run.earth().stone = 40.0
	run.earth().raise_wall(run.earth().line(Vector3(-20.0, 0.0, -44.0), Vector3(-12.0, 0.0, -44.0)))
	run.breaker.is_down = true
	var there: Dictionary = remains.what_stays()
	run.breaker.is_down = false
	_check("So many walls at most, this run's first", there.walls.size() == tuning.walls_most and absf(there.walls[0].at[0][1] + 44.0) < 0.1, "%d" % there.walls.size())
	_check("So many Thunderclasts, the oldest goes", there.heaps.size() == tuning.heaps_most and there.heaps[0].clast == "ram", str(there.heaps.map(func(one: Dictionary) -> String: return one.clast)))
	_check("So many soldiers", there.soldiers.size() == tuning.soldiers_most, "%d" % there.soldiers.size())


func _check_not_there() -> void:
	tuning.on = false
	await _with(_all_of_it())
	_check("Switched off there is nothing", remains.things.is_empty(), "")
	tuning.on = true
	await _with(_all_of_it())
	meta.left_there.clear()
	run.story.station = run.story.tuning.station(&"parting")
	run.story.is_trying = true
	remains.keep()
	_check("A run he only tries leaves nothing", meta.left_there.is_empty(), "")
	run.story.is_trying = false
	remains.keep()
	_check("One at his station does", not meta.left_there.is_empty(), str(meta.left_there.keys()))
	run.story.station = run.story.tuning.station(&"night")
	_check("There is none of it on Roshar", not remains.is_here(), "")
	run.story.station = null


## Every map of Braize has room for a Thunderclast's stones, off its roads.
func _check_every_map() -> void:
	var ok: bool = true
	var said: PackedStringArray = []
	for map: StringName in KitText.MAPS:
		var layout: KitMapLayout = KitMapLayout.of(map)
		if layout.goal != KitMapLayout.Goal.WELL:
			continue
		said.append(map)
		for road in layout.roads:
			ok = ok and road.points.size() > 1
	_check("The maps it is on", ok and said.size() >= 9, ", ".join(said))


func _check_shown() -> void:
	for map: StringName in [&"two", &"three", &"stones", &"view", &"gaps", &"field", &"gates", &"descent", &"stair", &"count"]:
		scene = "res://scenes/kit_run%s.tscn" % ("" if map == &"two" else "_" + map)
		await _with({})
		await _ticks(2)
		var heaps: Array[Dictionary] = []
		for i in tuning.heaps_most:
			var at: Variant = remains.room_for_a_heap(KitMapLayout.on_ground(run.layout.breaker), heaps)
			if at != null:
				heaps.append({"clast": "", "at": KitRemains._flat(at), "face": 0.0})
		meta.leave(run.layout.id, {"heaps": heaps})
		remains.lay_out()
		await _ticks(2)
		_check("%s: room for the stones of three Thunderclasts, off the roads" % map, heaps.size() == tuning.heaps_most and remains.things.size() == tuning.heaps_most,
				"%d, %.0f m off" % [heaps.size(), KitRemains._place(heaps[-1].at).distance_to(run.breaker.global_position) if not heaps.is_empty() else -1.0])
	scene = RUN
	await _with(_all_of_it())
	var menu := run.get_node(^"KitMenu") as KitMenu
	var facts: Array[Array] = menu.stays_facts()
	_check("The end screen says what stays, each with its icon", facts.size() == 5 and facts.all(func(one: Array) -> bool: return KitIcons.has(one[0]) and one[1] != ""), str(facts))
	run._end(Cycle.Outcome.CLOSED)
	await create_timer(3.2, true, false, true).timeout
	var said: String = ""
	for label: Node in menu.find_children("*", "Label", true, false):
		said += (label as Label).text + "|"
	_check("And shows it", menu.asks == &"end" and said.contains(KitText.STAYS), said.left(160))
	var dark: Array = menu.find_children("*", "Label", true, false).filter(func(one: Label) -> bool: return one.get_theme_color(&"font_color").get_luminance() < 0.15)
	_check("And all of it can be read", dark.is_empty(), str(dark.map(func(one: Label) -> String: return one.text)))
	menu._shut()
	menu.ask_map()
	await process_frame
	var here: int = menu.maps().find(run.layout.id)
	var texts := func() -> String: return " ".join(menu.find_children("*", "Label", true, false).map(func(one: Label) -> String: return one.text))
	menu._rows[(here + 1) % menu.maps().size()].grab_focus()
	await process_frame
	var elsewhere: String = texts.call()
	menu._rows[here].grab_focus()
	await process_frame
	var there_too: String = texts.call()
	_check("Where he picks a map he sees what of his is there", there_too.contains(KitText.YOURS) and there_too.contains(KitText.STAYS_SHORT[&"cairn"][0]) and not elsewhere.contains(KitText.YOURS), there_too.right(160))
	menu._shut()


func _check_words() -> void:
	await _with(_all_of_it())
	meta.kit_hints.clear()
	var told: Array[String] = []
	run.said.connect(func(text: String) -> void: told.append(text))
	await _again(Vector3(-15.2, 0.0, -36.0))
	await _seconds(0.5)
	_check("The first time he comes near one he is told what it is for", told.has(KitText.REMAINS_USE[&"wall"]), str(told))
	told.clear()
	remains.lay_out()
	await _seconds(0.5)
	_check("Once", not told.has(KitText.REMAINS_USE[&"wall"]), str(told))
	var ok: bool = KitRemains.KINDS.all(func(what: StringName) -> bool: return KitText.REMAINS_USE.has(what) and KitText.STAYS_WHAT.has(what) and KitText.STAYS_SHORT.has(what))
	_check("Each kind has its words", ok, "")
	_check_pools()
	await _check_talk()


## What they say about each, near and once he doesn't know it any more.
func _check_pools() -> void:
	var missing: Array[String] = []
	var asked: Array[String] = []
	for what: StringName in KitRemains.KINDS:
		asked.append_array(["left.%s" % what, "left.%s_far" % what])
	asked.append_array(["left.heaps", "left.heap_hand"])
	for pool in asked:
		if KitTalkText.pieces(StringName(pool)).is_empty():
			missing.append(pool)
	for pool: String in KitTalkText.book():
		if pool.begins_with("left.") and not pool in asked:
			missing.append("nobody says " + pool)
	_check("There is something to say about each, also once he doesn't know it", missing.is_empty(), str(missing))
	var one := KitRemains.Thing.new()
	one.what = &"wall"
	meta.memories_given.clear()
	var near: StringName = remains.pool_of(one)
	meta.memories_given.assign([&"horse", &"roof", &"sword"])
	var far: StringName = remains.pool_of(one)
	meta.memories_given.clear()
	_check("With three memories given up he asks whose it is", near == &"left.wall" and far == &"left.wall_far", "%s, %s" % [near, far])
	var hand := KitRemains.Thing.new()
	hand.what = &"heap"
	hand.sort = &"hand"
	_check("The one out of the ground has no head to talk about", remains.pool_of(hand) == &"left.heap_hand", remains.pool_of(hand))


## At a station, with nobody near, they say something about what he comes to: about
## so many of it in a run and no more.
func _check_talk() -> void:
	await _with(_all_of_it())
	run.story.station = run.story.tuning.station(&"parting")
	var talks: Array[String] = []
	run.story.talk.began.connect(func(what: StringName, _index: int) -> void: talks.append(what))
	var places: Array[Vector3] = [Vector3(-15.2, 0.0, -34.0), Vector3(-2.0, 0.0, -46.0), Vector3(-15.0, 0.0, -53.5)]
	for what: StringName in KitRemains.KINDS:
		meta.know_kit_hint(StringName("left_%s" % what))
	_quiet(places[0])
	await _ticks(2)
	remains.lay_out()
	remains._said = 0
	for place in places:
		for i in 20:
			_quiet_but_what_he_left(place)
			# The gap between two of them is left out, but not the time one takes to say.
			run.story.talk._since_remark = 0.0 if run.story.talk.is_talking() else 1.0e6
			run.story.talk._since_call = 1.0e6
			# No story in between: a remark doesn't break into one.
			run.story.talk._gap = 1.0e6
			await _seconds(0.5)
	var about: Array = talks.filter(func(what: String) -> bool: return what.begins_with("left."))
	_check("They say something about what he comes to, about two of it at most", about.size() == tuning.talks_most, str(talks))
	run.story.station = null


func _quiet_but_what_he_left(at: Vector3) -> void:
	swarm.clear_all()
	taln.reset_body(at)
	taln.since_hurt = 1.0e6
