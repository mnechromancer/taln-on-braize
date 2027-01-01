class_name KitFigureTuning
extends Resource
## How the four-kit run's figures are shown (P2-44, spec v1.58): Taln, his army
## and the swarm as small pictures that face the eye, drawn as they are needed.
## Values live in data/tuning/kits/kit_figure_tuning.tres.

@export_group("Pictures")
## Off: everybody is drawn as before.
@export var on: bool = false
## Metres to a pixel up close; it doubles farther off.
@export_range(0.01, 0.2, 0.005, "suffix:m") var grain: float = 0.03
## Sides somebody is drawn from, all the way round.
@export_range(4, 64) var sides: int = 8
## Degrees between two heights he is drawn from.
@export_range(5.0, 45.0, 1.0, "suffix:°") var lift_step: float = 30.0
## Poses in one stride (two steps).
@export_range(2, 48) var beats: int = 4
## Pictures kept, in layers of 256 x 256 pixels (a quarter of a megabyte each).
@export_range(8, 1024) var layers: int = 64
## How long a frame may wait for the swarm's new ones, which are drawn on several cores; whoever has to wait keeps the last.
@export_range(0.1, 10.0, 0.1, "suffix:ms") var ms_a_frame: float = 1.0

## As many of the people on Roshar get another picture in a frame, the nearest first.
@export_range(1, 200, 1) var people_a_frame: int = 200
## And no more once that took this long.
@export_range(0.1, 10.0, 0.1, "suffix:ms") var people_ms: float = 10.0

@export_group("Theirs")
## The other bodies of a kind, as nodes of kit_foes.glb, by its figure (P2-137): whoever comes
## has one of them, all in equal parts. Empty: every one of a kind looks the same.
@export var others: Dictionary[StringName, PackedStringArray] = {}

@export_group("Army")
## The other bodies of one of his, as nodes of kit_army.glb, by its sort (P2-156). Whoever
## gets up has the one that fewest beside him have. Empty: every one of a sort looks the same.
@export var army: Dictionary[StringName, PackedStringArray] = {}
## One of his army this near the eye is only an outline, so he never fills the
## picture: metres in the ordinary view, more the closer the sight brings him.
@export_range(0.0, 10.0, 0.1, "suffix:m") var see_through: float = 0.0
## The same in heights of his, for a giant (P2-93).
@export_range(0.0, 10.0, 0.1) var see_through_high: float = 0.0
## This many heights of his from the eye not even his line is left.
@export_range(0.0, 10.0, 0.1) var line_gone: float = 0.0
## A blow makes somebody white; whoever is higher than x metres less so, from y metres on only by z.
@export var flash_big: Vector3 = Vector3(100.0, 101.0, 1.0)
## Over so many metres each of these goes, texel by texel: half of somebody is only noise.
@export_range(0.01, 2.0, 0.01, "suffix:m") var thins_over: float = 0.4
## Taln himself this near the eye isn't there: the camera goes through him on its way into the sight.
@export_range(0.0, 10.0, 0.1, "suffix:m") var him_gone: float = 0.0

@export_group("Taln")
## Whoever stands between him and the eye, at most so far before him, he is drawn over. 0: nobody.
@export_range(0.0, 20.0, 0.1, "suffix:m") var ahead_most: float = 0.0
## And no farther to the side of that line than this.
@export_range(0.1, 5.0, 0.1, "suffix:m") var ahead_wide: float = 1.0
## On Roshar he looks as he did then: no scars, whole plate, a cloak. Off: the same everywhere.
@export var before: bool = false
## Under the map: how much brighter he is than the others down there, and how much of his own color the line round him has.
@export_range(1.0, 4.0, 0.1) var him_below: float = 1.0
@export_range(0.0, 1.0, 0.05) var him_below_line: float = 0.0
## How much of his marks shows while he stands, and at his top speed.
@export_range(0.0, 2.0, 0.05) var ember_rest: float = 0.0
@export_range(0.0, 4.0, 0.05) var ember_fast: float = 0.0
## Seconds from one pose to the next.
@export_range(0.0, 0.5, 0.01, "suffix:s") var blend: float = 0.0
## How long he stays down after a landing, and how long a gesture shows.
@export_range(0.0, 1.0, 0.01, "suffix:s") var land_seconds: float = 0.0
@export_range(0.0, 1.0, 0.01, "suffix:s") var gesture_seconds: float = 0.0
## After how long of drawing back he is as low as he gets.
@export_range(0.1, 4.0, 0.05, "suffix:s") var wind_full: float = 1.0
## A blow at him of this much shows in his body, for how long, and how far it turns him.
@export_range(0.0, 100.0, 0.5) var struck_from: float = 0.0
@export_range(0.05, 1.0, 0.01, "suffix:s") var struck_seconds: float = 0.3
@export_range(0.0, 1.5, 0.05, "suffix:rad") var struck_turn: float = 0.0
## How long he takes to get up at the Well.
@export_range(0.05, 2.0, 0.01, "suffix:s") var back_seconds: float = 0.5
## How quickly he goes from one pose of a blow to the next, as a share of blend.
@export_range(0.0, 2.0, 0.05) var move_blend: float = 0.0
## How fast he turns with a blow (radians a second).
@export_range(0.0, 60.0, 0.5) var turn_speed: float = 0.0
## Metres he covers in a stride, for legs that keep up with him: this many times what his legs reach.
@export_range(0.5, 4.0, 0.05) var stride_mult: float = 1.0
## Whoever of theirs stands behind his own wall or tower: how much of the line round them shows
## through it, and of what is inside. 0 for the line: nothing does (P2-125).
@export_range(0.0, 1.0, 0.05) var behind_line: float = 0.0
@export_range(0.0, 1.0, 0.05) var behind_fill: float = 0.0
