class_name KitMomentWall
extends GridContainer
## The best moment of each station beside each other, all of them going on at once
## (P2-139). Where there is none yet, the station's picture stands in the dark.

const APART := 10
const DARK := Color("141312")
const NAME_SIZE := 15

## Under what names they are kept, and what was read of each.
var ids: Array[StringName] = []
var films: Array[KitMoment.Film] = []

var _places: Array[Control] = []
var _next: int = 0


## of: {id, name, icon} for each. in_words: what it shows in words, where there is room.
func _init(of: Array[Dictionary], in_a_row: int, wide: float, in_words: bool = false) -> void:
	columns = in_a_row
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_constant_override(&"h_separation", APART)
	add_theme_constant_override(&"v_separation", APART)
	var cell: Vector2 = KitMoment.tuning.cell
	for one in of:
		ids.append(one.id)
		films.append(null)
		var column := VBoxContainer.new()
		column.add_theme_constant_override(&"separation", 2)
		add_child(column)
		var place := ColorRect.new()
		place.color = DARK
		place.custom_minimum_size = Vector2(wide, roundf(wide * cell.y / cell.x))
		column.add_child(place)
		_places.append(place)
		var there: bool = Meta.state().moments.has(one.id)
		if not there:
			var dark: KitIcon = KitIcons.image(one.icon, 2)
			dark.modulate.a = 0.35
			place.add_child(dark)
			dark.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		var line := HBoxContainer.new()
		column.add_child(line)
		var called: Label = MenuLook.label(one.name, NAME_SIZE, MenuLook.TEXT if there else MenuLook.DIM)
		called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(called)
		if not there:
			if in_words:
				line.add_child(MenuLook.label(KitText.MOMENT_NONE, NAME_SIZE, MenuLook.DIM))
			continue
		var kept: Dictionary = Meta.state().moments[one.id]
		var kind := StringName(kept.get("kind", ""))
		if KitMoment.ICONS.has(kind):
			line.add_child(KitIcons.image(KitMoment.ICONS[kind], 1))
		if in_words and KitMoment.ICONS.has(kind):
			line.add_child(MenuLook.label(KitText.MOMENT_FORT_SHORT if kind == KitMoment.FORT
					else KitMenu.words_for(kind, int(kept.get("many", 0)), kept.get("uncounted", false)), NAME_SIZE, MenuLook.DIM))
		elif kind != KitMoment.FORT and not kept.get("uncounted", false):
			line.add_child(MenuLook.label(str(int(kept.get("many", 0))), NAME_SIZE, MenuLook.TEXT))


## One file in a frame, or the screen would stand still until all are read.
func _process(_delta: float) -> void:
	if _next >= ids.size():
		set_process(false)
		return
	var i: int = _next
	_next += 1
	films[i] = KitMoment.read(ids[i])
	if films[i]:
		var view := KitMomentView.new(films[i], _places[i].custom_minimum_size.x)
		_places[i].add_child(view)
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
