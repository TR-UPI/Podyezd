"""Round 3: eight jumpscares that differ in source, shape and idea, not just in mixing.
Usage: python compose2.py SRC_DIR PROJECT_DIR OUT_DIR [names...]
"""
import sys, pathlib
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from sfx import *

SRC, PROJ, OUT = (pathlib.Path(a) for a in sys.argv[1:4])
OUT.mkdir(parents=True, exist_ok=True)
EC = SRC / "x_ambient_sound_fx" / "Sound FX_data"      # "Evil creature", A New Room, CC0
C80 = SRC / "x_80-CC0-creature-SFX_0"                  # rubberduck, CC0
MON = SRC / "x_monster_sfx_pack" / "monster_sfx_pack"  # Ogrebane, CC0
AUD = PROJ / "audio"                                   # Codex side, procedural CC0
TOTAL = 2.5
NT = int(TOTAL * SR)
rng = np.random.default_rng(12)


def trim(x, thr=0.05):
    """Drop silence before the first sound, so layers really hit together."""
    i = np.argmax(np.abs(x) > thr)
    return x[i:]


def sub_hit(f0=70, f1=32, tau=0.35, length=1.0):
    n = int(length * SR); t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 18)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau)


def comb(x, freq, fb):
    """Feedback comb: a voice inside a metal tube."""
    d = int(SR / freq); y = x.copy()
    for i in range(d, len(y)):
        y[i] += fb * y[i - d]
    return y / (np.max(np.abs(y)) + 1e-9)


def taps(x, delays, gains, lp_start=6000):
    out = x.copy(); f = lp_start
    for d, g in zip(delays, gains):
        f *= 0.6
        e = np.zeros_like(x); a = int(d * SR)
        e[a:] = x[:len(x) - a]
        out += g * onepole_lp(e, f)
    return out


def bandpass(x, lo, hi):
    return onepole_lp(onepole_lp(hp(hp(x, lo), lo), hi), hi)


def flanger(x, depth_ms=3.0, rate=0.6):
    n = np.arange(len(x))
    d = (depth_ms / 1000 * SR) * (0.5 + 0.5 * np.sin(2 * np.pi * rate * n / SR)) + 1
    return 0.6 * x + 0.6 * np.interp(n - d, n, x)


def mix(*parts):
    """Sum signals of different lengths: mix(a, 0.7 * b, ...)."""
    n = max(len(q) for q in parts)
    return sum(np.pad(q, (0, n - len(q))) for q in parts)


def fit(x):
    return np.pad(x, (0, max(0, NT - len(x))))[:NT]


def env_tail(hold, tau):
    t = np.arange(NT) / SR
    return np.where(t < hold, 1.0, np.exp(-(t - hold) / tau))


# ---------------------------------------------------------------- variants

def a_chute():
    """Garbage chute, 5th floor: hatch clang, a groan rising up the steel pipe, echo down five floors."""
    clang = mix(varispeed(load(AUD / "metal.wav"), -12), 0.7 * varispeed(load(AUD / "metal.wav"), -5))
    groan = varispeed(trim(load(EC / "b00035.au", 1.6, 2.2)), -2)
    shriek = trim(load(EC / "b00020.au"))
    voice = place(TOTAL, [(groan, 0.0, 1.0), (shriek, 0.35, 0.8)])
    voice = comb(voice, 140, 0.82) * 0.6 + 0.5 * voice / np.max(np.abs(voice))
    x = place(TOTAL, [(clang, 0, 1.2), (sub_hit(55, 30, 0.4), 0, 0.8)]) + voice
    x = taps(x, [0.17, 0.34, 0.51, 0.68, 0.85], [0.55, 0.4, 0.3, 0.22, 0.16])
    x = drive(x / np.max(np.abs(x)), 3.0)
    return master(x * env_tail(1.45, 0.6))


