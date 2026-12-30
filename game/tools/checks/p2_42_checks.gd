extends "res://tools/checks/p2_41_base.gd"
## P2-42 checks: how the four-kit run's place looks (spec v1.56). The light out
## of the cracks and what turns it red, the columns against the plain stones
## they stand in for, the ice under the map, struck ground, and the way back to
## the look before.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_42_checks.gd

var place: KitPlace


func _run() -> void:
	await _fresh()
	place = run.get_node(^"KitPlace")
	_check_shipped()
	await _check_red()
	_check_columns()
	await _check_under()
	await _check_struck()
	await _check_pixels()
	await _check_shades()
	_check_plain()
	await _check_leaves()
	print("\nMANUAL  The look itself, from every view, and what a frame costs on a graphics card.")


func _check_shipped() -> void:
	_check("Look: light from the cracks, columns and ice are on", place.light == KitPlaceTuning.Light.CRACKS
			and place.stones == KitPlaceTuning.Stones.COLUMNS and place.under == KitPlaceTuning.Under.ICE and place.fine,
			"light %d, stones %d, under %d" % [place.light, place.stones, place.under])
	_check("Look: the shaders were told", place.pushed.get(&"kit_below") == 1.0, str(place.pushed.get(&"kit_below")))
	var env: Environment = (run.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	_check("Look: haze, glow and dark corners are on", env.volumetric_fog_enabled and env.glow_enabled and env.ssao_enabled,
			"%s %s %s" % [env.volumetric_fog_enabled, env.glow_enabled, env.ssao_enabled])
	# Close over the ground it would hide whom he aims at (P2-111).
	var haze: ShaderMaterial = place._haze.material
	var share: float = run.camera().sight_share
	run.camera().sight_share = 0.0
	place._process(0.0)
	var thick: float = haze.get_shader_parameter("thick")
	run.camera().sight_share = 1.0
	place._process(0.0)
	var through: float = haze.get_shader_parameter("thick")
	run.camera().sight_share = share
	_check("Look: through the sight there is little of the haze left", thick > 0.0 and through < thick * 0.4, "%.3f of %.3f" % [through, thick])


func _red(index: int) -> Vector4:
	return place.pushed.get(KitPlace.GLOBALS[index], Vector4.ZERO)


func _check_red() -> void:
	var stones: Array[KitFoeStone] = run.all_stones()
	await process_frame
	var right: bool = stones.size() <= KitPlace.GLOBALS.size()
	for i in stones.size():
		var told: Vector4 = _red(i)
		right = right and told.w == 1.0 and Vector2(told.x, told.y).distance_to(Vector2(stones[i].global_position.x, stones[i].global_position.z)) < 0.01
	_check("Red: the light is red at every stone of theirs", right, "%d stones" % stones.size())
	var first: KitFoeStone = run.outposts[0]
	first.is_shut = false
	first.hurt(1.0e9, first.global_position)
	await _ticks(4)
	await process_frame
	_check("Red: it goes cold where one fell", first.is_down and _red(0).w == 0.0 and _red(1).w == 1.0, "%s, %s" % [_red(0).w, _red(1).w])


func _check_columns() -> void:
	var over: int = 0
	var bare: Array[String] = []
	for node: Node in run.get_node(^"Map").get_children():
		var stone := node as KitStone
		if stone == null:
			continue
		var mine: int = 0
		for column: KitDress.Column in place.on_map:
			var off := Vector2(column.at.origin.x - stone.global_position.x, column.at.origin.z - stone.global_position.z)
			var inside: bool = off.length() <= stone.radius if stone.radius > 0.0 else absf(off.x) < stone.size.x * 0.5 and absf(off.y) < stone.size.z * 0.5
			if inside:
				mine += 1
				if stone.radius <= 0.0 and column.at.basis.y.length() > stone.height + 0.01:
					over += 1
		if mine == 0:
			bare.append(stone.name)
	_check("Columns: every plain stone has its columns", bare.is_empty(), ", ".join(bare) if not bare.is_empty() else "%d columns" % place.on_map.size())
	_check("Columns: none sticks out of the ground he runs on", over == 0, "%d" % over)
	var within: int = 0
	var map: Rect2 = run.map_rect
	for column: KitDress.Column in place.round_it:
		# As wide as it is at its foot.
		if map.grow(-0.5 + column.at.basis.x.length()).has_point(Vector2(column.at.origin.x, column.at.origin.z)):
			within += 1
	_check("Columns: the map's edge keeps out of the map", within == 0, "%d" % within)


func _check_under() -> void:
	_quiet()
	await _ticks(30)
	var ice: MeshInstance3D = place._ice
	var before: bool = ice.visible
	_put(run.walker, OPEN + Vector3(4, 0, -4))
	hands.press(&"under")
	await _ticks(60)
	await process_frame
	_check("Under: the ice is there only from below", not before and ice.visible, "%s, then %s" % [before, ice.visible])
	_check("Under: he and whoever is near leave steps on it", place._steps.visible_instance_count >= 1, "%d" % place._steps.visible_instance_count)
	hands.release(&"under")
	await _ticks(90)
	await process_frame
	_check("Under: and gone again above", not ice.visible, str(ice.visible))


func _check_struck() -> void:
	var before: int = place.marks.drawn
	run.landed_hard.emit(OPEN, 40.0, 0)
	_check("Struck: a hard landing opens the ground", place.marks.drawn == before + 1, "%d" % (place.marks.drawn - before))
	run.landed_hard.emit(OPEN + Vector3.UP * 3.0, 40.0, 0)
	_check("Struck: not from on top of a stone", place.marks.drawn == before + 1, "%d" % (place.marks.drawn - before))
	var picture: DrawableTexture2D = place.marks.picture
	await _ticks(20)
	_check("Struck: always the same picture", place.marks.picture == picture, "%d by %d" % [picture.get_width(), picture.get_height()])


## Never fewer lines than asked for, and a square as big in the picture in every window.
func _check_windows(picture: PixelView) -> void:
	var before: Vector2i = root.size
	var got: Array[String] = []
	var right: bool = true
	for window: Vector2i in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]:
		root.size = window
		await process_frame
		await process_frame
		var lines: int = picture.internal_size.y
		got.append("%d: %d x%d" % [window.y, lines, picture.scale_factor])
		right = right and lines >= place.tuning.lines and lines < place.tuning.lines * 2 and lines * picture.scale_factor >= window.y
		right = right and is_equal_approx(place.pushed.get(&"kit_finer"), float(lines) / place.tuning.lines)
	root.size = before
	await process_frame
	await process_frame
	_check("Pixels: no window has fewer lines, and squares are as big in each", right, ", ".join(got))


