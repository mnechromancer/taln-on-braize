class_name KitFused
extends Node
## The Fused of the Desolations on Roshar (P2-173, spec v2.84): each has a few
## lights, and while one of them is lit it takes little and gets its Health back.
## A light goes out for something he does with his own hand that has put none of
## its lights out yet, so no single button brings one down. With all of them out
## it is open for a while; then they come back, one fewer than before. Three
## kinds so far, each for the one thing it can do. Made by the run itself, in no
## scene; who sends one is KitCycle and KitPractice.

## A light went out: what for (one of ARTS), and how many are left.
signal light_went(one: One, art: int, left: int)
signal opened(one: One)
signal met(kind: StringName)
signal fell(kind: StringName, seconds: float)

const SKATER: SwarmType = preload("res://data/swarm/kits/fused_skater.tres")
const DIVER: SwarmType = preload("res://data/swarm/kits/fused_diver.tres")
const LIFTER: SwarmType = preload("res://data/swarm/kits/fused_lifter.tres")
const KINDS: Dictionary[StringName, SwarmType] = {&"fused_skater": SKATER, &"fused_diver": DIVER, &"fused_lifter": LIFTER}
## What he can do to them by his own hand. Its place in here is the number the swarm
## knows it by (SwarmServer.set_art). An ability that hurts nobody isn't one.
const ARTS: Array[StringName] = [&"", &"meteor.left", &"meteor.right", &"meteor.cairn", &"plague.left", &"plague.right", &"plague.spores",
		&"plague.burst", &"earth.left", &"earth.right", &"earth.push", &"earth.tower", &"summon.left", &"summon.right", &"summon.giant", &"under",
		&"meteor.slide", &"meteor.hang", &"plague.decoy", &"earth.upstone", &"earth.burstwall", &"summon.swap"]
const UNDER := 15
const FEELS := 0.5
## How far over the ground a dash still gets him.
const OVER_IT := 1.9

enum Does { GOES, MARKS, DASH, STUCK, DUCKS, UNDER, COMES, DAZED, STANDS, OPEN }

class One extends KitFoes.Foe:
	## How many lights it has now, what each of those that are out went out for, and
	## how many it came with.
	var lights: int = 2
	var out: Array[int] = []
	var first: int = 2
	var does: Does = Does.GOES
	var is_met: bool = false
	var since_hurt: float = 9.0
	var since_light: float = 9.0
	var from: Vector3 = Vector3.ZERO
	var way: Vector3 = Vector3.BACK
	var long: float = 0.0
	var struck: Dictionary[int, bool] = {}
	var turn: float = 0.0
	var next_puff: float = 0.0
	## Its lane on the ground.
	var lane: Node3D

	func left() -> int:
		return lights - out.size()

@export var tuning: KitFusedTuning = preload("res://data/tuning/kits/kit_fused_tuning.tres")

var run: KitRun
var swarm: SwarmServer
## By id.
var came: Dictionary[StringName, int] = {}
var downed: Dictionary[StringName, int] = {}
var ones: Array[One] = []
## The lights of one that fell, on their way to him.
var home: KitFusedLights

var _said_again: int = 0
var _again_left: float = 0.0


static func arts_of(kit: StringName) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for i in range(1, ARTS.size()):
		var parts: PackedStringArray = String(ARTS[i]).split(".")
		if parts.size() == 2 and parts[0] == String(kit):
			out[StringName(parts[1])] = i
	return out


## The picture of one of ARTS.
static func icon_of(art: int) -> StringName:
	if art == UNDER:
		return &"under"
	if art == 0:
		return &"signals"
	var parts: PackedStringArray = String(ARTS[art]).split(".")
	return KitIcons.ability(StringName(parts[0]), StringName(parts[1]))


static func kit_of(art: int) -> StringName:
	return &"meteor" if art in [0, UNDER] else StringName(String(ARTS[art]).get_slice(".", 0))


func _init(of: KitRun) -> void:
	run = of
	name = "KitFused"
	swarm = of.swarm()
	swarm.enemy_died.connect(_on_enemy_died)
	home = KitFusedLights.new(of, tuning)
	add_child(home)


