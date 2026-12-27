# Âge II, Néolithique : les neuf bâtiments que l'on ajoute au village, son bateau et son chariot. Mêmes matières
# et mêmes pièces que age02.py. Terrains, obstacles et hauteurs sont ceux de bench/ages/age2.gd. Façade vers -Y.

import math

import pieces as p
from age02 import _chaume, jarre
from commun import cotes


def _charpente(m, cx, cy, W, D, h, ht, axe, n):
    """Faîtière et chevrons, cachés sous le chaume : on les voit pendant le chantier."""
    L, B = (D, W) if axe == "Y" else (W, D)
    def P(l, b, z):
        return (cx + b, cy + l, z) if axe == "Y" else (cx + l, cy + b, z)
    m.barre(P(-L * 0.5 - 0.3, 0, h + ht - 0.1), P(L * 0.5 + 0.3, 0, h + ht - 0.1), 0.08, "bois_brut", 5)
    for i in range(n):
        for s in (-1, 1):
            l = -L * 0.5 + L * i / (n - 1)
            m.barre(P(l, s * B * 0.5, h - 0.02), P(l, 0, h + ht - 0.12), 0.05, "bois_brut", 5)


def _murs(m, cx, cy, W, D, h, mat="torchis", socle=0.3):
    """Quatre murs pleins sur un soubassement de pierres."""
    m.boite((cx, cy, socle * 0.5), (W + 0.3, D + 0.3, socle), "roche", 0.07)
    m.boite((cx, cy, socle + (h - socle) * 0.5), (W, D, h - socle), mat, 0.08)


def _halle(m, r, cx, cy, W, D, h, ht, rangs=4, deb=0.5, axe="X"):
    """Toit de chaume sur poteaux, ouvert de tous côtés."""
    for sx in (-1, 0, 1) if W > 4.5 else (-1, 1):
        for sy in (-1, 1):
            m.barre((cx + sx * W * 0.5, cy + sy * D * 0.5, 0), (cx + sx * W * 0.5, cy + sy * D * 0.5, h), 0.11, "bois_brut", 7, 0.09)
    for sy in (-1, 1):
        m.barre((cx - W * 0.5 - 0.35, cy + sy * D * 0.5, h), (cx + W * 0.5 + 0.35, cy + sy * D * 0.5, h), 0.09, "bois_brut", 6)
    for sx in (-1, 1):
        m.barre((cx + sx * W * 0.5, cy - D * 0.5 - 0.3, h + 0.06), (cx + sx * W * 0.5, cy + D * 0.5 + 0.3, h + 0.06), 0.08, "bois_brut", 6)
        m.barre((cx + sx * W * 0.5, cy, h), (cx + sx * W * 0.5, cy, h + ht - 0.1), 0.07, "bois_brut", 6)
    _charpente(m, cx, cy, W, D, h, ht, axe, 5)
    return _chaume(m, r, cx, cy, W, D, h, ht, deb, rangs, axe, 18)


def _etagere(m, x, y, L, h, rangs=2, rot=0.0):
    """Planches sur montants ; rend de quoi y poser des choses."""
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    def P(u, v, z):
        return (x + c * u - s * v, y + s * u + c * v, z)
    for e in (-1, 1):
        for f in (-1, 1):
            m.barre(P(e * L * 0.5, f * 0.2, 0), P(e * L * 0.5, f * 0.2, h), 0.045, "bois_brut", 5)
    for k in range(rangs):
        m.boite(P(0, 0, h * (k + 1) / rangs - 0.05), (L + 0.2, 0.5, 0.06), "bois_taille", 0.0, math.radians(rot))
    return P


def maison(m, d, r):
    """Maison en matériaux locaux : torchis, poteaux, chaume. Dix personnes."""
    p.sol(m, r, 4.6, 4.5, irreg=0.07)
    W, D, cy, h = 9.7, 5.0, -2.1, 2.3                      # d'un voisin à l'autre, le long de la route
    _murs(m, 0, cy, W, D, h)
    m.loft([[(x, y, z) for (y, z) in ((cy - D * 0.5, h - 0.05), (cy + D * 0.5, h - 0.05), (cy, h + 2.25))] for x in (-W * 0.5 + 0.03, W * 0.5 - 0.03)], "torchis")
    _chaume(m, r, 0, cy, W, D, h, 2.3, 0.42, 5, "X", 30)
    _charpente(m, 0, cy, W, D, h, 2.3, "X", 9)
    f = cy - D * 0.5
    for s in (-1, 1):
        y = cy + s * (D * 0.5 + 0.05)
        for i in range(8):
            x = -W * 0.5 + 0.2 + (W - 0.4) * i / 7
            m.barre((x, y, 0), (x, y, h - 0.1), 0.095, "bois_brut", 7, 0.08)
        m.barre((-W * 0.5, y, h - 0.05), (W * 0.5, y, h - 0.05), 0.085, "bois_brut", 6)
        for x in (-W * 0.32, W * 0.32):                     # les chevrons se croisent au faîte
            m.barre((x, cy + s * 0.5, h + 2.0), (x, cy - s * 0.55, h + 3.2), 0.075, "bois_taille", 6, 0.05)
    m.boite((0, f - 0.005, 0.62), (W, 0.04, 0.3), "camp")
    C = cotes(0, cy, W, D)
    p.huis(m, C[0], -0.72, 1.15, 1.7, "ombre", "bois_taille", 0.2, z=0.1)
    for (c, t) in ((0, -3.45), (0, 1.35), (0, 3.45), (1, -2.1), (1, 2.1)):
        p.huis(m, C[c], t, 0.5, 0.5, "ombre", "bois_taille", 0.15, z=1.15, bord=0.08)
    m.boite((1.35, f - 0.2, 0.2), (1.5, 0.4, 0.4), "torchis", 0.07)
    for (x, y, h_) in ((-3.9, 1.3, 0.75), (-4.25, 1.95, 0.55), (-3.4, 1.6, 0.45)):
        jarre(m, x, y, h_)
    p.tas_bois(m, r, 3.6, 2.5, 1.6, True, 90)
    p.panier(m, 1.7, 1.4, 0.32, 0.38, "chaume")
    p.panier(m, 2.35, 1.6, 0.28, 0.34)
    p.rocher(m, r, (-3.3, 3.4, 0.18), 0.42)


