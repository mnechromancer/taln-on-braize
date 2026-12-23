class_name Loadout
extends Node3D
## Taln's owned skills (spec §2.5): the slots, the Surge bindings and each
## skill's level. Every owned skill's behavior scene is a child of this node.
## New skills start at level 1. Starting skills (the cycle's Aspect's) are
## added once Taln is ready, so behaviors can use his components in _ready.

## Input action per Surge binding, in binding order.
const SURGE_ACTIONS: Array[StringName] = [&"surge_1", &"surge_2", &"surge_3"]

signal skill_added(skill: SkillDef, behavior: SkillBehavior)
signal skill_leveled(skill: SkillDef, level: int)
signal surge_bindings_changed

@export var tuning: LoadoutTuning

## The station's swarm, for behaviors that hit or query enemies. Set by
## whoever wires the station up; null until then.
var swarm: SwarmServer
## The station's structures (P2-11) and Awareness (P2-13), for behaviors
## that raise stone or hide; set with swarm, null until then.
var structures: Structures
var awareness: Awareness
## The station's camera rig (P2-17): Surges aim at its lock or cursor. Set
## with swarm; null until then.
var camera_rig: CameraRig
## The station's break payout (Design Doc §12): a kit's break calls
## breaks.open(at, radius). Set with swarm; null until then.
var breaks: BreakPayout
## Bargains (P2-16): every manual Surge cast's magnitude is multiplied by
## this, and adds this much Strain on top of the routing's.
var surge_magnitude_mult: float = 1.0
var surge_strain_add: float = 0.0
## Bargains (P2-31): an overcharged Surge's magnitude is multiplied by this
## too, on top of Toa'uma's overcharge_mult (Heave: how far past reach).
var overcharge_magnitude_mult: float = 1.0
## Bargains (P2-19): how much farther (or higher) Heave, Lunge and Skyfall throw Taln.
var launch_mult: float = 1.0
## Whether Taln holds the Honorblade this cycle (spec §5.1). Its Special Room
## comes later; until then Blade-eligible Surges route through Toa'uma.
var honorblade_held: bool = false

## Owned skills in the order they were added. Each takes one slot.
var slots: Array[SkillDef] = []
## Owned skills that take no slot (the Heraldic skill).
var innate: Array[SkillDef] = []
## One entry per binding; null where nothing is bound.
var surge_bindings: Array[SkillDef] = []
var _levels: Dictionary[StringName, int] = {}
## The shared loop's held bindings: index → seconds held (real time). A
## press that hasn't cast yet; overcharges once held past overcharge_hold.
var _held: Dictionary[int, float] = {}
## Held bindings whose Surge is aiming (holds_to_aim), cast on release.
var _aiming: Dictionary[int, bool] = {}
var _behaviors: Dictionary[StringName, SkillBehavior] = {}

@onready var _taln: Taln = get_parent()


func _ready() -> void:
	surge_bindings.resize(tuning.surge_bindings)
	_taln.ready.connect(_add_starting_skills, CONNECT_ONE_SHOT)


func _unhandled_input(event: InputEvent) -> void:
	# A click that recaptures the mouse belongs to the camera, not a Surge.
	if _taln.control_locked or (event is InputEventMouseButton and not _mouse_in_play()):
		return
	for index in mini(surge_bindings.size(), SURGE_ACTIONS.size()):
		if event.is_action_pressed(SURGE_ACTIONS[index]):
			var surge: SurgeBehavior = get_surge_behavior(index)
			if surge and surge.shared_loop():
				if surge.is_ready():
					_held[index] = 0.0
			elif surge:
				surge.try_cast()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_released(SURGE_ACTIONS[index]) and _aiming.has(index):
			_aiming.erase(index)
			var aimed: SurgeBehavior = get_surge_behavior(index)
			if aimed:
				aimed.release_aim()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_released(SURGE_ACTIONS[index]) and _held.has(index):
			# Let go before the overcharge: a plain cast.
			_held.erase(index)
			var surge: SurgeBehavior = get_surge_behavior(index)
			if surge:
				surge.try_cast(false)
			get_viewport().set_input_as_handled()
			return


## It hears no button while a menu pauses the game or he is down (the Return
## switches it off). What was let go under a menu is dropped as play goes on;
## what he held as he fell is dropped at once (spec v1.34).
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_drop_holds(func(index: int) -> bool: return not Input.is_action_pressed(SURGE_ACTIONS[index]))
	elif what == NOTIFICATION_DISABLED:
		_drop_holds(func(_index: int) -> bool: return true)


