extends "res://tools/checks/p2_41_base.gd"
## P2-75 (spec v1.89): the people on Roshar as pixel pictures. Their models and
## dyes, what a crowd shows somebody doing, how many change in a frame and what
## that costs, who goes to the boat, who lives in the town and runs in, the ones
## with spears, and none of it on Braize.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_75_checks.gd

const TUNING := "res://data/tuning/kits/kit_story_tuning.tres"
const MOST_TRIANGLES := 1500


func _run() -> void:
	_check_models()
	await _check_lake()
	await _check_ferry()
	await _check_town()
	await _check_braize()


func _begin(which: StringName) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(run):
		run.queue_free()
		await process_frame
	meta.wipe()
	var there: KitStation = (load(TUNING) as KitStoryTuning).station(which)
	run = (load(KitMapLayout.scene_of(there.map)) as PackedScene).instantiate()
	root.add_child(run)
	hands = run.hands
	hands.by_player = false
	taln = run.taln()
	swarm = run.swarm()
	camera = run.camera()
	Cycle.director().next_seed = 75
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(there)
	await _ticks(6)
	_quiet(taln.home)
	run._next_wave = 9999.0


func _check_models() -> void:
	var root_of: Node = KitPeople.MODELS.instantiate()
	var faults: PackedStringArray = []
	var names: Array = KitPeople.NODES.values() + ["PersonSpear"]
	for called: String in names:
		var node := root_of.get_node_or_null(called) as MeshInstance3D
		if node == null:
			faults.append("no %s" % called)
			continue
		var many: int = 0
		var parts: Dictionary[int, bool] = {}
		for i in node.mesh.get_surface_count():
			var arrays: Array = node.mesh.surface_get_arrays(i)
			many += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			for color: Color in arrays[Mesh.ARRAY_COLOR]:
				parts[roundi(FigureModel.PARTS - color.a * FigureModel.PARTS)] = true
		if many > MOST_TRIANGLES or parts.size() < 10 or not node.has_meta("extras"):
			faults.append("%s: %d triangles, %d parts" % [called, many, parts.size()])
	_check("Eight people, each with all its joints", faults.is_empty() and root_of.get_child_count() == names.size(), ", ".join(faults))
	root_of.free()


# --- The Lake -------------------------------------------------------------------------------

func _check_lake() -> void:
	await _begin(&"lake")
	var lake: KitLake = run.story.past
	var people: KitPeople = lake.people
	var pictures: FigurePictures = run.figures.pictures
	_check("Each of them comes in four dyes", KitPeople.NODES.keys().all(func(sort: StringName) -> bool:
		return range(KitPeople.DYES.size()).all(func(i: int) -> bool: return pictures.find_figure(KitPeople._name(sort, i)) >= 0)), "")
	for sort: StringName in run.figures.people_poses:
		if run.figures.people_poses[sort].size() != KitPeople.RUNS + KitPeople.BEATS:
			_check("Poses for %s" % sort, false, "%d" % run.figures.people_poses[sort].size())
	# With his back to the lake he sees the huts.
	taln.global_position = Vector3(0.0, 0.05, -11.0)
	camera.turn(PI, 0.0)
	await _seconds(1.5)
	var shown: int = 0
	var in_sight: int = 0
	for i in lake.folk.size():
		if pictures.in_sight(lake.folk[i].at):
			in_sight += 1
			if people.pose_now(i) >= 0:
				shown += 1
	_check("Everybody he sees has a picture", in_sight > 0 and shown == in_sight, "%d of %d" % [shown, in_sight])
	_check("Everybody at home stands or talks", range(lake.folk.size()).all(func(i: int) -> bool: return people.pose_now(i) < KitPeople.PICKS), "")

	# Many of them turned at once: only so many get a new picture.
	var before: Array[int] = []
	for i in lake.folk.size():
		before.append(people._asked[i])
	for one in lake.folk:
		one.turned += PI
	await process_frame
	await process_frame
	var changed: int = range(lake.folk.size()).filter(func(i: int) -> bool: return people._asked[i] != before[i]).size()
	_check("Only so many change in a frame", changed <= run.figures.tuning.people_a_frame * 3, "%d in up to three frames" % changed)
	await _seconds(0.5)
	var took: int = Time.get_ticks_usec()
	for i in 60:
		people._process(1.0 / 60.0)
	var each: float = (Time.get_ticks_usec() - took) / 60000.0
	_check("Seventy of them cost less than a millisecond", each < 1.0, "%.2f ms a frame" % each)

	# Out for fish: somebody walks, one with a basket has it on the head.
	var fisher: KitLake.Fisher = lake.folk[0]
	fisher.doing = KitLake.Doing.BACK
	fisher.at = Vector3(0.0, 0.0, -30.0)
	fisher.has_some = true
	lake.state = KitLake.At.OUT
	lake.left = 60.0
	lake._raid_left = 0.0
	taln.global_position = Vector3(3.0, 0.05, -20.0)
	await _seconds(0.8)
	_check("One who carries fish has a basket on the head", people._with[0] == &"basket" and people.sort_of(0) == &"fisher", "%s" % people._with[0])
	_check("They walk while they get on", people._choose(0) >= KitPeople.WALKS and people._choose(0) < KitPeople.RUNS, "%d" % people._choose(0))
	fisher.runs = true
	await _ticks(20)
	_check("And run when they are afraid", people._choose(0) >= KitPeople.RUNS, "%d" % people._choose(0))
	fisher.doing = KitLake.Doing.GONE
	await _ticks(3)
	_check("Whoever is gone isn't drawn", people._is_here[0] == 0 and people.pose_now(0) < 0, "")
	run.add_unit(&"guard", KitRun.GUARD, Vector3(4.0, 0.0, -12.0))
	var guards: Array = run.find_children("*", "KitUnit", true, false).filter(func(unit: KitUnit) -> bool: return unit.sort == &"guard")
	_check("Those who fight beside them have spears", not guards.is_empty() and pictures.get_height(pictures.find_figure(&"kit_guard")) > 2.0, "%.2f m" % pictures.get_height(pictures.find_figure(&"kit_guard")))


