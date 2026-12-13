"""Bake an offline chart in a fresh staging directory next to a copy of the guide."""
from pathlib import Path
import json
import re
import sys


def render(chart: Path, guide: Path) -> None:
    data = json.loads((chart / "routes.json").read_text(encoding="utf-8"))
    pairs = {f"{a}-{b}" for a in range(18) for b in range(18) if a != b}
    if (len(data["pins"]) != 18 or set(data["routes"]) != pairs or
            {r[2] for r in data["routes"].values()} != set(range(-1, 5))):
        raise ValueError("Incomplete Delta route data")
    payload = json.dumps(data, separators=(",", ":"), allow_nan=False)
    template = Path(__file__).with_name("delta_atlas.html").read_text(encoding="utf-8")
    if "<" in payload or template.count("__ATLAS_JSON__") != 1:
        raise ValueError("Unexpected chart input")
    html = guide.read_text(encoding="utf-8")
    # Match the previous static chart or an already baked one, only in Delta.
    section = re.search(r'<section id="delta">.*?</section>', html, re.S)
    if not section or 'href="#delta"' not in html:
        raise ValueError("Missing Delta section or navigation link")
    figures = [match for match in re.finditer(r'<figure\b.*?</figure>', section[0], re.S)
               if 'src="Aube/delta.png"' in match[0]]
    if len(figures) != 1:
        raise ValueError("Expected one Delta chart")
    pos = section.start()
    start, end = figures[0].span()
    fragment = template.replace("__ATLAS_JSON__", payload).strip()
    image = (chart / "delta.png").read_bytes()
    if not image.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError("Missing PNG chart")
    (guide.parent / "Aube" / "delta.png").write_bytes(image)
    guide.write_text(html[:pos + start] + fragment + html[pos + end:],
                     encoding="utf-8", newline="\n")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Usage: python checks/delta_guide.py <generated chart folder> <staged Aube.html>")
    render(Path(sys.argv[1]), Path(sys.argv[2]))
