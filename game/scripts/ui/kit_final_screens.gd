class_name KitFinalScreens
extends RefCounted
## The screens of the Final Desolation (P2-177, KitFinal): before it, between two places,
## the one question, and how many years it was. They stand in KitMenu's column.

const WIDE := 870.0
const CARD_HIGH := 172.0
## So many of what he has given up are named beside each other.
const NAMED := 7

var menu: KitMenu
## It has just ended, and this is how it was.
var _ended: KitFinal.State


func _init(of: KitMenu) -> void:
	menu = of


## Whether it is open: for whoever has Held all nine, and for testers.
func is_open() -> bool:
	return menu.run.story.has_been_everywhere() or menu.run.story.tuning.try_on


func mode_card(screens: KitCampaignScreens) -> void:
	var now: KitFinal.State = KitFinal.kept()
	var best: int = Meta.state().final_best
	var far: String = KitText.counted(KitText.FINAL_ON % now.years()) if now else KitText.counted(KitText.FINAL_BEST % best) if best > 0 else KitText.FINAL_ASK if is_open() else KitText.MODES_SHUT
	screens._mode(KitText.FINAL, KitText.FINAL_LINE, far, &"final", KitLook.foe_light(), ask, not is_open())


func ask() -> void:
	var now: KitFinal.State = KitFinal.kept()
	menu._open(&"final", KitText.FINAL, "")
	menu._column.add_child(KitCampaignScreens._wrapped(KitText.FINAL_ABOUT, 16, MenuLook.TEXT, WIDE))
	var meta: Meta = Meta.state()
	if meta.final_best > 0:
		var facts: HBoxContainer = _facts()
		facts.add_child(MenuLook.fact(&"years", KitText.counted(KitText.FINAL_BEST % meta.final_best), KitLook.elite_gold()))
		facts.add_child(MenuLook.fact(&"fortress", KitText.counted(KitText.FINAL_PLACES % meta.final_places)))
	# He brings his kits as they are, so what he could still put into them comes first.
	var left: int = KitTree.points_left() if menu.run.story.has_been_everywhere() else 0
	if left > 0 and now == null:
		menu._row(KitText.counted(KitText.TREE_ROW % left), KitText.FINAL_SPEND, KitLook.elite_gold(), menu.campaign.tree.open.bind(ask), &"tree")
	if now:
		menu._row(KitText.FINAL_GO_ON % KitText.station(KitFinal.place(now).id).name, KitText.counted(KitText.FINAL_ON % now.years()), MenuLook.HONOR, go_on.bind(now), &"go_on")
	if menu.run.story.has_been_everywhere():
		menu._row(KitText.FINAL_BEGIN, KitText.CYCLE_OVER_LINE if now else "", MenuLook.HONOR if now == null else MenuLook.DIM, func() -> void:
			if now:
				meta.end_final(now.years(), now.legs)
			go_on(KitFinal.fresh()), &"final")
	else:
		menu._row(KitText.FINAL_TRY, KitText.FINAL_TRY_LINE, MenuLook.HONOR, func() -> void: go_on(KitFinal.fresh(true)), &"final")
	menu._row(KitText.BACK, "", MenuLook.DIM, menu.ask_start, &"back")
	menu._rows[0].grab_focus()


func go_on(of: KitFinal.State) -> void:
	if not of.offer.is_empty():
		_ask_offer(of)
		return
	var station: KitStation = KitFinal.place(of)
	if station.map == menu.run.layout.id and not menu.run.over and menu.run.hand == null:
		begin(of)
		return
	KitFinal.chosen = of
	Cycle.director().scene_override = KitMapLayout.scene_of(station.map)
	menu._start_over()


func begin(of: KitFinal.State) -> void:
	var run: KitRun = menu.run
	run.story.begin_final(of)
	run.story.final.break_due.connect(_ask_break, CONNECT_DEFERRED)
	run.show_place()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## A place is behind him, or it is over.
func ended(held: bool) -> void:
	var of: KitFinal.State = menu.run.story.final.state
	if held:
		go_on(of)
	else:
		_done(of)


# --- between two places -----------------------------------------------------------------

func _ask_offer(of: KitFinal.State) -> void:
	menu._open(&"final_gets", KitText.counted(KitText.CYCLE_YEARS % of.years()), "")
	_stands(of)
	var next: Dictionary = KitText.station(KitFinal.place(of).id)
	menu._column.add_child(KitCampaignScreens._wrapped(KitText.MARCH_NEXT % [next.name, next.rule], 16, MenuLook.TEXT, WIDE))
	menu._column.add_child(MenuLook.label(KitText.FINAL_GETS, 20, MenuLook.HONOR))
	menu._beside()
	menu._half = floorf((WIDE - KitMenu.APART * (of.offer.size() - 1)) / of.offer.size())
	for i in of.offer.size():
		var one: StringName = of.offer[i]
		_card(i, one, of, func() -> void:
			KitFinal.take(of, one)
			go_on(of))
	menu._into = menu._column
	if not of.only_try:
		menu._row(KitText.CYCLE_STOP, KitText.FINAL_STOP_LINE, MenuLook.DIM, menu._start_over, &"back")
	menu._rows[0].grab_focus()


## "312 down": what he would give up has done that much since he came.
func _has_done(_of: KitFinal.State, id: StringName) -> String:
	var many: int = menu.run.story.final.did().get(id, 0)
	return KitWorth.said(id, many) if many > 0 else ""


