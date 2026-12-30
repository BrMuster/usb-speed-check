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


# frames for the installer's progress bar: the USB symbol filling from left to right
def usb_symbol(colour):
    k = 6  # draw large, then shrink for smooth edges
    im = Image.new("RGB", (240 * k, 100 * k), "#FFFFFF")
    d = ImageDraw.Draw(im)
    pts = lambda *xy: [(x * k, y * k) for x, y in xy]
    for line in (((18, 50), (200, 50)), ((62, 50), (92, 20), (142, 20)), ((96, 50), (126, 80), (160, 80))):
        d.line(pts(*line), fill=colour, width=8 * k, joint="curve")
    for x, y, r in ((18, 50, 14), (147, 20, 11)):
        d.ellipse(pts((x - r, y - r), (x + r, y + r)), fill=colour)
    d.polygon(pts((196, 35), (232, 50), (196, 65)), fill=colour)
    d.rectangle(pts((156, 70), (176, 90)), fill=colour)
    return im.resize((360, 150), Image.LANCZOS)


anim = here / "anim"
anim.mkdir(exist_ok=True)
empty, full = usb_symbol("#DCE6F0"), usb_symbol("#2A78D6")
for i in range(46):
    t = i / 45
    edge = round(360 * (1 - math.cos(math.pi * t)) / 2)  # starts and ends gently
    frame = empty.copy()
    if edge:
        frame.paste(full.crop((0, 0, edge, 150)), (0, 0))
    frame.save(anim / f"usb{i:02d}.bmp")
