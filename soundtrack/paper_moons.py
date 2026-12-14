"""Paper Moons • After Hours. Render only the University court cue.

Feed the original stereo master from native/art/soundings/00.ogg to this
offline arrangement. The game still streams one ordinary Vorbis loop.
"""
import argparse
import hashlib
import json
from pathlib import Path

import numpy as np
import scipy.signal as signal
import soundfile as sf


ORIGINAL = "ea97611bd3d97c570abeaf293abee82b8526ea195881dd8f0d5c8a1e91154aeb"
RATE = 32000
TAU = np.pi * 2
SCALE = (0, 2, 3, 5, 7, 9, 10)
# Bass degrees of the four verses in D Dorian, from soundings.py.
ROOTS = (1, 4, 1, 3, 4, 3, 3, 1, 6, 3, 2, 6, 6, 4, 2, 5,
         4, 5, 7, 2, 6, 4, 4, 2, 1, 6, 3, 3, 2, 3, 5, 1)


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def band(x, lo, hi):
    # Warm up both filter poles from the end of the same loop.
    sos = signal.butter(2, (lo, hi), btype="bandpass", fs=RATE, output="sos")
    padded = np.concatenate((x[-RATE:], x))
    return signal.sosfilt(sos, padded, axis=0)[RATE:].astype("f")


def rms(x):
    return float(np.sqrt(np.mean(np.square(x), dtype="d")))


def add(track, start, mono, pan, level):
    # Each note can ring over the splice, including the first reverse swell.
    pos = round(start * RATE) % len(track)
    for channel, gain in enumerate((1. - pan, 1. + pan)):
        note = mono * (level * np.sqrt(gain))
        take = min(len(track) - pos, len(note))
        track[pos:pos + take, channel] += note[:take]
        if take < len(note):
            track[:len(note) - take, channel] += note[take:]


def celesta(midi, bend, backwards):
    t = np.arange(round(RATE * 4.8), dtype="f") / RATE
    phase = TAU * hz(midi) * (t + .00082 * np.sin(TAU * .48 * t + bend))
    # Worn felt under the hammer. The two tines disagree by about seven cents.
    y = (.64 * np.sin(phase) + .36 * np.sin(phase * 1.0043)) * np.exp(-1.26 * t)
    y += .17 * np.sin(2.013 * phase) * np.exp(-2.2 * t)
    y += .14 * np.sin(3.964 * phase) * np.exp(-3.1 * t)
    y += .07 * np.sin(5.15 * phase) * np.exp(-8.1 * t)
    y *= np.minimum(1., (4.8 - t) * 3)
    if backwards:
        return (y * np.minimum(1., t / .22))[::-1]
    return y * (1. - np.exp(-95 * t))


def reflections(layer, beat):
    # Asymmetric, progressively darker echoes from the two university wings.
    wet = band(layer, 155, 2750)
    for delay, gain, cutoff in ((1.51, .29, 2050), (3.02, .17, 1430),
                                (5.98, .10, 1120), (8.97, .072, 900)):
        wet = band(wet[:, ::-1], 165, cutoff)
        layer += gain * np.roll(wet, round(delay * beat * RATE), axis=0)


def ghost_choir(note, detune, length):
    # A softly whistling synthetic vowel whose formants drift out of tune.
    t = np.arange(round(RATE * length), dtype="f") / RATE
    env = np.sin(np.pi * t / length) ** 2
    phase = TAU * hz(note) * (t + .0013 * np.sin(2.5 * t + detune))
    return env * (.52 * np.sin(phase * .997) + .33 * np.sin(phase * 1.003)
                  + .22 * np.sin(phase * 2 + .76 * np.sin(t * 1.77))
                  + .12 * np.sin(phase * 3.004) + .052 * np.sin(phase * 4.98))


def tape(x, strength):
    # Integer cycles around the loop keep wow, flutter and the seam continuous.
    out = np.empty_like(x)
    for pos in range(0, len(x), 16384):
        j = np.arange(pos, min(pos + 16384, len(x)))
        p = TAU * j / len(x)
        wobble = (.0026 * np.sin(14 * p) + .00068 * np.sin(53 * p + .68)
                  + .000046 * np.sin(387 * p + 1.2))
        index = j + (RATE * strength) * wobble
        left = np.floor(index).astype(np.int64)
        frac = (index - left)[:, None]
        out[j] = x[left % len(x)] * (1. - frac) + x[(left + 1) % len(x)] * frac
    return out


