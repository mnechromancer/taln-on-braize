class_name KitHud
extends CanvasLayer
## The four-kit run's screen (P2-41, spec v1.54): what to do now and how the
## Well and Braize's stones stand at the top, the map at the right, and at the
## bottom Taln's health, the buttons of the kit in his hand and the four kits.
## New things come one at a time on a card over the buttons. It asks and never
## tells: nothing here changes the run.

## How dark it is behind the lines at the top, and how far down.
const SHADE := 0.62
const SHADE_HIGH := 104.0
## The same under a bright sky.
const SHADE_DAY := 0.9
const SHADE_HIGH_DAY := 156.0
const TEXT := Color("d8d2c4")
const DIM := Color("8c867a")
## What the bars are, over the sky.
const NAME := Color("aaa395")
const DARK := Color("0b0b0e", 0.72)
## So many ways a kit can have in its cell: the one he picked and what he learned.
const WAYS_SHOWN := 4
## Behind what they say: a bright sky must not come through between small letters.
const DARK_TALK := Color("0b0b0e", 0.8)
## Under the small map, whose marks are small: what stands behind it doesn't show.
const DARK_MAP := Color("0b0b0e", 0.92)
## Behind a line over the middle, which has an outline as well.
const DARK_LINE := Color("0b0b0e", 0.5)
const TRACK := Color("0b0b0e", 0.85)
const CARD_SECONDS := 7.0
## The card of an ability he hasn't used yet stays this long, if none waits.
const CARD_MOST := 25.0
## A card about a kit's own two buttons goes this soon once he has used it,
## not before he can have looked at it, and stays no longer than this.
const TEACH_AFTER := 0.8
const TEACH_LEAST := 2.0
const TEACH_MOST := 14.0
const LINE_SECONDS := 1.8
## How far under the middle it stands while he is under the map.
const LINE_BELOW := 96.0
## A warning stays longer than anything else said there.
const WARN_SECONDS := 3.0
## And goes this fast once it is over.
const WARN_GOES := 0.25
const POP_SECONDS := 0.9
const POPS := 16
const ELITES := 2
const BAR_WIDE := 130.0
const BAR_NARROW := 84.0
const TALK_WIDE := 520.0
## A story stands at the left, clear of the fight: how wide at most, and where.
const STORY_WIDE := 320.0
const STORY_AT := Vector2(16.0, 92.0)
const TALK_STEP := 130.0
## What is said in the middle stays this far from both edges: a story reaches so far in.
const MIDDLE_FROM := 420.0
const NEXT_WIDE := 90.0
## Room for the longest thing beside that bar, or his kits over it change their width with every wave.
const LIGHT_WIDE := 136.0
const HOW_LONG_HIGH := 3.0
const NEXT_BESIDE := 12.0
const HEALTH_WIDE := 330.0
## How much of a name is left while its ability isn't ready.
const NOT_READY := 0.75
## And one that is, with nothing to use it on.
const NO_USE := 0.4
## Where his Health was.
const LOST := Color("4a453d")
## A blow shows red at the edges (P2-109): at least so much of it, all of it at
## so much Health at once, and gone after so many seconds.
const HURT_LEAST := 0.3
const HURT_FULL := 60.0
const HURT_STAYS := 0.9
## How much of its end shines while it comes back, and when he is told that it does.
const MENDS_WIDE := 4.0
const HEALTH_LOW := 0.7
## How red the edges are when he begins to have little left, and with nothing.
const LAST_RED := Vector2(0.45, 0.95)
## So far outside one of their marks he is told what it is.
const RING_NEAR := 1.5
const CARD_WIDE := 264.0
## How a card comes in from the side, so he sees that one is there.
const CARD_COMES := 0.2
const CARD_FROM := 60.0
const SLOT_WIDE := 54.0
## Between what his kit does and his ways out.
const WAYS_GAP := 6.0
const MOUSE_PICTURES: Dictionary[int, StringName] = {-MOUSE_BUTTON_LEFT: &"mouse_left", -MOUSE_BUTTON_RIGHT: &"mouse_right"}
const PAD_PICTURES: Dictionary[String, StringName] = {
	"Cross": &"pad_cross", "Circle": &"pad_circle", "Square": &"pad_square", "Triangle": &"pad_triangle",
}
## An ability that is ready again lights up for this long.
const READY_SECONDS := 0.35
## But only if he had to wait for longer than this.
const LONG_WAIT := 1.0
## What was said last is still shown with a line that comes this soon after it.
const LINE_KEPT := 1.0
## Things he does without are drawn this faint.
## How long a button that isn't ready shakes when he presses it, how far, how fast.
const NO_SECONDS := 0.28
const NO_FAR := 3.0
const NO_FAST := 70.0
const SLOTS: Array[StringName] = [&"left", &"right", &"q", &"e", &"r", &"f"]

@export var run: KitRun

var _root: Control
var _aim: Label
var _aim_icon: KitIcon
var _bars: Dictionary[StringName, Dictionary] = {}
var _health: Dictionary
var _heart: KitIcon
## He wears the plate that he took back (KitThief).
var _plate: KitIcon
var _how_long: ColorRect
## Seconds of his heart.
var _beats: float = 0.0
## The end of his Health that comes back just now.
var _mends: ColorRect
## What the last blow took off it, how much of the bar that reaches, and how long it still stays.
var _struck_off: KitLost
## The same for the Well.
var _well_lost: KitLost
var _light: Dictionary
var _light_text: Label
var _light_plate: Control
var _slots: Dictionary[StringName, Dictionary] = {}
var _ways_out: Dictionary[StringName, Dictionary] = {}
var _kits: Array[Dictionary] = []
var _cross: KitCross
var _map: KitMap
var _legend: KitLegend
var _pointer: KitPointer
var _eye: KitEyeMark
var _keep: KitKeepMark
var _mark: KitGoalMark
## The kit and the button the card that is up is about; empty: it is no such card.
var _teaches: Array[StringName] = []
## What he has used himself, by kit, since it came to him.
var _used: Dictionary[StringName, Array] = {}
## What those near the Well would take off it, at the end of its bar.
var _risk: ColorRect
var _line: Label
var _line_home: float = 0.0
var _line_left: float = 0.0
## What it says he lacks: the kit, the ability, the words (Kit.lacks). Empty while it says something else.
var _lacks: Array = []
## What stands there is only the name of what he did well.
var _is_praise: bool = false
## What is about to hurt him, with its picture, over whatever else is said.
var _warning: PanelContainer
var _warning_text: Label
var _warning_left: float = 0.0
## What Taln or Toa'uma says at a station: his face, what he says, and what
## was said before it.
var _talk: PanelContainer
## What he has to hear: under the bars, in the middle.
var _talk_calls: bool = false
var _talk_style: StyleBoxFlat
var _face: KitIcon
var _speaker: Label
var _spoken: Label
var _before: Label
var _spoken_left: float = 0.0
var _hint: Label
var _card: PanelContainer
var _card_icon: KitIcon
var _card_name: Label
var _card_line: Label
var _card_style: StyleBoxFlat
var _card_left: float = 0.0
## What the card is about, if he can press it, and how long it is up.
var _card_for: StringName = &""
var _card_up: float = 0.0
## The one that is up, to show it again.
var _shown: Array = []
## Cards that wait: [name, line, color, ability, icon].
var _cards: Array[Array] = []
var _pops: Array[Dictionary] = []
var _next_pop: int = 0
var _hurt: ColorRect
var _hurt_look: ShaderMaterial
## How much of a blow still shows at the edges, 0 to 1.
var _hurt_much: float = 0.0
var _last_health: float = 0.0
## He knows how the way under a road gets fast.
var _told_clear: bool = false
## He knows who joins on a road whose outpost is down.
var _told_won: bool = false
## Elites he has met: a bar each, for the nearest ones.
var _elites: Array[Dictionary] = []
var _next_up: Control
var _next_bar: Dictionary = {}
var _elite_marks: KitEliteMarks
var _blows: KitBlows
var _bet: KitBetChip
## What a run on Roshar has a line for (KitPast.shown).
var _past: Dictionary = {}
## The bars at the top, and under them, on the whole way, which place he is at
## and a small picture for each thing he does without.
var _top_row: Control
var _top_column: Control
var _bottom: Control
var _health_row: Control
static var _told_plainer: Array[String] = []
var _corner: Control
var _without: HBoxContainer
## What stays where it is on the screen in this frame, so what comes up in the
## world's places keeps out of it (P2-82).
var taken: Array[Rect2] = []


func _ready() -> void:
	layer = 10
	visible = false
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt = ColorRect.new()
	_hurt_look = ShaderMaterial.new()
	_hurt_look.shader = preload("res://shaders/kit_hurt.gdshader")
	_hurt_look.set_shader_parameter("color", KitLook.foe_crack())
	_hurt.material = _hurt_look
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hurt)
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cross = KitCross.new()
	_cross.run = run
	_root.add_child(_cross)
	_cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blows = KitBlows.new()
	_blows.run = run
	_root.add_child(_blows)
	_blows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_elite_marks = KitEliteMarks.new()
	_elite_marks.run = run
	_elite_marks.hud = self
	_root.add_child(_elite_marks)
	_elite_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mark = KitGoalMark.new()
	_mark.run = run
	_mark.hud = self
	_root.add_child(_mark)
	_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pointer = KitPointer.new()
	_pointer.run = run
	_pointer.hud = self
	_root.add_child(_pointer)
	_pointer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eye = KitEyeMark.new()
	_eye.run = run
	_eye.hud = self
	_root.add_child(_eye)
	_eye.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_keep = KitKeepMark.new()
	_keep.run = run
	_keep.hud = self
	_root.add_child(_keep)
	_keep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top()
	_build_bottom()
	_build_card()
	_build_kits()
	_map = KitMap.new()
	_map.run = run
	_root.add_child(_map)
	_map.anchor_left = 1.0
	_map.anchor_right = 1.0
	_map.anchor_top = 0.5
	_map.anchor_bottom = 0.5
	var small: Vector2 = KitMap.size_for(run.map_rect)
	_map.offset_left = -16.0 - small.x
	_map.offset_right = -16.0
	_map.offset_top = -small.y * 0.5 - 40.0
	_map.offset_bottom = small.y * 0.5 - 40.0
	_legend = KitLegend.new()
	_legend.run = run
	_legend.map = _map
	_root.add_child(_legend)
	for i in POPS:
		var label := MenuLook.in_slab(_text("", 18, TEXT))
		label.visible = false
		_root.add_child(label)
		_pops.append({"label": label, "at": Vector3.ZERO, "left": 0.0})


