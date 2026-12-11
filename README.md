# Aetheria · Dragonsong

Aetheria is an offline Windows action RPG. You begin in Lysmer as a level 80 Wizard. The harbor is home to twelve AI travelers and their mounts. Enter an expedition and four AI Wizards join you. Ten dungeons and eight raids are open from the start. In *The Last Constellation*, the party faces Vaelora alone through three phases.

## Play on Windows

[Download the Windows x64 game](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Aetheria-Windows-x64.zip), extract the archive to a folder, and launch `Aetheria.exe`. Keep `Aetheria.pck` beside it. The game runs offline after download.

![Lysmer in the native Windows build](Previews/Native-Lysmer.png)

| Control | Action |
| --- | --- |
| 1 | Hold for Starbolt. Hits restore mana. |
| 2 | Frostbind freezes and marks a group. |
| 3 | Falling Star shatters marked enemies. |
| 4 | Chain Lightning leaps between nearby targets. |
| 5 | Dragonsong calls Aurel at full charge. |
| WASD, arrows, right mouse | Move |
| Left mouse | Aim and cast Starbolt |
| Space / H | Mist Step / Crimson Tonic |
| Mouse wheel | Zoom the follow camera |
| J / I | Expeditions / Equipment in Lysmer |
| C / B / M | Wizard appearance / Stables / Mount |
| Esc / F11 | Pause / Toggle fullscreen |

Two bosses carry unique arcane foci. The Bell Diver's silver tuning fork gives Chain Lightning two more targets. Vaelora's Last Star increases Falling Star's damage against marked enemies. Equip a focus in Lysmer. The native save keeps your appearance, equipped focus, mount choice and victories between sessions.

## Graphics

The native renderer uses Godot Forward+ and Vulkan. Open **Esc → Graphics** to see the active GPU and enable hardware ray tracing on supported drivers. The Windows build was exercised on a GTX 1650 with ray tracing off. RTX 4080 performance and the hardware-traced image still need verification on a compatible device.

## Develop

Open `native/project.godot` in Godot 4.7.2. The playable scenes, animated models, materials, audio and expedition data are included. Install the matching Windows export templates and run `native/Build-Windows.ps1` with `-Godot` pointing to the editor executable. It writes the game to `Windows/`.

The native encounter and input checks run with `godot --headless --path native -- --qa`. They use a disposable profile. The higher-detail material sources and original illustrations live in `Art direction/` and `source/art/`. The original browser builds remain available in `Aetheria.html` and `archive/` for historical reference.

The Windows version is an early playable release. The characters use articulated procedural meshes. Several expeditions share architecture. See [project notes](PROJECT%20NOTES.md) for verified milestones.
