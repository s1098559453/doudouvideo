from PIL import Image, ImageDraw, ImageFilter

S = 2  # supersample
W = 1024 * S

# --- gradient background ---
top = (255, 138, 51)
bottom = (236, 56, 96)
img = Image.new("RGB", (W, W), top)
px = img.load()
for y in range(W):
    ty = y / (W - 1)
    for x in range(W):
        tx = x / (W - 1)
        t = max(0.0, min(1.0, 0.62 * ty + 0.38 * tx))
        r = int(top[0] + (bottom[0] - top[0]) * t)
        g = int(top[1] + (bottom[1] - top[1]) * t)
        b = int(top[2] + (bottom[2] - top[2]) * t)
        px[x, y] = (r, g, b)

# soft radial highlight
glow = Image.new("L", (W, W), 0)
gd = ImageDraw.Draw(glow)
gd.ellipse([-W * 0.35, -W * 0.55, W * 0.95, W * 0.55], fill=70)
glow = glow.filter(ImageFilter.GaussianBlur(W // 6))
white = Image.new("RGB", (W, W), (255, 255, 255))
img = Image.composite(white, img, glow.point(lambda v: int(v * 0.55)))

d = ImageDraw.Draw(img)


def s(v):
    return int(v * S)


# --- cat TV body ---
body = [s(196), s(318), s(828), s(778)]
d.rounded_rectangle(body, radius=s(88), outline=(255, 255, 255), width=s(44))

# --- cat ears ---
left_ear = [(s(288), s(352)), (s(248), s(196)), (s(438), s(300))]
right_ear = [(s(736), s(352)), (s(776), s(196)), (s(586), s(300))]
d.polygon(left_ear, fill=(255, 255, 255))
d.polygon(right_ear, fill=(255, 255, 255))
# inner ears (accent)
d.polygon([(s(312), s(332)), (s(286), s(240)), (s(392), s(300))], fill=(255, 120, 60))
d.polygon([(s(712), s(332)), (s(738), s(240)), (s(632), s(300))], fill=(255, 120, 60))

# --- play triangle ---
d.polygon([(s(440), s(420)), (s(440), s(676)), (s(676), s(548))], fill=(255, 255, 255))

img = img.resize((1024, 1024), Image.LANCZOS)
import os
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, "..", "DouDouVideo", "Assets.xcassets", "AppIcon.appiconset", "AppIcon-1024.png")
img.save(out, "PNG")
print("icon saved", img.size, img.mode)
