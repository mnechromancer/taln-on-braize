extends SceneTree
## P2-17 (camera profiles: each Aspect's framing over the one cursor camera
## (P2-31, spec v1.15), the free cursor and placement at it, the
## Doomhunter's lock as an aim aid, the Plaguebringer's wide frame; the
## input they add) checks, run headless
## against the Braize slice at a fixed 60 fps. Prints PASS/FAIL per check and
## exits with the number of failures. Meta state goes to user://checks_meta.json.
##
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game --script res://tools/checks/p2_17_checks.gd

const SLICE := "res://scenes/braize_slice.tscn"
const ASH_WALKER := "res://data/swarm/ash_walker.tres"
const COMMANDER := "res://data/swarm/ash_commander.tres"
const CHECKS_META := "user://checks_meta.json"
## Open, level ground in The Shelf, clear of features, pads and pools.
const OPEN := Vector3(20.0, 0.0, 115.0)

var station: BraizeSlice
var taln: Taln
var swarm: SwarmServer
var spawner: SpawnDirector
var ground: StationGround
var rig: CameraRig
var meta: Meta
var failures: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	await _frames(2)
	meta = Meta.state()
	meta.redirect(CHECKS_META)
	meta.wipe()
	_check_data()
	_check_input()
	print("")
	await _check_default()
	await _check_overhead()
	await _check_cursor_placement()
	await _check_stick_cursor()
	await _check_mouse_recovery()
	await _check_lock_pick()
	await _check_lock_skills()
	await _check_lock_frame()
	await _check_lock_drop()
	await _check_observer()
	await _check_one_camera()
	print("")
	print("MANUAL  The cursor's feel and the ring's visibility, the lock's framing with an escort, and walking under a lock need a rendered recording.")
	print("MANUAL  The headless display server can't confine or capture the mouse: confining after a menu closes is checked through recovered_mouse_mode only.")
	print("")
	meta.wipe()
	paused = false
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


