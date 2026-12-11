# Podyezd

First-person PS1-style horror set in a post-Soviet apartment block stairwell. Made in one night by two people and two AI agents.

- Engine: **Godot 4.8 stable** (standard build, not .NET). Both developers must use the same version.
- Design doc and shared contract: [AGENTS.md](AGENTS.md)
- Tasks: [Claude side](docs/tasks/claude.md), [Codex side](docs/tasks/codex.md)
- Plan review: [docs/PLAN_REVIEW.md](docs/PLAN_REVIEW.md)

## Structure (approved)

```
project.godot      engine config            — Claude side
core/              Game, Noise, Strings, tuning — Claude side
player/            player controller, flashlight, death — Claude side
items/             pickups, fuse box, intercom, doors, closets — Claude side
ui/                menu, HUD, overlays      — Claude side
data/strings.json  RU/EN texts              — Claude side
main.tscn          game scene assembly      — Codex side
world/             level, navmesh, menu backdrop — Codex side
monster/           monster scene and AI     — Codex side
fx/                PS1 post-process, lights — Codex side
audio/             sounds and audio manager — Codex side
scares/            scripted scare triggers  — Codex side
art/               shared assets + CREDITS.md
docs/              tasks and plan review
```

## Run

Open the folder in Godot 4.8 and press F5.

Before committing:

```powershell
godot --headless --path . --quit-after 120
```

The output must not contain `SCRIPT ERROR`, `Parse Error` or `Failed to load`.
