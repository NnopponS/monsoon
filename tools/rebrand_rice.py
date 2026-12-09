#!/usr/bin/env python3
"""Apply the rice-cargo canon rebrand without renaming save-compatible IDs."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
TEXT_SUFFIXES = {".gd", ".md", ".txt", ".csv", ".jsonl", ".json", ".svg", ".cjs", ".py", ".yml"}
INCLUDE_ROOTS = ["src", "tests", "docs", "tools/MONSOON_REDESIGN_FINAL", "assets/comic"]

# Ordered longest-first so compound phrases do not half-replace shorter ones.
REPLACEMENTS = [
    ("three baskets of ice", "three sacks of rice"),
    ("Three baskets of ice", "Three sacks of rice"),
    ("baskets of ice", "sacks of rice"),
    ("Baskets of ice", "Sacks of rice"),
    ("ice baskets", "rice sacks"),
    ("Ice baskets", "Rice sacks"),
    ("The last ice boat", "The last rice boat"),
    ("the last ice boat", "the last rice boat"),
    ("ice boat", "rice boat"),
    ("Ice boat", "Rice boat"),
    ("Ice-boat ledger", "Rice-boat ledger"),
    ("ice-boat ledger", "rice-boat ledger"),
    ("ice ledger", "rice ledger"),
    ("Ice ledger", "Rice ledger"),
    ("Mali’s ice ledger", "Mali’s rice ledger"),
    ("ice receipt", "rice receipt"),
    ("Ice receipt", "Rice receipt"),
    ("ICE RECEIPT", "RICE RECEIPT"),
    ("stamped ice receipt", "stamped rice receipt"),
    ("Stamped ice receipt", "Stamped rice receipt"),
    ("No ice reached", "No rice reached"),
    ("no ice reached", "no rice reached"),
    ("took the ice", "took the rice"),
    ("took in the ice", "took in the rice"),
    ("release the ice", "release the rice sacks"),
    ("Ice chute", "Rice chute"),
    ("ice chute", "rice chute"),
    ("Ice House", "Rice Storehouse"),
    ("Cool the coil, turn the wheel, release the rice sacks.", "Vent the storehouse, turn the grain wheel, release the rice sacks."),
    ("Cooling coil", "Ventilation fan"),
    ("น้ำแข็งสามเข่ง", "ข้าวสารสามกระสอบ"),
    ("ข้าวสามกระสอบ", "ข้าวสารสามกระสอบ"),
    ("เข่งน้ำแข็ง", "กระสอบข้าว"),
    ("เรือขนน้ำแข็ง", "เรือขนข้าว"),
    ("ใบส่งน้ำแข็ง", "ใบส่งข้าว"),
    ("เรือน้ำแข็ง", "เรือขนข้าว"),
    ("บัญชีน้ำแข็ง", "บัญชีข้าว"),
    ("ใบรับน้ำแข็ง", "ใบรับข้าว"),
    ("โรงน้ำแข็ง", "โรงเก็บข้าว"),
    ("รางน้ำแข็ง", "รางข้าว"),
    ("ปล่อยน้ำแข็ง", "ปล่อยข้าว"),
    ("คอยล์เย็น", "พัดลมระบาย"),
    ("ไม่มีน้ำแข็ง", "ไม่มีข้าว"),
    ("รับน้ำแข็ง", "รับข้าว"),
    ("เปิดคอยล์ หมุนวาล์ว แล้วปล่อยข้าว", "เปิดพัดลมระบาย หมุนวาล์ว แล้วปล่อยข้าว"),
    ("Rrrice", "Rice"),
    ("rrice", "rice"),
    ("Rrice", "Rice"),
]

# Save-compatible technical identifiers intentionally remain unchanged:
# icehouse and ice_receipt. They are migration keys, not player-facing canon.

def files():
    for root in INCLUDE_ROOTS:
        base = ROOT / root
        if not base.exists():
            continue
        for path in base.rglob("*"):
            if path.is_file() and path.suffix in TEXT_SUFFIXES and "__pycache__" not in path.parts:
                yield path

def main():
    changed = []
    total = 0
    for path in files():
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        original = text
        count = 0
        for old, new in REPLACEMENTS:
            hits = text.count(old)
            if hits:
                text = text.replace(old, new)
                count += hits
        if text != original:
            path.write_text(text, encoding="utf-8", newline="")
            changed.append((path.relative_to(ROOT).as_posix(), count))
            total += count
    print(f"rice rebrand: {total} replacements in {len(changed)} files")
    for name, count in changed:
        print(f"{count:4d} {name}")
    return 0

if __name__ == "__main__":
    sys.exit(main())