func reset() -> void:
	for one in ones:
		_clear(one)
	ones.clear()
	home.clear()
	came.clear()
	downed.clear()
	_said_again = 0
	_again_left = 0.0


# --- who comes -------------------------------------------------------------------

func send(kind: StringName, at: Vector3, tougher: float = 1.0, lights: int = 2) -> One:
	var type: SwarmType = KINDS[kind]
	var slot: int = run.send(type, run.open_near(run.within_map(at, type.radius + 0.5)), tougher)
	if slot < 0:
		return null
	var one := One.new()
	one.slot = slot
	one.serial = swarm.get_enemy_serial(slot)
	one.type = type
	one.at = swarm.get_enemy_position(slot)
	one.hp = swarm.get_enemy_hp(slot)
	one.most = one.hp
	one.lights = maxi(1, lights)
	one.first = one.lights
	one.cool = 2.0
	one.turn = run.rng.randf() * TAU
	one.side = 1.0 if run.rng.randf() < 0.5 else -1.0
	ones.append(one)
	came[kind] = came.get(kind, 0) + 1
	swarm.set_enemy_hurt_mult(slot, tuning.lit_share)
	if type == LIFTER:
		swarm.hover_enemy(slot, tuning.hangs, tuning.rises)
	return one


## Those he has met, the nearest first.
func known() -> Array[KitFoes.Foe]:
	var me: Vector3 = run.taln().global_position
	var out: Array[KitFoes.Foe] = []
	for one in ones:
		if one.is_met and is_there(one):
			out.append(one)
	out.sort_custom(func(a: KitFoes.Foe, b: KitFoes.Foe) -> bool: return a.at.distance_squared_to(me) < b.at.distance_squared_to(me))
	return out


func is_there(one: One) -> bool:
	return swarm.is_enemy_alive(one.slot) and swarm.get_enemy_serial(one.slot) == one.serial


func in_slot(slot: int) -> One:
	for one in ones:
		if one.slot == slot and is_there(one):
			return one
	return null


# --- every tick ------------------------------------------------------------------

func tick(delta: float) -> void:
	_again_left -= delta
	for one: One in ones.duplicate():
		if not is_there(one):
			continue
		one.at = swarm.get_enemy_position(one.slot)
		one.age += delta
		one.time += delta
		one.cool -= delta
		one.since_light += delta
		_see_what_struck(one)
		_heal(one, delta)
		match one.type.id:
			SKATER.id:
				_skate(one, delta)
			DIVER.id:
				_dive(one, delta)
			LIFTER.id:
				_hang(one, delta)
		if not one.is_met and (one.at.distance_to(run.taln().global_position) < tuning.met_near or one.at.distance_to(run.well_at()) < tuning.met_near * 0.5):
			one.is_met = true
			met.emit(one.type.id)
	for one in ones:
		if not is_there(one):
			_clear(one)
	ones = ones.filter(is_there)


func _see_what_struck(one: One) -> void:
	var hp: float = swarm.get_enemy_hp(one.slot)
	one.since_hurt = 0.0 if hp < one.hp - 0.01 else one.since_hurt + get_physics_process_delta_time()
	one.hp = hp
	var with: int = swarm.take_enemy_arts(one.slot)
	if with == 0 or one.does == Does.OPEN:
		return
	for art in range(1, ARTS.size()):
		if with & (1 << art) == 0:
			continue
		if art in one.out:
			_says_again(one)
		else:
			put_out(one, art)


## One of its lights goes out, for something new.
func put_out(one: One, art: int) -> void:
	if one.does == Does.OPEN or one.left() <= 0 or one.since_light < tuning.apart or art in one.out:
		return
	one.since_light = 0.0
	one.out.append(art)
	var over: Vector3 = one.at + Vector3.UP * (one.type.body_height + 0.4)
	var color: Color = KitLook.kit_color(kit_of(art))
	run.fx.puff(over, 18, color, 7.0, 0.2)
	run.fx.ring(Vector3(one.at.x, one.at.y + 0.1, one.at.z), one.type.radius + 2.0, color, 0.4)
	run.sounds.play(&"light_out", one.at)
	run.clock.stop(0.05)
	light_went.emit(one, art, one.left())
	if one.left() <= 0:
		_open(one)


