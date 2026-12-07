#!/usr/bin/env python3
"""Draw the Solyou app icon: a gold-orange sun on matte black, 1024 square."""

import math
import struct
import zlib
from pathlib import Path

SIZE = 1024
CENTER = (SIZE - 1) / 2


def smooth(edge0: float, edge1: float, value: float) -> float:
    span = edge1 - edge0
    if span == 0:
        return 0
    t = min(1.0, max(0.0, (value - edge0) / span))
    return t * t * (3 - 2 * t)


def mix(a: tuple[float, float, float], b: tuple[float, float, float], t: float) -> tuple[float, float, float]:
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def color_at(x: int, y: int) -> tuple[int, int, int]:
    dx = x - CENTER
    dy = y - CENTER
    radius = math.hypot(dx, dy) / CENTER
    white = (1.0, 0.97, 0.90)
    gold = (0.98, 0.82, 0.46)
    amber = (0.93, 0.52, 0.16)
    black = (0.0, 0.0, 0.0)
    if radius < 0.16:
        rgb = mix(white, gold, smooth(0.0, 0.16, radius))
    elif radius < 0.30:
        rgb = mix(gold, amber, smooth(0.16, 0.30, radius))
    else:
        glow = math.exp(-((radius - 0.22) ** 2) / 0.045)
        corona = math.exp(-((radius - 0.48) ** 2) / 0.02) * 0.22
        rgb = mix(black, amber, min(1.0, glow * 0.95 + corona))
    core = math.exp(-(radius ** 2) / 0.012)
    rgb = mix(rgb, white, core * 0.55)
    return tuple(max(0, min(255, int(channel * 255 + 0.5))) for channel in rgb)


def chunk(tag: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def main() -> None:
    rows = bytearray()
    for y in range(SIZE):
        rows.append(0)
        for x in range(SIZE):
            rows.extend(color_at(x, y))
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(rows), 9))
    png += chunk(b"IEND", b"")
    destination = Path(__file__).resolve().parents[1] / "Solyou" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"
    destination.write_bytes(png)
    print(destination, len(png))


if __name__ == "__main__":
    main()
