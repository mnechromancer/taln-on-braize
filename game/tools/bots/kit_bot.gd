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
## As near the Well as this they are past him, if he is up on a stone.
const PAST_HIM := 60.0
## How near behind them the Thunderclast has to be before he turns round for it.
const CLAST_NEAR := 26.0
## In the lake he goes to whoever runs, if it is no farther than this.
const GUARDS_WITHIN := 60.0
## What it takes to bring a walker down.
const A_WALKER := 9.0
## So much off a Fortress or the Thunderclast is worth as much as one of them.
const OF_A_STONE := 10.0

## Seconds between two things he decides to do.
var beat: float = 0.45
## 0 to 1: how near his aim is to what he means.
var skill: float = 0.6
## Seconds with one kit before he takes the next; 0 for never.
var changes_every: float = 18.0
## The kits he picks, first to last; the menu's own order after that.
var picks: Array[StringName] = []
## Which of a kit's two ways he picks; by the seed for a kit with none here.
var knacks: Array[StringName] = []
## Every kit waits for him: he turns off what goes on by itself.
var autos: bool = true

var run: KitRun
var menu: KitMenu
var rng := RandomNumberGenerator.new()
## Buttons he has pressed, by name.
var presses: Dictionary[StringName, int] = {}
var throws: int = 0
## Throws by way of a stone, and those he came off again.
var banked: int = 0
var came_off: int = 0
## Seconds he was Plaguebringer, and how many of them up high.
var as_plague: float = 0.0
var up_high: float = 0.0

## He stays with the waves until the breaker comes to him, as Jamison did on 2026-12-27.
var stays_back: bool = false
## As Meteor he throws himself at stones to come off them faster, and picks the way out.
var banks: bool = false
## As Plaguebringer he comes up on top of a stone and shoots from there.
var climbs: bool = false
## So many of his first soldiers he sends to the Well, and leaves them there (P2-158).
var leaves: int = 0
## Seconds before he does something about standing in what the Thunderclast has marked.
var late: float = 0.0
## He gets up on a Thunderclast that walks, from below, and as Meteor again from the
## air it threw him into (P2-146).
var rides: bool = true
## In the ring of the one that comes up out of the ground he goes under the map, and
## comes up in the middle of it (P2-86).
var bursts: bool = false
## He goes after a Fused with whatever has put none of its lights out yet (P2-173); off:
## as after anybody else.
var knows_lights: bool = true
## How far from a Fortress he stands as Plaguebringer. It throws 25 m.
var thorns_from: float = 32.0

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
## Beats in a row in which there was nothing for Meteor to do.
var _idle: int = 0
var _shy: float = 0.0
var _marked_for: float = 0.0
var _under_left: float = 0.0
var _bind_after: float = 0.0
## He is under the map to come up below the Thunderclast.
var _to_ride: bool = false
var _off: Vector3 = Vector3.ZERO
## Whom he wants to land on once he is off the stone; null: he hasn't thrown himself at one.
var _past: Variant = null
## Where he wants to come up and shoot from, and for how long that is settled.
var _perch: Variant = null
var _perch_left: float = 0.0


## What he likes to put his points into (P2-176), and what he bought on this run.
var policy: ModePolicy
var bought: Array[StringName] = []


func set_up(of: KitRun, run_seed: int) -> void:
	run = of
	if policy == null:
		policy = ModePolicy.new(run_seed)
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
	if run.hand == run.plague():
		as_plague += dt
		up_high += dt if run.is_up_high() else 0.0
		_perch_left -= dt
		if climbs and _perch_left <= 0.0:
			_perch_left = 4.0
			_perch = _place_up_high()
	else:
		_perch = null
	if run.story.is_quiet():
		_at_the_wall(dt)
		return
	_shy = maxf(0.0, _shy - dt)
	if bursts and _bursts():
		return
	if rides and _rides(dt):
		return
	var goal: Vector3 = _goal()
	_go(goal)
	_turn(dt)
	if _taln.state == KitTaln.State.DOWN:
		_holding = {}
		return
	if not _holding.is_empty():
		_hold(dt)
		return
	if _past != null and _taln.state == KitTaln.State.AIR:
		# He can't wait a beat for this one.
		_next = 0.0
	_slides_left -= dt
	if _slides_left <= 0.0 and _hands.held(&"space"):
		_hands.release(&"space")
	_under_left -= dt
	if _taln.state == KitTaln.State.UNDER and _under_left <= 0.0:
		_hands.release(&"under")
	if _past != null and _taln.state != KitTaln.State.AIR:
		_past = null
		_hands.release(&"right")
	if _next <= 0.0 and _decide(goal):
		_next = beat * rng.randf_range(0.7, 1.3)


