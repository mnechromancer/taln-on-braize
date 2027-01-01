extends "res://tools/checks/p2_41_base.gd"
## P2-175 (spec v2.86): what his own blows look like. A thorn is seen on its way from his hand
## and stays in whoever it struck, a bolt goes to whom it struck and the one it marks has a
## sign, his fist leaves one crescent, from one side and from the other; light where each of
## them strikes, less of it for a kit on auto; what he raises, pushes and crushes throws up
## dust; what a Cairn draws in; loose stone on every map of Braize, off its roads; none of it
## when it is switched off or a run begins again, and that nobody is struck harder for it.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_175_checks.gd

var tuning: KitHitsTuning = KitHits.tuning
var hits: KitHits


func _run() -> void:
	await _check_thorn()
	await _check_bolt()
	await _check_fist()
	await _check_spikes()
	await _check_walls()
	await _check_cairn()
	await _check_comes()
	await _check_burst()
	await _check_off()
	await _check_ground()
	print("\nMANUAL  Each kit's left button into a crowd, a wall pushed into a ledge with twenty before it, Burst with twenty sick: whether it is too much.")


func _begin(first: StringName) -> void:
	await _fresh(first)
	hits = run.hits
	hits.clear()


func _stars(of: KitHits = hits) -> int:
	return of._stars.filter(func(one: Dictionary) -> bool: return one.left > 0.0).size()


func _clouds() -> int:
	return hits._next_cloud


func _check_thorn() -> void:
	print("-- A thorn")
	await _begin(&"plague")
	var at: Vector3 = taln.global_position + Vector3(0, 0, -12)
	var slot: int = _put(run.walker, at)
	_look_at(at + Vector3.UP * 0.9)
	await _ticks(2)
	hands.press(&"left")
	await _ticks(1)
	hands.release(&"left")
	await _ticks(2)
	var shot: KitHits.Shot = hits._shots[posmod(hits._next_shot - 1, KitHits.SHOTS)]
	_check("it is seen on its way, from beside him", shot.left > 0.0 and shot.from.distance_to(hits.hand()) < 0.5 and shot.from.distance_to(taln.global_position) < 2.0 and shot.gone > 0.5, "%.1f m on its way" % shot.gone)
	_check("there is light at his hand", _stars() >= 1, "%d" % _stars())
	await _ticks(20)
	_check("it is in whoever it struck", hits.stuck() == 1 and swarm.is_enemy_infected(slot), "%d" % hits.stuck())
	var one: Dictionary = hits._stuck.filter(func(it: Dictionary) -> bool: return it.left > 0.0)[0]
	_check("on the front of them, not beside them", Vector2(one.at.x, one.at.z).length() < swarm.get_enemy_type(slot).radius + 0.05 and one.at.z > 0.0 and one.at.y > 0.2, str(one.at))
	await _ticks(3)
	_check("and its way is gone from the picture", not shot.line.visible and not shot.head.visible, "")
	swarm.strike(slot, 1.0e9, Damage.Type.KINETIC, Vector3.ZERO)
	await _ticks(3)
	_check("whoever falls has none any more", hits.stuck() == 0, "%d" % hits.stuck())
	hits.clear()
	_look_at(taln.global_position + Vector3(0, 40, -40))
	hands.press(&"right")
	await _seconds(0.5)
	hands.press(&"left")
	await _ticks(1)
	hands.release(&"left")
	await _ticks(2)
	_check("none at his hand where he looks past it, with the sight", run.camera().sighted and hits._shots.any(func(it: KitHits.Shot) -> bool: return it.left > 0.0 and it.gone > 0.5) and _stars() == 0, "%d" % _stars())
	hands.release(&"right")


