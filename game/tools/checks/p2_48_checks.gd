extends "res://tools/checks/p2_41_base.gd"
## P2-48 checks: whose is it, on the four-kit run (spec v1.63). Their light and
## stone against his army's, effects in the map's squares, and the
## Thunderclast's body: how it kneels, gets up, looks, throws, walks and falls.
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_48_checks.gd

const TRIANGLES := 6000
const OURS: Array[String] = ["kit_bit", "kit_streak", "kit_glow", "kit_pool", "kit_ring", "kit_trail", "kit_stone", "kit_card"]


func _run() -> void:
	_check_model()
	await _fresh()
	_check_colors()
	_check_figures()
	await _check_effects()
	await _check_kneels()
	await _check_eyes()
	await _check_throws()
	await _check_walks(1.0)
	# As fast as it goes on the map with three roads.
	await _check_walks(1.41)
	await _check_falls()
	await _check_hides()
	_check_plain()
	print("\nMANUAL  How it looks beside his army, from every view.")


func _far(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


func _middle(node: MeshInstance3D) -> Vector3:
	return node.global_transform * node.mesh.get_aabb().get_center()


func _check_model() -> void:
	var scene: Node = KitClast.BODY.instantiate()
	var triangles: int = 0
	var names: Array[String] = []
	var materials: Dictionary[String, bool] = {}
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		names.append(String(node.name))
		triangles += mesh.get_faces().size() / 3
		for i in mesh.get_surface_count():
			materials[mesh.surface_get_material(i).resource_name] = true
	scene.free()
	var wanted: Array[String] = ["Hips", "Chest", "Head"]
	for part: String in ["Arm", "Fore", "Hand", "Thigh", "Shin", "Foot"]:
		wanted.append_array([part + "R", part + "L"])
	var missing: Array[String] = wanted.filter(func(n: String) -> bool: return not names.has(n))
	_check("Thunderclast: its body has every part, two materials and no more triangles than it may",
			missing.is_empty() and materials.size() == 2 and materials.has("Clast_Stone") and materials.has("Clast_Crack") and triangles <= TRIANGLES,
			"%d triangles, missing %s, %s" % [triangles, missing, materials.keys()])


func _check_colors() -> void:
	var light: Color = KitLook.foe_light()
	var near: Array[String] = []
	for kit: StringName in [&"meteor", &"plague", &"earth", &"summon"]:
		if _far(light, KitLook.kit_color(kit)) < 0.35 or _far(KitLook.foe_crack(), KitLook.kit_color(kit)) < 0.35:
			near.append(kit)
	_check("Sides: neither their light nor their red is near a kit's color", near.is_empty(), "too near %s" % [near])
	var army: Color = KitLook.kit_color(&"summon")
	_check("Sides: their light is dark in the middle, the army's nearly white",
			KitLook.core_of(light).get_luminance() < light.get_luminance() * 0.6 and KitLook.core_of(army).get_luminance() > army.get_luminance(),
			"%.2f in %.2f, %.2f in %.2f" % [KitLook.core_of(light).get_luminance(), light.get_luminance(), KitLook.core_of(army).get_luminance(), army.get_luminance()])
	var theirs: float = KitLook.sides.stone_of_theirs().get_luminance()
	var his: float = KitLook.sides.stone_of_the_army().get_luminance()
	_check("Sides: the army's stone is at least twice as light as theirs", his > theirs * 2.0, "%.2f to %.2f" % [his, theirs])


func _check_figures() -> void:
	var figures: KitFigures = run.get_node(^"KitFigures")
	var foes: int = figures.material.get_shader_parameter("foe_inks")
	var army: int = figures.material.get_shader_parameter("army_inks")
	_check("Figures: the card's shader can tell theirs, the army and Taln apart", foes > 0 and army > foes and figures._last_ink > army,
			"%d, %d, %d" % [foes, army, figures._last_ink])
	var gilded: Array[String] = []
	var trades: Node = KitFigures.TRADES.instantiate()
	for node: MeshInstance3D in trades.get_children():
		for i in node.mesh.get_surface_count():
			var material: BaseMaterial3D = node.mesh.surface_get_material(i)
			if KitLook.worn(material.albedo_color, 1.0 if material.emission_enabled else 0.0, KitLook.Whose.THEIRS).is_equal_approx(KitLook.elite_gold()):
				# With one of his plates on it is still the same one.
				var kind: String = String(node.name).trim_suffix("Plate")
				if not kind in gilded:
					gilded.append(kind)
	trades.free()
	gilded.sort()
	_check("Figures: the three elites wear Rayse's gold, and nobody else of theirs", ",".join(gilded) == "KitDuelist,KitPorter,KitStudent", "%s" % [gilded])
	var threat: Color = KitLook.PALETTE.color(&"threat")
	var teal: Color = KitLook.PALETTE.color(&"voidlight_rim")
	_check("Figures: an enemy's glow and an ally's joints are worn in their own side's light",
			KitLook.worn(threat, 1.0, KitLook.Whose.THEIRS).is_equal_approx(KitLook.foe_crack())
			and KitLook.worn(teal, 1.0, KitLook.Whose.HIS).is_equal_approx(KitLook.kit_color(&"summon"))
			and KitLook.worn(threat, 1.0, KitLook.Whose.TALN).is_equal_approx(threat), "")


## Whatever is drawn under here and doesn't use one of this run's shaders.
func _strangers(under: Node) -> Array[String]:
	var out: Array[String] = []
	for node: Node in under.find_children("*", "GeometryInstance3D", true, false):
		var drawn := node as GeometryInstance3D
		if not drawn.is_visible_in_tree():
			continue
		var looks: Array[Material] = [(drawn as Trail3D).material if drawn is Trail3D else drawn.material_override]
		if drawn.material_override == null and drawn is MeshInstance3D and not drawn is Trail3D:
			looks.clear()
			for i in (drawn as MeshInstance3D).get_surface_override_material_count():
				looks.append((drawn as MeshInstance3D).get_active_material(i))
		for look: Material in looks:
			var own := look as ShaderMaterial
			if own == null or not OURS.has(own.shader.resource_path.get_file().get_basename()):
				out.append("%s (%s)" % [drawn.name, look])
	return out


func _check_effects() -> void:
	_quiet()
	var at: Vector3 = OPEN + Vector3(0.0, 0.0, -6.0)
	var fx: KitFx = run.fx
	for color: Color in [KitLook.foe_light(), KitLook.kit_color(&"earth")]:
		fx.streak(OPEN + Vector3.UP, at + Vector3.UP, color, 0.1, 0.6)
		fx.spike(at, color)
		fx.swing(OPEN, Vector3.FORWARD, 2.0, color)
		fx.ring(at, 3.0, color, 0.6)
		fx.puff(at, 12, color)
	fx.trail(OPEN, true, KitLook.kit_color(&"meteor"))
	for look: StringName in [&"shot", &"stone"]:
		run.shots.toss(look, OPEN + Vector3.UP * 4.0, at, 1.5, func(_hit: Vector3) -> void: pass, true)
	await _ticks(6)
	var strangers: Array[String] = _strangers(fx) + _strangers(run.shots)
	_check("Effects: beams, spikes, rings, chips, trails and shots are drawn in the map's squares", strangers.is_empty() and run.shots.flying() == 2,
			"%d in the air, strangers %s" % [run.shots.flying(), strangers])
	fx.trail(OPEN, false, Color.WHITE)
	run.shots.clear_all()


func _check_kneels() -> void:
	await _fresh()
	var stone: KitFoeStone = run.breaker
	var clast: KitClast = stone.clast
	await _seconds(1.0)
	var low: float = _middle(clast.parts[&"Head"]).y
	var ring: bool = stone._shut_ring.visible
	_check("Thunderclast: on its knees while it is shut, and no ring says so", stone.is_shut and clast.kneels > 0.99 and not ring and stone.is_dressed(),
			"head at %.1f m" % low)
	for outpost in run.outposts:
		outpost.is_shut = false
		outpost.hurt(1.0e9, outpost.global_position)
	await _seconds(clast.tuning.rise_seconds + 0.5)
	var high: float = _middle(clast.parts[&"Head"]).y
	_check("Thunderclast: it gets up when the last Fortress is down", not stone.is_shut and clast.kneels < 0.01 and high > low + 2.0,
			"head from %.1f to %.1f m" % [low, high])


## Alone with it, up, and it does nothing by itself.
func _up() -> KitClast:
	_quiet(run.breaker.global_position + Vector3(0.0, 0.0, 22.0))
	run.breaker_walks = false
	await _ticks(2)
	return run.breaker.clast


func _check_eyes() -> void:
	var clast: KitClast = await _up()
	var stone: KitFoeStone = run.breaker
	taln.global_position = stone.global_position + Vector3(8.0, 0.0, 14.0)
	await _seconds(2.0)
	var face: Vector3 = clast.parts[&"Head"].global_basis.z
	var toward: Vector3 = (taln.global_position - stone.global_position).normalized()
	_check("Thunderclast: its face turns to him", clast.after != null and Vector2(face.x, face.z).normalized().dot(Vector2(toward.x, toward.z)) > 0.9,
			"%.2f" % Vector2(face.x, face.z).normalized().dot(Vector2(toward.x, toward.z)))
	var hit: Array[int] = []
	var from: Vector3 = taln.global_position + Vector3.UP * 1.6
	for i in stone.eyes.size():
		stone.open_an_eye(i, 2.0)
		await _ticks(2)
		var way: Vector3 = (stone.eye_at(i) - from).normalized()
		if stone.eye_hit(from, way, 60.0, 0.0).get("which", -1) == i and clast.eyes[i].is_visible_in_tree():
			hit.append(i)
		stone.open_left[i] = 0.0
	_check("Thunderclast: a straight shot goes through each eye where it is seen", hit.size() == stone.eyes.size() and clast.eyes.size() == hit.size(),
			"%d of %d" % [hit.size(), stone.eyes.size()])
	var hidden: Array[int] = []
	for i in stone.eyes.size():
		# Whatever stone is on the way from him to the eye, but for what it is pulled before.
		var to: Vector3 = stone.eye_at(i)
		var near: Vector3 = to + (from - to).normalized() * clast.tuning.eye_pull
		for called: StringName in clast.parts:
			var part: MeshInstance3D = clast.parts[called]
			var back: Transform3D = part.global_transform.affine_inverse()
			if part.mesh.generate_triangle_mesh().intersect_segment(back * from, back * near) and not hidden.has(i):
				hidden.append(i)
	_check("Thunderclast: no stone of its own is before an eye", hidden.is_empty(), "hidden %s" % [hidden])


func _check_throws() -> void:
	var clast: KitClast = await _up()
	await _seconds(1.0)
	var before: float = clast.hand().y
	run._next_slam = clast.tuning.wind_seconds
	await _seconds(clast.tuning.wind_seconds * 0.9)
	var wound: float = clast.hand().y
	var slams: int = run._slams.size()
	await _seconds(clast.tuning.wind_seconds * 0.1 + 0.1)
	_check("Thunderclast: its arm goes up before it throws", slams == 0 and wound > before + 4.0 and run._slams.size() == 1,
			"hand from %.1f to %.1f m" % [before, wound])
	run._slams.clear()
	run._next_slam = 1.0e9
	run.shots.clear_all()


func _check_walks(pace: float) -> void:
	var clast: KitClast = await _up()
	run.layout.walk_pace = pace
	await _seconds(2.0)
	run.breaker_walks = true
	await _seconds(2.4)
	var most: float = 0.0
	var steps: int = 0
	var from: Vector3 = run.breaker.global_position
	var last: Array[Vector3] = [clast._stands[0], clast._stands[1]]
	var stood: int = 1 - clast._swings
	for i in 240:
		await physics_frame
		await process_frame
		if 1 - clast._swings != stood:
			stood = 1 - clast._swings
			steps += 1
		else:
			most = maxf(most, clast._stands[stood].distance_to(last[stood]))
		last = [clast._stands[0], clast._stands[1]]
	var ankles: float = 0.0
	for i in 2:
		ankles = maxf(ankles, clast.parts[StringName("Foot%s" % KitClast.SIDES[i])].global_position.distance_to(clast._stands[i]))
	var gone: float = run.breaker.global_position.distance_to(from)
	_check("Thunderclast: at %.2f times its pace it walks step by step, and the foot it stands on stays there" % pace, gone > 2.0 and steps >= 3 and most < 0.02 and ankles < 0.4,
			"%.1f m, %d steps, slid %.3f m, ankle off by %.2f m" % [gone, steps, most, ankles])
	run.breaker_walks = false
	run.layout.walk_pace = 1.0


func _check_falls() -> void:
	var clast: KitClast = await _up()
	var top: float = 0.0
	for called: StringName in clast.parts:
		top = maxf(top, _middle(clast.parts[called]).y)
	run.breaker.hurt(1.0e9, run.breaker.global_position)
	# The end screen comes at 2.6 s and stops the world.
	await _seconds(2.5)
	var highest: float = 0.0
	var lowest: float = 9.0
	for called: StringName in clast.parts:
		var middle: Vector3 = _middle(clast.parts[called])
		highest = maxf(highest, middle.y)
		lowest = minf(lowest, middle.y)
	_check("Thunderclast: it comes apart, and its stones lie on the ground", run.breaker.is_down and highest < 3.0 and highest < top * 0.4 and lowest > 0.0,
			"middles from %.1f to %.1f m, %.1f before" % [lowest, highest, top])
	run.breaker.set_up(run.tuning.breaker_health, true)
	await _seconds(0.5)
	var off: float = 0.0
	for called: StringName in clast.parts:
		if not called in [&"Hips", &"Head", &"Chest"]:
			off = maxf(off, clast.parts[called].position.distance_to(clast.rest[called]))
	_check("Thunderclast: the next run finds it whole and on its knees", clast.kneels > 0.99 and off < 0.001 and not clast.is_up, "off by %.3f m" % off)


func _check_plain() -> void:
	var stone: KitFoeStone = run.breaker
	stone.show_dressed(false)
	_check("Plain look: the plain stone and its ring come back", stone._plain.visible and stone._shut_ring.visible and not stone.clast.visible, "")
	stone.show_dressed(true)


## A hole in a big one of theirs, only while it stands between the camera and him (P2-117).
func _check_hides() -> void:
	await _fresh()
	_quiet()
	await _ticks(4)
	var fort: KitFort = run.outposts[0].fort
	var at: Vector3 = run.outposts[0].global_position
	var room := func() -> float: return fort.stone_look.get_shader_parameter("him_room")
	_check("Hole: none while nothing hides him", room.call() == 0.0, "%.2f" % room.call())
	var beside := Vector3(run.outposts[0].radius, 0.0, 0.0)
	_check("Hole: it hides him with its edge, not from two metres off, nor when it stands behind him",
			_hides(at + beside + Vector3(0.0, 0.0, 5.0), at + beside + Vector3(0.0, 0.0, -5.0), at)
			and not _hides(at + beside * 2.0 + Vector3(0.0, 0.0, 5.0), at + beside * 2.0 + Vector3(0.0, 0.0, -5.0), at)
			and not _hides(at + Vector3(0.0, 0.0, 15.0), at + Vector3(0.0, 0.0, 6.0), at), "")
	KitLook.eye = at + beside + Vector3(0.0, 0.0, 5.0)
	KitLook.him = at + beside + Vector3(0.0, 0.0, -5.0)
	for i in 30:
		fort._process(1.0 / 60.0)
	_check("Hole: it opens then, and no farther than it may", is_equal_approx(room.call(), KitLook.sides.him_room) and fort.crack_look.get_shader_parameter("him_room") == room.call(), "%.2f" % room.call())
	KitLook.him = at + Vector3(0.0, 0.0, 30.0)
	for i in 30:
		fort._process(1.0 / 60.0)
	_check("Hole: and closes again", room.call() == 0.0, "%.2f" % room.call())


func _hides(eye: Vector3, him: Vector3, at: Vector3) -> bool:
	KitLook.eye = eye
	KitLook.him = him
	return KitLook.hides_him(at, run.outposts[0].radius + KitLook.sides.him_beside)
