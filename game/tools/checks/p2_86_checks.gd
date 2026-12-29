extends "res://tools/checks/p2_41_base.gd"
## P2-86 checks: the Thunderclast that comes up out of the ground, on the four-kit
## run (spec v2.00). Where it is and its body, into the ground and after him, the
## ring that stays, him in it and out of it, how long it is stuck and what a hit
## counts for then, what is hard in there (a wall, a tower, a pillar, his giant),
## breaking it open from below and from above, him under the ground with it, its own
## and his army in the ring, what the kits he has put away do, its way to the Well.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_86_checks.gd

const STAIR := "res://scenes/kit_run_stair.tscn"
const STORY: KitStoryTuning = preload("res://data/tuning/kits/kit_story_tuning.tres")
const BUDGET := 6500

var grip: KitGrip
var breaker: KitFoeStone
var home: Vector3
var tuning: KitGripTuning


func _run() -> void:
	await _check_where()
	await _check_words()
	scene = STAIR
	await _open_it()
	_check_body()
	await _check_under()
	await _check_ring()
	await _check_in_it()
	await _check_from_below()
	await _check_from_above()
	await _check_down_there()
	await _check_wall()
	await _check_pillar()
	await _check_giant()
	await _check_others()
	await _check_put_away()
	await _check_home()
	await _check_way()
	await _check_end()
	print("\nMANUAL  How it stands there and drums, goes down, comes up round somebody and lies open, and the ring on the ground from every view, under the map too.")


## A new run on the stair, every Fortress down and nobody else there.
func _open_it(first: StringName = &"meteor") -> void:
	await _fresh(first)
	grip = run.habit as KitGrip
	breaker = run.breaker
	tuning = KitGrip.tuning
	home = breaker.global_position
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	await _ticks(4)
	_quiet(home + Vector3(0.0, 0.0, 60.0))


func body() -> KitGrasp:
	return breaker.clast as KitGrasp


## It stands at home and is about to pick somebody, and he stands there.
func _goes_for(at: Vector3) -> void:
	_quiet(at)
	grip.reset()
	breaker.hp = breaker.max_hp
	grip.left = 0.0
	await _until_step(KitHabit.MARKS, 2.0)


func _until_step(step: int, most: float) -> bool:
	var ticks: int = 0
	while grip.step != step and ticks < most * 60.0:
		await physics_frame
		ticks += 1
	return grip.step == step


func _until_set() -> void:
	var ticks: int = 0
	while not grip.is_set() and ticks < 400:
		await physics_frame
		ticks += 1


func _gap() -> float:
	return Vector2(taln.global_position.x - breaker.global_position.x, taln.global_position.z - breaker.global_position.z).length()


func _check_where() -> void:
	await _fresh()
	_check("Where: the first map has the one that throws", run.habit == null and run.breaker.kind == &"", "")
	var size := Vector2(run.breaker.radius, run.breaker.height)
	run.breaker.be(KitClast.HAND)
	var hand := Vector2(run.breaker.radius, run.breaker.height)
	run.breaker.be(KitClast.RAM)
	var ram := Vector2(run.breaker.radius, run.breaker.height)
	run.breaker.be(&"")
	_check("Where: three bodies, each its own size, and the first gets its own back", hand != size and ram != hand and Vector2(run.breaker.radius, run.breaker.height) == size
			and not run.breaker.clast is KitGrasp, "%s, %s, %s" % [size, ram, hand])
	var with_it: Array[StringName] = []
	for station in STORY.stations:
		if (station.clast if station.clast != &"" else KitMapLayout.of(station.map).clast) == KitClast.HAND:
			with_it.append(station.id)
	_check("Where: Ninefold Descent and The Unlettered Stair have it", with_it == ([&"descent", &"stair"] as Array[StringName]), str(with_it))
	scene = KitMapLayout.scene_of(&"descent")
	await _fresh()
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(STORY.station(&"descent"))
	await _ticks(4)
	_check("Where: at Ninefold Descent it is there", run.habit is KitGrip and run.breaker.clast is KitGrasp, "")
	run.breaker_walks = false


