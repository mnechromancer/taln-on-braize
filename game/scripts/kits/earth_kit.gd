class_name EarthKit
extends Kit
## Earthshaper on the four-kit run (P2-41, spec v1.54): the ground is his. He
## raises walls and towers out of it for stone, and what they break of his gets
## up and fights.
##
## Left: spikes, a short row of stone in front of him. Right: a wall; tapped,
## across the way he looks; held, along the line he looks over. It works from
## under the map too. Q: the tower a lit seam gives. E: the wall he faces
## slides until it meets stone. R, held: a tower gets up and walks.

## The swarm broke a tower of his, there.
signal tower_broke(at: Vector3)
signal tower_raised(tower: KitTower)

const TOWER := &"tower"
const PUSH := &"push"
const WALK := &"walk"
const TOWERS: Dictionary[StringName, KitTowerTuning] = {
	&"thrower": preload("res://data/tuning/kits/towers/thrower.tres"),
	&"hammer": preload("res://data/tuning/kits/towers/hammer.tres"),
	&"bell": preload("res://data/tuning/kits/towers/bell.tres"),
}
const WARDEN: KitUnitTuning = preload("res://data/tuning/kits/units/warden.tres")

@export var tuning: KitEarthTuning = preload("res://data/tuning/kits/kit_earth_tuning.tres")

var stone: float = 0.0
var walls: Array[KitWall] = []
var blocks_raised: int = 0
var crushed: int = 0

var _spikes_left: float = 0.0
## Towers of his that they broke in this run.
var _fell: int = 0
## Where the line starts while the right button is down.
var _from: Variant = null
var _moves: KitTower
## What stands out because a press would take it.
var _meant: Array[Node3D] = []
var _auto_left: float = 0.0
var _look_left: float = 0.0
## His towers as keeps (KitKnack.KEEP), made once.
var _keeps: Dictionary[StringName, KitTowerTuning] = {}


func _set_up() -> void:
	id = &"earth"
	order = [PUSH, WALK]
	keys = {TOWER: &"q", PUSH: &"e", WALK: &"r"}
	# Walls alone hurt nobody.
	from_the_start = [TOWER]
	taln.rose.connect(_on_rose)
	swarm.enemy_died.connect(_on_enemy_died)
	for fortress in run.outposts:
		fortress.loosened.connect(_on_loosened.bind(fortress))
	run.pillars.landed.connect(func(_from: Vector3, to: Vector3, _hits: int) -> void: _pick_up(tuning.stone_per_pillar, to + Vector3.UP))


func _reset() -> void:
	stone = tuning.stone_start
	walls.clear()
	_from = null
	_moves = null
	blocks_raised = 0
	crushed = 0


func _on_enemy_died(type_id: StringName, _at: Vector3, rewarded: bool) -> void:
	if owned and rewarded and type_id != KitStory.NOT_THERE:
		stone = minf(tuning.stone_most, stone + (tuning.stone_per_big if run.is_big(type_id) else tuning.stone_per_kill))


## What breaks off a Fortress is stone for him, whichever kit he has in hand.
func _on_loosened(fortress: KitFoeStone) -> void:
	_pick_up(tuning.stone_per_ninth, fortress.middle())


## There was some in what he left here (KitRemains).
func find_stone(much: float, at: Vector3) -> void:
	_pick_up(much, at)


## Stone that has come down somewhere: so much of it is his for walls.
func _pick_up(much: float, at: Vector3) -> void:
	if owned and much > 0.0:
		stone = minf(tuning.stone_most, stone + much)
		run.pop(KitText.MORE_STONE % roundi(much), at)


# --- his buttons -----------------------------------------------------------------

func press(button: StringName) -> void:
	match button:
		RIGHT:
			_from = _aim()
		TOWER:
			_raise_tower()
		PUSH:
			if is_ready(PUSH) and not push_wall(run.hands.look_flat(), true):
				run.say(KitText.NO_WALL)
		WALK:
			if knows(WALK):
				_moves = _tower_near(_aim(), tuning.walk_find)
				if _moves == null:
					run.say(KitText.NO_TOWER)