## Once the run has everything it is told of.
func set_up() -> void:
	run.said.connect(func(text: String) -> void:
		if _warning_left <= 0.0 or _warning_text.text != KitText.with_buttons(text):
			say(text))
	run.warned.connect(warn)
	run.settled.connect(_settle)
	run.popped.connect(_pop)
	_blows.set_up()
	_bet.set_up(run)
	run.bets.asked.connect(func(_which: KitBet, _many: int) -> void:
		if Meta.state().know_kit_hint(&"bet"):
			# Its bar runs already.
			card_now(KitText.BET_CARD[0], KitText.BET_CARD[1], KitLook.PALETTE.color(&"honor"), &"bet"))
	(run.get_node(^"KitWell") as KitWell).went_dark.connect(func(left: int) -> void:
		if left > 0 and not run.strikes_well and run.story.tells_of_well() and Meta.state().know_kit_hint(&"well_stone"):
			card_now(KitText.WELL_STONE_CARD[0], KitText.WELL_STONE_CARD[1], KitLook.PALETTE.color(&"honor"), &"well"))
	if run.turns:
		run.turns.started.connect(func(_ring: KitTurns.Ring) -> void:
			if Meta.state().know_kit_hint(&"turns"):
				card_now(KitText.TURNS_CARD[0], KitText.TURNS_CARD[1], KitLook.PALETTE.color(&"honor"), &"rings"))
	run.combo_done.connect(_on_combo)
	run.progress.hinted.connect(func(text: String) -> void: card("", text, TEXT, &"", &"hand"))
	run.progress.learned.connect(func(kit: Kit, ability: StringName) -> void:
		var words: Array = KitText.of(kit.id, ability)
		var key: StringName = kit.keys.get(ability, &"")
		card(_title(key, words[0]), words[1], kit.color(), ability, ability))
	run.progress.stepped.connect(func(kit: Kit) -> void:
		card(KitText.STEP % KitText.big(run.called(kit.id)), KitText.STEP_LINE, kit.color(), &"", &"harder"))
	run.progress.knew.connect(func(kit: Kit) -> void:
		var way: StringName = run.progress.knew_way if kit.ways.has(run.progress.knew_way) else kit.all_ways()[-1]
		if run.progress.is_settled():
			_card_of_node(kit, way)
		else:
			say(KitText.KNACKS[way][0]))
	run.speed.helped.connect(_say_what_is_plainer)
	run.progress.took.connect(_introduce)
	run.progress.came_back.connect(func(kit: Kit) -> void:
		card(KitText.NAMES[kit.id], KitText.KIT_BACK, kit.color(), &"", kit.id))
	run.story.spoke.connect(_on_spoke)
	run.hands.refused.connect(func(button: StringName) -> void:
		var one: Dictionary = _ways_out[button] if _ways_out.has(button) else _slots[button]
		one.no = NO_SECONDS
		one["refused"] = true)
	run.earth().tower_broke.connect(_map.cross_out)
	for kit in run.kits:
		kit.used.connect(func(ability: StringName, by_itself: bool) -> void:
			if not by_itself:
				(_used.get_or_add(kit.id, []) as Array).append(ability))
	run.began.connect(func(first: StringName, _everything: bool) -> void:
		if run.cycle and run.cycle.is_hold():
			if Meta.state().know_kit_hint(&"hold"):
				card(KitText.HOLD_CARD[0], KitText.HOLD_CARD[1], KitLook.PALETTE.color(&"honor"), &"", &"well")
		elif run.story.tells_of_well() and run.layout.goal == KitMapLayout.Goal.WELL and Meta.state().know_kit_hint(&"well"):
			card(KitText.WELL_CARD[0], KitText.WELL_CARD[1] if run.story.final == null else KitText.FINAL_WELL_CARD, KitLook.PALETTE.color(&"honor"), &"", &"well")
		# The one he begins with, the first time he ever has it.
		var teaches: bool = Meta.state().know_kit_hint(StringName("kit." + first))
		var second: int = _cards.size() + 1
		if teaches:
			_introduce(run.kit(first))
		if run.progress.is_settled():
			_cards_of_what_he_has.call_deferred()
		if run.story.is_on():
			var words: Dictionary = KitText.station(run.story.station.id)
			card(words.name, words.rule, KitLook.PALETTE.color(&"day_low") if run.story.is_past() else KitLook.foe_light(), &"", words.icon)
			if teaches:
				# After the first button, since he meets it as soon as he has used that.
				_cards.insert(second, _cards.pop_back())
			if run.story.march:
				_card_of_way(run.story.march.state)
			if run.story.is_again():
				card(KitText.ALSO_CARD % KitText.ALSO[run.story.also.id][0], KitText.ALSO[run.story.also.id][1], KitLook.foe_light(), &"", KitText.STATIONS[run.story.also.id].icon))
	run.outpost_fell.connect(func(_stone: KitFoeStone) -> void:
		if run.layout.under_pace > 1.0 and not _told_clear:
			_told_clear = true
			card("", KitText.HINT_CLEAR, TEXT, &"", &"fast"))
	run.road_won.connect(func(road: int) -> void:
		if not _told_won:
			_told_won = true
			card(KitText.WON, (KitText.WON_LINE % KitText.SIDES[run.layout.roads[road].id]).replace("  ", " "), KitLook.PALETTE.color(&"honor"), &"", &"summon"))
	run.foes.met.connect(_on_met)
	run.fused.met.connect(_on_fused_met)
	run.thief.took.connect(func(_foe: KitFoes.Foe) -> void: _tell_plate(&"plate", KitText.PLATE_CARD))
	run.thief.came.connect(func(_foe: KitFoes.Foe) -> void: _tell_plate(&"plate", KitText.PLATE_CARD))
	run.thief.gave_back.connect(func() -> void: _tell_plate(&"plated", KitText.PLATED_CARD))
	run.practice.came.connect(func(id: StringName) -> void:
		if run.practice.many == 0:
			_cards.clear()
			_shown = []
			if run.progress.is_trial():
				card_now(KitText.TRY, KitText.with_buttons(KitText.TRY_CARD), MenuLook.HONOR, &"points")
				return
			card_now(KitText.practice_name(id), KitText.practice_line(id, 0.0), KitLook.elite_gold() if KitFoes.ELITES.has(id) else KitLook.foe_light(), KitPractice.icon(id)))
	run.shots.marked.connect(_on_marked)
	run.landed_hard.connect(func(_at: Vector3, speed: float, _hits: int) -> void: _cross.landed(speed))
	run.feel.struck.connect(_cross.struck)
	run.meteor().kept_speed.connect(func() -> void:
		_cross.kept()
		if Meta.state().know_kit_hint(&"speed"):
			card(KitText.SPEED_CARD[0], KitText.SPEED_CARD[1], run.meteor().color(), &"", &"fast"))
	run.breaker_rose.connect(func() -> void:
		var why: bool = run.story.tells_of_well() and run.layout.goal == KitMapLayout.Goal.WELL and Meta.state().know_kit_hint(&"walks")
		if why:
			card_now.callv(KitText.walks_card(run.tuning.stone_blows) + [KitLook.foe_crack(), run.breaker.icon()])
		if run.ride.is_there() and Meta.state().know_kit_hint(&"ride"):
			# Right after that one: it is about now, and the others can wait.
			_cards.insert(1 if why else 0, [KitText.RIDE_CARD[0], KitText.RIDE_CARD[1], KitLook.PALETTE.color(&"honor"), &"", run.breaker.icon()]))
	run.story.talk.began.connect(func(_name: StringName, _index: int) -> void:
		# What was said before belongs to something else.
		_spoken.text = "")
	run.breaker_opened.connect(func() -> void:
		# In water it can hardly be hurt yet, and the line at the top says so.
		if run.breaker.takes >= 1.0 and not run.practice.on:
			say(KitText.NAMELESS_OPENED if run.story.has_rule(KitStation.Rule.NAMES) else KitText.BREAKER_OPENED))


## What he has just given up on the whole way, and what he does without anyway.
func _card_of_way(way: KitMarch.State) -> void:
	for old: Node in _without.get_children():
		_without.remove_child(old)
		old.queue_free()
	_without.add_child(_text(KitText.MARCH_LEG % (way.at + 1), 15, TEXT))
	for id in way.without:
		var icon: KitIcon = KitIcons.image(KitText.STATIONS[id].icon, 1)
		_without.add_child(icon)
	if not way.without.is_empty():
		var newest: StringName = way.without[-1]
		card(KitText.MARCH_CARD % KitText.ALSO[newest][0], KitText.ALSO[newest][1], KitLook.foe_light(), &"", KitText.STATIONS[newest].icon)


## What the kit can do as it comes to him: its own two buttons, and what it has
## with them from the start. Each card stays until he has used that one, and its
## button glows.
func _introduce(kit: Kit) -> void:
	_used.erase(kit.id)
	var both: Array[StringName] = [&"left", &"right"]
	if kit.shown_first == &"right":
		both.reverse()
	for ability: StringName in both + kit.from_the_start:
		var words: Array = KitText.of(kit.id, ability)
		_cards.append([_title(kit.keys.get(ability, ability), words[0]), words[1], kit.color(), &"", KitIcons.ability(kit.id, ability), kit.id, ability])


## The button and what it does by name, or the button alone where nothing has a name.
func _title(key: StringName, called: String) -> String:
	if run.story.has_rule(KitStation.Rule.NAMES):
		called = ""
	return called if key.is_empty() else ("{%s}   %s" % [key, called]).strip_edges()


## Whether the card that is up waits for him to use what it is about.
func _card_waits() -> bool:
	if _teaches.is_empty():
		return run.progress.waits_for(_card_for)
	return run.hand.id == _teaches[0] and not _has_used(_teaches[0], _teaches[1])


func _has_used(kit: StringName, button: StringName) -> bool:
	return (_used.get(kit, []) as Array).has(button)


## A new run on the same scene.
func reset() -> void:
	_cards.clear()
	_card_left = 0.0
	_card_for = &""
	_teaches.clear()
	_used.clear()
	_card.visible = false
	_line_left = 0.0
	_line.text = ""
	_warning_left = 0.0
	_warning.visible = false
	_spoken_left = 0.0
	_spoken.text = ""
	_before.text = ""
	_talk.visible = false


# --- pieces ----------------------------------------------------------------------

func _text(text: String, size: int, color: Color) -> Label:
	var label: Label = MenuLook.label(text, size, color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	label.add_theme_constant_override(&"outline_size", 5)
	return label


static func _width_of(label: Label, text: String) -> float:
	return label.get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size(&"font_size")).x


## Small words need something dark behind them: rings, light and bright stone
## all come by down there.
func _backed(what: Control, beside: float, over: float) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override(&"panel", _dark(DARK, beside, over))
	plate.add_child(what)
	return plate


