extends SceneTree
## Automated checks for P2-40 (spec v1.52): the pause menu on every map, and
## the bug report it opens. The report is sent to a small server in here, on
## this machine, never to the real address.
## Run it alone:
##   Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_40_checks.gd
## Exit code is the number of failed checks.

const LANE := "res://scenes/lane_map.tscn"
const MAPS: Array[String] = ["res://scenes/graybox_station.tscn", "res://scenes/braize_slice.tscn", LANE]
const PORT := 47640

var failures: int = 0
var map: GrayboxStation
var taln: Taln
var menu: PauseMenu
var report: BugReport
var meta: MetaState
## The server: what it was sent, and what it answers with (0: hangs up).
var server := TCPServer.new()
var inbox: Array[Dictionary] = []
var answer: int = 200


func _initialize() -> void:
	meta = Meta.state()
	meta.redirect("user://checks_meta.json")
	meta.wipe()
	Telemetry.recorder().enabled = false
	server.listen(PORT, "127.0.0.1")
	_run.call_deferred()


func _run() -> void:
	print("")
	await _check_keys()
	await _check_pause()
	await _check_other_menus()
	await _check_waits()
	await _check_two_presses()
	await _check_facts()
	await _check_errors()
	await _check_sending()
	await _check_not_sent()
	await _check_typing()
	await _check_over_menus()
	await _check_start_over()
	print("")
	print("MANUAL  That the form is quick to write in, and that the real address takes a report.")
	print("")
	server.stop()
	BugReport.draft = ""
	if is_instance_valid(map):
		map.queue_free()
	meta.wipe()
	paused = false
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


# --- helpers ---------------------------------------------------------------

func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _fresh(path: String = LANE) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(map):
		map.queue_free()
		await process_frame
	meta.set_aspect(&"meteor")
	map = (load(path) as PackedScene).instantiate()
	root.add_child(map)
	taln = map.get_node("Taln")
	menu = map.pause_menu
	report = menu.report
	report.tuning = report.tuning.duplicate()
	report.tuning.url = "http://127.0.0.1:%d/api/reports" % PORT
	BugReport.draft = ""
	await _frames(3)


func _key(code: Key, ctrl: bool = false, letter: String = "") -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.ctrl_pressed = ctrl
		event.unicode = letter.unicode_at(0) if down and not letter.is_empty() else 0
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(1)


