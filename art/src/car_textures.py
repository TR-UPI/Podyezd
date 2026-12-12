"""Weathered car paint textures (tileable, 128 px) for the yard cars.

Pure Python, no dependencies. Run from the project root:
    python art/src/car_textures.py
Writes art/textures/car_paint_<colour>.png. Faded paint, dust, chips down to
primer, rust blotches and rust streaks running down from seams.
"""
import math
import os
import random
import struct
import zlib

SIZE = 128
# Colour and how far the rust has gone (0..1).
PAINTS = {
    "beige": ((0.62, 0.56, 0.42), 0.35),
    "green": ((0.22, 0.38, 0.33), 0.6),
    "red": ((0.46, 0.13, 0.08), 0.9),
}
RUST = (0.36, 0.17, 0.08)
RUST_DARK = (0.17, 0.08, 0.04)
PRIMER = (0.48, 0.47, 0.44)
DUST = (0.42, 0.39, 0.34)


def lattice(seed, cells):
    rng = random.Random(seed)
    return [[rng.random() for _ in range(cells)] for _ in range(cells)]


def value_noise(grid, x, y):
    """Periodic value noise; x, y in [0, 1)."""
    cells = len(grid)
    fx, fy = x * cells, y * cells
    ix, iy = int(fx), int(fy)
    tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    a = grid[iy % cells][ix % cells]
    b = grid[iy % cells][(ix + 1) % cells]
    c = grid[(iy + 1) % cells][ix % cells]
    d = grid[(iy + 1) % cells][(ix + 1) % cells]
    return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * ty


def fbm(grids, x, y):
    total, amp, norm = 0.0, 1.0, 0.0
    for grid in grids:
        total += value_noise(grid, x, y) * amp
        norm += amp
        amp *= 0.5
    return total / norm


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def smooth(e0, e1, v):
    t = max(0.0, min(1.0, (v - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def paint_texture(colour, rust, seed):
    rng = random.Random(seed)
    fade = [lattice(seed + i, c) for i, c in enumerate((4, 8, 16))]
    dust = [lattice(seed + 10 + i, c) for i, c in enumerate((8, 16, 32))]
    chips = [lattice(seed + 20 + i, c) for i, c in enumerate((16, 32, 64))]
    blotch = [lattice(seed + 30 + i, c) for i, c in enumerate((4, 8, 16, 32))]
    # Rust streaks: start under a seam or chip and run downwards, thinning out.
    streak = [[0.0] * SIZE for _ in range(SIZE)]
    for _ in range(int(30 * rust)):
        x0, y0 = rng.randrange(SIZE), rng.randrange(SIZE)
        length, strength = rng.randint(10, 46), rng.uniform(0.35, 0.9)
        width = rng.choice((1, 1, 2))
        for k in range(length):
            y = (y0 + k) % SIZE
            wobble = int(round(math.sin(k * 0.3 + x0) * 0.6))
            for w in range(width):
                x = (x0 + wobble + w) % SIZE
                streak[y][x] = max(streak[y][x], strength * (1 - k / length) ** 0.7)
    rows = []
    for py in range(SIZE):
        row = bytearray([0])
        for px in range(SIZE):
            x, y = px / SIZE, py / SIZE
            c = mix(colour, tuple(v * 1.18 for v in colour), smooth(0.35, 0.75, fbm(fade, x, y)))
            c = mix(c, DUST, 0.45 * smooth(0.4, 0.85, fbm(dust, x, y)))
            ch = fbm(chips, x, y)
            lag = (1 - rust) * 0.07
            c = mix(c, PRIMER, smooth(0.68 + lag, 0.71 + lag, ch))
            c = mix(c, RUST, smooth(0.73 + lag, 0.76 + lag, ch))
            b = fbm(blotch, x, y)
            c = mix(c, RUST, 0.8 * smooth(0.67 + lag, 0.72 + lag, b))
            c = mix(c, RUST_DARK, 0.7 * smooth(0.73 + lag, 0.8 + lag, b))
            c = mix(c, RUST, streak[py][px] * 0.8)
            grain = 1.0 + (rng.random() - 0.5) * 0.08
            row += bytes(max(0, min(255, int(v * grain * 255))) for v in c)
        rows.append(bytes(row))
    return rows


def write_png(path, rows):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    header = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
                + chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) + chunk(b"IEND", b""))


def main():
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")
    for i, (name, (colour, rust)) in enumerate(PAINTS.items()):
        path = os.path.normpath(os.path.join(out, "car_paint_%s.png" % name))
        write_png(path, paint_texture(colour, rust, 101 + i * 37))
        print("wrote", path)


main()
