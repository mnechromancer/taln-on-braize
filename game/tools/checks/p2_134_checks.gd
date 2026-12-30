extends "res://tools/checks/p2_41_base.gd"
## P2-134's checks (spec v2.48): what blows take off Taln, what lies around then,
## that he is whole when he comes back, and where it goes along with him.
##
## Run: godot --headless --fixed-fps 60 --path game --script res://tools/checks/p2_134_checks.gd

var wear: KitWear
## The pools somebody said something out of.
var said: Array[StringName] = []


func _run() -> void:
	KitWear.tuning.on = true
	_check_model()
	await _check_comes_off()
	await _check_whole_again()
	await _check_say()
	await _check_way()
	await _check_roshar()
	await _check_off()


func _begin(station: StringName = &"") -> void:
	if station == &"":
		await _fresh(&"meteor")
	else:
		await _at(station)
	wear = run.wear


func _at(id: StringName) -> void:
	meta.wipe()
	var tuning: KitStoryTuning = load("res://data/tuning/kits/kit_story_tuning.tres")
	var station: KitStation = tuning.station(id)
	paused = false
	Engine.time_scale = 1.0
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
	Cycle.director().next_seed = 134
	await process_frame
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	said.clear()
	run.story.talk.began.connect(func(pool: StringName, _index: int) -> void: said.append(pool))
	run.story.begin(station)
	await _ticks(6)
	_quiet(taln.home)


## So much from the north, and then he has all his Health again.
func _strike(amount: float) -> void:
	var him: KitTaln = run.taln()
	him.health.refill()
	await _seconds(0.4)
	him.take_blow(amount, him.global_position + Vector3.FORWARD * 3.0)
	him.health.refill()


func _figure() -> int:
	return run.figures.card.figure


func _check_model() -> void:
	var model: Node3D = KitWear.MODELS.instantiate()
	var most: int = 0
	var bodies: bool = true
	for times in range(1, KitWear.tuning.after.size() + 1):
		for called: String in ["Worn%d" % times, "Gem%d" % times]:
			var node := model.get_node_or_null(called) as MeshInstance3D
			bodies = bodies and node != null and node.get_meta("extras", {}).has("joints")
			if node:
				most = maxi(most, node.mesh.get_faces().size() / 3)
		bodies = bodies and model.has_node("Off%da" % times)
	_check("Worn: a body with joints and something that comes off for each number of the tuning", bodies, "")
	_check("Worn: none of them over the budget", most > 500 and most < 20000, "%d triangles" % most)
	var whole: Node3D = (load("res://art/models/taln.glb") as PackedScene).instantiate()
	_check("Worn: the same joints as his own body, so every pose fits",
			str(model.get_node("Worn1").get_meta("extras").joints) == str(whole.get_node("Taln").get_meta("extras").joints), "")
	model.free()
	whole.free()