func release(button: StringName) -> void:
	match button:
		RIGHT:
			if _from != null:
				var places: Array[Vector3] = _planned()
				var stands: KitWall = _to_mend(places)
				var old: KitRemains.Thing = null if stands else _to_raise_again()
				_from = null
				run.fx.hide_places()
				art = arts[RIGHT]
				if stands:
					mend_wall(stands)
				elif old:
					raise_again(old)
				elif stone < 1.0:
					run.say(KitText.NO_STONE % 1)
				elif raise_wall(places) == null:
					run.say(KitText.NO_ROOM)
				else:
					used.emit(RIGHT, false)
				art = 0
		WALK:
			if _moves and is_instance_valid(_moves) and _moves.walk_to(_aim()):
				used.emit(WALK, false)
			_moves = null
			run.fx.hide_places()


func lacks(ability: StringName) -> String:
	match ability:
		RIGHT:
			return KitText.NO_STONE % 1 if stone < 1.0 else ""
		TOWER:
			var seam: KitSeam = _seam_he_means()
			return KitText.NO_SEAM if seam == null else KitText.NO_STONE % TOWERS[seam.kind].cost if stone < TOWERS[seam.kind].cost else ""
		PUSH:
			return KitText.NOT_NOW if taln.state == KitTaln.State.UNDER else KitText.NO_WALL if _wall_to_push(run.hands.look_flat(), true) == null else ""
		WALK:
			return KitText.NO_TOWER if _moves == null and _tower_near(_aim(), tuning.walk_find) == null else ""
	return ""


## Pressed again while one of his walls slides (KitKnack.BURST).
func again(ability: StringName) -> bool:
	if ability != PUSH or not has_way(KitKnack.BURST):
		return false
	for wall in walls:
		if wall.is_going() and wall.art != 0:
			burst_wall(wall)
			return true
	return false


## It flies apart where it is.
func burst_wall(wall: KitWall) -> void:
	var how: KitKnackTuning = KitKnack.tuning
	var at: Vector3 = wall.middle()
	var going: Vector3 = wall.going
	var hits: int = 0
	var met: Dictionary[KitFoeStone, bool] = {}
	art = arts[KitKnack.BURST]
	var was: StringName = counts_as(KitKnack.BURST)
	for block: KitBlock in wall.blocks.duplicate():
		if not is_instance_valid(block):
			continue
		var here: Vector3 = block.global_position
		hits += swarm.blast(here, how.burst_radius, how.burst_damage * power(), Damage.Type.KINETIC, how.burst_push, how.burst_lift, 2.0)
		for foe: KitFoeStone in run.foe_stones_within(here, how.burst_radius):
			if not met.has(foe):
				met[foe] = true
				foe.hurt(how.burst_damage * wall.blocks.size() * power(), here)
		run.fx.puff(here + Vector3.UP, 16, KitLook.PALETTE.color(&"bone"), 11.0, 0.3)
	run.worth.doing = was
	art = 0
	run.fx.ring(at, how.burst_radius + 2.0, color(), 0.35)
	wall.flies = going
	wall.left = 0.0
	for block: KitBlock in wall.blocks.duplicate():
		if is_instance_valid(block):
			block.take_damage(9999.0)
	run.shake(0.5)
	run.sounds.play(&"shatter", at)
	run.feel.blow(&"spikes", hits, 0)
	did.emit(KitKnack.BURST)


func let_go() -> void:
	_from = null
	_moves = null
	if run:
		run.fx.hide_places()


func _aim() -> Vector3:
	var far: float = tuning.wall_range
	if camera.view != KitCamera.View.BEHIND:
		far = tuning.wall_range_under
	return run.within_map(camera.ground_point(far), 0.8)


func _in_hand(_delta: float) -> void:
	if run.hands.held(LEFT):
		spikes()


