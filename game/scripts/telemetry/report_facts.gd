class_name ReportFacts
extends RefCounted
## What goes with a bug report beside the player's words (spec v1.52): the
## build, how the run stands and what it runs on. Flat, and short enough to
## read in the form before it is sent. Nothing that names the player or their
## machine's folders.


static func gather(station: GrayboxStation) -> Dictionary[String, Variant]:
	var facts: Dictionary[String, Variant] = {"version": build()}
	if is_instance_valid(station):
		facts.merge(station.report_facts())
	var screen: Vector2i = DisplayServer.window_get_size()
	facts["fps"] = roundi(Engine.get_frames_per_second())
	facts["screen"] = "%dx%d" % [screen.x, screen.y]
	facts["system"] = "%s %s" % [OS.get_name(), OS.get_version()]
	facts["gpu"] = RenderingServer.get_video_adapter_name()
	var errors: Array[String] = ErrorLog.lines()
	if not errors.is_empty():
		facts["errors"] = " | ".join(errors)
	return facts


## The project's version once it has one, and the commit it runs from where the
## game is played out of its repository.
static func build() -> String:
	var parts: Array[String] = []
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	if not version.is_empty():
		parts.append(version)
	var commit: String = head_in(ProjectSettings.globalize_path("res://").path_join("../.git"))
	if not commit.is_empty():
		parts.append(commit)
	return " ".join(parts) if not parts.is_empty() else "unknown"


## What a repository has checked out: seven letters of the commit, or the
## branch's name. A worktree's .git is a file that says where its own is.
static func head_in(git: String) -> String:
	var folder: String = git
	if FileAccess.file_exists(git):
		folder = FileAccess.get_file_as_string(git).trim_prefix("gitdir:").strip_edges()
	var path: String = folder.path_join("HEAD")
	if not FileAccess.file_exists(path):
		return ""
	var head: String = FileAccess.get_file_as_string(path).strip_edges()
	return head.trim_prefix("ref: refs/heads/") if head.begins_with("ref:") else head.left(7)
