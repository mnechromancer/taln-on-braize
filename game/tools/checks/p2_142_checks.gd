extends "res://tools/checks/p2_41_base.gd"
## P2-142 (spec v2.56): the rings of stone that turn round the Well on Turning walls. Every
## stone goes on with its ring and the ways through go with it, for the swarm too; what a
## way that will be shut says before; whoever stands there; him on top, beside and before
## the end of a stone; that a Fortress turns each and that it stands still without it; the
## Thunderclast that goes straight through; the roads that go in by the ways that are open;
## none of it on another map.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_142_checks.gd

const MAP := &"turns"

var turns: KitTurns
var ground: StationGround
var inner: KitTurns.Ring
var outer: KitTurns.Ring


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_check_layout()
	await _check_start()
	await _check_warned()
	await _check_goes()
	await _check_caught()
	await _check_him()
	await _check_his()
	await _check_waves()
	await _check_fortress()
	await _check_broken()
	await _check_roads()
	await _check_again()
	await _check_elsewhere()
	print("\nMANUAL  Whether he sees which way is open and which will be, and that a Fortress turns a ring.")


func _begin() -> void:
	scene = KitMapLayout.scene_of(MAP)
	await _fresh(&"meteor", true)
	turns = run.turns
	ground = run.get_node(^"StationGround")
	inner = turns.rings[0]
	outer = turns.rings[1]
	_quiet(KitMapLayout.on_ground(run.layout.start))
	await _ticks(60)


## The middle of a ring's place.
func _place(ring: KitTurns.Ring, place: float) -> Vector3:
	var out: Vector2 = KitRing.out(ring.def.bearing(place)) * ring.def.radius
	return run.well_at() + Vector3(out.x, 0.0, out.y)


func _open_to_them(ring: KitTurns.Ring) -> Array[int]:
	var out: Array[int] = []
	for place in ring.def.places:
		var at: Vector3 = _place(ring, place)
		if not ground.is_blocked_at(at.x, at.z):
			out.append(place)
	return out


## Until it has gone on.
func _turn(ring: KitTurns.Ring) -> void:
	turns.warn(ring)
	await _ticks(roundi((KitTurns.tuning.warns + KitTurns.tuning.seconds * ring.def.steps) * 60.0) + 12)


func _check_layout() -> void:
	var layout: KitMapLayout = KitMapLayout.of(MAP)
	var faults: Array[String] = []
	var all: Array[Vector2] = [layout.start, layout.breaker]
	all.append_array(Array(layout.pillars))
	all.append_array(Array(layout.seams))
	for road in layout.roads:
		all.append_array([road.outpost, road.guards_from, road.first_from, road.wave_from, road.wave_from_far])
		if road.points.size() <= layout.rings.size() * KitTurns.A_RING:
			faults.append("%s has nothing of its own behind the rings" % road.id)
	for at in all:
		if layout.on_ring(at, 1.2):
			faults.append("%.0v" % at)
	for ledge in layout.ledges:
		for corner: Vector2 in [ledge.position, ledge.end, Vector2(ledge.position.x, ledge.end.y), Vector2(ledge.end.x, ledge.position.y)]:
			if layout.on_ring(corner, 1.0):
				faults.append("ledge %.0v" % corner)
	_check("Layout: nothing stands where a ring goes round", faults.is_empty(), ", ".join(faults))
	var turned: Array = layout.rings.map(func(ring: KitRing) -> int: return ring.road)
	turned.sort()
	_check("Layout: each Fortress turns one ring, and each ring has its words", turned == range(layout.roads.size())
			and layout.rings.all(func(ring: KitRing) -> bool: return KitText.RINGS.has(ring.id)), str(turned))
	_check("Layout: a ring's stones touch, and one is as wide as another ring's within half a metre",
			layout.rings.all(func(ring: KitRing) -> bool: return absf(ring.long() - layout.rings[0].long()) < 0.5), "%.1f m" % layout.rings[0].long())


func _check_start() -> void:
	await _begin()
	var off: float = 0.0
	for ring in turns.rings:
		for stone in ring.stones:
			if stone:
				off = maxf(off, stone.global_position.distance_to(_place(ring, stone.number)))
	_check("Start: nine places and eighteen, a stone in each but the ways through", inner.stones.size() == 9 and outer.stones.size() == 18
			and inner.stones.count(null) == inner.def.open.size() and outer.stones.count(null) == outer.def.open.size() and off < 0.01, "%.3f m off" % off)
	_check("Start: the swarm sees the same ways", _open_to_them(inner) == Array(inner.def.open) and _open_to_them(outer) == Array(outer.def.open), "%s %s" % [_open_to_them(inner), _open_to_them(outer)])
	_check("Start: the map's own file stays as it was", run.layout != KitMapLayout.of(MAP) and run.layout.rings == KitMapLayout.of(MAP).rings or run.layout.rings[0] != KitMapLayout.of(MAP).rings[0], "")