func shows() -> void:
	if _from != null:
		var places: Array[Vector3] = _planned()
		var stands: KitWall = _to_mend(places)
		if stands:
			places.clear()
			for block: KitBlock in stands.blocks:
				places.append(block.global_position)
		var old: KitRemains.Thing = null if stands else _to_raise_again()
		if old:
			places = old.places
		run.fx.show_places(places if stands or old else places.slice(0, int(stone)), tuning.block_radius, color())
	elif _moves and is_instance_valid(_moves):
		run.fx.show_places([_aim()] as Array[Vector3], _moves.def.radius, color())


# --- spikes ----------------------------------------------------------------------

func spikes() -> bool:
	if _spikes_left > 0.0 or not taln.is_up():
		return false
	_spikes_left = tuning.spikes_interval / (1.0 + 0.1 * step)
	var look: Vector3 = run.hands.look_flat()
	var middle: Vector3 = taln.global_position + look * (tuning.spikes_length * 0.5 + 0.4)
	middle.y = 0.0
	var hits: int = 0
	var down: int = 0
	var where: Array[Vector3] = []
	art = arts[LEFT]
	for slot: int in swarm.indices_in_box(middle, look, tuning.spikes_width * 0.5, tuning.spikes_length * 0.5):
		down += int(swarm.strike(slot, tuning.spikes_damage * power(), Damage.Type.KINETIC, look * 4.0))
		hits += 1
		where.append(run.hits.on_body(slot, Vector3.UP * 0.9, look))
		swarm.lift_enemy(slot, tuning.spikes_lift)
	art = 0
	var foe: KitFoeStone = run.foe_stone_near(middle, tuning.spikes_length * 0.5)
	if foe:
		foe.hurt(tuning.spikes_stone * power(), middle)
	# The row goes away from him, so he stands before most of it. Left and right by
	# turns, as wide as what it strikes, and he sees it at both of his sides.
	var many: int = 8 if KitHits.tuning.on else 4
	var aside: Vector3 = Vector3(-look.z, 0.0, look.x) * tuning.spikes_width * (0.45 if KitHits.tuning.on else 0.0)
	for i in many:
		var foot: Vector3 = taln.global_position + look * (1.3 + i * tuning.spikes_length / many) + aside * (1.0 if i % 2 else -1.0)
		run.fx.spike(foot, color(), i * 0.16 / many)
		run.hits.breaks(foot, i * 0.16 / many)
	run.hits.strikes_all(&"spikes", where, look, color())
	run.sounds.play(&"spikes", middle)
	run.feel.blow(&"spikes", hits + int(foe != null), down)
	used.emit(LEFT, false)
	return true


# --- walls -----------------------------------------------------------------------

## The places a line of blocks would take.
func line(a: Vector3, b: Vector3) -> Array[Vector3]:
	var dir := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var n: int = clampi(int(dir.length() / tuning.block_gap) + 1, 1, tuning.wall_most)
	dir = dir.normalized()
	var out: Array[Vector3] = []
	for i in n:
		var at: Vector3 = a + dir * i * tuning.block_gap
		at.y = 0.0
		if run.on_map(at, 0.5) and not run.is_stone_at(at, 0.6):
			out.append(at)
	return out


func across(at: Vector3, bearing: float, n: int) -> Array[Vector3]:
	var right := Vector3(cos(bearing), 0.0, -sin(bearing))
	var wide: float = (n - 1) * tuning.block_gap * 0.5
	return line(at - right * wide, at + right * (wide + 0.1))


func _planned() -> Array[Vector3]:
	var at: Vector3 = _aim()
	if _from != null and (_from as Vector3).distance_to(at) > 2.0:
		return line(_from, at)
	return across(at, camera.yaw, tuning.wall_blocks)


## each: how much stone one of its blocks costs.
func raise_wall(places: Array[Vector3], each: float = 1.0) -> KitWall:
	var n: int = mini(places.size(), int(stone / each))
	if n <= 0 or not taln.is_up():
		return null
	stone -= n * each
	blocks_raised += n
	run.shake(0.15)
	return build(places.slice(0, n))


