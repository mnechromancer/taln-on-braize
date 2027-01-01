class_name KitHits
extends Node3D
## What a blow of his own looks like (P2-175, spec v2.86): what he shoots flies as one line
## with something at its head, where it strikes there is light and what comes off flies on
## the way the blow went, a thorn is seen in whoever it struck, his fist leaves one crescent
## and his spikes break the ground, and the one his bolt has marked has a sign over it. It
## only shows. The kits say what they do; one that does it by itself shows less.

## As wide as this for each metre it is off, and light isn't drawn. At his hand sooner: with
## a wall behind him the eye stands right over his shoulder.
## Whose blow is which.
const WHOSE: Dictionary[StringName, StringName] = {&"fist": &"meteor", &"thorn": &"plague", &"thorn_full": &"plague", &"eye": &"plague", &"pop": &"plague", &"spores": &"plague",
	&"spikes": &"earth", &"bolt": &"summon"}
const IN_THE_EYE := 0.6
const AT_HIS_HAND := 0.2
const SHOTS := 12
const STARS := 28
const SPRAYS := 14
const STUCK := 14
const SLASHES := 2
const ZAGS := 36
const CLOUDS := 18
const ARC := 20
## Out over the body it is in, so that the card doesn't swallow it (metres nearer the eye).
const PULL := 0.5

static var tuning: KitHitsTuning = preload("res://data/tuning/kits/kit_hits_tuning.tres")


## Something on its way: where it is seen to begin (his hand as he holds it out), where it
## has got to.
class Shot:
	var from: Vector3
	var dir: Vector3
	var gone: float = 0.0
	## So far it is seen by now, a little behind what it struck.
	var seen: float = 0.0
	var speed: float = 0.0
	var kind: StringName
	var over: bool = true
	var left: float = 0.0
	## Nothing of it is seen nearer than this: he looks along it.
	var clear: float = 0.0
	var line: MeshInstance3D
	var head: MeshInstance3D

	## It is there by now, and goes on.
	func at(where: Vector3) -> void:
		gone = where.distance_to(from)
		if gone > 0.1:
			dir = (where - from) / gone

	func ends(where: Vector3) -> void:
		at(where)
		over = true


var run: KitRun
var _shots: Array[Shot] = []
var _next_shot: int = 0
## {node, look, left, all} each.
var _stars: Array[Dictionary] = []
## The pieces of his bolts: {node, look, left, all} each.
var _zags: Array[Dictionary] = []
var _next_zag: int = 0
var _next_star: int = 0
var _sprays: Array[CPUParticles3D] = []
var _clouds: Array[CPUParticles3D] = []
var _next_cloud: int = 0
var _next_spray: int = 0
## {node, slot, serial, at, left} each.
var _stuck: Array[Dictionary] = []
var _next_stuck: int = 0
## {node, look, since} each.
var _slashes: Array[Dictionary] = []
var _next_slash: int = 0
## Where the ground breaks soon: {at, left} each.
var _breaks: Array[Dictionary] = []
var _sign: MeshInstance3D
var _turn: int = 0
## Its own dice, never the run's.
var _dice := RandomNumberGenerator.new()


