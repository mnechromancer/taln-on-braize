extends "res://tools/checks/p2_41_base.gd"
## P2-66 and P2-67 checks: the pillars he brings down on the four-kit run (spec
## v1.81), and coming up on top of a stone from under the map (v1.82).
## How fast he has to be, where it falls, whom it strikes and how its pieces go
## on, what it does to a Fortress, what is shown before he throws himself, what
## is left of it and that it grows again, and a wave on its way round one.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_66_checks.gd

const STONES := "res://scenes/kit_run_stones.tscn"

var pillar: KitStone
var foot: Vector3
## A place on the road beside it.
var open: Vector3


func _run() -> void:
	scene = STONES
	await _fresh(&"meteor", false)
	pillar = _alone()
	foot = pillar.global_position
	await _check_slow()
	await _check_falls()
	await _check_again()
	await _check_shown()
	await _check_fortress()
	await _check_wave()
	await _check_maps()
	await _check_wall()
	await _check_on_top()
	print("\nMANUAL  A pillar that goes over, its pieces, and another that grows, from every view.")


## One of the pillars in the road with open ground on both sides of it.
func _alone() -> KitStone:
	var best: KitStone
	var most: float = 0.0
	for node: Node in run.get_node(^"Map").get_children():
		var one := node as KitStone
		if one == null or one.radius <= 0.0 or one.global_position.z > -40.0 or one.global_position.z < -110.0:
			continue
		var least: float = INF
		for other: Node in run.get_node(^"Map").get_children():
			if other is KitStone and other != one:
				least = minf(least, (other as KitStone).global_position.distance_to(one.global_position))
		if least > most:
			most = least
			best = one
	return best


## He comes into its south face this fast, thrown.
func _into(speed: float) -> void:
	taln.reset_body(foot + Vector3(0.0, 0.0, 3.2))
	taln.global_position.y = 2.2
	run.meteor().thrown = true
	taln.state = KitTaln.State.AIR
	taln.velocity = Vector3(0.0, 2.0, -speed)
	for i in 40:
		await physics_frame
		if taln.velocity.z > 0.0:
			break


func _stands_this_high() -> float:
	return run.top_of(foot)


func _check_slow() -> void:
	_quiet(foot + Vector3(0.0, 0.0, 6.0))
	await _into(KitPillars.tuning.speed - 1.5)
	await _ticks(4)
	_check("Pillar: too slow, and he only comes off it", run.pillars.count == 0 and taln.velocity.z > 5.0 and is_equal_approx(_stands_this_high(), pillar.height),
			"%d down, off it at %.1f m/s" % [run.pillars.count, taln.velocity.z])


func _check_falls() -> void:
	_quiet(foot + Vector3(0.0, 0.0, 6.0))
	var brute: SwarmType = run.brute
	var under: int = _put(brute, foot + Vector3(0.8, 0.0, -4.0))
	var ahead: int = _put(brute, foot + Vector3(-0.6, 0.0, -12.0))
	var beside: int = _put(brute, foot + Vector3(5.0, 0.0, -4.0))
	var behind_him: int = _put(brute, foot + Vector3(0.0, 0.0, 9.0))
	await _ticks(2)
	var full: float = swarm.get_enemy_hp(under)
	await _into(18.0)
	var up_yet: bool = is_equal_approx(swarm.get_enemy_hp(under), full)
	taln.global_position = foot + Vector3(12.0, 0.1, 12.0)
	taln.velocity = Vector3.ZERO
	await _seconds(KitPillars.tuning.seconds + 0.1)
	_check("Pillar: fast enough, and it falls the way he was going, on whoever is behind it", run.pillars.count == 1 and up_yet
			and swarm.get_enemy_hp(under) <= full - KitPillars.tuning.damage + 0.1 and is_equal_approx(swarm.get_enemy_hp(beside), full)
			and is_equal_approx(swarm.get_enemy_hp(behind_him), full),
			"%.0f of %.0f left, beside it %.0f, behind him %.0f" % [swarm.get_enemy_hp(under), full, swarm.get_enemy_hp(beside), swarm.get_enemy_hp(behind_him)])
	var missed: bool = is_equal_approx(swarm.get_enemy_hp(ahead), full)
	var once: float = swarm.get_enemy_hp(under)
	await _seconds(KitPillars.tuning.rolls_for + 0.1)
	_check("Pillar: its pieces go on and strike whoever they meet, nobody twice", missed and is_equal_approx(swarm.get_enemy_hp(ahead), full - KitPillars.tuning.rolls_damage)
			and is_equal_approx(swarm.get_enemy_hp(under), once) and run.pillars.under == 2,
			"%.0f of %.0f left, the first still %.0f, %d counted" % [swarm.get_enemy_hp(ahead), full, swarm.get_enemy_hp(under), run.pillars.under])
	_check("Pillar: a stump is left, and he can't bring that down", absf(_stands_this_high() - KitPillars.tuning.stump) < 0.05
			and not run.pillars.would_fall(pillar, Vector3(0.0, 0.0, -30.0)), "%.2f m high" % _stands_this_high())
	var place: KitPlace = run.find_children("*", "KitPlace", true, false)[0]
	var lies: KitFallen = place._fallen.get(pillar)
	var low: bool = lies != null
	var out: float = 0.0
	if lies:
		for piece in lies.pieces:
			var at: Vector3 = piece.origin
			low = low and at.y < 1.2
			out = maxf(out, foot.z - at.z)
	_check("Pillar: what is drawn of it lies on the ground, as far as its pieces went", low and out > 8.0 and out < 5.7 + KitPillars.tuning.rolls + 3.0,
			"%d pieces, the farthest %.1f m off" % [lies.pieces.size() if lies else 0, out])


