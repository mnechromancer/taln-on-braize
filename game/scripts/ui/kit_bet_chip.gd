class_name KitBetChip
extends PanelContainer
## What Toa'uma bets Taln can't do (P2-116, KitBets), for as long as he has for it:
## what, how far he is, and a bar that gets shorter. Then for a moment how it went.
## At the left, where they say it; a story stands under it (KitHud._put_talk).

const WIDE := 250.0
const BAR := 4.0
## How long it stays once it is over (seconds).
const STAYS := 3.0

var run: KitRun

var _icon: KitIcon
var _what: Label
var _so_far: Label
var _back: ColorRect
var _fill: ColorRect
var _style: StyleBoxFlat
var _whole: float = 1.0
var _stays: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style = StyleBoxFlat.new()
	_style.bg_color = KitHud.DARK_TALK
	_style.set_content_margin_all(6.0)
	_style.content_margin_right = 12.0
	_style.border_width_left = 3
	_style.border_color = KitLook.PALETTE.color(&"honor")
	add_theme_stylebox_override(&"panel", _style)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 10)
	add_child(row)
	_icon = KitIcons.image(&"bet", 2)
	row.add_child(_icon)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 4)
	column.custom_minimum_size.x = WIDE
	row.add_child(column)
	var words := HBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override(&"separation", 10)
	column.add_child(words)
	_what = _label(KitHud.TEXT)
	_what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_what)
	_so_far = MenuLook.in_slab(_label(KitLook.PALETTE.color(&"honor")))
	words.add_child(_so_far)
	_back = ColorRect.new()
	_back.color = KitHud.TRACK
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.custom_minimum_size.y = BAR
	column.add_child(_back)
	_fill = ColorRect.new()
	_fill.color = KitLook.PALETTE.color(&"honor")
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(_fill)
	visible = false


func _label(color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", 16)
	label.add_theme_color_override(&"font_color", color)
	return label


func set_up(of: KitRun) -> void:
	run = of
	run.bets.asked.connect(func(bet: KitBet, many: int) -> void:
		_what.text = KitText.bet_on(bet.id, many)
		_whole = maxf(bet.seconds, 0.01)
		_style.border_color = KitLook.PALETTE.color(&"honor")
		_stays = 0.0)
	run.bets.was_done.connect(func(_bet: KitBet) -> void: _over(KitText.BET_DONE, KitLook.elite_gold()))
	run.bets.bellowed.connect(func(_at: Vector3, _radius: float, _hits: int) -> void: _stays = 0.0)
	run.bets.ran_out.connect(func(_bet: KitBet) -> void: _over(KitText.BET_NOT, KitHud.DIM))
	run.bets.came_to_nothing.connect(func(_bet: KitBet) -> void: _stays = 0.0)


func _over(text: String, color: Color) -> void:
	_what.text = text
	_style.border_color = color
	_stays = STAYS


## Each frame, by the HUD.
func show_it(dt: float) -> void:
	var bets: KitBets = run.bets
	# He owes him a shout: until he has shouted.
	_stays = maxf(0.0, _stays - dt) if bets.state != KitBets.State.PAYS else STAYS
	var goes_on: bool = bets.bet != null and bets.state == KitBets.State.ON
	visible = (goes_on or _stays > 0.0) and not run.story.is_quiet()
	if not visible:
		return
	_so_far.visible = goes_on and bets.now >= 1.0 and bets.many > 1
	# "2" alone beside "Crush 4 with one wall" says nothing (P2-125).
	_so_far.text = (KitText.BET_SO_FAR if bets.bet and bets.bet.id in [KitBets.AIR, KitBets.CLEAN] else KitText.BET_BEST) % floori(bets.now)
	_back.visible = goes_on
	_fill.size = Vector2(_back.size.x * clampf(bets.left / _whole, 0.0, 1.0), BAR)
	reset_size()
