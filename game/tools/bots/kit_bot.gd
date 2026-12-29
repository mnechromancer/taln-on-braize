class_name KitBot
extends Node
## Plays the four-kit run (P2-41) through the same buttons a person has:
## KitHands' press, release and walk, the view turned no faster than a wrist
## turns it, and the menus answered with their own rows. It takes one decision
## a beat, uses whatever the kit in his hand can do where most of them are, and
## changes kits now and then. A plain player, not a good one; it never tunes.

const MENU_WAIT := 0.8
## Turning the view, radians in one of the player's seconds.
const TURN := 7.0
## How far in front of the Well they may come before he turns back.
const WATCH := 26.0
## So many of them there are worth turning back for.
const ENOUGH := 5
## How near behind them the Thunderclast has to be before he turns round for it.
const CLAST_NEAR := 26.0

## Seconds between two things he decides to do.
var beat: float = 0.45
## 0 to 1: how near his aim is to what he means.
var skill: float = 0.6
## Seconds with one kit before he takes the next; 0 for never.
var changes_every: float = 18.0
## The kits he picks, first to last; the menu's own order after that.
var picks: Array[StringName] = []
## Every kit waits for him: he turns off what goes on by itself.
var autos: bool = true

var run: KitRun
var menu: KitMenu
var rng := RandomNumberGenerator.new()
## Buttons he has pressed, by name.
var presses: Dictionary[StringName, int] = {}
var throws: int = 0

## He stays with the waves until the breaker comes to him, as Jamison did on 2026-12-27.
var stays_back: bool = false

var _hands: KitHands
var _taln: KitTaln
var _camera: KitCamera
var _swarm: SwarmServer
var _next: float = 0.0
var _menu_left: float = MENU_WAIT
var _in_hand_for: float = 0.0
var _aim: Vector3 = Vector3.ZERO
## What he is holding, and for how much longer: {button, left, to}.
var _holding: Dictionary = {}
var _way: KitWay
var _stone: KitFoeStone
var _shy: float = 0.0
var _under_left: float = 0.0
var _off: Vector3 = Vector3.ZERO


func set_up(of: KitRun, run_seed: int) -> void:
	run = of
	rng.seed = hash("kit_bot%d" % run_seed)
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Before the hands, so what he presses counts this tick.
	process_physics_priority = -20
	_hands = run.hands
	_hands.by_player = false
	_taln = run.taln()
	_camera = run.camera()
	_swarm = run.swarm()
	menu = run.get_node(^"KitMenu")
	_way = KitWay.new(run)


func _physics_process(_delta: float) -> void:
	# The player's seconds: the world may be slowed or stopped.
	var dt: float = 1.0 / Engine.physics_ticks_per_second
	if menu.asks != &"":
		_answer(dt)
		return
	_menu_left = MENU_WAIT
	if run.over or run.hand == null or not _taln.visible and _taln.state == KitTaln.State.DOWN:
		_hands.walk(Vector2.ZERO)
		return
	_in_hand_for += dt
	_next -= dt
	_shy = maxf(0.0, _shy - dt)
	var goal: Vector3 = _goal()
	_go(goal)
	_turn(dt)
	if _taln.state == KitTaln.State.DOWN:
		_holding = {}
		return
	if not _holding.is_empty():
		_hold(dt)
		return
	_under_left -= dt
	if _taln.state == KitTaln.State.UNDER and _under_left <= 0.0:
		_hands.release(&"under")
	if _next <= 0.0 and _decide(goal):
		_next = beat * rng.randf_range(0.7, 1.3)


# --- menus -----------------------------------------------------------------------

func _answer(dt: float) -> void:
	_holding = {}
	_menu_left -= dt
	if _menu_left > 0.0 or not menu.asks in [&"next", &"offer"]:
		return
	var left: Array[Kit] = run.kits.filter(func(kit: Kit) -> bool: return not kit.owned)
	var row: int = 0
	for id in picks:
		var at: int = left.find(run.kit(id))
		if menu.asks == &"next" and at >= 0:
			row = at
			break
	menu.press(row)
	_in_hand_for = 0.0
	_menu_left = MENU_WAIT


# --- where he goes and looks -----------------------------------------------------

