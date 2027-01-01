class_name KitFoeStone
extends AnimatableBody3D
## One of Braize's stones on the four-kit run: an outpost on a road, or the
## breaker behind them (P2-41). Everybody's blows wear it down (hurt); the run
## says what it does and when it may be hurt. Its eyes open now and then: a
## shot into an open one counts for much more.

signal chipped(amount: float, at: Vector3)
signal fell(stone: KitFoeStone)
## A Fortress has lost another ninth of its Health: one of its nine stones goes
## over (P2-63), and a moment later it has come down there.
signal loosened
signal broke(at: Vector3)

## How many eyes and where, from its foot; +Z is its front.
@export var eyes: Array[Vector3] = []
@export var is_breaker: bool = false
@export var radius: float = 2.4
@export var height: float = 7.0
@export var display_name: String = ""
## Which of the layout's roads it stands on (KitMapLayout.roads).
@export var road: int = NO_ROAD

## The breaker stands behind them all.
const NO_ROAD := -1
const EYE_RADIUS := 0.62
## An open one as it is drawn, rays and all.
const EYE_WIDE := 2.1
const NINE := 9
## The size a Fortress is modelled in.
const FORT_RADIUS := 2.4
const FORT_HEIGHT := 7.0
const ICONS: Dictionary[StringName, StringName] = {&"": &"thunderclast", KitClast.RAM: &"thunderclast_runs", KitClast.HAND: &"thunderclast_grips"}
## A Fortress whose nine go round it (KitRoad.fort, KitWheel, KitRound).
const WHEEL := &"wheel"
const FORT: KitFortTuning = preload("res://data/tuning/kits/kit_fort_tuning.tres")

var max_hp: float = 1.0
var hp: float = 1.0
## Nobody can hurt it yet (the breaker, until every outpost is down).
var is_shut: bool = false
var is_down: bool = false
## It is in the ground (KitGrip): nothing stands there, and only somebody down
## there too can hurt it.
var is_under: bool = false
## Which Thunderclast it is (KitClast.of).
var kind: StringName = &""
## A hit counts for this much of itself (the Thunderclast in the lake, KitLake).
var takes: float = 1.0
## The same while he is up on it (KitRide).
var ridden: float = 1.0
## Seconds each eye stays open.
var open_left: Array[float] = []

var _flash: float = 0.0
## Those on their way down: {at, left}.
var _coming: Array[Dictionary] = []
var _materials: Array[ShaderMaterial] = []
var _lids: Array[MeshInstance3D] = []
var _eye_wide: float = EYE_WIDE
var _body: Node3D
## The plain shapes, and the dressed ones (KitDress).
var _plain: Node3D
var _dressed: Node3D
## What the swarm goes round, on a Fortress.
var _trunk: MeshInstance3D
var _shape: CollisionShape3D
var _solid: bool = true
var _shut_ring: MeshInstance3D
## As it is in the scene: radius and height.
var _own_size := Vector2.ZERO
var _base: Color
## The breaker's body with joints (P2-48); null on an outpost.
var clast: KitClast
## An outpost's body (P2-63); null on the breaker, and while its tuning is off.
var fort: KitFort
## What its nine do, on one of those; null on every other.
var wheel: KitWheel
## Which of its nine stand, on an outpost. The first is a little to the left of
## its front, the others go round from there.
var nine: Array[bool] = []


