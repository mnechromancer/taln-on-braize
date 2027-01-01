extends "res://tools/checks/p2_41_base.gd"
## P2-176 checks: the campaign (spec v2.87). What a kit's tree costs and when a row opens,
## points from the chapters, what he bought as it is in a run and bought in the middle of
## one, the four big ones, the map of it, the three modes on the start screen, what is kept,
## and that none of it is in free play.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_176_checks.gd

const HIGHEST := 720.0

var menu: KitMenu
var tall: Dictionary[StringName, float] = {}


func _run() -> void:
	KitTree.tuning.on = true
	root.size = Vector2i(1280, 720)
	_check_words()
	_check_rules()
	_check_points()
	_check_found()
	_check_kept()
	await _check_chapter()
	await _check_twice()
	await _check_buying()
	await _check_small_ones()
	await _check_star()
	await _check_outbreak()
	await _check_keep()
	await _check_muster()
	await _check_roshar()
	await _check_screens()
	await _check_elsewhere()
	print("\nMANUAL  How the start screen, the map and the trees look; each of the four big ones as it happens.")


func _stations() -> Array[KitStation]:
	return KitTree.stations().stations


func _all_nodes(kit: StringName) -> Array:
	return (KitTree.ROWS[kit] as Array).reduce(func(sum: Array, row: Array) -> Array: return sum + row, [])


## So many points, from stations he has Held.
func _points(held: int) -> void:
	meta.wipe()
	for i in held:
		meta.stations_held.append(_stations()[i].id)


# --- the rules -----------------------------------------------------------------------

func _check_words() -> void:
	var bad: Array[String] = []
	var dice: int = 0
	for kit in KitTree.KITS:
		for node: StringName in _all_nodes(kit):
			var words: Array = KitTree.words(kit, node)
			if words.size() < 2 or words[0] == "" or words[1].length() > 130 or not KitIcons.has(KitTree.icon(kit, node)):
				bad.append("%s.%s" % [kit, node])
			dice += 1
	_check("Every square of the four trees has a name, a line and a picture", bad.is_empty() and dice >= 30, "%d, without: %s" % [dice, bad])
	var lacks: Array[String] = []
	for ids: Array in [_all_nodes(&"meteor"), _all_nodes(&"plague"), _all_nodes(&"earth"), _all_nodes(&"summon")]:
		for node: StringName in ids:
			if ids.count(node) > 1:
				lacks.append(node)
	_check("None of them is in a tree twice", lacks.is_empty(), "%s" % [lacks])


func _check_rules() -> void:
	meta.wipe()
	_check("Without a point he can buy nothing", not KitTree.can_buy_any(KitTree.KITS) and KitTree.points_left() == 0, "")
	var everything: int = 0
	for kit in KitTree.KITS:
		for node: StringName in _all_nodes(kit):
			for which in KitTree.most(node):
				everything += KitTree.cost(kit, node, which)
	var most: int = KitTree.chapters().reduce(func(sum: int, id: StringName) -> int: return sum + KitTree.points_in(id), 0)
	_check("All the points there are buy about two thirds of it: he has to pick", most < everything * 0.8 and most > everything * 0.4, "%d of %d" % [most, everything])
	_points(1)
	_check("Three points for a station he has Held, also from before there was a tree", KitTree.points_all() == 3, "%d" % KitTree.points_all())
	_check("The second row is shut until he has two points in the first", not KitTree.is_open(&"meteor", KitTree.HARDER), "")
	KitTree.buy(&"meteor", &"cairn")
	KitTree.buy(&"meteor", KitTree.WIDE)
	_check("Then it is open", KitTree.can_buy(&"meteor", KitTree.HARDER) and KitTree.points_left() == 1, "%d left" % KitTree.points_left())
	KitTree.buy(&"meteor", KitTree.HARDER)
	_check("The next step up costs more, and he can't have what he can't pay", KitTree.cost(&"meteor", KitTree.HARDER) == 2 and not KitTree.buy(&"meteor", KitTree.HARDER), "%d" % KitTree.cost(&"meteor", KitTree.HARDER))
	_check("He can't take back what a lower row stands on", not KitTree.can_take_back(&"meteor", &"cairn") and KitTree.can_take_back(&"meteor", KitTree.HARDER), "")
	KitTree.take_back(&"meteor", KitTree.HARDER)
	_check("And gets the point back for what he can", KitTree.points_left() == 1 and KitTree.take_back(&"meteor", &"cairn") and KitTree.points_left() == 2, "%d" % KitTree.points_left())
	KitTree.take_all_back()
	_check("Or all of it", KitTree.points_left() == 3 and meta.tree.is_empty(), "")
	_points(9)
	var policy := ModePolicy.new(3, &"earth")
	policy.spend(KitTree.KITS)
	_check("With all nine behind him one kit can have everything down to the big one", KitTree.rank(&"earth", KitKnack.KEEP) == 1 and KitTree.points_left() >= 0, "%d in it, %d left" % [KitTree.spent(&"earth"), KitTree.points_left()])


