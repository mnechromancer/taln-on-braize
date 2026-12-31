extends SceneTree
## Somebody who presses everything at random (P2-83): every button of the four-kit
## run, the menus, the pause and its pages, going from map to map and from station
## to station, through the same input a player's hands go through. It plays badly on
## purpose. What it looks for is what gets stuck: a pause with no menu, a slow world
## nobody asked for, Taln off the map or gone, a camera that stays somewhere, things
## that pile up. Script errors show in its output by themselves.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/bots/run_kit_monkey.gd -- --seeds=1,2 [--minutes=<m>] [--from=<map>] [--station=<id>] [--way=<1..9>] [--calm] [--sturdy] [--onward] [--practice] [--cycle] [--pad]
## --minutes: of the player's time, for each seed (10).
## --from: the map it begins on; without it one that goes with the seed.
## --calm: it leaves the menus and the pause alone and only plays.
## --station: it begins at that station, or on that run on Roshar. --way: on the whole way, from that place on.
## --onward: runs in free play go on until the Well closes (P2-144), unless it finds the row itself.
## --sturdy: the Well stands and the stones come down by themselves, so it sees the ends too, and what comes after them.
## --cycle: it begins the five Desolations (P2-173) and says how far it got; whenever it has left them it begins them again.
## --practice: it practises (P2-147), on somebody else every twenty seconds.
## --pad: with a controller's buttons and sticks instead of keys.
## Nothing of the player's is touched, and no report is ever sent.

const HOLD: Array[StringName] = [&"kit_left", &"kit_right", &"kit_under", &"kit_q", &"kit_e", &"kit_r", &"kit_f"]
const TAP: Array[StringName] = [&"kit_q", &"kit_e", &"kit_r", &"kit_f", &"kit_space", &"kit_space", &"kit_over", &"kit_next", &"kit_prev",
		&"kit_take_1", &"kit_take_2", &"kit_take_3", &"kit_take_4", &"kit_recenter", &"kit_auto_1", &"kit_auto_2", &"kit_auto_3", &"kit_auto_4"]
const WALK: Array[StringName] = [&"move_left", &"move_right", &"move_back", &"move_forward"]
const PAGES: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept", &"ui_accept", &"ui_focus_next"]
## Seconds something may be wrong before it counts as stuck.
const PATIENCE := 4.0
## So long it practises on one of them.
const ON_ONE := 20

var rng := RandomNumberGenerator.new()
var calm: bool = false
var sturdy: bool = false
var onward: bool = false
var practice: bool = false
var cycle: bool = false
## How often it was in each part of the five Desolations.
var parts: Dictionary[String, int] = {}
var practised: Dictionary[StringName, int] = {}
var pad: bool = false
var station: StringName = &""
var way: int = 0
var minutes: float = 10.0
var clock: float = 0.0
var done: Array[String] = []
var problems: Dictionary[String, int] = {}
var wrong_for: Dictionary[String, float] = {}
var maps: Dictionary[StringName, int] = {}
var ends: int = 0
var finished: bool = false
var starts: int = 0
var held: Dictionary[StringName, float] = {}
var most_nodes: Dictionary[StringName, Array] = {}
var heard := Heard.new()
var _last: KitRun
var _shield: Array[Resource] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds: Array[int] = [1]
	var from: StringName = &""
	for arg: String in OS.get_cmdline_user_args():
		var value: String = arg.get_slice("=", 1)
		if arg.begins_with("--seeds="):
			seeds.assign(Array(value.split(",")).map(func(part: String) -> int: return int(part)))
		elif arg.begins_with("--minutes="):
			minutes = float(value)
		elif arg.begins_with("--from="):
			from = StringName(value)
		elif arg.begins_with("--station="):
			station = StringName(value)
		elif arg.begins_with("--way="):
			way = int(value)
		elif arg == "--pad":
			pad = true
		elif arg == "--sturdy":
			sturdy = true
		elif arg == "--onward":
			onward = true
		elif arg == "--practice":
			practice = true
		elif arg == "--cycle":
			cycle = true
		elif arg == "--calm":
			calm = true
	Meta.state().redirect("user://monkey_meta.json")
	PlaySettings.redirect("user://monkey_settings.json")
	PadSettings.redirect("user://monkey_pad.json")
	Telemetry.recorder().enabled = false
	# A report leaves the machine: with no address nothing can be sent.
	var report: ReportTuning = load("res://data/tuning/report_tuning.tres")
	report.url = ""
	_shield.append(report)
	OS.add_logger(heard)
	root.size = Vector2i(1280, 720)
	for one in seeds:
		await _one(one, from)
	print("monkey: %d kinds of problems; %s" % [problems.size(), problems])
	finished = true
	quit(mini(problems.size(), 100))


