extends SceneTree
## P2-33 (the lane map: a lane, waves to the Well, the Well's constructs,
## the Well's Health, a breaker worn by holding, Meteor's charged shot and the landing's weight)
## checks, run headless against scenes/lane_map.tscn at a fixed 60 fps.
## Prints PASS/FAIL per check and exits with the number of failures. Meta
## state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_33_checks.gd

const MAP := "res://scenes/lane_map.tscn"
const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const CHECKS_META := "user://checks_meta.json"
## On the high ground east of the lane, out of the wave's way.
const HIGH := Vector3(24.0, 2.0, -20.0)
## Open lane floor.
const LANE_FLOOR := Vector3(0.0, 0.0, -10.0)

var map: LaneMap
var taln: Taln
var swarm: SwarmServer
var ground: StationGround
var tuning: LaneTuning
var cycle: Cycle
var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	meta.set_aspect(&"meteor")
	cycle = Cycle.director()
	await _check_scene()
	await _check_waves()
	await _check_plan()
	await _check_strip()
	await _check_foes()
	await _check_allies()
	await _check_well()
	await _check_closed()
	await _check_end_screen()
	await _check_aggro()
	await _check_pack_place()
	await _check_outposts()
	await _check_guards()
	await _check_breakers()
	await _check_break_cut()
	await _check_charged_shot()
	await _check_plate()
	await _check_let_go()
	await _check_landing_weight()
	await _check_setups()
	await _check_where_to_land()
	await _check_told()
	await _check_setup_effects()
	await _check_commander_kills()
	await _check_bargains()
	await _check_slice_unchanged()
	print("")
	print("MANUAL  The lanes, the high ground, the Well's heart and the crater reading at the pixel render; the charged shot's feel in the hand; the hit-stop's length.")
	print("")
	if is_instance_valid(map):
		map.queue_free()
	meta.wipe()
	paused = false
	Engine.time_scale = 1.0
	print("%d check(s) failed." % failures if failures > 0 else "All automated checks passed.")
	quit(failures)


# --- helpers ---------------------------------------------------------------