func _init(of: KitRun) -> void:
	name = "KitHits"
	run = of
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	for i in SHOTS:
		var shot := Shot.new()
		var look := ShaderMaterial.new()
		look.shader = preload("res://shaders/kit_streak.gdshader")
		look.render_priority = 1
		shot.line = _hidden(KitLook.part(KitLook.card(), look))
		shot.head = _hidden(KitLook.part(_dart(), KitLook.glow(Color.WHITE)))
		_shots.append(shot)
	for i in ZAGS:
		var look := ShaderMaterial.new()
		look.shader = preload("res://shaders/kit_streak.gdshader")
		look.render_priority = 1
		_zags.append({"node": _hidden(KitLook.part(KitLook.card(), look)), "look": look, "left": 0.0, "all": 1.0})
	for i in STARS:
		var look: ShaderMaterial = KitLook.bit_look(KitLook.Bit.HIT, Color.WHITE)
		look.set_shader_parameter("pull", PULL)
		_stars.append({"node": _hidden(KitLook.part(KitLook.card(), look)), "look": look, "left": 0.0, "all": 1.0})
	for i in SPRAYS:
		var spray: CPUParticles3D = run.fx._particles()
		spray.one_shot = true
		spray.explosiveness = 1.0
		spray.emission_sphere_radius = 0.1
		add_child(spray)
		_sprays.append(spray)
	var grows := Curve.new()
	grows.add_point(Vector2(0.0, 0.35))
	grows.add_point(Vector2(0.35, 1.0))
	grows.add_point(Vector2(1.0, 0.8))
	for i in CLOUDS:
		var cloud: CPUParticles3D = run.fx._particles()
		cloud.one_shot = true
		cloud.explosiveness = 0.9
		cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		cloud.scale_amount_curve = grows
		cloud.gravity = Vector3(0.0, -0.8, 0.0)
		cloud.damping_min = 2.5
		cloud.damping_max = 4.0
		cloud.spread = 50.0
		add_child(cloud)
		_clouds.append(cloud)
	var burr: ArrayMesh = burr_of()
	for i in STUCK:
		_stuck.append({"node": _hidden(KitLook.part(burr, KitLook.glow(KitLook.kit_color(&"plague")))), "slot": -1, "serial": 0, "at": Vector3.ZERO, "left": 0.0})
	for i in SLASHES:
		var look := ShaderMaterial.new()
		look.shader = preload("res://shaders/kit_slash.gdshader")
		look.render_priority = 1
		_slashes.append({"node": _hidden(KitLook.part(_crescent(), look)), "look": look, "since": INF})
	_sign = _hidden(KitLook.part(_arrow(), KitLook.glow(KitLook.kit_color(&"summon"))))


func _hidden(node: MeshInstance3D) -> MeshInstance3D:
	node.visible = false
	add_child(node)
	return node


## Everything that is still there goes, for a run that begins again.
func clear() -> void:
	for shot in _shots:
		shot.over = true
		shot.left = 0.0
	for list: Array[Dictionary] in [_stars, _zags, _stuck]:
		for one in list:
			one.left = 0.0
	for one in _slashes:
		one.since = INF
	_breaks.clear()


# --- what he shoots ---------------------------------------------------------------

## Where his hand is as he sends something off: out beside him, or nobody sees it go. Down
## the sight it is where it is.
func hand() -> Vector3:
	var look: Vector3 = KitTaln.way(run.camera().yaw)
	return run.taln().global_position + Vector3(-look.z, 0.0, look.x) * tuning.hand_beside + look * 0.45 + Vector3.UP * tuning.hand_high


## kind: a key of the tuning's wide. Null while this is off.
func shoots(kind: StringName, from: Vector3, dir: Vector3, speed: float, color: Color, by_itself: bool = false) -> Shot:
	if not tuning.on:
		return null
	var shot: Shot = _shots[_next_shot]
	_next_shot = (_next_shot + 1) % SHOTS
	shot.from = from
	shot.dir = dir
	shot.gone = 0.0
	shot.seen = 0.0
	shot.speed = speed
	shot.kind = kind
	shot.over = false
	shot.left = tuning.fades
	shot.clear = 0.0
	var look: ShaderMaterial = shot.line.material_override
	look.set_shader_parameter("color", color)
	look.set_shader_parameter("core", KitLook.core_of(color))
	var head: ShaderMaterial = shot.head.material_override
	head.set_shader_parameter("color", color)
	head.set_shader_parameter("core", KitLook.core_of(color))
	if not by_itself:
		_at_hand(from + dir * 0.2, color)
	return shot


