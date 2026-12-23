extends "res://tools/build_braize_slice.gd"
## One-shot generator for scenes/lane_map.tscn (P2-33, spec v1.21): the first
## playable of Taln as a single-player MOBA. A flat 128 m gray box: the Well's
## heart in the south, a breaker site in the north, one 28 m lane from the
## breaker down to an open court before the Well (one lane for now, ruled
## 2026-12-21; LANES takes more), and high ground beside the lane that blocks the swarm and that Taln reaches
## only by a Heave. Two outposts (v1.25); no camps, no gates, no launch pads. Reuses
## the slice builder's wiring; each lane is a Region. Rerunning it overwrites
## manual edits to that scene. It is not the main scene.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path game --script res://tools/build_lane_map.gd
## Play: Godot_v4.7.2-stable_win64.exe --path game res://scenes/lane_map.tscn

const LANE_PATH := "res://scenes/lane_map.tscn"
const LANE_SIZE := 128
const WELL_AT := Vector3(0.0, 0.0, 46.0)
## The high ground: tall enough to stop the swarm and to be a tee, low enough
## for a plain Heave.
const HIGH_GROUND_HEIGHT := 2.0
## The lanes' north end and where they open into the court (z).
const NORTH_Z := -64.0
const COURT_Z := 16.0
## High ground strips: name, west edge, east edge (x).
const HIGH_GROUND := [
	["HighGroundWest", -64.0, -14.0],
	["HighGroundEast", 14.0, 64.0],
]
## id, display name, bounds (x, z, width, depth), breaker site.
## One lane for now (ruled 2026-12-21); the map and the rules take more.
const LANES := [
	[&"the_run", "The Run", Rect2(-64.0, -64.0, 128.0, 128.0), Vector3(0.0, 0.0, -52.0)],
]
## Well pools on the lane's floor.
const POOLS: Array[Vector3] = [Vector3(-7.0, 0.0, -30.0), Vector3(7.0, 0.0, -5.0), Vector3(-20.0, 0.0, 30.0)]

## Setup spots (spec v1.24): name, kind, the ring's middle, where the setup
## stands from it. Beside the lane's middle line, each setup out of the ring;
## a wall stands across its side of the lane, ahead of the tower behind it.
const SPOTS := [
	["SpotTowerNear", SetupSpot.Kind.TOWER, Vector3(-7.0, 0.0, 6.0), Vector3(-4.5, 0.0, 0.0)],
	["SpotMendNear", SetupSpot.Kind.MEND, Vector3(7.0, 0.0, 6.0), Vector3(4.5, 0.0, 0.0)],
	["SpotWallMiddle", SetupSpot.Kind.WALL, Vector3(-7.0, 0.0, -9.0), Vector3(-2.2, 0.0, -4.5)],
	["SpotTowerMiddle", SetupSpot.Kind.TOWER, Vector3(7.0, 0.0, -14.0), Vector3(4.5, 0.0, 0.0)],
	["SpotMendFar", SetupSpot.Kind.MEND, Vector3(-7.0, 0.0, -29.0), Vector3(-4.5, 0.0, 0.0)],
	["SpotWallFar", SetupSpot.Kind.WALL, Vector3(7.0, 0.0, -29.0), Vector3(2.2, 0.0, -4.5)],
]


## Braize's outposts on the lane (spec v1.25): lane id, name, where. On
## alternate sides, each with the setup spots before it.
const OUTPOSTS := [
	[&"the_run", "OutpostNear", Vector3(-7.0, 0.0, -20.0)],
	[&"the_run", "OutpostFar", Vector3(7.0, 0.0, -40.0)],
]


func _out_path() -> String:
	return LANE_PATH


func _root_name() -> String:
	return "LaneMap"


func _root_script() -> String:
	return "res://scripts/map/lane_map.gd"


func _ground_size() -> int:
	return LANE_SIZE


func _spawn_position() -> Vector3:
	return Vector3(0.0, 0.0, 36.0)


func _is_main_scene() -> bool:
	return false


## The lane's floor stands lighter than the high ground beside it, so the lane
## has an edge and the swarm's dark bodies show against it (spec v1.28).
func _ground_material() -> ShaderMaterial:
	var tuning: RenderTuning = load("res://data/tuning/render_tuning.tres")
	var palette: Palette = load("res://data/art/palette.tres")
	var mat: ShaderMaterial = super._ground_material()
	mat.set_shader_parameter("base", palette.color(&"ground_base").lerp(palette.color(&"ground_mid"), tuning.lane_floor_lift))
	mat.set_shader_parameter("albedo", palette.color(&"ground_mid").lerp(palette.color(&"bone"), tuning.lane_floor_lit_lift))
	return mat


func _fog_density() -> float:
	return (load("res://data/tuning/render_tuning.tres") as RenderTuning).lane_fog_density


