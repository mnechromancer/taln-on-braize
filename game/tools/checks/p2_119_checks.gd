extends "res://tools/checks/p2_41_base.gd"
## P2-119 (spec v2.33): what a run at his stations gave him stands first on the end
## screen: a station that is open now, the whole way, a memory that comes back or can
## be given up, one of a kit's two ways. Nothing of it where there is nothing. And
## what going back and the whole way say about themselves before he picks.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_119_checks.gd

const STATIONS := "res://data/map/kits/stations/%s.tres"

var tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
var menu: KitMenu


func _run() -> void:
	meta = Meta.state()
	root.size = Vector2i(1280, 720)
	await _check_first()
	await _check_back()
	await _check_way()
	await _check_nowhere()
	await _check_most()
	await _check_menus()
	print("\nMANUAL  Whether he goes on because of what stands there.")


func _at(id: StringName, held: Array[StringName], also: StringName = &"", only_try: bool = false) -> void:
	meta.stations_held.assign(held)
	var station: KitStation = load(STATIONS % id)
	paused = false
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	menu = run.get_node(^"KitMenu")
	Cycle.director().next_seed = 119
	await process_frame
	menu._shut()
	run.story.begin(station, only_try, tuning.station(also) if also else null)
	await _ticks(4)
	_quiet(taln.home)


func _ends(held: bool = true) -> Array[String]:
	if not held:
		run.well_health = 0.0
	run._end(Cycle.Outcome.HELD if held else Cycle.Outcome.CLOSED)
	for i in 720:
		await physics_frame
		if menu.asks == &"end":
			break
	var out: Array[String] = []
	for one in menu.end_gains():
		out.append(one[1])
	return out


func _all() -> Array[StringName]:
	var out: Array[StringName] = []
	for one in tuning.stations:
		out.append(one.id)
	return out


func _texts() -> String:
	var out: Array[String] = []
	for label: Label in menu.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			out.append(label.text)
	return " | ".join(out)


func _check_first() -> void:
	meta.wipe()
	await _at(&"shelf", [])
	var gains: Array[String] = await _ends()
	var both: Array[String] = [KitText.GAIN_OPEN_KIT % ["The Long Watch", KitText.NAMES[&"plague"]], KitText.GAIN_OPEN_KIT % ["The Gates", KitText.NAMES[&"earth"]]]
	_check("Held for the first time, both ways of the fork are open now, with the kit each has", gains == both and not run.story.opened_way, str(gains))
	_check("And it stands on the end screen, under a line of its own", _texts().contains(KitText.GAIN_TITLE) and _texts().contains(gains[0]), _texts())
	await _at(&"shelf", [&"shelf"])
	_check("Held again, nothing is new", (await _ends()).is_empty(), str(menu.end_gains()))
	meta.wipe()
	await _at(&"shelf", [])
	_check("The Well dark: nothing opens", (await _ends(false)).is_empty() and run.story.opened.is_empty(), "")
	meta.wipe()
	# As far as it takes.
	meta.talk_told[&"horse"] = 99
	await _at(&"watch", [&"shelf"])
	gains = await _ends()
	_check("A memory they have told can be given up, and it says so", gains.has(KitText.GAIN_GIVE) and not gains.has(KitText.GAIN_BACK), str(gains))


func _check_back() -> void:
	meta.wipe()
	meta.memories_given.assign([&"horse"])
	await _at(&"shelf", [&"shelf", &"watch"], &"watch")
	var gains: Array[String] = await _ends()
	_check("Back at a station: a memory comes back, and he picks one of two ways", gains.has(KitText.GAIN_BACK) and gains.has(KitText.GAIN_KNACK), str(gains))
	_check("And what he did it without", menu.end_facts().any(func(one: Array) -> bool: return one[1] == KitText.END_WITHOUT % KitText.ALSO[&"watch"][0]), str(menu.end_facts()))
	KitKnack.tuning.on = false
	_check("No ways to pick where there are none", not menu.end_gains().any(func(one: Array) -> bool: return one[1] == KitText.GAIN_KNACK), "")
	KitKnack.tuning.on = true
	await _at(&"shelf", [&"shelf", &"watch"], &"watch")
	_check("The Well dark: neither, nor what he did it without", (await _ends(false)).is_empty()
			and not menu.end_facts().any(func(one: Array) -> bool: return one[1] == KitText.END_WITHOUT % KitText.ALSO[&"watch"][0]), "")