func _check_warned() -> void:
	turns.warn(outer)
	await _ticks(20)
	var steps: int = outer.def.steps
	_check("Warned: teeth on the ground for every place that will be shut on its way", outer.marks.size() == outer.def.open.size() * steps
			and outer.marks.all(func(mark: MeshInstance3D) -> bool: return mark.visible), "%d" % outer.marks.size())
	_check("Warned: nothing has moved, and the ways are open still", outer.at == 0 and _open_to_them(outer) == Array(outer.def.open) and absf(outer.node.rotation.y) < 0.01, "%.4f" % outer.node.rotation.y)
	var lit: float = outer.look.get_shader_parameter("vein_lit")
	await _ticks(60)
	_check("Warned: light comes into its cracks", outer.look.get_shader_parameter("vein_lit") > maxf(lit, KitTurns.tuning.glow + 0.3), "%.2f" % outer.look.get_shader_parameter("vein_lit"))


func _check_goes() -> void:
	await _ticks(roundi(KitTurns.tuning.warns * 60.0) - 80 + 10)
	var was: Array[int] = []
	was.assign(outer.def.open)
	var both: Array[int] = _open_to_them(outer)
	_check("Going: they still come the same way, into the end of a stone", outer.is_going() and both == was, str(both))
	await _ticks(roundi(KitTurns.tuning.seconds * outer.def.steps * 60.0) + 30)
	var now: Array = was.map(func(place: int) -> int: return posmod(place + outer.def.way * outer.def.steps, outer.def.places))
	now.sort()
	_check("Gone: the ways through are so many places on, for the swarm too", outer.open_places() == now and _open_to_them(outer) == now and not outer.is_going(), "%s, %s" % [outer.open_places(), _open_to_them(outer)])
	_check("Gone: every stone stands square in a place again, no teeth are left", outer.marks.is_empty()
			and outer.stones.all(func(stone: KitRingStone) -> bool: return stone == null or stone.global_position.distance_to(_place(outer, outer.place_of(stone.number))) < 0.02), "")
	_check("Gone: the other one hasn't", inner.at == 0 and _open_to_them(inner) == Array(inner.def.open), str(_open_to_them(inner)))
	await _turn(inner)
	now = Array(inner.def.open).map(func(place: int) -> int: return posmod(place + inner.def.way * inner.def.steps, inner.def.places))
	now.sort()
	_check("Gone: the inner one goes the other way", inner.def.way != outer.def.way and _open_to_them(inner) == now, str(_open_to_them(inner)))


func _check_caught() -> void:
	await _begin()
	var way: int = inner.def.open[0]
	var there: Vector3 = _place(inner, way)
	for i in 5:
		_put(run.walker, there + KitTurns._there(inner.def, way).basis.x * (i - 2.5) * 1.6)
	var big: int = _put(run.brute, there + KitTurns._there(inner.def, way).basis.x * 5.0)
	var beside: int = _put(run.walker, there + (run.well_at() - there).normalized() * 7.0)
	var many: Array[int] = [0]
	turns.caught.connect(func(_ring: KitTurns.Ring, n: int) -> void: many[0] = n, CONNECT_ONE_SHOT)
	var said: Array[String] = []
	run.popped.connect(func(text: String, _at: Vector3) -> void: said.append(text))
	await _turn(inner)
	_check("Caught: whoever stood in the way of a stone, once each", many[0] == 6 and said.has(KitText.RING_CAUGHT % 6), "%d, %s" % [many[0], said])
	_check("Caught: the small ones are gone, and whoever stood beside it isn't", swarm.get_alive_count() <= 2 and swarm.get_enemy_hp(beside) > 0.0, "%d left" % swarm.get_alive_count())
	var stuck: bool = false
	if swarm.get_enemy_hp(big) > 0.0:
		stuck = inner.stones.any(func(stone: KitRingStone) -> bool: return stone != null and stone.inside(swarm.get_enemy_position(big), -0.2))
	_check("Caught: a big one is pushed out of it", not stuck, "%.0f Health" % swarm.get_enemy_hp(big))


