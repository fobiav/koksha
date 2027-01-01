#!/usr/bin/env python3
"""Makes assets/fonts/KokshaIcons.ttf: the icons that Lucide does not have, drawn on its grid
(24 x 24, lines 2 wide). Needs `fonttools`. Run: python3 tool/icon_font.py"""

import math
import pathlib

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

UNIT = 1000 / 24


def rounded(pen, low, high, radius, hole):
    """A square from `low` to `high` with round corners; a circle if they meet."""
    points = []
    steps = 16
    for cx, cy, start in (
        (high - radius, high - radius, 0),
        (low + radius, high - radius, 90),
        (low + radius, low + radius, 180),
        (high - radius, low + radius, 270),
    ):
        for i in range(steps + 1):
            a = math.radians(start + 90 * i / steps)
            points.append((round((cx + radius * math.cos(a)) * UNIT), round((cy + radius * math.sin(a)) * UNIT)))
    # Filled outlines go clockwise, holes the other way.
    points = list(dict.fromkeys(points if hole else reversed(points)))
    pen.moveTo(points[0])
    for p in points[1:]:
        pen.lineTo(p)
    pen.closePath()


def video_note():
    pen = TTGlyphPen(None)
    rounded(pen, 2, 22, 6, False)
    rounded(pen, 4, 20, 4, True)
    rounded(pen, 7, 17, 5, False)
    rounded(pen, 9, 15, 3, True)
    return pen.glyph()


GLYPHS = {"video_note": (0xE000, video_note())}

font = FontBuilder(1000, isTTF=True)
font.setupGlyphOrder([".notdef", *GLYPHS])
font.setupCharacterMap({code: name for name, (code, _) in GLYPHS.items()})
font.setupGlyf({".notdef": TTGlyphPen(None).glyph(), **{name: g for name, (_, g) in GLYPHS.items()}})
font.setupHorizontalMetrics({name: (1000, 0) for name in [".notdef", *GLYPHS]})
font.setupHorizontalHeader(ascent=1000, descent=0)
font.setupNameTable({"familyName": "KokshaIcons", "styleName": "Regular"})
font.setupOS2(sTypoAscender=1000, sTypoDescender=0, usWinAscent=1000, usWinDescent=0)
font.setupPost()
font.font["head"].created = font.font["head"].modified = 0
font.save(pathlib.Path(__file__).parent.parent / "assets/fonts/KokshaIcons.ttf")