## Forgets the held bindings that gone says yes to, and closes their aims.
func _drop_holds(gone: Callable) -> void:
	for index: int in _held.keys():
		if gone.call(index):
			_held.erase(index)
	for index: int in _aiming.keys():
		if gone.call(index):
			_aiming.erase(index)
			var surge: SurgeBehavior = get_surge_behavior(index)
			if surge:
				surge.cancel_aim()


## The shared loop: a binding held past overcharge_hold casts overcharged at
## once, or opens its Surge's aim if it aims while held.
func _process(delta: float) -> void:
	if _held.is_empty():
		return
	var real: float = delta / Engine.time_scale if Engine.time_scale > 0.0 else delta
	for index: int in _held.keys():
		_held[index] += real
		if _held[index] >= Toauma.LOOP.overcharge_hold:
			_held.erase(index)
			var surge: SurgeBehavior = get_surge_behavior(index)
			if surge and surge.holds_to_aim():
				surge.begin_aim()
				if surge.is_aiming():
					_aiming[index] = true
			elif surge:
				surge.try_cast(true)


## How far a held binding is toward its overcharge, 0–1 (0 when not held).
func hold_progress(index: int) -> float:
	return clampf(_held.get(index, 0.0) / Toauma.LOOP.overcharge_hold, 0.0, 1.0) if _held.has(index) else 0.0


## Captured, or confined with the free cursor (P2-17).
func _mouse_in_play() -> bool:
	if camera_rig:
		return Input.mouse_mode == camera_rig.play_mouse_mode()
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _add_starting_skills() -> void:
	for skill: SkillDef in Cycle.director().aspect().starting_skills:
		add_skill(skill)
	for skill: SkillDef in tuning.innate_skills:
		add_skill(skill, true)


## Adds skill at level 1 and binds it to the first free Surge binding if it's a
## Surge. An innate skill takes no slot. Returns false if it's already owned
## or every slot is taken.
func add_skill(skill: SkillDef, is_innate: bool = false) -> bool:
	if has_skill(skill.id) or (is_full() and not is_innate):
		return false
	if is_innate:
		innate.append(skill)
	else:
		slots.append(skill)
	_levels[skill.id] = 1
	var behavior: SkillBehavior = null
	if skill.behavior:
		behavior = skill.behavior.instantiate()
		behavior.skill = skill
		behavior.level = 1
		behavior.taln = _taln
		behavior.name = String(skill.id)
		_behaviors[skill.id] = behavior
		add_child(behavior)
	if skill.kind == SkillDef.Kind.SURGE:
		var free: int = _binding_for(skill)
		if free >= 0:
			# REPLACE: the Surge on that button is benched, and a hold on it ends.
			_held.erase(free)
			_aiming.erase(free)
			surge_bindings[free] = skill
			surge_bindings_changed.emit()
	skill_added.emit(skill, behavior)
	return true


## Where a new Surge binds. On the shared loop each role has its button
## (spec v1.12 #5, v1.14 #6): Set the first, Move the second, Break the
## third; taken, or no role, it binds to the first free one. Bindings never
## move once made. Off the loop: the first free one. With every button
## taken it binds nowhere (-1), unless LoopTuning.pool_surge_rule is
## REPLACE: then it takes its role's button from the Surge there.
func _binding_for(skill: SkillDef) -> int:
	var on_loop: bool = Cycle.director().aspect().shared_loop
	var own: int = skill.role - 1 if skill.role != SkillDef.Role.NONE and on_loop else -1
	if own >= 0 and own < surge_bindings.size() and surge_bindings[own] == null:
		return own
	var free: int = surge_bindings.find(null)
	# Through a variable: GDScript folds a property read off a constant
	# resource at compile time, and checks switch this rule at run time.
	var loop: LoopTuning = Toauma.LOOP
	if free < 0 and own >= 0 and own < surge_bindings.size() \
			and loop.pool_surge_rule == LoopTuning.PoolRule.REPLACE:
		return own
	return free


## The button skill would bind to if taken now, or -1 (not a Surge, or no
## button for it).
func button_for(skill: SkillDef) -> int:
	return _binding_for(skill) if skill.kind == SkillDef.Kind.SURGE else -1


## The Surge skill would push off its button if taken now, or null.
func displaced_by(skill: SkillDef) -> SkillDef:
	var index: int = button_for(skill)
	return surge_bindings[index] if index >= 0 else null


