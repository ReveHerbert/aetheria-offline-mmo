"""Voice the Choir of Salt's stopped bronze pipes, with a short stone-vault tail."""
import math
import random

from pearl_audio import RATE, write_cue


def pipe_voice():
    rng = random.Random(1861)
    samples = [0.] * round(1.42 * RATE)
    # Unequal pipe lengths and slightly delayed attacks keep the chord breathing.
    for pitch, delay, weight in ((73.416, 0., .45), (146.832, .022, .67),
                                 (220.2, .049, .32), (294.3, .091, .16)):
        phase = air = pressure = 0.
        for i in range(round(delay * RATE), len(samples)):
            t = i / RATE - delay
            noise = rng.uniform(-1., 1.)
            air += .34 * (noise - air)
            pressure += .018 * (air - pressure)
            settle = math.exp(-t / .047)
            frequency = pitch * (1. - .023 * settle + .0013 * math.sin(t * 19.))
            phase += math.tau * frequency / RATE
            wind = (1. - math.exp(-t / .050)) * math.exp(-max(t - .55, 0.) / .15)
            stopped = math.sin(phase) + .27 * math.sin(3. * phase + .11)
            stopped += .077 * math.sin(5. * phase) + .026 * math.sin(7. * phase)
            lip = .046 * math.sin(2. * phase + 1.2) + (air - pressure) * (.08 + .48 * settle)
            samples[i] += weight * wind * (stopped + lip)
    return samples


if __name__ == "__main__":
    write_cue("tidal_organ", pipe_voice())
