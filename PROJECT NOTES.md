# World of Wizard Gang · Project notes

## December 19, 2026 — Veil Medusas of Glasswater Vault

Eight luminous canals fork at the scalloped edge of each bell. As the bell contracts, four folded arms and twelve slender filaments drift behind it. The three [Glasswater Medusas](Previews/Native-Glasswater-Shoal.png) pulse at different times in teal, blue and violet. A pale ring surrounds the dark crown of [The Night Lens](Previews/Native-Night-Lens.png) in The Long Eclipse.

The Windows client passed the Glasswater test at 1920 × 1080 in Vulkan and OpenGL on a GeForce GTX 1650. The Wizard selected a Medusa by clicking its bell, fired a bolt and cast Frostbind with key 2. Velis kept its separate model. The ray test uses the mesh at rest, so a moving filament can slip past its clickable outline.

In matched OpenGL frames, the three old white tips contained 669 near-white pixels in total. The new crowns had zero. The count covers a 48 × 48 square at each tip and requires all three color channels to reach 250 out of 255. The 1280 × 720 Vulkan harbor check also found no bloom artifacts on the Wizards in Balanced, High or Ultra. RTX 4080 performance and hardware reflections remain unverified.

## December 19, 2026 — The bells of the north gallery

Six bells hang above the water in the first chamber of the Drowned Belfry. Each has a flared bronze lip and a band of incised waves beneath the shoulder. Rain has left green streaks down the metal. The two lanterns beside the walk now have open bronze ribs and octagonal feet. [The north gallery in Vulkan](Previews/Native-Belfry-Bronze.png)

A pair of dragons faces inward across the slate. Look for the short depth marks and worn metal studs around the carving. In the second chamber, the dragons sit under separate blue lamps on opposite sides of a wet channel. [The reef gallery in OpenGL](Previews/Native-Belfry-Channel.png)

The exported Windows client passed the gallery test at 1920 × 1080 in Vulkan and OpenGL on a GeForce GTX 1650. The Wizard walked to the inlay with four companions, targeted a Reef Warden and cast Frostbind. The Bell Diver’s crypt and two other expeditions kept their original floors and fixtures. At 1280 × 720, the Vulkan harbor test found no blown-out bloom spots on the Wizards in Balanced, High or Ultra. RTX 4080 performance and hardware reflections remain unverified.

## December 15, 2026 — The armillary staff

Two metal rings cradle a blue moonstone on each Wizard’s staff. The cut faces catch the light as the Wizard turns. Each appearance has its own alloy, with a matching socket and ferrule. The 1,008-triangle fitting follows the original animated staff through a fall and recovery. [The Winter Queen in the atelier](Previews/Native-Wizard-Moonstone.png)

The coats now have deeper pleats, scalloped hems and double rows of stitching at the cuffs. Silver embroidery follows the shoulders. The Wanderer has a stitched hatband and streaks of ash in his beard. The Oracle’s linen wraps sit above the bridge of her nose. [Five Wizards in the Drowned Belfry](Previews/Native-Wizard-Armillary.png)

The Windows export passed the six appearance and recovery checks and the five-member party casting test at 1920 × 1080 in Vulkan and OpenGL on a GeForce GTX 1650. The Vulkan harbor test at 1280 × 720 found no white bloom artifacts on the Wizards in Balanced, High or Ultra. The driver confirmed Reflex Boost. Hardware ray tracing and RTX 4080 performance remain unverified.

## December 15, 2026 — The Mourner’s blue mantle

Nine overlapping shells cover the Mourner’s back. Pale ridges follow their growth rings. Six barnacles sit in the folds, each with a raised lip and a hollow center. You can still select the boss by clicking the exposed mantle. [The raised claw and mantle in Vulkan](Previews/Native-Mourner-Mantle.png)

Along the north arcade, bronze prongs cradle two dark pearls. Blue and gray layers follow the flutes of the giant shells. The salt line and wave inlay continue across the stone beneath them. The dark pearls remain behind the combat lane. Draw Breaking Shell toward the bright pearl in the fossil on the floor. [The two reliquaries in OpenGL](Previews/Native-Pearl-Reliquaries.png)

The exported Windows game passed the Mourner, Reef Warden and Breaking Shell tests at 1920 × 1080 in OpenGL on a GeForce GTX 1650. The mantle uses 1,986 triangles. The four ordinary Wardens retain their original shells. An early Vulkan test stopped responding after the last capture. The final build completed the Breaking Shell test in Vulkan at both 1280 × 720 and 1920 × 1080. The counter dealt 120 damage to the Mourner and left the Wizard unharmed.

## December 15, 2026 — Bronze and salt at Lysmer

The paired dragons in the harbor seal have a worn bronze outline. Water darkens the lower paving stones. Salt catches the light along the drying edges, and each slab has its own pattern of cracks. [Lysmer in Ultra at 1920 × 1080](Previews/Native-Lysmer-Ultra.png)

The folds in a Wizard’s cape now keep their color when they narrow to less than a pixel. The cloth shader limits the light on a fold before converting its color. This removes the white disks that could obscure a sleeve or the back of a cloak with 4× MSAA. The staff crystals and lamps retain their glow.

Open **Esc → Graphics** to select Ultra or toggle ambient occlusion. [The live Vulkan panel](Previews/Native-PC-Ultra.png) shows the active renderer, the buffering request and the Reflex status. Automatic selects Ultra on a Vulkan RTX 4080 with 24 GB of system memory when at least 4 GiB remains available. Low memory favors Balanced.

The exported Windows client passed 19 preset selection cases and the settings, save and keyboard checks at 1280 × 720 and 1920 × 1080 in Vulkan and OpenGL on a GeForce GTX 1650. The Vulkan Ultra captures went from five and six dark pixels inside blown-out highlights to zero at both resolutions. The driver completed a paced present and reported NVIDIA Reflex On + Boost in Vulkan. OpenGL left it off. The test harness stopped an initial 1080p Vulkan run after the screenshots to keep memory available for Windows. A second run with a warm cache completed. The Vulkan loader also reported missing third-party overlay manifests. Hardware ray tracing, RTX 4080 performance and latency remain unmeasured.

## 12 December 2026 — The Pearl Ossuary in Stone

The silver lettering above Lysmer now reads *World of Wizard Gang*. A small dragon rests on the curve of a churchwarden pipe beneath the title. The Windows client still reads the original Wizard profile directory. [The harbor at launch](Previews/Native-World-of-Wizard-Gang.png)

Press **C** in Lysmer and select **Portrait** to see the carved briar bowl and silver bands. Five Wizards hold the stem at the corner of the mouth. The Faceless Exile carries the pipe in a belt loop beneath the mask. The pipe is a visual accessory in this build. Narrow bands of tarnished braid trim the capes, with darker folds beneath the shoulders. [The Wanderer in the atelier](Previews/Native-Churchwarden.png)

Seven clustered pillars carry six pointed arches along the seaward edge of the Pearl Ossuary. Look up from the Wizard's path to see the wedge-shaped stones around each opening, the recessed arch moldings and the shallow fan carved into each keystone. [The arcade](Previews/Native-Ossuary-Arcade.png)

The terrace is cut from blue-black limestone. Broken shells and thin calcite seams run through the stone. The grain changes direction from slab to slab. Chipped edges catch the grazing light, and damp pores reflect more of the sky than the dry faces do. [The flagstones](Previews/Native-Ossuary-Flagstones.png) · [The crossing](Previews/Native-Ossuary-Crossing.png)

The four Reef Wardens in the first chamber carry distinct growths on their shells. Paired spines, lateral teeth, fractured ridges and clusters of barnacles follow each creature's thorax. The sea rolls past beds of mussels and stranded wrack on the north parapet. [Inspect the new carapaces](Previews/Native-Reef-Carapace.png)

The Windows build passed the six appearance and animation checks and the Reef Warden inspection at 1920 x 1080 in OpenGL on a GeForce GTX 1650. The three 1280 x 720 Ossuary views use the exported game pack, a four-Wizard party alongside the player and the normal field camera. The first two views hide the HUD for art inspection. The same route also rendered in Vulkan Forward+ on this GPU. The standalone OpenGL test visited all three rooms, then entered the Choir of Salt. At shutdown, Godot reported 35 retained RefCounted objects with a reference count of zero. The same run on the preceding client reported 32.

## 12 December 2026 — The Mourner’s Crusher and Party Frames

When a companion takes damage, their portrait gains a health percentage. At half health or below, a copper chevron appears beside the bar. Role names and engraved emblems help you find your Mender or Evoker while watching the encounter. In the party trial, the Mender had 72% health, the Evoker had 44%, and the Invoker had fallen. [The wounded party](Previews/Native-Party-Wounded.png)

Press G and click the floor to rally the group. The rally command counts companions at the standard. Press V with an enemy selected to call focus fire. Its command names the target and tracks how long the order will last. Both orders stay active while you hold F to revive a fallen companion. The two party screenshots come from one native 1080p OpenGL run. The same sequence passed at 720p and checked that keys 1 through 5 still cast the Wizard’s five spells. The earlier rally, focus fire, healing, Whiteout, Pearl Gaze, revival, HUD layout and spell tooltip trials also passed on this export. [Party orders during a revival](Previews/Native-Party-Orders-Revival.png)

In the last chamber of The Pearl Ossuary, the Mourner lifts a broad, scarred crusher over the stone. Three blunt teeth line the inside of its palm. The upper tooth swings open on its own hinge, then snaps shut. Stand beside the pearl in the leviathan’s skull to bait Breaking Shell. As soon as the circle locks, move out or press Space for Mist Step. [The raised crusher](Previews/Native-Crusher-Jaw.png)

