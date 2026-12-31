extends "res://tools/checks/p2_41_base.gd"
## P2-44 (Taln, the swarm and the army as pixel pictures on the four-kit run,
## spec v1.58) checks: the models, what a picture holds, which one is shown,
## how many are kept, what the swarm, Taln and his army are shown doing.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_44_checks.gd

const FOES: Array[StringName] = [&"kit_walker", &"kit_runner", &"kit_slinger", &"kit_brute"]
## The Student four times more, one for each kit, and the bearer without its plate (P2-49).
## The enemies with a trade and the elites, and six bodies more for one with a plate of his (P2-163).
const TRADES := 16
## They come on Roshar and in a hold on Braize, so every run reads them (P2-173).
const FUSED := 3
const ARMY: Array[StringName] = [&"shield", &"hound", &"sling", &"bull", &"lantern", &"giant", &"guard", &"warden"]
const FOE_BUDGET := 1500
const ARMY_BUDGET := 3000
const STANDS := 1

var pictures: FigurePictures
var figures: KitFigures


func _run() -> void:
	_check_models()
	# As big as the game's window, or every pixel would be a wide one.
	root.size = Vector2i(1280, 720)
	await _fresh()
	figures = run.figures
	pictures = figures.pictures
	_check_read()
	_check_others()
	await _check_his()
	_check_picture()
	_check_view()
	_check_room()
	await _check_swarm()
	await _check_taln()
	await _check_moves()
	await _check_drawn_back()
	await _check_pieces()
	await _check_age()
	await _check_struck()
	await _check_army()
	await _check_behind()
	_check_turned_off()
	print("")
	print("MANUAL  a film of him running, throwing himself and landing among a wave, on a graphics card.")


# --- the models ------------------------------------------------------------------

