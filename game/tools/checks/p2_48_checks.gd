extends "res://tools/checks/p2_41_base.gd"
## P2-48 (spec v1.63): the kits he has put away choose by what he is doing,
## and stay out of his way. What each does by itself at all is p2_41_kits'.
##
## Run: <godot console exe> --headless --fixed-fps 60 --path game --script res://tools/checks/p2_48_checks.gd

const LEFT := &"left"


func _run() -> void:
	await _fresh(&"plague", true)
	await _check_sense()
	await _check_meteor()
	await _check_plague()
	await _check_earth()
	await _check_army()
	await _check_breaker()


## He shoots along the way he looks, at nobody in particular.
func _shoot_for(seconds: float) -> void:
	hands.press(LEFT)
	await _seconds(seconds)
	hands.release(LEFT)


func _face(yaw: float) -> void:
	camera.aim_override = null
	camera.yaw = yaw


func _check_sense() -> void:
	_quiet()
	_face(0.0)
	await _ticks(2)
	var sense: KitSense = run.sense
	_check("Sense: what he looks along, and what is behind him", sense.in_lane(OPEN + Vector3(0, 0, -20)) and not sense.in_lane(OPEN + Vector3(8, 0, -20))
			and not sense.in_lane(OPEN + Vector3(0, 0, 6)) and sense.is_behind(OPEN + Vector3(0, 0, 6)) and not sense.is_behind(OPEN + Vector3(0, 0, -6)), "")
	_check("Sense: a wall where his camera is would be before his eyes", sense.in_view(OPEN + Vector3(0, 0, 5)) and not sense.in_view(OPEN + Vector3(0, 0, 9.5))
			and sense.in_view(OPEN + Vector3(0, 0, -15)), "")
	run.take_kit(run.meteor())
	_check("Sense: with a kit that doesn't shoot he only needs the ground close by", not sense.in_view(OPEN + Vector3(0, 0, -15)) and sense.in_view(OPEN + Vector3(0, 0, -5)), "")
	var walker: int = _put(run.walker, OPEN + Vector3(9, 0, -9))
	var slinger: int = _put(run.slinger, OPEN + Vector3(9, 0, -10))
	var back: int = _put(run.walker, OPEN + Vector3(0, 0, 10))
	await _ticks(2)
	_check("Sense: whoever throws, or comes at his back, matters more", sense.worth(slinger) > sense.worth(walker) + 1.0 and sense.worth(back) > sense.worth(walker) + 1.0,
			"%.1f, %.1f, %.1f" % [sense.worth(walker), sense.worth(slinger), sense.worth(back)])
	run.meteor().throw_to(OPEN + Vector3(0, 0, -25))
	await _ticks(4)
	_check("Sense: they know where he will come down", sense.he_lands_on(OPEN + Vector3(0, 0, -25), 0.5) and not sense.he_lands_on(OPEN, 0.5), "%s" % sense.landing())
	await _until_down()


func _check_meteor() -> void:
	var meteor: MeteorKit = run.meteor()
	_quiet()
	run.take_kit(run.plague())
	_face(0.0)
	var ahead: Array[int] = []
	for i in 8:
		ahead.append(_put(run.brute, OPEN + Vector3(i % 4 - 1.5, 0, -14 - i / 4 * 1.5)))
	var fell := {"n": 0}
	var count := func(ability: StringName, by_itself: bool) -> void: fell.n += int(by_itself and ability == Kit.RIGHT)
	meteor.used.connect(count)
	hands.press(LEFT)
	await _ticks(3)
	meteor.auto_on = true
	meteor._auto_left = 0.0
	await _seconds(3.0)
	var at_his: int = fell.n
	for i in 6:
		_put(run.walker, OPEN + Vector3(i % 3 * 0.8 + 6.0, 0, 6 + i / 3))
	await _seconds(1.0)
	hands.release(LEFT)
	_check("Meteor: no stone on those he shoots at, one on those behind him", at_his == 0 and fell.n == 1, "%d, then %d" % [at_his, fell.n])
	meteor.used.disconnect(count)

	_quiet()
	run.take_kit(run.plague())
	meteor.cooldowns.clear()
	for i in 4:
		_put(run.walker, OPEN + Vector3(i - 1.5, 0, -3))
	await _ticks(2)
	meteor.auto_on = true
	meteor.on_left(OPEN)
	_check("Meteor: a Cairn of its own leaves his ready", meteor._cairn != null and meteor.is_ready(MeteorKit.CAIRN),
			"%.1f s" % meteor.cooldowns.get(MeteorKit.CAIRN, 0.0))