## What a bug hunt found (2027-01-01).
func _check_found() -> void:
	_points(9)
	for node: StringName in [&"hound", &"sling", KitTree.ROOM, &"giant", &"bull", KitTree.HARDER, KitTree.HARDER]:
		KitTree.buy(&"summon", node)
	_check("Muster is shut without the call it is on", KitTree.spent(&"summon", 3) >= KitTree.tuning.rows[3] and not KitTree.is_open(&"summon", KitKnack.MUSTER), "%d" % KitTree.spent(&"summon", 3))
	KitTree.buy(&"summon", &"call")
	_check("With it he can have it", KitTree.buy(&"summon", KitKnack.MUSTER), "")
	_check("And doesn't give the call back under it", not KitTree.can_take_back(&"summon", &"call"), "")
	KitTree.take_all_back()


func _check_points() -> void:
	meta.wipe()
	meta.earn_point(&"shelf", KitTree.Point.QUIET)
	meta.earn_point(&"shelf", KitTree.Point.QUIET)
	_check("One point for one thing, however often", KitTree.points_of(&"shelf") == 1, "%d" % KitTree.points_of(&"shelf"))
	meta.earn_point(&"shelf", KitTree.Point.FORTRESS)
	meta.stations_held.append(&"shelf")
	meta.stations_again[&"shelf"] = [&"watch"]
	_check("Four at a station at most, the last for going back there with less", KitTree.points_of(&"shelf") == 4 and KitTree.points_in(&"shelf") == 5, "%d" % KitTree.points_of(&"shelf"))
	meta.earn_point(&"shelf", KitTree.Point.TWICE)
	_check("And a fifth with twice as many of them", KitTree.points_of(&"shelf") == 5, "%d" % KitTree.points_of(&"shelf"))
	_check("Four on Roshar", KitTree.points_in(&"lake") == 4, "%d" % KitTree.points_in(&"lake"))


func _check_kept() -> void:
	_points(2)
	KitTree.buy(&"meteor", &"cairn")
	meta.earn_point(&"gates", KitTree.Point.QUIET)
	meta.save()
	var other: MetaState = (load("res://scripts/meta/meta_state.gd") as GDScript).new()
	other.redirect("user://checks_meta.json")
	_check("What he bought and his points are in his file", other.tree.get(&"meteor.cairn", 0) == 1 and other.chapters.get(&"gates", 0) == KitTree.Point.QUIET, "%s %s" % [other.tree, other.chapters])
	other.free()


# --- a chapter ------------------------------------------------------------------------

## Past the start screen, at that station.
func _go(id: StringName) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	var station: KitStation = KitTree.stations().station(id)
	scene = KitMapLayout.scene_of(station.map)
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	menu = run.get_node(^"KitMenu")
	Cycle.director().next_seed = 41
	await process_frame
	menu._shut()
	menu._go_to_station(station)
	await _ticks(6)
	_quiet()