During the last 0.40 seconds of the 0.89-second strike, water spills from the closing tooth. A low crest curls across the floor to the locked circle. A short rush of water sounds at the jaw. Inspired by the encounter timing display in World of Warcraft, a notch on the boss’s cast bar marks the launch. The notch still warns you on later strikes once the pearl has broken. You can cross the wake safely. The circle marks where the hit lands. [The crest crossing the paving](Previews/Native-Crusher-Surge.png) · [Blizzard’s Boss Warnings](https://worldofwarcraft.blizzard.com/en-us/news/24244455/midnight-pre-expansion-content-update-notes)

With the Wizard clear of the circle, the claw fractures the pearl for 120 damage. The Mourner holds still for 2.4 seconds. The Windows encounter trial measured the fracture with companion attacks held back, and the Wizard took 0 damage. Its three screenshots follow the raised tooth, traveling water and broken socket in a single 1920 × 1080 Vulkan Forward+ session. [The fractured pearl](Previews/Native-Crusher-Pearl.png)

A separate 5.8-second OpenGL recording follows a Wizard and four AI companions using the same exported content. The Wizard walks up to the pearl, uses Mist Step to clear the strike, then presses 4 during the recovery. Chain Lightning deals 76 damage. The native capture was recorded at 1440 × 810 and encoded at 1280 × 720 with game audio. [Watch the party lure and counter the Mourner](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Mourner-Crusher.mp4)

The Windows encounter passed at 720p and 1080p under Vulkan Forward+ and desktop OpenGL on NVIDIA GeForce GTX 1650. It checked the jaw’s moving hinge, the locked impact point, and the pause and resume of both the crest and its sound. At 720p the desktop OpenGL party crossed 7 chambers across 3 expeditions and returned to Lysmer. The Windows host stopped the cold-start 720p Vulkan voyage with 80 MiB of commit headroom. The headless campaign cleared all 18 destinations on Standard and High Tide, covering 96 chambers. The earlier pearl counter and Falling Star spell tests passed. The RTX 4080 and hardware ray tracing still need a separate performance test.

## 12 December 2026 — Falling Star

Frostbind (2) marks every enemy it catches. Look at Falling Star (3) before you commit its 40 mana. A small silver engraving on the spell shows how many marks at the aim point will survive its 0.57-second descent. Hover over the spell for the launch window, projected bonus damage, and a reason if you cannot cast. A fresh mark gives you 2.93 seconds to launch. The display follows the spell’s usual targeting, including Tab selection. Tracking a debuff alongside its spell takes a cue from the [World of Warcraft Cooldown Manager](https://worldofwarcraft.blizzard.com/en-us/news/24223311). [The launch window in the native game](Previews/Native-Starfall-Window.png)

Once you cast, a four-part metal astrolabe marks the stone where the meteor will land. A pitted iron core turns as it descends. Its shadow retracts across the dial. The star stays over the original stone when you move or select a different enemy. Enemy nameplates leave room for the falling iron. The belt counts the marked creatures inside the circle, and a marked bystander's nameplate can identify the incoming impact. After the strike the engraving briefly shows how many marks actually shattered. [The meteor in flight](Previews/Native-Starfall-Impact.png) · [The result on the spell bar](Previews/Native-Starfall-Shattered.png)

In the staged moving-target trial, three marks were initially eligible. One marked enemy reached the edge of the circle and escaped, two took 212 damage each, and a fourth, unmarked enemy entered and took 106. The bonus was 212. A late star dealt 106 after the mark expired. The trial also checked insufficient mana, recharge, switching targets, pausing in flight and changing rooms. A separate 3.2-second capture used physical 2 and 3 inputs and four live companions. That cast shattered 3 marks for 318 bonus damage. [Watch the cast with game audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/main/Previews/Native-Falling-Star.mp4)

With The Last Star equipped, a marked target took 265 damage. Velis took 397.5 when the exposed iris stayed open until impact. When it closed during the descent, the forecast and the actual hit both gave 265. Marks applied at different times also dropped out of the spell's count individually.

The Windows export passed the combat and tooltip trial in native 1280 × 720 and 1920 × 1080 windows under Vulkan Forward+ and desktop OpenGL on a GeForce GTX 1650. The seven-chamber, three-expedition Vulkan playthrough returned to Lysmer at 720p. The headless campaign cleared all 18 destinations on Standard and High Tide, covering 96 chambers. The exposed-iris shatter and the Mourner's pearl counter also passed. Godot continues to report retained objects on graphical shutdown. Frame rate on RTX 4080 and hardware ray tracing remain unmeasured.

## 12 December 2026 — The Pearl Beneath the Claw

In the last chamber of The Pearl Ossuary, look for a blue-black pearl in the leviathan’s skull. Stand beside it to bait the Mourner. When Breaking Shell locks in, leave the circle before impact. The claw fractures the pearl, dealing 120 damage to the boss and leaving it unable to move or cast for 2.4 seconds. The pearl can break once per attempt. A missed lure leaves it intact for the next claw. Mist Step protects the Wizard inside the strike. The pearl breaks if the Wizard actually clears the circle. [The pearl and the approaching Mourner](Previews/Native-Mourner-Lure.png)

The boss frame calls the moment to hold still, the moment to move, and the opening for a counterattack. Its pearl seal splits when the shell breaks. The timer comes from the same clock that controls the strike and recovery. Its compact forecast and short action cue take their lead from the [Boss Warnings in World of Warcraft](https://worldofwarcraft.blizzard.com/en-us/news/24244455/midnight-pre-expansion-content-update-notes). The journal opens an original painting of the creature when you expand **Mourner in Pearl** and returns to the coastal cloister when you fold the entry. [The encounter in the journal](Previews/Native-Mourner-Journal.png) · [Reading the locked strike](Previews/Native-Mourner-Strike.png)

Nine scarred oyster valves grow along the creature’s articulated back. The in-game shell mantle uses a single 1,806-triangle surface. It moves with the thorax and can be clicked to select the boss. The pearl sits in a separate socket of calcite and old silver. Four nacre plates part during the windup. A successful strike sends eight fragments across the floor with an original cracking sound and leaves the empty socket visible. [The shattered setting](Previews/Native-Mourner-Fracture.png) · [Watch the counterattack with game audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Previews/Native-Mourner-in-Pearl.mp4)

The Windows encounter trial landed the 120-damage counter at full Wizard health and checked the ordinary 28-damage hit, an invulnerable Wizard still inside the circle, pause, phase changes, a spent pearl and a new attempt. The staged damage test delayed companion attacks to isolate the fracture. The 5.8-second combat clip used the same exported content, live companions, right-click movement, Space and the numbered spells. The fresh export also cleared 18 destinations on Standard and High Tide in headless testing, covering 96 chambers. The 28 journal openers matched live bosses.

The encounter passed at 1280 × 720 and 1920 × 1080 under Vulkan Forward+ and desktop OpenGL on a GeForce GTX 1650. The 720p Vulkan endurance run cleared the Choir of Salt, Glasswater Vault and The Last Constellation in succession, then returned to Lysmer. The separate 1080p Vulkan endurance run stopped under memory pressure when Windows had 72 MiB of commit headroom. The continuous 1080p trip completed under OpenGL. The Vulkan-only test driver flagged that renderer. An independent inspection matched all seven chambers, three victories and the return to Lysmer against the native OpenGL log and captures. The graphical tests still report a Godot object warning during shutdown. RTX 4080 performance and hardware ray tracing remain unmeasured.

## 12 December 2026 — The Leviathan Pavement

In the Expedition Journal, select a destination and click a boss’s name to read its opening attack and how your Wizard can answer it. From the destination list, press **Tab** to focus the first boss, **Enter** to expand or collapse the briefing, and **Shift+Tab** to go back. In Glasswater Vault, for example, Velis always opens with Pearl Gaze. Save Frostbind (2) for the moment the iris opens. The journal reads the same opening score as the combat scheduler. Its separation of encounter preparation from live warnings takes its cue from World of Warcraft’s Adventure Guide and Boss Warnings. [Blizzard’s interface notes](https://worldofwarcraft.blizzard.com/en-us/news/24244455/)

The 28 journal briefings were checked against bosses spawned in their actual chambers across all 18 destinations. The keyboard trial opened, closed and revisited different entries. The Mourner in Pearl opens with a circle the Wizard can escape using Mist Step. The Ash Vicar’s breath calls for a sideways dodge.

The Pearl Ossuary has its own panoramic journal painting. A leviathan lies beneath a coastal cloister, with twin shell reliquaries overlooking the water. In the corresponding playable chambers, mineralized ribs emerge from irregular slate flagstones. The three rooms each expose a different part or angle of the burial. The Wizard’s boots make a hollow sound where a foot meets bone and a damp scrape on bare slate. [The journal and encounter briefing](Previews/Native-Fossil-Journal.png) · [The five Wizards on the causeway](Previews/Native-Fossil-Procession.png) · [The fossil in the stone](Previews/Native-Fossil-Slate.png)

The native Windows export completed all 18 destinations on Standard and High Tide in headless testing, covering 96 chambers. On a GeForce GTX 1650 the journal, both walking surfaces, the four-companion queue, the Warden’s strike and Chain Lightning (4) passed at 1280 × 720 and 1920 × 1080 with Vulkan Forward+ and desktop OpenGL. In a continuous Vulkan session at each resolution the party left Lysmer, cleared the Choir of Salt, Glasswater Vault and The Last Constellation, then rode through the harbor again. The 720p run started with an empty game profile and shader-cache directory. Hardware ray tracing and RTX 4080 performance have not been measured. [Breaking Shell above the pavement](Previews/Native-Fossil-Windup.png)

The 8-second clip follows the Wizard through the journal and across the skeleton, then into combat. It uses the exported game content, recorded with the Godot movie recorder and the game’s audio. To play, extract the Windows ZIP and run **Play Portable.cmd** for Vulkan or **Play OpenGL.cmd** for desktop OpenGL. The portable launchers keep your Wizard save next to the game. [Watch the expedition with audio](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Previews/Native-Leviathan-Pavement.mp4)

The renderer still emits a shutdown warning after successful graphical runs. A verbose Vulkan run listed 30 reference-counted engine objects at exit. Its three expeditions and return to Lysmer completed. The cause of the warning remains open.

## 12 December 2026 — The Reef Warden

The Reef Warden has a three-plate carapace, eight articulated legs and two different pincers. Its left claw carries crushing teeth. Its right claw has longer hooked fingers. Dark joints separate the plates, with calcite along worn edges. The 9,310-triangle creature replaces the ordinary Reef Warden throughout the game. The Bell Diver keeps its own model. Two scallop reliquaries in stone and tarnished metal stand behind the northern combat lane in the Pearl Ossuary. [The five-member party in the Ossuary](Previews/Native-Reef-Warden-Ossuary.png) · [The carapace and claws up close](Previews/Native-Reef-Warden-Carapace.png)

Select a Warden during **Breaking Shell** to see its cast above its health bar. The left claw opens through the windup and closes at impact. The target frame draws its countdown from the same clock that resolves the ground strike. Step outside the circle and the instruction changes to **Clear of the strike**. That message refers to the selected Warden’s attack. [Inside the circle](Previews/Native-Reef-Warden-Breaking-Shell.png) · [Outside the circle](Previews/Native-Reef-Warden-Clear.png)

The exported Windows build completed the 18 destinations on Standard and High Tide in headless testing, covering 96 chambers. The focused PC trial clicked the crusher itself to select the Warden, used the physical 4 key and stepped clear of the strike with all 320 health. It passed at 1280 × 720 and 1920 × 1080 on a GeForce GTX 1650 running desktop OpenGL with its local shader cache. The test read the rendered carapace, the ground circle and the three-dimensional jaw pose. The accompanying clip uses the exported game content and its original audio, recorded in Godot at 1440 × 810. [Watch the Warden in combat](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Previews/Native-Reef-Warden.mp4)

Use **Play OpenGL.cmd** in the extracted Windows preview to reproduce the tested renderer. The default Vulkan test on this VM stopped when available Windows commit fell to 46 MiB. RTX 4080 performance and hardware ray tracing remain unmeasured.

## 12 December 2026 — Chain Lightning

Press **4** to strike the selected enemy for 76 damage. Every 0.14 seconds, the discharge seeks the nearest living enemy within 7.3 world units of its previous conductor. Each jump loses 15% damage. A retreating Warden can break the path, and an enemy moving in can extend it. A fallen conductor leaves the discharge at the point where it was struck. Bellkeeper’s Silver extends the spell from three enemies to five. Vaelora’s exposed Rimeheart still responds to a lightning strike. [The discharge in the Pearl Ossuary](Previews/Native-Chain-Lightning-Path.png)

Hover over Chain Lightning to read how many enemies the spell can reach from the current target. The text and linked silver diamonds update while the card stays open. Each jump carries a forked white-blue stroke, a brief ground contact and its own short ice-crack sound. [The spell card in combat](Previews/Native-Chain-Lightning-Reach.png)

A six-second gameplay clip follows two casts against four Wardens. The native Godot movie recorder loaded the exported game content and recorded its own audio. The first path went through the pack from left to right. After the Wizard moved and changed targets, the second discharge reached the same four enemies in a different order. [Watch the two casts with sound](https://github.com/ReveHerbert/aetheria-offline-mmo/raw/refs/heads/preview/winterglass/Previews/Native-Chain-Lightning.mp4)

The Windows build cleared all 18 destinations on Standard and High Tide in headless testing, covering 96 chambers. With four companions present in the Pearl Ossuary, the dedicated combat test used the physical 4 key, paused between impacts, moved an enemy across the gap and changed chambers during a cast. The basic spell registered 76, 64.6 and 54.91 damage. The equipped focus reached two more targets. Separate checks covered Vaelora’s Rimeheart. On a GeForce GTX 1650 with a local OpenGL driver cache, the native test at 1280 × 720 and 1920 × 1080 also sampled the rendered card as four, one and zero diamonds lit up.

The Windows preview uses Vulkan by default. Double-click **Play OpenGL.cmd** in the extracted folder to use the desktop OpenGL renderer with the same portable Wizard save. The 720p Vulkan trial on this VM stopped when available Windows commit fell to 36 MiB. RTX 4080 performance and hardware ray tracing remain unmeasured. Godot reported 26 objects still registered when the OpenGL test exited.

## 12 December 2026 — Winterglass

The six Wizard appearances now have dedicated painted portraits. The same face follows the Wizard from the harbor dock to the atelier, pause menu, party frames and Mending Current card. The blind oracle wears an ivory veil. The Stargazer carries an astrolabe clasp. The Faceless Exile wears a hammered silver mask. Each painting keeps its own crop as the HUD changes size. [Six Wizard portraits](native/art/party_portraits.png)

The five numbered spell icons and the two utility icons use filtered images at each HUD size. The button and its tooltip draw from the same painting. This pass uses the adjustable party frames and cooldown visibility of World of Warcraft as a reference. [Blizzard's interface update](https://worldofwarcraft.blizzard.com/en-us/news/24245217/)

The Windows game opens on a painting of Lysmer while it reads the waterfront, six Wizard models and three mounts in sequence. The progress line follows the resource loader. The city then uses those same models for the arriving Wizard and twelve residents. Balanced uses 2048-pixel shadow maps for the moon and room lights. High uses 4096. The clustered-light buffer has room for 64 elements. The campaign test counted at most six when entering any chamber.

The exported Windows game cleared all 18 destinations on Standard and High Tide in headless testing, covering 96 chambers. On a GeForce GTX 1650, the desktop OpenGL combat trial ran in Glasswater Vault at 1280 × 720 and 1920 × 1080 with a locally populated driver cache. At each resolution the Wizard selected an enemy with Tab, inspected the Warden's painted portrait and cast spells 1–5 with the physical number row at Compact, Standard and Large. Clicking Frostbind inflicted 47 damage and its card showed the recharge. The gameplay checks passed. Godot reported 26 objects still registered when the OpenGL trial exited.

At both PC resolutions, the same native OpenGL build cleared Choir of Salt, Glasswater Vault and The Last Constellation in succession. Four companions stayed with the Wizard through seven chambers, the single-boss encounter with Vaelora and the return to Lysmer. The sole unmet assertion in these two itinerary reports checks specifically for the Vulkan backend.

The default Vulkan Forward+ renderer displayed the arrival in 720p and 1080p with an empty game cache. The three-expedition Vulkan validation remains open. On the test VM a run stopped as Windows commit headroom fell to 42 MiB. RTX 4080 performance and hardware ray tracing remain unmeasured.

The Windows preview runs offline. From the extracted folder, use `Aetheria.exe` for the default Vulkan renderer. To reproduce the tested desktop OpenGL configuration, run `.\Aetheria.exe --rendering-method gl_compatibility` in PowerShell. The stable Windows version on the main branch is Long Voyage.

## 12 December 2026 — The long voyage

An independent download of the public Windows archive passed all 18 destinations on Standard and High Tide in the headless campaign. With an empty save and a Vulkan cache prepared on the same GeForce GTX 1650, the downloaded game also cleared all seven chambers of the voyage at 1280 × 720, kept four companions throughout and returned to Lysmer. The archive and six published screenshots were retrieved without signing in. [Tested Windows build](https://github.com/ReveHerbert/aetheria-offline-mmo/tree/515996f795f785556ac44cb47aac8195539adc36)

You can ride out from Lysmer, play the Choir of Salt, choose Glasswater Vault from the victory screen, challenge Vaelora in The Last Constellation and ride the harbor again in one session. The game releases the harbor's journal, equipment and mount illustrations when you leave. Each chamber keeps the models it needs for its own cast. Returning to Lysmer restores your Wizard's portrait, name, equipment and mount. [Departure](Previews/Native-Voyage-Departure.png) · [The Choir](Previews/Native-Voyage-Choir.png) · [Glasswater](Previews/Native-Voyage-Glasswater.png) · [Homecoming](Previews/Native-Voyage-Homecoming.png)

Open **Esc → Graphics** to change render quality, switch to fullscreen, resize the combat HUD or open Edit HUD Layout. The carved dragon panel shows your GPU, rendering API and game resolution. Balanced uses distance fog and a 2048-pixel directional shadow map. High adds screen-space reflections, ambient occlusion, finer shadows and volumetric mist in the belfry and vault. Automatic selects a profile using the system memory reported at startup. Both profiles keep the game at its native window resolution. [Graphics panel](Previews/Native-Graphics-Settings.png) · [High settings](Previews/Native-Graphics-High.png)

The exported Windows game completed the seven-chamber voyage on a GeForce GTX 1650 at both 1280 × 720 and 1920 × 1080 with its Vulkan cache already populated. Each run used the Expedition Journal and four AI companions, finished all three destinations and remounted in Lysmer. The graphics controls were exercised at both resolutions. The headless campaign cleared all 18 destinations on Standard and High Tide, covering 96 chambers.

At 1280 × 720 in Velis's chamber, Godot reported 303.0 MiB of video memory in the previous build. This build used 270.0 MiB on High and 211.5 MiB on the automatically selected Balanced profile. These are scene memory readings. A separate first launch with an empty graphics cache on this VM ended unexpectedly after recording five of the seven chambers. During that run Windows had as little as 20.4 MiB of system commit headroom. Reliable first-run completion under those conditions, hardware ray tracing and RTX 4080 performance still need verification.

The Windows archive is 97,213,413 bytes with SHA-256 `7ba71582957c98fd2a573aa5ec7784c392e21020781f4e8bdb7b48f1e7c8658a`.

## 12 December 2026 — The Tidal Organ

An independent checkout fetched this build without credentials. The Windows ZIP, launcher, five screenshots and gameplay clip matched the local release by SHA-256. The portable launcher passed the full headless campaign and the focused combat and interface checks at 1280 × 720. [Public Windows release](https://github.com/ReveHerbert/aetheria-offline-mmo/tree/72f2faaaa6da62d23485b28d7c4b82b9879df8c7).

The extracted Windows executable cleared 36 expeditions and verified a Vulkan frame in 96 chambers on the GeForce GTX 1650. Each verified route ran Standard and High Tide in one fresh process with four AI companions. The route checks used default runtime settings. Long uninterrupted sessions and RTX 4080 performance remain unverified.

The first 3 fresh-profile portable graphics launches ended early on this host. The second verification used the Vulkan pipeline cache from the local test on the same GTX 1650. The graphics settings and the published Windows binaries were identical in both passes.

The silver needle beneath a boss's health counts down to its next attack. The forecast reads the same score that the creature plays. It changes when the boss enters another phase and waits for a frozen boss to thaw. When an ordinary cast begins, the plate shows its name, time to impact and an instruction based on the Wizard's position. A bronze warning changes to pale blue inside a refuge. Against Winter Tide the countdown follows the wave's leading edge to the Wizard. The Bell Diver, Harrow, Velis and Vaelora keep their own instructions during their signature attacks.

The interface draws on the distinction World of Warcraft makes between a timeline for upcoming abilities and alerts for an ability that needs a response. Aetheria places both under the same movable boss frame and gives each attack family its own engraved symbol. [Blizzard's Boss Warnings overview](https://worldofwarcraft.blizzard.com/en-us/news/24244455/midnight-pre-expansion-content-update-notes)

In the final chamber of the Choir of Salt, Ithren conducts 28 stopped bronze pipes in four ranks. Each note opens its own wind shutters. Echoing Bell opens all four ranks at the octave. A continuous carved case sits on the north parapet. Two antlered sea dragons face each other across its recessed limestone frieze. The albedo and tangent-space normal map follow the three faces of the panel so the carving catches the court's light. The stopped-pipe sound was synthesized for the instrument.

Ithren has 3,200 health. To answer a chord, start inside the attack and reach safety before impact. Falling Choir marks every living party member. Clear all of its overlapping circles to earn one answer. A successful answer restores up to 18 mana and 14 Dragonsong charge. The cue shows the amount the Wizard actually received. Both the instrument and the boss clock pause with the game.

The Windows export checked 233 attack forecasts against the authored boss scores and tested the moving tide, overlapping circles, freezes, pauses and phase changes. In a live 1920 × 1080 run on a GeForce GTX 1650, the Wizard entered all three chambers of the Choir, moved 3.41 meters to evade Undertow and recovered 18 mana. The boss fight lasted 14.9 seconds on the combat clock and the Wizard finished with 256 health. The combat interface and carving were also checked at 1280 × 720. The headless campaign regression cleared 18 Standard and 18 High Tide expeditions.

The footage follows the ordinary cast sequence with game audio in a 1440 × 810 recording at a fixed 30 frames per second. Several early graphical launches stopped in the NVIDIA driver on the low-memory test host. The subsequent local 720p, 1080p and live runs passed with the default graphics settings. RTX 4080 performance and hardware ray tracing remain unmeasured.

The Windows archive is 97,186,200 bytes. SHA-256 `1a08dc94ec1a4347efa5e8303897be4b05d7c83d5ceb28e6b1c2fb1473b0ebf7`.

## 12 December 2026 — Aurel and the sounding court

An independent checkout retrieved the Windows build from GitHub without credentials. [Public release](https://github.com/ReveHerbert/aetheria-offline-mmo/tree/703365bd7b5cde01751df49a996dc5c5ab1ee6a1). The ZIP, launcher, four screenshots and gameplay clip matched the local files by SHA-256. The extracted portable game passed the full headless campaign and the rendered combat checks at 1280 × 720. Both the local release and the extracted public executable then cleared all 18 Standard and 18 High Tide expeditions in Vulkan. Each copy produced a rendered frame in all 96 chambers with all four AI companions alive.

These graphical checks used one fresh process per route, playing both difficulties in that process. An earlier multi-route graphical test on this VM stopped in the NVIDIA driver. Windows also reported low paging capacity during a subsequent launch. Long uninterrupted multi-route play on this machine remains unverified.

With a full Dragonsong charge, line up two creatures and press **5**. Aurel commits to the selected target's direction, or to the point under the mouse if the Wizard has no target. Clicking the fifth spell on the belt uses the selected or nearest enemy. The dragon crosses 22 meters with a 3.3-meter-wide breath. Each creature the frost front catches takes 249 damage once. A flank can escape, and switching targets after takeoff leaves Aurel on the original course.

Aurel wears an original fluted silver chamfron with horn collars and rivets. Its wings beat and its legs fold as it descends. The breath starts at the jaw, meets the moving strike point and leaves fractured ice on the paving. Both the flight and its effect pause with the Wizard. Entering the next chamber clears them.

The Bell Diver has 2,750 health and opens its shell when the party answers the sounding court. Close to the crab, the first warning circles its bell. At range, it marks the ground at the Wizard's feet. Cross the outer line before the first note, then move inside the refuge before the second. The toll returns to the crab for 460 damage and opens its shell for 2.4 seconds. Start a Frostbind mark with **2** and shatter it with **3**. Staying wide keeps the Wizard safe and forfeits the counter.

The encounter strip below the boss's health shows the current note, its countdown and an instruction that changes when the Wizard crosses the boundary. During the opening, the strip and spell belt identify the next available spell in the mark-and-shatter sequence. An engraved bell, expanding pressure rings and an original struck-metal chime signal the returned toll. Blizzard's current encounter warnings distinguish upcoming casts from instructions that need attention now. Here the floor and the boss frame describe the same movement in the raised ARPG view. [World of Warcraft's Boss Warnings](https://worldofwarcraft.blizzard.com/en-us/news/24244455/)

At 1920 x 1080 and 1280 x 720, the Windows build registered 249 damage on each of the two creatures in the breath path. The creature on the flank and the one behind the Wizard escaped. Returning inside the second ring reflected 460 damage and opened the shell. Staying beyond the ring left the shell closed. A separate real-time 1080p run cleared all three Belfry chambers with the four AI companions, hit two creatures with Dragonsong, reflected one toll and finished with 258 health. The expedition recorded 18.45 seconds of combat. The full headless regression cleared all 18 Standard and 18 High Tide expeditions, covering 48 chambers on each difficulty.

The GTX 1650 rendered the Windows tests with Vulkan Forward+. At 1280 x 720 in the matching Godot runtime, texture allocation in Lysmer fell from 239.9 MiB to 190.1 MiB. At the Bell Diver it fell from 275.2 MiB to 229.1 MiB. These readings compare the previous public data pack with this release at the same locations. RTX 4080 performance and hardware ray tracing still require testing on compatible hardware.

The Windows archive is 94,982,639 bytes. SHA-256 `12d61ff2d7efcfa1614f66be80aadb8b85d750acd04633edb9c6d88bce408347`. The 5.3-second gameplay clip follows two Dragonsong hits in the Choir of Salt, with sound from the game. It was recorded at 1440 x 810 and encoded at a fixed 30 frames per second.

## 12 December 2026 — The expedition log

The independent checkout fetched public commit [accc390](https://github.com/ReveHerbert/aetheria-offline-mmo/tree/accc3901b3b80c08f1bbc63147aa821838de7d31) without credentials. The Windows ZIP and its four preview images matched the tested copy. The portable launcher passed the complete headless regression and the rendered debrief and keyboard tests at 1280 × 720. Two longer Vulkan verification sessions on the VM each saved all 36 victories and all 96 chamber times before running out of memory later in the combined graphical test. The identical local export had completed that test in a single session. As a separate rendering check, the matching Godot development runtime opened the public data pack in fresh processes, cleared all 36 expeditions and verified a rendered frame in each of the 96 chambers.

After a dungeon or raid, the expedition log shows where the party gained time and where it fell. Each chamber has its own row beside the corresponding time from the fastest complete victory on that route and difficulty. A wipe leaves the time spent in the fallen chamber visible and marks later chambers as unreached. Standard and High Tide have separate records. Only a faster victory replaces the saved chamber times.

Press **J** or click **Expedition Journal** from the result. The journal opens on the route and difficulty just played. Choose a destination and enter with the Warden, Mender, Evoker and Invoker, or press **Esc** to return to the same result. **Enter again** repeats a successful Standard run. The retry button also preserves High Tide after a win or a wipe. **Return to Lysmer** takes the Wizard home.

An original blue-and-silver engraving frames the destination name. A horned sea dragon overlooks Lysmer’s harbor on the left, while open water gives the title room on the right. The design draws on the Journeys tab in World of Warcraft’s Adventure Guide, which gathers progress from different activities in one place. Aetheria brings the chamber record, rewards and next destination together at the end of each run. [Blizzard’s Adventure Guide overview](https://worldofwarcraft.blizzard.com/en-us/news/24235746)

The clock stops during pauses and after the final enemy falls in each chamber. Older High Tide saves recorded the mandatory transitions as part of the total and kept no chamber times. When comparing against an older record, the game adds those transitions back for that comparison. Once the party beats the old time on its original clock, the new record stores active chamber times for future runs.

The fixed-tick test controls the timing of the final blows in the native encounters. In the Drowned Belfry, chamber times of 10, 9 and 12 seconds set a 31-second benchmark. A second party took 9, 10 and 8 seconds, gaining four seconds overall despite spending a second longer in the middle chamber. A wipe five seconds into that chamber left the 27-second record intact. Against an older 25-second High Tide record, a 24.50-second active clear still fell short once its transition was counted. A 20-second active clear beat the old clock and established the first saved chamber time.

A separate real-time keyboard playtest entered the ordinary Standard expeditions from the journal, using the default enemy health and four active companions. It recorded The Drowned Belfry (10.37 s), Glasswater Vault (9.53 s), The Wyrm Stair (10.78 s), The Drowned Belfry (10.25 s), Glasswater Vault (9.48 s), The Wyrm Stair (10.75 s). Across 61.17 seconds of combat, the runner sampled 1044 physics ticks during the chamber transitions and verified that the combat clock stayed frozen. Opening the journal and returning with Esc preserved the final debrief.

In that playtest the party could finish a three-chamber dungeon in about ten seconds of active combat. Frostbind followed by a marked Falling Star deals 259 area damage against opening packs with 220 to 244 health. Dragonsong currently hits every living enemy in the chamber regardless of its position along Aurel’s flight. The next combat priority is to make the dive reward positioning and give the Drowned Belfry party enough time to read and respond to the Bell Diver’s signature encounter. The six runs above give that work a reproducible baseline.

The exported Vulkan game passed its debrief and input checks at 1920 × 1080 and 1280 × 720 on the NVIDIA GeForce GTX 1650. Four captures at each resolution show a Standard record, a one-boss High Tide raid, a wipe and the next queue. The full regression completed all 18 Standard and 18 High Tide expeditions, covering 48 chambers per difficulty. Frame times, RTX 4080 performance and hardware ray tracing were outside these measurements.

The verified Windows ZIP is 99,028,141 bytes, SHA-256 `bdd579fda3b302eb2e39eea95481caafbada33e24088de3ec83bbdfa6506c09c`.

## 12 December 2026 — Focus fire

The Wizard can direct the party onto one creature and fight another. Select a living enemy with Tab or a click, then press **V** or click **Focus fire** beneath the portraits. An original low horn call and three silver blades identify a new order. It lasts eight seconds. Repeating the order on the same enemy releases it. Issuing it on a second enemy transfers it. Killing the quarry clears the order immediately. Pausing freezes its time.

The nameplate shows the party order beside the selected creature’s normal health and spell information. Once the Wizard selects another enemy, the quarry keeps a smaller nameplate with its name and remaining time. It yields space to the selected creature’s plate when they overlap. Clicking the compact plate reselects its creature without casting, consuming mana or resetting the order. The command beneath the portraits shows whether a click will issue, transfer or release the order. Hovering displays its key, target and instruction in the same card used for spells and healing. The distinction between full selected plates and subdued secondary plates follows the nameplate changes in World of Warcraft. [Blizzard’s interface notes](https://worldofwarcraft.blizzard.com/en-us/news/24244455/midnight-pre-expansion-content-update-notes)

The first render in The Wyrm Stair exposed two readability problems. A selection hint stayed on screen after a valid order, and Frostbind’s bright circle and cone shapes competed with the two enemy labels. Selecting a valid target now dismisses that specific hint. Frostbind leaves fractures and clusters of ice on the stone while its original mark and shatter timing govern the spell.

In the exported game, the Warden, Mender, Evoker and Invoker hit the ordered drake for 17, 12, 24 and 28 damage despite a nearer enemy. Transferring the order moved all four strikes to the new target for 81 damage. An out-of-range order let the Warden strike a nearby enemy for 17. The Mender still landed a 26-point heal, and all four companions took shelter during Whiteout. The checks also covered the eight-second expiry, target death, a wipe, a new chamber, keyboard repeat, a party with all four companions down and the mouse controls.

The separate real-time test entered the Wyrm Stair pack at the normal spawn with the original enemy health and AI timers. Tab and V called the Obsidian Drake. The next Tab and **2** froze the Reef Warden for 47 damage. After the Wizard's area spell had resolved, the party dealt further damage to the drake totaling 24. The Wizard kept the Warden selected.

The native Vulkan build passed the focused combat and pointer tests at 1920 × 1080 and 1280 × 720 on the NVIDIA GeForce GTX 1650. Four full game captures at each size covered the initial call, independent targets, transfer and the command tooltip. Regression checks completed 18 Standard and 18 High Tide expeditions, 48 chambers per difficulty. This run did not benchmark frame times or hardware ray tracing. The verified Windows ZIP is 97,359,831 bytes, SHA-256 `0d6b071cc2067e2b4c80dcc97456cf30a279fc5b2a2f4fb646bbd88b3a27f473`.

## 12 December 2026 — The last watchfire

Harrow’s Whiteout puts one of two watchfires on the upper landing of The Wyrm Stair back into service. A timer beneath the dragon’s health bar names the side. It changes to **Sheltered** as the Wizard crosses the engraved boundary. A sleet mark beside a companion’s name means they are still outside. Hovering over that portrait explains the mark. Major cast warnings and the separation between encounter information and the action bar draw on Blizzard’s encounter UI. [World of Warcraft boss warnings](https://worldofwarcraft.blizzard.com/en-us/news/24244455/midnight-pre-expansion-content-update-notes)

The west fire answers first. Harrow alternates fires between his other attacks. At the end of the 3.2-second cast, living characters within 2.65 meters of the lit fire escape the blast. The Wizard earns four seconds to release Cinderbolt with **1**, using the same aim and recovery as Starbolt. A successful dodge outside the fire avoids the damage. Only shelter grants the counter. The party breaks from its rally order to seek cover. The Mender can interrupt a heal to make the crossing. The original standard stays planted and the group returns after the blast.

The old star court compass obscured the safe boundary in the first 1080p playtest. Harrow’s chamber now has its own ascending stone stair, carved waystones and a fortified tidal landing. Each watchfire has a stepped stone foot, an iron pan with a rolled bronze lip, four recurved supports and a bed of coals. The lit pan sheds blue flame and amber cinders. A sheet of wind moves past the sheltered party at impact. Harrow’s neck armor and mismatched horn sheaths follow his breathing joint. Three original sound cues mark the draw, blast and empowered cast.

At 1920 × 1080 and 1280 × 720, the exported Vulkan game passed its targeted combat and UI checks. All four AI companions entered shelter and returned to their rally positions. The Wizard took 52 damage in the open. An exposed companion took 40.56 after mitigation. The rim at 2.65 meters protected a living companion and the portrait marked the one at 2.66 meters. The counter hit for 101 and the following ordinary bolt hit for 31. The same executable cleared 18 Standard and 18 High Tide expeditions, covering 48 chambers in each mode.

The separate real-time combat sample on the NVIDIA GeForce GTX 1650 rendered at 1920 × 1080 with VSync enabled and hardware ray tracing off. A ground click brought the Wizard into the west fire and a physical **1** input released the counter. Across 421 rendered frames in 7.016 seconds it averaged 60.0 fps, with a 16.66 ms median and a 17.20 ms 95th percentile. This measures a single encounter on this host. RTX 4080 performance and hardware ray tracing remain unmeasured.

The 5.2-second preview uses 156 successive native 1080p frames. The audio mix places the game’s three original cues at their recorded frame offsets. The Windows ZIP is 97,295,474 bytes, SHA-256 `cfe55876f064e8b4c816059f3d6ea30db2a095d83bc92d9098c75b0d6dc01d5a`.

## 12 December 2026 — Velis, Crown of Glasswater

Velis now carries sixteen nacre plates in two staggered rows. Each plate has a ridged face, a notched edge and a solid lip. Eight folded lamellae hang beneath the bell. Four longer feelers and broader oral curtains change the outline against the flooded vault. The original lid, lens and tentacle joints retain their locomotion and gaze clips.

During Pearl Gaze, a pale pressure wave travels up the bell’s canals. The pearl eye opens with the interrupt window, draws a luminous collar around its pupil after a successful Frostbind, and briefly catches the light of a Falling Star shatter. The materials follow the combat clock so the wave stops during pause. Only Velis carries these materials.

The crown’s charted shell plates use a 1024 × 1024 original nacre texture, with its darker end at the embedded root and its pale growth ridges at the lip. The shader adds small changes in relief, roughness and color with the view angle. The native model has 83,020 triangles in 86 meshes, compared with 95,584 triangles in 85 meshes on the previous rig. Fewer segments in the smallest filaments offset the new shell geometry.

The first render put broad white highlights across the plates and a circular black pupil at the center of the iris. The revised finish preserves darker mineral beds beneath the pale lips. A low transverse pigment cap follows the curvature of the cornea. Its centerline undulates slightly, and the iris follows that same line as the pupil widens. A small off-center reflection sits on the wet surface.

The comparison uses identical pixel crops from two native 1920 × 1080 captures. Both used the same camera, lighting, animation time and party positions. At rest, the projected mesh bounds grew from 335 × 302 to 408 × 341 pixels at the closest playable zoom. At 1280 × 720 the new silhouette occupied 272 × 227 pixels. All figures include the extremities. The iris opened 0.90 seconds into Pearl Gaze in both versions. Frostbind at 1.23 seconds exposed it for 2.8 seconds and the subsequent Falling Star shatter brought the pair of casts to 365 damage. The encounter also passed pause, expiry, defeat, retry and ordinary medusa checks.

The previous and new Windows executables each ran a separate seven-second real-time encounter sample on a GeForce GTX 1650 with VSync on and ray tracing off. Both averaged 60.0 FPS. Median and 95th-percentile frame times were 16.68 and 17.40 ms for the previous release, and 16.67 and 17.31 ms for the crown. Each sample included one successful gaze interrupt. The timing harness reported a 1920 × 1080 OS window and a 2560 × 1440 texture proxy. The dedicated image tests independently verified actual 1920 × 1080 and 1280 × 720 PNG dimensions. RTX 4080 performance and hardware ray tracing remain unmeasured.

The complete exported suite cleared 18 expeditions on Standard and 18 on High Tide, covering 48 chambers per difficulty. The Windows ZIP is 97,202,644 bytes. Its SHA-256 is `c1525a76b1c18537ee51d76f7b3b752d99e27dc510024c953fb4da62df2c69ff`.

<details>
<summary>Nacre texture provenance and generation prompt</summary>

The built-in ImageGen tool generated the color material now stored at <code>native/art/velis_nacre.webp</code>. The game supplies its lighting and surface response.

Photorealistic natural material scan, square full-bleed albedo texture for a native 3D game. Fill every pixel with the inside surface of one ancient cold-water abalone shell, seen straight on at macro scale. Overlapping nacre growth terraces run in gently nested shallow arcs across the width, mostly horizontal, with a handful of stronger silver ridges; fine perpendicular mineral striations and occasional dark hairline fractures. At the top, smoke-blue aragonite and deep pewter, transitioning through subdued steel-blue and petrol to paler oyster-silver near the bottom. Restrained blue-violet and sea-green interference along just a few growth lips. Serious, weathered, tactile and biologically plausible. Flat cross-polarized diffuse studio exposure with feathered microrelief, even edge-to-edge sharpness. One continuous surface, no shell outline, no objects, no background, no cast shadows, no black gaps, no glitter, no lettering, no printed symbols or labels.

</details>

## 12 December 2026 — Silver Current

Click any wounded party member’s portrait, including the Wizard’s, to request the Mender’s next heal. A second click on the same portrait withdraws that request. A new request during a cast reserves the next turn. Automatic triage chooses the lowest living health percentage below 87%. Silver Current spends 0.8 seconds on the chosen recipient and restores up to 26 health to the Wizard or 34 to a companion. The Mender can abandon the cast to dodge, and a fallen recipient loses their forecast.

The recipient’s health bar shows the amount that can actually fit below maximum health. A silver hatch marks incoming health, a brass seal marks the next request, and the Mender’s row shows cast progress. Portraits use the same tooltip layout as the action bar. The distinction between current health and incoming healing draws on [Blizzard’s raid-frame updates](https://worldofwarcraft.blizzard.com/en-us/news/24244455/).

Three thin ribbons follow the Mender and the moving recipient. On delivery they curl up around the recipient’s robes, with a short sound synthesized from a water drop and a struck bowl. The effect uses the encounter clock, including pauses. The five number-key spells and the existing heal strengths are preserved.

The exported Windows test in Glasswater Vault put the Warden at 45% and the Evoker at 80%. A click on the Evoker’s portrait took priority and moved their health from 192 to 226 after 0.80 seconds. During that cast the Wizard queued a separate heal and received 26 health on the following turn. A companion missing seven health showed a seven-point forecast. Velis’s Pearl Gaze interrupted a separate cast before impact. The suite also exercised moved portraits, cancellation, pause, defeat, chamber transitions and the loss of either caster or recipient.

The 1920 × 1080 and 1280 × 720 renders used Vulkan Forward+ on a GeForce GTX 1650 with ray tracing off. In the 720p capture, the Evoker’s forecast fits beside their existing health percentage and the tooltip leaves the portraits visible. The staged stills hold Velis in place to isolate the heal. The interruption test starts her actual Pearl Gaze. Hardware ray tracing and RTX 4080 performance remain unmeasured.

The Windows export cleared the ten dungeons and eight raids on both Standard and High Tide, covering 48 chambers per difficulty. The packaged download is 94,739,421 bytes. Its SHA-256 is `a87c9a17b5f4f05e8911c6702be19e71716a538c88796f3ad65925640d4c3daf`.

## 12 December 2026 — Rally standard and companion formations

Press G in an expedition and click the floor to plant a blue standard. Four companions form up facing the nearest living enemy at the time of the order. The Warden takes the point, the Mender the rear, and the Evoker and Invoker the flanks. The party frame counts each living companion within 0.72 meters of their assigned position. The standard stays where the Wizard plants it. Near the edge of a chamber, the formation shifts inward to keep all four places on walkable ground. G recalls the party, and advancing to another chamber clears the order.

The split blue pennon carries a silver wyrm on a brass staff. A floor mark follows the cursor during placement and a cloth and metal sound marks the plant. In ordinary formation around Vaelora, the companions now take account of her raised jaw and give the Wizard room to change sides.

The command sits beneath the four portraits and moves with them in the layout editor. During placement it shows how to cancel. Once planted, the same control shows the arrival count and recalls the party. The layout takes its cue from the editable placement of group information in [World of Warcraft’s raid frames](https://worldofwarcraft.blizzard.com/en-us/news/24244455/).

In early tests an ally could dodge a circle and step back into it just before impact. Companions under a rally order now check their path against overlapping circles, wait on safe ground, and return after impact. A regression places Vaelora’s five Falling Choir circles around the planted party, then tests the safe center of Echoing Bell. Separate checks cover the White Breath lane, Pearl Gaze, and the Warden changing to the far flank as the Wizard crosses the dragon.

On the exported Windows build, three companions began inside Pearl Gaze and all four were clear before impact. One moved 2.78 meters away from their assigned position. The wall placements in Vaelora’s chamber left at least 1.58 meters between her jaw and the nearest companion, measured on the floor. The checks ran at 1280 × 720 and 1920 × 1080 in Vulkan Forward+ on a GeForce GTX 1650 with ray tracing off.

The 1080p gameplay clip covers 5.8 seconds at 30 simulation frames per second. Vaelora stays in place for this capture and the party’s first casts are staggered. The Wizard plants the standard at 1.30 seconds. All four companions are in position 3.47 seconds later, with the longest journey covering 7.52 meters. All four cast during the sequence and the party deals 284 damage. The clip mixes the game’s shore ambience with the original plant sound at contact. Its final formation still shows all four companions above the action bar.

The exported game cleared all 18 expeditions on Standard and High Tide, covering 48 chambers per difficulty. The Windows archive is 94,706,285 bytes. Its SHA-256 is `4d55d93bcb68f39e1848c3146cce085443da801bd8b92089d9fa97f4868ebb54`. Hardware ray tracing and RTX 4080 performance remain unmeasured.

## 12 December 2026 — Vaelora’s Rimeheart

The Last Constellation has a new response to White Breath in all three phases. Vaelora aims at the Wizard and draws air between the scales of her jaw. If the Wizard starts inside the lane and leaves it before she exhales, the plates part for 2.8 seconds. Chain Lightning grounds the exposed heart once for 96 extra damage and 24 Dragonsong charge, in addition to the charge ordinarily gained from damage. Staying in the lane through an invulnerable dodge avoids the hit and leaves the scales closed.

A silver edge and frost veins on the paving follow the same locked direction and width as the damage check. The encounter frame shows whether the Wizard has cleared the lane, how long the heart will stay open and whether Chain Lightning is available. The combat bar lights **4** when the spell can be cast. The heart’s glacial surface sits between paired jaw plates on the animated skull. The filament ends at the cheek facing the camera, with splinters and a short discharge sound at the point of contact.

During the screen review, a pale first version of the heart lost its surface detail and the wing could reach behind the encounter frame. The revised scutes use the dragon’s hide and normal textures around a deeper blue ice bed. Locking Vaelora now shifts the follow camera partway toward her, up to 2.4 meters, at the player’s chosen zoom and the existing oblique angle. Her body can occlude the cheek from the rear. Four AI companions still join the player in this single-boss raid.

The exported Windows test exercised all three phases at 1280 × 720 and 1920 × 1080 on a GeForce GTX 1650 with ray tracing off. A 3.67-meter Mist Step cleared the locked breath lane. Chain Lightning spent 24 mana, dealt 172 damage and added 31.224 points of charge, including the 24-point Rimeheart bonus. A second strike dealt the ordinary 76. The test also covered expiration, resource blockers, pause, defeat, retry and ordinary dragon breath. The capture fixture delayed companion attacks to isolate the Wizard’s damage. Its 136 native frames are presented at 30 simulation frames per second with the game’s six event sounds synchronized to their cast and impact frames.

The full suite cleared 18 Standard and 18 High Tide expeditions, covering 48 chambers in each mode. The verified Windows archive is 94,661,176 bytes with SHA-256 `f7e7bbc97a9baea5087bafc233130b36e5d06ea37f9be00aa9fb24f0f3e1d609`. Hardware ray tracing and RTX 4080 performance have yet to be verified on a supported device.

## 12 December 2026 — The Frostbind shatter window

Frostbind fixes three hooked silver clasps around the feet of each marked creature. The inlaid ice contracts toward the creature as the mark expires. Each clasp splits in two when Falling Star consumes the mark. The fragments continue from the point of impact, with a wider spread when a boss’s shell or iris is exposed. A fractured pattern of starlight crosses the ground. A single ice crack sounds for the whole impact, even when several creatures shatter together.

The selected target shows the time left to launch **3**, accounting for the star’s 0.57-second descent. A star already in flight reports its arrival time, and the plate calls out a target moving beyond the strike. Velis’s encounter frame confirms a successful exposed shatter. The placement takes its cue from the way World of Warcraft presents hostile effects on the selected creature. [Blizzard’s nameplate update](https://worldofwarcraft.blizzard.com/en-us/news/24244455/).

The first render made the clasps look like folded white planes. The shipped mesh has an oxidized blue-steel base, a silver bevel and a narrow ice inset. Normals and roughness now catch the chamber’s light on the moving fragments. The short gameplay clip uses native Windows frames sampled at 30 simulation frames per second, with event sounds synchronized from the game’s audio assets.

The exported game passed the physical-key shatter test at 1920 × 1080 and 1280 × 720 on a GeForce GTX 1650 with ray tracing off. A moving target carried its mark out of the landing zone. A marked neighbor took 212 damage and an unmarked arrival took 106. Frostbind followed by Falling Star dealt 47 plus 318 to Velis’s exposed iris. The 112-frame clip reproduces that sequence. The full regression cleared all 18 Standard and 18 High Tide expeditions, checking 48 chambers per difficulty. The Windows ZIP is 94,588,373 bytes with SHA-256 `10e0d422080c9d5180e89c0fc5d7c46e58850abf16fed25effa8bb817de4c115`. Hardware ray tracing and RTX 4080 performance have yet to be verified on a supported device.

## 11 December 2026 — Live spell tooltips

Hovering over any of the five spells, Mist Step or Crimson Tonic opens a card above its button. It shows the effect, cost, base recharge and what currently prevents a cast. An equipped focus adds its bonus to the spell it changes. Frostbind follows Velis’s iris from sealed to interruptible. The card stays open through the cast so the player can watch its recharge.

The layout draws on the way World of Warcraft exposes spell timers and consumable availability on its combat interface. [Blizzard’s overview of tooltips and timers](https://worldofwarcraft.blizzard.com/en-gb/news/24226697) and [its consumable tracking update](https://worldofwarcraft.blizzard.com/en-gb/news/24294064).

The exported Windows game passed the pointer test at 1280 × 720 and 1920 × 1080 on a GeForce GTX 1650 with ray tracing off. The test hovered all seven buttons, checked four relocated action-bar positions across two HUD sizes, and clicked Frostbind during Pearl Gaze. The interrupt spent 28 mana and dealt 47 damage. The native regression cleared 18 Standard and 18 High Tide expeditions, covering 48 chambers in each mode. The verified archive is 94,560,098 bytes with SHA-256 `0f904e0ff2fb77fa9c322c7073d64fa05a0b409a516d63daf0af0451179302c2`.

## 11 December 2026 — Pearl Gaze on the party frames

A cyan iris appears beside each living companion caught inside Velis’s Pearl Gaze. The indicator clears when the companion reaches safety, the Wizard interrupts the cast, or the gaze lands.

The native regression cleared all 18 Standard and 18 High Tide expeditions on the NVIDIA GeForce GTX 1650, checking 48 chambers in each mode. The verified Windows archive is 94,542,048 bytes, SHA-256 `7bd358b289d7d196b52c570ecaf35a91795ce8b1054bff7860235706b51de878`.

## 11 December 2026 — The Wizard Atelier and the six vestments

Press C in Lysmer to dress and name a Wizard. The native atelier puts an instance of the player's articulated expedition figure inside a separate 3D viewport. Drag to turn it, switch between portrait and full figure, or try the casting animation. The name and selected appearance persist in the existing save.

The six vestments have their own woven designs. The Stargazer wears an indigo astrolabe, the Winter Queen wears silver thistles, and the Wanderer wears weathered gray wool. The Oracle, Pilgrim and Exile wear ivory scrollwork, fen reeds and gold thorn embroidery. Original artwork supplies the facial color, textiles and atelier backdrop. Modeled fingers, beards, crowns, masks and layered collars carry the silhouettes into the field. The short curls and long beard still read as sculpted locks up close.

The Windows export ran the atelier input sequence at 1920 × 1080 and 1280 × 720 using Vulkan on a GeForce GTX 1650. At each resolution it switched through all six looks, tested their return from a fallen pose, and cast in an expedition with four companions. The expedition suite cleared all 18 destinations on standard difficulty and all 18 on High Tide, checking 48 rooms per difficulty. With ray tracing off, a separate seven-second Velis encounter sample in a 1920 × 1080 window recorded a median frame time of 16.66 ms and a 95th percentile of 17.42 ms. This measurement covers a single encounter on that card. RTX 4080 performance and hardware ray tracing remain unmeasured.

The optional Play Portable.cmd launcher keeps Godot user data and temporary files beside the extracted game. It seeds the portable profile from an existing standard save on first use when available. ZIP verification compared each archived file with its source. The Windows archive is 94,539,527 bytes, SHA-256 `88a76e327923e608dc48dd629cb8f725d3c05cd58ff687be8f82d27515ce7128`.

## 11 December 2026 — Combat layout editor and pause menu

F10 opens the native layout editor. In Lysmer it previews the combat HUD using sample health, cooldowns and party portraits. In an expedition the current cast, resource state and encounter timer stay paused while the player edits. The party and its revival prompt, the boss and its cast alert, the expedition objective and the action bar each move as a unit. The belt carries the seven clickable controls, their cooldowns and both globes. Short combat notices follow the moved belt. Frames can overlap by choice. When frames sit close together, their labeled handles seek free space and remain selectable in the side panel.

The player can drag a frame, select it in a miniature view or use Tab and the arrow keys. Shift increases each nudge to ten layout pixels. The controls can dock on either side. Apply writes the positions to the local Wizard profile. Cancel discards the draft, and Restore defaults previews the original placement. Positions are stored as fractions of the space in which each frame can move. The native loader preserves valid entries, drops unknown groups and invalid values, and clamps out-of-range coordinates. Older profiles use the original combat layout. Current [World of Warcraft interface settings](https://worldofwarcraft.blizzard.com/en-us/news/24244455/) informed the decision to make encounter and action frames movable.

The pause menu shows a painting of the current destination, the chamber, the Wizard's portrait and the five Wizard spells with their number keys. Its commands support mouse and keyboard navigation. The layout editor's engraved astrolabe is original artwork. The production image and generation prompt are in Art direction.

The exported Windows playtest used viewport mouse and keyboard events to arrange three groups in Lysmer, pause and resume Glasswater Vault, and interrupt Pearl Gaze for 47 damage by clicking the moved Frostbind button. The old button position no longer cast Frostbind. Two separate launches saved a bottom-left objective through Apply and loaded it from the disposable profile before the second launch constructed the HUD. The objective remained in place in the five-member expedition. The full expedition suite cleared all 18 Standard and 18 High Tide routes across 96 chamber loads on an NVIDIA GeForce GTX 1650 with ray tracing off.

The Windows QA process explicitly resized the window and compared the native render texture and saved image dimensions to the requested resolution. We inspected frames at 1280 × 720, 1920 × 1080 and 2560 × 1080. The routine passed the relocated spell and pause tests at all three sizes. GPU validation used Vulkan Forward+. RTX 4080 performance and hardware ray tracing remain unmeasured. The portable Windows archive is 85,281,465 bytes, SHA-256 `df61377eeb8de674ab043258f7cf3e893e190b3041d133d16db453cc3ee08876`.

## 11 December 2026 — Velis and the Glasswater Observatory

The last chamber of Glasswater Vault now opens into a flooded tidal observatory. A brass armillary instrument hangs over the intake grilles. A broken basalt arcade and water stairs surround the playable court, where metal graduations mark the paving. The journal includes a panoramic painting and an encounter hint. The 3D crown jelly has a fluted midnight-blue bell, four articulated oral arms, sixteen trailing filaments and a separate iris and pair of lids. The outer bell and underlying tissue sample an original painted membrane. Five animation clips support resting, swimming and casting.

Velis opens each phase with Pearl Gaze, then cycles through the other attacks for that phase. The gaze takes 2.4 seconds. The iris accepts a Frostbind interrupt from 0.9 seconds onward. The cast frame shows the opening point, time left and available response. A ready Frostbind key gains a nacre rim. A successful interrupt exposes the iris for 2.8 seconds and increases the damage of a marked Falling Star by 50%. If the cast finishes, the six-meter disk deals 72 damage to an exposed Wizard. The rim is safe and the four companions try to escape. Original glass and water sounds mark the draw, interruption and discharge.

A real-time Windows playtest used a viewport right-click and the physical 2 and 3 inputs. The Wizard moved into range, interrupted the cast, landed the marked shatter and remained at 320 health after the canceled impact time. The test staged the actors and delayed companion attacks to isolate the 365 damage from those two spells. The longer deterministic suite exercised early and late inputs, the safe rim, party evasion, Mist Step, shatter with and without a mark, repeated casts, phase changes and cleanup. It also cleared all 18 Standard and 18 High Tide expeditions, with 96 chamber loads. We inspected the journal, observatory, open iris, shatter and unanswered impact in the native 1920 × 1080 render.

The seven-second Velis play sample on the NVIDIA GeForce GTX 1650 recorded 421 frames with VSync enabled, with a median of 16.68 ms and a 95th percentile of 17.27 ms. The engine reported a 1920 × 1080 window and a 2560 × 1440 viewport texture for this sample. Its Vulkan device reported no hardware ray tracing support. The graphics menu and the performance sample now both check the actual compositor effect. Hardware ray tracing on an RTX 4080 remains untested. The encounter video was recorded from the Windows executable with game audio. The portable ZIP is 84,782,332 bytes, SHA-256 `3a8ac24c6b972dd7c4fe68f4c852fafdd8194a1b03913e0841e85f9f4deb58b2`.

## 11 December 2026 — Field revival and expedition party frames

Each party member has a portrait keyed to their Wizard appearance, a role and a health percentage. A fallen Wizard's frame gains a direction needle and distance. A contextual F prompt appears inside 3.2 meters. Holding F for 1.8 seconds restores that companion to 45% health and returns them to their role. Taking damage, moving, casting or releasing the key interrupts the rescue. Entering a new chamber still brings the party back at full health.

All six Wizard rigs have a fallen pose. The forearms bend independently, the head turns, the coat folds at the waist, and the staff rests beside the body. The silver seal and two moving filaments are native spatial effects. Two original bowed and plucked string cues announce a fall and a successful recovery. The party frames use the game's portrait paintings and typefaces. The treatment of role and resurrection states draws on Blizzard's published [Midnight interface notes](https://worldofwarcraft.blizzard.com/en-us/news/24244455/).

In the exported Windows game, the Bell Diver's First Toll knocked down a wounded Mender. Viewport mouse and keyboard events drove a 2.25-meter approach and a continuous hold of F while the fight ran on its normal 60 Hz simulation. The channel took 1.800 seconds of simulation and 1.801 seconds of wall time on the GTX 1650. The Mender returned with 108 of 240 health and then healed to 142. This test stages her starting health, actor positions and the approaching toll. Pictures were checked at 1920 × 1080, and the party frames were also inspected at 1280 × 720 with the compact and large HUD settings.

The native regression suite exercises targeting, interruptions, release during a pause, defeat, retry, chamber transitions, saving and restored AI. It completed 18 Standard and 18 High Tide runs across 96 chamber loads. A separate rig check compared each of the six revived Wizards with a fresh instance in idle, walk, cast and breath animations. Graphics validation used Vulkan Forward+ with hardware ray tracing off. RTX 4080 performance remains unmeasured.

The 4.43-second gameplay clip was recorded from the Windows executable at 1440 × 810 with the original stereo audio. The portable Windows archive is 80,044,225 bytes with SHA-256 `91986b0593e3e5f1cf0708e7ac74f2e612dd3e47d956d1f1676e8723814a842a`.

## 11 December 2026 — High Tide and the Tideglass Prism

Each Standard expedition victory unlocks an optional High Tide replay of that destination. Existing saves qualify from their recorded clears. The Expedition Journal shows the mode, its reward, the number of High Tide victories and the fastest clear for the selected destination. A defeat or abandoned run grants no reward. Retry preserves the selected mode. Clear times count active simulation time and exclude pauses.

High Tide adds a moving wall of seawater to the existing encounters. Silver seams mark a 3.3-meter opening for 2.15 seconds before the crest travels across the floor. The opening stays in place after the warning and can be reached on foot. Each wave can hit an exposed Wizard once for 38 health. Mist Step can evade contact. The four companions steer toward the opening while live boss attacks continue. The surge reverses direction across the expedition. The water and its foam are animated 3D geometry with a native spatial shader. Two original synthesized water cues accompany the warning and the break.

The first High Tide victory awards the Tideglass Prism. Equipping it in Lysmer makes a successful Frostbind hit recharge Mist Step. The four foci have original inventory portraits, acquisition hints and an equipment comparison. The harbor dock and spell tooltips reflect the equipped item. Existing saves retain their Wizard, foci, mounts and Standard progress.

The exported Windows build completed all 18 Standard expeditions and all 18 High Tide expeditions, with 48 loaded chambers in each mode. A live wave crossed the arena in every High Tide run. The deterministic suite also exercised exposed and safe crossings, a reversed surge, pause, failure, retry, unlocks, older saves, best-time replacement and the actual Frostbind-to-Mist Step recharge. The five-position evasion probe placed the party at both walls and three interior points. The equipment panel, warning, moving wave, journal and result were inspected in the native 1920 × 1080 render.

A separate real-time High Tide sample inside the Bell Diver encounter recorded 421 frames over 7.014 seconds at a reported 2560 × 1440 on the GTX 1650 with V-Sync on. The mean was 60.0 FPS, the median frame interval was 16.66 ms and the 95th percentile was 17.36 ms. This measures a short section of one encounter in Vulkan Forward+ with hardware ray tracing off. RTX 4080 performance and hardware-ray-traced output remain unverified. High Tide currently has one shared environmental modifier and one new equipment reward.

The portable Windows archive is 80,834,821 bytes with SHA-256 `67078fa97ad287e8a8e1f7045a9da49c4f8ba3e69927298148bafafbd9622eea`.

## 11 December 2026 — The Bell Diver and the PC interface

The last chamber of The Drowned Belfry now opens onto the sounding court. A broken bronze bell hangs above stepped quays, where cold window light catches patches of water on the paving. The Bell Diver carries a smaller bell over its slate-colored shell. Its asymmetric claws, articulated legs and calcified barnacles are modeled in 3D. A new original chitin texture follows each moving limb.

The first toll fractures the floor under the boss. The second strikes a wider ring with a safe center. Escaping the first fracture and stepping back inside for the return creates a 2.4-second opening. Frostbind followed by a marked Falling Star during this window increases shatter damage by 50%. The four companions independently seek safe ground. Two original inharmonic bell sounds and distinct floor warnings announce the impacts.

The PC combat HUD shows party health, boss phases, timed attacks, spell cooldowns, Dragonsong charge and tonic count. Health and mana globes follow the actual resources. Five original spell illustrations sit above their 1–5 bindings. Tab and Shift+Tab cycle targets, and clicking an enemy locks it for subsequent spells. The target plate shows Frostbind and mark durations. Combat HUD size persists across sessions.

Lysmer has a four-action harbor menu. The illustrated Expedition Journal supports the keyboard and mouse, remembers the selected destination within each tab and shows the actual rooms, enemies, rewards and completion record for all ten dungeons and eight raids.

The exported Windows game completed all 18 expeditions and verified that all 48 chambers loaded on a GTX 1650 with Godot 4.7.2 Forward+ and Vulkan 1.4.303. Integrated screenshots were inspected at 1920 × 1080. The suite exercised spell controls, target cycling and invalidation, party evasion, both toll hit regions, successful and missed counterattacks, boss death during a warning, the journal, retry and save restoration. No script, renderer or resource-load errors appeared in the final run. The two-beat test uses controlled actor positions. The full expedition runs advance the combat simulation automatically.

A separate real-time combat sample from the exported game recorded 421 frames over 7.016 seconds at a reported 2560 × 1440 with V-Sync on. The mean was 60.0 FPS, the median interval 16.64 ms and the 95th percentile 17.24 ms. This short sample covers the Bell Diver on the GTX 1650 with hardware ray tracing off. RTX 4080 performance and hardware-ray-traced output remain unverified.

Model baking now retains only referenced vertices in each material surface. On the Bell Diver this reduced stored surface vertices from 207,678 to 56,940 while preserving the attributes and winding of all 18,980 triangles. The renderer releases departed environments and stale actor caches. The chamber test detects a missing environment even if the party could finish the fight. Other expeditions still share environments and enemy rigs.

The portable Windows archive is 78,812,268 bytes with SHA-256 `d67974c7940888c766ddbde6c6c632b8817b7645f897d2ffaab6e246ef11d938`.

## 11 December 2026 — Native Windows release

The active game is now `Windows/Aetheria.exe` with its adjacent `Aetheria.pck`. The downloadable archive is `Aetheria-Windows-x64.zip` (70,682,823 bytes, SHA-256 `e08b31c5778e96fff9eec3a1e059e2b4203c0c505046b2bf0f1532933fcf6745`). Godot 4.7.2 runs the simulation, rendering, desktop input, sound, inventory, menus and saves. The project opens at `native/project.godot`. The earlier HTML releases and their browser checkpoints are archived separately.

The five Wizard spells are Starbolt, Frostbind, Falling Star, Chain Lightning and Dragonsong on 1–5. The keypad also works. Space casts Mist Step and H drinks a tonic. In Lysmer, choose a name and one of six adult appearances, ride one of three unlockable mounts, and equip an arcane focus. Clearing the Drowned Belfry unlocks a five-target lightning chain. Vaelora drops a focus for a stronger marked-target shatter. Previous victories, appearance and equipment persist in the native profile.

Lysmer gained a roofed guildhall and terraced quay. The final sanctuary has a broken orrery and arcades. Both use a carved dragon seal, physically shaded slate and navigable 3D terrain. The models use wool, etched metal, hide, and wing membrane materials. Vaelora has a separate neck, skull and lower jaw, swept horns, folded wings and a volumetric frost attack emitted from her mouth. Combat uses original synthesized sounds with a quiet harbor score.

The exported Windows program ran offline using Vulkan Forward+ on an NVIDIA GeForce GTX 1650. Its automated input and fixed-step combat checks exercised all five spells, dodge, tonic, mouse movement, mounting, appearance, equipment, save/load, group entry, defeat and retry, and cleared all 18 expeditions. Desktop captures from the executable are in `Previews/Native-*.png`. The package passed per-file SHA-256 checks. These tests establish functionality. They do not measure real-time frame rates on an RTX 4080.

The optional hardware ray tracing compositor checks Vulkan ray tracing pipeline support before activation. In this build it uses one sample per frame, up to two reflection bounces, indirect lighting and a denoiser. The GTX 1650 exercised the standard path and the unavailable setting. Hardware ray tracing output and frame times still need a supported GPU test. The integrated [MIT-licensed compositor](https://github.com/starstudio445-max/Godot-Ray-Tracing/tree/df7b386120eccd2547a0be16506e7cf5ee9a846a) is pinned at that revision. See the [Godot asset listing](https://godotengine.org/asset-library/asset/5657) for its renderer requirements.

The largest artistic limitations remain the segmented character anatomy, short animation cycles and shared encounter architecture. Continue development in the native Windows project.

## 11 December 2026 — The courts of Lysmer

The active PC build opens on a moonlit harbor of cut stone, cloth standards, lanterns, and water. A raised 51-degree camera follows the Wizard and supports mouse-wheel zoom. Mouse picking projects into the 3D scene for traveler inspection, ground orders, and enemy selection. Articulated Wizards wear layered robes, hoods, hats, or masks. Each of the three mounts carries a rider, and aquatic enemies now use models for their own species. Aurel enters the scene in flight when called.

Vaelora's White Breath marks the length and width of her attack. The second beat of Echoing Bell shows its safe center. Winter Tide shows the opening through the moving wave. The effects are clipped to the floor, so markings stop at the edge of the stone court.

The offline Chrome check at 1440 × 810 passed traveler inspection, right-click movement, mounting, instant group entry, enemy picking, frost magic, flight, all three boss warnings, and return to the title. Nine frames were captured, including the three boss patterns. The separate seeded game-loop test cleared all 10 dungeons and 8 raids with four AI companions, checked saved rewards, exercised defeat and retry, and saw exactly one boss and three phases in the Vaelora raid. There were no page errors. The test uses fixed simulation steps and software rendering. Frame rate on a gaming GPU remains unmeasured.

The live browser input test also passed. It customized and reloaded a Wizard, inspected a traveler, entered the raid through the group finder, hit Vaelora, and called Aurel. The first run exceeded a 25-second wall-clock wait during software rendering. The repeat allowed a longer wait for simulation time, retained the same combat and save assertions, and completed with no external HTTP requests.

The tested standalone and the rebuilt release `Aetheria.html` both contain 11,841,323 bytes and have SHA-256 `613222f3a28ade9840007206d069b80abbeae90870b260603e4c0127cbb1b4da`. The prior build is in `work/before-court-63FB22B7.html`. The classic campaign and player checkpoints were left intact. See `Previews/` for the capital, dungeon, Vaelora, and tide captures. The verified 185-file transfer archive at `work/Aetheria-Shadow-613222f3.zip` includes the editable project and the same game bytes, with local Git history and browser profiles excluded.

The main artistic limits remain the repeated court layouts, procedural anatomy, and simple gait cycles.

## 11 December 2026 — 3D ARPG migration

The top-level `Aetheria.html` is now the desktop 3D realm build. A bundled Three.js WebGL renderer replaces the 2D Canvas presentation in Lysmer and expeditions; the existing combat loop, Wizard controls, AI companions and dungeon queue remain connected. The oblique follow camera, right-click floor picking, 12 capital travelers, four AI dungeon companions, drake mounts, aquatic creatures, projectiles and telegraph geometry were smoke checked in offline Chrome at 1440 × 810 with no page errors. Preview captures are in `Previews/Aetheria-3D-capital.png` and `Previews/Aetheria-3D-dungeon.png`.

The camera and simulation now work in 3D. The new characters and environment are procedural greybox models and still fall well short of the requested AAA art bar. Continue developing anatomically convincing Wizards, distinctive dragons and aquatic enemies, layered gothic architecture, weathered materials, and legible 3D spell combat. `archive/Aetheria-Classic-Campaign.html` preserves the former painted side-view campaign.

## 11 December 2026 — first playable release

The project lives on the Seagate Portable Drive at E:\Final Fantasy - Crystal Dominion\Aetheria. The drive root rejected creation of a separate folder. This folder was writable, so the game has its own subdirectory here. Keep work inside this project and leave sibling files alone.

Open Aetheria.html for offline play. See README.md for the build, controls, dependencies and tests. Launch the game through the Play Aetheria.html shortcut in the chat outputs or by opening the file on the drive. Checkpoints use browser storage. Use the same browser profile and path to continue.

The game is a short three-act 2D action RPG. It has frost, fire and lightning paths, three difficulties, five relic choices, three arenas with nine waves, five ordinary enemy types and a three-phase dragon encounter. The ivory dragon fights alongside the player. Original high-fantasy art follows the approved legion.png silhouettes. The source PNGs, WebP cache, fonts and licenses, art prompts, code, playable build and browser tests are all on the Seagate.

### Verified

- Offline Chromium sessions cleared all nine waves with all three schools in the accelerated fixed-step simulation. Each run finished with 104 enemies defeated. Defeat and retry passed.
- The controls tests passed for movement, targeted casting, touch emulation, settings, pause, keyboard navigation and the bestiary. Title and school selection bounds were checked at six sizes from 360 × 640 through 1920 × 1080.
- A real-time Veteran Stormcaller run via the local launcher reached the ending in 133 seconds without a retry or page error before packaging optimization. The earlier performance report is in tests/live-result.json. Its median was 16.7 ms per frame. It had isolated long frames in the first and final encounters.
- The production build now embeds 14 native-resolution WebP files encoded from the original PNGs. The build shrank from 51.69 MiB to 11.97 MiB. Combat uses smaller cached sprites and auxiliary masks while the bestiary draws from full-size art. The first three test suites were repeated successfully on this smaller build. The final real-time rerun was interrupted before it wrote a new result. Do not attribute the earlier timing to the optimized build.
- Gameplay screenshots in Previews are from the browser. Isolated screenshots prepared by tests/preview.py include simulated late-game states. The 20 Live victory image is a real-time completion.

### Next work

Recheck long frames when a scene first appears. Profile before and after changing the game. Improve flight motion and casting transitions and give each realm a distinctive encounter. Keep the mature, realistic creature designs and legibility of the attack cues. Checkpoint compatibility matters. Physical touch hardware and non-Chromium browsers have not been tested.

The user asked for ongoing passes every minute until they stop the schedule. Avoid overlapping builds. Keep temporary browser profiles in the project work folder using the environment variables in README.md. Avoid large local copies on the Windows drive, which has limited free space.

## 11 December 2026 — independent touch casting

A secondary touch used to cancel a held primary spell when the player lifted the second finger. The primary pointer now owns the held cast and releases it independently. Entering another screen resets that ownership. Rebuilt the standalone game on the Seagate and ran tests/multitouch.py in offline Chromium with two simulated fingers. Verified the primary cast survived a frost spell, a moving joystick and both secondary releases, then stopped on the primary release. No page errors. The capture is Previews/21 Dual controls.jpg at 1366 × 768. Repeat on physical hardware if available.

## 11 December 2026 — Aurel's Dragonsong flight

Aurel launches from the companion position, banks beyond the edge of the field, sweeps through the arena and returns to the moving mage. The central pass stays visible when the mage is at the top of the floor. The flame now follows the painted jaws through both turns. A softer ground impact and revised drawing order preserve the dragon's silhouette and keep incoming spells visible. The announcement fades before the middle of the pass. Damage amounts, immunity and the three-second cooldown are unchanged. The damaging sweep ends at 2.16 seconds. Regular companion casts resume at three seconds, previously 2.36 seconds.

Rebuilt Aetheria.html on Seagate at 11.97 MiB. In offline Chromium, tests/flight.py passed eight fixed-step simulations covering both directions and vertical limits at 60 and 144 steps per second, with motion enabled and reduced respectively. Verified one hit per stationary enemy, return during a dodge and resumed automatic casting. Inspected Previews/22 Dragonsong.jpg at 1366 × 768 from a staged Act III encounter using the R key. The initial capture showed a ground impact obscuring the head. The revised layering and the sunfire effect resolved it. Repeated tests/campaign.py with all three schools. Each cleared nine waves with 104 kills and zero retries, and the separate defeat and retry test passed. No page errors.

Remaining work includes smoothing the transitions between the three painted wing poses, checking the pass on ultrawide and touch screens, and measuring long frames in a full real-time run. The fixed-step tests do not measure display frame rate.

## 11 December 2026 — Orun, Bell of Sunfall

Act I now ends with a named guardian. Orun replaces the last Cairn Walker in the third wave, preserving the wave layout, save data and total enemy count. He carries the priory bell. The first toll strikes a marked disk. The second hits the outer band and leaves the pale center safe. Walking in after the first toll works without using Mist Step. Orun uses the two existing stone poses at higher combat resolution with a gold halo, a heavier stride, a distinct bell sound and a dedicated health bar. The guide and README explain the timing.

At 1366 × 768, the first inspection showed a raised hand against the HUD and Aurel covering Orun. Lowered the starting position and let Aurel flank the mage on the open side. Inspected both revised warnings in Previews/23 Orun.jpg and 24 Second bell.jpg. The first headless browser timed out during loading. The CPU retry worked and the revised build passed in normal offline Chrome. The final Seagate release was rebuilt at 11.98 MiB and matched the tested file by SHA-256.

Tests/orun.py checked the scripted wave spawn, inner and outer damage, safe center, walking with the keyboard, cancellation on death and restoration of Vaelora’s bar. Tests/campaign.py cleared all nine waves for all three schools with 104 kills each and no retries. A separate real-time Veteran Stormcaller run started at Act I wave 3, used keyboard input, saw both warnings and reached the relic choice in 15.78 game seconds without page errors. Previews/25 Priory encounter.jpg is from that run.

The guardian still shares ordinary stone artwork. Further work includes a dedicated transition pose, checking the ring on phone screens and preventing stacked damage numbers over the boss. The Frozen Mere still needs its own signature encounter. Full-run frame timing remains unverified for the current build.

## 11 December 2026 — spell impacts and readable damage

Combat text now accounts for the screen edges, HUD, creature faces, health bars and other recent hits. Numbers sit beside large bosses and use a minimum readable size on small screens. Split bolts or Thunderhead strikes landing on the same foe within 85 ms show a combined total. Shatter stays attached to its damage amount and still appears by name with damage numbers disabled. Reduced motion stops the text drift. The normal damage and critical hit calculations are unchanged.

Falling Star now lights the floor below the combatants and enemy warnings. A successful combo breaks a ring in the school color. The initial capture showed a white flare washing out Orun. Reduced the flash and inspected the revised 1366 × 768 captures in Previews/26 Spell impact.jpg and 27 Winter shatter.jpg. Both use staged encounters. The second test fixes two enemies in range for a repeatable keyboard combo. A real-time keyboard check with moving enemies also triggered Shatter with all three schools before the final addition of face clearance.

Rebuilt Aetheria.html at 11.98 MiB and verified its hash matched the staged build. In offline Chrome, tests/feedback.py checked totals, collision-free labels over 44 steps at four sizes from 390 × 844 to 1920 × 1080, reduced motion, settings and the two-target frost combo. Tests/campaign.py cleared all nine waves for each school with 104 kills and no retries. Defeat and retry passed. No page errors.

Very dense groups can still exhaust the available text positions. A label then waits for space until its lifetime ends. Check this in larger fights, especially on physical touch devices. The Frozen Mere encounter and full-run frame profiling remain open.

## 11 December 2026 — the Gilded King and the Winter Tide

Each realm now ends with a distinct guardian. The last armored echo in Act II has become the Gilded King. He alternates a ring of bolts with a tide of ice that rolls across the lake from the farther shore. Gold markers reveal an opening fixed at the start of each cast. At half health the opening narrows and the tide travels faster. A mage can still walk into it without spending a dodge. Updated the bestiary, reward text, README and boss meter. The king uses the existing approved armor and casting art with sharper combat textures, a crown of ice and new chime and surge cues. No save format or encounter count changed.

Rebuilt Aetheria.html on Seagate at 11.99 MiB. The release hash matched the tested file. Tests/mere.py passed 48 collision trials across both shores and both phases, including exact boundaries and a step outside. It also verified cancellation on defeat, alternating spells, the next boss bar and keyboard movement at 1366 × 768 and 390 × 844. Inspected Previews/28 The Gilded King.jpg, 29 Winter tide.jpg and 31 Portrait tide.jpg at play size. Varied the ice formations after the first capture and added guidance for a cropped opening. The king himself can be outside a portrait view. The existing enemy indicator shows his direction.

Tests/campaign.py cleared nine waves on all schools with 104 kills each and no retries. Defeat and retry passed. A real-time Veteran Stormcaller test started at Act II wave 3 and reached the relic choice in 21.64 game seconds with 161 health. The mage stayed inside the gap on all 15 recorded crossing frames. Previews/30 Live crossing.jpg shows the keyboard run. No page errors.

Further work includes profiling full-run frame timing, checking audio balance on speakers, testing physical touch controls and improving Vaelora’s breath animation. Both early guardians still share base poses with ordinary creatures.

## 11 December 2026 — cold blue presentation and field lighting

The user explicitly wants the solemn cinematic quality of Diablo IV in cold blues and blackened silver, with none of the bright mobile, Lost Ark or League-style interface. The new build uses all seven original images made with the built-in image generation tool. Full prompts and filenames are in Art direction/Cinematic prompts.md. The three locations are vesper, rime and aerie. Nocturne and incised supply the title portrait and custom silver wordmark. Reliquary and grimoire supply the paired liquid gauges and eight spell paintings. The prior build and source remain under work/before-cinematic. Five unused images are excluded from the runtime package but kept in source/art. There are now 16 embedded artworks. The UI styles are in source/night.css. All paths remain on Seagate and the checkpoint key is unchanged.

The title, menus, school selection, controls and play view share a colder palette. Sculpted silver dragons surround a garnet life gauge and a sapphire mana gauge. Their glass masks drain with actual health and mana. The portrait badge, gold panels and mage selection circle are gone. A closer camera tracks the player on the new diagonal road, black ice and broken sanctuary floor. Walkable boundaries follow the sloping edges, spell trails curve, and characters cast shadows and muted reflections. Red remains for danger and health. The king’s safe path remains gold for now.

The 12.77 MiB release matched the staged offline build by SHA-256. In tests/night.py, the first pass exposed clipped resource gauges on two portrait sizes. Fixed the inherited bar font size. The repeat passed five viewport checks plus 1440 × 810 play, pause and resource changes. Inspected captures 32 through 37 including both gauges, the cinematic title and the dragon fight. Tests/controls.py passed keyboard, pointer, emulated touch and menu layout checks. Tests/campaign.py cleared all nine waves on all three schools with 104 kills apiece and no retries. The final change after those two suites adjusted the shadow and reflection anchor only. Tests/night.py ran again after that change.

The game remains a 2D browser action RPG with painted actor poses. Next, check the special encounter and flight suites after the terrain and camera changes, improve contact at diagonal terrain boundaries, refine transitions between poses and reduce the prominence of the red warning disks without hiding attack timing. Verify long frames and physical touch hardware when available. The previous front-page screenshots outside the project are historical. Use the current game and Previews/32 Nocturne.jpg, 34 Sunfall.jpg, 35 Cold shore.jpg and 36 Crown.jpg on Seagate.

## 11 December 2026 — footing, frost and the low bank

On Seagate, source/game.js now projects the mage and right-click destination onto the same walkable edges. Movement along a sloping wall retains the part of the stride parallel to the wall. The mage stops stepping when blocked and follows a straight line to a reachable click. The final fraction of a dodge goes to walking if a key is still held. Gait, staff light, shadow and little arcs on wet stone, scrapes in ice and dust on marble now track travel. The turn and step effects respect reduced motion. The gold movement seal is now a small stationary silver mark. The dodge leaves a cold blue wake at intervals along its actual path.

Inspected the 1366 × 768 captures in Previews/38 Wet stone.jpg, 39 Black ice.jpg and 40 Frost wake.jpg. Aurel initially obscured the mage's head while they crossed. The following dragon now draws behind the mage. A line of bright dots in the first dodge capture gave way to scattered frost and blue afterimages. Also inspected 22 Dragonsong.jpg. The expanded flight test found as little as one pixel of clearance above Aurel on the low bank. Adjusted the pass height. All 24 launch cases at 60 and 144 simulation steps per second across all three scenes passed with a minimum measured clearance of 25 pixels within the central span. Flight tests use legal starting points and measure scaled damage before follow-up attacks resume.

Tests/terrain.py verified twelve glancing wall contacts, mouse arrivals in all three regions, keyboard override, idle at a wall, reduced motion and trail cleanup. At 60, 90, 144 and 240 simulated steps per second a free dodge covered 210.8 world units with eleven evenly spaced echoes. These are simulation rates, not measured render speeds. Corrected the exact-edge tide fixture to place the mage on legal ice at the target x. All 48 trials still test both the safe limit and a point one unit outside.

The offline release Aetheria.html is 12.78 MiB and matches the staged file by SHA-256 (97F355A1BD3CC9C47834F6A8FC77B625406B26094302891A8B73F465638D57F7). The prior build is in work/before-footing.html. Checkpoint and preferences keys are unchanged. Campaign, retry, both guardian suites, feedback, input and viewport checks all passed on the release. All three schools completed nine waves and 104 kills each with no retries.

The gait still uses three painted running poses per facing. The large red disks in 22 Dragonsong.jpg remain a visual distraction. Next, give the danger areas the texture of disturbed ground while keeping the exact hit boundary, timing and reduced-motion readability. Check flight framing while running across the full height of the scene. Real frame pacing and physical touch hardware remain unverified.

## 11 December 2026 — fractured ground and the two bells

Reworked the circular warnings in source/fractures.js, draw.js and game.js. The game now paints branching cracks, chipped slate and ash at load time and illuminates them on the actual attack clock. Raven and wolf cuts follow the direction of the lunge. Stone impacts lift fragments off their shadows. Curses draw on three variations of silver-violet fractures with mist at the contact point. Orun’s second toll leaves a moonlit opening. The first imprint cools quickly to avoid implying that its center remains dangerous. A narrow red rim still marks the hit boundary. The pale moving line shows time remaining, including with reduced motion. Friendly patches and spent impacts draw below the warnings. Hit areas, damage, cooldowns and save keys are unchanged.

Inspected 23 Orun.jpg, 24 Second bell.jpg and 41 through 43 at 1366 × 768 in Previews, plus 44 Pale refuge.jpg at 390 × 844. The first pixel check found a dim section at the south of the return wave. Increased the minimum thickness of the moving edge. Tests/fractures.py then passed 43 collision trials and 2,400 samples of the rendered limits and timing fronts with motion on and off. This also covers exact inner and outer limits, cleanup and two keyboard escapes. A test setup for the live dragon was initially outside her casting range. Moved that fixture inside her normal reach.

Tests/warning_frames.py caught a 167–200 ms frame when the large outer ring first appeared. The game now prepares its layers and exercises that clip while loading. In the two final live keyboard runs, both bells and all five overlapping curses were escaped without losing health. Both headless Chrome runs measured 16.7 ms median frame intervals, 16.8–16.9 ms at the 95th percentile, with no intervals over 50.1 ms during those casts. These are short isolated scenes. Full campaign frame pacing and real touch hardware remain open.

The 12.79 MiB Aetheria.html on Seagate matched the tested build by SHA-256 (ADDF8B9BC0E8448E48C59FDA404B8238F78AD2654C2464CEF28FE8DB8A4E232C). The previous working version is work/before-fractures.html. Final checks passed for syntax, both bells, all three schools through nine waves with 104 kills and no retries each, defeat and retry, controls and viewport layout. Combat feedback, 48 tide cases and 24 flight cases also passed before the final load-time warmup.

Next, improve Vaelora’s breath. It still uses a flat red rectangle and a chain of circular explosions. The warning starts at the dragon while the hit test starts 25 units behind her and has no explicit far cap. Preserve the existing gameplay envelope and test the visual boundary before release. Also test Aurel’s framing when the mage runs from one bank to the other during flight. The actors are still painted poses in a 2D game.

## 11 December 2026 — Vaelora’s white fire

Vaelora now gathers cold light under her jaw and draws frost toward her before releasing a continuous blue-white plume. Reflected light picks out the scales along her throat, and the spent path thaws over 1.62 seconds. The warning uses thin red limits, silver timing lines and a layer of ice on the actual floor. The line starts 25 world units behind Vaelora, has a half-width of 90 and reaches past every corner. It is fixed when the cast begins. The single hit still resolves after 1.14 seconds. Her casting pose now holds for the full warning. The visual exhale follows her jaw during the recoil. The plume fades near the mage, and Aurel changes shoulders around Vaelora as she already did for the earlier guardians.

Inspected Previews/45 Inhalation.jpg through 49 North wind.jpg at 1366 × 768 and 50 Winter crossing.jpg at 390 × 844. Found Aurel could cover the open jaw in the mirrored pose and corrected her positioning. Removed harsh white border marks on spent ice. Tests/breath.py passed 176 direct strike cases and 256 canvas checks in sixteen directions. It also verified immunity, no lingering damage, same-update victory cancellation, visual cleanup and keyboard escapes on desktop and portrait. The new sounds use the existing mixer. Speaker balance is unverified.

The 12.80 MiB offline release on Seagate matches the tested file by SHA-256 (7A09C267FA60CDF59C42F144F1DB12EF8878859C8860AF5A0535EDDB0D8EA63F). The previous release is work/before-vaelora.html. No save or checkpoint changes. The campaign completed nine waves and 104 kills per school with no retries, plus defeat and retry. The 24 existing flight cases passed with 25 pixels minimum measured clearance.

One headless Chrome tab crashed during the graphics checks while the system drive reported no space. The same tests passed with software rendering, and then with the GPU enabled and a small disk cache. Both live keyboard runs escaped the bells, five curses and breath at full health. The GPU run with shader disk caching disabled had a 16.7 ms median for both phases of the breath, one 83 ms frame on release and longer hitches during the bells. The software run was slower. These are diagnostic results from a constrained machine. Keep test profiles and build output in work on Seagate. The system drive remains very low on space. No unrelated files were changed.

Next, check Aurel’s framing when running from bank to bank during Dragonsong. Existing flight cases only move the mage on her return. The game remains a 2D action RPG with painted poses.

## 11 December 2026 — Flight along the banks

Aurel now banks to stay above the mage with both wings inside the vertical frame during the fire pass. The camera follows the mage while the physical sweep continues at its original speed. A local feathered opening in the nearest wing reveals the mage. New silver light on the high surfaces and warm reflected breath under the jaw retain the detail of the original painting.

Checked the existing 24 flight cases and 192 walking and dodging crossings in tests/sky.py, at six viewport sizes up to 2560 × 1080 and simulation steps of 60 and 144 Hz. All passed with at least 64 pixels of vertical clearance during the pass. The live keyboard crossing inflicted 324 damage once. Software Chrome recorded a 33.3 ms median of 49 crossing frames. Inspected Previews/51 through 53 for wing coverage. Side entry and exit are intentional. This is still a painted 2D character.

The 12.80 MiB offline file on Seagate matched the tested file (SHA-256 BA907F46D2050D54EBB96035223B0046C66CB43B5B05A5DC8DBF658110AA26A1). The previous release is work/before-bank.html. Checkpoint data is unchanged.

The latest user direction asks for a more serious blend of the winters of The Frozen Throne, the age and scale of Elden Ring and The Lord of the Rings, the dark material detail of Diablo IV, and Final Fantasy's sense of wonder. Start with the opening causeway and the visual language of combat. Preserve warning boundaries and effect timing.