func _check_again() -> void:
	var fallen: KitPillars.Fallen = run.pillars.fallen[0]
	fallen.clock = KitPillars.tuning.lies
	taln.reset_body(foot + Vector3(2.0, 0.0, 2.0))
	await _ticks(5)
	var waits: bool = not run.pillars.stands(pillar) and fallen.step == KitPillars.LYING
	taln.reset_body(foot + Vector3(9.0, 0.0, 9.0))
	await _seconds(KitPillars.tuning.grows + 0.1)
	var place: KitPlace = run.find_children("*", "KitPlace", true, false)[0]
	_check("Pillar: it grows again, once he is out of its way", waits and run.pillars.stands(pillar) and is_equal_approx(_stands_this_high(), pillar.height)
			and place._fallen.is_empty(), "%.1f m high" % _stands_this_high())
	await _into(18.0)
	await _ticks(10)
	var down: int = run.pillars.fallen.size()
	run.reset_for_cycle()
	await _ticks(2)
	_check("Pillar: a new run begins with all of them", down == 1 and run.pillars.fallen.is_empty() and run.pillars.count == 0
			and is_equal_approx(_stands_this_high(), pillar.height), "%d down before" % down)


func _check_shown() -> void:
	await _fresh(&"meteor", false)
	pillar = _alone()
	foot = pillar.global_position
	_quiet(foot + Vector3(0.0, 0.0, 20.0))
	var meteor: MeteorKit = run.meteor()
	_look_at(foot + Vector3(0.0, 0.0, -2.0))
	hands.press(&"right")
	await _seconds(0.8)
	var way: Dictionary = meteor.foreseen()
	var falls: Array = way.get("falls", [])
	await process_frame
	var fx: KitFx = run.fx
	var shown: int = fx._falls.filter(func(side: MeshInstance3D) -> bool: return side.visible).size()
	_check("Pillar: while he aims he sees where it would lie", falls.size() == 1 and shown == 3 and falls[0][1].z < foot.z - 10.0,
			"%d, %d lines" % [falls.size(), shown])
	hands.release(&"right")
	for i in 240:
		await physics_frame
		if run.pillars.count > 0:
			break
	var off: float = 99.0
	if run.pillars.count > 0 and not falls.is_empty():
		off = (KitPillars.line_of(pillar, run.pillars.fallen[0].toward)[1] - (falls[0][1] as Vector3)).length()
	_check("Pillar: and there it goes", off < 1.0, "%.2f m beside it" % off)


func _check_fortress() -> void:
	_quiet(foot + Vector3(0.0, 0.0, 20.0))
	var stone: KitFoeStone = run.outposts[0]
	var was: Vector3 = stone.global_position
	run.pillars.reset()
	stone.global_position = foot + Vector3(0.5, 0.0, -7.0)
	var full: float = stone.hp
	await _into(18.0)
	taln.reset_body(foot + Vector3(0.0, 0.0, 16.0))
	await _seconds(KitPillars.tuning.seconds + 0.1)
	_check("Pillar: on a Fortress it does more than he does himself", is_equal_approx(full - stone.hp, KitPillars.tuning.stone_damage),
			"%.0f of %.0f off" % [full - stone.hp, full])
	stone.global_position = was


## Thirty walkers come down the road past this pillar, round both its sides, and
## he throws himself at it once.
func _check_wave() -> void:
	run.pillars.reset()
	_quiet(foot + Vector3(0.0, 0.0, 19.0))
	run.pillars.count = 0
	await _ticks(2)
	for i in 30:
		_put(run.walker, foot + Vector3(sin(i * 2.4) * sqrt(i) * 0.62, 0.0, -13.0 + cos(i * 2.4) * sqrt(i) * 0.62), false)
	await _ticks(2)
	run.meteor().throw_to(foot + Vector3(0.0, 0.0, -2.0))
	await _seconds(4.0)
	var left: int = swarm.get_alive_count()
	_check("Pillar: a wave on its way round it loses half, and he is back on his own side", run.pillars.count >= 1 and left <= 15
			and taln.global_position.z > foot.z + 5.0, "%d of 30 left, he is at %s" % [left, taln.global_position - foot])


