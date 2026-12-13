---
name: godot-checks
description: How Unbroken's headless check suites are run and read - the shared suite runner (tools/gametools/godot/run_suites.py), which suites a change needs rerun (gametools.toml's watch lists), and what PASS, FAIL, TIME and ERR mean. Use before running or adding a check suite, and after changing game code to decide what to rerun.
---

# Check suites

Each milestone's checks are one script, `game/tools/checks/<id>_checks.gd` (CLAUDE.md lists what each covers).
`gametools.toml` names every one as a suite, with the paths whose changes mean it should run again. The full reference
is `tools/gametools/docs/checks.md`; read it before adding a suite.

```
python tools/gametools/godot/run_suites.py --changed     after a change: the suites that watch what changed
python tools/gametools/godot/run_suites.py               every suite (about 5 minutes)
python tools/gametools/godot/run_suites.py p2_16 meteor  suites whose name contains either
python tools/gametools/godot/run_suites.py --list        each suite, what it covers and watches
```

One suite without the runner: the console exe with `--headless --fixed-fps 60 --path game --script res://tools/checks/<file>.gd`.

- `PASS`: exit code 0 and no `FAIL` line. `FAIL`: the suite's own checks failed; the `FAIL` lines are printed.
- `TIME`: killed at the time limit (600 s). `ERR`: a script or parse error; the suite was stopped at once, since a
  check script that errors in a coroutine never quits.
- `--changed` compares with the merge base of the default branch and includes uncommitted work. A change under
  `src/swarm/`, `game/bin/`, `extern/` or to `project.godot` runs everything.
- Run suites one at a time (the default; no `--jobs`): they share `user://checks_meta.json`, and the frame-cost
  checks in p2_01 and p2_02 fail on a loaded machine.
- Report the runner's last line and each failing suite's `FAIL` lines verbatim. Lines marked MANUAL still need a
  rendered recording (CLAUDE.md).

When you add a suite, add its `[suites.<name>]` table (`script`, `about`, `watch`) in the same commit, and keep the
watch list in step with its "Rerun them after changing" note in CLAUDE.md. Existing suites keep their own `_check`
helpers; gametools' `check_base.gd` is there for new ones, not a reason to rewrite old ones.
