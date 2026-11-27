"""Builds transparent light/dark logos. Run: python3 tool/generate_brand_logos.py assets/branding/source_logo.jpg assets/branding"""
import sys
from PIL import Image
import numpy as np
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGB")
a = np.asarray(im).astype(np.float32)
# alpha from distance to white
dist = 255 - a.min(axis=2)
alpha = np.clip(dist * 2.2, 0, 255)
rgba = np.dstack([a, alpha]).astype(np.uint8)
img = Image.fromarray(rgba, "RGBA")
bbox = img.getchannel("A").point(lambda v: 255 if v > 25 else 0).getbbox()
full = img.crop(bbox)
full.save(f"{out}/logo_full_light.png")
# dark variant: dark (near-black, low saturation) pixels -> white
arr = np.asarray(full).astype(np.float32)
rgb = arr[..., :3]; sat = rgb.max(axis=2) - rgb.min(axis=2)
dark = (rgb.max(axis=2) < 140) & (sat < 60)
arr2 = arr.copy()
arr2[dark, 0:3] = 255
Image.fromarray(arr2.astype(np.uint8), "RGBA").save(f"{out}/logo_full_dark.png")
print(full.size)
