class_name KitBlock
extends Structure
## One stone of a wall Earthshaper raises (P2-41). They walk round it where
## they can and break it where they can't.

var wall: KitWall
var body: KitBlockBody
var height: float = 0.0
## How bright it is: more than 1 while a press would take its wall (EarthKit).
var meant: float = 1.0
var _look: Node3D
var _material: ShaderMaterial
var _up: float = 0.0
var _flash: float = 0.0
var _base: Color


func _init() -> void:
	kind = &"kit_block"
	lifetime_left = INF


func _ready() -> void:
	body = KitBlockBody.new()
	body.block = self
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(body_radius * 1.7, height, body_radius * 1.5)
	shape.shape = box
	shape.position.y = height * 0.5
	body.add_child(shape)
	add_child(body)
	_base = KitLook.kit_color(&"earth") * 0.5
	_material = KitLook.stone(KitLook.kit_color(&"earth"), KitLook.PALETTE.color(&"bone"), 0.5)
	_material.set_shader_parameter("raised_by_him", height)
	_material.set_shader_parameter("shows_through", true)
	_look = KitLook.part(KitLook.box(Vector3(body_radius * 1.72, height, body_radius * 1.4)), _material, Vector3.UP * height * 0.5)
	add_child(_look)
	_look.scale.y = 0.02


func take_damage(amount: float) -> void:
	_flash = 1.0
	super.take_damage(amount)


## Broken, it falls the way they pushed it; taken down, it goes back into the ground.
func crumble(by_swarm: bool) -> void:
	if not _gone and wall and wall.run.chunks:
		if by_swarm:
			_look.scale.y = maxf(_look.scale.y, 0.2)
			var chunks: KitChunks = wall.run.chunks
			if wall.flies.is_zero_approx():
				chunks.apart(_look, KitChunks.tuning.wall_into, &"earth", wall.run.pushed_by(global_position, body_radius + 2.0), 0.6)
			else:
				chunks.apart(_look, KitChunks.tuning.wall_into, &"earth", wall.flies * KitChunks.tuning.burst_on, 0.6, KitChunks.tuning.burst_hard)
		else:
			wall.run.chunks.sink(_look, height)
	super.crumble(by_swarm)


func mend(amount: float) -> void:
	hp = minf(max_hp, hp + amount)


func _process(delta: float) -> void:
	if _up < 1.0:
		_up = minf(1.0, _up + delta * 5.0)
		_look.scale.y = maxf(_up, 0.02)
		_look.position.y = height * 0.5 * _up
	_flash = maxf(0.0, _flash - delta * 6.0)
	# A worn block is darker.
	var worn: Color = _base * lerpf(0.45, 1.0, hp / maxf(max_hp, 0.01)) * meant
	_material.set_shader_parameter("base", worn.lerp(Color.WHITE, _flash * 0.5))