## Light at his hand as it goes. Not where he looks past it with the sight: there it would
## stand before whoever he aims at.
func _at_hand(at: Vector3, color: Color) -> void:
	if not run.camera().sighted:
		_star(at, color, tuning.hand, tuning.star_seconds * 0.7, AT_HIS_HAND)


## One that is there at once: a bolt. He looks along it, so a straight one would be a dot
## to him: it goes from side to side on its way and has a few that branch off.
func bolt(from: Vector3, to: Vector3, color: Color) -> void:
	if not tuning.on:
		return
	_at_hand(from, color)
	var length: float = from.distance_to(to)
	if length < 0.2:
		return
	var dir: Vector3 = (to - from) / length
	var right: Vector3 = dir.cross(Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT).normalized()
	var over: Vector3 = right.cross(dir)
	var many: int = clampi(roundi(length / tuning.zag_every), 3, 9)
	var wide: float = tuning.wide.get(&"bolt", 0.1)
	var last: Vector3 = from
	for i in many:
		var share: float = (i + 1.0) / many
		var next: Vector3 = to
		if i < many - 1:
			var aside: float = tuning.zag * (1.0 if i % 2 == 0 else -1.0) * _dice.randf_range(0.5, 1.0)
			next = from.lerp(to, share) + right * aside + over * tuning.zag * _dice.randf_range(-0.7, 0.9)
			if i < tuning.forks:
				_zag(next, next + (dir + right * signf(aside) * _dice.randf_range(0.5, 1.1) + over * _dice.randf_range(-0.6, 0.8)).normalized() * tuning.fork_long, wide * 0.6, color)
		_zag(last, next, wide, color)
		last = next