## What he is told, at Ninefold Descent: once each, and by its own names.
func _check_words() -> void:
	grip = run.habit as KitGrip
	breaker = run.breaker
	tuning = KitGrip.tuning
	home = breaker.global_position
	var told: Array[String] = []
	run.said.connect(func(text: String) -> void: told.append(text))
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	await _ticks(4)
	var called: Array[StringName] = []
	called.append(run.story.talk.about_it(&"opens"))
	called.append_array(run.story.talk._due.map(func(one: Dictionary) -> StringName: return one.name))
	_check("Words: Toa'uma says what stands there, not what he says about the others", called.has(&"bark.hand_opens") and not called.has(&"bark.opens"), str(called))
	_check("Words: its own picture by its bar and over its place", breaker.icon() == &"thunderclast_grips" and KitIcons.has(breaker.icon()), "")
	for what: StringName in [&"opens", &"rises", &"runs", &"stuck", &"met"]:
		_check("Words: they have something to say when: %s" % what, KitTalkText.pieces(run.story.talk.about_it(what)).size() >= 3, "%d" % KitTalkText.pieces(run.story.talk.about_it(what)).size())
	for turn in 3:
		await _goes_for(home + Vector3(0.0, 0.0, 16.0))
		await _until_set()
		taln.reset_body(home + Vector3(16.0, 0.0, 4.0))
		await _until_step(KitHabit.STUCK, 4.0)
		await _until_step(KitHabit.WAITS, 6.0)
		grip.runs = turn + 1
	var words: Dictionary = KitText.HABITS[&"hand"]
	for when: StringName in [&"marks", &"stuck"]:
		_check("Words: he is told once: %s" % words[when], told.count(words[when]) >= 1, "%d times" % told.count(words[when]))
	_check("Words: no key by its name", not (words.again as String).contains("Ctrl") and KitText.with_buttons(words.again) != words.again, KitText.with_buttons(words.again))
	run.say(words.again)
	var hud: KitHud = run.get_node(^"KitHud")
	_check("Words: the screen names the button there", hud._line.text == KitText.with_buttons(words.again) and not hud._line.text.contains("{"), hud._line.text)