static func _dark(color: Color, beside: float, over: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_left = beside
	style.content_margin_right = beside
	style.content_margin_top = over
	style.content_margin_bottom = over
	return style


func _bar(size: Vector2, color: Color) -> Dictionary:
	var back := ColorRect.new()
	back.color = TRACK
	back.custom_minimum_size = size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = color
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.position = Vector2(2.0, 2.0)
	fill.size = size - Vector2(4.0, 4.0)
	back.add_child(fill)
	return {"back": back, "fill": fill, "wide": size.x - 4.0}


func _fill(bar: Dictionary, share: float) -> void:
	(bar.fill as ColorRect).size.x = bar.wide * clampf(share, 0.0, 1.0)


## Dark behind the top lines: a Fortress's crystals and a bright sky stand right there.
func _build_shade() -> void:
	var by_day: bool = run.layout.place != null and run.layout.place.day
	var dark: float = SHADE_DAY if by_day else SHADE
	var fade := Gradient.new()
	fade.set_color(0, Color(0.0, 0.0, 0.0, dark))
	fade.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	fade.add_point(0.55, Color(0.0, 0.0, 0.0, dark * 0.8))
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.width = 4
	picture.height = 64
	picture.fill_to = Vector2(0.0, 1.0)
	var shade := TextureRect.new()
	shade.texture = picture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shade.offset_bottom = SHADE_HIGH_DAY if by_day else SHADE_HIGH


func _build_top() -> void:
	_build_shade()
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 6)
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	_root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.position.y = 14.0
	_top_column = column
	var aim := HBoxContainer.new()
	aim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aim.add_theme_constant_override(&"separation", 8)
	aim.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(aim)
	_aim_icon = KitIcons.image(&"fortress", 1)
	aim.add_child(_aim_icon)
	_aim = MenuLook.in_slab(_text("", 20, TEXT))
	aim.add_child(_aim)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	_top_row = row
	_without = HBoxContainer.new()
	_without.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_without.add_theme_constant_override(&"separation", 8)
	_without.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_without)
	var threat: Color = KitLook.foe_light()
	# What, what it is called where there are several, its color and its icon.
	var bars: Array[Array] = [[&"well", KitText.well_of(run.layout), KitLook.PALETTE.color(&"honor"), KitMenu.GOAL_ICONS[run.layout.goal]]]
	for road in run.layout.roads:
		var side: String = KitText.SIDES[road.id]
		bars.append([road.id, side.capitalize() if not side.is_empty() else KitText.OUTPOST, threat, &"fortress"])
	bars.append([&"breaker", KitText.BREAKER, threat, &"thunderclast"])
	for one: Array in bars:
		var bar: Dictionary = _bar(Vector2(BAR_WIDE if bars.size() < 5 else BAR_NARROW, 11.0), one[2])
		bar["caption"] = one[1]
		row.add_child(_with_icon(bar, one[3], one[1], NAME, 14))
		_bars[one[0]] = bar
	_risk = ColorRect.new()
	_risk.color = KitLook.foe_crack()
	_risk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_bars[&"well"].back as Control).add_child(_risk)
	_well_lost = KitLost.new(_bars[&"well"], KitLook.foe_light())
	run.well_hit.connect(func(_amount: float) -> void: _well_lost.strike())
	_past = _bar(Vector2(200.0, 9.0), KitLook.PALETTE.color(&"day_low"))
	var past: Control = _with_icon(_past, &"storm", "", TEXT, 15)
	past.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	past.visible = false
	column.add_child(past)
	var those := HBoxContainer.new()
	those.mouse_filter = Control.MOUSE_FILTER_IGNORE
	those.add_theme_constant_override(&"separation", 14)
	those.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(those)
	for i in ELITES:
		var bar: Dictionary = _bar(Vector2(220.0, 11.0), KitLook.elite_gold())
		var cell: Control = _with_icon(bar, &"kit_duelist", "", TEXT, 15)
		cell.visible = false
		those.add_child(cell)
		# The kit it is shut to beside the lock, and what he can do about it.
		bar["does"] = _text("", 15, TEXT)
		(bar.name as Control).add_sibling(bar.does)
		(bar.lock as Control).queue_free()
		bar["lock"] = KitIcons.image(&"shut", 2)
		bar["to"] = KitIcons.image(&"meteor", 2)
		for one: Control in [bar.lock, bar.to]:
			cell.add_child(one)
			one.visible = false
		bar["plate"] = KitIcons.image(&"plate", 2)
		cell.add_child(bar.plate)
		cell.move_child(bar.plate, 1)
		(bar.plate as Control).visible = false
		bar["lights"] = KitLights.new()
		(bar.does as Control).add_sibling(bar.lights)
		_elites.append(bar)
	_root.add_child(_build_talk())
	_bet = KitBetChip.new()
	_bet.position = STORY_AT
	_root.add_child(_bet)
	_line = MenuLook.in_slab(_text("", 24, TEXT))
	_line.add_theme_stylebox_override(&"normal", _dark(DARK_LINE, 12.0, 1.0))
	_line.add_theme_constant_override(&"outline_size", 9)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_line)
	_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_line.position.y -= 130.0
	_line_home = _line.offset_top
	_build_warning()
	_hint = _text("", 16, TEXT)
	_hint.add_theme_stylebox_override(&"normal", _dark(DARK_LINE, 8.0, 1.0))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.position.y += 46.0


## A bar with its icon before it and what it is called over it.
func _with_icon(bar: Dictionary, icon: StringName, caption: String, color: Color, size: int) -> Control:
	var cell := HBoxContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_theme_constant_override(&"separation", 6)
	bar["icon"] = KitIcons.image(icon, 2)
	cell.add_child(bar.icon)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 1)
	cell.add_child(words)
	bar["name"] = _text(caption, size, color)
	bar["lock"] = KitIcons.image(&"shut", 1)
	(bar.lock as Control).visible = false
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override(&"separation", 6)
	top.add_child(bar.name)
	top.add_child(bar.lock)
	words.add_child(top)
	words.add_child(bar.back)
	bar["cell"] = cell
	return cell


## Whoever talks: his face, and what he says beside it.
func _build_talk() -> Control:
	_talk = PanelContainer.new()
	_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = DARK_TALK
	style.set_content_margin_all(6.0)
	style.content_margin_right = 16.0
	style.border_color = KitLook.elite_gold()
	_talk.add_theme_stylebox_override(&"panel", style)
	_talk_style = style
	_how_long = ColorRect.new()
	_how_long.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_how_long.visible = false
	_root.add_child(_how_long)
	_talk.minimum_size_changed.connect(_shut_talk)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 12)
	_talk.add_child(row)
	_face = KitIcons.image(&"taln", 2)
	row.add_child(_face)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 1)
	row.add_child(words)
	_before = _text("", 14, NAME)
	_speaker = _text("", 13, NAME)
	_spoken = _text("", 19, TEXT)
	for label: Label in [_before, _speaker, _spoken]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = TALK_WIDE
		words.add_child(label)
	_talk.visible = false
	return _talk


func _build_bottom() -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 5)
	_root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.offset_bottom = -14.0
	_bottom = column

	_root.add_child(_build_next_up())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	for button in SLOTS:
		_slots[button] = _build_tile(button)
		_slots[button].merge({"waited": 0.0, "lit": 0.0, "refused": false})
		row.add_child(_slots[button].box)
	# Out of there: his leap and the way under the map, whatever kit he has.
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.x = WAYS_GAP
	row.add_child(gap)
	for button: StringName in [&"space", &"under"]:
		_ways_out[button] = _build_tile(button)
		row.add_child(_ways_out[button].box)

	var health := HBoxContainer.new()
	health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health.add_theme_constant_override(&"separation", 6)
	health.alignment = BoxContainer.ALIGNMENT_CENTER
	_health_row = _backed(health, 6.0, 1.0)
	_health_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_health_row)
	_heart = KitIcons.image(&"health", 1)
	health.add_child(_heart)
	_plate = KitIcons.image(&"plate", 1)
	_plate.visible = false
	health.add_child(_plate)
	_health = _bar(Vector2(HEALTH_WIDE, 18.0), KitLook.PALETTE.color(&"agony_dark"))
	(_health.back as ColorRect).color = LOST
	(_health.back as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	health.add_child(_health.back)
	_struck_off = KitLost.new(_health, KitLook.PALETTE.color(&"honor"))
	_mends = ColorRect.new()
	_mends.color = KitLook.PALETTE.color(&"honor")
	_mends.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_health.back as Control).add_child(_mends)


## The kit that comes into his hand by itself, left of the buttons it changes:
## over them it lay on his feet and on whoever was there.
func _build_next_up() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 8)
	row.add_child(_text(KitText.NEXT_UP, 15, TEXT))
	var icon: KitIcon = KitIcons.image(&"meteor", 2)
	row.add_child(icon)
	_next_bar = _bar(Vector2(NEXT_WIDE, 8.0), TEXT)
	_next_bar["icon"] = icon
	(_next_bar.back as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_next_bar.back)
	_next_up = _backed(row, 10.0, 3.0)
	_next_up.visible = false
	return _next_up


func _show_next_up() -> void:
	var next: Kit = run.story.next_kit
	_next_up.visible = next != null and run.story.has_rule(KitStation.Rule.NAMES)
	if not _next_up.visible:
		return
	(_next_bar.icon as KitIcon).shown = next.id
	(_next_bar.fill as ColorRect).color = next.color()
	_fill(_next_bar, run.story.kit_left / run.story.by(KitStation.Rule.NAMES).kit_warning)
	var strip: Rect2 = (_slots[SLOTS[0]].box as Control).get_parent_control().get_global_rect()
	for button in SLOTS:
		var box: Control = _slots[button].box
		if box.visible:
			strip.position.x = box.global_position.x
			break
	_next_up.size = _next_up.get_combined_minimum_size()
	_next_up.global_position = Vector2(strip.position.x - _next_up.size.x - NEXT_BESIDE, strip.get_center().y - _next_up.size.y * 0.5).round()
	if _corner.get_global_rect().grow(2.0).intersects(_next_up.get_global_rect()):
		# Letters so big that there is no room left of them.
		_next_up.global_position = Vector2(strip.position.x, strip.position.y - _next_up.size.y - 5.0).round()


## What is new, in the corner under the small map: over his buttons it lay on
## him and whoever was at his feet.
func _build_card() -> void:
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = Color("0b0b0e", 0.88)
	_card_style.border_width_left = 4
	_card_style.set_content_margin_all(12.0)
	_card.add_theme_stylebox_override(&"panel", _card_style)
	var beside := HBoxContainer.new()
	beside.add_theme_constant_override(&"separation", 14)
	_card.add_child(beside)
	_card_icon = KitIcons.image(&"light", 3)
	beside.add_child(_card_icon)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 2)
	beside.add_child(words)
	_card_name = MenuLook.in_slab(_text("", 20, TEXT))
	_card_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_name.add_theme_constant_override(&"line_spacing", 0)
	words.add_child(_card_name)
	_card_line = _text("", 16, TEXT)
	_card_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_card_line)
	_card.visible = false
	_root.add_child(_card)


## His kits in the corner, out of the way of what he looks at.
func _build_kits() -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 5)
	_root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.offset_left = 16.0
	column.offset_bottom = -14.0
	_corner = column
	for i in 4:
		column.add_child(_build_kit())

	var light := HBoxContainer.new()
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.add_theme_constant_override(&"separation", 8)
	light.add_child(KitIcons.image(&"light", 1))
	_light_text = _text(KitText.LIGHT, 13, DIM)
	_light_text.custom_minimum_size.x = LIGHT_WIDE
	light.add_child(_light_text)
	_light = _bar(Vector2(130.0, 8.0), KitLook.PALETTE.color(&"honor"))
	(_light.back as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	light.add_child(_light.back)
	_light_plate = _backed(light, 10.0, 2.0)
	_light_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_light_plate)


