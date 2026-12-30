extends "res://tools/checks/p2_41_base.gd"
## P2-61 (spec v1.76): he is told when somebody is about to get into the Well
## and he is far away: what is counted, when it goes on and off, the end of the
## Well's bar, the pointer and where it stands, the call, and the runs where
## nobody says anything.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_61_checks.gd

const FAR := Vector3(0.0, 0.0, -90.0)

var hud: KitHud
var pointer: KitPointer
var told: int = 0


func _run() -> void:
	await _check_count()
	await _check_bar()
	await _check_pointer()
	await _check_call()
	await _check_silence()
	await _check_presses()


func _begin() -> void:
	await _fresh()
	hud = run.get_node(^"KitHud")
	pointer = hud._pointer
	told = 0
	run.watch.warned.connect(func() -> void: told += 1)


## They come at the Well from the north, this far out, and stay there.
func _come(type: SwarmType, n: int, off: float = 20.0) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		out.append(_put(type, run.well_at() + Vector3((i - n * 0.5) * 1.2, 0.0, -off)))
	return out


func _check_count() -> void:
	await _begin()
	var tuning: KitRunTuning = run.tuning
	taln.reset_body(FAR)
	await _ticks(20)
	_check("Nobody near: nothing to lose, nothing to say", run.watch.cost == 0.0 and not run.watch.warns, "")
	_come(run.walker, 2)
	await _ticks(20)
	_check("Two of them cost little: they are counted and he isn't called", is_equal_approx(run.watch.cost, tuning.well_cost * 2.0) and not run.watch.warns, "%.1f" % run.watch.cost)
	var big: Array[int] = _come(run.brute, 1, 30.0)
	await _ticks(20)
	_check("A big one is what it would take off the Well", is_equal_approx(run.watch.cost, tuning.well_cost * 2.0 + tuning.well_cost_big), "%.1f" % run.watch.cost)
	_check("He is far away: he is told, once", run.watch.warns and told == 1, "%d" % told)
	_check("The nearest is where he has to go", run.watch.nearest.distance_to(run.well_at()) < 23.0, "%.1f m" % run.watch.nearest.distance_to(run.well_at()))
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -tuning.watch_far * 0.75))
	await _ticks(20)
	_check("On the way back it stays on", run.watch.warns, "")
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -tuning.watch_far * 0.4))
	await _ticks(20)
	_check("And it is off once he is there", not run.watch.warns and run.watch.cost > 0.0, "")
	taln.reset_body(FAR)
	await _ticks(20)
	_check("Gone again soon, he is shown and not called", run.watch.warns and told == 1, "%d" % told)
	swarm.set_enemy_lifetime(big[0], 0.001)
	await _ticks(20)
	_check("The big one gone, it is over", not run.watch.warns, "%.1f" % run.watch.cost)
	swarm.clear_all()
	run.well_health = tuning.well_health
	var before: float = run.well_health
	swarm.spawn(run.brute, run.well_at() + Vector3(1.0, 0.0, 0.0), 1.0, 1.0)
	await _ticks(6)
	_check("What it says is what the Well loses", is_equal_approx(before - run.well_health, run.toll_of(run.brute)), "%.1f" % (before - run.well_health))


func _check_bar() -> void:
	await _begin()
	taln.reset_body(FAR)
	await process_frame
	_check("Nobody near: the bar is whole", not hud._risk.visible, "")
	_come(run.brute, 2)
	await _ticks(20)
	await process_frame
	var bar: Dictionary = hud._bars[&"well"]
	var share: float = run.toll_of(run.brute) * 2.0 / run.tuning.well_health
	_check("The end of its bar is what is about to go", hud._risk.visible and absf(hud._risk.size.x - bar.wide * share) < 0.6
			and absf(hud._risk.position.x + hud._risk.size.x - 2.0 - (bar.fill as ColorRect).size.x) < 0.6, "%.1f of %.1f" % [hud._risk.size.x, bar.wide])
	run.well_health = 5.0
	await process_frame
	_check("Never more than there is", hud._risk.position.x >= 1.9 and absf(hud._risk.size.x - bar.wide * 0.05) < 0.6, "%.1f" % hud._risk.size.x)


