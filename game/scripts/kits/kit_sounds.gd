class_name KitSounds
extends Node
## What the four-kit run sounds like (P2-41): the lane's own sounds
## (LaneSounds.STREAMS), each played once from where it happened. Quieter
## farther off, and to its side. toggle_sound (M) turns them off and on.

const BUS := &"Lane"
const VOICES := 14
## The same cue again sooner than this is left out.
const GAP := 0.05

@export var tuning: LaneSoundTuning = preload("res://data/tuning/lane_sound_tuning.tres")

var taln: Node3D
var rig: CameraRig
## How often each was played.
var heard: Dictionary[StringName, int] = {}

var _voices: Array[AudioStreamPlayer2D] = []
var _next: int = 0
var _last: Dictionary[StringName, int] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer2D.new()
		voice.bus = BUS
		voice.max_distance = 1.0e6
		voice.panning_strength = 2.0 / maxf(ProjectSettings.get_setting("audio/general/2d_panning_strength", 0.5), 0.01)
		add_child(voice)
		_voices.append(voice)


func _exit_tree() -> void:
	for voice in _voices:
		voice.stop()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_sound"):
		var bus: int = AudioServer.get_bus_index(BUS)
		AudioServer.set_bus_mute(bus, not AudioServer.is_bus_mute(bus))
		get_viewport().set_input_as_handled()


func play(cue: StringName, at: Vector3, gain: float = 1.0, pitch: float = 1.0) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last.get(cue, -1000) < GAP * 1000.0:
		return
	_last[cue] = now
	heard[cue] = heard.get(cue, 0) + 1
	var gap: Vector3 = at - taln.global_position
	var camera: Camera3D = rig.view_camera()
	var side: float = clampf(camera.global_basis.x.dot(gap) / tuning.side_distance, -1.0, 1.0) * tuning.side_most
	var loud: float = gain * tuning.gain(cue) * tuning.at_distance(Vector2(gap.x, gap.z).length()) * LaneSounds.PAGE_LEVEL
	if loud < 0.01:
		return
	var voice: AudioStreamPlayer2D = _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = LaneSounds.STREAMS[cue]
	voice.pitch_scale = maxf(pitch, 0.05)
	voice.volume_db = linear_to_db(loud)
	var size: Vector2 = voice.get_viewport_rect().size
	voice.position = size * 0.5 + Vector2(side * size.x * 0.5, 0.0)
	voice.play()


## Heard whole wherever he stands: a stone that comes down, a wave.
func tell(cue: StringName, pitch: float = 1.0) -> void:
	play(cue, taln.global_position, 1.0, pitch)
