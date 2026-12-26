class_name Hud
extends CanvasLayer
## The play HUD (Art Direction, UI/HUD): flat dark-stone panels at low
## opacity, no gradients or bevels, color only from the world's signal hues
## (Investiture in Honor hue). Separate from the F3 debug overlay. Shows
## Health, the Agony meter (nine segments; during Catalyze the committed
## cost shows as consumed notches), held Investiture with the next level cost
## and a ready mark, a row per Surge binding with its key, the Draw's amount
## and cooldown, nine Strain pips with the side effect just rolled, and the
## wave (on the Braize slice: the region, its clock and the way to its
## breaker), plus a brief notice when Agony banks. Read-only: it polls the systems
## it shows every frame.

const PANEL := Color("2a2825", 0.55)
## Under the lane strip, which must read over rings and names behind it.
const PANEL_SOLID := Color("1b1a18", 0.88)
const TEXT := Color("a69e8f")
const DIM := Color("5a564f")
const HONOR := Color("cfe8ff")
const STONEWARD := Color("d9a55b")
const VOID_CORE := Color("6b3fa0")
const VOID_RIM := Color("7fe3d6")
const EMPTY := Color("0b0b0e", 0.7)
const PANEL_GAP := 8.0
const AGONY := Color("e0581f")
const AGONY_LIT := Color("ff8a3d")
const AGONY_SPENT := Color("e0581f", 0.3)
const SEGMENT_SIZE := Vector2(26.0, 12.0)
const MARGIN := 20.0
const BAR_SIZE := Vector2(220.0, 10.0)
const PIP_SIZE := Vector2(14.0, 14.0)

@export var taln: Taln
@export var spawner: SpawnDirector
## For the committed notches and the banked notice; optional.
@export var catalysis: Catalysis
@export_range(0.0, 10.0, 0.1, "suffix:s") var notice_time: float = 2.5
## What struck him down stays longer: it is read once, standing up (spec v1.26).
@export_range(0.0, 20.0, 0.1, "suffix:s") var struck_down_time: float = 6.0
## A strike from afar told in a line under the lane. Off where TalnPlate tells it beside him (spec v1.35).
@export var struck_line: bool = true
## The lane map's field drawn as a strip with two short lines (spec v1.28);
## off, the lines of text it had before.
@export var lane_strip: bool = true
## How much is left of the field panel and the Surge rows while the whole map
## is up (spec v1.29): they lie over both ends of the lane.
@export_range(0.0, 1.0, 0.05) var wide_view_panels: float = 0.0
## The lane map says what Investiture is until this much has come in.
@export_range(0.0, 1000.0, 1.0) var investiture_hint_until: float = 20.0

var _health_fill: ColorRect
var _health_value: Label
var _investiture_value: Label
var _investiture_hint: Label
var _next_level: Label
var _ready_mark: Label
var _surge_names: Array[Label] = []
var _surge_states: Array[Label] = []
var _surge_fills: Array[ColorRect] = []
var _draw_name: Label
var _draw_state: Label
var _draw_fill: ColorRect
var _pips: Array[ColorRect] = []
var _pip_fills: Array[Panel] = []
var _wave: Label
var _strip: LaneStrip
## The line under the strip: what to do next.
var _lane_task: Label
var _returns: Label
var _segments: Array[ColorRect] = []
var _segment_fills: Array[ColorRect] = []
var _notice: Label
var _notice_left: float = 0.0
## The lane map's goal, said once as its run begins (spec v1.41).
var _goal_told: bool = false
var _strain_hint: Label
var _strain_hint_text: String = UiText.STRAIN_HINT
var _effect: Label
var _effect_left: float = 0.0
## The last break that caught kills, shown for notice_time (spec v1.19 #2).
var _break_kills: int = 0
var _break_left: float = 0.0
var _breaks: BreakPayout
## The bottom panels: the Surge rows sit centred unless the status panel
## reaches under them, then just right of it (spec v1.19 #4).
var _status_panel: Control
var _abilities_panel: Control
var _wave_panel: Control


