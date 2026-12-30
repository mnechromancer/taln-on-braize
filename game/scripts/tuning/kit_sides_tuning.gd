class_name KitSidesTuning
extends Resource
## Whose is it? On the four-kit run (P2-48) by its light and by its stone, both:
## Taln's own burn white with a little blue, light in the middle, on pale stone;
## Braize's burn violet, dark in the middle, on black stone with red in the
## cracks. Roles are the palette's.

@export var palette: Palette = preload("res://data/art/palette.tres")

@export_group("Theirs")
## Their light: shots, marks on the ground, lamps, the cracks near their stones.
@export var foe_light: StringName = &"void_light"
## The middle of that light, darker than what is round it.
@export var foe_dark: StringName = &"void_dark"
## What shows through their stones, and their eyes.
@export var foe_crack: StringName = &"void_crack"
@export var foe_stone: StringName = &"ground_base"
## How much of foe_dark is in their stone, and how bright it is.
@export_range(0.0, 1.0) var foe_tint: float = 0.35
@export_range(0.1, 2.0) var foe_shade: float = 1.0
## What an elite has on it, and its bar: nobody else of theirs wears it.
@export var foe_elite: StringName = &"rayse_gold"
## The line round each of them: how much of their light is in it.
@export_range(0.0, 1.0) var foe_line: float = 0.45
## Nothing of their big ones is drawn nearer the eye than this.
@export_range(0.0, 10.0, 0.1, "suffix:m") var eye_room: float = 0.0
## The same while he looks through the sight: he may stand right under one.
@export_range(0.0, 20.0, 0.1, "suffix:m") var eye_room_sight: float = 0.0
## While one of them hides him: nothing of it nearer than that to the line from the eye
## to him (P2-117). It hides him while that line comes so near to its own width, and the
## hole opens and closes so fast.
@export_range(0.0, 5.0, 0.05, "suffix:m") var him_room: float = 0.0
@export_range(0.0, 3.0, 0.05, "suffix:m") var him_beside: float = 0.4
@export_range(0.5, 40.0, 0.5, "suffix:m/s") var him_opens: float = 8.0

@export_group("His")
## How wide his own rings on the ground are drawn. Theirs have teeth and are wider.
@export_range(0.02, 1.0, 0.01, "suffix:m") var own_ring: float = 0.2
## The army's light, and its stone.
@export var army_light: StringName = &"honor"
@export var army_stone: StringName = &"bone"
@export_range(0.0, 1.0) var army_tint: float = 0.25
@export_range(0.1, 2.0) var army_shade: float = 0.9
@export_range(0.0, 1.0) var army_line: float = 0.0
## The same for one of the army so near the eye that only the line is left of him.
@export_range(0.0, 1.0, 0.01) var army_line_near: float = 0.0


func color(role: StringName) -> Color:
	return palette.color(role)


## Their stone as it shows.
func stone_of_theirs() -> Color:
	var stone: Color = color(foe_stone).lerp(color(foe_dark), foe_tint) * foe_shade
	return Color(stone.r, stone.g, stone.b)


func stone_of_the_army() -> Color:
	var stone: Color = color(army_stone).lerp(color(army_light), army_tint) * army_shade
	return Color(stone.r, stone.g, stone.b)