func _check_pixels() -> void:
	var picture: PixelView = place._picture
	await process_frame
	_check("Pixels: stone and ground are cut into them", is_equal_approx(place.pushed.get(&"kit_texel"), place.tuning.texel) and place.tuning.texel > 0.0,
			"%s m" % place.pushed.get(&"kit_texel"))
	_check("Pixels: the picture is drawn at so many lines", picture._lines == place.tuning.lines, "%d" % picture._lines)
	await _check_windows(picture)
	if picture.viewport:
		picture.set_pixel(false)
		await process_frame
		_check("Pixels: F2 takes them off", place.pushed.get(&"kit_texel") == 0.0, str(place.pushed.get(&"kit_texel")))
		picture.set_pixel(true)
		await process_frame
		_check("Pixels: and puts them back", place.pushed.get(&"kit_texel") > 0.0, str(place.pushed.get(&"kit_texel")))
		_check("Pixels: an edge of stone steps by squares", is_equal_approx(_edge_square(picture), place.texel), "%s m" % _edge_square(picture))


func _edge_square(picture: PixelView) -> float:
	return (picture._outline.material_override as ShaderMaterial).get_shader_parameter("square")


func _check_shades() -> void:
	taln.reset_body(Vector3(-11.0, 0.0, -44.0))
	await _ticks(10)
	var under_him: Vector3 = place.shaded[0] if not place.shaded.is_empty() else Vector3.INF
	_check("Shade: the ground is dark under him", under_him.distance_to(taln.global_position) < 0.3, str(under_him))
	var slot: int = _put(run.walker, Vector3(-9.0, 0.0, -48.0))
	await _ticks(2)
	var foe: Vector3 = run.swarm().get_enemy_position(slot)
	_check("Shade: and under an enemy near him", place.shaded.any(func(at: Vector3) -> bool: return at.distance_to(foe) < 0.5), "%d" % place.shaded.size())
	place.shaded.clear()
	place._shade(Vector3(0.0, place.tuning.shade_high + 1.0, 0.0), 0.0, 1.0)
	_check("Shade: none under whoever is high up", place.shaded.is_empty(), "%d" % place.shaded.size())


func _check_plain() -> void:
	var env: Environment = (run.get_node(^"WorldEnvironment") as WorldEnvironment).environment
	place.show_as(KitPlaceTuning.Light.EVEN, KitPlaceTuning.Stones.BOXES, KitPlaceTuning.Under.OPEN)
	var plain: bool = true
	for node: Node in run.get_node(^"Map").get_children():
		if node is KitStone:
			plain = plain and (node as KitStone)._body.visible
	for stone in run.all_stones():
		plain = plain and stone._plain.visible and not stone._dressed.visible
	if place._picture and place._picture.viewport:
		_check("Back: edges as fine as the picture", _edge_square(place._picture) == 0.0, str(_edge_square(place._picture)))
	_check("Back: the plain stones", plain and not (place.get_node(^"Columns") as Node3D).visible, str(plain))
	_check("Back: the even light, with nothing over it", place.pushed.get(&"kit_below") == 0.0 and not env.volumetric_fog_enabled and not env.glow_enabled
			and not env.ssao_enabled and is_equal_approx(env.ambient_light_energy, 0.9) and place._picture._lines == 0 and not place._specks.visible and env.background_mode == Environment.BG_COLOR,
			"ambient %.2f" % env.ambient_light_energy)
	place.show_as(KitPlaceTuning.Light.CRACKS, KitPlaceTuning.Stones.COLUMNS, KitPlaceTuning.Under.ICE)


func _check_leaves() -> void:
	var was: KitPlace = place
	var told: Dictionary[StringName, Variant] = was.pushed
	run.queue_free()
	await process_frame
	await process_frame
	_check("Leaves: every other scene draws as it did", told.get(&"kit_below") == 0.0 and (told.get(KitPlace.GLOBALS[1]) as Vector4).w == 0.0, str(told.get(&"kit_below")))