func _ready() -> void:
	layer = 5
	# Read-only, so it keeps showing through full pauses (the full-pause Catalyze option).
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var lane_map := spawner.get_parent() as LaneMap
	if lane_map and lane_map.clears_strain():
		_strain_hint_text = UiText.STRAIN_HINT_CLEARS
	elif lane_map and lane_map.fades_strain():
		_strain_hint_text = UiText.STRAIN_HINT_FADES
	_build_status(root)
	_build_abilities(root)
	_build_wave(root)
	taln.toauma.used.connect(_on_toauma_used)
	taln.toauma.notice.connect(func(_threshold: float, hunters: int, _lifetime: float) -> void:
		_notice.text = UiText.NOTICE_HEARD % hunters
		_notice_left = notice_time)
	if catalysis:
		catalysis.banked.connect(func(first: bool) -> void:
			_notice.text = UiText.NOTICE_UNLOCKED if first else UiText.NOTICE_BANKED
			_notice_left = notice_time)
	var slice := spawner.get_parent() as BraizeSlice
	if slice:
		slice.gate_revealed.connect(func(def: GateDef) -> void:
			_notice.text = UiText.GATE_REVEALED % [def.display_name, def.cost]
			_notice_left = notice_time)
	if slice is LaneMap:
		var lanes: LaneMap = slice
		lanes.strain_cleared.connect(func(_had: float) -> void:
			_notice.text = UiText.STRAIN_CLEARED
			_notice_left = notice_time)
		lanes.taln_struck.connect(func(source: StringName, amount: float) -> void:
			# The swarm shows itself; what strikes from afar has to be named.
			if struck_line and source != LaneMap.BY_SWARM:
				_notice.text = UiText.STRUCK_BY % [UiText.FOES[source], roundi(amount)]
				_notice_left = notice_time)
		var star := lanes.get_node_or_null(^"FallingStar") as FallingStar
		if star:
			star.became_ready.connect(func() -> void:
				_notice.text = UiText.NOTICE_STAR % UiText.SURGE_KEYS[1]
				_notice_left = struck_down_time)
			star.burnt_out.connect(func() -> void:
				if star.fallen == 1:
					_notice.text = UiText.NOTICE_STAR_AGAIN
					_notice_left = struck_down_time)
			# It would stand over the very lane he points at.
			star.pointing.connect(func(aiming: bool) -> void: _notice_left = 0.0 if aiming else _notice_left)
		lanes.breaker_rose.connect(func(_risen: RisenBreaker) -> void:
			_notice.text = UiText.NOTICE_RISEN
			_notice_left = struck_down_time)
		lanes.taln_stood_up.connect(func(by: Dictionary[StringName, float]) -> void:
			if not by.is_empty():
				_notice.text = UiText.struck_down(by)
				_notice_left = struck_down_time)


