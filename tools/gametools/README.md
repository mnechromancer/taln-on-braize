# gametools

Tooling shared by Jamison's Godot game repos, so a fix lands once.

| Part | What it is | Docs |
|---|---|---|
| `blendini/` | The art workshop: one Docker image with Blender 5.2.3, Godot 4.7.2, Python (Pillow, numpy) and a virtual screen; wrappers for Git Bash and PowerShell; `blendini_kit` for Blender build scripts | `docs/blendini.md`, `docs/quirks.md` |
| `godot/` | `run_suites.py`, which runs a repo's headless check suites with time limits and picks the suites a change needs; `check_base.gd`, the base class for new suites | `docs/checks.md` |
| `templates/` | `gametools.toml`, `.gitattributes`, shared CLAUDE.md rules, wrappers for the old `tools/blendini/` paths | |
| `agents/`, `skills/`, `.claude-plugin/` | The same knowledge as a Claude Code plugin: the `blendini` agent and the `blendini-pipeline` and `godot-checks` skills | |
| `examples/blendini.d/` | Game-specific subcommands, by example | |
| `tests/` | `python3 tests/test_gametools.py` | |

Merged from the three Blendini forks in friendsloppirates (the origin), timaeus and taln-on-braize. One image serves
every repo; a game says what is particular to it in a `gametools.toml` at its root.

## Using it in a game repo

Vendor it as a subtree, so Docker's build context and every cloud session have the files without another clone:

```
git subtree add --prefix tools/gametools https://github.com/mnechromancer/gametools main --squash
cp tools/gametools/templates/gametools.toml gametools.toml      # then edit
```

Update later with:

```
git subtree pull --prefix tools/gametools https://github.com/mnechromancer/gametools main --squash
```

Don't edit `tools/gametools/` inside a game repo. Change it here, run the tests, then pull.

Then:

```
tools/gametools/blendini/blendini.sh versions
python tools/gametools/godot/run_suites.py --list
```

## The Claude Code plugin

For local sessions (terminal, desktop app, VS Code), install once per machine:

```
/plugin marketplace add mnechromancer/gametools
/plugin install gametools@gametools
```

Cloud sessions don't load locally installed plugins, so each game repo also keeps short skills under `.claude/skills/`
that point at `tools/gametools/docs/`. A repo's own agents (personas, art direction) stay in that repo.

## Changing gametools

- `python3 tests/test_gametools.py` needs Godot on the PATH (or `$GODOT`). It needs neither Blender nor Docker: the
  Blender commands are checked as the command lines `entry.sh` would run.
- `blendini run tools/gametools/blendini/kit/selftest.py` checks the kit against the real Blender in the box.
- `Dockerfile` and `entry.sh` are fingerprinted together; changing either rebuilds the image on next use in every repo.
- Bump `VERSION` and add a line to `CHANGELOG.md`.

Private; all rights reserved.