## A button of his: what it does as a picture, under it the key and the word. All
## of them in one low row, since he lands right over it.
func _build_tile(button: StringName) -> Dictionary:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = DARK
	style.border_width_bottom = 3
	style.set_content_margin_all(5.0)
	style.content_margin_top = 3.0
	style.content_margin_bottom = 4.0
	style.border_color = DIM
	box.add_theme_stylebox_override(&"panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 1)
	column.custom_minimum_size.x = SLOT_WIDE
	box.add_child(column)
	var icon: KitIcon = KitIcons.image(&"light", 2)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	var words := HBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 4)
	column.add_child(words)
	# The mouse's two buttons and a PlayStation's four shapes are drawn.
	var drawn: KitIcon = KitIcons.image(&"mouse_left", 1)
	drawn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(drawn)
	var key := _text(KitText.button(button, true), 12, TEXT)
	var cap := _dark(KitLook.PALETTE.color(&"ground_base"), 4.0, 0.0)
	cap.border_width_bottom = 1
	cap.border_color = KitLook.PALETTE.color(&"ground_mid")
	key.add_theme_stylebox_override(&"normal", cap)
	words.add_child(key)
	var name_label := _text("", 13, TEXT)
	words.add_child(name_label)
	return {"box": box, "style": style, "icon": icon, "mouse": drawn, "key": key, "name": name_label, "no": 0.0}


## The mouse's two buttons and a PlayStation's four shapes, or none.
static func picture_of_key(button: StringName) -> StringName:
	return PAD_PICTURES.get(KitText.button(button, true), &"") if KitPad.on else MOUSE_PICTURES.get(KeySettings.of("kit_" + button), &"")


## The key as he has it now: a picture where there is one.
func _show_key(tile: Dictionary, button: StringName) -> void:
	var word: String = KitText.button(button, true)
	var picture: StringName = picture_of_key(button)
	(tile.key as Label).text = word
	(tile.key as Label).visible = picture == &""
	(tile.mouse as Control).visible = picture != &""
	if picture != &"":
		(tile.mouse as KitIcon).shown = picture


func _build_kit() -> Control:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = DARK
	style.border_width_left = 4
	style.set_content_margin_all(5.0)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	box.add_theme_stylebox_override(&"panel", style)
	var words := HBoxContainer.new()
	words.add_theme_constant_override(&"separation", 8)
	box.add_child(words)
	var icon: KitIcon = KitIcons.image(&"meteor", 2)
	words.add_child(icon)
	var name_label := _text("", 14, TEXT)
	words.add_child(name_label)
	var count := _text("", 13, TEXT)
	words.add_child(count)
	# The one he picked, and what Fused have taught him.
	var ways: Array[KitIcon] = []
	for which in WAYS_SHOWN:
		var one: KitIcon = KitIcons.image(&"knack", 1)
		one.visible = false
		words.add_child(one)
		ways.append(one)
	var harder: KitIcon = KitIcons.image(&"harder", 1)
	words.add_child(harder)
	var steps := _text("", 12, TEXT)
	words.add_child(steps)
	var state: KitIcon = KitIcons.image(&"auto", 1)
	words.add_child(state)
	var lock: KitIcon = KitIcons.image(&"shut", 1)
	lock.visible = false
	words.add_child(lock)
	_kits.append({"lock": lock, "box": box, "style": style, "icon": icon, "name": name_label, "count": count, "ways": ways, "harder": harder, "steps": steps, "state": state})
	return box


# --- what it is told -------------------------------------------------------------

## A line over the middle, for a moment.
func say(text: String) -> void:
	_line.text = KitText.with_buttons(text)
	_fit_middle(_line, _line)
	_line_left = LINE_SECONDS
	_is_praise = false
	_lacks.clear()
	var kit: Kit = run.hand
	if kit == null or text.is_empty():
		return
	for ability: StringName in [&"left", &"right"] + kit.keys.keys():
		if kit.lacks(ability) == text:
			_lacks = [kit, ability, text]
			return


## He has it now, or another kit in his hand: "No wall close in front of you" stood
## there before the wall he had just raised (P2-125).
func _see_what_he_lacks() -> void:
	if _lacks.is_empty() or _line_left <= 0.0:
		return
	var kit: Kit = _lacks[0]
	if run.hand != kit or kit.lacks(_lacks[1]) != _lacks[2]:
		_line_left = minf(_line_left, WARN_GOES)
		_lacks.clear()


## The same for what he has to get out of.
func warn(text: String) -> void:
	_warning_text.text = KitText.with_buttons(text)
	_fit_middle(_warning_text, _warning)
	_warning_left = WARN_SECONDS
	if _is_praise:
		_line_left = minf(_line_left, WARN_GOES)


## In two rows of about the same length where one would reach into what they tell each other.
func _fit_middle(label: Label, plate: Control) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = 0.0
	var wide: float = _width_of(label, label.text)
	# What stands beside the words on their plate.
	var beside: float = plate.get_combined_minimum_size().x - wide
	var room: float = _root.size.x - MIDDLE_FROM * 2.0 - beside
	var rows: int = ceili(wide / maxf(room, 1.0))
	if rows > 1:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = minf(ceilf(wide / rows * 1.15), room) + (beside if plate == label else 0.0)
	plate.reset_size()


## It is over: whoever still reads that he has to get out of there gets out of nothing.
func _settle(text: String) -> void:
	if _warning_text.text == KitText.with_buttons(text):
		_warning_left = minf(_warning_left, WARN_GOES)


func _on_spoke(who: StringName, text: String) -> void:
	# The line before stays over it, for whoever was looking elsewhere.
	_before.text = "%s:  %s" % [_speaker.text, _spoken.text] if _spoken_left > -LINE_KEPT and not _spoken.text.is_empty() else ""
	# Going on with a talk that was cut short: what was said last, before the shouting.
	var last: Array = run.story.talk.picks_up
	if not last.is_empty():
		_before.text = "%s:  %s" % [KitText.SPEAKERS[last[0]], last[1]]
	_before.visible = not _before.text.is_empty()
	# What he needs to hear has an edge that stories don't have.
	var is_call: bool = run.story.talk.is_call()
	_talk_calls = is_call
	_talk_style.border_width_left = 5 if is_call else 0
	_speaker.text = KitText.SPEAKERS[who]
	_speaker.add_theme_color_override(&"font_color", KitLook.elite_gold() if is_call else NAME)
	_face.shown = face_of(who)
	_spoken.text = text
	_spoken.add_theme_color_override(&"font_color", TEXT if who == KitTalkText.TALN else KitLook.PALETTE.color(&"honor"))
	_spoken_left = run.story.talk.tuning.seconds(text) + 0.4
	_fit_talk()


## As wide as what they say, in steps, so that it covers no more than it has to
## and doesn't change with every line.
func _fit_talk() -> void:
	var wide: float = 0.0
	for label: Label in [_before, _speaker, _spoken]:
		if label != _before or _before.visible:
			wide = maxf(wide, label.get_theme_font(&"font").get_string_size(
					label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.get_theme_font_size(&"font_size")).x + 2.0)
	wide = minf(TALK_WIDE if _talk_calls else STORY_WIDE, ceilf(wide / TALK_STEP) * TALK_STEP)
	for label: Label in [_before, _speaker, _spoken]:
		label.custom_minimum_size.x = wide
	_talk.reset_size()
	_put_talk()


## Words that were three rows in a narrow box are one in a wide one, which the box
## only knows once they have been laid out again.
func _shut_talk() -> void:
	if _talk.size.y > _talk.get_combined_minimum_size().y:
		_talk.reset_size()
		_put_talk()


## A call under the bars, where he looks. What they tell each other at the left: it
## can wait, and the fight is in the middle (P2-115).
func _put_talk() -> void:
	var under: float = _top_column.position.y + _top_column.size.y + 6.0
	# An elite's bar is as wide as what it says, and there can be two of them (P2-117).
	_bet.position = Vector2(STORY_AT.x, maxf(STORY_AT.y, under) if _elites.any(func(bar: Dictionary) -> bool: return (bar.cell as Control).visible) else STORY_AT.y)
	_talk.position = Vector2(roundf((_root.size.x - _talk.size.x) * 0.5), under) if _talk_calls \
			else _bet.position + Vector2.DOWN * (_bet.size.y + 6.0 if _bet.visible else 0.0)


## Taln looks like what he has given up.
static func face_of(who: StringName) -> StringName:
	if who != KitTalkText.TALN:
		return who
	var given: int = Meta.state().forgotten().size()
	var tuning: KitTalkTuning = KitTalk.TUNING
	return &"taln_far" if given >= tuning.far_given else (&"taln_less" if given >= tuning.other_given else &"taln")


## What the card that is up has a picture of, or nothing.
func card_about() -> StringName:
	return _card_icon.shown if _card.visible else &""


## Something new, one after the other.
func card(title: String, line: String, color: Color, ability: StringName = &"", icon: StringName = &"light") -> void:
	_cards.append([title, line, color, ability, icon])


## What he has put points into, the first time he has it on a run (KitTree).
## What he has here for the first time ever. Once all of it is his: KitFinal and KitCycle
## give it just after the run has begun.
func _cards_of_what_he_has() -> void:
	for kit in run.owned_kits():
		for ability in kit.order:
			if kit.known.get(ability, false):
				_card_of_node(kit, ability)
		for way in kit.ways:
			_card_of_node(kit, way)


func _card_of_node(kit: Kit, node: StringName) -> void:
	if not Meta.state().know_kit_hint(StringName("has." + KitTree.key(kit.id, node))):
		return
	var words: Array = KitTree.words(kit.id, node)
	var key: StringName = kit.keys.get(node, &"")
	card(_title(key, words[0]), words[1], kit.color(), node if key != &"" and kit.in_hand else &"", KitTree.icon(kit.id, node))


func _tell_plate(hint: StringName, words: Array) -> void:
	if Meta.state().know_kit_hint(hint):
		card(words[0], words[1], KitLook.kit_color(&"meteor"), &"", &"plate")


## Something he has to know this moment: before all the others. The one that is up
## comes again, unless he has had the time for it.
func card_now(title: String, line: String, color: Color, icon: StringName) -> void:
	if _card.visible and not _shown.is_empty() and (_card_waits() or _card_up < TEACH_LEAST):
		_cards.push_front(_shown)
	_cards.push_front([title, line, color, &"", icon])
	_card.visible = false
	_card_left = 0.0


## Once for the pixels and once for the glow, as long as the game is open.
func _say_what_is_plainer() -> void:
	var glow: bool = not PlaySettings.is_fine()
	var words: Array = KitText.NO_GLOW if glow else KitText.PLAINER
	if words[0] in _told_plainer:
		return
	_told_plainer.append(words[0])
	card(words[0], words[1], TEXT, &"", &"glow" if glow else &"pixels")


## At one station nothing has its name, only its picture.
func names_things() -> bool:
	return not run.story.has_rule(KitStation.Rule.NAMES)


