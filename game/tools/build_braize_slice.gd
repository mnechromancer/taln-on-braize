extends "res://tools/build_graybox_station.gd"
## One-shot generator for scenes/braize_slice.tscn (P2-10): a 256 m slice of
## the persistent map with three regions, one per tier, stacked north (deeper)
## from the Tier I entry in the south. Ridges split the regions; each exit
## through a ridge is sealed until that region's breaker falls. The Tier II
## ridge has two routes: an open one far west and a gated shortcut by the
## Tier II breaker site. Reuses the station builder's wiring. Rerunning it
## overwrites manual edits to that scene, and makes it the main scene.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path game --script res://tools/build_braize_slice.gd

const SLICE_PATH := "res://scenes/braize_slice.tscn"
const SLICE_SIZE := 256

## Palette roles: seals are the Well's own stone (quiet, and unlike the gate);
## gates are Voidlight (spec v1.11).
const SEAL_ROLE := &"well_glow"
const GATE_ROLE := &"voidlight_core"

## Taller than any launch peaks, so a launch can't clear a seal (P2-12).
const RIDGE_HEIGHT := 12.0
const RIDGE_THICKNESS := 2.0
const PASSAGE_WIDTH := 8.0
## Ridge lines (z) and the passages through each (x centers).
const RIDGE_I_Z := 43.0
## The open way down, then the Shelf's drop (P2-23): gated, straight south of the Tier I site.
const RIDGE_I_OPEN_X := 0.0
const RIDGE_I_GATED_X := -80.0
const RIDGE_I_PASSAGES: Array[float] = [RIDGE_I_OPEN_X, RIDGE_I_GATED_X]
const RIDGE_II_Z := -43.0
const RIDGE_II_OPEN_X := -108.0
const RIDGE_II_GATED_X := 40.0
## A gate's blocker sits this far along z from its ridge line: just past the region's seal.
const GATE_OFFSET := -1.5

## Launch pads (P2-12): position, landing target, apex above the pad. Each
## lands inside its own region: onto plateaus and ledges, or across the region.
const LAUNCH_PADS := [
	[Vector3(48.0, 0.0, 104.0), Vector3(20.0, 1.5, 82.0), 6.0],
	[Vector3(-10.0, 0.0, 110.0), Vector3(-30.0, 3.0, 100.0), 6.0],
	[Vector3(60.0, 0.0, 52.0), Vector3(-20.0, 0.0, 70.0), 10.0],
	[Vector3(0.0, 0.0, 35.0), Vector3(-40.0, 3.0, 0.0), 7.0],
	[Vector3(60.0, 0.0, 30.0), Vector3(30.0, 4.5, 18.0), 7.0],
	[Vector3(-90.0, 0.0, 0.0), Vector3(-100.0, 0.0, -30.0), 8.0],
	[Vector3(-100.0, 0.0, -60.0), Vector3(-40.0, 0.0, -100.0), 10.0],
	[Vector3(20.0, 0.0, -60.0), Vector3(60.0, 1.5, -90.0), 7.0],
]

## id, display name, tier, bounds (x, z, width, depth), breaker site.
const REGIONS := [
	[&"the_shelf", "The Shelf", 1, Rect2(-128.0, 44.0, 256.0, 84.0), Vector3(-80.0, 0.0, 80.0)],
	[&"ninefold_descent", "Ninefold Descent", 2, Rect2(-128.0, -42.0, 256.0, 84.0), Vector3(70.0, 0.0, -10.0)],
	[&"where_he_kept_the_count", "Where He Kept the Count", 3, Rect2(-128.0, -128.0, 256.0, 84.0), Vector3(0.0, 0.0, -100.0)],
]

## P3-03: the Shelf's kit (art/blender/shelf_kit) dresses its CSG, which keeps
## collision under it. Each piece is modelled to enclose the CSG it sits on.
const KIT_PATH := "res://art/models/kit/%s.glb"
const RIDGE_VARIANTS: Array[String] = ["ridge_a", "ridge_b", "ridge_c"]
const RIDGE_BLOCK_LENGTH := 4.0
const WALL_BLOCK_LENGTH := 2.0
## The kit's 20 degree ramp rises this far; taller ramps scale it along their run and rise.
const KIT_RAMP_RISE := 1.5
## Accretion off the routes: piece, position, yaw (degrees).
const SHELF_CRAGS := [
	["crag_a", Vector3(-108.0, 0.0, 50.0), 30.0],
	["crag_b", Vector3(-118.0, 0.0, 122.0), 140.0],
	["crag_b", Vector3(112.0, 0.0, 121.0), -50.0],
	["crag_a", Vector3(118.0, 0.0, 51.0), 200.0],
]
## Nine pillars on a ring: centre, radius.
const SHELF_PILLARS_CENTER := Vector3(-100.0, 0.0, 108.0)
const SHELF_PILLARS_RADIUS := 7.0
const SHELF_BREAKER_PATH := "res://art/models/shelf_breaker.glb"