func _check(label: String, ok: bool, detail: String) -> void:
	print("%s  %s  (%s)" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _seconds(seconds: float) -> void:
	await _ticks(roundi(seconds * 60.0))


## A fresh lane map with Taln put at at; the Well sends constructs only with allies.
func _fresh(at: Vector3 = HIGH, allies: bool = false) -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(map):
		map.queue_free()
		await _frames(1)
	map = (load(MAP) as PackedScene).instantiate()
	map.allies_on = allies
	root.add_child(map)
	taln = map.get_node("Taln")
	swarm = map.get_node("SwarmServer")
	ground = map.get_node("StationGround")
	tuning = map.lane_tuning
	await ground.ground_changed
	_put(at)
	await _ticks(3)


func _put(at: Vector3) -> void:
	taln.global_position = at
	taln.velocity = Vector3.ZERO
	taln.reset_physics_interpolation()


func _press(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


## Takes every outpost down, as if worn.
func _fell_outposts() -> void:
	for lane in map.regions:
		for outpost: LaneOutpost in map.outposts[lane]:
			outpost._wear(outpost.hp)


## Sends constructs and stands them at at, holding there.
func _stand_allies(at: Vector3) -> Array[AllyConstruct]:
	map._send_allies(map.regions[0])
	var ours: Array[AllyConstruct] = map.allies(map.regions[0])
	for ally in ours:
		ally._next = ally.waypoints.size()
		ally.global_position = at
	return ours


## The HUD's lines of text, with the lane strip off for the read.
func _lines() -> String:
	var hud: Hud = map.get_node("Hud")
	hud.lane_strip = false
	await _frames(2)
	var text: String = hud._wave.text
	hud.lane_strip = true
	await _frames(1)
	return text


func _heave() -> Heave:
	return taln.loadout.get_behavior(&"heave")


func _impact() -> Impact:
	return taln.loadout.get_behavior(&"impact")


func _near(at: Vector3, radius: float) -> int:
	return swarm.query_count_in_radius(at, radius)


## Holds Heave for seconds past the hold threshold with the cursor dz ahead
## (north), releases, and waits for the landing. Returns {reach, landed,
## speed, at, progress}.
func _charged_throw(seconds: float, dz: float = -6.0) -> Dictionary:
	var rig: CameraRig = taln.loadout.camera_rig
	var start: Vector3 = taln.global_position
	rig.set_cursor_world(start + Vector3(0.0, 0.0, dz))
	var out: Dictionary = {"reach": 0.0, "landed": false, "speed": 0.0, "at": Vector3.INF, "progress": 0.0,
			"aiming": false, "view": false, "start": start}
	var on_landed := func(speed: float, at: Vector3) -> void:
		if not out.landed:
			out.landed = true
			out.speed = speed
			out.at = at
	_press(&"surge_2", true)
	for i in 600:
		await process_frame
		if _heave().is_aiming():
			break
	out.aiming = _heave().is_aiming()
	out.view = rig.aim_view
	await _seconds(seconds)
	await process_frame
	out.reach = _heave().aim_reach
	out.progress = _heave().charge_progress()
	out.wide = rig.wide_view
	out.wide_weight = rig.wide_weight()
	out.size = rig.view_camera().size
	out.fog = rig.get_world_3d().environment.fog_density
	var hud: Hud = map.get_node("Hud")
	out.panels = maxf(hud._wave_panel.modulate.a, hud._abilities_panel.modulate.a)
	var names: SetupLabels = map.get_node("SetupLabels")
	out.ends = [names._well_label, names._breaker_labels[map.regions[0]]].filter(func(l: Label) -> bool:
		return l.visible and root.get_visible_rect().has_point(l.position + Vector2(0.0, l.size.y * 0.5))).map(func(l: Label) -> String: return l.text)
	taln.landed.connect(on_landed)
	_press(&"surge_2", false)
	for i in 600:
		await physics_frame
		if out.landed:
			break
	taln.landed.disconnect(on_landed)
	return out


# --- the scene ----------------------------------------------------------------

func _check_scene() -> void:
	await _fresh()
	var names: Array[String] = []
	for lane in map.regions:
		names.append(lane.display_name)
	_check("The lane map has one lane with a breaker site, and no Awareness node",
			names == ["The Run"] and map.get_node_or_null("Awareness") == null and map.standing_lanes().size() == 1,
			"lanes %s, Awareness %s" % [names, map.get_node_or_null("Awareness")])
	_check("The Well's heart stands at %.0f Health and the swarm is pointed at it" % tuning.well_hp,
			is_instance_valid(map.heart) and is_equal_approx(map.heart.hp, tuning.well_hp)
			and swarm.is_using_awareness() and swarm.is_known()
			and swarm.get_goal_position().distance_to(map.well_position) < 0.01,
			"hp %.0f, goal %s" % [map.heart.hp, swarm.get_goal_position()])
	_check("The high ground blocks the swarm on both sides and the lane is open", ground.is_blocked_at(HIGH.x, HIGH.z)
			and ground.is_blocked_at(-HIGH.x, HIGH.z) and not ground.is_blocked_at(LANE_FLOOR.x, LANE_FLOOR.z)
			and not ground.is_blocked_at(12.0, -40.0), "high %s" % ground.is_blocked_at(HIGH.x, HIGH.z))
	_check("The slice is still the main scene, and a map added by hand sets no scene override",
			ProjectSettings.get_setting("application/run/main_scene") == SLICE and cycle.scene_override.is_empty(),
			"main %s, override '%s'" % [ProjectSettings.get_setting("application/run/main_scene"), cycle.scene_override])
	var text: String = await _lines()
	_check("The HUD shows the Well, the next wave and the lane's row",
			text.contains("Well") and text.contains("The Run") and text.contains("Fortress 1 of 2") and text.contains(UiText.OUTPOST_SHUT), text.replace("\n", " | "))


# --- waves ----------------------------------------------------------------------

func _check_waves() -> void:
	await _fresh()
	var lane: Region = map.regions[0]
	var site: Vector3 = lane.site.global_position
	var first: int = tuning.walkers_in(0)
	await _seconds(tuning.first_wave_delay + 0.5)
	var out_now: int = swarm.get_alive_count()
	_check("After %.0f s the breaker's first wave starts down the lane, a group at a time" % tuning.first_wave_delay,
			map.wave_index == 1 and out_now == tuning.wave_group and map.still_coming() == first - out_now
			and _near(site, tuning.wave_half_width + 4.0) == out_now, "wave %d, out %d, still coming %d" % [map.wave_index, out_now, map.still_coming()])
	await _seconds(tuning.wave_spread)
	_check("Over %.0f s all %d walk out" % [tuning.wave_spread, first], map.still_coming() == 0 and swarm.get_alive_count() == first,
			"alive %d, still coming %d" % [swarm.get_alive_count(), map.still_coming()])
	var crowd: Dictionary = map.pressure(lane)
	_check("The lane readout counts them", crowd.count >= first - 2 and crowd.lead > 0.0,
			"counted %d of %d, nearest %.0f m from the Well" % [crowd.count, swarm.get_alive_count(), crowd.lead])
	await _seconds(6.0)
	_check("The walkers walk to the Well, not to Taln (he stands on the high ground), and none is left behind",
			_near(site, 10.0) == 0 and swarm.get_alive_count() + roundi((tuning.well_hp - map.heart.hp) / 6.0) == first
			and _near(HIGH, 8.0) == 0 and is_equal_approx(taln.health.current, taln.tuning.max_health),
			"at the site %d, alive %d, near Taln %d" % [_near(site, 10.0), swarm.get_alive_count(), _near(HIGH, 8.0)])
	var died: Dictionary = {}
	await _seconds(tuning.wave_interval - tuning.wave_spread - 6.0)
	_check("The second wave comes %.0f s after the first" % tuning.wave_interval, map.wave_index == 2, "wave %d" % map.wave_index)
	await _seconds(tuning.wave_spread + 0.5)
	var runners: int = 0
	for k in swarm.get_capacity():
		died[swarm.get_enemy_type_id(k) if swarm.is_enemy_alive(k) else &""] = true
	runners = tuning.foes_in(1).get(&"runner", 0)
	_check("It brings %d walkers and the %d runners the plan says" % [tuning.walkers_in(1), runners],
			tuning.walkers_in(1) == tuning.wave_size + floori(tuning.wave_growth) and runners > 0 and map.still_coming() == 0
			and tuning.foes_in(0).is_empty(), "kinds seen %s" % [died.keys()])


# --- the enemies that need setups ---------------------------------------------------

func _foe(id: StringName) -> SwarmType:
	return tuning.foe(id).type


func _check_plan() -> void:
	await _fresh()
	map.wave_left = 100000.0
	var size: int = tuning.wave_plan.size()
	var base: Dictionary = tuning.wave_plan[size - tuning.plan_repeat]
	var again: Dictionary = tuning.foes_in(size)
	var grown: bool = not base.is_empty() and base.keys() == again.keys()
	for id: StringName in base:
		grown = grown and again[id] == roundi(base[id] * tuning.plan_growth)
	_check("Past its last wave the plan's last %d come round again, larger" % tuning.plan_repeat, grown, "%s, then %s" % [base, again])
	var bigger: LaneTuning = tuning.duplicate()
	bigger.wave_scale = 2.0 * tuning.wave_scale
	_check("One number makes every wave bigger, walkers and the others alike", bigger.walkers_in(3) == 2 * tuning.walkers_in(3)
			and bigger.foes_in(3).keys() == tuning.foes_in(3).keys() and bigger.foes_in(3).brute == 2 * tuning.foes_in(3).brute
			and bigger.foes_in(0).is_empty(), "%d walkers, %s" % [bigger.walkers_in(3), bigger.foes_in(3)])
	var asked: Array[float] = []
	for args: PackedStringArray in [PackedStringArray(["--look", "--waves=1.2"]), PackedStringArray(["--look"]), PackedStringArray(["--waves=big"])]:
		asked.append(LaneMap.waves_asked(args))
	_check("The start of the game can ask for a wave size", asked == ([1.2, 0.0, 0.0] as Array[float]), str(asked))
	map.wave_index = 3
	await _frames(3)
	var text: String = await _lines()
	var wants: Array[bool] = []
	for spot in map.spots:
		wants.append(spot.wanted == (spot.kind == SetupSpot.Kind.TOWER))
	_check("The HUD tells the next wave and the one after, each enemy with its setup, and marks that setup's spots",
			text.contains("Next: %s" % UiText.wave_text(tuning, 3)) and text.contains("Then: %s" % UiText.wave_text(tuning, 4))
			and UiText.wave_text(tuning, 3).contains("2 brutes (build a tower)") and not wants.has(false), text.split("\n")[1])


## The lane drawn on the HUD, and the floor under it (spec v1.28).
func _check_strip() -> void:
	await _fresh(LANE_FLOOR)
	map._spawner.frozen = true
	var hud: Hud = map.get_node("Hud")
	var strip: LaneStrip = hud._strip
	var lane: Region = map.regions[0]
	await _frames(3)
	_check("The lane is drawn on the HUD: the next wave over it, what to do under it",
			strip.visible and hud._lane_task.visible and hud._wave.text.contains(UiText.wave_text(tuning, map.wave_index))
			and hud._lane_task.text.begins_with("Fortress 1 of 2:  %s" % UiText.OUTPOST_SHUT), "%s / %s" % [hud._wave.text, hud._lane_task.text])
	_check("The Well is its left end and the breaker its right, and the outposts sit between in order",
			is_zero_approx(strip.share_of(map.well_position)) and is_equal_approx(strip.share_of(lane.site.global_position), 1.0)
			and strip.share_of(map.outposts[lane][0].global_position) < strip.share_of(map.outposts[lane][1].global_position),
			"outposts at %.2f and %.2f" % [strip.share_of(map.outposts[lane][0].global_position), strip.share_of(map.outposts[lane][1].global_position)])
	var ash: SwarmType = load("res://data/swarm/ash_walker.tres")
	var at := Vector3(3.0, 0.0, -30.0)
	for k in 5:
		swarm.spawn(ash, at + Vector3(k * 0.5, 0.0, 0.0), 1.0, 1.0)
	strip.count_crowd()
	var bin: int = int(strip.share_of(at) * LaneStrip.CROWD_BINS)
	var there: int = 0
	var all: int = 0
	for i in strip.crowd.size():
		all += strip.crowd[i]
		if absi(i - bin) <= 1:
			there += strip.crowd[i]
	_check("Walkers on the lane show on the strip where they are", there == 5 and all == 5, "%d of %d there" % [there, all])
	swarm.clear_all()
	_fell_outposts()
	await _frames(3)
	var needs: String = hud._lane_task.text
	map.hold_left[lane] = 0.0
	await _frames(2)
	_check("With the outposts down it says to stand in the breaker's ring, then that it has fallen",
			needs.begins_with("Thunderclast:  stand in its ring") and hud._lane_task.text.begins_with(UiText.STRIP_FALLEN), "%s / %s" % [needs, hud._lane_task.text])
	var tops: Array[float] = []
	for share: float in [1.0, 0.6, 0.25]:
		var top: float = INF
		for point in LaneStrip.diamond(share):
			top = minf(top, point.y)
		tops.append(top)
	_check("The breaker's mark is whole at first and empties from the top as it is worn",
			is_equal_approx(tops[0], -LaneStrip.BREAKER_R) and is_equal_approx(tops[1], -LaneStrip.BREAKER_R * 0.2)
			and is_equal_approx(tops[2], LaneStrip.BREAKER_R * 0.5), "top at %.1f, %.1f, %.1f" % tops)
	var square := Rect2(-Vector2.ONE * LaneStrip.SETUP_R, Vector2.ONE * LaneStrip.SETUP_R * 2.0)
	var marks: Array[Array] = []
	var inside: bool = true
	for kind: SetupSpot.Kind in [SetupSpot.Kind.TOWER, SetupSpot.Kind.WALL, SetupSpot.Kind.MEND]:
		marks.append(LaneStrip.setup_mark(kind))
		inside = inside and LaneStrip.setup_mark(kind).all(func(r: Rect2) -> bool: return square.encloses(r))
	_check("Each setup has its own picture on the strip, inside its square",
			inside and marks[0] != marks[1] and marks[1] != marks[2] and marks[0] != marks[2], "inside %s" % inside)
	hud.lane_strip = false
	await _frames(2)
	_check("Off, it gives the lines of text back", not strip.visible and not hud._lane_task.visible and hud._wave.text.contains("The Run"),
			hud._wave.text.split("\n")[0])
	var floor_color: Color = (ground.material as ShaderMaterial).get_shader_parameter("base")
	var high: Color = ((map.get_node("RaisedGeometry") as CSGCombiner3D).material_override as ShaderMaterial).get_shader_parameter("base")
	var env: Environment = (map.get_node("WorldEnvironment") as WorldEnvironment).environment
	_check("The lane's floor is lighter than the high ground beside it, darker than any signal, and no fog eats it",
			floor_color.v > high.v * 1.2 and floor_color.v < 0.45 and is_zero_approx(env.fog_density), "floor %.2f, high ground %.2f" % [floor_color.v, high.v])


func _check_foes() -> void:
	# Taln on the lane floor, a construct beside him: the runner passes both.
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	map._send_allies(map.regions[0])
	for ally in map.allies():
		ally.damage = 0.0
		ally._next = ally.waypoints.size()
		ally.engage_radius = 0.1
		ally.global_position = LANE_FLOOR + Vector3(2.0, 0.0, 3.0)
	var start := LANE_FLOOR + Vector3(4.0, 0.0, -20.0)
	var slot: int = swarm.spawn(_foe(&"runner"), start, 1.0, 1.0)
	await _seconds(2.0)
	var ran: float = swarm.get_enemy_position(slot).z - start.z
	await _seconds(8.5)
	_check("A runner outruns Taln (%.0f m/s), passes him and the constructs, and takes %.0f off the Well" % [taln.tuning.move_speed, tuning.foe(&"runner").well_damage],
			ran / 2.0 > taln.tuning.move_speed and is_equal_approx(taln.health.current, taln.tuning.max_health)
			and is_equal_approx(map.heart.hp, tuning.well_hp - tuning.foe(&"runner").well_damage),
			"%.1f m/s, Well %.0f, Health %.0f" % [ran / 2.0, map.heart.hp, taln.health.current])
	await _fresh()
	map.wave_left = 100000.0
	var spot: SetupSpot = _spot(SetupSpot.Kind.WALL)
	_raise(spot, 1)
	var wall: SetupWall = spot.standing
	slot = swarm.spawn(_foe(&"runner"), wall.global_position + Vector3(12.0, 0.0, -20.0), 1.0, 1.0)
	await _seconds(8.0)
	var worn: float = wall.max_hp - wall.hp
	_check("A wall stops a runner that comes down the lane 12 m to its side, and it hardly wears it", swarm.is_enemy_alive(slot)
			and swarm.get_enemy_position(slot).distance_to(wall.global_position) < 7.0 and worn > 0.0 and worn < 30.0,
			"%.1f m from it, wore %.0f" % [swarm.get_enemy_position(slot).distance_to(wall.global_position), worn])
	swarm.clear_all()
	wall.hp = wall.max_hp
	slot = swarm.spawn(_foe(&"brute"), wall.global_position + Vector3(0.0, 0.0, -4.0), 1.0, 1.0)
	await _seconds(5.0)
	var brute: SwarmType = _foe(&"brute")
	_check("A brute breaks walls: %.0f a blow" % (brute.contact_damage * brute.structure_damage_mult),
			not is_instance_valid(wall) or wall.max_hp - wall.hp >= 3.0 * brute.contact_damage * brute.structure_damage_mult,
			"Health %.0f" % (wall.hp if is_instance_valid(wall) else 0.0))
	# It never turns on Taln, and one plain landing doesn't fell it.
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	slot = swarm.spawn(brute, LANE_FLOOR + Vector3(5.0, 0.0, -2.0), 1.0, 1.0)
	await _seconds(3.0)
	_check("A brute goes past Taln, and stands a landing", is_equal_approx(taln.health.current, taln.tuning.max_health)
			and swarm.get_enemy_position(slot).z > LANE_FLOOR.z + 2.0 and brute.hp > _impact().strike_for(24.0).x * 2.0,
			"brute z %.1f, Health %.0f" % [swarm.get_enemy_position(slot).z, taln.health.current])
	await _check_slinger()


func _check_slinger() -> void:
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	var slinger: SwarmType = _foe(&"slinger")
	var spot: SetupSpot = _spot(SetupSpot.Kind.MEND)
	_raise(spot, 1)
	var stone: Structure = spot.standing
	var threw: Array[Vector3] = []
	swarm.enemy_threw.connect(func(_from: Vector3, to: Vector3) -> void: threw.append(to))
	var slot: int = swarm.spawn(slinger, stone.global_position + Vector3(-4.0, 0.0, -18.0), 1.0, 1.0)
	_put(Vector3(5.0, 0.0, stone.global_position.z - 12.0))  # In its way, nearer than what it wants.
	var shown: int = 0
	for i in 600:
		await physics_frame
		shown = maxi(shown, (map.get_node("LaneThrows") as LaneThrows).flying())
	var gap: float = LaneGuard._gap(swarm.get_enemy_position(slot), stone.global_position)
	_check("A slinger stops %.0f m short of a setup and wears it from there, and never throws at Taln" % slinger.throw_range,
			absf(gap - slinger.throw_range - stone.body_radius) < 1.0 and stone.hp < stone.max_hp and not threw.is_empty()
			and threw.all(func(at: Vector3) -> bool: return LaneGuard._gap(at, stone.global_position) < 0.1)
			and is_equal_approx(taln.health.current, taln.tuning.max_health) and shown > 0,
			"%.1f m off, %d throws, stone %.0f of %.0f, Health %.0f" % [gap, threw.size(), stone.hp, stone.max_hp, taln.health.current])


# --- the Well's constructs --------------------------------------------------------

func _check_allies() -> void:
	await _fresh(HIGH, true)
	var lane: Region = map.regions[0]
	var site: Vector3 = lane.site.global_position
	await _seconds(0.4)
	var ours: Array[AllyConstruct] = map.allies(lane)
	var mustered: bool = ours.size() == tuning.ally_wave_size
	for ally in ours:
		mustered = mustered and absf(ally.global_position.z - (map.well_position.z - tuning.ally_muster_ahead)) < 3.0 \
				and is_equal_approx(ally.hp, tuning.ally_hp)
	_check("At the start the Well sends %d constructs, mustered %.0f m in front of it" % [tuning.ally_wave_size, tuning.ally_muster_ahead],
			mustered, "constructs %d" % ours.size())
	var start_z: float = ours[0].global_position.z if not ours.is_empty() else 0.0
	await _seconds(5.0)
	var walked: float = start_z - ours[0].global_position.z if not ours.is_empty() and is_instance_valid(ours[0]) else 0.0
	_check("They walk up the lane toward the breaker at %.1f m/s" % tuning.ally_speed,
			absf(walked - 5.0 * tuning.ally_speed) < 2.0, "walked %.1f m north in 5 s" % walked)
	var text: String = await _lines()
	await _seconds(tuning.ally_send_interval - 5.0)
	_check("It sends as many again every %.0f s, on a clock of their own" % tuning.ally_send_interval,
			map._structures.of_kind(AllyConstruct.KIND).size() >= tuning.ally_wave_size * 2 and map.wave_index == 1,
			"constructs %d, waves %d" % [map._structures.of_kind(AllyConstruct.KIND).size(), map.wave_index])
	map.allies_on = false
	text = await _lines()
	_check("The HUD's lane row counts them", text.contains("ours %d," % map.allies(lane).size()), text.replace("\n", " | "))
	# The two sides meet: walkers die to constructs and constructs take hits.
	var kills: Array[int] = [0]
	swarm.enemy_died.connect(func(_id: StringName, _at: Vector3, rewarded: bool) -> void:
		if rewarded:
			kills[0] += 1)
	map.wave_left = 100000.0
	for i in 1500:
		await physics_frame
		if (swarm.get_alive_count() == 0 and map.still_coming() == 0) or map.allies(lane).is_empty():
			break
	var hurt: bool = map.allies(lane).size() < tuning.ally_wave_size * 2  # Two sendings.
	for ally in map.allies(lane):
		hurt = hurt or ally.hp < tuning.ally_hp
	_check("Where they meet they fight: walkers fall to the constructs, and the constructs are hurt",
			kills[0] >= tuning.wave_size * 0.7 and hurt and map.heart.hp >= tuning.well_hp * 0.95,
			"kills %d, walkers left %d, constructs left %d" % [kills[0], swarm.get_alive_count(), map.allies(lane).size()])
	# Constructs in the breaker's site wear it.
	await _fresh()
	_fell_outposts()
	map._site_guards[map.regions[0]].tuning = _harmless()
	map.wave_left = 100000.0
	map._send_allies(map.regions[0])
	var sent: Array[AllyConstruct] = map.allies(map.regions[0])
	for ally in sent:
		ally._next = ally.waypoints.size()  # Arrived: it holds where it is put.
		ally.global_position = map.regions[0].site.global_position + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	var before: float = map.hold_left[map.regions[0]]
	await _seconds(4.0)
	var worn: float = before - map.hold_left[map.regions[0]]
	var want: float = 4.0 * tuning.ally_wear_rate * sent.size()
	_check("Each construct standing in the breaker's site wears it %.2f s a second" % tuning.ally_wear_rate,
			absf(worn - want) < 0.1, "%d constructs wore %.2f s in 4 s (want %.2f)" % [sent.size(), worn, want])


# --- the Well -------------------------------------------------------------------

func _check_well() -> void:
	await _fresh()
	var ash: SwarmType = load(ASH_WALKER)
	var died: Array[bool] = []
	swarm.enemy_died.connect(func(_id: StringName, _at: Vector3, rewarded: bool) -> void: died.append(rewarded))
	for k in 5:
		swarm.spawn(ash, map.well_position + Vector3(-8.0 + k, 0.0, -10.0), 1.0, 1.0)
	for i in 600:
		await physics_frame
		if swarm.get_alive_count() == 0:
			break
	var want: float = tuning.well_hp - 5.0 * ash.contact_damage
	_check("Five walkers reach the Well: each hits it once (%.0f) and is spent, paying nothing" % ash.contact_damage,
			swarm.get_alive_count() == 0 and is_equal_approx(map.heart.hp, want) and died.size() == 5 and not died.has(true)
			and cycle.outcome == Cycle.Outcome.NONE, "alive %d, Well %.0f (want %.0f), deaths %s" % [swarm.get_alive_count(), map.heart.hp, want, died])
	# Two on the same tick, one of them spent before its own hit is counted.
	var before: float = map.heart.hp
	for k in 2:
		swarm.spawn(ash, map.well_position + Vector3(k * 0.8, 0.0, -tuning.well_body_radius), 1.0, 1.0)
	map.heart.take_damage(ash.contact_damage)
	_check("Two that come in on one tick both count", is_equal_approx(before - map.heart.hp, 2.0 * ash.contact_damage)
			and swarm.get_alive_count() == 0, "Well lost %.0f" % (before - map.heart.hp))
	want = map.heart.hp
	await _frames(2)
	var text: String = await _lines()
	_check("The HUD shows the Well's Health", text.contains("%d / %d" % [roundi(want), roundi(tuning.well_hp)]), text.split("\n")[0])


func _check_closed() -> void:
	await _fresh()
	var fell: Array[bool] = []
	map.well_fell.connect(func() -> void: fell.append(true))
	map.heart.hp = 5.0
	swarm.spawn(load(ASH_WALKER), map.well_position + Vector3(0.0, 0.0, -8.0), 1.0, 1.0)
	for i in 600:
		await physics_frame
		if cycle.outcome != Cycle.Outcome.NONE:
			break
	_check("The swarm breaking the Well's heart ends the cycle Closed", cycle.outcome == Cycle.Outcome.CLOSED and fell.size() == 1,
			"outcome %d, well_fell %d" % [cycle.outcome, fell.size()])


## Spec v1.32: the end screen says what ended the run and what struck Taln, and neither that nor its button scrolls away.
func _check_end_screen() -> void:
	var window: Vector2i = root.size
	root.size = Vector2i(1280, 720)  # Headless opens a window 64 px high.
	var text: Dictionary[StringName, String] = {}
	for how: StringName in [&"breaker", &"well", &"returns"]:
		await _fresh()
		map.wave_index = 7
		(map.outposts[map.regions[0]][0] as LaneOutpost)._wear(1.0e6)
		for level in 2:
			map.spots[0]._raise(level + 1)
		map._on_struck(40.0, LaneMap.BY_OUTPOST)
		map._on_struck(90.0, LaneMap.BY_SWARM)
		map.struck_by.clear()  # As standing up from a Return does; the run's own count stays.
		map._on_struck(5.0, LaneMap.BY_OUTPOST)
		map.heart.hp = 0.0 if how == &"well" else 640.0
		cycle.end_cycle(Cycle.Outcome.HELD if how == &"breaker" else Cycle.Outcome.CLOSED)
		text[how] = (map.get_node("BetweenRunScreen") as BetweenRunScreen)._lines.text
	_check("The end screen says what ended the run: the breaker, the Well or the last Return",
			text[&"breaker"].begins_with(UiText.LANE_END_BREAKER) and text[&"well"].begins_with(UiText.LANE_END_WELL)
			and text[&"returns"].begins_with(UiText.LANE_END_RETURNS), "%s" % [text.values().map(func(t: String) -> String: return t.split("\n")[0])])
	_check("It gives the wave, outposts, setups raised from nothing, the Well, and what struck Taln in the whole run, most first",
			text[&"returns"].contains(UiText.LANE_SUMMARY % [7, 1, 2, 1, 640, 900]) and text[&"returns"].contains("Swarm 90, Fortress 45"),
			text[&"returns"].replace("\n", " / "))
	var screen: BetweenRunScreen = map.get_node("BetweenRunScreen")
	await _frames(2)
	_check("The HUD is off under it", not (map.get_node("Hud") as Hud).visible, "visible %s" % (map.get_node("Hud") as Hud).visible)
	for row in screen._cap_rows:
		row.visible = true
	screen._fit_scroll()
	await _frames(4)
	var high: float = screen.get_viewport().get_visible_rect().size.y
	var top: float = screen._title.get_global_rect().position.y
	var bottom: float = screen._begin.get_global_rect().end.y
	_check("With every row it can have, how the run went and the button to go on are both on the screen",
			screen._scroll.get_v_scroll_bar().max_value > screen._scroll.size.y and top >= 0.0 and bottom <= high,
			"rows %.0f px in %.0f, title from %.0f, button to %.0f of %.0f" % [screen._scroll.get_v_scroll_bar().max_value, screen._scroll.size.y, top, bottom, high])
	root.size = window


# --- Taln on a lane -------------------------------------------------------------

func _check_aggro() -> void:
	await _fresh(LANE_FLOOR)
	var ash: SwarmType = load(ASH_WALKER)
	# North-east of Taln, inside the aggro radius; the Well is south.
	var slot: int = swarm.spawn(ash, LANE_FLOOR + Vector3(3.0, 0.0, -3.0), 1.0, 1.0)
	var hp: float = taln.health.current
	await _seconds(2.0)
	var hit: bool = taln.health.current < hp
	_check("A walker within %.0f m of Taln on the lane floor turns on him" % tuning.aggro_radius, hit,
			"Health %.0f of %.0f" % [taln.health.current, hp])
	await _fresh(HIGH)
	# On the lane beside the high ground he stands on, as near as the first one was.
	slot = swarm.spawn(ash, Vector3(13.0, 0.0, HIGH.z), 1.0, 1.0)
	var from: Vector3 = swarm.get_enemy_position(slot)
	hp = taln.health.current
	await _seconds(2.0)
	var to: Vector3 = swarm.get_enemy_position(slot)
	_check("On the high ground he draws nothing: a walker %.0f m off walks on toward the Well" % Vector2(from.x - HIGH.x, from.z - HIGH.z).length(),
			swarm.is_enemy_alive(slot) and to.z > from.z + 4.0 and is_equal_approx(taln.health.current, hp),
			"walker z %.1f to %.1f" % [from.z, to.z])


# --- outposts and guards ----------------------------------------------------------

## The lane's tuning with guards that hurt nothing.
func _harmless() -> LaneTuning:
	var out: LaneTuning = tuning.duplicate()
	out.guard_damage_ally = 0.0
	out.guard_damage_taln = 0.0
	return out


## A Notice's pack finds its place wherever on the lane he stands (spec v1.48).
func _check_pack_place() -> void:
	await _fresh(LANE_FLOOR)
	map._spawner.frozen = true
	var spawner: SpawnDirector = map._spawner
	var hunter: SwarmType = map.get_node("Taln").toauma.tuning.notice_hunter_type
	var lane: Region = map.regions[0]
	var asked: int = 0
	var missed: int = 0
	var wrong: int = 0
	for z: float in [0.0, 0.15, 0.3, 0.5, 0.7, 0.85, 1.0]:
		_put(Vector3(lane.site.global_position.x, 0.0, lerpf(map.well_position.z + 6.0, lane.site.global_position.z + 6.0, z)))
		await _ticks(2)
		for k in 20:
			asked += 1
			var slots: Array[int] = spawner.spawn_pack(hunter, 1)
			missed += 1 if slots.is_empty() else 0
			for slot in slots:
				var at: Vector3 = swarm.get_enemy_position(slot)
				wrong += 1 if map.region_at(at) != lane or spawner.ground.is_blocked_at(at.x, at.z) else 0
			swarm.clear_all()
	_check("A Notice's hunters find a place to come from anywhere on the lane", missed == 0 and wrong == 0,
			"%d asked, %d found none, %d stood wrong" % [asked, missed, wrong])


func _check_outposts() -> void:
	await _fresh()
	map.wave_left = 100000.0
	var lane: Region = map.regions[0]
	var posts: Array = map.outposts[lane]
	var clear: bool = posts.size() == 2
	for post: LaneOutpost in posts:
		clear = clear and post.is_standing() and not post.open and not ground.is_blocked_at(post.global_position.x, post.global_position.z)
	_check("Two outposts stand on the lane before the breaker, whole and shut, the one nearer the Well in front",
			clear and map.front_outpost(lane) == posts[0] and posts[0].global_position.z > posts[1].global_position.z
			and not map.is_open(lane), "outposts %d" % posts.size())
	var near: LaneOutpost = posts[0]
	var far: LaneOutpost = posts[1]
	_put(lane.site.global_position)
	await _seconds(2.0)
	var held: float = map.hold_left[lane]
	taln.loadout.breaks.open(lane.site.global_position, 4.0)
	swarm.spawn(load(ASH_WALKER), lane.site.global_position + Vector3(1.0, 0.0, 0.0), 1.0, 1.0)
	swarm.apply_damage_in_radius(lane.site.global_position, 4.0, 1000.0, Damage.Type.KINETIC)
	await _seconds(1.0)
	_check("While they stand the breaker can't be worn, by holding or by a kit break", is_equal_approx(held, tuning.breaker_hold_seconds)
			and is_equal_approx(map.hold_left[lane], held) and map.state != BraizeSlice.State.SIEGE, "hold %.1f" % map.hold_left[lane])
	_put(HIGH)
	_check("Shut, a landing in its ring wears nothing", near.land(near.global_position, tuning.outpost_land_full_speed) == 0.0
			and is_equal_approx(near.hp, tuning.outpost_hp), "Health %.0f" % near.hp)
	near.guard.tuning = _harmless()
	var ours: Array[AllyConstruct] = _stand_allies(near.global_position + Vector3(0.0, 0.0, 2.0))
	var before: float = near.hp
	await _seconds(3.0)
	var worn: float = before - near.hp
	_check("Constructs in its ring open it and each wears it %.2f a second; the one behind stays shut" % tuning.outpost_ally_wear,
			near.open and not far.open and absf(worn - 3.0 * ours.size() * tuning.outpost_ally_wear) < 0.1, "%d constructs wore %.2f in 3 s" % [ours.size(), worn])
	var text: String = await _lines()
	_check("The HUD says to land on it", text.contains(UiText.OUTPOST_OPEN), text.replace("\n", " | "))
	# A real Heave onto it.
	_put(near.global_position + Vector3(0.0, 0.0, 8.0))
	await _ticks(5)
	var done: Array[float] = []
	near.worked.connect(func(_o: LaneOutpost, amount: float) -> void: done.append(amount))
	taln.loadout.camera_rig.set_cursor_world(near.global_position)
	_heave().try_cast()
	for i in 300:
		await physics_frame
		if not done.is_empty():
			break
	_check("Open, a plain Heave onto it wears it by its fall", done.size() == 1 and done[0] > 0.4 * tuning.outpost_land_wear
			and done[0] < tuning.outpost_land_wear, "wore %s" % [done])
	var again: float = near.land(near.global_position, tuning.outpost_land_full_speed)
	text = await _lines()
	_check("While it rests from a landing the HUD and its name say how long, not to land on it",
			text.contains(UiText.OUTPOST_RESTS % ceili(near.rest_left)) and not text.contains(UiText.OUTPOST_OPEN)
			and SetupLabels.outpost_text(near, near).contains(UiText.OUTPOST_RESTS % ceili(near.rest_left)), text.replace("\n", " | "))
	near.rest_left = 0.0
	var whole: float = near.land(near.global_position, tuning.outpost_land_full_speed)
	near.rest_left = 0.0
	var edge: float = near.land(near.global_position + Vector3(tuning.outpost_radius - 0.01, 0.0, 0.0), tuning.outpost_land_full_speed)
	near.rest_left = 0.0
	var out: float = near.land(near.global_position + Vector3(tuning.outpost_radius + 0.1, 0.0, 0.0), tuning.outpost_land_full_speed)
	_check("Then it rests %.0f s; a full fall on the middle wears %.0f, at the edge %.2f of that, outside nothing" % [tuning.outpost_land_rest, tuning.outpost_land_wear, tuning.outpost_land_edge_share],
			again == 0.0 and is_equal_approx(whole, tuning.outpost_land_wear) and absf(edge - whole * tuning.outpost_land_edge_share) < 0.1 and out == 0.0,
			"again %.1f, middle %.1f, edge %.1f, outside %.1f" % [again, whole, edge, out])
	var fallen: Array[StringName] = []
	map.outpost_fell.connect(func(post: LaneOutpost) -> void: fallen.append(post.name))
	var income: float = taln.investiture.current
	near._wear(near.hp)
	_check("At 0 it falls and pays, the next is in front, and the constructs march on to it", fallen == [&"OutpostNear"]
			and map.front_outpost(lane) == far and taln.investiture.current > income and not ours.is_empty()
			and far.is_inside(ours[0].waypoints[-1]) and not ours[0].arrived() and cycle.outcome == Cycle.Outcome.NONE,
			"fallen %s, Investiture %.1f to %.1f" % [fallen, income, taln.investiture.current])
	far._wear(far.hp)
	_check("With both down the breaker can be worn", map.is_open(lane) and lane.site.is_inside(ours[0].waypoints[-1]),
			"open %s" % map.is_open(lane))
	map.reset_for_cycle()
	await _ticks(2)
	_check("A new cycle stands them again", map.front_outpost(lane) == near and is_equal_approx(near.hp, tuning.outpost_hp)
			and is_equal_approx(far.hp, tuning.outpost_hp), "Health %.0f, %.0f" % [near.hp, far.hp])


func _check_guards() -> void:
	await _fresh()
	map.wave_left = 100000.0
	var near: LaneOutpost = map.front_outpost(map.regions[0])
	var spot: Vector3 = near.global_position + Vector3(0.0, 0.0, 4.0)
	var beat: float = tuning.guard_interval + tuning.guard_windup + 0.1
	_put(spot)
	await _seconds(tuning.guard_interval + 0.1)
	var marked: bool = near.guard.is_marking() and is_equal_approx(taln.health.current, taln.tuning.max_health)
	var shown: bool = near.guard._line.visible and near.guard._fill.visible and near.on_taln \
			and SetupLabels.outpost_text(near, near).contains(UiText.OUTPOST_ON_TALN)
	await _seconds(tuning.guard_windup)
	var plate: TalnPlate = map.get_node("TalnPlate")
	var hit: String = plate._rows[0].text if plate._rows[0].visible else ""
	_check("While it marks, a line runs from it to the filling mark and its name says it strikes him; the hit names it",
			shown and not near.guard._line.visible and hit.begins_with(UiText.FOES[LaneMap.BY_OUTPOST])
			and map.struck_by.has(LaneMap.BY_OUTPOST), "shown %s, beside him '%s'" % [shown, hit])
	_check("Taln alone by an outpost is marked, then struck where the mark was", marked and taln.health.current < taln.tuning.max_health,
			"marked %s, Health %.0f" % [marked, taln.health.current])
	await _fresh()
	map.wave_left = 100000.0
	near = map.front_outpost(map.regions[0])
	_put(spot)
	await _seconds(tuning.guard_interval + 0.1)
	_put(spot + Vector3(tuning.guard_burst_radius + 1.0, 0.0, 0.0))
	await _seconds(tuning.guard_windup)
	_check("Stepping out of the mark in its %.1f s is safe" % tuning.guard_windup, is_equal_approx(taln.health.current, taln.tuning.max_health),
			"Health %.0f" % taln.health.current)
	# What did it is told once he stands up from a Return.
	map._on_struck(100.0, LaneMap.BY_OUTPOST)
	map._on_struck(12.0, LaneMap.BY_SWARM)
	var told: Array[Dictionary] = []
	map.taln_stood_up.connect(func(by: Dictionary[StringName, float]) -> void: told.append(by))
	taln.health.damage(100000.0, Damage.Type.KINETIC)
	for i in 1200:
		await physics_frame
		if not told.is_empty():
			break
	_check("Standing up from a Return, the HUD says what struck him, most first, and the count starts again",
			told.size() == 1 and (map.get_node("Hud").get("_notice") as Label).text == UiText.STRUCK_DOWN % "Fortress 100, Swarm 12"
			and map.struck_by.is_empty(), "notice '%s'" % (map.get_node("Hud").get("_notice") as Label).text)
	_put(spot + Vector3(tuning.guard_burst_radius + 1.0, 0.0, 0.0))
	await _ticks(3)
	# Sent up the lane, they hold apart in the ring.
	map._send_allies(map.regions[0])
	var line: Array[AllyConstruct] = map.allies(map.regions[0])
	near.guard.tuning = _harmless()
	for ally in line:
		ally._next = 2
		ally.global_position = ally.waypoints[1]
	await _seconds(3.0)
	var most: int = 0
	for ally in line:
		var together: int = 0
		for other in line:
			together += 1 if LaneGuard._gap(ally.global_position, other.global_position) <= tuning.guard_burst_radius else 0
		most = maxi(most, together)
	var inside: bool = line.all(func(a: AllyConstruct) -> bool: return a.arrived() and near.is_inside(a.global_position))
	_check("Constructs hold apart in the ring: one strike hits one of them", inside and line.size() == tuning.ally_wave_size
			and most == 1, "%d of %d within one strike" % [most, line.size()])
	for ally in line:
		ally.crumble(false)
	await _ticks(2)
	# Late in a run the groups are big: they walk in ranks, clear of the walls.
	map.wave_index = 20
	map._send_allies(map.regions[0])
	line = map.allies(map.regions[0])
	await _seconds(12.0)
	var ranks: int = ceili(float(line.size()) / tuning.ally_abreast)
	var behind: int = line.filter(func(a: AllyConstruct) -> bool:
		return map.well_position.z - a.global_position.z < tuning.ally_muster_ahead + 9.0 * tuning.ally_speed).size()
	_check("A group of %d walks in %d ranks and none sticks at the lane's walls" % [line.size(), ranks],
			line.size() == tuning.ally_wave_size + floori(tuning.ally_wave_growth * 20) and ranks > 1 and behind == 0, "%d left behind" % behind)
	map.wave_index = 0
	for ally in line:
		ally.crumble(false)
	await _ticks(2)
	near.guard.tuning = tuning
	taln.health.refill()
	var ours: Array[AllyConstruct] = _stand_allies(near.global_position + Vector3(0.0, 0.0, -2.0))
	near.guard.rest()
	await _seconds(beat)
	_check("With constructs there it strikes them and not him", is_equal_approx(taln.health.current, taln.tuning.max_health)
			and ours[0].hp < tuning.ally_hp, "Taln %.0f, construct %.0f of %.0f" % [taln.health.current, ours[0].hp, tuning.ally_hp])
	await _fresh()
	map.wave_left = 100000.0
	var site: Vector3 = map.regions[0].site.global_position
	_put(site)
	await _seconds(beat)
	var hurt: bool = taln.health.current < taln.tuning.max_health
	taln.health.refill()
	_put(Vector3(HIGH.x - 9.0, HIGH.y, site.z))
	await _seconds(beat * 2.0)
	_check("The breaker strikes the same way, and neither reaches him on the high ground", hurt
			and is_equal_approx(taln.health.current, taln.tuning.max_health), "hurt at the site %s, Health above %.0f" % [hurt, taln.health.current])


# --- breakers -------------------------------------------------------------------

func _check_breakers() -> void:
	await _fresh()
	map.wave_left = 100000.0  # No wave while he holds.
	_fell_outposts()
	var lane: Region = map.regions[0]
	var income: float = taln.investiture.current
	_put(lane.site.global_position)
	await _seconds(5.0)
	var says: String = await _lines()
	var after_five: float = map.hold_left[lane]
	_check("Standing in the breaker's site wears it down a second a second, and the HUD says so",
			absf(after_five - (tuning.breaker_hold_seconds - 5.0)) < 0.2 and map.state == BraizeSlice.State.SIEGE
			and lane.site.state == BreakerSite.State.SIEGE
			and says.contains("holding"),
			"hold left %.1f of %.0f" % [after_five, tuning.breaker_hold_seconds])
	_put(HIGH)
	await _seconds(2.0)
	_check("Leaving stops the wear and keeps what was done", is_equal_approx(map.hold_left[lane], after_five)
			and lane.site.state == BreakerSite.State.WAITING, "hold left %.1f" % map.hold_left[lane])
	var fallen: Array[StringName] = []
	map.breaker_fell.connect(func(fell: Region) -> void: fallen.append(fell.id))
	map.hold_left[lane] = 0.5
	_put(lane.site.global_position)
	await _seconds(1.0)
	_check("At 0 the breaker falls and pays its income; with every breaker fallen the cycle ends Held",
			fallen == [&"the_run"] and map.is_fallen(lane) and lane.site.state == BreakerSite.State.FALLEN
			and taln.investiture.current > income and cycle.outcome == Cycle.Outcome.HELD,
			"fallen %s, Investiture %.0f to %.0f, outcome %d" % [fallen, income, taln.investiture.current, cycle.outcome])


func _check_break_cut() -> void:
	await _fresh()
	map.wave_left = 100000.0
	_fell_outposts()
	var lane: Region = map.regions[0]
	var site: Vector3 = lane.site.global_position
	var ash: SwarmType = load(ASH_WALKER)
	for k in 6:
		var a: float = k * TAU / 6.0
		swarm.spawn(ash, site + Vector3(cos(a), 0.0, sin(a)) * 1.5, 1.0, 1.0)
	swarm.set_frozen(true)
	var before: float = map.hold_left[lane]
	# A kit break over the site, as a landing opens it; then its kills.
	taln.loadout.breaks.open(site, 4.0)
	var hits: int = swarm.apply_damage_in_radius(site, 4.0, 1000.0, Damage.Type.KINETIC)
	swarm.set_frozen(false)
	await _seconds(1.0)
	var cut_by: float = before - map.hold_left[lane]
	_check("A kit break inside the breaker's site wears it by %.1f s a kill" % tuning.break_cut_per_kill,
			hits == 6 and absf(cut_by - 6.0 * tuning.break_cut_per_kill) < 0.01, "kills %d, hold cut %.2f s" % [hits, cut_by])
	swarm.clear_all()
	before = map.hold_left[lane]
	taln.loadout.breaks.open(LANE_FLOOR, 4.0)
	for k in 6:
		swarm.spawn(ash, LANE_FLOOR + Vector3(cos(k * 1.0), 0.0, sin(k * 1.0)) * 1.5, 1.0, 1.0)
	swarm.apply_damage_in_radius(LANE_FLOOR, 4.0, 1000.0, Damage.Type.KINETIC)
	await _seconds(1.0)
	_check("A break anywhere else wears nothing", is_equal_approx(map.hold_left[lane], before), "hold %.1f" % map.hold_left[lane])


# --- the charged shot -----------------------------------------------------------

func _check_charged_shot() -> void:
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	# The lane map has no fog of its own since v1.28; the wide view still thins a map's that has.
	taln.loadout.camera_rig.get_world_3d().environment.fog_density = 0.02
	var heave: Heave = _heave()
	var reach: float = heave.reach()
	_check("On the lane map Heave charges at %.0f m/s" % tuning.heave_charge_rate,
			heave.charges() and is_equal_approx(heave.charge_rate, tuning.heave_charge_rate), "charge_rate %.1f" % heave.charge_rate)
	var short: Dictionary = await _charged_throw(0.3)
	var short_want: float = Heave.AIM.min_reach + 0.3 * tuning.heave_charge_rate + 0.5 * tuning.heave_charge_accel * 0.3 * 0.3
	var short_flown: float = Vector2(short.at.x - short.start.x, short.at.z - short.start.z).length()
	_check("Held, there is no aim view: the landing runs out from %.0f m along the cursor's line" % Heave.AIM.min_reach,
			short.aiming and not short.view and absf(short.reach - short_want) < 0.6, "aiming %s, view %s, reach %.2f (want %.2f)" % [short.aiming, short.view, short.reach, short_want])
	_check("Released, he lands where the ring was", short.landed and absf(short_flown - short.reach) < 0.8 and short.at.z < short.start.z,
			"flew %.2f m, reach %.2f" % [short_flown, short.reach])
	await _seconds(heave.cooldown_left + 0.3)
	_put(LANE_FLOOR)
	await _ticks(3)
	var strain: float = taln.toauma.strain
	var long: Dictionary = await _charged_throw(5.0)
	var long_flown: float = Vector2(long.at.x - long.start.x, long.at.z - long.start.z).length()
	# The far shot (spec v1.22): held long it crosses the map and stops at its edge.
	var edge: float = absf(map.map_bounds().position.y + Heave.BOUNDS_INSET - long.start.z)
	_check("Held long, the charge runs far past the overcharge's reach (%.1f m) to the map's edge (%.1f m), and the throw is the overcharge" % [heave.max_reach(), edge],
			is_equal_approx(heave.charge_limit(), tuning.heave_charge_max_reach) and absf(long.reach - edge) < 0.01
			and long.reach > heave.max_reach() * 2.0 and absf(long_flown - long.reach) < 1.5 and taln.toauma.strain > strain,
			"limit %.0f, reach %.2f, flew %.2f, Strain +%.2f" % [heave.charge_limit(), long.reach, long_flown, taln.toauma.strain - strain])
	var bounds: Rect2 = map.map_bounds()
	var window: Vector2 = root.get_visible_rect().size
	var rig_now: CameraRig = taln.loadout.camera_rig
	var fits: bool = not rig_now.orthographic or (long.size >= bounds.size.x / (window.x / window.y) and long.size >= bounds.size.y * sin(deg_to_rad(-rig_now.tuning.wide_pitch_deg)))
	_check("While it charges the camera pulls out to the whole map (%.0f x %.0f m)" % [bounds.size.x, bounds.size.y],
			long.wide and long.wide_weight > 0.99 and fits and short.wide,
			"wide %s, weight %.2f, view height %.1f m, orthographic %s" % [long.wide, long.wide_weight, long.size, rig_now.orthographic])
	await _seconds(3.0)
	var hud: Hud = map.get_node("Hud")
	_check("The field panel and the Surge rows leave the whole map clear, and come back after",
			long.panels <= hud.wide_view_panels + 0.02 and minf(hud._wave_panel.modulate.a, hud._abilities_panel.modulate.a) > 0.8,
			"%.2f in the wide view, %.2f after" % [long.panels, hud._wave_panel.modulate.a])
	_check("There the Well and the breaker are named on screen, and nowhere else", long.ends == [UiText.MAP_WELL % ceili(map.heart.hp), UiText.MAP_BREAKER]
			and not map.get_node("SetupLabels")._well_label.visible, str(long.ends))
	var fog: float = rig_now.get_world_3d().environment.fog_density
	_check("The fog thins with it, and comes back after", long.fog < fog * 0.3 and is_equal_approx(fog, 0.02),
			"%.4f in the wide view, %.4f after" % [long.fog, fog])
	_check("Landed, the camera comes back to Taln", not rig_now.wide_view and rig_now.wide_weight() < 0.2
			and rig_now.global_position.distance_to(rig_now._focus_point()) < 3.0,
			"wide %s, weight %.2f" % [rig_now.wide_view, rig_now.wide_weight()])
	var stood: Vector3 = taln.global_position
	_put(LANE_FLOOR)
	await _seconds(1.5)
	var ahead: Vector3 = rig_now.global_position - taln.global_position
	var low: float = rig_now.view_camera().unproject_position(taln.global_position).y / root.get_visible_rect().size.y
	_check("Otherwise it looks %.1f m up the lane past him, and he stays over the bottom panels" % tuning.look_ahead, tuning.look_ahead > 0.0
			and absf(ahead.z + tuning.look_ahead) < 0.2 and absf(ahead.x) < 0.2 and low > 0.55 and low < 0.75,
			"%.2f m ahead, at %.2f of the screen's height" % [-ahead.z, low])
	_put(Vector3(0.0, 0.0, map.map_bounds().position.y + 0.6))
	await _seconds(1.5)
	var screen: Vector2 = root.get_visible_rect().size
	var camera: Camera3D = rig_now.view_camera()
	var top: Vector3 = camera.project_ray_origin(Vector2(screen.x * 0.5, 0.0))
	var down: Vector3 = camera.project_ray_normal(Vector2(screen.x * 0.5, 0.0))
	var past: float = map.map_bounds().position.y - (top + down * (top.y / -down.y)).z
	var he: float = camera.unproject_position(taln.global_position).y / screen.y
	var site_at: float = camera.unproject_position(map.regions[0].site.global_position).y / screen.y
	_check("At the map's end the camera stops: no more than %.1f m of nothing over him, and the breaker in view" % tuning.view_past_edge,
			tuning.view_keeps_to_map and past <= tuning.view_past_edge + 0.3 and he > 0.2 and he < 0.5 and site_at > he and site_at < 0.9,
			"%.1f m past the edge, he stands at %.2f of the screen's height, the breaker at %.2f" % [past, he, site_at])
	_put(stood)
	await _seconds(1.0)
	_check("A far shot's arc stops rising at %.0f m" % tuning.heave_charge_apex_cap,
			long.speed <= sqrt(2.0 * taln.tuning.gravity * tuning.heave_charge_apex_cap) + 0.5,
			"fell at %.1f m/s (cap %.1f)" % [long.speed, sqrt(2.0 * taln.tuning.gravity * tuning.heave_charge_apex_cap)])
	var short_strike: Vector2 = _impact().strike_for(short.speed)
	var long_strike: Vector2 = _impact().strike_for(long.speed)
	_check("More power is a harder landing and a wider strike", long.speed > short.speed + 3.0 and long_strike.y > short_strike.y
			and long_strike.x > short_strike.x, "fall %.1f against %.1f m/s, strike %.1f against %.1f m" % [long.speed, short.speed, long_strike.y, short_strike.y])
	# The lie: the same shot from the high ground down onto the lane lands harder.
	await _seconds(heave.cooldown_left + 0.3)
	_put(LANE_FLOOR)
	await _ticks(3)
	var flat: Dictionary = await _charged_throw(0.6, -6.0)
	await _seconds(heave.cooldown_left + 0.3)
	_put(Vector3(16.0, 2.0, -10.0))
	await _ticks(5)
	var rig: CameraRig = taln.loadout.camera_rig
	rig.set_cursor_world(Vector3(5.0, 0.0, -10.0))
	var high: Dictionary = {"landed": false, "speed": 0.0}
	var on_landed := func(speed: float, _at: Vector3) -> void:
		if not high.landed:
			high.landed = true
			high.speed = speed
	_press(&"surge_2", true)
	for i in 600:
		await process_frame
		if heave.is_aiming():
			break
	await _seconds(0.6)
	rig.set_cursor_world(Vector3(5.0, 0.0, -10.0))
	await process_frame
	taln.landed.connect(on_landed)
	_press(&"surge_2", false)
	for i in 600:
		await physics_frame
		if high.landed:
			break
	_check("From the high ground the same shot lands harder", high.landed and high.speed > flat.speed + 0.5,
			"fall %.1f against %.1f m/s" % [high.speed, flat.speed])


# --- the landing's weight ---------------------------------------------------------

## Taln's Health over his head while he is hurt, and what struck him beside it (spec v1.35).
func _check_plate() -> void:
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	var plate: TalnPlate = map.get_node("TalnPlate")
	var hud: Hud = map.get_node("Hud")
	await _frames(2)
	var whole: bool = plate._box.visible
	taln.health.damage(60.0, Damage.Type.KINETIC, true)
	# The goal, said as the run began, is still up (spec v1.41).
	(map.get_node("Hud") as Hud)._notice_left = 0.0
	map._on_struck(18.0, LaneMap.BY_OUTPOST)
	map._on_struck(6.0, LaneMap.BY_SWARM)
	map._on_struck(6.0, LaneMap.BY_SWARM)
	await _frames(2)
	var rows: Array = plate._rows.map(func(r: Label) -> String: return r.text if r.visible else "")
	var bar: float = plate._fill.size.x / TalnPlate.BAR.x
	var over: Vector2 = plate._box.position - (map.get_node("CameraRig") as CameraRig).view_camera().unproject_position(taln.global_position)
	_check("Unhurt, nothing is over him; hurt, his Health is, with what struck him beside it", not whole and plate._box.visible
			and is_equal_approx(bar, TalnPlate.share(taln)) and rows == [UiText.BLOW % ["Swarm", 12], UiText.BLOW % ["Fortress", 18]] and over.y < 0.0
			and absf(over.x + TalnPlate.BAR.x * 0.5) < 4.0, "whole %s, bar %.2f of %.2f, %s, at %s" % [whole, bar, TalnPlate.share(taln), rows, over])
	_check("A strike is told in one place: not in a line under the lane too", hud._notice_left <= 0.0, "'%s' %.1f s" % [hud._notice.text, hud._notice_left])
	await _seconds(plate.blow_time + 0.2)
	var gone: bool = plate.blows.is_empty() and not plate._rows[0].visible
	var calm: bool = not plate.is_low(taln)
	taln.health.damage(taln.health.current - taln.tuning.max_health * 0.2, Damage.Type.KINETIC, true)
	var colors: Dictionary[Color, bool] = {}
	for i in 60:
		await process_frame
		colors[plate._fill.color] = true
	_check("The words go after a moment, and under a third of his Health the bar blinks", gone and calm and plate.is_low(taln)
			and colors.size() == 2, "gone %s, calm before %s, low %s, %d colours" % [gone, calm, plate.is_low(taln), colors.size()])
	_press(&"surge_2", true)
	await _seconds(Toauma.LOOP.overcharge_hold + 1.5)
	var wide: bool = plate._box.visible
	_heave().cancel_aim()
	taln.loadout._aiming.clear()
	_press(&"surge_2", false)
	await _seconds(1.0)
	var back: bool = plate._box.visible
	taln.health.damage(100000.0, Damage.Type.KINETIC, true)
	await _frames(3)
	_check("It is out of the way in the whole-map view and while he is down", not wide and back and not plate._box.visible,
			"whole map %s, after it %s, down %s" % [wide, back, plate._box.visible])
	await _until_up()


func _until_up() -> void:
	var sequence: ReturnSequence = map.get_node("ReturnSequence")
	for i in 900:
		if not sequence.active:
			return
		await process_frame


## Letting go of a held Surge where the Loadout can't hear it: under a menu that
## pauses the game, or while he is down (spec v1.34).
func _check_let_go() -> void:
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	var rig: CameraRig = taln.loadout.camera_rig
	rig.set_cursor_world(LANE_FLOOR + Vector3(0.0, 0.0, -6.0))
	var kept: Array[bool] = await _hold_through_pause(&"surge_2", false)
	var went: Array[bool] = await _hold_through_pause(&"surge_2", true)
	_check("A throw charged into a menu goes on if the button is still down, and is dropped if it was let go",
			kept[0] and kept[1] and went[0] and not went[1] and not rig.wide_view and not taln.airborne,
			"held: %s, let go: %s, whole map %s" % [kept, went, rig.wide_view])
	var strain: float = taln.toauma.strain
	var cairn: SurgeBehavior = taln.loadout.get_surge_behavior(0)
	_press(&"surge_1", true)
	await _frames(1)
	paused = true
	_press(&"surge_1", false)
	await _frames(3)
	paused = false
	await _seconds(Toauma.LOOP.overcharge_hold + 0.3)
	_check("A Surge pressed into a menu and let go there isn't cast after it", cairn.is_ready() and is_equal_approx(taln.toauma.strain, strain),
			"cooldown %.1f s, Strain +%.2f" % [cairn.cooldown_left, taln.toauma.strain - strain])
	_press(&"surge_2", true)
	await _seconds(Toauma.LOOP.overcharge_hold + 0.3)
	var charging: bool = _heave().is_aiming()
	taln.health.damage(100000.0, Damage.Type.KINETIC)
	await _seconds(0.5)
	var down: bool = _heave().is_aiming() or rig.wide_view
	_press(&"surge_2", false)
	await _until_up()
	await _seconds(0.5)
	_check("Struck down while charging, the throw is dropped with him", charging and not down and not _heave().is_aiming()
			and not rig.wide_view and not taln.airborne, "charging %s, still while down %s, after %s" % [charging, down, _heave().is_aiming()])


## Holds action into its aim, pauses as a menu does, lets go there or after,
## and gives [aiming before the pause, aiming after it].
func _hold_through_pause(action: StringName, let_go: bool) -> Array[bool]:
	_press(action, true)
	await _seconds(Toauma.LOOP.overcharge_hold + 0.3)
	var before: bool = _heave().is_aiming()
	paused = true
	await _frames(2)
	if let_go:
		_press(action, false)
	await _frames(2)
	paused = false
	await _frames(3)
	var after: bool = _heave().is_aiming()
	_heave().cancel_aim()
	taln.loadout._aiming.clear()
	if not let_go:
		_press(action, false)
	await _frames(2)
	return [before, after]


func _check_landing_weight() -> void:
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	var weight: LandingWeight = map.get_node("LandingWeight")
	var ash: SwarmType = load(ASH_WALKER)
	var land_at: Vector3 = LANE_FLOOR + Vector3(0.0, 0.0, -8.0)
	var count: int = tuning.hit_stop_min_hits + 4
	for k in count:
		var r: float = 2.0 * sqrt((k + 0.5) / count)
		var a: float = k * 2.39996
		swarm.spawn(ash, land_at + Vector3(cos(a) * r, 0.0, sin(a) * r), 1.0, 1.0)
	swarm.set_frozen(true)
	var rig: CameraRig = taln.loadout.camera_rig
	rig.set_cursor_world(land_at)
	var landed: Array[float] = []
	var slowest: Array[float] = [1.0]
	taln.landed.connect(func(speed: float, _at: Vector3) -> void: landed.append(speed))
	_heave().try_cast()
	for i in 400:
		await physics_frame
		slowest[0] = minf(slowest[0], Engine.time_scale)
		if not landed.is_empty():
			break
	slowest[0] = minf(slowest[0], Engine.time_scale)
	var label: Label = weight.get("_label")
	var shown: bool = weight.count_left > 0.0 and label.text == UiText.LANDING_COUNT % weight.last_hits
	_check("A landing on %d walkers leaves a crater, shows its count and holds the world" % count,
			weight.last_hits == count and weight.crater_count() == 1 and shown and weight.hit_stops == 1
			and is_equal_approx(slowest[0], tuning.hit_stop_scale),
			"hits %d, craters %d, count '%s', hit-stops %d, time scale %.2f" % [weight.last_hits, weight.crater_count(), label.text, weight.hit_stops, slowest[0]])
	var window: Vector2i = root.size
	root.size = Vector2i(1280, 720)  # Headless opens a window 64 px high.
	# The signal comes before the frame's own work: the count is placed in the first, looked at in the second.
	await process_frame
	await process_frame
	var under: Vector2 = label.position + Vector2(label.size.x * 0.5, 0.0) - rig.view_camera().unproject_position(weight.count_at)
	_check("The count stands under the landing", weight.count_at.distance_to(land_at) < 1.0 and absf(under.x) < 1.0
			and absf(under.y - LandingWeight.COUNT_UNDER) < 1.0,
			"landed %.1f m off the mark, count at %s from it" % [weight.count_at.distance_to(land_at), under])
	# He walks up the lane and the landing goes down the screen, under the HUD.
	var panels: Hud = map.get_node("Hud")
	weight.count_at = rig.view_camera().project_position(Vector2(640.0, 640.0), 30.0)
	await process_frame
	await process_frame
	var hidden: Array = panels.covers().filter(func(panel: Rect2) -> bool: return panel.intersects(Rect2(label.position, label.size)))
	_check("With the landing under a panel of the HUD, the count stands above it", weight.count_left > 0.0 and not panels.covers().is_empty()
			and hidden.is_empty() and label.position.y > 360.0, "count at %s, %d panels, %d over it" % [label.position, panels.covers().size(), hidden.size()])
	root.size = window
	swarm.set_frozen(false)
	for i in 120:
		await process_frame
	_check("The world runs again after the hold", is_equal_approx(Engine.time_scale, 1.0), "time scale %.2f" % Engine.time_scale)
	await _seconds(tuning.crater_seconds + 0.5)
	_check("The crater fades in %.0f s and the count goes" % tuning.crater_seconds, weight.crater_count() == 0 and weight.count_left == 0.0,
			"craters %d, count left %.1f" % [weight.crater_count(), weight.count_left])


# --- the setups -------------------------------------------------------------------

func _spot(kind: SetupSpot.Kind) -> SetupSpot:
	for spot in map.spots:
		if spot.kind == kind:
			return spot
	return null


## Raises spot to level, as landings would.
func _raise(spot: SetupSpot, level: int) -> void:
	while spot.level < level:
		spot.rest_left = 0.0
		spot.land(spot.global_position, spot.tuning.full_speed)


func _check_setups() -> void:
	await _fresh()
	map.wave_left = 100000.0
	var kinds: Dictionary[int, int] = {}
	var clear: bool = true
	for spot in map.spots:
		kinds[spot.kind] = kinds.get(spot.kind, 0) + 1
		clear = clear and spot.level == 0 and not ground.is_blocked_at(spot.global_position.x, spot.global_position.z)
		var stands: Vector3 = spot.global_position + spot.stands_at
		clear = clear and not ground.is_blocked_at(stands.x, stands.z)
	_check("Six setup spots stand bare on the lane's floor, two of each setup", map.spots.size() == 6 and clear
			and kinds == {0: 2, 1: 2, 2: 2}, "spots %d, kinds %s" % [map.spots.size(), kinds])
	var tower: SetupSpot = _spot(SetupSpot.Kind.TOWER)
	var t: SetupTuning = tower.tuning
	tower.wanted = false
	var told: Array[String] = [SetupLabels.text_for(tower, true), SetupLabels.text_for(tower)]
	tower.wanted = true
	told.append(SetupLabels.text_for(tower))
	tower.wanted = false
	_check("A bare spot says to land on it until a setup stands, and after that when the next wave calls for it",
			told == ([UiText.SETUP_LAND % "Tower", "Tower", UiText.SETUP_LAND % "Tower"] as Array[String]), str(told))
	tower.level = 1
	tower.work = t.level_work[1] * 0.4
	var standing: String = SetupLabels.text_for(tower)
	tower.level = 0
	tower.work = 0.0
	tower.work = t.level_work[0] * 0.74
	var begun: String = SetupLabels.text_for(tower)
	tower.work = 0.0
	_check("One begun says to land on it, and how far it is", begun == "Tower\nland here  74%", begun.replace("\n", " / "))
	_check("One that stands says its level, and on a line of its own what raises it and how far that is",
			standing.begins_with("Tower, level 1\nland here for level 2  40%"), standing.replace("\n", " / "))
	_check("Work falls off from the pin to the ring's edge and with a softer fall; outside it, none",
			is_equal_approx(t.work_for(0.0, t.full_speed), 1.0) and is_equal_approx(t.work_for(t.spot_radius, t.full_speed), t.edge_share)
			and t.work_for(0.0, t.full_speed * 0.5) < 0.51 and t.work_for(t.spot_radius + 0.1, t.full_speed) == 0.0
			and t.work_for(0.0, t.min_speed - 0.1) == 0.0, "edge %.2f, half speed %.2f" % [t.work_for(t.spot_radius, t.full_speed), t.work_for(0.0, t.full_speed * 0.5)])
	# A real Heave onto it: a tap from 8 m off.
	_put(tower.global_position + Vector3(0.0, 0.0, 8.0))
	await _ticks(5)
	taln.loadout.camera_rig.set_cursor_world(tower.global_position)
	var done: Array[float] = []
	tower.worked.connect(func(_s: SetupSpot, amount: float) -> void: done.append(amount))
	_heave().try_cast()
	for i in 300:
		await physics_frame
		if not done.is_empty():
			break
	_check("One plain Heave onto the pin raises the first level", done.size() == 1 and tower.level == 1
			and is_instance_valid(tower.standing) and tower.standing.kind == &"setup_tower",
			"work %s, level %d" % [done, tower.level])
	_check("The spot then rests %.0f s: landing again at once does nothing" % t.rest_seconds,
			tower.land(tower.global_position, t.full_speed) == 0.0, "rest left %.1f" % tower.rest_left)
	await _seconds(t.rest_seconds + 0.1)
	tower.standing.hp = tower.standing.max_hp * 0.2
	var before: float = tower.standing.hp
	tower.land(tower.global_position + Vector3(t.spot_radius, 0.0, 0.0), t.full_speed)
	_check("A landing on a hurt setup mends it", tower.level == 1 and tower.standing.hp > before,
			"Health %.0f to %.0f" % [before, tower.standing.hp])
	_raise(tower, 3)
	_check("More work raises it to level %d and no further" % t.max_level(), tower.is_maxed() and t.max_level() == 3
			and is_equal_approx(tower.standing.max_hp, t.tower_hp[2]) and map._structures.of_kind(&"setup_tower").size() == 1,
			"level %d, Health %.0f" % [tower.level, tower.standing.max_hp])
	await _frames(2)
	var labels: SetupLabels = map.get_node("SetupLabels")
	_check("Each spot is named on screen, with its level", labels._labels.size() == 6
			and labels._labels[tower].text.begins_with("Tower, level 3"), "'%s'" % labels._labels[tower].text)
	_check_names_clear(labels)
	taln.toauma.used.emit(false, Toauma.Effect.NONE)
	await _frames(2)
	var quiet: bool = not labels._felt_label.visible
	taln.toauma.used.emit(false, Toauma.Effect.MISFIRE)
	await _frames(2)
	var felt: String = labels._felt_label.text if labels._felt_label.visible else ""
	await _seconds(labels.felt_time + 0.1)
	_check("A throw Toa'uma turns says so over Taln, for %.0f s" % labels.felt_time, quiet and felt.contains("Misfire")
			and not labels._felt_label.visible, "'%s'" % felt)
	var broken: Array[bool] = []
	tower.broken.connect(func(_s: SetupSpot) -> void: broken.append(true))
	tower.standing.take_damage(100000.0)
	await _ticks(2)
	_check("Broken by the swarm, the spot is bare ground again", tower.level == 0 and tower.work == 0.0 and broken.size() == 1,
			"level %d" % tower.level)
	_raise(tower, 2)
	map.reset_for_cycle()
	await _ticks(2)
	_check("A new cycle clears the setups", tower.level == 0 and map._structures.of_kind(&"setup_tower").is_empty()
			and broken.size() == 1, "level %d" % tower.level)


## The names over the setup spots and the HUD's panels (spec v1.33).
func _check_names_clear(labels: SetupLabels) -> void:
	var view := Rect2(0.0, 0.0, 1280.0, 720.0)
	var panels: Array[Rect2] = [Rect2(340.0, 20.0, 600.0, 120.0), Rect2(20.0, 540.0, 380.0, 160.0)]
	var gap: float = SetupLabels.CLEAR
	var off: Vector2 = SetupLabels.clear_of(Rect2(600.0, 300.0, 80.0, 40.0), Vector2(640.0, 360.0), panels, view)
	var beside: Vector2 = SetupLabels.clear_of(Rect2(300.0, 90.0, 80.0, 40.0), Vector2(330.0, 180.0), panels, view)
	var over: Vector2 = SetupLabels.clear_of(Rect2(200.0, 560.0, 80.0, 40.0), Vector2(240.0, 710.0), panels, view)
	_check("A setup's name under a HUD panel moves the shortest way clear of it", off == Vector2.ZERO
			and beside.is_equal_approx(Vector2(-40.0 - gap, 0.0)) and over.is_equal_approx(Vector2(0.0, -60.0 - gap)),
			"untouched %s, beside %s, over %s" % [off, beside, over])
	var hidden: Vector2 = SetupLabels.clear_of(Rect2(600.0, 40.0, 80.0, 40.0), Vector2(640.0, 100.0), panels, view)
	var gone: Vector2 = SetupLabels.clear_of(Rect2(200.0, 660.0, 80.0, 40.0), Vector2(240.0, 780.0), panels, view)
	var far: Vector2 = SetupLabels.clear_of(Rect2(200.0, 600.0, 80.0, 40.0), Vector2(240.0, 710.0), panels, view)
	_check("With its ring under a panel or off the screen, or too far to move, it isn't shown", not hidden.is_finite()
			and not gone.is_finite() and not far.is_finite(), "%s, %s, %s" % [hidden, gone, far])
	_check("The lane map's names know the HUD", labels.hud != null and labels.hud.covers().size() >= 3,
			"%d panels" % (labels.hud.covers().size() if labels.hud else 0))


## Gold on the ground is where a landing counts; the enemy's colour is kept
## for what strikes (spec v1.37, Art Direction's signal rules 2 and 5).
func _check_where_to_land() -> void:
	await _fresh()
	map.wave_left = 100000.0
	var pal: Palette = SetupSpot.PALETTE
	var spot: SetupSpot = _spot(SetupSpot.Kind.WALL)
	var ground_says: Array[Color] = []
	for wanted: bool in [false, true]:
		spot.wanted = wanted
		spot._tint()
		ground_says.append(spot._material.albedo_color)
	spot.wanted = false
	_check("A bare spot the next wave calls for turns gold", ground_says == ([pal.color(&"well_glow"), pal.color(&"stoneward_light")] as Array[Color]),
			str(ground_says))
	var post: LaneOutpost = map.front_outpost(map.regions[0])
	ground_says.clear()
	for state: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 2.0)]:
		post.open = state.x > 0.0
		post.rest_left = state.y
		post._tint()
		ground_says.append(post._ring_material.albedo_color)
	post.reset()
	_check("An outpost's ring is gold while a landing wears it, and the constructs' colour while it rests",
			ground_says == ([pal.color(&"ground_mid"), pal.color(&"stoneward_light"), pal.color(&"honor")] as Array[Color]), str(ground_says))
	var mark: Color = post.guard._ring.color
	_check("Its strike is marked in the enemy's colour", Color(mark, 1.0) == pal.color(&"threat"), str(mark))