func _check_bolt() -> void:
	print("-- A bolt")
	await _begin(&"summon")
	var at: Vector3 = taln.global_position + Vector3(0.35, 0, -10)
	var slot: int = _put(run.walker, at)
	_look_at(taln.global_position + Vector3(0, 1.0, -10))
	await _ticks(2)
	_check("nobody has a sign over them before", not hits._sign.visible, "")
	hands.press(&"left")
	await _ticks(1)
	hands.release(&"left")
	var lit: Array = hits._zags.filter(func(one: Dictionary) -> bool: return one.left > 0.0)
	_check("it is there at once, in pieces that go from side to side", lit.size() >= 5, "%d" % lit.size())
	var near: float = INF
	for one: Dictionary in lit:
		var node: MeshInstance3D = one.node
		near = minf(near, (node.global_position - node.global_basis.z * 0.5).distance_to(hits.on_body(slot, Vector3(0, 1, 0), Vector3.FORWARD)))
	_check("it ends on whoever it struck, though he aimed beside them", near < 0.7, "%.2f m off" % near)
	await _ticks(4)
	if swarm.is_enemy_alive(slot):
		_check("whom it marked has a sign over their head", hits._sign.visible and run.summon().marked == slot and hits._sign.global_position.y > swarm.get_enemy_type(slot).body_height and Vector2(hits._sign.global_position.x - at.x, hits._sign.global_position.z - at.z).length() < 0.6, str(hits._sign.global_position))
	else:
		_check("whom it marked has a sign over their head", false, "it fell at once")
	await _seconds(tuning.bolt_seconds + 0.1)
	_check("and the bolt is gone", hits._zags.all(func(one: Dictionary) -> bool: return not (one.node as MeshInstance3D).visible), "")
	swarm.strike(slot, 1.0e9, Damage.Type.KINETIC, Vector3.ZERO)
	await _ticks(3)
	_check("nobody has a sign once they are down", not hits._sign.visible, "")


func _check_fist() -> void:
	print("-- His fist")
	await _begin(&"meteor")
	for i in 12:
		_put(run.walker, taln.global_position + Vector3((i % 6) * 0.6 - 1.5, 0, -1.6 - (i / 6) * 0.7))
	_look_at(taln.global_position + Vector3(0, 0, -3))
	await _ticks(2)
	var sides: Array[float] = []
	for i in 2:
		hits.clear()
		hands.press(&"left")
		await _ticks(2)
		hands.release(&"left")
		var one: Dictionary = hits._slashes[posmod(hits._next_slash - 1, KitHits.SLASHES)]
		sides.append(signf((one.node as MeshInstance3D).global_basis.determinant()))
		if i == 0:
			_check("it leaves one crescent as long as his reach", one.since < 1.0 and (one.node as MeshInstance3D).visible and absf((one.node as MeshInstance3D).global_basis.z.length() - run.meteor().tuning.strike_reach) < 0.05, "")
			_check("and light on those it struck, not on every one of them", _stars() >= 3 and _stars() <= tuning.stars_most, "%d" % _stars())
		await _seconds(0.7)
	_check("once from one side, once from the other", sides[0] * sides[1] < 0.0, str(sides))
	_check("and it is gone", hits._slashes.all(func(one: Dictionary) -> bool: return not (one.node as MeshInstance3D).visible), "")


func _check_spikes() -> void:
	print("-- Spikes")
	await _begin(&"earth")
	var place := run.get_node(^"KitPlace") as KitPlace
	_put(run.walker, taln.global_position + Vector3(0, 0, -4))
	_look_at(taln.global_position + Vector3(0, 0, -6))
	await _ticks(2)
	var drawn: int = place.marks.drawn
	hands.press(&"left")
	await _ticks(2)
	hands.release(&"left")
	await _seconds(0.4)
	_check("the ground breaks where they come up", place.marks.drawn - drawn >= 3, "%d" % (place.marks.drawn - drawn))


func _wall(many: int, at: Vector3) -> KitWall:
	var places: Array[Vector3] = []
	for i in many:
		places.append(taln.global_position + Vector3((i - (many - 1) * 0.5) * run.earth().tuning.block_radius * 1.8, 0.0, 0.0) + at)
	return run.earth().raise_wall(places)


