extends "res://tools/checks/p2_41_base.gd"
## Times the four-kit run's picture in a window (P2-42): how long a frame takes
## in the places that cost most, what each part of the look adds there, and how
## even the frames are while KitBot plays. Nobody has to touch anything; it
## closes by itself. It reports; it never tunes.
##
## Run in a window, never with --headless or --fixed-fps, and not with
## --gpu-profile, whose own lines cost a frame in every second:
## Godot_v4.8-stable_win64_console.exe --audio-driver Dummy --disable-vsync --path game --script res://tools/bots/time_kit_run.gd -- [--sizes=1280x720,full] [--seconds=<s>] [--play=<s>] [--only=places,parts,play] [--out=<path>]
## --sizes: the windows to time in, one after the other; full: the whole screen.
## The parts and the play are timed in the last one.
## --seconds: how long each place is timed (3), and each part taken off, two thirds of it. --play: how long the bot plays, for each look (30).
## --out: also writes everything as JSON there.
##
## frame: from one frame to the next, all of it. card: what the graphics card
## needed for the world and for the HUD. draw: what the processor needed to
## hand it over.

const PLACES: Array[String] = ["road", "crowd", "outpost", "under", "map"]
## Where the parts are taken off one at a time.
const PARTS_AT := "crowd"
const CROWD := 200
## The bot starts after this many waves, or there is hardly anybody to draw.
const LATE := 9
## Seconds before anything is timed, for what is made when it is first seen.
const SETTLE := 1.5
const FIGURES := "res://data/tuning/kits/kit_figure_tuning.tres"

var seconds: float = 3.0
var play: float = 30.0
var results: Dictionary[String, Variant] = {}

var _picture: PixelView
var _place: KitPlace
var _yaw: float = 0.0


## Without the line about checks.
func _start() -> void:
	await _run()
	if is_instance_valid(run):
		run.queue_free()
	await process_frame
	meta.wipe()
	quit(failures)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("There is nothing to time without a window.")
		failures = 1
		return
	var sizes: PackedStringArray = ["1280x720"]
	var only: PackedStringArray = ["places", "parts", "play"]
	var out: String = ""
	for word: String in OS.get_cmdline_user_args():
		var value: String = word.get_slice("=", 1)
		if word.begins_with("--sizes="):
			sizes = value.split(",")
		elif word.begins_with("--seconds="):
			seconds = value.to_float()
		elif word.begins_with("--play="):
			play = value.to_float()
		elif word.begins_with("--only="):
			only = value.split(",")
		elif word.begins_with("--out="):
			out = value
	PlaySettings.redirect("user://bot_settings.json")
	KitLandView.on = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	process_frame.connect(func() -> void: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	results["card"] = RenderingServer.get_video_adapter_name()
	results["processor"] = OS.get_processor_name()
	results["godot"] = Engine.get_version_info()["string"]
	print("%s, %s, Godot %s" % [results["card"], results["processor"], results["godot"]])
	for size in sizes:
		await _resize(size)
		if "places" in only:
			await _time_places(size)
	if "parts" in only:
		await _time_parts()
	if "play" in only:
		await _time_play()
	if out != "":
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify(results, "\t"))
		print("Written to ", file.get_path_absolute())


func _resize(size: String) -> void:
	if size == "full":
		root.mode = Window.MODE_FULLSCREEN
	else:
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(size.get_slice("x", 0).to_int(), size.get_slice("x", 1).to_int())
	for i in 10:
		await process_frame


# --- what is timed ----------------------------------------------------------------

func _time_places(size: String) -> void:
	await _stage()
	var seen: Vector2i = root.size
	print("\nWindow %d x %d, the world drawn at %d x %d" % [seen.x, seen.y, _picture.internal_size.x, _picture.internal_size.y])
	_head("place")
	for called in PLACES:
		await _go(called)
		var got: Dictionary = await _time(seconds)
		_line(called, got)
		results["place %s %s" % [size, called]] = got


