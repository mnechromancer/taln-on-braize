class_name KitCamera
extends CameraRig
## The four-kit run's camera (P2-41, spec v1.54): behind Taln's shoulder in
## true perspective, and four ways to look from there, each one move out and
## back. The sight (Plaguebringer): in close, and what was in the middle stays
## there. The whole map from behind him, for a wound-up throw. Over the map,
## with a free cursor. Under the map, from below and behind, looking up at
## whoever walks over him.
##
## Only the player turns it: nothing he does with Taln moves the aim.
##
## It keeps CameraRig's calls (view_camera, cursor_point, add_trauma), so
## PixelView and the station work with it unchanged; the rig's own pivots are
## left alone and the camera is placed in the world.

## The mouse moved over the whole map: this far on the ground (metres).
signal dragged(by: Vector3)

enum View { BEHIND, MAP, OVER, UNDER }

const PALETTE: Palette = preload("res://data/art/palette.tres")
## Ground and stone: what draws the camera in and what an aim lands on.
const SOLID_MASK := 1
## So near him one of their stones is beside him, not at his back (m).
const BESIDE_HIM := 2.0
## Up to the top of his head (metres).
const HEAD := 1.9

@export var kit_tuning: KitCameraTuning

## Where he looks (radians): 0 is up the lane, and up is more.
var yaw: float = 0.0
var pitch: float = 0.0
var view: View = View.BEHIND
var sighted: bool = false
## How far into the sight and into the far view it is, 0 to 1.
var sight_share: float = 0.0
var far_share: float = 0.0
var zoom: float = 3.0
## Over the map: the ground in the middle, and how far off.
var over_at: Vector3 = Vector3.ZERO
var over_distance: float = 0.0
## The map's ground (x, z), which the far views show or keep to.
var map_rect: Rect2 = Rect2()
## A bot or a check aims here instead of the player.
var aim_override: Variant = null
## The keys that walk him move the view over the map (x right, y down).
var pan_wish: Vector2 = Vector2.ZERO
## A controller aims (KitPad says so): over the map it has a cursor of its own,
## this far off the middle, in screen heights.
var by_pad: bool = false
var pad_cursor: Vector2 = Vector2.ZERO

## Where it is taken to at the end of the whole way (KitMarch), and how far it is there.
var lifted: Transform3D
var lifted_share: float = 0.0
## Half way there it is this much of the whole way higher than the straight line,
## over what stands on the map (P2-110).
var lifted_over: float = 0.0
## It comes back down from there by itself, in so many seconds. 0: it doesn't.
var sinks_in: float = 0.0

var _body: KitTaln
var _at: Vector3 = Vector3.ZERO
var _lean: float = 0.0
var _fast: float = 0.0
var _behind: float = 0.0
var _behind_fov: float = 60.0
var _lift: float = 0.0
var _free: float = 1.0
var _shown: View = View.MAP
## A move from one far view straight to another.
var _from: Transform3D
var _from_fov: float = 60.0
var _from_share: float = 1.0
var _clock: float = 0.0
## What the sight closes in on, until he turns the view himself.
var _kept: Variant = null
var _env: Environment
var _env_back: Color
## The way it comes round to on its own, along a throw let go on the map; NAN for none.
var _comes_round: float = NAN
## It comes back level by itself, until he turns it.
var _levels: bool = false


func _ready() -> void:
	super._ready()
	_body = target as KitTaln
	_camera.top_level = true
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.near = 0.1
	_camera.far = 600.0
	_reticle.visible = false
	# The rig's arm would put the camera back on its end every physics tick.
	$PitchPivot/SpringArm3D.set_physics_process_internal(false)
	var world: WorldEnvironment = get_parent().get_node_or_null("WorldEnvironment")
	if world:
		# The station makes the environment its own in its _ready, after this.
		(func() -> void:
			_env = world.environment
			_env_back = _env.background_color).call_deferred()
	recenter()


