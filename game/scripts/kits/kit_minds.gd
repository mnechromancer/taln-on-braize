class_name KitMinds
extends Node
## What the crowd does about Taln himself (P2-161, spec v2.72). They are after the
## Well, and until now whoever came past him went straight at him, one behind the
## other. Now a few close in and the others stand round him; one of those crouches,
## with its ring where he is about to be, and jumps; some runners leave the road and
## come for him; and a stone is thrown at where he is going.
##
## Who does it is an ordinary one of the swarm: a slot is only told where to go
## (set_enemy_goal), so whatever has its own mind (KitFoes, a Duelist and so on) is
## left alone here, and so is whoever has one of his soldiers or a wall before it.

## One came down beside him, or on him.
signal jumped(at: Vector3, hit: bool)
## So many have left the road for him.
signal turned_on_him(many: int)

enum Act { CROUCH, LEAP, OPEN }

## What he is told the first time.
const HINTS: Dictionary[StringName, StringName] = {&"jump": &"crowd_jumps", &"pack": &"crowd_turns"}

## One of them that jumps, until it is on its feet again.
class One:
	var slot: int = -1
	var serial: int = 0
	var act: Act = Act.CROUCH
	var time: float = 0.0
	var to: Vector3 = Vector3.ZERO
	var mark: Node3D
	## One of those who aren't there: it does all of it and hurts nobody.
	var is_there: bool = true

static var tuning: KitMindsTuning = preload("res://data/tuning/kits/kit_minds_tuning.tres")

var run: KitRun
var swarm: SwarmServer
## Those that jump now.
var ones: Array[One] = []
## Those on their way to him, and those who wait round him: slot -> its serial.
var pack: Dictionary[int, int] = {}
var waiting: Dictionary[int, int] = {}
## How many jumps and packs there were in this run, and how many jumps hit him.
var jumps: int = 0
var hits: int = 0
var packs: int = 0

var _think_in: float = 0.0
var _next_jump: float = 0.0
var _next_pack: float = 0.0
var _pack_left: float = 0.0
## How long there have been many round him.
var _stood_round: float = 0.0
var _around: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _init(of: KitRun) -> void:
	run = of
	name = "KitMinds"
	swarm = run.swarm()


## A new run: nobody is after him yet.
func reset() -> void:
	let_go()
	_rng.seed = Cycle.director().seed_for("minds")
	_next_jump = tuning.jump_every
	_next_pack = tuning.pack_every * 0.5
	jumps = 0
	hits = 0
	packs = 0
	_stood_round = 0.0


func tick(delta: float) -> void:
	if not tuning.on or run.is_looking():
		let_go()
		return
	_run_jumps(delta)
	_next_jump -= delta
	_next_pack -= delta
	_pack_left -= delta
	_think_in -= delta
	if _think_in > 0.0:
		return
	_think_in = tuning.thinks_every
	var him: Vector3 = run.taln().global_position
	if not run.taln().in_reach() or him.y > tuning.too_high:
		# Nobody to go for: they go on to the Well.
		_free(waiting)
		_free(pack)
		_around.clear()
		return
	_close_in(him)
	_stood_round = _stood_round + tuning.thinks_every if waiting.size() >= tuning.says_round else 0.0
	if _stood_round >= tuning.says_after:
		_stood_round = 0.0
		run.story.talk.remark(KitTalk.ROUND, true)
	if _next_jump <= 0.0 and knows(tuning.jumps_from):
		_pick_one(him)
	if knows(tuning.pack_from) and not run.practice.on:
		_run_pack(him)


## Whether they do this here: his stations come to it one after the other.
func knows(from: int) -> bool:
	return from >= 0 and (not run.story.is_on() or run.story.march != null or run.story.tuning.stations.find(run.story.station) >= from)


## Everybody goes on to the Well, and nobody is about to jump.
func let_go() -> void:
	_free(waiting)
	_free(pack)
	for one in ones:
		_stand_up(one)
	ones.clear()
	_around.clear()


## Out of a ring one of them is about to come down in, or null (KitRun.clear_of_marks).
func clear_of(at: Vector3, more: float) -> Variant:
	for one in ones:
		if one.act == Act.OPEN:
			continue
		var out := Vector3(at.x - one.to.x, 0.0, at.z - one.to.z)
		if out.length() < tuning.jump_radius + more:
			return one.to + (out.normalized() if out.length() > 0.1 else Vector3.RIGHT) * (tuning.jump_radius + more + 0.6)
	return null


