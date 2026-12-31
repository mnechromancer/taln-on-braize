class_name KitEliteMarks
extends Control
## Which of them a bar at the top belongs to (P2-98): the same picture over the
## elite itself, in a gold ring, as long as it has a bar there. Beside it the kit it
## is shut to, crossed out. And Taln's own face over him while the camera is so far
## off that he is a few squares (P2-109). An elite has its name there too for the
## first seconds he sees it, and so has one of a kind he is just being told of (P2-124).
## One that hangs in the air over the picture's edge has it at that edge, with a tip up (P2-173).
## The one with a plate of his has that plate on its other side, and always its name (P2-163).

const RADIUS := 12.0
## How far over its head, in metres.
const OVER := 1.0
const EDGE := 2.0
## From so far off (metres) he can't be found without it.
const HIM_FAR := 24.0
const HIM_RADIUS := 17.0
## Seconds an elite's name stays while he can see it, and how high that is.
const NAMED := 8.0
const NAME_HIGH := 20.0
## The tip over one that hangs higher than he can see.
const TIP := 9.0

var run: KitRun
var hud: KitHud

## Where each stands on the screen now, its picture, the kit it is shut to, its name, and all it takes up.
var _there: Array[Array] = []
## For how long each has had its name there, by its serial.
var _named: Dictionary[int, float] = {}
## Where his own is, or nothing.
var _him := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_there.clear()
	_him = Rect2()
	if run.hand != null and not run.over:
		var cam: Camera3D = run.camera().view_camera()
		var whole := Rect2(Vector2.ZERO, size)
		var full: Array[Rect2] = hud.taken + hud.speed_boxes()
		_see_him(cam, whole, full)
		for foe in run.bar_foes():
			if _see(foe, cam, whole, full, foe.wears or _named.get(foe.serial, 0.0) < NAMED):
				_named[foe.serial] = _named.get(foe.serial, 0.0) + KitClock.real_delta(delta)
		# He is being told of a kind: this is one of them.
		var told: StringName = hud.card_about()
		if KitText.FOES.has(told) and not KitFoes.ELITES.has(told):
			for foe in run.foes.nearest_of(told):
				if _see(foe, cam, whole, full, true):
					break
	queue_redraw()


## Where one that hangs over the edge has its picture, for the checks.
func above() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for one in _there:
		if one[7]:
			out.append(one[4])
	return out


## Its picture over it, with its name over that: false if he can't see it.
func _see(foe: KitFoes.Foe, cam: Camera3D, whole: Rect2, full: Array[Rect2], by_name: bool) -> bool:
	var over: Vector3 = run.foes.seen(foe) + Vector3.UP * (0.0 if swarm_hover(foe) >= 0.0 else -swarm_hover(foe)) + Vector3.UP * (foe.type.body_height + OVER)
	if cam.is_position_behind(over) or not run.story.shows(foe.at):
		return false
	var box := Rect2(cam.unproject_position(over) - Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2.0)
	var is_above: bool = box.position.y < 0.0 and swarm_hover(foe) > 0.0
	if is_above:
		box.position = Vector2(clampf(box.position.x, RADIUS * 3.0, whole.size.x - RADIUS * 5.0), TIP * 2.0 + (NAME_HIGH if by_name else 0.0))
	if not whole.encloses(box):
		return false
	var words: String = hud.name_of(foe) if by_name else ""
	if words != "":
		var wide: float = maxf(_wide(words), RADIUS * 2.0)
		box = Rect2(box.get_center().x - wide * 0.5, box.position.y - NAME_HIGH, wide, box.size.y + NAME_HIGH)
	box.position = HudRoom.clear(box, full, whole)
	full.append(box)
	_there.append([Vector2(box.get_center().x, box.end.y - RADIUS).round(), foe.type.id, foe.shut, words, box, foe.wears, foe as KitFused.One, is_above])
	return true


## Under the ground its picture stays over it.
func swarm_hover(foe: KitFoes.Foe) -> float:
	return run.swarm().get_enemy_hover(foe.slot)


func _wide(words: String) -> float:
	return MenuLook.SLAB.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, MenuLook.SLAB_EM * 2).x


## The names that stand there now.
func names() -> Array[String]:
	var out: Array[String] = []
	for one in _there:
		if one[3] != "":
			out.append(one[3])
	return out


