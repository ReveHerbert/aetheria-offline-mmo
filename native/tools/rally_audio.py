"""Render the brass foot hitting stone and the short snap of the pennon."""

import math
import random

from pearl_audio import RATE, glass_tap, write_cue


def plant_standard():
    samples = [0.0] * round(RATE * 0.67)
    rng = random.Random(4601)
    low = high = 0.0
    for i in range(len(samples)):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        low += 0.032 * (noise - low)
        high += 0.29 * (noise - high)
        thud = math.sin(math.tau * 103 * t) * math.exp(-t / 0.045)
        snap = 0.0 if t < 0.072 else (1 - math.exp(-(t-0.072)/0.019)) * math.exp(-(t-0.072)/0.065)
        samples[i] = min(1.0, t/0.0014) * (0.50 * thud + (high-low) * (math.exp(-t/0.015) + snap * 0.69))
    glass_tap(samples, 0.003, 334, 0.43, 0.115)
    glass_tap(samples, 0.024, 553, 0.15, 0.105)
    return samples


if __name__ == "__main__":
    write_cue("rally_standard", plant_standard())
