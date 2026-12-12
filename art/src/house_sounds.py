"""Build the house, neighbour and tenant sounds in audio/ from recorded CC0 sources.

Every clip is written as name.wav plus name_1.wav, name_2.wav: different takes of the same
event. audio/audio_manager.gd picks one per play. Loudness matches the synthesized clip each
replaces (RMS), so the in-game mix stays where it was tuned.

    python art/src/house_sounds.py SRC_DIR PROJECT_DIR [BEFORE_DIR] [name ...]

BEFORE_DIR holds the synthesized clips that set the loudness of each sound
(git show 0057359:audio/<name>.wav). Without it the current audio/ files are used.

SRC_DIR holds the OpenGameArt downloads listed in art/src/house_sounds.md, archives unpacked
next to them. Needs numpy, scipy and soundfile.
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
OUT_SR = 22050
SRC = Path(sys.argv[1])
PROJECT = Path(sys.argv[2])
# The synthesized clips set the loudness targets. Kept in git history (before 2026-12-13).
BEFORE = Path(sys.argv[3]) if len(sys.argv) > 3 and Path(sys.argv[3]).is_dir() else PROJECT / "audio"
rng = np.random.default_rng(1998)


# --- I/O ----------------------------------------------------------------------------------

def load(name, start=0.0, length=None):
    path = next(SRC.rglob(name))
    x, sr = sf.read(str(path), always_2d=True)
    x = x.mean(axis=1)
    if sr != SR:
        x = signal.resample_poly(x, SR, sr)
    a = int(start * SR)
    x = x[a:] if length is None else x[a:a + int(length * SR)]
    return x / (np.max(np.abs(x)) + 1e-9)


def rms_db(x):
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


def active_db(x, sr=SR):
    """Loudness of the sounding part only: sparse knocks and dense hiss compare fairly."""
    n = int(0.05 * sr)
    frames = np.array([np.mean(x[i:i + n] ** 2) for i in range(0, len(x) - n, n)] or [np.mean(x ** 2)])
    loud = np.sort(frames)[len(frames) // 2:]
    return 10 * np.log10(np.mean(loud) + 1e-12)


def write(name, takes):
    """Match the loudness of the clip being replaced and keep a little headroom."""
    old, sr = sf.read(str(BEFORE / f"{name}.wav"), always_2d=True)
    target = active_db(old.mean(axis=1), sr)
    for i, x in enumerate(takes):
        x = x * 10 ** ((target - active_db(x)) / 20)
        peak = np.max(np.abs(x))
        if peak > 0.97:
            # Soft knee above 0.6 so transients keep their shape.
            over = np.abs(x) > 0.6
            x[over] = np.sign(x[over]) * (0.6 + 0.37 * np.tanh((np.abs(x[over]) - 0.6) / 0.37))
        y = signal.resample_poly(x, OUT_SR, SR)
        y = y * min(1.0, 0.93 / (np.max(np.abs(y)) + 1e-9))
        out = PROJECT / "audio" / (f"{name}.wav" if i == 0 else f"{name}_{i}.wav")
        sf.write(str(out), y.astype(np.float32), OUT_SR, subtype="PCM_16")
        print(f"{out.name:18s} {len(y) / OUT_SR:5.2f} s  active {active_db(y, OUT_SR):6.1f}  (was {target:6.1f})")


# --- DSP ----------------------------------------------------------------------------------

def band(x, lo=None, hi=None, order=2):
    if lo and hi:
        sos = signal.butter(order, [lo, hi], "bandpass", fs=SR, output="sos")
    elif lo:
        sos = signal.butter(order, lo, "highpass", fs=SR, output="sos")
    else:
        sos = signal.butter(order, hi, "lowpass", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def speed(x, ratio):
    """Tape speed: ratio < 1 is lower and longer."""
    n = int(len(x) / ratio)
    return np.interp(np.arange(n) * ratio, np.arange(len(x)), x)


def fade(x, fin=0.005, fout=0.05):
    x = x.copy()
    i, o = int(fin * SR), int(fout * SR)
    if i:
        x[:i] *= np.linspace(0, 1, i)
    if o:
        x[-o:] *= np.linspace(1, 0, o)
    return x


def pad(x, seconds):
    n = int(seconds * SR)
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def room_ir(length, decay, bright, seed):
    """Short concrete room. Noise tail plus a few hard early reflections."""
    r = np.random.default_rng(seed)
    n = int(length * SR)
    t = np.arange(n) / SR
    ir = r.standard_normal(n) * np.exp(-t / decay)
    for d in r.uniform(0.006, 0.045, 6):
        ir[int(d * SR)] += r.uniform(0.6, 1.4)
    ir = band(ir, 120, bright)
    ir[0] = 4.0
    return ir / np.sqrt(np.sum(ir ** 2))


def verb(x, wet, length=1.2, decay=0.35, bright=4500, seed=0):
    ir = room_ir(length, decay, bright, seed)
    y = signal.fftconvolve(x, ir)[:len(x) + len(ir) - 1]
    dry = np.pad(x, (0, len(y) - len(x)))
    y = y / (np.max(np.abs(y)) + 1e-9) * np.max(np.abs(x))
    return (1 - wet) * dry + wet * y


def place(total, layers):
    """layers: (signal, at_seconds, gain)."""
    out = np.zeros(int(total * SR))
    for sig, at, gain in layers:
        a = int(at * SR)
        seg = sig[:max(0, len(out) - a)]
        out[a:a + len(seg)] += gain * seg
    return out


def events(x, threshold_db=-24, gap=0.08, pre=0.01, post=0.12):
    """Split a recording into separate hits (drips, coughs, knocks)."""
    env = np.convolve(np.abs(x), np.ones(int(0.01 * SR)) / int(0.01 * SR), "same")
    loud = env > np.max(env) * 10 ** (threshold_db / 20)
    found, start, quiet = [], None, 0
    for i, on in enumerate(loud):
        if on:
            start = i if start is None else start
            quiet = 0
        elif start is not None:
            quiet += 1
            if quiet > gap * SR:
                found.append((max(0, start - int(pre * SR)), min(len(x), i + int(post * SR))))
                start = None
    if start is not None:
        found.append((max(0, start - int(pre * SR)), len(x)))
    return [x[a:b] for a, b in found if b - a > 0.02 * SR]


def scatter(hits, total, count, seed, gain=(0.5, 1.0), first=0.15):
    """Irregular sequence of real hits, as a radiator or a tap would produce."""
    r = np.random.default_rng(seed)
    at, layers = first, []
    for _ in range(count):
        if at > total - 0.2:
            break
        hit = hits[r.integers(len(hits))]
        layers.append((speed(hit, r.uniform(0.9, 1.1)), at, r.uniform(*gain)))
        at += r.uniform(0.18, 0.9) * total / count * 1.6
    return place(total, layers)


# --- Clips --------------------------------------------------------------------------------

def cough():
    """A neighbour coughing behind his door. Two different old men."""
    old = events(load("old-man-cough_0.ogg"), -30, gap=0.35, post=0.3)
    sick = events(load("sickness.wav"), -28, gap=0.3, post=0.3)
    takes = [verb(fade(pad(old[0], 2.1), 0.003, 0.25), 0.18, seed=1),
             verb(fade(pad(np.concatenate([old[-1], np.zeros(int(0.25 * SR)), old[1]]), 2.4), 0.003, 0.3), 0.18, seed=2),
             verb(fade(pad(speed(sick[0], 0.94), 2.2), 0.003, 0.3), 0.18, seed=3)]
    write("cough", takes)


def breath():
    """The tenant breathing at arm's length: heavy, slow, a big man."""
    horror = load("horrorbreathing.wav")
    tired = load("breathing_tired.wav")
    takes = [fade(pad(speed(horror[int(0.0 * SR):], 0.92), 3.0), 0.05, 0.4),
             fade(pad(speed(horror[int(len(horror) * 0.5):], 0.88), 3.0), 0.05, 0.4),
             fade(pad(speed(tired, 0.8), 3.0), 0.05, 0.4)]
    write("breath", [band(t, 90, 7000) for t in takes])