func _see_him(cam: Camera3D, whole: Rect2, full: Array[Rect2]) -> void:
	var at: Vector3 = KitLook.seen(run.taln()) + Vector3.UP * 2.0
	if run.is_looking() or cam.global_position.distance_to(at) < HIM_FAR or cam.is_position_behind(at):
		return
	# Over him, so that what he does stays to be seen.
	var box := Rect2(cam.unproject_position(at) - Vector2(1.0, 2.0) * HIM_RADIUS - Vector2(0.0, 6.0), Vector2.ONE * HIM_RADIUS * 2.0)
	if whole.encloses(box):
		_him = box
		full.append(box)


func is_him_shown() -> bool:
	return _him.has_area()


## What they take up on the screen.
func boxes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for one in _there:
		out.append(one[4])
	if is_him_shown():
		out.append(_him)
	return out


func _draw() -> void:
	if is_him_shown():
		var own: Color = KitLook.kit_color(&"meteor")
		var middle: Vector2 = _him.get_center().round()
		var foot := Vector2(middle.x, _him.end.y)
		draw_colored_polygon(PackedVector2Array([foot + Vector2(-6.0, -2.0), foot + Vector2(6.0, -2.0), foot + Vector2(0.0, 7.0)]), own)
		draw_circle(middle, HIM_RADIUS, Color("0b0b0e", 0.85))
		draw_arc(middle, HIM_RADIUS, 0.0, TAU, 32, own, EDGE)
		var face: Texture2D = KitIcons.texture(KitHud.face_of(KitTalkText.TALN))
		draw_texture(face, middle - (face.get_size() * 0.5).floor())
	for one in _there:
		if one[7]:
			var top := Vector2((one[4] as Rect2).get_center().x, (one[4] as Rect2).position.y - 3.0).round()
			draw_colored_polygon(PackedVector2Array([top + Vector2(-TIP, 0.0), top + Vector2(TIP, 0.0), top + Vector2(0.0, -TIP)]), KitLook.foe_light())
		if one[6]:
			_lights_of(one)
			continue
		var picture: Texture2D = KitIcons.texture(one[1])
		draw_circle(one[0], RADIUS, Color("0b0b0e", 0.72))
		var whose: Color = KitLook.elite_gold() if KitFoes.ELITES.has(one[1]) else KitLook.foe_light()
		draw_arc(one[0], RADIUS, 0.0, TAU, 28, whose, EDGE)
		draw_texture(picture, (one[0] - picture.get_size() * 0.5).round())
		if one[3] != "":
			_name_over(one[0], one[3], whose)
		if one[2] != &"":
			_shut_to(one[0] + Vector2.RIGHT * RADIUS * 2.2, one[2])
		if one[5]:
			var plate: Texture2D = KitIcons.texture(&"plate")
			var at: Vector2 = one[0] + Vector2.LEFT * RADIUS * 2.2
			draw_circle(at, RADIUS, Color("0b0b0e", 0.72))
			draw_arc(at, RADIUS, 0.0, TAU, 28, KitLook.kit_color(&"meteor"), EDGE)
			draw_texture(plate, (at - plate.get_size() * 0.5).round())


## A Fused has its lights there and no picture: they are what he has to look at.
func _lights_of(one: Array) -> void:
	var fused: KitFused.One = one[6]
	if fused.does != KitFused.Does.OPEN:
		KitLights.draw_on(self, fused, one[0] - Vector2(KitLights.wide_of(fused) * 0.5, 0.0), Time.get_ticks_msec() * 0.001)
	if one[3] != "":
		_name_over(one[0], one[3], KitLook.elite_gold())


func _name_over(at: Vector2, words: String, color: Color) -> void:
	var where: Vector2 = (at - Vector2(_wide(words) * 0.5, RADIUS + 5.0)).round()
	draw_string_outline(MenuLook.SLAB, where, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, MenuLook.SLAB_EM * 2, 5, Color(0.0, 0.0, 0.0, 0.8))
	draw_string(MenuLook.SLAB, where, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, MenuLook.SLAB_EM * 2, color)


## The kit it is shut to beside it, in a gray ring and crossed out.
func _shut_to(at: Vector2, kit: StringName) -> void:
	var picture: Texture2D = KitIcons.texture(kit)
	draw_circle(at, RADIUS, Color("0b0b0e", 0.72))
	draw_texture(picture, (at - picture.get_size() * 0.5).round(), Color(1.0, 1.0, 1.0, 0.6))
	draw_arc(at, RADIUS, 0.0, TAU, 28, KitLook.elite_gold(), EDGE)
	var across := Vector2(1.0, -1.0).normalized() * RADIUS
	draw_line(at - across, at + across, KitLook.elite_gold(), EDGE)
