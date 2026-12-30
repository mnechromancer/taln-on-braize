class_name KitTalnCard
extends FigureCard
## Taln on the four-kit run as pictures (P2-44): takes the pose for what he is
## doing. It only looks at him; nothing waits for it.

## He slides over the ground rather than runs when he is this much over his run (m/s).
const SLIDES := 3.0
const RISES := 3.0
const FLIES := 14.0
const FLASH := 0.12

static var _run_gait := FigurePoses.Gait.new(0.72, 0.62, 0.14)
static var _walk_gait := FigurePoses.Gait.new(0.4, 0.0)
static var _stand: PackedFloat32Array = FigurePoses.pose(Vector2(0.06, -0.06), Vector2(-0.1, -0.06), Vector2(0.05, -0.05), Vector2(0.22, 0.28))
static var _breath: PackedFloat32Array = FigurePoses.pose(Vector2(0.06, -0.06), Vector2(-0.1, -0.06), Vector2(0.09, -0.09), Vector2(0.26, 0.32), 0.03, -0.03, 0.0, 0.012)
static var _poses: Dictionary[StringName, PackedFloat32Array] = {
	# Winding up a throw of himself: low, both fists back.
	&"wind": FigurePoses.pose(Vector2(0.95, 0.55), Vector2(-1.45, -1.25), Vector2(-0.95, -0.75), Vector2(0.55, 0.45), 0.35, -0.25, 0.5, -0.24),
	&"rise": FigurePoses.pose(Vector2(-0.25, 0.55), Vector2(-0.35, -1.05), Vector2(-0.55, 0.95), Vector2(0.25, 0.75), 0.2, -0.1, 0.2),
	&"fly": FigurePoses.pose(Vector2(-0.55, -0.2), Vector2(-0.45, -0.95), Vector2(-0.95, -0.8), Vector2(0.15, 0.25), 0.75, -0.35, 0.95),
	&"fall": FigurePoses.pose(Vector2(0.85, 0.45), Vector2(-1.25, -0.95), Vector2(2.35, 2.05), Vector2(0.55, 0.65), 0.0, 0.55, 0.05),
	&"slam": FigurePoses.pose(Vector2(0.2, 0.05), Vector2(-0.3, -0.15), Vector2(2.75, 2.75), Vector2(0.35, 0.35), 0.3, 0.95, 0.18),
	&"land": FigurePoses.pose(Vector2(1.45, 0.55), Vector2(-1.75, -1.85), Vector2(-0.85, 1.35), Vector2(0.35, 0.1), 0.6, 0.2, 0.85, -0.42),
	# Sliding on what is left of a throw: sat back, one leg out in front.
	&"slide": FigurePoses.pose(Vector2(0.95, 0.25), Vector2(-0.35, -1.15), Vector2(-0.75, 0.85), Vector2(0.35, 0.45), 0.25, -0.45, -0.22, -0.2),
	&"raise": FigurePoses.pose(Vector2(0.45, 0.15), Vector2(-0.75, -0.45), Vector2(1.95, 1.95), Vector2(0.75, 0.75), 0.0, 0.0, 0.08, -0.06),
	&"strike": FigurePoses.pose(Vector2(0.55, -0.35), Vector2(-0.65, -0.25), Vector2(-0.45, 1.65), Vector2(0.95, 0.2), 0.1, -0.15, 0.32, -0.06),
	&"down": FigurePoses.pose(Vector2(0.15, 1.3), Vector2(-1.75, -1.55), Vector2(0.55, 0.65), Vector2(0.25, 0.15), 0.75, 0.35, 0.75, -0.44),
}
## What he does with his arms for each ability; the rest is seen in how he moves.
const GESTURES: Dictionary[StringName, Dictionary] = {
	&"meteor": {&"left": &"strike", &"cairn": &"raise"},
	&"plague": {&"spores": &"strike", &"burst": &"raise"},
	&"earth": {&"left": &"strike", &"right": &"raise", &"push": &"strike", &"tower": &"raise"},
	&"summon": {&"left": &"strike", &"raise": &"raise", &"giant": &"raise", &"right": &"raise", &"call": &"raise"},
}

## A foot of his came down.
signal stepped

var figures: KitFigures
var taln: KitTaln

var _strides: float = 0.0
var _time: float = 0.0
var _gesture: StringName = &""
var _gesture_left: float = 0.0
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
	var tuning: KitFigureTuning = figures.tuning
	var doing: StringName = what()
	match doing:
		&"stand":
			var at: float = floorf(fposmod(_time * 0.45, 1.0) * 10.0) / 10.0
			take(doing, FigurePoses.between(_stand, _breath, 0.5 - 0.5 * cos(at * TAU)), tuning.blend)
		&"run", &"aim":
			var gait: FigurePoses.Gait = _run_gait if doing == &"run" else _walk_gait
			var was: float = _strides
			_strides += taln.speed() * delta / (gait.stride(0.92) * tuning.stride_mult)
			if floorf(_strides * 2.0) > floorf(was * 2.0) and taln.state == KitTaln.State.GROUND:
				stepped.emit()
			var beat: float = floorf(fposmod(_strides, 1.0) * tuning.beats)
			var pose: PackedFloat32Array = FigurePoses.step(gait, (beat + 0.5) / tuning.beats * TAU, minf(1.0, taln.speed() / 2.0))
			if doing == &"aim":
				# The bow arm out, the other hand drawn back.
				pose[4] = 1.05
				pose[5] = 1.52
				pose[6] = 0.95
				pose[7] = 0.12
			take(doing, pose, tuning.blend)
		_:
			take(doing, _poses[doing], tuning.blend * (0.5 if doing == &"land" or doing == &"strike" else 1.0))
	ember = lerpf(tuning.ember_rest, tuning.ember_fast, clampf(taln.whole_speed() / taln.body.top_speed, 0.0, 1.0))
	flash = 0.3 * clampf(1.0 - taln.since_hurt / FLASH, 0.0, 1.0)
	show_now(delta)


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
	if _landed_hard and taln.since_landing < figures.tuning.land_seconds:
		return &"land"
	if _gesture_left > 0.0:
		return _gesture
	if run.plague().sighted:
		return &"aim"
	if fast > taln.body.move_speed + SLIDES:
		return &"slide"
	return &"run" if fast > 0.6 else &"stand"


func _on_used(ability: StringName, by_itself: bool, kit: Kit) -> void:
	var own: Dictionary = GESTURES.get(kit.id, {})
	if by_itself or not own.has(ability):
		return
	_gesture = own[ability]
	_gesture_left = figures.tuning.gesture_seconds