def b_intercom():
    """The dead intercom wakes up: buzzer, then something shrieks through the tiny speaker."""
    buzz = load(AUD / "ring.wav")[:int(0.14 * SR)]
    shriek = trim(load(EC / "b00086.au"))
    moan = varispeed(trim(load(EC / "b00062.au")), -3)
    v = place(TOTAL, [(shriek, 0.12, 1.0), (moan, 0.12, 0.6)])
    v = bandpass(v, 450, 2800)
    v = np.clip(6 * v / np.max(np.abs(v)), -1, 1)                    # cheap speaker cone breaking up
    gate = np.ones(NT)
    for a in (0.42, 0.77, 1.05, 1.22):                                 # signal dropouts
        gate[int(a * SR):int((a + rng.uniform(0.03, 0.07)) * SR)] = 0.05
    t = np.arange(NT) / SR
    hum = 0.08 * (np.sin(2 * np.pi * 50 * t) + 0.5 * np.sin(2 * np.pi * 150 * t))
    crackle = (rng.random(NT) < 0.0015) * rng.uniform(-0.6, 0.6, NT)
    hang_up = place(TOTAL, [(load(AUD / "concrete.wav"), 1.48, 0.7)])
    v = v * gate * (t < 1.48)
    x = place(TOTAL, [(buzz, 0, 0.8)]) + v + hum * (t < 1.48) + crackle * (t < 1.48) + hang_up
    x += 0.04 * np.sin(2 * np.pi * 50 * t) * (t >= 1.48) * np.exp(-(t - 1.48) / 0.5)
    return master(x, drive_amt=1.3)