func _check_chapter() -> void:
	meta.wipe()
	await _go(&"shelf")
	_check("The first chapter is a run of his story with points to get", run.story.chapter != null and run.story.station.id == &"shelf", "")
	_check("He begins with Meteor, and nothing but its left and right button", run.hand == run.meteor() and not run.meteor().known.get(&"cairn", false) and run.owned_kits().size() == 1, "")
	_check("No new thing comes by itself there", run.progress._next().is_empty() and not run.progress.has_everything(), "")
	var told: Array[int] = []
	run.story.chapter.earned.connect(func(bit: int) -> void: told.append(bit))
	run.progress._in_spell = true
	await _ticks(3)
	_check("The first quiet spell is a point", told == [KitTree.Point.QUIET] and KitTree.points_left() == 1, "%s" % [told])
	run.progress._in_spell = false
	await _ticks(3)
	run.progress._in_spell = true
	await _ticks(3)
	_check("The second isn't", told.size() == 1, "%s" % [told])
	run.outpost_fell.emit(run.outposts[0])
	await _ticks(2)
	_check("The first Fortress is another", KitTree.points_left() == 2, "%d" % KitTree.points_left())
	_check("The bar says that he can spend them", run.progress.share_text().contains("2"), run.progress.share_text())
	menu._shut()
	run._end(Cycle.Outcome.HELD)
	await _until_ended()
	_check("And the Thunderclast the third", KitTree.points_all() == 3 and meta.stations_held.has(&"shelf"), "%d" % KitTree.points_all())
	_check("The end screen says how many he got", menu.end_gains().any(func(one: Array) -> bool: return one[0] == &"points"), "%s" % [menu.end_gains()])
	# One whose Well closes keeps what he had got till then.
	meta.wipe()
	await _go(&"shelf")
	run.outpost_fell.emit(run.outposts[0])
	await _ticks(2)
	run._end(Cycle.Outcome.CLOSED)
	await _until_ended()
	_check("A Well that closed takes none of them back", KitTree.points_all() == 1 and not meta.stations_held.has(&"shelf"), "%d" % KitTree.points_all())


## Twice as many of them, where he has set it so (P2-184).
func _check_twice() -> void:
	meta.wipe()
	await _go(&"shelf")
	menu.ask_start()
	menu.campaign.ask()
	await process_frame
	_check("Nobody asks him before his first station", menu._rows.size() == KitTree.chapters().size() + 3, "%d" % menu._rows.size())
	_points(1)
	await _go(&"shelf")
	var usual: float = run.story.crowd()
	var stones: float = run.story.stones()
	_check("As many as usual, if he says nothing", not run.story.chapter.twice and not meta.twice, "")
	menu.ask_start()
	menu.campaign.ask(&"shelf")
	await process_frame
	var row: int = menu.campaign._twice_row
	_check("The map asks him, and says no", (menu._rows[row] as Button).text.contains(KitText.TWICE_ROW[0]), (menu._rows[row] as Button).text)
	menu._held = 0.0
	menu.press(row)
	await process_frame
	_check("A press turns it on, and he stays on that row and that chapter", meta.twice and menu._rows[row].has_focus() and menu._rows[row].text.contains(KitText.TWICE_ROW[1]) and menu.campaign._told == &"shelf", menu._rows[row].text)
	meta.save()
	var other: MetaState = (load("res://scripts/meta/meta_state.gd") as GDScript).new()
	other.redirect("user://checks_meta.json")
	_check("His file keeps that", other.twice, "")
	other.free()
	menu.ask_start()
	menu.ask_also(KitTree.stations().station(&"gates"))
	await process_frame
	_check("Back at a place he can have it as it was, for that point", menu._rows[0].text.contains(KitText.ALSO_NOTHING) and menu._rows[0].has_focus(), menu._rows[0].text)
	await _go(&"shelf")
	_check("Then twice as many come", is_equal_approx(run.story.crowd(), usual * 2.0), "%.2f and %.2f" % [usual, run.story.crowd()])
	_check("And their stones have more Health", is_equal_approx(run.story.stones(), stones * KitTree.tuning.twice_stones) and KitTree.tuning.twice_stones > 1.0, "%.2f and %.2f" % [stones, run.story.stones()])
	run._end(Cycle.Outcome.CLOSED)
	await _until_ended()
	_check("A Well that closed doesn't give that point", KitTree.bits_of(&"shelf") & KitTree.Point.TWICE == 0, "%d" % KitTree.bits_of(&"shelf"))
	_check("He can go again with as many as usual", menu._rows.any(func(one: Button) -> bool: return one.text.contains(KitText.AGAIN_USUAL)), "")
	await _go(&"shelf")
	run._end(Cycle.Outcome.HELD)
	await _until_ended()
	_check("A run he Held like that gives one point more", KitTree.points_all() == 4 and run.story.chapter.many() == 1, "%d, %d" % [KitTree.points_all(), run.story.chapter.many()])
	_check("And the end screen says what for", menu.end_gains().any(func(one: Array) -> bool: return one[1] == KitText.TWICE_HELD), "%s" % [menu.end_gains()])
	# One number takes it all away.
	KitTree.tuning.twice = 1.0
	_check("Without it there is no such point", KitTree.points_in(&"shelf") == 4, "%d" % KitTree.points_in(&"shelf"))
	await _go(&"shelf")
	_check("And as many as usual come", not run.story.chapter.twice and run.story.chapter.crowd() < 1.1, "%.2f" % run.story.chapter.crowd())
	KitTree.tuning.twice = 2.0