def arrange(dry):
    rng = np.random.default_rng(814701)
    beat = len(dry) / (192 * RATE)
    bar = 6 * beat
    bells = np.zeros_like(dry)
    # A question from the stairwell. The second answer arrives a semitone
    # below the first, then the phrase unwinds over the last eight bars.
    phrases = (
        (0, 4.58, 76, .033), (1, 1.22, 74, .044), (1, 4.57, 69, .040),
        (3, 3.82, 72, .039), (4, .94, 71, .039), (4, 2.64, 69, .024),
        (6, 1.42, 64, .036), (7, 2.12, 62, .049),
        (9, 3.78, 76, .035), (10, .70, 74, .039), (10, 3.60, 67, .044),
        (11, 1.25, 65, .041), (11, 4.08, 64, .032), (12, .55, 62, .044),
        (14, 4.14, 71, .044), (15, 2.25, 70, .023), (15, 3.21, 69, .045),
        (17, .91, 69, .028), (17, 4.54, 76, .030), (19, 3.33, 74, .032),
        (22, 2.25, 71, .031), (23, 3.11, 64, .038),
        (24, 4.58, 76, .044), (25, 1.22, 74, .037), (25, 4.60, 69, .049),
        (27, 1.50, 67, .037), (28, .51, 65, .029), (28, 4.91, 64, .033),
        (30, 2.88, 57, .034), (30, 4.32, 64, .029), (31, 1.55, 62, .039),
    )
    for b, tick, note, volume in phrases:
        pan = .49 * np.sin(.8 * b + .24 * tick)
        add(bells, b * bar + tick * beat, celesta(note, b, False), pan, volume)
    for b, note in ((0, 74), (3, 69), (7, 62), (9, 72), (12, 69),
                    (16, 71), (18, 67), (22, 74), (25, 69), (29, 65), (31, 62)):
        swell = celesta(note, .3 * b, True)
        add(bells, b * bar + .16 - len(swell) / RATE, swell, -.48 * np.cos(b), .065)
    # A distant music box repeats only the last three notes. It slips a
    # little further behind the pulse each time it returns.
    for b, pitches in ((1, (81, 79, 74)), (7, (76, 77, 74)), (11, (81, 83, 77)),
                       (15, (79, 76, 72)), (23, (79, 83, 81)), (30, (81, 79, 74))):
        for i, midi in enumerate(pitches):
            entry = b * bar + beat * (.51 + i * (1.42 + b / 110))
            tone = celesta(midi - .11 + i * .052, .33 * b, False)
            add(bells, entry, tone, .4 * np.cos(b), (.022, .017, .013)[i])
    reflections(bells, beat)
    choir = np.zeros_like(dry)
    for b, degree in enumerate(ROOTS):
        # A low D pedal and slowly moving fifths leave room for the original
        # glass melody, with one held ninth through the flute's silent bars.
        height = SCALE[degree - 1]
        bass = 50 + height - (12 if height >= 6 else 0)
        volume = (.75, 1., .68, .84)[b // 8]
        add(choir, (b - .47) * bar, ghost_choir(bass, b, 1.94 * bar), .07, .047 * volume)
        upper = 62 + SCALE[(degree + 3) % 7]
        add(choir, (b - .54) * bar, ghost_choir(upper, b * .7, 2.02 * bar),
            .46 * np.sin(.76 * b), .032 * volume)
        if b in (0, 6, 10, 14, 23, 28):
            add(choir, (b - .46) * bar, ghost_choir(64, b, 2.9 * bar), -.4, .021)
    # A distant reflection of the real performance, played backwards into
    # selected downbeats. All passages come from the original hub recording.
    hall = band(dry.mean(axis=1), 280, 1640)
    width = round(4.5 * beat * RATE)
    window = np.sin(np.linspace(0, np.pi, width, dtype="f")) ** 2
    for b in (0, 4, 8, 11, 15, 18, 21, 24, 27, 31):
        phrase = hall[round(b * bar * RATE):][:width][::-1] * window
        add(choir, b * bar - 4.08 * beat, phrase, .57 * np.cos(b), .36)
    # Glue the new parts to the source with a slow tape transport. Most of
    # the original performance stays centred, especially the low strings.
    bed = band(dry, 42, 3100)
    mix = .19 * dry + .62 * tape(bed, .85)
    mix += .23 * tape(band(dry[:, ::-1], 145, 1980), -1.32)
    # Let the original band recede in the last bar of each verse. The
    # unhurried answer in the hall stays audible through the transition.
    for b in (7, 15, 23, 31):
        section = mix[round((b - .25) * bar * RATE):round((b + 1.) * bar * RATE)]
        section *= (1. - .32 * np.sin(np.linspace(0, np.pi, len(section), dtype="f")) ** 2)[:, None]
    mix += tape(1.19 * bells + 1.12 * choir, 1.21)
    dust = band(rng.standard_normal(len(dry), dtype="f"), 460, 3160)
    mix += .00125 * dust[:, None] / rms(dust)
    mix = np.tanh(mix * 1.08)
    return mix * (.95 * rms(dry) / rms(mix))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if hashlib.sha256(args.source.read_bytes()).hexdigest() != ORIGINAL:
        raise ValueError("Expected the original Paper Moons recording")
    dry, rate = sf.read(args.source, dtype="float32")
    if rate != RATE or dry.shape != (2614468, 2):
        raise ValueError("Unexpected hub master")
    mix = arrange(dry)
    args.output.mkdir(parents=True, exist_ok=True)
    dest = args.output / "00.ogg"
    if dest.exists():
        raise FileExistsError(dest)
    with sf.SoundFile(dest, "w", RATE, 2, format="OGG", subtype="VORBIS", compression_level=.57) as f:
        for i in range(0, len(mix), 4096):
            f.write(mix[i:i + 4096])
    decoded, rate = sf.read(dest, dtype="float32")
    assert decoded.shape == dry.shape and rate == RATE and np.isfinite(decoded).all()
    assert .89 < rms(decoded) / rms(dry) < 1.02 and abs(decoded).max() < .9
    assert dest.stat().st_size <= args.source.stat().st_size * 1.05
    jumps = np.abs(np.diff(decoded, axis=0))
    seam = float(np.max(np.abs(decoded[0] - decoded[-1])))
    assert seam < np.quantile(jumps, .999)
    print(json.dumps(dict(seconds=len(decoded) / rate, peak=float(abs(decoded).max()),
                          rms=rms(decoded), original_rms=rms(dry), seam=seam,
                          correlation=float(np.corrcoef(decoded.T)[0, 1]),
                          bytes=dest.stat().st_size, sha256=hashlib.sha256(dest.read_bytes()).hexdigest())))


if __name__ == "__main__":
    main()