func _check_body() -> void:
	var triangles: int = 0
	var names: Array[StringName] = []
	for part: MeshInstance3D in body().parts.values():
		for i in part.mesh.get_surface_count():
			var kind := StringName(part.mesh.surface_get_material(i).resource_name)
			if not names.has(kind):
				names.append(kind)
			triangles += (part.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var fingers: bool = range(9).all(func(i: int) -> bool:
		return ["Root", "Mid", "Tip"].all(func(part: String) -> bool: return body().parts.has(StringName("%s%d" % [part, i]))))
	_check("Body: nine fingers of three stones, and a palm", fingers and body().parts.size() == 28, "%d parts" % body().parts.size())
	_check("Body: within its budget, of the same two stones", triangles < BUDGET and names.size() == 2 and names.has(&"Clast_Stone") and names.has(&"Clast_Crack"), "%d triangles" % triangles)
	_check("Body: as many eyes as it is to have, each on a part of it", body().eyes.size() == breaker.eyes.size() and body().tuning.eyes.size() == breaker.eyes.size()
			and body().tuning.eyes_on.all(func(on: StringName) -> bool: return body().parts.has(on)), "")


## How high the highest and how far out the farthest of its tips are.
func _tips() -> Vector2:
	var high: float = -INF
	var far: float = 0.0
	for i in 9:
		var at: Vector3 = body().parts[StringName("Tip%d" % i)].global_transform * Vector3(0.0, 2.4, 0.0) - breaker.global_position
		high = maxf(high, at.y)
		far = maxf(far, Vector2(at.x, at.z).length())
	return Vector2(high, far)


func _check_under() -> void:
	breaker.is_shut = true
	grip.left = 0.0
	taln.reset_body(home + Vector3(0.0, 0.0, 16.0))
	await _seconds(1.0)
	_check("Under: while it is shut it does nothing", grip.step == KitHabit.WAITS and grip.runs == 0, "")
	breaker.is_shut = false
	breaker.clast.is_up = true
	_quiet(home + Vector3(0.0, 0.0, 16.0))
	grip.reset()
	await _seconds(1.5)
	var stood: Vector2 = _tips()
	_check("Under: it stands open and can be hurt", stood.x > 6.0 and breaker.hurt(1.0, home) and run.foe_stones().has(breaker), "%.1f m high" % stood.x)
	grip.left = 0.0
	await _until_step(KitHabit.MARKS, 2.0)
	var went_down: Vector2 = _tips()
	_check("Under: then it goes into the ground", breaker.is_under and went_down.x < 2.5, "%.1f m of it out" % went_down.x)
	_check("Under: nothing hurts it there, and nobody goes for it", not breaker.hurt(50.0, home) and not run.foe_stones().has(breaker) and run.goal_stone() == breaker, "")
	_check("Under: nothing stands in the way there", not breaker.is_solid(), "")
	await _ticks(10)
	_check("Under: it comes after him, no ring that stays yet", _gap() < 16.0 and not grip.is_set() and run.fx._grip.visible, "%.0f m off" % _gap())
	var at: Vector3 = breaker.global_position
	await _ticks(30)
	_check("Under: as fast as it says", absf(breaker.global_position.distance_to(at) - tuning.pace * 0.5) < 1.0 or grip.is_set(), "%.1f m in half a second" % breaker.global_position.distance_to(at))


func _check_ring() -> void:
	await _until_set()
	var there: Vector3 = breaker.global_position
	_check("The ring: it stays round him", _gap() < tuning.near + 0.5, "%.1f m" % _gap())
	var out: Vector3 = grip.clear_of(taln.global_position, 1.0)
	_check("The ring: whoever is in it is told the way out", grip.clear_of(out, 1.0) == null and out.distance_to(there) < tuning.wide + 2.0, "")
	var health: float = taln.health.current
	taln.reset_body(there + Vector3(tuning.wide + 1.5, 0.0, 0.0))
	await _ticks(20)
	_check("The ring: it doesn't follow him any more", breaker.global_position.is_equal_approx(there), "")
	await _until_step(KitHabit.STUCK, 4.0)
	await _ticks(2)
	_check("Beside it: it closes on nothing, and he is not touched", taln.health.current == health and grip.over_him == 0 and grip.ends.get(KitHabit.NOTHING, 0) == 1, str(grip.ends))
	_check("Beside it: closed it can be hurt, every eye open, and it is solid", not breaker.is_under and breaker.is_solid() and run.foe_stones().has(breaker)
			and breaker.open_left.all(func(left: float) -> bool: return left > 1.0), "")
	_check("Beside it: the ring is gone", not run.fx._grip.visible, "")
	await _ticks(20)
	var shut: Vector2 = _tips()
	_check("Beside it: its fingers meet over the middle", shut.y < 2.6 and shut.x > 4.0, "tips %.1f m out, %.1f m high" % [shut.y, shut.x])
	var hp: float = breaker.hp
	breaker.hurt(100.0, breaker.global_position)
	var stuck: float = hp - breaker.hp
	var ticks: int = 22
	while grip.step == KitHabit.STUCK and ticks < 600:
		await physics_frame
		ticks += 1
	await _ticks(2)
	grip.left = 1.0e9
	hp = breaker.hp
	breaker.hurt(100.0, breaker.global_position)
	_check("Beside it: a hit counts for more while it is stuck, and for itself after", absf(stuck - 100.0 * tuning.takes) < 0.1 and absf(hp - breaker.hp - 100.0) < 0.1, "%.0f, then %.0f" % [stuck, hp - breaker.hp])
	_check("Beside it: stuck for as long as it says", absf(ticks / 60.0 - tuning.stuck) < 0.15, "%.1f s" % (ticks / 60.0))


func _check_in_it() -> void:
	await _goes_for(home + Vector3(0.0, 0.0, 14.0))
	var most: float = 0.0
	var inside: bool = false
	var ticks: int = 0
	while (grip.step != KitHabit.STUCK or taln.state == KitTaln.State.AIR) and ticks < 500:
		await physics_frame
		ticks += 1
		most = maxf(most, taln.global_position.y)
		if grip.step == KitHabit.STUCK and breaker.is_solid() and _gap() < breaker.radius - 0.1 and taln.global_position.y < breaker.tall():
			inside = true
	_check("In it: it costs him Health once and throws him up and out", absf(taln.health.tuning.max_health - taln.health.current - tuning.damage) < 1.0 and grip.over_him == 1 and most > 2.0,
			"%.0f Health, %.1f m up" % [taln.health.tuning.max_health - taln.health.current, most])
	_check("In it: he comes down beside it, and was never stuck in the stone", _gap() > breaker.radius and not inside, "%.1f m off" % _gap())
	# Over it.
	await _goes_for(home + Vector3(0.0, 0.0, 14.0))
	await _until_step(KitHabit.RUNS, 6.0)
	var over: int = grip.over_him
	while grip.step == KitHabit.RUNS:
		taln.reset_body(breaker.global_position + Vector3.UP * 7.0)
		await physics_frame
	_check("In it: seven metres up it closes under him", grip.over_him == over, "")


func _check_from_below() -> void:
	await _goes_for(home + Vector3(0.0, 0.0, 14.0))
	await _until_set()
	await _seconds(tuning.warns - 0.3)
	taln.under_left = 0.0
	taln.go_under()
	await _until_step(KitHabit.STUCK, 2.0)
	_check("From below: under the map it closes over him and he is not touched", grip.over_him == 0 and taln.state == KitTaln.State.UNDER, "")
	await _ticks(6)
	var hp: float = breaker.hp
	taln.rise()
	await _ticks(3)
	var cost: float = hp - breaker.hp
	_check("From below: he comes up through it and it breaks open", grip.is_open and grip.ends.get(KitGrip.BURST, 0) == 1 and cost >= tuning.burst, "%.0f" % cost)
	var most: float = 0.0
	for i in 50:
		await physics_frame
		most = maxf(most, taln.global_position.y)
	var open: Vector2 = _tips()
	_check("From below: he goes up out of it", most > 3.0 and taln.health.current >= taln.health.tuning.max_health - 0.1, "%.1f m" % most)
	_check("From below: its fingers lie round it", open.y > 9.0 and open.x < 3.5, "tips %.1f m out, %.1f m high" % [open.y, open.x])
	hp = breaker.hp
	breaker.hurt(100.0, breaker.global_position)
	_check("From below: open it takes more than closed", absf(hp - breaker.hp - 100.0 * tuning.takes_open) < 0.1 and tuning.takes_open > tuning.takes and grip.left > 2.0, "%.0f" % (hp - breaker.hp))
	await _until_step(KitHabit.WAITS, 8.0)
	await _seconds(1.0)
	_check("From below: then it stands again, and he doesn't stand in it", _tips().x > 6.0 and not grip.is_open and is_equal_approx(breaker.tall(), breaker.height)
			and (_gap() > breaker.radius or taln.global_position.y > breaker.tall() - 0.2), "%.1f m off, %.1f m high, %.2f" % [_gap(), _tips().x, breaker.tall()])
	# Beside it he only comes up.
	await _goes_for(home + Vector3(0.0, 0.0, 14.0))
	await _until_set()
	taln.reset_body(breaker.global_position + Vector3(9.0, 0.0, 0.0))
	taln.under_left = 0.0
	taln.go_under()
	await _until_step(KitHabit.STUCK, 3.0)
	taln.rise()
	await _ticks(3)
	_check("From below: beside it he only comes up", not grip.is_open and not grip.ends.has(KitGrip.BURST), str(grip.ends))


func _check_from_above() -> void:
	await _goes_for(home + Vector3(0.0, 0.0, 14.0))
	await _until_step(KitHabit.RUNS, 6.0)
	var hp: float = breaker.hp
	run.meteor().thrown = true
	taln.global_position = breaker.global_position + Vector3.UP * 3.0
	taln.launch(Vector3.DOWN * 30.0)
	await _until_down()
	await _ticks(2)
	var cost: float = hp - breaker.hp
	_check("From above: Meteor comes down in its palm and it can't close", grip.is_open and grip.ends.get(KitGrip.PALM, 0) == 1 and grip.over_him == 0, str(grip.ends))
	_check("From above: it counts for more than coming down on it does", cost > run.meteor().damage_at(30.0) * run.meteor().tuning.stone_mult * 1.5, "%.0f" % cost)


func _check_down_there() -> void:
	await _goes_for(home + Vector3(0.0, 0.0, 26.0))
	taln.reset_body(breaker.global_position + Vector3(0.0, 0.0, 2.0))
	taln.under_left = 0.0
	taln.go_under()
	await _ticks(4)
	var hp: float = breaker.hp
	hands._below_left = 0.0
	hands._strike_up()
	_check("Down there: under the map with it he can hit it", breaker.is_under and hp > breaker.hp, "%.0f" % (hp - breaker.hp))
	taln.rise()
	await _until_step(KitHabit.STUCK, 6.0)


func _check_wall() -> void:
	await _goes_for(home + Vector3(0.0, 0.0, 16.0))
	await _until_set()
	run.earth().stone = run.earth().tuning.stone_most
	var wall: KitWall = run.earth().raise_wall(run.earth().across(breaker.global_position + Vector3(0.0, 0.0, -2.0), 0.0, 4))
	taln.reset_body(breaker.global_position + Vector3(12.0, 0.0, 0.0))
	var hp: float = breaker.hp
	await _until_step(KitHabit.STUCK, 4.0)
	_check("A wall in it: it closes on that and it costs the Thunderclast Health", wall != null and grip.ends.get(KitHabit.WALL, 0) == 1 and hp - breaker.hp >= tuning.wall_damage - 0.1, "%.0f" % (hp - breaker.hp))
	_check("A wall in it: the wall is gone, and it is stuck for longer", wall.blocks.filter(func(b: KitBlock) -> bool: return is_instance_valid(b) and not b._gone).is_empty() and grip.left > tuning.stuck + 0.5, "%.1f s" % grip.left)


func _check_pillar() -> void:
	var pillar: KitStone
	for node: Node in run.get_node(^"Map").get_children():
		var one := node as KitStone
		if one and one.radius > 0.0 and (pillar == null or one.global_position.distance_to(home) < pillar.global_position.distance_to(home)):
			pillar = one
	var beside: Vector3 = pillar.global_position + (home - pillar.global_position).normalized() * 3.0
	beside.y = 0.0
	await _goes_for(beside)
	await _until_set()
	_check("A pillar: it comes up beside one too", pillar.global_position.distance_to(breaker.global_position) < tuning.wide, "%.1f m" % pillar.global_position.distance_to(breaker.global_position))
	taln.reset_body(home + Vector3(0.0, 0.0, 30.0))
	var hp: float = breaker.hp
	await _until_step(KitHabit.STUCK, 4.0)
	var met: bool = grip.ends.get(KitHabit.PILLAR, 0) == 1 and not run.pillars.stands(pillar)
	await _seconds(KitPillars.tuning.seconds + 0.1)
	_check("A pillar in it comes down on it", met and hp - breaker.hp >= KitPillars.tuning.stone_damage * tuning.takes - 0.1, "%.0f" % (hp - breaker.hp))


func _check_giant() -> void:
	await _goes_for(home + Vector3(0.0, 0.0, 16.0))
	await _until_set()
	var giant: KitUnit = run.summon()._stand(&"giant", breaker.global_position + Vector3(1.0, 0.0, 1.0))
	giant.set_physics_process(false)
	taln.reset_body(breaker.global_position + Vector3(12.0, 0.0, 0.0))
	var stood: float = giant.hp
	await _until_step(KitHabit.STUCK, 4.0)
	_check("A giant in it: he keeps it from getting free", grip.ends.get(KitGrip.GIANT, 0) == 1 and grip.left > tuning.stuck + 0.5, "%.1f s" % grip.left)
	_check("A giant in it: he feels it and stands", is_instance_valid(giant) and absf(stood - giant.hp - tuning.ally_damage) < 0.6, "")


func _check_others() -> void:
	await _goes_for(home + Vector3(0.0, 0.0, 18.0))
	await _until_set()
	var there: Vector3 = breaker.global_position
	taln.reset_body(there + Vector3(14.0, 0.0, 0.0))
	var under: int = _put(run.walker, there + Vector3(1.5, 0.0, 0.0))
	var beside: int = _put(run.walker, there + Vector3(-8.0, 0.0, 0.0))
	var had := Vector2(swarm.get_enemy_hp(under), swarm.get_enemy_hp(beside))
	var soldier: KitUnit = run.add_unit(&"warden", EarthKit.WARDEN, there + Vector3(0.0, 0.0, 2.0))
	soldier.set_physics_process(false)
	var stood: float = soldier.hp
	await _until_step(KitHabit.STUCK, 4.0)
	_check("The others: its own go flying too, those beside it don't", swarm.get_enemy_hp(under) < had.x and swarm.get_enemy_hp(beside) == had.y, "%.0f of %.0f" % [swarm.get_enemy_hp(under), had.x])
	_check("The others: a soldier in it is struck once", not is_instance_valid(soldier) or absf(stood - soldier.hp - tuning.ally_damage) < 0.6, "")


func _check_put_away() -> void:
	await _goes_for(home + Vector3(0.0, 0.0, 18.0))
	taln.health.set_invulnerable(&"check", true)
	await _until_set()
	var hound: KitUnit = run.summon()._stand(&"hound", breaker.global_position + Vector3(0.5, 0.0, 1.0))
	run.summon().auto_on = true
	await _seconds(tuning.warns - 0.05)
	_check("Put away: his army gets out of the ring by itself", is_instance_valid(hound) and grip.clear_of(hound.global_position, 0.0) == null, "")
	run.summon().auto_on = false
	var earth: EarthKit = run.earth()
	await _goes_for(home + Vector3(0.0, 0.0, 18.0))
	earth.stone = earth.tuning.stone_most
	earth.auto_on = true
	_look_at(taln.global_position + Vector3(0.0, 1.0, 12.0))
	await _until_step(KitHabit.STUCK, 6.0)
	_check("Put away: the Earthshaper puts a wall in the ring behind him, and it closes on that", grip.ends.get(KitHabit.WALL, 0) == 1, str(grip.ends))
	earth.auto_on = false
	taln.health.set_invulnerable(&"check", false)


func _check_home() -> void:
	_quiet(home + Vector3(0.0, 0.0, 90.0))
	grip.reset()
	breaker.global_position = home + Vector3(12.0, 0.0, 12.0)
	grip.left = 0.0
	await _until_step(KitHabit.STUCK, 6.0)
	_check("With nobody near it goes back to where it stood", breaker.global_position.distance_to(home) < 0.5, "%.0f m off" % breaker.global_position.distance_to(home))
	await _until_step(KitHabit.WAITS, 6.0)
	grip.left = 0.0
	await _seconds(2.0)
	_check("There it stays", grip.step == KitHabit.WAITS and not breaker.is_under, "")
	# He runs from it, farther than it goes.
	await _goes_for(home + Vector3(0.0, 0.0, 30.0))
	var ticks: int = 0
	while not grip.is_set() and ticks < 300:
		taln.global_position.z += 14.0 / 60.0
		await physics_frame
		ticks += 1
	_check("It goes after him only so far from home", breaker.global_position.distance_to(home) <= tuning.from_home + 0.1 and breaker.global_position.distance_to(home) > tuning.from_home - 3.0, "%.0f m" % breaker.global_position.distance_to(home))
	await _until_step(KitHabit.WAITS, 8.0)
	# High ground: not into it, but along its side.
	var ledge: Rect2 = run.layout.ledges[-1]
	_check("Not up through high ground", not grip._has_room(Vector3(ledge.get_center().x, 0.0, ledge.position.y - 1.0)) and not grip._has_room(KitMapLayout.on_ground(ledge.get_center())), "")


func _check_way() -> void:
	_quiet(home + Vector3(0.0, 0.0, 170.0))
	grip.reset()
	run._rise()
	grip.left = tuning.waits_walking
	var from: Vector3 = breaker.global_position
	var went: float = 0.0
	var off_road: float = 0.0
	var road: KitRoad = run.layout.roads[run._walk_road]
	for i in 60 * 60:
		await physics_frame
		went += breaker.global_position.distance_to(from)
		from = breaker.global_position
		if i > 60 * 20:
			off_road = maxf(off_road, road.off_all(from))
	var usual: float = run.tuning.walk_speed * run.layout.walk_pace * 60.0
	_check("Its way: it goes for the Well under its road, a piece at a time", run.breaker_walks and grip.runs >= 5 and off_road < 2.0, "%d times, %.1f m off the road" % [grip.runs, off_road])
	_check("Its way: about as fast as the first one", went > usual * 0.8 and went < usual * 1.25, "%.0f m in a minute, the other one %.0f" % [went, usual])


func _check_end() -> void:
	breaker.hurt(1.0e9, breaker.global_position)
	if breaker.is_under:
		await _until_step(KitHabit.STUCK, 6.0)
		breaker.hurt(1.0e9, breaker.global_position)
	await _ticks(30)
	_check("It falls: it comes apart, no ring, and the run is Held", not body()._rubble.pieces.is_empty() and not run.fx._grip.visible and run.over
			and Cycle.director().outcome == Cycle.Outcome.HELD, "")
	await _open_it()
	run.breaker_walks = true
	run._walk_road = 1
	run._walk_leg = -1
	breaker.global_position = run.well_at() + Vector3(0.0, 0.0, -16.0)
	grip.left = 0.5
	taln.reset_body(home)
	await _seconds(20.0)
	_check("It gets to the Well: that is the end of it", run.over and run.well_health <= 0.0 and Cycle.director().outcome != Cycle.Outcome.HELD, "")
