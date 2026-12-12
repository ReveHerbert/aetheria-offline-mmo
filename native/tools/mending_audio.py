"""Render the brief wet rim of the silver bowl heard when a heal arrives."""

import math

from pearl_audio import RATE, glass_tap, write_cue


def arrival():
    samples = [0.0] * round(RATE * 0.60)
    phase = 0.0
    for i in range(len(samples)):
        t = i / RATE
        # A small drop rises in pitch as the cavity in the water closes.
        pitch = 419.0 + 101.0 * (1.0 - math.exp(-t / 0.020))
        phase += math.tau * pitch / RATE
        attack = 1.0 - math.exp(-t / 0.005)
        samples[i] = attack * math.exp(-t / 0.055) * (0.50 * math.sin(phase) + 0.11 * math.sin(phase * 2.08))
    glass_tap(samples, 0.008, 304.0, 0.32, 0.13)
    glass_tap(samples, 0.028, 457.0, 0.15, 0.11)
    return samples


if __name__ == "__main__":
    write_cue("mending_arrival", arrival())