def winded():
    """The player's own breath after a sprint, close and dry."""
    tired = load("breathing_tired.wav")
    parts = events(tired, -26, gap=0.12, post=0.15)
    takes = [fade(pad(tired, 1.61), 0.02, 0.2),
             fade(pad(speed(tired[int(0.8 * SR):], 1.06), 1.61), 0.02, 0.2),
             fade(pad(speed(parts[-1] if parts else tired, 0.97), 1.61), 0.02, 0.2)]
    write("winded", [band(t, 120, 9000) for t in takes])


def pulse():
    """One heartbeat. The manager retriggers it and bends the pitch with tension."""
    beats = events(load("heartbeat_slow_0.wav"), -20, gap=0.25, post=0.08)
    beat = max(beats, key=len)
    write("pulse", [fade(pad(band(beat, 25, 900), 0.38), 0.002, 0.08)])


def drain():
    """Water dripping in the basement, taken from a real basement recording."""
    x = load("atmosbasement.mp3_.flac")
    takes = []
    for start in (1.0, 7.5, 13.8):
        takes.append(fade(x[int(start * SR):int((start + 2.8) * SR)], 0.1, 0.4))
    write("drain", [verb(t, 0.25, decay=0.5, seed=5) for t in takes])


def television():
    """An old set behind a neighbour's door: static, a mains hum, the line whine."""
    x = load("ScatterNoise1.mp3")
    t = np.arange(int(2.9 * SR)) / SR
    hum = 0.08 * np.sin(2 * np.pi * 50 * t) + 0.04 * np.sin(2 * np.pi * 100 * t)
    takes = []
    for i, start in enumerate((2.0, 11.0, 21.0)):
        snow = band(x[int(start * SR):int(start * SR) + len(t)], 250, 3800)
        swell = 0.75 + 0.25 * np.sin(2 * np.pi * (0.4 + 0.2 * i) * t + i)
        takes.append(fade(snow * swell + hum, 0.15, 0.5))
    write("television", takes)


