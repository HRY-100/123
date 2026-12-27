# Âge II, Néolithique : ce que deviennent les bâtiments du camp au passage. Terre et paille sur poteaux,
# chaume épais, bois fendu, jarres. Mêmes terrains, mêmes entrées et mêmes obstacles que les bâtiments
# de l'Âge I (camp_jeu.py) : le jeu remplace l'un par l'autre sur place. Façade vers -Y.

import math

import pieces as p
from commun import cotes


def jarre(m, x, y, h, mat="argile", n=12):
    """Jarre à col, lèvre ouverte sur l'ombre, une bande peinte."""
    m.revolution([(h * 0.2, 0), (h * 0.4, h * 0.34), (h * 0.42, h * 0.52), (h * 0.3, h * 0.8), (h * 0.19, h * 0.9), (h * 0.25, h)], (x, y, 0.03), mat, n)
    m.cylindre((x, y, 0.03 + h * 0.985), h * 0.2, h * 0.04, "ombre", n)
    m.revolution([(h * 0.424, h * 0.44), (h * 0.432, h * 0.5), (h * 0.418, h * 0.57)], (x, y, 0.03), "camp", n)


def _chaume(m, r, cx, cy, W, D, z, h, deb, rangs, axe="Y", n=22):
    """Toit de chaume à deux pans, en rangs épais qui se recouvrent, bords irréguliers ; faîte lié."""
    B, L = (W * 0.5 + deb, D * 0.5 + deb * 0.7) if axe == "Y" else (D * 0.5 + deb, W * 0.5 + deb * 0.7)
    zb = z - deb * h / (B - deb)
    def P(l, b, zz):
        return (cx + b, cy + l, zz) if axe == "Y" else (cx + l, cy + b, zz)
    for s in (-1, 1):
        for k in range(rangs):
            t0, t1 = k / rangs, min(1.0, (k + 1.3) / rangs)
            def bord(t, plus, casse):
                return [P(-L + 2 * L * i / n, s * B * (1 - t) + s * casse * r.uniform(-0.05, 0.05), zb + (z + h - zb) * t + plus + casse * r.uniform(-0.05, 0.03)) for i in range(n + 1)]
            bas_, haut_, fin_ = bord(t0, 0.06, 1.0), bord(t0 + 0.02, 0.34, 0.8), bord(t1, 0.2, 0.3)
            dehors = (P(0, s, 1.4)[0] - cx, P(0, s, 1.4)[1] - cy, 1.4)
            for i in range(n):
                m.face([bas_[i], bas_[i + 1], haut_[i + 1], haut_[i]], "chaume", (dehors[0], dehors[1], 0.2))
                m.face([haut_[i], haut_[i + 1], fin_[i + 1], fin_[i]], "chaume", dehors)
        bas = [P(-L, s * B, zb + 0.06), P(L, s * B, zb + 0.06), P(L, 0, z + h), P(-L, 0, z + h)]
        m.face(bas, "chaume", (0, 0, -1))
    for e in (-1, 1):                                  # tranche du chaume aux deux bouts
        a = [P(e * L, -B, zb + 0.05), P(e * L, 0, z + h), P(e * L, B, zb + 0.05), P(e * L, B, zb + 0.34), P(e * L, 0, z + h + 0.36), P(e * L, -B, zb + 0.34)]
        dehors = (P(e, 0, 0)[0] - cx, P(e, 0, 0)[1] - cy, 0)
        m.face([a[0], a[1], a[4], a[5]], "chaume", dehors)
        m.face([a[1], a[2], a[3], a[4]], "chaume", dehors)
    m.barre(P(-L - 0.05, 0, z + h + 0.34), P(L + 0.05, 0, z + h + 0.34), 0.2, "chaume", 8)
    for i in range(7):                                 # liens et baguettes du faîte
        l = -L * 0.9 + 1.8 * L * i / 6
        for s in (-1, 1):
            m.barre(P(l, 0, z + h + 0.56), P(l, s * 0.62, z + h + 0.56 - 0.62 * h / (B - deb) + 0.06), 0.035, "bois_brut", 5)
    return P, B, L, zb


