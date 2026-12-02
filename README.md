# 2D Game Starter

A 2D action-game starter for Godot 4.0 or newer. It includes the Pulse Warrior,
a playable arena, responsive movement, dash and pulse abilities, and animated
character states. No third-party addons or external dependencies are required.

## Run the project

1. Install Godot 4.
2. Import this folder in the Godot Project Manager, or open `project.godot`.
3. Run the project with **F6** for the current scene or **F5** for the main
   project scene.
4. Select **Level 1 Tutorial** in the main arena to play the guided training
   level, then continue to Level 2 after completing its objectives. The main
   arena also has a direct **Level 2: The Gauntlet** option. You can open
   `scenes/level_1.tscn` or `scenes/level_2.tscn` to run a level directly.
5. Control the Pulse Warrior:
   - **WASD** — move in four directions.
   - **Space** — dash in the current movement direction (or facing direction).
   - **J** — send out a short-range pulse.

Level 1 guides you through movement and dash before introducing a pursuer that
teaches proximity charging and a patrolling sentry for follow-up combat.
The scout appears after the movement objective, and the sentry appears after
the scout is defeated. The charged-attack objective completes only when a
charged pulse actually hits an enemy.
The tutorial tracks seven objectives: movement, dash, enemy approach,
proximity charge, charged attack, scout defeat, and sentry defeat. The HUD
advances as the existing player and enemy signals confirm progress and
displays a Level 1 victory panel after all objectives are satisfied. Choose
**Continue to Level 2** for the next arena or return to the main arena.
Enemy defeats are tracked even if a player defeats an encounter before its
objective prompt, so the tutorial can still progress without resetting.
The tutorial grants the player seven health for the training encounters; the
standard arena retains the default five health. Its HUD keeps the controls and
combat basics visible: use WASD to move, approach an enemy and stay within 180
pixels to charge, then press J near an enemy to release the pulse.

Level 2 reuses the existing player, enemies, boundaries, and combat HUD in a
separate gauntlet arena. Energy fields cycle through clearly marked warning,
active, and safe states at different rhythms; the amber warning phase gives
players time to move. Contact with an active field uses the player's existing
damage, dash, and invulnerability behavior. Dash through a field to avoid
damage, or take the safe routes around the marked zones. Hazard waves start
staggered, speed up after the first enemy is defeated, and overlap after the
second. The HUD calls out each escalation, and every new pattern starts with
a fresh warning phase. Enemy defeats progress the pattern; every 18 seconds,
hazard timing also adapts to performance. Sustained high health with few hits
gradually raises pressure, while low health or repeated hits eases it. Changes
are capped between calm, steady, and pressure patterns, each retaining a
readable warning. The HUD tracks the two-enemy objective, hazard encounters,
active-field entries, and hazard hits; hazard hits also inform the adaptive
difficulty.
Defeat both enemies to clear Level 2. The completion panel lets you replay the
gauntlet or return to the main arena; the Level 2 HUD's top-right button also
returns to the main arena. If the player is defeated, the same panel offers a
retry or return.

Enemies patrol or pursue the player when they enter their detection range and
deal contact damage. The Pulse Warrior starts with five health and has a brief
invulnerability window after being hit; a dash also avoids contact damage.
The HUD shows remaining health and pulse charge. Stay within 180 pixels of a
living enemy to fully charge the next pulse over 2.5 seconds; dashing pauses
charge gain, and moving away lets charge fade. A fully charged pulse glows gold
and deals double damage. Press **J** to release an expanding pulse: it damages
each enemy only once per attack, knocks enemies back, and displays their
remaining health. The attack animation and HUD report the damage dealt.
Uncharged pulses deal one damage (pursuers take two hits, while the patroller
takes three); a charged pulse deals two. The pulse detects bodies in the
`damageable` group that implement `take_damage(amount)`. The player scene emits
`pulse_hit(target)` and `attack_resolved(target, damage, charged)` when an
enemy is hit.

## Project layout

- `project.godot` — application, viewport, rendering, and input settings.
- `scenes/` — main arena, Level 1 tutorial, Level 2 arena, player, enemy, and collision-boundary scenes.
- `scripts/` — player movement, abilities, health, enemy behavior, HUD, and tutorial flow.
- `assets/art/` — sprites, textures, and other visual assets.
- `assets/audio/` — sound effects and music.
- `assets/fonts/` — font files.

Godot imports assets placed in the asset folders automatically. Generated editor
and import caches are excluded from version control.
