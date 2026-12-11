"""Synthesize the exposed throat and electrical discharge in Vaelora's raid."""

import math
import random

from pearl_audio import RATE, glass_tap, write_cue


def inhale():
    samples = [0.0] * round(RATE * 1.14)
    rng = random.Random(2179)
    dark = bright = phase = 0.0
    for i in range(len(samples)):
        t = i / RATE
        u = t / 1.14
        noise = rng.uniform(-1., 1.)
        dark += 0.022 * (noise - dark)
        bright += (0.10 + 0.14 * u) * (noise - bright)
        phase += math.tau * (67 + 29 * u) / RATE
        pressure = (1-math.exp(-t/0.18)) * (0.33 + 0.67 * u) * min(1., (1.14-t)/0.07)
        rough = 0.80 + 0.15 * math.sin(phase * 0.19) + 0.08 * math.sin(phase * 0.32)
        samples[i] = pressure * (0.42 * math.sin(phase) + 0.15 * math.sin(phase * 2.92) + 1.5 * (bright-dark) * rough)
    return samples


def opening():
    samples = [0.0] * round(RATE * 0.94)
    phase = 0.0
    for i in range(len(samples)):
        t = i / RATE
        phase += math.tau * (153 + 32 * (1 - math.exp(-t / 0.115))) / RATE
        bow = (1 - math.exp(-t / 0.052)) * math.exp(-t / 0.22)
        samples[i] = bow * (0.50 * math.sin(phase) + 0.13 * math.sin(phase * 2.81))
    for onset, pitch, strength in ((0.09, 422, 0.28), (0.18, 633, 0.22), (0.21, 850, 0.06)):
        glass_tap(samples, onset, pitch, strength, 0.165)
    return samples


def discharge():
    samples = [0.0] * round(RATE * 0.80)
    rng = random.Random(1903)
    low = high = phase = 0.0
    for i in range(len(samples)):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        low += 0.04 * (noise - low)
        high += 0.60 * (noise - high)
        pulse = math.exp(-t / 0.019)
        for onset, gain in ((0.037, 0.85), (0.081, 0.56), (0.164, 0.19)):
            if t > onset:
                pulse += gain * math.exp(-(t-onset) / 0.015)
        phase += math.tau * (74 + 106 * math.exp(-t / 0.105)) / RATE
        contact = min(1.0, t / 0.0015)
        samples[i] = contact * (pulse * (high-low) + 0.50 * math.sin(phase) * math.exp(-t/0.145))
    glass_tap(samples, 0.040, 284, 0.30, 0.17)
    glass_tap(samples, 0.132, 442, 0.096, 0.12)
    return samples


if __name__ == "__main__":
    write_cue("rime_inhale", inhale())
    write_cue("rime_open", opening())
    write_cue("rime_ground", discharge())
