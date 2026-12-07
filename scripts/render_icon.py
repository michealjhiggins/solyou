#!/usr/bin/env python3
"""Build Solyou's app icon from the S logo.

Canonical artwork (replace this file, then re-run this script):

    Artwork/s-logo-1024.png

That file is Micheal's full-square 1024 mark: orange-to-yellow S on black.
This script does not redraw it. It copies it into the asset catalog and
splits it into Icon Composer layers:

    Solyou/AppIcon.icon/Assets/background-black.png   background layer
    Solyou/AppIcon.icon/Assets/s-mark.png             foreground S (exact pixels, black knocked out)
    Solyou/AppIcon.icon/Assets/s-mark-tinted.png      same shape in white, for the tinted appearance

Icon Composer (icon.json) turns specular highlights and Liquid Glass on for
the S group. Those effects are applied by iOS at runtime; they are not baked
into the PNG.

The asset-catalog fallback for older systems is a byte copy of the source:

    Solyou/Assets.xcassets/AppIcon.appiconset/AppIcon.png

Default and dark both use that file, because the logo is already a black-background
mark. The tinted slot is a grayscale template derived from the same pixels.
"""

from __future__ import annotations

import json
import shutil
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Artwork" / "s-logo-1024.png"
ICON = ROOT / "Solyou" / "AppIcon.icon"
ICON_ASSETS = ICON / "Assets"
CATALOG = ROOT / "Solyou" / "Assets.xcassets" / "AppIcon.appiconset"
LAUNCH = ROOT / "Solyou" / "Assets.xcassets" / "LaunchMark.imageset"
RENDERS = ROOT / "docs" / "icon-renders"

PNG_SIG = b"\x89PNG\r\n\x1a\n"
SIZE = 1024


def paeth(left: int, up: int, up_left: int) -> int:
    estimate = left + up - up_left
    distance_left = abs(estimate - left)
    distance_up = abs(estimate - up)
    distance_up_left = abs(estimate - up_left)
    if distance_left <= distance_up and distance_left <= distance_up_left:
        return left
    if distance_up <= distance_up_left:
        return up
    return up_left


