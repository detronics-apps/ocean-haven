"""Makes BlueHaven's placeholder sounds: short effects (audio/sfx/), nature sounds and seamless
loops (audio/ambient/) and single notes for the generated music (audio/music/), all synthesised
here (no recordings needed). Re-run it to tweak a sound: python3 tools/make_sounds.py
Then run `godot --headless --path . --import` so Godot picks up the changes.

Mono 16-bit WAV at 22050 Hz: small, and fine for soft cosy sounds. Music notes are recorded at
C4 (pads and bass lower) and pitched by the game (Sound.note).
"""
import math
import os
import random
import struct
import wave

RATE = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
TAU = math.tau
C4 = 261.63

random.seed(7)


def write(folder: str, name: str, samples: list[float], peak: float = 0.8) -> None:
    top = max(1e-6, max(abs(s) for s in samples))
    scale = peak / top
    path = os.path.join(ROOT, folder, name + ".wav")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in samples))


def n(seconds: float) -> int:
    return int(seconds * RATE)


def silence(seconds: float) -> list[float]:
    return [0.0] * n(seconds)


def mix(*parts: tuple[float, list[float]]) -> list[float]:
    """Mixes (start seconds, samples) parts."""
    length = max(n(start) + len(s) for start, s in parts)
    out = [0.0] * length
    for start, s in parts:
        o = n(start)
        for i, v in enumerate(s):
            out[o + i] += v
    return out


def env(i: int, length: int, attack: float, release: float) -> float:
    """Attack / release envelope in seconds over `length` samples."""
    t = i / RATE
    rest = (length - i) / RATE
    a = min(1.0, t / attack) if attack > 0 else 1.0
    r = min(1.0, rest / release) if release > 0 else 1.0
    return a * r


def tone(freq: float, seconds: float, partials=((1.0, 1.0),), decay: float = 3.0, attack: float = 0.004,
         vibrato: float = 0.0, glide: float = 0.0) -> list[float]:
    """Sum of sine partials (ratio, amp) with an exponential decay (per second)."""
    length = n(seconds)
    out = []
    phases = [0.0] * len(partials)
    for i in range(length):
        t = i / RATE
        f = freq * (1.0 + glide * t / seconds) * (1.0 + vibrato * math.sin(TAU * 5.0 * t))
        v = 0.0
        for k, (ratio, amp) in enumerate(partials):
            phases[k] += TAU * f * ratio / RATE
            v += amp * math.sin(phases[k]) * math.exp(-decay * t * (1.0 + 0.6 * k))
        out.append(v * env(i, length, attack, 0.03))
    return out


def noise(seconds: float) -> list[float]:
    return [random.uniform(-1.0, 1.0) for _ in range(n(seconds))]


def lowpass(samples: list[float], cutoff) -> list[float]:
    """One-pole low-pass; `cutoff` in Hz, or a function of time (s) -> Hz."""
    out = []
    y = 0.0
    for i, x in enumerate(samples):
        c = cutoff(i / RATE) if callable(cutoff) else cutoff
        a = 1.0 - math.exp(-TAU * c / RATE)
        y += a * (x - y)
        out.append(y)
    return out


def bandpass(samples: list[float], low, high) -> list[float]:
    a = lowpass(samples, high)
    b = lowpass(samples, low)
    return [x - y for x, y in zip(a, b)]


def shape(samples: list[float], f) -> list[float]:
    """Multiplies by f(t)."""
    return [s * f(i / RATE) for i, s in enumerate(samples)]


def pluck(freq: float, seconds: float, damping: float = 0.996, bright: float = 0.5) -> list[float]:
    """Karplus-Strong plucked string."""
    period = max(2, int(RATE / freq))
    buf = lowpass(noise(period / RATE + 0.001), 2000 + bright * 6000)[:period]
    out = []
    for i in range(n(seconds)):
        v = buf[i % period]
        nxt = buf[(i + 1) % period]
        buf[i % period] = damping * 0.5 * (v + nxt)
        out.append(v)
    length = len(out)
    return [s * env(i, length, 0.002, 0.05) for i, s in enumerate(out)]


