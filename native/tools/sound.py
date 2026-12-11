"""Synthesize original one-shot spell and UI sounds, with a damped stone-room tail."""
from pathlib import Path
import math
import random
import struct
import wave
root = Path(__file__).resolve().parents[1] / "art"
spec = {
    "bolt": (.28, 380, 125, .15), "frost": (.85, 920, 180, .55),
    "star": (1.1, 200, 39, .48), "arc": (.39, 610, 71, .76),
    "dragon": (1.6, 105, 37, .52), "step": (.35, 205, 72, .46),
    "tonic": (.53, 360, 860, .08), "chime": (1.5, 550, 546, .02),
}
rate = 32000
for seed, (name, (length, high, low, noise)) in enumerate(spec.items()):
    rng = random.Random(3912 + seed)
    n = int(rate * length)
    samples = [0.] * n
    phase = hiss = 0.
    for i in range(n):
        t = i / n
        phase += math.tau * (low + (high-low) * math.exp(-4*t)) / rate
        hiss = .64*hiss + .36*rng.uniform(-1, 1)
        env = min(1.,i/(rate*.012)) * math.exp(-3.9*t) * min(1., (1-t)*15)
        ring = math.sin(phase) + .28*math.sin(phase*2.013) + .16*math.sin(phase*3.077)
        samples[i] = env*((1-noise)*.58*ring + 1.65*noise*hiss)
        if i >= 2410: samples[i] += .16*samples[i-2410]
    with wave.open(str(root/(name+".wav")), "wb") as file:
        file.setparams((1,2,rate,0,"NONE","not compressed"))
        file.writeframes(b"".join(struct.pack("<h",int(max(-1,min(1,v))*23800)) for v in samples))

# A loop of bowed open fifths, tide wash, and a distant bell in the harbor.
rate=22050
duration=24
rng=random.Random(8220)
wash=0.
out=bytearray()
for i in range(rate*duration):
    t=i/rate
    swell=.5-.5*math.cos(math.tau*t/duration)
    wash=wash*.985+rng.uniform(-1,1)*.015
    string=0.
    for k,f in enumerate((55.,82.5,110.,123.75,146.66667)):
        vibrato=.14*math.sin(math.tau*t*(.125+.0416667*k))
        partial=math.sin(math.tau*f*t+vibrato)+.19*math.sin(math.tau*t*f*2+vibrato)
        string+=partial*(.036 if k<3 else .018)*(.64+.36*math.cos(math.tau*t/duration+k*.89))
    bell_time=t-5.
    bell=(math.sin(math.tau*327*bell_time)+.32*math.sin(math.tau*874.8*bell_time))*math.exp(-max(0,bell_time)*.86)*.053 if bell_time>=0 else 0
    signal=(string+wash*.38+bell)*min(1,t/.5,(duration-t)/.5)
    out.extend(struct.pack("<h",round(signal*28000)))
with wave.open(str(root/"lysmer_tide.wav"),"wb") as file:
    file.setparams((1,2,rate,0,"NONE","not compressed"))
    file.writeframes(out)
