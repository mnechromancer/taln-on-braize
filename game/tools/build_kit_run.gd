extends "res://tools/build_graybox_station.gd"
## One-shot generator for the four-kit run's scenes (P2-41, spec v1.54), one for
## each map in data/map/kits/ (KitMapLayout, spec v1.62): roads from the breaker
## down to the Well, an outpost on each, high ground and pillars between them,
## and lit seams where Earthshaper can raise a tower. It keeps the station's
## shared wiring and takes out what the four kits replace. Rerunning it
## overwrites manual edits to that scene.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --path game --script res://tools/build_kit_run.gd -- [--map=two|three|round|stones|view|gaps|field|gates|...]
## Play: Godot_v4.8-stable_win64.exe --path game res://scenes/kit_run.tscn (the others: kit_run_<map>.tscn)

const LAYOUTS := "res://data/map/kits/%s.tres"
const EDGE := 1.6
const PILLAR_RADIUS := 1.15
const PILLAR_HEIGHT := 6.6
## Radius, height and eyes of an outpost and of the breaker.
const OUTPOST: Array = [2.4, 7.0, [Vector3(0, 4.6, 2.3)]]
const BREAKER: Array = [4.0, 9.0, [Vector3(-1.05, 6.2, 3.1), Vector3(1.05, 6.2, 3.1), Vector3(0, 4.3, 3.2)]]
## The kits, in the order of the keys 1 to 4.
const KITS: Array[Array] = [
	["Meteor", "meteor_kit"], ["Plague", "plague_kit"], ["Earth", "earth_kit"], ["Summon", "summon_kit"],
]


var layout: KitMapLayout = load(LAYOUTS % _map_asked())


static func _map_asked() -> String:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--map="):
			return word.get_slice("=", 1)
	return KitMapLayout.FIRST


func _out_path() -> String:
	return KitMapLayout.scene_of(layout.id)


func _root_name() -> String:
	return "KitRun"


func _root_script() -> String:
	return "res://scripts/kits/kit_run.gd"


func _ground_size() -> int:
	return layout.ground_size


func _ground_position() -> Vector3:
	return KitMapLayout.on_ground(layout.ground_at)


func _spawn_position() -> Vector3:
	return KitMapLayout.on_ground(layout.start)


func _fog_density() -> float:
	return 0.0025


## From behind his shoulder he has to see them from far off.
func _ambient_energy() -> float:
	return 0.9


## The same ground, with the light out of its cracks (spec v1.56).
func _ground_material() -> ShaderMaterial:
	var material: ShaderMaterial = super._ground_material()
	material.shader = load("res://shaders/kit_stone.gdshader")
	return material


func _taln_scene() -> String:
	return "res://scenes/kit_taln.tscn"


func _camera_scene() -> String:
	return "res://scenes/kit_camera.tscn"


func _render_tuning() -> String:
	return "res://data/tuning/kits/kit_render_tuning.tres"


func _swarm_tuning() -> String:
	return "res://data/tuning/kits/kit_swarm_tuning.tres"


func _group(called: String) -> Node3D:
	var group := Node3D.new()
	group.name = called
	return _own(group, _root)


func _scripted(node: Node, called: String, path: String, parent: Node) -> Node:
	node.name = called
	node.set_script(load(path))
	return _own(node, parent)


func _add_raised_geometry() -> void:
	var map: Node3D = _group("Map")
	for i in layout.pillars.size():
		var pillar: Node = _scripted(StaticBody3D.new(), "Pillar%d" % (i + 1), "res://scripts/kits/kit_stone.gd", map)
		pillar.set("radius", PILLAR_RADIUS)
		pillar.set("height", PILLAR_HEIGHT)
		pillar.set("position", KitMapLayout.on_ground(layout.pillars[i]))
	for i in layout.ledges.size():
		var block: Rect2 = layout.ledges[i]
		var ledge: Node = _scripted(StaticBody3D.new(), "Ledge%d" % (i + 1), "res://scripts/kits/kit_stone.gd", map)
		ledge.set("size", Vector3(block.size.x, 0.0, block.size.y))
		ledge.set("height", layout.ledge_heights[i])
		ledge.set("position", KitMapLayout.on_ground(block.get_center()))


