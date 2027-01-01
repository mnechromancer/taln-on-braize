class_name SaveFile
extends RefCounted
## One JSON file of the player's: what he has, or what he has set (P2-149, spec
## v2.63). It is written beside the old one and only then takes its place, so a
## game that dies in the middle of it leaves one of the two whole. The one before
## it stays as well, for a file the disk has damaged. A file nobody can read is
## put aside under another name and never written over.

const NEW := ".new"
const BEFORE := ".before"
const BROKEN := ".broken"

enum Was { FINE, NOT_THERE, FROM_BEFORE, BROKEN }

## How the last read() went.
static var was: Was = Was.NOT_THERE


## Whether it is written.
static func write(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path + NEW, FileAccess.WRITE)
	if file == null:
		push_error("Can't write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	var how: Error = file.get_error()
	file.close()
	if how == OK and FileAccess.file_exists(path):
		how = DirAccess.rename_absolute(path, path + BEFORE)
	if how == OK:
		how = DirAccess.rename_absolute(path + NEW, path)
	if how != OK:
		push_error("Can't write %s: %s" % [path, error_string(how)])
	return how == OK


## What is in it, or nothing. version: what its schema_version has to be, 0 for a file that has none.
static func read(path: String, version: int = 0) -> Dictionary:
	was = Was.NOT_THERE
	if not FileAccess.file_exists(path):
		# It died between putting the old one away and the new one in its place.
		var late: Dictionary = _within(path + NEW, version)
		if not late.is_empty():
			was = Was.FINE
		return late
	var data: Dictionary = _within(path, version)
	if not data.is_empty():
		was = Was.FINE
		return data
	push_warning("%s can't be read. It stays as %s" % [path, path.get_file() + BROKEN])
	DirAccess.copy_absolute(path, path + BROKEN)
	data = _within(path + BEFORE, version)
	was = Was.BROKEN if data.is_empty() else Was.FROM_BEFORE
	# Or the next one written would put the broken one in the place of the good one.
	if data.is_empty():
		DirAccess.remove_absolute(path)
	else:
		DirAccess.copy_absolute(path + BEFORE, path)
	return data


static func _within(path: String, version: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	return data if version == 0 or int(data.get("schema_version", 0)) == version else {}
