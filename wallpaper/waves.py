#!/usr/bin/env python3
"""Clouva wallpaper: bright layered soft waves (macOS Sonoma/Sequoia mood). Procedural, license-free.
usage: waves.py <variant> <out.png> [width height]
variants: sunrise (warm peach/pink/violet), lagoon (sky/teal/blue), meadow (lime/mint/sun)
          append -night for the dusk/dark-mode version, e.g. sunrise-night
"""
import sys, numpy as np
from PIL import Image, ImageFilter

PAL = {
    # sky top, sky bottom, then wave layers back->front
    "sunrise": ["#FFE9D6", "#FFD3C2", "#FFB59E", "#FF8F8A", "#F2709B", "#C964B8", "#8E5BD1", "#5B4FD8"],
    "lagoon":  ["#E8F4FF", "#CFE6FF", "#A6D8FF", "#7CC4F5", "#4FA8EC", "#3B86E0", "#2F66D0", "#2A49B8"],
    "meadow":  ["#FFF7DC", "#FFEFB8", "#FFE08A", "#D9EC7A", "#9FDC86", "#5FC79A", "#2FA9A0", "#1F8696"],
}

def hx(c): return np.array([int(c[i:i+2], 16) for i in (1, 3, 5)], np.float32) / 255

def nightify(p):
    """Dusk version: deep indigo sky, waves keep hue but darker/richer."""
    sky = [np.array([0.07, 0.07, 0.16]), np.array([0.13, 0.11, 0.24])]
    waves = []
    n = len(p) - 2
    for i, c in enumerate(p[2:]):
        k = i / max(n - 1, 1)
        waves.append(c * (0.55 - 0.30 * k) + np.array([0.04, 0.03, 0.10]))
    return sky + waves

def render(variant, W, H, seed=3, night=False):
    p = [hx(c) for c in PAL[variant]]
    if night:
        p = nightify(p)
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    img = p[0] * (1 - v[..., None]) + p[1] * v[..., None]          # sky gradient
    # soft sun glow
    g = np.exp(-(((u - 0.72) ** 2) / 0.05 + ((v - 0.28) ** 2) / 0.03))[..., None]
    gs = 0.12 if night else 0.35
    gc = np.array([0.75, 0.70, 1.0]) if night else np.array([1, 1, 1])
    img = img * (1 - gs * g) + gc * gs * g
    layers = p[2:]
    n = len(layers)
    for i, col in enumerate(layers):
        k = i / (n - 1)
        base = 0.30 + 0.62 * k                                     # crest height, back layers higher
        amp = 0.05 + 0.05 * rng.random()
        f1, f2 = 1.2 + rng.random() * 1.2, 2.5 + rng.random() * 2
        ph1, ph2 = rng.random() * 6.28, rng.random() * 6.28
        crest = base - amp * np.sin(u * f1 * 3.14 + ph1) - 0.35 * amp * np.sin(u * f2 * 3.14 + ph2)
        crest -= 0.10 * (u - 0.5) * (1 if i % 2 else -1)            # alternate diagonal tilt
        soft = 0.004 + 0.010 * (1 - k)                               # back layers blurrier (depth)
        a = 1 / (1 + np.exp(np.clip(-(v - crest) / soft, -60, 60)))
        # vertical shading inside each wave: lighter rim, deeper body
        depth = np.clip((v - crest) / 0.25, 0, 1)[..., None]
        shade = col * (1.08 - 0.18 * depth)
        rim = np.exp(-((v - crest) ** 2) / (2 * (soft * 3) ** 2))[..., None] * 0.18
        layer = np.clip(shade + rim, 0, 1)
        img = img * (1 - a[..., None]) + layer * a[..., None]
    img = np.clip(img, 0, 1)
    im = Image.fromarray((img * 255 + 0.5).astype(np.uint8))
    im = im.filter(ImageFilter.GaussianBlur(W / 1600))
    noise = rng.normal(0, 1.4, (H, W, 1)).astype(np.float32)        # dither, kills banding
    a = np.clip(np.asarray(im, np.float32) + noise, 0, 255).astype(np.uint8)
    return Image.fromarray(a)

if __name__ == "__main__":
    variant, out = sys.argv[1], sys.argv[2]
    night = variant.endswith("-night")
    variant = variant.removesuffix("-night")
    W, H = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (3840, 2160)
    render(variant, W, H, night=night).save(out)
    print(out)
