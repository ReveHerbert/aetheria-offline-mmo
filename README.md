# World of Wizardry Online 10.0

This edition is a local Windows RPG. Ride out from Stillwater College, explore the castle or take a party into a dungeon or raid. All other characters run locally.

## Blue Hour

Press I for instances, J for equipment and C for your wizard. The town journal now includes the Castaway Table, Arcana of the Tides and Twin Lights. Open the arena lobby with O, then G for the Strait, a local ten-a-side battle over three beacons. In the stables, B, see the Cathedral Ray, Fenwarden, Solstice Ray and Rimewood Hart. Esc → Graphics includes Soothing mode for softer camera movement and spell impacts.

Your team earns 10 XP per enemy, plus completion awards. Open Six Moons from the equipment sheet to inspect 180 ranks and 54 permanent upgrades. The first XP gain starts a six-calendar-month period in UTC. Old chests and selections are preserved. In PvE, each party member gets one automatic revival per attempt.

## The Tide Compass

Open **Aube.html** and choose **Delta** to plan a Twin Lights crossing offline. Pick a starting point and a destination among the two lighthouses, four tidewells and twelve towers. The circle marks your start and the diamond marks your goal. Click any landmark to move the destination, or use **Inverser** to plan your return. The chart follows the game's paths and shows distance in metres. It cannot predict enemy positions.

In the fight, press **V** or D-pad down to survey the map. A pearl star means the well is ready. The first captain there recovers up to 10% health and moves 35% faster for eight seconds. The gold dial fills over 42 seconds.

## Blackbriar

In five-person dungeons and twenty-person raids, run or dash across the gold edge of the roots before the thorns close. Each miss increases the next party hit. One escape clears the accumulated damage bonus. Direct and Voyage share this mechanic in the boss room. Grand Raid retains the Drowned Toll.

## The Drowned Toll

Select Grand 40 in the Raids journal to fight any of the eight bosses alongside 39 AI companions. Each Toll threatens two of the eight groups. Damage the boss and heal wounds to weaken the blow and break the chain of echoes. Grand Raid has separate records for Standard and High Tide. Direct and Voyage keep twenty-person rosters.

## The Watch

The combat HUD uses engraved portraits, paired health and mana bars, a compact action bar and separate target frames. In arenas, hover an icon to inspect its spell and click the sixth icon to dash.

## The Three Reliquaries

Press **N** in town to fight for three enlarged, independent pools in Crown of Beacons. The inlaid leaves trace the capture line. Hold **1** as a healer to mend the selected wounded ally or the weakest available patient. Right-click a foe to repeat the heal. Use **2** to keep a direct heal on your selection.

The seven riding dragons plant broader feet, fold their limbs in flight and trail a three-section spine through a turn.

## The two veils

Open **T** and press **F7** for **Veilwarden** or **F8** for **Silkblade**. Both also appear in the arena lobby. Bind souls with Pale Edge or Funeral Toll, then release them with Reaping Arc to recover health. Last Crossing hits harder against enemies below 35% health. As a Silkblade, set Smoke Seal, dash, then cast Silk Guillotine or Night Parade within three seconds. Only the first successful finisher consumes Afterimage. Both styles use five instant spells and share equipment with their parent schools.

## The Tide Garden

The four irregular footprints use one polar lookup for rendering and combat. The inner refuge and overlapping choir keep their existing safe zones. Growth follows the cast clock. The 37 mounts trace paired streamlines from their recent positions in flight.

Open U in town for 65 original orders built on the existing schools and paths. Each combines two instant casts into a signature from seven families of effects. Healer output doubles, capped at missing health. Damage criticals start at 10% without an oath. Press N in town for a local, unranked battle over three capture points with the game's wizards. X toggles the pipe while on foot in the capital.

## The Litanies

Your casting hand, the flight of each spell and its impact share a light cue. Holy wings, thorned vines, frost splinters and solar eclipses unfold around the target. At the college try **T**, **0**, then **3** and **5** for Cometfall and Supernova.

The new effects run on the existing Magic clock. Four active reliefs and two local lights are shared across the player's casts. No extra light sources are added for bots. Run checks/litany.gd on a disposable free-flight profile to exercise all seventeen spell sets and five arena slots.