def loop(make, seconds: float, fade: float = 1.0) -> list[float]:
    """A seamless loop: makes seconds + fade, then crossfades the tail into the start."""
    raw = make(seconds + fade)
    length, x = n(seconds), n(fade)
    out = raw[:length]
    for i in range(x):
        w = i / x
        out[i] = raw[i] * w + raw[length + i] * (1.0 - w)
    return out


def semis(s: float) -> float:
    return 2.0 ** (s / 12.0)


# ---------------------------------------------------------------- music notes (at C4)

def music() -> None:
    write("music", "marimba", tone(C4, 1.6, ((1.0, 1.0), (4.0, 0.35), (10.0, 0.08)), decay=3.2, attack=0.002))
    write("music", "kalimba", mix((0, pluck(C4, 1.8, 0.997, 0.3)), (0, tone(C4 * 2, 1.8, ((1.0, 0.25),), decay=4.0))))
    write("music", "bell", tone(C4, 2.6, ((1.0, 1.0), (2.76, 0.45), (5.4, 0.2), (8.93, 0.08)), decay=1.4, attack=0.002))
    write("music", "celesta", tone(C4, 2.0, ((1.0, 1.0), (3.0, 0.2), (4.0, 0.25)), decay=2.0, attack=0.002))
    write("music", "steel", tone(C4, 1.5, ((1.0, 1.0), (2.0, 0.6), (3.01, 0.3), (4.2, 0.12)), decay=2.6, attack=0.003))
    flute = tone(C4, 1.6, ((1.0, 1.0), (2.0, 0.18), (3.0, 0.06)), decay=0.4, attack=0.09, vibrato=0.004)
    breath = shape(bandpass(noise(1.6), 600, 3000), lambda t: 0.06 * math.exp(-2.5 * t))
    write("music", "flute", [a + b for a, b in zip(flute, breath)])
    # Pad: soft detuned partials at C3, slow attack, long.
    pad_len = 4.0
    pad = [0.0] * n(pad_len)
    for detune in (-0.004, 0.0, 0.005):
        part = tone(C4 / 2 * (1.0 + detune), pad_len, ((1.0, 1.0), (2.0, 0.35), (3.0, 0.15), (4.0, 0.06)), decay=0.25, attack=0.9)
        pad = [a + b for a, b in zip(pad, part)]
    pad = [s * env(i, len(pad), 0.9, 1.4) for i, s in enumerate(pad)]
    write("music", "pad", lowpass(pad, 1800), peak=0.6)
    write("music", "bass", lowpass(tone(C4 / 4, 1.4, ((1.0, 1.0), (2.0, 0.3)), decay=2.2, attack=0.006), 900))


# ---------------------------------------------------------------- effects

