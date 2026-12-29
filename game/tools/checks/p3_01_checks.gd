extends SceneTree
## P3-01 (the art workshop: Blendini and Pixini, one palette) checks, run
## headless. Prints PASS/FAIL per check and exits with the number of failures.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path game --script res://tools/checks/p3_01_checks.gd

const PALETTE := "res://data/art/palette.tres"
const BuildPalette := preload("res://tools/build_palette.gd")
## Files the agents, the workshop and the art layout rely on, from the repo root.
const CONTRACTS: Array[String] = [
	"art/README.md", "art/palette.json", "art/blender/common/helpers.py", "art/pixel/common/pixel.py",
	".claude/agents/blendini.md", ".claude/agents/pixini.md",
	".claude/skills/blendini-pipeline/SKILL.md", ".claude/skills/pixel-pipeline/SKILL.md",
	"docs/art/blender-glossary.md", "docs/art/pixel-glossary.md",
	"tools/blendini/blendini.sh", "tools/blendini/blendini.ps1", "gametools.toml",
	"tools/gametools/blendini/Dockerfile", "tools/gametools/blendini/entry.sh",
	"tools/gametools/blendini/blendini.sh", "tools/gametools/blendini/blendini.ps1",
	"tools/gametools/blendini/setup-windows.md", "tools/gametools/godot/run_suites.py",
]

var failures: int = 0


func _init() -> void:
	var source: Dictionary = BuildPalette.read_json()
	_check("art/palette.json reads: 5 environment and 13 signal roles, Taln's skin, and 9 of Roshar's",
			source.get("environment", {}).size() == 5 and source.get("signal", {}).size() == 13 and source.get("taln", {}).keys() == ["skin"]
			and source.get("roshar", {}).size() == 9,
			"%s" % [source.keys()])
	_check_resource(source)
	_check_art_direction(source)
	_check_contracts()
	print("")
	print("MANUAL  tools/blendini/blendini.sh versions (Docker Desktop running): Blender 5.2.3, Godot 4.7.2, Pillow.")
	print("MANUAL  a cube built and exported through blendini, and a 16x16 sprite through blendini py.")
	print("")
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _check_resource(source: Dictionary) -> void:
	var palette: Palette = load(PALETTE)
	var env: Dictionary[StringName, Color] = BuildPalette.to_colors(source.get("environment", {}))
	var sig: Dictionary[StringName, Color] = BuildPalette.to_colors(source.get("signal", {}))
	var own: Dictionary[StringName, Color] = BuildPalette.to_colors(source.get("taln", {}))
	var past: Dictionary[StringName, Color] = BuildPalette.to_colors(source.get("roshar", {}))
	var ok: bool = palette != null and palette.roshar.size() == past.size() and palette.environment.size() == env.size() and palette.signals.size() == sig.size() \
			and palette.taln.size() == own.size()
	var off: Array[String] = []
	if palette:
		for role: StringName in env:
			if not palette.environment.has(role) or not palette.environment[role].is_equal_approx(env[role]):
				off.append(role)
		for role: StringName in sig:
			if not palette.signals.has(role) or not palette.signals[role].is_equal_approx(sig[role]):
				off.append(role)
		for role: StringName in past:
			if not palette.roshar.has(role) or not palette.roshar[role].is_equal_approx(past[role]):
				off.append(role)
		for role: StringName in own:
			if not palette.taln.has(role) or not palette.taln[role].is_equal_approx(own[role]):
				off.append(role)
	_check("data/art/palette.tres matches art/palette.json role for role (rerun tools/build_palette.gd if not)",
			ok and off.is_empty(), "differs: %s" % [off])
	if palette:
		_check("Palette.color reads any group; is_signal tells the signals apart",
				palette.color(&"bone") == env[&"bone"] and palette.color(&"threat") == sig[&"threat"]
				and palette.color(&"skin") == own[&"skin"]
				and palette.is_signal(&"honor") and not palette.is_signal(&"well_glow") and not palette.is_signal(&"skin"), "")


## Every hex in the Art Direction's Palette system section is a palette.json
## colour, and the other way round.
func _check_art_direction(source: Dictionary) -> void:
	var doc: String = FileAccess.get_file_as_string(_repo("docs/art-direction.md"))
	var start: int = doc.find("## Palette system")
	var end: int = doc.find("\n## ", start + 1)
	var section: String = doc.substr(start, end - start) if start >= 0 else ""
	var regex := RegEx.create_from_string("#[0-9A-Fa-f]{6}")
	var in_doc: Dictionary = {}
	for m: RegExMatch in regex.search_all(section):
		in_doc[m.get_string().to_upper()] = true
	var in_json: Dictionary = {}
	for group: String in ["environment", "signal", "taln", "roshar"]:
		for role: String in source.get(group, {}):
			in_json[String(source[group][role]).to_upper()] = true
	var missing: Array = in_doc.keys().filter(func(h: String) -> bool: return not in_json.has(h))
	var extra: Array = in_json.keys().filter(func(h: String) -> bool: return not in_doc.has(h))
	_check("palette.json holds exactly the Art Direction's palette hexes (%d)" % in_doc.size(),
			not section.is_empty() and missing.is_empty() and extra.is_empty(),
			"doc only %s, json only %s" % [missing, extra])


func _check_contracts() -> void:
	var missing: Array[String] = []
	for path: String in CONTRACTS:
		if not FileAccess.file_exists(_repo(path)):
			missing.append(path)
	_check("The workshop, both agents, their skills, glossaries and the art layout exist (%d files)" % CONTRACTS.size(),
			missing.is_empty(), "missing %s" % [missing])
	# The workshop is vendored at tools/gametools (git subtree), which carries its own .gitattributes.
	var gitattributes: String = FileAccess.get_file_as_string(_repo("tools/gametools/.gitattributes"))
	_check("The workshop's files are pinned to LF line endings (the box's bash needs them)",
			gitattributes.contains("* text=auto eol=lf"), "")


func _repo(path: String) -> String:
	return ProjectSettings.globalize_path("res://").path_join("..").path_join(path).simplify_path()