func _check_pointer() -> void:
	await _begin()
	root.size = Vector2i(1280, 720)
	taln.reset_body(FAR)
	_come(run.brute, 2)
	camera.yaw = 0.0
	await _ticks(20)
	await process_frame
	_check("The pointer is there with how far it is", pointer.visible and pointer._far.text == "%d m" % roundi(taln.global_position.distance_to(run.well_at())), pointer._far.text)
	_check("The Well is behind him: it points down", not pointer.is_in_view() and pointer.way().y > 0.9, "%s" % pointer.way())
	camera.yaw = PI * 0.5
	var one: Vector2 = pointer.way()
	camera.yaw = -PI * 0.5
	var other: Vector2 = pointer.way()
	_check("To the side of him it points there", absf(one.x) > 0.9 and signf(one.x) != signf(other.x), "%s, %s" % [one, other])
	var whole: Rect2 = Rect2(Vector2.ZERO, pointer.size)
	var out: Array[float] = []
	for i in 16:
		camera.yaw = TAU * i / 16.0
		await process_frame
		var at: Vector2 = pointer.place()
		if not whole.grow(-60.0).has_point(at) or hud._map.get_global_rect().grow(KitPointer.RADIUS).has_point(at):
			out.append(camera.yaw)
	_check("Whichever way he looks it is on the picture and clear of the map", out.is_empty(), "%s" % [out])
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, -6.0))
	await _ticks(20)
	await process_frame
	_check("Back at the Well it is gone", not pointer.visible, "")


func _check_call() -> void:
	meta.wipe()
	await _begin()
	run.story.begin(load("res://data/map/kits/stations/shelf.tres"))
	await _ticks(6)
	_quiet(FAR)
	var said: Array[StringName] = []
	run.story.talk.began.connect(func(name: StringName, _index: int) -> void: said.append(name))
	for i in 1200:
		if not run.story.talk.is_talking() and run.story.talk._due.is_empty():
			break
		await _ticks(1)
	said.clear()
	_come(run.brute, 2)
	await _ticks(90)
	_check("Somebody calls him back", said.has(KitTalk.AT_WELL), "%s" % [said])
	var on_roshar: Array = KitTalkText.pieces(&"past.at_well")
	_check("On Roshar without a word about the Well", on_roshar.size() >= 2 and on_roshar.all(func(piece: Array) -> bool:
		return piece.all(func(line: Array) -> bool: return not (line[1] as String).contains("Well"))), "%d" % on_roshar.size())


## Not where nobody counts, and not where nothing warns him.
func _check_silence() -> void:
	var tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
	var says: Array[StringName] = []
	var silent: Array[StringName] = []
	var calls: bool = true
	for one in tuning.stations + tuning.past:
		await _begin()
		run.story.begin(one)
		(says if run.story.tells_of_well() else silent).append(one.id)
		# Toa'uma neither, when it is nearly out (P2-128).
		run.well_health = run.tuning.well_health * 0.1
		run.story.talk.tick(0.01)
		calls = calls and run.story.talk._well_told == run.story.tells_of_well()
	_check("Two stations say nothing: the one without warning and the one where nobody counts", silent.size() == 2
			and tuning.stations.filter(func(one: KitStation) -> bool: return one.id in silent).all(func(one: KitStation) -> bool:
				return one.rule in [KitStation.Rule.WARNING, KitStation.Rule.COUNT]), "%s say it, %s don't" % [says, silent])
	_check("And where nothing warns him Toa'uma doesn't either, when it is nearly out", calls, "")


## They are at the Well, wherever he is: that is what he has to do then (P2-117).
func _check_presses() -> void:
	await _begin()
	var tuning: KitRunTuning = run.tuning
	var well: String = KitText.of_well(KitText.AIM_WELL, run.layout)
	taln.reset_body(run.well_at() + Vector3(0.0, 0.0, 9.0))
	_come(run.walker, 6, 16.0)
	await _ticks(20)
	_check("At the Well: a few on their way to him change nothing", not run.watch.presses and run.aim_text() != well and run.watch.cost >= tuning.watch_cost * 0.5, "%.1f" % run.watch.cost)
	run.well_hit.emit(tuning.well_cost)
	await _ticks(20)
	await process_frame
	_check("Somebody got in and more are near: that is what he does now", run.says_well() and run.aim_text() == well and hud._aim.text == well and not run.watch.warns, run.aim_text())
	_check("With the Well's picture before it", hud._aim_icon.shown == KitMenu.GOAL_ICONS[run.layout.goal], "%s" % hud._aim_icon.shown)
	await _seconds(tuning.watch_since_in + 0.5)
	_check("Nobody after that: back to what it was", not run.says_well() and run.aim_text() != well, run.aim_text())
	_come(run.brute, 3, 20.0)
	await _ticks(20)
	_check("A lot of them: before the first one is in", run.says_well(), "%.1f" % run.watch.cost)
	swarm.clear_all()
	await _ticks(20)
	_check("All gone: over", not run.says_well(), "")
	await _begin()
	run.story.begin(load("res://data/map/kits/stations/stair.tres"))
	_come(run.brute, 3, 20.0)
	await _ticks(20)
	_check("On the Stair he is told nothing of the kind", not run.says_well(), "")
