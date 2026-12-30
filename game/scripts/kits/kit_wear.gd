class_name KitWear
extends Node3D
## What blows take off Taln (P2-134, spec v2.48). The Art Direction has it that
## his scars and the wear of his armor add up as he survives, and that all of it
## is gone once he dies: so what he has taken since he last came back is counted,
## and at each number of the tuning some of his plates fly off him and he goes on
## with less (taln_worn.glb). When he comes back he is whole. On the whole way it
## goes along from one place to the next.
##
## It only shows. He is as strong as before, and nothing here is his Health.

## Something came off him: how often that has happened now.
signal came_off(step: int)

## The two bodies and the pieces, by art/blender/taln_worn.
const MODELS: PackedScene = preload("res://art/models/taln_worn.glb")
const LETTERS := "abcdefgh"

static var tuning: KitWearTuning = preload("res://data/tuning/kits/kit_wear_tuning.tres")

var run: KitRun
## What he has taken since he last came back.
var took: float = 0.0
## How often something has come off him since.
var step: int = 0
## What lies around, {node, left}.
var lying: Array[Dictionary] = []

## What one of them would say about it, and between when and when: it is worth it only for so long.
var _word: StringName = &""
var _word_in: float = 0.0
var _word_left: float = 0.0
var _rubble := KitRubble.new()
var _rng := RandomNumberGenerator.new()


func _init(of: KitRun) -> void:
	run = of
	name = "KitWear"
	run.taln().struck.connect(_on_struck)
	run.taln().came_back.connect(_on_came_back)


## Whether it is so here: on Roshar he has another body, and that one stays whole.
func is_on() -> bool:
	return tuning.on and run.layout.goal == KitMapLayout.Goal.WELL


## He begins with this much behind him, and with what that leaves him.
func put_on(so_far: float = 0.0) -> void:
	took = so_far
	step = 0
	if is_on():
		while step < tuning.after.size() and took >= tuning.after[step]:
			step += 1
	_show_him()


## Somebody tears one off him and keeps it (KitThief): he goes on with less, and nothing lies around.
func takes_one() -> void:
	if is_on() and step < tuning.after.size():
		took = maxf(took, tuning.after[step])
		step += 1
		_show_him()


func clear() -> void:
	_rubble.put_back()
	for piece: Dictionary in lying:
		(piece.node as Node).queue_free()
	lying.clear()
	_word = &""
	put_on()


func _on_came_back() -> void:
	if step > 0:
		_would_say(&"wear.whole", tuning.whole_after)
	put_on()


func _would_say(pool: StringName, after: float) -> void:
	_word = pool
	_word_in = after
	_word_left = tuning.said_within


## The name his body has among the figures after so many times.
static func called(times: int) -> StringName:
	return &"taln" if times == 0 else StringName("taln_worn%d" % times)


func _show_him() -> void:
	if run.figures and run.figures.card:
		run.figures.card.wear(called(step))


func _on_struck(amount: float, from: Vector3) -> void:
	if not is_on() or run.over:
		return
	took += amount
	while step < tuning.after.size() and took >= tuning.after[step]:
		step += 1
		_throw(step, from)
		_show_him()
		_would_say(StringName("wear.%d" % step), 0.0)
		came_off.emit(step)


## Everything that comes off him this time, from where it was on him.
func _throw(which: int, from: Vector3) -> void:
	var him: KitTaln = run.taln()
	var body: Node3D = him.get_node("Body")
	var away: Vector3 = him.global_position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else body.global_basis.z
	var model: Node3D = MODELS.instantiate()
	for letter in LETTERS:
		var one := model.get_node_or_null("Off%d%s" % [which, letter]) as MeshInstance3D
		if one == null:
			break
		var node := MeshInstance3D.new()
		node.mesh = one.mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ink: Color = (one.mesh.surface_get_material(0) as BaseMaterial3D).albedo_color
		node.material_override = KitLook.stone(ink, ink, tuning.shows)
		add_child(node)
		node.global_transform = body.global_transform * one.transform
		_rubble.let_go(node, him.global_position, _rng)
		var piece: Dictionary = _rubble.pieces[-1]
		var side: Vector3 = (node.global_position - him.global_position) * Vector3(1, 0, 1)
		piece.going = away * tuning.out + side.normalized() * tuning.aside * _rng.randf_range(0.7, 1.3) \
				+ Vector3.UP * tuning.up * _rng.randf_range(0.7, 1.2) + him.velocity * tuning.along
		piece.spin = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * tuning.turns
		piece.wait = 0.0
		lying.append({"node": node, "left": tuning.lies + _rng.randf() * tuning.goes})
	model.free()
	run.fx.puff(him.global_position + Vector3.UP * 1.3, tuning.dust, KitLook.PALETTE.color(&"bone"), 4.0, 0.14, 0.5)


## The run's tick: whoever would say something about it does once nothing else is going on.
func tick(delta: float) -> void:
	if _word == &"":
		return
	_word_in -= delta
	if _word_in > 0.0:
		return
	_word_left -= delta
	if _word_left <= 0.0 or run.story.talk.remark(_word, true):
		_word = &""


func _process(delta: float) -> void:
	if lying.is_empty():
		return
	_rubble.fall(delta)
	for piece: Dictionary in lying.duplicate():
		piece.left -= delta
		var node: MeshInstance3D = piece.node
		if piece.left < tuning.goes:
			node.scale = Vector3.ONE * maxf(0.01, piece.left / tuning.goes)
		if piece.left <= 0.0:
			lying.erase(piece)
			_rubble.pieces = _rubble.pieces.filter(func(one: Dictionary) -> bool: return one.node != node)
			node.queue_free()