func _pad(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(1)


## Answers the one request on its way, or gives up after some frames.
func _serve() -> void:
	var peer: StreamPeerTCP = null
	var got := ""
	for i in 3000:
		await process_frame
		if peer == null:
			if server.is_connection_available():
				peer = server.take_connection()
			continue
		peer.poll()
		var waiting: int = peer.get_available_bytes()
		if waiting > 0:
			got += peer.get_utf8_string(waiting)
		var head: int = got.find("\r\n\r\n")
		if head < 0:
			continue
		var length: int = 0
		for line in got.left(head).split("\r\n"):
			if line.to_lower().begins_with("content-length:"):
				length = line.get_slice(":", 1).to_int()
		if got.to_utf8_buffer().size() < head + 4 + length:
			continue
		inbox.append({"head": got.left(head), "body": JSON.parse_string(got.substr(head + 4))})
		if answer > 0:
			var said := '{"ok":%s}' % ("true" if answer == 200 else "false")
			peer.put_data(("HTTP/1.1 %d Said\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s"
					% [answer, said.length(), said]).to_utf8_buffer())
			await _frames(3)
		peer.disconnect_from_host()
		break
	for i in 600:
		if report.state != BugReport.State.SENDING:
			return
		await process_frame


# --- checks ----------------------------------------------------------------

func _check_keys() -> void:
	var clash: Array[String] = []
	for action: StringName in [&"pause", &"report_bug"]:
		for event in InputMap.action_get_events(action):
			for other in InputMap.get_actions():
				if not String(other).begins_with("ui_") and not other in [action, &"mouse_release"] \
						and InputMap.action_has_event(other, event):
					clash.append("%s and %s" % [action, other])
	_check("Esc, P and Start pause, F1 reports, and nothing else in play is on them",
			InputMap.action_get_events(&"pause").size() == 3 and InputMap.action_get_events(&"report_bug").size() == 1
			and clash.is_empty(), "clashes %s" % [clash])


func _check_pause() -> void:
	var stopped: Array[String] = []
	for path in MAPS:
		await _fresh(path)
		await _key(KEY_ESCAPE)
		var open: bool = menu.is_open and paused
		var before: float = Cycle.director().play_time
		await _frames(20)
		var still: bool = is_equal_approx(before, Cycle.director().play_time)
		await _key(KEY_ESCAPE)
		if open and still and not menu.is_open and not paused:
			stopped.append(path.get_file())
	_check("Esc stops the game on every map, and Esc again goes on", stopped.size() == MAPS.size(), "%s" % [stopped])
	var by: Array[String] = []
	await _key(KEY_P, false, "p")
	if menu.is_open:
		by.append("P")
	await _key(KEY_P, false, "p")
	await _pad(JOY_BUTTON_START)
	if menu.is_open:
		by.append("Start")
	await _pad(JOY_BUTTON_START)
	_check("So do P and the pad's Start", by.size() == 2 and not paused, "%s, paused after %s" % [by, paused])
	menu.open()
	_check("It shows Go on, Report a bug, Start over and Quit",
			menu.row_texts() == ["Go on", "Report a bug", "Start over", "Quit"], "%s" % [menu.row_texts()])
	await _key(KEY_ENTER)
	_check("Enter on the lit row goes on", not menu.is_open and not paused, "open %s" % menu.is_open)


func _check_other_menus() -> void:
	await _fresh()
	taln.investiture.add(10000.0, &"check")
	var levels: LevelUpMenu = map.get_node("LevelUpMenu")
	levels.try_open()
	await _frames(1)
	await _key(KEY_ESCAPE)
	_check("Over another paused menu Esc opens nothing and leaves that menu be",
			levels.is_open and not menu.is_open and paused, "levels %s, pause %s" % [levels.is_open, menu.is_open])
	levels.close(false)
	await _frames(2)
	_check("And no pause comes after it", not menu.is_open and not paused, "open %s" % menu.is_open)
	menu.open()
	await _key(KEY_TAB)
	_check("Invest doesn't open over the pause", not levels.is_open and menu.is_open, "levels %s" % levels.is_open)
	menu.close()


func _check_waits() -> void:
	await _fresh()
	taln.frozen = true
	await _key(KEY_P, false, "p")
	var held: bool = menu.pending and not menu.is_open and not paused
	taln.frozen = false
	await _frames(2)
	_check("Pressed while he can't be stopped, it stops as soon as he can", held and menu.is_open and paused,
			"waited %s, open %s" % [held, menu.is_open])
	menu.close()
	taln.frozen = true
	await _key(KEY_P, false, "p")
	await _key(KEY_P, false, "p")
	taln.frozen = false
	await _frames(3)
	_check("Pressed twice, it doesn't", not menu.is_open and not paused, "open %s" % menu.is_open)


func _check_two_presses() -> void:
	await _fresh()
	menu.open()
	menu.press(&"start_over")
	var asked: String = menu.row_texts()[2]
	await _frames(5)
	var same: bool = is_instance_valid(map) and menu.is_open
	menu.press(&"quit")
	var moved: Array[String] = menu.row_texts()
	_check("Start over and Quit ask for a second press, one at a time",
			same and asked.contains("press again") and moved[2] == "Start over" and moved[3].contains("press again"), "%s" % [moved])
	await _frames(ceili(menu.tuning.arm_seconds * 60.0) + 5)
	_check("And stop asking after a few seconds", menu.row_texts()[3] == "Quit", menu.row_texts()[3])
	menu.close()


func _check_facts() -> void:
	await _fresh()
	report.open()
	var f: Dictionary = report.facts
	var flat: bool = true
	for key: String in f:
		flat = flat and (f[key] is String or f[key] is int or f[key] is float)
	_check("A report on the lane map says how the run stands, in words and numbers only",
			flat and f.map == "lane_map" and f.kit == "meteor" and f.seed == Cycle.director().cycle_seed
			and f.has_all(["version", "time", "health", "well", "wave", "outposts", "skills", "fps", "screen", "system"]), "%s" % [f])
	var shown: String = report._facts.text.replace("\u00a0", " ")
	var all_shown: bool = f.keys().all(func(key: String) -> bool: return shown.contains("%s: %s" % [key, f[key]]))
	_check("And the form shows all of it before it goes", all_shown, "%d letters" % shown.length())
	report.close()
	DirAccess.make_dir_recursive_absolute("user://checks_git")
	_write("user://checks_git/HEAD", "0123456789abcdef0123456789abcdef01234567\n")
	_write("user://checks_git/link", "gitdir: %s\n" % ProjectSettings.globalize_path("user://checks_git"))
	var by_commit: String = ReportFacts.head_in("user://checks_git")
	var by_link: String = ReportFacts.head_in("user://checks_git/link")
	_write("user://checks_git/HEAD", "ref: refs/heads/p2/some-branch\n")
	var by_branch: String = ReportFacts.head_in("user://checks_git")
	for file: String in ["HEAD", "link"]:
		DirAccess.remove_absolute("user://checks_git/" + file)
	DirAccess.remove_absolute("user://checks_git")
	_check("The version is the commit it runs from, in a worktree too, or the branch",
			by_commit == "0123456" and by_link == "0123456" and by_branch == "p2/some-branch"
			and ReportFacts.head_in("user://checks_git").is_empty(), "%s, %s, %s" % [by_commit, by_link, by_branch])


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _check_errors() -> void:
	var folder: String = ProjectSettings.globalize_path("user://")
	var log_of_ours := ErrorLog.new()
	for i in 5:
		log_of_ours._log_error("f", "res://a.gd", i, "", "broke in %ssave.json" % folder, false, Logger.ERROR_TYPE_ERROR, [])
	log_of_ours._log_error("f", "res://a.gd", 4, "", "broke in %ssave.json" % folder, false, Logger.ERROR_TYPE_ERROR, [])
	log_of_ours._log_error("f", "res://a.gd", 9, "", "only a warning", false, Logger.ERROR_TYPE_WARNING, [])
	var kept: Array[String] = log_of_ours._lines
	_check("The last three errors are kept, once each, with no folder of the player's in them",
			kept.size() == 3 and kept[2] == "res://a.gd:4 broke in user://save.json", "%s" % [kept])
	_check("It listens from the game's start", ErrorLog._log != null, "%d kept so far" % ErrorLog.lines().size())


func _check_sending() -> void:
	await _fresh()
	menu.open()
	menu.press(&"report")
	await _frames(1)
	_check("Report a bug opens the form over the pause", report.is_open and menu.is_open and paused, "open %s" % report.is_open)
	_check("With nothing written there is nothing to send", report._send.disabled and not report.send(), "Send off %s" % report._send.disabled)
	for letter in "Wmp1":
		await _key(OS.find_keycode_from_string(letter), false, letter)
	_check("Letters go in the box, those that play or pause the game too",
			BugReport.draft == "Wmp1" and menu.is_open and report.is_open, BugReport.draft)
	answer = 200
	await _key(KEY_ENTER, true)
	var sending: bool = report.state == BugReport.State.SENDING and not report._text.editable and not report.send()
	await _serve()
	var mail: Dictionary = inbox.back() if not inbox.is_empty() else {"head": "", "body": {}}
	var body: Dictionary = mail.body
	_check("Ctrl+Enter sends it once, as the address wants it",
			sending and inbox.size() == 1 and String(mail.head).begins_with("POST /api/reports")
			and String(mail.head).to_lower().contains("content-type: application/json")
			and body.get("game") == "taln" and body.get("text") == "Wmp1" and body.get("facts", {}).get("map") == "lane_map",
			"%d sent, %s" % [inbox.size(), body.keys()])
	_check("Then the form says so and is empty", report.said() == UiText.REPORT_SENT and BugReport.draft.is_empty()
			and report._text.text.is_empty(), report.said())
	await _key(KEY_ESCAPE)
	_check("Esc goes back to the pause, not to the game", not report.is_open and menu.is_open and paused, "pause %s" % menu.is_open)
	menu.close()


func _check_not_sent() -> void:
	await _fresh()
	var said: Array[String] = []
	var kept: bool = true
	report.open()
	report._text.text = "The wall fell over"
	report._on_typed()
	for code: int in [500, 429, 0]:
		answer = code
		report.send()
		await _serve()
		said.append(report.said())
		kept = kept and BugReport.draft == "The wall fell over" and report.can_send() and report._text.editable
	_check("Turned away or cut off, it says so, keeps the text and can send again",
			kept and said == [UiText.REPORT_NOT_SENT, UiText.REPORT_TOO_MANY, UiText.REPORT_NOT_SENT], "%s" % [said])
	server.stop()
	report.send()
	for i in 1200:
		if report.state != BugReport.State.SENDING:
			break
		await process_frame
	_check("With no one there it is the same", report.can_send() and report.said() == UiText.REPORT_NOT_SENT, report.said())
	report.close()
	await _frames(1)
	var closed_right: bool = not paused
	var draft: String = BugReport.draft
	map.queue_free()
	await process_frame
	map = (load(LANE) as PackedScene).instantiate()
	root.add_child(map)
	await _frames(2)
	map.pause_menu.report.open()
	_check("The text is there after closing it and after starting over",
			closed_right and draft == "The wall fell over" and map.pause_menu.report._text.text == draft, map.pause_menu.report._text.text)
	map.pause_menu.report.close()


func _check_typing() -> void:
	await _fresh()
	report.open()
	report._text.text = "x".repeat(report.tuning.max_letters + 7)
	report._on_typed()
	_check("Too long a text can't be sent, and it says by how much", report._send.disabled and report.said().begins_with("7 "), report.said())
	report._text.text = "x".repeat(report.tuning.max_letters)
	report._on_typed()
	var body: String = JSON.stringify({"game": report.tuning.game, "text": "é".repeat(report.tuning.max_letters), "facts": report.facts})
	_check("The longest one fits in the 16 KB the address takes",
			report.can_send() and body.to_utf8_buffer().size() < 16 * 1024, "%d bytes" % body.to_utf8_buffer().size())
	report._text.grab_focus()
	var stops: Array[String] = []
	for i in 3:
		await _key(KEY_TAB)
		var on: Control = root.gui_get_focus_owner()
		stops.append("text" if on == report._text else "send" if on == report._send else "back" if on == report._back else "elsewhere")
	_check("Tab goes round the form and stays in it", stops == ["send", "back", "text"], "%s" % [stops])
	report.close()


func _check_over_menus() -> void:
	await _fresh()
	taln.investiture.add(10000.0, &"check")
	var levels: LevelUpMenu = map.get_node("LevelUpMenu")
	levels.try_open()
	await _frames(2)
	await _key(KEY_F1)
	var over: bool = report.is_open and levels.is_open
	report._back.grab_focus()
	await _frames(20)
	await _key(KEY_1, false, "1")
	await _key(KEY_TAB)
	var untouched: bool = levels.is_open
	await _key(KEY_ESCAPE)
	_check("F1 opens the form over another menu, which gets none of its keys and is still there after",
			over and untouched and not report.is_open and levels.is_open and paused, "over %s, untouched %s" % [over, untouched])
	levels.close(false)
	await _frames(2)
	await _key(KEY_F1)
	var in_play: bool = report.is_open and paused and not menu.is_open
	await _key(KEY_ESCAPE)
	_check("In play F1 stops the game for the form, and Esc goes straight on", in_play and not paused and not menu.is_open,
			"open in play %s, paused after %s" % [in_play, paused])


func _check_start_over() -> void:
	if is_instance_valid(map):
		map.queue_free()
		await process_frame
	paused = false
	var cycle: Cycle = Cycle.director()
	cycle.start_chosen = true
	change_scene_to_file(LANE)
	await _frames(5)
	var first := current_scene as LaneMap
	var ran: bool = cycle.station == first and not first.waiting_for_start
	first.pause_menu.open()
	first.pause_menu.press(&"start_over")
	first.pause_menu.press(&"start_over")
	await _frames(5)
	var second := current_scene as LaneMap
	_check("Start over loads the same map again and asks for a kit",
			ran and second != null and second != first and second.waiting_for_start and second.get_node("StartScreen").get("is_open") and paused,
			"ran %s, waiting %s" % [ran, second.waiting_for_start if second else false])
	await _key(KEY_ESCAPE)
	_check("Esc does nothing at the kit pick", not second.pause_menu.is_open and second.waiting_for_start, "open %s" % second.pause_menu.is_open)
	cycle.start_chosen = false
	cycle.scene_override = ""
	map = second