## One part of the look off at a time, in the place with the most in it.
func _time_parts() -> void:
	await _stage()
	await _go(PARTS_AT)
	print("\nWith one part off, in the %s" % PARTS_AT)
	_head("without")
	var env: Environment = (run.get_node("WorldEnvironment") as WorldEnvironment).environment
	var whole: KitPlaceTuning.Light = _place.light
	var parts: Dictionary[String, Callable] = {
		"nothing": func(_on: bool) -> void: pass,
		"haze": func(on: bool) -> void:
			env.volumetric_fog_enabled = on
			_place._haze.visible = on,
		"glow": func(on: bool) -> void: env.glow_enabled = on,
		"corners": func(on: bool) -> void: env.ssao_enabled = on,
		"shadows": func(on: bool) -> void:
			for stone: KitFoeStone in _place._foe_lights:
				_place._foe_lights[stone].shadow_enabled = on,
		"specks": func(on: bool) -> void: _place._specks.visible = on,
		"shade": func(on: bool) -> void: _place._shades_node.multimesh = _place._shades if on else null,
		"edges": func(on: bool) -> void: _picture._outline.visible = on,
		"pixels": func(on: bool) -> void: _place.texel = _place.tuning.texel if on else 0.0,
		"all fast": func(on: bool) -> void: _place._show_fine(on),
		"half the lines": func(on: bool) -> void: _picture.set_lines(_place._lines if on else _place._lines / 2),
		"new place": func(on: bool) -> void:
			if on:
				_place.show_as(whole, _place.tuning.stones, _place.tuning.under)
			else:
				_place.show_as(KitPlaceTuning.Light.EVEN, KitPlaceTuning.Stones.BOXES, KitPlaceTuning.Under.OPEN),
		"nothing again": func(_on: bool) -> void: pass,
	}
	for called in parts:
		parts[called].call(false)
		await _seconds_of_ours(0.5)
		var got: Dictionary = await _time(seconds * 2.0 / 3.0)
		parts[called].call(true)
		await _seconds_of_ours(0.2)
		_line(called, got)
		results["without " + called] = got
	# Everybody as before the pictures: that takes a run of its own.
	var figures: KitFigureTuning = load(FIGURES)
	figures.on = false
	await _stage()
	await _go(PARTS_AT)
	var plain: Dictionary = await _time(seconds * 2.0 / 3.0)
	figures.on = true
	_line("pictures", plain)
	results["without pictures"] = plain


## The bot plays from a late wave on, with all four kits.
func _time_play() -> void:
	print("\nThe bot plays, %d s for each look" % roundi(play))
	_head("look")
	for look: String in ["everything", "fast"]:
		await _stage(false)
		if look == "fast":
			_place.fine = false
			_place.show_as(_place.light, _place.stones, _place.under)
		var bot := KitBot.new()
		bot.set_up(run, 41)
		run.add_child(bot)
		await _seconds_of_ours(SETTLE)
		var got: Dictionary = await _time(play)
		_line(look, got)
		results["play " + look] = got
		print("           long frames: ", " ".join((got["long"] as Array).slice(0, 24)))


# --- where ------------------------------------------------------------------------

## A run with nobody on the map. still: no waves, and nothing goes on by itself.
func _stage(still: bool = true) -> void:
	await _fresh(&"meteor", true)
	if not still:
		run.wave = LATE
		run._next_wave = 0.0
		for kit in run.kits:
			kit.auto_on = true
	for node: Node in run.find_children("*", "PixelView", true, false):
		_picture = node as PixelView
	for node: Node in run.find_children("*", "KitPlace", true, false):
		_place = node as KitPlace
	for port: Viewport in [_picture.viewport, root]:
		RenderingServer.viewport_set_measure_render_time(port.get_viewport_rid(), true)


func _go(called: String) -> void:
	hands.release(&"under")
	swarm.clear_all()
	match called:
		"road":
			_stand(Vector3(-11.0, 0.0, -44.0), Vector3(-11.0, 0.0, -80.0), -6.0)
			_some(12, Vector3(-11.0, 0.0, -60.0), 5.0)
		"crowd":
			_stand(Vector3(-13.0, 0.0, -50.0), Vector3(-13.0, 0.0, -80.0), -8.0)
			_some(CROWD, Vector3(-13.0, 0.0, -62.0), 9.0)
		"outpost":
			var stone: KitFoeStone = run.outposts[0]
			_stand(stone.global_position + Vector3(4.0, 0.0, 15.0), stone.global_position, 0.0)
			_some(40, stone.global_position + Vector3(2.0, 0.0, 7.0), 5.0)
		"under":
			_stand(Vector3(-13.0, 0.0, -50.0), Vector3(-13.0, 0.0, -80.0), 20.0)
			_some(CROWD, Vector3(-13.0, 0.0, -62.0), 9.0)
			await _ticks(10)
			hands.press(&"under")
			await _ticks(4)
			camera.pitch = deg_to_rad(20.0)
		"map":
			_some(CROWD, Vector3(-13.0, 0.0, -62.0), 9.0)
			camera.set_view(KitCamera.View.MAP)
	_yaw = camera.yaw
	run.landed_hard.emit(taln.global_position + KitTaln.way(_yaw) * 6.0, 45.0, 3)
	await _seconds_of_ours(SETTLE)


