# Blendini: the art workshop

One Docker image with Blender 5.2.3, the Godot the repo pins, Python (Pillow, numpy), git-lfs and a virtual screen. Every game
repo runs it the same way; what differs per game is in that repo's `gametools.toml` and `tools/blendini.d/`.

Never call a host Blender for repo work. Builds must come out the same on every machine.

## Running it

```
tools/gametools/blendini/blendini.sh <subcommand>      Git Bash, Linux, macOS
tools\gametools\blendini\blendini.ps1 <subcommand>     PowerShell
```

Repos that had a `tools/blendini/` before keep thin wrappers there, so `tools/blendini/blendini.sh` still works.

The repo is mounted at `/work`; pass repo-relative paths. The image (`gametools/blendini:godot-<version>`) builds on first
use and rebuilds itself when `Dockerfile`, `entry.sh` or `godot-versions.txt` changes. Docker Desktop must be running (`setup-windows.md`).

Every command echoes the real `blender` or `godot` line it runs, prefixed `»`. Quote that line when you report.

| Command | Does |
|---|---|
| `blendini versions` | what is in the box |
| `blendini build <asset>` | runs `<asset>/src/build_all.py` (or the only `build_*.py`) with `SRC` set and the kit importable |
| `blendini build <asset> build_wall.py` | a named build script |
| `blendini lint <model.blend>` | the repo's `[lint]` rules only; exits 1 on an error |
| `blendini export <model.blend> [out.glb] [force]` | lint, then export `.glb` beside the `.blend` |
| `blendini web [project] [debug\|release]` | the Web export, into `<project>/build/web/`; `blendini export debug` is the same |
| `blendini run <script.py> [-- args]` | any Blender Python script, headless |
| `blendini py <script.py> [args]` | plain Python (Pillow, numpy): sprite and sheet builds |
| `blendini test` | the repo's check suites (`godot/run_suites.py`; see `checks.md`). Takes its filters and flags |
| `blendini test <project>` | that project's `res://tests/run.gd` |
| `blendini check [project] <script.gd> [args]` | any headless Godot script |
| `blendini shot [project] <script.gd> [args]` | a windowed Godot script under the virtual screen, for pictures |
| `blendini import [project]` | Godot import; runs by itself when a model, picture or sound changed |
| `blendini blender ...` / `blendini godot ...` | raw tools |
| `blendini xvfb <cmd...>` / `blendini shell` | anything under the virtual screen / a bash prompt |
| `blendini help` | this list, plus the repo's own subcommands |

`[project]` is a folder holding a `project.godot`. Leave it out in a repo whose `gametools.toml` sets
`[blendini] project`.

A failing Blender script fails the command (`--python-exit-code 1`): a traceback is never a quiet success.

## Per-game settings: `gametools.toml`

```toml
[godot]
version = "4.8"               # the Godot this repo is on: a line of blendini/godot-versions.txt. The box is built with
                              # it, and the suite runner and host mode refuse another one
export_templates = "web"      # also put these export templates in the image; omit when the box never exports
web_preset = "Web"            # the export preset `blendini web` uses

[blendini]
project = "game"              # the default Godot project; omit in a repo with one project per slice
godot_cache = "volume"        # the box keeps its own Godot import cache in a Docker volume, so the Windows
                              # editor's .godot is never touched. Default "shared": the checkout's own .godot
cache_volume = "my-game-godot"   # that volume's name (default gametools-godot-<repo folder>)
docker_desktop = "D:\\Docker\\app\\Docker Desktop.exe"   # shown when Docker is not running
image = "my-game/blendini"    # another image tag, if a repo must have its own

[lint]                        # what `lint` and `export` enforce (blendini_kit)
backface_culling = true
origin_at_base = true
cell_footprint = false        # true for a game on a 1 m cell grid: footprints are whole cells on the grid
max_triangles = 0             # 0 for no limit
```

## A repo's own subcommands: `tools/blendini.d/<name>.sh`

A file `tools/blendini.d/audit.sh` becomes `blendini audit ...`. It is sourced by `entry.sh`, so it can use `say`,
`run`, `die`, `conf`, `take_project`, `res_path`, `import_if_needed`, `with_display`, `$GODOT_BIN`, `$BLENDER_BIN`,
`$PYTHON_BIN`, `$ROOT`, `$DEFAULT_PROJECT`; its arguments are in `"$@"`. Start it with a `# usage: blendini ...`
line, which `blendini help` shows. A repo's subcommand wins over a built-in of the same name.

`examples/blendini.d/` holds three (`bake`, `audit`, `shoot`) as patterns.

## The kit: `blendini_kit`

Build scripts get `tools/gametools/blendini/kit` on `sys.path`:

```python
# src/build_all.py — run with: blendini build <asset folder>
import os
import bpy
import blendini_kit as k

k.reset_scene()                                   # empty file, metric, 1 unit = 1 m
stone = k.flat_material("Stone", (0.55, 0.52, 0.48))   # sRGB in, backface culling on
# ... make meshes ...
k.snap_origin_to_base(obj)                        # origin to the base centre without moving the geometry
k.save_blend(os.path.join(SRC, "..", "rock.blend"))
k.export_glb(os.path.join(SRC, "..", "rock.glb"))  # lints first; refuses on an error
```

`k.report()` prints the notes and errors and returns the errors; `k.LINT.update(...)` overrides `[lint]` for one
script. `blendini run tools/gametools/blendini/kit/selftest.py` checks the kit against the Blender in the box.

A repo with its own helper module (palette materials, mesh builders) keeps it; the kit does not replace it.

## Without Docker

`blendini.sh` runs `entry.sh` directly on a host that has `blender` and `godot` on its PATH (or `$BLENDER` and
`$GODOT`), with the checkout as its root. `BLENDINI_HOST=1` asks for that even when Docker is running. Use it for
CI images and cloud sessions that already carry the tools; for art that ships, use the box.

## In a cloud session

`download.blender.org` is often closed to cloud containers. `blendini/cloud/cloud.sh setup` then builds a small image
with the same Blender version as a Python module from PyPI, and `cloud.sh build <asset>` runs a build script in it.
It has no Godot, lint or pictures.

## Moving to another Godot

1. Add the version and its two checksums to `blendini/godot-versions.txt` here, first line if new repos should use it.
2. In the game repo, change `[godot] version` in `gametools.toml`, open the project once with the new version, and run
   every suite.

See `quirks.md` for behaviours that cost time to find.