## Where a stone for him goes that is so long on its way: to where he will be.
func leads(to: Vector3, seconds: float) -> Vector3:
	var him: KitTaln = run.taln()
	if not tuning.on or not knows(tuning.leads_from) or _flat(to, him.global_position) > 1.0:
		return to
	var on: Vector3 = Vector3(him.velocity.x, 0.0, him.velocity.z) * seconds * tuning.throw_leads
	return run.within_map(to + on.limit_length(tuning.throw_leads_most), 1.0)


# --- round him -------------------------------------------------------------------

func _close_in(him: Vector3) -> void:
	_around.clear()
	var stands: Array[Vector3] = _what_stands(him)
	for slot in swarm.indices_in_radius(him, tuning.sees):
		if not _is_common(slot) or _is_busy(slot):
			continue
		var at: Vector3 = swarm.get_enemy_position(slot)
		var off: float = _flat(at, him)
		if stands.any(func(one: Vector3) -> bool: return _flat(one, at) < off):
			continue
		_around.append({"slot": slot, "at": at, "off": off})
	_around.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.off < b.off)
	var sides: PackedInt32Array = []
	sides.resize(tuning.sides)
	for one in _around:
		sides[_side(one.at - him)] += 1
	var stay: Dictionary[int, int] = {}
	for k in _around.size():
		var one: Dictionary = _around[k]
		one.waits = k >= tuning.first and one.off > tuning.bites
		if not one.waits:
			continue
		var place: Vector3 = _place(him, one.at, sides, float((k - tuning.first) / tuning.in_a_ring))
		if run.is_shut_at(place):
			one.waits = false
			continue
		stay[one.slot] = swarm.get_enemy_serial(one.slot)
		swarm.set_enemy_goal(one.slot, place)
	for slot in waiting:
		if not stay.has(slot):
			_free_one(slot, waiting[slot])
	waiting = stay


## Its place in the ring: out from him to where it is, and on to the next side if too many are on this one.
func _place(him: Vector3, at: Vector3, sides: PackedInt32Array, ring: float) -> Vector3:
	var out := Vector2(at.x - him.x, at.z - him.z)
	var angle: float = out.angle() if out.length() > 0.05 else 0.0
	var side: int = _side(at - him)
	var left: int = posmod(side - 1, tuning.sides)
	var right: int = posmod(side + 1, tuning.sides)
	if sides[side] > tuning.crowded and mini(sides[left], sides[right]) + 1 < sides[side]:
		var to: int = right if sides[right] < sides[left] or (sides[right] == sides[left] and ring < 1.0) else left
		angle += tuning.goes_round * (1.0 if to == right else -1.0)
		sides[side] -= 1
		sides[to] += 1
	var way: Vector2 = Vector2.from_angle(angle) * (tuning.waits + ring * tuning.next_ring)
	return Vector3(him.x + way.x, 0.0, him.z + way.y)


func _side(out: Vector3) -> int:
	return posmod(floori(Vector2(out.x, out.z).angle() / TAU * tuning.sides), tuning.sides)