## The same without his stone or his hand: people have built it (KitCycle).
func build(places: Array[Vector3]) -> KitWall:
	var n: int = places.size()
	if n == 0:
		return null
	var wall := KitWall.new()
	wall.run = run
	wall.tuning = tuning
	var along: Vector3 = places[n - 1] - places[0] if n > 1 else KitTaln.way(camera.yaw + PI * 0.5)
	wall.facing = KitTaln.bearing_of(along) + PI * 0.5
	for i in n:
		var block := KitBlock.new()
		block.wall = wall
		block.body_radius = tuning.block_radius
		block.height = tuning.block_height
		block.max_hp = tuning.block_hp * power()
		block.rotation.y = wall.facing
		run.structures().add(block, places[i], 0)
		block.crumbled.connect(_on_block_gone.bind(wall))
		wall.blocks.append(block)
		swarm.blast(places[i], tuning.block_radius + 0.3, tuning.raise_damage * power(), Damage.Type.KINETIC, 9.0, tuning.raise_lift, 1.5)
		run.fx.puff(places[i] + Vector3.UP * 0.2, 4, KitLook.PALETTE.color(&"bone"), 4.0)
	walls.append(wall)
	run.hits.rises(places)
	run.sounds.play(&"wall", wall.middle())
	return wall


## The wall of his he looks at: its foot, or a stone of it before the ground beyond.
func _wall_he_means() -> KitWall:
	for at: Vector3 in [camera.aim_point(tuning.wall_range if camera.view == KitCamera.View.BEHIND else tuning.wall_range_under), _aim()] as Array[Vector3]:
		for wall: KitWall in walls:
			if wall.is_going():
				continue
			for block: KitBlock in wall.blocks:
				if is_instance_valid(block) and Vector2(block.global_position.x - at.x, block.global_position.z - at.z).length() < tuning.mend_find:
					return wall
	return null


## A wall he left here on an earlier run, if a tap is for that.
func _to_raise_again() -> KitRemains.Thing:
	if _from != null and (_from as Vector3).distance_to(_aim()) > 2.0:
		return null
	for at: Vector3 in [camera.aim_point(tuning.wall_range if camera.view == KitCamera.View.BEHIND else tuning.wall_range_under), _aim()] as Array[Vector3]:
		var old: KitRemains.Thing = run.remains.wall_at(at)
		if old:
			return old
	return null


## It comes up where it stood, whole.
func raise_again(old: KitRemains.Thing) -> bool:
	var cost: int = run.remains.cost_of(old)
	if stone < cost:
		run.say(KitText.NO_STONE % cost)
		return false
	var wall: KitWall = raise_wall(old.places, float(cost) / old.places.size())
	if wall == null:
		return false
	run.remains.take_wall(old)
	used.emit(RIGHT, false)
	return true


## A tap on a worn wall of his is for that one, and so is one where nothing
## else fits. Drawing a line is always for a new wall.
func _to_mend(places: Array[Vector3]) -> KitWall:
	if _from != null and (_from as Vector3).distance_to(_aim()) > 2.0:
		return null
	var stands: KitWall = _wall_he_means()
	return stands if stands and (places.is_empty() or stands.missing() >= tuning.mend_from) else null


## It gets back what they broke off it, for as much stone as is missing. From
## then on it is his, if the kit had raised it by itself.
func mend_wall(wall: KitWall) -> bool:
	wall.is_auto = false
	var worn: Array[KitBlock] = wall.worn()
	if worn.is_empty():
		run.say(KitText.WALL_WHOLE)
		return false
	var mended: int = 0
	for block: KitBlock in worn:
		var needs: float = 1.0 - block.hp / block.max_hp
		if stone < needs:
			break
		stone -= needs
		block.mend(block.max_hp)
		mended += 1
		run.fx.puff(block.global_position + Vector3.UP * block.height * 0.6, 4, KitLook.PALETTE.color(&"bone"), 3.0)
	if mended == 0:
		run.say(KitText.NO_STONE % 1)
		return false
	run.sounds.play(&"wall", wall.middle())
	used.emit(RIGHT, false)
	return true


