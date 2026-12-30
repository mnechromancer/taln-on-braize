class_name KitFoes
extends Node
## The four-kit run's enemies with a trade, and its elites (P2-49, spec v1.64):
## when they come, and what each of them does that the swarm doesn't do for
## everybody. The swarm walks them, draws them and takes their blows; one with a
## mind of its own is told here, tick by tick, where to go and how to stand.
##
## Shieldbearers walk side by side behind plates (SwarmType.plate_breaks). A
## lamplighter goes off where it dies, or beside something of his. The Duelist
## wants only him, and is stuck after its leap. The Student shuts to the kit
## that hurts it most. The Porter is plated from above, and carries others.

## He sees one of a kind for the first time in this run.
signal met(kind: StringName)
signal elite_fell(kind: StringName, seconds: float)
## An elite isn't there any more, whoever did it or nobody.
signal gone(foe: Foe, rewarded: bool)
signal shut(kit: StringName)
signal tipped

const BEARER: SwarmType = preload("res://data/swarm/kits/kit_bearer.tres")
const LAMP: SwarmType = preload("res://data/swarm/kits/kit_lamp.tres")
const DUELIST: SwarmType = preload("res://data/swarm/kits/kit_duelist.tres")
const STUDENT: SwarmType = preload("res://data/swarm/kits/kit_student.tres")
const PORTER: SwarmType = preload("res://data/swarm/kits/kit_porter.tres")
const KINDS: Dictionary[StringName, SwarmType] = {&"kit_bearer": BEARER, &"kit_lamp": LAMP, &"kit_duelist": DUELIST, &"kit_student": STUDENT, &"kit_porter": PORTER}
const ELITES: Dictionary[StringName, SwarmType] = {&"kit_duelist": DUELIST, &"kit_student": STUDENT, &"kit_porter": PORTER}

enum Act { WALK, CROUCH, LEAP, STUCK, KNEEL, TIPPED, REEL }

## One of them, as long as it is alive.
class Foe:
	var slot: int = -1
	var serial: int = 0
	var type: SwarmType
	var at: Vector3 = Vector3.ZERO
	var most: float = 1.0
	var hp: float = 1.0
	var act: Act = Act.WALK
	## Seconds of what it does now, until its next trick, and since it came.
	var time: float = 0.0
	var cool: float = 0.0
	var age: float = 0.0
	## A Duelist's: where it comes down, the ring there, its last step aside.
	var to: Vector3 = Vector3.ZERO
	var mark: Node3D
	var aside_left: float = 0.0
	var side: float = 1.0
	## A Student's: the kit it is shut to.
	var shut: StringName = &""
	var shut_left: float = 0.0
	## A Porter's: who is in it, and what its light took.
	var inside: int = 0
	var light: float = 0.0
	## What went past its plates since the last tick.
	var past: float = 0.0
	var opened: bool = false
	## It has one of his plates on (KitThief), and how soon it leaps again, times what others take.
	var wears: bool = false
	var hurry: float = 1.0

@export var tuning: KitFoesTuning = preload("res://data/tuning/kits/kit_foes_tuning.tres")

var run: KitRun
var swarm: SwarmServer
## By id, how many came and how many fell.
var came: Dictionary[StringName, int] = {}
var fell: Dictionary[StringName, int] = {}

var _foes: Array[Foe] = []
## {at, left} of whatever is about to go off.
var _fuses: Array[Dictionary] = []
var _met: Dictionary[StringName, bool] = {}
var _turn: int = 0


func set_up(of: KitRun) -> void:
	run = of
	swarm = of.swarm()
	swarm.set_blight_striker(Kit.STRIKERS[&"plague"])
	swarm.enemy_died.connect(_on_enemy_died)
	swarm.plate_struck.connect(_on_plate_struck)
	run.taln().rose.connect(_on_rose)


func reset() -> void:
	for foe in _foes:
		_unmark(foe)
	_foes.clear()
	_fuses.clear()
	_met.clear()
	came.clear()
	fell.clear()
	_turn = 0


## Nobody of them is there any more, and nothing they lit burns.
func leave() -> void:
	for foe in _foes:
		_unmark(foe)
	_foes.clear()
	_fuses.clear()


