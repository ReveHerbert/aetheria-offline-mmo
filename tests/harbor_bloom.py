"""Check rendered --graphics-qa harbor captures for black pits inside white bloom.

Run with Python and Pillow, passing the capture directory as the argument.
Check the immediate vicinity of each candidate so staff crystals, white hair,
metal, snow and other intentionally bright surfaces can stay bright.
"""
import argparse
from pathlib import Path

from PIL import Image


def bloom_pits(frame):
    image = frame.convert("RGB")
    pixels = image.load()
    # The affected MSAA samples project as one or two black pixels inside
    # a wholly overexposed disk several pixels across in the tonemapped image.
    radius = 3
    for y in range(radius, image.height - radius):
        for x in range(radius, image.width - radius):
            r, g, b = pixels[x, y]
            if r >= 8 or g >= 8 or b >= 8:
                continue
            if (min(pixels[x - radius, y]) >= 230 and min(pixels[x + radius, y]) >= 230
                    and min(pixels[x, y - radius]) >= 230 and min(pixels[x, y + radius]) >= 230):
                yield x, y


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("captures", type=Path)
    args = parser.parse_args()
    size = None
    failed = False
    for name in ("Balanced", "High", "Ultra"):
        path = args.captures / f"Harbor-{name}.png"
        with Image.open(path) as image:
            if size is not None and image.size != size:
                parser.error(f"{path} has a different frame size")
            size = image.size
            pits = list(bloom_pits(image))
            print(name, size, len(pits), "bloom pits", pits[:10])
            failed |= bool(pits)
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