def maison_brique(m, d, r):
    """La même, en brique crue : murs plus hauts, toit-terrasse où l'on dort l'été, échelle. Quinze personnes."""
    p.sol(m, r, 4.6, 4.5, irreg=0.07)
    W, D, cy, h = 9.7, 5.0, -2.1, 2.35
    _murs(m, 0, cy, W, D, h, "brique_crue")
    for (x, y, w, l) in ((0, cy - D * 0.5 + 0.13, W, 0.26), (0, cy + D * 0.5 - 0.13, W, 0.26), (-W * 0.5 + 0.13, cy, 0.26, D), (W * 0.5 - 0.13, cy, 0.26, D)):
        m.boite((x, y, h + 0.17), (w, l, 0.34), "torchis", 0.06)
    m.boite((0, cy, h + 0.02), (W - 0.4, D - 0.4, 0.05), "terre_battue")
    w2, d2, x2, y2, h2 = 4.4, 2.6, -2.5, cy + D * 0.5 - 1.35, 1.85     # chambre haute
    m.boite((x2, y2, h + h2 * 0.5), (w2, d2, h2), "brique_crue", 0.07)
    m.boite((x2, y2, h + h2 + 0.1), (w2 + 0.3, d2 + 0.3, 0.2), "torchis", 0.06)
    f = cy - D * 0.5
    for i in range(14):                                      # bouts des poutres du plafond
        x = -W * 0.5 + 0.35 + (W - 0.7) * i / 13
        for e in (-1, 1):
            m.barre((x, cy + e * D * 0.5 - e * 0.1, h - 0.16), (x, cy + e * D * 0.5 + e * 0.32, h - 0.16), 0.075, "bois_brut", 6)
    for i in range(7):
        x = x2 - w2 * 0.5 + 0.3 + (w2 - 0.6) * i / 6
        m.barre((x, y2 - d2 * 0.5 - 0.25, h + h2 - 0.1), (x, y2, h + h2 - 0.1), 0.06, "bois_brut", 5)
    m.boite((0, f - 0.005, 0.66), (W, 0.04, 0.32), "camp")
    C = cotes(0, cy, W, D)
    p.huis(m, C[0], -0.75, 1.15, 1.7, "ombre", "bois_taille", 0.2, z=0.1)
    for (c, t) in ((0, -3.6), (0, -2.2), (0, 1.5), (0, 3.5), (1, -2.4), (1, 0.6)):
        p.huis(m, C[c], t, 0.48, 0.48, "ombre", "bois_taille", 0.15, z=1.25, bord=0.08)
    p.huis(m, cotes(x2, y2, w2, d2)[0], 1.1, 0.85, 1.45, "ombre", "bois_taille", 0.16, z=h + 0.05, bord=0.1)
    p.huis(m, cotes(x2, y2, w2, d2)[0], -1.0, 0.45, 0.45, "ombre", "bois_taille", 0.15, z=h + 0.8, bord=0.08)
    g = cy + D * 0.5
    for s in (-1, 1):                                        # échelle de la cour à la terrasse
        m.barre((3.6 + s * 0.26, g + 0.95, 0), (3.6 + s * 0.24, g + 0.08, h + 1.0), 0.05, "bois_brut", 5)
    for k in range(8):
        t = 0.08 + 0.115 * k
        m.barre((3.32, g + 0.95 - 0.87 * t, (h + 1.0) * t), (3.88, g + 0.95 - 0.87 * t, (h + 1.0) * t), 0.032, "bois_taille", 4)
    for x in (0.75, 2.6):                                    # abri de toile sur la terrasse
        for y in (y2 - 0.9, y2 + 0.9):
            m.barre((x, y, h), (x, y, h + 1.65), 0.045, "bois_brut", 5)
    m.loft([[(x, y2 + 1.15 * (j / 4 * 2 - 1), h + 1.7 - 0.14 * math.sin(math.pi * j / 4)) for j in range(5)] for x in (0.55, 2.8)], "lin", False, False)
    m.loft([[(x, y2 + 1.15 * (1 - j / 4 * 2), h + 1.67 - 0.14 * math.sin(math.pi * j / 4)) for j in range(5)] for x in (0.55, 2.8)], "lin", False, False)
    for (x, y, h_) in ((1.6, -3.3, 0.6), (1.1, -3.75, 0.45), (4.1, -3.8, 0.5)):
        m.revolution([(h_ * 0.2, 0), (h_ * 0.4, h_ * 0.34), (h_ * 0.42, h_ * 0.52), (h_ * 0.3, h_ * 0.8), (h_ * 0.19, h_ * 0.9), (h_ * 0.25, h_)], (x, y, h + 0.03), "argile", 10)
    m.boite((0.95, f - 0.2, 0.2), (1.3, 0.4, 0.4), "brique_crue", 0.07)
    for (x, y, h_) in ((-3.7, 1.3, 0.85), (-4.2, 1.9, 0.6), (-3.1, 1.7, 0.5)):
        jarre(m, x, y, h_)
    p.panier(m, 1.9, 1.5, 0.32, 0.38, "chaume")
    p.tas_bois(m, r, -0.6, 3.6, 1.8, True, 0)