func _ready() -> void:
	sync_to_physics = false
	_base = KitLook.sides.stone_of_theirs()
	_own_size = Vector2(radius, height)
	_shape = CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = radius
	post.height = height
	_shape.shape = post
	_shape.position.y = height * 0.5
	add_child(_shape)
	_body = Node3D.new()
	add_child(_body)
	_plain = Node3D.new()
	_body.add_child(_plain)
	var dark: ShaderMaterial = KitLook.stone(_base, KitLook.PALETTE.color(&"ground_mid"))
	var core: ShaderMaterial = KitLook.stone(KitLook.foe_light(), KitLook.foe_light(), 0.55)
	_materials = [dark, core]
	var trunk := KitLook.part(KitLook.post(radius * 0.55, radius, height * 0.72, 6), dark, Vector3.UP * height * 0.36)
	_plain.add_child(trunk)
	# The swarm goes round one that stands; the breaker walks, so they walk with it.
	_trunk = trunk
	stand_in_the_way(not is_breaker)
	_plain.add_child(KitLook.part(KitLook.post(radius * 0.8, radius * 0.5, height * 0.3, 6), dark, Vector3.UP * height * 0.85))
	_plain.add_child(KitLook.part(KitLook.post(radius * 0.5, radius * 0.62, height * 0.12, 6), core, Vector3.UP * height * 0.69))
	if is_breaker:
		_wear(&"")
	else:
		var looks: KitFortTuning = FORT
		if looks.on:
			fort = KitFort.new()
			# The three kinds in turn, in the order the stones stand in the scene.
			fort.set_up(looks, get_index())
			fort.scale = Vector3(radius / FORT_RADIUS, height / FORT_HEIGHT, radius / FORT_RADIUS)
			_dressed = fort
		else:
			_dressed = KitDress.outpost(radius, height, eyes[0] if not eyes.is_empty() else Vector3(0.0, height * 0.65, radius), dark,
					KitLook.glow(KitLook.foe_crack(), KitLook.foe_crack().lerp(Color.WHITE, 0.45)), KitLook.glow(KitLook.foe_light(), KitLook.foe_light().lerp(Color.WHITE, 0.5)))
		for at: Vector3 in eyes:
			_add_lid(at)
	_dressed.visible = false
	if clast == null:
		_body.add_child(_dressed)
	for eye in _lids:
		eye.visible = false
		open_left.append(0.0)
	_shut_ring = KitLook.part(KitLook.post(radius * 1.12, radius * 1.12, 0.35, 12), KitLook.glow(KitLook.foe_light()), Vector3.UP * height * 0.5)
	_shut_ring.visible = false
	add_child(_shut_ring)


## Another body for the breaker (KitClast.of), before a run begins with it. Its
## size is the body's own.
func be(to: StringName) -> void:
	# A name nobody has a body for is the first one.
	if to not in ICONS:
		to = &""
	if clast == null or kind == to:
		return
	var shown: bool = _dressed.visible
	_dressed.queue_free()
	_lids.clear()
	_wear(to)
	_dressed.visible = shown
	radius = clast.tuning.radius if clast.tuning.radius > 0.0 else _own_size.x
	height = clast.tuning.height if clast.tuning.height > 0.0 else _own_size.y
	(_shape.shape as CylinderShape3D).radius = radius
	cut_to(1.0)


func _wear(to: StringName) -> void:
	kind = to
	clast = KitClast.of(to)
	clast.wide = clast.tuning.radius if clast.tuning.radius > 0.0 else _own_size.x
	_dressed = clast
	for i in eyes.size():
		_lids.append(clast.add_eye(clast.tuning.eyes[i], clast.tuning.eyes_on[i], EYE_WIDE))
	_body.add_child(clast)


## The same Fortress in another kind of rock (KitFort.KINDS), as its map has it (P2-160).
func be_of_rock(rock: StringName) -> void:
	if fort == null or fort is KitRound or fort.rock == rock:
		return
	var was: KitFort = fort
	fort = KitFort.new()
	fort.set_up(FORT, get_index(), rock)
	fort.scale = was.scale
	fort.visible = was.visible
	was.queue_free()
	_dressed = fort
	_body.add_child(fort)


## Another body for a Fortress, before a run begins with it. What stands in the
## way stays what it is: its middle is as wide.
func be_fort(to: StringName) -> void:
	if fort == null or to != WHEEL or fort is KitRound:
		return
	var shown: bool = _dressed.visible
	_dressed.queue_free()
	var round_one := KitRound.new()
	round_one.set_up(FORT, 0)
	fort = round_one
	_dressed = fort
	_dressed.visible = shown
	_body.add_child(fort)
	eyes.assign(KitRound.EYES)
	_eye_wide = KitRound.EYE_ACROSS
	height = KitRound.TALL
	cut_to(1.0)
	for eye in _lids:
		eye.queue_free()
	_lids.clear()
	open_left.clear()
	for at: Vector3 in eyes:
		_add_lid(at)
		open_left.append(0.0)