## What one of them is called: the one with a plate of his has a name of its own.
func name_of(foe: KitFoes.Foe) -> String:
	if not names_things():
		return ""
	var own: String = run.thief.name_of(foe) if foe.wears else ""
	return own if own != "" else KitText.FUSED[foe.type.id][0] if foe is KitFused.One else KitText.FOES[foe.type.id][0]


## A Fused has come near: what its lights are, the first time ever, and what this kind does.
func _on_fused_met(kind: StringName) -> void:
	var words: Array = KitText.FUSED[kind]
	if Meta.state().know_kit_hint(kind):
		card_now(words[0], words[1], KitLook.elite_gold(), kind)
	if Meta.state().know_kit_hint(&"fused_lights"):
		card_now(KitText.FUSED_LIGHTS[0], KitText.FUSED_LIGHTS[1], KitLook.elite_gold(), &"land_light")


## Told of one kind once, on a card; later its name is enough.
func _on_met(kind: StringName) -> void:
	var words: Array = KitText.FOES[kind]
	if not names_things():
		words = ["", KitText.STUDENT_WAIT if kind == KitFoes.STUDENT.id else words[1]]
	if run.practice.on:
		return
	if Meta.state().know_kit_hint(kind):
		card(words[0], words[1], KitLook.elite_gold() if KitFoes.ELITES.has(kind) else KitLook.foe_light(), &"", kind)
	elif names_things():
		say(words[0])


func _on_combo(id: StringName, _at: Vector3, first: bool) -> void:
	var words: Array = KitText.COMBOS.get(id, KitText.PAIRS.get(id, []))
	if first:
		card(words[0] if names_things() else "", words[1], KitLook.PALETTE.color(&"honor") if not KitPair.is_one(id) else KitLook.elite_gold(), &"", &"combo" if not KitPair.is_one(id) else id)
	elif names_things() and _warning_left <= 0.0:
		# He has something to get out of otherwise, and one text to read is enough.
		say(words[0])
		_is_praise = true


func _pop(text: String, at: Vector3) -> void:
	if run.story.is_quiet():
		return
	var one: Dictionary = _pops[_next_pop]
	_next_pop = (_next_pop + 1) % POPS
	(one.label as Label).text = text
	one.at = at
	one.left = POP_SECONDS


# --- every frame -----------------------------------------------------------------

## A menu comes up over it: what was just said would stand behind its title (P2-117).
func _notification(what: int) -> void:
	if _line and what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED]:
		_line.visible = what == NOTIFICATION_UNPAUSED
		_warning.visible = what == NOTIFICATION_UNPAUSED and _warning_left > 0.0


func _process(delta: float) -> void:
	if run.hand == null or run.last_look or (run.cycle and run.cycle.days) or (run.first_look and run.first_look.covers()):
		visible = false
		return
	visible = true
	var dt: float = KitClock.real_delta(delta)
	_aim.text = KitText.with_buttons(run.aim_text())
	_aim_icon.shown = run.aim_icon()
	# Its row stays, or the bars under it would jump.
	(_aim.get_parent() as Control).modulate.a = 0.0 if _aim.text.is_empty() else 1.0
	_show_well()
	for stone in run.outposts:
		_show_stone(_bars[run.layout.roads[stone.road].id], stone)
	_show_stone(_bars[&"breaker"], run.breaker)
	var number: String = KitText.BREAKER if not run.onward.on else KitText.BREAKER_NO % (run.onward.fell + int(not run.breaker.is_down))
	if (_bars[&"breaker"].name as Label).text != number:
		(_bars[&"breaker"].name as Label).text = number
	_leave_out()
	_show_elites()
	_show_next_up()
	_show_past()
	var health: Health = run.taln().health
	_fill(_health, health.current / run.taln().tuning.max_health)
	if health.current < _last_health - 0.5:
		_hurt_much = minf(1.0, _hurt_much + HURT_LEAST + (_last_health - health.current) / HURT_FULL)
		_struck_off.strike()
	_last_health = health.current
	_struck_off.follow(health.current / run.taln().tuning.max_health, dt)
	_well_lost.follow(run.well_health / run.tuning.well_health, dt)
	_show_mending(health.current / run.taln().tuning.max_health)
	_hurt_much = move_toward(_hurt_much, 0.0, dt / HURT_STAYS)
	# With little left it stays red, and beats with his heart (P2-122).
	var last: float = run.taln().last_of_it()
	_beats += dt * lerpf(1.0, run.sounds.tuning.heart_pitch, last)
	var red: float = maxf(_hurt_much, lerpf(LAST_RED.x, LAST_RED.y, last) * (0.75 + 0.25 * _heart_beat()) if last > 0.0 else 0.0)
	_hurt.visible = red > 0.0
	_hurt_look.set_shader_parameter("much", red)
	_hurt_look.set_shader_parameter("screen", _root.size)
	_show_slots(dt)
	_show_ways_out(dt)
	_show_kits()
	_light_text.text = KitText.with_buttons(run.progress.share_text())
	_light_plate.visible = not run.progress.has_everything() and not (run.cycle and run.cycle.hold)
	_fill(_light, run.progress.share())
	# In practice it is a clock for the next one, and nothing while that one is there.
	(_light.back as Control).visible = not run.practice.on or run.progress.share() > 0.0
	_hint.text = KitText.with_buttons(run.hand.hint_text())
	_line_left -= dt
	_see_what_he_lacks()
	_line.modulate.a = clampf(_line_left * 4.0, 0.0, 1.0)
	_spoken_left -= dt
	_talk.visible = _spoken_left > 0.0
	_bet.show_it(dt)
	_put_talk()
	_talk.modulate.a = clampf(_spoken_left * 2.0, 0.0, 1.0)
	# Under what they say, however many lines that has.
	var middle: float = _root.size.y * 0.5
	# From below he is in the upper half himself.
	var home: float = LINE_BELOW if run.taln().state == KitTaln.State.UNDER else _line_home
	var least: float = _talk.get_global_rect().end.y - _root.global_position.y + 8.0 - middle if _talk.visible and _talk_calls else home
	_warning_left -= dt
	_warning.visible = _warning_left > 0.0
	if _warning.visible:
		_warning.reset_size()
		_warning.modulate.a = clampf(_warning_left * 4.0, 0.0, 1.0)
		_warning.size = _warning.get_combined_minimum_size()
		_warning.position = Vector2(roundf((_root.size.x - _warning.size.x) * 0.5), maxf(home, least) + middle)
		least = _warning.position.y + _warning.size.y + 6.0 - middle
	_line.offset_top = maxf(home, least)
	# As high as its rows now: they are counted a frame after it is so wide.
	_line.offset_bottom = _line.offset_top + _line.get_combined_minimum_size().y
	_card_left -= dt
	_card_up += dt
	_put_card_aside()
	var waits: bool = _card.visible and _card_waits() and (_card_up < TEACH_MOST if not _teaches.is_empty() else _next_card() < 0 and _card_up < CARD_MOST)
	# He has done it: long enough to see that he has, then the next.
	if (not _teaches.is_empty() and not waits or _is_taken(_shown)) and _card_up > TEACH_LEAST:
		_card_left = minf(_card_left, TEACH_AFTER)
	if _card_left <= 0.0 and not waits:
		# What he has found himself meanwhile he isn't told any more.
		_cards.assign(_cards.filter(func(one: Array) -> bool: return not _is_taken(one) and (one.size() <= 5 or not _has_used(one[5], one[6]))))
		var which: int = _next_card()
		_card.visible = which >= 0
		if _card.visible:
			var next: Array = _cards.pop_at(which)
			_shown = next
			_card_name.text = KitText.with_buttons(next[0])
			_card_name.visible = not (next[0] as String).is_empty()
			_card_name.add_theme_color_override(&"font_color", next[2])
			_card_line.text = KitText.with_buttons(next[1])
			# As wide as it needs, but clear of his Health beside it.
			var wide: float = maxf(_width_of(_card_line, _card_line.text), _width_of(_card_name, _card_name.text) if _card_name.visible else 0.0)
			_card_line.custom_minimum_size.x = minf(CARD_WIDE, ceilf(wide) + 2.0)
			_card_name.custom_minimum_size.x = _card_line.custom_minimum_size.x
			_card_style.border_color = next[2]
			_card_for = next[3]
			_card_icon.shown = next[4]
			_teaches.assign(next.slice(5))
			_card_left = CARD_SECONDS
			_card_up = 0.0
			UiSounds.play(&"ui_card", self)
	if _card.visible:
		var there: float = ease(clampf(_card_up / CARD_COMES, 0.0, 1.0), 0.4)
		_card.modulate.a = there
		_card.reset_size()
		_card.position = _root.size - _card.size - Vector2(16.0 - CARD_FROM * (1.0 - there), 14.0)
	_see_what_is_taken()
	_show_pops(dt)


## "It fights by itself until you take it", and he has taken it (P2-130). Or
## "Don't let it in", and it is down (P2-144).
func _is_taken(one: Array) -> bool:
	return not one.is_empty() and (one[1] == KitText.KIT_BACK and run.hand.id == one[4] or one[0] == KitText.WALKS_CARD[0] and run.breaker.is_down
			or one[0] == KitText.RIDE_CARD[0] and (run.breaker.is_down or run.ride.rides > 0))


## The card that comes next. One about a button of a kit he hasn't in his hand
## waits until he has, and what two kits did together until nobody calls him.
## -1: none.
func _next_card() -> int:
	var called: bool = _spoken_left > 0.0 and run.story.talk.is_call()
	for i in _cards.size():
		if called and _cards[i][4] == &"combo":
			continue
		if _cards[i].size() <= 5 or _cards[i][5] == run.hand.id:
			return i
	return -1


## He takes another kit while a card is about a button of this one: it goes, and
## comes again when he has this one back, unless he has used it.
func _put_card_aside() -> void:
	if not _card.visible or _teaches.is_empty() or _teaches[0] == run.hand.id:
		return
	if not _has_used(_teaches[0], _teaches[1]):
		_cards.push_front(_shown)
	_teaches.clear()
	_card_left = 0.0


## The first time he stands in one of their marks he is told whose it is.
func _on_marked(at: Vector3, radius: float) -> void:
	var me: Vector3 = run.taln().global_position
	if run.over or run.ride.is_on or not run.taln().in_reach() or Vector2(me.x - at.x, me.z - at.z).length() > radius + RING_NEAR:
		return
	if Meta.state().know_kit_hint(&"rings"):
		card_now(KitText.RINGS_CARD[0], KitText.RINGS_CARD[1], KitLook.foe_light(), &"warning")


func _see_what_is_taken() -> void:
	taken.clear()
	var there: Array[Control] = [_aim, _top_row, _without, _past.cell, _talk, _bet, _corner, _card, _map, _legend, _health_row, _next_up]
	for bar in _elites:
		there.append(bar.cell)
	for button in _slots:
		there.append(_slots[button].box)
	for button in _ways_out:
		there.append(_ways_out[button].box)
	if _line_left > 0.0 and not _line.text.is_empty():
		there.append(_line)
	if _warning.visible:
		there.append(_warning)
	if not _hint.text.is_empty():
		there.append(_hint)
	for one in there:
		var box: Rect2 = one.get_global_rect()
		if box.has_area() and one.is_visible_in_tree():
			taken.append(box)