func _out_path() -> String:
	return SLICE_PATH


func _root_name() -> String:
	return "BraizeSlice"


func _root_script() -> String:
	return "res://scripts/map/braize_slice.gd"


func _ground_size() -> int:
	return SLICE_SIZE


func _spawn_position() -> Vector3:
	return Vector3(60.0, 0.0, 112.0)


func _is_main_scene() -> bool:
	return true


func _add_raised_geometry() -> void:
	var raised := CSGCombiner3D.new()
	raised.name = "RaisedGeometry"
	raised.use_collision = true
	raised.material_override = _env_material(&"ground_base", &"ground_mid", false)
	_own(raised, _root)
	var walls: Array[CSGBox3D] = []

	# Ridges between the tiers, broken by their passages.
	walls.append_array(_add_ridge(raised, "RidgeI", RIDGE_I_Z, RIDGE_I_PASSAGES))
	walls.append_array(_add_ridge(raised, "RidgeII", RIDGE_II_Z, [RIDGE_II_OPEN_X, RIDGE_II_GATED_X]))

	# Tier I, The Shelf: a nine-sided plateau, a 3 m ledge with one ramp, two walls.
	_add_plateau(raised, "ShelfPlateau", Vector3(20.0, 0.0, 80.0), 12.0, 1.5, [0, 3, 6])
	_add_box(raised, "ShelfLedge", Vector3(10.0, 3.0, 10.0), Vector3(-30.0, 1.5, 100.0))
	_add_ramp(raised, "ShelfLedgeRamp", 20.0, 3.0, Vector3(-25.0, 0.0, 100.0), Vector3.RIGHT)
	walls.append(_add_box(raised, "ShelfWallA", Vector3(12.0, 3.0, 1.0), Vector3(-50.0, 1.5, 60.0)))
	walls.append(_add_box(raised, "ShelfWallB", Vector3(1.0, 3.0, 10.0), Vector3(85.0, 1.5, 60.0)))

	# Tier II, Ninefold Descent: a high plateau, a 4.5 m drop ledge, two walls.
	_add_plateau(raised, "DescentPlateau", Vector3(-40.0, 0.0, 0.0), 14.0, 3.0, [0, 4])
	_add_box(raised, "DescentLedge", Vector3(10.0, 4.5, 10.0), Vector3(30.0, 2.25, 20.0))
	_add_ramp(raised, "DescentLedgeRamp", 20.0, 4.5, Vector3(30.0, 0.0, 25.0), Vector3.BACK)
	walls.append(_add_box(raised, "DescentWallA", Vector3(16.0, 3.0, 1.0), Vector3(0.0, 1.5, -20.0)))
	walls.append(_add_box(raised, "DescentWallB", Vector3(1.0, 3.0, 14.0), Vector3(95.0, 1.5, 15.0)))

	# Tier III, Where He Kept the Count: a plateau and two walls by the site.
	_add_plateau(raised, "CountPlateau", Vector3(60.0, 0.0, -90.0), 12.0, 1.5, [2, 5, 8])
	walls.append(_add_box(raised, "CountWallA", Vector3(1.0, 3.0, 16.0), Vector3(-30.0, 1.5, -80.0)))
	walls.append(_add_box(raised, "CountWallB", Vector3(16.0, 3.0, 1.0), Vector3(30.0, 1.5, -112.0)))

	for wall in walls:
		wall.add_to_group(StationGround.WALL_BLOCK_GROUP, true)

	_dress_shelf(raised)


func _add_pools() -> void:
	var pool_scene: PackedScene = load("res://scenes/well_pool.tscn")
	var spots: Array[Vector3] = [Vector3(40.0, 0.0, 98.0), Vector3(0.0, 0.0, 112.0), Vector3(70.0, 0.0, 66.0)]
	for i in spots.size():
		var pool: Node3D = pool_scene.instantiate()
		pool.name = "WellPool%d" % (i + 1)
		pool.position = spots[i]
		_own(pool, _root)