func _zag(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	var one: Dictionary = _zags[_next_zag]
	_next_zag = (_next_zag + 1) % ZAGS
	var dir: Vector3 = from.direction_to(to)
	var up: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	# A little over its ends, or there is a gap at each corner.
	(one.node as MeshInstance3D).global_transform = Transform3D(Basis.looking_at(dir, up).scaled_local(Vector3(wide, wide, from.distance_to(to) + wide * 0.6)), (from + to) * 0.5)
	(one.node as MeshInstance3D).visible = true
	var look: ShaderMaterial = one.look
	look.set_shader_parameter("color", color)
	look.set_shader_parameter("core", KitLook.core_of(color))
	look.set_shader_parameter("left", 1.0)
	one.left = tuning.bolt_seconds
	one.all = tuning.bolt_seconds


func _show_zags(delta: float) -> void:
	for one in _zags:
		if one.left <= 0.0:
			(one.node as MeshInstance3D).visible = false
			continue
		one.left -= delta
		(one.node as MeshInstance3D).visible = one.left > 0.0
		(one.look as ShaderMaterial).set_shader_parameter("left", clampf(one.left / one.all * 1.4, 0.0, 1.0))


func _show_shots(delta: float) -> void:
	for shot in _shots:
		if shot.left <= 0.0:
			shot.line.visible = false
			shot.head.visible = false
			continue
		shot.seen = minf(shot.gone, shot.seen + shot.speed * delta)
		var there: bool = shot.over and shot.seen >= shot.gone
		if there:
			shot.left -= delta
		# What is behind it catches up once it has struck.
		var share: float = clampf(shot.left / tuning.fades, 0.0, 1.0)
		var back: float = maxf(shot.clear, shot.seen - tuning.tail * share)
		var length: float = shot.seen - back
		shot.line.visible = length > 0.1 and shot.left > 0.0
		shot.head.visible = not there and shot.seen > maxf(0.5, shot.clear)
		var up: Vector3 = Vector3.UP if absf(shot.dir.y) < 0.98 else Vector3.RIGHT
		var way: Basis = Basis.looking_at(shot.dir, up)
		if shot.line.visible:
			var wide: float = tuning.wide.get(shot.kind, 0.1)
			shot.line.global_transform = Transform3D(way.scaled_local(Vector3(wide, wide, length)), shot.from + shot.dir * (back + shot.seen) * 0.5)
			(shot.line.material_override as ShaderMaterial).set_shader_parameter("left", 0.35 + 0.65 * share)
		if shot.head.visible:
			shot.head.global_transform = Transform3D((way * Basis(Vector3.BACK, shot.seen * tuning.thorn_turns)).scaled_local(Vector3.ONE * tuning.thorn_long * (tuning.full_times if shot.kind == &"thorn_full" else 1.0)), shot.from + shot.dir * shot.seen)


# --- where it strikes ---------------------------------------------------------------

## what: a key of the tuning's stars. dir: the way the blow went. fell: they are down.
## So many times as much to see, for the steps that kit has (P2-183): what makes it hit
## harder is seen on everybody it strikes.
func grown(kit: Kit) -> float:
	return 1.0 + tuning.step_times * mini(kit.step, tuning.steps_most) if kit and tuning.on else 1.0


func strikes(what: StringName, at: Vector3, dir: Vector3, color: Color, fell: bool = false, by_itself: bool = false) -> void:
	if not tuning.on:
		return
	var times: float = (tuning.down_times if fell else 1.0) * (tuning.alone_times if by_itself else 1.0) * (grown(run.kit(WHOSE[what])) if WHOSE.has(what) else 1.0)
	_star(at, color, tuning.stars.get(what, 0.0) * times, tuning.star_seconds * (1.3 if fell else 1.0))
	_spray(at, dir, roundi(tuning.bits.get(what, 0) * times), color)


## His fist or his spikes: many at once, those nearest to him.
func strikes_all(what: StringName, places: Array[Vector3], dir: Vector3, color: Color) -> void:
	for i in mini(places.size(), tuning.stars_most):
		strikes(what, places[i], dir, color)


func _star(at: Vector3, color: Color, wide: float, seconds: float, in_the_eye: float = IN_THE_EYE) -> void:
	# He may have set how white somebody goes who is struck. This is light as well.
	wide *= 0.6 + 0.4 * PlaySettings.flashes
	if wide <= 0.0:
		return
	var one: Dictionary = _stars[_next_star]
	_next_star = (_next_star + 1) % STARS
	_turn += 1
	var node: MeshInstance3D = one.node
	node.global_position = at
	node.scale = Vector3.ONE * wide
	node.visible = true
	var look: ShaderMaterial = one.look
	look.set_shader_parameter("color", color)
	look.set_shader_parameter("core", color.lerp(Color.WHITE, 0.55 + 0.4 * PlaySettings.flashes))
	look.set_shader_parameter("number", float(_turn % 97))
	look.set_shader_parameter("gone", 0.0)
	look.set_shader_parameter("in_the_eye", in_the_eye)
	one.left = seconds
	one.all = seconds


func _spray(at: Vector3, dir: Vector3, many: int, color: Color) -> void:
	if many <= 0:
		return
	var one: CPUParticles3D = _sprays[_next_spray]
	_next_spray = (_next_spray + 1) % SPRAYS
	one.global_position = at
	one.amount = many
	one.lifetime = 0.45
	one.direction = (dir + Vector3.UP * 0.35).normalized()
	one.spread = tuning.bits_spread
	one.scale_amount_min = 0.07
	one.scale_amount_max = 0.2
	one.initial_velocity_min = tuning.bits_speed * 0.35
	one.initial_velocity_max = tuning.bits_speed
	run.fx._paint(one.material_override as ShaderMaterial, KitLook.Bit.SPARK, color)
	one.restart()


func _show_stars(delta: float) -> void:
	for one in _stars:
		if one.left <= 0.0:
			continue
		one.left -= delta
		var node: MeshInstance3D = one.node
		node.visible = one.left > 0.0
		# Big for a picture or two, then it goes slowly.
		(one.look as ShaderMaterial).set_shader_parameter("gone", pow(clampf(1.0 - one.left / one.all, 0.0, 1.0), 0.6))


# --- what stays in them --------------------------------------------------------------

## On the front of this one's body, for a blow that came this way and touched it at this
## height: whoever is touched at the edge has nothing there to see it on.
func on_body(slot: int, at: Vector3, dir: Vector3) -> Vector3:
	var swarm: SwarmServer = run.swarm()
	var there: Vector3 = swarm.get_enemy_seen(slot)
	var tall: float = swarm.get_enemy_type(slot).body_height
	return Vector3(there.x, clampf(at.y, there.y + tall * 0.35, there.y + tall * 0.8), there.z) - Vector3(dir.x, 0.0, dir.z).normalized() * swarm.get_enemy_type(slot).radius


## A thorn went into this one here, and grows.
func stays_in(slot: int, at: Vector3, dir: Vector3) -> void:
	if not tuning.on or tuning.stays <= 0.0:
		return
	var swarm: SwarmServer = run.swarm()
	var one: Dictionary = _stuck[_next_stuck]
	_next_stuck = (_next_stuck + 1) % STUCK
	one.slot = slot
	one.serial = swarm.get_enemy_serial(slot)
	one.at = at - swarm.get_enemy_seen(slot)
	one.left = tuning.stays
	var up: Vector3 = Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	(one.node as MeshInstance3D).global_basis = Basis.looking_at(dir, up).scaled_local(Vector3.ONE * tuning.stays_long)


## How many have one in them now.
func stuck() -> int:
	return _stuck.filter(func(one: Dictionary) -> bool: return one.left > 0.0).size()


func _show_stuck(delta: float) -> void:
	var swarm: SwarmServer = run.swarm()
	for one in _stuck:
		var node: MeshInstance3D = one.node
		if one.left <= 0.0:
			node.visible = false
			continue
		one.left -= delta
		if not swarm.is_enemy_alive(one.slot) or swarm.get_enemy_serial(one.slot) != one.serial or not swarm.is_enemy_infected(one.slot):
			one.left = 0.0
			node.visible = false
			continue
		node.visible = true
		node.global_position = swarm.get_enemy_seen(one.slot) + one.at


# --- his fist and his spikes ------------------------------------------------------------

## Once from one side and once from the other, and his arm with it (KitTalnCard).
func swing(at: Vector3, look: Vector3, reach: float, color: Color) -> void:
	if not tuning.on:
		run.fx.swing(at, look, reach, color)
		return
	run.fx.from_right = not run.fx.from_right
	var one: Dictionary = _slashes[_next_slash]
	_next_slash = (_next_slash + 1) % SLASHES
	var node: MeshInstance3D = one.node
	var side: float = 1.0 if run.fx.from_right else -1.0
	# Its own way is from his right to his left; from the other side it is turned round.
	var way: Basis = Basis.looking_at(look, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(tuning.arc_up)) * Basis(Vector3.BACK, deg_to_rad(tuning.arc_leans) * side)
	node.global_transform = Transform3D(way.scaled_local(Vector3(side * reach, reach, reach)), at + Vector3.UP * tuning.arc_high)
	var shader: ShaderMaterial = one.look
	shader.set_shader_parameter("color", color)
	shader.set_shader_parameter("core", KitLook.core_of(color))
	shader.set_shader_parameter("size", Vector2(deg_to_rad(tuning.arc) * 2.0, 1.0 - tuning.arc_inside) * reach)
	one.since = 0.0


func _show_slashes(delta: float) -> void:
	for one in _slashes:
		var node: MeshInstance3D = one.node
		if one.since == INF:
			node.visible = false
			continue
		one.since += delta
		var goes: Vector2 = tuning.arc_seconds
		var gone: float = clampf((one.since - goes.x) / goes.y, 0.0, 1.0)
		node.visible = gone < 1.0
		if gone >= 1.0:
			one.since = INF
		(one.look as ShaderMaterial).set_shader_parameter("head", clampf((one.since + 0.017) / goes.x, 0.0, 1.0))
		(one.look as ShaderMaterial).set_shader_parameter("tail", gone)


## A spike comes out of the ground here, this much later.
func breaks(at: Vector3, later: float = 0.0) -> void:
	if tuning.on:
		_breaks.append({"at": at, "left": later})


func _show_breaks(delta: float) -> void:
	for i in range(_breaks.size() - 1, -1, -1):
		_breaks[i].left -= delta
		if _breaks[i].left <= 0.0:
			_break(_breaks[i].at)
			_breaks.remove_at(i)


func _break(at: Vector3) -> void:
	var foot := Vector3(at.x, 0.1, at.z)
	run.fx.puff(foot, tuning.spike_chips, KitLook.PALETTE.color(&"bone"), 7.0, 0.13, 0.5)
	var place := run.get_node_or_null(^"KitPlace") as KitPlace
	if place and place.marks and tuning.spike_breaks > 0.0:
		place.marks.strike(foot, tuning.spike_breaks, 0.55, 0.0)


# --- what he raises and pushes --------------------------------------------------------------

## Dust along this line on the ground. what: a key of the tuning's dust. light: a color for
## what isn't stone.
func dust(what: StringName, from: Vector3, to: Vector3, wide: float = 0.5, light: Variant = null) -> void:
	var long: float = from.distance_to(to)
	var many: int = ceili(tuning.dust.get(what, 0.0) * (long + 1.0))
	if not tuning.on or many <= 0:
		return
	var one: CPUParticles3D = _clouds[_next_cloud]
	_next_cloud = (_next_cloud + 1) % CLOUDS
	var way: Vector3 = (to - from) / long if long > 0.1 else Vector3.RIGHT
	one.global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)), Vector3((from.x + to.x) * 0.5, 0.2, (from.z + to.z) * 0.5))
	one.emission_box_extents = Vector3(long * 0.5 + 0.4, 0.15, wide)
	one.amount = mini(many, 90)
	one.lifetime = tuning.dust_seconds
	one.scale_amount_min = tuning.dust_wide.x
	one.scale_amount_max = tuning.dust_wide.y
	one.initial_velocity_min = tuning.dust_up.get(what, 1.0) * 0.3
	one.initial_velocity_max = tuning.dust_up.get(what, 1.0)
	var look: ShaderMaterial = one.material_override
	var color: Color = light if light is Color else _dust_color()
	look.set_shader_parameter("kind", KitLook.Bit.WISP)
	look.set_shader_parameter("color", color)
	look.set_shader_parameter("core", color.lerp(Color.WHITE, 0.12))
	one.restart()