## An edge of the light their marks have, and the sign that is on the rings' card.
func _build_warning() -> void:
	_warning = PanelContainer.new()
	_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = _dark(DARK_TALK, 12.0, 5.0)
	style.border_color = KitLook.foe_light()
	style.border_width_left = 5
	_warning.add_theme_stylebox_override(&"panel", style)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 10)
	var icon := KitIcon.new()
	icon.shown = &"warning"
	_warning_text = MenuLook.in_slab(_text("", 22, TEXT))
	row.add_child(icon)
	row.add_child(_warning_text)
	_warning.add_child(row)
	_warning.visible = false
	_root.add_child(_warning)


## How the Well stands, and the end of it that those near it are about to take.
func _show_well() -> void:
	var bar: Dictionary = _bars[&"well"]
	var share: float = run.well_health / run.tuning.well_health
	_fill(bar, share)
	var gone: float = minf(run.watch.cost / run.tuning.well_health, share) if run.story.tells_of_well() else 0.0
	_risk.visible = gone > 0.0
	_risk.position = Vector2(2.0 + bar.wide * (share - gone), 2.0)
	_risk.size = Vector2(bar.wide * gone, (bar.fill as ColorRect).size.y)
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01)
	var now: bool = run.watch.warns or run.watch.stone_is_near
	_risk.color.a = 0.45 + 0.55 * beat if now else 0.75
	# Whoever got in shows for a moment, also where nobody warns him.
	var lit: float = beat * 0.8 if now else _well_lost.fresh()
	(bar.icon as KitIcon).modulate = Color.WHITE.lerp(KitLook.foe_light(), lit)
	# A little of it left is hard to see in a bar: then it says so (P2-133).
	var low: bool = run.story.tells_of_well() and share < run.story.talk.tuning.well_low and run.layout.goal == KitMapLayout.Goal.WELL
	var called: Label = bar.name
	called.text = KitText.WELL_LOW % ceili(share * 100.0) if low else String(bar.caption)
	called.add_theme_color_override(&"font_color", KitLook.foe_crack().lerp(TEXT, 0.35 * beat) if low else NAME)
	_aim.add_theme_color_override(&"font_color", TEXT.lerp(KitLook.foe_crack(), 0.35 + 0.65 * beat) if run.watch.stone_is_near or run.says_well() else TEXT)


## As he hears it: two thuds a second.
func _heart_beat() -> float:
	var at: float = fposmod(_beats, 1.0)
	return maxf(exp(-at * 7.0), 0.6 * exp(-(at - 0.25) * 7.0) if at > 0.25 else 0.0)


## His Health comes back by itself, and while it does it says so.
func _show_mending(share: float) -> void:
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	_mends.visible = run.taln().is_mending()
	_plate.visible = run.thief.is_plated
	_heart.modulate = Color.WHITE
	if _mends.visible:
		_heart.modulate = Color.WHITE.lerp(_mends.color, beat)
	elif run.taln().last_of_it() > 0.0:
		_heart.modulate = Color.WHITE.lerp(KitLook.foe_crack(), 0.8 * _heart_beat())
	if _mends.visible:
		var wide: float = minf(MENDS_WIDE, _health.wide * share)
		_mends.position = Vector2(2.0 + _health.wide * share - wide, 2.0)
		_mends.size = Vector2(wide, (_health.fill as ColorRect).size.y)
		_mends.color.a = 0.4 + 0.6 * beat
	if share < HEALTH_LOW and run.taln().is_up() and Meta.state().know_kit_hint(&"health"):
		card(KitText.HEALTH_CARD[0], KitText.HEALTH_CARD[1] % roundi(run.taln().body.mend_delay), KitLook.PALETTE.color(&"bone"), &"", &"health")


func _show_stone(bar: Dictionary, stone: KitFoeStone) -> void:
	_fill(bar, stone.share())
	var shut: bool = stone.is_shut
	(bar.fill as ColorRect).color.a = 0.35 if shut else 1.0
	(bar.icon as KitIcon).shown = stone.icon()
	(bar.icon as KitIcon).share = 1.0
	(bar.icon as KitIcon).modulate.a = 0.45 if shut else 1.0
	(bar.lock as Control).visible = shut
	# What he has broken is crossed out, not gone: he sees how many there were.
	(bar.cell as CanvasItem).modulate.a = 0.6 if stone.is_down else 1.0
	(bar.icon as KitIcon).crossed = stone.is_down


## Two of his stations: one where nobody can say how the Well or the
## Thunderclast stands, and one where nothing has a name (P2-56).
func _leave_out() -> void:
	var counts: bool = not run.story.has_rule(KitStation.Rule.COUNT)
	for one: StringName in [&"well", &"breaker"]:
		(_bars[one].back as Control).visible = counts
	var named: bool = not run.story.has_rule(KitStation.Rule.NAMES)
	for one: StringName in _bars:
		(_bars[one].name as Label).visible = named
	# Practising, the one he has before him is all there is to see to (P2-150).
	for stone in run.all_stones():
		var id: StringName = &"breaker" if stone.is_breaker else run.layout.roads[stone.road].id
		(_bars[id].cell as CanvasItem).visible = (not run.practice.on or stone == run.practice.stone) and not (run.cycle and run.cycle.hold)
	(_bars[&"well"].cell as CanvasItem).visible = not run.practice.on
	_without.visible = run.story.march != null and not run.story.is_quiet()
	# At the very end there is nothing to see to any more.
	var quiet: bool = run.story.is_quiet()
	for one: CanvasItem in [_top_row, _aim_icon, _bottom, _corner, _map, _cross]:
		one.visible = not quiet
	_hint.visible = not quiet and not _hint.text.is_empty()
	if quiet:
		_cards.clear()
		_teaches.clear()
		_card_left = 0.0
		_card_for = &""


func _show_past() -> void:
	var told: Dictionary = run.story.past.shown() if run.story.past else run.cycle.shown() if run.cycle else run.story.final.shown() if run.story.final else {}
	(_past.cell as Control).visible = not told.is_empty()
	if told.is_empty():
		return
	(_past.icon as KitIcon).shown = told.icon
	(_past.name as Label).text = told.text
	(_past.back as Control).visible = told.share >= 0.0
	(_past.fill as ColorRect).color = KitLook.foe_crack() if told.hot else KitLook.PALETTE.color(&"day_low")
	(_past.name as Label).add_theme_color_override(&"font_color", KitLook.elite_gold() if told.hot else TEXT)
	_fill(_past, told.share)


func _show_elites() -> void:
	var there: Array[KitFoes.Foe] = run.bar_foes()
	for i in _elites.size():
		var bar: Dictionary = _elites[i]
		(bar.cell as Control).visible = i < there.size()
		if i >= there.size():
			continue
		_fill(bar, there[i].hp / there[i].most)
		var one := there[i] as KitFused.One
		var state: String = run.fused.state_text(one) if one else run.foes.state_text(there[i])
		(bar.lights as KitLights).one = one
		(bar.icon as KitIcon).shown = there[i].type.id
		(bar.name as Label).text = name_of(there[i])
		(bar.plate as Control).visible = there[i].wears
		(bar.does as Label).text = KitText.with_buttons(state if names_things() else KitText.state_alone(state))
		(bar.does as Label).visible = not state.is_empty()
		var shut: StringName = there[i].shut
		(bar.lock as Control).visible = shut != &""
		(bar.to as Control).visible = shut != &""
		if shut != &"":
			(bar.to as KitIcon).shown = shut


func _show_slots(dt: float) -> void:
	var kit: Kit = run.hand
	for button: StringName in _slots:
		var slot: Dictionary = _slots[button]
		var ability: StringName = button if button in [&"left", &"right"] else kit.ability_on(button)
		var there: bool = ability != &"" and kit.knows(ability)
		(slot.box as Control).visible = there
		if not there:
			continue
		_show_key(slot, button)
		(slot.name as Label).text = "" if run.story.has_rule(KitStation.Rule.NAMES) else KitText.of(kit.id, ability)[0]
		var icon: KitIcon = slot.icon
		icon.shown = KitIcons.ability(kit.id, ability)
		icon.share = kit.readiness(ability)
		var ready: bool = icon.share >= 1.0
		if ready and slot.waited > LONG_WAIT:
			slot.lit = READY_SECONDS
		slot.waited = 0.0 if ready else slot.waited + dt
		slot.lit = maxf(0.0, slot.lit - dt)
		# Ready, but there is nothing here he could use it on.
		var idle: bool = ready and not kit.lacks(ability).is_empty()
		icon.modulate.a = NO_USE if idle else 1.0
		(slot.name as Label).modulate.a = NO_USE if idle else 1.0 if ready else NOT_READY
		slot.refused = slot.refused and run.hands.held(button)
		var lit: float = 0.35 if run.hands.held(button) and not slot.refused else 0.5 * slot.lit / READY_SECONDS
		# The one a card is about, until he has used it.
		if _card.visible and ability == (_card_for if _teaches.is_empty() else _teaches[1]) and _card_waits():
			lit = maxf(lit, 0.28 + 0.22 * sin(_card_up * 6.0))
		(slot.style as StyleBoxFlat).border_color = Color(kit.color(), 1.0 if ready and not idle else 0.4)
		(slot.style as StyleBoxFlat).bg_color = DARK if lit <= 0.0 else DARK.lerp(Color(kit.color(), 0.8), lit)
		var aside: float = _shaken(slot, dt)
		(slot.style as StyleBoxFlat).content_margin_left = 5.0 + aside
		(slot.style as StyleBoxFlat).content_margin_right = 5.0 - aside


func _show_ways_out(dt: float) -> void:
	var taln: KitTaln = run.taln()
	for button: StringName in _ways_out:
		var one: Dictionary = _ways_out[button]
		var icon: KitIcon = one.icon
		if button == &"space":
			var drops: bool = taln.state == KitTaln.State.AIR and run.meteor().owned
			var below: bool = taln.state == KitTaln.State.UNDER
			icon.shown = &"up" if below else (&"drop" if drops else &"leap")
			icon.share = 1.0 if below else (float(not taln.dropping) if drops else 1.0 - taln.leap_left / taln.body.leap_cooldown)
		else:
			icon.shown = &"under"
			icon.share = 1.0 - taln.under_left / taln.body.under_cooldown
		_show_key(one, button)
		(one.name as Label).text = KitText.WAYS_OUT[icon.shown]
		(one.name as Label).visible = not run.story.has_rule(KitStation.Rule.NAMES)
		(one.name as Label).modulate.a = 1.0 if icon.share >= 1.0 else NOT_READY
		var style: StyleBoxFlat = one.style
		style.border_color = Color(DIM, 1.0 if icon.share >= 1.0 else 0.4)
		var aside: float = _shaken(one, dt)
		style.content_margin_left = 5.0 + aside
		style.content_margin_right = 5.0 - aside


