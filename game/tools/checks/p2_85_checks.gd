extends "res://tools/checks/p2_41_base.gd"
## P2-85 checks: the Thunderclast that runs, on the four-kit run (spec v1.99).
## Where it is and its body, the lane it marks and whom it follows, him in it and
## out of it, how long it is stuck and what a hit counts for then, what stops it
## (a wall, a pillar, high ground, him coming the other way), its own and his army
## in the lane, what the kits he has put away do about it, its way to the Well.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_85_checks.gd

const THREE := "res://scenes/kit_run_three.tscn"
const STORY: KitStoryTuning = preload("res://data/tuning/kits/kit_story_tuning.tres")
const BUDGET := 6000

var charge: KitCharge
var breaker: KitFoeStone
var home: Vector3
var tuning: KitChargeTuning


func _run() -> void:
	await _check_where()
	await _check_words()
	scene = THREE
	await _open_it()
	_check_body()
	await _check_lane()
	await _check_out_of_it()
	await _check_in_it()
	await _check_wall()
	await _check_pillar()
	await _check_head_on()
	await _check_others()
	await _check_put_away()
	await _check_home()
	await _check_way()
	await _check_end()
	print("\nMANUAL  How it lies there, gets up, scrapes, runs and pulls its front out again, and the lane on the ground from every view.")


## A new run on the map with three roads, every Fortress down and nobody else there.
func _open_it(first: StringName = &"meteor") -> void:
	await _fresh(first)
	charge = run.habit as KitCharge
	breaker = run.breaker
	tuning = KitCharge.tuning
	home = breaker.global_position
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	await _ticks(4)
	_quiet(home + Vector3(0.0, 0.0, 60.0))


## It is about to pick somebody, and he stands there.
func _runs_for(at: Vector3) -> void:
	_quiet(at)
	breaker.global_position = home
	breaker.hp = breaker.max_hp
	run.fx.hide_lane()
	charge.step = KitCharge.WAITS
	charge.left = 0.0
	await _until_step(KitCharge.MARKS, 1.0)


func _until_step(step: int, most: float) -> bool:
	var ticks: int = 0
	while charge.step != step and ticks < most * 60.0:
		await physics_frame
		ticks += 1
	return charge.step == step


func _check_where() -> void:
	await _fresh()
	_check("Where: the first map has the one that throws", run.habit == null and not run.breaker.clast is KitRam, "")
	var size := Vector2(run.breaker.radius, run.breaker.height)
	run.breaker.be(KitClast.RAM)
	var ram := Vector2(run.breaker.radius, run.breaker.height)
	run.breaker.be(&"")
	_check("Where: another body has its own size, and the first gets its own back", ram != size and Vector2(run.breaker.radius, run.breaker.height) == size
			and not run.breaker.clast is KitRam, "%s and %s" % [size, ram])
	var with_it: Array[StringName] = []
	for station in STORY.stations:
		if station.clast == KitClast.RAM or (station.clast == &"" and KitMapLayout.of(station.map).clast == KitClast.RAM):
			with_it.append(station.id)
	_check("Where: The Parting and The Muster have it, the other seven the first one", with_it == ([&"parting", &"muster"] as Array[StringName]), str(with_it))
	(run.get_node(^"KitMenu") as KitMenu)._shut()
	run.story.begin(STORY.station(&"parting"))
	await _ticks(4)
	_check("Where: at The Parting the same map has it", run.habit is KitCharge and run.breaker.clast is KitRam, "")
	run.breaker_walks = false


