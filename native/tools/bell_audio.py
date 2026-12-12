"""Render the Drowned Belfry bell and its reflected overtone as mono PCM."""
import math
import random
import struct
import wave
from pathlib import Path


RATE = 32000
ART = Path(__file__).resolve().parents[1] / "art"

# Frequency in Hz, initial amplitude, and seconds to decay by 1/e. The
# staggered third and nominal give the bronze a hollow, off-harmonic chord.
FIRST_MODES = (
    (85.6, .75, .39), (169.4, .94, .32), (204.2, .38, .28),
    (252.7, .27, .23), (348.6, .39, .21), (501.2, .20, .14),
    (689.9, .16, .089), (904.3, .11, .047),
)
RETURN_MODES = (
    (121.3, .38, .41), (243.8, .79, .37), (299.1, .40, .33),
    (363.5, .24, .26), (487.4, .85, .27), (695.7, .46, .18),
    (927.1, .27, .102), (1284.5, .17, .058),
)
RECOIL_MODES = (
    (182.0, .28, .30), (365.8, .74, .40), (548.9, .52, .35),
    (731.3, .46, .32), (932.7, .13, .15), (1099.4, .31, .17),
    (1461.1, .12, .10), (2007.2, .08, .045),
)


def render(name, modes, duration, wet_attack, seed):
    rng = random.Random(seed)
    count = round(duration * RATE)
    dry = [0.] * count
    for frequency, amplitude, decay in modes:
        # A cast bell's two near-degenerate shell modes beat against each other.
        split = rng.uniform(.0028, .0055)
        phase = rng.uniform(-.45, .45)
        angular = math.tau * frequency
        for i in range(count):
            t = i / RATE
            ringing = math.sin(angular * t + phase)
            ringing += .32 * math.sin(angular * (1. + split) * t - phase)
            dry[i] += amplitude * math.exp(-t / decay) * ringing

    water = 0.
    for i, tone in enumerate(dry):
        t = i / RATE
        water += .13 * (rng.uniform(-1., 1.) - water)
        onset = 1. - math.exp(-t / wet_attack)
        dry[i] = onset * (tone + .85 * water * math.exp(-t / .029))

    # First reflections from the flooded chamber. High frequencies decay at
    # every reflection. Separate delay lengths keep individual echoes diffuse.
    output = dry.copy()
    for seconds, gain, feedback in ((.0373, .17, .36), (.0599, .13, .31), (.0833, .11, .33)):
        delay = round(seconds * RATE)
        echoes = [0.] * delay
        dark = 0.
        for i, direct in enumerate(dry):
            tap = i % delay
            dark += .25 * (echoes[tap] - dark)
            output[i] += gain * dark
            echoes[tap] = direct + feedback * dark

    fade_samples = round(.11 * RATE)
    for i in range(fade_samples):
        output[-(i + 1)] *= .5 - .5 * math.cos(math.pi * i / (fade_samples - 1))
    peak = max(map(abs, output))
    scale = 32767 * 10 ** (-5.3 / 20) / peak
    with wave.open(str(ART / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(b"".join(struct.pack("<h", round(value * scale)) for value in output))


if __name__ == "__main__":
    render("first_toll", FIRST_MODES, 1.22, .004, 11341)
    render("return_toll", RETURN_MODES, 1.54, .0028, 71953)
    render("toll_recoil", RECOIL_MODES, 1.34, .008, 5583)