## How far to one side a button stands that said no.
func _shaken(one: Dictionary, dt: float) -> float:
	one.no = maxf(0.0, one.no - dt)
	return sin(one.no * NO_FAST) * NO_FAR * one.no / NO_SECONDS


func _show_kits() -> void:
	for i in _kits.size():
		var cell: Dictionary = _kits[i]
		var kit: Kit = run.kits[i]
		(cell.box as Control).visible = kit.owned
		if not kit.owned:
			continue
		# The one that comes next by itself blinks.
		var comes: bool = run.story.next_kit == kit and fposmod(run.story.kit_left, 0.5) < 0.25
		(cell.icon as KitIcon).share = 0.0 if comes else 1.0
		(cell.style as StyleBoxFlat).border_color = kit.color()
		(cell.style as StyleBoxFlat).bg_color = DARK.lerp(Color(kit.color(), 1.0), 0.34) if kit.in_hand else DARK
		(cell.icon as KitIcon).shown = kit.id
		(cell.name as Label).text = KitText.kit_key(i) if run.story.has_rule(KitStation.Rule.NAMES) else "%s  %s" % [KitText.kit_key(i), KitText.NAMES[kit.id]]
		(cell.count as Label).text = kit.count_text()
		(cell.count as Label).visible = not kit.count_text().is_empty()
		var ways: Array[StringName] = kit.all_ways()
		for which in (cell.ways as Array).size():
			var one: KitIcon = cell.ways[which]
			one.visible = which < ways.size()
			if one.visible:
				one.shown = ways[which]
		(cell.harder as Control).visible = kit.step > 0
		(cell.steps as Label).visible = kit.step > 1
		(cell.steps as Label).text = str(kit.step)
		(cell.lock as Control).visible = run.foes.elites().any(func(foe: KitFoes.Foe) -> bool: return foe.shut == kit.id)
		(cell.state as KitIcon).visible = not kit.in_hand
		(cell.state as KitIcon).shown = &"auto" if kit.auto_on else &"wait"
	_show_how_long()


## Where a kit changes by itself: how long he still has this one, along the foot of its row.
func _show_how_long() -> void:
	var share: float = run.story.kit_share()
	_how_long.visible = share > 0.0 and run.hand != null
	if not _how_long.visible:
		return
	var box: Rect2 = (_kits[run.kits.find(run.hand)].box as Control).get_global_rect()
	_how_long.color = run.hand.color()
	_how_long.size = Vector2((box.size.x - 4.0) * share, HOW_LONG_HIGH)
	_how_long.global_position = Vector2(box.position.x + 4.0, box.end.y - HOW_LONG_HIGH)


func _show_pops(dt: float) -> void:
	var cam: Camera3D = run.camera().view_camera()
	# Each keeps out of the ones before it as well.
	var full: Array[Rect2] = taken + _elite_marks.boxes() + _cross.boxes()
	for mark: KitPointer in [_mark, _pointer, _eye, _keep]:
		if mark.is_visible_in_tree():
			full.append(mark.box())
	for one: Dictionary in _pops:
		var label: Label = one.label
		if one.left <= 0.0:
			label.visible = false
			continue
		one.left -= dt
		var at: Vector3 = (one.at as Vector3) + Vector3.UP * (POP_SECONDS - one.left) * 1.2
		label.visible = not cam.is_position_behind(at)
		if label.visible:
			var on: Vector2 = cam.unproject_position(at) - label.size * 0.5
			var own := Rect2(on, label.size)
			# Beside a bar at the top it would read as that bar's.
			if _root.get_global_rect().encloses(own) and not _bars_at_top().any(func(box: Rect2) -> bool: return box.intersects(own)):
				on = HudRoom.clear(Rect2(on, label.size), full, _root.get_global_rect())
				full.append(Rect2(on, label.size))
			else:
				# And half a number says nothing.
				label.visible = false
			label.position = on
			label.modulate.a = clampf(one.left * 3.0, 0.0, 1.0)


## His speed and what is written beside it, in the middle of the view.
func speed_boxes() -> Array[Rect2]:
	return _cross.words()


func _bars_at_top() -> Array[Rect2]:
	var list: Array[Rect2] = [_aim.get_global_rect(), _top_row.get_global_rect()]
	for bar in _elites:
		if (bar.cell as Control).is_visible_in_tree():
			list.append((bar.cell as Control).get_global_rect())
	return list


## The mark in the middle of the view: a small ring, how far his thorn is drawn,
## how hard he hits as Meteor, and how soon the ground lets him up again.
class KitCross:
	extends Control

	## Round the mark, open below: how fast he is, up to the most there is.
	const GAUGE := 30.0
	const FROM := PI * 0.75
	const WHOLE := PI * 1.5
	## What his last landing had stays marked for so long (seconds), and how many
	## he has done in one go.
	const LANDED := 0.7
	const KEPT := 1.6

	var run: KitRun
	var _shown: float = 0.0
	var _landed: float = 0.0
	var _landed_left: float = 0.0
	var _kept_left: float = 0.0
	## How long the four strokes stay that say he struck somebody, and whether somebody went down.
	var struck_left: float = 0.0
	var is_down: bool = false

	func struck(_many: int, down: int) -> void:
		# One that is down is still said while he strikes the next.
		is_down = down > 0 or (is_down and struck_left > 0.0)
		struck_left = maxf(struck_left, KitFeel.tuning.marks_down if down > 0 else KitFeel.tuning.marks)

	func kept() -> void:
		_kept_left = KEPT

	## Where on the gauge this speed is, 0 to 1.
	func share_of(speed: float) -> float:
		return clampf(speed / run.taln().body.top_speed, 0.0, 1.0)

	## So fast one of these breaks when he lands on it.
	func breaks(type: SwarmType) -> float:
		return sqrt(type.hp / maxf(run.meteor().tuning.damage_share * run.meteor().power(), 0.001))

	func landed(speed: float) -> void:
		_landed = speed
		_landed_left = LANDED

	## What a number has to keep out of: the gauge and what is written at it.
	func boxes() -> Array[Rect2]:
		var list: Array[Rect2] = words()
		if not list.is_empty():
			list.append(Rect2(get_global_rect().get_center() - Vector2.ONE * GAUGE, Vector2.ONE * GAUGE * 2.0))
		return list

	## His speed under the gauge, and how many he has done in one go beside it.
	## "41" before "21 m/s" is 4121 m/s.
	func words() -> Array[Rect2]:
		var list: Array[Rect2] = []
		if _shown <= 0.0 or run.hand != run.meteor() or run.camera().view == KitCamera.View.OVER or run.taln().state == KitTaln.State.UNDER:
			return list
		var at: Vector2 = get_global_rect().get_center()
		var high: float = MenuLook.SLAB_EM * 2.0
		var wide: float = _wide_of(_speed_words())
		list.append(Rect2(at.x - wide * 0.5, at.y + GAUGE + MenuLook.SLAB_EM - high * 0.85, wide, high))
		if _kept_left > 0.0 and run.meteor().chain > 1:
			list.append(Rect2(at.x + GAUGE + 14.0, at.y - high * 0.5, _wide_of(KitText.CHAIN % run.meteor().chain), high))
		return list

	func _speed_words() -> String:
		return (KitText.SPEED_TOLD if Meta.state().usual_runs < run.tuning.speed_told else KitText.SPEED) % roundi(run.taln().whole_speed())

	func _wide_of(words: String) -> float:
		return MenuLook.SLAB.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, MenuLook.SLAB_EM * 2).x

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		var dt: float = KitClock.real_delta(delta)
		var fast: bool = run.hand == run.meteor() and run.taln().whole_speed() > run.taln().body.move_speed + 1.5
		_landed_left = maxf(0.0, _landed_left - dt)
		_kept_left = maxf(0.0, _kept_left - dt)
		struck_left = maxf(0.0, struck_left - dt)
		_shown = move_toward(_shown, 1.0 if fast or _landed_left > 0.0 else 0.0, dt * 6.0)
		queue_redraw()

	func _draw() -> void:
		if run.hand == null or run.over:
			return
		if run.camera().view == KitCamera.View.OVER:
			if run.camera().by_pad:
				_draw_cursor(run.camera().cursor_at())
			return
		var at: Vector2 = size * 0.5
		var color: Color = run.hand.color()
		draw_arc(at, 6.0, 0.0, TAU, 20, Color(0.0, 0.0, 0.0, 0.6), 4.0)
		draw_arc(at, 6.0, 0.0, TAU, 20, TEXT, 1.5)
		draw_circle(at, 1.5, color)
		if struck_left > 0.0:
			_draw_struck(at, color)
		if run.taln().state == KitTaln.State.UNDER:
			if run.story.fallen_share() > 0.0:
				draw_arc(at, GAUGE, 0.0, TAU, 40, Color(0.0, 0.0, 0.0, 0.4), 5.0)
				draw_arc(at, GAUGE, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - run.story.fallen_share()), 40, KitLook.PALETTE.color(&"honor"), 3.0)
			return
		if _shown > 0.0 and run.hand == run.meteor():
			_draw_gauge(at, color)
		var plague: PlagueKit = run.hand as PlagueKit
		if plague:
			if plague.sighted:
				draw_arc(at, 34.0, 0.0, TAU, 48, Color(color, 0.35), 2.0)
				draw_arc(at, 34.0, -PI * 0.5, -PI * 0.5 + TAU * plague.drawn, 48, color, 4.0)
			elif plague.reload_share() < 1.0:
				draw_arc(at, 12.0, -PI * 0.5, -PI * 0.5 + TAU * plague.reload_share(), 24, Color(color, 0.7), 2.0)
		var meteor: MeteorKit = run.hand as MeteorKit
		if meteor and meteor.aiming and meteor.wound >= 0.0:
			draw_arc(at, 20.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(meteor.had, 0.0, 1.0), 32, color, 3.0)


	## Four strokes aslant round the mark, longer and in the kit's color where somebody went down.
	func _draw_struck(at: Vector2, color: Color) -> void:
		var there: float = clampf(struck_left / 0.08, 0.0, 1.0)
		var ends: Vector2 = Vector2(10.0, 18.0 if is_down else 14.0)
		for i in 4:
			var way := Vector2.from_angle(PI * (0.25 + 0.5 * i))
			draw_line(at + way * (ends.x - 1.0), at + way * (ends.y + 1.0), Color(0.0, 0.0, 0.0, 0.7 * there), 5.0)
			draw_line(at + way * ends.x, at + way * ends.y, Color(color if is_down else TEXT, there), 2.5)

	func _draw_gauge(at: Vector2, color: Color) -> void:
		var speed: float = run.taln().whole_speed()
		var here: float = share_of(speed)
		draw_arc(at, GAUGE, FROM, FROM + WHOLE, 40, Color(0.0, 0.0, 0.0, 0.45 * _shown), 6.0)
		draw_arc(at, GAUGE, FROM, FROM + WHOLE, 40, Color(TEXT, 0.22 * _shown), 2.0)
		if here > 0.0:
			draw_arc(at, GAUGE, FROM, FROM + WHOLE * here, 40, Color(color, _shown), 4.0)
		if _landed_left > 0.0:
			var most: float = clampf(_landed_left / LANDED * 2.0, 0.0, 1.0) * _shown
			draw_arc(at, GAUGE + 5.0, FROM, FROM + WHOLE * share_of(_landed), 40, Color(TEXT, most), 2.0)
		for mark: float in [breaks(run.walker), breaks(run.brute)]:
			var way := Vector2.from_angle(FROM + WHOLE * share_of(mark))
			var past: bool = maxf(speed, _landed if _landed_left > 0.0 else 0.0) >= mark
			draw_line(at + way * (GAUGE - 6.0), at + way * (GAUGE + 6.0), Color(TEXT if past else DIM, _shown), 2.0)
		if _kept_left > 0.0 and run.meteor().chain > 1:
			var there: float = clampf(_kept_left * 3.0, 0.0, 1.0) * _shown
			_write(KitText.CHAIN % run.meteor().chain, at + Vector2(GAUGE + 14.0, MenuLook.SLAB_EM * 0.75), there)
		# How fast, in the gap below, and nowhere else.
		_write(_speed_words(), at + Vector2(-_wide_of(_speed_words()) * 0.5, GAUGE + MenuLook.SLAB_EM), _shown)

	func _write(words: String, where: Vector2, there: float) -> void:
		where = where.round()
		draw_string_outline(MenuLook.SLAB, where, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, MenuLook.SLAB_EM * 2, 5, Color(0.0, 0.0, 0.0, 0.8 * there))
		draw_string(MenuLook.SLAB, where, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, MenuLook.SLAB_EM * 2, Color(TEXT, there))

	## The controller's own over the map, where the mouse would have its arrow.
	func _draw_cursor(at: Vector2) -> void:
		draw_arc(at, 11.0, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.7), 5.0)
		draw_arc(at, 11.0, 0.0, TAU, 32, run.hand.color(), 2.0)
		draw_circle(at, 2.5, run.hand.color())