func _add_extras() -> void:
	var tuning: RegionTuning = load("res://data/tuning/region_tuning.tres")
	_root.set("region_tuning", tuning)
	_add_regions(tuning)
	_add_caps(tuning, _add_gates())
	_add_systems()
	_add_launch_pads()
	_add_menus()


# --- the parts of _add_extras, for a map that extends this builder (P2-33) ---

func _add_regions(tuning: RegionTuning) -> void:
	for entry: Array in REGIONS:
		var region := Node3D.new()
		region.name = String(entry[0]).to_pascal_case()
		region.set_script(load("res://scripts/map/region.gd"))
		region.set("id", entry[0])
		region.set("display_name", entry[1])
		region.set("tier", entry[2])
		region.set("bounds", entry[3])
		_own(region, _root)
		var site := Node3D.new()
		site.name = "BreakerSite"
		site.set_script(load("res://scripts/map/breaker_site.gd"))
		site.set("tuning", tuning)
		site.position = entry[4]
		_own(site, region)
		if int(entry[2]) == 1:
			_add_breaker(site, SHELF_BREAKER_PATH)
		var seals := Node3D.new()
		seals.name = "Seals"
		_own(seals, region)
		match int(entry[2]):
			1:
				_add_barrier(seals, "Seal", Vector3(RIDGE_I_OPEN_X, 0.0, RIDGE_I_Z), _role_color(SEAL_ROLE))
				_add_barrier(seals, "SealDrop", Vector3(RIDGE_I_GATED_X, 0.0, RIDGE_I_Z), _role_color(SEAL_ROLE))
			2:
				_add_barrier(seals, "SealWest", Vector3(RIDGE_II_OPEN_X, 0.0, RIDGE_II_Z), _role_color(SEAL_ROLE))
				_add_barrier(seals, "SealShortcut", Vector3(RIDGE_II_GATED_X, 0.0, RIDGE_II_Z), _role_color(SEAL_ROLE))


## P2-23: each gate stands just past a seal; the seal's breaker reveals it.
func _add_gates() -> Array[GateDef]:
	return [
		_add_gate("ShelfDropGate", "res://data/map/shelf_drop.tres", Vector3(RIDGE_I_GATED_X, 0.0, RIDGE_I_Z + GATE_OFFSET)),
		_add_gate("ShortcutGate", "res://data/map/shortcut_gate.tres", Vector3(RIDGE_II_GATED_X, 0.0, RIDGE_II_Z + GATE_OFFSET)),
	]


## The between-run screen's gates and the skills whose caps it can raise.
func _add_caps(tuning: RegionTuning, gates: Array[GateDef]) -> void:
	var screen: Node = _root.get_node("BetweenRunScreen")
	screen.set("gates", gates)
	# Every Aspect's kit and the breaker-drop skills' caps can be raised too.
	var cap_skills: Array[SkillDef] = screen.get("cap_skills")
	for aspect: AspectDef in (load("res://data/tuning/cycle_tuning.tres") as CycleTuning).aspects:
		for skill: SkillDef in aspect.starting_skills:
			if not cap_skills.has(skill):
				cap_skills.append(skill)
	for skill: SkillDef in tuning.breaker_offer_pool:
		if not cap_skills.has(skill):
			cap_skills.append(skill)
	screen.set("cap_skills", cap_skills)


## P2-11: what Earthshaper raises; P2-13: the swarm's Awareness of Taln;
## P2-16: bargains, offered on commander kills.
func _add_systems() -> void:
	var structures := Node3D.new()
	structures.name = "Structures"
	structures.set_script(load("res://scripts/structures/structures.gd"))
	structures.set("taln", _root.get_node("Taln"))
	structures.set("swarm", _root.get_node("SwarmServer"))
	structures.set("ground", _root.get_node("StationGround"))
	structures.set("motes", _root.get_node("MoteServer"))
	_own(structures, _root)
	var awareness: Node = null
	if _has_awareness():
		awareness = Node.new()
		awareness.name = "Awareness"
		awareness.set_script(load("res://scripts/swarm/awareness.gd"))
		awareness.set("tuning", load("res://data/tuning/awareness_tuning.tres"))
		awareness.set("taln", _root.get_node("Taln"))
		awareness.set("swarm", _root.get_node("SwarmServer"))
		_own(awareness, _root)
	var boons := Node.new()
	boons.name = "Boons"
	boons.set_script(load("res://scripts/boons/boons.gd"))
	boons.set("tuning", load("res://data/tuning/boon_tuning.tres"))
	boons.set("taln", _root.get_node("Taln"))
	boons.set("swarm", _root.get_node("SwarmServer"))
	boons.set("awareness", awareness)
	boons.set("structures", structures)
	boons.set("slice", _root)
	_own(boons, _root)


