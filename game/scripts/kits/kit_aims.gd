class_name KitAims
extends Node
## Shows where a thing of his would go or stand, in every picture and not at every
## tick (P2-153): a quick screen shows two pictures and more to a tick, and he turns
## the view in each of them. What is shown is KitFx'.

## After the camera has moved, before whatever draws goes by it.
const AFTER_THE_CAMERA := 100

var run: KitRun


func _init(of_run: KitRun) -> void:
	run = of_run
	name = "KitAims"
	process_priority = AFTER_THE_CAMERA


func _process(_delta: float) -> void:
	if Cycle.director().station != run or not run.meteor():
		return
	# He first: where he throws himself is moved by it.
	if run.hand:
		run.hand.shows()
	var way: Dictionary = run.meteor().foreseen()
	var far: float = lerpf(1.0, 3.4, run.camera().far_share)
	if way.is_empty():
		run.fx.hide_way()
		run.fx.show_falls([], Vector2.ZERO, Color.WHITE)
	else:
		run.fx.show_falls(way.falls, Vector2(KitPillars.tuning.wide, KitPillars.tuning.rolls_wide), KitLook.kit_color(&"meteor"), far)
		run.fx.show_way(way.path, way.to, run.meteor().radius_at(way.speed), KitLook.kit_color(&"meteor"), way.bold, far)
