class_name KitTalnCard
extends FigureCard
## Taln on the four-kit run as pictures (P2-44): takes the pose for what he is
## doing. It only looks at him; nothing waits for it.

## He slides over the ground rather than runs when he is this much over his run (m/s).
const SLIDES := 3.0
const RISES := 3.0
const FLIES := 14.0
const FLASH := 0.12
## How much of a landing is left where he runs on.
const RUNS_ON := 0.6

static var _run_gait := FigurePoses.Gait.new(0.72, 0.62, 0.14)
static var _walk_gait := FigurePoses.Gait.new(0.4, 0.0)
static var _stand: PackedFloat32Array = FigurePoses.pose(Vector2(0.06, -0.06), Vector2(-0.1, -0.06), Vector2(0.05, -0.05), Vector2(0.22, 0.28))
static var _breath: PackedFloat32Array = FigurePoses.pose(Vector2(0.06, -0.06), Vector2(-0.1, -0.06), Vector2(0.09, -0.09), Vector2(0.26, 0.32), 0.03, -0.03, 0.0, 0.012)
static var _poses: Dictionary[StringName, PackedFloat32Array] = {
	&"rise": FigurePoses.pose(Vector2(-0.25, 0.55), Vector2(-0.35, -1.05), Vector2(-0.55, 0.95), Vector2(0.25, 0.75), 0.2, -0.1, 0.2),
	&"fly": FigurePoses.pose(Vector2(-0.55, -0.2), Vector2(-0.45, -0.95), Vector2(-0.95, -0.8), Vector2(0.15, 0.25), 0.75, -0.35, 0.95),
	&"fall": FigurePoses.pose(Vector2(0.85, 0.45), Vector2(-1.25, -0.95), Vector2(2.35, 2.05), Vector2(0.55, 0.65), 0.0, 0.55, 0.05),
	&"slam": FigurePoses.pose(Vector2(0.2, 0.05), Vector2(-0.3, -0.15), Vector2(2.75, 2.75), Vector2(0.35, 0.35), 0.3, 0.95, 0.18),
	# Sliding on what is left of a throw: sat back, one leg out in front.
	&"slide": FigurePoses.pose(Vector2(0.95, 0.25), Vector2(-0.35, -1.15), Vector2(-0.75, 0.85), Vector2(0.35, 0.45), 0.25, -0.45, -0.22, -0.2),
}
## His move for each ability (KitMoves); the rest is seen in how he goes.
const GESTURES: Dictionary[StringName, Dictionary] = {
	&"meteor": {&"left": &"cut", &"cairn": &"raise"},
	&"plague": {&"left": &"loose", &"spores": &"send", &"burst": &"raise"},
	&"earth": {&"left": &"heave", &"right": &"raise", &"push": &"send", &"tower": &"raise"},
	&"summon": {&"left": &"send", &"raise": &"raise", &"giant": &"raise", &"right": &"raise", &"call": &"raise"},
}

## A foot of his came down.
signal stepped

var figures: KitFigures
var taln: KitTaln

var _strides: float = 0.0
var _time: float = 0.0
var _gesture: StringName = &""
var _gesture_left: float = 0.0
var _gesture_for: float = 1.0
## A blow at him that he feels, and which way it turns him.
var _struck: StringName = &""
var _struck_left: float = 0.0
var _struck_turn: float = 0.0
## Whether it is the other hand's turn.
var _other_hand: bool = false
var _landed_hard: bool = false


func show_him(by: KitFigures) -> void:
	figures = by
	taln = by.run.taln()
	set_up(by.pictures, &"taln")
	var body: MeshInstance3D = taln.get_node("Body")
	# On no layer: his mesh isn't drawn, and what hangs on it still is.
	body.layers = 0
	(body.get_node("Gem") as Node3D).visible = false
	body.add_child(self)
	taln.came_down.connect(func(_speed: float, _fall: float) -> void: _landed_hard = true)
	taln.left_ground.connect(func(_speed: float) -> void: _landed_hard = false)
	taln.struck.connect(_on_struck)
	taln.came_back.connect(func() -> void: _do(&"back", figures.tuning.back_seconds))
	for kit in by.run.kits:
		kit.used.connect(_on_used.bind(kit))


## He has this body of his from now on (KitWear); where there is none by that name he keeps the one he has.
func wear(called: StringName) -> void:
	var found: int = pictures.find_figure(called)
	if found >= 0:
		figure = found


