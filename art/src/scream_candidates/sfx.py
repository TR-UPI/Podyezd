"""Small DSP toolkit for layering recorded sources into jumpscare stingers."""
import numpy as np
import soundfile as sf

SR = 44100


def load(path, start=0.0, length=None):
    x, sr = sf.read(str(path), always_2d=True)
    x = x.mean(axis=1)
    if sr != SR:
        x = resample(x, SR / sr)
    a = int(start * SR)
    x = x[a:] if length is None else x[a:a + int(length * SR)]
    return x / (np.max(np.abs(x)) + 1e-9)


def resample(x, ratio):
    """Linear resample; ratio > 1 makes it longer."""
    n = int(len(x) * ratio)
    return np.interp(np.arange(n) / ratio, np.arange(len(x)), x)


def varispeed(x, semitones):
    """Tape-style pitch shift: pitch and speed change together (classic monster trick)."""
    return resample(x, 2 ** (-semitones / 12))


def pitch_ramp(x, st_start, st_end):
    """Tape speed that glides over time, e.g. a scream that sags down."""
    st = np.linspace(st_start, st_end, len(x))
    pos = np.cumsum(2 ** (st / 12))
    pos = pos[pos < len(x) - 1]
    return np.interp(pos, np.arange(len(x)), x)


def onepole_lp(x, f):
    a = np.exp(-2 * np.pi * f / SR)
    y = np.empty_like(x); s = 0.0
    for i, v in enumerate(x):
        s = (1 - a) * v + a * s; y[i] = s
    return y


def hp(x, f):
    return x - onepole_lp(x, f)


def drive(x, amount):
    return np.tanh(amount * x) / np.tanh(amount)


def crush(x, rate=11025, bits=8):
    hold = max(1, int(SR / rate))
    y = np.repeat(x[::hold], hold)[:len(x)]
    q = 2 ** (bits - 1)
    return np.round(y * q) / q


def fade(x, fin=0.0, fout=0.0):
    x = x.copy()
    i, o = int(fin * SR), int(fout * SR)
    if i: x[:i] *= np.linspace(0, 1, i)
    if o: x[-o:] *= np.linspace(1, 0, o)
    return x


def decay(x, tau):
    return x * np.exp(-np.arange(len(x)) / SR / tau)


def stairwell_ir(length=1.6, seed=3):
    """Concrete stairwell: dense bright early reflections, long flutter-y tail."""
    rng = np.random.default_rng(seed)
    n = int(length * SR)
    t = np.arange(n) / SR
    ir = rng.standard_normal(n) * np.exp(-t / 0.45)
    for d in (0.011, 0.019, 0.027, 0.041, 0.058):          # parallel walls
        k = int(d * SR)
        ir[k::k] += 0.5 * np.exp(-np.arange(0, n - k, k)[:len(ir[k::k])] / SR / 0.3)
    ir = onepole_lp(ir, 5000)
    ir[0] = 1.0
    return ir / np.sqrt(np.sum(ir ** 2))


def convolve(x, ir, wet=0.3):
    n = len(x) + len(ir) - 1
    nfft = 1 << (n - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)[:len(x)]
    y /= np.max(np.abs(y)) + 1e-9
    return (1 - wet) * x + wet * y


def place(total, layers):
    """layers: list of (signal, at_seconds, gain)."""
    out = np.zeros(int(total * SR))
    for sig, at, g in layers:
        a = int(at * SR)
        if a >= len(out):
            continue
        seg = sig[:len(out) - a]
        out[a:a + len(seg)] += g * seg
    return out


def master(x, ceiling=0.97, drive_amt=1.8, tail=0.05):
    x = x / (np.max(np.abs(x)) + 1e-9)
    x = drive(x, drive_amt)
    x = fade(x, 0, tail)
    return ceiling * x / (np.max(np.abs(x)) + 1e-9)


def write(path, x):
    sf.write(str(path), x, SR, subtype="PCM_16")