func _on_block_gone(structure: Structure, by_swarm: bool, wall: KitWall) -> void:
	wall.blocks.erase(structure)
	if not by_swarm:
		return
	run.fx.puff(structure.global_position + Vector3.UP, 10, color(), 6.0)
	run.sounds.play(&"chunk", structure.global_position)
	if has_way(KitKnack.RUBBLE):
		_falls_on_them(structure.global_position)
	_get_up(structure.global_position)


## What they broke comes down on them (KitKnack.RUBBLE).
func _falls_on_them(at: Vector3) -> void:
	var how: KitKnackTuning = KitKnack.tuning
	var was: StringName = counts_as(KitKnack.RUBBLE)
	var hits: int = swarm.blast(at, how.rubble_radius, how.rubble_damage * power(), Damage.Type.KINETIC, how.rubble_push, how.rubble_lift, 2.5)
	run.worth.doing = was
	if hits >= how.worth_a_word:
		did.emit(KitKnack.RUBBLE)
	run.fx.ring(at, how.rubble_radius, color(), 0.3)
	run.fx.puff(at + Vector3.UP * 0.6, 14, KitLook.PALETTE.color(&"bone"), 8.0, 0.3)


## A stone of what they broke gets up and fights.
func _get_up(at: Vector3) -> void:
	if run.structures().count(&"kit_warden") >= tuning.wardens_most:
		return
	run.add_unit(&"warden", WARDEN, at, 22.0).face = randf() * TAU


## he_aims: it is his own press, so the one under his mark counts from farther off.
func push_wall(look: Vector3, he_aims: bool = false) -> bool:
	if taln.state == KitTaln.State.UNDER:
		run.say(KitText.NOT_NOW)
		return true
	var best: KitWall = _wall_to_push(look, he_aims)
	if best == null:
		return false
	# Straight ahead of the wall, if that is nearly where he looks.
	var normal: Vector3 = KitTaln.way(best.facing)
	if normal.dot(look) < 0.0:
		normal = -normal
	var way: Vector3 = normal if normal.angle_to(look) < 0.7 else look
	best.push(way, tuning.push_speed, tuning.push_far, arts[PUSH] if he_aims else 0)
	cool(PUSH, tuning.push_cooldown)
	run.sounds.play(&"push", best.middle())
	run.shake(0.2)
	used.emit(PUSH, false)
	return true


func _wall_to_push(look: Vector3, he_aims: bool) -> KitWall:
	var me: Vector3 = taln.global_position
	var best: KitWall = _wall_he_means() if he_aims else null
	if best and best.blocks.any(func(block: KitBlock) -> bool: return is_instance_valid(block) and block.global_position.distance_to(me) < tuning.push_look):
		return best
	best = null
	var near_by: float = tuning.push_find
	for wall in walls:
		if wall.is_going():
			continue
		for block in wall.blocks:
			var to: Vector3 = block.global_position - me
			to.y = 0.0
			if to.length() < near_by and to.dot(look) > to.length() * 0.55:
				near_by = to.length()
				best = wall
	return best


# --- towers ----------------------------------------------------------------------

func _raise_tower() -> void:
	if not knows(TOWER) or not taln.is_up():
		return
	if not lacks(TOWER).is_empty():
		run.say(lacks(TOWER))
	else:
		art = arts[TOWER]
		var up: KitTower = raise_tower(_seam_he_means())
		art = 0
		if up:
			used.emit(TOWER, false)


## The one he looks at, or the one he stands on.
func _seam_he_means() -> KitSeam:
	var seam: KitSeam = run.seam_near(_aim(), tuning.tower_find)
	return seam if seam else run.seam_near(taln.global_position, tuning.tower_find)