func _add_lid(at: Vector3) -> void:
	var eye := KitLook.bit(KitLook.Bit.STAR, KitLook.foe_crack(), _eye_wide, Color.WHITE)
	eye.position = at
	if fort:
		(eye.material_override as ShaderMaterial).set_shader_parameter("pull", FORT.eye_pull)
	eye.visible = false
	_body.add_child(eye)
	_lids.append(eye)


## The dressed stone, or the plain one. Without its body nobody would see the
## nine that go round one.
func show_dressed(on: bool) -> void:
	_dressed.visible = on or wheel != null
	_plain.visible = not _dressed.visible
	_shut_ring.visible = is_shut and not is_dressed()


## Whether the swarm goes round it. The ground has to be looked at again after it.
func stand_in_the_way(on: bool) -> void:
	if on:
		_trunk.add_to_group(StationGround.WALL_BLOCK_GROUP)
	else:
		_trunk.remove_from_group(StationGround.WALL_BLOCK_GROUP)


## Its picture beside its bar and over its place.
func icon() -> StringName:
	return ICONS[kind] if is_breaker else (&"fortress_round" if wheel else &"fortress")


## True while the breaker's own body shows whether it is shut.
func is_dressed() -> bool:
	return clast != null and _dressed.visible


func set_up(full: float, shut: bool) -> void:
	max_hp = full
	hp = full
	is_down = false
	is_shut = shut
	takes = 1.0
	is_under = false
	cut_to(1.0)
	_shut_ring.visible = shut and not is_dressed()
	_body.scale = Vector3.ONE
	_body.position.y = 0.0
	_coming.clear()
	nine.clear()
	if not is_breaker:
		nine.resize(NINE)
		nine.fill(true)
	if clast:
		clast.reset(shut)
	if fort:
		fort.reset()
	make_solid(true)
	visible = true
	for i in open_left.size():
		open_left[i] = 0.0


func open_up() -> void:
	is_shut = false
	_shut_ring.visible = false
	if clast:
		clast.is_up = true


## Into the ground, or out of it.
func go_under(on: bool) -> void:
	is_under = on
	make_solid(not on and not is_down)


## So much of it has come up out of the ground (KitOnward), and all of it is so many times
## its height under at first. Until it stands nobody can hurt it.
func come_up(share_of_it: float, deep: float) -> void:
	is_under = share_of_it < 1.0
	_body.position.y = -height * deep * (1.0 - share_of_it)
	cut_to(share_of_it)


## What is left of a Thunderclast goes into the ground.
func sink(seconds: float) -> void:
	if clast:
		clast.sink(seconds)


## Whether anything runs into it. Whoever is inside is let out first.
func make_solid(on: bool) -> void:
	_shape.set_deferred(&"disabled", not on)
	_solid = on


func is_solid() -> bool:
	return _solid


## Only this much of its height stands in anybody's way.
func cut_to(share_of_it: float) -> void:
	(_shape.shape as CylinderShape3D).height = height * share_of_it
	_shape.position.y = height * share_of_it * 0.5


## How high what stands in the way is now.
func tall() -> float:
	return (_shape.shape as CylinderShape3D).height


## True if it counted. from_below: by somebody who is under the map too.
func hurt(amount: float, at: Vector3, from_below: bool = false) -> bool:
	if is_down or is_shut or amount <= 0.0 or (is_under and not from_below):
		return false
	amount *= takes * ridden
	hp = maxf(0.0, hp - amount)
	_flash = 1.0
	if clast:
		clast.struck(clampf(amount / 60.0, 0.0, 1.0))
	if fort:
		fort.struck(share())
	chipped.emit(amount, at)
	while hp > 0.0 and standing() > ceili(share() * NINE - 0.001):
		_loosen(at)
	if hp <= 0.0:
		is_down = true
		_shape.set_deferred("disabled", true)
		fell.emit(self)
	return true