## Whether he is in its ring for that, and does it.
func _bursts() -> bool:
	var grip := run.habit as KitGrip
	if grip == null or run.breaker.is_down:
		return false
	var off: float = run.breaker.global_position.distance_to(_taln.global_position)
	var is_down_there: bool = _taln.state == KitTaln.State.UNDER
	var closes: bool = grip.step == KitHabit.RUNS or grip.is_set()
	if is_down_there and (grip.step == KitHabit.STUCK and not grip.is_open or not closes and grip.step != KitHabit.MARKS):
		if off < 2.0 or grip.step != KitHabit.STUCK:
			_hands.release(&"under")
	elif not closes or off > KitGrip.tuning.wide or not (is_down_there or _taln.state == KitTaln.State.GROUND and _taln.under_left <= 0.0):
		return false
	elif not is_down_there and grip.left < 0.5:
		_holding = {}
		_press(&"under")
		_under_left = 3.0
	_go(run.breaker.global_position)
	return true


## Up on it, or on his way there. Not while they are getting into the Well.
func _rides(dt: float) -> bool:
	var ride: KitRide = run.ride
	var it: KitFoeStone = run.breaker
	var me: Vector3 = _taln.global_position
	var off: float = Vector2(it.global_position.x - me.x, it.global_position.z - me.z).length()
	if ride.is_on:
		_holding = {}
		_hands.walk(Vector2.ZERO)
		_hands.release(&"right")
		var crowd: Dictionary = run.meteor().thickest(6.0, 24.0, 5.0, 4)
		_look(crowd.at if not crowd.is_empty() else me + run.breaker_way * 18.0)
		_turn(dt)
		_next -= dt
		if _next <= 0.0 and not _hands.held(&"left"):
			_next = beat
			_press(&"left")
		return true
	if not ride.is_there():
		return false
	if _taln.state == KitTaln.State.AIR and off < it.radius + 0.5 and me.y > it.tall() + 3.0 and _taln.velocity.y < 0.0 and run.meteor().thrown and not _taln.dropping:
		_tap(&"space")
		return true
	if _taln.state == KitTaln.State.UNDER and _to_ride:
		_go(it.global_position)
		if off < it.radius * 0.6 or _under_left <= 0.0:
			_to_ride = false
			_hands.release(&"under")
		_under_left -= dt
		return true
	_to_ride = false
	if _taln.state != KitTaln.State.GROUND or _taln.under_left > 0.0 or off > 18.0 or _next > 0.0 or run.watch.presses and not run.watch.stone_is_near:
		return false
	_holding = {}
	_hands.release(&"left")
	_hands.release(&"right")
	_press(&"under")
	_to_ride = _taln.state == KitTaln.State.UNDER
	_under_left = 3.0
	_next = beat
	return _to_ride


## The end of the whole way: he goes to his wall and makes his mark.
func _at_the_wall(dt: float) -> void:
	_holding = {}
	for button: StringName in [&"left", &"right", &"q", &"e", &"r", &"under"]:
		_hands.release(button)
	var it: KitMarch = run.story.march
	_look(it.wall_at())
	_turn(dt)
	if it.takes_mark():
		_hands.walk(Vector2.ZERO)
		_next -= dt
		if _next <= 0.0:
			_next = beat
			_tap(&"f")
	else:
		_go(it.wall_at() + Vector3(0.0, 0.0, 2.0) if it.wants_wall() else _taln.global_position)