## What he raises there: with the big one of this kit's tree it is higher, takes more and
## strikes farther and more often (KitKnack.KEEP).
func tower_of(kind: StringName) -> KitTowerTuning:
	if not has_way(KitKnack.KEEP):
		return TOWERS[kind]
	if not _keeps.has(kind):
		var how: KitKnackTuning = KitKnack.tuning
		var high: KitTowerTuning = TOWERS[kind].duplicate()
		high.hp *= how.keep_hp
		high.radius *= how.keep_wide
		high.height *= how.keep_high
		high.reach *= how.keep_reach
		high.width *= how.keep_width
		high.interval *= how.keep_interval
		high.damage *= how.keep_damage
		_keeps[kind] = high
	return _keeps[kind]


func raise_tower(seam: KitSeam) -> KitTower:
	var def: KitTowerTuning = tower_of(seam.kind)
	if not seam.is_open() or stone < def.cost:
		return null
	stone -= def.cost
	if has_way(KitKnack.KEEP):
		did.emit(KitKnack.KEEP)
	var tower := KitTower.new()
	tower.run = run
	tower.art = art
	tower.def = def
	tower.sort = seam.kind
	tower.seam = seam
	tower.body_radius = def.radius
	tower.pull_radius = def.radius + 1.6
	tower.max_hp = def.hp * power()
	var at: Vector3 = seam.global_position
	at.y = 0.0
	run.structures().add(tower, at, 0)
	tower.crumbled.connect(_on_tower_gone)
	seam.tower = tower
	swarm.blast(at, def.radius + 1.2, 6.0 * power(), Damage.Type.KINETIC, 10.0, 8.0, 2.0)
	run.fx.ring(at, 4.0, color(), 0.4)
	run.fx.puff(at + Vector3.UP * 0.4, 20, KitLook.PALETTE.color(&"bone"), 7.0)
	run.hits.rises([at] as Array[Vector3], def.radius + 0.6)
	run.sounds.play(&"tower", at)
	run.shake(0.25)
	# One that comes up under his feet takes him along.
	var off: Vector3 = taln.global_position - at
	if taln.in_reach() and not run.ride.is_on and Vector2(off.x, off.z).length() < def.radius + 1.0:
		taln.global_position = at + Vector3.UP * (def.height + 0.3)
		taln.reset_physics_interpolation()
		taln.launch(Vector3.UP * 5.0)
	tower_raised.emit(tower)
	return tower


func _on_tower_gone(structure: Structure, by_swarm: bool) -> void:
	var tower := structure as KitTower
	if tower.seam:
		tower.seam.tower = null
	if not by_swarm:
		return
	# Then he knows, and the small map and the sound are enough.
	_fell += 1
	if _fell <= tuning.fell_told:
		run.say(KitText.TOWER_FELL % run.from_him(tower.global_position))
	tower_broke.emit(tower.global_position)
	run.fx.puff(tower.global_position + Vector3.UP * 2.0, 30, color(), 9.0, 0.35)
	run.sounds.play(&"tower_fell", tower.global_position)
	for i in 3:
		_get_up(tower.global_position + Vector3(i - 1.0, 0.0, 0.5 * (i % 2)))