func _check_models() -> void:
	for spec: Array in [[KitFigures.FOES, FOE_BUDGET, &"threat"], [KitFigures.TRADES, FOE_BUDGET, &"threat"], [KitFigures.ARMY, ARMY_BUDGET, &""]]:
		var scene: Node = (spec[0] as PackedScene).instantiate()
		var faults: Array[String] = []
		var counts: Array[String] = []
		for node: MeshInstance3D in scene.get_children():
			var many: int = 0
			for i in node.mesh.get_surface_count():
				many += (node.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				var material: BaseMaterial3D = node.mesh.surface_get_material(i)
				# A plate of his on one of them keeps his light (P2-163).
				if material.resource_name == "Sig_HisLight":
					continue
				var red: bool = _is(material.albedo_color, &"threat")
				if (spec[2] == &"threat") != (red if material.emission_enabled else spec[2] == &"threat"):
					faults.append("%s %s" % [node.name, material.resource_name])
			counts.append("%s %d" % [node.name, many])
			if many > int(spec[1]) or not node.has_meta("extras") or (node.get_meta("extras") as Dictionary)["joints"].size() != 12:
				faults.append(node.name)
		_check("%s: each within %d triangles, with its joints; what glows is %s" % [spec[0].resource_path.get_file(), spec[1],
				"threat red" if spec[2] == &"threat" else "never the enemy's red"], faults.is_empty(), "%s; faults %s" % [", ".join(counts), faults])
		scene.free()


func _is(color: Color, role: StringName) -> bool:
	var other: Color = KitLook.PALETTE.color(role)
	return absf(color.h - other.h) < 0.02 and color.s > 0.3


func _check_read() -> void:
	var heights: Array[String] = []
	var ok: bool = pictures != null and pictures.figure_count() == FOES.size() + _others() + TRADES + FUSED + ARMY.size() + _others_of_his() + 1
	for type: SwarmType in [run.walker, run.runner, run.slinger, run.brute]:
		var high: float = pictures.get_height(pictures.find_figure(type.figure))
		heights.append("%s %.2f of %.2f" % [type.id, high, type.body_height])
		ok = ok and type.figure == type.id and type.stride > 0.0 and absf(high / type.body_height - 1.0) < 0.35
	for sort in ARMY:
		ok = ok and pictures.find_figure("kit_%s" % sort) >= 0
	_check("Taln, the enemies and eight of the army are read; an enemy is about as tall as what a shot can hit", ok, ", ".join(heights))


func _others() -> int:
	var many: int = 0
	for nodes: PackedStringArray in figures.tuning.others.values():
		many += nodes.size()
	return many


func _others_of_his() -> int:
	var many: int = 0
	for sort in figures.tuning.army:
		many += figures.tuning.army[sort].size()
	return many


## His shields, hounds and slings, and the Well's guards, in more than one body (P2-156).
func _check_his() -> void:
	var scene: Node = KitFigures.ARMY.instantiate()
	var kinds: Dictionary[StringName, String] = {&"shield": "KitShield", &"hound": "KitHound", &"sling": "KitSling", &"guard": "KitGuard", &"warden": "KitWarden"}
	var faults: Array[String] = []
	for sort in figures.tuning.army:
		var joints: Array = (scene.get_node(kinds[sort]).get_meta("extras") as Dictionary)["joints"]
		var nodes: PackedStringArray = figures.tuning.army[sort]
		if figures.bodies(sort) != nodes.size() + 1:
			faults.append(sort)
		for i in nodes.size():
			var figure: int = pictures.find_figure(KitFigures.other_body(StringName("kit_%s" % sort), i + 1))
			var high: float = pictures.get_height(pictures.find_figure(StringName("kit_%s" % sort)))
			# A pole or a tail may stand up over the others.
			if figure < 0 or (scene.get_node(nodes[i]).get_meta("extras") as Dictionary)["joints"] != joints or absf(pictures.get_height(figure) / high - 1.0) > 0.5:
				faults.append(nodes[i])
	scene.free()
	_check("Another body of one of his stands on the same joints", faults.is_empty() and _others_of_his() >= 6, "%d of them, faults %s" % [_others_of_his(), faults])
	var army: SummonKit = run.summon()
	var at := Vector3(0.0, 0.0, -8.0)
	var three: Array[KitUnit] = []
	for i in 3:
		three.append(army._stand(&"shield", at + Vector3(i * 1.5, 0.0, 0.0)))
	var bodies: Array = three.map(func(unit: KitUnit) -> int: return unit.body)
	_check("No two of three shields are alike", bodies == [0, 1, 2], str(bodies))
	var where: Vector3 = three[1].global_position
	army._on_unit_gone(three[1], true)
	run.lose_unit(three[1])
	var fourth: KitUnit = army._stand(&"shield", at + Vector3(6.0, 0.0, 0.0))
	_check("Who comes after one that fell has the body that isn't there now", fourth.body == 1, str(fourth.body))
	var lies: Dictionary = army.fallen_near(where, 2.0)
	army.wake(lies, fourth)
	var again: KitUnit = run.structures().of_kind(&"kit_shield")[-1]
	_check("And one that gets up again has his own", again.sort == &"shield" and again.body == 1 and again != fourth, "%s %d" % [again.sort, again.body])
	for unit: KitUnit in run.structures().of_kind(&"kit_shield"):
		run.lose_unit(unit)
	await _ticks(2)


## The other bodies of a kind (P2-137): as tall, on the same joints, and all of them seen in a crowd.
func _check_others() -> void:
	var scene: Node = KitFigures.FOES.instantiate()
	var kinds: Dictionary[StringName, String] = {&"kit_walker": "KitWalker", &"kit_runner": "KitRunner", &"kit_brute": "KitBrute"}
	var faults: Array[String] = []
	for called: StringName in figures.tuning.others:
		var nodes: PackedStringArray = figures.tuning.others[called]
		var joints: Array = (scene.get_node(kinds[called]).get_meta("extras") as Dictionary)["joints"]
		var high: float = pictures.get_height(pictures.find_figure(called))
		for i in nodes.size():
			var figure: int = pictures.find_figure(KitFigures.other_body(called, i + 1))
			if figure < 0 or (scene.get_node(nodes[i]).get_meta("extras") as Dictionary)["joints"] != joints or absf(pictures.get_height(figure) / high - 1.0) > 0.35:
				faults.append(nodes[i])
	scene.free()
	_check("Another body of a kind stands on the same joints and is about as tall", faults.is_empty() and _others() >= 4, "%d of them, faults %s" % [_others(), faults])
	var swarm: SwarmServer = run.swarm()
	swarm.clear_all()
	var bodies: Dictionary[StringName, int] = {}
	var slots: Array[int] = []
	for i in 300:
		slots.append(run.send(run.walker, run.open_near(Vector3(0.0, 0.0, -60.0))))
	for slot in slots:
		var body: StringName = _body_of(slot, run.walker)
		bodies[body] = bodies.get(body, 0) + 1
	_check("A crowd of walkers comes in all its bodies, about as many of each", bodies.size() == 3 and bodies.values().min() > 70, str(bodies))
	# At one of his stations every second of them isn't there: he mustn't tell it by the body.
	var second: Dictionary[StringName, Vector2i] = {}
	for i in slots.size():
		var body: StringName = _body_of(slots[i], run.walker)
		second[body] = second.get(body, Vector2i.ZERO) + (Vector2i.DOWN if i % 2 == 1 else Vector2i.RIGHT)
	_check("Every second of them has no body of its own", second.values().all(func(of: Vector2i) -> bool: return absi(of.x - of.y) < 24), str(second))
	swarm.clear_all()
	var slinger: int = run.send(run.slinger, Vector3(0.0, 0.0, -60.0))
	_check("A slinger has only the one", _body_of(slinger, run.slinger) == &"kit_slinger", "")
	swarm.clear_all()


## Which body one of them was given, by the number it has.
func _body_of(slot: int, type: SwarmType) -> StringName:
	return figures.body_of(run.swarm().get_enemy_serial(slot), type.figure)


# --- a picture -------------------------------------------------------------------

## Its texels, bottom row first, as [ink, right, up, forward].
func _texels(place: Color, of: FigurePictures = pictures) -> Dictionary:
	var at := Vector2i(int(place.r) % 256, int(place.r) / 256)
	var size := Vector2i(int(place.g) % 256, int(place.g) / 256)
	var from := Vector2i(int(place.a) % 256 - 128, int(place.a) / 256 - 128)
	var image: Image = of.layer_image(int(place.b) % 4096).get_region(Rect2i(at, size))
	return {"image": image, "size": size, "from": from, "doubled": int(place.b) / 4096}


# The shader takes an age over 1.5 for one of the people on Roshar, who have no side:
# whoever of theirs was up for longer had the dark line then, not their own.
func _check_age() -> void:
	var slot: int = run.send(run.walker, OPEN + Vector3(0, 0, -9.0), 60.0)
	await _ticks(2)
	var young: float = swarm.get_enemy_shown_age(slot)
	await _seconds(2.0)
	_check("Whose it is: one of theirs stays theirs however long it is up", young > 0.0 and young < 0.2 and swarm.is_enemy_alive(slot)
			and is_equal_approx(swarm.get_enemy_shown_age(slot), 1.0), "%.2f, then %.2f" % [young, swarm.get_enemy_shown_age(slot)])
	swarm.clear_all()


func _check_picture() -> void:
	var figure: int = pictures.find_figure(&"taln")
	var still: PackedFloat32Array = FigurePoses.pose()
	var behind: Dictionary = _texels(pictures.place(figure, still, 0, 0, 0))
	var high: float = pictures.get_height(figure)
	var size: Vector2i = behind.size
	_check("A picture is as tall as its figure at 3 cm a pixel, and stands on its feet",
			absi(size.y - roundi(high / pictures.get_grain())) <= 2 and absi((behind.from as Vector2i).y) <= 1
			and absi((behind.from as Vector2i).x + size.x / 2) <= 6, "%s from %s, %.2f m" % [size, behind.from, high])
	var image: Image = behind.image
	var filled: int = 0
	var inks: Dictionary[int, bool] = {}
	var wrong: int = 0
	for y in size.y:
		for x in size.x:
			var texel: Color = image.get_pixel(x, y)
			if texel.r8 == 0:
				wrong += int(texel.a8 != 0)
				continue
			filled += 1
			inks[texel.r8] = true
			wrong += int(texel.a8 == 0 or Vector2(texel.g8 - 128, texel.b8 - 128).length() > 129.0)
	_check("Each pixel has one ink, a way it looks and a place in depth, or nothing at all", wrong == 0 and inks.size() >= 5
			and filled > size.x * size.y / 4, "%d of %d filled, %d inks, %d wrong" % [filled, size.x * size.y, inks.size(), wrong])
	# By an ink's number the shader knows whose line goes round it.
	var theirs: int = figures.material.get_shader_parameter("foe_inks")
	var armys: int = figures.material.get_shader_parameter("army_inks")
	var his: Vector2i = _inks_of(&"taln")
	var foe: Vector2i = _inks_of(&"kit_walker")
	var plate: Vector2i = _inks_of(&"kit_duelist_plate")
	var ally: Vector2i = _inks_of(&"kit_shield")
	_check("Whose it is: nobody is drawn with an ink of the other side, not even one with a plate of his on", foe.y <= theirs and plate.y <= theirs
			and ally.x > theirs and ally.y <= armys and his.x > armys, "theirs to %d, the army's to %d: a walker %s, one with his plate %s, a shield %s, he %s" % [theirs, armys, foe, plate, ally, his])
	# His gem is on his chest: seen from the front, not from behind.
	var gem: int = _ink_like(KitLook.PALETTE.color(&"stoneward_light"), FigureModel.Kind.HALF_LIT)
	var front: Dictionary = _texels(pictures.place(figure, still, pictures.get_sides() / 2, 0, 0))
	_check("Side 0 is his back and half way round his front: the gem on his chest shows only there",
			gem > 0 and _count(front.image, gem) >= 4 and _count(image, gem) == 0, "ink %d: %d and %d pixels" % [gem, _count(front.image, gem), _count(image, gem)])
	var twice: Color = pictures.place(figure, still, 0, 0, 0)
	var had: int = pictures.counts().drawn
	var again: Color = pictures.place(figure, still, 0, 0, 0)
	var other: Color = pictures.place(figure, FigurePoses.step(FigurePoses.Gait.new(), 1.0), 0, 0, 0)
	_check("The same view is drawn once and kept; another pose is another picture", twice == again and other != again
			and int(pictures.counts().drawn) == had + 1, "%s, %s" % [again, other])
	var half: Dictionary = _texels(pictures.place(figure, still, 0, 0, 1))
	_check("One size on, a pixel is twice as wide", half.doubled == 1 and absi((half.size as Vector2i).y * 2 - size.y) <= 3, "%s for %s" % [half.size, size])
	var giant: Dictionary = _texels(pictures.place(pictures.find_figure(&"kit_giant"), still, 0, 0, 0))
	_check("The giant's pixels are twice as wide to begin with", giant.doubled == 1, "%s" % [giant.size])


func _count(image: Image, ink: int) -> int:
	var out: int = 0
	for y in image.get_height():
		for x in image.get_width():
			out += int(image.get_pixel(x, y).r8 == ink)
	return out


## An ink there is by its colour: asking for it again gives its number and adds nothing.
## The least and the greatest number among the inks of a figure, from four sides.
func _inks_of(called: StringName) -> Vector2i:
	var figure: int = pictures.find_figure(called)
	var least := Vector2i(256, 0)
	for side in 4:
		var image: Image = _texels(pictures.place(figure, FigurePoses.pose(), side * pictures.get_sides() / 4, 0, 0)).image
		for y in image.get_height():
			for x in image.get_width():
				var ink: int = image.get_pixel(x, y).r8
				if ink > 0:
					least = Vector2i(mini(least.x, ink), maxi(least.y, ink))
	return least


func _ink_like(color: Color, kind: FigureModel.Kind) -> int:
	return pictures.add_ink(color, kind, kind >= FigureModel.Kind.HALF_LIT)


# --- which one -------------------------------------------------------------------

func _check_view() -> void:
	var figure: int = pictures.find_figure(&"kit_walker")
	var none := Vector3i(-1, 0, -1)
	var sides: int = pictures.get_sides()
	pictures.look(Vector3(0.0, 0.8, 5.0), 400.0)
	var back: Vector3i = pictures.view(figure, Vector3.ZERO, 0.0, 1.0, none)
	var front: Vector3i = pictures.view(figure, Vector3.ZERO, PI, 1.0, none)
	_check("%d sides: whoever walks off shows his back, whoever comes his front" % sides, sides == 32 and back.x == 0 and front.x == sides / 2
			and back.y == 0, "%s, %s" % [back, front])
	# Turned a little past the middle between two sides, and back again.
	var a_side: float = TAU / sides
	var seen: Vector3i = back
	var changes: int = 0
	for i in 40:
		var now: Vector3i = pictures.view(figure, Vector3.ZERO, a_side * (0.5 + 0.08 * sin(i * 1.7)), 1.0, seen)
		changes += int(now != seen)
		seen = now
	_check("Nobody flickers between two sides", changes <= 1, "%d changes" % changes)
	pictures.look(Vector3(0.0, 12.0, 1.0), 400.0)
	var over: Vector3i = pictures.view(figure, Vector3.ZERO, 0.0, 1.0, none)
	pictures.look(Vector3(0.0, -12.0, 1.0), 400.0)
	var under: Vector3i = pictures.view(figure, Vector3.ZERO, 0.0, 1.0, none)
	_check("From over the map he is drawn from above, from under it from below", over.y > 4 and under.y < -4, "%d and %d steps of %d degrees" % [over.y, under.y, pictures.get_lift_step()])
	var sizes: Array[int] = []
	var ok: bool = true
	for away: float in [5.0, 10.0, 20.0, 40.0, 80.0]:
		pictures.look(Vector3(0.0, 0.8, away), 400.0)
		sizes.append(pictures.view(figure, Vector3.ZERO, 0.0, 1.0, none).z)
		# Never finer than the screen, as far as the sizes go.
		var lines: float = pictures.get_grain() * (1 << sizes[-1]) * 400.0 / away
		ok = ok and (lines >= 0.9 or sizes[-1] == FigurePictures.SIZES - 1)
	_check("Far off a pixel is wider, so none is under one of the screen's", ok and sizes[0] == 0 and sizes[-1] > 0, "%s" % [sizes])


func _check_room() -> void:
	var small := FigurePictures.new()
	small.set_room(3, 100.0)
	small.set_card(QuadMesh.new(), null)
	var model: FigureModel = FigureModel.read(KitFigures.FOES, ["KitWalker"], small)
	small.add_figure(&"walker", model.corners, model.inks, model.parts, model.joints, 0)
	small.set_frames(0, FigurePictures.DOING_WALK, FigurePoses.flat(FigurePoses.stride(FigurePoses.Gait.new(), 24)))
	var lost: int = 0
	for i in 60:
		small.look(Vector3(0.0, 0.8, 5.0), 400.0)
		var kept: Color = small.place(0, FigurePoses.pose(), 0, 0, 0)
		var was: PackedByteArray = small.layer_image(int(kept.b) % 4096).get_region(Rect2i(int(kept.r) % 256, int(kept.r) / 256, int(kept.g) % 256, int(kept.g) / 256)).get_data()
		for k in 8:
			small.place(0, FigurePoses.step(FigurePoses.Gait.new(), k * 0.7), (i * 5 + k) % 32, i % 5, 0)
		var now: PackedByteArray = small.layer_image(int(kept.b) % 4096).get_region(Rect2i(int(kept.r) % 256, int(kept.r) / 256, int(kept.g) % 256, int(kept.g) / 256)).get_data()
		lost += int(was != now)
	var counts: Dictionary = small.counts()
	_check("Past its room the oldest pictures go, never one on the screen", lost == 0 and counts.layers <= 3 and counts.drawn > counts.pictures
			and counts.refused == 0, "%s; %d lost" % [counts, lost])


# --- the swarm -------------------------------------------------------------------

func _check_swarm() -> void:
	_quiet()
	await _ticks(2)
	var stands: int = _put(run.walker, OPEN + Vector3(3, 0, -6))
	var walks: int = _put(run.walker, OPEN + Vector3(-3, 0, -8), false)
	var flies: int = _put(run.runner, OPEN + Vector3(0, 0, -9))
	await _ticks(20)
	var node: MultiMeshInstance3D = swarm.get_node(^"kit_walker")
	_check("The swarm shows its figures: one quad and one material for all of them", node.multimesh.use_colors
			and node.multimesh.mesh is QuadMesh and node.material_override == figures.material
			and (swarm.get_node(^"kit_runner") as MultiMeshInstance3D).material_override == figures.material, "%s" % [node.multimesh.mesh])
	swarm.lift_enemy(flies, 8.0)
	await _ticks(6)
	var in_air: int = swarm.get_enemy_doing(flies)
	_check("Whoever walks is shown walking, whoever stands standing, whoever is thrown limp",
			swarm.get_enemy_doing(stands) == FigurePictures.DOING_STAND and swarm.get_enemy_doing(walks) == FigurePictures.DOING_WALK
			and in_air == FigurePictures.DOING_THROWN, "%d, %d, %d" % [swarm.get_enemy_doing(stands), swarm.get_enemy_doing(walks), in_air])
	# One at a time: how many different pictures a stride takes.
	swarm.clear_all()
	await _ticks(2)
	walks = _put(run.walker, OPEN + Vector3(0, 0, -14), false)
	await _ticks(10)
	var from: Vector3 = swarm.get_enemy_position(walks)
	var had: int = pictures.counts().drawn
	await _ticks(50)
	var went: float = swarm.get_enemy_position(walks).distance_to(from)
	var drawn: int = int(pictures.counts().drawn) - had
	var most: int = ceili(went / run.walker.stride * figures.tuning.beats)
	_check("His legs go by the metre: %d poses in %.1f m" % [figures.tuning.beats, run.walker.stride], went > 0.8
			and drawn <= most * 3 and drawn >= 6, "%d new pictures in %.1f m" % [drawn, went])
	_check_cores()
	# Nothing is drawn for whoever is behind the eye. He has breathed once before,
	# so that no picture of his own is new meanwhile.
	swarm.clear_all()
	await _seconds(2.5)
	var eye: Camera3D = camera.view_camera()
	var behind: Vector3 = eye.global_position + eye.global_basis.z * 15.0
	_put(run.walker, Vector3(behind.x, 0.0, behind.z), false)
	await _ticks(10)
	had = pictures.counts().drawn
	await _ticks(40)
	drawn = int(pictures.counts().drawn) - had
	var shown: int = node.multimesh.visible_instance_count
	camera.yaw += PI
	await _ticks(20)
	_check("Whoever is out of sight costs nothing, and shows when the view turns", drawn == 0 and shown == 0
			and node.multimesh.visible_instance_count == 1, "%d new pictures, %d shown, then %d" % [drawn, shown, node.multimesh.visible_instance_count])
	camera.recenter()
	swarm.clear_all()
	taln.health.set_invulnerable(&"check", true)
	var near: int = _put(run.walker, taln.global_position + Vector3(0.7, 0, 0))
	var struck: bool = false
	for i in 60:
		await physics_frame
		struck = struck or swarm.get_enemy_doing(near) == FigurePictures.DOING_STRIKE
	_check("A blow shows", struck, "")
	taln.health.set_invulnerable(&"check", false)
	# With no time at all for new ones, he keeps his last.
	pictures.set_room(figures.tuning.layers, 0.0)
	await _ticks(4)
	var refused: int = pictures.counts().refused
	_check("With no time left nobody new is drawn", refused > 0 and pictures.counts().pictures <= 2, "%s" % [pictures.counts()])
	pictures.set_room(figures.tuning.layers, figures.tuning.ms_a_frame)
	for one: ShaderMaterial in [figures.material, figures.behind]:
		one.set_shader_parameter("pictures", pictures.get_texture())
	swarm.clear_all()


## The swarm's pictures are drawn on several cores at once: each must be what one core draws by itself.
func _check_cores() -> void:
	var alone := FigurePictures.new()
	alone.set_room(8, 0.0)
	alone.set_sides(pictures.get_sides())
	alone.set_lift_step(pictures.get_lift_step())
	var model: FigureModel = FigureModel.read(KitFigures.FOES, ["KitWalker"], alone)
	alone.add_figure(&"walker", model.corners, model.inks, model.parts, model.joints, 0)
	var figure: int = pictures.find_figure(&"kit_walker")
	var same: int = 0
	var other: int = 0
	for pose: PackedFloat32Array in FigurePoses.stride(FigurePoses.Gait.new(), figures.tuning.beats):
		for side in pictures.get_sides():
			for lift in 3:
				var had: int = pictures.counts().drawn
				var place: Color = pictures.place(figure, pose, side, lift, 0)
				if int(pictures.counts().drawn) != had:
					continue
				var a: Dictionary = _texels(place)
				var b: Dictionary = _texels(alone.place(0, pose, side, lift, 0), alone)
				# The two number their inks differently: what else a pixel says has to agree.
				var alike: bool = a.size == b.size and a.from == b.from
				if alike:
					var one: PackedByteArray = (a.image as Image).get_data()
					var two: PackedByteArray = (b.image as Image).get_data()
					for i in one.size():
						if i % 4 != 0 and one[i] != two[i] or (one[i] == 0) != (two[i] == 0) and i % 4 == 0:
							alike = false
							break
				same += int(alike)
				other += int(not alike)
	_check("What several cores draw at once is what one draws alone", same >= 6 and other == 0, "%d pictures alike, %d not" % [same, other])


# --- Taln ------------------------------------------------------------------------

func _check_taln() -> void:
	_quiet()
	await _ticks(30)
	var card: KitTalnCard = figures.card
	var body: MeshInstance3D = taln.get_node(^"Body")
	_check("He is shown as pictures; his mesh isn't drawn, and the pictures go where it goes", card.get_parent() == body and body.layers == 0
			and card.is_visible_in_tree() and not (body.get_node(^"Gem") as Node3D).visible, "")
	var told: Array[String] = []
	var ok: bool = _is_doing(&"stand", told)
	hands.walk(Vector2(0, 1))
	await _ticks(20)
	ok = _is_doing(&"run", told) and ok
	hands.walk(Vector2.ZERO)
	await _ticks(30)
	hands.press(&"right")
	await _ticks(12)
	ok = _is_doing(&"wind", told) and ok
	hands.release(&"right")
	await _ticks(8)
	ok = _is_doing(&"fly", told, [&"rise"]) and ok
	taln.drop()
	await _ticks(2)
	ok = _is_doing(&"slam", told) and ok
	await _until_down()
	await _ticks(2)
	ok = _is_doing(&"land", told) and ok
	taln.go_under()
	await _ticks(30)
	ok = _is_doing(&"stand", told, [&"run"]) and ok
	_check("Down under the map his pictures go with him", body.position.y < -1.0 and is_equal_approx(card.global_position.y, body.global_position.y), "%.1f" % body.position.y)
	taln.rise()
	await _until_down()
	run.plague().known[&"spores"] = true
	await _ticks(20)
	hands.take(run.plague())
	run.plague().set_sight(true)
	await _ticks(4)
	ok = _is_doing(&"aim", told) and ok
	run.plague().set_sight(false)
	hands.take(run.meteor())
	taln.health.set_invulnerable(&"back", false)
	taln._safe_left = 0.0
	taln.health.set_invulnerable(&"kit", false)
	taln.health.damage(10000.0, Damage.Type.KINETIC)
	await _ticks(4)
	ok = _is_doing(&"down", told) and ok
	_check("He is shown doing what he does", ok, ", ".join(told))
	# From one pose to the next he takes a few pictures on the way.
	_quiet()
	await _ticks(20)
	var poses: Dictionary[PackedFloat32Array, bool] = {}
	hands.press(&"right")
	for i in 12:
		await process_frame
		poses[card.shown_pose()] = true
	hands.release(&"right")
	_check("He goes from one pose to the next by a few in between", poses.size() >= 4, "%d poses in 0.2 s" % poses.size())
	await _until_down()


func _is_doing(what: StringName, told: Array[String], or_this: Array[StringName] = []) -> bool:
	var now: StringName = figures.card.what()
	told.append("%s: %s" % [what, now])
	return now == what or now in or_this


## P2-165: his blows are moves of a few poses, and he goes with them.
func _check_moves() -> void:
	var card: KitTalnCard = figures.card
	var faults: Array[String] = []
	for move: StringName in KitMoves.ALL:
		var last: float = 0.0
		for key: KitMoves.Part in KitMoves.ALL[move]:
			if key.pose.size() != FigurePoses.pose(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 0.0, 0.0).size() or key.until <= last:
				faults.append(key.called)
			last = key.until
		if last != 1.0 or KitMoves.ALL[move].size() < 3:
			faults.append(move)
	for kit: Kit in run.kits:
		var own: Dictionary = KitTalnCard.GESTURES[kit.id]
		if not own.has(&"left") or not own.values().all(func(move: StringName) -> bool: return KitMoves.ALL.has(move)):
			faults.append(kit.id)
	_check("Blows: each a few poses in a row, and each kit has one for its left button", faults.is_empty(), str(faults))
	var pose: PackedFloat32Array = KitMoves.at(&"cut", 0.4).pose
	_check("Blows: the other hand is the same the other way round", KitMoves.mirrored(pose)[4] == pose[5] and KitMoves.mirrored(pose)[7] == pose[6]
			and KitMoves.mirrored(KitMoves.mirrored(pose)) == pose, "")
	_quiet()
	taln.reset_body(run.open_near(run.well_at() + Vector3(0, 0, -30)))
	hands.take(run.meteor())
	await _ticks(40)
	var first: Dictionary = await _blow()
	var second: Dictionary = await _blow()
	_check("Blows: Meteor's goes through all its poses, from one side and then from the other", first.parts.size() == KitMoves.ALL[&"cut"].size()
			and first.right != second.right and first.turned.x < -0.5 and first.turned.y > 0.5 and second.turned.x < -0.5 and second.turned.y > 0.5
			and signf(first.begins) == -signf(second.begins) and first.begins != 0.0, "%s from %.2f, %s from %.2f" % [first.parts.keys(), first.begins, second.parts.keys(), second.begins])
	_check("Blows: the arc before him goes round with it, not all at once", first.arc.x > 0.0 and first.arc.x < 1.0 and first.arc.y == 1.0, str(first.arc))
	await _ticks(30)
	_check("Blows: afterwards he stands as before", card.what() == &"stand" and card.face == 0.0, "%s %.2f" % [card.what(), card.face])
	hands.walk(Vector2(1, 0))
	await _ticks(20)
	var on_the_way: Dictionary = await _blow()
	hands.walk(Vector2.ZERO)
	_check("Blows: whoever strikes as he runs goes on running", on_the_way.legs.size() >= 4 and on_the_way.speed > 3.0, "%d poses of his legs, %.1f m/s" % [on_the_way.legs.size(), on_the_way.speed])
	await _ticks(30)
	var low: Array[float] = []
	var parts: Dictionary[StringName, bool] = {}
	hands.press(&"right")
	for i in 80:
		await _ticks(1)
		if card.what() == &"wind":
			low.append(card.shown_pose()[FigurePoses.RAISED])
	hands.release(&"right")
	_check("Blows: the longer he draws back, the lower he gets", low.size() > 60 and low[12] < -0.05 and low[40] < low[12] - 0.05 and low[-1] < low[40] - 0.05, "%.2f, %.2f, %.2f" % [low[12], low[40], low[-1]])
	await _until_down()
	taln.reset_body(run.open_near(run.well_at() + Vector3(0, 0, -30)))
	await _ticks(20)
	taln.launch(Vector3.UP * 16.0)
	await _until_down()
	for i in 40:
		await process_frame
		if card.what() == &"land":
			parts[card.doing_now()] = true
	_check("Blows: a landing is a fist, a look up and getting up", parts.size() == 3 and card.what() == &"stand", "%s, then %s" % [parts.keys(), card.what()])


## P2-166: whoever strikes draws back first, theirs and his.
func _check_drawn_back() -> void:
	_quiet()
	await _ticks(20)
	taln.health.set_invulnerable(&"check", true)
	var slot: int = _put(run.walker, taln.global_position + Vector3(0, 0, -5.0), false)
	var seen: Array[int] = []
	var far: float = 0.0
	for i in 200:
		await _ticks(1)
		var now: int = swarm.get_enemy_doing(slot)
		if now == FigurePictures.DOING_RUSH and far == 0.0:
			far = swarm.get_enemy_position(slot).distance_to(taln.global_position)
		seen.append(now)
	var in_a_row: Array[Vector2i] = _in_a_row(seen)
	var order: Array = in_a_row.map(func(of: Vector2i) -> int: return of.x)
	var at: int = order.find(FigurePictures.DOING_STRIKE)
	_check("Drawn back: a walker comes at him with its arms up for the last metre and a half", at > 0 and order[at - 1] == FigurePictures.DOING_RUSH
			and in_a_row[at - 1].y >= 12 and far > 1.8 and far < 3.0, "%s from %.1f m" % [in_a_row, far])
	var again: int = order.find(FigurePictures.DOING_STRIKE, at + 1)
	_check("Drawn back: and before each blow after that", again > 0 and order[again - 1] == FigurePictures.DOING_READY and in_a_row[again - 1].y in range(14, 21), str(in_a_row))
	swarm.clear_all()
	slot = _put(run.walker, taln.global_position + Vector3(0, 0, -4.2))
	await _ticks(20)
	_check("Drawn back: nobody does who only waits round him", swarm.get_enemy_doing(slot) == FigurePictures.DOING_STAND, str(swarm.get_enemy_doing(slot)))
	swarm.clear_all()
	taln.health.set_invulnerable(&"check", false)
	var faults: Array[String] = []
	for called: StringName in [&"kit_walker", &"kit_runner", &"kit_brute", &"kit_slinger", &"kit_duelist", &"kit_student", &"kit_bearer"]:
		var figure: int = pictures.find_figure(called)
		if pictures.count_frames(figure, FigurePictures.DOING_READY) < 2 or pictures.count_frames(figure, FigurePictures.DOING_RUSH) != figures.tuning.beats:
			faults.append(called)
	_check("Drawn back: each kind of them has its own way to", faults.is_empty(), str(faults))
	run.take_kit(run.summon())
	var shield: KitUnit = run.add_unit(&"shield", load("res://data/tuning/kits/units/shield.tres"), OPEN + Vector3(0, 0, -5), INF, 1.0)
	shield.army = run.summon()
	await _ticks(30)
	run.send(run.walker, OPEN + Vector3(0, 0, -9.0), 60.0)
	var poses: Array[int] = []
	var names: Array[StringName] = [&"stand", &"walk", &"rush", &"ready", &"act"]
	for i in 200:
		await _ticks(1)
		poses.append(names.find(shield._card.doing_now()))
	order = _in_a_row(poses).map(func(of: Vector2i) -> StringName: return names[of.x] if of.x >= 0 else &"")
	at = order.find(&"act")
	_check("Drawn back: one of his does too", at > 0 and order[at - 1] in [&"rush", &"ready"] and order.count(&"ready") + order.count(&"rush") >= 2, str(order))
	_quiet()
	for unit: KitUnit in run.units():
		unit.take_damage(1.0e9)
	await _ticks(20)


## P2-168: what a blow at him does to him, how he goes down and how he gets up again.
func _check_struck() -> void:
	_quiet()
	hands.take(run.meteor())
	taln.reset_body(run.open_near(run.well_at() + Vector3(0, 0, -30)))
	taln.health.set_invulnerable(&"back", false)
	taln.health.set_invulnerable(&"kit", false)
	taln._safe_left = 0.0
	await _ticks(50)
	var card: KitTalnCard = figures.card
	var before: Vector3 = -taln.global_basis.z
	var beside: Vector3 = taln.global_basis.x
	taln.take_blow(run.walker.contact_damage, taln.global_position + before)
	await _ticks(3)
	_check("Struck: a bite doesn't move him", card.what() == &"stand", String(card.what()))
	await _seconds(0.5)
	var told: Array[String] = []
	var faces: Array[float] = []
	for way: Vector3 in [before, -before, beside, -beside]:
		taln.take_blow(run.brute.contact_damage, taln.global_position + way * 2.0)
		await _ticks(5)
		told.append(String(card.what()))
		faces.append(card.face)
		await _seconds(figures.tuning.struck_seconds + 0.2)
	_check("Struck: his back gives, or he is thrown forward, by where it came from", told[0] == "struck" and told[1] == "struck_behind" and told[2] == "struck" and told[3] == "struck", str(told))
	_check("Struck: the side it came on goes back", faces[2] < -0.1 and faces[3] > 0.1 and absf(faces[0]) < 0.05, str(faces))
	_check("Struck: and then he stands again", card.what() == &"stand" and absf(card.face) < 0.01, String(card.what()))
	taln.take_blow(run.brute.contact_damage, taln.global_position + before)
	_tap(&"left")
	await _ticks(3)
	_check("Struck: a blow of his own goes first", card.what() == &"cut", String(card.what()))
	await _seconds(0.6)
	var parts: Array[StringName] = []
	taln.take_blow(10000.0, taln.global_position + before)
	while taln.state == KitTaln.State.DOWN:
		await _ticks(1)
		if card.what() == &"down" and (parts.is_empty() or parts[-1] != card.doing_now()):
			parts.append(card.doing_now())
	_check("Struck: he goes down in steps", str(parts) == str([&"down.0", &"down.1", &"down.2", &"down.3"]), str(parts))
	parts.clear()
	for i in 50:
		await _ticks(1)
		if card.what() == &"back" and (parts.is_empty() or parts[-1] != card.doing_now()):
			parts.append(card.doing_now())
	_check("Struck: at the Well he gets up", str(parts) == str([&"back.0", &"back.1", &"back.2"]) and card.what() == &"stand", str(parts))
	taln.health.set_invulnerable(&"back", false)
	taln._safe_left = 0.0
	taln.take_blow(10000.0, taln.global_position + before)
	while taln.state == KitTaln.State.DOWN:
		await _ticks(1)
	hands.walk(Vector2(0, 1))
	await _ticks(12)
	_check("Struck: whoever is off at once doesn't wait for it", card.what() == &"run" and taln.speed() > 3.0, "%s, %.1f m/s" % [card.what(), taln.speed()])
	hands.walk(Vector2.ZERO)
	await _ticks(20)


## P2-167: whoever falls breaks apart, the way the blow went.
func _check_pieces() -> void:
	_quiet()
	hands.take(run.meteor())
	await _ticks(20)
	var pieces: KitPieces = figures.pieces
	var told: Array[Array] = []
	var tell := func(at: Vector3, takes: Vector3) -> void: told.append([at, takes])
	pieces.broke.connect(tell)
	var look: Vector3 = hands.look_flat()
	var had: int = run.kills
	for i in 3:
		run.send(run.walker, taln.global_position + look * 1.6 + look.cross(Vector3.UP) * (i - 1) * 0.7, 0.01)
	await _ticks(4)
	_tap(&"left")
	await _ticks(4)
	_check("Pieces: whoever falls to his blow breaks apart, away from him", run.kills == had + 3 and told.size() == 3 and pieces.visible
			and told.all(func(of: Array) -> bool: return (of[1] as Vector3).dot(look) > 1.0 and (of[1] as Vector3).length() <= KitPieces.tuning.takes_most + 0.01), "%d fell, %s" % [run.kills - had, told])
	await _seconds(KitPieces.tuning.seconds + 0.1)
	_check("Pieces: after a moment they are gone", not pieces.visible, "")
	told.clear()
	run.send(run.walker, taln.global_position + look * 1.6, 0.01)
	swarm.clear_all()
	await _ticks(3)
	_check("Pieces: whoever is only taken away leaves none", told.is_empty(), str(told))
	pieces._on_enemy_broke(KitStory.NOT_THERE, taln.global_position, Vector3.ZERO, Color(1, 1, 1, 1))
	_check("Pieces: whoever wasn't there leaves none", told.is_empty(), str(told))
	had = run.kills
	var behind: int = _put(run.walker, taln.global_position - look * 9.0)
	await _ticks(10)
	swarm.strike(behind, 1.0e6, Damage.Type.KINETIC, Vector3.ZERO)
	await _ticks(3)
	_check("Pieces: where he doesn't look there are none to draw", run.kills == had + 1 and told.is_empty(), "%d fell, %s" % [run.kills - had, told])
	run.take_kit(run.summon())
	var shield: KitUnit = run.summon()._stand(&"shield", taln.global_position + look * 3.0)
	await _ticks(30)
	shield.take_damage(1.0e9)
	await _ticks(3)
	_check("Pieces: one of his does too", told.size() == 1, str(told))
	told.clear()
	KitPieces.tuning.on = false
	pieces._on_enemy_broke(&"kit_walker", taln.global_position, Vector3.ZERO, Color(1, 1, 1, 1))
	KitPieces.tuning.on = true
	for i in KitPieces.tuning.many + 5:
		pieces._on_enemy_broke(&"kit_walker", taln.global_position, Vector3.ZERO, Color(1, 1, 1, 1))
	_check("Pieces: more than there is room for, and the oldest go", told.size() == KitPieces.tuning.many + 5, str(told.size()))
	pieces.broke.disconnect(tell)
	_quiet()
	await _ticks(10)


## What came after what, and for how many ticks each.
static func _in_a_row(seen: Array[int]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for one: int in seen:
		if out.is_empty() or out[-1].x != one:
			out.append(Vector2i(one, 0))
		out[-1].y += 1
	return out


## His left button once, looked at until it is over.
func _blow() -> Dictionary:
	var card: KitTalnCard = figures.card
	var at: Vector3 = taln.global_position + hands.look_flat() * 2.0
	run.send(run.walker, at, 50.0)
	await _ticks(2)
	var out: Dictionary = {parts = {}, legs = {}, turned = Vector2.ZERO, begins = 0.0, arc = Vector2.ZERO, speed = 0.0, right = false}
	hands.press(&"left")
	for i in 40:
		await process_frame
		if not KitMoves.ALL.has(card.what()) or not "." in card.doing_now():
			if out.parts.is_empty():
				continue
			break
		if out.parts.is_empty():
			out.begins = card.face
			out.right = run.fx.from_right
		# How far round his fist's crescent has got (KitHits, P2-175).
		var arc: float = 0.0
		for one: Dictionary in run.hits._slashes:
			if (one.node as Node3D).visible:
				arc = maxf(arc, (one.look as ShaderMaterial).get_shader_parameter("head"))
		if out.arc.x == 0.0:
			out.arc.x = arc
		out.arc.y = maxf(out.arc.y, arc)
		out.parts[card.doing_now()] = true
		out.legs[card.shown_pose().slice(0, 4)] = true
		out.turned = Vector2(minf(out.turned.x, card.face), maxf(out.turned.y, card.face))
		out.speed = taln.speed()
	hands.release(&"left")
	run.swarm().clear_all()
	await _ticks(20)
	return out


# --- the army --------------------------------------------------------------------

func _check_army() -> void:
	_quiet()
	run.take_kit(run.summon())
	var units: Array[KitUnit] = []
	for i in ARMY.size():
		var def: KitUnitTuning = load("res://data/tuning/kits/units/%s.tres" % ARMY[i])
		var unit: KitUnit = run.add_unit(ARMY[i], def, OPEN + Vector3(-7.0 + i * 2.0, 0, -5), INF, 1.0)
		unit.army = run.summon()
		unit.is_free = ARMY[i] in [&"guard", &"warden"]
		if unit.is_free:
			unit.road = 0
		units.append(unit)
	await process_frame
	await process_frame
	var low: float = units[0]._card.position.y
	await _ticks(40)
	var faults: Array[String] = []
	for unit in units:
		if unit._card == null or unit._model != null or unit._card.figure != pictures.find_figure("kit_%s" % unit.sort) \
				or not is_zero_approx(unit._card.position.y) or unit._card.shown_pose().size() != FigurePoses.NUMBERS:
			faults.append(unit.sort)
	_check("Each of the army is shown as its own figure, and comes up out of the ground", faults.is_empty() and low < -0.5, "%.2f m; faults %s" % [low, faults])
	var look: ShaderMaterial = run.find_children("*", "KitFigures", true, false)[0].material
	_check("One of them right before the eye is only his line, so he is in nobody's aim", look.get_shader_parameter("see_through") == 3.2
			and look.get_shader_parameter("army_near") != look.get_shader_parameter("army_line"), str(look.get_shader_parameter("see_through")))
	var line_gone: float = look.get_shader_parameter("line_gone")
	_check("A giant is one from farther off, and nearer than that his line is gone too", 3.4 * float(look.get_shader_parameter("see_through_high")) > 3.2
			and line_gone > 0.0 and line_gone < float(look.get_shader_parameter("see_through_high")), str(line_gone))
	_check("Taln goes too where the camera is pushed into his back, and never at the nearest it comes by itself",
			float(look.get_shader_parameter("him_gone")) > 0.5 and float(look.get_shader_parameter("him_gone")) < 2.0, str(look.get_shader_parameter("him_gone")))
	var hurt: KitUnit = units[0]
	hurt.hp = hurt.max_hp * 0.5
	await process_frame
	await process_frame
	_check("Whoever is worn down goes gray", hurt._card.rooted > 0.3 and units[1]._card.rooted < 0.05, "%.2f" % hurt._card.rooted)


# --- off -------------------------------------------------------------------------

## P2-125: whoever of theirs is behind stone he raised shows through it.
func _check_behind() -> void:
	var behind: ShaderMaterial = figures.behind
	var apart: Array[StringName] = KitFigures.WHERE.filter(func(what: StringName) -> bool:
		return behind.get_shader_parameter(what) != figures.material.get_shader_parameter(what))
	_check("Behind his wall: drawn again after everything else, where the card stands", figures.material.next_pass == behind and behind.render_priority > figures.material.render_priority
			and apart.is_empty(), "apart: %s" % [apart])
	_check("Behind his wall: only theirs, in their light", behind.get_shader_parameter("foe_inks") > 0 and behind.get_shader_parameter("foe_inks") < figures.material.get_shader_parameter("army_inks")
			and behind.get_shader_parameter("color") == KitLook.foe_light() and behind.get_shader_parameter("line_shows") > behind.get_shader_parameter("fill_shows"), "")
	run.earth().stone = 20.0
	var wall: KitWall = run.earth().raise_wall([Vector3(4.0, 0.0, 4.0), Vector3(6.0, 0.0, 4.0)])
	await _ticks(2)
	var others: Array[String] = []
	for node: MeshInstance3D in run.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count() if node.mesh else 0:
			var stone: ShaderMaterial = node.get_active_material(i) as ShaderMaterial
			if stone and stone.get_shader_parameter("shows_through") == true and not run.structures().is_ancestor_of(node):
				others.append(node.name)
	_check("Behind his wall: through what he raised, through no other stone", wall.blocks[0]._material.get_shader_parameter("shows_through") == true and others.is_empty(), "others: %s" % [others])


func _check_turned_off() -> void:
	var off: KitFigureTuning = figures.tuning.duplicate()
	off.on = false
	var other := KitFigures.new()
	other.tuning = off
	other.set_up(run)
	swarm.set_pictures(null)
	var node: MultiMeshInstance3D = swarm.get_node(^"kit_walker")
	_check("Turned off, everybody is drawn as before: the swarm by its meshes, the army by its blocks", other.pictures == null
			and other.card_for(&"shield") == null and node.multimesh.mesh == run.walker.mesh and not node.multimesh.use_colors
			and node.material_override == run.walker.material, "")
	swarm.set_pictures(pictures)
	other.free()