# --- menus -----------------------------------------------------------------------

func _answer(dt: float) -> void:
	_holding = {}
	_menu_left -= dt
	if _menu_left > 0.0 or not menu.asks in [&"next", &"offer", &"knack", &"tree", &"break"]:
		return
	if menu.asks == &"tree":
		# A point he has just earned.
		var kits: Array[StringName] = []
		kits.assign(run.owned_kits().map(func(kit: Kit) -> StringName: return kit.id))
		bought.append_array(policy.spend(kits))
		if run.story.chapter:
			run.story.chapter.give_more()
		menu.press(menu._rows.size() - 1)
		_menu_left = MENU_WAIT
		return
	if menu.asks == &"break":
		# No, until he has nothing left.
		menu.press(rng.randi() % (menu._rows.size() - 1))
		_menu_left = MENU_WAIT
		return
	var left: Array[Kit] = run.kits.filter(func(kit: Kit) -> bool: return not kit.owned)
	var row: int = 0
	for id in picks:
		var at: int = left.find(run.kit(id))
		if menu.asks == &"next" and at >= 0:
			row = at
			break
	if menu.asks == &"knack":
		var ways: Array[StringName] = menu.knacks
		var meant: Array[StringName] = ways.filter(func(id: StringName) -> bool: return knacks.has(id))
		row = ways.find(meant[0]) if not meant.is_empty() else rng.randi() % ways.size()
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
	if run.practice.on:
		return run.goal_stone()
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
	var aside: Variant = run.clear_of_marks(me, 1.0)
	_marked_for = _marked_for + 1.0 / Engine.physics_ticks_per_second if aside != null else 0.0
	if aside != null and _marked_for > late:
		return me + (aside - me).normalized() * 6.0
	if _shy <= 0.0 and _practised(2.0) != null:
		return _practised(2.0)
	# On Roshar: out of the storm, or where his copies go away from the town.
	var safe: Variant = run.story.past.safe_place(me) if run.story.past else null
	if safe != null:
		return safe
	# In the lake: whoever runs from one of them.
	var lake := run.story.past as KitLake
	if lake and lake.in_need(me) != null and run.hand != run.plague():
		var runs: Vector3 = lake.in_need(me)
		if runs.distance_to(me) < GUARDS_WITHIN:
			return runs
	# Off the ground that won't hold him.
	for hole in run.story.holes:
		var out: Vector3 = me - hole.at
		out.y = 0.0
		if out.length() < run.story.by(KitStation.Rule.FOOTING).hole_radius + 0.5:
			return me + (out.normalized() if out.length() > 0.1 else Vector3.RIGHT) * 4.0
	if _shy > 0.0:
		return me + (run.well_at() - me).normalized() * 8.0
	var seam: KitSeam = _seam_to_fill() if run.hand == run.earth() else null
	if seam:
		return seam.global_position
	var threat: int = _threat()
	if _perch != null:
		return _perch
	if threat >= 0 and _swarm.query_count_in_radius(run.well_at(), WATCH) >= ENOUGH:
		var at: Vector3 = _swarm.get_enemy_position(threat)
		return at.move_toward(run.well_at(), 4.0 if run.hand != run.plague() else 12.0)
	# He is told of them from farther away, and goes back.
	if run.watch.warns:
		return run.watch.nearest.move_toward(run.well_at(), 4.0)
	var one: KitFused.One = _fused()
	if one:
		return one.at if one.type != KitFused.LIFTER or run.hand != run.plague() else one.at.move_toward(run.well_at(), 9.0)
	var stone: KitFoeStone = _target()
	if stone == null:
		return Vector3(0.0, 0.0, -20.0) if not run.story.past is KitWalk else run.well_at() + (run.story.past as KitWalk).heading((run.story.past as KitWalk).along) * 14.0
	var off: float = stone.radius + 1.6
	if run.hand == run.plague():
		off = thorns_from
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


