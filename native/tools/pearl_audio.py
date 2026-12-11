"""Synthesize Velis's three acoustic cues as mono PCM."""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 32000
ART = Path(__file__).resolve().parents[1] / "art"


def glass_tap(samples, start, frequency, level, decay):
    """A water-loaded glass shell has slightly inharmonic, damped modes."""
    offset = round(start * RATE)
    modes = ((1.0, 1.0), (2.68, 0.25), (4.11, 0.12), (5.82, 0.045))
    for i in range(len(samples) - offset):
        t = i / RATE
        phase = math.tau * frequency * t
        note = 0.0
        for ratio, weight in modes:
            note += weight * math.sin(phase * ratio) * math.exp(-t * math.sqrt(ratio) / decay)
        samples[offset + i] += level * (1.0 - math.exp(-t / 0.002)) * note


def pearl_draw():
    samples = [0.0] * round(RATE * 1.53)
    phase = 0.0
    for i in range(len(samples)):
        t = i / RATE
        bow = min(1.0, t / 0.70)
        frequency = 168.0 + 26.0 * bow * bow
        phase += math.tau * frequency / RATE
        pressure = (1.0 - math.exp(-t / 0.21)) * math.exp(-max(t - 0.84, 0.0) / 0.13)
        friction = math.sin(2.31 * phase) * (0.32 + 0.06 * math.sin(37.0 * t))
        samples[i] = pressure * (0.8 * math.sin(phase) + friction + 0.09 * math.sin(4.62 * phase))
    # The unsealing pearl catches a short, higher overtone as the iris opens.
    glass_tap(samples, 0.9, 614.0, 0.69, 0.21)
    return samples


def pearl_break():
    samples = [0.0] * round(RATE * 1.26)
    rng = random.Random(19967)
    glass_tap(samples, 0.0, 376.0, 0.9, 0.27)
    for start, pitch in ((0.014, 1039), (0.043, 1218), (0.071, 871), (0.143, 712), (0.245, 528)):
        glass_tap(samples, start, pitch, rng.uniform(0.16, 0.32), rng.uniform(0.08, 0.18))
    # A short band of splintering noise precedes the falling fragments.
    dark = bright = 0.0
    for i in range(round(0.085 * RATE)):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        dark += 0.12 * (noise - dark)
        bright += 0.73 * (noise - bright)
        samples[i] += 1.9 * (bright - dark) * math.exp(-t / 0.015) * min(1.0, t / 0.0015)
    return samples


def pearl_impact():
    rng = random.Random(8717)
    samples = [0.0] * round(RATE * 1.68)
    phase = slow = fast = 0.0
    for i in range(len(samples)):
        t = i / RATE
        phase += math.tau * (57.0 + 91.0 * math.exp(-t / 0.087)) / RATE
        noise = rng.uniform(-1.0, 1.0)
        slow += 0.011 * (noise - slow)
        fast += 0.18 * (noise - fast)
        swell = (1.0 - math.exp(-t / 0.009)) * math.exp(-t / 0.37)
        pressure = 0.68 * math.sin(phase) + 0.22 * math.sin(phase * 2.013)
        samples[i] = swell * (pressure + 1.6 * (fast - slow) * math.exp(-t / 0.29))
    glass_tap(samples, 0.027, 273.0, 0.34, 0.31)
    return samples


def write_cue(name, samples):
    # Short reflections carry the same stone-vault signature across all cues.
    wet = samples.copy()
    for delay, gain in ((0.043, 0.15), (0.071, 0.105), (0.119, 0.065)):
        offset = round(delay * RATE)
        dark = 0.0
        for i in range(offset, len(samples)):
            dark += 0.24 * (samples[i - offset] - dark)
            wet[i] += dark * gain
    peak = max(map(abs, wet))
    frames = bytearray()
    for i, sample in enumerate(wet):
        fade = min(1.0, (len(wet) - 1 - i) / (RATE * 0.06))
        frames.extend(struct.pack("<h", round(23000 * sample / peak * fade)))
    with wave.open(str(ART / (name + ".wav")), "wb") as out:
        out.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        out.writeframes(frames)


if __name__ == "__main__":
    write_cue("pearl_draw", pearl_draw())
    write_cue("pearl_break", pearl_break())
    write_cue("pearl_impact", pearl_impact())
