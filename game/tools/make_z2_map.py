"""Carte de la zone 2 (terres de braise) : relief ombré + coulées de lave, d'après le vrai terrain.
1) Godot : hauteurs 512×512 de world_stream._raw_height sur [Z2_X0, Z2_X1] × [Z2_Z0, Z2_Z1] (float32, ligne par ligne, z puis x)
2) python3 tools/make_z2_map.py h.bin assets/ui/world_map_z2.png"""
import sys
import numpy as np
from PIL import Image, ImageFilter

N = 512
L = 1536.0
h = np.fromfile(sys.argv[1], dtype="<f4").reshape(N, N)
step = L / N
gy, gx = np.gradient(h, step)
# ombrage (lumière du nord-ouest)
lx, ly, lz = -0.6, -0.6, 0.55
nrm = np.sqrt(gx ** 2 + gy ** 2 + 1)
shade = np.clip((-gx * lx - gy * ly + lz) / nrm / np.sqrt(lx * lx + ly * ly + lz * lz), 0, 1)
rng = np.random.default_rng(3)
noise = np.array(Image.fromarray((rng.random((N // 8, N // 8)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)) / 255.0
fine = rng.random((N, N)) * 0.06
base_lo = np.array([0.10, 0.08, 0.09])
base_hi = np.array([0.26, 0.21, 0.20])
t = np.clip(noise * 0.7 + fine, 0, 1)[..., None]
col = base_lo * (1 - t) + base_hi * t
ash = np.clip((h - 30) / 50, 0, 1)[..., None]           # hauteurs : cendre grise
col = col * (1 - ash * 0.6) + np.array([0.42, 0.40, 0.42]) * ash * 0.6
col = col * (0.35 + 0.9 * shade[..., None])
# lave (sous le niveau de la nappe) + halo
lava = (h < -1.9).astype(np.float32)
# lac du cratère
yy, xx = np.mgrid[0:N, 0:N]
cx = (7808 - 7040) / step
cz = (-330 + 768) / step
lava = np.maximum(lava, ((xx - cx) ** 2 + (yy - cz) ** 2 < (30 / step) ** 2).astype(np.float32))
halo = np.array(Image.fromarray((lava * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))) / 255.0
glow = np.array([1.0, 0.45, 0.1])
col = col * (1 - halo[..., None] * 0.5) + glow * halo[..., None] * 0.5
lav_col = np.array([1.0, 0.55, 0.12]) * (0.8 + 0.4 * noise[..., None]) + np.array([0, 0.25, 0.1]) * fine[..., None] * 8
col = col * (1 - lava[..., None]) + np.clip(lav_col, 0, 1) * lava[..., None]
img = Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).resize((1024, 1024), Image.BICUBIC)
img.save(sys.argv[2])
print("écrit :", sys.argv[2])