## The Black Moon

At college press **O**, cycle to **5v5** with **Tab** and press **Enter**. Each format has its own local ladder. Arena armour is tuned separately for each team size. Other wizards have their own spells and specializations. The healing meter reports effective restoration.

In Endless Tide, the warning starts at 70% combined enemy health or after five seconds, eleven on elite waves. Up to two waves can be active. Rewards and recovery follow wave order even if you clear the reinforcements first.

## Footfalls on the Meridian

Start, stop and turn to see how wizards shift their weight. From Tideglass Hall take the compass rose to the moving stair. Boots follow the tread positions as the stair turns. These adjustments leave the navigation pivot and casting speed untouched.

## The four watches

Each raid column shows the lowest remaining health of a living member. The amber diamond signals 25% health or less. As a healer, click the Roman numeral to select that ally or use **L2 / LT + D-pad Up or Down** to cycle between injured groups. Use spell 2 to heal, or click the selected portrait for Auto. You keep your enemy target.

## Reading a fight

The strip above your expedition spells follows your class. Check the key on the left for an available follow-up and the gold gauge on the right for ultimate charge. The timer shows when the earliest mark in reach will fade. For an Arcane wizard it subtracts Falling Star’s travel time before you cast, then counts down to impact. Healers see the selected patient or the ally due for the next automatic heal. A legendary barrier takes priority while it lasts.

## 4K UHD

Choose **Esc → Graphics → 3D resolution → 4K UHD**. At 1920 × 1080 and 2560 × 1440 the game renders the 3D scene at 3840 × 2160 before downsampling. At 3840 × 2160 the game uses the full display resolution. The HUD stays at display density. The top banner gives the output size and the new row gives the 3D size. The game preserves aspect ratio, caps supersampling at 2× per axis and keeps higher resolutions at native scale. **Native** is the default. Free Flight keeps this choice for the current session only.

## Build and play

Open `native/project.godot` with Godot 4.7.2 and press F5. For a Windows build, install the matching Windows export templates and run the following command from the repository root in PowerShell.

```powershell
./native/Build-Windows.ps1 -Godot "C:/path/to/Godot_v4.7.2-stable_win64_console.exe"
```

Launch `Leviathan/World-of-Wizardry-Online-10.0.exe` with the matching PCK beside it. Free Flight.cmd lets you explore without loading or saving your profile. The 3.x–7.x Windows builds share a profile, so close other builds before starting. The Windows folder and downloads in the older release notes below predate Leviathan Rising.

[English controls](Leviathan/PLAY.txt) · [Guide en français](Leviathan/LIRE-MOI.txt)

## Leviathan Rising

* **Vespers at Stillwater** adds weathered baroque arches, copper domes and shell inlays to the college, a drowned abbey on the raid horizon and a matching bronze treatment for menus. To rebuild the three meshes, run the Godot editor headlessly with `--path native --script res://tools/vesper_basilica.gd`.
* **Hub controller support** uses the left stick to walk and the right stick to orbit in MMO or zoom in ARPG. Press R3 to reset, Cross/A to interact, Square/X to dash or jump and Triangle/Y to ride or dismount. Options/Start pauses. Choose **Stick dead zone** to adjust drift. Press **D-pad Up** or **Select** for Commands. Navigate with the D-pad, choose with Cross/A and go back with Circle/B. In Instances, use L1/R1 or LB/RB for dungeons and raids. Right leads to the route and difficulty controls. Press Cross/A on a destination to review the entry button, then confirm to start. In flight, squeeze R2/RT to climb or L2/LT to descend. Light pressure trims altitude, full left trigger dives. Release both to hover. Keep keyboard and mouse for other menus.
* **Contextual controls** follow the active device in the hub and on the pause screen. D-pad Left opens the gates while exploring. In Pause use Up / Down to highlight a command, Cross/A to select and Circle/B to resume. Leaving the party or quitting with the controller takes a second press to confirm. In Edit HUD Layout, use the shoulder buttons to select a frame, D-pad to move it, hold Square/X for ten-pixel steps, Cross/A to apply or Circle/B to discard.
* **Combat controller support** uses D-pad Left / Right to cycle enemies. As a healer, use Up / Down for Auto, self and living allies. Your attack target stays selected. Cross/A (hold to repeat), Circle/B, Triangle/Y, L1/LB and R1/RB cast spells 1–5. Square/X dashes or jumps during cooldown. In expeditions, L3 uses a tonic and holding Select near a fallen ally attempts a revive. For damage classes, Up orders focus fire and Down requests a heal. In the arena lobby, change format with Left / Right and start with Cross/A. After a match, Cross/A replays, Select returns to the lobby and Circle/B leaves.

