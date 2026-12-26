class_name GrayboxStation
extends Node3D
## P2-01 gray-box station. It has no directional light by design; F4 toggles
## a temporary one (off by default) for inspecting geometry. Also wires Taln's
## Shoulder wall hits to camera shake, the swarm (SwarmServer) to Taln and the
## ground, and the Investiture loop (P2-05): the station value, and motes from
## rewarded kills paying Taln on pickup.
##
## It also runs the Phase 2 stand-in cycle (P2-07, ruled): on load it begins a
## cycle with the CycleDirector; each station is nine waves, then a lull, then
## the next station (up to the cycle's three); after the last station's ninth
## wave the cycle ends Held.
##
## Debug keys: Ctrl+1 hits every enemy near Taln hard, Ctrl+2 toggles spawner
## stress mode, Ctrl+3 pauses the spawner, Ctrl+4 grants Investiture, Ctrl+5
## toggles the Honorblade, Ctrl+6 adds Strain, Ctrl+7 resets Strain, Ctrl+8
## grants 9 banked Agony and Ctrl+9 held for a second wipes MetaState (both
## handled by the between-run screen, so they work there too), Ctrl+0 ends
## the cycle Held.

## Ctrl+1: radius and damage of the debug blast around Taln.
const DEBUG_BLAST_RADIUS := 6.0
const DEBUG_BLAST_DAMAGE := 50.0


## Print a line for every enemy_died.
@export var verbose_kill_log := false

## Rewarded kills since the station loaded (deaths that aren't kills, like a
## Notice hunter's time running out, don't count).
var kills: int = 0
## Base Investiture in motes that sank before Taln reached them.
var motes_lost: float = 0.0
## Seconds left in the lull between stations; 0 outside one.
var lull_left: float = 0.0
## The pause and the bug report (spec v1.52).
var pause_menu: PauseMenu

@onready var _inspect_light: DirectionalLight3D = $InspectLight
@onready var _taln: Taln = $Taln
@onready var _camera_rig: CameraRig = $CameraRig
@onready var _ground: StationGround = $StationGround
@onready var _swarm: SwarmServer = $SwarmServer
@onready var _spawner: SpawnDirector = $SpawnDirector
@onready var _context: StationContext = $StationContext
@onready var _motes: MoteServer = $MoteServer
@onready var _catalysis: Catalysis = $Catalysis
@onready var _well: Well = $Well
## P2-11 and P2-13; the gray-box station has neither.
@onready var _structures: Structures = get_node_or_null("Structures")
@onready var _awareness: Awareness = get_node_or_null("Awareness")
## P2-16; the gray-box station has none.
@onready var _boons: Boons = get_node_or_null("Boons")


func _ready() -> void:
	var world: WorldEnvironment = $WorldEnvironment
	world.environment = world.environment.duplicate()
	_taln.shoulder.blocked.connect(_on_shoulder_blocked)
	_taln.landed.connect(_on_landed)

	_swarm.target_move_speed = _taln.tuning.move_speed
	_swarm.target_radius = _taln.tuning.capsule_radius
	_swarm.set_target(_taln)
	_taln.loadout.swarm = _swarm
	_taln.loadout.structures = _structures
	_taln.loadout.awareness = _awareness
	var breaks := BreakPayout.new()
	breaks.name = "BreakPayout"
	breaks.swarm = _swarm
	breaks.motes = _motes
	breaks.taln = _taln
	breaks.pays = Cycle.director().aspect().shared_loop
	add_child(breaks)
	_taln.loadout.breaks = breaks
	_taln.loadout.camera_rig = _camera_rig
	_camera_rig.swarm = _swarm
	_camera_rig.ground = _ground
	if _awareness:
		# What the swarm hears (spec v1.4 #6): Voidlight through the gem, hard landings.
		# The noise shows as a ring at its reach (Design Doc §12: consequences announced where they happen).
		var noise_ring := FlashRing.new()
		noise_ring.name = "NoiseRing"
		noise_ring.color = (load("res://data/art/palette.tres") as Palette).color(&"voidlight_rim")
		noise_ring.time = Toauma.LOOP.noise_ring_time
		add_child(noise_ring)
		_taln.toauma.used.connect(func(_draw: bool, _effect: Toauma.Effect) -> void:
			_awareness.make_noise(_taln.global_position, _awareness.tuning.voidlight_noise_radius)
			noise_ring.show_at(_taln.global_position, _awareness.tuning.voidlight_noise_radius))
		_taln.landed.connect(func(speed: float, at: Vector3) -> void:
			if speed >= _awareness.tuning.landing_noise_min_speed:
				_awareness.make_noise(at, _awareness.tuning.landing_noise_radius))
	_swarm.set_mote_server(_motes)
	_motes.set_target(_taln)
	_motes.mote_collected.connect(_on_mote_collected)
	_motes.mote_lost.connect(func(value: float, _tag: int) -> void: motes_lost += value)
	# P2-22: an Aspect whose disease kills far away still collects them.
	_swarm.enemy_blighted.connect(func(_id: StringName, at: Vector3) -> void:
		if _taln.aspect and _taln.aspect.blight_mote_radius > 0.0:
			_motes.attract_in_radius(at, _taln.aspect.blight_mote_radius))
	_taln.investiture.station = _context
	_taln.agony.swarm = _swarm
	(_taln.get_node("AgonyBody") as AgonyBody).watch(_catalysis)
	_spawner.station_index = _context.station_index
	_context.station_changed.connect(func(index: int) -> void: _spawner.station_index = index)
	_ground.ground_changed.connect(_on_ground_changed)
	_swarm.taln_contacted.connect(_on_taln_contacted)
	_swarm.enemy_died.connect(_on_enemy_died)
	# P2-24: every skill Taln owns becomes known for the between-run screen's caps.
	for skill: SkillDef in _taln.loadout.owned():
		Meta.state().know_skill(skill.id)
	_taln.loadout.skill_added.connect(func(skill: SkillDef, _behavior: SkillBehavior) -> void:
		Meta.state().know_skill(skill.id))
	_taln.toauma.notice.connect(_on_notice)
	_spawner.waves_done.connect(_on_waves_done)
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	pause_menu.station = self
	pause_menu.taln = _taln
	pause_menu.catalysis = _catalysis
	add_child(pause_menu)
	if not _holds_for_start():
		Cycle.director().begin_cycle(self)