func _stand(at: Vector3, to: Vector3, pitch: float) -> void:
	taln.reset_body(at)
	camera.set_view(KitCamera.View.BEHIND)
	camera.yaw = KitTaln.bearing_of(Vector3(to.x - at.x, 0.0, to.z - at.z))
	camera.pitch = deg_to_rad(pitch)
	taln.rotation.y = camera.yaw
	camera.recenter()


## So many of them in rings round here, the same ones every time, on the spot.
func _some(count: int, at: Vector3, reach: float) -> void:
	var sorts: Array[SwarmType] = [run.walker, run.runner, run.walker, run.slinger, run.walker, run.walker, run.runner, run.brute]
	for i in count:
		var out: float = reach * sqrt((i + 0.5) / count)
		_put(sorts[i % sorts.size()], at + Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * out)


# --- timing -----------------------------------------------------------------------

func _seconds_of_ours(count: float) -> void:
	var until: int = Time.get_ticks_usec() + roundi(count * 1.0e6)
	while Time.get_ticks_usec() < until:
		await process_frame


## The view goes slowly from side to side, so new things come into it.
func _time(count: float) -> Dictionary:
	var frames: Array[float] = []
	var card: Array[float] = []
	var draw: Array[float] = []
	var longest: Array[Dictionary] = []
	var turns: bool = run.find_children("*", "KitBot", true, false).is_empty()
	var pictures: FigurePictures = (run.find_children("*", "KitFigures", true, false)[0] as KitFigures).pictures
	var waited: float = pictures.counts()["wait_ms"] if pictures else 0.0
	var start: int = Time.get_ticks_usec()
	var since: int = start
	while since - start < count * 1.0e6:
		if turns:
			camera.yaw = _yaw + sin((since - start) / 1.0e6 * TAU / 3.0) * 0.35
		await process_frame
		var now: int = Time.get_ticks_usec()
		var took: float = (now - since) / 1000.0
		since = now
		frames.append(took)
		longest.append({"at": (now - start) / 1.0e6, "ms": took})
		var on_card: float = 0.0
		var handed: float = RenderingServer.get_frame_setup_time_cpu()
		for port: Viewport in [_picture.viewport, root]:
			on_card += RenderingServer.viewport_get_measured_render_time_gpu(port.get_viewport_rid())
			handed += RenderingServer.viewport_get_measured_render_time_cpu(port.get_viewport_rid())
		card.append(on_card)
		draw.append(handed)
	var middle: float = _at(frames, 0.5)
	var long: Array[String] = []
	for one in longest:
		# One he would see: over a sixtieth, and twice what the others take.
		if one["ms"] > maxf(1000.0 / 60.0, middle * 2.0):
			long.append("%.1f s %d ms" % [one["at"], one["ms"]])
	return {"count": frames.size(), "frame": middle, "frame_95": _at(frames, 0.95), "frame_99": _at(frames, 0.99), "frame_worst": _at(frames, 1.0),
			"card": _at(card, 0.5), "card_95": _at(card, 0.95), "draw": _at(draw, 0.5), "draw_95": _at(draw, 0.95),
			"pictures": (float(pictures.counts()["wait_ms"]) - waited) / frames.size() if pictures else 0.0, "alive": swarm.get_alive_count(), "long": long}


func _at(list: Array[float], share: float) -> float:
	var sorted: Array[float] = list.duplicate()
	sorted.sort()
	return sorted[mini(int(sorted.size() * share), sorted.size() - 1)] if not sorted.is_empty() else 0.0


func _head(first: String) -> void:
	print("%-15s  frame ms  95%%    99%%    worst   card ms  95%%    draw ms  95%%    pictures  enemies  frames" % first)


func _line(called: String, got: Dictionary) -> void:
	print("%-15s  %8.2f  %5.2f  %5.2f  %6.2f  %7.2f  %5.2f  %7.2f  %5.2f  %8.2f  %7d  %6d" % [called, got["frame"], got["frame_95"], got["frame_99"], got["frame_worst"],
			got["card"], got["card_95"], got["draw"], got["draw_95"], got["pictures"], got["alive"], got["count"]])
