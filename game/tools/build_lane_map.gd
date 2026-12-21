extends "res://tools/build_braize_slice.gd"
## One-shot generator for scenes/lane_map.tscn (P2-33, spec v1.21): the first
## playable of Taln as a single-player MOBA. A flat 128 m gray box: the Well's
## heart in the south, three breaker sites in the north, a 20 m lane from
## each breaker down to an open court before the Well, and high ground
## between and beside the lanes that blocks the swarm and that Taln reaches
## only by a Heave. No outposts, no camps, no gates, no launch pads. Reuses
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
	["HighGroundWestEdge", -64.0, -50.0],
	["HighGroundWest", -30.0, -10.0],
	["HighGroundEast", 10.0, 30.0],
	["HighGroundEastEdge", 50.0, 64.0],
]
## id, display name, bounds (x, z, width, depth), breaker site.
const LANES := [
	[&"west_run", "West Run", Rect2(-64.0, -64.0, 44.0, 128.0), Vector3(-40.0, 0.0, -52.0)],
	[&"middle_run", "Middle Run", Rect2(-20.0, -64.0, 40.0, 128.0), Vector3(0.0, 0.0, -52.0)],
	[&"east_run", "East Run", Rect2(20.0, -64.0, 44.0, 128.0), Vector3(40.0, 0.0, -52.0)],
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
	for i in LANES.size():
		var pool: Node3D = pool_scene.instantiate()
		pool.name = "WellPool%d" % (i + 1)
		pool.position = Vector3((LANES[i][3] as Vector3).x, 0.0, -10.0)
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
		var seals := Node3D.new()
		seals.name = "Seals"
		_own(seals, lane)
	var weight := Node3D.new()
	weight.name = "LandingWeight"
	weight.set_script(load("res://scripts/map/landing_weight.gd"))
	weight.set("tuning", lane_tuning)
	weight.set("taln", _root.get_node("Taln"))
	_own(weight, _root)


func _add_gates() -> Array[GateDef]:
	return []


## The lane map points the swarm at the Well itself.
func _has_awareness() -> bool:
	return false


func _add_launch_pads() -> void:
	pass