def point_eau(m, d, r):
    """Puits à balancier : margelle de pierres, perche et contrepoids, auge, rigole vers les champs."""
    p.sol(m, r, 2.8, 2.7, irreg=0.06)
    m.cylindre((0, 0, 0.34), 0.86, 0.02, "eau", 16)
    for k in range(3):
        for i in range(12):
            x, y = p.pol(0, 0, 1.02 - 0.03 * k, 30 * i + 15 * (k % 2))
            m.boite((x, y, 0.13 + 0.23 * k), (0.5, 0.36, 0.24), "roche", 0.06, math.radians(30 * i + 15 * (k % 2)))
    m.cylindre((0, 0, 0.3), 0.88, 0.06, "ombre", 16)
    # Fourche et balancier.
    bx, by = 1.75, 1.35
    m.barre((bx, by, 0), (bx, by, 1.75), 0.11, "bois_brut", 7, 0.09)
    for s in (-1, 1):
        m.barre((bx, by, 1.6), (bx - 0.61 * 0.22 * s, by + 0.79 * 0.22 * s, 2.05), 0.06, "bois_brut", 5)
    a, b = (bx + 1.0, by + 0.77, 1.35), (0.05, 0.04, 2.75)
    m.barre(a, b, 0.075, "bois_taille", 7, 0.045)
    m.boule((a[0], a[1], a[2] - 0.05), 0.3, "roche", 1, (1, 1, 0.9), 0.1, r)
    m.barre(b, (0.03, 0.03, 1.15), 0.015, "corde", 4)
    m.revolution([(0.11, 0.86), (0.17, 1.12), (0.15, 1.12), (0.1, 0.92)], (0.03, 0.03, 0), "vannerie", 9)
    p.auge(m, -1.65, -0.9, 1.7, 65)
    # Rigole de terre battue, l'eau y court.
    for (u, v) in (((-1.9, 0.35), (-2.85, 1.0)), ((-0.95, 0.15), (-1.9, 0.35))):
        L = math.hypot(v[0] - u[0], v[1] - u[1])
        ang = math.atan2(v[1] - u[1], v[0] - u[0])
        c = ((u[0] + v[0]) / 2, (u[1] + v[1]) / 2)
        for s in (-1, 1):
            m.boite((c[0] - math.sin(ang) * 0.2 * s, c[1] + math.cos(ang) * 0.2 * s, 0.1), (L + 0.1, 0.13, 0.2), "roche", 0.04, ang)
        m.boite((c[0], c[1], 0.07), (L, 0.28, 0.04), "eau", 0.0, ang)
    for (x, y, h_) in ((1.25, -1.35, 0.6), (0.75, -1.65, 0.45), (1.7, -0.95, 0.4)):
        jarre(m, x, y, h_)
    m.barre((-1.9, 1.9, 0), (-1.9, 1.9, 1.7), 0.06, "bois_taille", 6)
    m.cylindre((-1.9, 1.9, 1.35), 0.08, 0.28, "camp", 7)
    for i in range(12):                                     # roseaux
        x, y = p.pol(-2.35, -1.9, r.uniform(0, 0.3), r.uniform(0, 360))
        m.barre((x, y, 0), (x + r.uniform(-0.12, 0.12), y + r.uniform(-0.12, 0.12), r.uniform(0.7, 1.15)), 0.018, "feuillage_clair", 3, 0.004)