# --- who comes -------------------------------------------------------------------

## With a wave: busy is where the busier road's comes from, other the other's.
func send_wave(wave: int, busy: Vector3, other: Vector3, tougher: float) -> void:
	if tuning.bearers_from > 0 and wave >= tuning.bearers_from and wave % 3 == tuning.bearers_from % 3:
		for i in tuning.bearers:
			send(BEARER, busy + Vector3((i - (tuning.bearers - 1) * 0.5) * tuning.bearer_gap, 0.0, 5.0), tougher)
	if tuning.lamps_from > 0 and wave >= tuning.lamps_from and wave % 3 == tuning.lamps_from % 3:
		for i in tuning.lamps:
			send(LAMP, other + Vector3((i * 2 - 1) * 1.8, 0.0, 1.0 + i * 2.0), tougher)
	if tuning.elites_from > 0 and wave >= tuning.elites_from and wave % 3 == tuning.elites_from % 3:
		_send_elite(other + Vector3.FORWARD * 3.0, tougher)
		if tuning.elites_pair_from > 0 and wave >= tuning.elites_pair_from:
			_send_elite(busy + Vector3.FORWARD * 3.0, tougher)


## The next one whose turn it is. Who has only one kit can't change it, so the
## Student leaves them alone.
func _send_elite(at: Vector3, tougher: float) -> void:
	for i in tuning.elites.size():
		var kind: StringName = tuning.elites[_turn % tuning.elites.size()]
		_turn += 1
		if kind != STUDENT.id or run.owned_kits().size() > 1:
			send(ELITES[kind], at, tougher)
			return


func send(type: SwarmType, at: Vector3, tougher: float = 1.0) -> Foe:
	var slot: int = run.send(type, run.within_map(at, type.radius + 0.5), tougher)
	if slot < 0:
		return null
	var foe := Foe.new()
	foe.slot = slot
	foe.serial = swarm.get_enemy_serial(slot)
	foe.type = type
	foe.at = swarm.get_enemy_position(slot)
	foe.hp = swarm.get_enemy_hp(slot)
	foe.most = foe.hp
	foe.cool = tuning.leap_every * 0.5
	if type == PORTER:
		foe.inside = tuning.carries
		foe.cool = tuning.kneels_every * 0.8
		swarm.set_enemy_hurt_mult(slot, tuning.plate_share)
	_foes.append(foe)
	came[type.id] = came.get(type.id, 0) + 1
	return foe


## Everybody of a kind that is alive.
func of_type(type: SwarmType) -> Array[Foe]:
	return _foes.filter(func(foe: Foe) -> bool: return foe.type == type and _is_there(foe))


## Those of a kind, the one nearest to him first.
func nearest_of(kind: StringName) -> Array[Foe]:
	var me: Vector3 = run.taln().global_position
	var out: Array[Foe] = _foes.filter(func(foe: Foe) -> bool: return foe.type.id == kind and _is_there(foe))
	out.sort_custom(func(a: Foe, b: Foe) -> bool: return a.at.distance_squared_to(me) < b.at.distance_squared_to(me))
	return out


func foe_in(slot: int) -> Foe:
	for foe in _foes:
		if foe.slot == slot and _is_there(foe):
			return foe
	return null


## The elites he has met, the nearest first.
func elites() -> Array[Foe]:
	var me: Vector3 = run.taln().global_position
	var out: Array[Foe] = _foes.filter(func(foe: Foe) -> bool:
		return ELITES.has(foe.type.id) and _met.has(foe.type.id) and _is_there(foe))
	out.sort_custom(func(a: Foe, b: Foe) -> bool: return a.at.distance_squared_to(me) < b.at.distance_squared_to(me))
	return out


## Where one of them stands in this picture: they take thirty steps a second, ten while he
## looks from above, and a name that goes by those jerks over somebody who doesn't (P2-153).
func seen(foe: Foe) -> Vector3:
	return swarm.get_enemy_seen(foe.slot) if swarm.is_enemy_alive(foe.slot) else foe.at


func toll_of(type: SwarmType) -> float:
	return tuning.tolls.get(type.id, 0.0) if type else 0.0


