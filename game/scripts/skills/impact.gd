class_name Impact
extends SkillBehavior
## Impact, Meteor's starting Weapon (Stoneward; P2-12): Taln's landings are
## the attack. Landing at min_speed or faster deals Kinetic damage around him
## and throws enemies out; harder landings hit harder and wider:
##   damage = damage + damage_per_speed × (fall speed − min_speed)
##   radius = min(radius + radius_per_speed × (fall speed − min_speed), max_radius)
## Any landing counts: a Heave, a launch pad, a ledge drop. Each level adds
## mass (the P2-12 mass ruling): damage and knockback are multiplied by
## Taln's mass, and Heave throws a heavier Taln less far.
##
## The shared loop (Design Doc §12, P2-30): a striking landing is Meteor's
## break. It opens a BreakPayout over the strike, so its kills pay the crowd
## bonus at the landing, and it reaches a little further into a crowd:
##   radius += min(crowd_radius_per_enemy × enemies under it, crowd_radius_max)
## counted within the fall-speed radius before the strike. When the break
## closes with a bonus, a second ring pops at the landing.
##
## level_params keys: min_speed (m/s), damage, damage_per_speed, radius (m),
## radius_per_speed (m per m/s), max_radius (m), knockback (force), mass,
## crowd_radius_per_enemy (m), crowd_radius_max (m).

signal impacted(fall_speed: float, hits: int)

const PALETTE: Palette = preload("res://data/art/palette.tres")

## A falling star's (damage, radius) while he points one or falls as one
## (spec v1.42): his landing strikes with no less. Zero otherwise.
var star_strike: Vector2 = Vector2.ZERO
## What the last landing struck.
var last_hits: int = 0

@export var flash_color: Color = Color("#D9A55B")
@export_range(0.0, 1.0, 0.01, "suffix:s") var flash_time: float = 0.0
@export_group("Break payout")
## The ring that pops at a landing when its break pays a bonus (Honor, the
## colour of Investiture).
@export var payout_color: Color = Color("#CFE8FF")
@export_range(0.0, 2.0, 0.01, "suffix:s") var payout_time: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var payout_radius: float = 0.0

@onready var _flash: FlashRing = $Flash
@onready var _payout_flash: FlashRing = $PayoutFlash

## Where this skill's breaks are open, so their close can be told from others'.
var _breaks_open: Array[Vector3] = []


func _ready() -> void:
	_flash.color = flash_color
	_flash.time = flash_time
	_payout_flash.color = payout_color
	_payout_flash.time = payout_time
	taln.landed.connect(_on_landed)
	_apply_mass()
	level_changed.connect(func(_level: int) -> void: _apply_mass())


func _exit_tree() -> void:
	taln.mass = taln.tuning.base_mass


func _apply_mass() -> void:
	taln.mass = params().get("mass", taln.tuning.base_mass)


## Damage and radius for a landing at fall_speed among crowd enemies; [0, 0]
## below min_speed. Damage carries Taln's mass.
func strike_for(fall_speed: float, crowd: int = 0) -> Vector2:
	var p: Dictionary = params()
	if fall_speed < p.min_speed:
		return Vector2.ZERO
	var over: float = fall_speed - p.min_speed
	var reach: float = minf(p.radius + p.radius_per_speed * over, p.max_radius)
	reach += minf(p.get("crowd_radius_per_enemy", 0.0) * crowd, p.get("crowd_radius_max", 0.0))
	return Vector2((p.damage + p.damage_per_speed * over) * taln.mass, reach).max(star_strike)


func _on_landed(fall_speed: float, at: Vector3) -> void:
	var swarm: SwarmServer = taln.loadout.swarm
	if swarm == null or strike_for(fall_speed).x <= 0.0:
		return
	var crowd: int = swarm.query_count_in_radius(at, strike_for(fall_speed).y)
	var strike: Vector2 = strike_for(fall_speed, crowd)
	var breaks: BreakPayout = taln.loadout.breaks
	if breaks:
		# Opened before the strike so its kills count.
		if not breaks.closed.is_connected(_on_break_closed):
			breaks.closed.connect(_on_break_closed)
		breaks.open(at, strike.y)
		_breaks_open.append(at)
	var hits: int = swarm.apply_damage_in_radius(at, strike.y, strike.x, Damage.Type.KINETIC)
	swarm.apply_impulse_in_radius(at, strike.y, params().knockback * taln.mass)
	_flash.color = PALETTE.color(&"agony_light") if star_strike.y > 0.0 else flash_color
	_flash.show_at(at, strike.y)
	last_hits = hits
	impacted.emit(fall_speed, hits)


func _on_break_closed(at: Vector3, _kills: int, bonus: float) -> void:
	var i: int = _breaks_open.find(at)
	if i < 0:
		return
	_breaks_open.remove_at(i)
	if bonus > 0.0:
		_payout_flash.show_at(at, payout_radius)