## Where he is told what it does, at The Parting: once each, and by its own names.
func _check_words() -> void:
	charge = run.habit as KitCharge
	breaker = run.breaker
	tuning = KitCharge.tuning
	home = breaker.global_position
	var told: Array[String] = []
	run.said.connect(func(text: String) -> void: told.append(text))
	var called: Array[StringName] = []
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	await _ticks(4)
	called.assign(run.story.talk._due.map(func(one: Dictionary) -> StringName: return one.name))
	_check("Words: Toa'uma says what lies there, not what he says about the other", called.has(&"bark.ram_opens") and not called.has(&"bark.opens"), str(called))
	_check("Words: its own picture by its bar and over its place", breaker.icon() == &"thunderclast_runs" and KitIcons.has(breaker.icon()) and run.outposts[0].icon() == &"fortress", "")
	for turn in 3:
		await _runs_for(home + Vector3(0.0, 0.0, 16.0))
		taln.reset_body(home + Vector3(30.0, 0.0, 16.0))
		await _until_step(KitCharge.STUCK, 6.0)
		await _until_step(KitCharge.WAITS, 6.0)
	for text: String in [KitText.HABITS[&"ram"].marks, KitText.HABITS[&"ram"].stuck, KitText.HABITS[&"ram"].again]:
		_check("Words: he is told once: %s" % text, told.count(text) == 1, "%d times" % told.count(text))


func _check_body() -> void:
	var body: KitRam = breaker.clast as KitRam
	var triangles: int = 0
	var names: Array[StringName] = []
	for part: MeshInstance3D in body.parts.values():
		for i in part.mesh.get_surface_count():
			var kind := StringName(part.mesh.surface_get_material(i).resource_name)
			if not names.has(kind):
				names.append(kind)
			var arrays: Array = part.mesh.surface_get_arrays(i)
			triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var legs: bool = KitRam.LEGS.all(func(leg: StringName) -> bool:
		return body.parts.has(StringName("Thigh%s" % leg)) and body.parts.has(StringName("Shin%s" % leg)) and body.parts.has(StringName("Foot%s" % leg)))
	_check("Body: four legs of three parts, a trunk of two and a head", legs and body.parts.size() == 15, "%d parts" % body.parts.size())
	_check("Body: within its budget, of the same two stones", triangles < BUDGET and names.size() == 2 and names.has(&"Clast_Stone") and names.has(&"Clast_Crack"), "%d triangles" % triangles)
	_check("Body: as many eyes as it is to have, each on a part of it", body.eyes.size() == breaker.eyes.size() and body.tuning.eyes.size() == breaker.eyes.size()
			and body.tuning.eyes_on.all(func(on: StringName) -> bool: return body.parts.has(on)), "")


func _check_lane() -> void:
	breaker.is_shut = true
	charge.left = 0.0
	taln.reset_body(home + Vector3(0.0, 0.0, 16.0))
	await _seconds(1.0)
	_check("Lane: while it is shut it does nothing", charge.step == KitCharge.WAITS and charge.runs == 0, "")
	breaker.is_shut = false
	await _runs_for(home + Vector3(0.0, 0.0, 16.0))
	var before: Vector3 = charge.way
	_check("Lane: all of it is one to be out of, from the first", charge.clear_of(home + Vector3(0.0, 0.0, 5.0), 0.0) != null, "")
	_check("Lane: it marks one at him, and past him", charge.step == KitCharge.MARKS and charge.way.dot(Vector3.BACK) > 0.99 and charge.long > 16.0 + tuning.past - 1.5,
			"%.0f m" % charge.long)
	_check("Lane: it is on the ground, under a sound that ends when it runs", run.fx._lanes[null].visible, "")
	taln.reset_body(home + Vector3(6.0, 0.0, 16.0))
	await _ticks(5)
	_check("Lane: at first it follows him", charge.way.angle_to(before) > 0.2 and not charge.is_set(), "%.2f rad" % charge.way.angle_to(before))
	await _seconds(tuning.follows)
	var set_at: Vector3 = charge.way
	taln.reset_body(home + Vector3(16.0, 0.0, 16.0))
	await _ticks(10)
	_check("Lane: then it is set, and he can step out of it", charge.is_set() and charge.way.is_equal_approx(set_at) and charge.clear_of(taln.global_position, 0.0) == null, "")
	var inside: Vector3 = charge.from + charge.way * 12.0 + Vector3(0.6, 0.0, 0.0)
	var out: Vector3 = charge.clear_of(inside, 1.0)
	_check("Lane: whoever is in it is told the nearer side", charge.clear_of(inside, 0.0) != null and charge.clear_of(out, 1.0) == null and out.distance_to(inside) < tuning.wide * 0.5 + 2.0,
			"%.1f m off" % out.distance_to(inside))