func _check_way() -> void:
	meta.wipe()
	var all: Array[StringName] = _all()
	await _at(&"count", all.slice(0, 8))
	_check("The last of the nine opens the whole way", (await _ends()).has(KitText.GAIN_WAY) and run.story.opened_way, str(menu.end_gains()))
	await _at(&"shelf", all)
	_check("Only the first time", not (await _ends()).has(KitText.GAIN_WAY), "")


func _check_nowhere() -> void:
	meta.wipe()
	await _at(&"shelf", [], &"", true)
	_check("Whoever only tries a station gets nothing", (await _ends()).is_empty(), "")
	await _fresh(&"meteor", false)
	menu = run.get_node(^"KitMenu")
	# He stands on the ground from the start, so he hasn't landed yet.
	run.meteor().fastest = 12.0
	run._end(Cycle.Outcome.HELD)
	_check("Free play has its own line about the next run", menu.end_gains().is_empty(), "")
	_check("And how fast his landing was, best or not", menu.end_facts().any(func(one: Array) -> bool: return one[0] == &"fast"), "")
	meta.fastest_landing = 500.0
	await _at(&"shelf", [])
	run.meteor().fastest = 20.0
	await _ends()
	_check("At his stations that only stands there if it is his best", not menu.end_facts().any(func(one: Array) -> bool: return one[0] == &"fast"), "")
	meta.fastest_landing = 0.0
	await _at(&"shelf", [])
	run.meteor().fastest = 20.0
	await _ends()
	meta.fastest_landing = 10.0
	await _at(&"shelf", [])
	run.meteor().fastest = 25.0
	await _ends()
	_check("Then it does", menu.end_best().any(func(one: Array) -> bool: return one[1] == KitText.END_FASTEST_YET % 25), str(menu.end_best()))


## Everything there can be at once still fits.
func _check_most() -> void:
	meta.wipe()
	for one in KitTalkText.memories():
		meta.talk_told[one] = 99
	meta.memories_given.assign([&"horse", &"roof"])
	meta.memories_due = 1
	meta.station_marks = 30
	meta.fastest_landing = 10.0
	await _at(&"watch", [&"shelf", &"watch", &"gates", &"quiet_field"], &"shelf")
	run.meteor().fastest = 40.0
	run.kills = 1200
	run.bets.done = 1
	run.bets.stones = 1
	run.noticed.beaten[KitNoticed.CROWD] = 44
	run.noticed.beaten[KitNoticed.SICK] = 60
	await _ends()
	run.noticed.beaten[KitNoticed.CROWD] = 44
	run.noticed.beaten[KitNoticed.SICK] = 60
	menu._shut()
	menu._on_ended(Cycle.Outcome.HELD)
	for i in 40:
		await process_frame
	var panel: Control = menu.find_children("*", "PanelContainer", true, false)[0]
	var tall: float = panel.get_global_rect().size.y
	print(_texts())
	_check("Everything there can be at once fits 720 lines", tall <= 720.0 and menu.end_gains().size() == 3, "%.0f high, %d of them" % [tall, menu.end_gains().size()])


func _check_menus() -> void:
	meta.wipe()
	await _at(&"shelf", _all())
	menu.ask_also(tuning.station(&"watch"))
	_check("Before he goes back: with nothing given up it says what he picks", _texts().contains(KitText.ALSO_NOTE % KitText.station(&"watch").rule), _texts())
	meta.memories_given.assign([&"horse"])
	menu.ask_also(tuning.station(&"watch"))
	_check("With a memory given up, that it comes back", _texts().contains(KitText.ALSO_NOTE_BACK % KitText.station(&"watch").rule), _texts())
	var way: KitMarch.State = KitMarch.fresh(tuning, 2)
	KitMarch._offer(way, tuning)
	menu.ask_without(way, false)
	var asks: bool = way.offer.size() > 1 and _texts().contains(KitText.MARCH_ASK)
	way.offer.resize(1)
	menu.ask_without(way, false)
	_check("On the whole way: a choice is asked for, one thing alone is told", asks and _texts().contains(KitText.MARCH_ASK_ONE) and not _texts().contains(KitText.MARCH_ASK), _texts())