## On top of which stone he sees what he goes for, and is near enough: not far
## to go, and about as far off as he likes it. null if there is none.
func _place_up_high() -> Variant:
	var target: KitFoeStone = _target()
	var me: Vector3 = _taln.global_position
	var aim: Vector3 = target.global_position if target else Vector3.INF
	# Up there nobody comes for him: whoever is on the way to the Well goes first.
	if _swarm.query_count_in_radius(run.well_at(), PAST_HIM) >= ENOUGH:
		var least_off: float = INF
		for slot: int in _swarm.indices_in_radius(run.well_at(), PAST_HIM):
			var there: Vector3 = _swarm.get_enemy_position(slot)
			if there.distance_to(run.well_at()) < least_off:
				least_off = there.distance_to(run.well_at())
				aim = there
		target = null
	if aim == Vector3.INF:
		return null
	var best: Variant = null
	var least: float = 45.0
	var space: PhysicsDirectSpaceState3D = _taln.get_world_3d().direct_space_state
	for one: Node in run.get_node(^"Map").get_children():
		var stone := one as KitStone
		if stone == null or stone.height < KitRun.HIGH or not run.pillars.stands(stone):
			continue
		# On high ground, the place on it that is as far off as he likes.
		var wanted: Vector3 = aim + (me - aim).slide(Vector3.UP).normalized() * 24.0
		var at: Vector3 = stone.stand_on(wanted, 1.2)
		var off: float = Vector2(at.x - aim.x, at.z - aim.z).length()
		var costs: float = Vector2(at.x - me.x, at.z - me.z).length() * 0.6 + absf(off - 24.0)
		if off < 9.0 or costs > least:
			continue
		var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, target.middle() if target else aim + Vector3.UP, KitRun.WALL_LAYER)
		query.exclude = [_taln.get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty() and (target == null or hit.collider != target):
			continue
		least = costs
		best = at
	return best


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
	if _past != null and _taln.state == KitTaln.State.AIR:
		# On his way to a stone he lets himself fly.
		_hands.walk(Vector2.ZERO)
		return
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
		# He has the mouse: the view doesn't come round by itself.
		_camera.come_round(NAN)
		_camera.yaw = rotate_toward(_camera.yaw, KitTaln.bearing_of(to), TURN * dt)
	_camera.aim_override = _aim + _off
	if _camera.sighted:
		# Through the sight it is all he sees, so up and down as well.
		var eye: Vector3 = _camera.view_camera().global_position
		var up: float = atan2(_aim.y - eye.y, Vector2(_aim.x - eye.x, _aim.z - eye.z).length())
		_camera.turn(0.0, clampf(up - _camera.pitch, -TURN * dt, TURN * dt))
	else:
		_camera.level()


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
	if _on_a_fused():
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
	if _perch != null and goal == _perch and Vector2(goal.x - me.x, goal.z - me.z).length() > 2.5 and _taln.under_left <= 0.0:
		_hands.release(&"left")
		_hands.release(&"right")
		_press(&"under")
		_under_left = Vector2(goal.x - me.x, goal.z - me.z).length() / _taln.body.under_speed + 0.2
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


## What a landing there is worth: how many it hits, and how much of a walker's
## Health it takes off each.
func _worth(at: Vector3, speed: float) -> float:
	var meteor: MeteorKit = run.meteor()
	var worth: float = _swarm.query_count_in_radius(Vector3(at.x, 0.0, at.z), meteor.radius_at(speed)) * minf(1.0, meteor.damage_at(speed) / A_WALKER)
	if not run.foe_stones_within(at, meteor.radius_at(speed)).is_empty():
		worth += meteor.damage_at(speed) * meteor.tuning.stone_mult / OF_A_STONE
	return worth


## The stone to throw himself at, as the place just behind it, if that does more
## in the time it takes than a throw straight at them: whoever it falls on, and
## whoever he comes down on once he is off it. null if none does.
func _stone_on_the_way(to: Vector3) -> Variant:
	var meteor: MeteorKit = run.meteor()
	var me: Vector3 = _taln.global_position
	var g: float = _taln.body.gravity
	var there: Vector3 = meteor.velocity_to(to)
	var best: Variant = null
	var most: float = _worth(to, there.length()) / (2.0 * there.y / g + beat)
	for stone: Node in run.get_node(^"Map").get_children():
		if not stone is KitStone:
			continue
		var middle: Vector3 = (stone as KitStone).global_position
		middle.y = 0.0
		var off: float = middle.distance_to(me)
		if off < 7.0 or off > 45.0 or not run.pillars.stands(stone as KitStone):
			continue
		# Thrown at the stone itself he would land on top. Just behind it, and he comes into its face.
		var toward: Vector3 = (middle - me).slide(Vector3.UP).normalized()
		var at: Vector3 = middle + toward * (maxf((stone as KitStone).radius, (stone as KitStone).size.length() * 0.5) + 0.8)
		if run.top_of(at) > 0.1:
			continue
		var start: Vector3 = meteor.velocity_to(at)
		var came: Array = [Vector3.ZERO, Vector3.ZERO]
		var way: Dictionary = _taln.foresee(start, func(going: Vector3, normal: Vector3, what: Object) -> Vector3:
			if what == stone and (came[0] as Vector3).is_zero_approx():
				came[0] = going
				came[1] = normal
			return Vector3.ZERO)
		if (came[0] as Vector3).is_zero_approx():
			continue
		var from: Vector3 = (way.hits as PackedVector3Array)[0]
		var takes: float = from.distance_to(me) / Vector2(start.x, start.z).length() + beat
		var worth: float = 0.0
		if run.pillars.would_fall(stone, came[0]):
			var line: Array[Vector3] = KitPillars.line_of(stone as KitStone, toward)
			for slot: int in _swarm.indices_in_radius((line[0] + line[1]) * 0.5, 17.0):
				# They walk on while he flies and while it falls.
				var who: Vector3 = _swarm.get_enemy_position(slot) + _swarm.get_enemy_velocity(slot) * (takes - beat + KitPillars.tuning.seconds)
				if KitPillars.is_under(stone as KitStone, toward, who):
					worth += 1.0
			for foe: KitFoeStone in run.foe_stones():
				var at_foot := Vector3(foe.global_position.x, 0.0, foe.global_position.z)
				if Geometry3D.get_closest_point_to_segment(at_foot, line[0], line[0] + toward * 5.7).distance_to(at_foot) < foe.radius + KitPillars.tuning.wide * 0.5:
					worth += KitPillars.tuning.stone_damage / OF_A_STONE
		var out: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z)
		var fast: float = minf(Vector2(came[0].x, came[0].z).length() * meteor.tuning.bounce_keep * meteor.tuning.catch_keep, _taln.body.top_speed)
		var up: float = maxf(6.0, 4.0 + fast * 0.24)
		# He has to get that far; if he would go farther, he drops.
		if out.normalized().dot(came[1]) > 0.12 and fast * (up + sqrt(up * up + 2.0 * g * from.y)) / g > out.length() - 2.0:
			# By then they are somewhere else, half of the time.
			worth += _worth(to, sqrt(fast * fast + up * up + 2.0 * g * from.y)) * 0.5
			takes += out.length() / fast
		if worth / takes > most:
			most = worth / takes
			best = at
	return best