## Behind him, looking up the lane, at once.
func recenter() -> void:
	yaw = 0.0
	pitch = deg_to_rad(kit_tuning.start_pitch_deg)
	view = View.BEHIND
	sighted = false
	sight_share = 0.0
	far_share = 0.0
	zoom = kit_tuning.sight_zoom
	over_distance = kit_tuning.over_distance
	_at = target.global_position
	_behind = kit_tuning.distance
	_behind_fov = kit_tuning.fov_deg
	_free = 1.0
	_lean = 0.0
	_fast = 0.0
	_lift = 0.0
	_trauma = 0.0
	_from_share = 1.0
	_comes_round = NAN
	_kept = null


## Out over the whole map at once: the start screen's picture, and where the
## first look comes down from.
func show_all() -> void:
	recenter()
	view = View.MAP
	_shown = View.MAP
	far_share = 1.0
	_frame_him(0.0)


func set_view(to: View) -> void:
	if to == view:
		return
	if to != View.BEHIND:
		if far_share > 0.02 and _shown != to:
			_from = _camera.global_transform
			_from_fov = _camera.fov
			_from_share = 0.0
		_shown = to
	pad_cursor = Vector2.ZERO
	if to == View.OVER:
		var look: Vector3 = KitTaln.way(yaw)
		over_at = _clamped(target.global_position + look * 14.0)
	view = to
	Input.mouse_mode = play_mouse_mode()


func set_sight(on: bool) -> void:
	if on != sighted:
		_kept = _middle()
	sighted = on
	if on:
		zoom = kit_tuning.sight_zoom


func play_mouse_mode() -> Input.MouseMode:
	if view != View.OVER or by_pad:
		return Input.MOUSE_MODE_CAPTURED
	return Input.MOUSE_MODE_CONFINED


func has_free_cursor() -> bool:
	return view == View.OVER


## Nothing to frame: the run has no profiles.
func apply_profile(value: CameraProfile) -> void:
	super.apply_profile(value)
	orthographic = false


# --- what he looks at ------------------------------------------------------------

## The place the middle of the view is on: ground, or stone in front of it.
## Never farther off than most (metres over the ground).
func aim_point(most: float = 400.0) -> Vector3:
	if aim_override != null:
		return _within(aim_override, most)
	if view == View.OVER:
		var under: Variant = cursor_point()
		return _within(under if under != null else over_at, most)
	var from: Vector3 = _camera.global_position
	var dir: Vector3 = -_camera.global_basis.z
	var foot: Vector3 = KitLook.seen(target)
	var hit: Dictionary = _ray(from, from + dir * 500.0, (foot - from).dot(dir))
	if not hit.is_empty():
		return _within(hit.position, most)
	return _within(foot + KitTaln.way(yaw) * most, most)


## The same on the ground alone, through whatever stands there: where a throw is aimed.
func ground_point(most: float = 400.0) -> Vector3:
	if aim_override != null:
		return _within(aim_override, most)
	if view == View.OVER:
		return aim_point(most)
	var from: Vector3 = _camera.global_position
	var dir: Vector3 = -_camera.global_basis.z
	var foot: Vector3 = KitLook.seen(target)
	if dir.y * from.y >= -0.0005:
		return foot + KitTaln.way(yaw) * most
	return _within(from + dir * (-from.y / dir.y), most)


func _within(point: Vector3, most: float) -> Vector3:
	var foot: Vector3 = KitLook.seen(target)
	var flat := Vector3(point.x - foot.x, 0.0, point.z - foot.z)
	if flat.length() > most:
		var near: Vector3 = foot + flat.normalized() * most
		return Vector3(near.x, 0.0, near.z)
	return point


## Where the cursor over the map is on the screen.
func cursor_at() -> Vector2:
	if not by_pad:
		return get_viewport().get_mouse_position()
	var size: Vector2 = get_viewport().get_visible_rect().size
	return size * 0.5 + pad_cursor * size.y


## Moves the controller's cursor (screen heights); at the edge the map moves.
func move_cursor(by: Vector2) -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var most := Vector2(size.x / maxf(size.y, 1.0), 1.0) * 0.5
	pad_cursor = (pad_cursor + by).clamp(-most, most)


## Back to looking as he does at the start, up and down; not left and right.
func level() -> void:
	_levels = true