func _process(delta: float) -> void:
	# Nothing to read before the launch pick, when the cycle hasn't begun, or
	# under the between-run screen, which says it all (spec v1.32).
	var waiting := spawner.get_parent() as BraizeSlice
	visible = (waiting == null or not waiting.waiting_for_start) and Cycle.director().outcome == Cycle.Outcome.NONE \
			and not (waiting is LaneMap and (waiting as LaneMap).is_looking())
	if not visible:
		return
	_show_agony()
	if not _goal_told and waiting is LaneMap:
		_goal_told = true
		_notice.text = UiText.LANE_GOAL
		_notice_left = struck_down_time
	_notice_left = maxf(_notice_left - delta / maxf(Engine.time_scale, 0.001), 0.0)
	_notice.get_parent().get_parent().visible = _notice_left > 0.0
	_break_left = maxf(_break_left - delta / maxf(Engine.time_scale, 0.001), 0.0)
	if _breaks == null and taln.loadout.breaks:
		_breaks = taln.loadout.breaks
		_breaks.closed.connect(func(_at: Vector3, kills: int, bonus: float) -> void:
			if bonus > 0.0:
				_break_kills = kills
				_break_left = notice_time)
	var health: Health = taln.health
	var ratio: float = health.current / taln.tuning.max_health if taln.tuning.max_health > 0.0 else 0.0
	_health_fill.size.x = BAR_SIZE.x * clampf(ratio, 0.0, 1.0)
	_health_value.text = "%d / %d" % [ceili(health.current), roundi(taln.tuning.max_health)]

	_investiture_value.text = "%d" % floori(taln.investiture.current)
	_investiture_hint.visible = spawner.get_parent() is LaneMap and taln.investiture.income() < investiture_hint_until
	_next_level.text = UiText.NEXT_LEVEL % roundi(taln.leveling.next_cost())
	var ready_now: bool = taln.leveling.can_invest()
	if ready_now and not _ready_mark.visible and spawner.get_parent() is LaneMap:
		_notice.text = UiText.NOTICE_LEVEL
		_notice_left = struck_down_time
	_ready_mark.visible = ready_now

	_show_surges()
	_place_abilities()
	var toauma: Toauma = taln.toauma
	_draw_name.get_parent().visible = toauma.draw_enabled()
	_draw_name.text = UiText.DRAW_AMOUNT % roundi(toauma.draw_amount())
	_show_timer(_draw_state, _draw_fill, toauma.draw_cooldown_left, toauma.tuning.draw_cooldown)
	_effect_left = maxf(_effect_left - delta / maxf(Engine.time_scale, 0.001), 0.0)
	_effect.visible = _effect_left > 0.0
	var heave := taln.loadout.get_behavior(&"heave") as Heave
	_strain_hint.visible = not _effect.visible and toauma.strain < 1.0 and heave != null and heave.charges()

	for i in _pips.size():
		var f: float = clampf(toauma.strain - i, 0.0, 1.0)
		_pip_fills[i].size.x = PIP_SIZE.x * f
	var slice := spawner.get_parent() as BraizeSlice
	var strip_on: bool = lane_strip and slice is LaneMap and slice.current != null
	_strip.visible = strip_on
	_lane_task.visible = strip_on
	if strip_on:
		_show_strip(slice as LaneMap)
	elif slice is LaneMap and slice.current:
		_wave.text = _lane_lines(slice as LaneMap)
		var lane_field: String = _field_line(slice)
		if not lane_field.is_empty():
			_wave.text += "\n" + lane_field
	elif slice and slice.current:
		_wave.text = "%s\n%s" % [UiText.REGION % [slice.current.display_name, slice.current.tier, spawner.wave + 1],
				_objective(slice)]
		var field: String = _field_line(slice)
		if not field.is_empty():
			_wave.text += "\n" + field
		if _break_left > 0.0:
			_wave.text += "\n" + UiText.BREAK_CAUGHT % _break_kills
	else:
		var stations: String = UiText.STATION % [spawner.station_index + 1, _cycle_stations()]
		_wave.text = "%s   %s" % [stations, UiText.LULL if spawner.lull else UiText.WAVE % [spawner.wave + 1, spawner.tuning.waves]]
	_returns.text = UiText.RETURNS % Cycle.director().returns


## One row per Surge binding (P2-18): name, cost and key, its cooldown; an
## empty binding shows its key only.
func _show_surges() -> void:
	for i in _surge_names.size():
		var surge: SurgeBehavior = taln.loadout.get_surge_behavior(i)
		if surge == null:
			var passive: SkillDef = taln.loadout.passive_break() if i == SkillDef.Role.BREAK - 1 \
					and Cycle.director().aspect().shared_loop else null
			_surge_names[i].text = (UiText.BREAK_ROW_PASSIVE % [passive.display_name,
					UiText.BREAK_TRIGGERS.get(passive.id, "")]).strip_edges() if passive \
					else UiText.SURGE_EMPTY % UiText.SURGE_KEYS[i]
			_surge_names[i].add_theme_color_override(&"font_color", TEXT if passive else DIM)
			_surge_states[i].text = ""
			_surge_fills[i].size.x = 0.0
			continue
		if surge.shared_loop() and surge.skill.role != SkillDef.Role.NONE:
			_surge_names[i].text = _loop_row(surge) % [UiText.ROLES[surge.skill.role],
					surge.skill.display_name, UiText.SURGE_KEYS[i]]
		elif surge.shared_loop():
			_surge_names[i].text = UiText.SURGE_ROW_LOOP % [surge.skill.display_name, UiText.SURGE_KEYS[i]]
		else:
			_surge_names[i].text = UiText.SURGE_ROW % [surge.skill.display_name, roundi(surge.skill.investiture_cost),
					UiText.SURGE_KEYS[i]]
		var affordable: bool = taln.investiture.can_afford(surge.cost())
		_show_timer(_surge_states[i], _surge_fills[i], surge.cooldown_left, surge.skill.cooldown)
		var hold: float = taln.loadout.hold_progress(i)
		if hold > 0.0:
			_surge_states[i].text = UiText.OVERCHARGING
			_surge_fills[i].size.x = BAR_SIZE.x * 0.5 * hold
		_surge_names[i].add_theme_color_override(&"font_color", (AGONY_LIT if surge is Heave and (surge as Heave).star_ready else TEXT) if affordable else DIM)


