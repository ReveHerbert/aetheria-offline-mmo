"""Install the Godot plates in a staged Windows handbook, before export."""
from pathlib import Path
import re
import struct
import sys


SCENES = ("book", "spell-star", "spell-rose", "room14", "duel", "strait",
          "straitMMO", "veille", "front", "nacrewing-arene", "party-ward",
          "party-ice", "arena-ward", "reliquaire")


def install(staging: Path, captures: Path, delta: Path) -> None:
    staging = staging.resolve()
    guide = staging / "Aube.html"
    art = staging / "Aube"
    if (any(p.name.lower() == "outputs" for p in staging.parents) or
            any(staging.glob("*.pck")) or any(staging.glob("*.exe")) or
            guide.resolve() != guide or art.resolve() != art):
        raise ValueError("Choose an unpublished staging directory")
    for directory, marker in [(captures, "COMPASS GALLERY 26 frames=14 failures=0"),
                              (delta, "DELTA FRAMES 9 errors=0")]:
        log = (directory / "light.log").read_text(encoding="utf-8")
        if marker not in log or "ERROR:" in log or "WARNING:" in log:
            raise ValueError(f"Capture log failed in {directory}")
    text = guide.read_text(encoding="utf-8")
    if 'id="atlas"' not in text or 'id="garde"' not in text:
        raise ValueError("Not a Tide Compass guide")
    text = text.replace("Voir le Détroit dans la vue MMO de la 10.0.1",
                        "Voir le Détroit à hauteur de sorcier")
    text = text.replace("Une soigneuse suit son dernier allié sur la liste de gauche, en gardant sa cible adverse à droite",
                        "Fenn est sélectionné pour le soin à gauche. Le dernier sort d’Aveline apparaît à droite de l’horloge")
    sources = {key: captures / f"{key}.png" for key in SCENES}
    sources.update(well=delta / "spring.png", clash=delta / "ice.png")
    prepared = {}
    for key, source in sources.items():
        name = f"{key}.png"
        target = art / name
        if target.resolve() != target or f'"Aube/{name}"' not in text:
            raise ValueError(f"Missing or redirected plate {name}")
        content = source.read_bytes()
        if (len(content) < 10000 or not content.startswith(b"\x89PNG\r\n\x1a\n")
                or not content.endswith(b"IEND\xaeB\x60\x82")):
            raise ValueError(f"Invalid frame {name}")
        width, height = struct.unpack(">II", content[16:24])
        if width < 1080 or height < 810 or width * 9 != height * (12 if key == "nacrewing-arene" else 16):
            raise ValueError(f"Unexpected aspect ratio for {name}")
        pattern = rf'<img\b[^>]*src="Aube/{re.escape(name)}"[^>]*>'
        text = re.sub(pattern, lambda m: re.sub(r'width="[0-9]+" height="[0-9]+"',
                      f'width="{width}" height="{height}"', m[0]), text)
        prepared[target] = content
    # Verify the full set before changing any of the staged files. Replace
    # staged paths, so hard links to an older plate are never edited in place.
    for target, content in [*prepared.items(), (guide, text.encode("utf-8"))]:
        if target.is_file() and target.read_bytes() == content:
            continue
        temp = target.with_suffix(target.suffix + ".staging")
        with temp.open("xb") as stream:
            stream.write(content)
        temp.replace(target)
    print(f"Checked {len(prepared)} plates in {guide.name}")


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit("Usage: compass_gallery.py <staging> <gallery capture> <delta capture>")
    install(*map(Path, sys.argv[1:]))