## Somebody else has put one of its lights out before it got here (KitCycle's signals).
func starts_without_one(one: One) -> void:
	if one.left() > 1:
		one.out.append(0)


func _says_again(one: One) -> void:
	if _said_again >= tuning.again_said or _again_left > 0.0 or one.left() <= 0:
		return
	_said_again += 1
	_again_left = tuning.again_every
	run.pop(KitText.FUSED_AGAIN, one.at + Vector3.UP * (one.type.body_height + 0.6))


func _open(one: One) -> void:
	_clear(one)
	_do(one, Does.OPEN, FigurePictures.DOING_OPEN)
	swarm.leap_enemy(one.slot, one.at, 0.02, 0.0)
	swarm.hover_enemy(one.slot, 0.0, 16.0)
	swarm.set_enemy_hurt_mult(one.slot, tuning.open_hurt)
	run.fx.puff(one.at + Vector3.UP * 1.2, 34, KitLook.elite_gold(), 9.0, 0.28, 1.0)
	run.sounds.play(&"breaks_open", one.at)
	run.shake(0.3)
	run.say(KitText.FUSED_OPEN % KitText.FUSED[one.type.id][0])
	opened.emit(one)


func _heal(one: One, delta: float) -> void:
	if one.does == Does.OPEN:
		if one.time < tuning.open:
			return
		# They come back, one fewer than there were.
		one.lights = maxi(mini(tuning.fewest, one.first), one.lights - 1)
		one.out.clear()
		one.cool = 1.2
		swarm.set_enemy_hurt_mult(one.slot, tuning.lit_share)
		run.sounds.play(&"light_back", one.at)
		run.fx.puff(one.at + Vector3.UP * 1.4, 20, KitLook.foe_light(), 6.0, 0.24)
		if one.type == LIFTER:
			swarm.hover_enemy(one.slot, tuning.hangs, tuning.rises)
		_do(one, Does.GOES)
		return
	if one.hp >= one.most - 0.1 or one.since_light < tuning.heals_after:
		return
	swarm.heal_enemy(one.slot, one.most * tuning.heals * one.left() / float(one.first) * delta)
	one.next_puff -= delta
	if one.next_puff <= 0.0:
		one.next_puff = 0.35
		run.fx.puff(one.at + Vector3.UP * one.type.body_height * 0.6, 3, KitLook.foe_light(), 2.0, 0.14, 0.6)


func _do(one: One, does: Does, pose: int = -1) -> void:
	one.does = does
	one.time = 0.0
	swarm.set_enemy_pose(one.slot, pose)
	if does == Does.GOES:
		swarm.clear_enemy_goal(one.slot)
	else:
		swarm.set_enemy_goal(one.slot, one.at)


func _wobbles(one: One) -> bool:
	return swarm.get_enemy_stagger_time(one.slot) > 0.0 or swarm.is_enemy_leaping(one.slot)


# --- the Skater ------------------------------------------------------------------