## Override: true to hold the cycle back until something (a start screen)
## begins it.
func _holds_for_start() -> bool:
	return false


func station_index() -> int:
	return _context.station_index


## How the run stands, for a bug report (spec v1.52): flat, and in words or
## numbers only. Maps add their own.
func report_facts() -> Dictionary[String, Variant]:
	var cycle: Cycle = Cycle.director()
	var seconds: int = int(cycle.play_time)
	var skills: Array[String] = []
	for skill: SkillDef in _taln.loadout.owned():
		skills.append("%s %d" % [skill.id, _taln.loadout.get_level(skill.id)])
	var at: Vector3 = _taln.global_position
	return {
		"map": scene_file_path.get_file().get_basename(),
		"kit": String(_taln.aspect.id) if _taln.aspect else "",
		"seed": cycle.cycle_seed,
		"time": "%d:%02d" % [seconds / 60, seconds % 60],
		"returns": cycle.returns,
		"health": roundi(_taln.health.current),
		"investiture": roundi(_taln.investiture.current),
		"skills": ", ".join(skills),
		"kills": kills,
		"enemies": _swarm.get_alive_count(),
		"at": "%.1f, %.1f, %.1f" % [at.x, at.y, at.z],
	}


## Everything in-run back to a cycle's start, and every random stream seeded
## from the cycle's seed (spec §11.5). Called by the CycleDirector on a
## freshly loaded station (it doesn't unwind a running Return or cooldowns).
func reset_for_cycle() -> void:
	var cycle: Cycle = Cycle.director()
	_spawner._rng.seed = cycle.seed_for("spawner")
	_swarm.set_seed(cycle.seed_for("swarm"))
	_motes.set_seed(cycle.seed_for("motes"))
	_well.rng.seed = cycle.seed_for("well")
	_taln.toauma.rng.seed = cycle.seed_for("toauma")
	_taln.leveling.rng.seed = cycle.seed_for("leveling")
	_catalysis.force_bank()
	_catalysis.history.clear()
	_swarm.clear_all()
	_motes.clear_all()
	_taln.investiture.reset()
	_taln.leveling.reset()
	_taln.loadout.reset_levels()
	_taln.toauma.reset_strain()
	_taln.agony.reset()
	_taln.fracture.reset()
	_taln.health.refill()
	# The Aspect's framing (P2-17); Taln read the cycle's Aspect in his _ready.
	_camera_rig.apply_profile(_taln.aspect.camera_profile)
	if _structures:
		_structures.clear_all()
	if _awareness:
		_awareness.reset()
	if _boons:
		_boons.reset()
	_context.station_index = 0
	_spawner.begin_station(0)
	kills = 0
	motes_lost = 0.0
	lull_left = 0.0


func _on_waves_done() -> void:
	var cycle: Cycle = Cycle.director()
	if _context.station_index + 1 >= cycle.tuning.stations:
		cycle.end_cycle(Cycle.Outcome.HELD)
		return
	_spawner.lull = true
	lull_left = cycle.tuning.lull_seconds
	cycle.lull_began.emit(_context.station_index)