func _check_buying() -> void:
	_points(4)
	KitTree.buy(&"meteor", &"cairn")
	KitTree.buy(&"plague", &"spores")
	KitTree.buy(&"plague", &"burst")
	KitTree.buy(&"plague", KitTree.HARDER)
	KitTree.buy(&"plague", KitKnack.DECOY)
	await _go(&"parting")
	_check("All the kits he has come to are his from the first minute", run.owned_kits().size() == run.story.kits_held().size() and run.owned_kits().size() >= 3, "%s" % [run.owned_kits().map(func(kit: Kit) -> StringName: return kit.id)])
	_check("With what he bought for each and nothing else", run.meteor().known.get(&"cairn", false) and run.plague().known.get(&"burst", false) and not run.earth().known.get(&"push", false), "")
	_check("The ways and steps up as well", run.plague().has_way(KitKnack.DECOY) and run.plague().step == run.meteor().step + 1, "%s, step %d" % [run.plague().ways, run.plague().step])
	_check("Where he comes to a new kit he begins with that one", run.hand == run.summon(), run.hand.id)
	await _go(&"eleven")
	_check("Elsewhere with the one he has put most into", run.hand == run.plague(), run.hand.id)
	# In the middle of it.
	var left: int = KitTree.points_left()
	run.progress.ask()
	await process_frame
	_check("F opens the trees", menu.asks == &"tree" and paused, menu.asks)
	var learned: Array[StringName] = []
	run.progress.learned.connect(func(_kit: Kit, ability: StringName) -> void: learned.append(ability))
	var at: int = -1
	for i in menu._rows.size():
		var square := menu._rows[i] as KitTreeScreen.Square
		if square and square.kit == &"earth" and square.node == &"push":
			at = i
	menu._held = 0.0
	menu.press(at)
	_check("A square he can pay for is his at once", run.earth().known.get(&"push", false) and learned == [&"push"] and KitTree.points_left() == left - 1, "%s, %d left" % [learned, KitTree.points_left()])
	menu._held = 0.0
	menu.press(at)
	_check("Pressed again in a run it stays", KitTree.rank(&"earth", &"push") == 1 and run.earth().known.get(&"push", false), "")
	menu._held = 0.0
	menu.press(menu._rows.size() - 1)
	_check("And on with it", menu.asks == &"" and not paused, "'%s'" % menu.asks)