func _skate(one: One, delta: float) -> void:
	var taln: KitTaln = run.taln()
	var him: Vector3 = taln.global_position
	match one.does:
		Does.GOES:
			if not taln.in_reach():
				swarm.clear_enemy_goal(one.slot)
				return
			# Round him, always on the move.
			one.turn += tuning.skate_turn * one.side * delta
			swarm.set_enemy_goal(one.slot, run.within_map(him + Vector3(sin(one.turn), 0.0, cos(one.turn)) * tuning.skate_ring, 1.5))
			var off: float = _flat(him, one.at)
			if one.cool <= 0.0 and off > tuning.dash_from and off < tuning.dash_to and not _wobbles(one):
				_aim(one, him)
				if one.long < tuning.dash_from:
					one.cool = 0.5
					one.side = -one.side
					return
				_do(one, Does.MARKS, FigurePictures.DOING_CROUCH)
				run.sounds.play_until(&"marks", one.at, tuning.dash_warns, KitSounds.MARK_LASTS)
		Does.MARKS:
			if one.time < tuning.dash_follows and taln.in_reach():
				_aim(one, him)
			run.fx.show_lane(one.at, one.at + one.way * one.long, tuning.dash_wide * 0.5, clampf(one.time / tuning.dash_warns, 0.0, 1.0), KitLook.foe_light(), one)
			if one.time >= tuning.dash_warns:
				one.from = one.at
				one.struck.clear()
				_do(one, Does.DASH, FigurePictures.DOING_LEAP)
				swarm.leap_enemy(one.slot, one.at + one.way * one.long, one.long / tuning.dash_speed, 0.0)
				run.sounds.play(&"runs", one.at, 0.8, 1.5)
		Does.DASH:
			run.fx.show_lane(one.at, one.from + one.way * one.long, tuning.dash_wide * 0.5, 1.0, KitLook.foe_light(), one)
			run.fx.puff(one.at + Vector3.UP * 0.1, 2, KitLook.PALETTE.color(&"bone"), 3.0, 0.16, 0.4)
			if _runs_into(one) or swarm.is_enemy_leaping(one.slot):
				return
			run.fx.hide_lane(one)
			one.turn = atan2(one.at.x - him.x, one.at.z - him.z)
			one.cool = tuning.dash_every
			if _stone_ahead(one.at + one.way * (one.type.radius + 0.6)):
				_crash(one, one.at + one.way)
			else:
				_do(one, Does.GOES)
		Does.STUCK:
			if one.time >= tuning.crashed:
				swarm.set_enemy_hurt_mult(one.slot, tuning.lit_share)
				one.cool = tuning.dash_every * 0.6
				_do(one, Does.GOES)


## Toward him and some way past, as far as nothing stands there but what he built.
func _aim(one: One, him: Vector3) -> void:
	var to := Vector3(him.x - one.at.x, 0.0, him.z - one.at.z)
	if to.length() > 0.5:
		one.way = to.normalized()
	var most: float = minf(to.length() + tuning.dash_past, tuning.dash_to)
	one.long = 0.0
	while one.long < most:
		var next: float = minf(one.long + FEELS, most)
		var there: Vector3 = one.at + one.way * next
		if not run.on_map(there, one.type.radius) or _stone_ahead(there):
			break
		one.long = next


func _stone_ahead(at: Vector3) -> bool:
	var hit: Object = run.stone_touching(at, [], 0.5)
	return hit is KitStone or hit is KitFoeStone


## Everybody in its way. True if a wall of his was.
func _runs_into(one: One) -> bool:
	var front: Vector3 = one.at + one.way * one.type.radius
	var blocks: Array[KitBlock] = run.blocks_near(front, tuning.dash_wide * 0.5)
	if not blocks.is_empty():
		var by: int = 0
		for block in blocks:
			by = maxi(by, run.earth().arts[Kit.RIGHT] if block.wall and not block.wall.is_auto else 0)
			block.take_damage(tuning.dash_blocks)
		_crash(one, front)
		if by > 0:
			put_out(one, by)
		return true
	var taln: KitTaln = run.taln()
	var him: Vector3 = taln.global_position
	var aside := Vector3(-one.way.z, 0.0, one.way.x)
	if not one.struck.has(0) and taln.in_reach() and him.y < OVER_IT and _flat(him, one.at) < tuning.dash_wide * 0.5 + 0.6:
		one.struck[0] = true
		if not taln.health.is_invulnerable():
			taln.take_blow(tuning.dash_taln, him - one.way * 4.0, Damage.Type.KINETIC, one.type.id)
			taln.launch(aside * (1.0 if (him - one.at).dot(aside) >= 0.0 else -1.0) * tuning.dash_throws + Vector3.UP * tuning.dash_throws * 0.8)
			run.sounds.play(&"runs_over", him)
			run.shake(0.4)
	for unit: KitUnit in run.units_near(one.at, tuning.dash_wide * 0.5 + 0.5):
		if not one.struck.has(unit.get_instance_id()):
			one.struck[unit.get_instance_id()] = true
			unit.take_damage(tuning.dash_others)
	return false