## Off a stone: right held as he hits it, the view round to where he wants to go, and let go.
func _bank() -> bool:
	var meteor: MeteorKit = run.meteor()
	if meteor.caught:
		_look(_past)
		var to: Vector3 = (_past as Vector3) - _taln.global_position
		if absf(angle_difference(_camera.yaw, KitTaln.bearing_of(to))) < 0.12:
			came_off += 1
			_hands.release(&"right")
			_past = null
		return true
	if not _hands.held(&"right"):
		_press(&"right")
	return true


func _in_the_air() -> bool:
	if _past != null and run.hand == run.meteor():
		return _bank()
	var one: KitFused.One = _fused()
	if run.hand == run.meteor() and run.meteor().has_way(KitKnack.HANG) and not run.meteor()._has_hung and _holding.is_empty() \
			and one and not run.fused.is_under(one) and (one.does == KitFused.Does.OPEN or run.meteor().arts[KitKnack.HANG] not in one.out):
		_start_holding(&"right", 0.4, one.at)
		return true
	if run.meteor().thrown and _taln.velocity.y < 0.0 and not _taln.dropping \
			and _swarm.query_count_in_radius(Vector3(_taln.global_position.x, 0.0, _taln.global_position.z), 3.0) > 3:
		if run.hand == run.meteor() and run.meteor().has_way(KitKnack.SLIDE):
			_press(&"space")
			_slides_left = 1.5
		else:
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