func _dust_color() -> Color:
	var place := run.get_node_or_null(^"KitPlace") as KitPlace
	var light: float = tuning.dust_light.y if place and place.tuning.day else tuning.dust_light.x
	var bone: Color = KitLook.PALETTE.color(&"bone")
	return Color(bone.r * light, bone.g * light, bone.b * light)


## The ground opens in these places.
func _opens(places: Array[Vector3], wide: float, how_far: float) -> void:
	var place := run.get_node_or_null(^"KitPlace") as KitPlace
	if tuning.on and place and place.marks and how_far > 0.0:
		for i in range(0, places.size(), 2 if places.size() > 3 else 1):
			place.marks.strike(places[i], wide, how_far, 0.0)


## Something of his comes out of the ground, all along here.
func rises(places: Array[Vector3], wide: float = 0.6) -> void:
	if places.is_empty():
		return
	dust(&"rises", places[0], places[-1], wide)
	_opens(places, wide + 0.9, 0.6)


## A wall on its way: what it throws up at its foot, and the way it leaves behind it.
func slides(wall: KitWall, went: float) -> void:
	if not tuning.on or wall.blocks.is_empty() or floorf(went / tuning.slide_every) == floorf((went - wall.pace / Engine.physics_ticks_per_second) / tuning.slide_every):
		return
	var foot: Array[Vector3] = []
	for block in wall.blocks:
		foot.append(block.global_position - wall.going * block.body_radius)
	dust(&"slides", foot[0], foot[-1], 0.5)
	_opens(foot, 1.1, tuning.slide_opens)