def compressor():
    """A fridge motor kicking in behind a wall."""
    x = load("amb_fridge_loop_1.ogg")
    takes = [fade(pad(speed(x, r), 5.6), 0.6, 0.9) for r in (1.0, 0.9, 1.12)]
    write("compressor", [band(t, 40, 2500) for t in takes])


def draft():
    takes = [fade(pad(load("Wind.ogg"), 4.8), 0.5, 1.0), fade(pad(load("Wind2.ogg"), 4.8), 0.5, 1.0),
             fade(pad(speed(load("Wind2.ogg", 1.5), 0.8), 4.8), 0.8, 1.0)]
    write("draft", [band(t, 80, 6000) for t in takes])


def rattle():
    """A loose window pane in the wind."""
    a, b = load("qubodup-wobble1.wav"), load("qubodup-wobble2.wav")
    gusts = [a, b, speed(a, 1.25), speed(b, 0.85)]
    takes = [place(3.4, [(gusts[(i + k) % 4], at, g) for k, (at, g) in enumerate(hits)])
             for i, hits in enumerate(([(0.05, 1.0), (1.3, 0.55)], [(0.1, 0.6), (0.75, 1.0), (2.2, 0.4)],
                                       [(0.05, 0.8), (1.9, 0.9)]))]
    write("rattle", [fade(band(t, 180), 0.01, 0.3) for t in takes])


def timber():
    """Floorboards giving under someone's weight next door."""
    c = [load(f"creak{i}.ogg") for i in (1, 2, 3)]
    # Weight shifts: a long creak, then the board settling back a moment later.
    takes = [place(3.1, [(speed(c[0], 0.8), 0.05, 1.0), (speed(c[2], 0.7), 1.6, 0.5)]),
             place(3.1, [(speed(c[1], 0.75), 0.05, 1.0)]),
             place(3.1, [(speed(c[2], 0.85), 0.05, 0.7), (speed(c[0], 0.9), 0.6, 1.0), (speed(c[1], 0.7), 2.0, 0.45)])]
    takes = [fade(t, 0.01, 0.5) for t in takes]
    write("timber", [verb(band(t, 60, 5000), 0.15, seed=7) for t in takes])


def knocks():
    names = ["clink1_0.wav", "clink2.wav", "clink3.wav", "thud2.wav", "thud3.wav"]
    return [fade(load(n), 0.001, 0.05) for n in names]


def radiator():
    """Pipes ticking and knocking as the heating expands."""
    hits = [band(h, 150, 6000) for h in knocks()]
    takes = [scatter(hits, 3.3, n, seed, (0.25, 1.0)) for n, seed in ((7, 11), (5, 12), (9, 13))]
    write("radiator", [verb(t, 0.35, decay=0.55, seed=14) for t in takes])


def tap():
    """A kitchen tap dripping into a steel sink."""
    drops = events(load("atmosbasement.mp3_.flac"), -20, gap=0.1, post=0.15)
    drops = sorted(drops, key=lambda d: -np.max(np.abs(d)))[:6]
    drops = [band(d / np.max(np.abs(d)), 300, 9000) for d in drops]
    takes = [scatter(drops, 3.9, n, seed, (0.6, 1.0), first=0.3) for n, seed in ((5, 21), (4, 22), (6, 23))]
    write("tap", [verb(t, 0.3, length=0.8, decay=0.25, bright=7000, seed=24) for t in takes])


def peephole():
    """Someone shuffles to the door, slides the peephole cover, waits, slides it back."""
    cloth = [load(f"cloth{i}.ogg") for i in range(1, 5)]
    click = [load("metalClick.ogg"), load("metalLatch.ogg"), load("metal_button_press1.wav")]
    takes = []
    for i in range(3):
        r = np.random.default_rng(31 + i)
        layers = [(band(cloth[(i + k) % 4], 100, 3000), 0.2 + 0.45 * k, 0.5) for k in range(2)]
        layers += [(band(click[i], 400, 7000), 1.4 + 0.2 * i, 0.9),
                   (band(click[(i + 1) % 3], 400, 7000), 3.8 + r.uniform(-0.4, 0.6), 0.7),
                   (band(cloth[(i + 2) % 4], 100, 3000), 4.5, 0.35)]
        takes.append(verb(place(5.4, layers), 0.15, seed=33 + i))
    write("peephole", takes)


