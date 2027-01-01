class_name KitPlaceTuning
extends Resource
## How the four-kit run's place looks (Art Direction, spec v1.56). Values live
## in data/tuning/kits/kit_place_tuning.tres; the defaults here are neutral, the
## look the run had before.

enum Light { EVEN, CRACKS }
enum Stones { BOXES, COLUMNS }
enum Under { OPEN, ICE }

@export_group("Which look")
## EVEN: gray light from everywhere. CRACKS: cold light out of the ground.
@export var light: Light = Light.EVEN
## BOXES: the plain shapes. COLUMNS: nine-sided columns in the same places.
@export var stones: Stones = Stones.BOXES
## What is between him and them in the view under the map.
@export var under: Under = Under.OPEN

@export_group("Roshar, as he remembers it")
## No light out of the ground, but the day's (P2-57). Everything else in here counts as it does on Braize.
@export var day: bool = false
## What is heard there all the time (game/art/sounds/kits).
@export var sound: StringName = &"braize"
## The colors of the sky (high up, at its edge), the ground, its rock and what lies on it.
@export var sky_role: StringName = &"sky"
@export var edge_role: StringName = &"sky"
@export var ground_role: StringName = &"ground_base"
@export var ground_lit_role: StringName = &"ground_mid"
@export var rock_role: StringName = &"ground_mid"
@export var rock_lit_role: StringName = &"bone"
## The sun: where it comes from (it shines the way this points), its color and how bright.
@export var sun_from: Vector3 = Vector3.ZERO
@export var sun_role: StringName = &"bone"
@export_range(0.0, 8.0, 0.05) var sun: float = 0.0
## How bright the air is: 1 is day, and a night has stars.
@export_range(0.0, 2.0, 0.01) var air: float = 1.0
@export_range(0.0, 4.0, 0.05) var stars: float = 0.0
## Rock in layers, how much grows on top of it, and how many tufts on the ground.
@export_range(0.0, 1.0, 0.05) var layers: float = 0.0
@export_range(0.0, 1.0, 0.05) var mossy: float = 0.0
@export_range(0, 20000, 100) var tufts: int = 0
## On Braize: how many heaps of loose stone in every hundred square metres, how big, how many
## of them lie at the foot of something, and how far they keep off the roads and the Well.
@export_range(0.0, 10.0, 0.1) var loose: float = 0.0
@export var loose_size: Vector2 = Vector2.ONE
@export_range(0.0, 1.0, 0.05) var loose_at_feet: float = 0.0
@export_range(0.0, 10.0, 0.1, "suffix:m") var loose_off_roads: float = 0.0
@export_range(0.0, 30.0, 0.5, "suffix:m") var loose_off_well: float = 0.0
## Every memory he has given up brings the edge of what he remembers so much nearer (share of the fog).
@export_range(0.0, 2.0, 0.05) var fog_a_memory: float = 0.0

@export_group("Light from the cracks")
@export var palette: Palette
@export var seep_role: StringName = &"well_glow"
## How far from an outpost, and from the breaker, the light is theirs (KitSidesTuning).
@export_range(0.0, 100.0, 1.0, "suffix:m") var hot_reach: float = 0.0
@export_range(0.0, 100.0, 1.0, "suffix:m") var hot_reach_breaker: float = 0.0
## What light there is without the cracks.
@export_range(0.0, 2.0, 0.01) var ambient: float = 0.0
@export_range(0.0, 0.1, 0.0005) var fog_density: float = 0.0
## The fog thins out as the camera goes up between these heights, so the whole map shows.
@export_range(0.0, 0.1, 0.0005) var fog_density_high: float = 0.0
@export_range(0.0, 200.0, 1.0, "suffix:m") var fog_low: float = 0.0
@export_range(0.0, 400.0, 1.0, "suffix:m") var fog_high: float = 1.0
## Taln's own light, and the one each foe stone has.
@export_range(0.0, 16.0, 0.05) var taln_energy: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var taln_range: float = 1.0
@export_range(0.0, 16.0, 0.05) var foe_energy: float = 0.0
@export_range(0.0, 60.0, 0.5, "suffix:m") var foe_range: float = 1.0

@export_group("Pixels")
## Metres to a pixel of the ground and of stone; 0 for none (`--texel=0`).
@export_range(0.0, 0.5, 0.005, "suffix:m") var texel: float = 0.0
## Steps from black to white, how far the pattern pushes a pixel over a step,
## and how much one pixel differs from the next.
@export_range(2.0, 64.0, 1.0) var shades: float = 16.0
@export_range(0.0, 1.0, 0.01) var pattern: float = 0.0
@export_range(0.0, 1.0, 0.01) var grain: float = 0.0