## It stops: hard, against something, or because it has gone far enough.
func slams(wall: KitWall, hard: bool) -> void:
	if not tuning.on or wall.blocks.is_empty():
		return
	var front: Array[Vector3] = []
	for block in wall.blocks:
		front.append(block.global_position + wall.going * block.body_radius)
	dust(&"slams" if hard else &"rises", front[0], front[-1], 0.7)
	_opens(front, 2.0 if hard else 1.3, 1.0 if hard else 0.5)
	if wall.crushed <= 0:
		return
	var many: int = clampi(wall.crushed, 1, mini(tuning.stars_most, front.size()))
	for i in many:
		# Over its top edge: he stands behind it.
		strikes(&"crush", front[roundi((i + 0.5) * front.size() / many - 0.5)] + Vector3.UP * (wall.blocks[0].height + 0.3), Vector3.UP, KitLook.kit_color(&"earth"))
	if wall.middle().distance_to(run.taln().global_position) < 40.0:
		run.shake(minf(tuning.crush_shakes.y, tuning.crush_shakes.x * wall.crushed))


## They hear a Cairn as far as this: what lies about goes in to it from there.
func draws(cairn: Node3D, radius: float) -> void:
	if not tuning.on or tuning.draws <= 0:
		return
	var one: CPUParticles3D = run.fx._particles()
	one.name = "Draws"
	one.amount = tuning.draws
	one.lifetime = sqrt(2.0 * (radius - 0.8) / tuning.draws_in)
	one.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	one.emission_ring_axis = Vector3.UP
	one.emission_ring_radius = radius
	one.emission_ring_inner_radius = radius * 0.8
	one.emission_ring_height = 0.2
	one.spread = 20.0
	one.initial_velocity_min = 0.0
	one.initial_velocity_max = 0.4
	one.gravity = Vector3.ZERO
	one.radial_accel_min = -tuning.draws_in
	one.radial_accel_max = -tuning.draws_in * 0.8
	one.scale_amount_min = tuning.draws_size.x
	one.scale_amount_max = tuning.draws_size.y
	# Some of it is on its way already: he sees at once what it is for.
	one.preprocess = one.lifetime * 0.6
	one.scale_amount_curve = null
	one.position = Vector3.UP * 0.25
	run.fx._paint(one.material_override as ShaderMaterial, KitLook.Bit.CHIP, KitLook.PALETTE.color(&"bone"))
	cairn.add_child(one)
	one.emitting = true