## Where they fall, and where they are cover or his marks.
func _check_maps() -> void:
	var fixed: Array[String] = []
	for file in DirAccess.get_files_at("res://data/map/kits"):
		if file.ends_with(".tres"):
			var layout: KitMapLayout = load("res://data/map/kits/" + file)
			if not layout.pillars_fall:
				fixed.append(String(layout.id))
	fixed.sort()
	_check("Pillar: it stays where it is cover from the storm or one of the nine in the ring", fixed == (["count", "eleven"] as Array[String]), str(fixed))


## The Earthshaper pushes a wall into it.
func _check_wall() -> void:
	await _fresh(&"earth", true)
	pillar = _alone()
	foot = pillar.global_position
	_quiet(foot + Vector3(0.0, 0.0, 12.0))
	var earth: EarthKit = run.earth()
	earth.stone = 20.0
	var under: int = _put(run.brute, foot + Vector3(0.5, 0.0, -4.0))
	await _ticks(2)
	var full: float = swarm.get_enemy_hp(under)
	var places: Array[Vector3] = [foot + Vector3(-1.3, 0.0, 7.0), foot + Vector3(0.0, 0.0, 7.0), foot + Vector3(1.3, 0.0, 7.0)]
	var wall: KitWall = earth.raise_wall(places)
	await _ticks(4)
	var had: float = earth.stone
	wall.push(Vector3.FORWARD, earth.tuning.push_speed, 20.0)
	await _seconds(2.0)
	_check("Pillar: a wall he pushes into it brings it down too, and what is left of it is stone for more", run.pillars.count == 1
			and swarm.get_enemy_hp(under) < full - 1.0 and absf(earth.stone - had - earth.tuning.stone_per_pillar) < 0.5,
			"%d down, %.0f of %.0f left, %.0f stone and then %.0f" % [run.pillars.count, swarm.get_enemy_hp(under), full, had, earth.stone])


## He goes under and comes up here.
func _come_up_at(at: Vector3) -> void:
	hands.release(&"under")
	taln.under_left = 0.0
	taln.reset_body(open)
	await _ticks(2)
	hands.press(&"under")
	await _ticks(20)
	taln.global_position = Vector3(at.x, 0.0, at.z)
	hands.release(&"under")
	await _until_down(3.0)
	await _ticks(4)


func _check_on_top() -> void:
	scene = "res://scenes/kit_run_view.tscn"
	await _fresh(&"plague", false)
	pillar = _alone()
	foot = pillar.global_position
	open = foot.move_toward(Vector3(0.0, 0.0, foot.z), 9.0)
	_quiet(open)
	await _come_up_at(foot + Vector3(0.7, 0.0, 0.2))
	var on_pillar: float = taln.global_position.y
	_check("On top: he comes up under a pillar and stands on it", absf(on_pillar - pillar.height) < 0.1 and taln.state == KitTaln.State.GROUND and run.is_up_high(),
			"%.2f m up, the pillar has %.1f" % [on_pillar, pillar.height])
	var shelf: KitStone
	for node: Node in run.get_node(^"Map").get_children():
		if node is KitStone and (node as KitStone).size.x > 0.0:
			shelf = node
	# Right at its edge, where half of him would hang over.
	await _come_up_at(shelf.global_position + Vector3(shelf.size.x * 0.5 - 0.05, 0.0, 3.0))
	_check("On top: and under high ground, with both feet on it", absf(taln.global_position.y - shelf.height) < 0.1 and run.is_up_high(),
			"%.2f m up, it has %.1f" % [taln.global_position.y, shelf.height])
	run.scent._physics_process(0.02)
	_check("On top: nobody comes for him there, they go on to the Well", run.scent.pull_radius == 0.0, "drawn from %.0f m" % run.scent.pull_radius)
	var plague: PlagueKit = run.plague()
	var full: Array[float] = []
	for up: bool in [true, false]:
		if not up:
			taln.reset_body(open)
			await _ticks(4)
		hands.press(&"right")
		await _ticks(roundi(plague.tuning.draw_seconds * 30.0) - 3)
		full.append(plague.drawn)
		hands.release(&"right")
		await _ticks(30)
	_check("On top: he draws twice as fast", absf(full[0] - 2.0 * full[1]) < 0.08 and full[0] > 0.8, "%.2f, on the ground %.2f" % full)
	await _come_up_at(open + Vector3(0.0, 0.0, -4.0))
	_check("On top: with nothing over him he comes up on the ground", taln.global_position.y < 0.1 and not run.is_up_high(), "%.2f m up" % taln.global_position.y)