func cursor_point() -> Variant:
	if view != View.OVER:
		return null
	if aim_override != null:
		return aim_override
	var mouse: Vector2 = cursor_at()
	var from: Vector3 = _camera.project_ray_origin(mouse)
	var dir: Vector3 = _camera.project_ray_normal(mouse)
	var hit: Dictionary = _ray(from, from + dir * 600.0)
	if not hit.is_empty():
		return hit.position
	return Plane(Vector3.UP, 0.0).intersects_ray(from, dir)


## Where the line through the middle ends.
func _middle() -> Vector3:
	var from: Vector3 = _camera.global_position
	var to: Vector3 = from - _camera.global_basis.z * 300.0
	var hit: Dictionary = _ray(from, to, (target.global_position - from).dot(from.direction_to(to)))
	return to if hit.is_empty() else hit.position


## What is in the way from here to there. A wall or a tower of his isn't, nearer than this
## (metres): what stands between him and the camera is cut down to its foot (kit_stone.gdshader).
## Auntie, a Fortress and the Thunderclast aren't either: they get a hole (KitLook.make_room). With one
## of them at his back his own back filled the picture (P2-129, P2-143).
func _ray(from: Vector3, to: Vector3, through_his: float = 0.0) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, SOLID_MASK)
	var past: Array[RID] = [(target as CollisionObject3D).get_rid()]
	while true:
		query.exclude = past
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or not opens_up(hit.collider):
			return hit
		# One of theirs beside him is still what he aims at.
		if from.distance_to(hit.position) >= through_his - (BESIDE_HIM if hit.collider is KitFoeStone else 0.0):
			return hit
		past.append(hit.rid)
	return {}


## Something Earthshaper raised, Auntie, a Fortress or the Thunderclast: he is seen through it.
static func opens_up(body: Object) -> bool:
	var of: Node = (body as Node).get_parent() if body is Node else null
	return of is KitBlock or of is KitTower or of is KitAuntie or body is KitFoeStone


# --- the player's hand -----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mouse_release"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if view != View.OVER and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			look_by(motion.relative)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE \
				and not capture_locked:
			Input.mouse_mode = play_mouse_mode()
			get_viewport().set_input_as_handled()


## The mouse, this many pixels: it turns the view, or on the whole map moves
## what he aims at.
func look_by(pixels: Vector2) -> void:
	if view == View.MAP:
		var metres: float = maxf(metres_per_pixel(), 0.02)
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		dragged.emit((right * pixels.x * metres - KitTaln.way(yaw) * pixels.y * metres * 1.15) * PlaySettings.mouse_speed)
		return
	# As far as the hand went, whatever size text and icons have.
	var by: Vector2 = pixels * get_window().content_scale_factor * PlaySettings.mouse_speed * deg_to_rad(kit_tuning.mouse_deg)
	turn(-by.x, by.y if PlaySettings.turned_round else -by.y)


## Comes round to a bearing by itself on the way back from the map, so a throw
## lets him look where he goes. The player's own turn still adds to it.
func come_round(bearing: float) -> void:
	_comes_round = bearing


## Metres of ground to a pixel in the middle of the view.
func metres_per_pixel() -> float:
	var off: float = absf(_camera.global_position.y) / maxf(absf(_camera.global_basis.z.y), 0.1)
	return 2.0 * off * tan(deg_to_rad(_camera.fov) / 2.0) / maxf(get_viewport().get_visible_rect().size.y, 1.0)


## Turns the view (radians); slower through the sight and from far off.
func turn(by_yaw: float, by_pitch: float) -> void:
	_kept = null
	_levels = false
	var slower: float = 1.0 / lerpf(1.0, zoom, sight_share)
	if view != View.UNDER:
		slower *= 1.0 - 0.55 * far_share
	if not is_nan(_comes_round):
		_comes_round += by_yaw * slower
	yaw = wrapf(yaw + by_yaw * slower, -PI, PI)
	pitch = clampf(pitch + by_pitch * slower, deg_to_rad(kit_tuning.pitch_lowest_deg), deg_to_rad(kit_tuning.pitch_highest_deg))


## The wheel's zoom in the sight and over the map.
func zoom_by(steps: float) -> void:
	if sighted:
		zoom = clampf(zoom * pow(1.2, steps), kit_tuning.sight_zoom_least, kit_tuning.sight_zoom_most)
	elif view == View.OVER:
		over_distance = clampf(over_distance * pow(1.12, -steps), kit_tuning.over_least, kit_tuning.over_most)


