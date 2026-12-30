class_name KitEliteMarks
extends Control
## Which of them a bar at the top belongs to (P2-98): the same picture over the
## elite itself, in a gold ring, as long as it has a bar there. Beside it the kit it
## is shut to, crossed out.

const RADIUS := 12.0
## How far over its head, in metres.
const OVER := 1.0
const EDGE := 2.0

var run: KitRun
var hud: KitHud

## Where each stands on the screen now, and its picture.
var _there: Array[Array] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	_there.clear()
	if run.hand != null and not run.over:
		var cam: Camera3D = run.camera().view_camera()
		var whole := Rect2(Vector2.ZERO, size)
		var full: Array[Rect2] = hud.taken.duplicate()
		for foe in run.foes.elites():
			var over: Vector3 = foe.at + Vector3.UP * (foe.type.body_height + OVER)
			if cam.is_position_behind(over) or not run.story.shows(foe.at):
				continue
			var box := Rect2(cam.unproject_position(over) - Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2.0)
			if not whole.encloses(box):
				continue
			box.position = HudRoom.clear(box, full, whole)
			full.append(box)
			_there.append([box.get_center().round(), foe.type.id, foe.shut])
	queue_redraw()


## What they take up on the screen.
func boxes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for one in _there:
		out.append(Rect2(one[0] - Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2.0))
	return out


func _draw() -> void:
	for one in _there:
		var picture: Texture2D = KitIcons.texture(one[1])
		draw_circle(one[0], RADIUS, Color("0b0b0e", 0.72))
		draw_arc(one[0], RADIUS, 0.0, TAU, 28, KitLook.elite_gold(), EDGE)
		draw_texture(picture, (one[0] - picture.get_size() * 0.5).round())
		if one[2] != &"":
			_shut_to(one[0] + Vector2.RIGHT * RADIUS * 2.2, one[2])


## The kit it is shut to beside it, in a gray ring and crossed out.
func _shut_to(at: Vector2, kit: StringName) -> void:
	var picture: Texture2D = KitIcons.texture(kit)
	draw_circle(at, RADIUS, Color("0b0b0e", 0.72))
	draw_texture(picture, (at - picture.get_size() * 0.5).round(), Color(1.0, 1.0, 1.0, 0.6))
	draw_arc(at, RADIUS, 0.0, TAU, 28, KitLook.elite_gold(), EDGE)
	var across := Vector2(1.0, -1.0).normalized() * RADIUS
	draw_line(at - across, at + across, KitLook.elite_gold(), EDGE)