func is_there(foe: Foe) -> bool:
	return _is_there(foe)


## He knows this kind before he has seen one on this run.
func knows(foe: Foe) -> void:
	_met[foe.type.id] = true


## The body one of them has: another with his plate on.
func body_of(foe: Foe) -> StringName:
	return StringName(String(foe.type.figure) + "_plate") if foe.wears else foe.type.figure


## Shows it as it is now.
func dress(foe: Foe) -> void:
	var body: StringName = body_of(foe)
	if foe.shut != &"":
		body = StringName("%s_%s" % [body, foe.shut])
	swarm.set_enemy_figure(foe.slot, body if body != foe.type.figure else &"")


func _is_there(foe: Foe) -> bool:
	return swarm.is_enemy_alive(foe.slot) and swarm.get_enemy_serial(foe.slot) == foe.serial


# --- every tick ------------------------------------------------------------------

func tick(delta: float) -> void:
	for foe: Foe in _foes.duplicate():
		if not _is_there(foe):
			continue
		foe.at = swarm.get_enemy_position(foe.slot)
		foe.age += delta
		foe.time += delta
		match foe.type.id:
			LAMP.id:
				_run_lamp(foe)
			DUELIST.id:
				_run_duelist(foe, delta)
			STUDENT.id:
				_run_student(foe, delta)
			PORTER.id:
				_run_porter(foe, delta)
		if _is_there(foe):
			foe.hp = swarm.get_enemy_hp(foe.slot)
			_meet(foe)
	for foe in _foes:
		if not _is_there(foe):
			_unmark(foe)
	_foes = _foes.filter(_is_there)
	_burn(delta)


func _meet(foe: Foe) -> void:
	if _met.has(foe.type.id) or not (foe.at.distance_to(run.taln().global_position) < tuning.met_near
			or foe.at.distance_to(run.well_at()) < tuning.met_near_well):
		return
	_met[foe.type.id] = true
	met.emit(foe.type.id)


func _do(foe: Foe, act: Act, pose: int = -1) -> void:
	foe.act = act
	foe.time = 0.0
	swarm.set_enemy_pose(foe.slot, pose)
	if act == Act.WALK:
		swarm.clear_enemy_goal(foe.slot)
	elif act != Act.LEAP:
		swarm.set_enemy_goal(foe.slot, foe.at)


func _on_plate_struck(at: Vector3, broke: bool) -> void:
	if not broke:
		rang(at + Vector3.UP)
		return
	run.fx.puff(at + Vector3.UP, 16, KitLook.PALETTE.color(&"bone"), 7.0, 0.3)
	run.sounds.play(&"unplate", at)


## Something came off a plate.
func rang(at: Vector3) -> void:
	run.fx.puff(at, 4, KitLook.PALETTE.color(&"bone"), 4.0, 0.08, 0.3)
	run.sounds.play(&"plate", at)


func _on_enemy_died(id: StringName, at: Vector3, rewarded: bool) -> void:
	if not tuning.tolls.has(id):
		return
	if rewarded:
		fell[id] = fell.get(id, 0) + 1
	if id == LAMP.id and rewarded:
		_light_fuse(at)
	if not ELITES.has(id):
		return
	var it: Foe = null
	for foe in _foes:
		if foe.type.id == id and not _is_there(foe) and (it == null or foe.at.distance_to(at) < it.at.distance_to(at)):
			it = foe
	if it == null:
		return
	_unmark(it)
	_foes.erase(it)
	gone.emit(it, rewarded)
	if not rewarded:
		return
	if it.type == PORTER:
		_let_out(at, Vector3.BACK, it.inside, 1.5)
	run.sounds.play(&"elite_fell", at)
	run.fx.puff(at + Vector3.UP, 30, KitLook.elite_gold(), 9.0, 0.3, 1.0)
	elite_fell.emit(id, it.age)


# --- the lamplighter -------------------------------------------------------------

