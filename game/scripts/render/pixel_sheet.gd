class_name PixelSheet
extends RefCounted
## A sprite sheet from the 2D pixel layer (art/pixel/<asset>, P3-04):
## game/art/sprites/<asset>.png and the <asset>.json beside it (frame rects,
## fps, loop). Gives the texture, the layout and each frame as a texture of
## its own (for Decals, which take a whole texture). Sheets are cached by name.

const DIR := "res://art/sprites/"

static var _cache: Dictionary[StringName, PixelSheet] = {}

var asset: StringName
var texture: Texture2D
var frame_size: Vector2i
var frames: Array[Rect2i] = []
var fps: float = 0.0
var loop: bool = false
var _frame_textures: Dictionary[int, Texture2D] = {}


static func named(asset_name: StringName) -> PixelSheet:
	if not _cache.has(asset_name):
		_cache[asset_name] = PixelSheet.new(asset_name)
	return _cache[asset_name]


func _init(asset_name: StringName) -> void:
	asset = asset_name
	texture = load(DIR + String(asset_name) + ".png")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + String(asset_name) + ".json"))
	var size: Array = data["frame_size"]
	frame_size = Vector2i(int(size[0]), int(size[1]))
	for rect: Array in data["frames"]:
		frames.append(Rect2i(int(rect[0]), int(rect[1]), int(rect[2]), int(rect[3])))
	fps = float(data["fps"])
	loop = bool(data["loop"])


func frame_count() -> int:
	return frames.size()


## Seconds one pass through the frames takes (0 for a sheet of states, fps 0).
func duration() -> float:
	return frames.size() / fps if fps > 0.0 else 0.0


## Frame i alone, as its own texture.
func frame_texture(i: int) -> Texture2D:
	if not _frame_textures.has(i):
		var image: Image = texture.get_image().get_region(frames[i])
		_frame_textures[i] = ImageTexture.create_from_image(image)
	return _frame_textures[i]


## A ground decal showing frame i over a square of side 2 x radius, the way
## the 2D layer's stains and rings sit on the ground: projected straight down
## through `depth` metres, onto faces that point up. Lit like the ground it
## lands on, plus `glow` of its own colour.
func ground_decal(i: int, radius: float, depth: float, glow: float) -> Decal:
	var decal := Decal.new()
	decal.size = Vector3(radius * 2.0, depth, radius * 2.0)
	decal.texture_albedo = frame_texture(i)
	decal.texture_emission = frame_texture(i) if glow > 0.0 else null
	decal.emission_energy = glow
	decal.normal_fade = 0.5
	decal.upper_fade = 0.0
	decal.lower_fade = 0.0
	return decal
