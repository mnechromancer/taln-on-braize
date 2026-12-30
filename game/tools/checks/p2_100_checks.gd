extends "res://tools/checks/p2_41_base.gd"
## P2-100 (spec v2.14): where a blow at him came from. Whoever strikes him says
## from where (KitTaln.take_blow), and a red arc round him shows the side
## (KitBlows).
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_100_checks.gd

const WALKER: SwarmType = preload("res://data/swarm/kits/kit_walker.tres")
const EAST := Vector3(9.0, 0.0, 0.0)
const AHEAD := Vector3(0.0, 0.0, -9.0)

var blows: KitBlows
var froms: Array[Vector3] = []


func _run() -> void:
	await _check_sides()
	await _check_many()
	await _check_who_says()
	await _check_bites()
	await _check_picture()
	print("\nMANUAL  A wave at him from behind and a stone out of a Fortress, in a window.")


func _begin() -> void:
	await _fresh()
	_quiet()
	taln.global_position = OPEN
	taln.velocity = Vector3.ZERO
	root.size = Vector2i(1280, 720)
	blows = (run.get_node(^"KitHud") as KitHud)._blows
	camera.yaw = 0.0
	froms.clear()
	taln.struck.connect(func(_amount: float, from: Vector3) -> void: froms.append(from))
	await _ticks(4)


func _here() -> Vector3:
	return taln.global_position


func _check_sides() -> void:
	print("-- which side")
	await _begin()
	_check("nothing round him while nobody strikes him", blows.blows.is_empty(), str(blows.blows))
	var before: float = taln.health.current
	taln.take_blow(8.0, _here() + EAST)
	_check("a blow takes his Health and leaves an arc", taln.health.current < before and blows.blows.size() == 1,
			"%.1f to %.1f, %s" % [before, taln.health.current, blows.blows])
	_check("from his right it is on the right", absf(angle_difference(blows.side_of(_here() + EAST), 0.0)) < 0.05, str(blows.side_of(_here() + EAST)))
	_check("from ahead it is up", absf(angle_difference(blows.side_of(_here() + AHEAD), -PI / 2.0)) < 0.05, str(blows.side_of(_here() + AHEAD)))
	camera.yaw = -PI / 2.0
	_check("he turns to it: then it is ahead", absf(angle_difference(blows.side_of(_here() + EAST), -PI / 2.0)) < 0.05, str(blows.side_of(_here() + EAST)))
	camera.yaw = 0.0
	await _seconds(KitBlows.STAYS + 0.3)
	_check("it goes by itself", blows.blows.is_empty(), str(blows.blows))
	taln.take_blow(8.0, _here())
	_check("from right under him it has no side", blows.blows.size() == 1 and blows.blows[0].here, str(blows.blows))


func _check_many() -> void:
	print("-- more than one")
	await _begin()
	taln.take_blow(3.0, _here() + EAST)
	await _open_again()
	taln.take_blow(3.0, _here() + EAST + Vector3(0.0, 0.0, 2.0))
	_check("two from one side are one arc, and a stronger one", blows.blows.size() == 1 and blows.blows[0].amount > 3.5, str(blows.blows))
	await _open_again()
	taln.take_blow(3.0, _here() - EAST)
	_check("one from the other side is another", blows.blows.size() == 2, str(blows.blows))
	for i in 12:
		await _open_again()
		taln.take_blow(0.5, _here() + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0) * 6.0)
	_check("never more than a few", blows.blows.size() <= KitBlows.MOST, str(blows.blows.size()))
	taln.health.refill()
	taln.health.set_invulnerable(&"check", true)
	blows.blows.clear()
	taln.take_blow(9.0, _here() + EAST)
	_check("none for a blow that does nothing to him", blows.blows.is_empty(), str(blows.blows))
	taln.health.set_invulnerable(&"check", false)


## After a blow nothing can hurt him for a moment.
func _open_again() -> void:
	while taln.health.is_invulnerable():
		await _ticks(1)


## A stone in the air says who threw it, not where it came down.
func _check_who_says() -> void:
	print("-- who says from where")
	await _begin()
	var thrower: Vector3 = _here() + Vector3(20.0, 6.0, 0.0)
	run.throw_stone(thrower, _here(), 3.0, 5.0, 0.0)
	await _seconds(4.0)
	_check("a stone comes from whoever threw it", froms.size() == 1 and froms[0].distance_to(thrower) < 0.1, str(froms))
	froms.clear()
	run.hurt_around(_here() + Vector3(1.5, 0.0, 0.0), 3.0, 5.0, 0.0)
	_check("a blow on the ground from its middle", froms.size() == 1 and absf(froms[0].x - _here().x - 1.5) < 0.1, str(froms))
	froms.clear()
	taln.health.refill()
	run._slams.append({"at": Vector3(_here().x, 0.0, _here().z), "left": 0.01})
	await _ticks(4)
	_check("a slam from the Thunderclast", froms.size() == 1 and froms[0].distance_to(run.breaker.global_position) < 0.1, str(froms))
	_check("and its picture is beside the arc", blows.blows.any(func(one: Dictionary) -> bool: return one.by == run.breaker.icon()) and KitIcons.has(run.breaker.icon()), str(blows.blows))
	# Everybody who can hit him has one (P2-115).
	var none: Array[String] = []
	for name: StringName in [&"they", KitFoes.LAMP.id, KitFoes.STUDENT.id, &"kit_duelist", &"kit_bearer", &"kit_porter", &"fortress", &"fortress_round"] + Array(KitFoeStone.ICONS.values()):
		if not KitIcons.has(name):
			none.append(name)
	_check("whoever can hit him has a picture", none.is_empty(), ", ".join(none))
	blows.blows.clear()
	taln.health.refill()
	await _open_again()
	taln.take_blow(KitBlows.SHOWS - 1.0, _here() + EAST, Damage.Type.KINETIC, &"they")
	_check("a bite has none", blows.blows.size() == 1 and blows.blows[0].by == &"", str(blows.blows))


func _check_bites() -> void:
	print("-- bites")
	await _begin()
	var slot: int = _put(WALKER, _here() + Vector3(-1.2, 0.0, 0.0), false)
	var serial: int = swarm.get_enemy_serial(slot)
	for i in 240:
		if not froms.is_empty():
			break
		await _ticks(1)
	_check("one that bites him is where it came from", froms.size() >= 1 and serial == swarm.get_enemy_serial(slot)
			and froms[0].distance_to(swarm.get_enemy_position(slot)) < 1.0, "%s, it is at %s" % [froms, swarm.get_enemy_position(slot)])
	_check("and that is a thin arc", blows.blows.size() == 1 and blows.blows[0].amount < KitBlows.BIG * 0.6, str(blows.blows))


func _check_picture() -> void:
	print("-- the picture")
	await _begin()
	taln.take_blow(8.0, _here() + EAST)
	await _ticks(2)
	var middle: Vector2 = blows.middle()
	_check("the arc is round him on the screen", Rect2(Vector2.ZERO, blows.size).has_point(middle)
			and middle.distance_to(camera.view_camera().unproject_position(_here() + Vector3.UP)) < 1.0 or middle == blows.size * 0.5, str(middle))
	_check("it takes no clicks", blows.mouse_filter == Control.MOUSE_FILTER_IGNORE, "")