func _has_awareness() -> bool:
	return true


func _add_launch_pads() -> void:
	var launch_tuning: LaunchTuning = load("res://data/tuning/launch_tuning.tres")
	for i in LAUNCH_PADS.size():
		var pad := Node3D.new()
		pad.name = "LaunchPad%d" % (i + 1)
		pad.set_script(load("res://scripts/map/launch_pad.gd"))
		pad.set("tuning", launch_tuning)
		pad.position = LAUNCH_PADS[i][0]
		pad.set("target", LAUNCH_PADS[i][1])
		pad.set("apex", LAUNCH_PADS[i][2])
		_own(pad, _root)


func _add_menus() -> void:
	var start := CanvasLayer.new()
	start.name = "StartScreen"
	start.set_script(load("res://scripts/ui/start_screen.gd"))
	start.set("slice", _root)
	_own(start, _root)

	var kit_menu := CanvasLayer.new()
	kit_menu.name = "KitOfferMenu"
	kit_menu.set_script(load("res://scripts/ui/kit_offer_menu.gd"))
	kit_menu.set("slice", _root)
	kit_menu.set("taln", _root.get_node("Taln"))
	kit_menu.set("catalysis", _root.get_node("Catalysis"))
	kit_menu.set("level_menu", _root.get_node("LevelUpMenu"))
	_own(kit_menu, _root)
	# P2-16: the bargain offer waits behind the breaker drop.
	var boon_menu := CanvasLayer.new()
	boon_menu.name = "BoonOfferMenu"
	boon_menu.set_script(load("res://scripts/ui/boon_offer_menu.gd"))
	boon_menu.set("boons", _root.get_node("Boons"))
	boon_menu.set("taln", _root.get_node("Taln"))
	boon_menu.set("catalysis", _root.get_node("Catalysis"))
	boon_menu.set("level_menu", _root.get_node("LevelUpMenu"))
	boon_menu.set("kit_menu", _root.get_node("KitOfferMenu"))
	_own(boon_menu, _root)


## P3-03: the kit over the Shelf's CSG (Ridge I, the plateau, the ledge, their
## ramps and the two walls), then crags and a ring of nine pillars, each with
## a CSG cylinder at its Collider_* marks so it blocks like the rest.
func _dress_shelf(raised: CSGCombiner3D) -> void:
	var dressing := Node3D.new()
	dressing.name = "ShelfDressing"
	dressing.set_script(load("res://scripts/render/env_dressing.gd"))
	dressing.set("materials", _kit_materials(raised))
	_own(dressing, _root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for i in 3:
		var ridge := raised.get_node("RidgeI%d" % i) as CSGBox3D
		_tile_box(dressing, ridge, RIDGE_VARIANTS, RIDGE_BLOCK_LENGTH, rng)
	for wall_name: String in ["ShelfWallA", "ShelfWallB"]:
		_tile_box(dressing, raised.get_node(wall_name) as CSGBox3D, ["wall_block"], WALL_BLOCK_LENGTH, rng)
	var plateau := raised.get_node("ShelfPlateau") as CSGPolygon3D
	_add_kit(dressing, "plateau", Transform3D(Basis(), plateau.position))
	var ledge := raised.get_node("ShelfLedge") as CSGBox3D
	_add_kit(dressing, "ledge_block", Transform3D(Basis(), ledge.position - Vector3.UP * ledge.size.y * 0.5))
	for ramp_name: String in ["ShelfPlateauRamp0", "ShelfPlateauRamp3", "ShelfPlateauRamp6", "ShelfLedgeRamp"]:
		_dress_ramp(dressing, raised.get_node(ramp_name) as CSGPolygon3D)
	for crag: Array in SHELF_CRAGS:
		_add_kit(dressing, crag[0], Transform3D(Basis(Vector3.UP, deg_to_rad(crag[2])), crag[1]), raised)
	for k in PLATEAU_SIDES:
		var a: float = TAU * k / PLATEAU_SIDES + rng.randf_range(-0.08, 0.08)
		var at: Vector3 = SHELF_PILLARS_CENTER + Vector3(sin(a), 0.0, cos(a)) * SHELF_PILLARS_RADIUS
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(1.0, rng.randf_range(0.85, 1.2), 1.0))
		_add_kit(dressing, "pillar", Transform3D(basis, at), raised)


