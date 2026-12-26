class_name Boons
extends Node
## Taln's bargains this cycle (Design Doc v2.0 §11, P2-16): the drift
## between Aspects. A commander's death draws offer_size bargains from the
## pool (without replacement, none owned); BoonOfferMenu shows them and
## take() applies the one chosen. Each effect key below is pushed into the
## system that owns it, keyed by the bargain's id, so it comes off again
## cleanly. A new cycle clears them all.
##
## Effect keys (multipliers default 1, amounts 0):
##   surge_magnitude, surge_strain_add        every manual Surge cast
##   draw_mult, noise_mult, detection_mult    Toa'uma's Draw; Awareness
##   elite_damage_mult, hit_infect_chance     the swarm (C++)
##   lure_infects (1), blight_dps_mult, blight_spread_mult
##   structure_hp_mult, armor_delta, damage_taken_mult
##   landing_void_damage, landing_void_radius, landing_infect_radius
##   structure_lifetime_mult, mass_add, launch_mult        (P2-19)
##   landing_root_radius, landing_root_duration, lock_range_mult
##   overcharge_magnitude, overcharge_infect_radius                (P2-31)
##
## Offers lean toward the cycle's Aspect (P2-19): bargains sharing a tag with
## it are weighted boon_affinity_weight, and each offer keeps at least
## off_aspect_min that don't, at a seeded row.

##
## On the lane map (spec v1.41, only_what_acts) an offer leaves out bargains
## that would give this kit nothing there: no one searches for Taln, so being
## quieter or harder to spot is no gain, and neither is a stronger blight with
## nothing to spread it.

signal offered(offer: Array[BoonDef])
signal taken(boon: BoonDef)

@export var tuning: BoonTuning
@export var taln: Taln
@export var swarm: SwarmServer
@export var awareness: Awareness
@export var structures: Structures
@export var slice: BraizeSlice

## Keys whose gain is less of something, and the one that is only ever a cost.
const LESS_IS_MORE: Array[StringName] = [&"noise_mult", &"detection_mult", &"damage_taken_mult"]
const COST := &"surge_strain_add"
## Keys that need Awareness on the map, and those that need something to spread the blight.
const NEEDS_AWARENESS: Array[StringName] = [&"noise_mult", &"detection_mult"]
const NEEDS_BLIGHT: Array[StringName] = [&"blight_dps_mult", &"blight_spread_mult"]
## How a line begins on what a key does, for the keys that can do nothing here.
const STAT_WORDS: Dictionary[StringName, String] = {&"noise_mult": "Noise radius", &"detection_mult": "Detection range",
		&"lock_range_mult": "Lock range"}
## Keys that spread it, whatever the kit.
const INFECTS: Array[StringName] = [&"hit_infect_chance", &"lure_infects", &"landing_infect_radius", &"overcharge_infect_radius"]

## Set by a map where some bargains do nothing (the lane map): offers leave
## those out, and don't list a bane that asks nothing there.
var only_what_acts: bool = false
var owned: Array[BoonDef] = []
## Seeded from the cycle (spec §11.5).
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	if slice and tuning.offer_on_commander_kill:
		slice.commander_killed.connect(func(_at: Vector3) -> void: offer())
	taln.landed.connect(_on_landed)
	taln.toauma.overcharged.connect(_on_overcharged)


## Draws and announces an offer; empty (and silent) if nothing is left.
func offer() -> Array[BoonDef]:
	var draw: Array[BoonDef] = draw_offer()
	if not draw.is_empty():
		offered.emit(draw)
	return draw


## Up to offer_size pool bargains Taln doesn't own, without replacement:
## off_aspect_min drawn from those off the Aspect first, the rest weighted
## toward it, the off-Aspect picks put at seeded rows.
func draw_offer() -> Array[BoonDef]:
	var left: Array[BoonDef] = tuning.pool.filter(func(b: BoonDef) -> bool: return not has(b.id) and (not only_what_acts or gives(b)))
	var aspect: AspectDef = taln.aspect
	var off: Array[BoonDef] = left.filter(func(b: BoonDef) -> bool: return not Affinity.has_affinity(aspect, b.tags))
	var guaranteed: Array = []
	for i in mini(tuning.off_aspect_min, tuning.offer_size):
		if off.is_empty():
			break
		var pick: BoonDef = off.pop_at(rng.randi_range(0, off.size() - 1))
		guaranteed.append(pick)
		left.erase(pick)
	var weights: Array[float] = []
	for boon: BoonDef in left:
		weights.append(tuning.boon_affinity_weight if Affinity.has_affinity(aspect, boon.tags) else 1.0)
	var draw: Array[BoonDef] = []
	draw.assign(Affinity.weighted_draw(rng, left, weights, tuning.offer_size - guaranteed.size()))
	for pick: BoonDef in guaranteed:
		draw.insert(rng.randi_range(0, draw.size()), pick)
	return draw


## Whether anything in it would be a gain here, for this kit.
func gives(boon: BoonDef) -> bool:
	return boon.effects.keys().any(func(key: StringName) -> bool: return _is_gain(key, float(boon.effects[key])) and acts(key))


## Whether its bane would cost him anything here.
func asks(boon: BoonDef) -> bool:
	return boon.bane.keys().any(acts)


