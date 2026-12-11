"""Crop the exam body figure and write its tap zones.

The figure is PixelLab art (docs/art.md). This script crops it to
app/assets/images/exam/body.png and writes app/lib/ui/widgets/body_zones.dart,
one letter per art pixel naming the part it belongs to, so a tap on the
picture lands on the exact part under the finger.

    python3 tool/exam/body_zones.py
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = Path(__file__).with_name("body_source.png")
CROP = (16, 10, 64, 118)  # left, top, right, bottom in the source

# Letters for each part, in the order of the BodyZone enum.
LETTERS = {"head": "h", "neck": "n", "lungs": "l", "heart": "c",
           "abdomen": "a", "limbs": "m"}


def zone(x: int, y: int) -> str | None:
    """The part a source pixel belongs to, or None (the shorts)."""
    if y <= 26:
        return "head"
    if y <= 32:
        return "neck" if 32 <= x <= 47 else None
    if x <= 29 or x >= 50:
        return "limbs"
    if y <= 47:
        # The heart sits on the patient's left, the viewer's right.
        return "heart" if 40 <= x <= 47 and 37 <= y <= 46 else "lungs"
    if y <= 60:
        return "abdomen"
    if y >= 78:
        return "limbs"
    return None


def main() -> None:
    src = Image.open(SOURCE).convert("RGBA")
    src.crop(CROP).save(ROOT / "app/assets/images/exam/body.png")
    rows = []
    for y in range(CROP[1], CROP[3]):
        row = ""
        for x in range(CROP[0], CROP[2]):
            name = zone(x, y) if src.getpixel((x, y))[3] >= 128 else None
            row += LETTERS[name] if name else "."
        rows.append(row)
    lines = "\n".join(f"  '{row}'," for row in rows)
    width, height = CROP[2] - CROP[0], CROP[3] - CROP[1]
    (ROOT / "app/lib/ui/widgets/body_zones.dart").write_text(f"""\
// Written by tool/exam/body_zones.py from the PixelLab figure; do not edit.

/// The exam figure's size in art pixels.
const int bodyArtWidth = {width};
const int bodyArtHeight = {height};

/// One row per art pixel row of `assets/images/exam/body.png`, one letter
/// per pixel: {", ".join(f"{v} {k}" for k, v in LETTERS.items())}, `.` none.
const List<String> bodyZoneRows = [
{lines}
];
""")


if __name__ == "__main__":
    main()
