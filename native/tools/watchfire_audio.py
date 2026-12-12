"""Render the bronze watchfire, sleet front and Cinderbolt to mono PCM."""

import math
import random

from pearl_audio import RATE, glass_tap, write_cue


def watchfire_draw():
    rng = random.Random(42019)
    samples = [0.0] * round(RATE * 1.31)
    phase = air = pressure = 0.0
    for i in range(len(samples)):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        air += 0.16 * (noise - air)
        pressure += 0.024 * (noise - pressure)
        phase += math.tau * (108 + 28 * (1 - math.exp(-t / 0.34))) / RATE
        voice = math.sin(phase) + 0.26 * math.sin(2.017 * phase + 0.18 * math.sin(t * 37))
        swell = (1 - math.exp(-t / 0.14)) * math.exp(-max(t - 0.48, 0) / 0.22)
        samples[i] = swell * (0.50 * voice + 1.6 * (air - pressure))
    for start, pitch in ((0.027, 313), (0.085, 422), (0.53, 586)):
        glass_tap(samples, start, pitch, 0.42, 0.26)
    return samples


def watchfire_break():
    rng = random.Random(19406)
    samples = [0.0] * round(RATE * 1.22)
    dark = bright = phase = 0.0
    for i in range(len(samples)):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        bright += 0.38 * (noise - bright)
        dark += 0.019 * (noise - dark)
        phase += math.tau * (49 + 66 * math.exp(-t / 0.061)) / RATE
        gust = min(1.0, t / 0.013) * math.exp(-t / 0.27)
        samples[i] = gust * (0.62 * math.sin(phase) + 1.83 * (bright - dark))
    for i in range(13):
        glass_tap(samples, 0.019 + 0.40 * (i / 13) ** 1.6,
                  rng.uniform(830, 2460), rng.uniform(0.06, 0.16), rng.uniform(0.026, 0.071))
    return samples


def cinderbolt():
    samples = [0.0] * round(RATE * 0.58)
    phase = 0.0
    for i in range(len(samples)):
        t = i / RATE
        phase += math.tau * (271 + 461 * math.exp(-t / 0.064)) / RATE
        burst = min(1.0, t / 0.006) * math.exp(-t / 0.081)
        samples[i] = burst * (math.sin(phase) + 0.37 * math.sin(1.51 * phase))
    glass_tap(samples, 0.012, 953, 0.48, 0.10)
    glass_tap(samples, 0.049, 436, 0.35, 0.093)
    return samples


if __name__ == "__main__":
    write_cue("watchfire_draw", watchfire_draw())
    write_cue("watchfire_break", watchfire_break())
    write_cue("cinderbolt", cinderbolt())
