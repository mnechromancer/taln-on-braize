# Headless checks

A check suite is a Godot script that extends `SceneTree`, prints one line per check starting with `PASS` or `FAIL`,
and quits with its failure count as the exit code. `godot/run_suites.py` runs a repo's suites, each alone, and
decides which ones a change needs.

## Running

```
python tools/gametools/godot/run_suites.py                 every suite
python tools/gametools/godot/run_suites.py p2_16 meteor    suites whose name or path contains either
python tools/gametools/godot/run_suites.py --changed       only suites whose watched paths changed
python tools/gametools/godot/run_suites.py --changed main  the same, against a named branch or commit
python tools/gametools/godot/run_suites.py --list          what would run, what each suite covers and watches;
                                                           warns about a watch path that matches nothing
tools/gametools/blendini/blendini.sh test [same arguments] the same, inside the box
```

Needs Python 3.11 or newer. Godot is found from `--godot`, then `$GODOT`, then `[checks] godot` in
`gametools.toml`, then `godot` on the PATH.

Output is one line per suite, then the `FAIL` lines of any that failed and the path of its full log:

```
PASS  p2_16                          12.3s  41 checks
FAIL  p2_05                           8.1s  2 failed, exit code 2
        FAIL  the HUD shows the Draw  (got 0)
        log: /tmp/gametools-suites/<repo>/p2_05.log
TIME  S1-pipeline-look              300.0s  killed after 300s
ERR   p2_19                           0.9s  SCRIPT ERROR: Cannot call method 'x' on a null value.
```

- `TIME`: the suite ran past its limit and was killed.
- `ERR`: a script or parse error appeared. A suite that errors inside a coroutine never reaches `quit()`, so
  without this it would hang until the limit. Set `script_errors = "ignore"` for a suite that prints such lines on
  purpose.
- The exit code is 1 if any suite failed, 2 if `gametools.toml` is wrong.

`--jobs N` runs suites of different projects side by side (suites of one project share its `user://` files, so they
never overlap). `--fail-fast` stops at the first failure. `--json FILE` writes the results. `--real-time` drops the
fixed clock for every suite.

## Declaring suites: `gametools.toml`

```toml
[checks]
project = "game"                     # default project (else [blendini] project, else the repo root)
godot = ["D:/tools/Godot_v4.7.2-stable_win64_console.exe"]
fixed_fps = 60                       # each frame is exactly 1/60 s of game time and Godot doesn't wait between
                                     # frames, so "wait 90 seconds" takes a second or two. 0 = real time
timeout = 300                        # seconds per suite
discover = ["slices/*/tests/run.gd"] # every match is a suite; it watches the project folder it sits in
watch_all = ["src/swarm/", "game/project.godot"]   # a change here reruns everything under --changed
prepare = "editor"                   # cache build: "import" (default), "editor", "none". Runs when a project has
                                     # no .godot, and again when art in it is newer than the last build
base_copies = ["game/tools/checks/check_base.gd"]

[suites.p2_16]
script = "game/tools/checks/p2_16_checks.gd"
about = "bargains: the pool, offers, every effect hook"   # optional: shown by --list
watch = ["game/scripts/boons/", "game/data/boons/", "game/scripts/ui/boon_offer_menu.gd"]
timeout = 600                        # optional
real_time = true                     # optional: this suite measures against the wall clock
args = ["--seeds=1,2"]               # optional: passed after --
skip = "needs the Windows build"     # optional: listed, not run
```

`watch` is the rule "rerun this suite after changing ...", written as data. A pattern ending in `/` is a folder,
globs work (`game/data/**/*.tres`), anything else is one file or folder. A suite's own script is always watched. A
suite with no `watch` always runs.

`--changed` compares with the repo's default branch (`origin/HEAD`, or `[checks] base`) when it can find it, and
always includes uncommitted and untracked files.

## Writing a suite

`godot/check_base.gd` holds the shared part: `check(label, ok, detail)`, `check_near`, `manual`, `frames`,
`physics_frames`, `finish`. A `--script` run compiles before `class_name` globals and autoloads exist, so a suite
extends it by path, and the file must be inside the Godot project. Keep a copy there, list it under
`[checks] base_copies`, and refresh it with `run_suites.py --sync-base` (the runner notes a stale copy).

```gdscript
extends "res://tools/checks/check_base.gd"

func _init() -> void:
	_run()

func _run() -> void:
	await frames(2)
	check("rain on crust runs off", runoff > 0.9 * rain, "runoff %.2f of %.2f" % [runoff, rain])
	manual("the water reads as water at dusk")
	finish()
```

Suites that print `PASS`/`FAIL` lines and `quit(failures)` on their own work unchanged; the base class is for new
ones.

Rules that hold in every repo:

- Checks assert observable behaviour ("a pit holds water"), not implementation.
- A suite never touches the player's files: redirect saves and telemetry to `user://checks_*` first.
- A check that depends on the machine's speed says so in its label, so a slow runner's failure reads as that.
- What only a person can judge goes to `manual()`, and is tested with a rendered capture.