func _run_lamp(foe: Foe) -> void:
	var taln: KitTaln = run.taln()
	var beside: bool = taln.in_reach() and taln.global_position.y < 2.0 and _flat(taln.global_position, foe.at) < tuning.lamp_reach
	if not beside:
		var reach: float = foe.type.radius + 0.45
		beside = run.units_near(foe.at, reach + 1.5).any(func(u: KitUnit) -> bool:
			return _flat(u.global_position, foe.at) < u.radius_now() + reach) \
				or run.towers_near(foe.at, reach + 2.5).any(func(t: KitTower) -> bool:
			return _flat(t.global_position, foe.at) < t.body_radius + reach) \
				or not run.blocks_near(foe.at, reach + 1.0).is_empty()
	if beside:
		# Nobody brought it down, so nobody gets anything for it.
		swarm.set_enemy_lifetime(foe.slot, 0.001)
		_light_fuse(foe.at)


func _light_fuse(at: Vector3) -> void:
	_fuses.append({"at": at, "left": tuning.fuse, "mark": run.shots.mark(Vector3(at.x, 0.0, at.z), tuning.boom_radius)})
	run.sounds.play_until(&"fuse", at, tuning.fuse, KitSounds.FUSE_LASTS)


func _burn(delta: float) -> void:
	var due: Array[Dictionary] = []
	for fuse in _fuses:
		fuse.left -= delta
		if fuse.left <= 0.0:
			due.append(fuse)
	for fuse in due:
		_fuses.erase(fuse)
		run.shots.unmark(fuse.mark)
		var at: Vector3 = fuse.at
		run.fx.ring(at, tuning.boom_radius, KitLook.foe_light(), 0.35)
		run.fx.puff(at + Vector3.UP, 26, KitLook.foe_light(), 10.0, 0.25)
		run.sounds.play(&"boom", at)
		run.hurt_around(at, tuning.boom_radius, tuning.boom_taln, tuning.boom_others, at, LAMP.id)
		swarm.set_striker(0)
		swarm.blast(at, tuning.boom_radius, tuning.boom_foes, Damage.Type.KINETIC, 9.0, 6.0, 3.0)


# --- the Duelist -----------------------------------------------------------------

func _run_duelist(foe: Foe, delta: float) -> void:
	var taln: KitTaln = run.taln()
	var him: Vector3 = taln.global_position
	foe.cool -= delta
	foe.aside_left -= delta
	match foe.act:
		Act.WALK:
			if not taln.in_reach():
				# Nobody to fight: it goes on with the others.
				swarm.clear_enemy_goal(foe.slot)
				return
			swarm.set_enemy_goal(foe.slot, him)
			var off: float = _flat(him, foe.at)
			if foe.cool <= 0.0 and off > tuning.leap_least and off < tuning.leap_most \
					and swarm.get_enemy_stagger_time(foe.slot) <= 0.0 and not swarm.is_enemy_leaping(foe.slot):
				foe.to = _spot_by(him)
				foe.mark = run.shots.mark(foe.to, tuning.leap_radius)
				_do(foe, Act.CROUCH, FigurePictures.DOING_CROUCH)
				run.sounds.play(&"crouches", foe.at)
		Act.CROUCH:
			if foe.time < tuning.crouch_follows and taln.in_reach():
				foe.to = _spot_by(him)
				foe.mark.position = foe.to + Vector3.UP * 0.06
			if foe.time >= tuning.crouch:
				_do(foe, Act.LEAP, FigurePictures.DOING_LEAP)
				swarm.leap_enemy(foe.slot, foe.to, tuning.leap_seconds, tuning.leap_height)
				run.sounds.play(&"leaps", foe.at)
		Act.LEAP:
			if swarm.is_enemy_leaping(foe.slot):
				return
			_unmark(foe)
			run.hurt_around(foe.at, tuning.leap_radius, tuning.leap_taln, tuning.leap_others, foe.at, foe.type.id)
			run.fx.ring(foe.at, tuning.leap_radius, KitLook.foe_light(), 0.3)
			run.fx.puff(foe.at + Vector3.UP * 0.2, 18, KitLook.PALETTE.color(&"bone"), 7.0)
			run.sounds.play(&"comes_down", foe.at)
			_do(foe, Act.STUCK, FigurePictures.DOING_OPEN)
			swarm.set_enemy_hurt_mult(foe.slot, tuning.stuck_hurt)
		Act.STUCK:
			if foe.time >= tuning.stuck:
				swarm.set_enemy_hurt_mult(foe.slot, 1.0)
				foe.cool = tuning.leap_every * foe.hurry
				_do(foe, Act.WALK)