func _check_small_ones() -> void:
	_points(6)
	await _go(&"descent")
	var plain: float = run.meteor().tuning.radius_base
	var thorn: float = run.plague().tuning.thorn_interval
	var stone: float = run.earth().tuning.stone_most
	var room: int = run.summon().tuning.room
	KitTree.buy(&"meteor", KitTree.WIDE)
	KitTree.buy(&"plague", KitTree.THORNS)
	KitTree.buy(&"earth", KitTree.DEEP)
	for node: StringName in [&"hound", &"call"]:
		KitTree.buy(&"summon", node)
	KitTree.buy(&"summon", KitTree.ROOM)
	run.story.chapter.give_more()
	_check("Wider, faster, deeper, more room: each changes its kit's own number", run.meteor().tuning.radius_base > plain and run.plague().tuning.thorn_interval < thorn
			and run.earth().tuning.stone_most > stone and run.summon().tuning.room == room + KitTree.tuning.room, "%.2f %.2f %.0f %d" % [run.meteor().tuning.radius_base, run.plague().tuning.thorn_interval, run.earth().tuning.stone_most, run.summon().tuning.room])
	run.story.chapter.give_more()
	_check("Once, however often it is given", is_equal_approx(run.meteor().tuning.radius_base, plain * KitTree.tuning.wide), "%.2f" % run.meteor().tuning.radius_base)
	KitTree.take_all_back()
	await _go(&"descent")
	_check("And the next run has the plain one again", is_equal_approx(run.meteor().tuning.radius_base, plain) and run.summon().tuning.room == room, "%.2f" % run.meteor().tuning.radius_base)


# --- the big ones ----------------------------------------------------------------------

## Free play with all four, and this one.
func _with(kit: StringName, way: StringName) -> void:
	KitTree.tuning.on = false
	scene = RUN
	await _fresh(kit, true)
	KitTree.tuning.on = true
	for one in run.kits:
		one.knack = &""
		one.ways.clear()
	run.kit(kit).ways.append(way)


## He comes down here this fast.
func _lands(speed: float) -> void:
	taln.global_position = OPEN + Vector3.UP * 4.0
	taln.launch(Vector3.DOWN * speed)
	run.meteor().thrown = true
	for i in 60:
		await physics_frame
		if taln.state == KitTaln.State.GROUND:
			return


func _check_star() -> void:
	await _with(&"meteor", KitKnack.STAR)
	var how: KitKnackTuning = KitKnack.tuning
	var did: Array[StringName] = []
	run.meteor().did.connect(func(way: StringName) -> void: did.append(way))
	await _lands(how.star_from - 10.0)
	_check("Star: too slow a landing brings none", did.is_empty(), "")
	for i in 24:
		swarm.spawn(run.walker, OPEN + Vector3.BACK.rotated(Vector3.UP, i * TAU / 24.0) * 7.0, 1.0, 1.0)
	await _ticks(3)
	var before: int = swarm.get_alive_count()
	await _lands(how.star_from + 6.0)
	await _seconds(2.5)
	_check("A fast one brings stones down round him, on whoever is there", did.has(KitKnack.STAR) and swarm.get_alive_count() < before - 4, "%d of %d" % [before - swarm.get_alive_count(), before])
	did.clear()
	await _lands(how.star_from + 6.0)
	_check("Not again right after it", did.is_empty(), "")


func _check_outbreak() -> void:
	await _with(&"plague", KitKnack.OUTBREAK)
	_check("Outbreak: what bursts reaches farther", KitKnack.tuning.outbreak_far > 1.0 and run.plague().has_way(KitKnack.OUTBREAK), "")


func _check_keep() -> void:
	await _with(&"earth", KitKnack.KEEP)
	var earth: EarthKit = run.earth()
	var kind: StringName = EarthKit.TOWERS.keys()[0]
	var with: KitTowerTuning = earth.tower_of(kind)
	earth.ways.clear()
	var plain: KitTowerTuning = earth.tower_of(kind)
	_check("Keep: a tower that is bigger and takes more", with.hp > plain.hp * 2.0 and with.reach > plain.reach, "%.0f against %.0f" % [with.hp, plain.hp])


