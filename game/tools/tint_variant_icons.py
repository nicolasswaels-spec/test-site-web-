"""Icônes des ressources communes des variantes : l'icône de base reteintée (teinte de la variante).
Usage (depuis game/) : python3 tools/tint_variant_icons.py"""
import colorsys
from PIL import Image

# id créé, icône de base, couleur (teinte de la variante dans le classeur), saturation mini
VARIANTS = [("bramble_thorn2", "bramble_thorn", "#9C7BFF", 0.55), ("bramble_thorn3", "bramble_thorn", "#FF5A3A", 0.7),
            ("spores2", "spores", "#5FA8FF", 0.6), ("spores3", "spores", "#FF9040", 0.65),
            ("root2", "knotted_root", "#6FD05A", 0.55), ("root3", "knotted_root", "#B0A8A0", 0.0)]


def tint(src, dst, hexc, smin):
    im = Image.open(src).convert("RGBA")
    r, g, b = (int(hexc[i:i + 2], 16) / 255.0 for i in (1, 3, 5))
    th, ts, tv = colorsys.rgb_to_hsv(r, g, b)
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            pr, pg, pb, pa = px[x, y]
            if pa == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(pr / 255.0, pg / 255.0, pb / 255.0)
            if ts < 0.1:   # gris : désaturé, un peu plus clair
                s2, v2 = s * 0.15, min(1.0, v * 1.15)
                nr, ng, nb = colorsys.hsv_to_rgb(h, s2, v2)
            else:
                nr, ng, nb = colorsys.hsv_to_rgb(th, max(s, smin) if v > 0.08 else s, v)
            px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), pa)
    im.save(dst)


for nid, base, col, smin in VARIANTS:
    tint("assets/ui/loot/%s.png" % base, "assets/ui/loot/%s.png" % nid, col, smin)
    print("écrit", nid)
