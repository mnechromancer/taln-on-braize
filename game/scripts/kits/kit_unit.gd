class_name KitUnit
extends Structure
## Whoever fights beside Taln on the four-kit run (P2-41): his army's shields,
## hounds, slings, bulls, lanterns and giant, the Well's own guards, and the
## stones of a broken wall that got up. Each has a place to be (a post, or a
## slot beside him), goes after whoever comes near that, and comes back.

const TURN := 9.0
## How long before a blow it draws back, and from how far off (P2-166).
const DRAWS_BACK := 0.3
const RUSHES := 1.6
const LOOK_EVERY := 0.2
## A follower this far behind, or stuck this long, goes under and comes up beside him.
const TOO_FAR := 40.0
const TOO_STUCK := 2.5
## With a lantern it only strikes whoever comes this near.
const RESTS := 3.2
## His light flickers for the last seconds before he falls.
const FLICKERS := 3.0

var run: KitRun
var def: KitUnitTuning
var sort: StringName = &""
## Which of its sort's bodies it has (KitFigures.next_body).
var body: int = 0
var army: SummonKit
## Its place: told to stand there, or a slot beside Taln (army).
var has_post: bool = false
var post: Vector3 = Vector3.ZERO
var post_face: float = 0.0
var slot_at: Vector3 = Vector3.ZERO
var slot_face: float = 0.0
## It doesn't answer to orders: the Well's guards, wardens.
var is_free: bool = false
## Whose doing it is when he brings somebody down (KitWorth), where that isn't his sort's.
var worth_as: StringName = &""
## Stays at the Well (the army raised while he has another kit in hand).
var guards_well: bool = false
## He told it to stand there himself: nothing else sends it off.
var is_placed: bool = false
## Badly hurt: the lantern it is with until it is mended (KitRanks).
var rests_at: KitUnit = null
## Where it stands now instead of its place, and which way; INF: at its place.
var instead: Vector3 = Vector3.INF
var instead_face: float = 0.0
## It walks a road by itself, one place after the other: the Well's guards, and
## who joins them once the outpost there is down.
var on_road: bool = false
## That road, and the next place on it.
var road: int = 0
var leg: int = 0
var face: float = 0.0
var step_out: float = 0.0
var velocity: Vector3 = Vector3.ZERO
## A giant's: how big, and who it is made of.
var big: float = 1.0
var parts: Array[StringName] = []
var rush_left: float = 0.0
var carry_left: float = 0.0
## Beside a wall a sling throws this much farther.
var far_mult: float = 1.0
var quick_mult: float = 1.0
## A bull's charge: from, to; it runs once it is at from.
var charging: bool = false
var charge_from: Vector3 = Vector3.ZERO
var charge_to: Vector3 = Vector3.ZERO

var _runs: bool = false
var _wind: float = 0.0
var _charge_left: float = 0.0
var _charge_dir: Vector3 = Vector3.ZERO
var _met: Dictionary[int, bool] = {}
var _cool: float = 0.0
var _prey: int = -1
var _look_left: float = 0.0
var _stuck: float = 0.0
var _wake: float = 0.0
var _flash: float = 0.0
var _act_left: float = 0.0
## Near enough to somebody that it strikes as soon as it can again.
var _strikes_soon: bool = false
var _card: FigureCard
var _model: Node3D
var _legs: Array[Node3D] = []
var _material: ShaderMaterial
var _base: Color
var _up: float = 0.0
var _told_pack: bool = false
## How long it has from the start. Its light goes down with that (The Muster).
var lives: float = INF


func _init() -> void:
	lure_group = GROUP_CONSTRUCT
	lifetime_left = INF


func _ready() -> void:
	_build()
	_cool = randf() * 0.5


func power() -> float:
	return (army.power() if army and not is_free else (run.earth().power() if sort == &"warden" else 1.0)) * (run.cycle.bronze() if run.cycle else 1.0)


func take_damage(amount: float) -> void:
	_flash = 1.0
	super.take_damage(amount)


func mend(amount: float) -> void:
	hp = minf(max_hp, hp + amount)


func home() -> Vector3:
	if instead != Vector3.INF:
		return instead
	if has_post:
		return post
	return slot_at if army and not is_free else global_position