func _fresh(aspect: StringName, at: Vector3 = OPEN) -> void:
	paused = false
	meta.set_aspect(aspect)
	if is_instance_valid(station):
		station.queue_free()
		await _frames(1)
	station = (load(SLICE) as PackedScene).instantiate()
	root.add_child(station)
	taln = station.get_node("Taln")
	swarm = station.get_node("SwarmServer")
	spawner = station.get_node("SpawnDirector")
	ground = station.get_node("StationGround")
	rig = station.get_node("CameraRig")
	# Commander kills offer bargains (P2-16), which would pause these checks: keep the offer menu shut.
	(station.get_node("BoonOfferMenu") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(station.get_node("Awareness") as Awareness).enabled = false
	spawner.paused = true
	await ground.ground_changed
	_place(at)
	taln.investiture.add(500.0, &"debug")
	await _ticks(3)


func _place(at: Vector3) -> void:
	taln.global_position = Vector3(at.x, ground.get_surface_height_at(at.x, at.z), at.z)
	taln.velocity = Vector3.ZERO


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _rooted(type: SwarmType, at: Vector3) -> int:
	var slot: int = swarm.spawn(type, at, 1.0, 1.0)
	swarm.apply_root_in_cone(at, Vector3.FORWARD, 360.0, 1.0, 60.0)
	return slot


func _ground_at(offset: Vector3) -> Vector3:
	var p: Vector3 = taln.global_position + offset
	p.y = ground.get_surface_height_at(p.x, p.z)
	return p


func _yaw_error(want: float) -> float:
	return absf(rad_to_deg(angle_difference(rig.rotation.y, want)))


# --- data and input --------------------------------------------------------

func _check_data() -> void:
	var want := {
		&"unaspected": -1, &"gate_build": -1, &"earthshaper": CameraProfile.Mode.CURSOR,
		&"doomhunter_shade": CameraProfile.Mode.CURSOR, &"doomhunter_bastion": CameraProfile.Mode.CURSOR,
		&"meteor": CameraProfile.Mode.CURSOR, &"plaguebringer": CameraProfile.Mode.CURSOR,
	}
	var got := {}
	var ok: bool = true
	var aids: Array[String] = []
	for id: StringName in want:
		var aspect: AspectDef = load("res://data/aspects/%s.tres" % id)
		var m: int = aspect.camera_profile.mode if aspect.camera_profile else -1
		got[id] = m
		ok = ok and m == want[id] and (aspect.camera_profile != null) == aspect.shared_loop
		if aspect.camera_profile and aspect.camera_profile.lock_aid:
			aids.append(String(id))
	aids.sort()
	var shade: AspectDef = load("res://data/aspects/doomhunter_shade.tres")
	var bastion: AspectDef = load("res://data/aspects/doomhunter_bastion.tres")
	var meteor: AspectDef = load("res://data/aspects/meteor.tres")
	var earth: AspectDef = load("res://data/aspects/earthshaper.tres")
	_check("One camera: every shared-loop Aspect's profile is the cursor camera, Aspects off the loop carry none (spec v1.15); Shade and Bastion share a profile, Meteor and Earthshaper another",
			ok and shade.camera_profile == bastion.camera_profile and meteor.camera_profile == earth.camera_profile, "%s" % got)
	_check("Only the Doomhunters carry the lock as an aim aid", aids == ["doomhunter_bastion", "doomhunter_shade"], "%s" % [aids])
	var o: CameraProfile = load("res://data/tuning/camera/overhead.tres")
	var l: CameraProfile = load("res://data/tuning/camera/lock.tres")
	var w: CameraProfile = load("res://data/tuning/camera/observer.tres")
	_check("Overhead: 14 m at −60° (−70..−45), zoom 10–18, fov 65; stick reticle 12 m/s within 12 m",
			o.override_framing and o.default_distance == 14.0 and o.default_pitch_deg == -60.0 and o.pitch_min_deg == -70.0
			and o.pitch_max_deg == -45.0 and o.zoom_min == 10.0 and o.zoom_max == 18.0 and o.fov_deg == 65.0
			and o.cursor_stick_speed == 12.0 and o.cursor_max_distance == 12.0,
			"%.0f m, %.0f°, %.0f–%.0f, fov %.0f" % [o.default_distance, o.default_pitch_deg, o.zoom_min, o.zoom_max, o.fov_deg])
	_check("Lock: 10 m at −40° (−65..−25), zoom 7–14, fov 70; 30 m reach, framed 35% toward the target, +0.15 m per m up to +4 m",
			l.override_framing and l.default_distance == 10.0 and l.default_pitch_deg == -40.0 and l.pitch_min_deg == -65.0
			and l.pitch_max_deg == -25.0 and l.zoom_min == 7.0 and l.zoom_max == 14.0 and l.fov_deg == 70.0
			and l.lock_range == 30.0 and l.lock_frame_bias == 0.35
			and l.lock_distance_per_m == 0.15 and l.lock_distance_max_add == 4.0, "%.0f m at %.0f°, reach %.0f m" % [l.default_distance, l.default_pitch_deg, l.lock_range])
	_check("Observer: 13 m at −45°, zoom 9–18, fov 72", w.override_framing and w.default_distance == 13.0
			and w.default_pitch_deg == -45.0 and w.zoom_min == 9.0 and w.zoom_max == 18.0 and w.fov_deg == 72.0,
			"%.0f m, %.0f°, fov %.0f" % [w.default_distance, w.default_pitch_deg, w.fov_deg])
	var same: bool = true
	for q: CameraProfile in [l, w]:
		same = same and q.cursor_stick_speed == o.cursor_stick_speed and q.cursor_max_distance == o.cursor_max_distance \
				and q.orbit_step_deg == o.orbit_step_deg and q.drag_orbit_deg == o.drag_orbit_deg
	_check("The cursor moves the same in every profile (stick speed and reach, D-pad step, drag orbit)", same, "%s" % same)


func _check_input() -> void:
	var has: bool = InputMap.has_action(&"lock_target") and InputMap.has_action(&"cam_orbit_step_left") \
			and InputMap.has_action(&"cam_orbit_step_right")
	var lock_keys: Array = []
	if has:
		for e: InputEvent in InputMap.action_get_events(&"lock_target"):
			if e is InputEventKey:
				lock_keys.append((e as InputEventKey).physical_keycode)
			elif e is InputEventJoypadButton:
				lock_keys.append((e as InputEventJoypadButton).button_index)
	_check("New actions: lock_target on F and the right-stick click; D-pad left/right orbit steps", has
			and lock_keys == [KEY_F, JOY_BUTTON_RIGHT_STICK], "%s" % [lock_keys])
	var on_a: Array[StringName] = []
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("ui_"):
			continue
		for e: InputEvent in InputMap.action_get_events(action):
			if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == JOY_BUTTON_A:
				on_a.append(action)
	on_a.sort()
	_check("Gamepad A stays reserved: only welcome and catalyze_commit", on_a == [&"catalyze_commit", &"welcome"], "%s" % [on_a])
	var pad_a := InputEventJoypadButton.new()
	pad_a.button_index = JOY_BUTTON_A
	_check("Menus confirm with it (ui_accept), and with Enter and Space as before", InputMap.event_is_action(pad_a, &"ui_accept")
			and InputMap.action_get_events(&"ui_accept").size() == 4, "%d bindings" % InputMap.action_get_events(&"ui_accept").size())


# --- the default rig -------------------------------------------------------

func _check_default() -> void:
	await _fresh(&"unaspected")
	var t: CameraTuning = rig.tuning
	var cam: Camera3D = rig.get_node("PitchPivot/SpringArm3D/Camera3D")
	_check("Unaspected keeps CameraTuning's rig: follow mode, 10 m at −40°, fov 70, no cursor or lock",
			rig.mode() == CameraProfile.Mode.FOLLOW and rig.distance == t.default_distance and rig.pitch_deg == t.default_pitch_deg
			and cam.fov == t.fov_deg and not rig.has_free_cursor() and rig.cursor_point() == null and not rig.is_locked()
			and not rig.toggle_lock(), "mode %d, %.0f m, %.0f°, fov %.0f" % [rig.mode(), rig.distance, rig.pitch_deg, cam.fov])


# --- the free cursor (Earthshaper) -------------------------------------------

func _check_overhead() -> void:
	await _fresh(&"earthshaper")
	var cam: Camera3D = rig.get_node("PitchPivot/SpringArm3D/Camera3D")
	_check("Earthshaper's camera: overhead, 14 m at −60°, fov 65, with a free cursor (none until the mouse or stick moves)",
			rig.mode() == CameraProfile.Mode.CURSOR and rig.distance == 14.0 and rig.pitch_deg == -60.0
			and cam.fov == 65.0 and rig.has_free_cursor() and rig.cursor_point() == null,
			"%.0f m, %.0f°, fov %.0f, cursor %s" % [rig.distance, rig.pitch_deg, cam.fov, rig.cursor_point()])
	rig._distance = 100.0
	await _frames(2)
	_check("Its zoom tops out at 18 m", is_equal_approx(rig.distance, 18.0), "%.1f m" % rig.distance)


func _check_cursor_placement() -> void:
	await _fresh(&"earthshaper")
	var bulwark: Bulwark = taln.loadout.get_behavior(&"bulwark")
	var walls: Array[StoneWall] = []
	bulwark.raised.connect(func(w: StoneWall) -> void: walls.append(w))
	# Off to the side of the camera's aim, inside the wall's 4 m reach.
	var near: Vector3 = _ground_at(Vector3(2.5, 0.0, 1.5))
	rig.set_cursor_world(near)
	await _frames(1)
	var cast: bool = bulwark.try_cast()
	await _ticks(1)
	var off: float = _flat(walls[0].global_position, near) if not walls.is_empty() else -1.0
	_check("Bulwark raises its wall at the cursor's ground point", cast and walls.size() == 1 and off >= 0.0 and off < 0.05,
			"cast %s, %.2f m off" % [cast, off])
	# 20 m out: the wall stops at its reach, still toward the cursor.
	var far: Vector3 = _ground_at(Vector3(20.0, 0.0, 0.0))
	rig.set_cursor_world(far)
	bulwark.cooldown_left = 0.0
	bulwark.try_cast()
	await _ticks(1)
	var reach: float = _flat(walls[-1].global_position, taln.global_position) if walls.size() == 2 else -1.0
	var toward: float = Vector3(walls[-1].global_position.x - taln.global_position.x, 0.0,
			walls[-1].global_position.z - taln.global_position.z).normalized().dot(Vector3.RIGHT) if walls.size() == 2 else 0.0
	_check("A cursor past the wall's reach puts it exactly 4 m out toward the cursor", absf(reach - 4.0) < 0.05 and toward > 0.999,
			"%.2f m, facing %.3f" % [reach, toward])
	taln.loadout.add_skill(load("res://data/skills/settle.tres"))
	var settle: SurgeBehavior = taln.loadout.get_behavior(&"settle")
	var aim: Vector3 = settle.aim_direction()
	_check("Other Surges aim at the cursor too (Settle along +X toward it)", aim.dot(Vector3.RIGHT) > 0.999, "%s" % aim)


func _check_stick_cursor() -> void:
	await _fresh(&"earthshaper")
	rig.rotation.y = 0.0
	Input.action_press(&"cam_orbit_right", 1.0)
	await _frames(30)
	var half: float = rig.cursor_stick_offset.length()
	var along: float = rig.cursor_stick_offset.normalized().dot(Vector3.RIGHT)
	await _frames(90)
	Input.action_release(&"cam_orbit_right")
	await _frames(1)
	var full: float = rig.cursor_stick_offset.length()
	var point: Variant = rig.cursor_point()
	var at: float = _flat(point as Vector3, taln.global_position) if point != null else -1.0
	_check("The right stick moves the reticle 12 m/s along the camera's right (6 m in 0.5 s), clamped at 12 m, and the cursor follows",
			absf(half - 6.0) < 0.4 and along > 0.99 and absf(full - 12.0) < 0.01 and absf(at - 12.0) < 0.05,
			"%.2f m then %.2f m, along %.3f, cursor %.2f m out" % [half, full, along, at])
	var yaw: float = rig.rotation.y
	rig._unhandled_input(_action_event(&"cam_orbit_step_left"))
	_check("A D-pad step orbits the overhead camera 45°", absf(rad_to_deg(rig.rotation.y - yaw) - 45.0) < 0.01,
			"%.1f°" % rad_to_deg(rig.rotation.y - yaw))


func _check_mouse_recovery() -> void:
	await _fresh(&"earthshaper")
	var confined: bool = rig.recovered_mouse_mode(Input.MOUSE_MODE_CAPTURED) == Input.MOUSE_MODE_CONFINED
	var visible: bool = rig.recovered_mouse_mode(Input.MOUSE_MODE_VISIBLE) == Input.MOUSE_MODE_VISIBLE
	rig.capture_locked = true
	var held: bool = rig.recovered_mouse_mode(Input.MOUSE_MODE_CAPTURED) == Input.MOUSE_MODE_CAPTURED
	rig.capture_locked = false
	await _fresh(&"unaspected")
	var captured: bool = rig.recovered_mouse_mode(Input.MOUSE_MODE_CONFINED) == Input.MOUSE_MODE_CAPTURED
	_check("A menu's hard capture turns back into confined with the free cursor (released stays released; a window holding the mouse keeps it); the default rig captures",
			confined and visible and held and captured, "confined %s, visible %s, held %s, captured %s" % [confined, visible, held, captured])


# --- the lock (Doomhunter) ----------------------------------------------------

func _check_lock_pick() -> void:
	await _fresh(&"doomhunter_shade")
	var far: int = _rooted(load(COMMANDER), taln.global_position + Vector3(0.0, 0.0, 15.0))
	var near: int = _rooted(load(COMMANDER), taln.global_position + Vector3(-8.0, 0.0, 0.0))
	await _ticks(1)
	var locked: bool = rig.toggle_lock()
	var slot: int = rig.locked_slot
	await _frames(2)
	var hud: Hud = station.get_node("Hud")
	var text: String = hud._wave.text
	_check("The lock takes the nearer of two commanders, and the HUD reads Locked", locked and slot == near and slot != far
			and text.contains("Locked"), "slot %d (near %d, far %d), HUD %s" % [slot, near, far, text.replace("\n", " | ")])
	var off: bool = not rig.toggle_lock()
	_check("Pressing it again lets go", off and not rig.is_locked(), "locked %s" % rig.is_locked())
	_place(taln.global_position + Vector3(0.0, 0.0, -60.0))
	await _ticks(1)
	_check("With no commander within 30 m nothing locks", not rig.toggle_lock(), "slot %d" % rig.locked_slot)


func _check_lock_skills() -> void:
	await _fresh(&"doomhunter_shade")
	var rend: Rend = taln.loadout.get_behavior(&"rend")
	var lunge: Lunge = taln.loadout.get_behavior(&"lunge")
	rend.cooldown_left = 99.0
	var a_at: Vector3 = taln.global_position + Vector3(4.5, 0.0, 0.0)
	_rooted(load(COMMANDER), a_at)
	await _ticks(1)
	rig.toggle_lock()
	# A nearer commander turns up after the lock.
	var b_at: Vector3 = taln.global_position + Vector3(0.0, 0.0, 2.0)
	_rooted(load(COMMANDER), b_at)
	await _ticks(1)
	var hunted: Variant = lunge.hunted()
	var struck: Array = []
	rend.struck.connect(func(at: Vector3, _hits: int, elite: bool) -> void: struck.append([at, elite]))
	rend.cooldown_left = 0.0
	await _ticks(2)
	var on_a: bool = not struck.is_empty() and _flat(struck[0][0], a_at) < 0.5 and struck[0][1]
	_check("Locked, Lunge hunts and Rend strikes the locked commander over a nearer one that came later",
			hunted != null and _flat(hunted as Vector3, a_at) < 0.5 and on_a and lunge.aim_direction().dot(Vector3.RIGHT) > 0.99,
			"hunted %s, struck %s" % [hunted, struck])


func _check_lock_frame() -> void:
	await _fresh(&"doomhunter_bastion")
	rig.rotation.y = 0.0
	var cam: Camera3D = rig.get_node("PitchPivot/SpringArm3D/Camera3D")
	_check("The Doomhunter plays on the cursor camera at its own framing: 10 m at −40°, fov 70",
			rig.has_free_cursor() and rig.has_lock_aid() and rig.distance == 10.0 and rig.pitch_deg == -40.0 and cam.fov == 70.0,
			"cursor %s, %.0f m, %.0f°, fov %.0f" % [rig.has_free_cursor(), rig.distance, rig.pitch_deg, cam.fov])
	_rooted(load(COMMANDER), taln.global_position + Vector3(12.0, 0.0, 0.0))
	await _ticks(1)
	rig.toggle_lock()
	await _frames(90)
	var lean: float = rig.global_position.x - taln.global_position.x
	_check("Locked, the camera keeps its yaw (the lock frames, it doesn't turn) and leans 35% of the way to the commander",
			absf(rig.rotation.y) < 0.001 and absf(lean - 12.0 * 0.35) < 0.2, "yaw %.3f, lean %.2f m" % [rig.rotation.y, lean])
	rig._orbit(40.0, 0.0)
	_check("Orbit input still turns it under a lock", absf(rad_to_deg(rig.rotation.y) - 40.0) < 0.01, "%.1f°" % rad_to_deg(rig.rotation.y))
	var spring: SpringArm3D = rig.get_node("PitchPivot/SpringArm3D")
	_check("It pulls out with the distance to the target (12 m: +1.8 m)", absf(spring.spring_length - (rig.distance + 1.8)) < 0.1,
			"%.2f m over %.2f m" % [spring.spring_length, rig.distance])
	var lunge: Lunge = taln.loadout.get_behavior(&"lunge")
	rig.toggle_lock()
	_place(taln.global_position + Vector3(0.0, 0.0, -60.0))
	await _ticks(1)
	rig.set_cursor_world(_ground_at(Vector3(0.0, 0.0, 5.0)))
	var aim: Vector3 = lunge.aim_direction()
	_check("With nothing to hunt, Lunge aims at the cursor like every other Surge", aim.dot(Vector3.BACK) > 0.999, "%s" % aim)
	rig.set_cursor_world(null)


func _check_lock_drop() -> void:
	await _fresh(&"doomhunter_shade")
	var at: Vector3 = taln.global_position + Vector3(0.0, 0.0, 10.0)
	_rooted(load(COMMANDER), at)
	await _ticks(1)
	rig.toggle_lock()
	var was: bool = rig.is_locked()
	swarm.apply_damage_in_radius(at, 0.5, 100000.0, Damage.Type.KINETIC)
	await _ticks(2)
	await _frames(2)
	_check("The lock lets go when its commander dies", was and not rig.is_locked(), "was %s, now %s" % [was, rig.is_locked()])


# --- framing only (Plaguebringer) and the one behaviour --------------------------

func _check_observer() -> void:
	await _fresh(&"plaguebringer")
	var cam: Camera3D = rig.get_node("PitchPivot/SpringArm3D/Camera3D")
	var start: float = rig.distance
	rig._distance = 100.0
	await _frames(2)
	_check("Plaguebringer frames wide on the cursor camera: 13 m at −45°, fov 72, zoom to 18 m, no lock",
			start == 13.0 and is_equal_approx(rig.distance, 18.0) and cam.fov == 72.0 and rig.has_free_cursor()
			and not rig.has_lock_aid() and not rig.toggle_lock(), "%.0f m, then %.1f m, fov %.0f" % [start, rig.distance, cam.fov])
	var at: Vector3 = _ground_at(Vector3(3.0, 0.0, 0.0))
	rig.set_cursor_world(at)
	await _frames(1)
	var burst: SurgeBehavior = taln.loadout.get_behavior(&"spore_burst")
	var aim: Vector3 = burst.aim_direction()
	_check("Its Surges aim at the cursor (Spore Burst along +X toward it)", aim.dot(Vector3.RIGHT) > 0.999, "%s" % aim)


func _check_one_camera() -> void:
	var seen := {}
	for id: StringName in [&"earthshaper", &"meteor", &"doomhunter_shade", &"doomhunter_bastion", &"plaguebringer"]:
		await _fresh(id)
		rig.rotation.y = 0.0
		var confined: bool = rig.play_mouse_mode() == Input.MOUSE_MODE_CONFINED
		var at: Vector3 = _ground_at(Vector3(2.0, 0.0, -3.0))
		rig.set_cursor_world(at)
		await _frames(1)
		var point: Variant = rig.cursor_point()
		rig.set_cursor_world(null)
		# Thrown fast and sideways: nothing turns the camera or looks ahead.
		taln.launch(Vector3(10.0, 12.0, 0.0))
		await _ticks(40)
		var steady: bool = absf(rig.rotation.y) < 0.001 and taln.airborne \
				and absf(rig.global_position.x - taln.global_position.x) < 1.5
		seen[id] = confined and point != null and _flat(point as Vector3, at) < 0.01 and steady
	var all: bool = true
	for id: StringName in seen:
		all = all and seen[id]
	_check("Every kit Aspect behaves the same: the mouse is confined, the cursor is on the ground, and a fast flight doesn't turn or lead the camera",
			all, "%s" % seen)


func _action_event(action: StringName) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e
