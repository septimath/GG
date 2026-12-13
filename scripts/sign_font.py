"""One offline glyph sheet for street names, house plates and shop lettering."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json


def bake(out):
    glyphs = (" АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
              "абвгдеёжзийклмнопрстуфхцчшщъыьэюя"
              "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
              "0123456789№.,∙·:/–—+-()«»&!'")
    atlas = Image.new("L", (1024, 1024))
    pen = ImageDraw.Draw(atlas)
    font = ImageFont.truetype(str(Path(__file__).resolve().parents[1] /
                                  "game/ui/golos/GolosText.ttf"), 64)
    font.set_variation_by_axes([700])
    x = y = 0
    data = {}
    for c in glyphs:
        left, _, right, _ = pen.textbbox((0, 0), c, font=font, anchor="ls")
        width = right - left + 8
        if x + width > atlas.width:
            x, y = 0, y + 84
        assert y + 84 <= atlas.height, c
        pen.text((x + 4 - left, y + 60), c, font=font, fill=255, anchor="ls")
        data[c] = [x, y, width, left - 4, round(font.getlength(c), 2)]
        x += width
    atlas.save(out / "lettering.bin", format="PNG", optimize=True)
    (out / "lettering.json").write_text(json.dumps(data, separators=(",", ":"),
                                                  ensure_ascii=False), encoding="utf-8")