def stockage(m, d, r):
    """Espace de stockage protégé : enceinte de terre, porte à verrou, toit sur les jarres scellées et le bois ; tablette de comptes."""
    p.sol(m, r, 4.7, 4.6, irreg=0.05)
    W, h = 6.0, 1.55
    for (x, y, w, l) in ((0, W * 0.5, W + 0.36, 0.36), (-W * 0.5, 0, 0.36, W), (W * 0.5, 0, 0.36, W), (-1.95, -W * 0.5, 2.46, 0.36), (1.95, -W * 0.5, 2.46, 0.36)):
        m.boite((x, y, 0.14), (w + 0.16, l + 0.16, 0.28), "roche", 0.06)
        m.boite((x, y, 0.2 + h * 0.5), (w, l, h), "torchis", 0.07)
        m.boite((x, y, 0.28 + h), (w + 0.18, l + 0.18, 0.14), "chaume", 0.04)
    for s in (-1, 1):
        m.barre((s * 0.78, -W * 0.5 - 0.05, 0), (s * 0.78, -W * 0.5 - 0.05, 2.55), 0.13, "bois_taille", 8, 0.11)
        m.cylindre((s * 0.78, -W * 0.5 - 0.05, 1.95), 0.15, 0.3, "camp", 8)
    m.barre((-1.1, -W * 0.5 - 0.05, 2.45), (1.1, -W * 0.5 - 0.05, 2.45), 0.11, "bois_taille", 7)
    for (x0, a) in ((-0.68, 62), (0.68, 118)):              # vantaux ouverts vers la cour
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        m.boite((x0 + ca * 0.32, -W * 0.5 + 0.05 + sa * 0.32, 1.0), (0.64, 0.08, 1.7), "bois_taille", 0.0, math.radians(a))
    _halle(m, r, 0, 1.35, 5.0, 2.4, 2.2, 1.25, 4, 0.42)
    for (i, (x, y, h_)) in enumerate(((-2.1, 1.9, 1.15), (-1.4, 2.1, 1.0), (-0.7, 1.9, 1.15), (-2.2, 1.0, 0.9), (-1.45, 1.15, 0.85), (-0.7, 1.0, 0.75))):
        jarre(m, x, y, h_)
        m.cylindre((x, y, 0.06 + h_), h_ * 0.24, 0.07, "lin", 9)     # couvercle de toile, lié et scellé
        if i % 2 == 0:
            m.boule((x + h_ * 0.2, y - h_ * 0.16, 0.05 + h_), 0.06, "camp", 0)
    for rang, nb in enumerate((4, 3, 2)):
        for k in range(nb):
            y = 1.5 + (k - (nb - 1) / 2) * 0.32
            m.barre((0.35, y, 0.17 + rang * 0.27), (2.3, y, 0.17 + rang * 0.27), 0.15, "bois_brut", 7, 0.135)
    for i in range(13):
        x, y = p.pol(1.9, -1.2, r.uniform(0, 0.62), r.uniform(0, 360))
        p.rocher(m, r, (x, y, 0.16 + 0.12 * (i % 3)), r.uniform(0.2, 0.32), detail=False)
    for (x, y, c) in ((-1.9, -1.3, "chaume"), (-1.25, -1.7, "chaume"), (-2.15, -0.55, None), (-1.45, -0.8, "baie")):
        p.panier(m, x, y, 0.36, 0.44, c)
    # Tablette : des signes par rangées, ce que chacun a déposé.
    y = -W * 0.5 - 0.62
    for s in (-1, 1):
        m.barre((2.1 + s * 0.62, y + 0.1, 0), (2.1 + s * 0.62, y + 0.1, 1.45), 0.055, "bois_brut", 5)
    m.boite((2.1, y + 0.04, 1.0), (1.2, 0.09, 0.82), "argile", 0.03)
    for i in range(4):
        for k in range(5 - (i % 2)):
            m.boite((1.67 + 0.21 * k, y - 0.012, 1.28 - 0.18 * i), (0.05 if i % 2 else 0.11, 0.02, 0.1), "ombre")
    p.banniere(m, -2.2, y + 0.36, 1.5, 0.7, 1.05)


def poterie(m, d, r):
    """Atelier de poterie : tour à main sous un toit, étagères, tas d'argile, four à dôme."""
    p.sol(m, r, 4.6, 4.5, irreg=0.06)
    _halle(m, r, -1.0, 1.0, 4.2, 3.2, 1.95, 1.4, 4)
    m.boite((-1.0, 2.6, 0.8), (4.2, 0.22, 1.6), "torchis", 0.05)
    P = _etagere(m, -1.0, 2.2, 3.4, 1.5, 3)
    for k in range(3):
        for i in range(6):
            h_ = r.uniform(0.26, 0.4)
            u = -1.4 + 0.56 * i
            q = P(u, 0, 0)
            z = 1.5 * (k + 1) / 3 - 0.02
            m.revolution([(h_ * 0.22, 0), (h_ * 0.45, h_ * 0.42), (h_ * 0.3, h_ * 0.8), (h_ * 0.36, h_)], (q[0], q[1], z), "argile", 8)
    # Tour à main, potier absent : un vase en cours.
    m.cylindre((-0.7, 0.4, 0.2), 0.34, 0.4, "bois_taille", 12)
    m.cylindre((-0.7, 0.4, 0.44), 0.42, 0.08, "roche", 14)
    m.revolution([(0.12, 0.48), (0.2, 0.62), (0.17, 0.8), (0.21, 0.88), (0.17, 0.88), (0.13, 0.7)], (-0.7, 0.4, 0), "argile", 10)
    m.barre((-0.95, -0.35, 0.3), (-0.4, -0.35, 0.3), 0.15, "bois_taille", 7)
    for (x, y, q) in ((-2.35, 0.3, 0.55), (-2.0, 0.75, 0.4)):
        m.boule((x, y, q * 0.4), q, "argile", 1, (1.1, 1, 0.75), 0.12, r)
    # Four : dôme de terre sur sole de pierres, gueule noire, cheminée.
    x, y = 2.35, -0.5
    m.cylindre((x, y, 0.22), 1.28, 0.44, "roche", 14)
    m.revolution([(1.18, 0.4), (1.2, 0.85), (1.02, 1.4), (0.66, 1.82), (0.34, 2.0), (0.3, 2.3), (0.2, 2.3), (0.2, 2.0)], (x, y, 0), "torchis", 14)
    m.cylindre((x, y, 2.26), 0.2, 0.03, "ombre", 10)
    m.boite((x, y - 1.12, 0.62), (0.95, 0.3, 0.75), "roche", 0.06)
    m.boite((x, y - 1.26, 0.6), (0.6, 0.06, 0.55), "ombre")
    m.boite((x, y - 1.24, 0.42), (0.5, 0.08, 0.14), "braise")
    m.revolution([(1.215, 0.92), (1.19, 1.05), (1.15, 1.12)], (x, y, 0), "camp", 14)
    p.tas_bois(m, r, 2.5, 2.2, 1.3, True, 10)
    for (x, y, h_) in ((0.55, -2.5, 0.95), (1.2, -2.95, 0.7), (-0.2, -2.85, 0.75), (-0.75, -2.4, 0.5), (0.35, -3.3, 0.42), (-2.7, -2.2, 0.85), (-3.2, -1.7, 0.6)):
        jarre(m, x, y, h_)
    p.fanions(m, (-3.1, -0.68, 1.88), (1.1, -0.68, 1.88), 8, 0.3)