func _check_walls() -> void:
	print("-- A wall")
	await _begin(&"earth")
	run.earth().stone = 99.0
	var before: int = _clouds()
	var wall: KitWall = _wall(5, Vector3(0, 0, -5))
	_check("it comes up in dust, all along its foot", _clouds() != before and hits._clouds[before].emitting and hits._clouds[before].emission_box_extents.x > 2.0, "%.1f m" % (hits._clouds[before].emission_box_extents.x * 2.0))
	await _seconds(0.5)
	before = _clouds()
	wall.push(Vector3.FORWARD, 14.0, 8.0)
	await _ticks(30)
	var made: int = posmod(_clouds() - before, KitHits.CLOUDS)
	_check("and leaves some behind it on its way, not at every step", made >= 3 and made <= 8, "%d in half a second" % made)
	await _seconds(0.6)
	# Against the edge of the map, with some of them before it.
	await _begin(&"earth")
	run.earth().stone = 99.0
	taln.reset_body(run.open_near(Vector3(0, 0, run.map_rect.position.y + 14.0)))
	wall = _wall(5, Vector3(0, 0, -4))
	await _seconds(0.5)
	for i in 12:
		_put(run.walker, wall.middle() + Vector3((i % 6) * 1.0 - 2.5, 0.0, -2.2 - (i / 6) * 1.0), false)
	hits.clear()
	var shaken: float = camera.trauma()
	wall.push(Vector3.FORWARD, 16.0, 30.0)
	var saw: int = 0
	var hardest: float = shaken
	for i in 90:
		await _ticks(1)
		hardest = maxf(hardest, camera.trauma())
		if not wall.is_going():
			saw = _stars()
			break
	_check("whoever it crushes, there is light along its front", wall.crushed > 3 and saw >= 3 and saw <= tuning.stars_most, "%d crushed, %d lights" % [wall.crushed, saw])
	_check("and he feels it more than an empty one", hardest > 0.4, "%.2f" % hardest)


func _check_cairn() -> void:
	print("-- A Cairn")
	await _begin(&"meteor")
	_check("he can set one", run.meteor().set_cairn(taln.global_position + Vector3(0, 0, -8)), "")
	await _ticks(2)
	var cairn: KitCairn = run.meteor()._cairn
	var draws := cairn.get_node_or_null(^"Draws") as CPUParticles3D
	_check("what lies about goes in to it, from as far as they hear it", draws != null and draws.emitting and is_equal_approx(draws.emission_ring_radius, cairn.pull_radius) and draws.radial_accel_max < 0.0, "")
	_check("and is there before it would come out on the other side", draws != null and 0.5 * tuning.draws_in * draws.lifetime * draws.lifetime <= cairn.pull_radius, "")


func _check_comes() -> void:
	print("-- Somebody who comes up")
	await _begin(&"summon")
	var streak: int = run.fx._next_streak
	run.summon()._stand(&"hound", taln.global_position + Vector3(3, 0, -3))
	_check("in a line of light", run.fx._next_streak != streak, "")


func _check_burst() -> void:
	print("-- Burst and spores")
	await _begin(&"plague")
	var slot: int = _put(run.walker, taln.global_position + Vector3(0, 0, -8))
	swarm.infect_enemy(slot, 1)
	await _ticks(2)
	hits.clear()
	run.plague().burst(slot)
	_check("whoever bursts goes off with light", _stars() == 1, "%d" % _stars())
	var husk: Node3D = run.shots._take(&"spores")
	_check("spores are thrown in a husk", husk.get_child_count() >= 3, "%d" % husk.get_child_count())
	run.shots.unmark(husk)
	# On auto it shows less.
	hits.clear()
	hits.strikes(&"thorn", taln.global_position, Vector3.FORWARD, Color.WHITE)
	hits.strikes(&"thorn", taln.global_position, Vector3.FORWARD, Color.WHITE, false, true)
	var wide: Array = hits._stars.filter(func(one: Dictionary) -> bool: return one.left > 0.0).map(func(one: Dictionary) -> float: return (one.node as MeshInstance3D).scale.x)
	var sick_kit: PlagueKit = run.plague()
	var steps: int = sick_kit.step
	var seen: Array[float] = []
	for step: int in [0, 3]:
		sick_kit.step = step
		hits.strikes(&"pop", OPEN, Vector3.UP, sick_kit.color())
		seen.append((hits._stars[wrapi(hits._next_star - 1, 0, KitHits.STARS)].node as Node3D).scale.x)
	sick_kit.step = steps
	_check("a kit that hits harder shows more", absf(seen[1] / seen[0] - 1.0 - tuning.step_times * 3.0) < 0.01, "%s" % [seen])
	_check("a kit that does it by itself shows less", wide.size() == 2 and wide.min() < wide.max() * 0.8, str(wide))
	var was: float = PlaySettings.flashes
	hits.clear()
	PlaySettings.flashes = 0.0
	hits.strikes(&"thorn", taln.global_position, Vector3.FORWARD, Color.WHITE)
	var less: float = (hits._stars[posmod(hits._next_star - 1, KitHits.STARS)].node as MeshInstance3D).scale.x
	PlaySettings.flashes = was
	_check("and with no white flashes it is smaller too", less < wide.max() * 0.8, "%.2f" % less)


