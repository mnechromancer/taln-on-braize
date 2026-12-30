class_name KitEarthTuning
extends Resource
## Earthshaper on the four-kit run (P2-41, spec v1.54): walls, towers, and
## the stone they cost.
## Values live in data/tuning/kits/kit_earth_tuning.tres; the defaults here are zero.

@export_group("Stone")
@export_range(0.0, 10000.0, 0.01) var stone_start: float = 0.0
@export_range(0.0, 10000.0, 0.01) var stone_most: float = 0.0
@export_range(0.0, 10000.0, 0.01) var stone_per_second: float = 0.0
@export_range(0.0, 10000.0, 0.01) var stone_per_kill: float = 0.0
@export_range(0.0, 10000.0, 0.01) var stone_per_big: float = 0.0
## For each of a Fortress's nine that breaks off (P2-63).
@export_range(0.0, 10000.0, 0.01) var stone_per_ninth: float = 0.0
## And for every pillar that comes down (P2-66).
@export_range(0.0, 10000.0, 0.01) var stone_per_pillar: float = 0.0

@export_group("Spikes")
## A short row of stone in front of him.
@export_range(0.0, 1000.0, 0.01, "suffix:s") var spikes_interval: float = 0.0
@export_range(0.0, 10000.0, 0.01) var spikes_damage: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var spikes_length: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var spikes_width: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m/s") var spikes_lift: float = 0.0
@export_range(0.0, 10000.0, 0.01) var spikes_stone: float = 0.0

@export_group("Wall")
@export_range(0.0, 10000.0, 0.01) var block_hp: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var block_radius: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var block_height: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var block_gap: float = 0.0
## A tap; the longest drawn one.
@export_range(0, 1000, 1) var wall_blocks: int = 0
@export_range(0, 1000, 1) var wall_most: int = 0
## How far off he can raise one; from under the map.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var wall_range: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var wall_range_under: float = 0.0
## So near one of his blocks he means that wall, and a tap mends it once so
## many blocks' worth are missing (P2-93).
@export_range(0.0, 1000.0, 0.01, "suffix:m") var mend_find: float = 0.0
@export_range(0.0, 1000.0, 0.01) var mend_from: float = 0.0
## Whoever stands where it comes up.
@export_range(0.0, 10000.0, 0.01) var raise_damage: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m/s") var raise_lift: float = 0.0

@export_group("Push")
@export_range(0.0, 1000.0, 0.01, "suffix:m/s") var push_speed: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var push_far: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var push_cooldown: float = 0.0
## The wall he faces, no farther than this.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var push_find: float = 0.0
## The one under his mark, from farther off.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var push_look: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:s") var push_stagger: float = 0.0
@export_range(0.0, 10000.0, 0.01) var push_damage: float = 0.0
## Between it and the next stone.
@export_range(0.0, 10000.0, 0.01) var crush: float = 0.0
@export_range(0.0, 10000.0, 0.01) var crush_big: float = 0.0
## Each block into one of Braize's stones.
@export_range(0.0, 10000.0, 0.01) var push_stone_damage: float = 0.0
## What a block loses when it meets stone.
@export_range(0.0, 10000.0, 0.01) var push_wear: float = 0.0

@export_group("Towers")
## How near to a seam he must look.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var tower_find: float = 0.0
## How near to a tower, for it to get up.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var walk_find: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m/s") var walk_speed: float = 0.0
## Whom a walking tower steps on, and where it sits down.
@export_range(0.0, 10000.0, 0.01) var tread_damage: float = 0.0
@export_range(0.0, 10000.0, 0.01) var sit_damage: float = 0.0
## Towers against Braize's stones.
@export_range(0.0, 20.0, 0.01) var tower_stone_mult: float = 0.0
## How often in a run he is told in words that they broke one.
@export_range(0, 20) var fell_told: int = 0

@export_group("What his buttons would take")
## How much brighter the wall or the tower is that a press would take.
@export_range(1.0, 5.0, 0.01) var meant_light: float = 1.0
## How much bigger the ring round a seam.
@export_range(1.0, 5.0, 0.01) var meant_grow: float = 1.0

@export_group("What falls gets up")
## Stones of what they broke fight on for a while.
@export_range(0, 1000, 1) var wardens_most: int = 0

@export_group("Coming up")
## He mends what stands near when he comes up, and chips stone.
@export_range(0.0, 1000.0, 0.01, "suffix:m") var rise_mend_radius: float = 0.0
@export_range(0.0, 10000.0, 0.01) var rise_mend_block: float = 0.0
@export_range(0.0, 10000.0, 0.01) var rise_mend_tower: float = 0.0
@export_range(0.0, 10000.0, 0.01) var rise_stone: float = 0.0

@export_group("On its own")
## A wall before the Well, or at his back.
@export_range(0.0, 1000.0, 0.01, "suffix:s") var auto_interval: float = 0.0
@export_range(0, 1000, 1) var auto_crowd: int = 0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var auto_range: float = 0.0
## No more than this many stand at once.
@export_range(0, 1000, 1) var auto_walls: int = 0
## Stone it leaves for him.
@export_range(0.0, 10000.0, 0.01) var auto_keep: float = 0.0
@export_range(0.0, 1000.0, 0.01, "suffix:m") var auto_seam: float = 0.0
## How often it looks round.
@export_range(0.0, 10.0, 0.05, "suffix:s") var auto_look: float = 0.0
## A wall stands this far from the Well, once enough of them are this near it.
@export_range(0.0, 1000.0, 0.1, "suffix:m") var auto_well_range: float = 0.0
@export_range(0.0, 1000.0, 0.1, "suffix:m") var auto_well_off: float = 0.0
## At his back it stands beyond the camera.
@export_range(0.0, 1000.0, 0.1, "suffix:m") var auto_back_off: float = 0.0
## And one in a lane of the Thunderclast that runs, this far before him (P2-85).
@export_range(0.0, 1000.0, 0.1, "suffix:m") var auto_lane_off: float = 0.0
## Its own walls go down when nobody has been this near for so long.
@export_range(0.0, 1000.0, 0.1, "suffix:m") var auto_idle_range: float = 0.0
@export_range(0.0, 1000.0, 0.1, "suffix:s") var auto_idle: float = 0.0
## Stone he gets back for each block of a wall that goes down.
@export_range(0.0, 10.0, 0.05) var auto_stone_back: float = 0.0