func _card(which: int, id: StringName, of: KitFinal.State, answer: Callable, done: String = "") -> void:
	var size := Vector2(menu._half, CARD_HIGH)
	if id == KitFinal.WELL:
		menu._add_row(MenuLook.card(KitText.FINAL_WELL[0], which + 1, size, &"well", KitText.FINAL_WELL[1], "", &"well", MenuLook.HONOR), answer)
		return
	menu.campaign.node_card(which, id if id != KitFinal.COMES_BACK else of.lost[-1], size, KitText.FINAL_BACK if id == KitFinal.COMES_BACK else done, answer)


## How it stands: the Well, how many places, how often he was down.
func _stands(of: KitFinal.State) -> void:
	var facts: HBoxContainer = _facts()
	facts.add_child(MenuLook.fact(&"well", KitText.MARCH_WELL % roundi(of.well * 100.0)))
	facts.add_child(MenuLook.fact(&"fortress", KitText.counted(KitText.FINAL_PLACES % of.legs)))
	facts.add_child(MenuLook.fact(&"fell", KitText.END_KILLS % KitText.grouped(of.kills)))
	facts.add_child(MenuLook.fact(&"down", KitText.downs(of.downs)))
	_without(of)


## What he has given up so far.
func _without(of: KitFinal.State) -> void:
	if of.lost.is_empty():
		return
	var line: HBoxContainer = _facts()
	line.add_child(MenuLook.label(KitText.FINAL_WITHOUT, 15, MenuLook.DIM))
	for id in of.lost.slice(maxi(0, of.lost.size() - NAMED)):
		var parts: PackedStringArray = String(id).split(".")
		line.add_child(MenuLook.fact(KitTree.icon(StringName(parts[0]), StringName(parts[1])), KitTree.words(StringName(parts[0]), StringName(parts[1]))[0], MenuLook.DIM))


# --- the question ------------------------------------------------------------------------

func _ask_break() -> void:
	var run: KitRun = menu.run
	var of: KitFinal.State = run.story.final.state
	if run.hand:
		run.hand.let_go()
	var hud := run.get_node(^"KitHud") as KitHud
	hud.visible = false
	menu._open(&"break", KitText.FINAL_ASK, "")
	menu._column.add_child(MenuLook.label(KitText.counted(KitText.FINAL_DARK % run.story.final.years()), 17, MenuLook.TEXT))
	var things: Array[StringName] = of.asking
	menu._column.add_child(MenuLook.label(KitText.FINAL_NO % roundi(KitFinal.TUNING.well_again * 100.0), 20, MenuLook.HONOR))
	menu._beside()
	menu._half = floorf((WIDE - KitMenu.APART * (things.size() - 1)) / things.size())
	for i in things.size():
		_card(-1, things[i], of, func() -> void:
			hud.visible = true
			run.story.final.go_on_without(things[i]), _has_done(of, things[i]))
	menu._into = menu._column
	menu._add_row(MenuLook.button(KitText.FINAL_YES, KitMenu.WIDTH, &"closed", yes_line(run.story.final.years())), func() -> void: run.finish(Cycle.Outcome.CLOSED))
	menu._rows[-1].add_theme_color_override(&"font_color", KitLook.foe_light())
	menu._rows[0].grab_focus()
	menu.wait_for_him(KitFinal.TUNING.waits)


## What it is worth if he stops here.
func yes_line(years: int) -> String:
	var best: int = Meta.state().final_best
	return KitText.counted(KitText.FINAL_YES_LINE % years if best == 0 else KitText.FINAL_YES_BEST % [years, best] if years <= best else KitText.FINAL_YES_LONGEST % years)


func _done(of: KitFinal.State) -> void:
	menu._open(&"end", KitText.counted(KitText.FINAL_DONE % of.years()), "")
	if not of.only_try and of.years() >= Meta.state().final_best and Meta.state().final_times > 1:
		menu._column.add_child(MenuLook.label(KitText.FINAL_DONE_BEST, 18, KitLook.elite_gold()))
	elif Meta.state().final_best > of.years():
		menu._column.add_child(MenuLook.label(KitText.counted(KitText.FINAL_BEST % Meta.state().final_best), 16, MenuLook.DIM))
	of.well = 0.0
	var facts: HBoxContainer = _facts()
	facts.add_child(MenuLook.fact(&"time", KitText.END_TIME % [int(of.seconds) / 60, int(of.seconds) % 60]))
	facts.add_child(MenuLook.fact(&"fortress", KitText.counted(KitText.FINAL_PLACES % of.legs)))
	facts.add_child(MenuLook.fact(&"fell", KitText.END_KILLS % KitText.grouped(of.kills)))
	facts.add_child(MenuLook.fact(&"down", KitText.downs(of.downs)))
	_without(of)
	menu.campaign.did(KitText.WORTH_POINTS, of.worth)
	menu._row(KitText.AGAIN, "", MenuLook.HONOR, func() -> void: go_on(KitFinal.fresh(of.only_try)), &"again")
	menu._row(KitText.TO_START, "", MenuLook.TEXT, menu._start_over, &"back")
	menu._rows[0].grab_focus()


func _facts() -> HBoxContainer:
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 24)
	menu._column.add_child(facts)
	return facts
