"""Forge the Watch's three-blade command seal and render its two-note horn call."""
import math
import random

from PIL import Image, ImageDraw
from pearl_audio import ART, RATE, write_cue


def command_seal():
    size = 384
    image = Image.new("RGB", (size, size))
    pixels = image.load()
    rng = random.Random(351)
    for y in range(size):
        for x in range(size):
            u, v = (x - 192) / 192, (y - 187) / 192
            r = math.hypot(u, v)
            a = math.atan2(v, u)
            pitting = 3.5 * math.sin(62 * r + 4 * math.sin(3 * a)) + rng.gauss(0, 3.5)
            value = max(0, 1 - r * .8) * (22 - 7*u - 13*v) + pitting
            pixels[x, y] = tuple(max(0, int(base + value)) for base in (18, 30, 39))
    draw = ImageDraw.Draw(image)
    for box, color, width in ((23, "#101820", 10), (28, "#796f58", 4), (32, "#41494b", 5),
                               (39, "#a59d84", 2), (43, "#111e25", 4), (62, "#596065", 1)):
        draw.ellipse((box, box-5, size-box, size-box-5), outline=color, width=width)
    for i in range(72):
        a = i * math.tau / 72
        reach = 154 if i % 6 else 147
        points = [(192+math.cos(a)*r,187+math.sin(a)*r) for r in (reach,158)]
        draw.line(points, fill="#797363" if i % 6 else "#aba18b", width=2)

    def blade(angle, length, width):
        dx, dy = math.cos(angle), math.sin(angle)
        def point(u, v):
            return (round(192+dx*u-dy*v), round(206+dy*u+dx*v))
        tip, back = point(14, 0), point(length, 0)
        left, right = point(length*.73,-width), point(length*.73,width)
        spine = point(length*.78, -2)
        draw.polygon([point(12,5), point(length*.72,width+6), point(length+2,5),
                      point(length*.72,-width+4)], fill="#101921")
        draw.polygon([tip,left,back,right], fill="#596b78", outline="#b8c5c6", width=2)
        draw.polygon([tip,left,spine], fill="#b9c9cc")
        draw.polygon([tip,spine,right], fill="#6c818d")
        draw.polygon([left,back,spine], fill="#96a7a9")
        draw.polygon([spine,back,right], fill="#57646b")
        draw.line([tip,spine], fill="#e1e2d4", width=3)
        for d in (.55,.62,.85):
            draw.line([point(length*d-2,-width*.30),point(length*d+2,-width*.75)],
                      fill="#677a82", width=2)
    blade(-math.pi*.5,133,18)
    blade(-math.pi*.83,138,20)
    blade(-math.pi*.17,138,20)
    draw.polygon([(192,217),(203,238),(192,262),(181,238)], fill="#9e8b65",outline="#d5c099",width=2)
    draw.polygon([(192,222),(197,237),(192,252),(187,237)], fill="#2f4d5e")
    image.resize((128,128),Image.Resampling.LANCZOS).save(ART / "focus_insignia.webp",lossless=True)


def command_call():
    samples = [0.] * round(.81 * RATE)
    rng = random.Random(1837)
    for start, pitch, length, strength in ((.015,195.,.18,.74),(.236,261.,.36,1.)):
        phase = air = 0.
        for i in range(round(length * RATE)):
            t = i / RATE
            opening = min(1.,t/.048)
            env = opening * min(1.,(length-t)/.107)
            phase += math.tau*pitch*(.964+.036*opening+.002*math.sin(27*t))/RATE
            air += .10*(rng.uniform(-1,1)-air)
            horn = math.sin(phase)+.46*math.sin(2*phase+.20)+.19*math.sin(3*phase)+.056*math.sin(5*phase)
            samples[round(start*RATE)+i] = strength*env*(horn+.42*air*(1.-opening*.7))
    write_cue("focus_call",samples)


if __name__ == "__main__":
    command_seal()
    command_call()