## Whoever he practises on (P2-147) has nobody round him worth a landing, and he throws
## himself at him all the same: from this far off.
func _practised(least: float) -> Variant:
	if not run.practice.on or run.practice.stone or run.practice.what == KitPractice.CROWD:
		return null
	var there: Array[KitFoes.Foe] = run.foes.nearest_of(run.practice.what)
	return there[0].at if not there.is_empty() and there[0].at.distance_to(_taln.global_position) > least else null


func _meteor(goal: Vector3) -> bool:
	var me: Vector3 = _taln.global_position
	var stone: KitFoeStone = _target()
	var crowd: Dictionary = run.meteor().thickest(6.0, 45.0, 3.5, 4)
	var to: Variant = null
	var one: Variant = _practised(6.0)
	if not crowd.is_empty():
		to = crowd.at
	elif one != null:
		to = one
	elif stone and stone.gap_to(me) < 55.0 and stone.gap_to(me) > 5.0:
		to = stone.global_position + (me - stone.global_position).normalized() * (stone.radius + 0.8)
	elif goal.distance_to(me) > 26.0:
		to = me.move_toward(goal, 26.0)
	if to == null and _idle >= 3 and stone:
		# Too near to throw himself, too far to strike, with a wall of his in between: over it.
		_idle = 0
		_look(stone.global_position)
		throws += 1
		_start_holding(&"right", 1.5, stone.global_position + (me - stone.global_position).normalized() * (stone.radius + 0.8))
		return true
	var by: Variant = _stone_on_the_way(to) if banks and to != null else null
	if by != null:
		_hands.release(&"left")
		_look(by)
		throws += 1
		banked += 1
		_past = to
		_start_holding(&"right", 1.5, by)
		return true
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
		_idle += 1
		return true
	_idle = 0
	return true


## It goes along the ground with the button down for so long yet (KitKnack.SLIDE).
var _slides_left: float = 0.0


## The Fused he goes after: the nearest he has met, if it isn't too far off.
func _fused() -> KitFused.One:
	var known: Array[KitFoes.Foe] = run.fused.known() if knows_lights else ([] as Array[KitFoes.Foe])
	return known[0] as KitFused.One if not known.is_empty() and known[0].at.distance_to(_taln.global_position) < 45.0 else null


## Something it doesn't know yet, or anything at all while it is open. He takes another kit
## for it if he has to.
func _on_a_fused() -> bool:
	var one: KitFused.One = _fused()
	if one == null or run.fused.is_under(one):
		return false
	var me: Vector3 = _taln.global_position
	var off: float = Vector2(one.at.x - me.x, one.at.z - me.z).length()
	var is_open: bool = one.does == KitFused.Does.OPEN
	var fresh := func(art: int) -> bool: return is_open or not art in one.out
	var from_below: bool = fresh.call(KitFused.UNDER) or run.earth().has_way(KitKnack.STONE) and fresh.call(run.earth().arts[KitKnack.STONE]) \
			or run.plague().has_way(KitKnack.DECOY) and fresh.call(run.plague().arts[KitKnack.DECOY])
	if from_below and not is_open and off < 14.0 and one.at.y < 1.5 and _taln.under_left <= 0.0 and rng.randf() < 0.3:
		_hands.release(&"left")
		_hands.release(&"right")
		_press(&"under")
		_under_left = off / _taln.body.under_speed + 0.15
		return true
	var kits: Array[Kit] = run.owned_kits()
	kits.erase(run.hand)
	kits.push_front(run.hand)
	for kit in kits:
		var button: StringName = _what_it_doesnt_know(kit, off, one, fresh)
		if button == &"":
			continue
		if kit != run.hand:
			_hands.release(&"left")
			_hands.release(&"right")
			_tap(&"next")
			return true
		_look(one.at + Vector3.UP * one.type.body_height * 0.6)
		if button == &"left":
			_basic(_aim)
			return true
		_hands.release(&"left")
		if button == &"right":
			throws += 1
			_start_holding(&"right", 1.5 if kit == run.meteor() else 0.3, one.at)
		else:
			_tap(button)
		return true
	return false


