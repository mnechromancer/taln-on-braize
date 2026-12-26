class_name ErrorLog
extends Logger
## Keeps the engine's last few error lines for a bug report (spec v1.52).
## Telemetry starts it with the game. Lines are kept once each, newest last,
## with the player's own folders taken out: a report leaves their machine.

const TUNING: ReportTuning = preload("res://data/tuning/report_tuning.tres")

static var _log: ErrorLog

## Errors can come from any thread.
var _lock := Mutex.new()
var _lines: Array[String] = []


static func start() -> void:
	if _log == null:
		_log = ErrorLog.new()
		OS.add_logger(_log)


## The kept lines, oldest first.
static func lines() -> Array[String]:
	if _log == null:
		return []
	_log._lock.lock()
	var kept: Array[String] = _log._lines.duplicate()
	_log._lock.unlock()
	return kept


## A line without the folders of the machine it came from.
static func scrub(line: String) -> String:
	var clean: String = line.replace("\\", "/")
	for place: String in ["res://", "user://"]:
		clean = clean.replace(ProjectSettings.globalize_path(place).replace("\\", "/"), place)
	for key: String in ["USERPROFILE", "HOME"]:
		var home: String = OS.get_environment(key).replace("\\", "/")
		if home.length() > 1:
			clean = clean.replace(home, "~")
	return clean


func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
		error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == Logger.ERROR_TYPE_WARNING:
		return
	var at: String = "%s:%d" % [file, line]
	# One raised by a script names the engine's own file: the script says more.
	for trace: ScriptBacktrace in script_backtraces:
		if not file.begins_with("res://") and trace.get_frame_count() > 0:
			at = "%s:%d" % [trace.get_frame_file(0), trace.get_frame_line(0)]
			break
	var said: String = scrub("%s %s" % [at, rationale if not rationale.is_empty() else code]).left(TUNING.error_letters)
	_lock.lock()
	_lines.erase(said)
	_lines.append(said)
	while _lines.size() > TUNING.errors_kept:
		_lines.remove_at(0)
	_lock.unlock()