# --- The Ferry ------------------------------------------------------------------------------

func _check_ferry() -> void:
	await _begin(&"ferry")
	var ferry: KitFerry = run.story.past
	for i in 60 * 20:
		if ferry._goes.size() > 0:
			break
		await _ticks(1)
	var who: int = ferry._goes.keys()[0]
	var from: Vector3 = ferry._goes[who]
	await _ticks(30)
	_check("Who gets on walks down to the boat", ferry._goes.has(who) and ferry._goes[who].distance_to(KitFerry.DOCK) < from.distance_to(KitFerry.DOCK) and ferry.people._is_here[who] == 1,
			"%.1f m, then %.1f" % [from.distance_to(KitFerry.DOCK), ferry._goes.get(who, Vector3.ZERO).distance_to(KitFerry.DOCK)])
	for i in 60 * 20:
		if not ferry.is_here:
			break
		await _ticks(1)
	await _ticks(10)
	_check("They sit in it as it goes", ferry.riders.how_many() == ferry.station.boat_takes, "%d" % ferry.riders.how_many())
	ferry.left = ferry.station.boat_away * 0.3
	await _ticks(3)
	_check("And it comes back without them", ferry.riders.how_many() == 0, "%d" % ferry.riders.how_many())


# --- the town -------------------------------------------------------------------------------

func _check_town() -> void:
	await _begin(&"eleven")
	var storm: KitStorm = run.story.past
	storm.left = 9999.0
	var folk: KitTownsfolk = (run.get_node(^"KitWell") as KitWell).town.folk
	await _seconds(2.0)
	var out := func() -> int: return folk.people.how_many()
	_check("They are pictures too", folk.people.multimesh.use_custom_data, "")
	_check("People go about in the town", out.call() > KitTownsfolk.MANY * 0.6, "%d of %d out" % [out.call(), KitTownsfolk.MANY])
	var were: PackedVector3Array = []
	for one in folk.all:
		were.append(one.at)
	await _seconds(6.0)
	_check("They don't stand still for ever", range(folk.all.size()).filter(func(i: int) -> bool: return were[i].distance_to(folk.all[i].at) > 0.5).size() > 5, "")
	_check("Nobody walks through the wall", folk.all.all(func(one: KitTownsfolk.One) -> bool: return absf(one.at.z + 2.3) > 1.0 or absf(one.at.x) < 2.0), "")
	var one_of_them: int = swarm.spawn(run.brute, Vector3(0.0, 0.0, -20.0), 50.0, 1.0)
	await _seconds(0.5)
	_check("With one of the enemies near they are afraid", folk.is_afraid and one_of_them >= 0, "")
	await _seconds(4.5)
	_check("And run in", out.call() == 0, "%d out" % out.call())
	_quiet(taln.home)
	await _seconds(KitTownsfolk.QUIET + 11.0)
	_check("They come out again when it has been quiet", out.call() > KitTownsfolk.MANY * 0.5, "%d out" % out.call())
	storm.left = 0.1
	await _seconds(0.6)
	_check("A storm drives them in too", folk.is_afraid, "")
	run.well_health = run.tuning.well_health * 0.5
	_check("There are fewer with half of the town gone", folk.how_many() == KitTownsfolk.MANY / 2, "%d" % folk.how_many())


# --- Braize ---------------------------------------------------------------------------------

func _check_braize() -> void:
	scene = RUN
	await _fresh()
	_check("None of them on Braize", run.figures.pictures.find_figure(&"kit_person_robe_0") < 0 and run.figures.people_poses.is_empty() and (run.get_node(^"KitWell") as KitWell).town == null, "")
	_check("The Well's guards are stone there", run.figures.pictures.get_height(run.figures.pictures.find_figure(&"kit_guard")) < 2.0, "")
