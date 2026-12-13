extends SceneTree
## Hits a script error in async code, so quit() is never reached: the runner must stop it at once.

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var nothing: Node = null
	nothing.queue_free()
	quit(0)