def tissage(m, d, r):
    """Atelier de tissage : métier à poids sous un toit, toiles teintes qui sèchent, laine en paniers."""
    p.sol(m, r, 4.6, 4.5, irreg=0.06)
    _halle(m, r, 0.0, 1.25, 5.0, 2.8, 2.05, 1.4, 4)
    m.boite((0.0, 2.65, 0.85), (5.0, 0.2, 1.7), "torchis", 0.05)
    # Deux métiers verticaux : montants inclinés, ensouple, chaîne tendue par des poids d'argile.
    for (cx, q, mat) in ((-1.3, 1.05, "lin"), (1.3, 0.95, "camp")):
        y = 1.35
        for s in (-1, 1):
            m.barre((cx + s * 0.78, y - 0.32, 0), (cx + s * 0.78, y + 0.12, 1.95), 0.06, "bois_taille", 6)
        m.barre((cx - 0.95, y + 0.08, 1.88), (cx + 0.95, y + 0.08, 1.88), 0.065, "bois_taille", 7)
        m.barre((cx - 0.8, y - 0.2, 0.62), (cx + 0.8, y - 0.2, 0.62), 0.035, "bois_brut", 5)
        for s in (1, -1):
            m.face([(cx - 0.62, y + 0.0 - 0.012 * s, 1.84), (cx + 0.62, y + 0.0 - 0.012 * s, 1.84), (cx + 0.62, y - 0.14 - 0.012 * s, 1.84 - q), (cx - 0.62, y - 0.14 - 0.012 * s, 1.84 - q)], mat, (0, -s, 0.1))
        for i in range(13):
            x = cx - 0.6 + 0.1 * i
            m.barre((x, y - 0.14, 1.84 - q), (x, y - 0.24, 0.26), 0.007, "lin", 3)
            if i % 2 == 0:
                m.cylindre((x, y - 0.24, 0.2), 0.055, 0.12, "argile", 6)
    # Toiles sur leurs perches, devant.
    for (cx, y, mats) in ((-1.55, -1.9, ("camp", "lin")), (1.75, -2.35, ("lin", "camp"))):
        for x in (cx - 1.3, cx, cx + 1.3):
            m.barre((x, y, 0), (x, y, 1.75), 0.055, "bois_brut", 5)
        m.barre((cx - 1.45, y, 1.7), (cx + 1.45, y, 1.7), 0.045, "bois_brut", 5)
        for (k, mat) in enumerate(mats):
            x0 = cx - 1.2 + 1.28 * k
            for s in (1, -1):
                g = [[(x0 + 0.225 * i, y + s * (0.055 + 0.05 * math.sin(i * 1.7) * j / 3), 1.74 - 0.4 * j + (r.uniform(-0.02, 0.02) if j else 0)) for i in range(6)] for j in range(4)]
                for j in range(3):
                    for i in range(5):
                        m.face([g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]], mat, (0, s, 0.1))
    for (x, y) in ((-3.0, 0.4), (-3.35, -0.35), (0.0, 0.2), (3.1, 0.2)):
        p.panier(m, x, y, 0.36, 0.42)
        for _ in range(4):
            m.boule((x + r.uniform(-0.14, 0.14), y + r.uniform(-0.14, 0.14), 0.47), 0.17, "lin", 1, (1, 1, 0.8), 0.15, r)
    for (x, y, mat) in ((3.3, -0.8, "camp"), (2.75, -0.55, "argile")):              # cuves de teinture
        m.revolution([(0.3, 0), (0.42, 0.3), (0.4, 0.55), (0.34, 0.55), (0.34, 0.42)], (x, y, 0), "argile", 11)
        m.cylindre((x, y, 0.44), 0.34, 0.02, mat, 11)
    p.fanions(m, (-2.5, -0.23, 1.98), (2.5, -0.23, 1.98), 9, 0.3)