def sfx() -> None:
    write("sfx", "tap", tone(1100, 0.05, ((1.0, 1.0), (2.0, 0.2)), decay=60, attack=0.001, glide=-0.25), peak=0.5)
    write("sfx", "open", tone(420, 0.14, ((1.0, 1.0), (2.0, 0.2)), decay=14, attack=0.004, glide=0.6), peak=0.5)
    write("sfx", "close", tone(700, 0.14, ((1.0, 1.0), (2.0, 0.2)), decay=14, attack=0.004, glide=-0.4), peak=0.5)
    write("sfx", "pickup", mix((0, tone(C4 * 4 * semis(4), 0.18, ((1.0, 1.0), (2.0, 0.2)), decay=16)),
                               (0.07, tone(C4 * 4 * semis(11), 0.22, ((1.0, 1.0), (2.0, 0.2)), decay=14))), peak=0.55)
    bell = ((1.0, 1.0), (2.76, 0.4), (5.4, 0.15))
    write("sfx", "coin", mix((0, tone(C4 * 4 * semis(-1), 0.5, bell, decay=6)),
                             (0.09, tone(C4 * 4 * semis(4), 0.7, bell, decay=5))), peak=0.55)
    sparkle = [(i * 0.07, tone(C4 * 4 * semis(s), 0.6, bell, decay=7)) for i, s in enumerate((0, 4, 7, 12, 16, 19))]
    shimmer = shape(bandpass(noise(1.0), 4000, 9000), lambda t: 0.05 * math.sin(math.pi * min(1.0, t)))
    write("sfx", "sparkle", mix(*sparkle, (0, shimmer)), peak=0.5)
    marimba = ((1.0, 1.0), (4.0, 0.3))
    write("sfx", "arrive", mix(*[(i * 0.14, tone(C4 * 2 * semis(s), 0.9, marimba, decay=4)) for i, s in enumerate((0, 4, 7, 12))]), peak=0.6)
    first = [(i * 0.12, tone(C4 * 2 * semis(s), 1.0, marimba, decay=3.5)) for i, s in enumerate((0, 4, 7, 9, 12))]
    write("sfx", "first_arrive", mix(*first, (0.6, tone(C4 * 4, 1.4, bell, decay=2.5)), (0.6, tone(C4 * 4 * semis(7), 1.4, bell, decay=2.5))), peak=0.6)
    write("sfx", "morning", mix(*[(i * 0.22, tone(C4 * 2 * semis(s), 1.4, bell, decay=2.2)) for i, s in enumerate((7, 4, 9, 12))]), peak=0.45)
    click = shape(bandpass(noise(0.03), 1500, 7000), lambda t: math.exp(-200 * t))
    write("sfx", "shutter", mix((0, click), (0.07, click)), peak=0.5)
    write("sfx", "free", mix(*[(i * 0.06, pluck(C4 * semis(s), 0.9, 0.995, 0.6)) for i, s in enumerate((0, 4, 7, 12, 16, 19, 24))]), peak=0.55)

    def knock() -> list[float]:
        thud = tone(190, 0.12, ((1.0, 1.0), (2.3, 0.3)), decay=35, attack=0.001)
        tick = shape(lowpass(noise(0.12), 2500), lambda t: 0.6 * math.exp(-60 * t))
        return [a + b for a, b in zip(thud, tick)]
    write("sfx", "build", mix((0, knock()), (0.16, knock()), (0.32, knock())), peak=0.6)
    chop = mix((0, tone(140, 0.25, ((1.0, 1.0),), decay=18, glide=-0.4)), (0, shape(lowpass(noise(0.25), 1800), lambda t: 0.8 * math.exp(-28 * t))))
    write("sfx", "chop", chop, peak=0.6)
    grains = shape(lowpass(noise(0.32), 1400), lambda t: (0.5 + 0.5 * math.sin(TAU * 38 * t)) * math.exp(-7 * t))
    write("sfx", "dig", grains, peak=0.55)
    write("sfx", "splash", shape(lowpass(noise(0.6), lambda t: 3500 * math.exp(-4 * t) + 300), lambda t: min(1.0, t / 0.01) * math.exp(-6 * t)), peak=0.55)
    write("sfx", "plop", mix((0, tone(380, 0.18, ((1.0, 1.0),), decay=20, glide=1.2)), (0, shape(lowpass(noise(0.18), 2000), lambda t: 0.3 * math.exp(-30 * t)))), peak=0.45)
    write("sfx", "whoosh", shape(bandpass(noise(1.3), lambda t: 200 + 500 * math.sin(math.pi * t / 1.3), lambda t: 900 + 2200 * math.sin(math.pi * t / 1.3)),
                                 lambda t: math.sin(math.pi * t / 1.3) ** 2), peak=0.5)
    write("sfx", "page", shape(bandpass(noise(0.16), 1200, 5000), lambda t: math.sin(math.pi * t / 0.16) ** 2), peak=0.35)
    write("sfx", "not_yet", mix((0, tone(C4 * 2 * semis(4), 0.2, ((1.0, 1.0),), decay=12)), (0.1, tone(C4 * 2, 0.3, ((1.0, 1.0),), decay=10))), peak=0.4)
    ping = tone(1480, 1.2, ((1.0, 1.0), (2.0, 0.1)), decay=3.5, attack=0.003)
    write("sfx", "ping", mix((0, ping), (0.35, [s * 0.35 for s in ping]), (0.7, [s * 0.12 for s in ping])), peak=0.4)
    write("sfx", "talk", tone(C4 * 2 * semis(7), 0.06, ((1.0, 1.0), (2.0, 0.15)), decay=40, attack=0.002), peak=0.35)
    write("sfx", "hatch", mix(*[(t, tone(700 + 200 * k, 0.08, ((1.0, 1.0),), decay=50, glide=0.5)) for k, t in enumerate((0, 0.11, 0.19, 0.33))]), peak=0.45)
    thunder = shape(lowpass(noise(2.8), lambda t: 120 + 500 * math.exp(-3 * t)), lambda t: min(1.0, t / 0.05) * math.exp(-1.3 * t) * (1.0 + 0.4 * math.sin(TAU * 3 * t)))
    write("sfx", "thunder", thunder, peak=0.7)
    write("sfx", "thunder_crack", thunder_crack(), peak=0.95)


