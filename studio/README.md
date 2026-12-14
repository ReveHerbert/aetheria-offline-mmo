# Oriveldra Online 10.0.17

Apply `oriveldra-10.0.17.patch` at the studio root after 10.0.16. In town, Tab opens the PvP lobby against local AI. Shift+Tab opens the commands menu with Instances. I is unbound. Tab still selects the next target in battle. Hold the left mouse button and move to turn either camera. Release to stop turning. Home restores the angle. A quick tap still selects or moves according to the active camera.

Visible characters now have passive labels. The active target keeps the detailed health bar. The camera walk checks the new bindings and drag gestures with disposable profiles. The browser test uses a local export, switches cameras from the 3v3 pause panel and records the result of a left drag.

## Oriveldra Online 10.0.16

Apply `oriveldra-10.0.16.patch` at the studio root on top of 10.0.15. All three builds include the MMO camera and the hub score. In instances and arenas, 8 casts a personal ward and 9 stuns nearby enemies. H drinks one personal potion. Elite waves can refill it.

`checks/oriveldra_camera_walk.gd` runs against each exported PCK. Set APPDATA and LOCALAPPDATA to the same new absolute cypress-lens-<unique id> directory. Run Godot 4.7.2 with `--headless --audio-driver Dummy --main-pack <pack> --script <test> -- --lens-proof`. It injects menu inputs with the simulation frozen, captures framing and exercises the three actions with controlled health and positions. For local screenshots use a windowed 1280×720 run without the headless flag when the game is closed.

## Oriveldra Online 10.0.15

Use Esc → Options → Camera in town. In PvE and arena fights, open Pause and select Camera. ARPG is the default. MMO uses the mouse or right stick to orbit and Home, double right-click or R3 to recenter. Ground clicks remain movement commands in ARPG. In MMO they leave the current attack and movement alone. Both views support double-click and drag down to dive. The arena lobby portrait, sailing and standalone tables keep their own cameras.

The source patch for 10.0.14 is `oriveldra-10.0.15.patch`. Apply it once at the studio root with the flags below, copy the new track as described under Paper Moons and reimport before export. The game stores the view in the local profile for each edition. Free Flight keeps its choice only during the session.

Run `checks/oriveldra_camera.gd` with the headless command below, replacing the profile prefix with `cypress-camera-` and appending `-- --integrated` after the script. It checks the lens, movement, collision, orbit, player position and mounted sightlines, plus the real menu, save failure, scene reload and arena pause. Only run it with fresh test directories.

## Upgrading from 10.0.13 to 10.0.14

The desktop Full, desktop Lite and Web Lite exports are separate Godot projects. They share the arena rules but use different graphics, assets and save paths. The `native` directory in this repository is the earlier reference project.

Apply `oriveldra-10.0.14.patch` from the studio directory that contains `Full/game`, `Lite/game` and `Web/game`. The patch targets 10.0.13 and includes the complete three-edition changes, including the version stamps. The earlier `trios-10.0.14-lite.patch` is a prototype. Skip it on a clean 10.0.13 tree. If it was already applied, reverse that prototype before applying the complete patch. To check a tree that already contains the changes, include `--reverse` with `--check`.

```powershell
git -c core.autocrlf=false -c core.whitespace=cr-at-eol apply --check $patch
git -c core.autocrlf=false -c core.whitespace=cr-at-eol apply $patch
```

In the arena, an eligible damage or healing event rolls the caster's critical chance. Computer fighters use 10%. Each successful roll picks an integer multiplier from 2 through 5 with equal probability. A Fervor surge and a critical use the larger multiplier. Delayed pulses retain the scale of the original cast. Healing is limited by missing health, damage by remaining health after shields. Neither the match timer nor the final duel weakens healing or shields.

