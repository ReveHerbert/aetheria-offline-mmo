# Aetheria: Dragonsong

**Aetheria** is a serious, cold-toned fantasy action RPG prototype. Its offline realm recreates MMO rhythms with computer-controlled travelers and dungeon companions. The playable realm now uses a real Three.js 3D scene, high-angle oblique ARPG camera, free keyboard movement, and ground targeting by mouse. The renderer is bundled into the standalone game; it does not fetch code or art from a server.

## Play

Open `Aetheria.html` in a Windows desktop browser with WebGL 2 enabled. Choose your Wizard's appearance and enter Lysmer at level 80. The Wizard is the only playable class. Visit the travelers and their mounts in the harbor, then press J to enter one of 10 dungeons or 8 raids with four AI companions. The final raid pits your party against a single dragon in three phases.

Character appearance, mounts, and expedition progress save in that browser's local storage. The original painted 2D campaign is kept separately in `archive/Aetheria-Classic-Campaign.html`; its checkpoint is independent from the realm profile.

## Controls

| Action | Keyboard / mouse |
| --- | --- |
| Move | WASD, arrow keys, or right-click the ground |
| Zoom the overhead camera | Scroll the mouse wheel |
| Inspect a traveler in Lysmer | Left-click the traveler |
| Aim and cast Starbolt | Hold left mouse button |
| Automatically cast at a nearby foe | Hold F |
| Frost spell | Q |
| Falling Star | E |
| Call Aurel at full charge | R |
| Dodge | Space |
| Drink a health tonic | 1 |
| Open the group finder in Lysmer | J |
| Ride your selected mount | M |
| Customize your Wizard | C |
| Visit the stable | B |
| Pause | Escape or P |

## Project files

- `source/realm3d.js` manages the 3D scene, follow camera, and mouse targeting.
- `source/court3d.js` builds the stone courts, water, and architecture.
- `source/figures3d.js` models and animates Wizards, mounts, dragons, and aquatic creatures.
- `source/spells3d.js` draws combat effects and the floor markings that warn of incoming attacks.
- `source/vendor/three.min.js` is the locally bundled Three.js r160.1 runtime. Its MIT license is in the same directory.
- `source/game.js`, `source/realm.js`, and `source/instances.js` contain combat, AI, capital systems, and expeditions.
- `source/art/` contains the original illustrations; the 2D campaign is archived, while realm combat is rendered in 3D.
- `Previews/` includes desktop captures of Lysmer, the Drowned Belfry, Vaelora, and Winter Tide.
- Run `python -B tests/court3d.py` with Python, Playwright, and Chrome installed to verify offline movement, inspection, targeting, group entry, and 3D boss warnings. It writes captures and temporary browser data under `work/`.

## Build

With Node.js installed, run this from the project folder:

    node source/build.mjs

The default output is the standalone `Aetheria.html`. To stage a separate review build:

    node source/build.mjs ../work/Shadow-Review.html

The build embeds the code, runtime, fonts, audio, and artwork so the game can run offline from a local file.

## Current visual status

The playable 3D prototype uses a raised follow camera, moonlit stone courts, and animated procedural models. Several encounters share a layout. Character anatomy, dragon wings, materials, and movement still need a production art pass. Desktop performance on a dedicated GPU remains unmeasured.