## The one nearest the Well, once somebody is near it.
func _threat() -> int:
	var well: Vector3 = run.well_at()
	var best: int = -1
	var least: float = WATCH
	for slot: int in _swarm.indices_in_radius(well, WATCH):
		var off: float = _swarm.get_enemy_position(slot).distance_to(well)
		if off < least:
			least = off
			best = slot
	return best


func _target() -> KitFoeStone:
	var walk := run.story.past as KitWalk
	if walk:
		# What stands in their road, unless the Thunderclast is right behind them.
		if walk.clast_behind() < CLAST_NEAR and not walk.clast_kneels():
			return run.breaker
		var ahead: Array[KitFoeStone] = run.outposts.filter(func(one: KitFoeStone) -> bool: return not one.is_down)
		return ahead[0] if not ahead.is_empty() else null
	if not run.breaker.is_shut:
		return null if run.breaker.is_down or (stays_back and not run.breaker_walks) else run.breaker
	# The one he began on, until it is down.
	if _stone and not _stone.is_down:
		return _stone
	_stone = null
	for stone in run.outposts:
		if not stone.is_down and (_stone == null or stone.gap_to(_taln.global_position) < _stone.gap_to(_taln.global_position)):
			_stone = stone
	return _stone


## The next stone he can pay for: those by the Well first, then down his road.
func _seam_to_fill() -> KitSeam:
	var earth: EarthKit = run.earth()
	if not earth.knows(EarthKit.TOWER):
		return null
	var best: KitSeam = null
	var least: float = INF
	for seam: KitSeam in run.seams_near(_taln.global_position, 45.0):
		if not seam.is_open() or earth.stone < EarthKit.TOWERS[seam.kind].cost:
			continue
		var off: float = seam.global_position.distance_to(run.well_at())
		if off < least and (off < 46.0 or seam.global_position.distance_to(_taln.global_position) < 10.0):
			least = off
			best = seam
	return best


func _goal() -> Vector3:
	var me: Vector3 = _taln.global_position
	for slam: Dictionary in run._slams:
		var out: Vector3 = me - (slam.at as Vector3)
		out.y = 0.0
		if out.length() < run.tuning.slam_radius + 1.0:
			return me + (out.normalized() if out.length() > 0.1 else Vector3.RIGHT) * 6.0
	# On Roshar: out of the storm, or where his copies go away from the town.
	var safe: Variant = run.story.past.safe_place(me) if run.story.past else null
	if safe != null:
		return safe
	# Off the ground that won't hold him.
	for hole in run.story.holes:
		var out: Vector3 = me - hole.at
		out.y = 0.0
		if out.length() < run.story.station.hole_radius + 0.5:
			return me + (out.normalized() if out.length() > 0.1 else Vector3.RIGHT) * 4.0
	if _shy > 0.0:
		return me + (run.well_at() - me).normalized() * 8.0
	var seam: KitSeam = _seam_to_fill() if run.hand == run.earth() else null
	if seam:
		return seam.global_position
	var threat: int = _threat()
	if threat >= 0 and _swarm.query_count_in_radius(run.well_at(), WATCH) >= ENOUGH:
		var at: Vector3 = _swarm.get_enemy_position(threat)
		return at.move_toward(run.well_at(), 4.0 if run.hand != run.plague() else 12.0)
	# He is told of them from farther away, and goes back.
	if run.watch.warns:
		return run.watch.nearest.move_toward(run.well_at(), 4.0)
	var stone: KitFoeStone = _target()
	if stone == null:
		return Vector3(0.0, 0.0, -20.0) if not run.story.past is KitWalk else run.well_at() + (run.story.past as KitWalk).heading((run.story.past as KitWalk).along) * 14.0
	var off: float = stone.radius + 1.6
	if run.hand == run.plague():
		off = 24.0
	elif run.hand == run.summon():
		off = 15.0
	elif run.hand == run.earth() and run.hand.knows(EarthKit.PUSH) and (run.earth().stone >= 5.0 or _has_a_wall()):
		# With nothing to push he goes up to it: his spikes cost no stone.
		off = 12.0
	var from: Vector3 = stone.global_position
	if run.hand == run.plague():
		# Near enough that no wall stands between him and the stone.
		while off > stone.radius + 4.0 and _is_walled(from, stone.radius + 1.5, off):
			off -= 2.0
	return Vector3(from.x, 0.0, from.z + off)


func _has_a_wall() -> bool:
	return run.earth().walls.any(func(w: KitWall) -> bool:
		return not w.is_going() and w.middle().distance_to(_taln.global_position) < 14.0)