func _tower_near(at: Vector3, radius: float) -> KitTower:
	var best: KitTower
	for tower: KitTower in run.towers_near(at, radius):
		if not tower.going and (best == null or tower.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = tower
	return best


# --- every frame -----------------------------------------------------------------

func _tick(delta: float) -> void:
	_spikes_left = maxf(0.0, _spikes_left - delta)
	_point_out()
	if not owned:
		return
	stone = minf(tuning.stone_most, stone + tuning.stone_per_second * delta)
	for wall in walls:
		var was: int = wall.crushed
		wall.step(delta)
		crushed += maxi(0, wall.crushed - was)
	walls = walls.filter(func(w: KitWall) -> bool: return not w.blocks.is_empty())


## What a press would take now stands out: the wall he would push, the seam a tower
## would come up at, the tower that would get up (P2-122).
func _point_out() -> void:
	var now: Array[Node3D] = []
	if in_hand and taln.is_up() and taln.state != KitTaln.State.UNDER and _from == null:
		var wall: KitWall = _wall_to_push(run.hands.look_flat(), true) if is_ready(PUSH) else null
		if wall:
			now.assign(wall.blocks)
		if knows(WALK) and _moves == null:
			var tower: KitTower = _tower_near(_aim(), tuning.walk_find)
			if tower:
				now.append(tower)
		if knows(TOWER) and lacks(TOWER).is_empty():
			now.append(_seam_he_means())
	for one: Node3D in _meant:
		if is_instance_valid(one) and one not in now:
			one.set(&"meant", 1.0)
	for one: Node3D in now:
		if is_instance_valid(one):
			one.set(&"meant", tuning.meant_grow if one is KitSeam else tuning.meant_light)
	_meant = now


## He mends what stands near where he comes up, and chips stone.
func _on_rose(_hits: int) -> void:
	if not owned:
		return
	var at: Vector3 = taln.global_position
	for block: KitBlock in run.blocks_near(at, tuning.rise_mend_radius):
		block.mend(tuning.rise_mend_block)
	for tower: KitTower in run.towers_near(at, tuning.rise_mend_radius):
		tower.mend(tuning.rise_mend_tower)
	for foe: KitFoeStone in run.foe_stones_within(at, taln.body.rise_radius):
		foe.hurt(tuning.rise_stone * power(), at)
	if has_way(KitKnack.STONE):
		_up_with_stone(at)


## Spikes all round where he comes up (KitKnack.STONE).
func _up_with_stone(at: Vector3) -> void:
	var how: KitKnackTuning = KitKnack.tuning
	art = arts[KitKnack.STONE]
	var was: StringName = counts_as(KitKnack.STONE)
	var hits: int = swarm.blast(at, how.upstone_radius, how.upstone_damage * power(), Damage.Type.KINETIC, 4.0, how.upstone_lift, 2.0)
	run.worth.doing = was
	art = 0
	swarm.stagger_in_radius(at, how.upstone_radius, how.upstone_stagger)
	for foe: KitFoeStone in run.foe_stones_within(at, how.upstone_radius):
		foe.hurt(how.upstone_damage * power(), at)
	for i in how.upstone_spikes:
		var out: Vector3 = KitTaln.way(TAU * i / how.upstone_spikes)
		run.fx.spike(at + out * how.upstone_radius * 0.45, color(), 0.0)
		run.fx.spike(at + out * how.upstone_radius * 0.85, color(), 0.05)
	run.sounds.play(&"spikes", at)
	if hits > 0:
		did.emit(KitKnack.STONE)


# --- on its own ------------------------------------------------------------------

## A wall before the Well, or at his back beyond the camera: never where he
## looks, walks or lands. One that comes to stand in his way, or that nobody
## walks into any more, goes down again. And a tower on a seam he passes,
## never under him.
func help(delta: float) -> void:
	_auto_left -= delta
	_look_left -= delta
	if _look_left > 0.0:
		return
	_look_left = tuning.auto_look
	_clear_his_way(tuning.auto_look)
	var me: Vector3 = taln.global_position
	var sense: KitSense = run.sense
	if knows(TOWER) and taln.state == KitTaln.State.GROUND:
		for seam: KitSeam in run.seams_near(me, tuning.auto_seam):
			# Along the ground: he may stand on a Thunderclast's back.
			var off: float = Vector2(seam.global_position.x - me.x, seam.global_position.z - me.z).length()
			if not seam.is_open() or off <= 3.6 or (sense.shoots() and off < 9.0 and sense.in_lane(seam.global_position)):
				continue
			if raise_tower(seam):
				used.emit(TOWER, true)
				return
	if stone >= tuning.wall_blocks and _wall_in_its_lane(me):
		used.emit(RIGHT, true)
		return
	if _auto_left > 0.0 or walls.size() >= tuning.auto_walls or stone < tuning.wall_blocks + tuning.auto_keep:
		return
	if _wall_before(run.well_at(), tuning.auto_well_range, tuning.auto_well_off, false) \
			or _wall_before(me, tuning.auto_range, tuning.auto_back_off, true):
		_auto_left = tuning.auto_interval / (1.0 + 0.2 * step)
		used.emit(RIGHT, true)


func _clear_his_way(delta: float) -> void:
	var sense: KitSense = run.sense
	for wall: KitWall in walls.duplicate():
		if not wall.is_auto or wall.is_going() or wall.blocks.is_empty():
			continue
		wall.idle = 0.0 if not near(wall.middle(), tuning.auto_idle_range).is_empty() else wall.idle + delta
		var bars: bool = wall.blocks.any(func(block: KitBlock) -> bool:
			return sense.in_view(block.global_position) or sense.in_path(block.global_position, tuning.block_radius + 1.6))
		if bars or wall.idle > tuning.auto_idle:
			sink(wall)


## Down into the ground it came from, and some of its stone comes back.
func sink(wall: KitWall) -> void:
	stone = minf(tuning.stone_most, stone + wall.blocks.size() * tuning.auto_stone_back)
	run.sounds.play(&"sink", wall.middle())
	for block: KitBlock in wall.blocks.duplicate():
		run.fx.puff(block.global_position + Vector3.UP * 0.2, 4, KitLook.PALETTE.color(&"bone"), 3.0)
		block.crumble(false)
	walls.erase(wall)


func _wall_before(at: Vector3, radius: float, off: float, at_his_back: bool) -> bool:
	var slots: PackedInt32Array = near(at, radius)
	if slots.size() < tuning.auto_crowd or near(at, off).size() > 1:
		return false
	var sum := Vector3.ZERO
	for slot: int in slots:
		sum += swarm.get_enemy_position(slot)
	var way: Vector3 = sum / slots.size() - at
	way.y = 0.0
	way = way.normalized()
	if at_his_back and (way.dot(KitTaln.way(camera.yaw)) > 0.3 or taln.state != KitTaln.State.GROUND or taln.speed() > taln.body.move_speed + 1.0):
		return false
	return _raise_unless_in_his_way(across(at + way * (off - 0.5), KitTaln.bearing_of(way), tuning.wall_blocks))


## The Thunderclast has marked where he stands (KitHabit), and he isn't looking there.
func _wall_in_its_lane(at: Vector3) -> bool:
	var habit: KitHabit = run.habit
	if habit == null or not habit.is_set() or taln.state != KitTaln.State.GROUND or habit.clear_of(at, 0.0) == null \
			or walls.any(func(wall: KitWall) -> bool: return wall.is_auto and habit.clear_of(wall.middle(), 0.0) != null):
		return false
	var spot: Dictionary = habit.wall_for(at, tuning.auto_lane_off)
	return _raise_unless_in_his_way(across(spot.at, KitTaln.bearing_of(spot.way), tuning.wall_blocks))


## Not where he looks, aims, walks or lands.
func _raise_unless_in_his_way(places: Array[Vector3]) -> bool:
	var sense: KitSense = run.sense
	for place: Vector3 in places:
		if sense.in_view(place) or sense.in_lane(place) or sense.in_path(place, 12.0) or sense.he_lands_on(place, 2.0):
			return false
	var wall: KitWall = raise_wall(places)
	if wall:
		wall.is_auto = true
	return wall != null


func count_text() -> String:
	return KitText.STONE % int(stone)


func hint_text() -> String:
	var seam: KitSeam = run.seam_near(_aim(), tuning.tower_find) if knows(TOWER) else null
	if seam == null:
		var stands: KitWall = _wall_he_means()
		if stands and stands.missing() >= tuning.mend_from:
			return KitText.MEND % ceili(stands.missing())
		var old: KitRemains.Thing = _to_raise_again()
		return KitText.RAISE_AGAIN % run.remains.cost_of(old) if old else ""
	var cost: String = KitText.STONE % TOWERS[seam.kind].cost
	return "{q}   %s" % cost if run.story.has_rule(KitStation.Rule.NAMES) else "{q}   %s   %s" % [KitText.TOWER_NAMES[seam.kind], cost]
