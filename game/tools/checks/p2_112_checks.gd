extends "res://tools/checks/p2_41_base.gd"
## P2-112's checks (spec v2.26): what hangs under the map, and what it says from
## there about the Fortresses, the Thunderclast and the Well.
##
## Run: godot --headless --fixed-fps 60 --path game --script res://tools/checks/p2_112_checks.gd

var roots: KitRoots


func _run() -> void:
	await _check_there()
	await _check_fortress()
	await _check_well()
	await _check_thunderclast()
	await _check_roshar()
	await _check_words()


func _begin() -> void:
	await _fresh(&"meteor")
	roots = run.roots


func _many(stone: KitFoeStone) -> int:
	return roots.under(stone).there.count(true)


func _check_there() -> void:
	await _begin()
	var under: Array[int] = []
	for stone in run.all_stones():
		under.append(_many(stone))
	_check("Roots: nine under every Fortress and under the Thunderclast", under.size() == run.outposts.size() + 1 and under.all(func(many: int) -> bool: return many == 9), str(under))
	_check("Roots: nine strands under the Well", _many(null) == 9, str(_many(null)))
	var off: float = 0.0
	for stone in run.all_stones():
		off = maxf(off, Vector2(roots.under(stone).node.position.x - stone.global_position.x, roots.under(stone).node.position.z - stone.global_position.z).length())
	_check("Roots: each right under its stone", off < 0.01, "%.2f m" % off)
	var tops: float = INF
	var tips: float = -INF
	for bunch in roots.bunches:
		for part in bunch.parts:
			var box: AABB = part.global_transform * part.mesh.get_aabb()
			tops = minf(tops, box.end.y)
			tips = maxf(tips, box.position.y)
	_check("Roots: they hang from the ice, metres down", tops > -0.3 and tips < -4.0, "tops from %.1f, tips to %.1f" % [tops, tips])
	_check("Roots: nobody sees them from above", not roots.visible, "")
	hands.go_under()
	await _seconds(0.8)
	_check("Roots: from under the map he does", roots.visible, "eye at %.1f" % camera.view_camera().global_position.y)
	_check("Roots: and nothing of them stands before him", ([roots.stone_look, roots.crack_look] + roots.under(null).lights).all(func(look: ShaderMaterial) -> bool: return look.get_shader_parameter("clear") > 1.0), "")
	_check("Roots: he runs into none of them", roots.find_children("*", "CollisionObject3D", true, false).is_empty(), "")


func _check_fortress() -> void:
	await _begin()
	var stone: KitFoeStone = run._outpost_on(0)
	var bunch: KitRoots.Bunch = roots.under(stone)
	stone.hurt(stone.max_hp * 0.35, stone.global_position + Vector3.BACK * 4.0)
	await _seconds(0.2)
	var gone: int = bunch.there.find(false)
	_check("Fortress: one goes with each of its nine stones, the same ones", _many(stone) == stone.standing() and bunch.there == stone.nine and gone >= 0, "%d left of nine" % _many(stone))
	_check("Fortress: the others don't lose any", _many(run._outpost_on(1)) == 9 and _many(run.breaker) == 9, "")
	var high: float = bunch.parts[gone].position.y
	await _seconds(1.0)
	_check("Fortress: it sinks away", bunch.parts[gone].visible and bunch.parts[gone].position.y < high - 2.0, "%.1f m" % (high - bunch.parts[gone].position.y))
	await _seconds(sqrt(2.0 * KitRoots.tuning.gone_at / KitRoots.tuning.sinks))
	_check("Fortress: and then it is gone", not bunch.parts[gone].visible, "")
	stone.hurt(99999.0, stone.global_position)
	await _seconds(0.2)
	_check("Fortress: down, it has none", _many(stone) == 0, str(_many(stone)))