func _check_out_of_it() -> void:
	var health: float = taln.health.current
	await _until_step(KitCharge.STUCK, 4.0)
	var went: float = breaker.global_position.distance_to(home)
	_check("Beside it: it runs to the lane's end and he is not touched", absf(went - charge.long) < 0.2 and taln.health.current == health and charge.over_him == 0, "%.0f m" % went)
	_check("Beside it: its front is in the ground, every eye open", (breaker.clast as KitRam).stuck == 1.0 and breaker.open_left.all(func(left: float) -> bool: return left > 1.0), "")
	_check("Beside it: the lane is gone", not run.fx._lanes[null].visible, "")
	await _ticks(2)
	var hp: float = breaker.hp
	breaker.hurt(100.0, breaker.global_position)
	var stuck: float = hp - breaker.hp
	var ticks: int = 0
	while charge.step == KitCharge.STUCK and ticks < 600:
		await physics_frame
		ticks += 1
	await _ticks(2)
	charge.left = 1.0e9
	hp = breaker.hp
	breaker.hurt(100.0, breaker.global_position)
	_check("Beside it: a hit counts for more while it is stuck, and for itself after", absf(stuck - 100.0 * tuning.takes) < 0.1 and absf(hp - breaker.hp - 100.0) < 0.1, "%.0f, then %.0f" % [stuck, hp - breaker.hp])
	_check("Beside it: stuck for as long as it says", absf(ticks / 60.0 - tuning.stuck) < 0.15, "%.1f s" % (ticks / 60.0))


func _check_in_it() -> void:
	var at: Vector3 = home + Vector3(0.0, 0.0, 15.0)
	await _runs_for(at)
	var most: float = 0.0
	var ticks: int = 0
	while charge.step != KitCharge.STUCK and ticks < 400:
		await physics_frame
		ticks += 1
		most = maxf(most, taln.global_position.y)
	_check("In it: it costs him Health once and throws him out of the lane", absf(taln.health.tuning.max_health - taln.health.current - tuning.damage) < 1.0 and charge.over_him == 1 and most > 1.0,
			"%.0f Health, %.1f m up" % [taln.health.tuning.max_health - taln.health.current, most])
	await _until_down()
	_check("In it: he comes down beside it", charge.clear_of(taln.global_position, 0.0) == null and absf((taln.global_position - charge.from).dot(Vector3(-charge.way.z, 0.0, charge.way.x))) > tuning.wide * 0.5, "")
	# Over it. And the lane that comes after a run is new from its beginning.
	await _runs_for(at)
	_check("In it: the next lane is one to be out of from its beginning too", charge.clear_of(charge.from + charge.way * 2.0, 0.0) != null, "")
	await _until_step(KitCharge.RUNS, 3.0)
	var over: int = charge.over_him
	var health: float = taln.health.current
	while charge.step == KitCharge.RUNS:
		taln.reset_body(at + Vector3.UP * 7.0)
		await physics_frame
	_check("In it: seven metres up it goes by under him", charge.over_him == over and taln.health.current >= health, "")


func _check_wall() -> void:
	await _runs_for(home + Vector3(0.0, 0.0, 20.0))
	await _seconds(tuning.follows + 0.1)
	run.earth().stone = run.earth().tuning.stone_most
	var wall: KitWall = run.earth().raise_wall(run.earth().across(home + Vector3(0.0, 0.0, 13.0), 0.0, 4))
	var hp: float = breaker.hp
	await _until_step(KitCharge.STUCK, 4.0)
	_check("A wall stops it short of him", charge.ends.get(KitCharge.WALL, 0) == 1 and breaker.global_position.z < home.z + 13.0 and taln.health.current == taln.health.tuning.max_health,
			"%.0f m" % breaker.global_position.distance_to(home))
	_check("A wall: it costs the Thunderclast Health and himself some of the wall", hp - breaker.hp >= tuning.wall_damage - 0.1 and wall.blocks.filter(func(b: KitBlock) -> bool: return is_instance_valid(b) and not b._gone).size() < 4,
			"%.0f" % (hp - breaker.hp))
	_check("A wall: it is stuck for longer", charge.left > tuning.stuck + 0.5, "%.1f s" % charge.left)


