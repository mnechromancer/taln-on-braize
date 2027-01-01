class_name PixelView
extends Node
## Draws the station's 3D world as pixel art (Art Direction v1.2, Rendered as
## pixels; P3-02). The world renders into a SubViewport at a low internal
## resolution through a camera that mirrors the rig's, and is shown scaled up
## by a whole number with nearest-neighbour sampling, under the HUD (which stays
## at native resolution). The window's own 3D rendering is switched off, so the
## world is drawn once.
##
## With RenderTuning.projection ORTHO_SNAPPED the rig's camera is orthographic
## and the mirror camera snaps to the internal pixel grid in its own plane; the
## displayed image is shifted back by the leftover, so motion stays smooth while
## still geometry never crawls. The step, dither and seam values reach the
## environment shader as global uniforms.
##
## toggle_look (F2) switches the pixel render off and on while playing: off,
## the window draws the world itself at full resolution with a perspective
## camera, the pre-art-pass view, so a kit can be judged apart from the look
## (Design Doc §12, roadmap P2-29).

## As pixel_outline.gdshader has it.
const MOST_LIGHTS := 16

@export var tuning: RenderTuning
## The rig whose camera this mirrors; set by the station builder.
@export var rig: CameraRig

## The whole-number upscale and the internal size (before the snap margin) for
## the window as it is now.
var scale_factor: int = 1
var internal_size: Vector2i = Vector2i.ZERO
## The window's pixels for one of the canvas (Window.content_scale_factor).
var _canvas: float = 1.0
## The SubViewport the world renders into, its camera, and the scaled-up image.
var viewport: SubViewport
var camera: Camera3D
var display: TextureRect
## The last frame's leftover after snapping, in internal pixels (camera x, y).
var snap_offset: Vector2 = Vector2.ZERO
## The global uniforms pushed at ready, by name (the headless renderer can't
## read them back).
var pushed_globals: Dictionary[StringName, Variant] = {}

var _layer: CanvasLayer
## The pixel render is showing (toggle_look turns it off).
var pixel_on: bool = true
var _outline: MeshInstance3D
## Lines asked for in the place of the tuning's; 0: the tuning's.
var _lines: int = 0


func _ready() -> void:
	# After the rig has moved its camera this frame.
	process_priority = 1000
	if not tuning or not tuning.enabled:
		return
	_push_globals()
	_layer = CanvasLayer.new()
	_layer.name = "PixelLayer"
	_layer.layer = -100
	add_child(_layer)
	viewport = SubViewport.new()
	viewport.name = "PixelViewport"
	viewport.world_3d = get_viewport().find_world_3d()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.use_taa = false
	viewport.positional_shadow_atlas_size = get_viewport().positional_shadow_atlas_size
	add_child(viewport)
	camera = Camera3D.new()
	camera.name = "PixelCamera"
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	viewport.add_child(camera)
	camera.current = true
	if tuning.outline_enabled:
		_outline = _build_outline()
		camera.add_child(_outline)
	display = TextureRect.new()
	display.name = "PixelDisplay"
	display.texture = viewport.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.stretch_mode = TextureRect.STRETCH_SCALE
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(display)
	get_viewport().disable_3d = true
	get_viewport().size_changed.connect(_resize)
	_resize()
	if rig:
		rig.orthographic = tuning.projection == RenderTuning.CameraProjection.ORTHO_SNAPPED


func _unhandled_input(event: InputEvent) -> void:
	if viewport and event.is_action_pressed("toggle_look"):
		set_pixel(not pixel_on)
		get_viewport().set_input_as_handled()


## On: the low-resolution world, with the tuned projection. Off: the window
## draws the world at full resolution through a perspective camera.
func set_pixel(on: bool) -> void:
	if not viewport:
		return
	pixel_on = on
	_layer.visible = on
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	get_viewport().disable_3d = on
	if rig:
		rig.orthographic = on and tuning.projection == RenderTuning.CameraProjection.ORTHO_SNAPPED


## Edges of stone go in steps this many metres big from here on; 0 for single pixels.
func set_square(metres: float) -> void:
	if _outline:
		(_outline.material_override as ShaderMaterial).set_shader_parameter("square", metres)


## Dark from here on but for what is near one of these (its place and how far it
## lights), and what shines by itself. left: how much of the rest there is.
func set_dark(lights: PackedVector4Array, left: float, edges: Color = Color.BLACK) -> void:
	if not _outline:
		return
	var material: ShaderMaterial = _outline.material_override
	var count: int = mini(lights.size(), MOST_LIGHTS)
	lights = lights.duplicate()
	lights.resize(MOST_LIGHTS)
	material.set_shader_parameter("lights", lights)
	material.set_shader_parameter("light_count", count)
	material.set_shader_parameter("dark", left)
	material.set_shader_parameter("edge_color", edges)


## Light again.
func set_light() -> void:
	if _outline:
		(_outline.material_override as ShaderMaterial).set_shader_parameter("light_count", -1)