func _place_abilities() -> void:
	# The notice sits under the field panel however many lines that has.
	var notice_panel: Control = _notice.get_parent().get_parent()
	notice_panel.position.y = _wave_panel.position.y + _wave_panel.size.y + PANEL_GAP
	var view: float = _abilities_panel.get_parent_area_size().x
	var centred: float = (view - _abilities_panel.size.x) * 0.5
	_abilities_panel.position.x = maxf(centred, _status_panel.position.x + _status_panel.size.x + PANEL_GAP)
	var rig: CameraRig = taln.loadout.camera_rig
	var left: float = lerpf(1.0, wide_view_panels, rig.wide_weight()) if rig else 1.0
	_wave_panel.modulate.a = left
	_abilities_panel.modulate.a = left


## Where the panels lie on the screen, those that show. The names over the
## setup spots keep clear of them (spec v1.33).
func covers() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for panel: Control in [_status_panel, _abilities_panel, _wave_panel, _notice.get_parent().get_parent()]:
		if visible and panel.is_visible_in_tree() and panel.modulate.a > 0.5:
			found.append(panel.get_global_rect())
	return found


## The side effect Toa'uma rolled shows for notice_time beside the Strain pips.
func _on_toauma_used(is_draw: bool, effect: Toauma.Effect) -> void:
	if effect == Toauma.Effect.NONE:
		return
	_effect.text = UiText.EFFECT_NOTE % [UiText.EFFECTS[effect],
			UiText.EFFECT_FROM_DRAW if is_draw else (UiText.EFFECT_FROM_TOAUMA if Cycle.director().aspect().shared_loop
					else UiText.EFFECT_FROM_SURGE)]
	_effect_left = notice_time


## What holding a Surge's button does, in its row.
func _loop_row(surge: SurgeBehavior) -> String:
	if not surge.holds_to_aim():
		return UiText.SURGE_ROW_LOOP_ROLE
	var heave := surge as Heave
	if heave and heave.star_ready:
		return UiText.SURGE_ROW_STAR
	return UiText.SURGE_ROW_LOOP_CHARGE if heave and heave.charges() else UiText.SURGE_ROW_LOOP_AIM


## Nine segments filling in Agony hue; the last full ones brighten. During
## Catalyze the committed cost is shown consumed from the top of the meter.
func _show_agony() -> void:
	var meter: AgonyMeter = taln.agony
	var per: float = meter.tuning.per_ninth
	var spent: int = 0
	if catalysis and catalysis.state == Catalysis.State.CATALYZE:
		spent = meter.tuning.budget_ninths - catalysis.budget_left
	for i in _segments.size():
		var f: float = clampf((meter.value - i * per) / per, 0.0, 1.0)
		_segment_fills[i].size.x = SEGMENT_SIZE.x * f
		var consumed: bool = i >= _segments.size() - spent
		_segment_fills[i].color = AGONY_SPENT if consumed else (AGONY_LIT if meter.is_locked else AGONY)


## The lane map's strip (spec v1.28): the next wave over it, and under it what
## the lane Taln is in asks for next, then the commander and the bargains.
func _show_strip(lanes: LaneMap) -> void:
	_strip.map = lanes
	_strip.lane = lanes.current
	_strip.taln = taln
	_strip.swarm = taln.loadout.swarm
	_wave.text = UiText.STRIP_WAVE % [lanes.wave_index + 1, ceili(maxf(lanes.wave_left, 0.0)),
			UiText.wave_text(lanes.lane_tuning, lanes.wave_index)]
	_lane_task.text = _strip_task(lanes, lanes.current)
	var field: String = _field_line(lanes, false)
	if not field.is_empty():
		_lane_task.text += "\n" + field