## Whether something stands on the way out from a stone, toward the Well.
func _is_walled(from: Vector3, near: float, far: float) -> bool:
	var ground: StationGround = run.get_node(^"StationGround")
	for i in ceili(far - near) + 1:
		if ground.is_blocked_at(from.x, from.z + minf(near + i, far)):
			return true
	return false


func _go(goal: Vector3) -> void:
	var me: Vector3 = _taln.global_position
	var by := Vector3(goal.x - me.x, 0.0, goal.z - me.z)
	if _taln.state != KitTaln.State.UNDER:
		by = _way.next(me, goal, 1.0 / Engine.physics_ticks_per_second) - me
		by.y = 0.0
	if by.length() < 1.5:
		_hands.walk(Vector2.ZERO)
		return
	by = by.normalized()
	var ahead: Vector3 = KitTaln.way(_camera.yaw)
	_hands.walk(Vector2(by.dot(Vector3(-ahead.z, 0.0, ahead.x)), by.dot(ahead)))


func _turn(dt: float) -> void:
	var to: Vector3 = _aim - _taln.global_position
	to.y = 0.0
	if to.length() > 0.5:
		_camera.yaw = rotate_toward(_camera.yaw, KitTaln.bearing_of(to), TURN * dt)
	_camera.aim_override = _aim + _off


## He means to hit this; how near he comes is his skill.
func _look(at: Vector3) -> void:
	_aim = at
	var far: float = at.distance_to(_taln.global_position)
	var miss: float = (1.0 - skill) * 0.025 * far
	_off = Vector3(rng.randfn(0.0, miss), rng.randfn(0.0, miss * 0.5), rng.randfn(0.0, miss))


# --- what he does ----------------------------------------------------------------

func _press(button: StringName) -> void:
	presses[button] = presses.get(button, 0) + 1
	_hands.press(button)


func _tap(button: StringName) -> void:
	_press(button)
	_hands.release(button)


## He keeps it down this long, then lets go looking at to.
func _start_holding(button: StringName, seconds: float, to: Vector3) -> void:
	_press(button)
	_holding = {"button": button, "left": seconds, "to": to}


func _hold(dt: float) -> void:
	_holding.left -= dt
	var to: Vector3 = _holding.to
	if to.distance_to(_aim) > 0.1:
		_look(to)
	if _holding.button == &"right" and run.hand == run.meteor():
		var meteor: MeteorKit = run.meteor()
		var far: float = Vector2(to.x - _taln.global_position.x, to.z - _taln.global_position.z).length()
		if meteor.wound >= 0.0 and meteor.reach(meteor.wound) >= far:
			_holding.left = minf(_holding.left, 0.0)
	if _holding.left <= 0.0:
		_hands.release(_holding.button)
		_holding = {}


## Who is worth aiming at: near, awake, and not yet ill if he is Plaguebringer.
func _nearest(most: float) -> int:
	var me: Vector3 = _taln.global_position
	var best: int = -1
	var least: float = INF
	for slot: int in _swarm.indices_in_radius(me, most):
		var off: float = _swarm.get_enemy_position(slot).distance_to(me)
		if run.hand == run.plague() and _swarm.is_enemy_infected(slot):
			off += 30.0
		if off < least:
			least = off
			best = slot
	return best


## True: he did something, and the next thing waits a beat.
func _decide(goal: Vector3) -> bool:
	if not autos:
		for i in run.kits.size():
			if run.kits[i].owned and run.kits[i].auto_on:
				_tap(KitHands.AUTO[i])
				return true
	var me: Vector3 = _taln.global_position
	if _taln.state == KitTaln.State.AIR:
		return _in_the_air()
	if _taln.state == KitTaln.State.UNDER:
		if not _hands.held(&"left"):
			_press(&"left")
		return true
	var close: int = _swarm.query_count_in_radius(me, 3.0)
	if _taln.health.current < _taln.health.tuning.max_health * 0.4 and close > 0 and _shy <= 0.0:
		_shy = 2.0
		_hands.release(&"left")
		_hands.release(&"right")
		if rng.randf() < 0.5:
			_press(&"under")
			_under_left = 1.6
		else:
			_tap(&"space")
		return true
	if close > 7 and rng.randf() < 0.4:
		_hands.release(&"left")
		_press(&"under")
		_under_left = 1.2
		return true
	if changes_every > 0.0 and _in_hand_for > changes_every and run.owned_kits().size() > 1:
		_in_hand_for = 0.0
		_tap(&"next")
		return true
	# Without a throw of his own, under the map is the quick way there.
	if not run.meteor().owned and goal.distance_to(me) > 26.0 and close == 0:
		_hands.release(&"left")
		_hands.release(&"right")
		_press(&"under")
		_under_left = minf(4.0, (goal.distance_to(me) - 8.0) / _taln.body.under_speed)
		return true
	match run.hand.id:
		&"meteor":
			return _meteor(goal)
		&"plague":
			return _plague()
		&"earth":
			return _earth()
	return _summon()


