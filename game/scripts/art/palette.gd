class_name Palette
extends Resource
## The Art Direction palette (docs/art-direction.md, Palette system) by role,
## for shaders and code that pick colours. Generated from art/palette.json by
## tools/build_palette.gd into data/art/palette.tres; never edited by hand.

## Environment roles: sky, ground_base, ground_mid, bone, well_glow.
@export var environment: Dictionary[StringName, Color] = {}
## Signal roles: honor, stoneward_dark/light, voidlight_core/rim, ashynite,
## agony_dark/light, threat.
@export var signals: Dictionary[StringName, Color] = {}
## Taln's own, on nobody and nothing else: skin.
@export var taln: Dictionary[StringName, Color] = {}
## Roshar's, as he remembers it (P2-57): day_high/low, rock, rock_light, crem,
## grass, storm, water, cloth. On the maps of the past Desolations and nowhere else.
@export var roshar: Dictionary[StringName, Color] = {}


## A role's colour from any group (black, and an error, if it isn't one).
func color(role: StringName) -> Color:
	if environment.has(role):
		return environment[role]
	if signals.has(role):
		return signals[role]
	if taln.has(role):
		return taln[role]
	if roshar.has(role):
		return roshar[role]
	push_error("Palette: '%s' is not a palette role" % role)
	return Color.BLACK


func is_signal(role: StringName) -> bool:
	return signals.has(role)