## Whom it goes for, or -1.
func after() -> int:
	return _prey


func order(at: Vector3, facing_to: float) -> void:
	has_post = true
	rests_at = null
	instead = Vector3.INF
	post = at
	post_face = facing_to
	charging = false
	_prey = -1


func charge(from: Vector3, to: Vector3) -> void:
	charging = true
	_runs = false
	charge_from = from
	charge_to = to
	_wind = 0.45


func come_back() -> void:
	has_post = false
	charging = false
	guards_well = false
	is_placed = false
	_prey = -1


func _act(delta: float) -> void:
	var was: StringName = run.worth.now(_counts_as())
	_goes_on(delta)
	run.worth.doing = was


## Whose doing it is when this one brings somebody down (KitWorth).
func _counts_as() -> StringName:
	if worth_as != &"":
		return worth_as
	if army == null or not SummonKit.UNITS.has(sort):
		return &""
	return KitTree.key(army.id, sort)


func _goes_on(delta: float) -> void:
	swarm.set_striker(Kit.STRIKERS[&"summon"] if army and not is_free else Kit.STRIKERS[&"earth"] if sort == &"warden" else 0)
	if army and not is_free and army.in_hand:
		swarm.set_art(army.arts[SummonKit.GIANT if sort == &"giant" else Kit.RIGHT])
	_cool -= delta
	rush_left = maxf(0.0, rush_left - delta)
	carry_left = maxf(0.0, carry_left - delta)
	_act_left = maxf(0.0, _act_left - delta)
	_strikes_soon = false
	_look_left -= delta
	_up = minf(1.0, _up + delta * 4.0)
	var to: Vector3 = home()
	var pace: float = def.speed
	var turn_to: float = instead_face if instead != Vector3.INF else post_face if has_post else slot_face
	if charging:
		if _charge(delta):
			return
		to = charge_from
	elif def.throws:
		_throw()
	elif sort == &"lantern":
		_tend(delta)
	else:
		var fight: Vector3 = _fight(delta)
		if fight != Vector3.INF:
			to = fight
			turn_to = face
	if army and not is_free and not charging:
		var round_it: Vector3 = army.detour(self, to)
		if round_it != Vector3.INF:
			to = round_it
	var way := Vector3(to.x - global_position.x, 0.0, to.z - global_position.z)
	var off: float = way.length()
	if not has_post and army and not is_free and _prey < 0 and off > 9.0:
		pace *= 1.35
	if rush_left > 0.0:
		pace *= army.tuning.rush_mult
	var want: Vector3 = way.normalized() * minf(pace, off * 5.0) if off > 0.22 else Vector3.ZERO
	velocity = velocity.lerp(want, 1.0 - exp(-TURN * delta))
	var was: Vector3 = global_position
	_move(velocity * delta)
	if want.length() > 1.2:
		turn_to = KitTaln.bearing_of(want)
		_stuck = _stuck + delta if was.distance_to(global_position) < want.length() * delta * 0.25 else maxf(0.0, _stuck - delta)
	face += clampf(angle_difference(face, turn_to), -TURN * delta, TURN * delta)
	step_out += velocity.length() * delta
	if army and not is_free and not has_post and (off > TOO_FAR or _stuck > TOO_STUCK) and taln_is_down_there():
		_come_up_beside_him()


func taln_is_down_there() -> bool:
	return run.taln().state == KitTaln.State.GROUND


func _come_up_beside_him() -> void:
	_stuck = 0.0
	_prey = -1
	velocity = Vector3.ZERO
	global_position = run.open_near(slot_at)
	reset_physics_interpolation()
	_up = 0.0
	run.fx.puff(global_position + Vector3.UP * 0.2, 6, KitLook.kit_color(&"summon"), 4.0)


func _move(by: Vector3) -> void:
	if def.climbs:
		var at: Vector3 = run.within_map(global_position + by, def.radius)
		at.y = lerpf(global_position.y, run.top_of(at, true), 0.35)
		global_position = at
	else:
		global_position = run.slide(global_position, by, def.radius)


# --- blows -----------------------------------------------------------------------