func _in_the_air() -> bool:
	if run.meteor().thrown and _taln.velocity.y < 0.0 and not _taln.dropping \
			and _swarm.query_count_in_radius(Vector3(_taln.global_position.x, 0.0, _taln.global_position.z), 3.0) > 3:
		_tap(&"space")
		return true
	return false


## The left button stays down while there is somebody for it.
func _basic(at: Variant) -> void:
	if at == null:
		_hands.release(&"left")
		return
	_look(at)
	if not _hands.held(&"left"):
		_press(&"left")


func _meteor(goal: Vector3) -> bool:
	var me: Vector3 = _taln.global_position
	var stone: KitFoeStone = _target()
	var crowd: Dictionary = run.meteor().thickest(6.0, 45.0, 3.5, 4)
	var to: Variant = null
	if not crowd.is_empty():
		to = crowd.at
	elif stone and stone.gap_to(me) < 55.0 and stone.gap_to(me) > 5.0:
		to = stone.global_position + (me - stone.global_position).normalized() * (stone.radius + 0.8)
	elif goal.distance_to(me) > 26.0:
		to = me.move_toward(goal, 26.0)
	if to != null and rng.randf() < 0.75:
		_hands.release(&"left")
		_look(to)
		throws += 1
		_start_holding(&"right", 1.5, to)
		return true
	if run.hand.knows(MeteorKit.CAIRN) and run.hand.is_ready(MeteorKit.CAIRN) and not crowd.is_empty() and crowd.count > 5:
		_look(crowd.at)
		_tap(&"q")
		return true
	var slot: int = _nearest(4.5)
	if slot >= 0:
		_basic(_swarm.get_enemy_position(slot))
	elif stone and stone.gap_to(me) < 3.0:
		_basic(stone.global_position)
	else:
		_basic(null)
		_look(goal)
	return true


func _plague() -> bool:
	var plague: PlagueKit = run.plague()
	var me: Vector3 = _taln.global_position
	var ill: int = _swarm.get_infected_count()
	if plague.knows(PlagueKit.BURST) and plague.is_ready(PlagueKit.BURST) and ill > 7:
		_tap(&"e")
		return true
	if plague.knows(PlagueKit.SPORES) and plague.is_ready(PlagueKit.SPORES):
		var crowd: Dictionary = plague.thickest(5.0, 45.0, 4.0, 5)
		if not crowd.is_empty():
			_look(crowd.at)
			_tap(&"q")
			return true
	var slot: int = _nearest(58.0)
	var eye: Variant = null
	for stone in run.foe_stones():
		for i in stone.eyes.size():
			if stone.open_left[i] > 0.4 and stone.eye_at(i).distance_to(me) < 75.0:
				eye = stone.eye_at(i)
	if slot < 0 and eye == null:
		_basic(null)
		if plague.sighted:
			_hands.release(&"right")
		var goal: KitFoeStone = _target()
		if goal and goal.gap_to(me) < 60.0:
			_basic(goal.middle())
		return true
	var near_by: bool = slot >= 0 and _swarm.get_enemy_position(slot).distance_to(me) < 7.0
	if near_by and plague.sighted:
		_hands.release(&"right")
		return true
	if not near_by and not plague.sighted:
		if _hands.held(&"right"):
			_hands.release(&"right")
		elif _camera.view == KitCamera.View.BEHIND:
			_press(&"right")
			return true
	if eye != null and not near_by:
		_basic(eye)
	else:
		var at: Vector3 = _swarm.get_enemy_position(slot)
		at += _swarm.get_enemy_velocity(slot) * at.distance_to(me) / PlagueKit.THORN_SPEED
		_basic(at + Vector3.UP * (1.4 if rng.randf() < skill else 0.8))
	return true


