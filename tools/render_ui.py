"""Renders the match-UI textures (same specs as the Figma kit "What Am I? - Match UI").
Figma's Starter plan caps MCP exports (and its exports baked in the kit background), so every piece
is drawn here from the same numbers.  Run:  python tools/render_ui.py   -> assets/ui/*.png"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont

SS = 4  # supersampling
OUT = Path(__file__).resolve().parent.parent / "assets" / "ui"
INK = (0x1A, 0x22, 0x38)


def hx(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rr(size, box, r):
    """Mask of a rounded rect; box and r are in 1x units."""
    m = Image.new("L", size, 0)
    x0, y0, x1, y1 = (v * SS for v in box)
    ImageDraw.Draw(m).rounded_rectangle((x0, y0, x1 - 1, y1 - 1), max(r, 0) * SS, fill=255)
    return m


def vgrad(size, top, bottom, a0=255, a1=255, y0=0, y1=None):
    w, h = size
    y1 = h if y1 is None else y1
    g = Image.new("RGBA", size)
    px = g.load()
    for y in range(h):
        t = min(max((y - y0) / max(y1 - y0, 1), 0), 1)
        c = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (round(a0 + (a1 - a0) * t),)
        for x in range(w):
            px[x, y] = c
    return g


def paint(base, mask, fill):
    """fill: RGBA image or (r,g,b[,a]) colour, drawn through mask."""
    if not isinstance(fill, Image.Image):
        fill = Image.new("RGBA", base.size, fill if len(fill) == 4 else fill + (255,))
    a = ImageChops.multiply(fill.getchannel("A"), mask)
    fill = fill.copy()
    fill.putalpha(a)
    base.alpha_composite(fill)


def shifted(mask, dy):
    m = Image.new("L", mask.size, 0)
    m.paste(mask, (0, dy * SS))
    return m


def body(img, box, r, top, bottom, stroke, rim=None, shade=None):
    size = img.size
    m = rr(size, box, r)
    paint(img, m, vgrad(size, top, bottom, y0=box[1] * SS, y1=box[3] * SS))
    if rim:  # white inner light along the top edge
        dy, op = rim
        band = ImageChops.subtract(m, shifted(m, dy))
        paint(img, band, (255, 255, 255, round(255 * op)))
    if shade:  # soft dark inner shade along the bottom edge
        dy, op = shade
        band = ImageChops.subtract(m, shifted(m, -dy)).filter(ImageFilter.GaussianBlur(2 * SS))
        paint(img, ImageChops.multiply(band, m), (0, 0, 0, round(255 * op)))
    x0, y0, x1, y1 = box
    inner = rr(size, (x0 + stroke, y0 + stroke, x1 - stroke, y1 - stroke), r - stroke)
    paint(img, ImageChops.subtract(m, inner), INK)


def save(img, name):
    w, h = img.size
    img.resize((w // SS, h // SS), Image.LANCZOS).save(OUT / name)
    print(name, (w // SS, h // SS))


def button(name, top, bottom, lip, w=280, h=100, r=28):
    img = Image.new("RGBA", (w * SS, h * SS))
    body(img, (0, 0, w, h), r, hx(lip), hx(lip), 6)
    body(img, (0, 0, w, h - 12), r, hx(top), hx(bottom), 6, rim=(5, .5), shade=(5, .12))
    gm = rr(img.size, (14, 9, w - 14, 9 + round((h - 12) * .38)), r - 10)
    paint(img, gm, vgrad(img.size, (255,) * 3, (255,) * 3, 140, 15, 9 * SS, (9 + round((h - 12) * .38)) * SS))
    save(img, name)


def plain(name, w, h, r, top, bottom, stroke, rim, shade):
    img = Image.new("RGBA", (w * SS, h * SS))
    body(img, (0, 0, w, h), r, hx(top), hx(bottom), stroke, rim, shade)
    save(img, name)


def panel(name, top="A9E0FF", bottom="3B7FE0", w=640, h=420, r=44):
    img = Image.new("RGBA", (w * SS, (h + 8) * SS))
    paint(img, rr(img.size, (0, 8, w, h + 8), r), (0, 0, 0, 90))  # hard drop shadow
    body(img, (0, 0, w, h), r, hx(top), hx(bottom), 8, rim=(6, .55), shade=(8, .18))
    paint(img, rr(img.size, (22, 14, w - 22, 134), 30), vgrad(img.size, (255,) * 3, (255,) * 3, 90, 0, 14 * SS, 134 * SS))
    outer, inner = rr(img.size, (14, 14, w - 14, h - 14), 33), rr(img.size, (17, 17, w - 17, h - 17), 30)
    paint(img, ImageChops.subtract(outer, inner), (255, 255, 255, 115))  # inner rim line
    save(img, name)


def trophy(name, s=128):
    img = Image.new("RGBA", (s * SS, s * SS))
    d = ImageDraw.Draw(img)
    k = s * SS / 128
    p = lambda *v: [round(c * k) for c in v]
    ink, gold, dark = INK + (255,), hx("FFC633") + (255,), hx("E39A12") + (255,)
    for side in (-1, 1):  # handles: thick ink ring, gold ring inside
        cx = 64 + side * 38
        d.ellipse(p(cx - 18, 26, cx + 18, 62), outline=ink, width=round(14 * k))
        d.ellipse(p(cx - 15, 29, cx + 15, 59), outline=gold, width=round(7 * k))
    d.rounded_rectangle(p(34, 98, 94, 118), round(6 * k), fill=ink)            # base
    d.rounded_rectangle(p(40, 101, 88, 114), round(4 * k), fill=hx("34477A") + (255,))
    d.rectangle(p(55, 74, 73, 100), fill=ink)                                  # stem
    d.rectangle(p(59, 74, 69, 99), fill=dark)
    cup = p(26, 14, 102, 14, 102, 40, 92, 66, 76, 80, 52, 80, 36, 66, 26, 40)
    d.polygon(cup, fill=ink)
    inner = p(32, 19, 96, 19, 96, 40, 88, 62, 73, 74, 55, 74, 40, 62, 32, 40)
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).polygon(inner, fill=255)
    paint(img, m, vgrad(img.size, hx("FFE77A"), hx("F0A010"), y0=round(19 * k), y1=round(74 * k)))
    d.rounded_rectangle(p(40, 24, 48, 56), round(4 * k), fill=(255, 255, 255, 200))  # highlight
    d.rectangle(p(24, 10, 104, 20), fill=ink)                                  # rim
    d.rectangle(p(28, 13, 100, 17), fill=hx("FFE77A") + (255,))
    save(img, name)


def cash(name, s=128):
    img = Image.new("RGBA", (s * SS, s * SS))
    d = ImageDraw.Draw(img)
    k = s * SS / 128
    p = lambda *v: [round(c * k) for c in v]
    ink = INK + (255,)
    for i, y in enumerate((52, 40, 28)):  # three stacked bills, top one last
        d.rounded_rectangle(p(10, y, 118, y + 58), round(10 * k), fill=ink)
        top = i == 2
        m = Image.new("L", img.size, 0)
        ImageDraw.Draw(m).rounded_rectangle(p(15, y + 5, 113, y + 53), round(7 * k), fill=255)
        paint(img, m, vgrad(img.size, hx("8BEA74" if top else "5CC95A"), hx("22A33C" if top else "17802D"),
                            y0=round((y + 5) * k), y1=round((y + 53) * k)))
    d.rounded_rectangle(p(22, 35, 106, 79), round(5 * k), outline=hx("17702A") + (255,), width=round(3 * k))
    d.ellipse(p(46, 39, 82, 75), fill=ink)
    d.ellipse(p(50, 43, 78, 71), fill=hx("C8F7B4") + (255,))
    font = ImageFont.truetype("arialbd.ttf", round(30 * k))
    d.text(p(64, 57), "$", font=font, fill=hx("17702A") + (255,), anchor="mm")
    d.rounded_rectangle(p(20, 34, 40, 38), round(2 * k), fill=(255, 255, 255, 170))
    save(img, name)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    button("btn_green.png", "86EE6E", "26A63C", "17702A")
    button("btn_gold.png", "FFE980", "FFAE1A", "B26F08")
    button("btn_grey.png", "E1E6EE", "98A2B6", "5F6779")
    button("btn_red.png", "FF8A78", "E0353A", "961B22")
    plain("card_frost.png", 560, 160, 30, "FFFFFF", "D3EAFF", 6, (4, .9), (7, .1))
    plain("row_frost.png", 460, 84, 26, "FFFFFF", "D3EAFF", 5, (4, .8), (5, .12))
    plain("row_gold.png", 460, 84, 26, "FFEF9A", "FFC233", 5, (4, .8), (5, .12))
    panel("panel_ice.png")
    panel("panel_sun.png", "FFF27A", "FF9F1C")  # lobby windows
    button("btn_purple.png", "D59BFF", "8A3FE0", "57208F")
    button("btn_blue.png", "8CD0FF", "2F7FE8", "1C4C9C")
    button("btn_pink.png", "FFA6CF", "E84D8F", "982A5A")
    button("btn_orange.png", "FFCB80", "F07A1A", "9E480B")
    plain("pill_night.png", 200, 84, 42, "34477A", "18203A", 5, (4, .25), None)
    trophy("icon_trophy.png")
    cash("icon_cash.png")