def metallurgie(m, d, r):
    """Atelier de métallurgie primitive : four haut, soufflets de peau, enclume de pierre, minerai vert, lingots."""
    p.sol(m, r, 4.6, 4.5, irreg=0.06)
    _halle(m, r, -1.35, 1.35, 3.9, 2.9, 1.95, 1.25, 4)
    x, y = 1.85, 0.5                                        # le four de potier, resserré et surélevé
    m.cylindre((x, y, 0.2), 1.3, 0.4, "roche", 14)
    m.revolution([(1.08, 0.38), (1.1, 0.8), (0.86, 1.45), (0.6, 2.05), (0.52, 2.6), (0.36, 2.6), (0.36, 2.2)], (x, y, 0), "torchis", 13)
    for z in (1.0, 1.75):
        k = 1.03 - 0.26 * (z - 0.8)
        m.revolution([(k + 0.02, z - 0.07), (k + 0.05, z), (k - 0.01, z + 0.07)], (x, y, 0), "camp" if z > 1.5 else "corde", 13)
    m.cylindre((x, y, 2.5), 0.36, 0.04, "braise", 10)
    m.boite((x, y - 1.02, 0.62), (0.85, 0.32, 0.62), "roche", 0.06)
    m.boite((x, y - 1.17, 0.6), (0.48, 0.06, 0.42), "ombre")
    m.boite((x, y - 1.15, 0.46), (0.42, 0.08, 0.12), "braise")
    m.boite((x, y - 1.55, 0.05), (0.4, 0.8, 0.06), "cuivre", 0.02)                  # coulée dans sa rigole
    for s in (-1, 1):                                       # soufflets : outre de peau et tuyère
        bx, by = x + s * 1.55, y - 0.75
        m.boule((bx, by, 0.3), 0.36, "labour", 1, (1.0, 1.25, 0.75), 0.05, r)
        m.barre((bx, by, 0.3), (x + s * 0.75, y - 0.3, 0.42), 0.075, "argile", 7, 0.05)
        m.barre((bx - 0.12, by, 0.5), (bx - 0.12, by, 0.95), 0.03, "bois_taille", 5)
        m.barre((bx - 0.3, by, 0.95), (bx + 0.08, by, 0.95), 0.03, "bois_taille", 5)
    m.boule((-1.4, 0.65, 0.32), 0.46, "roche", 1, (1.15, 0.85, 0.75), 0.06, r)       # enclume, masse
    m.boite((-1.4, 0.65, 0.66), (0.3, 0.16, 0.05), "cuivre", 0.02)
    m.barre((-0.95, 0.35, 0.1), (-0.5, 0.05, 0.1), 0.03, "bois_taille", 5)
    m.boule((-0.92, 0.33, 0.13), 0.13, "roche", 0, (1.3, 0.8, 0.8))
    for i in range(16):                                     # minerai
        a, b = p.pol(-2.6, -1.7, r.uniform(0, 0.72), r.uniform(0, 360))
        p.rocher(m, r, (a, b, 0.14 + 0.13 * (i % 3)), r.uniform(0.16, 0.28), "minerai" if i % 4 else "roche", detail=False)
    for k in range(3):                                      # lingots
        for i in range(3 - k):
            m.boite((-0.55 + 0.34 * i + 0.17 * k, -2.3, 0.08 + 0.13 * k), (0.28, 0.52, 0.12), "cuivre", 0.03)
    P = _etagere(m, -1.35, 2.35, 3.0, 1.35, 2)
    for i in range(5):
        q = P(-1.2 + 0.6 * i, 0, 0.72)
        m.boite((q[0], q[1], 0.74), (0.26, 0.3, 0.12), "argile", 0.03)
        a = P(-1.2 + 0.6 * i, -0.1, 0)
        m.barre((a[0], a[1], 1.36), (a[0], a[1] + 0.05, 1.42), 0.03, "bois_taille", 4)
        m.boite((a[0], a[1], 1.42), (0.2, 0.1, 0.05), "cuivre", 0.015)
    p.tas_bois(m, r, 2.6, 2.75, 1.3, True, 0)
    m.boule((0.35, 2.6, 0.12), 0.55, "cendre", 1, (1.1, 0.9, 0.45), 0.1, r)
    jarre(m, 0.2, -3.0, 0.65)
    p.fanions(m, (-3.3, -0.18, 1.88), (0.6, -0.18, 1.88), 7, 0.3)


def _coque(m, L=3.9, larg=0.5, h=0.52, z=0.0, cx=0.0, cy=0.0, mat="bois_taille", axe="Y"):
    """Pirogue creusée dans un tronc : proue relevée vers -Y."""
    n = 11
    def pt(u, a, k):
        t = u / (n - 1) * 2 - 1
        e = max(0.05, 1 - abs(t) ** 2.6)
        w = larg * (0.16 + 0.84 * e) * k
        leve = 0.22 * abs(t) ** 3 * (1.25 if t < 0 else 0.7)
        q = (w * math.cos(a), t * L * 0.5 * (0.97 if k < 1 else 1.0), z + leve + h * (1 + math.sin(a)) * (1.0 if k >= 1 else 0.86) + (0.0 if k >= 1 else h * 0.14))
        return (cx + q[0], cy + q[1], q[2]) if axe == "Y" else (cx + q[1], cy + q[0], q[2])
    arc = [math.pi + math.pi * i / 8 for i in range(9)]
    m.loft([[pt(u, a, 1.0) for a in arc] + [pt(u, a, 0.8) for a in reversed(arc)] for u in range(n)], mat)
    return pt