func _check_well() -> void:
	await _begin()
	var bunch: KitRoots.Bunch = roots.under(null)
	hands.go_under()
	await _seconds(0.8)
	run._hurt_well(run.tuning.well_health * 0.4)
	await _seconds(0.2)
	_check("Well: as many strands as ninths of it are left", _many(null) == 6, "%d of nine at 60 %%" % _many(null))
	var going: bool = bunch.parts[7].visible
	await _seconds(KitRoots.tuning.goes_out)
	_check("Well: a strand goes out where it hangs", going and not bunch.parts[7].visible and bunch.parts[7].position.is_equal_approx(bunch.rest[7].origin), "")
	run.well_health = run.tuning.well_health
	await _seconds(0.1)
	var short: float = bunch.parts[7].basis.get_scale().y
	await _seconds(KitRoots.tuning.grows + 0.3)
	_check("Well: one that comes back grows down again", _many(null) == 9 and short < 0.5 and bunch.parts[7].basis.get_scale().y > 0.99 and bunch.parts[7].visible,
			"%.2f, then %.2f" % [short, bunch.parts[7].basis.get_scale().y])


func _check_thunderclast() -> void:
	await _begin()
	for stone in run.outposts:
		stone.hurt(99999.0, stone.global_position)
	await _seconds(0.3)
	var open: bool = run.breaker_kneels() and _many(run.breaker) == 9
	run._open_for = run.tuning.kneels_most * 0.5
	await _seconds(0.2)
	var half: int = _many(run.breaker)
	_check("Thunderclast: they go as its time on its knees does", open and half == 5, "%d of nine at half of it" % half)
	run._open_for = 0.0
	run.breaker.hp = run.breaker.max_hp * lerpf(run.tuning.rises_at, 1.0, 0.3)
	await _seconds(0.2)
	_check("Thunderclast: or as it is struck, whichever is nearer to its getting up", _many(run.breaker) == 3, str(_many(run.breaker)))
	run._open_for = run.tuning.kneels_most
	await _seconds(0.3)
	_check("Thunderclast: it gets up when the last has let go", run.breaker_walks and _many(run.breaker) == 0, "")


func _check_roshar() -> void:
	await _begin()
	scene = KitMapLayout.scene_of(&"eleven")
	await _begin()
	_check("Roshar: a town hangs on nothing, their stones do", roots.under(null) == null and _many(run.outposts[0]) == 9, "")
	scene = RUN


func _check_words() -> void:
	await _begin()
	var stone: KitFoeStone = run._outpost_on(0)
	taln.global_position = stone.global_position + Vector3.BACK * 14.0
	taln.reset_physics_interpolation()
	camera.yaw = 0.0
	hands.go_under()
	await _seconds(0.8)
	var whole: StringName = roots.says_of(roots.under(stone))
	stone.hurt(stone.max_hp * 0.2, stone.global_position + Vector3.BACK * 4.0)
	await _seconds(0.2)
	var after: StringName = roots.says_of(roots.under(stone))
	_check("Words: about a Fortress's, and about one that has just let go", whole == &"roots.fort" and after == &"roots.falls", "%s, then %s" % [whole, after])
	run.story.talk._name = &"roots.fort"
	run.story.talk._lines = [[KitTalkText.TALN, "Don't look, then."]]
	roots._told = true
	hands.release(&"under")
	hands.press(&"space")
	await _seconds(0.6)
	_check("Words: up again nobody goes on about it", taln.state != KitTaln.State.UNDER and run.story.talk._lines.is_empty(), "")
	hands.release(&"space")
	await _seconds(1.0)
	taln.under_left = 0.0
	hands.go_under()
	camera.yaw = PI
	await _seconds(0.8)
	_check("Words: none about what he doesn't see", roots.says_of(roots.under(stone)) == &"" and roots.says_of(roots.under(run.breaker)) == &"", "")
	var short: Array = [&"roots.fort", &"roots.falls", &"roots.well", &"roots.five"].filter(func(pool: StringName) -> bool: return KitTalkText.pieces(pool).is_empty() or not KitTalk.is_remark(pool))
	_check("Words: each of these is in the book, as a remark", short.is_empty(), str(short))