func _check_pillar() -> void:
	var pillar: KitStone
	for node: Node in run.get_node(^"Map").get_children():
		var one := node as KitStone
		if one and one.radius > 0.0 and (pillar == null or one.global_position.distance_to(home) < pillar.global_position.distance_to(home)):
			pillar = one
	var to: Vector3 = pillar.global_position - home
	to.y = 0.0
	var beside: Vector3 = home + to.normalized() * (to.length() - 6.5)
	await _runs_for(beside)
	_check("A pillar: the lane ends at it", charge.long < to.length() and charge.long > to.length() - breaker.radius - 3.0, "%.0f of %.0f m" % [charge.long, to.length()])
	await _until_step(KitCharge.RUNS, 3.0)
	taln.reset_body(home + Vector3(0.0, 0.0, 30.0))
	var hp: float = breaker.hp
	await _until_step(KitCharge.STUCK, 4.0)
	var met: bool = charge.ends.get(KitCharge.PILLAR, 0) == 1 and not run.pillars.stands(pillar)
	await _seconds(KitPillars.tuning.seconds + 0.1)
	_check("A pillar comes down on it", met and hp - breaker.hp >= KitPillars.tuning.stone_damage * tuning.takes - 0.1, "%.0f" % (hp - breaker.hp))


func _check_head_on() -> void:
	await _runs_for(home + Vector3(0.0, 0.0, 24.0))
	await _until_step(KitCharge.RUNS, 3.0)
	var hp: float = breaker.hp
	var health: float = taln.health.current
	run.meteor().thrown = true
	taln.launch(-charge.way * 26.0 + Vector3.UP * 5.0)
	await _until_step(KitCharge.STUCK, 2.0)
	var cost: float = hp - breaker.hp
	var fast: float = run.meteor().damage_at(26.0) * run.meteor().tuning.stone_mult
	_check("Head on: he stops it, and it costs him nothing", charge.ends.get(KitCharge.HIM, 0) == 1 and taln.health.current >= health, "")
	_check("Head on: it counts for more than coming down on it does", cost > fast * 1.3, "%.0f against %.0f" % [cost, fast])
	await _ticks(2)
	_check("Head on: he flies back the way he came, and can go on from there", taln.velocity.dot(charge.way) > 4.0 and run.meteor().thrown and taln.state == KitTaln.State.AIR,
			"%.0f m/s" % taln.velocity.dot(charge.way))
	await _until_down()
	# On his feet he is only in the way.
	await _runs_for(home + Vector3(0.0, 0.0, 15.0))
	var over: int = charge.over_him
	while charge.step == KitCharge.MARKS:
		await physics_frame
	hands.walk(Vector2.ZERO)
	await _until_step(KitCharge.STUCK, 4.0)
	_check("Head on: on his feet he is run over", charge.over_him == over + 1, "")
	await _until_down()


func _check_others() -> void:
	await _runs_for(home + Vector3(0.0, 0.0, 22.0))
	await _seconds(tuning.follows + 0.2)
	taln.reset_body(home + Vector3(20.0, 0.0, 22.0))
	var type: SwarmType = run.walker
	var under: int = swarm.spawn(type, home + Vector3(0.6, 0.0, 14.0), 50.0, 1.0)
	var beside: int = swarm.spawn(type, home + Vector3(7.0, 0.0, 14.0), 50.0, 1.0)
	swarm.slow_enemy(under, 0.0, 999.0)
	swarm.slow_enemy(beside, 0.0, 999.0)
	var had: Vector2 = Vector2(swarm.get_enemy_hp(under), swarm.get_enemy_hp(beside))
	var soldier: KitUnit = run.add_unit(&"warden", EarthKit.WARDEN, home + Vector3(-0.6, 0.0, 18.0))
	soldier.set_physics_process(false)
	var stood: float = soldier.hp
	await _until_step(KitCharge.STUCK, 4.0)
	_check("The others: its own go flying too, those beside the lane don't", swarm.get_enemy_hp(under) < had.x and swarm.get_enemy_hp(beside) == had.y, "%.0f of %.0f" % [swarm.get_enemy_hp(under), had.x])
	_check("The others: a soldier in the lane is struck once", not is_instance_valid(soldier) or absf(stood - soldier.hp - tuning.ally_damage) < 0.6, "")


