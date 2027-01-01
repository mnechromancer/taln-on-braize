extends "res://tools/checks/p2_41_base.gd"
## P2-146 (spec v2.60): up on a Thunderclast that walks. Getting there from above and from
## below, with every kit; being carried; what it takes meanwhile; that he doesn't run off it
## by accident, and how he leaves; being thrown off, and coming down on it again; what it
## throws and where it runs with him on it; which one nobody gets up on; what he is told;
## the way it was before.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_146_checks.gd

var ride: KitRide
var tuning: KitRideTuning = KitRide.tuning
var it: KitFoeStone
var said: Array[String] = []
var offs: Array[bool] = []


func _run() -> void:
	root.size = Vector2i(1280, 720)
	KitKnack.tuning.on = false
	await _check_above()
	await _check_below()
	await _check_carried()
	await _check_leaves()
	await _check_thrown()
	await _check_shots()
	await _check_throws()
	await _check_runs()
	await _check_hint()
	await _check_flung()
	await _check_at_the_well()
	await _check_not_there()
	await _check_told()
	await _check_down()
	await _check_before()
	print("\nMANUAL  Getting up on it with each kit in a window: whether he finds it by himself, and whether five seconds are enough.")


## The Thunderclast walks on this map, somewhere on its road.
func _begin(map: StringName = &"two", first: StringName = &"meteor", everything: bool = true) -> void:
	scene = KitMapLayout.scene_of(map)
	Meta.state().goes_on = false
	await _fresh(first, everything)
	ride = run.ride
	it = run.breaker
	said.clear()
	offs.clear()
	run.warned.connect(func(text: String) -> void: said.append(text))
	ride.got_off.connect(func(thrown: bool) -> void: offs.append(thrown))
	it.is_shut = false
	taln.reset_body(run.well_at())
	run._rise()
	_quiet(run.well_at())
	await _ticks(130)


## Up there, as if he had come down on it.
func _get_on() -> void:
	taln.reset_body(it.global_position + Vector3.UP * (it.tall() + 0.3))
	taln.launch(Vector3.UP * 0.5)
	for i in 60:
		await physics_frame
		if ride.is_on:
			return


func _off_it() -> float:
	return Vector2(taln.global_position.x - it.global_position.x, taln.global_position.z - it.global_position.z).length()


func _check_above() -> void:
	await _begin()
	_check("Above: there is one to get up on", ride.is_there() and not ride.is_on, "")
	await _get_on()
	_check("Above: he comes down on it, and he is up there", ride.is_on and ride.rides == 1 and taln.state == KitTaln.State.GROUND, "")
	_check("Above: with all of the time", ride.left > tuning.holds - 0.2, "%.1f s" % ride.left)
	# Out of a throw, fast: he stays where he comes down instead of sliding off.
	await _begin()
	taln.reset_body(it.global_position + Vector3(0.0, it.tall() + 9.0, 7.0))
	await _ticks(2)
	run.meteor().came_off(Vector3(0.0, -6.0, -11.0))
	var fast: float = 0.0
	for i in 90:
		fast = maxf(fast, taln.whole_speed())
		await physics_frame
		if ride.is_on:
			break
	await _ticks(20)
	_check("Above: out of a throw he stays on it", ride.is_on and _off_it() < it.radius, "%.1f m from its middle, %.0f m/s" % [_off_it(), fast])


func _check_below() -> void:
	for first: StringName in [&"meteor", &"plague", &"earth", &"summon"]:
		await _begin(&"two", first, false)
		var had: float = it.hp
		taln.reset_body(it.global_position + run.breaker_way * 7.0)
		await _ticks(2)
		hands.go_under()
		taln.global_position = Vector3(it.global_position.x + 1.0, 0.0, it.global_position.z)
		await _ticks(6)
		hands.come_up()
		var ticks: int = 0
		while not ride.is_on and ticks < 90:
			await physics_frame
			ticks += 1
		_check("Below: as %s he comes up through it and is on it" % first, ride.is_on and taln.global_position.y > it.tall() - 0.2, "after %.1f s" % (ticks / 60.0))
		_check("Below: that hurt it", it.hp <= had - tuning.through * 0.9, "%.0f" % (had - it.hp))
	await _begin()
	taln.reset_body(it.global_position + run.breaker_way * 12.0)
	await _ticks(2)
	hands.go_under()
	await _ticks(6)
	hands.come_up()
	await _ticks(60)
	_check("Below: beside it he comes up beside it", not ride.is_on and taln.global_position.y < 1.0, "%.1f m up" % taln.global_position.y)