# --- every frame -----------------------------------------------------------------

func _process(delta: float) -> void:
	if target == null or _body == null:
		return
	var dt: float = KitClock.real_delta(delta)
	_clock += dt
	if not get_tree().paused:
		var recovered: Input.MouseMode = recovered_mouse_mode(Input.mouse_mode)
		if recovered != Input.mouse_mode:
			Input.mouse_mode = recovered
		if view == View.OVER:
			_pan(dt)
	if _levels:
		var level_at: float = deg_to_rad(kit_tuning.start_pitch_deg)
		pitch = _near(pitch, level_at, 14.0, dt)
		_levels = absf(pitch - level_at) > 0.002
	if not is_nan(_comes_round):
		var left: float = angle_difference(yaw, _comes_round)
		yaw = wrapf(yaw + left * (1.0 - exp(-13.0 * (1.0 - far_share) * dt)), -PI, PI)
		if absf(left) < 0.004 and far_share <= 0.0:
			_comes_round = NAN
	_frame_him(dt)
	_shake(dt)


static func _near(from: float, to: float, rate: float, dt: float) -> float:
	return to + (from - to) * exp(-rate * dt)


func _frame_him(dt: float) -> void:
	var t: KitCameraTuning = kit_tuning
	var foot: Vector3 = target.get_global_transform_interpolated().origin
	var air: bool = _body.airborne
	_at.x = _near(_at.x, foot.x, 22.0 if air else 30.0, dt)
	_at.z = _near(_at.z, foot.z, 22.0 if air else 30.0, dt)
	_at.y = minf(_near(_at.y, foot.y, 9.0 if air else 14.0, dt), foot.y + t.fall_behind)
	var fall: float = 0.0
	if air and Engine.time_scale > 0.5:
		fall = clampf(atan2(_body.velocity.y, maxf(6.0, _body.speed())), -1.1, 0.25) * t.fall_lean
	_lean = _near(_lean, fall, 5.0, dt)
	_fast = _near(_fast, clampf((_body.whole_speed() - t.slow_speed) / maxf(t.fast_speed - t.slow_speed, 1.0), 0.0, 1.0), 5.0, dt)
	_behind = _near(_behind, t.distance + _fast * t.fast_distance + clampf(foot.y - 2.0, 0.0, 20.0) * t.height_distance, 6.0, dt)
	_behind_fov = _near(_behind_fov, PlaySettings.view_of(t.fov_deg) + _fast * t.fast_fov_deg, 7.0, dt)
	_lift = _near(_lift, t.air_lift * (1.0 + _fast) if air else 0.0, 4.0, dt)

	# What the sight closes in on, before it moves.
	var kept: Variant = null
	var was: float = sight_share
	sight_share = move_toward(sight_share, 1.0 if sighted else 0.0, dt / maxf(t.sight_seconds, 0.001))
	if sight_share != was:
		kept = _kept if _kept != null else _middle()
	else:
		_kept = null
	var near: Transform3D = _behind_him(dt)
	if kept != null:
		for i in 3:
			var to: Vector3 = (kept as Vector3) - near.origin
			yaw = KitTaln.bearing_of(to)
			pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()) - _lean, -1.45, 1.1)
			near = _behind_him(0.0)
	var q: float = smoothstep(0.0, 1.0, sight_share)
	var near_fov: float = rad_to_deg(2.0 * atan(tan(deg_to_rad(_behind_fov) / 2.0) / pow(zoom, q)))

	# Out to a far view and back.
	var seconds: float = t.map_seconds
	if _shown == View.OVER:
		seconds = t.over_seconds
	elif _shown == View.UNDER:
		seconds = t.under_seconds
	far_share = move_toward(far_share, 0.0 if view == View.BEHIND else 1.0, dt / maxf(seconds, 0.001))
	var placed: Transform3D = near
	var fov: float = near_fov
	if far_share > 0.0:
		var e: float = far_share * far_share * (3.0 - 2.0 * far_share)
		var far: Array = _far_view()
		var far_at: Transform3D = far[0]
		# Farther off by an even share of the way out, so near and far take as long.
		var gone: float = e
		var d_near: float = maxf(near.origin.distance_to(_at), 1.0)
		var d_far: float = maxf(far_at.origin.distance_to(_at), 1.0)
		if d_far > d_near * 1.5:
			gone = clampf((exp(lerpf(log(d_near), log(d_far), e)) - d_near) / (d_far - d_near), 0.0, 1.0)
		placed.origin = near.origin.lerp(far_at.origin, gone)
		placed.basis = Basis(near.basis.get_rotation_quaternion().slerp(far_at.basis.get_rotation_quaternion(), e))
		fov = lerpf(near_fov, far[1], e)
		if _from_share < 1.0:
			_from_share = minf(1.0, _from_share + dt / 0.32)
			var u: float = smoothstep(0.0, 1.0, _from_share)
			placed.origin = _from.origin.lerp(placed.origin, u)
			placed.basis = Basis(_from.basis.get_rotation_quaternion().slerp(placed.basis.get_rotation_quaternion(), u))
			fov = lerpf(_from_fov, fov, u)
	if sinks_in > 0.0:
		lifted_share = move_toward(lifted_share, 0.0, dt / sinks_in)
		sinks_in = sinks_in if lifted_share > 0.0 else 0.0
	if lifted_share > 0.0:
		var up: float = smoothstep(0.0, 1.0, lifted_share)
		var over: float = sin(PI * up) * lifted_over * placed.origin.distance_to(lifted.origin)
		placed.origin = placed.origin.lerp(lifted.origin, up) + Vector3.UP * over
		placed.basis = Basis(placed.basis.get_rotation_quaternion().slerp(lifted.basis.get_rotation_quaternion(), up))
	global_position = _at
	_camera.global_transform = placed
	_camera.fov = clampf(fov, 1.0, 170.0)
	if _env:
		_env.background_color = PALETTE.color(t.under_role) if placed.origin.y < -0.05 else _env_back


