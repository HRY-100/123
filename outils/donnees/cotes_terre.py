"""Fabrique bench/planete/terre_cotes.bin : distance signée à la côte (Terre).

Source : Natural Earth 1:50m, « land » et « lakes » (domaine public),
https://github.com/nvkelso/natural-earth-vector
Usage : python3 cotes_terre.py ne_50m_land.geojson ne_50m_lakes.geojson sortie.bin
Sortie : zlib d'une grille 1440 x 720 (nord en haut, ouest à gauche, centres de cases),
entiers 16 bits petit-boutistes = distance en degrés x 3000, > 0 sur terre, bornée à +-10.
"""
import json, sys, zlib
import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree

W, H, F = 1440, 720, 4

def polys(p):
    for f in json.load(open(p, encoding="utf-8"))["features"]:
        g = f["geometry"]
        for q in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]):
            yield f["properties"], q

img = Image.new("L", (W * F, H * F), 0)
dr = ImageDraw.Draw(img)
px = lambda r: [((c[0] + 180) / 360 * W * F, (90 - c[1]) / 180 * H * F) for c in r]
trous = []
for _, q in polys(sys.argv[1]):
    dr.polygon(px(q[0]), fill=1)
    trous += q[1:]
for r in trous:
    dr.polygon(px(r), fill=0)
for pr, q in polys(sys.argv[2]):
    if (pr.get("scalerank") or 0) <= 2:
        dr.polygon(px(q[0]), fill=0)
        for r in q[1:]:
            dr.polygon(px(r), fill=1)
m = np.array(img, dtype=bool)
m[-8:] = True  # pôle Sud : terre jusqu'au bord

def vec(lon, lat):
    return np.stack([np.cos(lat) * np.sin(lon), np.sin(lat), np.cos(lat) * np.cos(lon)], -1)

# Points de côte : milieux entre deux cases voisines différentes.
pas = np.pi / (H * F)
hy, hx = np.nonzero(m != np.roll(m, -1, 1))
vy, vx = np.nonzero(m[:-1] != m[1:])
lon = np.concatenate([(hx + 1) * pas, (vx + .5) * pas]) - np.pi
lat = np.pi / 2 - np.concatenate([(hy + .5) * pas, (vy + 1) * pas])
lo, la = np.meshgrid((np.arange(W) + .5) / W * 2 * np.pi - np.pi, np.pi / 2 - (np.arange(H) + .5) / H * np.pi)
d, _ = cKDTree(vec(lon, lat)).query(vec(lo, la).reshape(-1, 3), workers=-1)
d = np.degrees(2 * np.arcsin(np.clip(d / 2, 0, 1))).reshape(H, W)
dedans = m[F // 2::F, F // 2::F]
s = np.clip(np.where(dedans, d, -d), -10, 10)
open(sys.argv[3], "wb").write(zlib.compress(np.round(s * 3000).astype("<i2").tobytes(), 9))
poids = np.cos(la)
print("terres : %.1f %% de la surface" % (100 * (poids * (s > 0)).sum() / poids.sum()))
