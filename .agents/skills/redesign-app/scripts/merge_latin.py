#!/usr/bin/env python3
"""merge_latin.py <arabic-font> <latin.ttf> <out.ttf>

Adds the Latin letters, digits and signs an Arabic font lacks. The test
renderer has no system fallback, so English shows as boxes in previews; a
phone picks the missing letters from its own fonts. For previews only: put the
result in test/preview/fonts under the original file's name, never in assets.
Needs: pip install fonttools
"""
import sys

from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont, newTable

source, latin_path, out = sys.argv[1:4]
font, latin = TTFont(source), TTFont(latin_path)
order, known = font.getGlyphOrder(), font.getBestCmap()
shapes, latin_shapes, latin_map = (
    font.getGlyphSet(),
    latin.getGlyphSet(),
    latin.getBestCmap(),
)
scale = font["head"].unitsPerEm / latin["head"].unitsPerEm

glyphs, added = {}, {}
for name in order:
    pen = TTGlyphPen(None)
    outline = DecomposingRecordingPen(shapes)
    shapes[name].draw(outline)
    cubic = "glyf" not in font
    outline.replay(Cu2QuPen(pen, 1.0, reverse_direction=True) if cubic else pen)
    glyphs[name] = pen.glyph()
for code in range(0x21, 0x7F):
    if code in known or code not in latin_map:
        continue
    name, pen = f"latin{code}", TTGlyphPen(None)
    outline = DecomposingRecordingPen(latin_shapes)
    latin_shapes[latin_map[code]].draw(outline)
    outline.replay(TransformPen(pen, (scale, 0, 0, scale, 0, 0)))
    glyphs[name] = pen.glyph()
    order.append(name)
    font["hmtx"][name] = (round(latin["hmtx"][latin_map[code]][0] * scale), 0)
    added[code] = name

for table in ("CFF ", "CFF2", "VORG"):
    if table in font:
        del font[table]
font.setGlyphOrder(order)
glyf = newTable("glyf")
glyf.glyphs, glyf.glyphOrder = glyphs, order
font["glyf"], font["loca"] = glyf, newTable("loca")
maxp = font["maxp"]
maxp.tableVersion, maxp.numGlyphs = 0x00010000, len(order)
for field in (
    "maxZones maxTwilightPoints maxStorage maxFunctionDefs maxInstructionDefs "
    "maxStackElements maxSizeOfInstructions maxComponentElements maxPoints "
    "maxContours maxCompositePoints maxCompositeContours maxComponentDepth"
).split():
    setattr(maxp, field, 1 if field == "maxZones" else 0)
for table in font["cmap"].tables:
    if table.isUnicode():
        table.cmap.update(added)
font["post"].formatType = 3.0
font.sfntVersion = "\x00\x01\x00\x00"
for name in order:
    glyphs[name].recalcBounds(glyf)
    font["hmtx"][name] = (font["hmtx"][name][0], getattr(glyphs[name], "xMin", 0) or 0)
font.save(out)
print(f"{out}: {len(added)} characters added")