func _crash(one: One, at: Vector3) -> void:
	run.fx.hide_lane(one)
	swarm.leap_enemy(one.slot, one.at, 0.02, 0.0)
	_do(one, Does.STUCK, FigurePictures.DOING_OPEN)
	swarm.set_enemy_hurt_mult(one.slot, tuning.crashed_hurt)
	run.fx.puff(at + Vector3.UP * 0.8, 22, KitLook.PALETTE.color(&"bone"), 8.0, 0.28)
	run.sounds.play(&"rams", at, 0.8, 1.25)
	run.shake(clampf(0.6 - at.distance_to(run.taln().global_position) / 40.0, 0.0, 0.4))


# --- the Diver -------------------------------------------------------------------

func _dive(one: One, delta: float) -> void:
	var taln: KitTaln = run.taln()
	var him: Vector3 = taln.global_position
	match one.does:
		Does.GOES:
			if not taln.is_up():
				swarm.clear_enemy_goal(one.slot)
				return
			swarm.set_enemy_goal(one.slot, him)
			var off: float = _flat(him, one.at)
			if one.cool <= 0.0 and off > tuning.dive_from and off < tuning.dive_to and not _wobbles(one):
				_do(one, Does.DUCKS, FigurePictures.DOING_CROUCH)
				run.sounds.play(&"sinks", one.at)
		Does.DUCKS:
			if one.time < tuning.dive_ducks:
				return
			_do(one, Does.UNDER, FigurePictures.DOING_CROUCH)
			swarm.hover_enemy(one.slot, -tuning.dive_deep, 9.0)
			var to: Vector3 = _spot_by(him, 0.6)
			one.to = to
			swarm.leap_enemy(one.slot, to, maxf(tuning.dive_least, _flat(to, one.at) / tuning.dive_speed), 0.0)
			run.fx.puff(one.at + Vector3.UP * 0.2, 20, KitLook.PALETTE.color(&"bone"), 7.0, 0.26)
			run.sounds.play(&"burrows", one.at)
		Does.UNDER:
			_shows_where(one, delta)
			if _grabbed(one) or swarm.is_enemy_leaping(one.slot):
				return
			one.to = _spot_by(him, 0.4) if taln.is_up() else one.at
			one.mark = run.shots.mark(one.to, tuning.comes_radius)
			_do(one, Does.COMES, FigurePictures.DOING_CROUCH)
			run.sounds.play_until(&"marks", one.to, tuning.comes_warns, KitSounds.MARK_LASTS)
		Does.COMES:
			if _grabbed(one):
				return
			if one.time < tuning.comes_follows and taln.in_reach():
				one.to = one.to.move_toward(_spot_by(him, 0.4), 9.0 * delta)
				one.mark.position = one.to + Vector3.UP * 0.06
			_shows_where(one, delta)
			if one.time < tuning.comes_warns:
				return
			_clear(one)
			swarm.leap_enemy(one.slot, one.to, 0.05, 0.0)
			swarm.hover_enemy(one.slot, 0.0, 26.0)
			_do(one, Does.DAZED, FigurePictures.DOING_STRIKE)
			one.at = one.to
			run.hurt_around(one.to, tuning.comes_radius, tuning.comes_taln, tuning.comes_others, one.to, one.type.id)
			if taln.in_reach() and him.y < 2.5 and _flat(him, one.to) < tuning.comes_radius + 0.3 and not taln.health.is_invulnerable():
				var out := Vector3(him.x - one.to.x, 0.0, him.z - one.to.z)
				taln.launch(out.normalized() * 4.0 + Vector3.UP * tuning.comes_throws)
			run.fx.ring(one.to, tuning.comes_radius, KitLook.foe_light(), 0.35)
			run.fx.puff(one.to + Vector3.UP * 0.4, 34, KitLook.PALETTE.color(&"bone"), 10.0, 0.32)
			run.sounds.play(&"comes_up", one.to)
			run.shake(clampf(0.7 - _flat(one.to, him) / 40.0, 0.0, 0.5))
		Does.DAZED:
			if one.time >= tuning.dazed:
				one.cool = tuning.dive_every
				_do(one, Does.GOES)
		Does.STUCK:
			if one.time >= tuning.grabbed:
				swarm.set_enemy_hurt_mult(one.slot, tuning.lit_share)
				one.cool = tuning.dive_every * 0.6
				_do(one, Does.GOES)