## What five fresh readers of the screen didn't know (spec v1.41): what there is
## to do, which of them are his, what Heave does, what Strain is.
func _check_told() -> void:
	await _fresh(LANE_FLOOR)
	map.wave_left = 100000.0
	await _frames(2)
	var hud: Hud = map.get_node("Hud")
	_check("As a run begins the HUD says what there is to do, for %.0f s" % hud.struck_down_time, hud._notice.text == UiText.LANE_GOAL
			and hud._notice.is_visible_in_tree() and hud._notice_left > hud.struck_down_time - 1.0, "'%s'" % hud._notice.text)
	_check("Heave's row says what it does here, and the empty Strain pips what fills them",
			hud._surge_names[1].text == "Move  Heave  [RMB / LT]  jump; hold: farther" and hud._strain_hint.visible, hud._surge_names[1].text)
	taln.toauma.add_strain(1.0)
	await _frames(2)
	_check("With the first pip filled the words go", not hud._strain_hint.visible, "Strain %.0f" % taln.toauma.strain)
	var hinted: bool = hud._investiture_hint.is_visible_in_tree()
	taln.investiture.add(hud.investiture_hint_until * 0.5, &"debug")
	await _frames(2)
	var still: bool = hud._investiture_hint.is_visible_in_tree()
	taln.investiture.add(hud.investiture_hint_until, &"debug")
	taln.investiture.spend(taln.investiture.current)
	await _frames(2)
	_check("Beside Investiture it says what to pick up, until %.0f are in, spent or not" % hud.investiture_hint_until,
			hinted and still and not hud._investiture_hint.is_visible_in_tree(), "%s, %s, %.0f in" % [hinted, still, taln.investiture.income()])
	await _seconds(hud.struck_down_time + 0.2)
	_check("Then the goal goes, and isn't said again", not hud._notice.is_visible_in_tree(), "%.1f s left" % hud._notice_left)
	taln.investiture.add(taln.leveling.next_cost(), &"debug")
	await _frames(4)
	var level_told: bool = hud._notice.is_visible_in_tree() and hud._notice.text == UiText.NOTICE_LEVEL
	hud._notice_left = 0.0
	await _frames(3)
	var once: bool = not hud._notice.is_visible_in_tree() and hud._ready_mark.visible
	taln.investiture.spend(taln.investiture.current)
	await _frames(2)
	_check("When a level can be bought the HUD says so in the middle, once", level_told and once, "%s, %s" % [level_told, once])
	var labels: SetupLabels = map.get_node("SetupLabels")
	# Headless the window is 64 px across, all of it under the HUD's panels.
	labels.hud = null
	await _frames(2)
	var none: bool = not labels._ours_label.visible
	_stand_allies(LANE_FLOOR + Vector3(3.0, 0.0, -4.0))
	await _frames(3)
	var there: bool = not labels._ours_label.visible
	var walking: AllyConstruct = map.allies(map.regions[0])[0]
	walking.march([walking.global_position + Vector3(0.0, 0.0, -20.0)] as Array[Vector3])
	await _frames(3)
	var named: bool = labels._ours_label.visible and labels._ours_label.text == UiText.OUR_CONSTRUCTS
	var post: LaneOutpost = map.front_outpost(map.regions[0])
	post._wear(post.hp)
	_stand_allies(LANE_FLOOR + Vector3(3.0, 0.0, -4.0))
	await _frames(3)
	_check("The Well's constructs are named as his while they walk, until an outpost has fallen", none and there and named and not labels._ours_label.visible,
			"none yet %s, standing %s, named %s, after %s" % [none, there, named, not labels._ours_label.visible])