## Where the camera stands behind his shoulder, drawn in at once by stone and
## let out slowly. dt of 0 only asks.
func _behind_him(dt: float) -> Transform3D:
	var t: KitCameraTuning = kit_tuning
	var q: float = smoothstep(0.0, 1.0, sight_share)
	var p: float = clampf(pitch + _lean, -1.45, 1.1)
	var look: Vector3 = KitTaln.way(yaw)
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var dir: Vector3 = look * cos(p) + Vector3.UP * sin(p)
	var from: Vector3 = _at + right * lerpf(t.shoulder, 0.0, q) + Vector3.UP * lerpf(t.height + _lift, t.sight_height, q)
	var off: float = lerpf(_behind, 0.05, q)
	var drawn_in: float = 0.0
	if off > 0.6:
		var whole: float = off
		var hit: Dictionary = _ray(from, from - dir * (off + 0.3), INF)
		var free: float = 1.0
		if not hit.is_empty():
			free = clampf((from.distance_to(hit.position) - 0.3) / off, 0.0, 1.0)
		if dt > 0.0:
			_free = _near(_free, free, 30.0 if free < _free else 4.0, dt)
		off = maxf(minf(off, t.nearest), off * _free)
		drawn_in = 1.0 - off / whole
	# So near it looks over his head from higher up, or his back is all there is to see.
	var at: Vector3 = from - dir * off + (Vector3.UP * t.near_lift - right * t.near_side) * drawn_in
	if drawn_in > 0.0:
		# And it goes along with him, or one step to the side takes him out of the picture, and comes down
		# to him, or a leap does.
		var foot: Vector3 = target.get_global_transform_interpolated().origin
		at += Vector3(foot.x - _at.x, 0.0, foot.z - _at.z) * drawn_in
		var down: float = minf(-p + deg_to_rad(_behind_fov) * 0.5 * t.near_head, 1.5)
		var most: float = foot.y + HEAD + maxf((foot - at).dot(look), 0.0) * tan(down)
		at.y = lerpf(at.y, minf(at.y, most), smoothstep(0.0, 0.3, drawn_in))
	at.y = maxf(at.y, 0.25)
	return Transform3D(Basis.looking_at(dir, Vector3.UP), at)


