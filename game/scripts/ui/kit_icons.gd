class_name KitIcons
extends RefCounted
## The four-kit run's icons and faces (P2-55, spec v1.70), out of one sheet:
## art/pixel/icons/src holds them as maps of letters, build.py writes
## art/sprites/icons.png and icons.json. Drawn at whole multiples only, so a
## pixel stays a square.

const SHEET: Texture2D = preload("res://art/sprites/icons.png")
const PLACES := "res://art/sprites/icons.json"

static var _icons: Dictionary = {}
static var _faces: Dictionary = {}
static var _size: float = 0.0
static var _face_size: float = 0.0
static var _cut: Dictionary[StringName, AtlasTexture] = {}


static func _read() -> void:
	if not _icons.is_empty():
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
	_icons = data.icons
	_faces = data.faces
	_size = data.size
	_face_size = data.face_size


static func has(name: StringName) -> bool:
	_read()
	return _icons.has(name) or _faces.has(name)


static func names() -> Array:
	_read()
	return _icons.keys()


static func texture(name: StringName) -> AtlasTexture:
	_read()
	if not _cut.has(name):
		var face: bool = _faces.has(name)
		if not face and not _icons.has(name):
			push_error("No icon called %s." % name)
			name = &"stone"
		var at: Array = _faces[name] if face else _icons[name]
		var side: float = _face_size if face else _size
		var made := AtlasTexture.new()
		made.atlas = SHEET
		made.region = Rect2(at[0], at[1], side, side)
		_cut[name] = made
	return _cut[name]


## Which icon a kit's button or ability has.
static func ability(kit: StringName, what: StringName) -> StringName:
	return StringName("%s.%s" % [kit, what]) if what in [Kit.LEFT, Kit.RIGHT] else what


## An icon for a screen, so many times its size.
static func image(name: StringName, times: int = 2) -> KitIcon:
	var made := KitIcon.new()
	made.times = times
	made.shown = name
	return made