## His soldiers, walls and towers near him: whoever has one of those before it has to do with that.
func _what_stands(him: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var far: float = tuning.sees + 2.0
	for list: Array in [run.units_near(him, far), run.blocks_near(him, far), run.towers_near(him, far)]:
		for one: Node3D in list:
			out.append(one.global_position)
	return out


# --- one of them jumps -----------------------------------------------------------

func _pick_one(him: Vector3) -> void:
	if ones.reduce(func(sum: int, one: One) -> int: return sum + int(one.act != Act.OPEN), 0) >= tuning.jump_at_once:
		return
	var ahead: Vector3 = KitTaln.way(run.camera().yaw)
	var unseen_too: bool = _rng.randf() < tuning.jump_unseen
	var best: Dictionary = {}
	for one in _around:
		if one.off < tuning.jump_least or one.off > tuning.jump_most:
			continue
		if swarm.get_enemy_stagger_time(one.slot) > 0.0 or swarm.is_enemy_leaping(one.slot):
			continue
		if not unseen_too and (one.at - him).dot(ahead) < 0.0:
			continue
		var worth: float = absf(one.off - tuning.waits) + _rng.randf() * 2.0
		if best.is_empty() or worth < best.worth:
			best = one
			best.worth = worth
	if best.is_empty():
		_next_jump = 0.3
		return
	_next_jump = tuning.jump_every * pow(tuning.jump_quicker, maxi(run.answer.steps, 0)) * _rng.randf_range(0.8, 1.2)
	begin_jump(best.slot)


## It crouches, and its ring is where it will come down.
func begin_jump(slot: int) -> One:
	var one := One.new()
	one.slot = slot
	one.serial = swarm.get_enemy_serial(slot)
	one.is_there = swarm.get_enemy_type(slot).id != KitStory.NOT_THERE
	one.to = _spot_by(run.taln().global_position)
	one.mark = run.shots.mark(one.to, tuning.jump_radius)
	waiting.erase(slot)
	pack.erase(slot)
	ones.append(one)
	jumps += 1
	swarm.set_enemy_goal(slot, swarm.get_enemy_position(slot))
	swarm.set_enemy_pose(slot, FigurePictures.DOING_CROUCH)
	run.sounds.play(&"crouches", swarm.get_enemy_position(slot), 0.7, 1.3)
	_tell(&"jump")
	return one


func _run_jumps(delta: float) -> void:
	for one in ones:
		one.time += delta
		if not _is_there(one):
			_unmark(one)
			continue
		match one.act:
			Act.CROUCH:
				if swarm.get_enemy_stagger_time(one.slot) > 0.0:
					# Struck before it was off the ground.
					_stand_up(one)
					one.slot = -1
				elif one.time >= tuning.crouch:
					one.act = Act.LEAP
					swarm.set_enemy_pose(one.slot, FigurePictures.DOING_LEAP)
					# From here on until it is on its feet again it can't bite: it counts from when it is down.
					swarm.stagger(one.slot, tuning.open)
					swarm.leap_enemy(one.slot, one.to, tuning.jump_seconds, tuning.jump_height)
					run.sounds.play(&"leaps", swarm.get_enemy_position(one.slot), 0.7, 1.3)
				elif one.time < tuning.crouch_follows and run.taln().in_reach():
					one.to = _spot_by(run.taln().global_position)
					one.mark.position = one.to + Vector3.UP * 0.06
			Act.LEAP:
				if not swarm.is_enemy_leaping(one.slot):
					_come_down(one)
			Act.OPEN:
				if one.time >= tuning.open:
					_stand_up(one)
					one.slot = -1
	ones = ones.filter(_is_there)


func _come_down(one: One) -> void:
	_unmark(one)
	var at: Vector3 = swarm.get_enemy_position(one.slot)
	var him: Vector3 = run.taln().global_position
	var hit: bool = one.is_there and run.taln().in_reach() and him.y < 2.5 and _flat(at, him) < tuning.jump_radius + 0.3
	if one.is_there:
		run.hurt_around(at, tuning.jump_radius, tuning.jump_taln, tuning.jump_others, at, &"they")
		run.fx.puff(at + Vector3.UP * 0.2, 8, KitLook.PALETTE.color(&"bone"), 5.0, 0.24, 0.5)
		run.sounds.play(&"comes_down", at, 0.6, 1.4)
	hits += int(hit)
	run.story.talk.remark(KitTalk.JUMPED, hit and hits >= tuning.says_hits)
	one.act = Act.OPEN
	one.time = 0.0
	swarm.set_enemy_goal(one.slot, at)
	swarm.set_enemy_pose(one.slot, FigurePictures.DOING_OPEN)
	swarm.set_enemy_hurt_mult(one.slot, tuning.open_hurt)
	jumped.emit(at, hit)


## Where he will be about when it comes down.
func _spot_by(him: Vector3) -> Vector3:
	var on: Vector3 = Vector3(run.taln().velocity.x, 0.0, run.taln().velocity.z).limit_length(run.taln().body.move_speed)
	return run.open_near(Vector3(him.x, 0.0, him.z) + on * tuning.jump_seconds * tuning.jump_leads)


## It walks on like everybody.
func _stand_up(one: One) -> void:
	_unmark(one)
	if _is_there(one):
		swarm.set_enemy_hurt_mult(one.slot, 1.0)
		swarm.set_enemy_pose(one.slot, -1)
		swarm.clear_enemy_goal(one.slot)


func _unmark(one: One) -> void:
	if one.mark:
		run.shots.unmark(one.mark)
		one.mark = null


# --- some come for him -----------------------------------------------------------

func _run_pack(him: Vector3) -> void:
	if pack.is_empty():
		if _next_pack <= 0.0 and run.wave >= tuning.pack_wave:
			_next_pack = 2.0
			send_pack(him)
		return
	if _pack_left <= 0.0:
		_free(pack)
		return
	var k: int = 0
	for slot: int in pack.keys():
		if not swarm.is_enemy_alive(slot) or swarm.get_enemy_serial(slot) != pack[slot]:
			pack.erase(slot)
		elif _flat(swarm.get_enemy_position(slot), him) < tuning.sees:
			# There: it is one of those round him now.
			_free_one(slot, pack[slot])
			pack.erase(slot)
		else:
			swarm.set_enemy_goal(slot, _beside(him, swarm.get_enemy_position(slot), k))
			k += 1


## The nearest runners that see him turn round, if there are enough of them.
func send_pack(him: Vector3) -> bool:
	var list: Array[Dictionary] = []
	for slot in swarm.indices_in_radius(him, tuning.pack_far):
		if swarm.get_enemy_type(slot) != run.runner or _is_busy(slot) or swarm.get_enemy_stagger_time(slot) > 0.0:
			continue
		var at: Vector3 = swarm.get_enemy_position(slot)
		if _flat(at, him) > tuning.pack_near and swarm.has_line_of_sight(at + Vector3.UP, him + Vector3.UP):
			list.append({"slot": slot, "off": _flat(at, him)})
	if list.size() < tuning.pack_least:
		return false
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.off < b.off)
	for one in list.slice(0, tuning.pack_most):
		pack[one.slot] = swarm.get_enemy_serial(one.slot)
	_pack_left = tuning.pack_seconds
	_next_pack = tuning.pack_every * pow(tuning.jump_quicker, maxi(run.answer.steps, 0))
	packs += 1
	run.sounds.play(&"crouches", swarm.get_enemy_position(list[0].slot), 1.0, 1.15)
	_tell(&"pack")
	turned_on_him.emit(pack.size())
	run.story.talk.remark(KitTalk.TURNED, packs >= tuning.says_packs)
	return true