## Where he will be about when it comes down.
func _spot_by(him: Vector3) -> Vector3:
	var taln: KitTaln = run.taln()
	var lead: Vector3 = Vector3(taln.velocity.x, 0.0, taln.velocity.z).limit_length(taln.body.move_speed) * tuning.leap_seconds * 0.5
	return run.open_near(Vector3(him.x, 0.0, him.z) + lead)


## A quick thorn is about to hit whoever is in this slot. True if it stepped
## aside, and the thorn flies on.
func steps_aside(slot: int, dir: Vector3) -> bool:
	var foe: Foe = foe_in(slot)
	if foe == null or foe.type != DUELIST or foe.act == Act.STUCK:
		return false
	if foe.act == Act.LEAP or swarm.is_enemy_leaping(slot):
		return true
	if foe.act != Act.WALK or foe.aside_left > 0.0 or swarm.get_enemy_stagger_time(slot) > 0.0:
		return false
	foe.aside_left = tuning.aside_every
	foe.side = -foe.side
	var by: Vector3 = Vector3(dir.z, 0.0, -dir.x).normalized() * foe.side * tuning.aside
	swarm.leap_enemy(slot, run.slide(foe.at, by, foe.type.radius + 0.3), tuning.aside_seconds, 0.15)
	run.sounds.play(&"leaps", foe.at, 0.5, 1.25)
	return true


# --- the Student -----------------------------------------------------------------

func _run_student(foe: Foe, delta: float) -> void:
	if foe.shut != &"":
		foe.shut_left -= delta
		if foe.shut == &"plague":
			swarm.cure_enemy(foe.slot)
		if foe.shut_left > 0.0:
			return
		foe.shut = &""
		swarm.forget_enemy_taken(foe.slot)
		swarm.set_enemy_dull(foe.slot, 0, 1.0)
		dress(foe)
		run.sounds.play(&"opens", foe.at)
		return
	for kit: StringName in Kit.STRIKERS:
		if swarm.get_enemy_taken(foe.slot, Kit.STRIKERS[kit]) < tuning.learns_at:
			continue
		foe.shut = kit
		foe.shut_left = tuning.shut_seconds
		swarm.forget_enemy_taken(foe.slot)
		swarm.set_enemy_dull(foe.slot, Kit.STRIKERS[kit], tuning.shut_share)
		dress(foe)
		run.fx.ring(foe.at, foe.type.radius * 2.5, KitLook.kit_color(kit), 0.4)
		run.sounds.play(&"shuts", foe.at)
		shut.emit(kit)
		# Its own line says it too, so one more voice is enough.
		if not run.story.talk.will_say(StringName("bark." + STUDENT.id)):
			run.say(KitText.SHUT_TO % run.called(kit))
		return


# --- the Porter ------------------------------------------------------------------

func _run_porter(foe: Foe, delta: float) -> void:
	_tread(foe, delta)
	foe.cool -= delta
	var struck: float = foe.hp - swarm.get_enemy_hp(foe.slot) - foe.past
	foe.past = 0.0
	if foe.act != Act.TIPPED and struck > tuning.staggers_at * tuning.plate_share:
		if foe.act != Act.REEL:
			run.sounds.play(&"ram", foe.at, 1.0, 0.8)
		_do(foe, Act.REEL, FigurePictures.DOING_CROUCH)
	match foe.act:
		Act.WALK:
			if foe.cool <= 0.0 and foe.inside > 0 and _flat(run.taln().global_position, foe.at) < tuning.kneels_near:
				foe.opened = false
				_do(foe, Act.KNEEL, FigurePictures.DOING_CROUCH)
				run.sounds.play(&"kneels", foe.at)
		Act.KNEEL:
			if not foe.opened and foe.time >= tuning.kneels_opens:
				foe.opened = true
				_let_some_out(foe)
			if foe.time >= tuning.kneels:
				foe.cool = tuning.kneels_every
				_do(foe, Act.WALK)
		Act.REEL:
			if foe.time >= tuning.stagger:
				_do(foe, Act.WALK)
		Act.TIPPED:
			if foe.time >= tuning.tipped:
				foe.cool = maxf(foe.cool, tuning.kneels_every * 0.4)
				swarm.set_enemy_hurt_mult(foe.slot, tuning.plate_share)
				_do(foe, Act.WALK)


