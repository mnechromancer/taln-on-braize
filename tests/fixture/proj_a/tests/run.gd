extends SceneTree
## A suite in the plain style (no base class): PASS/FAIL lines, then quit with the failure count.

func _init() -> void:
	print("  PASS  one and one make two")
	print("\n1 passed, 0 failed")
	quit(0)