## Dust along the ground over it.
func _shows_where(one: One, delta: float) -> void:
	one.next_puff -= delta
	if one.next_puff > 0.0:
		return
	one.next_puff = 0.07
	run.fx.puff(Vector3(one.at.x, 0.1, one.at.z), 5, KitLook.PALETTE.color(&"bone"), 3.4, 0.24, 0.5)


## He is under the map with it, near enough: he throws it out.
func _grabbed(one: One) -> bool:
	var taln: KitTaln = run.taln()
	if taln.state != KitTaln.State.UNDER or swarm.get_enemy_hover(one.slot) > -1.5 or _flat(taln.global_position, one.at) > tuning.grab_near:
		return false
	_clear(one)
	swarm.leap_enemy(one.slot, one.at, 0.7, 5.0)
	swarm.hover_enemy(one.slot, 0.0, 14.0)
	_do(one, Does.STUCK, FigurePictures.DOING_OPEN)
	swarm.set_enemy_hurt_mult(one.slot, tuning.crashed_hurt)
	run.fx.puff(Vector3(one.at.x, 0.3, one.at.z), 34, KitLook.PALETTE.color(&"bone"), 10.0, 0.32)
	run.sounds.play(&"grabs", one.at)
	run.shake(0.4)
	run.say(KitText.FUSED_GRABBED)
	put_out(one, UNDER)
	return true


func _spot_by(him: Vector3, seconds: float) -> Vector3:
	var taln: KitTaln = run.taln()
	var lead: Vector3 = Vector3(taln.velocity.x, 0.0, taln.velocity.z).limit_length(taln.body.move_speed) * seconds
	return run.open_near(Vector3(him.x, 0.0, him.z) + lead)


# --- the Lifter ------------------------------------------------------------------

func _hang(one: One, delta: float) -> void:
	var taln: KitTaln = run.taln()
	var him: Vector3 = taln.global_position
	match one.does:
		Does.GOES:
			if not taln.is_up():
				swarm.clear_enemy_goal(one.slot)
				return
			var off := Vector3(one.at.x - him.x, 0.0, one.at.z - him.z)
			swarm.set_enemy_goal(one.slot, him + (off.normalized() if off.length() > 0.5 else Vector3.BACK) * tuning.hangs_off)
			if one.cool <= 0.0 and off.length() < tuning.lift_from and taln.in_reach() and not _wobbles(one):
				one.to = _spot_by(him, 0.5)
				one.mark = run.shots.mark(one.to, tuning.lift_radius)
				_do(one, Does.MARKS, FigurePictures.DOING_CROUCH)
				run.sounds.play_until(&"marks", one.to, tuning.lift_warns, KitSounds.MARK_LASTS)
		Does.MARKS:
			if one.time < tuning.lift_follows and taln.in_reach():
				one.to = one.to.move_toward(_spot_by(him, 0.5), 10.0 * delta)
				one.mark.position = one.to + Vector3.UP * 0.06
			one.next_puff -= delta
			if one.next_puff <= 0.0:
				one.next_puff = 0.09
				var angle: float = run.rng.randf() * TAU
				run.fx.puff(one.to + Vector3(sin(angle), 0.1, cos(angle)) * tuning.lift_radius * 0.8, 2, KitLook.foe_light(), 5.0, 0.2, 0.7)
			if one.time >= tuning.lift_warns:
				_lift(one)
		Does.STANDS:
			if one.time >= tuning.stands:
				swarm.hover_enemy(one.slot, tuning.hangs, tuning.rises)
				one.cool = tuning.lift_every
				_do(one, Does.GOES)


