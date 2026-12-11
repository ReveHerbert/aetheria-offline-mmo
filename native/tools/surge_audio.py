"""Synthesize the intake and crest of the High Tide crossing as mono PCM."""

import math
import random
import struct
import wave
from pathlib import Path


RATE = 32000
ART = Path(__file__).resolve().parents[1] / "art"


def smooth(value):
    value = max(0.0, min(1.0, value))
    return value * value * (3.0 - 2.0 * value)


def add_bubble(samples, start, frequency, decay, level):
    """A small pocket of air oscillates faster as it collapses."""
    first = round(start * RATE)
    count = min(len(samples) - first, round(7.0 * decay * RATE))
    phase = 0.0
    for i in range(count):
        t = i / RATE
        tail = math.exp(-t / decay)
        phase += math.tau * frequency * (1.0 + .18 * (1.0 - tail)) / RATE
        samples[first+i] += level * (1.0 - math.exp(-t/.0018)) * tail * math.sin(phase)


def sea(duration, breaking, seed):
    rng = random.Random(seed)
    samples = [0.0] * round(RATE * duration)
    # Water displaced by the front, turbulence in the body, and foam.
    floor = deep = roll = spray = air = gust = 0.0
    for i in range(len(samples)):
        t = i / RATE
        white = rng.uniform(-1.0, 1.0)
        floor += .006 * (white-floor)
        deep += .029 * (white-deep)
        roll += .11 * (white-roll)
        spray += .48 * (white-spray)
        air += .76 * (white-air)
        gust += .0014 * (white-gust)
        ripple = .86 + .14 * math.sin(t*16.8 + 1.3*math.sin(4.4*t))
        turbulence = max(.52, min(1.45, ripple + 7.5*gust))

        if breaking:
            crest = (1.0-math.exp(-t/.014)) * math.exp(-t/.27)
            spill = smooth((t-.05)/.12) * math.exp(-max(t-.19,0.0)/.39)
            undertow = (1.0-math.exp(-t/.04)) * math.exp(-t/.41)
            signal = 2.7*(deep-floor)*undertow + 1.28*(roll-deep)*crest
            signal += turbulence*((spray-roll)*(.57*crest + .44*spill) + (air-spray)*.19*spill)
        else:
            draw = smooth(t/(duration*.84))
            wake = draw * (1.0-smooth((t-duration*.79)/(duration*.21)))
            # Two interlocking surges give the intake a rolling, human-scale pulse.
            lobe = .78 + .22 * math.sin(5.1*t + .9*math.sin(2.5*t))
            signal = 4.0*(deep-floor)*draw*lobe + 1.46*(roll-deep)*wake*turbulence
            signal += .21*(spray-roll)*wake*wake
        samples[i] = signal

    # Small irregular clusters catch light across the crest; the intake has
    # fewer, larger and lower-pitched pockets in its last third.
    for _ in range(68 if breaking else 24):
        if breaking:
            start = .026 + rng.random()**1.7 * (duration-.14)
            frequency = rng.uniform(530.0, 2270.0)
            decay = rng.uniform(.003, .014)
            level = rng.uniform(.012, .080)*math.exp(-start/.67)
        else:
            start = .32 + rng.random()**.59 * (duration-.42)
            frequency = rng.uniform(155.0, 570.0)
            decay = rng.uniform(.012, .038)
            level = rng.uniform(.009, .044)*smooth(start/duration)
        add_bubble(samples,start,frequency,decay,level)

    # A short diffuse return from the stone bank follows the large body of water.
    dry = samples.copy()
    for seconds, gain in ((.0357,.16),(.0613,.11),(.0931,.065)):
        delay = round(seconds*RATE)
        dark = 0.0
        for i in range(delay,len(samples)):
            dark += .25*(dry[i-delay]-dark)
            samples[i] += dark*gain

    # Preserve headroom in the party mix and bring both waveform endpoints to zero.
    for i in range(len(samples)):
        samples[i] *= smooth(i/(.007*RATE)) * smooth((len(samples)-1-i)/(.16*RATE))
    return samples


def write(name, samples, peak_db):
    gain = 32767*10**(peak_db/20) / max(map(abs,samples))
    pcm = bytearray(len(samples)*2)
    for i,value in enumerate(samples):
        struct.pack_into("<h",pcm,2*i,round(value*gain))
    with wave.open(str(ART/(name+".wav")),"wb") as stream:
        stream.setparams((1,2,RATE,0,"NONE","not compressed"))
        stream.writeframes(pcm)


if __name__ == "__main__":
    write("surge_draw",sea(1.90,False,61913),-4.9)
    write("surge_break",sea(1.36,True,76369),-4.5)
