"""Layered jumpscare candidates built from recorded CC0 sources.
Usage: python compose.py SRC_DIR PROJECT_DIR OUT_DIR

Timing matches player/death.gd: hit at 0 (camera snaps in 0.15 s), scream until 1.5 s,
then 1.0 s tail that plays under the fade to black. Total 2.5 s.
"""
import sys, pathlib
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from sfx import *

SRC, PROJ, OUT = (pathlib.Path(a) for a in sys.argv[1:4])
OUT.mkdir(parents=True, exist_ok=True)
C80 = SRC / "x_80-CC0-creature-SFX_0"
TOTAL = 2.5

# Four real female screams in one file (WuxiaScrub, CC0)
S = [load(SRC / "screams_0.ogg", a, l) for a, l in [(0.05, 0.75), (1.75, 0.6), (3.35, 0.65), (5.15, 0.6)]]
CREATURE = load(SRC / "high_pitch_scream.mp3")                   # pauliuw, CC0, 2.5 s sustained
GHOST = load(SRC / "scaryhighpitchedghost_0.ogg", 11.0, 2.5)     # Fupi, CC0, squeal
ROAR = load(C80 / "roar_02.ogg"); TROLL = load(C80 / "troll_02.ogg"); MON4 = load(C80 / "monster_04.ogg")
DRONE = load(SRC / "x_horror_sfx" / "horror_effect2.wav", 3.0, 3.0)   # TinyWorlds, CC0
IR = stairwell_ir()


def sub_hit(f0=70, f1=32, tau=0.35, length=1.0):
    """Chest thump under the scream (every film/game stinger has one)."""
    n = int(length * SR); t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 18)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau)
    click = np.random.default_rng(1).standard_normal(n) * np.exp(-t / 0.006)
    return x + 0.4 * onepole_lp(click, 2500)


def chain(*parts, overlap=0.06):
    """Glue short scream takes into one longer one with crossfades."""
    out = parts[0]
    o = int(overlap * SR)
    for p in parts[1:]:
        out = np.concatenate([out[:-o], out[-o:] * np.linspace(1, 0, o) + p[:o] * np.linspace(0, 1, o), p[o:]])
    return out


def tinnitus(length, start_level=0.0):
    n = int(length * SR); t = np.arange(n) / SR
    tone = np.sin(2 * np.pi * 5200 * t) + 0.3 * np.sin(2 * np.pi * 7900 * t)
    return tone * np.minimum(1, t / 0.08) * (0.6 + 0.4 * np.exp(-t / 0.7))


def heartbeat(length, bpm=150):
    out = np.zeros(int(length * SR))
    beat = decay(sub_hit(55, 40, 0.07, 0.25), 0.08)
    for k, at in enumerate(np.arange(0, length, 60 / bpm)):
        for off, g in ((0, 1.0), (0.16, 0.6)):        # lub-dub
            a = int((at + off) * SR)
            seg = beat[:max(0, len(out) - a)]
            out[a:a + len(seg)] += g * seg
    return onepole_lp(out, 180)


def v1_classic():
    """Modern game jumpscare: sub thump + real scream stacked in three octaves, saturated, stairwell."""
    s = S[2]
    body = varispeed(s, -7)            # bigger, longer
    beast = varispeed(s, -14)          # monster weight under the human voice
    x = place(TOTAL, [(sub_hit(), 0, 1.0), (s, 0, 0.8), (body, 0.0, 0.9), (beast, 0.01, 0.7),
                      (hp(GHOST, 2000), 0.05, 0.25)])
    x = drive(x / np.max(np.abs(x)), 3.0)
    x = convolve(x, IR, 0.25)
    return master(x * env_tail(1.35, 0.45))


def v2_resident():
    """The Resident himself: low guttural roar fused with a scream sagging down in pitch."""
    scream = pitch_ramp(chain(S[1], S[2]), -4, -11)
    roar = varispeed(chain(ROAR, MON4), -5)
    troll = varispeed(TROLL, -8)
    x = place(TOTAL, [(sub_hit(60, 28, 0.5), 0, 1.2), (roar, 0, 1.0), (troll, 0.25, 0.7), (scream, 0.02, 0.9)])
    x = drive(x / np.max(np.abs(x)), 4.0)
    x = convolve(x, IR, 0.3)
    return master(x * env_tail(1.4, 0.5))


