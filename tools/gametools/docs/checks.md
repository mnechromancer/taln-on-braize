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
`gametools.toml`, then `godot` and `godot-<version>` on the PATH. When `[godot] version` is set, a Godot of another
version is passed over, and it is an error when only wrong ones are found. `--godot PATH` is used whatever it is, with
a note.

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
godot = ["D:/tools/Godot_v4.8-stable_win64_console.exe"]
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

## The check gate (Claude Code plugin)

With the `gametools` plugin installed, Claude Code checks Godot work as it goes, in any repo with a
`gametools.toml`:

1. **After each edit** to a `.gd`, `.tscn`, `.tres`, `.gdshader`, `.godot` or `.cfg` file, a background hook waits a few
   seconds for edits to settle, then runs `run_suites.py --changed <the commit the session started on>`. A red
   result wakes Claude with the failing lines. Nothing runs for a session that touches no Godot file.
2. **At the end of each turn**, if the session edited Godot files, the Stop hook waits for a running check, runs one
   if the last edit was never checked, and holds the turn (`GATE HELD`) while any suite is red. If Claude is held,
   changes nothing and stops again, the turn ends with `GATE RELEASED` and the red result in view.
3. **Status line**: `python <plugin>/hooks/gate.py status` prints `CHECKS 32/32`, `CHECKS 30/32 p2_14` or
   `CHECKS RUN`. To show it, point `statusLine.command` in `~/.claude/settings.json` at it (or call it from your
   own status script).

Runs are one at a time per repo, at below-normal priority, on `max_cores` cores (default 2). The gate uses the
repo's vendored `tools/gametools/godot/run_suites.py`, so it runs the version the repo pins. `ERR` from the runner
itself (bad `gametools.toml`, no Godot) holds the turn too: an error is never a pass.

Options (`/config`, or `/plugin` → gametools → configure): `gate_mode` `block` (default), `warn` or `off`;
`max_cores`; `stop_wait` (seconds the end of a turn waits for a running check); `godot`. The hooks run
`python` from PATH (3.11+). Logs and results stay in the plugin's data folder, not the system temp folder.
`python hooks/gate.py show` in the repo prints the gate's state.

A suite that was already red before the session started will hold the turn as soon as the session touches what it
watches. Fix it, mark it `skip = "why"` in `gametools.toml`, or set `gate_mode` to `warn` for that repo's sessions.
