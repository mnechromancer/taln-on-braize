class_name ReportTuning
extends Resource
## The pause menu's and the bug report's numbers (spec v1.52). Values live in
## data/tuning/report_tuning.tres; the defaults here are deliberately zero.

@export_group("Pause")
## How long Start over and Quit wait for the second press.
@export_range(0.0, 20.0, 0.5, "suffix:s") var arm_seconds: float = 0.0

@export_group("Report")
## Where a report goes: it files the issue and holds the key to GitHub, so the
## game carries none.
@export var url: String = ""
## Which game it is from, as that address knows it.
@export var game: String = ""
## Seconds before a send that gets no answer is given up.
@export_range(0.0, 120.0, 1.0, "suffix:s") var timeout: float = 0.0
## The longest text it takes. The address takes 16 KB with everything in it.
@export_range(0, 12000, 100) var max_letters: int = 0
## Of the engine's error lines, how many go with it and how much of each.
@export_range(0, 20, 1) var errors_kept: int = 0
@export_range(0, 1000, 10) var error_letters: int = 0