## Whatever stands under it.
func _tread(foe: Foe, delta: float) -> void:
	var reach: float = foe.type.radius
	for unit: KitUnit in run.units_near(foe.at, reach + 0.6):
		unit.take_damage(tuning.tread_units * delta)
	for tower: KitTower in run.towers_near(foe.at, reach + 1.6):
		tower.take_damage(tuning.tread_towers * delta)
	for block: KitBlock in run.blocks_near(foe.at, reach + 1.0):
		block.take_damage(tuning.tread_blocks * delta)


## It has plates, and they are in the way.
func is_plated(slot: int) -> bool:
	var foe: Foe = foe_in(slot)
	return foe != null and foe.type == PORTER and foe.act != Act.TIPPED


## A blow in the eye of whoever is in this slot. A Porter's hangs under its
## belly, behind no plate: how many times the blow counts for that.
func in_the_light(slot: int, amount: float) -> float:
	if not is_plated(slot):
		return 1.0
	var foe: Foe = foe_in(slot)
	foe.light += amount
	foe.past += amount
	if foe.light >= tuning.tips_at:
		_tip(foe)
		return 1.0
	return 1.0 / maxf(tuning.plate_share, 0.01)


## He comes up out of the ground right beneath one.
func _on_rose(_hits: int) -> void:
	var me: Vector3 = run.taln().global_position
	for foe in of_type(PORTER):
		if _flat(me, swarm.get_enemy_position(foe.slot)) > tuning.beneath:
			continue
		if foe.act != Act.TIPPED:
			_tip(foe)
		swarm.set_striker(0)
		swarm.strike(foe.slot, tuning.beneath_damage, Damage.Type.KINETIC, Vector3.ZERO)
		run.shake(0.4)


func _tip(foe: Foe) -> void:
	foe.light = 0.0
	swarm.set_enemy_hurt_mult(foe.slot, 1.0)
	_do(foe, Act.TIPPED, FigurePictures.DOING_OPEN)
	_let_some_out(foe)
	run.fx.puff(foe.at + Vector3.UP, 30, KitLook.PALETTE.color(&"bone"), 9.0, 0.3)
	run.sounds.play(&"tips", foe.at)
	run.say(KitText.TIPPED)
	tipped.emit()


func _let_some_out(foe: Foe) -> void:
	var n: int = mini(tuning.lets_out, foe.inside)
	foe.inside -= n
	_let_out(foe.at, (run.taln().global_position - foe.at), n, 1.0)


func _let_out(at: Vector3, toward: Vector3, n: int, stunned: float) -> void:
	var face: float = atan2(toward.x, toward.z)
	for i in n:
		var angle: float = face + (i - (n - 1) * 0.5) * 0.5
		var way := Vector3(sin(angle), 0.0, cos(angle))
		var slot: int = run.send(run.walker, run.open_near(at + way * 2.6))
		if slot >= 0:
			swarm.stagger(slot, stunned)


# --- small ones ------------------------------------------------------------------

## What the HUD writes beside an elite's name, or nothing. The kit it is shut to is a
## picture there.
func state_text(foe: Foe) -> String:
	if foe.shut != &"":
		if run.hand == null or run.hand.id != foe.shut:
			return ""
		return KitText.STATE_SHUT_WAIT if run.story.has_rule(KitStation.Rule.NAMES) else KitText.STATE_SHUT
	match foe.act:
		Act.STUCK:
			# While the big one is nearly there nothing sends him somewhere else.
			return KitText.STATE_STUCK if not run.watch.stone_is_near else ""
		Act.TIPPED:
			return KitText.STATE_TIPPED
	return ""


func _unmark(foe: Foe) -> void:
	if foe.mark:
		run.shots.unmark(foe.mark)
		foe.mark = null


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