func _earth() -> bool:
	var earth: EarthKit = run.earth()
	var me: Vector3 = _taln.global_position
	if earth.knows(EarthKit.TOWER):
		var seam: KitSeam = run.seam_near(me, earth.tuning.tower_find)
		if seam and earth.stone >= EarthKit.TOWERS[seam.kind].cost:
			_look(seam.global_position)
			_tap(&"q")
			return true
	var crowd: Dictionary = earth.thickest(4.0, earth.tuning.wall_range, 5.0, 4)
	if earth.knows(EarthKit.PUSH) and earth.is_ready(EarthKit.PUSH) and not earth.walls.is_empty() and rng.randf() < 0.5:
		for wall in earth.walls:
			if not wall.is_going() and wall.middle().distance_to(me) < earth.tuning.push_find \
					and _swarm.query_count_in_radius(wall.middle(), 6.0) > 2:
				_look(wall.middle())
				_tap(&"e")
				return true
	if not crowd.is_empty() and earth.stone >= 6.0 and earth.walls.size() < 5:
		var at: Vector3 = (crowd.at as Vector3).move_toward(me, 3.0)
		var across: Vector3 = (crowd.at as Vector3 - me).normalized().rotated(Vector3.UP, PI * 0.5) * 4.0
		_hands.release(&"left")
		_look(at - across)
		_camera.aim_override = at - across
		_start_holding(&"right", 0.3, at + across)
		return true
	var slot: int = _nearest(6.0)
	var stone: KitFoeStone = _target()
	# At an outpost: a wall between them, then into it.
	if stone and earth.knows(EarthKit.PUSH) and stone.gap_to(me) > 3.5 and stone.gap_to(me) < 15.0:
		var to: Vector3 = (stone.global_position - me).normalized()
		to = Vector3(to.x, 0.0, to.z).normalized()
		for wall in earth.walls:
			if earth.is_ready(EarthKit.PUSH) and not wall.is_going() and wall.middle().distance_to(me) < earth.tuning.push_find - 0.5 \
					and (wall.middle() - me).normalized().dot(to) > 0.8:
				_look(stone.global_position)
				_tap(&"e")
				return true
		if earth.stone >= 5.0:
			var side: Vector3 = to.rotated(Vector3.UP, PI * 0.5) * 3.0
			_hands.release(&"left")
			_look(me + to * 3.4 - side)
			_camera.aim_override = _aim
			_start_holding(&"right", 0.3, me + to * 3.4 + side)
			return true
	if slot >= 0:
		_basic(_swarm.get_enemy_position(slot))
	elif stone and stone.gap_to(me) < 4.0:
		_basic(stone.global_position)
	else:
		_basic(null)
	return true


func _summon() -> bool:
	var summon: SummonKit = run.summon()
	var me: Vector3 = _taln.global_position
	if summon.taken() + 0.99 <= summon.room() and summon.motes >= SummonKit.UNITS[summon.scarcest()].cost:
		_tap(&"q")
		return true
	var stone: KitFoeStone = _target()
	if summon.knows(SummonKit.GIANT) and summon.is_ready(SummonKit.GIANT) and summon.army().size() > 7 \
			and stone and stone.gap_to(me) < 18.0:
		_tap(&"e")
		return true
	if summon.army().size() > 3 and rng.randf() < 0.15:
		var slot_near: int = _threat()
		var at: Vector3 = _swarm.get_enemy_position(slot_near) if slot_near >= 0 else me
		if slot_near < 0 and stone and stone.gap_to(me) < summon.tuning.send_range:
			at = stone.global_position + Vector3.BACK * (stone.radius + 1.5)
		if at != me:
			_hands.release(&"left")
			_look(at + Vector3.LEFT * 3.0)
			_camera.aim_override = at + Vector3.LEFT * 3.0
			_start_holding(&"right", 0.3, at + Vector3.RIGHT * 3.0)
			return true
	var slot: int = _nearest(summon.tuning.bolt_range)
	if slot >= 0:
		_basic(_swarm.get_enemy_position(slot) + Vector3.UP * 0.9)
	elif stone and stone.gap_to(me) < summon.tuning.bolt_range:
		_basic(stone.middle())
	else:
		_basic(null)
	return true