def thunder_crack() -> list[float]:
    """Right overhead (the opening film): the air tears, a hard crack, then it rolls away. Plenty of
    middle tones: a phone's speaker has no low ones."""
    dice = random.Random(41)
    hiss = lambda seconds: [dice.uniform(-1, 1) for _ in range(n(seconds))]
    tear = shape(bandpass(hiss(0.5), 900, 6500), lambda t: (0.35 if t < 0.09 else math.exp(-9 * (t - 0.09))) * (0.6 + 0.4 * dice.random()))
    crack = shape(bandpass(hiss(0.9), 160, 2600), lambda t: min(1.0, t / 0.004) * math.exp(-5.5 * t))
    claps = [(0.09 + at, shape(bandpass(hiss(0.5), 120, 1300), lambda t, k=k: k * min(1.0, t / 0.012) * math.exp(-7 * t))) for at, k in
             ((0.22, 0.75), (0.41, 0.55), (0.78, 0.5), (1.15, 0.32))]
    roll = shape(lowpass(hiss(4.2), lambda t: 170 + 700 * math.exp(-1.5 * t)),
                 lambda t: 2.6 * min(1.0, t / 0.08) * math.exp(-0.85 * t) * (0.75 + 0.25 * math.sin(TAU * 2.3 * t) * math.sin(TAU * 0.9 * t + 1)))
    return mix((0.0, tear), (0.09, crack), *claps, (0.1, roll))


# ---------------------------------------------------------------- nature

