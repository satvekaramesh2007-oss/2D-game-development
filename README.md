# 2D Game Starter

A 2D action-game starter for Godot 4.0 or newer. It includes the Pulse Warrior,
a playable arena, responsive movement, dash and pulse abilities, and animated
character states. No third-party addons or external dependencies are required.

## Run the project

1. Install Godot 4.
2. Import this folder in the Godot Project Manager, or open `project.godot`.
3. Run the project with **F6** for the current scene or **F5** for the main
   project scene.
4. Control the Pulse Warrior:
   - **WASD** — move in four directions.
   - **Space** — dash in the current movement direction (or facing direction).
   - **J** — send out a short-range pulse.

The pulse detects bodies in the `damageable` group that implement
`take_damage(amount)`. The player scene emits `pulse_hit(target)` when a target
is hit.

## Project layout

- `project.godot` — application, viewport, rendering, and input settings.
- `scenes/` — main arena, player, and collision-boundary scenes.
- `scripts/` — player movement, abilities, and procedural animation.
- `assets/art/` — sprites, textures, and other visual assets.
- `assets/audio/` — sound effects and music.
- `assets/fonts/` — font files.

Godot imports assets placed in the asset folders automatically. Generated editor
and import caches are excluded from version control.