func _check_carried() -> void:
	await _begin()
	await _get_on()
	var from: Vector3 = it.global_position
	var him: Vector3 = taln.global_position
	await _seconds(2.0)
	var went: Vector3 = it.global_position - from
	_check("Carried: it goes on, and he with it", went.length() > 1.5 and (taln.global_position - him - went).length() < 0.15 and ride.is_on, "%.1f m, %.2f m apart" % [went.length(), (taln.global_position - him - went).length()])
	hands.walk(Vector2(1.0, 0.0))
	await _seconds(1.5)
	hands.walk(Vector2.ZERO)
	_check("Carried: he can go about on it, and doesn't run off", ride.is_on and _off_it() > 1.0 and _off_it() <= it.radius - tuning.edge + 0.25, "%.1f m" % _off_it())
	await _begin()
	await _get_on()
	var before: float = it.hp
	it.hurt(10.0, it.global_position)
	_check("Carried: whatever hurts it hurts it more", is_equal_approx(before - it.hp, 10.0 * tuning.takes), "%.1f" % (before - it.hp))
	before = it.hp
	hands.press(&"left")
	await _seconds(1.0)
	hands.release(&"left")
	_check("Carried: his fists hit it from up there", before - it.hp > 20.0, "%.0f in a second" % (before - it.hp))
	# The Earthshaper he has put away finds a seam right below him.
	await _begin()
	var seam: KitSeam = run.seams_near(run.well_at(), 1.0e9)[0]
	seam.global_position = it.global_position + run.breaker_way * 2.0
	run.kit(&"earth").auto_on = true
	await _get_on()
	await _seconds(3.0)
	_check("Carried: no tower that comes up by itself takes him off", ride.is_on and offs.is_empty(), "off %s" % [offs])


func _check_leaves() -> void:
	await _begin()
	await _get_on()
	hands.walk(Vector2(0.0, -1.0))
	await _ticks(4)
	taln.leap()
	hands.walk(Vector2.ZERO)
	await _ticks(3)
	_check("Leaves: a leap, and he is off it", not ride.is_on and offs.size() == 1 and not offs[0] and it.ridden == 1.0, "%s" % [offs])
	await _get_on()
	hands.go_under()
	await _ticks(3)
	_check("Leaves: or the way under the map", not ride.is_on and taln.state == KitTaln.State.UNDER and offs.size() == 2, "%s" % [offs])


func _check_thrown() -> void:
	await _begin()
	await _get_on()
	var health: float = taln.health.current
	await _seconds(tuning.holds - tuning.shakes + 0.2)
	_check("Thrown: it shakes first, and he is told", it.clast.bucks > 0.0 and said.has(KitText.RIDE_SHAKES), "%.2f" % it.clast.bucks)
	await _seconds(tuning.shakes)
	_check("Thrown: then he is off it, in the air, unhurt", not ride.is_on and offs.size() == 1 and offs[0] and taln.state == KitTaln.State.AIR and taln.health.current >= health, "%s" % [offs])
	var top: float = 0.0
	for i in 90:
		await physics_frame
		top = maxf(top, taln.global_position.y)
	_check("Thrown: as high as a house over it", top > it.tall() + 9.0, "%.0f m" % top)
	var before: float = it.hp
	taln.global_position = Vector3(it.global_position.x, maxf(taln.global_position.y, it.tall() + 9.0), it.global_position.z)
	taln.velocity.x = 0.0
	taln.velocity.z = 0.0
	taln.drop()
	await _ticks(50)
	_check("Thrown: as Meteor he comes down on it with all of that, and is on it again", ride.is_on and ride.rides == 2 and before - it.hp > 40.0, "%.0f" % (before - it.hp))


## Bolts and thorns: with nobody of theirs under the cursor they go into its neck.
func _check_shots() -> void:
	for first: StringName in [&"plague", &"summon"]:
		await _begin(&"two", first, false)
		_look_at(taln.global_position + Vector3(0.0, 9.0, -60.0))
		await _get_on()
		camera.aim_override = it.global_position + Vector3(0.0, 14.0, 60.0)
		var before: float = it.hp
		hands.press(&"left")
		await _seconds(1.5)
		hands.release(&"left")
		_check("Shots: %s, looking out over the map, hits what he stands on" % first, before - it.hp > 5.0 and ride.is_on, "%.0f" % (before - it.hp))
		var to: Dictionary = {"point": Vector3.ZERO, "slot": 3, "eye": false, "stone": null}
		_check("Shots: %s, one of theirs under the cursor goes first" % first, ride.at_neck(to) == to, "")