def ambient() -> None:
    def waves(seconds: float) -> list[float]:
        # Slow swells (periods that fit the 8 s loop) over soft surf noise.
        base = lowpass(noise(seconds), 700)
        hiss = bandpass(noise(seconds), 1500, 5000)
        swell = lambda t: 0.45 + 0.35 * math.sin(TAU * t / 8.0) ** 2 + 0.2 * math.sin(TAU * t / 4.0 + 1.0) ** 2
        return [(b * 1.0 + h * 0.18) * swell(i / RATE) for i, (b, h) in enumerate(zip(base, hiss))]
    write("ambient", "waves", loop(waves, 8.0), peak=0.5)

    def wind(seconds: float) -> list[float]:
        gust = lambda t: 0.5 + 0.3 * math.sin(TAU * t / 8.0) + 0.2 * math.sin(TAU * t / 2.0 + 0.5)
        return shape(bandpass(noise(seconds), lambda t: 250 + 150 * gust(t), lambda t: 900 + 700 * gust(t)), gust)
    write("ambient", "wind", loop(wind, 8.0), peak=0.45)

    def deep(seconds: float) -> list[float]:
        hum = [0.5 * math.sin(TAU * 55 * i / RATE) + 0.3 * math.sin(TAU * 82.5 * i / RATE + 0.3) for i in range(n(seconds))]
        drift = lowpass(noise(seconds), 160)
        breathe = lambda t: 0.7 + 0.3 * math.sin(TAU * t / 8.0)
        return [(h * 0.25 + d * 2.0) * breathe(i / RATE) for i, (h, d) in enumerate(zip(hum, drift))]
    write("ambient", "deep", loop(deep, 8.0), peak=0.45)

    def lagoon(seconds: float) -> list[float]:
        lap = lambda t: 0.5 + 0.5 * math.sin(TAU * t / 2.0) ** 4
        return shape(bandpass(noise(seconds), 300, 1600), lap)
    write("ambient", "lagoon", loop(lagoon, 8.0), peak=0.4)

    def rain(seconds: float) -> list[float]:
        return [s * (0.8 + 0.2 * math.sin(TAU * i / RATE / 4.0)) for i, s in enumerate(bandpass(noise(seconds), 800, 6000))]
    write("ambient", "rain", loop(rain, 4.0, 0.5), peak=0.4)

    # Calls (one-shots, played now and then: more of them on a healthy island).
    gull = mix(*[(k * 0.28, tone(1250 - 150 * k, 0.24, ((1.0, 1.0), (2.0, 0.5), (3.0, 0.25)), decay=4, attack=0.02, glide=-0.3)) for k in range(3)])
    write("ambient", "gull", gull, peak=0.4)
    chirp = mix(*[(k * 0.12, tone(3000 + 400 * random.random(), 0.08, ((1.0, 1.0),), decay=20, attack=0.005, glide=0.4)) for k in range(4)])
    write("ambient", "chirp", chirp, peak=0.3)
    tern = mix(*[(k * 0.15, tone(2200, 0.1, ((1.0, 1.0), (2.0, 0.4)), decay=12, attack=0.004, glide=-0.2)) for k in range(3)])
    write("ambient", "tern", tern, peak=0.3)
    whale = tone(160, 3.2, ((1.0, 1.0), (2.0, 0.3), (3.0, 0.1)), decay=0.2, attack=0.6, vibrato=0.01, glide=0.6)
    write("ambient", "whale", [s * env(i, len(whale), 0.6, 1.2) for i, s in enumerate(lowpass(whale, 800))], peak=0.4)
    creak = shape(bandpass(noise(1.2), lambda t: 120 + 200 * t, lambda t: 400 + 300 * t), lambda t: math.sin(math.pi * t / 1.2) * (0.6 + 0.4 * math.sin(TAU * 13 * t)))
    write("ambient", "creak", creak, peak=0.35)
    clicks = [s for s in silence(0.6)]
    for k in range(9):
        o = n(k * 0.05)
        for i in range(60):
            clicks[o + i] += random.uniform(-1, 1) * math.exp(-i / 8)
    whistle = tone(5000, 0.5, ((1.0, 1.0),), decay=1.0, attack=0.05, glide=0.3)
    write("ambient", "dolphin", mix((0, clicks), (0.45, whistle)), peak=0.3)
    frog = mix(*[(k * 0.22, shape(tone(420, 0.14, ((1.0, 1.0), (2.0, 0.5), (3.0, 0.4)), decay=6, attack=0.01), lambda t: 0.5 + 0.5 * math.sin(TAU * 60 * t))) for k in range(2)])
    write("ambient", "frog", frog, peak=0.3)
    write("ambient", "fish", mix((0, tone(500, 0.14, ((1.0, 1.0),), decay=25, glide=1.0)), (0.02, shape(lowpass(noise(0.3), 2500), lambda t: 0.4 * math.exp(-14 * t)))), peak=0.3)
    island_sounds()


