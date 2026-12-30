extends "res://tools/checks/p2_41_base.gd"
## P2-91 checks: the Fortress whose nine stones go round it, on the four-kit run
## (spec v2.05). Which roads have one, its body, how the nine go round and speed
## up, him in their way, between them and over them, in and out as marked, a wall,
## a tower and his giant that jam them, him thrown into one, shots, its own people,
## what he is told, how it falls.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_91_checks.gd

const THREE := "res://scenes/kit_run_three.tscn"
const FIELD := "res://scenes/kit_run_field.tscn"
## Each map, and which of its roads have one.
const WHERE: Dictionary[StringName, Array] = {
	&"two": [], &"three": [1], &"stones": [], &"view": [], &"gaps": [0], &"field": [0], &"gates": [], &"descent": [], &"stair": [], &"count": [1]}
const BUDGET := 4000

var wheel: KitWheel
var fortress: KitFoeStone
var middle: Vector3
var tuning: KitWheelTuning


func _run() -> void:
	_check_where()
	scene = THREE
	await _open_it()
	_check_body()
	await _check_round()
	await _check_in_their_way()
	await _check_out()
	await _check_in()
	await _check_nobody()
	await _check_wall()
	await _check_tower_and_giant()
	await _check_knock()
	await _check_shots()
	await _check_its_own()
	await _check_put_away()
	await _check_words()
	await _check_falls()
	print("\nMANUAL  The nine going round, in and out, seen from between them, from outside and from above, and the marks on the ground.")


func _open_it() -> void:
	await _fresh()
	wheel = run.wheels[0]
	fortress = wheel.stone
	middle = fortress.global_position
	tuning = KitWheel.tuning
	_wait_for_him()


## Everybody gone, the nine where they begin, and nothing marked for a long time.
func _wait_for_him(at: Vector3 = Vector3(0.0, 0.0, 30.0)) -> void:
	_quiet(middle + at)
	for one in run.wheels:
		one.reset()
		one.left = 1.0e9
	fortress.hp = fortress.max_hp
	run.earth().stone = run.earth().tuning.stone_most


func _until_step(step: int, most: float) -> bool:
	var ticks: int = 0
	while wheel.step != step and ticks < most * 60.0:
		await physics_frame
		ticks += 1
	return wheel.step == step


func _is_out() -> bool:
	return Vector2(taln.global_position.x - middle.x, taln.global_position.z - middle.z).length() > tuning.ring + 0.5


func _is_marked() -> bool:
	return run.fx._wheels.has(fortress) and run.fx._wheels[fortress].visible


## A place on the ring that one of them comes to in so many seconds, and the way out from the middle there.
func _ahead_of(which: int, seconds: float) -> Vector3:
	return Basis(Vector3.UP, wheel.pace() * wheel.way * seconds) * wheel.way_of(which)


func _check_where() -> void:
	var ok: bool = true
	var said: String = ""
	for map in WHERE:
		var with_it: Array = []
		var roads: Array[KitRoad] = KitMapLayout.of(map).roads
		for i in roads.size():
			if roads[i].fort == KitFoeStone.WHEEL:
				with_it.append(i)
		if with_it != WHERE[map]:
			ok = false
			said += "%s %s " % [map, with_it]
	_check("Where: the maps that are to have one have it, his first one and those on Roshar don't", ok
			and [&"eleven", &"night", &"ferry", &"pass", &"lake"].all(func(map: StringName) -> bool:
				return KitMapLayout.of(map).roads.all(func(road: KitRoad) -> bool: return road.fort != KitFoeStone.WHEEL)), said)