func _check_throws() -> void:
	await _begin()
	run._next_slam = 30.0
	await _get_on()
	_check("Throws: it does its next thing soon", run._next_slam <= tuning.hurries, "%.1f s" % run._next_slam)
	var where: Vector3 = Vector3(it.global_position.x + 14.0, 0.0, it.global_position.z + 6.0)
	for i in 12:
		_put(run.walker, where + Vector3((i % 4) * 0.7 - 1.0, 0.0, (i / 4) * 0.7 - 1.0))
	camera.aim_override = where
	var hits: Array[int] = []
	run.threw_for_him.connect(func(_at: Vector3, many: int) -> void: hits.append(many))
	var theirs: Array[Vector3] = []
	run.shots.marked.connect(func(at: Vector3, _radius: float) -> void: theirs.append(at))
	while run._slams.is_empty():
		await physics_frame
	var to: Vector3 = run._slams[0].at
	_check("Throws: its stone goes where he looks", to.distance_to(where) < 3.0, "%.1f m off" % to.distance_to(where))
	_check("Throws: that is no mark for him to get out of", run.clear_of_marks(to, 0.0) == null, "")
	_check("Throws: and it has his kit's colour, not theirs", theirs.is_empty() and (run.shots._flying[-1].mark as Node3D).get_meta(&"look") == &"mark_meteor", "%s" % theirs.size())
	await _seconds(run.tuning.slam_warning + 0.1)
	_check("Throws: on theirs", hits.size() == 1 and hits[0] >= 6, "%s" % [hits])
	camera.aim_override = null


## What the ram's marks mean he is told on the ground, not on its back.
func _check_hint() -> void:
	await _begin(&"three")
	await _get_on()
	said.clear()
	run.habit.left = 0.0
	for i in 120:
		await physics_frame
		if run.habit.step != KitCharge.WAITS:
			break
	_check("Told: nothing about getting out of its way while he is up on it", run.habit.step != KitCharge.WAITS and ride.is_on and said.is_empty() and run.habit.told == 0, "%s" % [said])


func _check_runs() -> void:
	await _begin(&"three")
	_check("Runs: it is that one", run.clast_kind() == &"ram", run.clast_kind())
	var charge: KitCharge = run.habit as KitCharge
	charge.left = 30.0
	var road: Vector3 = run.breaker_way
	await _get_on()
	var turned: Vector3 = road.rotated(Vector3.UP, deg_to_rad(40.0))
	camera.aim_override = taln.global_position + turned * 60.0
	while charge.step == KitCharge.WAITS:
		await physics_frame
	await _ticks(20)
	_check("Runs: where he looks", rad_to_deg(charge.way.angle_to(turned)) < 6.0, "%.0f° off" % rad_to_deg(charge.way.angle_to(turned)))
	camera.aim_override = taln.global_position - road * 60.0
	await _ticks(4)
	_check("Runs: but it doesn't turn round for him", rad_to_deg(charge.way.angle_to(road)) < tuning.turns_deg + 1.0, "%.0f°" % rad_to_deg(charge.way.angle_to(road)))
	camera.aim_override = taln.global_position + turned * 60.0
	var from: Vector3 = it.global_position
	while charge.step == KitCharge.MARKS:
		await physics_frame
	var worst: float = 0.0
	var on_it: bool = true
	while charge.step == KitCharge.RUNS:
		await physics_frame
		worst = maxf(worst, _off_it())
		on_it = on_it and ride.is_on
	_check("Runs: he stays on it all the way", on_it and worst < it.radius, "%.1f m from its middle at most, %.0f m far" % [worst, it.global_position.distance_to(from)])
	_check("Runs: farther than by itself", it.global_position.distance_to(from) > charge.tuning.dash + 1.0 or charge.ends.keys() != [&"nothing"], "%s" % charge.ends)


