class_name SetupSpot
extends Node3D
## A fixed spot on the lane for one setup (P2-33, spec v1.24): a ring to land
## on, and the tower, wall or mending stone it raises beside it. A landing
## inside the ring does work: more the nearer the middle and the harder the
## fall. Enough work raises the setup, then raises its level; a landing also
## repairs what stands. The swarm breaking it takes the spot back to bare
## ground. The lane map hands it landings and clears it for a new cycle.

enum Kind { TOWER, WALL, MEND }

signal raised(spot: SetupSpot)
signal broken(spot: SetupSpot)
## A landing worked it: how much, 0 to 1.
signal worked(spot: SetupSpot, amount: float)

const PALETTE: Palette = preload("res://data/art/palette.tres")
const RING_INNER := 0.88
const RING_LIFT := 0.05
const TINT_BARE := &"well_glow"
const TINT_STANDING := &"honor"
const TINT_RESTING := &"ground_mid"
## Bare, and it answers something in the next wave: gold, Taln's colour, is
## where a landing counts. The enemy's is kept for what strikes him.
const TINT_WANTED := &"stoneward_light"

@export var kind: Kind = Kind.TOWER
@export var tuning: SetupTuning
## Where the setup stands, from the ring's middle.
@export var stands_at: Vector3 = Vector3.ZERO

## 0: bare ground.
var level: int = 0
## Work done toward the next level.
var work: float = 0.0
## Seconds before a landing works it again.
var rest_left: float = 0.0
var standing: Structure
## The next wave brings what this setup answers (the lane map says).
var wanted: bool = false

var _structures: Structures
var _ring: MeshInstance3D
var _pin: MeshInstance3D
var _material := StandardMaterial3D.new()


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring = _add_ring(SkillBehavior.build_ring_mesh(RING_INNER, 1.0, 40), tuning.spot_radius)
	_pin = _add_ring(SkillBehavior.build_ring_mesh(0.0, 1.0, 16), tuning.pin_radius * 0.5)
	_tint()


func _process(_delta: float) -> void:
	_tint()


## A new cycle: bare ground.
func reset(structures: Structures) -> void:
	_structures = structures
	if is_instance_valid(standing):
		_let_go()
	level = 0
	work = 0.0
	rest_left = 0.0


func tick(delta: float) -> void:
	rest_left = maxf(rest_left - delta, 0.0)


func is_maxed() -> bool:
	return level >= tuning.max_level()


## How far the next level is, 0 to 1 (1 at the highest).
func progress() -> float:
	return 1.0 if is_maxed() else clampf(work / tuning.level_work[level], 0.0, 1.0)


func health_share() -> float:
	return clampf(standing.hp / standing.max_hp, 0.0, 1.0) if is_instance_valid(standing) else 0.0


## A landing at at, falling at fall_speed. Returns the work it did.
func land(at: Vector3, fall_speed: float) -> float:
	if rest_left > 0.0:
		return 0.0
	var amount: float = tuning.work_for(
			Vector2(at.x - global_position.x, at.z - global_position.z).length(), fall_speed)
	if amount <= 0.0:
		return 0.0
	rest_left = tuning.rest_seconds
	if is_instance_valid(standing):
		standing.hp = minf(standing.hp + standing.max_hp * tuning.repair_share * amount, standing.max_hp)
	if not is_maxed():
		work += amount
		var need: float = tuning.level_work[level]
		if work >= need:
			work -= need
			_raise(level + 1)
	worked.emit(self, amount)
	return amount


## Stands the setup at to_level, whole.
func _raise(to_level: int) -> void:
	if is_instance_valid(standing):
		_let_go()
	level = to_level
	if is_maxed():
		work = 0.0
	var i: int = level - 1
	var t: SetupTuning = tuning
	match kind:
		Kind.TOWER:
			var tower := SentinelTower.new()
			tower.kind = &"setup_tower"
			tower.counted = false
			tower.lifetime_left = INF
			tower.max_hp = t.tower_hp[i]
			tower.damage = t.tower_damage[i]
			tower.interval = t.tower_interval
			tower.range = t.tower_range
			tower.burst_radius = t.tower_burst_radius
			tower.pull_radius = t.tower_pull_radius
			tower.body_radius = t.tower_body_radius
			tower.look = bright(&"bone")
			standing = tower
		Kind.WALL:
			var wall := SetupWall.new()
			wall.max_hp = t.wall_hp[i]
			wall.post_count = t.wall_posts
			wall.post_radius = t.wall_post_radius
			wall.post_pull = t.wall_pull_radius
			standing = wall
		Kind.MEND:
			var mend := MendingStone.new()
			mend.max_hp = t.mend_hp[i]
			mend.mend_rate = t.mend_rate[i]
			mend.mend_radius = t.mend_radius
			mend.pull_radius = t.mend_pull_radius
			mend.body_radius = t.mend_body_radius
			standing = mend
	standing.crumbled.connect(_on_crumbled)
	_structures.add(standing, global_position + stands_at, 0)
	if standing is SetupWall:
		(standing as SetupWall).raise_posts(_structures)
	raised.emit(self)


## Takes the standing setup down without counting it broken.
func _let_go() -> void:
	standing.crumbled.disconnect(_on_crumbled)
	standing.crumble(false)
	standing = null


func _on_crumbled(_structure: Structure, by_swarm: bool) -> void:
	standing = null
	level = 0
	work = 0.0
	if by_swarm:
		broken.emit(self)


func _tint() -> void:
	var role: StringName = TINT_RESTING if rest_left > 0.0 else (TINT_STANDING if level > 0 else (TINT_WANTED if wanted else TINT_BARE))
	_material.albedo_color = PALETTE.color(role)


## An unlit palette colour, so a setup reads without Taln's light on it.
static func bright(role: StringName) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = PALETTE.color(role)
	return material


func _add_ring(mesh: Mesh, radius: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	ring.material_override = _material
	ring.scale = Vector3(radius, 1.0, radius)
	ring.position.y = RING_LIFT
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	return ring