## The far view it is on or coming back from: where from, and how wide.
func _far_view() -> Array:
	var t: KitCameraTuning = kit_tuning
	match _shown:
		View.OVER:
			var dir: Vector3 = Vector3.FORWARD * cos(deg_to_rad(t.over_pitch_deg)) + Vector3.UP * sin(deg_to_rad(t.over_pitch_deg))
			return [Transform3D(Basis.looking_at(dir, Vector3.UP), over_at - dir * over_distance), t.over_fov_deg]
		View.UNDER:
			var p: float = clampf(pitch + deg_to_rad(t.under_pitch_add_deg), deg_to_rad(t.under_pitch_least_deg), 1.4)
			var look: Vector3 = KitTaln.way(yaw)
			var right := Vector3(cos(yaw), 0.0, -sin(yaw))
			var dir: Vector3 = look * cos(p) + Vector3.UP * sin(p)
			var at: Vector3 = Vector3(_at.x, t.under_height, _at.z) + right * 2.0 - dir * t.under_distance
			at.y = minf(at.y, -1.5)
			return [Transform3D(Basis.looking_at(dir, Vector3.UP), at), t.under_fov_deg]
	return [_map_view(), t.map_fov_deg]


## All of the map at once, from the way he looks.
func _map_view() -> Transform3D:
	var t: KitCameraTuning = kit_tuning
	var p: float = deg_to_rad(t.map_pitch_deg)
	var dir: Vector3 = KitTaln.way(yaw) * cos(p) + Vector3.UP * sin(p)
	var basis_to := Basis.looking_at(dir, Vector3.UP)
	var middle := Vector3(map_rect.get_center().x, 0.0, map_rect.get_center().y)
	var tall: float = tan(deg_to_rad(t.map_fov_deg) / 2.0)
	var size: Vector2 = get_viewport().get_visible_rect().size
	var wide: float = tall * (size.x / maxf(size.y, 1.0))
	var off: float = 10.0
	for x: float in [map_rect.position.x, map_rect.end.x]:
		for z: float in [map_rect.position.y, map_rect.end.y]:
			for y: float in [0.0, 5.0]:
				var corner: Vector3 = Vector3(x, y, z) - middle
				var ahead: float = corner.dot(dir)
				off = maxf(off, absf(corner.dot(basis_to.x)) / wide - ahead)
				off = maxf(off, absf(corner.dot(basis_to.y)) / tall / 0.92 - ahead)
	return Transform3D(basis_to, middle - dir * off)


func _pan(dt: float) -> void:
	var push: Vector2 = pan_wish
	if aim_override == null and (by_pad or Input.mouse_mode == Input.MOUSE_MODE_CONFINED):
		var size: Vector2 = get_viewport().get_visible_rect().size
		var mouse: Vector2 = cursor_at()
		var edge: float = size.y * kit_tuning.over_edge
		if mouse.x < edge:
			push.x -= 1.0
		elif mouse.x > size.x - edge:
			push.x += 1.0
		if mouse.y < edge:
			push.y -= 1.0
		elif mouse.y > size.y - edge:
			push.y += 1.0
	over_at = _clamped(over_at + Vector3(push.x, 0.0, push.y) * kit_tuning.over_pan_speed * (over_distance / kit_tuning.over_distance) * dt)


func _clamped(at: Vector3) -> Vector3:
	if not map_rect.has_area():
		return Vector3(at.x, 0.0, at.z)
	return Vector3(clampf(at.x, map_rect.position.x, map_rect.end.x), 0.0, clampf(at.z, map_rect.position.y, map_rect.end.y))


func _shake(dt: float) -> void:
	_trauma *= exp(-kit_tuning.shake_decay * dt)
	var k: float = _trauma * _trauma * (1.0 - far_share * 0.7) * deg_to_rad(kit_tuning.shake_deg) * PlaySettings.shake
	if k < 0.0001:
		return
	var beat: float = _clock * 31.0
	_camera.global_basis *= Basis.from_euler(Vector3(sin(beat * 1.7 + 2.0) * k, sin(beat * 1.3) * k, sin(beat + 4.0) * k * 0.8))
