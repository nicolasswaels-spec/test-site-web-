"""Icônes des ressources rares de récolte (« ascendantes ») : icône de la ressource classique + halo doré,
léger éclat et petites étincelles. Usage : python3 tools/make_ascendant_icons.py (depuis game/)."""
import math
import random
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

SRC = {"bark": "assets/ui/bark.png", "ore": "assets/ui/ore.png", "flower": "assets/ui/flower.png",
       "resin": "assets/ui/res/resin.png", "mushroom": "assets/ui/res/mushroom.png", "berry": "assets/ui/res/berry.png",
       "quartz": "assets/ui/res/quartz.png", "truffle": "assets/ui/res/truffle.png", "moongrass": "assets/ui/res/moongrass.png",
       "knotwood": "assets/ui/res/knotwood.png"}


def star(d, cx, cy, r, col):
    pts = []
    for i in range(8):
        a = math.pi / 4 * i - math.pi / 2
        rr = r if i % 2 == 0 else r * 0.28
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=col)


def make(src, dst, seed):
    random.seed(seed)
    im = Image.open(src).convert("RGBA")
    W, H = im.size
    item = im.resize((int(W * 0.84), int(H * 0.84)), Image.LANCZOS)
    item = ImageEnhance.Brightness(item).enhance(1.12)
    item = ImageEnhance.Color(item).enhance(1.15)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ox, oy = (W - item.width) // 2, (H - item.height) // 2
    a = Image.new("L", (W, H), 0)
    a.paste(item.split()[3], (ox, oy))
    for rad, col, k in [(18, (255, 214, 90), 1.0), (7, (255, 245, 200), 0.9)]:
        g = a.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(rad))
        g = g.point(lambda v, k=k: min(255, int(v * 1.2 * k)))
        layer = Image.new("RGBA", (W, H), col + (0,))
        layer.putalpha(g)
        out = Image.alpha_composite(out, layer)
    out.alpha_composite(item, (ox, oy))
    # reflet doré léger sur l'objet
    tint = Image.new("RGBA", (W, H), (255, 220, 120, 0))
    ta = ImageChops.multiply(a, Image.new("L", (W, H), 46))
    tint.putalpha(ta)
    out = Image.alpha_composite(out, tint)
    d = ImageDraw.Draw(out)
    for (cx, cy, r) in [(0.80, 0.18, 20), (0.17, 0.30, 13), (0.86, 0.72, 11), (0.24, 0.84, 9)]:
        jx, jy = random.uniform(-6, 6), random.uniform(-6, 6)
        star(d, cx * W + jx, cy * H + jy, r + 3, (255, 236, 150, 160))
        star(d, cx * W + jx, cy * H + jy, r, (255, 255, 235, 255))
    out.save(dst)


if __name__ == "__main__":
    for i, (k, p) in enumerate(SRC.items()):
        make(p, "assets/ui/res/%s_asc.png" % k, i)
        print("assets/ui/res/%s_asc.png" % k)