func _strip_task(lanes: LaneMap, lane: Region) -> String:
	if lanes.is_fallen(lane):
		return UiText.STRIP_FALLEN
	var outpost: LaneOutpost = lanes.front_outpost(lane)
	if outpost:
		var all: Array = lanes.outposts[lane]
		return UiText.STRIP_OUTPOST % [all.find(outpost) + 1, all.size(), UiText.outpost_need(outpost.open, outpost.on_taln, outpost.rest_left),
				roundi(_flat_distance(outpost.global_position)), _arrow_to(outpost.global_position)]
	if lanes.risen(lane):
		return UiText.STRIP_RISEN % [ceili(lanes.risen(lane).health_share() * 100.0), roundi(lanes.distance_to_site()),
				_arrow_to(lane.site.global_position)]
	if lanes.state == BraizeSlice.State.SIEGE:
		return UiText.STRIP_HOLDING % ceili(lanes.hold_left[lane])
	return UiText.STRIP_BREAKER % [ceili(lanes.hold_left[lane]), roundi(lanes.distance_to_site()), _arrow_to(lane.site.global_position)]


func _flat_distance(at: Vector3) -> float:
	return Vector2(at.x - taln.global_position.x, at.z - taln.global_position.z).length()


## The lane map's lines (P2-33): the Well and the next wave, then each lane's
## crowd and its breaker; the lane Taln is in is marked and shows the way to
## its breaker.
func _lane_lines(lanes: LaneMap) -> String:
	var hp: float = lanes.heart.hp if is_instance_valid(lanes.heart) else 0.0
	var rows: Array[String] = [UiText.LANE_WELL % [ceili(maxf(hp, 0.0)), roundi(lanes.lane_tuning.well_hp),
			lanes.wave_index + 1, ceili(maxf(lanes.wave_left, 0.0))]]
	rows.append(UiText.LANE_NEXT % [UiText.wave_text(lanes.lane_tuning, lanes.wave_index),
			UiText.wave_text(lanes.lane_tuning, lanes.wave_index + 1)])
	for lane: Region in lanes.regions:
		var here: bool = lane == lanes.current
		var crowd: Dictionary = lanes.pressure(lane)
		var crowd_text: String = UiText.LANE_CLEAR if crowd.count == 0 \
				else UiText.LANE_CROWD % [crowd.count, roundi(crowd.lead)]
		if crowd.ours > 0:
			crowd_text = UiText.LANE_OURS % [crowd_text, crowd.ours, roundi(crowd.front)]
		var breaker: String
		if lanes.is_fallen(lane):
			breaker = UiText.LANE_FALLEN
		elif lanes.front_outpost(lane):
			var outpost: LaneOutpost = lanes.front_outpost(lane)
			var all: Array = lanes.outposts[lane]
			breaker = UiText.LANE_OUTPOST % [all.find(outpost) + 1, all.size(), ceili(outpost.health_share() * 100.0),
					UiText.outpost_need(outpost.open, outpost.on_taln, outpost.rest_left),
					roundi(Vector2(outpost.global_position.x - taln.global_position.x, outpost.global_position.z - taln.global_position.z).length()),
					_arrow_to(outpost.global_position)]
		elif here and lanes.state == BraizeSlice.State.SIEGE:
			breaker = UiText.LANE_HOLDING % ceili(lanes.hold_left[lane])
		elif here:
			breaker = UiText.LANE_BREAKER_AT % [ceili(lanes.hold_left[lane]), roundi(lanes.distance_to_site()),
					_arrow_to(lane.site.global_position)]
		else:
			breaker = UiText.LANE_BREAKER % ceili(lanes.hold_left[lane])
		rows.append(UiText.LANE_ROW % [UiText.LANE_HERE if here else UiText.LANE_AWAY, lane.display_name,
				crowd_text, breaker])
	return "\n".join(rows)