## What one blow of each left button takes off, with it and without.
func _check_off() -> void:
	print("-- Switched off")
	var took: Dictionary[bool, Array] = {}
	for on: bool in [true, false]:
		tuning.on = on
		took[on] = []
		for kit: StringName in [&"meteor", &"plague", &"earth", &"summon"]:
			await _begin(kit)
			var slot: int = _put(run.walker, taln.global_position + Vector3(0, 0, -2.5 if kit == &"meteor" else -5.0))
			_look_at(taln.global_position + Vector3(0, 0.9, -5))
			await _ticks(2)
			var was: float = swarm.get_enemy_hp(slot)
			hands.press(&"left")
			await _ticks(2)
			hands.release(&"left")
			await _ticks(14)
			took[on].append(snappedf(was - (swarm.get_enemy_hp(slot) if swarm.is_enemy_alive(slot) else 0.0), 0.1))
			if not on:
				_check("%s: nothing of it is there" % kit, _stars() == 0 and hits.stuck() == 0 and not hits._sign.visible and hits._zags.all(func(one: Dictionary) -> bool: return one.left <= 0.0), "")
	tuning.on = true
	_check("nobody is struck harder for it", took[true] == took[false] and took[true].all(func(much: float) -> bool: return much > 0.0), "%s and %s" % [took[true], took[false]])
	await _begin(&"plague")
	hits.strikes(&"thorn", taln.global_position, Vector3.FORWARD, Color.WHITE)
	hits.breaks(taln.global_position, 1.0)
	hits.clear()
	_check("a run that begins again has none of the last one's", _stars() == 0 and hits._breaks.is_empty() and hits.stuck() == 0, "")


func _check_ground() -> void:
	print("-- The ground")
	var maps: Array[StringName] = [&"two", &"three", &"round", &"turns", &"stones", &"view", &"gaps", &"field", &"gates", &"descent", &"stair", &"count"]
	var bare: Array[String] = []
	var wrong: Array[String] = []
	var most: int = 0
	var was: String = scene
	for map in maps:
		scene = KitMapLayout.scene_of(map)
		await _fresh(&"meteor")
		var place := run.get_node(^"KitPlace") as KitPlace
		most = maxi(most, place.loose.size())
		if place.loose.size() < 100:
			bare.append("%s: %d" % [map, place.loose.size()])
		# Where the gates are the road goes elsewhere every few minutes.
		for column in place.loose if map != &"gates" else [] as Array[KitDress.Column]:
			var at: Vector3 = column.at.origin
			var off: float = INF
			for road in run.layout.roads:
				off = minf(off, road.off_all(at))
			if off < place.tuning.loose_off_roads - 1.6 or at.distance_to(run.well_at()) < place.tuning.loose_off_well - 1.6:
				wrong.append("%s: %s" % [map, at])
				break
			var high: float = (column.at.basis * Vector3(0.0, 1.0, 0.0)).y
			if high > 1.0:
				wrong.append("%s: %.1f m high" % [map, high])
				break
	_check("every map of Braize has loose stone on it", bare.is_empty(), "%s, at most %d pieces" % [", ".join(bare), most])
	_check("off its roads and the Well, and none as high as he is", wrong.is_empty(), ", ".join(wrong))
	scene = KitMapLayout.scene_of(&"lake")
	await _fresh(&"meteor")
	_check("Roshar has its grass and none of this", (run.get_node(^"KitPlace") as KitPlace).loose.is_empty(), "")
	scene = was
