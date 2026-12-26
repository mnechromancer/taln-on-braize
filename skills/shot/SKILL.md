---
name: shot
description: Take pictures of the game or a model with a windowed Godot script in the Blendini box, and look at them. Use to check how a model, material or scene looks after a change, or when asked for a screenshot or render from a game repo.
argument-hint: "<script.gd> <out folder> [args]"
---

# Take a picture

1. Find or write the shot script. It extends `SceneTree` (or is a scene's script), sets up the camera and light,
   waits a few frames, saves PNGs with `get_root().get_texture().get_image().save_png(...)` into one folder inside the
   repo, and quits. A repo `shoot` subcommand (`tools/blendini.d/shoot.sh`) is the existing pattern; use it when there
   is one (`blendini` tool, `subcommand: "shoot"`).
2. Run the gametools MCP tool `shot` with `script`, `out_dir` (repo-relative) and, where the repo has no default
   project, `project`. The tool returns the new pictures as images: look at them before saying anything about the
   look.
3. Describe what you see, plainly and specifically (light, silhouette, z-fighting, colour against the palette), and
   name each picture's path so Jamison can open it.

The `/shots` pane shows each picture next to the one it replaced, with the share of pixels that changed: point
Jamison to it when the change is one to judge by eye.

Pictures are proof, not deliverables: don't commit them unless asked. Keep `out_dir` out of the repo's tracked
folders (for example `tmp/shots/`, if `.gitignore` covers it).