## The whole map, small: who is where.
class KitMap:
	extends Control

	const TALL := 378.0
	const WIDE := 165.0
	const ROAD := 5.0
	## Seconds the roads of a new wave are lit.
	const LIT := 5.0
	const EVERY := 0.1
	## How long a tower they broke is crossed out where it stood.
	const CROSSED := 6.0

	var run: KitRun
	var _broken: Array[Array] = []
	var _left: float = 0.0
	var _wave: int = 0
	var _lit_left: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		var dt: float = KitClock.real_delta(delta)
		for one in _broken:
			one[1] -= dt
		_broken.assign(_broken.filter(func(one: Array) -> bool: return one[1] > 0.0))
		_left -= dt
		if _left <= 0.0:
			_left = EVERY
			queue_redraw()

	## As tall as there is room for, unless that makes it too wide.
	static func size_for(map: Rect2) -> Vector2:
		var wide: float = minf(TALL * map.size.x / map.size.y, WIDE)
		return Vector2(wide, wide * map.size.y / map.size.x)

	func cross_out(where: Vector3) -> void:
		_broken.append([where, CROSSED])

	func at(where: Vector3) -> Vector2:
		var share: Vector2 = (Vector2(where.x, where.z) - run.map_rect.position) / run.map_rect.size
		return share * size

	func _draw() -> void:
		if run.hand == null:
			return
		draw_rect(Rect2(Vector2.ZERO, size), DARK_MAP)
		# From high up what is behind it is as black as it is.
		draw_rect(Rect2(Vector2.ZERO, size), Color(DIM, 0.35), false, 1.0)
		_draw_roads()
		var stone := Color(KitLook.PALETTE.color(&"ground_mid"), 0.9)
		for one: KitStone in run.get_node(^"Map").get_children():
			# Columns are all over the map: they are only there to find one's way by.
			if one.radius > 0.0:
				draw_circle(at(one.global_position), 1.5, Color(stone, 0.5))
			else:
				var corner: Vector2 = at(one.global_position - one.size * 0.5)
				draw_rect(Rect2(corner, at(one.global_position + one.size * 0.5) - corner), stone)
		if run.turns:
			_draw_rings(stone)
		if run.story.past:
			run.story.past.draw_on(self, at)
		for one in run.remains.things:
			if run.story.shows(one.at):
				KitPlan.draw_left(self, one.what, one.places.map(at) if one.what == KitRemains.WALL else [at(one.at)])
		_picture(KitMenu.GOAL_ICONS[run.layout.goal], at(run.well_at()))
		if run.watch.warns or run.watch.stone_is_near:
			var beat: float = fposmod(Time.get_ticks_msec() * 0.0012, 1.0)
			draw_arc(at(run.well_at()), 8.0 + 12.0 * beat, 0.0, TAU, 24, Color(KitLook.foe_light(), 1.0 - beat), 2.0)
		var threat: Color = KitLook.foe_light()
		for foe in run.all_stones():
			# On Braize between two Desolations there are none (KitHold).
			if run.cycle and run.cycle.is_hold():
				break
			_picture(foe.icon(), at(foe.global_position), 0.45 if foe.is_shut or foe.is_down else 1.0)
			if foe.is_down:
				_cross(at(foe.global_position), 5.0, KitLook.PALETTE.color(&"honor"))
		var swarm: SwarmServer = run.swarm()
		for slot: int in run.everyone():
			var there: Vector3 = swarm.get_enemy_position(slot)
			if run.story.shows(there):
				draw_rect(Rect2((at(there) - Vector2.ONE).floor(), Vector2(3.0, 3.0)), threat)
		if run.gates:
			_draw_gates()
		for foe in run.bar_foes():
			if not run.story.shows(foe.at):
				continue
			draw_rect(Rect2(at(foe.at) - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), KitLook.elite_gold())
		if run.cycle and run.cycle.taught:
			for flame in run.cycle.taught.burning():
				draw_fire(self, at(flame.global_position))
		for tower: Structure in run.structures().of_kind(&"kit_tower"):
			draw_rect(Rect2(at(tower.global_position) - Vector2(2.5, 2.5), Vector2(5.0, 5.0)), KitLook.kit_color(&"earth"))
		for unit in run.units():
			draw_rect(Rect2(at(unit.global_position) - Vector2(1.5, 1.5), Vector2(3.0, 3.0)),
					KitLook.PALETTE.color(&"honor") if unit.on_road else KitLook.kit_color(&"summon"))
		for one in _broken:
			_cross(at(one[0]), 4.0, threat)
		var me: Vector2 = at(run.taln().global_position)
		var look: Vector3 = KitTaln.way(run.camera().yaw)
		var ahead := Vector2(look.x, look.z)
		var side := Vector2(-ahead.y, ahead.x)
		# In his own color on black: white is his army.
		var him := PackedVector2Array([me + ahead * 8.0, me - ahead * 5.0 + side * 5.5, me - ahead * 2.5, me - ahead * 5.0 - side * 5.5])
		draw_polyline(him + PackedVector2Array([him[0], him[1]]), Color("0b0b0e"), 4.0)
		draw_colored_polygon(him, KitLook.kit_color(&"meteor"))

	## A signal fire that burns: whoever they have seen comes down that road.
	static func draw_fire(on: CanvasItem, where: Vector2) -> void:
		where = where.round()
		on.draw_rect(Rect2(where + Vector2(-3.0, -4.0), Vector2(7.0, 9.0)), Color("0b0b0e"))
		on.draw_rect(Rect2(where + Vector2(-2.0, -1.0), Vector2(5.0, 5.0)), KitLook.PALETTE.color(&"agony_light"))
		on.draw_rect(Rect2(where + Vector2(-1.0, -3.0), Vector2(3.0, 5.0)), KitLook.elite_gold())

	func _cross(where: Vector2, wide: float, color: Color) -> void:
		for way: Vector2 in [Vector2(1.0, 1.0), Vector2(1.0, -1.0)]:
			draw_line(where - way * wide, where + way * wide, Color("0b0b0e"), 4.0)
		for way: Vector2 in [Vector2(1.0, 1.0), Vector2(1.0, -1.0)]:
			draw_line(where - way * wide, where + way * wide, color, 2.0)

	## The same picture as at its bar, dark behind it, and never cut off at the edge.
	func _picture(icon: StringName, where: Vector2, alpha: float = 1.0) -> void:
		var picture: Texture2D = KitIcons.texture(icon)
		var half: Vector2 = picture.get_size() * 0.5
		var middle: Vector2 = where.clamp(half, size - half)
		draw_circle(middle, half.x, Color(0.0, 0.0, 0.0, 0.6))
		draw_texture(picture, (middle - half).round(), Color(1.0, 1.0, 1.0, alpha))

	## The rings as they stand now; in their light while they go, and what will be shut.
	func _draw_rings(color: Color) -> void:
		for ring in run.turns.rings:
			var goes: bool = ring.left >= 0.0 or ring.is_going()
			var whose: Color = KitLook.PALETTE.color(&"honor") if ring.his else KitLook.foe_light()
			var wide: float = maxf(2.0, ring.def.thick / run.map_rect.size.x * size.x)
			for stone in ring.stones:
				if stone:
					var half := Vector3(stone.size.x * 0.5, 0.0, 0.0)
					draw_line(at(stone.to_global(-half)), at(stone.to_global(half)), color.lerp(whose, 0.5) if goes or ring.his else color, wide)
			for mark in ring.marks:
				draw_circle(at(mark.global_position), wide * 0.8, KitLook.foe_light(), false, 1.5)

	## The way that is shut, and the one that will be.
	func _draw_gates() -> void:
		var wide: Vector2 = run.layout.gate_size / run.map_rect.size * size
		for i: int in [run.gates.now, run.gates.next]:
			if i >= 0:
				var middle: Vector2 = at(KitMapLayout.on_ground(run.layout.gates[i]))
				draw_rect(Rect2(middle - wide * 0.5, wide), KitLook.foe_light(), i == run.gates.now, -1.0 if i == run.gates.now else 1.5)

	## Where there are more roads than a wave takes, the ones it took; and those he is fast under.
	func _draw_roads() -> void:
		var picks: bool = run.layout.roads_a_wave < run.layout.roads.size()
		_lit_left -= EVERY
		if run.wave != _wave:
			_wave = run.wave
			_lit_left = LIT
		for i in run.layout.roads.size():
			var road: KitRoad = run.layout.roads[i]
			var line := PackedVector2Array([at(run.well_at())])
			for point in road.points:
				line.append(at(KitMapLayout.on_ground(point)))
			line.append(at(KitMapLayout.on_ground(run.layout.breaker)))
			var lit: bool = picks and _lit_left > 0.0 and i in run.wave_roads
			draw_polyline(line, Color(KitLook.foe_light(), 0.45) if lit else Color(1.0, 1.0, 1.0, 0.09), ROAD)
			if run.layout.under_pace > 1.0 and run._outpost_on(i).is_down:
				var clear := PackedVector2Array()
				for point in road.to_outpost(Vector2(run.well_at().x, run.well_at().z)):
					clear.append(at(KitMapLayout.on_ground(point)))
				draw_polyline(clear, Color(KitLook.PALETTE.color(&"honor"), 0.4), 2.0)