## Everybody in the ring goes up. It hangs from nothing for a while then.
func _lift(one: One) -> void:
	_clear(one)
	var taln: KitTaln = run.taln()
	var him: Vector3 = taln.global_position
	var got: bool = taln.in_reach() and him.y < 3.0 and _flat(him, one.to) < tuning.lift_radius + 0.3 and not taln.health.is_invulnerable()
	run.hurt_around(one.to, tuning.lift_radius, tuning.lift_taln, tuning.lift_others, one.to, one.type.id)
	if got:
		taln.launch(Vector3(him.x - one.to.x, 0.0, him.z - one.to.z).limit_length(1.0) * 3.0 + Vector3.UP * tuning.lift_throws)
	for slot: int in swarm.indices_in_radius(one.to, tuning.lift_radius):
		if slot != one.slot:
			swarm.lift_enemy(slot, tuning.lift_throws * 0.6)
	for i in 10:
		var angle: float = i * TAU / 10.0
		var foot: Vector3 = one.to + Vector3(sin(angle), 0.0, cos(angle)) * tuning.lift_radius * 0.85
		run.fx.streak(foot, foot + Vector3.UP * 7.0, KitLook.foe_light(), 0.12, 0.45, i * 0.012)
	run.fx.ring(one.to, tuning.lift_radius, KitLook.foe_light(), 0.4)
	run.sounds.play(&"hurl", one.to)
	run.shake(clampf(0.6 - _flat(one.to, him) / 40.0, 0.0, 0.4))
	swarm.hover_enemy(one.slot, 0.0, tuning.rises)
	_do(one, Does.STANDS, FigurePictures.DOING_CROUCH)


# --- small ones ------------------------------------------------------------------

## Where to stand so as not to be in what one of them has marked, or null.
func clear_of(at: Vector3, more: float) -> Variant:
	for one in ones:
		match one.does:
			Does.MARKS, Does.DASH when one.type == SKATER:
				var off := Vector3(at.x - one.at.x, 0.0, at.z - one.at.z)
				var along: float = off.dot(one.way)
				var side := Vector3(-one.way.z, 0.0, one.way.x)
				var aside: float = off.dot(side)
				var half: float = tuning.dash_wide * 0.5 + more
				if along > -1.0 and along < one.long + more and absf(aside) < half:
					return one.at + one.way * along + side * (half + 0.6) * (1.0 if aside >= 0.0 else -1.0)
			Does.COMES, Does.MARKS:
				var radius: float = tuning.comes_radius if one.type == DIVER else tuning.lift_radius
				var out := Vector3(at.x - one.to.x, 0.0, at.z - one.to.z)
				if out.length() < radius + more:
					return one.to + (out.normalized() if out.length() > 0.1 else Vector3.RIGHT) * (radius + more + 0.6)
	return null


## What the HUD says beside its name.
func state_text(one: One) -> String:
	match one.does:
		Does.OPEN:
			return KitText.FUSED_STATE_OPEN
		Does.STUCK:
			return KitText.STATE_STUCK
	return ""


func _on_enemy_died(id: StringName, at: Vector3, rewarded: bool) -> void:
	if not KINDS.has(id):
		return
	var it: One = null
	for one in ones:
		if one.type.id == id and not is_there(one) and (it == null or one.at.distance_to(at) < it.at.distance_to(at)):
			it = one
	if it == null:
		return
	_clear(it)
	ones.erase(it)
	if not rewarded:
		return
	downed[id] = downed.get(id, 0) + 1
	run.sounds.play(&"elite_fell", at)
	run.fx.puff(at + Vector3.UP, 40, KitLook.elite_gold(), 11.0, 0.32, 1.1)
	run.fx.ring(at, 6.0, KitLook.elite_gold(), 0.5)
	run.clock.stop(0.09)
	run.shake(0.5)
	home.rise(at + Vector3.UP * it.type.body_height * 0.6, _colors_of(it))
	fell.emit(id, it.age)


## Each of its lights in the color of the kit that put it out; its own where nothing has.
func _colors_of(one: One) -> Array[Color]:
	var out: Array[Color] = []
	for i in one.first:
		var art: int = one.out[i] if i < one.out.size() else 0
		out.append(KitLook.kit_color(kit_of(art)) if art > 0 else KitLook.foe_light())
	return out


func _clear(one: One) -> void:
	run.fx.hide_lane(one)
	if one.mark:
		run.shots.unmark(one.mark)
		one.mark = null


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Nobody can see it now, and nothing reaches it from up here.
func is_under(one: One) -> bool:
	return one.does == Does.UNDER or one.does == Does.COMES
