#!/usr/bin/env python3
"""
PunkMax app icon generator.
Outputs 1024x1024 PNG: black bg, grid, 4 neon corner dots with glows + light streaks.
"""
from PIL import Image, ImageDraw
import math, os

SIZE = 1024
OUT_DIR = "PunkMax/Assets.xcassets/AppIcon.appiconset"

img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 255))
draw = ImageDraw.Draw(img, "RGBA")

# --- Subtle grid ---
GRID_STEP = 128
GRID_COLOR = (20, 40, 80, 26)   # ~10% opacity blue
for x in range(0, SIZE + 1, GRID_STEP):
    draw.line([(x, 0), (x, SIZE)], fill=GRID_COLOR, width=1)
for y in range(0, SIZE + 1, GRID_STEP):
    draw.line([(0, y), (SIZE, y)], fill=GRID_COLOR, width=1)

# --- 4 neon dots ---
INSET = 210   # distance from each corner to dot center
DOT_R = 65    # core radius
GLOW_LAYERS = [(110, 30), (85, 60), (65, 100)]  # (radius, alpha)

DOTS = [
    (INSET,       INSET,       (0, 230, 255)),    # top-left:     cyan
    (SIZE-INSET,  INSET,       (255, 50, 120)),   # top-right:    pink
    (INSET,       SIZE-INSET,  (100, 255, 50)),   # bottom-left:  lime
    (SIZE-INSET,  SIZE-INSET,  (255, 150, 0)),    # bottom-right: orange
]

CORNERS = [
    (0, 0),
    (SIZE, 0),
    (0, SIZE),
    (SIZE, SIZE),
]

for (cx, cy, color), (kx, ky) in zip(DOTS, CORNERS):
    r, g, b = color

    # Light streak from dot toward corner (fade from 80% at dot to 0% at corner)
    streak_steps = 60
    for s in range(streak_steps):
        t = s / streak_steps
        # position along streak
        sx = cx + (kx - cx) * t
        sy = cy + (ky - cy) * t
        alpha = int(200 * (1 - t))   # 200 → 0
        draw.ellipse(
            [(sx - 4, sy - 4), (sx + 4, sy + 4)],
            fill=(r, g, b, alpha)
        )

    # Glow rings (largest first so core is on top)
    for grad_r, alpha in GLOW_LAYERS:
        draw.ellipse(
            [(cx - grad_r, cy - grad_r), (cx + grad_r, cy + grad_r)],
            fill=(r, g, b, alpha)
        )

    # Solid core
    draw.ellipse(
        [(cx - DOT_R, cy - DOT_R), (cx + DOT_R, cy + DOT_R)],
        fill=(r, g, b, 255)
    )

# Save
os.makedirs(OUT_DIR, exist_ok=True)
icon_path = os.path.join(OUT_DIR, "AppIcon.png")
dark_path  = os.path.join(OUT_DIR, "AppIcon~dark.png")

# Convert to RGB (no alpha) for App Store PNG
rgb = img.convert("RGB")
rgb.save(icon_path, "PNG")
rgb.save(dark_path, "PNG")
print(f"Saved: {icon_path}")
print(f"Saved: {dark_path}")
