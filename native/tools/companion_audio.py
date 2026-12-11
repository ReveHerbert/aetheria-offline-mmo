"""Render the bowed and plucked strings used for field revival."""

import math
import struct
import wave
from pathlib import Path

RATE = 32000
ART = Path(__file__).resolve().parents[1] / "art"


def voice(samples, start, frequency, level, attack, decay, falling=False):
    offset = round(start * RATE)
    phase = 0.0
    for i in range(len(samples) - offset):
        t = i / RATE
        # A stopped string sags briefly under the bow on the descending cue.
        pitch = 1.0 + (0.023 * math.exp(-t / 0.12) if falling else 0.0)
        phase += math.tau * frequency * pitch / RATE
        stroke = (1.0 - math.exp(-t / attack)) * math.exp(-t / decay)
        wood = math.sin(phase) + 0.42 * math.sin(2.001 * phase)
        wood += 0.23 * math.sin(3.008 * phase) * math.exp(-t / 0.35)
        hair = 0.10 * math.sin(5.021 * phase) * math.exp(-t / 0.14)
        samples[offset + i] += level * stroke * (wood + hair)


def render(name, duration, notes):
    samples = [0.0] * round(RATE * duration)
    for note in notes:
        voice(samples, *note)
    peak = max(abs(s) for s in samples)
    data = bytearray()
    for i, sample in enumerate(samples):
        fade = min(1.0, (len(samples) - 1 - i) / (RATE * 0.08))
        data.extend(struct.pack("<h", round(23000 * sample * fade / peak)))
    with wave.open(str(ART / (name + ".wav")), "wb") as out:
        out.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        out.writeframes(data)


if __name__ == "__main__":
    render("companion_falls", 1.15, [
        (0.00, 246.94, 0.85, 0.035, 0.25, True),
        (0.12, 164.81, 0.95, 0.050, 0.28, True),
        (0.13, 82.40, 0.31, 0.040, 0.26, True),
    ])
    render("companion_returns", 1.55, [
        (0.00, 196.00, 0.90, 0.010, 0.48),
        (0.10, 293.66, 0.72, 0.013, 0.42),
        (0.22, 392.00, 0.51, 0.024, 0.48),
        (0.24, 587.33, 0.17, 0.035, 0.36),
    ])