## Somebody comes up for him here: light goes up where they stand.
func comes(at: Vector3, color: Color, big: float = 1.0) -> void:
	if tuning.on and tuning.comes.x > 0.0:
		run.fx.streak(at + Vector3.UP * tuning.comes.x * big, at + Vector3.UP * 0.05, color, tuning.comes.y * big, 0.3)
		dust(&"slides", at, at, 0.4 * big)


# --- whom his army goes for ---------------------------------------------------------------

func _show_sign() -> void:
	var army := run.summon()
	var slot: int = army.marked if army else -1
	var swarm: SwarmServer = run.swarm()
	_sign.visible = tuning.on and tuning.mark_wide > 0.0 and slot >= 0 and swarm.is_enemy_alive(slot) and run.story.shows(swarm.get_enemy_position(slot))
	if not _sign.visible:
		return
	var beat: float = 0.12 * sin(Time.get_ticks_msec() * 0.009)
	var type: SwarmType = swarm.get_enemy_type(slot)
	_sign.global_transform = Transform3D(Basis(Vector3.UP, run.camera().yaw).scaled(Vector3.ONE * tuning.mark_wide),
			swarm.get_enemy_seen(slot) + Vector3.UP * (type.body_height + tuning.mark_over + beat))


func _process(delta: float) -> void:
	var goes: float = delta
	_show_shots(goes)
	_show_zags(goes)
	_show_stars(goes)
	_show_stuck(goes)
	_show_slashes(goes)
	_show_breaks(goes)
	_show_sign()