## Draws the world at this many lines or more from here on, as few as whole
## scaling allows (1080 for 720 in a window of 1080); 0 for about the tuning's.
func set_lines(lines: int) -> void:
	_lines = lines
	if viewport:
		_resize()


## How many lines there are for each one asked for with set_lines, 1 or more.
## Whatever is sized by the picture's lines goes by this, to look the same in
## every window.
func finer() -> float:
	return maxf(1.0, float(internal_size.y) / _lines) if _lines > 0 and pixel_on else 1.0


func _exit_tree() -> void:
	if viewport and is_instance_valid(get_viewport()):
		get_viewport().disable_3d = false


## Extra internal pixels on every side: only the snapped camera shifts its image.
func margin() -> int:
	return tuning.snap_margin if tuning.projection == RenderTuning.CameraProjection.ORTHO_SNAPPED else 0


func _resize() -> void:
	# In the window's own pixels, whatever size text and icons have on it.
	_canvas = get_window().content_scale_factor if get_window() else 1.0
	var window := Vector2i((get_viewport().get_visible_rect().size * _canvas).round())
	scale_factor = RenderTuning.scale_leaving(window.y, _lines) if _lines > 0 else RenderTuning.scale_for(window.y, tuning.target_internal_height)
	internal_size = RenderTuning.internal_size_at(window, scale_factor)
	var m: int = margin()
	viewport.size = internal_size + Vector2i(2 * m, 2 * m)
	display.size = Vector2(viewport.size * scale_factor) / _canvas
	_place_display()


func _process(_delta: float) -> void:
	if not camera or not rig:
		return
	var source: Camera3D = rig.view_camera()
	camera.projection = source.projection
	camera.fov = source.fov
	camera.near = source.near
	camera.far = source.far
	camera.keep_aspect = source.keep_aspect
	camera.h_offset = source.h_offset
	camera.v_offset = source.v_offset
	var xf: Transform3D = source.global_transform
	snap_offset = Vector2.ZERO
	if source.projection == Camera3D.PROJECTION_ORTHOGONAL and internal_size.y > 0:
		var texel: float = source.size / float(internal_size.y)
		# The SubViewport is taller by the margin, at the same metres per pixel.
		camera.size = texel * float(internal_size.y + 2 * margin())
		if tuning.projection == RenderTuning.CameraProjection.ORTHO_SNAPPED:
			var snapped: Dictionary = PixelView.snap(xf, texel)
			xf.origin = snapped.origin
			snap_offset = snapped.offset
	else:
		camera.size = source.size
	camera.global_transform = xf
	_place_display()


## The displayed image, shifted back by the snap's leftover (camera right is
## screen right; camera up is screen up, so y flips).
func _place_display() -> void:
	if not display:
		return
	var m: float = float(margin())
	display.position = Vector2((-m + snap_offset.x) * scale_factor, (-m - snap_offset.y) * scale_factor) / _canvas


## Moves a camera transform onto the internal pixel grid in its own plane
## (texel metres per pixel). Returns {"origin": the snapped position, "offset":
## how far it moved, in pixels along the camera's x and y}.
static func snap(xf: Transform3D, texel: float) -> Dictionary:
	var b: Basis = xf.basis.orthonormalized()
	var p: Vector3 = xf.origin
	var px: float = p.dot(b.x)
	var py: float = p.dot(b.y)
	var sx: float = roundf(px / texel) * texel
	var sy: float = roundf(py / texel) * texel
	return {"origin": p + b.x * (sx - px) + b.y * (sy - py), "offset": Vector2((sx - px) / texel, (sy - py) / texel)}


func _build_outline() -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	quad.name = "Outline"
	quad.mesh = QuadMesh.new()
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/pixel_outline.gdshader")
	mat.set_shader_parameter("depth_threshold", tuning.outline_depth_threshold)
	mat.set_shader_parameter("normal_threshold", tuning.outline_normal_threshold)
	mat.set_shader_parameter("outline_color", tuning.palette.color(tuning.outline_role))
	mat.set_shader_parameter("crease_color", tuning.palette.color(tuning.crease_role))
	mat.set_shader_parameter("crease_strength", tuning.crease_strength)
	quad.material_override = mat
	quad.position = Vector3(0.0, 0.0, -1.0)
	return quad


## The environment shader's global uniforms (braize_flat.gdshader).
func _push_globals() -> void:
	pushed_globals = {
		&"braize_light_steps": tuning.light_steps,
		&"braize_dither": tuning.dither_strength,
		&"braize_seam_color": tuning.palette.color(tuning.seam_role),
		&"braize_seam_cell": tuning.seam_cell,
		&"braize_seam_width": tuning.seam_width,
		&"braize_seam_share": tuning.seam_share,
		&"braize_seam_glow": tuning.seam_glow,
	}
	for key: StringName in pushed_globals:
		RenderingServer.global_shader_parameter_set(key, pushed_globals[key])