## The kit's break when it takes no button (Meteor's Impact, the
## Doomhunter's Rend): the first owned skill with the Break role that isn't a
## Surge, or null.
func passive_break() -> SkillDef:
	for s: SkillDef in slots:
		if s and s.role == SkillDef.Role.BREAK and s.kind != SkillDef.Kind.SURGE:
			return s
	return null


## Owned Surges on no button.
func benched() -> Array[SkillDef]:
	return slots.filter(func(s: SkillDef) -> bool:
		return s.kind == SkillDef.Kind.SURGE and not surge_bindings.has(s))


func has_skill(id: StringName) -> bool:
	return _levels.has(id)


## Every owned skill, slotted then innate.
func owned() -> Array[SkillDef]:
	return slots + innate


## Owned skills tagged as catalysts, cheapest tier first (spec §3.4 firing order).
func catalysts() -> Array[SkillDef]:
	var found: Array[SkillDef] = owned().filter(func(s: SkillDef) -> bool:
		return s.catalyst_tier != SkillDef.CatalystTier.NONE)
	found.sort_custom(func(a: SkillDef, b: SkillDef) -> bool: return a.catalyst_tier < b.catalyst_tier)
	return found


## A catalyst's cost in ninths at the Heraldic skill's current level (spec §4.4).
func catalyst_cost(skill: SkillDef) -> int:
	var heraldic: SkillDef = tuning.heraldic_skill
	var key: String = SkillDef.CatalystTier.keys()[skill.catalyst_tier].to_lower()
	var costs: Dictionary = heraldic.params_for(maxi(get_level(heraldic.id), 1))
	if not costs.has(key):
		push_error("%s has no %s cost; %s can't be committed." % [heraldic.id, key, skill.id])
		return 999
	return int(costs[key])


## The skill's cap this cycle: its meta cap (MetaState), clamped to the levels
## the skill defines, with a warning if the meta cap is higher.
func get_cap(id: StringName) -> int:
	var skill: SkillDef = get_skill(id)
	var cap: int = Meta.state().get_cap(id)
	if skill and cap > skill.level_params.size():
		push_warning("%s's cap %d is past its %d defined levels; clamped." % [id, cap, skill.level_params.size()])
		return skill.level_params.size()
	return cap


func is_capped(id: StringName) -> bool:
	return get_level(id) >= get_cap(id)


## Raises an owned skill one level, up to its cap. False if it can't.
func level_up(id: StringName) -> bool:
	if not has_skill(id) or is_capped(id):
		return false
	_levels[id] += 1
	var behavior: SkillBehavior = get_behavior(id)
	if behavior:
		behavior.set_level(_levels[id])
	skill_leveled.emit(get_skill(id), _levels[id])
	return true


## Every owned skill back to level 1 (a new cycle).
func reset_levels() -> void:
	for skill: SkillDef in owned():
		_levels[skill.id] = 1
		var behavior: SkillBehavior = get_behavior(skill.id)
		if behavior:
			behavior.set_level(1)


func get_skill(id: StringName) -> SkillDef:
	for skill: SkillDef in owned():
		if skill.id == id:
			return skill
	return null


func is_full() -> bool:
	return slots.size() >= tuning.slots


## Current level of an owned skill, or 0 if it isn't owned.
func get_level(id: StringName) -> int:
	return _levels.get(id, 0)


func get_behavior(id: StringName) -> SkillBehavior:
	return _behaviors.get(id)


## The Surge bound at index, or null.
func get_bound_surge(index: int) -> SkillDef:
	return surge_bindings[index] if index >= 0 and index < surge_bindings.size() else null


## The behavior of the Surge bound at index, or null.
func get_surge_behavior(index: int) -> SurgeBehavior:
	var surge: SkillDef = get_bound_surge(index)
	return get_behavior(surge.id) as SurgeBehavior if surge else null


## Binds an owned Surge to index, moving it off any other binding. Pass null
## to clear the binding.
func bind_surge(index: int, skill: SkillDef) -> bool:
	if index < 0 or index >= surge_bindings.size():
		return false
	if skill and (skill.kind != SkillDef.Kind.SURGE or not has_skill(skill.id)):
		return false
	var previous: int = surge_bindings.find(skill) if skill else -1
	if previous >= 0:
		surge_bindings[previous] = null
	surge_bindings[index] = skill
	surge_bindings_changed.emit()
	return true