## Whoever it goes after: where to stand for that, or INF for nobody.
func _fight(_delta: float) -> Vector3:
	var place: Vector3 = home()
	if _prey >= 0 and (not swarm.is_enemy_alive(_prey) or swarm.get_enemy_position(_prey).distance_to(place) > (def.roam * 1.6 + 4.0 if rests_at == null else RESTS)):
		_prey = -1
	if army and not is_free and rests_at == null and army.marked >= 0 and swarm.is_enemy_alive(army.marked) \
			and swarm.get_enemy_position(army.marked).distance_to(global_position) < 30.0:
		_prey = army.marked
	if _look_left <= 0.0:
		_look_left = LOOK_EVERY
		if _prey < 0 or swarm.get_enemy_position(_prey).distance_to(global_position) > def.radius + 3.0:
			var was: int = _prey
			_prey = _find(place)
			if army and not is_free and _prey != was:
				army.ranks.goes_for(was, _prey)
	if _prey >= 0:
		var type: SwarmType = swarm.get_enemy_type(_prey)
		if type == null:
			_prey = -1
			return Vector3.INF
		var at: Vector3 = swarm.get_enemy_position(_prey)
		var gap := Vector3(at.x - global_position.x, 0.0, at.z - global_position.z)
		face += angle_difference(face, KitTaln.bearing_of(gap)) * 0.2
		var touch: float = radius_now() + type.radius + def.reach - 0.15
		_strikes_soon = gap.length() <= touch + RUSHES
		if gap.length() > touch:
			return at
		if _cool <= 0.0:
			_hit(_prey, at, gap.normalized())
		return global_position
	var stone: KitFoeStone = _stone_near(place, 6.0)
	if stone == null:
		return Vector3.INF
	var out: Vector3 = stone.global_position - global_position
	out.y = 0.0
	face += angle_difference(face, KitTaln.bearing_of(out)) * 0.2
	if out.length() > stone.radius + radius_now() + 0.6:
		return stone.global_position
	_strikes_soon = true
	if _cool <= 0.0:
		_cool = def.interval
		_act_left = 0.3
		stone.hurt(def.damage * run.summon().tuning.stone_mult * power(), global_position + out.normalized())
	return global_position


## One of Braize's stones to go for. Who joined on a road he won leaves the
## breaker alone until it walks: waking it is his to do.
func _stone_near(at: Vector3, radius: float) -> KitFoeStone:
	var stone: KitFoeStone = run.foe_stone_near(at, radius)
	return null if stone and stone.is_breaker and on_road and sort != &"guard" and not run.breaker_walks else stone


func radius_now() -> float:
	return def.radius * big


func _find(place: Vector3) -> int:
	var best: int = -1
	var near: float = INF
	for slot: int in swarm.indices_in_radius(place, def.roam if rests_at == null else minf(def.roam, RESTS)):
		var off: float = swarm.get_enemy_position(slot).distance_to(global_position)
		if sort == &"hound":
			var type: SwarmType = swarm.get_enemy_type(slot)
			if type and type.throw_range > 0.0:
				off -= 30.0
		if army and not is_free:
			off -= army.fancy(self, swarm.get_enemy_position(slot)) + army.ranks.worth(self, slot)
		if off < near:
			near = off
			best = slot
	return best


func _hit(slot: int, at: Vector3, dir: Vector3) -> void:
	_cool = def.interval * randf_range(0.9, 1.1)
	_act_left = 0.3
	if sort == &"giant":
		var wide: float = army.tuning.giant_stomp * big
		swarm.blast(at, wide, def.damage * power(), Damage.Type.KINETIC, def.push, 9.0, 3.0)
		run.fx.ring(at, wide, KitLook.kit_color(&"summon"), 0.3)
		run.sounds.play(&"stomp", at)
		return
	var amount: float = def.damage * power()
	if sort == &"hound":
		if swarm.is_enemy_infected(slot):
			carry_left = army.tuning.carry_seconds
		elif carry_left > 0.0 and swarm.infect_enemy(slot, 1):
			run.combo(&"carry", at)
		if rush_left > 0.0:
			amount *= army.tuning.rush_damage
			if not _told_pack:
				_told_pack = true
				run.combo(&"pack", at)
	swarm.strike(slot, amount, Damage.Type.KINETIC, dir * def.push)
	run.sounds.play(&"clink", at)


