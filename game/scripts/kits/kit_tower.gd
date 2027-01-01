class_name KitTower
extends Structure
## A tower Earthshaper raises on a seam (P2-41). A thrower lobs stone, a
## hammer pounds the ground round it, a bell slows whoever is near. Told to, it
## gets up, walks somewhere else and sits down again.

var run: KitRun
var def: KitTowerTuning
## Raised by his own hand (Kit.art), or 0.
var art: int = 0
var sort: StringName = &""
var seam: KitSeam
var body: StaticBody3D
## Its stones make them ill for this long yet.
var foul_left: float = 0.0
## Walking: where to.
var going: bool = false
var to: Vector3 = Vector3.ZERO

var _cool: float = 0.8
var _up: float = 0.0
var _look: Node3D
var _head: Node3D
## How bright it is: more than 1 while a press would take it (EarthKit).
var meant: float = 1.0
var _flash: float = 0.0
var _act_glow: float = 0.0
var _walked: float = 0.0
var _trod: Dictionary[int, float] = {}
var _material: ShaderMaterial
var _base: Color
var _shape: CollisionShape3D
var _clock: float = 0.0


func _init() -> void:
	kind = &"kit_tower"
	lifetime_left = INF


func _ready() -> void:
	body = StaticBody3D.new()
	_shape = CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = def.radius
	post.height = def.height
	_shape.shape = post
	_shape.position.y = def.height * 0.5
	body.add_child(_shape)
	add_child(body)
	var color: Color = KitLook.kit_color(&"earth")
	_base = color * 0.55
	_material = KitLook.stone(color, KitLook.PALETTE.color(&"bone"), 0.55)
	_material.set_shader_parameter("raised_by_him", def.height)
	_material.set_shader_parameter("shows_through", true)
	_look = Node3D.new()
	add_child(_look)
	_look.add_child(KitLook.part(KitLook.post(def.radius * 0.8, def.radius, def.height * 0.75, 6), _material, Vector3.UP * def.height * 0.375))
	_head = Node3D.new()
	_head.position.y = def.height * 0.85
	_look.add_child(_head)
	match sort:
		&"thrower":
			_head.add_child(KitLook.part(KitLook.post(0.1, def.radius, def.height * 0.35, 4), _material))
		&"hammer":
			_head.add_child(KitLook.part(KitLook.box(Vector3(def.radius * 2.1, def.height * 0.32, def.radius * 1.5)), _material))
		_:
			_head.add_child(KitLook.part(KitLook.post(def.radius * 1.3, def.radius * 0.5, def.height * 0.3, 10), _material))
	_look.scale.y = 0.02


func take_damage(amount: float) -> void:
	_flash = 1.0
	super.take_damage(amount)


func crumble(by_swarm: bool) -> void:
	if not _gone and run and run.chunks:
		if by_swarm:
			var how: KitChunksTuning = KitChunks.tuning
			var pushed: Vector3 = run.pushed_by(global_position, def.radius + 2.0)
			run.chunks.apart(_look.get_child(0), how.tower_into, &"earth", pushed, 0.7)
			run.chunks.apart(_head.get_child(0), how.head_into, &"earth", pushed, 0.8)
		else:
			run.chunks.sink(_look, def.height * 1.2)
	super.crumble(by_swarm)


func mend(amount: float) -> void:
	hp = minf(max_hp, hp + amount)


## Up on its feet and off to there.
func walk_to(at: Vector3) -> bool:
	if going:
		return false
	going = true
	to = run.within_map(at, 1.5)
	_walked = 0.0
	if seam:
		seam.tower = null
		seam = null
	_shape.disabled = true
	run.sounds.play(&"tower_walk", global_position)
	run.fx.puff(global_position + Vector3.UP * 0.3, 16, KitLook.kit_color(&"earth"), 5.0)
	return true


func _act(delta: float) -> void:
	swarm.set_striker(Kit.STRIKERS[&"earth"])
	swarm.set_art(art)
	_clock += delta
	_cool -= delta
	foul_left = maxf(0.0, foul_left - delta)
	var was: StringName = run.worth.doing
	if going:
		run.earth().counts_as(EarthKit.WALK)
		_walk(delta)
		run.worth.doing = was
		return
	_up = minf(1.0, _up + delta * 3.0)
	if _cool > 0.0 or _up < 1.0:
		return
	if run.earth().has_way(KitKnack.KEEP):
		run.earth().counts_as(KitKnack.KEEP)
	match sort:
		&"thrower":
			_throw()
		&"hammer":
			_pound()
		_:
			_toll()
	run.worth.doing = was


func _power() -> float:
	return run.earth().power()


