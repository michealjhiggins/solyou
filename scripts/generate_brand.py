#!/usr/bin/env python3
"""Rewrite Brand.swift from Brand.xcconfig so names live in one file."""

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / "Brand.xcconfig"
OUTPUT = ROOT / "SolyouCore" / "Sources" / "SolyouCore" / "Brand.swift"

KEYS = [
    ("displayName", "SOLYOU_DISPLAY_NAME"),
    ("tagline", "SOLYOU_TAGLINE"),
    ("company", "SOLYOU_COMPANY"),
    ("maker", "SOLYOU_MAKER"),
    ("region", "SOLYOU_REGION"),
    ("bundleID", "SOLYOU_BUNDLE_ID"),
    ("appGroupID", "SOLYOU_APP_GROUP"),
    ("urlScheme", "SOLYOU_URL_SCHEME"),
    ("notificationUsage", "SOLYOU_NOTIFICATION_USAGE"),
]


def parse(text: str) -> dict[str, str]:
    values: dict[str, str] = {}
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("//") or line.startswith("#") or line.startswith("INFOPLIST"):
            continue
        if "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip()
    return values


def swift_string(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"')


def main() -> None:
    values = parse(CONFIG.read_text())
    missing = [key for _, key in KEYS if key not in values]
    if missing:
        raise SystemExit(f"Brand.xcconfig is missing {', '.join(missing)}")
    lines = [
        "import Foundation",
        "",
        "/// Generated from Brand.xcconfig. Edit that file, then run scripts/generate_brand.py.",
        "public enum Brand {",
    ]
    for property, key in KEYS:
        lines.append(f'    public static let {property} = "{swift_string(values[key])}"')
    lines.append("}")
    lines.append("")
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text("\n".join(lines))
    print(OUTPUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
