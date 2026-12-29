class_name KitWall
extends RefCounted
## A row of blocks raised at once (P2-41). Pushed, it slides as one until it
## meets stone, and takes along or crushes whoever is in front of it.

var run: KitRun
var tuning: KitEarthTuning
var blocks: Array[KitBlock] = []
## The way each block faces across.
var facing: float = 0.0
## Sliding: which way, how fast, how far yet.
var going: Vector3 = Vector3.ZERO
var pace: float = 0.0
var left: float = 0.0
var crushed: int = 0
## Raised by the kit itself: it goes down again when it is in his way, or
## nobody has come near it for so long.
var is_auto: bool = false
var idle: float = 0.0
var _met: Dictionary[int, bool] = {}


func is_going() -> bool:
	return left > 0.0


func middle() -> Vector3:
	var sum := Vector3.ZERO
	for block in blocks:
		sum += block.global_position
	return sum / maxf(blocks.size(), 1.0)


## Blocks that aren't whole, the worst first.
func worn() -> Array[KitBlock]:
	var out: Array[KitBlock] = blocks.filter(func(b: KitBlock) -> bool: return is_instance_valid(b) and b.hp < b.max_hp - 0.5)
	out.sort_custom(func(a: KitBlock, b: KitBlock) -> bool: return a.hp < b.hp)
	return out


## How many whole blocks' worth of it they have broken off.
func missing() -> float:
	var sum: float = 0.0
	for block in worn():
		sum += 1.0 - block.hp / block.max_hp
	return sum


func push(dir: Vector3, speed: float, far: float) -> bool:
	if is_going() or blocks.is_empty():
		return false
	going = Vector3(dir.x, 0.0, dir.z).normalized()
	pace = speed
	left = far
	crushed = 0
	_met.clear()
	return true


## One physics frame of sliding.
func step(delta: float) -> void:
	blocks = blocks.filter(func(b: KitBlock) -> bool: return is_instance_valid(b) and not b._gone)
	if not is_going() or blocks.is_empty():
		return
	var swarm: SwarmServer = run.swarm()
	swarm.set_striker(Kit.STRIKERS[&"earth"])
	var by: float = minf(left, pace * delta)
	var stone: Object = null
	var edge: bool = false
	for block in blocks:
		var to: Vector3 = block.global_position + going * (by + 0.1)
		if not run.on_map(to, 0.6):
			edge = true
		var hit: Object = run.stone_touching(to + going * block.body_radius * 0.6, blocks)
		if hit:
			stone = hit
	var stops: bool = stone != null or edge
	if not stops:
		for block in blocks:
			block.global_position += going * by
	# Whoever is in front goes along, or is crushed if there is no way to go.
	for block in blocks:
		var reach: float = block.body_radius + 1.2
		for slot: int in swarm.indices_in_radius(block.global_position, reach):
			var type: SwarmType = swarm.get_enemy_type(slot)
			if type == null:
				continue
			var gap: Vector3 = swarm.get_enemy_position(slot) - block.global_position
			var ahead: float = gap.dot(going)
			var side: float = absf(gap.x * going.z - gap.z * going.x)
			if ahead < -0.4 or ahead > block.body_radius + type.radius + 0.25 or side > block.body_radius + type.radius * 0.8:
				continue
			if not _met.has(slot):
				_met[slot] = true
				swarm.stagger(slot, tuning.push_stagger)
				if swarm.strike(slot, tuning.push_damage * run.earth().power(), Damage.Type.KINETIC, Vector3.ZERO):
					continue
			var need: float = block.body_radius + type.radius + 0.05 - ahead
			var made: float = 1.0
			if need > 0.0:
				made = swarm.move_enemy(slot, going * need)
			if stops or made < 0.35:
				var big: bool = type.mass > run.tuning.big_mass
				if swarm.strike(slot, (tuning.crush_big if big else tuning.crush) * run.earth().power(), Damage.Type.KINETIC, Vector3.ZERO):
					crushed += 1
	left -= by
	if stops or left <= 0.01:
		_stop(stone, stops)


func _stop(stone: Object, hard: bool) -> void:
	left = 0.0
	if run.pillars.would_fall(stone, going * pace):
		run.pillars.strike(stone as KitStone, going, run.earth())
	var at: Vector3 = middle() + going
	run.wall_stopped(self, at, hard)
	if stone is KitFoeStone:
		(stone as KitFoeStone).hurt(tuning.push_stone_damage * blocks.size() * run.earth().power(), at)
		for block in blocks.duplicate():
			block.take_damage(9999.0)
	elif stone != null:
		for block in blocks.duplicate():
			block.take_damage(tuning.push_wear)
	else:
		var swarm: SwarmServer = run.swarm()
		for slot: int in _met:
			if swarm.is_enemy_alive(slot):
				swarm.strike(slot, 0.01, Damage.Type.KINETIC, going * 9.0)
