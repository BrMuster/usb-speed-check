"""Draws the app icon and the installer pictures (needs Pillow)."""
import math
from pathlib import Path
from PIL import Image, ImageDraw

here = Path(__file__).parent


def gauge(size):
    s = 1024
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((32, 32, 992, 992), radius=220, fill="#2F75B8")
    box = (172, 232, 852, 912)
    d.arc(box, 180, 360, fill="#FFFFFF", width=104)
    d.arc(box, 300, 360, fill="#8FE3B0", width=104)
    cx, cy = 512, 572
    a = math.radians(312)
    d.line((cx, cy, cx + 280 * math.cos(a), cy + 280 * math.sin(a)), fill="#FFD466", width=58)
    d.ellipse((cx - 72, cy - 72, cx + 72, cy + 72), fill="#FFD466")
    d.rounded_rectangle((322, 748, 702, 828), radius=40, fill="#FFFFFF")
    return im.resize((size, size), Image.LANCZOS)


gauge(256).save(here / "files" / "usbspeed.ico", sizes=[(n, n) for n in (16, 24, 32, 48, 64, 128, 256)])
gauge(256).save(here / "files" / "icon.png")

side = Image.new("RGB", (328, 628), "#E0F0FF")
g = gauge(240)
side.paste(g, (44, 190), g)
side.save(here / "wizard_side.png")

small = Image.new("RGB", (110, 110), "#FFFFFF")
g = gauge(100)
small.paste(g, (5, 5), g)
small.save(here / "wizard_small.png")
