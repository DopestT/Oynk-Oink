"""Render every OINKOYNK sound effect from scratch. No samples, network or runtime dependencies.

    python3 tools/make_sounds.py            render all of them into godot/sound/
    python3 tools/make_sounds.py kick clear render only the names given

Needs numpy only, like score.py. The random seed comes from each sound's name, so
a sound renders the same every time and changing one leaves the others alone.
Tuned sounds are rendered in C without a third, so level_sound.gd can shift
them into the key of each level's music, major or minor.
"""
import math
from pathlib import Path
import sys
import wave
import zlib
import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "godot" / "sound"
TAU = math.tau
SOUNDS = {}
# Loudest 100 ms of every sound, K-weighted. Relative levels live in bank.gd.
LOUDNESS = -14.0
CEILING = 0.84


def sound(name, **options):
    def keep(fn):
        SOUNDS[name] = (fn, options)
        return fn
    return keep


# ---------------------------------------------------------------- toolbox

def clock(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def curve(points, n):
    """Straight lines through (position 0..1, value) pairs."""
    xs, ys = zip(*points)
    return np.interp(np.linspace(0, 1, n), xs, ys)


def glide(points, n):
    """Like curve, but in octaves. For frequencies."""
    return np.exp2(curve([(x, math.log2(y)) for x, y in points], n))


def turn(freq):
    return TAU * np.cumsum(freq) / RATE


def hump(t, attack, decay):
    return np.minimum(1, t / attack) * np.exp(-t / decay)


def swell(n, up, down, power=1.0):
    """Raised-cosine fade in and out, as fractions of the whole."""
    x = np.linspace(0, 1, n)
    rise = 0.5 - 0.5 * np.cos(np.pi * np.clip(x / max(up, 1e-6), 0, 1))
    fall = 0.5 - 0.5 * np.cos(np.pi * np.clip((1 - x) / max(down, 1e-6), 0, 1))
    return (rise * fall) ** power


def respond(x, response):
    """Filter with a causal response given at each bin. Padding keeps the tail from wrapping."""
    size = 1 << math.ceil(math.log2(len(x) + RATE // 2))
    z = np.exp(-1j * TAU * np.arange(size // 2 + 1) / size)
    return np.fft.irfft(np.fft.rfft(x, size) * response(z), size)[:len(x)]


def biquad(x, kind, freq, q=0.707, gain=0.0):
    w = TAU * freq / RATE
    c, alpha = math.cos(w), math.sin(w) / (2 * q)
    if kind == "low":
        b, a = [(1 - c) / 2, 1 - c, (1 - c) / 2], [1 + alpha, -2 * c, 1 - alpha]
    elif kind == "high":
        b, a = [(1 + c) / 2, -1 - c, (1 + c) / 2], [1 + alpha, -2 * c, 1 - alpha]
    elif kind == "band":
        b, a = [alpha, 0, -alpha], [1 + alpha, -2 * c, 1 - alpha]
    else:
        g = 10 ** (gain / 40)
        b, a = [1 + alpha * g, -2 * c, 1 - alpha * g], [1 + alpha / g, -2 * c, 1 - alpha / g]
    return respond(x, lambda z: (b[0] + b[1] * z + b[2] * z * z) / (a[0] + a[1] * z + a[2] * z * z))


def hiss(rng, n, center, width, power=1.0):
    """Noise whose colour moves. center in Hz and width in octaves, each a number or a curve."""
    frame, hop = 1024, 256
    count = n // hop + 6
    spots = np.clip((np.arange(count) - 2) * hop, 0, max(n - 1, 0))
    mid = np.broadcast_to(center, (n,))[spots][:, None]
    wide = np.broadcast_to(width, (n,))[spots][:, None]
    bins = np.fft.rfftfreq(frame, 1 / RATE)[None, :].clip(20)
    shape = np.exp(-0.5 * np.abs(np.log2(bins / mid) / wide) ** 2)
    grains = np.fft.irfft((rng.normal(size=shape.shape) + 1j * rng.normal(size=shape.shape)) * shape, axis=1)
    window = np.sin(np.pi * (np.arange(frame) + 0.5) / frame)
    out = np.zeros(count * hop + frame)
    for i in range(count):
        out[i * hop:i * hop + frame] += grains[i] * window
    out = out[2 * hop:2 * hop + n]
    # Even the level out, so moving the colour doesn't move the volume.
    level = np.sqrt((shape ** 2).sum(axis=1))
    return out / np.interp(np.arange(n), (np.arange(count) - 2) * hop, level) * 9.0 * power


def ring(rng, t, modes, spread=0.012):
    """A struck object: (Hz, level, seconds to fade to a third) for each of its modes."""
    out = np.zeros(len(t))
    for freq, level, fade in modes:
        f = freq * (1 + rng.uniform(-spread, spread))
        out += level * np.sin(TAU * f * t + rng.uniform(0, 0.6)) * np.exp(-t / fade)
    return out * np.minimum(1, t / 0.0006)


def tap(rng, t, center, width, fade, attack=0.0004):
    return hiss(rng, len(t), center, width) * hump(t, attack, fade)


def drop(t, start, end, speed, fade, attack=0.001):
    """A body thump: a sine that falls from start to end."""
    return np.sin(TAU * (end * t + (start - end) * (1 - np.exp(-t * speed)) / speed)) * hump(t, attack, fade)


def note(semitone, base=261.6256):
    return base * 2 ** (semitone / 12)


def bell(t, freq, fade=0.35, bright=1.0):
    mod = np.sin(TAU * freq * 3.5 * t) * np.exp(-t / (fade * 0.22)) * 1.1 * bright
    v = np.sin(TAU * freq * t + mod) + 0.32 * np.sin(TAU * freq * 2.001 * t) * np.exp(-t / (fade * 0.5))
    return v * hump(t, 0.0015, fade)


def mallet(t, freq, fade=0.25):
    v = np.sin(TAU * freq * t) + 0.36 * np.sin(TAU * freq * 3.98 * t) * np.exp(-t / 0.035)
    return (v + 0.10 * np.sin(TAU * freq * 9.6 * t) * np.exp(-t / 0.012)) * hump(t, 0.0012, fade)


def horn(t, freq, hold, seed=0):
    """Warm detuned brass for the fanfare."""
    out = np.zeros(len(t))
    env = np.minimum(1, t / 0.022) * np.where(t < hold, 0.82 + 0.18 * np.exp(-t / 0.08), 0.82 * np.exp(-(t - hold) / 0.11))
    vib = 1 + 0.004 * np.sin(TAU * 5.4 * t) * np.clip((t - 0.18) * 4, 0, 1)
    for k, det in enumerate([-0.0028, 0.0, 0.0031]):
        phase = turn(freq * (1 + det) * vib) + seed + k
        for h in range(1, 13):
            if freq * h > 9000:
                break
            # Upper partials open with the envelope, the way a lip buzz does.
            out += np.sin(h * phase) / h ** 1.15 * env ** (1 + h * 0.23)
    return out / 3.4


def rounded(part, share=0.12):
    """Close the last stretch smoothly, so a tail that is still ringing doesn't click."""
    close = int(len(part) * share)
    part = np.array(part, dtype=float)
    part[len(part) - close:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, close))
    return part


def place(out, at, part, gain=1.0):
    start = int(at * RATE)
    part = rounded(part)
    end = min(len(out), start + len(part))
    if end > start:
        out[start:end] += part[:end - start] * gain
    return out


def room(rng, x, seconds=0.25, wet=0.16, bright=5200):
    """A small rooftop: a few early echoes and a short dark tail, baked in."""
    x = rounded(x)
    n = int(seconds * 1.6 * RATE)
    t = np.arange(n) / RATE
    tail = rng.normal(size=n) * np.exp(-t / (seconds * 0.36)) * np.clip((t - 0.009) / 0.012, 0, 1)
    tail = biquad(biquad(tail, "low", bright), "high", 260)
    tail /= math.sqrt(np.sum(tail ** 2)) + 1e-9
    for gap, level in [(0.013, 0.5), (0.0217, -0.36), (0.034, 0.27)]:
        tail[int(gap * RATE)] += level
    size = 1 << math.ceil(math.log2(len(x) + n))
    echo = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)[:len(x) + n]
    return np.concatenate([x, np.zeros(n)]) + echo * wet


def drive(x, amount):
    return np.tanh(x * amount) / math.tanh(amount)


def loudest(x):
    """Peak 100 ms loudness with the BS.1770 K-weighting."""
    mono = x if x.ndim == 1 else x.mean(axis=1)
    pad = np.concatenate([mono, np.zeros(RATE // 10)])
    y = respond(pad, lambda z: (1.5308 - 2.6509 * z + 1.1691 * z * z) / (1 - 1.6637 * z + 0.7126 * z * z)
                * (1 - 2 * z + z * z) / (1 - 1.98912 * z + 0.98915 * z * z))
    span = RATE // 10
    total = np.cumsum(np.concatenate([[0.0], y ** 2]))
    return -0.691 + 10 * math.log10(np.max(total[span:] - total[:-span]) / span + 1e-12)


# ---------------------------------------------------------------- pig voices

class Pig:
    def __init__(self, name, pitch, tract, rough, breath, pace=1.0, quirk=""):
        self.name, self.pitch, self.tract, self.rough = name, pitch, tract, rough
        self.breath, self.pace, self.quirk = breath, pace, quirk


# In the crew's own order, 1 to 8.
CREW = [
    Pig("Oynk", 205, 1.00, 0.35, 0.40),
    Pig("Porkchop", 118, 0.80, 0.55, 0.45, 1.15),
    Pig("Glitch", 190, 1.02, 0.20, 0.20, 1.0, "digital"),
    Pig("Penny", 330, 1.17, 0.16, 0.28, 0.9),
    Pig("Snort", 142, 0.86, 0.75, 1.05, 1.1, "snort"),
    Pig("Truffle", 236, 1.05, 0.30, 0.55, 1.0, "sniff"),
    Pig("Nibbles", 455, 1.36, 0.10, 0.25, 0.72, "double"),
    Pig("Grumble", 94, 0.75, 0.90, 0.55, 1.35),
]


def throat(rng, seconds, pitch, vowels, loud, pig, squeal=False):
    """A pig's voice: vocal-fold harmonics and rattling breath through moving formants.

    vowels: (position, first, second, third formant in Hz). loud: (position, level).
    """
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    wobble = np.interp(t, np.arange(0, seconds + 0.02, 0.009),
                       rng.normal(size=len(np.arange(0, seconds + 0.02, 0.009))))
    f0 = glide(pitch, n) * (1 + 0.022 * wobble)
    phase = turn(f0)
    tracks = [glide([(v[0], v[k] * pig.tract) for v in vowels], n) for k in (1, 2, 3)]
    widths = [90, 130, 210]
    levels = [1.0, 0.72, 0.36]

    def mouth(f):
        gain = np.zeros_like(f)
        for track, bw, level in zip(tracks, widths, levels):
            gain += level / np.sqrt((1 - (f / track) ** 2) ** 2 + (f * bw * 2.2 / track ** 2) ** 2)
        return gain

    out = np.zeros(n)
    tilt = 1.15 if squeal else 1.45
    for h in range(1, 90):
        f = h * f0
        if f.min() > 11000:
            break
        out += np.sin(h * phase + 0.7 * h) * h ** -tilt * mouth(f) * (f < 12000)
    # The rattle: every other fold beat lands softer, and the breath is chopped with it.
    growl = 1 - pig.rough * (0.5 + 0.5 * np.sin(phase / 2 + 0.6)) ** 2
    flutter = (0.5 + 0.5 * np.sin(turn(np.full(n, 33.0 * pig.tract) * (1 + 0.2 * wobble)))) ** 3
    breath = sum(hiss(rng, n, tr, 0.24) * lv for tr, lv in zip(tracks, [0.5, 1.0, 0.8]))
    breath *= 0.35 + 0.65 * flutter if pig.rough > 0.25 else 0.8
    out = out / (np.std(out) + 1e-9) * growl + 0.42 * pig.breath * breath / (np.std(breath) + 1e-9)
    return drive(out * curve(loud, n) * 0.42, 1.2)


def snuffle(rng, seconds, pig, rate=30.0):
    """Air through a snout, with no voice in it."""
    n = int(seconds * RATE)
    speed = glide([(0, rate * 0.8), (0.5, rate * 1.25), (1, rate * 0.7)], n)
    flap = (0.5 + 0.5 * np.sin(turn(speed))) ** 4
    air = hiss(rng, n, 620 * pig.tract, 0.35) + 0.9 * hiss(rng, n, 1500 * pig.tract, 0.28) + 0.5 * hiss(rng, n, 2900 * pig.tract, 0.35)
    return air / np.std(air) * (0.16 + flap) * swell(n, 0.18, 0.35) * 0.5


def crunch(x, hold, steps):
    """Glitch's lo-fi circuit."""
    idx = (np.arange(len(x)) // hold) * hold
    return np.round(x[idx] * steps) / steps


def oink(rng, pig, high=1.0, stretch=1.0):
    d = 0.21 * pig.pace * stretch
    p = pig.pitch * high
    body = throat(rng, d, [(0, p * 0.86), (0.3, p * 1.18), (0.7, p * 1.05), (1, p * 0.72)],
                  [(0, 430, 820, 2300), (0.35, 540, 1050, 2400), (0.75, 330, 2050, 2800), (1, 260, 1700, 2600)],
                  [(0, 0), (0.10, 0.75), (0.35, 1), (0.72, 0.8), (0.86, 0.25), (1, 0)], pig)
    out = np.zeros(int((d + 0.1) * RATE))
    lead = 0.05 if pig.quirk != "snort" else 0.0
    sn = snuffle(rng, 0.09, pig)
    place(out, 0, sn, 0.5)
    place(out, lead, body)
    # The hard K at the end: a small burst after the nose closes.
    k = tap(rng, clock(0.03), 1700 * pig.tract, 0.4, 0.007)
    place(out, lead + d * 0.93, k, 0.22)
    return out


def personality(rng, pig, x):
    if pig.quirk == "digital":
        t = np.arange(len(x)) / RATE
        x = crunch(x * (0.72 + 0.28 * np.sign(np.sin(TAU * 62 * t))), 5, 14)
        grain = int(0.034 * RATE)
        x = np.concatenate([x[:grain * 2], x[grain:grain * 2], x[grain:]])
        x = biquad(x, "low", 7800)
    return x


def pig_sounds(i, pig):
    @sound(f"pig{i + 1}_a")
    def first(rng):
        out = np.zeros(int(0.62 * RATE))
        if pig.quirk == "snort":
            place(out, 0, snuffle(rng, 0.24, pig, 26), 1.1)
            place(out, 0.17, oink(rng, pig, 0.95), 0.9)
        elif pig.quirk == "sniff":
            for k in range(2):
                place(out, k * 0.085, snuffle(rng, 0.075, pig, 46), 0.75)
            place(out, 0.18, oink(rng, pig, 1.05))
        elif pig.quirk == "double":
            place(out, 0, oink(rng, pig, 1.0))
            place(out, 0.16, oink(rng, pig, 1.18), 0.9)
        else:
            place(out, 0, oink(rng, pig))
        return room(rng, personality(rng, pig, out), 0.16, 0.10)

    @sound(f"pig{i + 1}_b")
    def second(rng):
        # Short and rising, for effort: also used quietly on some jumps.
        d = 0.13 * pig.pace
        p = pig.pitch
        x = throat(rng, d, [(0, p * 0.95), (0.6, p * 1.42), (1, p * 1.25)],
                   [(0, 380, 760, 2300), (0.5, 520, 980, 2400), (1, 420, 1350, 2600)],
                   [(0, 0), (0.12, 0.9), (0.5, 1), (1, 0)], pig)
        return room(rng, personality(rng, pig, x), 0.12, 0.08)

    @sound(f"pig{i + 1}_ow")
    def hurt(rng):
        d = 0.30 * (0.7 + 0.3 * pig.pace)
        p = min(pig.pitch * 2.6, 900) * (1.0 if pig.pitch < 300 else 0.95)
        x = throat(rng, d, [(0, p * 0.8), (0.16, p * 1.42), (0.45, p * 1.18), (1, p * 0.62)],
                   [(0, 480, 1700, 2700), (0.3, 420, 2250, 3000), (1, 560, 1500, 2600)],
                   [(0, 0), (0.06, 1), (0.5, 0.8), (1, 0)], pig, True)
        return room(rng, personality(rng, pig, x), 0.2, 0.12)

    @sound(f"pig{i + 1}_yay")
    def happy(rng):
        out = np.zeros(int(1.05 * RATE))
        gap = 0.2 * (0.75 + 0.25 * pig.pace)
        place(out, 0, oink(rng, pig, 1.0, 0.85), 0.9)
        place(out, gap, oink(rng, pig, 1.12, 0.85), 0.95)
        d = 0.36
        p = pig.pitch * 1.75
        place(out, gap * 2.05, throat(rng, d, [(0, p), (0.35, p * 1.5), (0.7, p * 1.62), (1, p * 1.1)],
              [(0, 420, 1500, 2600), (0.4, 380, 2200, 3000), (1, 460, 1800, 2700)],
              [(0, 0), (0.1, 0.9), (0.6, 1), (1, 0)], pig, True), 0.8)
        return room(rng, personality(rng, pig, out), 0.25, 0.14)


for number, member in enumerate(CREW):
    pig_sounds(number, member)


# ---------------------------------------------------------------- feet

def trotter(rng, t, body, click, weight):
    """Two toes land a few milliseconds apart."""
    out = np.zeros(len(t))
    for k, gain in enumerate([1.0, 0.62]):
        part = ring(rng, t, body, 0.05) + tap(rng, t, click, 0.55, 0.0035) * 0.9
        place(out, 0.0005 + k * rng.uniform(0.006, 0.012), part, gain)
    return out + drop(t, 150, 72, 90, 0.022) * weight


STEPS = {
    "deck": ([(182, 0.8, 0.017), (412, 0.55, 0.012), (905, 0.3, 0.007)], 2600, 0.8),
    "metal": ([(236, 0.6, 0.03), (587, 0.5, 0.034), (1210, 0.32, 0.026), (2140, 0.2, 0.02), (3320, 0.1, 0.014)], 3900, 0.55),
    "wood": ([(128, 0.9, 0.03), (268, 0.75, 0.022), (536, 0.34, 0.012), (1010, 0.15, 0.007)], 1700, 1.0),
}


def step_sounds(surface, setup):
    for k in range(4):
        @sound(f"step_{surface}_{k + 1}")
        def step(rng, setup=setup):
            return room(rng, trotter(rng, clock(0.09), *setup), 0.09, 0.07)
    for k in range(2):
        @sound(f"land_{surface}_{k + 1}")
        def land(rng, setup=setup):
            t = clock(0.24)
            body, click, weight = setup
            out = trotter(rng, t, [(f * 0.86, a, d * 1.7) for f, a, d in body], click * 0.8, 0)
            place(out, 0.016, trotter(rng, t, [(f * 0.93, a, d * 1.5) for f, a, d in body], click * 0.7, 0), 0.8)
            out += drop(t, 170, 54, 46, 0.05) * 1.9 * weight ** 0.5
            out += tap(rng, t, 700, 0.8, 0.03, 0.003) * 0.4
            return room(rng, drive(out, 1.1), 0.16, 0.11)


for floor_name, floor_setup in STEPS.items():
    step_sounds(floor_name, floor_setup)


# Running feet for the runner levels: a fuller, lower footfall than the walking
# trot. The ball of the foot lands with a soft body thump, the toes follow a few
# milliseconds later, and a short scuff trails off. Four of each, all different.
RUN_STEPS = {
    "deck": ([(210, 0.8, 0.024), (430, 0.7, 0.018), (860, 0.34, 0.01)], 2100, 0.55, 0.6),
    "metal": ([(240, 0.6, 0.04), (560, 0.62, 0.044), (1120, 0.4, 0.03), (1890, 0.2, 0.022), (2900, 0.08, 0.016)], 3000, 0.45, 0.35),
    "wood": ([(150, 0.9, 0.04), (300, 0.8, 0.03), (590, 0.42, 0.016), (1040, 0.16, 0.009)], 1500, 0.6, 0.45),
}


def run_step_sounds(surface, setup):
    body, click, weight, scuff = setup
    for k in range(4):
        @sound(f"run_{surface}_{k + 1}")
        def run_step(rng, body=body, click=click, weight=weight, scuff=scuff):
            t = clock(0.17)
            # Heavier when the whole body comes down on it.
            out = drop(t, rng.uniform(112, 132), rng.uniform(48, 58), 38, rng.uniform(0.04, 0.052)) * 1.5 * weight
            sole = ring(rng, t, [(f * rng.uniform(0.96, 1.04), a, d * 1.3) for f, a, d in body], 0.04)
            sole += tap(rng, t, click * rng.uniform(0.9, 1.1), 0.6, 0.006) * 0.75
            place(out, rng.uniform(0.002, 0.007), sole, 0.85)
            toes = ring(rng, t, [(f * 1.12, a * 0.5, d) for f, a, d in body], 0.05)
            place(out, rng.uniform(0.016, 0.026), toes, 0.35)
            drag = hiss(rng, len(t), curve([(0, click * 0.8), (1, click * 0.45)], len(t)), 0.9) * hump(t, 0.008, 0.03)
            place(out, 0.01, drag, scuff * 0.18)
            return room(rng, drive(biquad(out, "high", 45), 1.15), 0.12, 0.08)


for floor_name, floor_setup in RUN_STEPS.items():
    run_step_sounds(floor_name, floor_setup)


@sound("jump_1")
@sound("jump_2")
def jump(rng):
    t = clock(0.24)
    n = len(t)
    f = glide([(0, 215), (0.12, 240), (0.75, 560), (1, 600)], n)
    spring = (np.sin(turn(f)) + 0.24 * np.sin(2 * turn(f))) * hump(t, 0.004, 0.075) * (1 + 0.16 * np.sin(TAU * 31 * t))
    air = hiss(rng, n, glide([(0, 520), (0.5, 1900), (1, 3000)], n), 0.6) * swell(n, 0.25, 0.7)
    push = tap(rng, t, 1100, 0.7, 0.012) * 0.55 + drop(t, 190, 90, 60, 0.025) * 0.7
    return room(rng, spring * 0.8 + air * 0.42 + push, 0.12, 0.08)


@sound("skid")
def skid(rng):
    t = clock(0.26)
    n = len(t)
    grit = hiss(rng, n, glide([(0, 2600), (1, 1250)], n), 0.42) * swell(n, 0.12, 0.75)
    chatter = 0.55 + 0.45 * np.sin(turn(glide([(0, 74), (1, 38)], n)))
    return room(rng, grit * chatter, 0.1, 0.07)


# ---------------------------------------------------------------- what each pig does

@sound("kick")
def kick(rng):
    t = clock(0.24)
    n = len(t)
    air = hiss(rng, n, glide([(0, 480), (0.3, 2300), (1, 620)], n), 0.5) * swell(n, 0.28, 0.6) ** 1.3
    return room(rng, air + drop(t, 240, 95, 60, 0.03) * 0.5, 0.12, 0.08)


@sound("smash")
def smash(rng):
    t = clock(0.62)
    n = len(t)
    boom = drop(t, 175, 41, 24, 0.17) * 1.5
    crack = tap(rng, t, 1500, 1.1, 0.028) * 1.2
    dust = hiss(rng, n, glide([(0, 900), (1, 260)], n), 0.8) * hump(t, 0.008, 0.16) * 0.55
    out = drive(boom + crack + dust, 1.5)
    for _ in range(9):
        bit = clock(0.07)
        place(out, rng.uniform(0.06, 0.36), ring(rng, bit, [(rng.uniform(500, 2100), 1, 0.012), (rng.uniform(2200, 4200), 0.5, 0.007)]), rng.uniform(0.05, 0.2))
    return room(rng, out, 0.32, 0.2)


@sound("link")
def link(rng):
    out = np.zeros(int(0.52 * RATE))
    for k, semi in enumerate([12, 19, 17, 24, 22, 31]):
        t = clock(0.075)
        f = note(semi)
        v = np.sign(np.sin(TAU * f * t)) * 0.5 + np.sin(TAU * f * 2 * t) * 0.3
        place(out, 0.055 * k, biquad(v, "low", 5200) * hump(t, 0.002, 0.034), 0.55)
    t = clock(0.5)
    n = len(t)
    arc = hiss(rng, n, 4200, 0.7) * (rng.random(n // 220 + 1)[np.arange(n) // 220] > 0.6) * hump(t, 0.001, 0.13)
    hum = np.sign(np.sin(TAU * 98 * t)) * np.sin(TAU * 588 * t) * hump(t, 0.004, 0.09)
    out[:n] += biquad(arc, "high", 1500) * 0.6 + biquad(hum, "low", 3000) * 0.3
    return room(rng, out, 0.2, 0.12)


@sound("redirect")
def redirect(rng):
    t = clock(0.42)
    n = len(t)
    swish = hiss(rng, n, glide([(0, 900), (0.4, 3600), (1, 1500)], n), 0.42) * swell(n, 0.25, 0.65)
    bend = 1 + 0.10 * np.exp(-t / 0.05)
    ting = sum(a * np.sin(turn(f * bend)) * np.exp(-t / d) for f, a, d in
               [(1046, 0.6, 0.12), (1570, 0.42, 0.10), (2793, 0.22, 0.07), (4180, 0.1, 0.05)])
    return room(rng, swish * 0.6 + ting * hump(t, 0.0015, 0.2) * 0.8, 0.22, 0.14)


@sound("pulse")
def pulse(rng):
    t = clock(0.86)
    n = len(t)
    sub = np.sin(turn(glide([(0, 150), (0.12, 74), (1, 38)], n))) * hump(t, 0.003, 0.24)
    third = np.sin(3 * turn(glide([(0, 150), (0.12, 74), (1, 38)], n))) * hump(t, 0.003, 0.12) * 0.35
    wash = hiss(rng, n, glide([(0, 2400), (0.25, 900), (1, 220)], n), 0.7) * hump(t, 0.012, 0.2)
    ripple = 0.7 + 0.3 * np.sin(turn(glide([(0, 26), (1, 9)], n)))
    snort = snuffle(rng, 0.2, CREW[4], 34)
    out = drive(sub * 1.5 + third + wash * ripple * 0.8, 1.3)
    return room(rng, place(out, 0, snort, 0.55), 0.35, 0.18)


@sound("magpull")
def magpull(rng):
    t = clock(0.82)
    n = len(t)
    f = glide([(0, 74), (0.75, 196), (1, 208)], n) * (1 + 0.012 * np.sin(turn(glide([(0, 6), (1, 19)], n))))
    p = turn(f)
    hum = sum(np.sin(h * p) / h ** 0.9 * (0.4 + 0.6 * np.sin(TAU * (0.6 + 0.35 * h) * t + h) ** 2) for h in range(1, 12))
    env = curve([(0, 0), (0.06, 0.55), (0.7, 1), (0.84, 0.75), (1, 0)], n)
    draw = hiss(rng, n, glide([(0, 3800), (0.8, 900), (1, 700)], n), 0.35) * curve([(0, 0), (0.75, 1), (0.86, 0.2), (1, 0)], n)
    return room(rng, drive(hum * env * 0.42, 1.2) + draw * 0.24, 0.22, 0.13)


@sound("dive")
def dive(rng):
    t = clock(0.55)
    n = len(t)
    whistle = np.sin(turn(glide([(0, 1150), (0.4, 420), (1, 160)], n))) * swell(n, 0.05, 0.65) * 0.42
    air = hiss(rng, n, glide([(0, 2500), (0.45, 700), (1, 300)], n), 0.6) * swell(n, 0.12, 0.7)
    out = whistle + air * 0.55
    for _ in range(26):
        dirt = clock(0.035)
        at = 0.14 + rng.beta(1.4, 2.6) * 0.34
        place(out, at, tap(rng, dirt, rng.uniform(500, 1900), 0.4, 0.007), rng.uniform(0.15, 0.5))
    return room(rng, out, 0.14, 0.09)


@sound("rewind")
def rewind(rng):
    t = clock(0.88)
    n = len(t)
    speed = glide([(0, 6), (0.35, 17), (0.82, 29), (1, 9)], n)
    wow = np.sin(turn(speed))
    f = glide([(0, 260), (0.8, 980), (1, 340)], n) * np.exp2(0.42 * wow)
    tape = (np.sin(turn(f)) + 0.4 * np.sin(turn(f * 1.498))) * (0.6 + 0.4 * wow)
    rush = hiss(rng, n, glide([(0, 900), (0.8, 3600), (1, 1300)], n), 0.5) * (0.5 + 0.5 * wow)
    out = (tape * 0.5 + rush * 0.42) * curve([(0, 0), (0.08, 0.8), (0.8, 1), (0.93, 0.3), (1, 0)], n)
    stop = clock(0.06)
    place(out, 0.80, ring(rng, stop, [(310, 1, 0.012), (1450, 0.5, 0.007)]) + tap(rng, stop, 2400, 0.6, 0.004), 0.7)
    return room(rng, out, 0.18, 0.1)


# ---------------------------------------------------------------- the ball

@sound("ball_hit")
def ball_hit(rng):
    t = clock(0.3)
    body = drop(t, 255, 92, 62, 0.055) * 1.3 + 0.35 * drop(t, 510, 190, 62, 0.03)
    skin = tap(rng, t, 2100, 0.9, 0.007) * 1.1
    steel = ring(rng, t, [(812, 0.26, 0.05), (1237, 0.17, 0.036), (2010, 0.09, 0.02)])
    return room(rng, drive(body + skin + steel, 1.25), 0.18, 0.13)


@sound("ball_bounce_1")
@sound("ball_bounce_2")
@sound("ball_bounce_3")
def ball_bounce(rng):
    t = clock(0.17)
    base = rng.uniform(0.94, 1.07)
    v = drop(t, 230 * base, 118 * base, 70, 0.032) + ring(rng, t, [(640 * base, 0.24, 0.03), (1180 * base, 0.13, 0.018)])
    return room(rng, v + tap(rng, t, 1500, 0.7, 0.004) * 0.6, 0.12, 0.09)


@sound("ball_reset")
def ball_reset(rng):
    t = clock(0.3)
    n = len(t)
    out = np.sin(turn(glide([(0, 900), (0.35, 330), (0.5, 420), (1, 1150)], n))) * swell(n, 0.03, 0.5) * 0.6
    place(out, 0.115, mallet(clock(0.17), note(19), 0.05), 0.5)
    return room(rng, out + hiss(rng, n, 3400, 0.5) * swell(n, 0.5, 0.4) * 0.14, 0.14, 0.1)


# ---------------------------------------------------------------- rewards, all in C

@sound("pickup")
def pickup(rng):
    out = np.zeros(int(0.42 * RATE))
    for at, semi, gain in [(0, 19, 0.7), (0.055, 24, 1.0)]:
        place(out, at, bell(clock(0.36), note(semi), 0.10 if semi == 19 else 0.15), gain)
        place(out, at, mallet(clock(0.2), note(semi + 12), 0.04), gain * 0.22)
    t = clock(0.3)
    glint = hiss(rng, len(t), 7600, 0.35) * hump(t, 0.004, 0.06)
    return room(rng, place(out, 0.055, glint, 0.10), 0.22, 0.13, 8000)


@sound("bonus")
def bonus(rng):
    out = np.zeros(int(1.25 * RATE))
    for k, semi in enumerate([0, 7, 12, 14, 19, 24, 26, 31]):
        place(out, 0.062 * k, bell(clock(0.7), note(semi), 0.20 + 0.03 * k), 0.75)
        place(out, 0.062 * k + 0.031, bell(clock(0.3), note(semi + 12), 0.07, 0.6), 0.2)
    t = clock(0.5)
    n = len(t)
    zip_up = np.sin(turn(glide([(0, 130), (1, 1050)], n)) + 2.2 * np.sin(turn(glide([(0, 98), (1, 392)], n)))) * swell(n, 0.4, 0.4)
    out[:n] += zip_up * 0.16
    return room(rng, out, 0.5, 0.24, 8000)


@sound("checkpoint")
def checkpoint(rng):
    out = np.zeros(int(0.95 * RATE))
    for at, chord in [(0, [0, 7]), (0.13, [7, 12, 14])]:
        for semi in chord:
            place(out, at, mallet(clock(0.8), note(semi + 12), 0.30) + 0.25 * bell(clock(0.8), note(semi + 12), 0.24, 0.5), 0.55)
    return room(rng, out, 0.45, 0.2)


@sound("ready")
def ready(rng):
    out = np.zeros(int(0.32 * RATE))
    for at, semi in [(0, 24), (0.085, 31)]:
        t = clock(0.2)
        place(out, at, np.sin(TAU * note(semi) * t) * hump(t, 0.001, 0.05) + ring(rng, t, [(note(semi) * 2.76, 0.3, 0.012)]) + tap(rng, t, 3000, 0.6, 0.003) * 0.3)
    return room(rng, out, 0.15, 0.1)


@sound("lever")
def lever(rng):
    out = np.zeros(int(0.42 * RATE))
    for at in [0, 0.035, 0.066]:
        t = clock(0.07)
        place(out, at, ring(rng, t, [(430, 0.8, 0.012), (1330, 0.5, 0.008), (2900, 0.25, 0.005)]) + tap(rng, t, 2600, 0.6, 0.003), 0.6)
    place(out, 0.08, bell(clock(0.34), note(19), 0.11), 0.7)
    return room(rng, out, 0.2, 0.13)


@sound("plate")
def plate(rng):
    out = np.zeros(int(0.85 * RATE))
    t = clock(0.4)
    slam = drop(t, 180, 52, 40, 0.09) * 1.5 + ring(rng, t, [(164, 0.7, 0.09), (391, 0.5, 0.07), (873, 0.28, 0.045), (1610, 0.16, 0.03)]) + tap(rng, t, 1700, 0.9, 0.006)
    place(out, 0, drive(slam, 1.2))
    t = clock(0.08)
    place(out, 0.105, ring(rng, t, [(620, 0.8, 0.012), (1980, 0.6, 0.009)]) + tap(rng, t, 3300, 0.6, 0.003), 0.6)
    for at, semi in [(0.16, 12), (0.235, 19)]:
        place(out, at, mallet(clock(0.6), note(semi), 0.2) + 0.3 * bell(clock(0.6), note(semi), 0.16), 0.5)
    return room(rng, out, 0.35, 0.18)


@sound("relay")
def relay(rng):
    out = np.zeros(int(0.95 * RATE))
    for k, semi in enumerate([7, 12, 19]):
        t = clock(0.05)
        place(out, k * 0.085, ring(rng, t, [(900 + 160 * k, 0.8, 0.008), (2600, 0.5, 0.005)]) + tap(rng, t, 3600, 0.5, 0.0025), 0.45)
        t = clock(0.62)
        f = note(semi)
        glow = (np.sin(TAU * f * t) + 0.35 * np.sin(TAU * f * 2 * t) + 0.18 * np.sin(TAU * f * 3 * t)) * hump(t, 0.006, 0.17 + 0.05 * k)
        place(out, k * 0.085, glow, 0.6)
        place(out, k * 0.085, bell(t, f * 2, 0.13), 0.25)
    return room(rng, out, 0.4, 0.2)


@sound("go")
def go(rng):
    out = np.zeros(int(0.75 * RATE))
    for at, semi, hold in [(0, 7, 0.07), (0.11, 12, 0.22)]:
        place(out, at, horn(clock(0.55), note(semi), hold), 0.8)
        place(out, at, mallet(clock(0.4), note(semi + 12), 0.1), 0.3)
    t = clock(0.3)
    place(out, 0.11, tap(rng, t, 1900, 0.8, 0.045, 0.001), 0.35)
    place(out, 0.11, drop(t, 150, 55, 40, 0.09), 0.9)
    return room(rng, out, 0.3, 0.17)


@sound("clear", stereo=True)
def clear(rng):
    """Short, short, short, long. Open fifths and a ninth, so it fits major and minor alike."""
    n = int(2.75 * RATE)
    left, right = np.zeros(n), np.zeros(n)
    beat = 0.125
    line = [(0, [0, 7, 12], beat * 0.8), (1, [0, 7, 12], beat * 0.8), (2, [2, 7, 14], beat * 0.8),
            (3, [5, 12, 17], beat * 1.7), (5, [7, 14, 19], beat * 0.85), (6, [0, 7, 12, 14, 19], beat * 6.2)]
    for at, chord, hold in line:
        for k, semi in enumerate(chord):
            v = horn(clock(hold + 0.7), note(semi), hold, k)
            pan = (k / max(1, len(chord) - 1) - 0.5) * 0.7
            place(left, at * beat, v, 0.5 * math.sqrt(1 - pan))
            place(right, at * beat, v, 0.5 * math.sqrt(1 + pan))
        hit = clock(0.35)
        thud = drop(hit, 160, 50, 38, 0.10) * (1.5 if at in (0, 3, 6) else 0.8)
        for side in (left, right):
            place(side, at * beat, thud)
    for k, semi in enumerate([12, 19, 24, 26, 31, 36, 31, 38, 36]):
        v = bell(clock(0.7), note(semi), 0.2)
        place(left if k % 2 else right, 0.75 + k * 0.0625, v, 0.33)
        place(right if k % 2 else left, 0.77 + k * 0.0625, v, 0.16)
    for side in (left, right):
        crash = clock(1.5)
        place(side, 0.75, hiss(rng, len(crash), 6200, 0.75) * hump(crash, 0.002, 0.34), 0.28)
    return np.stack([room(rng, left, 0.6, 0.2), room(rng, right, 0.6, 0.2)], axis=1)


# ---------------------------------------------------------------- trouble

@sound("hit")
def hit(rng):
    t = clock(0.42)
    n = len(t)
    bonk = np.sin(turn(glide([(0, 620), (0.12, 330), (1, 210)], n))) * hump(t, 0.001, 0.07)
    thud = drop(t, 210, 48, 42, 0.09) * 1.4
    return room(rng, drive(bonk * 0.9 + thud + tap(rng, t, 1300, 1.0, 0.014), 1.4), 0.24, 0.15)


@sound("zap")
def zap(rng):
    t = clock(0.46)
    n = len(t)
    chop = rng.random(n // 260 + 1)[np.arange(n) // 260]
    arc = biquad(hiss(rng, n, 3600, 0.9), "high", 900) * (chop > 0.35) * hump(t, 0.0008, 0.12)
    buzz = drive(np.sin(TAU * 110 * t) * 4 + np.sin(TAU * 220 * t) * 2, 1.5) * (0.6 + 0.4 * chop) * hump(t, 0.001, 0.13)
    return room(rng, arc * 0.9 + biquad(buzz, "low", 3400) * 0.5 + drop(t, 900, 120, 60, 0.03) * 0.5, 0.2, 0.12)


@sound("fall")
def fall(rng):
    """The slide whistle, then the poof far below."""
    t = clock(0.5)
    n = len(t)
    f = glide([(0, 1500), (0.15, 1420), (1, 360)], n) * (1 + 0.011 * np.sin(TAU * 7.5 * t))
    whistle = (np.sin(turn(f)) + 0.12 * np.sin(2 * turn(f)) + 0.1 * hiss(rng, n, f, 0.12)) * swell(n, 0.06, 0.35)
    out = np.zeros(int(0.8 * RATE))
    place(out, 0, whistle, 0.8)
    p = clock(0.26)
    place(out, 0.44, drop(p, 130, 45, 34, 0.07) * 1.2 + tap(rng, p, 700, 0.9, 0.05, 0.005) * 0.7, 0.9)
    return room(rng, out, 0.35, 0.18)


@sound("respawn")
def respawn(rng):
    out = np.zeros(int(0.7 * RATE))
    for k, semi in enumerate([0, 5, 7, 12, 17, 19, 24]):
        place(out, k * 0.034, mallet(clock(0.35), note(semi + 12), 0.075), 0.5)
    t = clock(0.42)
    n = len(t)
    air = hiss(rng, n, glide([(0, 900), (1, 6200)], n), 0.4) * swell(n, 0.65, 0.3)
    place(out, 0, air, 0.28)
    pop = clock(0.1)
    place(out, 0.29, np.sin(turn(glide([(0, 300), (1, 760)], len(pop)))) * hump(pop, 0.002, 0.026), 0.6)
    return room(rng, out, 0.35, 0.2, 8000)


@sound("warning")
def warning(rng):
    """Runs for the 0.78 s the floor takes to charge, then grid_on takes over."""
    t = clock(0.80)
    n = len(t)
    f = glide([(0, 92), (1, 370)], n)
    whine = sum(np.sin(h * turn(f)) / h for h in (1, 2, 3, 5)) * curve([(0, 0.15), (0.9, 1), (1, 0)], n)
    out = whine * 0.4 * (0.75 + 0.25 * np.sin(turn(glide([(0, 9), (1, 34)], n))))
    for k in range(6):
        tick = clock(0.05)
        place(out, k * 0.13, ring(rng, tick, [(1250 + 130 * k, 0.8, 0.009), (3100, 0.3, 0.005)]), 0.5)
    return room(rng, out, 0.12, 0.08)


# ---------------------------------------------------------------- Power Plant

@sound("generator")
def generator(rng):
    out = np.zeros(int(2.1 * RATE))
    t = clock(0.3)
    place(out, 0, ring(rng, t, [(210, 1, 0.05), (640, 0.6, 0.03), (1520, 0.35, 0.02)]) + drop(t, 170, 60, 50, 0.07) + tap(rng, t, 2300, 0.8, 0.005), 0.8)
    t = clock(1.9)
    n = len(t)
    f = glide([(0, 26), (0.35, 78), (0.75, 110), (1, 110)], n)
    p = turn(f)
    spin = sum(np.sin(h * p + h) / h ** 1.1 for h in range(1, 14)) * (0.7 + 0.3 * np.sin(p * 0.5))
    whine = np.sin(turn(f * 11.02)) * 0.16
    env = curve([(0, 0), (0.12, 0.6), (0.55, 1), (0.75, 0.75), (1, 0)], n)
    place(out, 0.06, drive((spin * 0.32 + whine) * env, 1.3), 0.75)
    for k, semi in enumerate([0, 7, 12, 19]):
        place(out, 0.52 + 0.09 * k, bell(clock(0.8), note(semi), 0.26) + 0.6 * mallet(clock(0.8), note(semi), 0.2), 0.42)
    return room(rng, out, 0.45, 0.2)


@sound("gate")
def gate(rng):
    """The exit gate climbs for 1.25 s and locks open."""
    out = np.zeros(int(1.75 * RATE))
    t = clock(1.27)
    n = len(t)
    f = glide([(0, 62), (0.1, 118), (0.92, 132), (1, 88)], n)
    motor = biquad(drive(sum(np.sin(h * turn(f)) / h for h in range(1, 9)), 1.2), "low", 1500)
    rattle = hiss(rng, n, 1500, 0.6) * (0.35 + 0.65 * (np.sin(TAU * 21 * t) > 0.55)) * 0.35
    place(out, 0, (motor * 0.4 + rattle) * swell(n, 0.06, 0.05))
    t = clock(0.45)
    clang = ring(rng, t, [(142, 1, 0.10), (377, 0.7, 0.12), (742, 0.42, 0.09), (1395, 0.25, 0.06), (2480, 0.12, 0.04)])
    place(out, 1.25, clang + drop(t, 160, 52, 45, 0.08) + tap(rng, t, 1900, 0.8, 0.006), 0.9)
    return room(rng, out, 0.4, 0.2)


@sound("lift_stop")
def lift_stop(rng):
    t = clock(0.3)
    return room(rng, ring(rng, t, [(118, 1, 0.05), (286, 0.6, 0.04), (655, 0.3, 0.025)]) + tap(rng, t, 1200, 0.8, 0.012) * 0.7 + drop(t, 130, 55, 50, 0.05), 0.25, 0.15)


@sound("grid_on")
def grid_on(rng):
    t = clock(0.34)
    n = len(t)
    arc = biquad(hiss(rng, n, 3000, 0.9), "high", 700) * hump(t, 0.0008, 0.06)
    return room(rng, arc + drop(t, 420, 60, 70, 0.07) * 0.9 + drive(np.sin(TAU * 110 * t) * 3, 1.5) * hump(t, 0.002, 0.09) * 0.35, 0.18, 0.12)


# ---------------------------------------------------------------- Service Alley

@sound("shutters")
def shutters(rng):
    out = np.zeros(int(1.3 * RATE))
    t = clock(0.5)
    place(out, 0, drive(drop(t, 165, 44, 26, 0.14) * 1.5 + tap(rng, t, 1300, 1.1, 0.04), 1.5))
    for k in range(22):
        bit = clock(0.24)
        at = 0.015 + 0.75 * (k / 22) ** 1.5 + rng.uniform(0, 0.03)
        base = rng.uniform(240, 620)
        slat = ring(rng, bit, [(base, 1, 0.045), (base * 2.71, 0.55, 0.035), (base * 5.2, 0.3, 0.02), (base * 8.4, 0.14, 0.012)], 0.05)
        place(out, at, slat + tap(rng, bit, 2600, 0.8, 0.005) * 0.7, 0.72 * (1 - k / 26) ** 1.4)
    return room(rng, out, 0.42, 0.22)


@sound("bridge")
def bridge(rng):
    """Deck plates rattle out one after another and lock."""
    out = np.zeros(int(1.15 * RATE))
    for k in range(6):
        t = clock(0.16)
        rise = 1.06 ** k
        place(out, 0.095 * k, ring(rng, t, [(226 * rise, 0.9, 0.03), (561 * rise, 0.6, 0.026), (1190 * rise, 0.3, 0.018)]) + tap(rng, t, 2000, 0.7, 0.004) + drop(t, 140, 70, 60, 0.03) * 0.5, 0.5 + 0.05 * k)
    t = clock(0.4)
    place(out, 0.62, drop(t, 150, 48, 40, 0.09) * 1.3 + ring(rng, t, [(158, 0.8, 0.09), (402, 0.5, 0.07), (930, 0.22, 0.04)]) + tap(rng, t, 1500, 0.8, 0.008), 0.95)
    return room(rng, out, 0.38, 0.2)


@sound("steam_warn")
def steam_warn(rng):
    """Pressure climbs for the 0.54 s the grate glows gold."""
    t = clock(0.56)
    n = len(t)
    leak = hiss(rng, n, glide([(0, 1700), (1, 4600)], n), 0.3) * curve([(0, 0), (0.85, 1), (1, 0.4)], n)
    out = leak * (0.6 + 0.4 * np.sin(turn(glide([(0, 14), (1, 46)], n))))
    pipe = np.sin(turn(glide([(0, 330), (1, 760)], n))) * curve([(0, 0), (0.8, 0.22), (1, 0)], n)
    return room(rng, out * 0.8 + pipe, 0.12, 0.08)


@sound("steam")
def steam(rng):
    t = clock(1.42)
    n = len(t)
    env = np.where(t < 1.28, 0.62 + 0.38 * np.exp(-t / 0.12), 0.62 * np.exp(-(t - 1.28) / 0.04)) * np.minimum(1, t / 0.004)
    wash = hiss(rng, n, glide([(0, 1800), (0.06, 3300), (1, 2900)], n), 0.95) + 0.5 * hiss(rng, n, 7400, 0.5)
    rumble = hiss(rng, n, 210, 0.5) * 0.4
    return room(rng, (wash + rumble) * env * (1 + 0.08 * np.sin(TAU * 17 * t)) + drop(t, 260, 90, 50, 0.04) * 0.8, 0.2, 0.1)


@sound("bot_beep")
def bot_beep(rng):
    out = np.zeros(int(0.3 * RATE))
    for at in (0, 0.105):
        t = clock(0.075)
        place(out, at, (np.sin(TAU * 1175 * t) + 0.3 * np.sign(np.sin(TAU * 1175 * t))) * swell(len(t), 0.06, 0.12), 0.7)
    return room(rng, biquad(out, "low", 4200), 0.14, 0.1)


# ---------------------------------------------------------------- Morning Rush

@sound("magnet")
def magnet(rng):
    """The dock magnet takes hold while Truffle pulls."""
    t = clock(0.7)
    n = len(t)
    p = turn(glide([(0, 55), (0.5, 110), (1, 110)], n))
    v = sum(np.sin(h * p + 0.4 * h) / h for h in range(1, 10)) * swell(n, 0.35, 0.45) * (0.75 + 0.25 * np.sin(TAU * 13 * t))
    return room(rng, drive(v * 0.5, 1.2) + ring(rng, t, [(392, 0.35, 0.16), (587, 0.22, 0.12)]) * 0.6, 0.25, 0.14)


@sound("tram_bell")
def tram_bell(rng):
    out = np.zeros(int(1.45 * RATE))
    for at in (0, 0.2):
        t = clock(1.2)
        v = sum(a * np.sin(TAU * f * t) * np.exp(-t / d) for f, a, d in
                [(note(19), 1, 0.36), (note(19) * 2.005, 0.6, 0.26), (note(19) * 2.76, 0.42, 0.16), (note(19) * 5.4, 0.2, 0.07), (note(19) * 8.2, 0.08, 0.03)])
        place(out, at, v * np.minimum(1, t / 0.0008) + tap(rng, t, 3800, 0.5, 0.003) * 0.3, 0.6)
    return room(rng, out, 0.45, 0.2)


@sound("tram_clack_1")
@sound("tram_clack_2")
def tram_clack(rng):
    t = clock(0.2)
    out = np.zeros(len(t))
    for at, gain in [(0, 1.0), (0.048, 0.8)]:
        place(out, at, ring(rng, t, [(196, 0.9, 0.022), (484, 0.6, 0.02), (1120, 0.34, 0.014), (2350, 0.14, 0.008)], 0.04) + tap(rng, t, 1900, 0.7, 0.004) * 0.8 + drop(t, 120, 62, 70, 0.028), gain * 0.7)
    return room(rng, out, 0.16, 0.12)


@sound("tram_dock")
def tram_dock(rng):
    out = np.zeros(int(1.0 * RATE))
    t = clock(0.42)
    n = len(t)
    f = glide([(0, 2050), (1, 1500)], n)
    squeal = (np.sin(turn(f)) + 0.5 * np.sin(turn(f * 1.51))) * swell(n, 0.2, 0.5) * (0.7 + 0.3 * np.sin(TAU * 37 * t))
    place(out, 0, squeal, 0.10)
    t = clock(0.5)
    place(out, 0.02, drop(t, 140, 46, 36, 0.11) * 1.3 + ring(rng, t, [(131, 0.9, 0.09), (322, 0.6, 0.07), (788, 0.3, 0.04)]) + tap(rng, t, 1300, 0.8, 0.012), 0.8)
    t = clock(0.6)
    place(out, 0.2, hiss(rng, len(t), glide([(0, 3800), (1, 2100)], len(t)), 0.6) * hump(t, 0.012, 0.14), 0.42)
    return room(rng, out, 0.35, 0.18)


@sound("crossing")
def crossing(rng):
    """One stroke of the level-crossing bell. The game rings it left, right, left, right."""
    t = clock(0.5)
    f = note(24) * 1.012
    v = sum(a * np.sin(TAU * f * r * t) * np.exp(-t / d) for r, a, d in [(1, 1, 0.13), (2.41, 0.5, 0.08), (3.9, 0.3, 0.05), (6.3, 0.12, 0.02)])
    return room(rng, v * np.minimum(1, t / 0.0006) + tap(rng, t, 4200, 0.5, 0.002) * 0.4, 0.25, 0.15)


@sound("spring")
def spring(rng):
    """The awning: canvas slap, then a long happy boing."""
    t = clock(0.85)
    n = len(t)
    f = glide([(0, 128), (0.1, 205), (1, 415)], n) * (1 + 0.16 * np.sin(turn(glide([(0, 15), (1, 24)], n))) * np.exp(-t / 0.3))
    p = turn(f)
    boing = (np.sin(p) + 0.45 * np.sin(2 * p) + 0.22 * np.sin(3.02 * p)) * hump(t, 0.004, 0.24)
    slap = tap(rng, t, 1100, 0.9, 0.018) * 0.9 + drop(t, 200, 70, 50, 0.05)
    air = hiss(rng, n, glide([(0, 500), (0.6, 2600), (1, 3600)], n), 0.55) * swell(n, 0.35, 0.55)
    return room(rng, boing * 0.85 + slap + air * 0.28, 0.22, 0.13)


@sound("crate")
def crate(rng):
    out = np.zeros(int(0.6 * RATE))
    t = clock(0.3)
    place(out, 0, drop(t, 210, 78, 48, 0.05) * 1.1 + tap(rng, t, 1500, 1.0, 0.016) + ring(rng, t, STEPS["wood"][0]) * 0.8)
    for k in range(13):
        bit = clock(0.1)
        base = rng.uniform(260, 900)
        plank = ring(rng, bit, [(base, 1, 0.018), (base * 2.3, 0.5, 0.011), (base * 4.1, 0.2, 0.006)], 0.05) + tap(rng, bit, 2300, 0.8, 0.003) * 0.5
        place(out, 0.02 + 0.32 * (k / 13) ** 1.3 + rng.uniform(0, 0.02), plank, 0.6 * (1 - k / 15))
    return room(rng, out, 0.18, 0.12)


@sound("swoosh")
def swoosh(rng):
    """The bakery sign going by, with a creak in its chain."""
    t = clock(0.6)
    n = len(t)
    air = hiss(rng, n, glide([(0, 260), (0.5, 760), (1, 230)], n), 0.6) * swell(n, 0.5, 0.5) ** 1.5
    creak = np.sin(turn(glide([(0, 540), (0.4, 690), (1, 470)], n))) * (0.5 + 0.5 * np.sin(turn(glide([(0, 44), (1, 27)], n)))) ** 3 * swell(n, 0.4, 0.4)
    return room(rng, air + creak * 0.22, 0.2, 0.12)


@sound("birds")
def birds(rng):
    """A startled bird leaves in a hurry."""
    out = np.zeros(int(0.75 * RATE))
    for k in range(9):
        t = clock(0.06)
        place(out, 0.055 * k * (1 + 0.02 * k), hiss(rng, len(t), 1900 + 120 * k, 0.6) * swell(len(t), 0.3, 0.5), 0.8 * (1 - k / 11))
    for at, high in [(0.02, 1.0), (0.13, 1.16)]:
        t = clock(0.09)
        place(out, at, np.sin(turn(glide([(0, 2300 * high), (0.4, 3100 * high), (1, 2000 * high)], len(t)))) * swell(len(t), 0.15, 0.4), 0.3)
    return room(rng, out, 0.2, 0.12)


@sound("tick")
@sound("tock")
def tick(rng):
    t = clock(0.13)
    return room(rng, ring(rng, t, [(1480, 0.8, 0.014), (2650, 0.45, 0.009), (710, 0.4, 0.02)]) + tap(rng, t, 3500, 0.5, 0.0025) * 0.6, 0.3, 0.3)


# ---------------------------------------------------------------- Festival Square

@sound("drum_push")
def drum_push(rng):
    t = clock(0.7)
    n = len(t)
    whoom = drop(t, 120, 58, 16, 0.2) * 1.3
    scrape = hiss(rng, n, glide([(0, 500), (1, 900)], n), 0.55) * swell(n, 0.2, 0.7) * 0.45
    jingle = biquad(hiss(rng, n, 7200, 0.35), "high", 4000) * (0.5 + 0.5 * np.sin(TAU * 19 * t)) ** 2 * swell(n, 0.1, 0.6) * 0.3
    return room(rng, whoom + scrape + jingle, 0.3, 0.17)


def taiko(rng, t, base, fade):
    skin = np.sin(TAU * (base * t + base * 0.55 * (1 - np.exp(-t * 26)) / 26)) * hump(t, 0.0012, fade)
    upper = sum(a * np.sin(TAU * base * r * t + r) * np.exp(-t / d) for r, a, d in [(1.59, 0.45, fade * 0.45), (2.14, 0.3, fade * 0.3), (2.92, 0.18, fade * 0.2)])
    return skin * 1.3 + upper * np.minimum(1, t / 0.001) + tap(rng, t, 900, 0.9, 0.012) * 0.8 + tap(rng, t, 3200, 0.6, 0.004) * 0.35


@sound("drum_1")
def drum_low(rng):
    return room(rng, taiko(rng, clock(0.75), note(-12), 0.2), 0.4, 0.2)


@sound("drum_2")
def drum_high(rng):
    return room(rng, taiko(rng, clock(0.7), note(-5), 0.17), 0.4, 0.2)


@sound("drum_3")
def drum_big(rng):
    out = np.zeros(int(1.6 * RATE))
    place(out, 0, taiko(rng, clock(1.5), note(-24), 0.42), 1.0)
    for k in range(3):
        place(out, 0.28 + 0.095 * k, taiko(rng, clock(0.6), note(-12 + (7 if k == 2 else 0)), 0.14), 0.42 + 0.13 * k)
    return room(rng, drive(out, 1.1), 0.55, 0.24)


@sound("barricade")
def barricade(rng):
    """The gate folds away under a little burst of paper streamers."""
    out = np.zeros(int(1.1 * RATE))
    for k in range(4):
        t = clock(0.16)
        place(out, 0.07 * k, ring(rng, t, [(172 * 0.92 ** k, 1, 0.032), (350, 0.6, 0.022), (690, 0.25, 0.013)]) + tap(rng, t, 1500, 0.7, 0.005), 0.55)
    t = clock(0.75)
    n = len(t)
    pop = drop(t, 330, 120, 60, 0.03) + tap(rng, t, 2400, 0.9, 0.012)
    paper = biquad(hiss(rng, n, 5200, 0.6), "high", 2200) * (rng.random(n // 330 + 1)[np.arange(n) // 330] ** 2) * hump(t, 0.02, 0.24)
    place(out, 0.3, pop * 0.8 + paper * 0.55)
    return room(rng, out, 0.4, 0.2)


@sound("honk")
def honk(rng):
    """The parade float's rubber-bulb horn."""
    out = np.zeros(int(0.5 * RATE))
    for at, high, span in [(0, 1.0, 0.11), (0.17, 1.12, 0.17)]:
        t = clock(span)
        n = len(t)
        p = turn(glide([(0, 285 * high), (0.2, 330 * high), (1, 298 * high)], n))
        reed = sum(np.sin(h * p) / h ** 0.55 * (1.6 if 850 < h * 320 < 1700 else 0.6) for h in range(1, 14))
        place(out, at, drive(reed * 0.3, 1.6) * swell(n, 0.08, 0.2), 0.7)
    return room(rng, biquad(out, "low", 4800), 0.25, 0.16)


# ---------------------------------------------------------------- when pigs fly

@sound("wings", stereo=True)
def wings(rng):
    """Harp, choir and one astonished pig."""
    n = int(2.2 * RATE)
    left, right = np.zeros(n), np.zeros(n)
    for k, semi in enumerate([0, 2, 7, 9, 12, 14, 19, 21, 24, 26, 31, 33, 36]):
        t = clock(0.9)
        f = note(semi)
        pluck = sum(np.sin(TAU * f * h * t) / h ** 1.5 * np.exp(-t * (3.2 + h * 1.7)) for h in range(1, 7)) * np.minimum(1, t / 0.0015)
        pan = -0.6 + 1.2 * k / 12
        place(left, k * 0.042, pluck, 0.42 * math.sqrt(1 - pan))
        place(right, k * 0.042, pluck, 0.42 * math.sqrt(1 + pan))
    t = clock(1.5)
    m = len(t)
    for k, semi in enumerate([0, 7, 12, 14, 19]):
        for side, det in ((left, -0.004), (right, 0.004)):
            p = turn(note(semi) * (1 + det + 0.005 * np.sin(TAU * 5.1 * t + k)))
            aah = sum(np.sin(h * p + k) / h * (1.5 if 500 < h * note(semi) < 1300 else 0.45) for h in range(1, 12) if h * note(semi) < 6000)
            place(side, 0.42, aah * swell(m, 0.28, 0.55), 0.10)
    voice = throat(rng, 0.3, [(0, 260), (0.35, 330), (1, 560)], [(0, 420, 800, 2300), (0.5, 560, 1000, 2500), (1, 360, 2100, 2900)],
                   [(0, 0), (0.12, 0.8), (0.7, 1), (1, 0)], CREW[0])
    for side in (left, right):
        place(side, 0.62, voice, 0.42)
        air = clock(0.9)
        place(side, 0.3, hiss(rng, len(air), 6800, 0.5) * swell(len(air), 0.5, 0.5), 0.12)
    return np.stack([room(rng, left, 0.7, 0.24, 8000), room(rng, right, 0.7, 0.24, 8000)], axis=1)


@sound("flap_1")
@sound("flap_2")
@sound("flap_3")
def flap(rng):
    """One wing beat: a soft whump of air, feathers brushing past, and a small effort."""
    t = clock(0.27)
    n = len(t)
    size = rng.uniform(0.92, 1.1)
    whump = hiss(rng, n, glide([(0, 190 * size), (0.35, 420 * size), (1, 170)], n), 0.6) * swell(n, 0.3, 0.6) ** 1.5
    push = np.sin(turn(glide([(0, 70), (0.4, 112 * size), (1, 62)], n))) * swell(n, 0.28, 0.6) ** 2
    feather = hiss(rng, n, glide([(0, 2300), (0.5, 4300), (1, 2600)], n), 0.5) * swell(n, 0.4, 0.45) ** 2
    ruffle = 0.55 + 0.45 * np.sin(turn(glide([(0, 58), (1, 34)], n)) + rng.uniform(0, 6))
    return room(rng, whump * 1.1 + push * 0.7 + feather * ruffle * 0.62, 0.12, 0.08)


@sound("wings_low")
def wings_low(rng):
    """Uh-oh. A sputter and two sinking notes."""
    out = np.zeros(int(0.62 * RATE))
    for k in range(5):
        t = clock(0.06)
        place(out, k * 0.046, hiss(rng, len(t), 1500 - 150 * k, 0.6) * swell(len(t), 0.25, 0.6), 0.5)
    for at, semi, bend in [(0.05, 19, 0.97), (0.24, 14, 0.90)]:
        t = clock(0.17 if at < 0.1 else 0.3)
        f = note(semi) * curve([(0, 1.02), (0.4, 1), (1, bend)], len(t))
        place(out, at, (np.sin(turn(f)) + 0.35 * np.sin(2 * turn(f)) + 0.12 * np.sin(3 * turn(f))) * swell(len(t), 0.06, 0.4), 0.55)
    return room(rng, out, 0.2, 0.13)


@sound("wings_out")
def wings_out(rng):
    """The feathers let go: pop, a balloon-ish deflate, and a sad trombone in miniature."""
    out = np.zeros(int(1.5 * RATE))
    t = clock(0.2)
    place(out, 0, drop(t, 480, 140, 70, 0.03) + tap(rng, t, 1900, 1.0, 0.015), 0.8)
    t = clock(0.5)
    n = len(t)
    f = glide([(0, 880), (0.7, 420), (1, 250)], n) * (1 + 0.05 * np.sin(turn(glide([(0, 24), (1, 11)], n))))
    deflate = drive(np.sin(turn(f)) * 2.2, 1.4) * swell(n, 0.05, 0.4) * (0.6 + 0.4 * np.sin(turn(glide([(0, 47), (1, 21)], n))))
    place(out, 0.04, biquad(deflate, "low", 3200), 0.3)
    for at, semi, hold in [(0.52, 7, 0.10), (0.70, 5, 0.30)]:
        t = clock(hold + 0.4)
        bend = curve([(0, 1.0), (0.3, 1.0), (1, 0.90 if semi == 5 else 0.99)], len(t))
        v = np.zeros(len(t))
        p = turn(note(semi - 12) * bend * (1 + 0.012 * np.sin(TAU * 6 * t) * np.clip(t * 5 - 0.5, 0, 1)))
        wah = curve([(0, 0.2), (0.25, 1), (1, 0.15)], len(t))
        for h in range(1, 14):
            v += np.sin(h * p) / h ** (1.75 - 0.75 * wah)
        env = np.minimum(1, t / 0.015) * np.where(t < hold, 1, np.exp(-(t - hold) / 0.08))
        place(out, at, v * env, 0.3)
    for _ in range(14):
        t = clock(0.09)
        place(out, 0.05 + rng.beta(1.2, 2.2) * 0.9, hiss(rng, len(t), rng.uniform(3500, 6500), 0.4) * swell(len(t), 0.4, 0.5), rng.uniform(0.04, 0.13))
    return room(rng, out, 0.35, 0.17)


# ---------------------------------------------------------------- menus

def blip(t, start, end, fade):
    f = glide([(0, start), (0.5, end), (1, end)], len(t))
    return (np.sin(turn(f)) + 0.2 * np.sin(2 * turn(f))) * hump(t, 0.0015, fade)


@sound("ui_move")
def ui_move(rng):
    t = clock(0.09)
    return room(rng, blip(t, note(17), note(19), 0.016) + tap(rng, t, 3200, 0.5, 0.002) * 0.25, 0.08, 0.07)


@sound("ui_press")
def ui_press(rng):
    out = np.zeros(int(0.2 * RATE))
    place(out, 0, blip(clock(0.1), note(7), note(12), 0.022) + tap(rng, clock(0.1), 2000, 0.6, 0.003) * 0.4)
    place(out, 0.045, blip(clock(0.14), note(17), note(19), 0.03), 0.8)
    return room(rng, out, 0.12, 0.09)


@sound("ui_open")
def ui_open(rng):
    out = np.zeros(int(0.34 * RATE))
    for k, semi in enumerate([19, 12, 7]):
        place(out, k * 0.05, mallet(clock(0.2), note(semi), 0.055), 0.6)
    return room(rng, out, 0.16, 0.11)


@sound("ui_close")
def ui_close(rng):
    out = np.zeros(int(0.34 * RATE))
    for k, semi in enumerate([7, 12, 19]):
        place(out, k * 0.05, mallet(clock(0.2), note(semi), 0.055), 0.6)
    return room(rng, out, 0.16, 0.11)


@sound("ui_launch")
def ui_launch(rng):
    out = np.zeros(int(0.9 * RATE))
    t = clock(0.55)
    n = len(t)
    place(out, 0, hiss(rng, n, glide([(0, 420), (1, 4800)], n), 0.5) * swell(n, 0.7, 0.25), 0.5)
    for k, semi in enumerate([0, 7, 12, 19, 24]):
        place(out, k * 0.055, mallet(clock(0.5), note(semi), 0.12) + 0.3 * bell(clock(0.5), note(semi), 0.12), 0.5)
    return room(rng, out, 0.3, 0.17)


# ---------------------------------------------------------------- loops
# Every tone is a whole number of cycles long and noise wraps around, so the seam is silent.

def looped(rng, seconds, center, width, wander=0.0):
    """Noise made in one circular block."""
    n = int(seconds * RATE)
    f = np.fft.rfftfreq(n, 1 / RATE).clip(5)
    spec = (rng.normal(size=len(f)) + 1j * rng.normal(size=len(f))) * np.exp(-0.5 * (np.log2(f / center) / width) ** 2)
    v = np.fft.irfft(spec, n)
    v /= np.std(v)
    if wander:
        t = np.arange(n) / RATE
        slow = sum(np.sin(TAU * k / seconds * t + rng.uniform(0, TAU)) for k in (1, 2, 3)) / 3
        v *= 1 + wander * slow
    return v


def whole(freq, seconds):
    return max(1, round(freq * seconds)) / seconds


def drone(seconds, partials, t=None):
    t = clock(seconds)
    return sum(a * np.sin(TAU * whole(f, seconds) * t + k * 1.7) for k, (f, a) in enumerate(partials))


@sound("loop_generator", loop=True)
def loop_generator(rng):
    s = 3.0
    t = clock(s)
    v = drone(s, [(55, 0.8), (110, 1), (110.7, 0.5), (165, 0.4), (220, 0.35), (330, 0.18), (1210, 0.05)])
    return v * (0.86 + 0.14 * np.sin(TAU * whole(0.64, s) * t)) + looped(rng, s, 700, 0.8) * 0.16


@sound("loop_lift", loop=True)
def loop_lift(rng):
    s = 1.5
    t = clock(s)
    v = drone(s, [(74, 0.7), (148, 1), (222, 0.5), (296, 0.4), (592, 0.14)])
    return v * (0.8 + 0.2 * np.sin(TAU * whole(12, s) * t)) + looped(rng, s, 1200, 0.6) * 0.16 * (1 + np.sin(TAU * whole(12, s) * t))


@sound("loop_grid", loop=True)
def loop_grid(rng):
    s = 1.0
    t = clock(s)
    buzz = np.tanh(3 * np.sin(TAU * 110 * t) + 1.4 * np.sin(TAU * 220 * t + 0.5))
    crackle = looped(rng, s, 4200, 0.8) * (np.abs(looped(rng, s, 18, 0.7)) > 1.25)
    return biquad(np.tile(buzz, 2), "low", 2600)[len(t):] * 0.5 + crackle * 0.35


@sound("loop_drone", loop=True)
def loop_drone(rng):
    s = 1.0
    t = clock(s)
    v = drone(s, [(138, 1), (141, 0.8), (276, 0.55), (414, 0.4), (831, 0.16)])
    return v * (0.7 + 0.3 * np.sin(TAU * 23 * t)) + looped(rng, s, 2600, 0.6) * 0.16


@sound("loop_bot", loop=True)
def loop_bot(rng):
    s = 1.2
    t = clock(s)
    v = drone(s, [(205, 0.8), (410, 0.7), (618, 0.4), (1230, 0.2)])
    wheel = looped(rng, s, 900, 0.6) * (0.5 + 0.5 * np.sin(TAU * whole(9, s) * t)) ** 2
    return v * (0.85 + 0.15 * np.sin(TAU * whole(18, s) * t)) * 0.6 + wheel * 0.5


@sound("loop_float", loop=True)
def loop_float(rng):
    """Squeaky wheels and a wheezy barrel organ holding one happy chord."""
    s = 2.4
    t = clock(s)
    puff = 0.55 + 0.45 * np.sin(TAU * whole(3.33, s) * t) ** 2
    organ = drone(s, [(note(0), 0.7), (note(7), 0.6), (note(12), 0.5), (note(14), 0.25), (note(24), 0.2)]) * puff
    turnx = np.sin(TAU * whole(1.67, s) * t)
    squeak = np.sin(TAU * whole(1480, s) * t + 40 * np.sin(TAU * whole(1.67, s) * t)) * np.clip(turnx - 0.72, 0, 1) * 1.4
    return organ * 0.5 + squeak * 0.5 + looped(rng, s, 500, 0.7) * 0.10


@sound("loop_tram", loop=True)
def loop_tram(rng):
    s = 2.0
    t = clock(s)
    v = looped(rng, s, 120, 0.7) * 0.8 + looped(rng, s, 620, 0.7) * 0.28
    motor = drone(s, [(98, 0.5), (196, 0.45), (294, 0.3), (588, 0.12)])
    return (v + motor * 0.6) * (0.9 + 0.1 * np.sin(TAU * whole(4.5, s) * t))


@sound("loop_beam", loop=True)
def loop_beam(rng):
    s = 1.0
    t = clock(s)
    v = drone(s, [(220, 0.9), (223, 0.7), (440, 0.5), (663, 0.35), (1320, 0.2), (1983, 0.1)])
    return v * (0.75 + 0.25 * np.sin(TAU * 8 * t)) + looped(rng, s, 5200, 0.5) * 0.12


@sound("loop_slide", loop=True)
def loop_slide(rng):
    s = 1.0
    t = clock(s)
    grain = looped(rng, s, 320, 0.7) * 0.8 + looped(rng, s, 1500, 0.6) * 0.3
    return grain * (0.7 + 0.3 * np.sin(TAU * 15 * t)) + drone(s, [(66, 0.6), (131, 0.4)])


@sound("loop_roll", loop=True)
def loop_roll(rng):
    s = 1.0
    t = clock(s)
    return (looped(rng, s, 260, 0.6) + looped(rng, s, 1100, 0.5) * 0.25) * (0.72 + 0.28 * np.sin(TAU * 7 * t))


def widen(rng, seconds, center, width, wander):
    mid = looped(rng, seconds, center, width, wander)
    return np.stack([mid * 0.75 + looped(rng, seconds, center, width, wander) * 0.65,
                     mid * 0.75 + looped(rng, seconds, center, width, wander) * 0.65], axis=1)


def sprinkle(bed, at, part, gain, pan):
    """Add a detail to a stereo loop. Its tail wraps to the start."""
    ids = (int(at * RATE) + np.arange(len(part))) % len(bed)
    bed[ids, 0] += part * gain * math.sqrt(1 - pan)
    bed[ids, 1] += part * gain * math.sqrt(1 + pan)


@sound("air_plant", loop=True, stereo=True, rate=22050)
def air_plant(rng):
    s = 9.0
    t = clock(s)
    bed = widen(rng, s, 230, 0.9, 0.18) * 0.5 + widen(rng, s, 1500, 0.7, 0.3) * 0.08
    hum = drone(s, [(55, 0.6), (82.5, 0.35), (110, 0.4), (110.4, 0.3), (165, 0.16)])
    bed += (hum * (0.8 + 0.2 * np.sin(TAU * t / s)))[:, None] * 0.42
    for _ in range(7):
        c = clock(0.5)
        far = biquad(ring(rng, c, [(rng.uniform(240, 700), 1, 0.12), (rng.uniform(900, 1700), 0.4, 0.07)]), "low", 1300)
        sprinkle(bed, rng.uniform(0, s), far, 0.20, rng.uniform(-0.8, 0.8))
    return bed


@sound("air_alley", loop=True, stereo=True, rate=22050)
def air_alley(rng):
    s = 9.0
    bed = widen(rng, s, 190, 0.8, 0.35) * 0.62 + widen(rng, s, 900, 0.7, 0.4) * 0.12
    for k in range(3):
        c = clock(2.6)
        n = len(c)
        car = hiss(rng, n, glide([(0, 300), (0.5, 640), (1, 260)], n), 0.6) * swell(n, 0.5, 0.5) ** 2
        sprinkle(bed, k * 3 + rng.uniform(0, 1.2), car, 0.42, [-0.6, 0.5, -0.1][k])
    # One patient cricket on a warm roof.
    for k in range(9):
        c = clock(0.3)
        chirp = np.sin(TAU * 4300 * c) * (np.sin(TAU * 31 * c) > 0.1) * swell(len(c), 0.2, 0.3)
        sprinkle(bed, k + 0.35, biquad(chirp, "band", 4300, 2.0), 0.055, 0.7)
    return bed


@sound("air_rush", loop=True, stereo=True, rate=22050)
def air_rush(rng):
    s = 9.0
    bed = widen(rng, s, 420, 0.9, 0.5) * 0.5 + widen(rng, s, 1900, 0.7, 0.5) * 0.10
    for _ in range(11):
        c = clock(0.5)
        bird = np.zeros(len(c))
        base = rng.uniform(2600, 4300)
        for j in range(rng.integers(2, 6)):
            b = clock(rng.uniform(0.05, 0.10))
            f = glide([(0, base * rng.uniform(0.9, 1.1)), (0.5, base * rng.uniform(1.05, 1.35)), (1, base * rng.uniform(0.85, 1.1))], len(b))
            place(bird, j * 0.085, np.sin(turn(f)) * swell(len(b), 0.3, 0.5))
        sprinkle(bed, rng.uniform(0, s), bird, rng.uniform(0.10, 0.26), rng.uniform(-0.8, 0.8))
    return bed


@sound("air_festival", loop=True, stereo=True, rate=22050)
def air_festival(rng):
    s = 9.0
    bed = widen(rng, s, 260, 0.8, 0.25) * 0.4
    # A crowd a few streets away: many soft voices, none of them words.
    for _ in range(46):
        c = clock(rng.uniform(0.25, 0.7))
        n = len(c)
        p = turn(glide([(0, 1), (0.5, rng.uniform(0.9, 1.25)), (1, rng.uniform(0.75, 1))], n) * rng.uniform(110, 290))
        f1, f2 = rng.uniform(350, 750), rng.uniform(900, 1900)
        v = sum(np.sin(h * p) / h for h in range(1, 9))
        v = biquad(v, "band", f1, 2.5) + 0.5 * biquad(v, "band", f2, 3)
        sprinkle(bed, rng.uniform(0, s), biquad(v, "low", 1600) * swell(n, 0.35, 0.5), 0.26, rng.uniform(-0.9, 0.9))
    for k in range(5):
        c = clock(0.5)
        sprinkle(bed, 0.6 + k * 1.8, biquad(taiko(rng, c, 65, 0.11), "low", 420), 0.30, 0.35)
    return bed


# ---------------------------------------------------------------- finishing

def finish(x, loop=False, stereo=False, rate=RATE, **_):
    x = np.asarray(x, dtype=float)
    lanes = x if x.ndim == 2 else x[:, None]
    if loop:
        lanes = lanes - lanes.mean(axis=0)
    else:
        lanes = np.stack([biquad(lane, "high", 32) for lane in lanes.T], axis=1)
        # Trim silence from the end, then close both ends so nothing clicks.
        level = np.max(np.abs(lanes), axis=1)
        heard = np.nonzero(level > level.max() * 0.0016)[0]
        lanes = lanes[:min(len(lanes), heard[-1] + int(0.012 * RATE))]
        lanes[:22] *= np.linspace(0, 1, 22)[:, None]
        close = min(len(lanes) // 3, int(0.012 * RATE))
        lanes[-close:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, close)))[:, None]
    if rate != RATE:
        # Halve the rate in the frequency domain. Loops stay seamless.
        size = len(lanes) // 2 * 2
        spec = np.fft.rfft(lanes[:size], axis=0)
        lanes = np.fft.irfft(spec[:size // 4 + 1], size // 2, axis=0) / 2
        full = np.repeat(lanes, 2, axis=0)
    else:
        full = lanes
    gain = 10 ** ((LOUDNESS - loudest(full[:, 0] if full.shape[1] == 1 else full)) / 20)
    lanes = lanes * gain
    peak = np.max(np.abs(lanes))
    if peak > CEILING:
        # A gentle knee for short cracks first, plain gain for whatever is left.
        soft = np.where(np.abs(lanes) > 0.55, np.sign(lanes) * (0.55 + 0.45 * np.tanh((np.abs(lanes) - 0.55) / 0.45)), lanes) if peak < 1.9 and not loop else lanes
        lanes = soft * CEILING / np.max(np.abs(soft))
    return lanes


def write(path, lanes, rate):
    with wave.open(str(path), "wb") as f:
        f.setparams((lanes.shape[1], 2, rate, 0, "NONE", "not compressed"))
        f.writeframes(np.rint(lanes * 32767).astype("<i2").tobytes())


def main(names):
    OUT.mkdir(exist_ok=True)
    for name in names or SOUNDS:
        fn, options = SOUNDS[name]
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        rate = options.get("rate", RATE)
        lanes = finish(fn(rng), **options)
        write(OUT / f"{name}.wav", lanes, rate)
        full = np.repeat(lanes, RATE // rate, axis=0)
        print(f"{name:16} {len(lanes) / rate:5.2f} s  peak {20 * math.log10(np.max(np.abs(lanes))):6.1f} dB  loudest {loudest(full[:, 0] if full.shape[1] == 1 else full):6.1f}")


if __name__ == "__main__":
    main(sys.argv[1:])