func _what_it_doesnt_know(kit: Kit, off: float, one: KitFused.One, fresh: Callable) -> StringName:
	match kit.id:
		&"meteor":
			if fresh.call(kit.arts[Kit.RIGHT]) and off > 5.0 and off < 40.0:
				return &"right"
			if fresh.call(kit.arts[Kit.LEFT]) and off < 3.5:
				return &"left"
			if fresh.call(kit.arts[MeteorKit.CAIRN]) and kit.is_ready(MeteorKit.CAIRN) and off < 12.0:
				return &"q"
		&"plague":
			if fresh.call(kit.arts[PlagueKit.BURST]) and kit.is_ready(PlagueKit.BURST) and _swarm.is_enemy_infected(one.slot):
				return &"e"
			if fresh.call(kit.arts[PlagueKit.SPORES]) and kit.is_ready(PlagueKit.SPORES) and off > 4.0 and off < 30.0 and one.at.y < 2.0:
				return &"q"
			if fresh.call(kit.arts[Kit.LEFT]) or fresh.call(kit.arts[Kit.RIGHT]):
				return &"left"
		&"earth":
			if one.at.y > 2.0:
				return &""
			if fresh.call(kit.arts[Kit.LEFT]) and off < 6.0:
				return &"left"
			if fresh.call(kit.arts[Kit.RIGHT]) and off < 14.0 and run.earth().stone >= 3.0:
				return &"right"
		&"summon":
			if fresh.call(kit.arts[Kit.LEFT]) and off < 40.0:
				return &"left"
	return &""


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
	for wall in earth.walls:
		if wall.is_going() and wall.art != 0 and earth.has_way(KitKnack.BURST) and _swarm.query_count_in_radius(wall.middle(), 4.0) > 2:
			_tap(&"e")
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
		# One stands there and can't be pushed yet: another has no room.
		var stands: bool = earth.walls.any(func(wall: KitWall) -> bool:
			return (wall.middle() - me).length() < earth.tuning.push_find and (wall.middle() - me).normalized().dot(to) > 0.6)
		if earth.stone >= 5.0 and not stands:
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
	if leaves > 0 and summon.army().size() >= leaves and not summon.army().any(summon.is_at_well) \
			and me.distance_to(run.well_at()) < summon.tuning.send_range - 4.0:
		var before: Vector3 = run.well_at() + Vector3.FORWARD * 9.0
		_hands.release(&"left")
		_look(before + Vector3.LEFT * 4.0)
		_camera.aim_override = before + Vector3.LEFT * 4.0
		_start_holding(&"right", 0.3, before + Vector3.RIGHT * 4.0)
		return true
	if summon.has_way(KitKnack.SWAP) and _taln.leap_left <= 0.0 and _taln.state == KitTaln.State.GROUND and rng.randf() < 0.1:
		for unit: KitUnit in run.units():
			var far: float = unit.global_position.distance_to(me)
			if unit.hp > 0.0 and far > 8.0 and far < 50.0 and _swarm.query_count_in_radius(unit.global_position, 3.5) > 2:
				_look(unit.global_position + Vector3.UP)
				_tap(&"space")
				return true
	var stone: KitFoeStone = _target()
	if summon.knows(SummonKit.GIANT) and summon.is_ready(SummonKit.GIANT) and summon.army().size() > 7 \
			and stone and stone.gap_to(me) < 18.0 and Cycle.director().play_time > _bind_after:
		# Too far apart: not again at once.
		_bind_after = Cycle.director().play_time + 4.0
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