* **Tab** or **Commands** opens the hub controls. Move the pointer to the bottom edge for a temporary view, or over the compass for practice spells. Tab still selects enemies in combat.
* **Waves 5** and **Waves 20** on the hub bar launch Endless Tide. Enemy damage grows 16% per wave at first. From the first elite onward, the next pack has 26% more total health, even on a patrol. After 40 increases each curve switches to quadratic growth. There is no final wave. Every third wave brings an elite and a permanent 40 XP reward increase for that run, on top of the usual 5 XP increase.
* **J → Dungeons** has three new five-wizard encounters. The Pearl Engine unlocks Pearlcoil, The Moth Cathedral unlocks Luna of the Veil, and Kiln of the Sun unlocks the Ashen Jackal. Alternatively reach 450, 1,800 or 3,300 seasonal XP respectively.
* **B → Size** changes stature in the stable. Grand and Titan dragons are five times their earlier scale around the main hub. Crossing a portal temporarily returns them to travel size. Classic stays compact.

## First encounter

* Open the journal with **I**. Choose **Direct** for a single room with the boss and guards, or **Voyage** to cross two bridges first. The thirteen dungeons and eight raids keep separate best times for both routes.
* Party members choose targets, heal and advance on their own. Watch an ally if you fall. Nearby companions can attempt one rescue per room.
* **O** opens the arena lobby. Use **Shift+O** to enter a fight between three teams of two. **Y** and **Shift+Y** start Endless Tide for five or twenty.
* **Esc** opens camera and soundtrack controls. There are 43 original location themes, with crossfades, and 75 spell cues. All Ogg files are included. To regenerate them, install Python 3.12 with numpy, scipy and soundfile and run the two scripts in `soundtrack/` from the repository root.
* Run `./checks/Test-Nocturne.ps1 -Godot <editor-path>` on Windows to exercise the game with temporary profiles. Pass `-Full` for all 21 encounters on both routes.

---

## Earlier releases and development notes


World of Wizardry Online is a local Windows action RPG. You begin in Lysmer as a level 80 Wizard. The harbor is home to twelve AI travelers and their mounts. Enter an expedition and four AI Wizards join you. Ten dungeons and eight raids are open from the start. In *The Last Constellation*, the party faces Vaelora alone through three phases.

## Winterglass preview for Windows

### The Pearl Ossuary in Stone

![The harbor of Lysmer](Previews/Native-World-of-Wizard-Gang.png)

The six adult Wizards now carry curved churchwarden pipes. Inspect the briar bowl, silver fittings and stitched cloak in the [Wizard atelier](Previews/Native-Churchwarden.png). Four distinct shell shapes identify the [Reef Wardens](Previews/Native-Reef-Carapace.png).

An arcade of weathered stone frames the walk through the Pearl Ossuary. Cold light picks out the joints in the limestone and the worn edges of the crossing. [The arcade](Previews/Native-Ossuary-Arcade.png) · [The flagstones](Previews/Native-Ossuary-Flagstones.png) · [The crossing](Previews/Native-Ossuary-Crossing.png)

### The Mourner’s Crusher and Party Frames

Each companion portrait tracks wounds during a fight. Wounded Wizards show a health percentage. At half health a copper chevron appears beside the bar. Use **G** to place a rally point and **V** to focus a target. Both orders can stay active while you hold **F** to revive a fallen ally. [Reading the wounded party](Previews/Native-Party-Wounded.png) · [Rally, focus and field revival](Previews/Native-Party-Orders-Revival.png)

