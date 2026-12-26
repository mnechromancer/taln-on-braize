extends "res://tools/build_graybox_station.gd"
## One-shot generator for scenes/kit_run.tscn (P2-41, spec v1.54): the four-kit
## run's map. Two roads from the breaker down to the Well, an outpost on each,
## high ground and pillars between them, and lit seams where Earthshaper can
## raise a tower. It keeps the station's shared wiring and takes out what the
## four kits replace. Rerunning it overwrites manual edits to that scene.
##
## Run: Godot_v4.8-stable_win64_console.exe --headless --path game --script res://tools/build_kit_run.gd
## Play: Godot_v4.7.2-stable_win64.exe --path game res://scenes/kit_run.tscn

const RUN_PATH := "res://scenes/kit_run.tscn"
const RUN_GROUND := 192
const GROUND_AT := Vector3(0.0, 0.0, -80.0)
## Where he may go (x, z).
const MAP := Rect2(-25.0, -172.0, 50.0, 182.0)
const START := Vector3(0.0, 0.0, -9.0)
const WELL_AT := Vector3(0.0, 0.0, 2.0)
const LEDGE := 3.0
const EDGE := 1.6

const PILLARS: Array[Vector2] = [
	Vector2(-12, -28), Vector2(12, -30), Vector2(-22, -46), Vector2(22, -50), Vector2(-11, -70), Vector2(12, -88),
	Vector2(-22, -106), Vector2(22, -104), Vector2(-10, -122), Vector2(10, -124), Vector2(-20, -140), Vector2(20, -140),
]
const PILLAR_RADIUS := 1.15
const PILLAR_HEIGHT := 6.6
## High ground: x, z of the corner, and its size.
const LEDGES: Array[Rect2] = [Rect2(-8, -74, 16, 30), Rect2(-8, -112, 16, 29)]
const SEAMS: Array[Array] = [
	[&"thrower", -13, -20], [&"bell", 13, -20], [&"hammer", -17, -40], [&"thrower", 18, -42], [&"bell", -12, -54],
	[&"hammer", 14, -58], [&"thrower", -21, -66], [&"bell", 21, -84], [&"thrower", 0, -78], [&"hammer", -13, -80],
	[&"thrower", 13, -96], [&"bell", -20, -98], [&"hammer", -15, -116], [&"thrower", 16, -112], [&"bell", 0, -122],
	[&"hammer", 8, -134], [&"thrower", -12, -132],
]
## Name, what it is called, road, where, radius, height, eyes.
const FOE_STONES: Array[Array] = [
	["Left", "Fortress", -1, Vector3(-17, 0, -92), 2.4, 7.0, [Vector3(0, 4.6, 2.3)]],
	["Right", "Fortress", 1, Vector3(17, 0, -72), 2.4, 7.0, [Vector3(0, 4.6, 2.3)]],
	["Breaker", "Thunderclast", 0, Vector3(0, 0, -148), 4.0, 9.0,
			[Vector3(-1.05, 6.2, 3.1), Vector3(1.05, 6.2, 3.1), Vector3(0, 4.3, 3.2)]],
]
## The kits, in the order of the keys 1 to 4.
const KITS: Array[Array] = [
	["Meteor", "meteor_kit"], ["Plague", "plague_kit"], ["Earth", "earth_kit"], ["Summon", "summon_kit"],
]


func _out_path() -> String:
	return RUN_PATH


func _root_name() -> String:
	return "KitRun"


func _root_script() -> String:
	return "res://scripts/kits/kit_run.gd"


func _ground_size() -> int:
	return RUN_GROUND


func _ground_position() -> Vector3:
	return GROUND_AT


func _spawn_position() -> Vector3:
	return START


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
	for i in PILLARS.size():
		var pillar: Node = _scripted(StaticBody3D.new(), "Pillar%d" % (i + 1), "res://scripts/kits/kit_stone.gd", map)
		pillar.set("radius", PILLAR_RADIUS)
		pillar.set("height", PILLAR_HEIGHT)
		pillar.set("position", Vector3(PILLARS[i].x, 0.0, PILLARS[i].y))
	for i in LEDGES.size():
		var ledge: Node = _scripted(StaticBody3D.new(), "Ledge%d" % (i + 1), "res://scripts/kits/kit_stone.gd", map)
		ledge.set("size", Vector3(LEDGES[i].size.x, 0.0, LEDGES[i].size.y))
		ledge.set("height", LEDGE)
		ledge.set("position", Vector3(LEDGES[i].get_center().x, 0.0, LEDGES[i].get_center().y))


## The map's edge: low stone nobody walks over. He is kept in by his bounds, so
## it stops no camera and no shot.
func _add_boundary() -> void:
	var edges: Node3D = _group("Edges")
	var wide := 3.0
	var middle: Vector2 = MAP.get_center()
	var sides := {
		"West": [Vector3(MAP.position.x - wide * 0.5, 0.0, middle.y), Vector3(wide, EDGE, MAP.size.y + wide * 2.0)],
		"East": [Vector3(MAP.end.x + wide * 0.5, 0.0, middle.y), Vector3(wide, EDGE, MAP.size.y + wide * 2.0)],
		"North": [Vector3(middle.x, 0.0, MAP.position.y - wide * 0.5), Vector3(MAP.size.x, EDGE, wide)],
		"South": [Vector3(middle.x, 0.0, MAP.end.y + wide * 0.5), Vector3(MAP.size.x, EDGE, wide)],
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
	_root.set("map_rect", MAP)
	var taln: Node = _root.get_node("Taln")
	(_root.get_node("CameraRig") as Node).set("target", taln)

	var seams: Node3D = _group("Seams")
	for i in SEAMS.size():
		var seam: Node = _scripted(Node3D.new(), "Seam%d" % (i + 1), "res://scripts/kits/kit_seam.gd", seams)
		seam.set("kind", SEAMS[i][0])
		seam.set("position", Vector3(SEAMS[i][1], 0.0, SEAMS[i][2]))
	var stones: Node3D = _group("FoeStones")
	for spec: Array in FOE_STONES:
		var stone: Node = _scripted(AnimatableBody3D.new(), spec[0], "res://scripts/kits/kit_foe_stone.gd", stones)
		stone.set("display_name", spec[1])
		stone.set("road", spec[2])
		stone.set("position", spec[3])
		stone.set("radius", spec[4])
		stone.set("height", spec[5])
		var eyes: Array[Vector3] = []
		eyes.assign(spec[6])
		stone.set("eyes", eyes)
		stone.set("is_breaker", spec[2] == 0)
	var well: Node = _scripted(Node3D.new(), "KitWell", "res://scripts/kits/kit_well.gd", _root)
	well.set("position", WELL_AT)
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
