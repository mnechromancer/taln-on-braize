extends "res://tools/checks/p2_41_base.gd"
## P2-79: what they have said, to go over again (spec v1.93): the page from the
## pause and from the stations screen, this run's talk, every talk as far as
## they have told it, and what is missing once he has given a memory up.
## MANUAL: the wheel and the right stick over a long talk.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_79_checks.gd

var page: SaidMenu
var pause: PauseMenu


func _run() -> void:
	_check_words()
	await _check_quiet()
	await _check_run()
	await _check_talks()
	await _check_given()
	await _check_between()


func _at(id: StringName) -> void:
	paused = false
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	var station: KitStation = (load("res://data/tuning/kits/kit_story_tuning.tres") as KitStoryTuning).station(id)
	run = (load(KitMapLayout.scene_of(station.map)) as PackedScene).instantiate()
	root.add_child(run)
	run.hands.by_player = false
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(station)
	await _ticks(6)
	pause = run.pause_menu
	page = pause.said


func _tap_key(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		await process_frame
		await process_frame


func _check_words() -> void:
	var names: Dictionary = {}
	var bad: Array = []
	for id: StringName in KitTalkText.TOPICS:
		names[KitText.talk_name(id)] = true
		if not KitIcons.has(KitText.talk_icon(id)):
			bad.append(id)
	_check("Words: every talk has a name of its own and a picture", names.size() == KitTalkText.TOPICS.size() and bad.is_empty(), str(bad))


func _check_quiet() -> void:
	await _fresh(&"meteor", true)
	run.pause_menu.open()
	_check("Free play: nobody talks, so there is no row for it", not run.pause_menu.row_texts().has(KitText.SAID_TITLE), "")
	_check("Free play: and nothing is different here", not run.pause_menu._here.visible, "")
	run.pause_menu.close()
	meta.wipe()
	await _at(&"shelf")
	pause.open()
	_check("Station: no row before anybody has said anything", not pause.row_texts().has(KitText.SAID_TITLE), "")
	_check("Station: beside the rows, where he is and what is different here", _here_says([KitText.STATIONS[&"shelf"].name, KitText.TAKES[&"shelf"], KitText.STATIONS[&"shelf"].rule]), "")
	pause.close()
	var way: KitMarch.State = KitMarch.fresh(run.story.tuning, 8)
	run.story.begin(run.story.tuning.stations[8], false, null, way)
	pause.open()
	await process_frame
	await process_frame
	var all: Array = way.without.map(func(id: StringName) -> String: return KitText.TAKES[id])
	var high: float = (pause._cover.get_child(0).get_child(0) as Control).size.y
	_check("Whole way: everything he goes without, once, and it fits", _here_says(all) and _here_says([KitText.HERE_WAY % 9]) and all.size() >= 7 and high <= 720.0
			and _labels(pause._here).filter(func(l: Label) -> bool: return l.text == KitText.TAKES[&"count"]).size() == 1, "%d of them, %.0f high" % [all.size(), high])
	pause.close()


func _labels(under: Node) -> Array[Label]:
	var out: Array[Label] = []
	out.assign(under.find_children("*", "Label", true, false))
	return out


func _here_says(words: Array) -> bool:
	var there: Array = _labels(pause._here).map(func(l: Label) -> String: return l.text)
	return pause._here.visible and words.all(func(one: String) -> bool: return there.has(one))


func _check_run() -> void:
	var talk: KitTalk = run.story.talk
	var spoken: Array = []
	run.story.spoke.connect(func(who: StringName, text: String) -> void: spoken.append([who, text]))
	talk._say(&"shelf.begin", 0, 0)
	while talk.is_talking():
		talk._next_line()
	meta.talk_topic = &"horse"
	talk._say(&"horse", 0, 0)
	talk._next_line()
	pause.open()
	var has_row: bool = pause.row_texts().has(KitText.SAID_TITLE)
	pause.press(&"said")
	for i in 4:
		await process_frame
	var said: Array = spoken.map(func(line: Array) -> String: return line[1])
	_check("Run: the pause has it, and it opens at what was said in this run, all of it", has_row and page.is_open and page.shown == SaidMenu.RUN and page.texts() == said and said.size() > 3,
			"row %s, shows %s, %d of %d lines" % [has_row, page.shown, page.texts().size(), said.size()])
	_check("Run: it fits on 1280x720", page._cover.get_child(0).get_child(0).size.y <= 720.0 and page._cover.get_child(0).get_child(0).size.x <= 1280.0, "%s" % page._cover.get_child(0).get_child(0).size)
	await _tap_key(KEY_3)
	var still: bool = page.is_open and pause.is_open
	await _tap_key(KEY_ESCAPE)
	_check("Run: Escape goes back to the pause, and not on with the game", still and not page.is_open and pause.is_open and paused and pause._rows[&"said"].has_focus(), "")
	pause.close()


func _check_talks() -> void:
	var talk: KitTalk = run.story.talk
	talk.stop()
	var first: Array = KitTalkText.pieces(&"horse")[0]
	_check("Talks: cut short, it is there as far as they got", KitTalk.told_of(&"horse") == [first.slice(0, meta.talk_line)] and meta.talk_line > 0, "%d lines" % meta.talk_line)
	meta.tell(&"horse", 3)
	meta.talk_topic = &"horse"
	pause.open()
	page.open()
	page.show_one(&"horse")
	var want: Array = []
	for piece: Array in KitTalkText.pieces(&"horse").slice(0, 3):
		for line: Array in piece:
			want.append(line[1])
	_check("Talks: one shows every piece they have told, and says there is more", page.texts() == want and page._title_of.text == "The gray horse" and page._under.text == KitText.SAID_MORE, "%d of %d" % [page.texts().size(), want.size()])
	page.show_one(&"oath")
	_check("Talks: one they haven't begun gives nothing away", page.texts().is_empty() and page._title_of.text == KitText.SAID_NOT_YET, page._title_of.text)
	meta.tell(&"horse", KitTalkText.pieces(&"horse").size())
	page.show_one(&"horse")
	for i in 3:
		await process_frame
	var top: int = page._scroll.scroll_vertical
	page.change(&"horse", 1)
	var down: int = page._scroll.scroll_vertical
	var presses: int = 1
	while page._scroll.scroll_vertical > 0 and presses < 30:
		page.change(&"horse", 1)
		presses += 1
	_check("Talks: a press goes further down a long one, and from its end to the top", page._under.text == KitText.SAID_ALL and top == 0 and down > 100 and page._scroll.scroll_vertical == 0 and presses > 1, "%d then %d, %d presses" % [top, down, presses])
	page.close()
	pause.close()


func _check_given() -> void:
	meta.memories_due = 1
	meta.give_memory(&"horse")
	page.open()
	page.show_one(&"horse")
	var his: int = 0
	var others: Array = []
	for piece: Array in KitTalkText.pieces(&"horse"):
		for line: Array in piece:
			if line[0] == KitTalkText.TALN:
				his += 1
			else:
				others.append(line[1])
	var texts: Array[String] = page.texts()
	_check("Given up: his own lines are gone and Toa'uma's are still there", texts.count(SaidMenu.GONE_LINE) == his and his > 5
			and texts.filter(func(t: String) -> bool: return t != SaidMenu.GONE_LINE) == others and page._under.text == KitText.SAID_GONE, "%d gone, %d his" % [texts.count(SaidMenu.GONE_LINE), his])
	meta.memories_back_due = 1
	meta.take_memory_back(&"horse")
	page.show_one(&"horse")
	_check("Given up: back once the memory is", not page.texts().has(SaidMenu.GONE_LINE) and page._under.text == KitText.SAID_ALL, "")
	page.close()


func _check_between() -> void:
	run.queue_free()
	await process_frame
	paused = false
	for id: StringName in [&"shelf", &"watch", &"gates"]:
		meta.mark_station(id, true)
	run = (load(KitMapLayout.scene_of(&"two")) as PackedScene).instantiate()
	root.add_child(run)
	run.hands.by_player = false
	for i in 14:
		await process_frame
	var menu: KitMenu = run.get_node(^"KitMenu")
	menu.ask_story()
	var at: int = menu.option_texts().find_custom(func(t: String) -> bool: return t.ends_with(KitText.SAID_TITLE))
	menu._held = 0.0
	menu.press(at)
	page = run.pause_menu.said
	await process_frame
	_check("Between runs: the stations screen has it, with no run to show", at > 0 and page.is_open and not page._rows[SaidMenu.RUN].visible and page.shown == meta.talk_topic and not page.texts().is_empty(), "row %d, shows %s" % [at, page.shown])
	await _tap_key(KEY_ESCAPE)
	_check("Between runs: Escape goes back to the stations", not page.is_open and menu.asks == &"story", "asks %s" % menu.asks)
	run.story.tuning = run.story.tuning.duplicate()
	run.story.tuning.past_on = false
	page.open()
	_check("Between runs: nothing of Roshar where those runs are off", not page._rows[&"eleven"].visible and not page._heading.visible and page._rows[&"horse"].visible, "")
	page.close()