def c_freeze():
    """PS1 hangs mid-scream: the sound buffer loops and degrades, then the console dies."""
    s = trim(load(EC / "b00020.au"))
    head = s[:int(0.45 * SR)]
    loop = s[int(0.45 * SR):int(0.52 * SR)]
    loop = loop / (np.max(np.abs(loop)) + 1e-9) * np.max(np.abs(head))   # freeze is as loud as the scream
    reps = []
    k = 0
    while sum(map(len, reps)) < int(1.05 * SR):
        bits = max(3, 8 - k // 3)
        reps.append(crush(varispeed(loop, -0.25 * k), 11025, bits))
        k += 1
    stuck = np.concatenate(reps)[:int(1.05 * SR)]
    x = place(TOTAL, [(crush(head, 11025, 8), 0, 1.0), (stuck, 0.45, 1.0), (sub_hit(), 0, 0.8)])
    x = drive(x / np.max(np.abs(x)), 2.5)
    t = np.arange(NT) / SR
    x[t >= 1.5] = 0
    x += 0.06 * np.sin(2 * np.pi * 60 * t) * (t >= 1.5) * np.exp(-(t - 1.5) / 0.4)   # dead CRT hum
    return master(x, drive_amt=1.0, tail=0.01)


def d_building():
    """One voice in your face, then the whole block answers from every floor, further and further."""
    close = trim(load(SRC / "screams_0.ogg", 3.35, 0.65))
    far = [load(EC / "b00086.au"), load(EC / "b00056.au", 3.0, 1.5), load(SRC / "high_pitch_scream.mp3"),
           load(SRC / "screams_0.ogg", 0.05, 0.75), load(EC / "b00020.au"), load(MON / "monster-8.wav"),
           load(SRC / "screams_0.ogg", 5.15, 0.6), load(EC / "b00070.au")]
    x = place(TOTAL, [(sub_hit(), 0, 1.0), (close, 0, 1.2)])
    for k, v in enumerate(far):
        floor = k + 1
        at = 0.12 + 0.09 * k
        v = varispeed(trim(v), rng.uniform(-6, 3))
        v = onepole_lp(v, 6000 / (1 + 0.5 * floor))
        v = convolve(np.pad(v, (0, int(1.0 * SR))), stairwell_ir(1.0 + 0.2 * floor, seed=k), 0.4 + 0.06 * floor)
        x += place(TOTAL, [(v, at, 0.75 / (1 + 0.15 * floor))])
    x = drive(x / np.max(np.abs(x)), 2.5)
    return master(x * env_tail(1.5, 0.5))


def e_tremor():
    """No hit: a trembling wail swells in 40 ms, a pulsing shriek rides on top, all of it slowly smeared."""
    wail = varispeed(load(EC / "b00044.au", 0.0, 2.2), -4)
    pulse = trim(load(EC / "b00056.au", 3.2, 1.4))
    x = place(TOTAL, [(wail, 0, 1.0), (pulse, 0.25, 0.7)])
    x = flanger(x, 4.0, 0.9)
    x = fade(x, 0.04, 0)
    x = drive(x / np.max(np.abs(x)), 2.2)
    x = convolve(x, IR_SMALL, 0.2)
    return master(x * env_tail(1.5, 0.5))


def f_bark():
    """Breath on your neck for a blink, then one short guttural bark. Then nothing at all."""
    breath = load(C80 / "breath.ogg")[::-1][-int(0.13 * SR):] * np.linspace(0, 1, int(0.13 * SR)) ** 1.5
    bark = mix(varispeed(trim(load(C80 / "monster_06.ogg")), -6), 0.8 * varispeed(trim(load(MON / "monster-4.wav")), -4),
               0.5 * varispeed(trim(load(C80 / "roar_03.ogg")), -3))
    bark = drive(bark / np.max(np.abs(bark)), 4.0)
    bark = fade(bark[:int(0.6 * SR)], 0, 0.15)
    room = 0.03 * onepole_lp(load(AUD / "room.wav", 0, TOTAL), 900)
    x = place(TOTAL, [(breath, 0, 0.5), (bark, 0.13, 1.0), (sub_hit(80, 40, 0.12, 0.5), 0.13, 0.9)])
    x = x / np.max(np.abs(x)) + fit(room)
    return master(x, drive_amt=1.2)


def g_swarm():
    """Something with too many mouths: wet clicks speed up into a buzz, then an alien shriek."""
    grains_src = [trim(load(C80 / f)) for f in
                  ("bug_01.ogg", "bug_02.ogg", "bug_03.ogg", "eat_03.ogg", "eat_04.ogg", "alien_05.ogg", "alien_06.ogg", "spit_02.ogg")]
    out = np.zeros(NT)
    t = 0.0
    while t < 1.45:
        rate = 300 * np.exp(-t * 6) + 25 + 260 * max(0, t - 0.5) ** 1.5   # burst, ebb, swell
        g = grains_src[rng.integers(len(grains_src))]
        g = varispeed(g[:int(rng.uniform(0.015, 0.04) * SR)], rng.uniform(-5, 7))
        g = fade(g, 0.002, 0.005)
        a = int(t * SR); seg = g[:NT - a]
        out[a:a + len(seg)] += rng.uniform(0.4, 1.0) * seg
        t += 1 / rate
    shriek = mix(varispeed(trim(load(C80 / "alien_03.ogg")), -7), varispeed(trim(load(C80 / "alien_01.ogg")), -4))
    x = out / np.max(np.abs(out)) + place(TOTAL, [(shriek, 0.85, 1.0), (sub_hit(60, 35, 0.2, 0.5), 0, 0.7)])
    x *= 0.8 + 0.2 * np.sin(2 * np.pi * 33 * np.arange(NT) / SR)
    x = drive(x / np.max(np.abs(x)), 2.5)
    return master(x * env_tail(1.45, 0.25))


def h_siren():
    """Siren-like whine climbing an octave over static and metal hits, no voice, a wall of noise."""
    ghost = pitch_ramp(load(SRC / "scaryhighpitchedghost_0.ogg", 11.0, 4.0), 0, 12)
    drone = pitch_ramp(load(SRC / "x_horror_sfx" / "horror_effect1.wav", 5.0, 4.0), -5, 7)
    t = np.arange(NT) / SR
    static = bandpass(rng.standard_normal(NT), 800, 5000)
    gate = np.zeros(NT)
    for a in np.sort(rng.uniform(0, 1.4, 14)):
        gate[int(a * SR):int((a + rng.uniform(0.02, 0.12)) * SR)] = 1
    metal = load(AUD / "metal.wav")
    hits = place(TOTAL, [(varispeed(metal, st), a, 0.9) for a, st in ((0, -10), (0.38, -7), (0.71, -3), (0.93, -12), (1.15, -5))])
    x = place(TOTAL, [(ghost, 0, 1.0), (drone, 0, 0.7), (sub_hit(45, 25, 0.8, 1.5), 0, 0.8)])
    x = x / np.max(np.abs(x)) + 0.5 * static * gate + 0.9 * hits
    x = drive(x / np.max(np.abs(x)), 3.5)
    return master(x * env_tail(1.45, 0.3))


IR_SMALL = stairwell_ir(0.8, seed=5)
VARIANTS = {
    "a_chute": a_chute, "b_intercom": b_intercom, "c_freeze": c_freeze, "d_building": d_building,
    "e_tremor": e_tremor, "f_bark": f_bark, "g_swarm": g_swarm, "h_siren": h_siren,
}

if __name__ == "__main__":
    for name in (sys.argv[4:] or VARIANTS):
        write(OUT / f"{name}.wav", fit(VARIANTS[name]()))
        print("wrote", name)