## The Braize slice's objective line: the way to the breaker site, the
## siege's time left, or the open seals.
func _objective(slice: BraizeSlice) -> String:
	match slice.state:
		BraizeSlice.State.SIEGE:
			return UiText.SIEGE % ceili(slice.siege_left)
		BraizeSlice.State.FALLEN:
			return UiText.SEALS_OPEN % (slice.current.tier + 1)
	var site: Vector3 = slice.current.site.global_position
	return UiText.BREAKER_SITE % [roundi(slice.distance_to_site()), _arrow_to(site)]


## The slice's third line: whether the swarm sees Taln, the nearest
## commander, standing structures and the infected (each only when there is
## something to say).
func _field_line(slice: BraizeSlice, count_standing: bool = true) -> String:
	var parts: Array[String] = []
	var awareness: Awareness = taln.loadout.awareness
	if awareness and awareness.enabled:
		parts.append(UiText.AWARENESS[awareness.state])
	var rig: CameraRig = taln.loadout.camera_rig
	var commander: Vector3 = slice.nearest_commander()
	if rig and rig.is_locked():
		var lock: Vector3 = rig.lock_position()
		var dl: float = Vector2(lock.x - taln.global_position.x, lock.z - taln.global_position.z).length()
		parts.append(UiText.LOCKED % [roundi(dl), _arrow_to(lock)])
	elif commander != Vector3.INF:
		var d: float = Vector2(commander.x - taln.global_position.x, commander.z - taln.global_position.z).length()
		parts.append(UiText.COMMANDER % [roundi(d), _arrow_to(commander)])
	var structures: Structures = taln.loadout.structures
	var standing: int = structures.standing().filter(func(s: Structure) -> bool: return s.counted).size() \
			if structures else 0
	if standing > 0 and count_standing:
		parts.append(UiText.STRUCTURES % standing)
	var infected: int = taln.loadout.swarm.get_infected_count() if taln.loadout.swarm else 0
	if infected > 0:
		parts.append(UiText.INFECTED % infected)
	var boons: Boons = slice.get_node_or_null("Boons")
	if boons and not boons.owned.is_empty():
		parts.append(UiText.BARGAINS % ", ".join(boons.owned.map(func(b: BoonDef) -> String: return b.display_name)))
	return "   ".join(parts)


## An arrow for the direction from Taln to at, relative to where the camera faces.
func _arrow_to(at: Vector3) -> String:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return ""
	var forward: Vector3 = -camera.global_basis.z
	var to: Vector3 = at - taln.global_position
	var angle: float = atan2(forward.x * to.z - forward.z * to.x, forward.x * to.x + forward.z * to.z)
	var index: int = posmod(roundi(angle / (TAU / UiText.ARROWS.size())), UiText.ARROWS.size())
	return UiText.ARROWS[index]


func _cycle_stations() -> int:
	return Cycle.director().tuning.stations


func _show_timer(state: Label, fill: ColorRect, left: float, total: float) -> void:
	state.text = UiText.READY if left <= 0.0 else UiText.SECONDS % left
	fill.size.x = BAR_SIZE.x * 0.5 * (1.0 - clampf(left / total, 0.0, 1.0) if total > 0.0 else 1.0)


# --- layout ------------------------------------------------------------------

func _panel(parent: Control, preset: Control.LayoutPreset) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override(&"panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	panel.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, int(MARGIN))
	# Grow away from the anchored edge as rows are added, so nothing runs off screen.
	match preset:
		Control.PRESET_BOTTOM_LEFT:
			panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER_BOTTOM:
			panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
			panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		Control.PRESET_CENTER_TOP:
			panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 4)
	panel.add_child(box)
	return box


func _label(parent: Control, text: String, color: Color, size: int = 16) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row


## A flat bar: a dark track and a fill whose width callers set.
func _bar(parent: Control, color: Color, size: Vector2) -> ColorRect:
	var track := ColorRect.new()
	track.color = EMPTY
	track.custom_minimum_size = size
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(track)
	var fill := ColorRect.new()
	fill.color = color
	fill.size = size
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)
	return fill