def relay():
    """The fuse box contactor: a hard switch with a short metal ring."""
    x = place(1.65, [(load("metal_button_press1.wav"), 0.05, 1.0), (load("click.3.ogg"), 0.06, 0.6),
                     (band(load("clink2.wav"), 900), 0.07, 0.25)])
    write("relay", [verb(x, 0.3, decay=0.5, seed=41)])


def chute():
    """Something dropped down the refuse chute: knocks falling five floors through steel."""
    falls = [load(f"bfh1_metal_falling_0{i}.ogg") for i in range(1, 6)]
    bong = load("bong1.wav")
    takes = []
    for i in range(3):
        r = np.random.default_rng(51 + i)
        layers = [(band(falls[(i + k) % 5], 80, 5000 - 900 * k), 0.15 + 0.5 * k + r.uniform(0, 0.15), 0.9 - 0.2 * k)
                  for k in range(4)]
        layers.append((band(speed(bong, 0.7 + 0.1 * i), 60, 2500), 2.0 + 0.1 * i, 0.6))
        takes.append(verb(place(2.8, layers), 0.45, length=1.6, decay=0.7, seed=55 + i))
    write("chute", takes)


def glass():
    takes = [load("glass_breaking.wav")] + [load(f"bfh1_glass_breaking_0{i}.ogg") for i in (2, 5)]
    write("glass", [verb(fade(t, 0.001, 0.08), 0.25, seed=61) for t in takes])


def ring():
    """The dead intercom ringing: an old electric bell, hard-clipped through a cheap speaker."""
    x = load("doorbell-old-tring.ogg")
    takes = [fade(pad(band(np.tanh(3 * x[int(s * SR):]) / np.tanh(3), 350, 4000), 1.8), 0.002, 0.3)
             for s in (0.0, 0.9)]
    write("ring", takes)


def swing():
    """The playground swing in the yard."""
    metal, creak = load("metal_swing1.wav"), load("creak2.ogg")
    # Back and forth: one squeak per half swing, the return a little lower and quieter.
    takes = [place(3.45, [(speed(metal, 1.0), 0.05, 1.0), (speed(metal, 0.9), 1.35, 0.7), (speed(metal, 1.0), 2.65, 0.5)]),
             place(3.45, [(speed(metal, 0.85), 0.05, 0.8), (speed(metal, 0.78), 1.55, 0.6)]),
             place(3.45, [(speed(creak, 1.3), 0.05, 1.0), (speed(creak, 1.2), 1.4, 0.65), (speed(creak, 1.3), 2.75, 0.4)])]
    takes = [fade(t, 0.01, 0.4) for t in takes]
    write("swing", [verb(band(t, 200), 0.1, seed=71) for t in takes])


def steps():
    """The tenant shuffles in worn slippers: a soft heel, a scuff, concrete under it."""
    feet = [load(f"footstep0{i}.ogg") for i in range(10)]
    soft = [band(speed(f, 0.82), 60, 2200) for f in feet]
    for name, picks, extra in (("step", (0, 3, 6), None), ("concrete", (1, 4, 7), None),
                               ("tile", (2, 5, 8), 4000), ("metal", (9, 2, 5), "clink")):
        takes = []
        for k in picks:
            x = soft[k]
            if extra == 4000:
                x = x + 0.25 * pad(band(feet[k], 2500, 8000), len(x) / SR)
            elif extra == "clink":
                x = place(len(x) / SR + 0.1, [(x, 0, 1.0), (band(load("clink3.wav"), 600), 0.01, 0.18)])
            takes.append(verb(fade(x, 0.001, 0.06), 0.2, length=0.6, decay=0.2, seed=80 + k))
        write(name, takes)


def spotted():
    """The sting when the tenant sees the player: the wail proposed in docs/scare_sounds_proposal.md."""
    x, sr = sf.read(str(PROJECT / "art/src/scream_candidates/for_sting_spotted.wav"))
    x = signal.resample_poly(x, SR, sr) if sr != SR else x
    write("spotted", [fade(x[:int(0.9 * SR)], 0.0, 0.3)])


CLIPS = {f.__name__: f for f in (cough, breath, winded, pulse, drain, television, compressor, draft,
                                  rattle, timber, radiator, tap, peephole, relay, chute, glass, ring,
                                  swing, steps, spotted)}

if __name__ == "__main__":
    for name in [a for a in sys.argv[3:] if a in CLIPS] or CLIPS:
        CLIPS[name]()