## It should end by itself, not by something it pressed.
func _finalize() -> void:
	if not finished:
		print("STUCK  the program ended at %.0f s of seed %d\n       before: %s" % [clock, rng.seed, ", ".join(done)])


func _one(run_seed: int, from: StringName) -> void:
	rng.seed = run_seed
	seed(run_seed)
	clock = 0.0
	done.clear()
	var story: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
	Meta.state().wipe()
	Meta.state().goes_on = onward
	# From somebody new to somebody who has Held everything.
	for i in rng.randi_range(0, story.stations.size()):
		Meta.state().mark_station(story.stations[i].id, true)
	if from == &"":
		var all: Array[StringName] = [&"two", &"three", &"stones", &"view", &"gaps", &"field"]
		from = all[run_seed % all.size()]
	for one: KitStation in story.stations + story.past:
		if one.id == station:
			KitStory.chosen = station
			from = one.map
	if way > 0:
		for one in story.stations:
			Meta.state().mark_station(one.id, true)
		KitMarch.chosen = KitMarch.fresh(story, way - 1)
		from = story.stations[way - 1].map
	if practice:
		KitPractice.chosen = KitPractice.CROWD
	if cycle:
		KitCycle.chosen = KitCycle.fresh(run_seed)
		from = KitCycle.map_of(KitCycle.chosen)
	paused = false
	change_scene_to_file(KitMapLayout.scene_of(from))
	await process_frame
	while clock < minutes * 60.0:
		var before: float = clock
		# Between two ticks, as a player's buttons come. (In a tick, going on from a pause
		# would let the physics step before it has told what the last step did.)
		await process_frame
		clock += 1.0 / 60.0
		var run: KitRun = current_scene as KitRun
		if run == null or not run.is_node_ready():
			# Counted in frames here, and the next scene takes a few.
			_wrong("no run", current_scene == null, "", 180.0)
			continue
		if run != _last:
			_last = run
			starts += 1
			maps[run.layout.id] = maps.get(run.layout.id, 0) + 1
			_note("on " + run.layout.id)
			run.ended.connect(func(_how: Cycle.Outcome) -> void: ends += 1)
		if cycle:
			_count_part(run)
		_let_go(run)
		_act(run)
		_listen(run)
		if int(clock) != int(before):
			_look(run)
			if sturdy and not paused and run.hand != null:
				_help_along(run)
			if run.practice.on and not paused:
				practised[run.practice.what] = practised.get(run.practice.what, 0) + 1
			if practice and not paused and run.hand != null and int(clock) % ON_ONE == 0:
				var next: StringName = KitPractice.ALL[rng.randi() % KitPractice.ALL.size()]
				_note("practises on " + next)
				(run.get_node(^"KitMenu") as KitMenu)._practise(next)
	for action: StringName in held.keys():
		_send(action, false)
	held.clear()
	print("seed %d: %d scenes, %d runs ended, maps %s%s" % [run_seed, starts, ends, maps, "" if practised.is_empty() else ", seconds of practice %s" % practised])
	if cycle:
		print("       the five Desolations: %s" % ", ".join(parts.keys()))


