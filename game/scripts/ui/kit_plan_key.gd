class_name KitPlanKey
extends HBoxContainer
## What the small squares on the plans stand for (P2-131, spec v2.45), in one row
## beside the title of the screen where he picks a map. Colors as in KitPlan.

const APART := 16
const TEXT_SIZE := 14


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override(&"separation", APART)
	for what: Array in KitText.PLAN_KEY:
		var one := HBoxContainer.new()
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.add_theme_constant_override(&"separation", 7)
		one.add_child(Mark.new(what[0]))
		one.add_child(MenuLook.label(what[1], TEXT_SIZE, MenuLook.DIM))
		add_child(one)


class Mark extends Control:
	var what: StringName

	func _init(of: StringName) -> void:
		what = of
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(18.0 if of == &"lights" else 9.0, 9.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var middle: Vector2 = (size * 0.5).floor()
		match what:
			&"fortress":
				draw_rect(Rect2(middle - Vector2(2.0, 2.0), Vector2(5.0, 5.0)), KitLook.foe_light())
			&"clast":
				draw_rect(Rect2(middle - Vector2(3.0, 3.0), Vector2(7.0, 7.0)), KitLook.foe_light(), false, 1.0)
			&"well":
				draw_rect(Rect2(middle - Vector2(2.0, 2.0), Vector2(5.0, 5.0)), KitLook.PALETTE.color(&"honor"))
			&"lights":
				for i in 5:
					draw_rect(Rect2(Vector2(i * 4.0, middle.y - 1.0), Vector2(2.0, 3.0)), KitLook.PALETTE.color(&"honor" if i < 3 else &"sky"))
