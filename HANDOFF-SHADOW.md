# Aetheria on Shadow PC

## Play

Clone the public repository.

    git clone https://github.com/ReveHerbert/aetheria-offline-mmo.git
    cd aetheria-offline-mmo
    Expand-Archive -LiteralPath Aetheria-Windows-x64.zip -DestinationPath Aetheria-Game -Force

Launch `Aetheria-Game/Aetheria.exe`. Press J in Lysmer to choose a dungeon or raid. Use the number row or keypad for the five Wizard spells. The native game carries its own runtime.

For an existing checkout, run `git pull --ff-only` and extract the updated archive again. The native save belongs to the Windows profile running the game. Open **Esc → Graphics** to see the GPU and the hardware ray tracing option.

## Edit

Open `native/project.godot` in Godot 4.7.2. The game scripts live in `native/code/`. Use the export steps in [the README](README.md) to rebuild the Windows executable.