## The map's edge: low stone nobody walks over. He is kept in by his bounds, so
## it stops no camera and no shot.
func _add_boundary() -> void:
	var edges: Node3D = _group("Edges")
	var wide := 3.0
	var rect: Rect2 = layout.rect
	var middle: Vector2 = rect.get_center()
	var sides := {
		"West": [Vector3(rect.position.x - wide * 0.5, 0.0, middle.y), Vector3(wide, EDGE, rect.size.y + wide * 2.0)],
		"East": [Vector3(rect.end.x + wide * 0.5, 0.0, middle.y), Vector3(wide, EDGE, rect.size.y + wide * 2.0)],
		"North": [Vector3(middle.x, 0.0, rect.position.y - wide * 0.5), Vector3(rect.size.x, EDGE, wide)],
		"South": [Vector3(middle.x, 0.0, rect.end.y + wide * 0.5), Vector3(rect.size.x, EDGE, wide)],
	}
	var material: ShaderMaterial = _env_material(&"ground_mid", &"bone", false)
	for side: String in sides:
		var stone := MeshInstance3D.new()
		stone.name = side
		var box := BoxMesh.new()
		box.size = sides[side][1]
		stone.mesh = box
		stone.material_override = material
		stone.position = (sides[side][0] as Vector3) + Vector3.UP * EDGE * 0.5
		stone.add_to_group(StationGround.WALL_BLOCK_GROUP, true)
		_own(stone, edges)


func _add_pools() -> void:
	pass


func _add_extras() -> void:
	# What the four kits and KitMenu do instead.
	for gone: String in ["Hud", "CatalyzeUi", "ReturnSequence", "BetweenRunScreen"]:
		var node: Node = _root.get_node(gone)
		_root.remove_child(node)
		node.free()
	_root.set("layout", layout)
	var taln: Node = _root.get_node("Taln")
	(_root.get_node("CameraRig") as Node).set("target", taln)

	var seams: Node3D = _group("Seams")
	for i in layout.seams.size():
		var seam: Node = _scripted(Node3D.new(), "Seam%d" % (i + 1), "res://scripts/kits/kit_seam.gd", seams)
		seam.set("kind", layout.seam_kinds[i])
		seam.set("position", KitMapLayout.on_ground(layout.seams[i]))
	var stones: Node3D = _group("FoeStones")
	for i in layout.roads.size():
		var road: KitRoad = layout.roads[i]
		var stone: Node = _add_foe_stone(stones, String(road.id).capitalize(), KitText.OUTPOST, i, road.outpost, OUTPOST)
		if layout.faces_well:
			var to: Vector2 = layout.well - road.outpost
			stone.set("rotation", Vector3(0.0, atan2(to.x, to.y), 0.0))
	_add_foe_stone(stones, "Breaker", KitText.BREAKER, KitFoeStone.NO_ROAD, layout.breaker, BREAKER)
	var well: Node = _scripted(Node3D.new(), "KitWell", "res://scripts/kits/kit_well.gd", _root)
	well.set("position", KitMapLayout.on_ground(layout.well))
	well.set("run", _root)

	var place: Node = _scripted(Node3D.new(), "KitPlace", "res://scripts/kits/kit_place.gd", _root)
	place.set("run", _root)

	var structures: Node = _scripted(Node3D.new(), "Structures", "res://scripts/structures/structures.gd", _root)
	structures.set("taln", taln)
	structures.set("swarm", _root.get_node("SwarmServer"))
	structures.set("ground", _root.get_node("StationGround"))
	structures.set("motes", _root.get_node("MoteServer"))
	for spec: Array in [["KitClock", "kit_clock"], ["KitHands", "kit_hands"], ["KitProgress", "kit_progress"], ["KitFigures", "kit_figures"]]:
		_scripted(Node.new(), spec[0], "res://scripts/kits/%s.gd" % spec[1], _root)
	for spec: Array in [["KitFx", "kit_fx"], ["KitShots", "kit_shots"], ["KitSounds", "kit_sounds"]]:
		_scripted(Node3D.new(), spec[0], "res://scripts/kits/%s.gd" % spec[1], _root)
	var kits := Node.new()
	kits.name = "Kits"
	_own(kits, _root)
	for spec: Array in KITS:
		_scripted(Node.new(), spec[0], "res://scripts/kits/%s.gd" % spec[1], kits)
	for spec: Array in [["KitHud", "kit_hud"], ["KitMenu", "kit_menu"]]:
		var screen: Node = _scripted(CanvasLayer.new(), spec[0], "res://scripts/ui/%s.gd" % spec[1], _root)
		screen.set("run", _root)


func _add_foe_stone(stones: Node, called: String, shown_as: String, road: int, at: Vector2, size: Array) -> Node:
	var stone: Node = _scripted(AnimatableBody3D.new(), called, "res://scripts/kits/kit_foe_stone.gd", stones)
	stone.set("display_name", shown_as)
	stone.set("road", road)
	stone.set("position", KitMapLayout.on_ground(at))
	stone.set("radius", size[0])
	stone.set("height", size[1])
	var eyes: Array[Vector3] = []
	eyes.assign(size[2])
	stone.set("eyes", eyes)
	stone.set("is_breaker", road == KitFoeStone.NO_ROAD)
	return stone