func _check_him() -> void:
	await _begin()
	# On top of it.
	var stone: KitRingStone = inner.stones[4]
	taln.global_position = stone.global_position + Vector3.UP * (stone.height + 0.05)
	taln.reset_physics_interpolation()
	await _ticks(20)
	var own: Vector3 = stone.to_local(taln.global_position)
	await _turn(inner)
	var off: float = own.distance_to(stone.to_local(taln.global_position))
	_check("Him: on top of a stone he goes round with it", off < 0.5 and taln.state == KitTaln.State.GROUND and taln.global_position.y > stone.height - 0.2, "%.2f m off, %.1f high" % [off, taln.global_position.y])
	# Before the end of one.
	var told: Array[String] = []
	var over: Array[String] = []
	run.warned.connect(func(text: String) -> void: told.append(text))
	run.settled.connect(func(text: String) -> void: over.append(text))
	turns.warn(inner)
	await _ticks(10)
	_check("Him: out of the way he is told nothing", told.is_empty(), str(told))
	_quiet(_place(inner, inner.comes[0]))
	await _ticks(10)
	_check("Him: where a stone comes in he is told, once", told == [KitText.RING_COMES] and over.is_empty(), str(told))
	_quiet(_place(inner, inner.comes[0]) * 0.6)
	await _ticks(10)
	_check("Him: and no longer once he is out", told.size() == 1 and over.has(KitText.RING_COMES), str(over))
	await _seconds(KitTurns.tuning.warns + KitTurns.tuning.seconds + 0.3)
	_quiet(_place(inner, inner.open_places()[0]))
	var flew: Array[bool] = [false]
	taln.left_ground.connect(func(_speed: float) -> void: flew[0] = true, CONNECT_ONE_SHOT)
	var health: float = taln.health.current
	await _turn(inner)
	await _until_down()
	var in_one: bool = inner.stones.any(func(one: KitRingStone) -> bool: return one != null and one.inside(taln.global_position, 0.0) and taln.global_position.y < one.height - 0.2)
	_check("Him: before the end of one he is thrown in, and it takes no Health", flew[0] and not in_one and is_equal_approx(health, taln.health.current) and _off_well() < inner.def.radius, "%.0f m from the Well" % _off_well())
	# Beside one.
	stone = inner.stones[4]
	_quiet(stone.to_global(Vector3(4.0, 0.0, stone.size.z * 0.5 + 0.5)) * Vector3(1, 0, 1) + Vector3.UP * 0.05)
	await _turn(inner)
	in_one = inner.stones.any(func(one: KitRingStone) -> bool: return one != null and one.inside(taln.global_position, 0.0) and taln.global_position.y < one.height - 0.2)
	_check("Him: beside one it only goes by", not in_one and _off_well() < inner.def.radius, "%.0f m from the Well" % _off_well())


func _off_well() -> float:
	return Vector2(taln.global_position.x - run.well_at().x, taln.global_position.z - run.well_at().z).length()


func _check_his() -> void:
	await _begin()
	var there: Vector3 = _place(inner, inner.def.open[1])
	var unit: KitUnit = run.add_unit(&"guard", KitRun.GUARD, there)
	unit.order(there, 0.0)
	unit.is_free = true
	await _ticks(5)
	unit.global_position = there
	await _turn(inner)
	_check("His: a soldier in the way isn't walled in", is_instance_valid(unit) and not inner.stones.any(func(one: KitRingStone) -> bool: return one != null and one.inside(unit.global_position, 0.0)), "")


func _check_waves() -> void:
	await _begin()
	var went: Array[StringName] = []
	turns.started.connect(func(ring: KitTurns.Ring) -> void: went.append(ring.def.id))
	run.wave_sent.emit(outer.def.from_wave)
	await _seconds(outer.def.after - 0.5)
	var early: int = went.size()
	await _seconds(1.0)
	_check("Waves: a ring waits until they are there", early == 0 and went == [&"outer"] and outer.def.after < inner.def.after, "%.0f s, %.0f s" % [outer.def.after, inner.def.after])
	went.clear()
	for wave in range(1, 8):
		for ring in turns.rings:
			turns._hide_marks(ring)
			ring.left = -1.0
			ring.waits = -1.0
		run.wave_sent.emit(wave)
		for ring in turns.rings:
			if ring.waits >= 0.0:
				went.append(ring.def.id)
	_check("Waves: none with the first, then one of them with each", went == [&"outer", &"inner", &"outer", &"inner", &"outer", &"inner"], str(went))