func _check_plague() -> void:
	var plague: PlagueKit = run.plague()
	_quiet()
	run.take_kit(run.meteor())
	_face(0.0)
	_put(run.walker, OPEN + Vector3(-3, 0, -10))
	var slinger: int = _put(run.slinger, OPEN + Vector3(4, 0, -16))
	await _ticks(2)
	_check("Plaguebringer: a thorn for whoever throws, before somebody nearer", plague._thorn_for() == slinger, "")

	_quiet()
	var hidden: int = _put(run.slinger, OPEN + Vector3(0, 0, -14))
	run.earth().stone = 60.0
	run.earth().raise_wall(run.earth().across(OPEN + Vector3(0, 0, -7), 0.0, 5))
	await _ticks(3)
	var none: int = plague._thorn_for()
	_check("Plaguebringer: no thorn into a wall", none == -1 and swarm.is_enemy_alive(hidden), "%d" % none)

	_quiet()
	for i in 14:
		var slot: int = _put(run.brute, OPEN + Vector3(i % 4 - 1.5, 0, 5 + i / 4))
		swarm.infect_enemy(slot, -1)
	for i in 6:
		_put(run.walker, OPEN + Vector3(-9 + i % 3, 0, -12 - i / 3))
	await _ticks(2)
	var did: Array[StringName] = []
	var note := func(ability: StringName, by_itself: bool) -> void:
		if by_itself:
			did.append(ability)
	plague.used.connect(note)
	plague.auto_on = true
	plague._auto_burst_left = 0.0
	plague._auto_spores_left = 0.0
	await _seconds(1.5)
	plague.used.disconnect(note)
	_check("Plaguebringer: it bursts and throws spores, and both are ready when he takes it", PlagueKit.BURST in did and PlagueKit.SPORES in did
			and plague.is_ready(PlagueKit.BURST) and plague.is_ready(PlagueKit.SPORES), "%s" % [did])

	_quiet()
	for i in 14:
		var slot: int = _put(run.brute, OPEN + Vector3(i % 4 - 1.5, 0, -20 - i / 4))
		swarm.infect_enemy(slot, -1)
	await _ticks(2)
	var before: bool = plague._burst_helps()
	run.meteor().throw_to(OPEN + Vector3(0, 0, -21))
	await _ticks(4)
	_check("Plaguebringer: no burst while he comes down on them himself", before and not plague._burst_helps(), "")
	await _until_down()


func _check_earth() -> void:
	var earth: EarthKit = run.earth()
	var at := Vector3(-15, 0, -56)
	_quiet(at)
	run.take_kit(run.plague())
	_face(PI)
	earth.stone = 60.0
	earth.auto_on = true
	earth._auto_left = 0.0
	for i in 8:
		_put(run.walker, Vector3(-19 + i, 0, -71))
	await _seconds(1.0)
	var seen: int = 0
	var up: int = earth.walls.size()
	for wall in earth.walls:
		for block in wall.blocks:
			seen += int(run.sense.in_view(block.global_position))
	_check("Earthshaper: a wall at his back stands beyond his camera", up == 1 and seen == 0, "%d wall, %d blocks before his eyes" % [up, seen])
	var had: float = earth.stone
	_face(0.0)
	await _seconds(0.7)
	_check("Earthshaper: he turns to shoot and it goes down, some stone comes back, nobody gets up out of it", earth.walls.is_empty() and earth.stone > had + 2.0
			and run.structures().count(&"kit_warden") == 0, "%.0f to %.0f stone" % [had, earth.stone])

	_quiet(at)
	_face(0.0)
	earth.stone = 60.0
	var his: KitWall = earth.raise_wall(earth.across(at + Vector3(0, 0, -8), 0.0, 5))
	var its: KitWall = earth.raise_wall(earth.across(at + Vector3(4, 0, 16), 0.0, 3))
	its.is_auto = true
	earth.auto_on = true
	await _seconds(earth.tuning.auto_idle + 1.5)
	_check("Earthshaper: nobody near, its own wall goes down; his stays, in his way or not", earth.walls.size() == 1 and earth.walls[0] == his, "%d left" % earth.walls.size())