func _check_put_away() -> void:
	await _runs_for(home + Vector3(0.0, 0.0, 20.0))
	taln.health.set_invulnerable(&"check", true)
	var hound: KitUnit = run.summon()._stand(&"hound", home + Vector3(0.5, 0.0, 14.0))
	run.summon().auto_on = true
	await _seconds(tuning.warns - 0.1)
	_check("Put away: his army gets out of the lane by itself", is_instance_valid(hound) and charge.clear_of(hound.global_position, 0.0) == null, "")
	run.summon().auto_on = false
	# From behind, with the Earthshaper put away.
	var earth: EarthKit = run.earth()
	await _runs_for(home + Vector3(0.0, 0.0, 24.0))
	earth.stone = earth.tuning.stone_most
	earth.auto_on = true
	camera.yaw = KitTaln.bearing_of(Vector3.BACK)
	camera.aim_override = null
	await _seconds(tuning.warns - 0.1)
	var walls: int = earth.walls.size()
	await _until_step(KitCharge.STUCK, 4.0)
	_check("Put away: with it coming from behind him the Earthshaper puts a wall in its lane", walls == 1 and charge.ends.get(KitCharge.WALL, 0) >= 2, "%d walls" % walls)
	await _runs_for(home + Vector3(0.0, 0.0, 24.0))
	earth.stone = earth.tuning.stone_most
	earth.auto_on = true
	_look_at(home + Vector3.UP * 3.0)
	await _seconds(tuning.warns - 0.1)
	_check("Put away: not where he looks", earth.walls.is_empty(), "%d walls" % earth.walls.size())
	earth.auto_on = false
	taln.health.set_invulnerable(&"check", false)


func _check_home() -> void:
	_quiet(home + Vector3(0.0, 0.0, 90.0))
	breaker.global_position = home + Vector3(12.0, 0.0, 8.0)
	charge.step = KitCharge.WAITS
	charge.left = 0.0
	await _seconds(6.0)
	_check("With nobody near it goes back to where it lay", charge.step == KitCharge.WAITS and breaker.global_position.distance_to(home) < 9.0, "%.0f m off" % breaker.global_position.distance_to(home))


func _check_way() -> void:
	_quiet(home + Vector3(0.0, 0.0, 170.0))
	breaker.global_position = home
	charge.step = KitCharge.WAITS
	run._rise()
	charge.left = tuning.waits_walking
	var ends: int = charge.runs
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
	_check("Its way: it goes for the Well down a road, a piece of it at a run now and then", run.breaker_walks and charge.runs - ends >= 3 and off_road < 4.0, "%d runs, %.1f m off the road" % [charge.runs - ends, off_road])
	_check("Its way: about as fast as the other one", went > usual * 0.8 and went < usual * 1.25, "%.0f m in a minute, the other one %.0f" % [went, usual])


func _check_end() -> void:
	breaker.hurt(1.0e9, breaker.global_position)
	await _ticks(30)
	_check("It falls: it comes apart, no lane, and the run is Held", not (breaker.clast as KitRam)._rubble.pieces.is_empty() and not run.fx._lanes[null].visible and run.over
			and Cycle.director().outcome == Cycle.Outcome.HELD, "")
	await _open_it()
	run.breaker_walks = true
	run._walk_road = 1
	run._walk_leg = -1
	breaker.global_position = run.well_at() + Vector3(0.0, 0.0, -16.0)
	charge.step = KitCharge.WAITS
	charge.left = 0.5
	taln.reset_body(home)
	await _seconds(20.0)
	_check("It gets to the Well: that is the end of it", run.over and run.well_health <= 0.0 and Cycle.director().outcome != Cycle.Outcome.HELD, "")
