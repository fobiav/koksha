"""Takes the emoji out of the fonts of `assets/fonts`: with them there the heart and a few more come out
black and white, since the letters' own font is always asked first. Run after a font is updated.

Needs fontTools: pip install fonttools
"""

from pathlib import Path

from fontTools.ttLib import TTFont

EMOJI = {0x203C, 0x2049, 0x23CF, 0x24C2, 0x25B6, 0x25C0, 0x2600, 0x2665, 0x26A0, 0x2764, 0x2B06, 0x2B1C}

for path in sorted((Path(__file__).parent.parent / "assets/fonts").glob("*.ttf")):
    # The font of a game console keeps its own signs.
    if path.stem in ("NotoColorEmoji", "KokshaIcons", "PressStart2P"):
        continue
    font = TTFont(path, recalcTimestamp=False)
    taken = EMOJI & set(font.getBestCmap())
    if not taken:
        continue
    for table in font["cmap"].tables:
        for code in taken & set(table.cmap):
            del table.cmap[code]
    font.save(path)
    print(path.name, *map(chr, sorted(taken)))