func _check_setup_effects() -> void:
	var ash: SwarmType = load(ASH_WALKER)
	await _fresh()
	map.wave_left = 100000.0
	var tower: SetupSpot = _spot(SetupSpot.Kind.TOWER)
	_raise(tower, 1)
	var foe: Vector3 = tower.standing.global_position + Vector3(6.0, 0.0, -9.0)
	var slot: int = swarm.spawn(ash, foe, 1.0, 1.0)
	await _seconds(4.0)
	_check("A tower kills a walker on its way past", not swarm.is_enemy_alive(slot), "alive %s" % swarm.is_enemy_alive(slot))
	# The wall holds walkers that come at it; its posts share one Health.
	await _fresh()
	map.wave_left = 100000.0
	var spot: SetupSpot = _spot(SetupSpot.Kind.WALL)
	_raise(spot, 1)
	var wall: SetupWall = spot.standing as SetupWall
	var slots: Array[int] = []
	for k in 4:
		slots.append(swarm.spawn(ash, wall.global_position + Vector3(-3.0 + k * 2.0, 0.0, -7.0), 1.0, 1.0))
	await _seconds(6.0)
	var held: int = 0
	for s in slots:
		held += 1 if swarm.is_enemy_alive(s) and swarm.get_enemy_position(s).z < wall.global_position.z + 0.5 else 0
	_check("A wall holds the walkers that come at it, and they wear its one Health", held == 4 and wall.hp < wall.max_hp
			and wall.posts.size() == spot.tuning.wall_posts, "held %d of 4, Health %.0f of %.0f" % [held, wall.hp, wall.max_hp])
	_fell_outposts()
	map._send_allies(map.regions[0])
	var ally: AllyConstruct = map.allies()[0]
	swarm.clear_all()
	ally._next = 1  # Past the muster: on its way to the breaker.
	ally.global_position = wall.global_position + Vector3(0.0, 0.0, 2.0)
	await _seconds(2.0)
	_check("The Well's constructs walk through it", ally.global_position.z < wall.global_position.z - 2.0,
			"construct %.1f m past it" % (wall.global_position.z - ally.global_position.z))
	wall.take_damage(100000.0)
	await _ticks(2)
	_check("Broken, all its posts go", spot.level == 0 and map._structures.of_kind(&"setup_post").is_empty(),
			"posts %d" % map._structures.of_kind(&"setup_post").size())
	var mend: SetupSpot = _spot(SetupSpot.Kind.MEND)
	_raise(mend, 1)
	ally.hp = 10.0
	ally._next = ally.waypoints.size()
	ally.global_position = mend.global_position
	await _seconds(3.0)
	var got: float = ally.hp - 10.0
	_check("A mending stone gives the constructs near it %.1f Health a second" % mend.tuning.mend_rate[0],
			absf(got - 3.0 * mend.tuning.mend_rate[0]) < 0.3, "%.1f in 3 s" % got)