## Over everybody's head, at the thickest of them.
func _throw() -> void:
	if _cool > DRAWS_BACK or global_position.distance_to(home()) > 2.5:
		return
	var reach: float = def.reach * far_mult
	if _cool > 0.0:
		_strikes_soon = swarm.query_count_in_radius(global_position, reach) > 0
		return
	var best: int = -1
	var most: float = 0.0
	var slots: PackedInt32Array = swarm.indices_in_radius(global_position, reach)
	if army and army.marked >= 0 and swarm.is_enemy_alive(army.marked) \
			and swarm.get_enemy_position(army.marked).distance_to(global_position) < reach:
		best = army.marked
	else:
		for k in range(0, slots.size(), maxi(1, slots.size() / 14)):
			var spot: Vector3 = swarm.get_enemy_position(slots[k])
			var off: float = spot.distance_to(global_position)
			if off < 3.5:
				continue
			var worth: float = 30.0 - off * 0.5 + swarm.query_count_in_radius(spot, def.throw_radius) * 6.0
			if army and not is_free:
				worth += army.ranks.worth_a_stone(slots[k], spot)
			if worth > most:
				most = worth
				best = slots[k]
	var from: Vector3 = global_position + Vector3.UP * def.height
	var target: Vector3
	if best >= 0:
		var there: Vector3 = swarm.get_enemy_position(best)
		target = there + swarm.get_enemy_velocity(best) * (KitShots.lob(from, there)[1] as float)
	else:
		var stone: KitFoeStone = _stone_near(global_position, reach)
		if stone == null:
			_cool = 0.3
			return
		target = stone.global_position + (global_position - stone.global_position).normalized() * stone.radius
	_cool = def.interval * quick_mult * randf_range(0.9, 1.1)
	_act_left = 0.35
	face = KitTaln.bearing_of(target - global_position)
	if far_mult > 1.0:
		run.combo(&"rampart", global_position)
	var foul: bool = army != null and army.has_way(KitKnack.SICK)
	run.throw_ours(&"shot", from, target, def.throw_radius, def.damage * power(), def.push,
			run.summon().tuning.stone_mult, KitLook.kit_color(&"plague" if foul else &"summon"), foul, &"")
	run.sounds.play(&"sling", global_position)


## The lantern: mends whoever is near, and gets the fallen up.
func _tend(delta: float) -> void:
	var tuning: KitSummonTuning = army.tuning
	for unit: KitUnit in run.units_near(global_position, tuning.lantern_radius):
		if unit != self:
			unit.mend(tuning.lantern_mend * delta)
	var mended: bool = false
	for block: KitBlock in run.blocks_near(global_position, 7.0):
		if block.hp < block.max_hp:
			block.mend(tuning.lantern_walls * delta)
			mended = true
	for tower: KitTower in run.towers_near(global_position, 7.0):
		if tower.hp < tower.max_hp:
			tower.mend(tuning.lantern_towers * delta)
			mended = true
	if mended:
		run.combo(&"mason", global_position, 8.0)
	var fallen: Dictionary = army.fallen_near(global_position, 7.0)
	_wake = _wake + delta if not fallen.is_empty() else 0.0
	if _wake > tuning.wake_seconds:
		_wake = 0.0
		army.wake(fallen, self)