## Into a wall with him on it.
func _check_flung() -> void:
	await _begin(&"three")
	var charge: KitCharge = run.habit as KitCharge
	charge.left = 30.0
	await _get_on()
	var way: Vector3 = run.breaker_way
	camera.aim_override = taln.global_position + way * 60.0
	run.earth().stone = 40.0
	run.earth().raise_wall(run.earth().across(it.global_position + way * 13.0, KitTaln.bearing_of(way), 5))
	var before: float = it.hp
	while charge.step != KitCharge.STUCK:
		await physics_frame
	await _ticks(2)
	_check("Flung: it runs into a wall of his, and that hurts it", charge.ends.has(KitHabit.WALL) and before - it.hp >= charge.tuning.wall_damage, "%.0f, %s" % [before - it.hp, charge.ends])
	_check("Flung: he goes on over its front", not ride.is_on and offs.size() == 1 and offs[0] and taln.velocity.dot(way) > 8.0 and taln.velocity.y > 5.0, "%.0v" % taln.velocity)


func _check_at_the_well() -> void:
	await _begin()
	run._walk_leg = -1
	it.global_position = run.well_at() + Vector3(0.0, 0.0, -KitRun.STONE_IN + 0.5)
	await _ticks(3)
	await _get_on()
	_check("Well: he gets up on it while it strikes, and the blows left are what he is told", run.strikes_well and ride.is_on and run.aim_text() == KitText.AIM_WALKS_THERE % 3, run.aim_text())


func _check_not_there() -> void:
	await _begin(&"stair")
	taln.reset_body(it.global_position + Vector3.UP * (it.tall() + 0.2))
	await _ticks(20)
	_check("Not on the one from below", run.clast_kind() == &"hand" and not ride.is_there() and not ride.is_on, "")
	scene = KitMapLayout.scene_of(&"two")
	await _fresh()
	ride = run.ride
	it = run.breaker
	it.open_up()
	taln.reset_body(it.global_position + Vector3.UP * (it.tall() + 0.2))
	await _ticks(20)
	_check("Not while it kneels: it is a stone like any other", not ride.is_on and it.ridden == 1.0 and taln.global_position.y > it.tall() - 0.1, "")


func _check_told() -> void:
	Meta.state().kit_hints.clear()
	await _begin()
	var hud: KitHud = run.get_node(^"KitHud")
	var titles: Array = ([hud._card_name.text] if hud._card.visible else []) + hud._cards.map(func(one: Array) -> String: return one[0])
	_check("Told: the first time it walks there is a card, right after the one about the Well", titles.find(KitText.RIDE_CARD[0]) == titles.find(KitText.WALKS_CARD[0]) + 1 and titles.has(KitText.WALKS_CARD[0]), "%s" % [titles])
	await _get_on()
	_check("Told: up there, what that is good for", run.aim_text() == KitText.RIDE_AIM[&"throws"], run.aim_text())
	await process_frame
	await process_frame
	hud._cards = hud._cards.filter(func(one: Array) -> bool: return not hud._is_taken(one))
	_check("Told: and nobody has to tell him any more", not hud._cards.any(func(one: Array) -> bool: return one[0] == KitText.RIDE_CARD[0]), "")
	for text: String in KitText.RIDE_AIM.values() + [KitText.RIDE_SHAKES]:
		_check("Told: short enough: %s" % text, text.length() < 60, "%d" % text.length())
	_check("Told: what they say up there is a remark, which a call cuts short", KitTalk.is_remark(KitTalk.ON_IT) and KitTalkText.pieces(KitTalk.ON_IT).size() >= 5, "%d" % KitTalkText.pieces(KitTalk.ON_IT).size())


## It comes down with him on it.
func _check_down() -> void:
	Meta.state().goes_on = true
	scene = KitMapLayout.scene_of(&"two")
	await _fresh()
	ride = run.ride
	it = run.breaker
	for stone in run.outposts:
		stone.hurt(1.0e9, stone.global_position)
	await _ticks(3)
	run._rise()
	_quiet(run.well_at())
	await _ticks(60)
	await _get_on()
	var was: bool = ride.is_on
	it.hurt(1.0e9, it.global_position)
	await _ticks(90)
	_check("Down: it falls apart under him, and he comes down", was and not ride.is_on and not run.over and taln.global_position.y < 2.0, "%.1f m up" % taln.global_position.y)
	Meta.state().goes_on = false


func _check_before() -> void:
	tuning.on = false
	await _begin()
	taln.reset_body(it.global_position + Vector3.UP * (it.tall() + 0.2))
	await _ticks(60)
	_check("Before: switched off nobody carries him, and it hurts as ever", not ride.is_on and it.ridden == 1.0, "")
	tuning.on = true