func _next_station() -> void:
	_context.station_index += 1
	_spawner.begin_station(_context.station_index)
	Cycle.director().station_began.emit(_context.station_index)


func _physics_process(delta: float) -> void:
	if lull_left > 0.0 and not _spawner.frozen and not _spawner.paused:
		lull_left -= delta
		if lull_left <= 0.0:
			lull_left = 0.0
			_next_station()
	if _taln.shoulder.is_charging:
		_swarm.apply_impulse_in_radius(_taln.global_position,
				_taln.tuning.shoulder_knockback_radius, _taln.tuning.shoulder_knockback_force)


func _on_ground_changed(_cells: Rect2i) -> void:
	_swarm.set_ground(_ground.get_height_array(), _ground.get_blocked_mask(), _ground.get_width(),
			_ground.get_depth(), _ground.get_cell_size(), _ground.get_origin())


func _on_taln_contacted(damage: float, type: int) -> void:
	_taln.health.damage(damage, type as Damage.Type)


func _on_enemy_died(type_id: StringName, at: Vector3, rewarded: bool) -> void:
	if not rewarded:
		return
	kills += 1
	if verbose_kill_log:
		print("enemy_died %s at (%.1f, %.1f, %.1f)  [kill %d]" % [type_id, at.x, at.y, at.z, kills])


## Swarm-tier motes are kill income, elite motes elite income (spec §2.3);
## a commander's mote is logged apart (P2-21), and a break's bonus (spec v1.19 #2).
func _on_mote_collected(value: float, tag: int) -> void:
	match tag:
		SwarmType.MOTE_TAG_COMMANDER:
			_taln.investiture.add(value, &"commander")
		SwarmType.MOTE_TAG_ELITE:
			_taln.investiture.add(value, &"elite")
		BreakPayout.MOTE_TAG:
			_taln.investiture.add(value, &"break")
		_:
			_taln.investiture.add(value, &"kill")


func _on_notice(threshold: float, hunters: int, lifetime: float) -> void:
	var slots: Array[int] = _spawner.spawn_pack(_taln.toauma.tuning.notice_hunter_type, hunters)
	if lifetime > 0.0:
		for slot in slots:
			_swarm.set_enemy_lifetime(slot, lifetime)
	print("Notice at Strain %.0f: %d hunters, %s" % [threshold, slots.size(),
			"%.0f s to live" % lifetime if lifetime > 0.0 else "until killed"])


func _on_shoulder_blocked(_position: Vector3, _normal: Vector3) -> void:
	_camera_rig.add_trauma(_camera_rig.tuning.shoulder_wall_trauma)


## Hard landings shake the camera, more the faster Taln came down (P2-12).
func _on_landed(fall_speed: float, _at: Vector3) -> void:
	var t: CameraTuning = _camera_rig.tuning
	if fall_speed > t.landing_trauma_min_speed:
		_camera_rig.add_trauma((fall_speed - t.landing_trauma_min_speed) * t.landing_trauma_per_speed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_inspect_light"):
		_inspect_light.visible = not _inspect_light.visible
	elif event.is_action_pressed("debug_blast"):
		var hit: int = _swarm.apply_damage_in_radius(_taln.global_position, DEBUG_BLAST_RADIUS,
				DEBUG_BLAST_DAMAGE, Damage.Type.KINETIC)
		print("Debug blast hit %d enemies" % hit)
	elif event.is_action_pressed("debug_stress"):
		_spawner.stress = not _spawner.stress
		print("Spawner stress mode ", "on" if _spawner.stress else "off")
	elif event.is_action_pressed("debug_pause_spawner"):
		_spawner.paused = not _spawner.paused
		print("Spawner ", "paused" if _spawner.paused else "running")
	elif event.is_action_pressed("debug_grant_investiture"):
		_taln.investiture.add(_taln.investiture.tuning.debug_grant_amount, &"debug")
		print("Investiture now %.0f" % _taln.investiture.current)
	elif event.is_action_pressed("debug_honorblade"):
		_taln.loadout.honorblade_held = not _taln.loadout.honorblade_held
		print("Honorblade ", "held" if _taln.loadout.honorblade_held else "not held")
	elif event.is_action_pressed("debug_add_strain"):
		_taln.toauma.add_strain(_taln.toauma.tuning.debug_strain_step)
		print("Strain now %.2f" % _taln.toauma.strain)
	elif event.is_action_pressed("debug_reset_strain"):
		_taln.toauma.reset_strain()
		print("Strain reset")
	elif event.is_action_pressed("debug_end_cycle"):
		Cycle.director().end_cycle(Cycle.Outcome.HELD, true)
