# Oriveldra Online 10.0.12

The desktop Full, desktop Lite and Web Lite exports are separate Godot projects. They share the arena rules but use different graphics, assets and save paths. The `native` directory in this repository is the earlier reference project.

Apply the patch from the studio directory that contains `Full/game`, `Lite/game` and `Web/game`. It targets the studio sources immediately before 10.0.12. To check a tree that already contains the changes, include `--reverse` with `--check`.

```powershell
git -c core.autocrlf=false -c core.whitespace=cr-at-eol apply --check $patch
git -c core.autocrlf=false -c core.whitespace=cr-at-eol apply $patch
```

In the arena, an eligible damage or healing event rolls the caster's critical chance. Computer fighters use 10%. Each successful roll picks an integer multiplier from 2 through 5 with equal probability. A Fervor surge and a critical use the larger multiplier. Delayed pulses retain the scale of the original cast. Healing is limited by missing health, damage by remaining health after shields. Neither the match timer nor the final duel weakens healing or shields.

## Checks

Use Godot 4.7.2. Set both APPDATA and LOCALAPPDATA to the same new disposable directory named `cypress-arena-<unique id>` for each studio test. Run the following in a separate PowerShell process. The project path and pack must refer to the same edition.

```powershell
& $godot --headless --audio-driver Dummy --path $game --main-pack $pack --resolution 1440x810 --script $arenaCheck
node $browserCheck $exportedWebFolder $screenshots $browserExe arena
```

- `checks/oriveldra_arena.gd` exercises both teams, direct hits, healing, Fervor overlap and delayed chants. It also checks flag rules under controlled conditions, a live simulation and the return to town.
- `checks/oriveldra_browser.cjs` requires Playwright. It serves the exported files on loopback, blocks off-site requests and records screenshots in a new browser session. Review the screenshots for navigation and layout. The software renderer does not measure hardware performance.
- `checks/arena_bursts.gd` and `checks/arena_clock.gd` target the reference project only. Use its own empty `work/checks/triadplay-<unique id>` profile for each script and append `-- --study`.