func _check_fortress() -> void:
	await _begin()
	var said: Array[String] = []
	run.said.connect(func(text: String) -> void: said.append(text))
	turns.warn(outer)
	await _ticks(30)
	var stone: KitFoeStone = run._outpost_on(outer.def.road)
	stone.hurt(99999.0, stone.global_position)
	await _ticks(30)
	_check("Fortress: down, its ring is his, even if it was about to go", outer.his and outer.left < 0.0 and outer.marks.is_empty() and not inner.his, "")
	_check("Fortress: he is told which", said.has(KitText.RINGS[&"outer"]) and not said.has(KitText.RINGS[&"inner"]), str(said))
	run.wave_sent.emit(2)
	run.wave_sent.emit(3)
	await _ticks(10)
	_check("Fortress: the waves turn only the other one", outer.waits < 0.0 and outer.left < 0.0 and inner.waits >= 0.0, "%.1f %.1f" % [outer.waits, inner.waits])
	inner.waits = -1.0
	await _seconds(KitTurns.tuning.his_first)
	var gap: Transform3D = outer.stops[outer.open_places()[0]].global_transform
	for i in KitTurns.tuning.his_many - 1:
		_put(run.walker, gap.origin + gap.basis.x * (i - 1.5) * 1.5)
	await _ticks(30)
	_check("His: with too few of them in a gap it stands", outer.left < 0.0 and not outer.is_going() and outer.at == 0, "")
	taln.reset_body(gap.origin + gap.basis.x * 5.0)
	_put(run.walker, gap.origin - gap.basis.x * 5.0)
	await _ticks(30)
	_check("His: with him in it too", outer.left < 0.0 and not outer.is_going(), "")
	_quiet_but_them(KitMapLayout.on_ground(run.layout.start))
	await _seconds(KitTurns.tuning.his_warns + KitTurns.tuning.seconds + 0.6)
	_check("His: then it goes on by one, over them", outer.at == outer.def.way and swarm.get_alive_count() == 0, "%d, %d left" % [outer.at, swarm.get_alive_count()])
	for i in 8:
		_put(run.walker, _place(outer, outer.open_places()[0]) + Vector3(0.3 * i, 0, 0))
	await _seconds(1.0)
	_check("His: and not again for a while", outer.left < 0.0 and not outer.is_going() and outer.rests > 1.0, "%.1f s" % outer.rests)
	_check("His: its light is his", (outer.look.get_shader_parameter("vein") as Color).is_equal_approx(KitLook.PALETTE.color(&"honor")) and not (inner.look.get_shader_parameter("vein") as Color).is_equal_approx(KitLook.PALETTE.color(&"honor")), "")


## He stands somewhere else, and nobody else is touched.
func _quiet_but_them(at: Vector3) -> void:
	taln.reset_body(at)


func _check_broken() -> void:
	await _begin()
	for stone in run.outposts:
		stone.hurt(99999.0, stone.global_position)
	await _ticks(10)
	_check("Thunderclast: it has a way of its own", run._walk_way() == run.layout.breaker_points and not run.layout.breaker_points.is_empty(), "")
	var broke: Array[StringName] = []
	turns.broken.connect(func(ring: KitTurns.Ring, _at: Vector3) -> void: broke.append(ring.def.id))
	run.breaker.hurt(run.breaker.hp * 0.6, run.breaker.global_position)
	_quiet(run.well_at() + Vector3(0, 0, 60))
	var ticks: int = 0
	while not run.over and ticks < 60 * 120:
		await physics_frame
		ticks += 1
		taln.health.refill()
	_check("Thunderclast: it goes straight through both and gets to the Well", run.over and run.stone_got_in and &"outer" in broke and &"inner" in broke, "%s after %d s" % [broke, ticks / 60])
	_check("Thunderclast: where it went through there is a way for the others too", _open_to_them(outer).size() > outer.def.open.size() and _open_to_them(inner).size() > inner.def.open.size(), "%s %s" % [_open_to_them(outer), _open_to_them(inner)])


func _check_roads() -> void:
	await _begin()
	var faults: Array[String] = []
	for turn in 3:
		for road in run.layout.roads:
			var at: Vector2 = run.layout.well
			for point in road.points:
				for step in 21:
					var here: Vector2 = at.lerp(point, step / 20.0)
					for ring in turns.rings:
						if ring.stones.any(func(stone: KitRingStone) -> bool: return stone != null and stone.inside(KitMapLayout.on_ground(here), 0.8)):
							faults.append("%s at %.0v" % [road.id, here])
				at = point
		await _turn(outer)
		await _turn(inner)
	_check("Roads: from the Well to the Fortress and on, through no stone, however the rings stand", faults.is_empty(), ", ".join(faults.slice(0, 4)))


func _check_again() -> void:
	turns.go_through(_place(inner, inner.place_of(0)), 0.0, Vector3.BACK)
	await _ticks(10)
	run.begin(&"meteor", true)
	await _ticks(60)
	_check("Again: every stone is back in its place", inner.at == 0 and outer.at == 0 and inner.stones.count(null) == inner.def.open.size() and not outer.his
			and _open_to_them(inner) == Array(inner.def.open) and _open_to_them(outer) == Array(outer.def.open) and turns._fallen.is_empty(), "%s %s" % [_open_to_them(inner), _open_to_them(outer)])


func _check_elsewhere() -> void:
	scene = RUN
	await _fresh(&"meteor", true)
	_check("Elsewhere: no ring, and the Thunderclast takes a road", run.turns == null and run.layout.rings.is_empty() and run._walk_way() == run.layout.roads[run._walk_road].points, "")