def menuiserie(m, d, r):
    """Atelier de menuiserie : pirogue sur ses tréteaux, roues pleines, planches fendues, herminettes."""
    p.sol(m, r, 4.6, 4.5, irreg=0.06)
    _halle(m, r, 0.0, 1.7, 5.0, 2.7, 2.1, 1.35, 4)
    m.boite((0.0, 3.05, 0.85), (5.0, 0.2, 1.7), "vannerie")
    for x in (-1.2, 1.2):                                   # tréteaux
        for s in (-1, 1):
            m.barre((x - 0.05, -0.95 + s * 0.55, 0), (x, -0.95 + s * 0.12, 0.62), 0.06, "bois_brut", 5)
        m.barre((x, -1.5, 0.58), (x, -0.4, 0.58), 0.06, "bois_brut", 5)
    _coque(m, 4.0, 0.46, 0.3, 0.63, 0.0, -0.95, "bois_taille", "X")
    for i in range(26):                                     # copeaux
        x, y, t = r.uniform(-2.2, 2.2), -0.95 + r.uniform(-1.0, 1.0), r.uniform(0, 6.28)
        m.boite((x, y, 0.07), (0.16, 0.05, 0.02), "bois_taille", 0.0, t)
    m.boite((0.0, 1.75, 0.74), (2.6, 0.7, 0.1), "bois_taille", 0.02)                # établi
    for x in (-1.15, 1.15):
        for y in (1.48, 2.02):
            m.barre((x, y, 0), (x, y, 0.7), 0.07, "bois_brut", 6)
    for (x, t) in ((-0.7, 0.4), (0.1, -0.3), (0.75, 0.9)):                         # herminettes
        m.barre((x, 1.75, 0.82), (x + 0.42 * math.cos(t), 1.75 + 0.42 * math.sin(t), 0.82), 0.024, "bois_brut", 5)
        m.boite((x, 1.75, 0.84), (0.09, 0.2, 0.07), "roche", 0.02, t)
    for (x, y, a) in ((3.0, 0.25, 14), (3.2, -0.35, 20)):                           # roues appuyées
        roue(m, d, r, (x, y, 0.55), 0.55, a)
    for k in range(4):                                      # planches, rondins
        m.boite((-2.9 + 0.02 * k, 0.6, 0.12 + 0.11 * k), (0.62, 2.7, 0.07), "bois_taille", 0.0, r.uniform(-0.04, 0.04))
    for rang, nb in enumerate((3, 2, 1)):
        for k in range(nb):
            x = 2.0 + (k - (nb - 1) / 2) * 0.42
            m.barre((x - 1.1, -3.15 + 0.4 * k, 0.2 + 0.33 * rang), (x + 0.9, -3.05 + 0.4 * k, 0.2 + 0.33 * rang), 0.19, "bois_brut", 8, 0.17)
    p.panier(m, -2.0, -2.9, 0.32, 0.38, None)
    p.fanions(m, (-2.5, 0.27, 2.02), (2.5, 0.27, 2.02), 9, 0.3)


def roue(m, d, r, c=(0.0, 0.0, 0.0), R=0.5, penche=0.0):
    """Roue pleine : trois ais, deux barres, moyeu. Axe X."""
    s = math.radians(penche)
    def P(x, a, q):
        y, z = q * math.sin(a), q * math.cos(a)
        return (c[0] + x * math.cos(s) + z * math.sin(s), c[1] + y, c[2] - x * math.sin(s) + z * math.cos(s))
    n = 18
    m.loft([[P(x, 2 * math.pi * i / n, R) for i in range(n)] for x in (-0.055, 0.055)], "bois_taille")
    for x in (-0.075, 0.075):
        for y in (-0.42, 0.42):
            m.barre(P(x, math.atan2(y * R, -0.72 * R), math.hypot(y, 0.72) * R), P(x, math.atan2(y * R, 0.72 * R), math.hypot(y, 0.72) * R), 0.035, "bois_brut", 4)
    m.barre(P(-0.17, 0, 0), P(0.17, 0, 0), 0.1, "bois_brut", 9)


