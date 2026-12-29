class_name PadMenu
extends CanvasLayer
## The pause menu's Controller page (P2-53, spec v1.68): the gyro, how fast the
## sticks and the gyro turn the view, which way is up, and whether it shakes.
## A press goes to a row's next value, left and right go back and on. What he
## sets is kept (PadSettings).

signal closed

const WIDTH := 420.0
const SHADE := 0.6
const ROWS: Array[StringName] = [&"gyro", &"gyro_speed", &"stick_speed", &"turned_round", &"shakes", &"back"]

var is_open: bool = false

var _cover: ColorRect
var _rows: Dictionary[StringName, Button] = {}


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	var column: VBoxContainer = MenuLook.panel(self, SHADE)
	_cover = MenuLook.cover_of(column)
	column.add_child(MenuLook.label(UiText.PAD_TITLE, 28, MenuLook.HONOR))
	for id in ROWS:
		var row: Button = MenuLook.button("", WIDTH)
		row.pressed.connect(change.bind(id, 1))
		column.add_child(row)
		_rows[id] = row
	column.add_child(MenuLook.label(UiText.PAD_HINT, 13, MenuLook.TEXT))
	_cover.visible = false


func open() -> void:
	PadSettings.read()
	is_open = true
	_cover.visible = true
	_write()
	_rows[&"gyro"].grab_focus()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_cover.visible = false
	closed.emit()


## Turns a row by one, on or back.
func change(id: StringName, by: int) -> void:
	match id:
		&"gyro":
			PadSettings.gyro = posmod(PadSettings.gyro + by, PadSettings.Gyro.size()) as PadSettings.Gyro
		&"gyro_speed":
			PadSettings.gyro_speed = PadSettings.next_of(PadSettings.GYRO_SPEEDS, PadSettings.gyro_speed, by)
		&"stick_speed":
			PadSettings.stick_speed = PadSettings.next_of(PadSettings.SPEEDS, PadSettings.stick_speed, by)
		&"turned_round":
			PadSettings.turned_round = not PadSettings.turned_round
		&"shakes":
			PadSettings.shakes = not PadSettings.shakes
		&"back":
			close()
			return
	PadSettings.save()
	_write()


func row_texts() -> Array[String]:
	var texts: Array[String] = []
	for id in ROWS:
		texts.append(_rows[id].text)
	return texts


func _write() -> void:
	var has_gyro: bool = KitPad.has_gyro()
	_rows[&"gyro"].text = UiText.PAD_GYRO % (UiText.PAD_GYRO_WHEN[PadSettings.gyro] if has_gyro else UiText.PAD_NO_GYRO)
	_rows[&"gyro_speed"].text = UiText.PAD_GYRO_SPEED % PadSettings.gyro_speed
	_rows[&"stick_speed"].text = UiText.PAD_STICK_SPEED % PadSettings.stick_speed
	_rows[&"turned_round"].text = UiText.PAD_UP_IS_DOWN if PadSettings.turned_round else UiText.PAD_UP_IS_UP
	_rows[&"shakes"].text = UiText.PAD_SHAKES if PadSettings.shakes else UiText.PAD_STILL
	_rows[&"back"].text = UiText.PAD_BACK


## Before the rows themselves: left and right are theirs.
func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel") or KitPad.is_back(event) or event.is_action_pressed("pause"):
		close()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		for id in ROWS:
			if _rows[id].has_focus() and id != &"back":
				change(id, 1 if event.is_action_pressed("ui_right") else -1)
	else:
		return
	get_viewport().set_input_as_handled()