## A commander the constructs or a tower killed opens no bargain; Taln's does.
func _check_commander_kills() -> void:
	await _fresh()
	map.wave_left = 100000.0
	var commander: SwarmType = map.region_tuning.commander_type
	var menu: Node = map.get_node("BoonOfferMenu")
	var offers: Array[bool] = []
	(map.get_node("Boons") as Boons).offered.connect(func(_offer: Array[BoonDef]) -> void: offers.append(true))
	var tower: SetupSpot = _spot(SetupSpot.Kind.TOWER)
	_raise(tower, 1)
	var slot: int = swarm.spawn(commander, tower.standing.global_position + Vector3(7.0, 0.0, 0.0), 0.02, 1.0)
	for i in 300:
		await physics_frame
		if not swarm.is_enemy_alive(slot):
			break
	await _frames(3)
	_check("A commander a tower kills opens no bargain and pauses nothing", not swarm.is_enemy_alive(slot) and offers.is_empty()
			and not paused and map.commanders_killed == 1, "offers %d, paused %s, killed %d, menu %s" % [offers.size(), paused, map.commanders_killed, menu != null])
	_put(HIGH)
	map._send_allies(map.regions[0])
	var ally: AllyConstruct = map.allies()[0]
	slot = swarm.spawn(commander, ally.global_position + Vector3(0.0, 0.0, -2.0), 0.02, 1.0)
	for i in 300:
		await physics_frame
		if not swarm.is_enemy_alive(slot):
			break
	await _frames(3)
	_check("Nor does one the constructs kill", not swarm.is_enemy_alive(slot) and offers.is_empty() and not paused
			and map.commanders_killed == 2, "offers %d, killed %d" % [offers.size(), map.commanders_killed])
	# One his landing hit and a construct ends is his.
	ally.global_position = LANE_FLOOR
	slot = swarm.spawn(commander, LANE_FLOOR + Vector3(0.0, 0.0, -2.0), 0.02, 1.0)
	map._touched[slot] = cycle.play_time
	for i in 300:
		await physics_frame
		if not swarm.is_enemy_alive(slot):
			break
	await _frames(3)
	_check("One his landing hit in the last %.0f s is his, though a construct ends it" % tuning.assist_seconds,
			offers.size() == 1 and map.commanders_killed == 3, "offers %d, killed %d" % [offers.size(), map.commanders_killed])
	# The offer pauses the run: a fresh map for the next.
	await _fresh()
	map.wave_left = 100000.0
	offers.clear()
	(map.get_node("Boons") as Boons).offered.connect(func(_offer: Array[BoonDef]) -> void: offers.append(true))
	slot = swarm.spawn(commander, LANE_FLOOR + Vector3(0.0, 0.0, -30.0), 0.02, 1.0)
	swarm.apply_damage_in_radius(LANE_FLOOR + Vector3(0.0, 0.0, -30.0), 3.0, 1000.0, Damage.Type.KINETIC)
	await _ticks(3)
	_check("One Taln kills still offers a bargain", offers.size() == 1 and map.commanders_killed == 1,
			"offers %d, killed %d" % [offers.size(), map.commanders_killed])
	paused = false