def v3_in_your_ear():
    """Dry, close, painful: the face is 20 cm away, so no room at all. Hard clip."""
    shriek = varispeed(chain(S[0], S[3]), 2)
    x = place(TOTAL, [(CREATURE, 0, 0.8), (shriek, 0, 1.0), (sub_hit(90, 45, 0.15), 0, 0.8),
                      (hp(varispeed(GHOST, 5), 1500), 0, 0.35)])
    x = np.clip(2.2 * x / np.max(np.abs(x)), -1, 1)
    return master(x * env_tail(1.45, 0.08), drive_amt=1.2)


def v4_stairwell():
    """Panel-block version: steel entrance door slam + scream that rolls up the stairwell."""
    slam = load(PROJ / "audio" / "shut.ogg")
    s = varispeed(S[2], -3)
    x = place(TOTAL, [(slam, 0, 1.2), (sub_hit(65, 30, 0.6), 0, 0.9), (s, 0.03, 1.0),
                      (varispeed(S[0], -10), 0.06, 0.6)])
    big = stairwell_ir(2.4, seed=9)
    x = convolve(x / np.max(np.abs(x)), big, 0.55)
    x = drive(x / np.max(np.abs(x)), 2.5)
    return master(x * env_tail(1.5, 0.9))


def v5_ps1():
    """Late-90s console scare: crushed to 11 kHz / 8 bit, the aliasing makes it screech."""
    s = chain(S[2], varispeed(S[1], -2))
    x = place(TOTAL, [(sub_hit(), 0, 0.8), (s, 0, 1.0), (varispeed(s, -12), 0, 0.6), (CREATURE, 0.1, 0.4)])
    x = drive(x / np.max(np.abs(x)), 5.0)
    x = crush(x, 11025, 7)
    return master(x * env_tail(1.4, 0.3), drive_amt=1.1)


def v6_inhale():
    """Reversed scream sucks in during the 0.15 s camera snap, then everything hits at once."""
    hit_at = 0.15
    s = S[2]
    rev = convolve(np.pad(s, (0, int(0.8 * SR))), IR, 0.9)[::-1]
    rev = rev[-int(hit_at * SR):] * np.linspace(0, 1, int(hit_at * SR)) ** 2
    x = place(TOTAL, [(rev, 0, 1.0), (sub_hit(), hit_at, 1.0), (s, hit_at, 0.9),
                      (varispeed(s, -9), hit_at, 0.8), (hp(GHOST, 2500), hit_at, 0.3)])
    x = drive(x / np.max(np.abs(x)), 3.0)
    x = convolve(x, IR, 0.2)
    return master(x * env_tail(1.45, 0.4))


def v7_ringing():
    """Scream is cut off when the screen goes dark; only ear ringing and a racing heart remain."""
    s = S[2]
    scream = place(1.3, [(sub_hit(), 0, 1.0), (s, 0, 0.9), (varispeed(s, -7), 0, 0.8), (varispeed(s, -14), 0, 0.5)])
    scream = drive(scream / np.max(np.abs(scream)), 3.0)
    scream[-int(0.03 * SR):] *= np.linspace(1, 0, int(0.03 * SR))
    after = 0.05 * tinnitus(TOTAL - 1.15) + 0.5 * heartbeat(TOTAL - 1.15)
    x = place(TOTAL, [(scream, 0, 1.0), (after, 1.15, 1.0)])
    return master(x, drive_amt=1.0)


def v8_choir():
    """Everyone this stairwell ever caught: four screams at different pitches, slightly late."""
    layers = [(sub_hit(), 0, 1.0)]
    for s, st, at in zip(S, (-1, -5, 2, -9), (0.0, 0.02, 0.045, 0.07)):
        layers.append((varispeed(s, st), at, 0.6))
    layers += [(pitch_ramp(CREATURE, 0, -6), 0.0, 0.35), (DRONE, 0, 0.35)]
    x = place(TOTAL, layers)
    x = drive(x / np.max(np.abs(x)), 3.0)
    x = convolve(x, IR, 0.35)
    return master(x * env_tail(1.45, 0.6))


def env_tail(hold, tau):
    t = np.arange(int(TOTAL * SR)) / SR
    return np.where(t < hold, 1.0, np.exp(-(t - hold) / tau))


VARIANTS = {
    "1_classic": v1_classic, "2_resident": v2_resident, "3_in_your_ear": v3_in_your_ear,
    "4_stairwell": v4_stairwell, "5_ps1": v5_ps1, "6_inhale": v6_inhale,
    "7_ringing": v7_ringing, "8_choir": v8_choir,
}

if __name__ == "__main__":
    only = sys.argv[4:] or VARIANTS
    for name in only:
        x = VARIANTS[name]()
        x = np.pad(x, (0, max(0, int(TOTAL * SR) - len(x))))[:int(TOTAL * SR)]
        write(OUT / f"{name}.wav", x)
        print("wrote", name)
