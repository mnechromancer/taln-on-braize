# Changelog

## 0.1.1 (2026-12-13)

- `run_suites.py`: a project is imported again when art in it is newer than the last import (a `.glb` swapped
  under a stale `.godot` loaded as null and failed the suite).
- `[suites.NAME] about`: one line on what a suite covers, shown by `--list`.
- `--list` warns about a watch path that matches nothing.

## 0.1.0 (2026-12-13)

First version, merged from the Blendini forks in friendsloppirates, timaeus and taln-on-braize.

- `blendini/`: one image (`gametools/blendini`) for every repo. `entry.sh` takes the default project, cache mode and
  lint rules from the repo's `gametools.toml`, and extra subcommands from `tools/blendini.d/`. Subcommands from all
  three forks: `build`, `export`, `lint`, `run`, `py`, `test`, `check`, `shot`, `import`, plus host mode.
- Every Blender call uses `--python-exit-code 1` (taln's and friendsloppirates' forks let a traceback pass).
- `blendini.ps1` prints `»` again (timaeus's copy printed `>` because it had lost its byte-order mark).
- `blendini_kit`: lint rules are settings (`[lint]`), not timaeus's cell grid hard-coded.
- `godot/run_suites.py`: from friendsloppirates' `run_tests.py` (time limits, stop on script error), plus suites and
  watch lists in `gametools.toml`, `--changed`, discovery, `--jobs`, JSON output.
- `godot/check_base.gd`, `docs/`, `templates/`, the Claude Code plugin, self-tests.