## Kit blocks along a CSG box's long side, one every block_length, the variant
## and a half turn picked by rng (a turned block still encloses it).
func _tile_box(parent: Node3D, box: CSGBox3D, variants: Array[String], block_length: float,
		rng: RandomNumberGenerator) -> void:
	var along_x: bool = box.size.x >= box.size.z
	var length: float = box.size.x if along_x else box.size.z
	var count: int = roundi(length / block_length)
	var axis: Vector3 = Vector3.RIGHT if along_x else Vector3.BACK
	var yaw: float = 0.0 if along_x else -PI / 2.0
	var floor_center: Vector3 = box.position - Vector3.UP * box.size.y * 0.5
	for i in count:
		var at: Vector3 = floor_center + axis * (-length * 0.5 + block_length * (i + 0.5))
		var turn: float = yaw + (PI if rng.randf() < 0.5 else 0.0)
		_add_kit(parent, variants[rng.randi() % variants.size()], Transform3D(Basis(Vector3.UP, turn), at))


## The kit ramp over a CSG ramp: same top edge and run, scaled to its rise.
func _dress_ramp(parent: Node3D, ramp: CSGPolygon3D) -> void:
	var rise: float = ramp.polygon[2].y
	var run: float = ramp.polygon[1].x
	var outward: Vector3 = ramp.transform.basis.x
	var side: Vector3 = ramp.transform.basis.z
	var top_edge: Vector3 = ramp.transform.origin - side * RAMP_WIDTH * 0.5
	var scale: float = rise / KIT_RAMP_RISE
	var basis := Basis(outward, Vector3.UP, side).scaled_local(Vector3(scale, scale, 1.0))
	_add_kit(parent, "ramp_20", Transform3D(basis, top_edge + outward * run * 0.5))


## A kit piece instanced under parent. With colliders_into, every Collider_*
## mark in it becomes a nine-sided CSG cylinder there (x scale = radius, y
## scale = height, standing on the mark).
func _add_kit(parent: Node3D, piece: String, xform: Transform3D, colliders_into: CSGCombiner3D = null) -> Node3D:
	var scene: PackedScene = load(KIT_PATH % piece)
	var node: Node3D = scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	node.name = "%s%d" % [piece.to_pascal_case(), parent.get_child_count()]
	node.transform = xform
	_own(node, parent)
	if colliders_into != null:
		_add_colliders(node, colliders_into)
	return node


func _add_colliders(node: Node3D, into: CSGCombiner3D, prefix: String = "") -> void:
	for mark: Node in node.find_children("Collider_*", "Node3D", true, false):
		var cylinder := CSGCylinder3D.new()
		cylinder.name = "%s%s" % [prefix if prefix else String(node.name), mark.name.trim_prefix("Collider_")]
		cylinder.sides = PLATEAU_SIDES
		cylinder.radius = 1.0
		cylinder.height = 1.0
		cylinder.transform = _relative(into).affine_inverse() * _relative(mark as Node3D) \
				* Transform3D(Basis(), Vector3.UP * 0.5)
		_own(cylinder, into)


## A node's transform relative to the scene root (the builder's tree isn't live).
func _relative(node: Node3D) -> Transform3D:
	var xform: Transform3D = Transform3D.IDENTITY
	var at: Node = node
	while at != _root and at is Node3D:
		xform = (at as Node3D).transform * xform
		at = at.get_parent()
	return xform


## The braize_flat materials the kit's palette materials map to: ground base
## as the raised CSG shows it, and the Well's seams as the ground's glow.
func _kit_materials(raised: CSGCombiner3D) -> Dictionary[StringName, Material]:
	var palette: Palette = load("res://data/art/palette.tres")
	var render: RenderTuning = load("res://data/tuning/render_tuning.tres")
	var seam := ShaderMaterial.new()
	seam.shader = load("res://shaders/braize_flat.gdshader")
	var base: Color = palette.color(&"ground_base")
	var glow: Color = palette.color(&"well_glow")
	seam.set_shader_parameter("base", Color(base.r + glow.r * render.seam_glow, base.g + glow.g * render.seam_glow,
			base.b + glow.b * render.seam_glow))
	seam.set_shader_parameter("albedo", palette.color(&"ground_mid"))
	seam.set_shader_parameter("seams", false)
	var out: Dictionary[StringName, Material] = {&"Env_GroundBase": raised.material_override, &"Env_WellGlow": seam}
	return out


