class_name KitStone
extends StaticBody3D
## A stone of the four-kit run that stands where it is: a pillar, or a block of
## high ground. The swarm goes round it (its shape is in the ground's
## wall_block group); Taln lands on it, stops against it, or comes off it.

## A pillar has a radius; high ground has a size.
@export var radius: float = 0.0
@export var size: Vector3 = Vector3.ZERO
@export var height: float = 0.0

## Another look than the map's own stone, for whoever makes one in play.
var look: ShaderMaterial

var _glow: float = 0.0
var _body: MeshInstance3D
var _mark: MeshInstance3D
var _mark_material: ShaderMaterial


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var body: MeshInstance3D
	var material: ShaderMaterial = KitLook.stone(KitLook.PALETTE.color(&"ground_mid"), KitLook.PALETTE.color(&"bone"), 0.75) if look == null else look
	if radius > 0.0:
		var post := CylinderShape3D.new()
		post.radius = radius
		post.height = height
		shape.shape = post
		body = KitLook.part(KitLook.post(radius * 0.94, radius, height, 9), material, Vector3.UP * height * 0.5)
		# A band of light that shows when he comes off it.
		_mark_material = KitLook.glow(KitLook.kit_color(&"meteor"))
		_mark = KitLook.part(KitLook.post(radius * 1.04, radius * 1.04, 0.5, 9), _mark_material)
		_mark.visible = false
		add_child(_mark)
	else:
		var block := BoxShape3D.new()
		block.size = Vector3(size.x, height, size.z)
		shape.shape = block
		body = KitLook.part(KitLook.box(block.size), material, Vector3.UP * height * 0.5)
	shape.position.y = height * 0.5
	add_child(shape)
	add_child(body)
	_body = body
	body.add_to_group(StationGround.WALL_BLOCK_GROUP)
	set_process(false)


## The plain shape, or the columns KitPlace stands there. The swarm goes round
## the plain one either way.
func show_plain(on: bool) -> void:
	_body.visible = on


## So much of high ground is up out of the map, 0 to 1: only what is drawn.
func show_risen(share: float) -> void:
	_body.position.y = height * (share - 0.5)


## He came off it here.
func light_up(at: Vector3) -> void:
	if _mark == null:
		return
	_glow = 1.0
	_mark.position.y = clampf(at.y + 1.0, 0.3, height)
	_mark.visible = true
	set_process(true)


func _process(delta: float) -> void:
	_glow = maxf(0.0, _glow - delta * 1.6)
	_mark_material.set_shader_parameter("left", _glow)
	if _glow <= 0.0:
		_mark.visible = false
		set_process(false)
