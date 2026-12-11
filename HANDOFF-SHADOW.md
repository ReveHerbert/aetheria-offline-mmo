# Shadow PC handoff

The project lives on the Seagate Portable Drive at `E:\Final Fantasy - Crystal Dominion\Aetheria`. Open `Aetheria.html` in Chrome or Edge to play. It is a standalone offline desktop game; no server is required.

## Active direction

Build a serious, cold-toned PC ARPG with a high-angle oblique Diablo-like camera and deep Wizard combat. This milestone moved Lysmer and dungeon combat from the old 2D Canvas presentation into a bundled Three.js WebGL scene. Wizards, traveling mounts, dragon companions and foes, projectiles, dungeon telegraphs, mouse-ground targeting, and the 3D camera are connected to the existing offline game loop.

The harbor and combat courts now have weathered slabs, gothic arches, cloth standards, lanterns, and water. The animated Wizards and creatures use procedural models. Continue with anatomy, gait, dragon wings, and distinct layouts for each expedition. The classic painted campaign is preserved in `archive/Aetheria-Classic-Campaign.html`.

## Source and build

- `source/realm3d.js` controls the camera and mouse picking. Architecture, characters, and combat effects live in `source/court3d.js`, `source/figures3d.js`, and `source/spells3d.js`.
- `source/vendor/three.min.js`: embedded Three.js r160.1 runtime; `source/vendor/three-LICENSE.txt` has its MIT license.
- `source/game.js`, `source/realm.js`, `source/instances.js`: combat, offline AI MMO simulation, dungeons, raids, companions, and mounts.
- From project root, run `node source/build.mjs` to create the standalone game.
- `Previews/` contains browser captures of the 3D capital and dungeon.
- `work/` holds ignored staging builds and browser profiles; keep it on Seagate.

Run `python -B tests/court3d.py` from the project root with Python, Playwright, and Chrome installed. This desktop check covers WebGL 2, traveler inspection, ground and enemy picking, the stable mount, the four-companion party, frost magic, and boss attacks. It saves offline captures at 1440 × 810 under `work/`. Test real-time performance separately on the Shadow GPU.

## Clone the game on Shadow PC

    git clone https://github.com/ReveHerbert/aetheria-offline-mmo.git
    cd aetheria-offline-mmo

Open `Aetheria.html` in your desktop browser to play. To rebuild after editing the sources, run `node source/build.mjs`.
