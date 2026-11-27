"""Builds app icon + splash marks from assets/branding/source_logo.jpg.
Run: python3 tool/generate_brand_icons.py assets/branding/source_logo.jpg assets/branding"""
import sys
from PIL import Image, ImageDraw, ImageFont
import numpy as np
src, out = sys.argv[1], sys.argv[2]
a = np.asarray(Image.open(src).convert("RGB")).astype(np.float32)
sat = a.max(axis=2) - a.min(axis=2)
alpha = np.clip((sat - 40) * 3.0, 0, 255)
img = Image.fromarray(np.dstack([a, alpha]).astype(np.uint8), "RGBA")
sun = img.crop((90, 255, 495, 675))
FONT = "/System/Library/Fonts/Supplemental/DIN Alternate Bold.ttf"
def mark(size, text_rgb):
    c = Image.new("RGBA", (1024, 1024), (0,0,0,0))
    c.alpha_composite(sun.resize((770, 798), Image.LANCZOS), (110, 90))
    d = ImageDraw.Draw(c); f = ImageFont.truetype(FONT, 330)
    d.text((455, 560), "BE", font=f, fill=text_rgb + (255,), anchor="lm")
    m = c.crop(c.getbbox())
    s = size / max(m.size); m = m.resize((int(m.width*s), int(m.height*s)), Image.LANCZOS)
    o = Image.new("RGBA", (1024, 1024), (0,0,0,0)); o.alpha_composite(m, ((1024-m.width)//2, (1024-m.height)//2)); return o
bg = Image.new("RGBA", (1024,1024), (255,255,255,255)); bg.alpha_composite(mark(800, (17,17,17)))
bg.convert("RGB").save(f"{out}/app_icon.png")
mark(560, (17,17,17)).save(f"{out}/app_icon_foreground.png")
mark(560, (255,255,255)).save(f"{out}/app_icon_foreground_dark.png")
mark(900, (17,17,17)).resize((512,512), Image.LANCZOS).save(f"{out}/splash_mark.png")
mark(900, (255,255,255)).resize((512,512), Image.LANCZOS).save(f"{out}/splash_mark_dark.png")