func _check_body() -> void:
	var body: KitRound = fortress.fort as KitRound
	_check("Where: only the one on the middle road, and it has its own picture", run.wheels.size() == 1 and fortress.wheel == wheel and fortress.icon() == &"fortress_round" and KitIcons.has(fortress.icon())
			and run.outposts.filter(func(one: KitFoeStone) -> bool: return one.icon() == &"fortress").size() == 2, "")
	var triangles: int = 0
	for part: MeshInstance3D in body.parts.values():
		for i in part.mesh.get_surface_count():
			triangles += (part.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var nine: bool = range(1, 10).all(func(i: int) -> bool: return body.parts.has(StringName("Stone%d" % i)))
	_check("Body: nine stones, a heart and three claws, within its budget", nine and body.parts.has(&"Heart") and KitRound.CLAWS.all(func(claw: StringName) -> bool: return body.parts.has(claw)) and triangles < BUDGET, "%d triangles" % triangles)
	_check("Body: three eyes", fortress.eyes.size() == KitRound.EYES.size(), "%d" % fortress.eyes.size())
	var own: bool = range(1, 10).all(func(i: int) -> bool:
		var part: MeshInstance3D = body.parts[StringName("Stone%d" % i)]
		return range(part.mesh.get_surface_count()).any(func(k: int) -> bool: return part.get_surface_override_material(k) == body.ring_look))
	_check("Body: one between the camera and him is cut down to its point, its heart isn't", own and float(body.ring_look.get_shader_parameter("raised_by_him")) > 0.0 and not body.stone_look.get_shader_parameter("raised_by_him"), "")


func _check_round() -> void:
	_wait_for_him()
	var from: float = wheel.turn
	await _seconds(1.0)
	var whole: float = absf(angle_difference(from, wheel.turn))
	_check("Round: they go round, and the body with them", absf(whole - tuning.slow) < 0.02 and (fortress.fort.parts[&"Stone1"].global_position - middle).slide(Vector3.UP).angle_to(wheel.way_of(0)) < 0.05, "%.2f rad a second" % whole)
	for i in 6:
		fortress.hurt(fortress.max_hp / KitFoeStone.NINE + 0.5, middle)
		await _ticks(2)
	from = wheel.turn
	await _seconds(1.0)
	var fewer: float = absf(angle_difference(from, wheel.turn))
	_check("Round: with six of them gone the three go faster", fewer > whole * 1.5 and fortress.nine.count(true) == 3, "%.2f rad a second" % fewer)
	var gone: int = fortress.nine.find(false)
	taln.reset_body(middle + _ahead_of(gone, 0.0) * tuning.ring)
	var had: float = taln.health.current
	await _ticks(10)
	_check("Round: where one is gone nothing strikes him", wheel.over_him == 0 and taln.health.current >= had, "")
	# A whole one again.
	await _open_it()


func _check_in_their_way() -> void:
	_wait_for_him()
	taln.reset_body(middle + _ahead_of(0, 1.0) * tuning.ring)
	var had: float = taln.health.current
	await _seconds(0.2)
	_check("In their way: not before it is there", wheel.over_him == 0, "")
	await _seconds(0.6)
	_check("In their way: it strikes him once and throws him off, further out", wheel.over_him == 1 and absf(had - taln.health.current - tuning.damage) < 1.5 and _is_out(), "%.0f Health" % (had - taln.health.current))
	await _until_down()
	_wait_for_him()
	taln.reset_body(middle + _ahead_of(0, 0.0) * 4.4)
	await _seconds(3.0)
	_check("In their way: between them and the heart nothing touches him", wheel.over_him == 0, "")
	_wait_for_him()
	for i in 90:
		taln.reset_body(middle + _ahead_of(0, 0.0) * tuning.ring + Vector3.UP * (tuning.high + 1.0))
		await physics_frame
	_check("In their way: nor over them", wheel.over_him == 0, "")


func _marks_for(at: Vector3) -> void:
	_wait_for_him(at)
	wheel.left = 0.0
	await _until_step(KitWheel.MARKS, 1.0)
	await _ticks(2)


func _check_out() -> void:
	await _marks_for(Vector3(0.0, 0.0, 9.0))
	_check("Out: with him round it they are about to fly out", wheel.step == KitWheel.MARKS and not wheel.goes_in and _is_marked(), "")
	_check("Out: from there to there is one to be out of", run.clear_of_marks(taln.global_position, 0.0) != null and run.clear_of_marks(middle + Vector3(0.0, 0.0, tuning.out_to + 1.0), 0.0) == null
			and run.clear_of_marks(middle + Vector3(0.0, 0.0, 4.0), 0.0) == null, "")
	var way_in: Vector3 = run.clear_of_marks(middle + Vector3(0.0, 0.0, 6.2), 0.0)
	var way_out: Vector3 = run.clear_of_marks(middle + Vector3(0.0, 0.0, 10.5), 0.0)
	_check("Out: whoever is near it is told in, whoever is far out", way_in.distance_to(middle) < tuning.out_from and way_out.distance_to(middle) > tuning.out_to, "%.1f m and %.1f m" % [way_in.distance_to(middle), way_out.distance_to(middle)])
	var had: float = taln.health.current
	await _until_step(KitWheel.STANDS, 3.0)
	await _ticks(2)
	_check("Out: it costs him Health and throws him out", absf(had - taln.health.current - tuning.strikes) < 1.5 and taln.state == KitTaln.State.AIR and taln.velocity.z > 4.0, "%.0f Health" % (had - taln.health.current))
	await _seconds(0.4)
	_check("Out: they stand far out, every eye open, the mark gone", absf(wheel.ring - tuning.flown) < 0.1 and fortress.open_left.all(func(left: float) -> bool: return left > 0.5) and not _is_marked(), "%.1f m" % wheel.ring)
	await _until_step(KitWheel.TURNS, 4.0)
	_check("Out: on their way back they go over everybody", wheel.comes_back(), "")
	await _seconds((tuning.flown - tuning.ring) / tuning.comes_back + 0.6)
	_check("Out: and go round where they did", not wheel.comes_back() and absf(wheel.ring - tuning.ring) < 0.16 and wheel.ups[0] < 0.1, "%.1f m" % wheel.ring)
	# Between them meanwhile.
	await _marks_for(Vector3(0.0, 0.0, 9.0))
	taln.reset_body(middle + Vector3(0.0, 0.0, 4.2))
	had = taln.health.current
	await _until_step(KitWheel.STANDS, 3.0)
	await _seconds(0.5)
	_check("Out: he stood in between, and has it to himself", taln.health.current >= had and wheel.over_him == 0 and fortress.gap_to(taln.global_position) < 4.0, "")


func _check_in() -> void:
	await _marks_for(Vector3(0.0, 0.0, 4.2))
	_check("In: with him in between they are about to close in", wheel.step == KitWheel.MARKS and wheel.goes_in, "")
	var out: Vector3 = run.clear_of_marks(taln.global_position, 0.0)
	_check("In: he is told out, past them", out.distance_to(middle) > tuning.in_reach and run.clear_of_marks(middle + Vector3(0.0, 0.0, tuning.in_reach + 0.5), 0.0) == null, "%.1f m" % out.distance_to(middle))
	var had: float = taln.health.current
	await _until_step(KitWheel.STANDS, 3.0)
	await _ticks(2)
	_check("In: it costs him Health and throws him out of there", absf(had - taln.health.current - tuning.strikes) < 1.5 and taln.velocity.z > 4.0, "%.0f Health" % (had - taln.health.current))
	await _until_down()
	await _marks_for(Vector3(0.0, 0.0, 4.2))
	taln.reset_body(middle + Vector3(0.0, 0.0, 9.0))
	had = taln.health.current
	await _until_step(KitWheel.STANDS, 3.0)
	await _seconds(0.3)
	_check("In: from outside he sees them shut, with every eye open", taln.health.current >= had and absf(wheel.ring - tuning.closed) < 0.1 and fortress.open_left.all(func(left: float) -> bool: return left > 0.5), "%.1f m" % wheel.ring)
	var hp: float = fortress.hp
	fortress.hurt(20.0, middle)
	_check("In: a hit counts for itself then", absf(hp - fortress.hp - 20.0) < 0.1, "%.0f" % (hp - fortress.hp))


func _check_nobody() -> void:
	_wait_for_him()
	wheel.left = 0.0
	await _seconds(3.0)
	_check("With nobody near it marks nothing", wheel.step == KitWheel.TURNS and wheel.runs == 0, "")


func _check_wall() -> void:
	_wait_for_him(Vector3(0.0, 0.0, 14.0))
	var out: Vector3 = _ahead_of(0, 1.6)
	var hp: float = fortress.hp
	var wall: KitWall = run.earth().raise_wall(run.earth().across(middle + out * tuning.ring, KitTaln.bearing_of(out) + PI * 0.5, 3))
	var way: float = wheel.way
	await _until_step(KitWheel.STUCK, 4.0)
	_check("A wall in their way: they are stuck on it", wheel.step == KitWheel.STUCK and wheel.stucks.get(KitWheel.WALL, 0) == 1 and wheel.pace() == 0.0, "")
	_check("A wall in their way: it costs the Fortress Health, and every eye is open", hp - fortress.hp >= tuning.wall_damage - 0.1 and fortress.open_left.all(func(left: float) -> bool: return left > tuning.stuck - 0.5), "%.0f" % (hp - fortress.hp))
	hp = fortress.hp
	await _ticks(2)
	fortress.hurt(20.0, middle)
	_check("A wall in their way: a hit counts for more", absf(hp - fortress.hp - 20.0 * tuning.takes) < 0.1, "%.0f" % (hp - fortress.hp))
	var ticks: int = 0
	while wheel.step == KitWheel.STUCK and ticks < 900:
		await physics_frame
		ticks += 1
	_check("A wall in their way: then they break it and go the other way", absf(ticks / 60.0 - tuning.stuck) < 0.2 and wheel.way == -way
			and wall.blocks.all(func(block: Variant) -> bool: return not is_instance_valid(block) or (block as KitBlock)._gone), "%.1f s" % (ticks / 60.0))
	out = _ahead_of(0, 1.2)
	run.earth().raise_wall(run.earth().across(middle + out * tuning.ring, KitTaln.bearing_of(out) + PI * 0.5, 3))
	await _seconds(3.0)
	_check("A wall in their way: not the next one at once, that one just breaks", wheel.stucks.get(KitWheel.WALL, 0) == 1 and wheel.step == KitWheel.TURNS, "")
	# Taken away, nothing keeps them.
	_wait_for_him(Vector3(0.0, 0.0, 14.0))
	out = _ahead_of(0, 1.6)
	wall = run.earth().raise_wall(run.earth().across(middle + out * tuning.ring, KitTaln.bearing_of(out) + PI * 0.5, 3))
	await _until_step(KitWheel.STUCK, 4.0)
	run.earth().sink(wall)
	await _seconds(0.5)
	_check("A wall in their way: gone, they are free", wheel.step == KitWheel.TURNS, "")


func _check_tower_and_giant() -> void:
	_wait_for_him(Vector3(0.0, 0.0, 14.0))
	var giant: KitUnit = run.summon()._stand(KitWheel.GIANT, middle + _ahead_of(0, 1.6) * tuning.ring)
	giant.set_physics_process(false)
	var had: float = giant.hp
	await _until_step(KitWheel.STUCK, 5.0)
	_check("His giant: they are stuck on it for a while, and it pays for that", wheel.stucks.get(KitWheel.GIANT, 0) == 1 and wheel.left > tuning.stuck_giant - 0.3 and absf(had - giant.hp - tuning.giant_pays) < 1.0, "%.0f of its Health" % (had - giant.hp))
	_wait_for_him(Vector3(0.0, 0.0, 14.0))
	var soldier: KitUnit = run.add_unit(&"warden", EarthKit.WARDEN, middle + _ahead_of(0, 1.0) * tuning.ring)
	soldier.set_physics_process(false)
	had = soldier.hp
	await _seconds(1.4)
	_check("A soldier: struck once and out of their way", wheel.step == KitWheel.TURNS and (not is_instance_valid(soldier) or absf(had - soldier.hp - tuning.ally_damage) < 0.6), "%d, %.0f" % [wheel.step, had - soldier.hp if is_instance_valid(soldier) else 0.0])


func _check_knock() -> void:
	_wait_for_him(Vector3(0.0, 0.0, 14.0))
	var way: float = wheel.way
	var hp: float = fortress.hp
	var out: Vector3 = _ahead_of(0, 0.15)
	# Against the way they go.
	var into: Vector3 = Vector3.UP.cross(out) * -way
	taln.reset_body(middle + out * tuning.ring - into * 3.5 + Vector3.UP * 1.5)
	run.meteor().thrown = true
	var had: float = taln.health.current
	taln.launch(into * 24.0 + Vector3.UP * 1.0)
	await _ticks(14)
	_check("Thrown into one: it costs the Fortress, not him, and they go the other way", fortress.hp < hp and taln.health.current >= had and wheel.way == -way and wheel.over_him == 0, "%.0f" % (hp - fortress.hp))
	await _until_down()


func _check_shots() -> void:
	_wait_for_him(Vector3(0.0, 0.0, 14.0))
	var one: Vector3 = wheel.way_of(0)
	var from: Vector3 = middle + one * 14.0 + Vector3.UP * 1.5
	var met: Dictionary = run.ring_hit(from, -one, 14.0)
	_check("A shot: one of them stops it, on their side of the ring", not met.is_empty() and met.stone == fortress and absf(met.along - (14.0 - tuning.ring - tuning.wide)) < 0.4, "%.1f m" % float(met.get("along", 0.0)))
	var between: Vector3 = Basis(Vector3.UP, PI / KitFoeStone.NINE) * one
	_check("A shot: between two of them, and over them, it goes through", run.ring_hit(middle + between * 14.0 + Vector3.UP * 1.5, -between, 14.0).is_empty()
			and run.ring_hit(from + Vector3.UP * tuning.high, -one, 14.0).is_empty(), "")
	taln.reset_body(middle + one * 14.0)
	run.take_kit(run.plague())
	await _ticks(2)
	one = wheel.way_of(0)
	taln.reset_body(middle + one * 14.0)
	_look_at(middle + one * tuning.ring + Vector3.UP * 2.0)
	await _ticks(2)
	var hp: float = fortress.hp
	await _tap(Kit.LEFT)
	await _ticks(40)
	_check("A shot: his thorn into one of them counts on the Fortress", fortress.hp < hp, "%.0f" % (hp - fortress.hp))
	run.take_kit(run.meteor())


func _check_its_own() -> void:
	_wait_for_him(Vector3(0.0, 0.0, 14.0))
	var slot: int = _put(run.walker, middle + _ahead_of(0, 1.2) * tuning.ring)
	var had: float = swarm.get_enemy_hp(slot)
	var most: float = 0.0
	for i in 90:
		await physics_frame
		most = maxf(most, wheel.ups[0])
	_check("Its own people: they go up for them", most > tuning.lets_through - 0.1 and swarm.get_enemy_hp(slot) == had, "%.1f m" % most)
	_wait_for_him(Vector3(0.0, 0.0, 14.0))
	# With one of them under it he can go through as well.
	_put(run.walker, middle + _ahead_of(0, 0.8) * tuning.ring)
	taln.reset_body(middle + _ahead_of(0, 0.8) * (tuning.ring - 0.8))
	await _seconds(1.2)
	_check("Its own people: he goes through with them", wheel.over_him == 0, "")


func _check_put_away() -> void:
	await _marks_for(Vector3(0.0, 0.0, 9.0))
	taln.health.set_invulnerable(&"check", true)
	var hound: KitUnit = run.summon()._stand(&"hound", middle + Vector3(8.5, 0.0, 0.0))
	run.summon().auto_on = true
	await _seconds(tuning.warns - 0.1)
	_check("Put away: his army gets out of what is marked by itself", is_instance_valid(hound) and wheel.clear_of(hound.global_position, 0.0) == null, "")
	run.summon().auto_on = false
	taln.health.set_invulnerable(&"check", false)


func _check_words() -> void:
	run._wheel_told.clear()
	var told: Array[String] = []
	run.said.connect(func(text: String) -> void: told.append(text))
	await _marks_for(Vector3(0.0, 0.0, 9.0))
	await _marks_for(Vector3(0.0, 0.0, 9.0))
	await _marks_for(Vector3(0.0, 0.0, 9.0))
	await _marks_for(Vector3(0.0, 0.0, 4.2))
	_check("Words: he is told out twice and in once so far", told.count(KitText.WHEEL[&"out"]) == 2 and told.count(KitText.WHEEL[&"in"]) == 1, str(told))
	told.clear()
	_wait_for_him(Vector3(0.0, 0.0, 60.0))
	var giant: KitUnit = run.summon()._stand(KitWheel.GIANT, middle + _ahead_of(0, 1.0) * tuning.ring)
	giant.set_physics_process(false)
	await _until_step(KitWheel.STUCK, 5.0)
	_check("Words: not from the other end of the road", wheel.step == KitWheel.STUCK and not told.has(KitText.WHEEL[&"stuck"]), str(told))


func _check_falls() -> void:
	await _marks_for(Vector3(0.0, 0.0, 9.0))
	var settled: Array[String] = []
	run.settled.connect(func(text: String) -> void: settled.append(text))
	fortress.hurt(1.0e9, middle)
	await _ticks(3)
	_check("It falls: what it warned of goes from the screen", settled.has(KitText.WHEEL[&"in"]) and settled.has(KitText.WHEEL[&"out"]), str(settled))
	_check("It falls: no mark, nobody is struck, and all of it comes down", fortress.is_down and not _is_marked() and run.clear_of_marks(middle + Vector3(0.0, 0.0, 9.0), 0.0) == null
			and run.ring_hit(middle + Vector3(0.0, 1.5, 14.0), Vector3.FORWARD, 14.0).is_empty(), "")
	var had: float = taln.health.current
	taln.reset_body(middle + _ahead_of(0, 0.5) * tuning.ring)
	await _seconds(2.0)
	_check("It falls: nothing goes round there any more", wheel.over_him == 0 and taln.health.current >= had, "")
	# Another run on another map: only its own.
	scene = FIELD
	await _fresh(&"summon")
	_check("Another map: its only Fortress is one", run.wheels.size() == 1 and run.outposts.size() == 1, "")