# --- shapes ----------------------------------------------------------------------------------

## A metre long, its point at -Z where it is: four sides, thickest a third behind the point,
## and three leaves at its end, since he sees it from behind.
static func _dart() -> ArrayMesh:
	var thick: float = tuning.thorn_thick
	var ring: Array[Vector3] = []
	for k in 4:
		ring.append(Vector3(cos(TAU * k / 4.0), sin(TAU * k / 4.0), 0.0) * thick * 0.5 + Vector3.BACK * 0.36)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for k in 4:
		for one: Vector3 in [Vector3.ZERO, ring[(k + 1) % 4], ring[k], ring[k], ring[(k + 1) % 4], Vector3.BACK]:
			tool.add_vertex(one)
	for k in 3:
		var out := Vector3(cos(TAU * k / 3.0), sin(TAU * k / 3.0), 0.0)
		var aside: Vector3 = out.cross(Vector3.BACK) * 0.07
		var tip: Vector3 = out * tuning.thorn_leaf + Vector3.BACK * 1.05
		var foot := Vector3.BACK * 0.5
		var end := Vector3.BACK * 0.86
		for one: Vector3 in [foot, tip, end + aside, foot, end - aside, tip, end + aside, tip, end - aside]:
			tool.add_vertex(one)
	tool.generate_normals()
	return tool.commit()


## What grows where a thorn went in: a metre of points out of it, back the way it came.
static func burr_of() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	const POINTS := 7
	for i in POINTS:
		var round_by: float = TAU * i / (POINTS - 1.0)
		var out: float = 0.0 if i == POINTS - 1 else 1.0
		var tip: Vector3 = (Vector3(cos(round_by), sin(round_by), 0.0) * out + Vector3.BACK * (0.45 + 0.35 * (i % 2))).normalized() * (0.5 if i % 2 == 0 else 0.36)
		var aside: Vector3 = tip.cross(Vector3(0.3, 0.5, 0.81)).normalized() * 0.075
		var over: Vector3 = tip.cross(aside).normalized() * 0.075
		var foot: Array[Vector3] = [aside, over, -aside, -over]
		for k in 4:
			for one: Vector3 in [tip, foot[(k + 1) % 4], foot[k]]:
				tool.add_vertex(one)
	tool.generate_normals()
	return tool.commit()


## A piece of a ring round him, a metre out, flat, from his right round to his left.
static func _crescent() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var half: float = deg_to_rad(tuning.arc)
	for i in ARC + 1:
		var share: float = float(i) / ARC
		var turned: float = lerpf(half, -half, share)
		var out := Vector3(sin(turned), 0.0, -cos(turned))
		tool.set_normal(Vector3.UP)
		tool.set_uv(Vector2(share, 0.0))
		tool.add_vertex(out * tuning.arc_inside)
		tool.set_uv(Vector2(share, 1.0))
		tool.add_vertex(out)
	return tool.commit()


## Two strokes that point down, a metre wide.
static func _arrow() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for side: float in [-1.0, 1.0]:
		var corners: Array[Vector3] = [Vector3(0.0, -0.1, 0.0), Vector3(0.0, 0.22, 0.0), Vector3(0.5 * side, 0.62, 0.0), Vector3(0.5 * side, 0.3, 0.0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			tool.add_vertex(corners[k])
	return tool.commit()