def island_sounds() -> None:
    """Each island's own background and its animals' calls (the owner: the music matches the
    island, its animals heard in it; the tune itself stays the same everywhere)."""
    def crash(seconds: float) -> list[float]:
        """One wave breaking on the beach: a roar that softens, then the hiss running back."""
        roar = shape(lowpass(noise(seconds), lambda t: 600 + 2400 * math.exp(-2.5 * t)),
                     lambda t: min(1.0, t / 0.18) * math.exp(-1.6 * t))
        back = shape(bandpass(noise(seconds), 2000, 6000), lambda t: 0.25 * math.sin(math.pi * min(1.0, t / seconds)) ** 2)
        return [a + b for a, b in zip(roar, back)]

    def surf(seconds: float) -> list[float]:
        rumble = [s * 0.5 for s in lowpass(noise(seconds), 300)]
        return mix((0, rumble), (0.6, crash(3.6)), (4.4, crash(3.6)))[:n(seconds)]
    write("ambient", "surf", loop(surf, 8.0), peak=0.55)

    def polar_wind(seconds: float) -> list[float]:
        gust = lambda t: 0.55 + 0.3 * math.sin(TAU * t / 8.0) ** 2 + 0.15 * math.sin(TAU * t / 2.0 + 1.0)
        white = bandpass(noise(seconds), lambda t: 300 + 200 * gust(t), lambda t: 3000 + 2500 * gust(t))
        howl = bandpass(noise(seconds), lambda t: 350 + 120 * gust(t), lambda t: 520 + 160 * gust(t))
        return shape([w + 2.5 * h for w, h in zip(white, howl)], gust)
    write("ambient", "polar_wind", loop(polar_wind, 8.0), peak=0.5)

    def reef(seconds: float) -> list[float]:
        far = [s * 0.35 for s in lowpass(noise(seconds), lambda t: 500 + 200 * math.sin(TAU * t / 8.0) ** 2)]
        crackle = [0.0] * n(seconds)  # (snapping shrimp: a fine crackle all over a living reef)
        for _ in range(int(seconds * 45)):
            o = random.randrange(len(crackle) - 40)
            for i in range(30):
                crackle[o + i] += random.uniform(-1, 1) * math.exp(-i / 4) * 0.5
        return [a + b for a, b in zip(far, bandpass(crackle, 2000, 9000))]
    write("ambient", "reef", loop(reef, 8.0), peak=0.4)

    def mangrove(seconds: float) -> list[float]:
        lap = shape(bandpass(noise(seconds), 300, 1600), lambda t: 0.5 + 0.5 * math.sin(TAU * t / 2.0) ** 4)
        insects = [0.12 * math.sin(TAU * 4200 * i / RATE) * (0.5 + 0.5 * math.sin(TAU * 22 * i / RATE)) * (0.6 + 0.4 * math.sin(TAU * i / RATE / 4.0)) for i in range(n(seconds))]
        return [a + b for a, b in zip(lap, insects)]
    write("ambient", "mangrove", loop(mangrove, 8.0), peak=0.4)

    def honk(freq: float, seconds: float, rasp: float = 0.3) -> list[float]:
        voice = tone(freq, seconds, ((1.0, 1.0), (3.0, 0.5), (5.0, 0.3), (7.0, 0.15)), decay=3, attack=0.02, glide=-0.15)
        grit = shape(bandpass(noise(seconds), freq, freq * 6), lambda t: rasp * math.exp(-5 * t))
        return [a + b for a, b in zip(voice, grit)]

    def clicks(count: int, gap: float, low: float = 1500, high: float = 6000) -> list[float]:
        out = silence(count * gap + 0.05)
        for k in range(count):
            o = n(k * gap)
            for i in range(80):
                out[o + i] += random.uniform(-1, 1) * math.exp(-i / 10)
        return bandpass(out, low, high)

    # Starting Island: red-footed boobies (rough "rah" calls), ghost crabs (clicks).
    write("ambient", "booby", mix(*[(k * 0.3, honk(380, 0.22, 0.5)) for k in range(3)]), peak=0.35)
    write("ambient", "crab", clicks(5, 0.07, 2500, 8000), peak=0.25)
    # Kelp Forest: sea otters (squeals), cormorants (low croaks).
    write("ambient", "otter", mix(*[(k * 0.35, tone(2100, 0.25, ((1.0, 1.0), (2.0, 0.3)), decay=3, attack=0.03, vibrato=0.02, glide=0.3)) for k in range(2)]), peak=0.3)
    croak = shape(tone(140, 0.45, ((1.0, 1.0), (2.0, 0.6), (3.0, 0.4)), decay=2, attack=0.03), lambda t: 0.5 + 0.5 * math.sin(TAU * 38 * t))
    write("ambient", "cormorant", mix((0, croak), (0.6, croak)), peak=0.35)
    # Mangrove Coast: flamingos (nasal honks), a crocodile's low bellow.
    write("ambient", "flamingo", mix(*[(k * 0.24, honk(640, 0.16, 0.2)) for k in range(3)]), peak=0.3)
    bellow = shape(lowpass(noise(1.4), 180), lambda t: math.sin(math.pi * t / 1.4) * (0.6 + 0.4 * math.sin(TAU * 24 * t)))
    write("ambient", "crocodile", [a + b for a, b in zip(bellow, lowpass(tone(70, 1.4, ((1.0, 1.0), (2.0, 0.5)), decay=0.5, attack=0.2), 300))], peak=0.4)
    # Tropical Reef: parrotfish crunching coral, seahorses clicking as they feed.
    bite = shape(bandpass(noise(0.08), 1500, 5000), lambda t: math.exp(-40 * t))
    write("ambient", "parrotfish", mix((0, bite), (0.16, bite), (0.3, bite)), peak=0.35)
    write("ambient", "seahorse", clicks(2, 0.09, 3000, 9000), peak=0.25)
    # Deep Sea: sperm whales talk in codas of clicks.
    write("ambient", "sperm_whale", clicks(5, 0.16, 800, 4000), peak=0.35)
    # Polar Ocean: a polar bear's huffs and growl, a ringed seal's yelps, an Arctic skua.
    huff = shape(lowpass(noise(0.35), 900), lambda t: math.sin(math.pi * t / 0.35) ** 2)
    growl = shape(lowpass(noise(1.0), 350), lambda t: math.sin(math.pi * t / 1.0) * (0.55 + 0.45 * math.sin(TAU * 30 * t)))
    write("ambient", "polar_bear", mix((0, huff), (0.45, huff), (1.0, growl)), peak=0.45)
    yelp = tone(620, 0.3, ((1.0, 1.0), (2.0, 0.4), (3.0, 0.2)), decay=3, attack=0.02, glide=-0.45)
    write("ambient", "seal", mix((0, yelp), (0.4, yelp)), peak=0.3)
    write("ambient", "skua", mix(*[(k * 0.12, tone(1600, 0.07, ((1.0, 1.0), (2.0, 0.6)), decay=15, attack=0.003)) for k in range(4)]), peak=0.3)