# --- the slice keeps its Heave ----------------------------------------------------

## A commander's offer has nothing in it that would do nothing here (spec v1.41).
func _check_bargains() -> void:
	await _fresh()
	map.wave_left = 100000.0
	var boons: Boons = map.get_node("Boons")
	var pool: Array[BoonDef] = boons.tuning.pool
	var out: Array = pool.filter(func(b: BoonDef) -> bool: return not boons.gives(b)).map(func(b: BoonDef) -> String: return String(b.id))
	out.sort()
	_check("For Meteor on the lane four of the %d bargains would give nothing" % pool.size(),
			tuning.bargains_must_act and out == ["cold_trail", "patient_culture", "shades_patience", "silent_culture"], str(out))
	var seen: Dictionary[StringName, int] = {}
	var full: bool = true
	for i in 300:
		var offer: Array[BoonDef] = boons.draw_offer()
		full = full and offer.size() == boons.tuning.offer_size
		for boon in offer:
			seen[boon.id] = seen.get(boon.id, 0) + 1
	_check("They are never offered, and every other one can be", full and seen.size() == pool.size() - out.size()
			and not out.any(func(id: StringName) -> bool: return seen.has(id)), "%d kinds in 300 offers" % seen.size())
	var menu: BoonOfferMenu = map.get_node("BoonOfferMenu")
	var shown: Array[BoonDef] = []
	for id: StringName in [&"deep_foundations", &"rooted_landing", &"spore_step"]:
		shown.append(pool.filter(func(b: BoonDef) -> bool: return b.id == id)[0])
	boons.offered.emit(shown)
	await _frames(3)
	var texts: Array[String] = menu.option_texts()
	_check("A bane that asks nothing here isn't listed; one that does is", texts.size() == 3 and not texts[0].contains("Bane")
			and texts[1].contains("Bane") and texts[2].contains("Bane"), " | ".join(texts).replace("\n", " / "))
	var lines: Array[String] = []
	for id: StringName in [&"hardened_walls", &"overcharged_stone"]:
		lines.append(boons.line_for(pool.filter(func(b: BoonDef) -> bool: return b.id == id)[0]))
	boons.only_what_acts = false
	lines.append(boons.line_for(pool.filter(func(b: BoonDef) -> bool: return b.id == &"hardened_walls")[0]))
	boons.only_what_acts = true
	_check("What a bargain says about noise is left out where no one listens",
			lines == (["Armor +15.", "Surge magnitude ×1.3. +0.25 Strain per Surge.", "Armor +15. Noise radius ×1.3."] as Array[String]), str(lines))
	await _seconds(0.6)
	menu.pick(2)
	await _frames(3)
	var blight: BoonDef = pool.filter(func(b: BoonDef) -> bool: return b.id == &"patient_culture")[0]
	_check("With a bargain that infects, the ones that feed the blight come into the offers", boons.has(&"spore_step") and boons.gives(blight), "owned %d" % boons.owned.size())
	boons.reset()


func _check_slice_unchanged() -> void:
	if is_instance_valid(map):
		map.queue_free()
		await _frames(1)
	var slice: BraizeSlice = (load(SLICE) as PackedScene).instantiate()
	root.add_child(slice)
	var slice_taln: Taln = slice.get_node("Taln")
	await (slice.get_node("StationGround") as StationGround).ground_changed
	var heave := slice_taln.loadout.get_behavior(&"heave") as Heave
	_check("On the slice Heave still opens the aim view (no charge), and nothing there is a LaneMap",
			heave != null and not heave.charges() and not (slice is LaneMap)
			and slice.get_node_or_null("LandingWeight") == null and slice.get_node_or_null("Awareness") != null,
			"charges %s" % (heave.charges() if heave else false))
	slice.queue_free()
	await _frames(1)
