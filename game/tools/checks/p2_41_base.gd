extends SceneTree
## What both P2-41 suites share: a fresh four-kit run with nobody at the
## keyboard, a quiet map, and buttons pressed the way KitHands hears them.

const RUN := "res://scenes/kit_run.tscn"
## An open stretch of the left road, with nothing standing near.
const OPEN := Vector3(-15.0, 0.0, -36.0)

## The scene _fresh starts.
var scene: String = RUN
var failures: int = 0
var run: KitRun
var hands: KitHands
var taln: KitTaln
## The player's own settings stay his.
const SETTINGS := "user://checks_settings.json"

var swarm: SwarmServer
var camera: KitCamera
var meta: MetaState


func _initialize() -> void:
	# It is as hard as it was made, the first time at a station too, and they say all they
	# have, but in p2_172.
	PlaySettings.hard_first = 1
	Meta.talk_first = KitTalk.Much.ALL
	for station in (load("res://data/tuning/kits/kit_story_tuning.tres") as KitStoryTuning).stations:
		station.taken = 1.0
		station.guards = 1.0
		station.fewer = 1.0
		station.fortress = 1.0
		station.throws_rest = 1.0
		station.is_plain = false
		station.rule_waits = false
		station.says_how = false
	meta = Meta.state()
	meta.redirect("user://checks_meta.json")
	meta.wipe()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	PlaySettings.redirect(SETTINGS)
	KitLandView.on = false
	# Nobody bets anything but in p2_116: it would come in between.
	KitBets.tuning.on = false
	# He stays whole but in p2_134.
	KitWear.tuning.on = false
	# After a run they talk about the station, but in p2_118.
	KitNoticed.tuning.on = false
	# As many come as ever, but in p2_159.
	KitAnswer.tuning.on = false
	# Whoever is near goes straight at him, but in p2_161.
	KitMinds.tuning.on = false
	# Nor does his army think of itself (P2-162): that is p2_162's.
	KitRanks.tuning.on = false
	# Nobody takes anything off him but in p2_163.
	KitThief.tuning.on = false
	# The start screen and his stations as they were before the three modes (P2-176 to P2-178),
	# and the five Desolations in their order with all of his kits.
	KitTree.tuning.on = false
	KitRogue.on = false
	Telemetry.recorder().enabled = false
	_start.call_deferred()


func _start() -> void:
	print("")
	await _run()
	print("")
	if is_instance_valid(run):
		run.queue_free()
	await process_frame
	meta.wipe()
	paused = false
	Engine.time_scale = 1.0
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


## Override: the checks.
func _run() -> void:
	pass


func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _seconds(of_the_world: float) -> void:
	await _ticks(roundi(of_the_world * 60.0))


## A new run, past its start screen, as this kit or with all four; no waves,
## and nothing goes on by itself.
func _fresh(first: StringName = &"meteor", everything: bool = true) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	run = (load(scene) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	Cycle.director().next_seed = 41
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.begin(first, everything)
	run.take_kit(run.kit(first))
	await _ticks(6)
	_quiet()


## Until the run has said that it is over, its last look included.
func _until_ended() -> void:
	for i in 900:
		await physics_frame
		if run.over and run._end_left <= 0.0:
			break
	await _ticks(3)


## Nobody on the map, no waves, no help, and he stands here.
func _quiet(at: Vector3 = OPEN) -> void:
	run._next_wave = 1.0e9
	run._next_eye = 1.0e9
	run._next_throw = 1.0e9
	run._next_slam = 1.0e9
	if run.habit:
		run.habit.left = 1.0e9
	for kit in run.kits:
		kit.auto_on = false
		kit.let_go()
		kit.cooldowns.clear()
	# Twice: a giant stands apart into those it was made of.
	for i in 2:
		for structure: Structure in run.structures().standing().duplicate():
			if structure != run.scent:
				structure.crumble(false)
	run.earth().walls.clear()
	run.summon()._fallen.clear()
	swarm.clear_all()
	run.clock.reset()
	run.sense._since_aimed = INF
	taln.reset_body(at)
	taln.health.refill()
	taln.pace = 1.0
	hands.walk(Vector2.ZERO)
	hands._down.clear()
	run.meteor().wants_under = false
	camera.aim_override = null
	camera.recenter()


func _look_at(at: Vector3) -> void:
	camera.aim_override = at
	camera.yaw = KitTaln.bearing_of(Vector3(at.x - taln.global_position.x, 0.0, at.z - taln.global_position.z))


func _tap(button: StringName) -> void:
	hands.press(button)
	await _ticks(2)
	hands.release(button)


## One of them, who won't walk off.
func _put(type: SwarmType, at: Vector3, stays: bool = true) -> int:
	var slot: int = swarm.spawn(type, at, 1.0, 1.0)
	if stays:
		swarm.slow_enemy(slot, 0.0, 999.0)
	return slot


## Until he stands again, or this long.
func _until_down(most: float = 8.0) -> float:
	var ticks: int = 0
	while taln.state == KitTaln.State.AIR and ticks < most * 60.0:
		await physics_frame
		ticks += 1
	return ticks / 60.0