# --- its hands -------------------------------------------------------------------

func _send(action: StringName, down: bool) -> void:
	if pad:
		for one: InputEvent in InputMap.action_get_events(action):
			if one is InputEventJoypadButton:
				var button: InputEventJoypadButton = one.duplicate()
				button.device = 0
				button.pressed = down
				button.pressure = 1.0 if down else 0.0
				Input.parse_input_event(button)
				return
			if one is InputEventJoypadMotion:
				_push_stick((one as InputEventJoypadMotion).axis, (one as InputEventJoypadMotion).axis_value if down else 0.0)
				return
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	event.strength = 1.0 if down else 0.0
	Input.parse_input_event(event)


func _push_stick(axis: JoyAxis, to: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = to
	Input.parse_input_event(motion)


func _tap(action: StringName) -> void:
	_send(action, true)
	_send(action, false)
	_note(action)


func _let_go(_run_now: KitRun) -> void:
	for action: StringName in held.keys():
		held[action] -= 1.0 / 60.0
		if held[action] <= 0.0:
			held.erase(action)
			_send(action, false)


func _act(run: KitRun) -> void:
	var menu: KitMenu = run.get_node(^"KitMenu")
	var pause: PauseMenu = run.pause_menu
	# In the days before a Desolation the world goes on behind the menu (KitDays).
	if paused or menu.asks != &"":
		if rng.randf() < 0.1:
			_answer(run, menu, pause)
		return
	if run.hand == null:
		return
	if pad and rng.randf() < 0.04:
		_push_stick([JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y][rng.randi() % 2], rng.randf_range(-1.0, 1.0) if rng.randf() < 0.6 else 0.0)
	elif not pad and rng.randf() < 0.05:
		run.camera().look_by(Vector2(rng.randfn(0.0, 220.0), rng.randfn(0.0, 60.0)))
	if rng.randf() < 0.04:
		var way: StringName = WALK[rng.randi() % WALK.size()] if rng.randf() < 0.5 else &"move_forward"
		held[way] = rng.randf_range(0.2, 3.0)
		_send(way, true)
	if rng.randf() < 0.05:
		var one: StringName = HOLD[rng.randi() % HOLD.size()]
		held[one] = rng.randf_range(0.02, 1.8)
		_send(one, true)
		_note(one)
	if rng.randf() < 0.06:
		_tap(TAP[rng.randi() % TAP.size()])
	if rng.randf() < 0.01:
		run.camera().zoom_by(rng.randf_range(-3.0, 3.0))
	if not calm and rng.randf() < 0.0012:
		_tap(&"pause")


## Something of what is asked, or a page, or back out.
func _answer(run: KitRun, menu: KitMenu, pause: PauseMenu) -> void:
	# Never to a row that ends the program.
	(pause._rows[&"quit"] as Button).disabled = true
	for row: Button in menu._rows:
		if row.text.ends_with(KitText.QUIT):
			row.disabled = true
	for page: SettingsPage in [pause.settings, pause.settings.picture, pause.settings.keys, pause.settings.sound, pause.controller, pause.said]:
		if page and page.is_open:
			_tap(&"ui_cancel" if rng.randf() < 0.12 else PAGES[rng.randi() % PAGES.size()])
			return
	if pause.report.is_open:
		pause.report.close()
		return
	if cycle and menu.asks == &"start":
		# Else it picks something else there, and never sees the later ones of the five.
		var kept: KitCycle.State = KitCycle.kept()
		_note("back to the five")
		menu.cycle.go_on(kept if kept else KitCycle.fresh(rng.randi()))
		return
	if menu.asks != &"":
		var ways: Array[int] = []
		for i in menu._rows.size():
			if not menu._rows[i].disabled:
				ways.append(i)
		if rng.randf() < 0.1:
			_tap(&"ui_cancel")
		elif not ways.is_empty():
			var which: int = ways[rng.randi() % ways.size()]
			_note("%s: %d" % [menu.asks, which])
			menu.press(which)
		return
	if pause.is_open:
		var rows: Array[StringName] = [&"go_on", &"go_on", &"go_on", &"settings", &"controller", &"said", &"talk", &"practice", &"back_to"]
		if rng.randf() < 0.06:
			rows = [&"start_over"]
		var row: StringName = rows[rng.randi() % rows.size()]
		if (pause._rows[row] as Button).visible:
			_note("pause: " + row)
			pause.press(row)


## Which part of the five it is in.
func _count_part(run: KitRun) -> void:
	var menu: KitMenu = run.get_node(^"KitMenu")
	var kept: KitCycle.State = KitCycle.kept()
	var at: String = ""
	if menu.asks.begins_with("cycle_") and kept:
		at = "%d %s" % [kept.at + 1, menu.asks.trim_prefix("cycle_")]
	elif run.cycle and menu.asks == &"":
		at = "%d %s" % [run.cycle.state.at + 1, "holds" if run.cycle.hold else "fights"]
	if at != "":
		if not parts.has(at):
			_note("cycle: " + at)
		parts[at] = parts.get(at, 0) + 1


## So that it gets to the end of a run: every half a minute a stone loses a third.
func _help_along(run: KitRun) -> void:
	if run.cycle and run.cycle.hold:
		# That one is over when the Well closes.
		return
	run.well_health = maxf(run.well_health, run.tuning.well_health * 0.6)
	if int(clock) % 25 != 0 or run.over:
		return
	for stone in run.foe_stones():
		if not stone.is_down and not stone.is_shut:
			stone.hurt(stone.max_hp * 0.34, stone.global_position + Vector3.UP)
			return


# --- its eyes --------------------------------------------------------------------

func _note(what: String) -> void:
	done.append("%.1f %s" % [clock, what])
	if done.size() > 14:
		done.pop_front()


## Once a second. What is wrong only for a moment isn't.
func _wrong(what: String, is_so: bool, detail: String = "", patience: float = PATIENCE) -> void:
	if not is_so:
		wrong_for.erase(what)
		return
	wrong_for[what] = wrong_for.get(what, 0.0) + 1.0
	if wrong_for[what] == patience:
		problems[what] = problems.get(what, 0) + 1
		print("STUCK  %s  at %.0f s of seed %d on %s  %s\n       before: %s" % [what, clock, rng.seed, _last.layout.id if is_instance_valid(_last) else &"?", detail, ", ".join(done)])


func _look(run: KitRun) -> void:
	var menu: KitMenu = run.get_node(^"KitMenu")
	var pause: PauseMenu = run.pause_menu
	var taln: KitTaln = run.taln()
	var camera: KitCamera = run.camera()
	var pages: bool = [pause.settings, pause.settings.picture, pause.settings.keys, pause.settings.sound, pause.controller, pause.said].any(func(page: SettingsPage) -> bool: return page and page.is_open)
	_wrong("paused with nothing on the screen", paused and menu.asks == &"" and not pause.is_open and not pages and not pause.report.is_open)
	_wrong("no kit and nothing asked", not paused and run.hand == null and not run.over)
	# The end itself takes a few seconds before anything is asked.
	_wrong("over and nothing asked", run.over and menu.asks == &"" and not pages, "", 15.0)
	var raw: String = _raw_text(run)
	_wrong("a text with a hole in it", raw != "", raw, 1.0)
	if paused or run.hand == null or run.over:
		return
	var at: Vector3 = taln.global_position
	_wrong("he is nowhere", not at.is_finite() or not run.map_rect.grow(3.0).has_point(Vector2(at.x, at.z)) or at.y > 80.0 or at.y < -8.0, "%s" % at)
	_wrong("he lies there", taln.state == KitTaln.State.DOWN)
	# He may have set it to go on by itself (P2-138): then it does until the next press.
	# So does the ground where he fell through it (KitStory._fall).
	_wrong("under without being told", taln.state == KitTaln.State.UNDER and not held.has(&"kit_under") and not PlaySettings.stays and run.story.fallen_share() <= 0.0)
	_wrong("in the air for good", taln.state == KitTaln.State.AIR and taln.velocity.length() < 0.5, "%s %s" % [at, taln.velocity])
	_wrong("slow for nothing", Engine.time_scale < 0.9 and camera.view == KitCamera.View.BEHIND and not camera.sighted and not run.meteor().caught, "%.2f %s" % [Engine.time_scale, run.clock._slow])
	_wrong("the camera on the map for nothing", camera.view == KitCamera.View.MAP and not held.has(&"kit_right"),
			"in hand %s, aiming %s, wound %.2f, down %s, he is %s, buttons %s" % [run.hand.id, run.meteor().aiming, run.meteor().wound, run.meteor()._down, KitTaln.State.find_key(taln.state), run.hands._down])
	_wrong("the camera under the map for nothing", camera.view == KitCamera.View.UNDER and taln.state != KitTaln.State.UNDER)
	_wrong("the sight without its button", camera.sighted and not held.has(&"kit_right") and not PlaySettings.stays)
	_wrong("the camera far from him", camera.view == KitCamera.View.BEHIND and camera.far_share <= 0.0 and camera.lifted_share <= 0.0 and camera.view_camera().global_position.distance_to(at) > 25.0,
			"%.0f m" % camera.view_camera().global_position.distance_to(at))
	_wrong("he walks at another pace for nothing", not is_equal_approx(taln.pace, 1.0) and not camera.sighted, "%.2f" % taln.pace)
	for button: StringName in run.hands._down:
		_wrong("a button stays down: " + button, not Input.is_action_pressed(KitHands.ACTIONS[button]) and not run.hands._stays(button))
	_wrong("a number that is none", not is_finite(run.well_health) or not is_finite(taln.health.current) or not is_finite(camera.yaw) or not is_finite(camera.pitch))
	# What piles up: nodes on the same map a good while later.
	if int(clock) % 30 == 0:
		_wrong("nodes pile up", Performance.get_monitor(Performance.OBJECT_NODE_COUNT) > 9000.0, "%d" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT))