func _throw() -> void:
	var at: Vector3 = global_position
	var best: int = -1
	var most: float = 0.0
	var slots: PackedInt32Array = swarm.indices_in_radius(at, def.reach)
	for k in range(0, slots.size(), maxi(1, slots.size() / 14)):
		var spot: Vector3 = swarm.get_enemy_position(slots[k])
		var off: float = spot.distance_to(at)
		if off < 3.0:
			continue
		var worth: float = 20.0 - off * 0.3 + swarm.query_count_in_radius(spot, def.width) * 6.0
		if worth > most:
			most = worth
			best = slots[k]
	var from: Vector3 = at + Vector3.UP * (def.height + 0.4)
	var target: Vector3
	if best >= 0:
		var there: Vector3 = swarm.get_enemy_position(best)
		var seconds: float = KitShots.lob(from, there)[1]
		target = there + swarm.get_enemy_velocity(best) * seconds
	else:
		var stone: KitFoeStone = run.foe_stone_near(at, def.reach)
		if stone == null:
			return
		target = stone.global_position + (at - stone.global_position).normalized() * stone.radius
	_cool = def.interval
	_act_glow = 1.0
	_head.rotation.y = KitTaln.bearing_of(target - at)
	var foul: bool = foul_left > 0.0
	# A keep throws three at once, two of them beside the first.
	var beside: Vector3 = (target - at).normalized().rotated(Vector3.UP, PI * 0.5) * def.width * 1.5
	for i: int in ([0, -1, 1] if run.earth().has_way(KitKnack.KEEP) else [0]):
		run.throw_ours(&"spores" if foul else &"tower", from, target + beside * i, def.width, def.damage * _power(), 6.0,
				run.earth().tuning.tower_stone_mult, KitLook.kit_color(&"earth"), foul)
	run.sounds.play(&"cannon", at)


func _pound() -> void:
	var at: Vector3 = global_position
	var stones: Array[KitFoeStone] = run.foe_stones_within(at, def.reach)
	if swarm.query_count_in_radius(at, def.reach) == 0 and stones.is_empty():
		return
	_cool = def.interval
	_act_glow = 1.0
	swarm.blast(at, def.width, def.damage * _power(), Damage.Type.KINETIC, 9.0, 6.0, 3.0)
	for stone in stones:
		stone.hurt(def.damage * run.earth().tuning.tower_stone_mult * _power(), at)
	run.fx.ring(at, def.width, KitLook.kit_color(&"earth"), 0.3)
	run.sounds.play(&"pound", at)


func _toll() -> void:
	var at: Vector3 = global_position
	var slots: PackedInt32Array = swarm.indices_in_radius(at, def.reach)
	if slots.is_empty():
		return
	_cool = def.interval
	_act_glow = 1.0
	for slot: int in slots:
		swarm.slow_enemy(slot, def.slow, def.slow_seconds)
	run.fx.ring(at, def.reach, KitLook.PALETTE.color(&"honor"), 0.5)
	run.sounds.play(&"toll", at)


func _walk(delta: float) -> void:
	_walked += delta
	if _walked < 0.45:
		return
	var way: Vector3 = Vector3(to.x - global_position.x, 0.0, to.z - global_position.z)
	if way.length() < 0.3 or _walked > 25.0:
		_sit()
		return
	var tuning: KitEarthTuning = run.earth().tuning
	var by: Vector3 = way.normalized() * minf(tuning.walk_speed * delta, way.length())
	global_position = run.slide(global_position, by, def.radius * 0.8)
	_head.rotation.y = KitTaln.bearing_of(way)
	for slot: int in swarm.indices_in_radius(global_position, def.radius + 0.3):
		if _clock - _trod.get(slot, -9.0) < 0.8:
			continue
		_trod[slot] = _clock
		var out: Vector3 = (swarm.get_enemy_position(slot) - global_position).normalized()
		swarm.strike(slot, tuning.tread_damage * _power(), Damage.Type.KINETIC, out * 11.0)
		swarm.lift_enemy(slot, 6.0)


func _sit() -> void:
	going = false
	_shape.disabled = false
	_cool = 0.6
	global_position.y = 0.0
	var tuning: KitEarthTuning = run.earth().tuning
	swarm.blast(global_position, def.radius + 2.0, tuning.sit_damage * _power(), Damage.Type.KINETIC, 11.0, 7.0, 3.0)
	run.fx.ring(global_position, def.radius + 2.0, KitLook.kit_color(&"earth"), 0.3)
	run.sounds.play(&"slam", global_position, 0.7)
	run.shake(0.2)
	var near: KitSeam = run.seam_near(global_position, 1.6)
	if near and near.kind == sort:
		near.tower = self
		seam = near


func _process(delta: float) -> void:
	_look.scale.y = maxf(_up, 0.02)
	_flash = maxf(0.0, _flash - delta * 6.0)
	_act_glow = maxf(0.0, _act_glow - delta * 3.0)
	_head.scale = Vector3.ONE * (1.0 + _act_glow * 0.25)
	_look.rotation.z = sin(_walked * 9.0) * 0.08 if going else 0.0
	_look.position.y = absf(sin(_walked * 9.0)) * 0.3 if going else 0.0
	var worn: Color = _base * lerpf(0.45, 1.0, hp / maxf(max_hp, 0.01)) * meant
	if foul_left > 0.0:
		worn = worn.lerp(KitLook.kit_color(&"plague") * 0.6, 0.6)
	_material.set_shader_parameter("base", worn.lerp(Color.WHITE, _flash * 0.5))