# ------------------------------------------------------------------ the dawn chorus

def birds() -> None:
    """Birds that really live on each island, singing as it gets light (MusicData.dawn_birds)."""
    def note(low: float, high: float, seconds: float, loud: float = 1.0) -> list[float]:
        """One slurred whistle from `low` to `high`, softly edged."""
        out, phase, length = [], 0.0, n(seconds)
        for i in range(length):
            t = i / length
            phase += TAU * (low + (high - low) * t) / RATE
            out.append(loud * (math.sin(phase) + 0.12 * math.sin(2 * phase)) * math.sin(math.pi * t) ** 0.7)
        return out

    def song(notes: list[tuple[float, float, float, float, float]]) -> list[float]:
        """(start, low, high, seconds, loudness) notes, with a little of the woods round them."""
        dry = mix(*[(at, note(low, high, seconds, loud)) for at, low, high, seconds, loud in notes])
        return mix((0, dry), (0.09, [v * 0.22 for v in dry]), (0.19, [v * 0.1 for v in dry]))

    # White-eyes (small green birds of warm islands): quick, sweet, up and down.
    write("ambient", "white_eye", song([(k * 0.13, a, b, 0.09, 0.7 + 0.3 * (k % 2)) for k, (a, b) in enumerate(
        ((3900, 4500), (4700, 4100), (3700, 4300), (4900, 4400), (4000, 3600), (4300, 5000), (4600, 3900)))]), peak=0.3)
    # A dove: two short coos and a long one, breathy, each rising a little and falling away.
    def coo(seconds: float) -> list[float]:
        breath = bandpass(noise(seconds), lambda t: 350, lambda t: 900)
        up, down = note(520, 610, seconds * 0.45), note(610, 540, seconds * 0.75)
        return mix((0, up), (seconds * 0.25, down), (0, [v * 0.25 * math.sin(math.pi * k / len(breath)) for k, v in enumerate(breath)]))
    write("ambient", "dove", mix((0, coo(0.26)), (0.42, coo(0.26)), (0.84, coo(0.7))), peak=0.3)
    # A Pacific wren: a long fast tumble of notes.
    write("ambient", "wren", song([(k * 0.062, 5600 - 90 * k + (500 if k % 3 == 0 else 0), 4700 - 80 * k, 0.05, 0.6 + 0.4 * math.sin(k * 0.9) ** 2)
        for k in range(24)]), peak=0.26)
    # The mangrove (yellow) warbler: "sweet sweet sweet, I'm so sweet".
    write("ambient", "warbler", song([(0, 5200, 4100, 0.13, 0.8), (0.2, 5200, 4100, 0.13, 0.9), (0.4, 5200, 4100, 0.13, 1.0),
        (0.58, 3900, 4400, 0.08, 0.8), (0.68, 4500, 4000, 0.08, 0.8), (0.8, 4200, 5800, 0.2, 1.0)]), peak=0.28)
    # A hermit thrush: one long clear note, then a quick flutey spiral up out of it.
    write("ambient", "thrush", song([(0, 2300, 2310, 0.5, 0.8), (0.46, 3400, 4300, 0.09, 0.8), (0.55, 3000, 3900, 0.09, 0.9), (0.64, 4100, 3300, 0.09, 1.0),
        (0.73, 3500, 4600, 0.1, 0.8), (0.83, 4300, 3600, 0.1, 0.6), (0.93, 3800, 4500, 0.12, 0.4)]), peak=0.26)
    # A junco: an even, ringing trill.
    write("ambient", "junco", song([(k * 0.085, 4700, 4100, 0.06, 0.7 + 0.3 * math.sin(math.pi * k / 14)) for k in range(15)]), peak=0.25)
    # A snow bunting (the Arctic's only songbird this far north): a short clear warble.
    write("ambient", "snow_bunting", song([(k * 0.12, a, b, 0.1, 0.8) for k, (a, b) in enumerate(
        ((3400, 3900), (4300, 3700), (3300, 3600), (4600, 4100), (3500, 4200), (3900, 3300), (4500, 4900), (3600, 3200)))]), peak=0.28)


if __name__ == "__main__":
    music()
    sfx()
    ambient()
    print("Sounds written to", os.path.normpath(ROOT))
    birds()  # (last: the ones before stay just as they were)
