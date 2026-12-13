extends SceneTree
## Base for a headless check suite. Copy this file into the Godot project (run_suites.py --sync-base keeps the copy
## fresh) and extend it by path, because a --script run compiles before class_name globals exist:
##
##     extends "res://tools/checks/check_base.gd"
##
##     func _init() -> void:
##         check("the pit holds water", depth > 0.0, "depth %.2f" % depth)
##         finish()
##
## For checks that need frames to pass, start a coroutine from _init and finish at its end:
##
##     func _init() -> void:
##         _run()
##
##     func _run() -> void:
##         await frames(2)
##         check("the scene loaded", root.get_child_count() > 0)
##         finish()
##
## Each check prints one line starting with PASS or FAIL, finish() prints the totals and quits with the number of
## failures, and manual() lists what a person still has to look at. run_suites.py reads exactly these.

var failures: int = 0
var passes: int = 0
var _manual: Array[String] = []


## One observable fact. `detail` is the measured value, shown whether it passed or not.
func check(label: String, ok: bool, detail: String = "") -> bool:
	if ok:
		passes += 1
	else:
		failures += 1
	print("%s  %s%s" % ["PASS" if ok else "FAIL", label, "  (%s)" % detail if detail != "" else ""])
	return ok


## Two floats within `tolerance` of each other, with both values in the detail.
func check_near(label: String, got: float, want: float, tolerance: float = 0.001) -> bool:
	return check(label, absf(got - want) <= tolerance, "got %s, want %s ± %s" % [got, want, tolerance])


## Something only a person can judge (a look, a flicker). Listed at the end; never counts as a failure.
func manual(what: String) -> void:
	_manual.append(what)


## Waits `count` process frames.
func frames(count: int = 1) -> void:
	for i: int in count:
		await process_frame


## Waits `count` physics frames.
func physics_frames(count: int = 1) -> void:
	for i: int in count:
		await physics_frame


## Prints the totals and quits with the failure count as the exit code.
func finish() -> void:
	if not _manual.is_empty():
		print("")
		for what: String in _manual:
			print("MANUAL  %s" % what)
	print("")
	print("%d passed, %d failed" % [passes, failures])
	quit(mini(failures, 125))