In the final chamber of The Pearl Ossuary, stand beside the pearl in the leviathan’s skull. Watch the moving tooth of the Mourner’s crusher as **Breaking Shell** locks onto the stone. Leave the marked circle before the pressure wave arrives. The claw breaks the exposed pearl for 120 damage, giving you 2.4 seconds to cast while the Mourner recovers.

![The articulated crusher rising above the Ossuary floor](Previews/Native-Crusher-Jaw.png)

Three frames from one 1080p Vulkan Forward+ encounter show the lifted jaw, the crest in flight and the fractured socket. [The traveling wave](Previews/Native-Crusher-Surge.png) · [The broken pearl](Previews/Native-Crusher-Pearl.png)

A separate OpenGL recording follows a Wizard and four companions through the lure, the dodge and a 76-damage **Chain Lightning (4)** countercast. [Watch the encounter with game audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Mourner-Crusher.mp4)

### Falling Star

Mark a group with **Frostbind (2)**. The engraving on **Falling Star (3)** shows how many marks will last through the descent. Cast before they fade. Once the star falls, its landing point stays fixed. Enemies that escape the circle avoid the impact, and enemies that enter can still be hit. Hover over **3** to read the casting window and the extra damage your marks can deal.

![A marked group and the Falling Star spell card](Previews/Native-Starfall-Window.png)

[Watch the Wizard shatter the marks with game audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Previews/Native-Falling-Star.mp4) · [The star in flight](Previews/Native-Starfall-Impact.png) · [The impact](Previews/Native-Starfall-Shattered.png)

### The Pearl Beneath the Claw

At the end of The Pearl Ossuary, a black pearl sits in the fossil skull. Stand beside it until the Mourner locks Breaking Shell onto the stone, then leave the circle. The fracture deals 120 damage and staggers the boss for 2.4 seconds. The pearl can break once per attempt. Read the boss frame for the moment to move. In Lysmer, press **I**, choose **The Pearl Ossuary** and expand **Mourner in Pearl** to study its opening.