## The picture is drawn at this many lines or more, as few as scaling it up
## whole allows; 0 for about the render tuning's own (`--lines=540`).
@export_range(0, 1080, 1, "suffix:px") var lines: int = 0

@export_group("Shade underfoot")
## How dark the ground is under everybody, 0 to 1, and this far round him.
@export_range(0.0, 1.0, 0.01) var shade: float = 0.0
@export_range(0.0, 120.0, 1.0, "suffix:m") var shade_reach: float = 0.0
## How wide it is under Taln, and under others for each metre they are wide.
@export_range(0.0, 4.0, 0.05, "suffix:m") var shade_taln: float = 0.0
@export_range(0.0, 4.0, 0.05) var shade_others: float = 0.0
## Nobody this high up has any.
@export_range(0.5, 60.0, 0.5, "suffix:m") var shade_high: float = 14.0

@export_group("Specks")
## Cold specks round him that the wind carries and the cracks draw in: how many.
@export_range(0, 1000, 10) var specks: int = 0
@export_range(1.0, 60.0, 0.5, "suffix:m") var speck_reach: float = 20.0
@export_range(0.5, 20.0, 0.1, "suffix:s") var speck_seconds: float = 6.0
@export var speck_wind: Vector3 = Vector3.ZERO

@export_group("Haze, glow and corners")
## Without these the picture is cheaper to draw (`--look=fast`).
@export var fine: bool = false
## The haze over the cracks: how thick, how high, how bright. It is drawn this far off.
@export_range(0.0, 1.0, 0.005) var haze: float = 0.0
@export_range(0.1, 20.0, 0.1, "suffix:m") var haze_height: float = 1.6
@export_range(0.0, 20.0, 0.05) var haze_glow: float = 0.0
@export_range(8.0, 200.0, 1.0, "suffix:m") var haze_length: float = 64.0
## How much of it is left while he looks through the sight, close over the ground.
@export_range(0.0, 1.0, 0.01) var haze_sight: float = 1.0
## How bright a crack is over white, and the glow round what is bright.
@export_range(1.0, 8.0, 0.05) var crack_power: float = 1.0
@export_range(0.0, 4.0, 0.01) var glow: float = 0.0
@export_range(0.0, 4.0, 0.01) var glow_from: float = 1.0
## Corners and the ground under feet, darker.
@export_range(0.0, 16.0, 0.1) var corners: float = 0.0
@export_range(0.1, 8.0, 0.1, "suffix:m") var corner_reach: float = 1.0
## Everybody's shadow in the outposts' red light.
@export var foe_shadows: bool = false

@export_group("Struck ground")
## Metres of open ground for each m/s he lands with, and the most.
@export_range(0.0, 1.0, 0.01) var strike_size: float = 0.0
@export_range(0.0, 40.0, 0.5, "suffix:m") var strike_most: float = 0.0
## A thrown stone's.
@export_range(0.0, 10.0, 0.1, "suffix:m") var strike_stone: float = 0.0
## Seconds until the ground is shut, the splits are gone, and his light is out of it.
@export var strike_seconds: Vector3 = Vector3(20.0, 12.0, 6.0)

@export_group("Cracks")
@export_range(1.0, 40.0, 0.1, "suffix:m") var crack_cell: float = 7.5
@export_range(0.0, 1.0, 0.01, "suffix:m") var crack_least: float = 0.0
@export_range(0.0, 1.0, 0.01, "suffix:m") var crack_most: float = 0.0
## How bright the ground is by itself, and round a crack.
@export_range(0.0, 2.0, 0.01) var ground_lift: float = 0.0
@export_range(0.0, 2.0, 0.01) var pool: float = 0.0

@export_group("Under the map")
## How much the ice hides, straight up and toward the horizon.
@export_range(0.0, 1.0, 0.01) var ice_least: float = 0.0
@export_range(0.0, 1.0, 0.01) var ice_most: float = 1.0
## Steps show this far round him.
@export_range(0.0, 120.0, 1.0, "suffix:m") var step_reach: float = 0.0
@export_range(0.0, 4.0, 0.05, "suffix:m") var step_foe: float = 0.0
@export_range(0.0, 4.0, 0.05, "suffix:m") var step_ours: float = 0.0
@export_range(0.0, 4.0, 0.05, "suffix:m") var step_taln: float = 0.0
@export_range(0.0, 1.0, 0.01) var step_glow: float = 0.0