def maison_communautaire(m, d, r):
    """La grande maison du village : murs de terre peints, chaume, porche, jarres. Le feu et le mât restent où ils étaient."""
    p.sol(m, r, 8.8, 8.4, irreg=0.08)
    W, D, cy, h0 = 6.0, 7.4, 2.75, 2.15
    # Soubassement de pierres, murs de torchis légèrement ventrus, bande peinte.
    m.boite((0, cy, 0.16), (W + 0.34, D + 0.34, 0.32), "roche", 0.08)
    m.boite((0, cy, 0.3 + (h0 - 0.3) * 0.5), (W, D, h0 - 0.3), "torchis", 0.1)
    for (dx, dy, tx, ty) in ((0, -1, W, 0.05), (0, 1, W, 0.05), (-1, 0, 0.05, D), (1, 0, 0.05, D)):
        m.boite((dx * W * 0.5, cy + dy * D * 0.5, 0.72), (tx, ty, 0.42), "camp")
    m.loft([[(x, y, z) for (x, z) in ((-W * 0.5, h0 - 0.05), (W * 0.5, h0 - 0.05), (0, h0 + 3.6))] for y in (cy - D * 0.5 + 0.04, cy + D * 0.5 - 0.04)], "torchis")
    P, B, L, zb = _chaume(m, r, 0, cy, W, D, h0, 3.7, 0.75, 6)
    # Ossature apparente : poteaux le long des murs, sablières, poteaux de faîte aux deux pignons.
    for s in (-1, 1):
        for i in range(6):
            y = cy - D * 0.5 + 0.25 + (D - 0.5) * i / 5
            m.barre((s * (W * 0.5 + 0.07), y, 0.05), (s * (W * 0.5 + 0.05), y, h0 - 0.12), 0.115, "bois_brut", 7, 0.1)
        m.barre((s * (W * 0.5 + 0.02), cy - D * 0.5 - 0.35, h0 - 0.08), (s * (W * 0.5 + 0.02), cy + D * 0.5 + 0.35, h0 - 0.08), 0.1, "bois_brut", 6)
        for e in (-1, 1):                              # fourche au faîte : les chevrons se croisent
            y = cy + e * (D * 0.5 + 0.42)
            m.barre((s * 0.62, y, h0 + 3.3), (-s * 0.72, y, h0 + 5.05), 0.095, "bois_taille", 7, 0.06)
    f = cy - D * 0.5
    for x in (-1.75, 0.0, 1.75):                       # pignon : potelets et entrait
        if x != 0.0:
            m.barre((x, f - 0.03, h0 - 0.1), (x, f - 0.03, h0 + 3.6 * (1 - abs(x) / (W * 0.5)) - 0.1), 0.08, "bois_brut", 6)
    m.barre((0, f - 0.03, h0 + 0.2), (0, f - 0.03, h0 + 3.7), 0.1, "bois_brut", 6)
    m.barre((-W * 0.5 - 0.1, f - 0.05, h0 - 0.02), (W * 0.5 + 0.1, f - 0.05, h0 - 0.02), 0.12, "bois_brut", 6)
    # Signes peints au pignon : soleil et épis.
    for i in range(12):
        a0, a1 = 2 * math.pi * i / 12, 2 * math.pi * (i + 0.5) / 12
        m.face([(0.95 + 0.42 * math.cos(a0), f - 0.012, h0 + 0.85 + 0.42 * math.sin(a0)), (0.95 + 0.42 * math.cos(a1), f - 0.012, h0 + 0.85 + 0.42 * math.sin(a1)),
                (0.95 + 0.2 * math.cos(a1), f - 0.012, h0 + 0.85 + 0.2 * math.sin(a1)), (0.95 + 0.2 * math.cos(a0), f - 0.012, h0 + 0.85 + 0.2 * math.sin(a0))], "camp", (0, -1, 0))
    for k in range(5):
        z = h0 + 0.5 + 0.2 * k
        for s in (-1, 1):
            m.face([(-0.95, f - 0.012, z), (-0.95 + s * 0.24, f - 0.012, z + 0.16), (-0.95 + s * 0.2, f - 0.012, z + 0.26), (-0.95, f - 0.012, z + 0.12)], "camp", (0, -1, 0))
    # Porte, encadrement de bois, natte relevée ; petites fenêtres.
    C = cotes(0, cy, W, D)
    p.huis(m, C[0], 0.0, 1.35, 1.8, "ombre", "bois_taille", 0.24, z=0.12)
    for (c, t) in ((C[1], -1.7), (C[1], 1.5), (C[3], -1.5), (C[3], 1.7)):
        p.huis(m, c, t, 0.5, 0.5, "ombre", "bois_taille", 0.18, z=1.15, bord=0.09)
    # Porche : quatre poteaux, toit de chaume plus bas, bancs de terre.
    yp = f - 1.05
    for x in (-1.75, -0.95, 0.95, 1.75):
        m.barre((x, yp, 0), (x, yp, 2.05), 0.11, "bois_brut", 7, 0.09)
        m.cylindre((x, yp, 1.05), 0.125, 0.3, "camp", 8)
    m.barre((-2.1, yp, 2.05), (2.1, yp, 2.05), 0.1, "bois_brut", 6)
    for k in range(3):
        t0, t1 = k / 3, min(1.0, (k + 1.25) / 3)
        def ligne(t, plus):
            return [(-2.35 + 4.7 * i / 12, yp - 0.5 + 1.6 * t, 1.86 + 0.75 * t + plus + r.uniform(-0.03, 0.02)) for i in range(13)]
        a, b, c = ligne(t0, 0.0), ligne(t0 + 0.02, 0.22), ligne(t1, 0.14)
        for i in range(12):
            m.face([a[i], a[i + 1], b[i + 1], b[i]], "chaume", (0, -1, 0.2))
            m.face([b[i], b[i + 1], c[i + 1], c[i]], "chaume", (0, -0.5, 1))
    m.face([(-2.35, yp - 0.5, 1.86), (2.35, yp - 0.5, 1.86), (2.35, f, 2.6), (-2.35, f, 2.6)], "chaume", (0, 0, -1))
    for s in (-1, 1):
        m.boite((s * 1.75, f - 0.45, 0.24), (1.15, 0.5, 0.48), "torchis", 0.08)
        m.face([(s * 2.35, yp - 0.5, 1.86), (s * 2.35, f, 2.6), (s * 2.35, f, 2.8), (s * 2.35, yp - 0.5, 2.08)], "chaume", (s, 0, 0))
    p.fanions(m, (-1.75, yp - 0.12, 1.98), (1.75, yp - 0.12, 1.98), 10, 0.36)
    # Autour : le même foyer, le même mât (la marque du joueur), les réserves.
    p.foyer(m, r, 0.0, -4.3, 0.95, d, False)
    for (a, b) in (((-2.5, -5.2), (-1.7, -6.4)), ((2.5, -5.2), (1.7, -6.4)), ((-2.9, -3.5), (-2.3, -2.6))):
        x, y = (a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5
        m.barre((*a, 0.34), (*b, 0.34), 0.17, "bois_taille", 8, 0.16)
        for q in (a, b):
            m.barre((q[0] * 0.8 + x * 0.2, q[1] * 0.8 + y * 0.2, 0), (q[0] * 0.8 + x * 0.2, q[1] * 0.8 + y * 0.2, 0.24), 0.13, "bois_brut", 6)
    m.barre((4.6, -4.0, 0), (4.6, -4.0, 5.2), 0.15, "bois_taille", 9, 0.09)
    for z in (1.0, 1.7, 2.4):
        m.cylindre((4.6, -4.0, z), 0.165, 0.2, "camp", 9)
    p.perche(m, (3.7, -4.0, 4.75), (5.5, -4.0, 4.75), 0.055)
    p.banniere(m, 4.6, -4.12, 4.7, 1.25, 2.1)
    for (dx, dy) in ((0.5, 0), (-0.5, 0), (0, 0.5), (0, -0.5)):
        p.rocher(m, r, (4.6 + dx * 0.7, -4.0 + dy * 0.7, 0.1), 0.24)
    for (x, y, h) in ((-5.7, -2.9, 1.15), (-5.0, -3.4, 0.9), (-6.2, -2.1, 0.95), (-5.35, -2.2, 0.7), (-4.5, -2.7, 0.55), (2.9, -2.35, 0.62), (3.35, -1.9, 0.45)):
        jarre(m, x, y, h)
    m.boule((-6.3, -3.5, 0.16), 0.5, "roche", 1, (1.25, 0.8, 0.5), 0.05, r)          # meule à grain, sa molette
    m.boule((-6.25, -3.5, 0.44), 0.15, "roche", 0, (1.6, 1.0, 0.7))
    p.tas_bois(m, r, -5.3, 1.0, 1.6, True, 90)
    p.tas_bois(m, r, -5.3, 3.0, 1.6, True, 90)
    for (x, y, q, c) in ((4.7, 0.2, 0.4, "chaume"), (5.25, 0.8, 0.34, "chaume"), (4.6, 1.2, 0.3, None), (5.4, -0.2, 0.28, None)):
        p.panier(m, x, y, q, 0.44, c)
    for s in (0, 1):                                                                 # claie tressée, le long du potager
        for i in range(7):
            m.barre((5.0 + 0.45 * i, 3.0 + 2.6 * s, 0), (5.0 + 0.45 * i, 3.0 + 2.6 * s, 0.72), 0.04, "bois_brut", 5)
        m.boite((6.35, 3.0 + 2.6 * s, 0.36), (2.8, 0.06, 0.5), "vannerie")
    for i in range(18):
        m.boule((5.25 + 0.44 * (i % 6), 3.6 + 0.7 * (i // 6), 0.14), 0.19, "feuillage_clair", 0, (1, 1, 0.8), 0.2, r)
    for (x, y, q) in ((-6.7, 4.6, 0.6), (-7.3, 3.4, 0.35), (4.3, 7.2, 0.45)):
        p.rocher(m, r, (x, y, q * 0.45), q)


def champ(m, d, r):
    """Champ : quatorze sillons profonds et droits, talus, haies de clayonnage. Les plants viennent du jeu."""
    n = 28
    p.sol(m, r, 4.95, 4.95, z=0.04, n=40, irreg=0.02)
    for k in range(14):
        x = -4.225 + 0.65 * k
        secs = []
        for i in range(n + 1):
            y = -4.45 + 8.9 * i / n
            e = 0.0 if i in (0, n) else 1.0
            w, h = 0.285 * (0.65 + 0.35 * e) * r.uniform(0.94, 1.06), 0.04 + 0.21 * e * r.uniform(0.88, 1.12)
            j = r.uniform(-0.02, 0.02)
            secs.append([(x - w + j, y, 0.02), (x - w * 0.45 + j, y, h * 0.85), (x + w * 0.1 + j, y, h), (x + w * 0.55 + j, y, h * 0.8), (x + w + j, y, 0.02)])
        m.loft(secs, "labour")
    for s in (-1, 1):                                  # clayonnage bas sur les côtés ; devant et derrière restent ouverts
        for i in range(9):
            y = -4.6 + 1.15 * i
            m.barre((s * 4.85, y, 0), (s * 4.85 + r.uniform(-0.03, 0.03), y, r.uniform(0.62, 0.74)), 0.045, "bois_brut", 5, 0.035)
        for (y0, y1) in ((-4.6, -1.2), (1.2, 4.6)):
            m.boite((s * 4.85, (y0 + y1) * 0.5, 0.31), (0.06, y1 - y0, 0.44), "vannerie")
        for y in (-4.85, 4.85):
            m.barre((s * 4.85, y, 0), (s * 4.85, y, 1.35), 0.07, "bois_taille", 6, 0.06)
            m.cylindre((s * 4.85, y, 1.1), 0.085, 0.24, "camp", 7)
    # Épouvantail, bottes liées, jarre d'eau.
    m.barre((-5.15, 3.1, 0), (-5.15, 3.1, 1.95), 0.05, "bois_brut", 5)
    m.barre((-5.15, 2.45, 1.4), (-5.15, 3.75, 1.4), 0.04, "bois_brut", 5)
    m.revolution([(0.05, 0.75), (0.24, 0.8), (0.2, 1.42), (0.06, 1.5)], (-5.15, 3.1, 0), "chaume", 8)
    m.boule((-5.15, 3.1, 1.72), 0.17, "vannerie", 1)
    for (x, y) in ((5.3, -2.9), (5.35, -3.45), (5.25, 3.3)):
        m.revolution([(0.26, 0.0), (0.15, 0.42), (0.17, 0.5), (0.34, 0.95), (0.0, 0.98)], (x, y, 0), "chaume", 9)
        m.cylindre((x, y, 0.45), 0.17, 0.07, "corde", 9)
    jarre(m, -5.2, -3.9, 0.6)


def enclos_elevage(m, d, r):
    """Enclos d'élevage : lisses de bois fendu, étable de terre et de chaume ouverte sur la cour, auges, foin, jarres de lait."""
    p.sol(m, r, 6.5, 6.4, irreg=0.04)
    R, N = 5.3, 26
    pts = [(x * k, y * k) for ((x, y), k) in zip(p.pieux_carres(R, 1.28, N), [r.uniform(0.994, 1.006) for _ in range(N)])]
    for (x, y) in pts:
        m.barre((x, y, -0.1), (x, y, r.uniform(1.18, 1.28)), 0.085, "bois_brut", 7, 0.075)
    for z in (0.35, 0.72, 1.07):
        for (a, b) in zip(pts, pts[1:]):
            m.barre((*a, z + r.uniform(-0.03, 0.03)), (*b, z + r.uniform(-0.03, 0.03)), 0.05, "bois_taille", 5, 0.045)
    a, b = pts[0], pts[-1]                             # portail à deux montants
    for q in (a, b):
        m.barre((q[0], q[1] - 0.06, 0), (q[0], q[1] - 0.06, 2.35), 0.12, "bois_taille", 8, 0.1)
        m.cylindre((q[0], q[1] - 0.06, 1.6), 0.14, 0.3, "camp", 8)
    m.barre((a[0] + 0.35, a[1] - 0.06, 2.3), (b[0] - 0.35, b[1] - 0.06, 2.3), 0.1, "bois_taille", 7)
    for z in (0.45, 0.85):
        m.barre((a[0] + 0.1, a[1] - 0.12, z), (b[0] - 0.1, b[1] - 0.12, z), 0.045, "bois_brut", 5)
    p.fanions(m, (a[0], a[1] - 0.16, 2.2), (b[0], b[1] - 0.16, 2.2), 7, 0.32)
    # Étable : trois murs de torchis, façade sur poteaux, chaume.
    W, D, cy = 6.6, 2.6, 3.15
    for (x, y, w, l) in ((0, cy + D * 0.5, W, 0.26), (-W * 0.5, cy, 0.26, D), (W * 0.5, cy, 0.26, D)):
        m.boite((x, y, 0.8), (w, l, 1.6), "torchis", 0.05)
        m.boite((x, y, 0.14), (w + 0.16, l + 0.16, 0.28), "roche", 0.05)
    m.boite((0, cy + 0.1, 0.05), (W - 0.3, D - 0.2, 0.08), "chaume")
    m.face([(-W * 0.5 + 0.14, cy + D * 0.5 - 0.15, 0.1), (W * 0.5 - 0.14, cy + D * 0.5 - 0.15, 0.1), (W * 0.5 - 0.14, cy + D * 0.5 - 0.15, 1.6), (-W * 0.5 + 0.14, cy + D * 0.5 - 0.15, 1.6)], "ombre", (0, -1, 0))
    for i in range(5):
        x = -W * 0.5 + W * i / 4
        m.barre((x, cy - D * 0.5, 0), (x, cy - D * 0.5, 1.75), 0.1, "bois_brut", 7, 0.085)
    m.barre((-W * 0.5 - 0.3, cy - D * 0.5, 1.7), (W * 0.5 + 0.3, cy - D * 0.5, 1.7), 0.09, "bois_brut", 6)
    for s in (-1, 1):
        m.loft([[(x, y, z) for (y, z) in ((cy - D * 0.5, 1.6), (cy + D * 0.5, 1.6), (cy, 2.75))] for x in (s * W * 0.5 - 0.1, s * W * 0.5 + 0.1)], "torchis")
    _chaume(m, r, 0, cy, W, D, 1.62, 1.35, 0.5, 4, "X", 20)
    p.auge(m, -3.6, -0.6, 2.0, 75)
    p.auge(m, 3.7, -0.4, 2.0, 100)
    p.meule(m, r, 4.0, -6.2, 0.75, 1.15)
    p.meule(m, r, 5.4, -6.0, 0.55, 0.85)
    for (x, y, h) in ((-2.2, -6.25, 0.72), (-2.85, -6.0, 0.58), (-2.5, -6.75, 0.46)):
        jarre(m, x, y, h)
    p.panier(m, -3.5, -6.3, 0.32, 0.36, "chaume")
    # Toison qui sèche sur sa perche.
    for x in (-4.7, -3.25):
        m.barre((x, -4.5, 0), (x, -4.5, 1.45), 0.05, "bois_brut", 5)
    m.barre((-4.8, -4.5, 1.42), (-3.15, -4.5, 1.42), 0.045, "bois_brut", 5)
    m.revolution([(0.0, -0.5), (0.1, -0.5), (0.13, 0.0), (0.1, 0.5), (0.0, 0.5)], (-3.95, -4.5, 1.44), "lin", 8, "X")
    for s in (-1, 1):
        g = [[(-4.4 + 0.18 * i, -4.5 + s * (0.1 + 0.05 * j), 1.46 - 0.27 * j + r.uniform(-0.03, 0.03) - (0.05 if i in (0, 5) else 0)) for i in range(6)] for j in range(4)]
        for j in range(3):
            for i in range(5):
                m.face([g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]], "lin", (0, s, 0.1))
