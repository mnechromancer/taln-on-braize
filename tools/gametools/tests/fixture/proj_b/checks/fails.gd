extends "res://checks/check_base.gd"

func _init() -> void:
	check("this one holds", true)
	check("this one does not", false, "on purpose")
	finish()
