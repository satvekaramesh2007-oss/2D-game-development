# 2D Game Starter

A minimal 2D starter project for Godot 4.0 or newer. It includes a playable
main scene and a simple player controller; no third-party addons or external
dependencies are required.

## Run the project

1. Install Godot 4.
2. Import this folder in the Godot Project Manager, or open `project.godot`.
3. Run the project with **F6** for the current scene or **F5** for the main
   project scene.
4. Move the player with **WASD**.

## Project layout

- `project.godot` — application, viewport, rendering, and input settings.
- `scenes/` — main and reusable player scenes.
- `scripts/` — gameplay scripts.
- `assets/art/` — sprites, textures, and other visual assets.
- `assets/audio/` — sound effects and music.
- `assets/fonts/` — font files.

Godot imports assets placed in the asset folders automatically. Generated editor
and import caches are excluded from version control.
