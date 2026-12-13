extends "res://checks/check_base.gd"

func _init() -> void:
	_run()

func _run() -> void:
	await frames(2)
	check("frames went by", true, "2 frames")
	check_near("a half is a half", 1.0 / 2.0, 0.5)
	manual("nothing to look at; this line shows the format")
	finish()