func _add_raised_geometry() -> void:
	var raised := CSGCombiner3D.new()
	raised.name = "RaisedGeometry"
	raised.use_collision = true
	raised.material_override = _env_material(&"ground_base", &"ground_mid", false)
	_own(raised, _root)
	var depth: float = COURT_Z - NORTH_Z
	for strip: Array in HIGH_GROUND:
		var width: float = strip[2] - strip[1]
		var box: CSGBox3D = _add_box(raised, strip[0], Vector3(width, HIGH_GROUND_HEIGHT, depth),
				Vector3((strip[1] + strip[2]) * 0.5, HIGH_GROUND_HEIGHT * 0.5, (NORTH_Z + COURT_Z) * 0.5))
		box.add_to_group(StationGround.WALL_BLOCK_GROUP, true)


func _add_pools() -> void:
	var pool_scene: PackedScene = load("res://scenes/well_pool.tscn")
	for i in POOLS.size():
		var pool: Node3D = pool_scene.instantiate()
		pool.name = "WellPool%d" % (i + 1)
		pool.position = POOLS[i]
		_own(pool, _root)


func _add_regions(tuning: RegionTuning) -> void:
	var lane_tuning: LaneTuning = load("res://data/tuning/lane_tuning.tres")
	_root.set("lane_tuning", lane_tuning)
	_root.set("well_position", WELL_AT)
	for entry: Array in LANES:
		var lane := Node3D.new()
		lane.name = String(entry[0]).to_pascal_case()
		lane.set_script(load("res://scripts/map/region.gd"))
		lane.set("id", entry[0])
		lane.set("display_name", entry[1])
		lane.set("tier", 1)
		lane.set("bounds", entry[2])
		_own(lane, _root)
		var site := Node3D.new()
		site.name = "BreakerSite"
		site.set_script(load("res://scripts/map/breaker_site.gd"))
		site.set("tuning", tuning)
		site.position = entry[3]
		_own(site, lane)
		for post: Array in OUTPOSTS:
			if post[0] == entry[0]:
				var outpost := Node3D.new()
				outpost.name = post[1]
				outpost.set_script(load("res://scripts/map/lane_outpost.gd"))
				outpost.set("tuning", lane_tuning)
				outpost.position = post[2]
				_own(outpost, lane)
		var seals := Node3D.new()
		seals.name = "Seals"
		_own(seals, lane)
	var weight := Node3D.new()
	weight.name = "LandingWeight"
	weight.set_script(load("res://scripts/map/landing_weight.gd"))
	weight.set("tuning", lane_tuning)
	weight.set("taln", _root.get_node("Taln"))
	weight.set("hud", _root.get_node("Hud"))
	_own(weight, _root)
	var star := Node3D.new()
	star.name = "FallingStar"
	star.set_script(load("res://scripts/map/falling_star.gd"))
	star.set("tuning", lane_tuning)
	star.set("taln", _root.get_node("Taln"))
	star.set("swarm", _root.get_node("SwarmServer"))
	star.set("catalysis", _root.get_node("Catalysis"))
	_own(star, _root)
	var throws := Node3D.new()
	throws.name = "LaneThrows"
	throws.set_script(load("res://scripts/map/lane_throws.gd"))
	throws.set("swarm", _root.get_node("SwarmServer"))
	_own(throws, _root)
	_add_spots()


func _add_spots() -> void:
	var setup_tuning: SetupTuning = load("res://data/tuning/setup_tuning.tres")
	for entry: Array in SPOTS:
		var spot := Node3D.new()
		spot.name = entry[0]
		spot.set_script(load("res://scripts/map/setup_spot.gd"))
		spot.set("tuning", setup_tuning)
		spot.set("kind", entry[1])
		spot.set("stands_at", entry[3])
		spot.position = entry[2]
		_own(spot, _root)
	var labels := CanvasLayer.new()
	labels.name = "SetupLabels"
	labels.set_script(load("res://scripts/ui/setup_labels.gd"))
	labels.set("map", _root)
	labels.set("rig", _root.get_node("CameraRig"))
	labels.set("hud", _root.get_node("Hud"))
	_own(labels, _root)
	var plate := CanvasLayer.new()
	plate.name = "TalnPlate"
	plate.set_script(load("res://scripts/ui/taln_plate.gd"))
	plate.set("map", _root)
	plate.set("rig", _root.get_node("CameraRig"))
	_own(plate, _root)
	_root.get_node("Hud").set("struck_line", false)


## Last: the sounds listen to everything else.
func _add_extras() -> void:
	super._add_extras()
	var sounds := Node.new()
	sounds.name = "LaneSounds"
	sounds.set_script(load("res://scripts/audio/lane_sounds.gd"))
	sounds.set("tuning", load("res://data/tuning/lane_sound_tuning.tres"))
	sounds.set("map", _root)
	sounds.set("rig", _root.get_node("CameraRig"))
	sounds.set("taln", _root.get_node("Taln"))
	sounds.set("swarm", _root.get_node("SwarmServer"))
	sounds.set("structures", _root.get_node("Structures"))
	sounds.set("sequence", _root.get_node("ReturnSequence"))
	_own(sounds, _root)


func _add_gates() -> Array[GateDef]:
	return []


## The lane map points the swarm at the Well itself.
func _has_awareness() -> bool:
	return false


func _add_launch_pads() -> void:
	pass
