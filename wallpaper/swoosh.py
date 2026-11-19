#!/usr/bin/env python3
"""Clouva wallpaper: dark navy + rainbow swoosh (Clouva-style). Procedural, no external assets."""
import numpy as np, colorsys, sys
from PIL import Image, ImageFilter
W, H = 3840, 2160
out = sys.argv[1] if len(sys.argv) > 1 else "clouva-swoosh.png"
y, x = np.mgrid[0:H, 0:W].astype(np.float32)
u, v = x / W, y / H
# background: deep navy with soft vignette
bg = np.zeros((H, W, 3), np.float32)
base = np.array([0.035, 0.05, 0.12]); edge = np.array([0.01, 0.012, 0.03])
r = np.sqrt((u - 0.55) ** 2 + (v - 0.45) ** 2)
t = np.clip(r / 0.85, 0, 1)[..., None]
bg = base * (1 - t) + edge * t
# swoosh centerline: curve from bottom-center-left sweeping up to top-right
cx = 0.30 + 0.45 * (1 - v) ** 1.6          # x of centerline at each row
d = (u - cx) * W / H                          # signed distance (aspect-corrected)
width = 0.035 + 0.11 * (1 - v) ** 2.2         # band widens toward top
s = d / width                                 # -1..1 inside band
inside = np.clip(1 - np.abs(s), 0, 1)
alpha = inside ** 0.6 * np.clip(1.2 - v * 0.15, 0, 1)
# spectral hue across band (violet -> blue -> cyan -> green -> yellow -> orange)
hue = np.clip((s + 1) / 2, 0, 1)
hue = 0.78 - 0.70 * hue
lut = np.array([colorsys.hsv_to_rgb(h, 0.85, 1.0) for h in np.linspace(0.08, 0.78, 512)], np.float32)
idx = np.clip(((hue - 0.08) / 0.70 * 511).astype(int), 0, 511)
col = lut[idx]
# glossy highlight on the leading edge
gloss = np.exp(-((s + 0.55) ** 2) / 0.02)[..., None] * 0.35
img = bg * (1 - alpha[..., None]) + (col + gloss) * alpha[..., None]
# outer glow
glow = np.exp(-(np.abs(d) - width).clip(0) ** 2 / 0.004)[..., None] * 0.18
gcol = lut[np.clip(((np.clip((np.sign(s) + 1) / 2, 0, 1) * -0.70 + 0.78 - 0.08) / 0.70 * 511).astype(int), 0, 511)]
img = img + gcol * glow * (1 - alpha[..., None])
img = np.clip(img, 0, 1) ** (1 / 1.05)
im = Image.fromarray((img * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
# subtle grain to avoid banding
n = (np.random.default_rng(7).normal(0, 1.6, (H, W, 1))).astype(np.float32)
a = np.clip(np.asarray(im, np.float32) + n, 0, 255).astype(np.uint8)
Image.fromarray(a).save(out, optimize=True)
print(out)