## The region's breaker model, standing at its site (BreakerSite recolours its
## seams); its feet block through CSG cylinders in the raised geometry.
func _add_breaker(site: Node3D, path: String) -> void:
	var breaker := Node3D.new()
	breaker.name = "Breaker"
	breaker.set_script(load("res://scripts/render/env_dressing.gd"))
	breaker.set("materials", _root.get_node("ShelfDressing").get("materials"))
	_own(breaker, site)
	var scene: PackedScene = load(path)
	var model: Node3D = scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	model.name = "Model"
	_own(model, breaker)
	_add_colliders(model, _root.get_node("RaisedGeometry") as CSGCombiner3D, "Breaker")


func _add_gate(gate_name: String, def_path: String, at: Vector3) -> GateDef:
	var gate := Node3D.new()
	gate.name = gate_name
	gate.set_script(load("res://scripts/map/gate.gd"))
	var def: GateDef = load(def_path)
	gate.set("def", def)
	_own(gate, _root)
	_add_barrier(gate, "Blocker", at, _role_color(GATE_ROLE), 1.0)
	return def


## A ridge along x at z, with a PASSAGE_WIDTH gap at each passage center.
func _add_ridge(parent: Node, ridge_name: String, z: float, passages: Array[float]) -> Array[CSGBox3D]:
	var half: float = SLICE_SIZE / 2.0
	var edges: Array[float] = [-half]
	var sorted: Array[float] = passages.duplicate()
	sorted.sort()
	for x in sorted:
		edges.append(x - PASSAGE_WIDTH / 2.0)
		edges.append(x + PASSAGE_WIDTH / 2.0)
	edges.append(half)
	var boxes: Array[CSGBox3D] = []
	for i in range(0, edges.size(), 2):
		var from: float = edges[i]
		var to: float = edges[i + 1]
		boxes.append(_add_box(parent, "%s%d" % [ridge_name, i / 2], Vector3(to - from, RIDGE_HEIGHT, RIDGE_THICKNESS),
				Vector3((from + to) / 2.0, RIDGE_HEIGHT / 2.0, z)))
	return boxes


## A nine-sided plateau at center with a 20° ramp on each listed face (face
## k points along 40k° from +Z).
func _add_plateau(parent: Node, plateau_name: String, center: Vector3, radius: float, height: float,
		ramp_faces: Array) -> void:
	var plateau := CSGPolygon3D.new()
	plateau.name = plateau_name
	var face_step: float = TAU / PLATEAU_SIDES
	var points := PackedVector2Array()
	for k in PLATEAU_SIDES:
		var a: float = face_step * (k + 0.5)
		points.append(Vector2(sin(a), cos(a)) * radius)
	plateau.polygon = points
	plateau.depth = height
	plateau.rotation.x = PI / 2.0
	plateau.position = center
	_own(plateau, parent)
	var apothem: float = radius * cos(face_step / 2.0)
	for face: int in ramp_faces:
		var normal := Vector3(sin(face_step * face), 0.0, cos(face_step * face))
		_add_ramp(parent, "%sRamp%d" % [plateau_name, face], 20.0, height, center + normal * apothem, normal)


func _role_color(role: StringName) -> Color:
	return (load("res://data/art/palette.tres") as Palette).color(role)


## A standalone barrier box (a seal or a gate blocker) filling a passage at
## center: its own collision, blocking the swarm's ground cells.
func _add_barrier(parent: Node, barrier_name: String, center: Vector3, color: Color,
		thickness: float = RIDGE_THICKNESS) -> void:
	var box := CSGBox3D.new()
	box.name = barrier_name
	box.size = Vector3(PASSAGE_WIDTH + OVERLAP * 2.0, RIDGE_HEIGHT, thickness)
	box.position = center + Vector3.UP * RIDGE_HEIGHT / 2.0
	box.use_collision = true
	box.material_override = _flat_material(color)
	_own(box, parent)
	box.add_to_group(StationGround.WALL_BLOCK_GROUP, true)