## The bull: to where the line starts, then all along it. False while it is
## still on its way there.
func _charge(delta: float) -> bool:
	var tuning: KitSummonTuning = army.tuning
	if not _runs:
		if Vector2(global_position.x - charge_from.x, global_position.z - charge_from.z).length() > 0.9:
			return false
		_runs = true
		_wind = 0.4
		_charge_dir = Vector3(charge_to.x - global_position.x, 0.0, charge_to.z - global_position.z)
		_charge_left = _charge_dir.length()
		_charge_dir = _charge_dir.normalized()
		_met.clear()
	if _wind > 0.0:
		_wind -= delta
		velocity = Vector3.ZERO
		face += clampf(angle_difference(face, KitTaln.bearing_of(_charge_dir)), -TURN * delta, TURN * delta)
		if _wind <= 0.0:
			run.sounds.play(&"bull", global_position)
		return true
	var by: float = tuning.charge_speed * delta
	face = KitTaln.bearing_of(_charge_dir)
	_act_left = 0.2
	velocity = _charge_dir * tuning.charge_speed
	var was: Vector3 = global_position
	global_position = run.slide(global_position, _charge_dir * by, def.radius)
	step_out += by
	_charge_left -= by
	for slot: int in swarm.indices_in_radius(global_position, 1.6):
		if _met.has(slot):
			continue
		_met[slot] = true
		var out: Vector3 = swarm.get_enemy_position(slot) - global_position
		var side := Vector3(_charge_dir.z, 0.0, -_charge_dir.x)
		side *= signf(out.dot(side)) if not is_zero_approx(out.dot(side)) else 1.0
		if not swarm.strike(slot, tuning.charge_damage * power(), Damage.Type.KINETIC, _charge_dir * 10.0 + side * 9.0):
			swarm.stagger(slot, tuning.charge_stagger)
		swarm.lift_enemy(slot, 7.0)
	var rammed: bool = was.distance_to(global_position) < by * 0.4
	var stone: KitFoeStone = run.foe_stone_near(global_position, def.radius + 0.5)
	if stone:
		stone.hurt(tuning.charge_stone * power(), global_position + _charge_dir)
		rammed = true
	if rammed:
		run.fx.puff(global_position + _charge_dir + Vector3.UP, 14, KitLook.PALETTE.color(&"bone"), 7.0)
		run.sounds.play(&"ram", global_position)
	if rammed or _charge_left <= 0.0:
		charging = false
		_runs = false
		has_post = true
		post = global_position
		post_face = face
		_cool = 1.4
	return true


# --- how it looks ----------------------------------------------------------------

## As pictures of its figure (P2-44), or as blocks where those are off.
func _build() -> void:
	_card = run.figures.card_for(sort, body)
	if _card:
		_card.scale = Vector3.ONE * big
		add_child(_card)
		return
	var color: Color = KitLook.kit_color(&"summon")
	if sort == &"guard":
		color = KitLook.PALETTE.color(&"honor")
	elif sort == &"warden":
		color = KitLook.kit_color(&"earth")
	_base = color * 0.5
	_material = KitLook.stone(color, KitLook.PALETTE.color(&"bone"), 0.5)
	_model = Node3D.new()
	add_child(_model)
	var lit: ShaderMaterial = KitLook.glow(color)
	var h: float = def.height
	var r: float = def.radius
	match sort:
		&"hound":
			_model.add_child(KitLook.part(KitLook.box(Vector3(r, 0.34, r * 2.8)), _material, Vector3(0, 0.6, 0)))
			_model.add_child(KitLook.part(KitLook.box(Vector3(r * 0.8, 0.3, 0.5)), _material, Vector3(0, 0.85, -r * 1.7)))
			_model.add_child(KitLook.part(KitLook.box(Vector3(r * 0.6, 0.07, 0.06)), lit, Vector3(0, 0.88, -r * 1.7 - 0.27)))
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					_leg(Vector3(0.1, 0.5, 0.12), Vector3(x * r * 0.4, 0.5, z * r))
		&"bull":
			_model.add_child(KitLook.part(KitLook.box(Vector3(r * 1.3, h * 0.55, r * 2.4)), _material, Vector3(0, h * 0.62, 0)))
			_model.add_child(KitLook.part(KitLook.box(Vector3(r * 1.0, h * 0.4, 0.6)), _material, Vector3(0, h * 0.6, -r * 1.5)))
			for x: float in [-1.0, 1.0]:
				_model.add_child(KitLook.part(KitLook.post(0.02, 0.14, 0.8, 5), lit, Vector3(x * r * 0.55, h * 0.75, -r * 1.9), Vector3(-PI * 0.4, 0, 0)))
				for z: float in [-1.0, 1.0]:
					_leg(Vector3(0.28, h * 0.45, 0.3), Vector3(x * r * 0.5, h * 0.42, z * r * 0.8))
		_:
			_model.add_child(KitLook.part(KitLook.box(Vector3(r * 1.5, h * 0.42, r)), _material, Vector3(0, h * 0.62, 0)))
			_model.add_child(KitLook.part(KitLook.box(Vector3(r * 0.75, h * 0.18, r * 0.75)), _material, Vector3(0, h * 0.92, 0)))
			_model.add_child(KitLook.part(KitLook.box(Vector3(r * 0.5, 0.06, 0.06)), lit, Vector3(0, h * 0.93, -r * 0.4)))
			for x: float in [-1.0, 1.0]:
				_leg(Vector3(r * 0.45, h * 0.42, r * 0.5), Vector3(x * r * 0.4, h * 0.42, 0))
			match sort:
				&"shield":
					_model.add_child(KitLook.part(KitLook.box(Vector3(r * 2.4, h * 0.78, 0.16)), _material, Vector3(0, h * 0.5, -r)))
					_model.add_child(KitLook.part(KitLook.box(Vector3(r * 1.6, 0.1, 0.2)), lit, Vector3(0, h * 0.62, -r)))
				&"sling":
					_model.add_child(KitLook.part(KitLook.box(Vector3(0.12, 0.12, 1.1)), _material, Vector3(r * 0.6, h, 0.35), Vector3(0.4, 0, 0)))
					_model.add_child(KitLook.part(KitLook.ball(0.17), lit, Vector3(r * 0.6, h * 1.1, 0.85)))
				&"lantern":
					_model.add_child(KitLook.part(KitLook.ball(0.3), lit, Vector3(0, h * 1.15, 0)))
				&"giant":
					_model.add_child(KitLook.part(KitLook.box(Vector3(r * 0.5, h * 0.2, 0.12)), lit, Vector3(0, h * 0.62, -r * 0.52)))
					for x: float in [-1.0, 1.0]:
						_model.add_child(KitLook.part(KitLook.box(Vector3(r * 0.45, h * 0.5, r * 0.5)), _material, Vector3(x * r, h * 0.45, -r * 0.1)))
	_model.scale = Vector3(big, 0.02, big)