func _check_comes_off() -> void:
	await _begin()
	var steps: Array[int] = []
	wear.came_off.connect(func(step: int) -> void: steps.append(step))
	var first: float = wear.tuning.after[0]
	_check("Comes off: he begins whole", wear.step == 0 and _figure() == run.figures.pictures.find_figure(&"taln"), "")
	await _strike(first * 0.4)
	await _strike(first * 0.4)
	_check("Comes off: not before he has taken that much", steps.is_empty() and wear.lying.is_empty(), "%.0f of %.0f" % [wear.took, first])
	var at: Vector3 = run.taln().global_position
	await _strike(first * 0.3)
	_check("Comes off: then some of his plates do", steps == [1] and wear.lying.size() == 4, "%d pieces" % wear.lying.size())
	await _seconds(0.1)
	_check("Comes off: and he goes on in the first of the worn bodies", _figure() == run.figures.pictures.find_figure(&"taln_worn1") and _figure() >= 0, "")
	await _seconds(2.5)
	var low: float = INF
	var far: float = 0.0
	for piece: Dictionary in wear.lying:
		var node: MeshInstance3D = piece.node
		var middle: Vector3 = node.global_transform * node.mesh.get_aabb().get_center()
		low = minf(low, middle.y)
		far = maxf(far, Vector2(middle.x - at.x, middle.z - at.z).length())
	_check("Comes off: they lie on the ground beside him", low > -0.05 and low < 0.6 and far > 0.5 and far < 5.0,
			"%.2f m high, %.1f m off" % [low, far])
	_check("Comes off: nobody runs into them", wear.find_children("*", "CollisionObject3D", true, false).is_empty(), "")
	_check("Comes off: he has as much Health as before", is_equal_approx(run.taln().health.tuning.max_health, 100.0), "")
	while wear.took < wear.tuning.after[-1]:
		await _strike(60.0)
	_check("Comes off: again at the second number, and never more than there are bodies", steps == [1, 2], str(steps))
	await _strike(80.0)
	_check("Comes off: after the last nothing more does", wear.step == 2 and steps.size() == 2, "")
	wear.lying.all(func(piece: Dictionary) -> bool:
		piece.left = 0.05
		return true)
	await _seconds(0.3)
	_check("Comes off: what lies there goes after a while", wear.lying.is_empty() and wear.get_child_count() == 0, "%d left" % wear.get_child_count())


func _check_whole_again() -> void:
	await _begin()
	while wear.took < wear.tuning.after[-1]:
		await _strike(60.0)
	var him: KitTaln = run.taln()
	him.take_blow(1000.0, him.global_position + Vector3.FORWARD)
	_check("Whole: he goes down in what he has", him.state == KitTaln.State.DOWN and wear.step == 2, "")
	await _seconds(him.body.down_seconds + 0.4)
	_check("Whole: when he comes back he has all of it on", him.is_up() and wear.step == 0 and wear.took == 0.0 and _figure() == run.figures.pictures.find_figure(&"taln"),
			"step %d, %.0f taken" % [wear.step, wear.took])
	await _seconds(him.body.back_safe_time)
	await _strike(wear.tuning.after[0] * 0.8)
	_check("Whole: and it is counted from there", wear.step == 0 and wear.took > wear.tuning.after[0] * 0.7, "%.0f" % wear.took)


func _check_say() -> void:
	await _begin(&"shelf")
	var talk: KitTalk = run.story.talk
	_check("Said: there are lines for each time and for when he is whole", [&"wear.1", &"wear.2", &"wear.whole"].all(func(pool: StringName) -> bool: return KitTalkText.pieces(pool).size() > 2), "")
	await _seconds(0.2)
	talk.stop()
	talk._due.clear()
	talk._since_remark = 999.0
	talk._since_call = 999.0
	while wear.step < 1:
		await _strike(60.0)
	await _seconds(4.0)
	_check("Said: one of them says something about it", &"wear.1" in said, str(said))


func _check_way() -> void:
	var state := KitMarch.State.new()
	state.took = 130.0
	var kept: KitMarch.State = KitMarch.State.from_save(state.to_save())
	_check("The whole way: what he has taken goes along to the next place", is_equal_approx(kept.took, 130.0), "%.0f" % kept.took)
	await _begin()
	wear.put_on(130.0)
	_check("The whole way: he arrives there as he left", wear.step == 1 and _figure() == run.figures.pictures.find_figure(&"taln_worn1") and wear.lying.is_empty(), "")


func _check_roshar() -> void:
	await _begin(&"eleven")
	for i in 4:
		await _strike(80.0)
	_check("Roshar: he has another body there, and it stays whole", not wear.is_on() and wear.step == 0 and wear.lying.is_empty(), "")


func _check_off() -> void:
	KitWear.tuning.on = false
	await _begin()
	for i in 5:
		await _strike(80.0)
	_check("Off: he looks the same however long he is at it", wear.step == 0 and wear.lying.is_empty() and run.figures.pictures.find_figure(&"taln_worn1") < 0, "")
	KitWear.tuning.on = true
