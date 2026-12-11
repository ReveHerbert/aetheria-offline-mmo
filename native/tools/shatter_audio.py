"""Render the short ice fracture heard when Falling Star consumes a mark."""

import math
import random

from pearl_audio import RATE, glass_tap, write_cue


def fracture():
    samples = [0.0] * round(RATE * 0.79)
    rng = random.Random(4277)
    dark = bright = 0.0
    phase = 0.0
    for i in range(len(samples)):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        dark += 0.037 * (noise - dark)
        bright += 0.53 * (noise - bright)
        # An ice sheet gives under pressure, then splinters twice in quick succession.
        crack = math.exp(-t / 0.020)
        for onset, strength in ((0.027, 0.67), (0.063, 0.30)):
            if t >= onset:
                crack += strength * math.exp(-(t - onset) / 0.011)
        phase += math.tau * (80 + 98 * math.exp(-t / 0.048)) / RATE
        contact = min(1.0, t / 0.0014)
        samples[i] = contact * (0.93 * (bright - dark) * crack + 0.37 * math.sin(phase) * math.exp(-t / 0.105))
    for onset, pitch, strength in ((0.012, 428, 0.24), (0.055, 1134, 0.15),
                                   (0.102, 723, 0.16), (0.159, 606, 0.095)):
        glass_tap(samples, onset, pitch, strength, 0.096)
    return samples


if __name__ == "__main__":
    write_cue("shatter", fracture())