func _check_army() -> void:
	var summon: SummonKit = run.summon()
	_quiet()
	run.take_kit(run.plague())
	_face(0.0)
	for i in 6:
		summon._stand(&"hound", OPEN + Vector3(i - 2.5, 0, -4))
	await _shoot_for(2.0)
	var before: int = summon.army().filter(func(u: KitUnit) -> bool: return run.sense.in_lane(u.global_position, 0.55)).size()
	_check("Summoner: they walk beside him, none before what he aims at", before == 0 and summon.army().size() == 6, "%d of %d" % [before, summon.army().size()])

	# From his left to somebody on his right: round behind him.
	_quiet()
	var hound: KitUnit = summon._stand(&"hound", OPEN + Vector3(-4, 0, -1))
	var prey: int = _put(run.brute, OPEN + Vector3(7, 0, -4))
	hands.press(LEFT)
	var crossed: bool = false
	var least: float = INF
	for i in 150:
		await physics_frame
		if not is_instance_valid(hound):
			break
		least = minf(least, hound.global_position.distance_to(swarm.get_enemy_position(prey)))
		crossed = crossed or run.sense.in_lane(hound.global_position, 0.5)
	hands.release(LEFT)
	_check("Summoner: a hound goes round behind him and gets there", not crossed and least < 3.0, "%.1f m from it" % least)

	_quiet()
	run.take_kit(summon)
	summon._stand(&"shield", OPEN + Vector3(0, 0, -3))
	await _seconds(1.5)
	_check("Summoner: in his hand they still walk in front of him", run.sense.ahead_and_aside(summon.army()[0].global_position).x > 3.0, "")

	_quiet()
	run.take_kit(run.meteor())
	var stands: KitUnit = summon._stand(&"shield", OPEN + Vector3(8, 0, -8))
	stands.order(OPEN + Vector3(8, 0, -8), 0.0)
	run._slams.append({"at": OPEN + Vector3(8.5, 0, -8), "left": run.tuning.slam_warning})
	await _seconds(run.tuning.slam_warning + 0.1)
	_check("Summoner: they step out of a marked circle", is_instance_valid(stands) and stands.hp >= stands.max_hp - 0.1, "%.0f of %.0f" % [stands.hp, stands.max_hp])


func _check_breaker() -> void:
	var summon: SummonKit = run.summon()
	_quiet()
	run.take_kit(summon)
	summon._stand(&"shield", OPEN + Vector3(1, 0, -3))
	await _ticks(2)
	hands.press(&"right")
	await _ticks(2)
	hands.release(&"right")
	var placed: KitUnit = summon.army()[0]
	var post: Vector3 = placed.post
	var loose: KitUnit = summon._stand(&"shield", OPEN + Vector3(-1, 0, 2))
	run.take_kit(run.plague())
	run.breaker_walks = true
	summon.auto_on = true
	summon._auto_left = 0.0
	summon._auto_boss_left = 0.0
	await _seconds(0.5)
	_check("Summoner: the breaker walks, and whoever he placed stays there", placed.is_placed and placed.has_post and placed.post.is_equal_approx(post)
			and loose.has_post and loose.post.distance_to(run.breaker.global_position) < run.breaker.radius + 4.0, "%.0f m off" % loose.post.distance_to(run.breaker.global_position))
	run.breaker_walks = false
	run.take_kit(summon)
	hands.press(&"r")
	hands.release(&"r")
	await _ticks(2)
	_check("Summoner: called back, he is like the others", not placed.is_placed or not summon.knows(SummonKit.CALL), "")