func _process(delta: float) -> void:
	_time += delta
	_gesture_left = maxf(0.0, _gesture_left - delta)
	_struck_left = maxf(0.0, _struck_left - delta)
	var tuning: KitFigureTuning = figures.tuning
	var doing: StringName = what()
	var turned: float = 0.0
	match doing:
		&"stand":
			var at: float = floorf(fposmod(_time * 0.45, 1.0) * 10.0) / 10.0
			take(doing, FigurePoses.between(_stand, _breath, 0.5 - 0.5 * cos(at * TAU)), tuning.blend)
		&"run", &"aim":
			var pose: PackedFloat32Array = _step(_run_gait if doing == &"run" else _walk_gait, delta)
			if doing == &"aim":
				# The bow arm out, the other hand drawn back.
				pose[4] = 1.05
				pose[5] = 1.52
				pose[6] = 0.95
				pose[7] = 0.12
			take(doing, pose, tuning.blend)
		_ when KitMoves.ALL.has(doing):
			var key: KitMoves.Part = KitMoves.at(doing, _share_of(doing))
			var pose: PackedFloat32Array = KitMoves.mirrored(key.pose) if _other_hand else key.pose.duplicate()
			turned = -key.turn if _other_hand else key.turn
			if doing == _struck:
				turned = _struck_turn * (1.0 - _share_of(doing))
			# Whoever strikes as he runs goes on running.
			if doing != &"land" and doing != &"down" and taln.speed() > 0.6 and taln.state != KitTaln.State.AIR and taln.speed() <= taln.body.move_speed + SLIDES:
				var legs: PackedFloat32Array = _step(_run_gait, delta)
				for i in 4:
					pose[i] = legs[i]
				pose[FigurePoses.RAISED] = legs[FigurePoses.RAISED]
			take(key.called, pose, tuning.blend * tuning.move_blend)
		_:
			take(doing, _poses[doing], tuning.blend)
	face = move_toward(face, turned, tuning.turn_speed * delta)
	ember = lerpf(tuning.ember_rest, tuning.ember_fast, clampf(taln.whole_speed() / taln.body.top_speed, 0.0, 1.0))
	flash = 0.3 * clampf(1.0 - taln.since_hurt / FLASH, 0.0, 1.0)
	show_now(delta)


## Where his legs are in a run, this much later. A foot that comes down says so.
func _step(gait: FigurePoses.Gait, delta: float) -> PackedFloat32Array:
	var tuning: KitFigureTuning = figures.tuning
	var was: float = _strides
	_strides += taln.speed() * delta / (gait.stride(0.92) * tuning.stride_mult)
	if floorf(_strides * 2.0) > floorf(was * 2.0) and taln.state == KitTaln.State.GROUND:
		stepped.emit()
	var beat: float = floorf(fposmod(_strides, 1.0) * tuning.beats)
	return FigurePoses.step(gait, (beat + 0.5) / tuning.beats * TAU, minf(1.0, taln.speed() / 2.0))


## How far a move of his has got.
func _share_of(move: StringName) -> float:
	var tuning: KitFigureTuning = figures.tuning
	match move:
		&"wind":
			return maxf(0.0, figures.run.meteor().wound) / tuning.wind_full
		&"land":
			return taln.since_landing / tuning.land_seconds
		&"down":
			return taln.down_share()
		&"struck", &"struck_behind":
			return 1.0 - _struck_left / tuning.struck_seconds
	return 1.0 - _gesture_left / _gesture_for


## In one word.
func what() -> StringName:
	var run: KitRun = figures.run
	var fast: float = taln.speed()
	match taln.state:
		KitTaln.State.DOWN:
			return &"down"
		KitTaln.State.AIR:
			if taln.dropping:
				return &"slam"
			if fast > FLIES and absf(taln.velocity.y) < fast:
				return &"fly"
			return &"rise" if taln.velocity.y > -RISES else &"fall"
		KitTaln.State.UNDER:
			return &"run" if fast > 0.6 else &"stand"
	if run.meteor().wound >= 0.0:
		return &"wind"
	# Whoever runs on doesn't get up first.
	if _landed_hard and taln.since_landing < figures.tuning.land_seconds * (RUNS_ON if fast > 0.6 else 1.0):
		return &"land"
	# At the Well again he gets up, unless he is off already.
	if _gesture_left > 0.0 and not (_gesture == &"back" and fast > 0.6):
		return _gesture
	if _struck_left > 0.0:
		return _struck
	if run.plague().sighted:
		return &"aim"
	if fast > taln.body.move_speed + SLIDES:
		return &"slide"
	return &"run" if fast > 0.6 else &"stand"


func _do(move: StringName, seconds: float) -> void:
	_gesture = move
	_gesture_left = seconds
	_gesture_for = seconds
	_struck_left = 0.0


## A blow at him. A bite doesn't move him, and nothing takes a blow of his own off him.
func _on_struck(amount: float, from: Vector3) -> void:
	if amount < figures.tuning.struck_from:
		return
	var out: Vector3 = taln.global_basis.inverse() * (from - taln.global_position)
	out.y = 0.0
	var way: Vector3 = out.normalized() if out.length() > 0.05 else Vector3.FORWARD
	_struck = &"struck" if way.z < 0.35 else &"struck_behind"
	_struck_left = figures.tuning.struck_seconds
	# The side it came on goes back.
	_struck_turn = -way.x * figures.tuning.struck_turn
	_other_hand = false


func _on_used(ability: StringName, by_itself: bool, kit: Kit) -> void:
	var own: Dictionary = GESTURES.get(kit.id, {})
	if by_itself or not own.has(ability):
		return
	_do(own[ability], figures.tuning.gesture_seconds)
	if _gesture == &"cut":
		# The arc before him comes from the same side.
		_other_hand = not figures.run.fx.from_right
		# What it does is done: he is there already.
		face = KitMoves.ALL[_gesture][0].turn * (-1.0 if _other_hand else 1.0)
	else:
		_other_hand = false