![The painted Mourner entry and opening attack in the game's Expedition Journal](Previews/Native-Mourner-Journal.png)

[Watch the lure, dodge and counterattack with game audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Previews/Native-Mourner-in-Pearl.mp4) · [The pearl under the claw](Previews/Native-Mourner-Strike.png) · [The broken setting](Previews/Native-Mourner-Fracture.png)

### The Leviathan Pavement

Open the Expedition Journal with **I**. Choose any of the 18 destinations and click a boss’s name to read its opening attack before you enter. All 28 journal entries matched the opening attacks of their bosses in the native game. Choose **The Pearl Ossuary** to visit the procession road. An ancient leviathan lies beneath the processional road. Follow its ribs across the wet slate and listen for the hollow note of calcite underfoot. If a Reef Warden draws back its claw, use Mist Step to clear the strike.

[Watch the expedition with game audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Previews/Native-Leviathan-Pavement.mp4) · [The expedition painting](Previews/Native-Fossil-Journal.png) · [The party on the procession road](Previews/Native-Fossil-Procession.png) · [The exposed skeleton](Previews/Native-Fossil-Slate.png) · [Breaking Shell](Previews/Native-Fossil-Windup.png)

### The Reef Warden

In the Pearl Ossuary, select a Reef Warden to read Breaking Shell above its carapace. Watch its heavy left claw draw back, then move out of the circle before it closes. The target frame confirms when the Wizard is clear. Two open shells in pewter mounts mark the northern wall.

[Watch the attack with game audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Previews/Native-Reef-Warden.mp4) · [The modeled carapace and claws](Previews/Native-Reef-Warden-Carapace.png) · [The attack in combat](Previews/Native-Reef-Warden-Breaking-Shell.png)

### Chain Lightning

Press **4** to strike your target. Each return stroke searches for its next enemy when it lands. Position your opener to connect up to three enemies, or five with the Bellkeeper’s Silver. Hover over the spell to see how many enemies it can reach from your current target. Launch **Play OpenGL.cmd** in the extracted folder for the tested desktop OpenGL renderer and a portable save.

[Watch the game footage with audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Previews/Native-Chain-Lightning.mp4) · [The discharge in the Ossuary](Previews/Native-Chain-Lightning-Path.png) · [The live spell card](Previews/Native-Chain-Lightning-Reach.png)

The Wizard you choose in Lysmer now has a painted portrait throughout the party interface. Inspect an ally or hover over one of the five numbered spells during combat. The native Windows preview completed three consecutive expeditions on a GeForce GTX 1650 at 720p and 1080p using desktop OpenGL. To use that renderer, open PowerShell in the extracted folder and run `.\Aetheria.exe --rendering-method gl_compatibility`. Vulkan Forward+ is the default renderer. The Windows build completed Choir of Salt, Glasswater Vault and The Last Constellation in succession and returned to Lysmer at both 1280 × 720 and 1920 × 1080 on the NVIDIA GeForce GTX 1650. The 720p run started with a fresh local profile. The 1080p run used a local shader cache.

[Arrival in Lysmer](Previews/Native-Winterglass-Arrival.png) · [Party frames and spell bar in Glasswater Vault](Previews/Native-Winterglass-Spellbar.png)

## Play on Windows

[Download the Windows x64 game](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Aetheria-Windows-x64.zip), extract the archive to a folder, and launch `Aetheria.exe`. Keep `Aetheria.pck` beside it. The game runs offline after download.

To keep the Wizard save, Godot cache and temporary files on the same drive as the game, launch **Play Portable.cmd** from the extracted folder. It creates a private **Player data** folder. On the first portable launch it copies an existing standard Wizard save when one is available. Subsequent portable launches use the portable copy.

![Ithren conducts the Tidal Organ while five circles mark the party in the Choir of Salt](Previews/Native-Tidal-Organ.png)

In the **Choir of Salt**, watch the boss frame before Ithren attacks. The silver needle counts down to the next cast. At the first note, the frame names the cast and tells you where to move. If an attack marked you, get outside every overlapping circle before impact to answer the organ. An answered chord restores up to 18 mana and 14 Dragonsong charge. [Watch the encounter with game audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Choir-of-Salt.mp4)

In the boss frame, warm bronze marks danger and pale blue marks safety. The words change with your position. Winter Tide counts down to the wave reaching the Wizard. Move the boss frame in **F10** Edit Layout. [See the warning](Previews/Native-Score-Warning.png) · [See the refuge](Previews/Native-Score-Refuge.png)

| Control | Action |
| --- | --- |
| 1 | Hold for Starbolt. Hits restore mana. |
| 2 | Frostbind freezes and marks a group. |
| 3 | Falling Star shatters marked enemies. |
| 4 | Chain Lightning leaps between nearby targets. |
| 5 | Aim Dragonsong through a selected enemy or toward a point on the ground. |
| WASD, arrows, right mouse | Move |
| Left mouse | Aim and cast Starbolt |
| Tab / Shift+Tab | Cycle enemy targets forward or backward |
| V | Order the party to focus the selected enemy for eight seconds. Press V on another enemy to transfer the order. |
| Space / H | Mist Step / Crimson Tonic |
| G, then left-click the floor | Plant the party standard. Press G again to recall the party. |
| Click a wounded party member’s portrait or your own | Request Silver Current. Click the same portrait again to withdraw a queued request. |
| Hold F | Revive a nearby fallen companion |
| Mouse wheel | Zoom the follow camera |
| I | Open the Expedition Journal in Lysmer or after a run. |
| J | Open Equipment in Lysmer. |
| C / B / M | Wizard appearance / Stables / Mount |
| F10 | Arrange the combat interface |
| Esc / F11 | Pause / Toggle fullscreen |

Select an enemy with **Tab** and cast **Frostbind (2)**. Three silver clasps form at the feet of each marked creature. On your selected target, the **3** prompt shows the time you have to launch **Falling Star** before the mark expires. The star takes 0.57 seconds to fall and strikes the ground where you aimed. Enemies can move out while it falls. A hit breaks each mark inside the impact and deals double damage, or 2.5× with the Last Star equipped.

[Watch Frostbind and Falling Star against Velis](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Shatter.mp4) · [See the mark on the target](Previews/Native-Shatter-Mark.png)

Hover over a spell, Mist Step or Crimson Tonic on the combat bar to see its cost, recharge and current availability. The card updates during the fight. Against Velis, Frostbind's card tells you when the iris opens for an interrupt. If you have the Tideglass Prism equipped, the same card shows how a hit recharges Mist Step.

[Inspect Frostbind during Pearl Gaze](Previews/Native-Spell-Tooltip-Frostbind.png) · [See the recharge after the interrupt](Previews/Native-Spell-Tooltip-Recharge.png)

At full charge, **Dragonsong (5)** sends Aurel down a fixed line from your Wizard. Select a creature to aim through it, or move the pointer over the floor and press **5**. Aurel sweeps 22 meters with a 3.3-meter-wide breath. Each enemy the moving front catches takes 249 damage once. Line up two foes, freeze them with **2**, then call the dragon. An enemy that steps sideways in time can escape.

[Watch Aurel sweep the Choir of Salt with frost, with in-game audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Dragonsong.mp4)

![Aurel's breath crossing the arena along the Wizard’s chosen line](Previews/Native-Aurel-Breath.png)

Two bosses carry unique arcane foci. The Bell Diver's silver tuning fork gives Chain Lightning two more targets. Vaelora's Last Star increases Falling Star's damage against marked enemies. Equip a focus in Lysmer. The native save keeps your appearance, equipped focus, mount choice and victories between sessions.

### The Wizard Atelier

Press **C** in Lysmer to see your Wizard in the atelier. Choose one of six appearances and drag the figure to turn it. **Portrait** brings the camera up to the face, **Full figure** shows the robes and staff, and **Cast** plays the casting motion. The atelier displays the same animated 3D model you take into the expedition. Your name and appearance save with your Wizard.

![The Wanderer's live 3D portrait in the Lysmer atelier](Previews/Native-Wizard-Atelier-Wanderer.png)

[The Stargazer in the atelier](Previews/Native-Wizard-Atelier-Stargazer.png) · [The same Wizard casting in the Drowned Belfry](Previews/Native-Wizard-Regalia-Field.png)

### Arrange the combat interface

Press **F10** in Lysmer to preview the party frames, encounter alerts, expedition objective and action bar. In an expedition, F10 pauses the encounter at its current cast. Drag a frame by its outline or select it in the side panel. **Tab** cycles through frames, the arrow keys move the selected frame one logical pixel, and **Shift + arrows** move it ten. The arrow at the top of the panel moves the controls to the opposite side.

Choose **Apply** or press **Enter** to save this layout with your Wizard. **Esc** discards your edits. **Restore defaults** previews the original arrangement and takes effect when you apply. You can also reach the editor from **Esc → Edit HUD Layout**.

![Positioning the combat frames in Lysmer](Previews/Native-HUD-Layout-Editor.png)

[View the 2560 × 1080 layout](Previews/Native-HUD-Layout-Ultrawide.png) or [see the saved arrangement during the Velis encounter](Previews/Native-HUD-Layout-Combat.png).

### Rally the party

Press **G** or click **Rally party** beneath the portraits, then click a spot on the chamber floor. The Warden takes the forward point of the blue standard, the Mender takes the rear, and the two other casters hold the flanks. The count beneath the portraits tells you how many living companions have reached their places. They keep casting and can leave their places to evade attacks.

Right-click or press **Esc** to cancel placement. Once the standard is planted, press **G** or click **Recall party** to resume following the Wizard. The order ends when you leave the chamber.

[Watch the party rally against Vaelora](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Rally.mp4) · [See the formation in Glasswater Vault](Previews/Native-Rally-Formation.png)

### Call a priority target

Select an enemy with **Tab** and press **V**, or click **Focus fire** beneath the party portraits. Each companion concentrates attacks on that creature within a 14-meter casting range. Beyond that range, the companion can strike a nearer enemy while the order remains active. The party still moves to safety, honors the rally standard and tends the wounded.

You can keep the party on a drake while you **Tab** to a different creature and cast **Frostbind (2)**. Three silver blades mark the party’s target. Its compact nameplate counts down the eight-second order while your selected enemy shows its own health and spell effects. Click the compact nameplate to reselect the party’s target. Press **V** on the same target to release it, or on another to transfer the order.

[See the Wizard and party fighting different targets](Previews/Native-Focus-Split.png) · [See the command tooltip](Previews/Native-Focus-Command.png)

### Direct the Mender

Click a wounded party member’s portrait to ask the Mender to heal them next. Click your own portrait to request a heal for the Wizard. **Next** marks your choice. If a cast is already underway, it finishes on its original recipient and your request applies to the following cast.

Silver Current takes **0.8 seconds**. The silver hatch on the recipient’s health bar shows how much they stand to recover, up to 34 health for a companion or 26 for the Wizard. The Mender can abandon the cast to dodge. With no request, the Mender helps the living member with the lowest health percentage once they fall below 87%.

[See the incoming heal](Previews/Native-Mending-Incoming.png) · [Read the portrait tooltip](Previews/Native-Mending-Tooltip.png)

### Reviving a companion

If a Wizard falls, their party portrait shows the distance and a needle pointing toward them. Look for the broken silver seal on the floor, approach within 3.2 meters, and hold **F**. A thread links your Wizard to the companion as the seal fills. After 1.8 seconds they stand with 45% of their health and resume their role. Taking damage, moving, casting or releasing the key breaks the channel. You can try again when the next attack passes. The party regroups at full strength on entering the next chamber.

![Holding F to revive the party Mender in the Drowned Belfry](Previews/Native-Field-Revival-Live.png)

[Watch the rescue during the Bell Diver encounter](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Field-Revival.mp4)

### The Last Constellation

Choose **Raids → The Last Constellation** in the Expedition Journal to face Vaelora. When she draws **White Breath**, the frost on the ground shows the path she has committed to. If you are in its path, step out before she exhales. **Mist Step (Space)** can carry you across the edge.

On a clean evade, the scales beneath her jaw open for 2.8 seconds. Hit the exposed **Rimeheart** with **Chain Lightning (4)** for 96 extra damage and 24 additional points of Dragonsong charge. You can earn this once per opening in any of her three phases. The same charge meter powers **Dragonsong (5)**.

[Watch the raid sequence](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Rimeheart.mp4) · [See the open Rimeheart](Previews/Native-Rimeheart-Open.png)

### The Wyrm Stair

Harrow draws a Whiteout on the landing between two old watchfires. Watch for the flame and the **West** or **East** call beneath his health bar. You have 3.2 seconds to cross the lit boundary. The call changes to **Sheltered** as soon as you step inside. A sleet mark beside a companion’s name means they are still exposed. Your four companions leave their rally positions to seek cover and return after the blast.

Catch the blast inside the watchfire and your next **Starbolt (1)** becomes **Cinderbolt** for four seconds. The extra 70 damage lands when the bolt reaches its target. Mist Step can carry you through the blast elsewhere, but only the watchfire kindles the spell. Harrow alternates fires between his other attacks.

[Watch the party take shelter and counterattack](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Whiteout.mp4) · [See the watchfire alert](Previews/Native-Whiteout-Kindling.png)

### Glasswater Vault

Select **Glasswater Vault** in the Expedition Journal. The last chamber opens onto a flooded observatory where Velis, Unblinking, guards a brass tidal instrument. Watch the pearl eye as the boss starts **Pearl Gaze**. When the lids part and the **2** key lights up, cast **Frostbind** to interrupt. Follow with **Falling Star (3)** while the iris is exposed for a stronger shatter.

If Frostbind is on cooldown, cross the copper rim before the cast finishes or use **Mist Step (Space)** through the impact. The four companions also try to clear the circle.

Velis carries two rows of fluted shell plates above eight hanging folds of tissue. During Pearl Gaze, a pale current climbs between the plates toward the eye. When Frostbind interrupts the gaze, a silver collar gathers around the exposed pupil and fades as the opening closes.

![Velis opening its pearl eye beneath the nacre crown](Previews/Native-Crown-Gaze.png)

[See the resting crown](Previews/Native-Crown-Repose.png) · [See the exposed iris](Previews/Native-Crown-Exposed.png) · [Compare the two native renders](Previews/Native-Crown-Comparison.jpg)

During the cast, an eye appears beside the health of each companion still inside the circle. If several allies are exposed, a well-timed **Frostbind (2)** can protect the group. [See the warning on two party frames](Previews/Native-Pearl-Gaze-Party.png).

[Watch the interrupt and shatter in the Windows game](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Pearl-Gaze.mp4)

### The Drowned Belfry

Press **I** in Lysmer and enter **The Drowned Belfry**. Beyond the flooded approaches, a deepwater crab carries a salvaged bell into the old sounding court. Up close, the first warning circles its shell. At range, the warning forms where your Wizard stands. Leave that circle before the first note strikes, then return inside the silver edge before the second. The reflected toll hits the Bell Diver for 460 damage. Your four companions read the same warning and move with you.

Escaping both blows from inside the first fracture exposes the Bell Diver's shell for 2.4 seconds. Cast **2** to apply Frostbind, then **3** so Falling Star lands before the shell closes. The shatter deals 50% more damage during that opening.

![The Bell Diver and the first fracture in the native Windows build](Previews/Native-Bell-Diver-First-Toll.png)

The Expedition Journal lists the encounters, clears and first-clear rewards for each destination. Select **Dungeons** or **Raids**, choose a destination with the mouse or arrow keys, and enter with your party.

![The Drowned Belfry in the Expedition Journal](Previews/Native-Expedition-Journal.png)

### After the expedition

The debrief shows how long your party spent in each chamber. On a return visit, the times beside yours all come from your fastest victory at that destination on the same difficulty. A defeat shows where you fell and which chambers you reached. Your fastest victory stays on the record.

Press **I** from the debrief to choose another dungeon or raid. **Esc** in the journal brings you back to the same results. Enter a destination to begin with four AI Wizards, or use the retry button to replay the same difficulty.

![A chamber-by-chamber comparison after returning to the Drowned Belfry](Previews/Native-Passage-Clear.png)

### High Tide

Clear an expedition on Standard to unlock **High Tide** for that destination. Select it in the journal to replay the same encounters while a wall of seawater crosses the arena. When you hear the water draw back, look for the two silver seams on the floor. Step between them to let the crest pass on either side. The next wave comes from the opposite direction. Your companions also seek the opening.

Your first High Tide victory awards the **Tideglass Prism**. Press **J** in Lysmer to compare it with your current focus and equip it. When you wear the Prism, a Frostbind hit recharges Mist Step, letting you dodge, cast **2**, and dodge again. The journal tracks your fastest clear separately for each expedition. Your existing victories unlock the corresponding High Tide runs.

![A wave crossing the arena during a High Tide expedition](Previews/Native-High-Tide-Crossing.png)

## Graphics

Open **Esc → Graphics** to see your GPU, window resolution and active render quality. **Automatic** chooses a profile at startup using system memory. **Balanced** uses a 2048-pixel directional shadow map and sky reflections. **High** uses 4096-pixel shadows, screen-space reflections and ambient occlusion. With Native selected, both render the world and interface at window resolution. Changing quality takes effect immediately and saves with your Wizard. [Graphics panel](Previews/Native-Graphics-Settings.png)

The renderer uses Vulkan Forward+. Hardware ray tracing has a separate switch on supported devices. Ray tracing and RTX 4080 performance still require verification on compatible hardware.

**Combat HUD size** in the same menu changes the size of the party frames, spell bar, resource globes and boss warnings. Choose Compact, Standard or Large. The game saves this setting with your Wizard.

## Develop

Open `native/project.godot` in Godot 4.7.2. The playable scenes, animated models, materials, audio and expedition data are included. Install the matching Windows export templates and run `native/Build-Windows.ps1` with `-Godot` pointing to the editor executable. It writes the game to `Windows/`.

The native encounter and input checks run with `godot --headless --path native -- --qa`. They use a disposable profile. The higher-detail material sources and original illustrations live in `Art direction/` and `source/art/`. The original browser builds remain available in `Aetheria.html` and `archive/` for historical reference.

The Windows version is an early playable release. The characters use articulated procedural meshes. Several expeditions share architecture. See [project notes](PROJECT%20NOTES.md) for verified milestones.