func _build_status(root: Control) -> void:
	var box: VBoxContainer = _panel(root, Control.PRESET_BOTTOM_LEFT)
	_status_panel = box.get_parent()
	var health: HBoxContainer = _row(box)
	_label(health, UiText.HEALTH, TEXT)
	_health_fill = _bar(health, STONEWARD, BAR_SIZE)
	_health_value = _label(health, "", TEXT)
	var agony: HBoxContainer = _row(box)
	_label(agony, UiText.AGONY, TEXT)
	var meter := HBoxContainer.new()
	meter.add_theme_constant_override(&"separation", 2)  # The notches between ninths.
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agony.add_child(meter)
	for i in roundi(taln.agony.tuning.meter_max / taln.agony.tuning.per_ninth):
		var segment := ColorRect.new()
		segment.color = EMPTY
		segment.custom_minimum_size = SEGMENT_SIZE
		segment.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.add_child(segment)
		var fill := ColorRect.new()
		fill.color = AGONY
		fill.size = Vector2(0.0, SEGMENT_SIZE.y)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segment.add_child(fill)
		_segments.append(segment)
		_segment_fills.append(fill)
	_returns = _label(box, "", TEXT)
	var inv: HBoxContainer = _row(box)
	_label(inv, UiText.INVESTITURE, TEXT)
	_investiture_value = _label(inv, "", HONOR, 24)
	_investiture_hint = _label(inv, UiText.INVESTITURE_HINT, HONOR)
	var level: HBoxContainer = _row(box)
	_next_level = _label(level, "", TEXT)
	_ready_mark = _label(level, UiText.INVEST_READY, HONOR)


func _build_abilities(root: Control) -> void:
	var box: VBoxContainer = _panel(root, Control.PRESET_CENTER_BOTTOM)
	_abilities_panel = box.get_parent()
	for i in mini(taln.loadout.tuning.surge_bindings, UiText.SURGE_KEYS.size()):
		var surge: HBoxContainer = _row(box)
		_surge_names.append(_label(surge, "", TEXT))
		_surge_fills.append(_bar(surge, STONEWARD, Vector2(BAR_SIZE.x * 0.5, BAR_SIZE.y)))
		_surge_states.append(_label(surge, "", TEXT))
	var draw: HBoxContainer = _row(box)
	_draw_name = _label(draw, UiText.DRAW, TEXT)
	_draw_fill = _bar(draw, VOID_RIM, Vector2(BAR_SIZE.x * 0.5, BAR_SIZE.y))
	_draw_state = _label(draw, "", TEXT)
	var strain: HBoxContainer = _row(box)
	_label(strain, UiText.STRAIN, TEXT)
	for i in roundi(taln.toauma.tuning.strain_max):
		var pip := ColorRect.new()
		pip.color = EMPTY
		pip.custom_minimum_size = PIP_SIZE
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strain.add_child(pip)
		# A filled pip is Taln's Voidlight: dark core, teal rim (Art Direction).
		var fill := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = VOID_CORE
		style.border_color = VOID_RIM
		style.set_border_width_all(2)
		fill.add_theme_stylebox_override(&"panel", style)
		fill.size = Vector2(0.0, PIP_SIZE.y)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_child(fill)
		_pips.append(pip)
		_pip_fills.append(fill)
	_effect = _label(strain, "", VOID_RIM)
	_strain_hint = _label(strain, _strain_hint_text, DIM)
	_effect.visible = false


func _build_wave(root: Control) -> void:
	var box: VBoxContainer = _panel(root, Control.PRESET_CENTER_TOP)
	_wave = _label(box, "", TEXT, 18)
	_strip = LaneStrip.new()
	_strip.visible = false
	_strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_strip.visibility_changed.connect(func() -> void:
		((box.get_parent() as Control).get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color = PANEL_SOLID if _strip.visible else PANEL)
	box.add_child(_strip)
	_lane_task = _label(box, "", TEXT, 18)
	_lane_task.visible = false
	var notice: VBoxContainer = _panel(root, Control.PRESET_CENTER_TOP)
	(notice.get_parent() as Control).position.y += 56.0
	_wave_panel = box.get_parent()
	_notice = _label(notice, "", AGONY_LIT, 18)