def chariot(m, d, r):
    """Chariot à deux roues, sans ses roues (le jeu les fait tourner) : essieu à l'origine, timon vers -Y."""
    z = 0.5
    m.barre((-0.78, 0, z), (0.78, 0, z), 0.065, "bois_brut", 7)
    m.boite((0, 0.05, z + 0.12), (1.1, 1.75, 0.07), "bois_taille")
    for s in (-1, 1):
        m.barre((s * 0.5, -0.86, z + 0.08), (s * 0.5, 0.98, z + 0.08), 0.05, "bois_brut", 6)
        for y in (-0.78, 0.05, 0.88):
            m.barre((s * 0.55, y, z + 0.1), (s * 0.62, y, z + 0.72), 0.035, "bois_brut", 5)
        m.boite((s * 0.6, 0.05, z + 0.42), (0.05, 1.7, 0.44), "vannerie")
    m.boite((0, 0.9, z + 0.42), (1.12, 0.05, 0.44), "vannerie")
    m.boite((0, -0.8, z + 0.32), (1.12, 0.05, 0.24), "vannerie")
    m.barre((0, -0.7, z + 0.04), (0, -2.35, z + 0.2), 0.055, "bois_taille", 7, 0.045)
    m.barre((-0.42, -2.25, z + 0.22), (0.42, -2.25, z + 0.22), 0.045, "bois_taille", 6)        # joug
    for s in (-1, 1):
        m.barre((s * 0.3, -2.25, z + 0.22), (s * 0.3, -2.25, z - 0.08), 0.02, "bois_brut", 4)
    p.fanions(m, (-0.56, 0.95, z + 0.66), (0.56, 0.95, z + 0.66), 4, 0.24)


def chargement(m, d, r):
    """Ce que porte un chariot plein : paniers, rondins et sacs liés."""
    z = 0.66
    for k in range(3):
        m.barre((-0.36 + 0.24 * k, -0.7, z + 0.12), (-0.36 + 0.24 * k, 0.8, z + 0.12), 0.11, "bois_brut", 6, 0.1)
    p.panier(m, 0.33, 0.45, 0.24, 0.36, "chaume", True, z)
    p.panier(m, 0.33, -0.3, 0.24, 0.36, "chaume", True, z)
    for (x, y) in ((-0.2, 0.35), (-0.15, -0.35)):
        m.boule((x, y, z + 0.42), 0.27, "lin", 1, (0.95, 1.2, 0.85), 0.07, r)
        m.cylindre((x, y, z + 0.66), 0.07, 0.1, "corde", 6)


def bateau(m, d, r):
    """Pirogue de pêche : l'eau est à l'origine ; proue vers -Y. Panier, filet, pagaie."""
    _coque(m, 4.6, 0.5, 0.3, -0.24)
    for y in (-1.0, 0.95):
        m.boite((0, y, 0.24), (0.8, 0.24, 0.05), "bois_brut")
    p.panier(m, 0.0, 1.45, 0.22, 0.26, None, True, 0.02)
    m.boule((0.0, -1.35, 0.12), 0.26, "corde", 1, (0.9, 1.4, 0.5), 0.2, r)             # filet roulé
    m.barre((0.42, -0.5, 0.33), (0.5, 1.6, 0.36), 0.025, "bois_taille", 5)
    m.boite((0.51, 1.75, 0.36), (0.2, 0.42, 0.03), "bois_taille")
    for s in (-1, 1):                                       # la marque du village, à la proue
        m.barre((s * 0.13, -2.2, 0.34), (s * 0.3, -1.85, 0.36), 0.05, "camp", 5)


def _pieu(m, r, x, y, h, R):
    m.barre((x, y, -0.15), (x + r.uniform(-0.02, 0.02), y + r.uniform(-0.03, 0.03), h), R, "bois_brut", 7, R * 0.94)
    m.barre((x, y, h - 0.01), (x, y, h + 0.28), R * 0.94, "bois_taille", 7, 0.015)


def palissade(m, d, r):
    """Deux mètres de palissade, le long de X : pieux appointés, deux lisses liées, talus de terre."""
    for i in range(8):
        _pieu(m, r, -0.875 + 0.25 * i, r.uniform(-0.03, 0.03), r.uniform(1.72, 1.95), 0.132)
    for z in (0.62, 1.32):
        m.barre((-1.02, 0.17, z), (1.02, 0.17, z), 0.055, "bois_taille", 6)
        for i in range(4):
            m.cylindre((-0.75 + 0.5 * i, 0.12, z), 0.16, 0.05, "corde", 7)
    m.loft([[(x, -0.55, 0.0), (x, -0.16, 0.22), (x, 0.16, 0.22), (x, 0.55, 0.0)] for x in (-1.02, 1.02)], "terre_battue")


def porte(m, d, r):
    """La même longueur, où l'on passe : deux montants, linteau, un vantail ouvert de chaque côté."""
    for s in (-1, 1):
        m.barre((s * 0.9, 0, -0.1), (s * 0.9, 0, 2.75), 0.15, "bois_taille", 8, 0.13)
        m.cylindre((s * 0.9, 0, 2.05), 0.165, 0.32, "camp", 8)
        for i in range(3):
            _pieu(m, r, s * 0.92, 0.27 + 0.24 * i, 1.55, 0.1)
        for z in (0.5, 1.2):
            m.barre((s * 0.82, 0.12, z), (s * 0.82, 0.92, z), 0.045, "bois_taille", 5)
    m.barre((-1.2, 0, 2.65), (1.2, 0, 2.65), 0.12, "bois_taille", 7)
    p.fanions(m, (-0.72, -0.13, 2.55), (0.72, -0.13, 2.55), 5, 0.34)
    m.loft([[(x, -0.5, 0.0), (x, -0.14, 0.05), (x, 0.14, 0.05), (x, 0.5, 0.0)] for x in (-1.0, 1.0)], "terre_battue")
