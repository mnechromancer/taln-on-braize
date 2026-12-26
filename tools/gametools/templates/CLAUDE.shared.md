# Shared rules (gametools)

Rules that hold in every game repo that uses gametools. A repo's own CLAUDE.md imports this file and wins where the
two differ.

## Stack

- Godot is pinned in `gametools.toml` (`[godot] version`). The same build is in the Blendini box.
- GDScript is statically typed: type every variable, loop variable and return. Untyped `for` variables break `:=`
  inference (`for y: int in n:`).
- Blender 5.2.3, only inside the Blendini box (`tools/gametools/docs/blendini.md`). Never a host Blender for repo work.
- Assets are built by scripts. The script is the source of truth; never hand-edit a file a script makes.

## Checks

- Behaviour that can be checked headless ships with a check suite (`tools/gametools/docs/checks.md`).
- After a change, run `python tools/gametools/godot/run_suites.py --changed`. Before a PR, run every suite.
- What a headless check cannot judge is listed as MANUAL and tested with a rendered capture.
- A suite never writes the player's files.

## Git

- Small commits with an imperative subject line.
- Never commit `.godot/`.
- Binary art is committed to plain git, without Git LFS. Line endings are LF (`templates/gitattributes`).
- gametools is vendored at `tools/gametools/` with `git subtree`. Don't edit it in place: change it in the gametools
  repo, then `git subtree pull --prefix tools/gametools <gametools repo> main --squash`.

## Working with the owner

- Terse, direct answers. No filler, hype or closing offers.
- For decisions, present the options with one marked as recommended, then act on the choice.
