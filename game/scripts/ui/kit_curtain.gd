class_name KitCurtain
extends CanvasLayer
## Dark over everything while one run goes and the next one comes (P2-154, spec
## v2.68), then away over a moment. It hangs in the window itself, so it stays
## while the scenes change. Without it he sees the old picture stand still while
## the next map loads, and that map's first picture before anybody has set its light.

## Over the menus and the pages that lie on them.
const LAYER := 100
## Seconds it takes to go.
const GOES := 0.3

static var _there: KitCurtain

var _dark: ColorRect
var _goes: bool = false


func _init() -> void:
	name = "KitCurtain"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dark = ColorRect.new()
	# The program's own picture, while it starts, stands on the same.
	_dark.color = ProjectSettings.get_setting("application/boot_splash/bg_color", Color.BLACK)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dark)


## Dark at once.
static func cover(tree: SceneTree) -> void:
	if not is_instance_valid(_there):
		_there = KitCurtain.new()
		tree.root.add_child.call_deferred(_there)
	_there._goes = false
	_there._dark.modulate.a = 1.0
	_there.visible = true


## The next one is there: it goes.
static func lift() -> void:
	if is_instance_valid(_there):
		_there._goes = true


## Whether anything is behind it that he doesn't see yet.
static func is_down() -> bool:
	return is_instance_valid(_there) and _there.visible


func _process(delta: float) -> void:
	if not _goes or not visible:
		return
	_dark.modulate.a -= KitClock.real_delta(delta) / GOES
	visible = _dark.modulate.a > 0.0