func _beside(him: Vector3, at: Vector3, k: int) -> Vector3:
	var way: Vector3 = Vector3(him.x - at.x, 0.0, him.z - at.z).normalized()
	var by: float = (0.5 + floorf(k / 2.0)) * tuning.pack_apart * (1.0 if k % 2 == 0 else -1.0)
	return him + Vector3(-way.z, 0.0, way.x) * by


# --- who is who ------------------------------------------------------------------

## A walker or a runner, there or not.
func _is_common(slot: int) -> bool:
	var type: SwarmType = swarm.get_enemy_type(slot)
	return type != null and (type == run.walker or type == run.runner or type.id == KitStory.NOT_THERE)


func _is_busy(slot: int) -> bool:
	return ones.any(func(one: One) -> bool: return one.slot == slot and one.serial == swarm.get_enemy_serial(slot))


func _is_there(one: One) -> bool:
	return one.slot >= 0 and swarm.is_enemy_alive(one.slot) and swarm.get_enemy_serial(one.slot) == one.serial


func _free(list: Dictionary[int, int]) -> void:
	for slot in list:
		_free_one(slot, list[slot])
	list.clear()


func _free_one(slot: int, serial: int) -> void:
	if swarm.is_enemy_alive(slot) and swarm.get_enemy_serial(slot) == serial and not _is_busy(slot):
		swarm.clear_enemy_goal(slot)


## Not together with the card that tells him what a ring is.
func _tell(what: StringName) -> void:
	if run.practice.on or (what == &"jump" and jumps < 2):
		return
	if Meta.state().know_kit_hint(HINTS[what]):
		run.warn(KitText.of_well(KitText.MINDS[what], run.layout))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