## How many of a Fortress's nine still stand.
func standing() -> int:
	return 0 if is_down else nine.count(true)


## Where the foot of one of its nine is, seen from its middle.
static func way_of(which: int) -> Vector3:
	var turned: float = TAU * (which + 0.5) / NINE
	return Vector3(sin(turned), 0.0, cos(turned))


## The same now, on one whose nine go round it.
func _way_now(which: int) -> Vector3:
	return wheel.way_of(which) if wheel else way_of(which)


## The one nearest to where it was struck goes over.
func _loosen(struck_at: Vector3) -> void:
	var toward: Vector3 = global_basis.inverse() * (struck_at - global_position)
	var which: int = -1
	var most: float = -INF
	for i in NINE:
		var near: float = _way_now(i).dot(Vector3(toward.x, 0.0, toward.z))
		if nine[i] and near > most:
			most = near
			which = i
	nine[which] = false
	if fort:
		fort.let_go(which)
	_coming.append({"at": global_transform * (_way_now(which) * ((wheel.ring if wheel else radius) + FORT.lies_out)), "left": FORT.comes_down})
	loosened.emit()


func share() -> float:
	return hp / maxf(max_hp, 0.001)


## Its middle, where shots at it go.
func middle() -> Vector3:
	return global_position + Vector3.UP * minf(height * 0.6, 4.0)


## From the outside of it.
func gap_to(at: Vector3) -> float:
	return maxf(0.0, Vector2(at.x - global_position.x, at.z - global_position.z).length() - radius)


func open_an_eye(which: int, seconds: float) -> void:
	if which >= 0 and which < open_left.size() and not is_shut and not is_down and not is_under:
		open_left[which] = seconds


func eye_at(which: int) -> Vector3:
	return _lids[which].global_position if is_dressed() else global_transform * eyes[which]


## The open eye a straight shot goes through: {which, along}, or nothing.
func eye_hit(from: Vector3, dir: Vector3, length: float, pad: float) -> Dictionary:
	for i in eyes.size():
		if open_left[i] <= 0.0:
			continue
		var to: Vector3 = eye_at(i) - from
		var along: float = to.dot(dir)
		if along < 0.0 or along > length:
			continue
		if to.length_squared() - along * along <= (EYE_RADIUS + pad) * (EYE_RADIUS + pad):
			return {"which": i, "along": along}
	return {}


func shut_eye(which: int, within: float) -> void:
	open_left[which] = minf(open_left[which], within)


## On to there. stride: how far through a step it is, 0 to 1.
func step(at: Vector3, _delta: float, stride: float = 0.0) -> void:
	global_position = at
	if clast:
		clast.stride = stride


func _physics_process(delta: float) -> void:
	for one: Dictionary in _coming.duplicate():
		one.left -= delta
		if one.left <= 0.0:
			_coming.erase(one)
			broke.emit(one.at)
	for i in open_left.size():
		open_left[i] = maxf(0.0, open_left[i] - delta)


func _process(delta: float) -> void:
	for i in _lids.size():
		_lids[i].visible = open_left[i] > 0.0 and not is_down
		var wide: float = clampf(open_left[i] * 4.0, 0.0, 1.0)
		_lids[i].scale = Vector3.ONE * _eye_wide * maxf(wide, 0.05)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 6.0)
		_materials[0].set_shader_parameter("base", _base.lerp(Color.WHITE, _flash * 0.6))
		if clast:
			clast.flash(_flash)
		if fort:
			fort.flash(_flash)
	if is_down and is_dressed():
		clast.come_apart(RandomNumberGenerator.new())
	elif is_down and fort and fort.visible:
		fort.come_apart(RandomNumberGenerator.new())
	elif is_down and visible:
		_body.scale.y = maxf(0.0, _body.scale.y - delta * 1.4)
		visible = _body.scale.y > 0.02