## What can be read that still has the name of a button or a place for a number in it.
func _raw_text(run: KitRun) -> String:
	for one: Node in run.find_children("*", "Control", true, false):
		var text: String = (one as Label).text if one is Label else (one as Button).text if one is Button else ""
		if text != "" and (one as Control).is_visible_in_tree() and (text.contains("{") or text.contains("%s") or text.contains("%d")):
			return text
	return ""


# --- its ears --------------------------------------------------------------------

## Every kind of error once, with where it was and what was pressed before.
class Heard extends Logger:
	var said: Dictionary[String, int] = {}
	var fresh: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			error_type: int, traces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		var where: String = "%s (%s:%d) %s %s" % [function, file, line, code, rationale]
		for trace: ScriptBacktrace in traces:
			if trace.get_frame_count() > 0:
				where += "  from %s" % trace.format(4).replace("\n", " ")
		_lock.lock()
		if not said.has(where):
			fresh.append(where)
		said[where] = said.get(where, 0) + 1
		_lock.unlock()

	func take() -> Array[String]:
		_lock.lock()
		var taken: Array[String] = fresh.duplicate()
		fresh.clear()
		_lock.unlock()
		return taken


func _listen(run: KitRun) -> void:
	for one: String in heard.take():
		problems["an error"] = problems.get("an error", 0) + 1
		print("ERROR  at %.1f s of seed %d on %s (asks '%s', paused %s): %s\n       before: %s" % [clock, rng.seed, run.layout.id,
				(run.get_node(^"KitMenu") as KitMenu).asks, paused, one, ", ".join(done)])