func _check_muster() -> void:
	await _with(&"summon", KitKnack.MUSTER)
	var summon: SummonKit = run.summon()
	run.take_kit(summon)
	summon.cooldowns.clear()
	var before: int = run.units().size()
	summon.muster()
	await _ticks(10)
	_check("Muster: a dozen of them at once", run.units().size() - before >= KitKnack.tuning.muster - 2, "%d" % (run.units().size() - before))
	await _seconds(KitKnack.tuning.muster_seconds + 2.0)
	_check("For a while, then they are gone again", run.units().size() <= before + 1, "%d left" % run.units().size())


# --- Roshar, screens, elsewhere --------------------------------------------------------

func _check_roshar() -> void:
	_points(1)
	var story := KitStory.new()
	_check("After The Shelf the first of the five on Roshar is open, the others not", CampaignMap.is_open(story, KitTree.tuning.roshar[0]) and not CampaignMap.is_open(story, KitTree.tuning.roshar[1]), "")
	story.free()
	await _go(KitTree.tuning.roshar[0])
	_check("It is a chapter like the others, with the kits he has", run.story.chapter != null and run.story.is_past() and run.owned_kits().size() == run.story.kits_held().size(), "%d" % run.owned_kits().size())
	run.story.chapter.earn(KitTree.Point.QUIET)
	_check("And gives points", KitTree.points_of(KitTree.tuning.roshar[0]) == 1, "")


func _see() -> void:
	await process_frame
	await process_frame
	tall[menu.asks] = maxf(tall.get(menu.asks, 0.0), (menu._column.get_parent() as Control).size.y)


func _check_screens() -> void:
	meta.wipe()
	await _go(&"shelf")
	run.queue_free()
	await process_frame
	scene = RUN
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	menu = run.get_node(^"KitMenu")
	await _ticks(30)
	_check("The start screen: three modes, free play, practice, settings, quit", menu.asks == &"start" and menu._rows.size() == 7, "%s %d" % [menu.asks, menu._rows.size()])
	await _see()
	menu._held = 0.0
	menu.press(0)
	await _see()
	_check("The campaign's map has all fourteen places", menu.asks == &"story" and menu._rows.size() == KitTree.chapters().size() + 3, "%s %d" % [menu.asks, menu._rows.size()])
	_points(6)
	for policy_for: StringName in KitTree.KITS:
		ModePolicy.new(1, policy_for).spend([policy_for] as Array[StringName])
	menu.ask_start()
	await _see()
	menu.campaign.ask()
	var wide: Array[float] = []
	for id in KitTree.chapters():
		menu.campaign._tell(id)
		await _see()
		wide.append((menu._column.get_parent() as Control).size.x)
	meta.chapters.clear()
	meta.stations_held.clear()
	menu.campaign.ask()
	await _see()
	wide.append((menu._column.get_parent() as Control).size.x)
	_check("The campaign's screen is as wide at every place", wide.max() - wide.min() <= 2.0, "%.0f to %.0f" % [wide.min(), wide.max()])
	_points(6)
	menu.campaign.ask_more()
	await _see()
	menu.ask_tree()
	for kit in KitTree.KITS:
		for node: StringName in _all_nodes(kit):
			menu.campaign.tree._tell(kit, node, true)
	await _see()
	menu.ask_free()
	await _see()
	_check("Every screen of it fits", tall.values().max() <= HIGHEST, "%s" % [tall])


func _check_elsewhere() -> void:
	_points(5)
	KitTree.buy(&"meteor", KitTree.WIDE)
	scene = RUN
	await _fresh(&"meteor", false)
	_check("In free play nothing of it: new things come by themselves", run.story.chapter == null and not run.progress.is_settled() and run.meteor().ways.is_empty(), "")
	_check("And what he bought isn't there", is_equal_approx(run.meteor().tuning.radius_base, (load("res://data/tuning/kits/kit_meteor_tuning.tres") as KitMeteorTuning).radius_base), "")