def read_png(path: Path) -> tuple[int, int, int, list[bytes]]:
    data = path.read_bytes()
    if data[:8] != PNG_SIG:
        raise SystemExit(f"{path} is not a PNG")
    position = 8
    width = height = color_type = None
    compressed = bytearray()
    while position < len(data):
        length = struct.unpack(">I", data[position : position + 4])[0]
        tag = data[position + 4 : position + 8]
        chunk = data[position + 8 : position + 8 + length]
        position += 12 + length
        if tag == b"IHDR":
            width, height, bit_depth, color_type, _, _, interlace = struct.unpack(">IIBBBBB", chunk)
            if bit_depth != 8 or interlace != 0 or color_type not in (2, 6):
                raise SystemExit(f"{path} must be 8-bit RGB or RGBA, not interlaced")
        elif tag == b"IDAT":
            compressed += chunk
        elif tag == b"IEND":
            break
    if width is None or height is None or color_type is None:
        raise SystemExit(f"{path} is missing IHDR")
    raw = zlib.decompress(bytes(compressed))
    channels = 4 if color_type == 6 else 3
    stride = width * channels
    rows: list[bytes] = []
    cursor = 0
    previous = bytearray(stride)
    for _ in range(height):
        filter_type = raw[cursor]
        cursor += 1
        scanline = raw[cursor : cursor + stride]
        cursor += stride
        reconstructed = bytearray(stride)
        for index, value in enumerate(scanline):
            left = reconstructed[index - channels] if index >= channels else 0
            up = previous[index]
            up_left = previous[index - channels] if index >= channels else 0
            if filter_type == 0:
                reconstructed[index] = value
            elif filter_type == 1:
                reconstructed[index] = (value + left) & 255
            elif filter_type == 2:
                reconstructed[index] = (value + up) & 255
            elif filter_type == 3:
                reconstructed[index] = (value + ((left + up) // 2)) & 255
            elif filter_type == 4:
                reconstructed[index] = (value + paeth(left, up, up_left)) & 255
            else:
                raise SystemExit(f"unsupported PNG filter {filter_type}")
        previous = reconstructed
        rows.append(bytes(reconstructed))
    return width, height, color_type, rows


def chunk(tag: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def write_png(path: Path, width: int, height: int, rows: list[bytes], color_type: int) -> None:
    channels = 4 if color_type == 6 else 3
    raw = bytearray()
    for row in rows:
        if len(row) != width * channels:
            raise SystemExit("row length does not match the image")
        raw.append(0)
        raw.extend(row)
    png = PNG_SIG
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, color_type, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def rgb_at(rows: list[bytes], color_type: int, x: int, y: int) -> tuple[int, int, int]:
    channels = 4 if color_type == 6 else 3
    index = x * channels
    row = rows[y]
    return row[index], row[index + 1], row[index + 2]


def extract_layers(
    rows: list[bytes], color_type: int
) -> tuple[list[bytes], list[bytes], list[bytes]]:
    """Split the logo into an exact S (black removed) and a white tinted template."""
    mark = [bytearray(SIZE * 4) for _ in range(SIZE)]
    tinted = [bytearray(SIZE * 4) for _ in range(SIZE)]
    background = [bytes([0, 0, 0]) * SIZE for _ in range(SIZE)]
    for y in range(SIZE):
        mark_row = mark[y]
        tinted_row = tinted[y]
        for x in range(SIZE):
            red, green, blue = rgb_at(rows, color_type, x, y)
            offset = x * 4
            if red == 0 and green == 0 and blue == 0:
                continue
            mark_row[offset : offset + 4] = bytes((red, green, blue, 255))
            coverage = max(red, green, blue)
            tinted_row[offset : offset + 4] = bytes((255, 255, 255, coverage))
    return [bytes(row) for row in mark], [bytes(row) for row in tinted], background


def composite_on_black(rgba_rows: list[bytes]) -> list[bytes]:
    rgb_rows: list[bytes] = []
    for row in rgba_rows:
        out = bytearray(SIZE * 3)
        for x in range(SIZE):
            red, green, blue, alpha = row[x * 4 : x * 4 + 4]
            out[x * 3 : x * 3 + 3] = bytes(
                (
                    (red * alpha + 127) // 255,
                    (green * alpha + 127) // 255,
                    (blue * alpha + 127) // 255,
                )
            )
        rgb_rows.append(bytes(out))
    return rgb_rows


def max_diff(left: list[bytes], right: list[bytes]) -> int:
    worst = 0
    for left_row, right_row in zip(left, right):
        for a, b in zip(left_row, right_row):
            worst = max(worst, abs(a - b))
    return worst


def box_down(rows: list[bytes], channels: int, source: int, target: int) -> list[bytes]:
    if source % target != 0:
        raise SystemExit("launch mark scale must divide evenly")
    step = source // target
    area = step * step
    out: list[bytes] = []
    for y in range(target):
        row = bytearray(target * channels)
        for x in range(target):
            totals = [0] * channels
            for dy in range(step):
                source_row = rows[y * step + dy]
                start = x * step * channels
                for dx in range(step):
                    pixel = source_row[start + dx * channels : start + (dx + 1) * channels]
                    for channel, value in enumerate(pixel):
                        totals[channel] += value
            for channel, total in enumerate(totals):
                row[x * channels + channel] = (total + area // 2) // area
        out.append(bytes(row))
    return out


def crop_rgba(rows: list[bytes], padding: int) -> tuple[list[bytes], int, int]:
    min_x, min_y, max_x, max_y = SIZE, SIZE, 0, 0
    found = False
    for y, row in enumerate(rows):
        for x in range(SIZE):
            if row[x * 4 + 3] == 0:
                continue
            found = True
            min_x = min(min_x, x)
            min_y = min(min_y, y)
            max_x = max(max_x, x)
            max_y = max(max_y, y)
    if not found:
        raise SystemExit("the S mark is empty")
    min_x = max(0, min_x - padding)
    min_y = max(0, min_y - padding)
    max_x = min(SIZE - 1, max_x + padding)
    max_y = min(SIZE - 1, max_y + padding)
    width = max_x - min_x + 1
    height = max_y - min_y + 1
    cropped = []
    for y in range(min_y, max_y + 1):
        start = min_x * 4
        cropped.append(rows[y][start : start + width * 4])
    return cropped, width, height


def fit_rgba(rows: list[bytes], width: int, height: int, longest: int) -> tuple[list[bytes], int, int]:
    scale = longest / max(width, height)
    target_w = max(1, int(round(width * scale)))
    target_h = max(1, int(round(height * scale)))
    out = [bytearray(target_w * 4) for _ in range(target_h)]
    for y in range(target_h):
        source_y = min(height - 1, int(y / scale))
        source_row = rows[source_y]
        dest = out[y]
        for x in range(target_w):
            source_x = min(width - 1, int(x / scale))
            dest[x * 4 : x * 4 + 4] = source_row[source_x * 4 : source_x * 4 + 4]
    return [bytes(row) for row in out], target_w, target_h


def rounded_coverage(x: float, y: float, size: float, radius: float) -> float:
    samples = 0
    covered = 0
    for sy in range(4):
        for sx in range(4):
            samples += 1
            px = x + (sx + 0.5) / 4
            py = y + (sy + 0.5) / 4
            inner_left = radius
            inner_right = size - radius
            inner_top = radius
            inner_bottom = size - radius
            if inner_left <= px <= inner_right or inner_top <= py <= inner_bottom:
                if 0 <= px <= size and 0 <= py <= size:
                    covered += 1
                continue
            corner_x = inner_left if px < inner_left else inner_right
            corner_y = inner_top if py < inner_top else inner_bottom
            if (px - corner_x) ** 2 + (py - corner_y) ** 2 <= radius * radius:
                covered += 1
    return covered / samples


def icon_mask() -> list[bytes]:
    radius = SIZE * 0.2237
    return [
        bytes(int(rounded_coverage(x, y, SIZE, radius) * 255 + 0.5) for x in range(SIZE))
        for y in range(SIZE)
    ]


def home_preview(
    icon_rows: list[bytes],
    channels: int,
    surround: tuple[int, int, int],
    mask: list[bytes],
) -> list[bytes]:
    canvas = 1200
    origin = (canvas - SIZE) // 2
    preview = [bytearray(canvas * 3) for _ in range(canvas)]
    for row in preview:
        for x in range(canvas):
            row[x * 3 : x * 3 + 3] = bytes(surround)
    for y in range(SIZE):
        source = icon_rows[y]
        coverage_row = mask[y]
        dest = preview[y + origin]
        for x in range(SIZE):
            coverage = coverage_row[x] / 255
            if coverage <= 0:
                continue
            if channels == 4:
                red, green, blue = source[x * 4], source[x * 4 + 1], source[x * 4 + 2]
            else:
                red, green, blue = source[x * 3], source[x * 3 + 1], source[x * 3 + 2]
            start = (x + origin) * 3
            dest[start : start + 3] = bytes(
                int(channel * coverage + surround[index] * (1 - coverage) + 0.5)
                for index, channel in enumerate((red, green, blue))
            )
    return [bytes(row) for row in preview]


def tint_rows(mark: list[bytes], tint: tuple[int, int, int]) -> list[bytes]:
    """Example of a Home Screen tint. Not shipped; the catalog stores the white template."""
    rows: list[bytes] = []
    for row in mark:
        out = bytearray(SIZE * 3)
        for x in range(SIZE):
            alpha = row[x * 4 + 3]
            out[x * 3 : x * 3 + 3] = bytes((channel * alpha + 127) // 255 for channel in tint)
        rows.append(bytes(out))
    return rows


def write_icon_document() -> None:
    document = {
        "fill-specializations": [
            {"value": {"solid": "extended-srgb:0.00000,0.00000,0.00000,1.00000"}},
            {
                "appearance": "dark",
                "value": {"solid": "extended-srgb:0.00000,0.00000,0.00000,1.00000"},
            },
        ],
        "groups": [
            {
                "name": "Background",
                "hidden-specializations": [
                    {"value": False},
                    {"appearance": "dark", "value": False},
                    {"appearance": "tinted", "value": True},
                ],
                "layers": [
                    {
                        "name": "Black",
                        "glass": False,
                        "image-name-specializations": [
                            {"value": "background-black.png"},
                            {"appearance": "dark", "value": "background-black.png"},
                        ],
                    }
                ],
                "specular": False,
                "translucency": {"enabled": False, "value": 0},
            },
            {
                "name": "S",
                "layers": [
                    {
                        "name": "S",
                        "glass": True,
                        "image-name-specializations": [
                            {"value": "s-mark.png"},
                            {"appearance": "dark", "value": "s-mark.png"},
                            {"appearance": "tinted", "value": "s-mark-tinted.png"},
                        ],
                    }
                ],
                "lighting": "individual",
                "shadow": {"kind": "layer-color", "opacity": 0.45},
                "specular": True,
                "translucency": {"enabled": True, "value": 0.08},
            },
        ],
        "supported-platforms": {"squares": ["iOS"]},
    }
    ICON.mkdir(parents=True, exist_ok=True)
    (ICON / "icon.json").write_text(json.dumps(document, indent=2) + "\n")


def write_catalog() -> None:
    catalog = {
        "images": [
            {
                "filename": "AppIcon.png",
                "idiom": "universal",
                "platform": "ios",
                "size": "1024x1024",
            },
            {
                "appearances": [{"appearance": "luminosity", "value": "dark"}],
                "filename": "AppIcon.png",
                "idiom": "universal",
                "platform": "ios",
                "size": "1024x1024",
            },
            {
                "appearances": [{"appearance": "luminosity", "value": "tinted"}],
                "filename": "AppIcon-Tinted.png",
                "idiom": "universal",
                "platform": "ios",
                "size": "1024x1024",
            },
        ],
        "info": {"author": "xcode", "version": 1},
    }
    (CATALOG / "Contents.json").write_text(json.dumps(catalog, indent=2) + "\n")


def write_launch_imageset() -> None:
    imageset = {
        "images": [
            {"filename": "LaunchMark.png", "idiom": "universal", "scale": "1x"},
            {"filename": "LaunchMark@2x.png", "idiom": "universal", "scale": "2x"},
            {"filename": "LaunchMark@3x.png", "idiom": "universal", "scale": "3x"},
        ],
        "info": {"author": "xcode", "version": 1},
    }
    (LAUNCH / "Contents.json").write_text(json.dumps(imageset, indent=2) + "\n")


def main() -> None:
    if not SOURCE.exists():
        raise SystemExit(f"Missing {SOURCE}. Place the 1024 S logo there and run this script again.")
    width, height, color_type, rows = read_png(SOURCE)
    if (width, height) != (SIZE, SIZE):
        raise SystemExit(f"{SOURCE} must be {SIZE}x{SIZE}, got {width}x{height}")

    mark, tinted, background = extract_layers(rows, color_type)
    source_rgb = _rgb_rows(rows, color_type)
    difference = max_diff(composite_on_black(mark), source_rgb)
    if difference != 0:
        raise SystemExit(f"S extract does not reproduce the source on black (max channel delta {difference})")

    ICON_ASSETS.mkdir(parents=True, exist_ok=True)
    write_png(ICON_ASSETS / "background-black.png", SIZE, SIZE, background, 2)
    write_png(ICON_ASSETS / "s-mark.png", SIZE, SIZE, mark, 6)
    write_png(ICON_ASSETS / "s-mark-tinted.png", SIZE, SIZE, tinted, 6)
    write_icon_document()

    CATALOG.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(SOURCE, CATALOG / "AppIcon.png")
    write_png(CATALOG / "AppIcon-Tinted.png", SIZE, SIZE, composite_on_black(tinted), 2)
    write_catalog()

    cropped, crop_w, crop_h = crop_rgba(mark, padding=36)
    for scale, filename in ((1, "LaunchMark.png"), (2, "LaunchMark@2x.png"), (3, "LaunchMark@3x.png")):
        fitted, fit_w, fit_h = fit_rgba(cropped, crop_w, crop_h, longest=160 * scale)
        write_png(LAUNCH / filename, fit_w, fit_h, fitted, 6)
    write_launch_imageset()

    RENDERS.mkdir(parents=True, exist_ok=True)
    surround = (44, 44, 46)
    tinted_on_black = composite_on_black(tinted)
    mask = icon_mask()
    write_png(RENDERS / "default.png", SIZE, SIZE, source_rgb, 2)
    write_png(RENDERS / "dark.png", SIZE, SIZE, source_rgb, 2)
    write_png(RENDERS / "tinted.png", SIZE, SIZE, tinted_on_black, 2)
    write_png(RENDERS / "default-home.png", 1200, 1200, home_preview(source_rgb, 3, surround, mask), 2)
    write_png(RENDERS / "dark-home.png", 1200, 1200, home_preview(source_rgb, 3, surround, mask), 2)
    write_png(RENDERS / "tinted-home.png", 1200, 1200, home_preview(tinted_on_black, 3, surround, mask), 2)
    blue = tint_rows(tinted, (10, 132, 255))
    write_png(RENDERS / "tinted-blue-example.png", 1200, 1200, home_preview(blue, 3, surround, mask), 2)
    write_png(RENDERS / "layer-s.png", SIZE, SIZE, composite_on_black(mark), 2)
    write_png(RENDERS / "layer-background.png", SIZE, SIZE, background, 2)
    print("icon layers match the source on black")
    print(ICON / "icon.json")
    print(CATALOG / "AppIcon.png")
    print(LAUNCH / "LaunchMark.png")


def _rgb_rows(rows: list[bytes], color_type: int) -> list[bytes]:
    if color_type == 2:
        return rows
    rgb_rows = []
    for row in rows:
        out = bytearray(SIZE * 3)
        for x in range(SIZE):
            out[x * 3 : x * 3 + 3] = row[x * 4 : x * 4 + 3]
        rgb_rows.append(bytes(out))
    return rgb_rows


if __name__ == "__main__":
    main()