## Its line, less what does nothing here (spec v1.48): "Armor +15. Noise
## radius ×1.3." is "Armor +15." where no one listens.
func line_for(boon: BoonDef) -> String:
	if not only_what_acts:
		return boon.line
	var kept: Array[String] = []
	for part in boon.line.trim_suffix(".").split(". "):
		if not STAT_WORDS.keys().any(func(key: StringName) -> bool: return part.begins_with(STAT_WORDS[key]) and not acts(key)):
			kept.append(part)
	return ". ".join(kept) + "."


## Whether a key changes anything on this map with what Taln has now.
func acts(key: StringName) -> bool:
	if key in NEEDS_AWARENESS:
		return awareness != null
	if key == &"lock_range_mult":
		var rig: CameraRig = taln.loadout.camera_rig
		return rig != null and rig.profile != null and rig.profile.lock_aid
	if key == &"structure_lifetime_mult":
		# The lane's setups stand until they are broken; what he raises himself doesn't.
		return _has_skill_tagged(&"structure") or _has_skill_tagged(&"lure")
	if key in NEEDS_BLIGHT:
		return _has_skill_tagged(&"blight") or owned.any(func(b: BoonDef) -> bool: return INFECTS.any(func(k: StringName) -> bool: return b.all_effects().has(k)))
	return true


func _is_gain(key: StringName, value: float) -> bool:
	if key == COST:
		return false
	if key in LESS_IS_MORE:
		return value < 1.0
	return value > 1.0 if String(key).ends_with("_mult") or key in [&"surge_magnitude", &"overcharge_magnitude"] else value > 0.0


func _has_skill_tagged(tag: StringName) -> bool:
	return taln.loadout.owned().any(func(s: SkillDef) -> bool: return tag in s.tags)


func has(id: StringName) -> bool:
	return owned.any(func(b: BoonDef) -> bool: return b.id == id)


## Takes a bargain: its effects (and bane) apply at once. False if owned.
func take(boon: BoonDef) -> bool:
	if has(boon.id):
		return false
	owned.append(boon)
	_apply_all()
	taken.emit(boon)
	return true


## Everything off: a new cycle.
func reset() -> void:
	owned.clear()
	rng.seed = Cycle.director().seed_for("boons")
	_apply_all()


## The product of every owned bargain's multiplier for key.
func mult(key: StringName) -> float:
	var out: float = 1.0
	for boon in owned:
		out *= float(boon.all_effects().get(key, 1.0))
	return out


## The sum of every owned bargain's amount for key.
func amount(key: StringName) -> float:
	var out: float = 0.0
	for boon in owned:
		out += float(boon.all_effects().get(key, 0.0))
	return out


## Pushes the totals into their systems (idempotent).
func _apply_all() -> void:
	taln.loadout.surge_magnitude_mult = mult(&"surge_magnitude")
	taln.loadout.surge_strain_add = amount(&"surge_strain_add")
	taln.loadout.overcharge_magnitude_mult = mult(&"overcharge_magnitude")
	taln.toauma.draw_mults[&"boons"] = mult(&"draw_mult")
	if awareness:
		awareness.detection_mults[&"boons"] = mult(&"detection_mult")
		awareness.noise_mults[&"boons"] = mult(&"noise_mult")
	if swarm:
		swarm.set_tier_damage_mult(SwarmType.TIER_ELITE, mult(&"elite_damage_mult"))
		swarm.set_hit_infect_chance(amount(&"hit_infect_chance"))
		swarm.set_lure_infects(amount(&"lure_infects") > 0.0)
		swarm.set_blight_mults(mult(&"blight_dps_mult"), mult(&"blight_spread_mult"))
	if structures:
		structures.hp_mult = mult(&"structure_hp_mult")
		structures.lifetime_mult = mult(&"structure_lifetime_mult")
	taln.mass_adds[&"boons"] = amount(&"mass_add")
	taln.loadout.launch_mult = mult(&"launch_mult")
	if taln.loadout.camera_rig:
		taln.loadout.camera_rig.lock_range_mult = mult(&"lock_range_mult")
	var armor: float = amount(&"armor_delta")
	if armor != 0.0:
		taln.health.set_armor_bonus(&"boons", armor)
	else:
		taln.health.clear_armor_bonus(&"boons")
	taln.health.set_damage_mult(&"boons", mult(&"damage_taken_mult"))


## Landing bargains: a Voidlight burst, the culture seeded where he lands.
func _on_landed(fall_speed: float, at: Vector3) -> void:
	if swarm == null or fall_speed < tuning.landing_min_speed:
		return
	var void_damage: float = amount(&"landing_void_damage")
	if void_damage > 0.0:
		swarm.apply_damage_in_radius(at, amount(&"landing_void_radius"), void_damage, Damage.Type.VOID)
	var infect: float = amount(&"landing_infect_radius")
	if infect > 0.0:
		swarm.infect_in_radius(at, infect)
	var root: float = amount(&"landing_root_radius")
	if root > 0.0:
		swarm.apply_root_in_cone(at, Vector3.FORWARD, 360.0, root, amount(&"landing_root_duration"))


## Overcharge bargains (P2-31): the culture seeded around Taln with every overcharge.
func _on_overcharged() -> void:
	var infect: float = amount(&"overcharge_infect_radius")
	if swarm and infect > 0.0:
		swarm.infect_in_radius(taln.global_position, infect)