func _leg(size: Vector3, hip: Vector3) -> void:
	var leg := Node3D.new()
	leg.position = hip
	leg.add_child(KitLook.part(KitLook.box(size), _material, Vector3.DOWN * size.y * 0.5))
	_model.add_child(leg)
	_legs.append(leg)


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 6.0)
	if _card:
		_show(delta)
		return
	_model.rotation.y = face
	_model.rotation.x = -0.25 * minf(1.0, _act_left * 4.0)
	_model.scale = Vector3(big, maxf(_up, 0.02) * big, big)
	var swing: float = sin(step_out * 3.2 / maxf(def.height * 0.6, 0.3)) * minf(0.7, velocity.length() * 0.14)
	for i in _legs.size():
		_legs[i].rotation.x = swing if (i % 2 == 0) != (i / 2 % 2 == 1) else -swing
	var worn: Color = _base * lerpf(0.4, 1.0, hp / maxf(max_hp, 0.01))
	if carry_left > 0.0:
		worn = worn.lerp(KitLook.kit_color(&"plague") * 0.6, 0.5)
	_material.set_shader_parameter("base", worn.lerp(Color.WHITE, _flash * 0.5))


## 1 with all its time before it, or with no end to it. Near the end it flickers.
func light_left() -> float:
	if is_inf(lives):
		return 1.0
	var share: float = clampf(lifetime_left / lives, 0.0, 1.0)
	return share if lifetime_left > FLICKERS or fmod(lifetime_left, 0.4) > 0.2 else 0.0


## It comes up out of the ground, walks by the metre, and goes gray as it is worn down.
func _show(delta: float) -> void:
	_card.scale = Vector3.ONE * big
	_card.position.y = -(1.0 - _up) * def.height * big
	_card.face = face
	_card.flash = _flash * 0.6
	_card.rooted = 0.8 * (1.0 - hp / maxf(max_hp, 0.01)) + (20.0 if carry_left > 0.0 else 0.0)
	_card.ember = light_left()
	var walks: bool = Vector2(velocity.x, velocity.z).length() > 0.4
	var doing: StringName = &"act" if _act_left > 0.0 \
			else (&"rush" if walks else &"ready") if _strikes_soon and _cool < DRAWS_BACK and not charging \
			else &"walk" if walks \
			else &"kneel" if rests_at != null else &"brace" if army and not is_free and army.ranks.is_covering(self) else &"stand"
	_card.take(doing, run.figures.pose_of(sort, doing, step_out / big), run.figures.tuning.blend * (0.4 if doing == &"act" else 1.0))
	_card.show_now(delta)
