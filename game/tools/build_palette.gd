extends SceneTree
## Builds data/art/palette.tres from art/palette.json (the one source of the
## Art Direction palette, shared with the Blender and pixel scripts). Rerun it
## whenever palette.json changes.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path game --script res://tools/build_palette.gd

const OUT := "res://data/art/palette.tres"


func _init() -> void:
	var source: Dictionary = read_json()
	if source.is_empty():
		quit(1)
		return
	var palette := Palette.new()
	palette.environment = to_colors(source.environment)
	palette.signals = to_colors(source.signal)
	palette.taln = to_colors(source.taln)
	palette.roshar = to_colors(source.roshar)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var err: Error = ResourceSaver.save(palette, OUT)
	print("%s: %d environment and %d signal roles, %d of Taln's own, %d of Roshar's (%s)" % [OUT, palette.environment.size(), palette.signals.size(),
			palette.taln.size(), palette.roshar.size(), error_string(err)])
	quit(0 if err == OK else 1)


## art/palette.json, beside the game folder.
static func json_path() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../art/palette.json").simplify_path()


static func read_json() -> Dictionary:
	var text: String = FileAccess.get_file_as_string(json_path())
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("build_palette: can't read %s" % json_path())
		return {}
	return parsed


static func to_colors(group: Dictionary) -> Dictionary[StringName, Color]:
	var out: Dictionary[StringName, Color] = {}
	for role: String in group:
		out[StringName(role)] = Color.html(String(group[role]))
	return out