In 3v3 each wizard starts with 10,320 health. A direct burst that removes health opens a three-second opportunity on the target. Teammates can match its tier on direct hits. An inherited tier cannot refresh the timer. A higher independent burst takes over, and a burst heal that restores health clears the opportunity. The marks on the portraits identify a follow-up you can take (Hit), one for a teammate (Ally) or danger to your team (Risk). They disappear when there is nobody left to follow up. The 90-second limit and remaining-health tiebreaker are unchanged.

Each 3v3 AI fighter owns a Fervor counter. Accepted casts build stacks and a surge grants at least ×3 on the cast, with the same ×5 ceiling. Bots retain their normal baseline power. Attackers weigh visible health, shields and burst opportunities before aiming. Windups already underway keep their original target. Healing bots keep their spell history when the player switches between offensive classes.

In 10v10 Capture, when both flags are stolen, a ×5 hit that removes at least 8% of the carrier's maximum health after absorption knocks the flag loose. The former carrier waits three seconds to reclaim it. Other players can touch it immediately. Simultaneous hits are resolved at the end of the tick. The closest eligible wizard on the ground plane wins the pickup, with defenders winning an exact tie. Carriers can use Mist Step to escape roots. Arrows below the score lead to the next objective relative to the player or the ally being followed.

## Checks

Use Godot 4.7.2. Set both APPDATA and LOCALAPPDATA to the same new disposable directory named `cypress-arena-<unique id>` for each studio test. Run the following in a separate PowerShell process. The project path and pack must refer to the same edition.

```powershell
& $godot --headless --audio-driver Dummy --path $game --main-pack $pack --resolution 1440x810 --script $arenaCheck
node $browserCheck $exportedWebFolder $screenshots $browserExe arena
```

- `checks/oriveldra_arena.gd` exercises both teams, direct hits, healing, Fervor overlap and delayed chants. It also checks flag rules under controlled conditions, a live simulation and the return to town.
- `checks/oriveldra_flags.gd` checks both flag carriers, contested pickups, late survivors and obstacle clearance on all eight maps. Use the same headless command with a fresh profile. Set `ORIVELDRA_FLAG_MAPS=8` for full-length simulations and `ORIVELDRA_FLAG_PILOT=1` for an active runner using movement, targeting, dash and spell keys. Without the pilot, the local player stands still.
- `checks/oriveldra_flag_hud.gd` uses a fresh profile and requires `-- --free-flight` after the script. It checks flag directions, distances and timers. Omit `--headless` for 1280 × 720 reference shots in the temporary profile directory. The test window stays offscreen.
- `checks/oriveldra_trios.gd` runs controlled cast, targeting and role-change checks. Set `ORIVELDRA_TRIOS` to a number from 1 to 96 to run complete matches first. Set `ORIVELDRA_TRIOS_FIRST` to the starting match index to reproduce a specific batch of maps, schools and random seeds. Each run writes its own trios.json in the temporary profile directory.
- `checks/oriveldra_trio_hud.gd` uses the same invocation as the flag HUD test. It checks both teams' marks, the heal response and the death of the last available partner. For a Web Lite smoke test pass `trios` as the last argument to the browser check.
- `checks/oriveldra_browser.cjs` requires Playwright. It serves the exported files on loopback, blocks off-site requests and records screenshots in a new browser session. Review the screenshots for navigation and layout. The software renderer does not measure hardware performance.
- `checks/arena_bursts.gd` and `checks/arena_clock.gd` target the reference project only. Use its own empty `work/checks/triadplay-<unique id>` profile for each script and append `-- --study`.
## Paper Moons • After Hours

Copy studio/art/soundings/00.ogg into game/art/soundings/00.ogg in Full, Lite and Web before importing. Keep the existing stream UID. The hub uses the same music director, transitions and sound settings. The offline arrangement is in soundtrack/paper_moons.py and the reference recording in native/art/soundings/00.ogg stays unchanged.

Test checks/oriveldra_hub_music.gd with the headless command above. Give APPDATA and LOCALAPPDATA a shared disposable cypress-sound-<unique id> directory and set ORIVELDRA_HUB_MASTER to the absolute path of the new studio recording.
