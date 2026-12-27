# Âge I — Préhistoire : les onze installations du référentiel civ-1, en deux niveaux de détail.
# Matières de l'âge : peaux, os, bois rond, pierre, silex, terre battue. Rien de droit, rien de scié,
# hauteur maximale 6 m ; le feu est le seul éclairage, l'ocre rouge la seule couleur (camp du joueur).

import math

import pieces as p
from pieces import pol


def abri_chasse(m, d, r):
    """Abri de chasse temporaire : auvent de branchages, lances prêtes, petit feu."""
    p.sol(m, r, 3.9, 3.3)
    Q = p.auvent(m, r, 0.0, 1.0, 4.2, 3.0, 2.0, d, "feuille_seche")
    m.boite((0.0, 1.0, 0.10), (3.0, 1.5, 0.14), "fourrure", 0.05 if d else 0.0)
    p.foyer(m, r, 0.4, -1.9, 0.48, d)
    p.lances(m, r, -2.8, -0.9, d, 3)
    p.tronc_assis(m, (1.7, -2.5), (2.6, -1.3), 0.15, d)
    if d:
        p.crane(m, 2.05, -0.62, 2.35, 0.7)
        for k in range(7):   # rameaux qui dépassent du bord
            x = -2.2 + 0.73 * k
            m.barre(Q(x, -1.5, 2.25), Q(x + r.uniform(-0.3, 0.3), -2.2, 2.55), 0.03, "bois_brut", 3, 0.008)
        p.panier(m, 2.6, 0.4, 0.26, 0.3)
        p.rocher(m, r, (-3.0, 1.8, 0.2), 0.45, detail=True)


def abri_prehistorique(m, d, r):
    """Abri préhistorique : hutte en os de mammouth couverte de peaux, entrée entre deux défenses."""
    p.sol(m, r, 4.2, 4.2)
    n = 16 if d else 9
    prof = [(3.05, 0.0), (3.0, 0.75), (2.7, 1.45), (2.05, 2.1), (1.15, 2.5), (0.35, 2.62)]
    if not d:
        prof = [prof[0], prof[2], prof[4]]
    ond = [r.uniform(-0.05, 0.05) for _ in range(n)]
    secs = [[(*pol(0, 0.35, R * (1 + ond[i]), 360.0 * (i + 0.5) / n), z * (1 + 0.5 * ond[(i * 5) % n])) for i in range(n)]
            for (R, z) in prof]
    m.loft(secs, "peau", fermer_debut=False)
    # Trou à fumée cerclé de fourrure.
    m.revolution([(0.62, 2.50), (0.60, 2.74), (0.36, 2.76), (0.34, 2.60)], (0, 0.35, 0), "fourrure", 10 if d else 6, fermer=False)
    m.cylindre((0, 0.35, 2.66), 0.36, 0.03, "ombre", 8)
    # Ceinture d'os empilés au pied (mandibules, omoplates).
    nb = 22 if d else 8
    for i in range(nb):
        a = 28 + (360 - 56) * i / (nb - 1)
        for k in range(2 if d else 1):
            x, y = pol(0, 0.35, 3.18 - 0.05 * k, a + k * 6)
            t = math.radians(a)
            m.boite((x, y, 0.2 + 0.36 * k), (0.72, 0.24, 0.32), "os", 0.09 if d else 0.0, t + r.uniform(-0.2, 0.2))
    # Côtes qui tiennent les peaux.
    for i in range(9 if d else 4):
        a = 40 + 280 * i / (8 if d else 3)
        pts = [(*pol(0, 0.35, R + 0.07, a + 3 * k), z + 0.03) for k, (R, z) in enumerate([(3.05, 0.3), (2.95, 0.9), (2.6, 1.6), (2.0, 2.15), (1.2, 2.5)])]
        for a0, b0 in zip(pts, pts[1:]):
            m.barre(a0, b0, 0.06, "os", 5 if d else 3, 0.055)
    # Porte : ombre, linteau, deux défenses croisées.
    m.loft([[(-0.85, -2.85, 0.0), (0.85, -2.85, 0.0), (0.72, -2.72, 1.35), (-0.72, -2.72, 1.35)],
            [(-0.8, -2.2, 0.0), (0.8, -2.2, 0.0), (0.68, -2.1, 1.42), (-0.68, -2.1, 1.42)]], "fourrure")
    m.face([(-0.62, -2.88, 0.02), (0.62, -2.88, 0.02), (0.52, -2.76, 1.22), (-0.52, -2.76, 1.22)], "ombre", (0, -1, 0))
    p.defense_os(m, -1.18, -3.05, 1.0, 0.0, 2.35, 0.14, d)
    p.defense_os(m, 1.18, -3.05, -1.0, 0.0, 2.35, 0.14, d)
    p.fanions(m, (-0.95, -3.12, 1.95), (0.95, -3.12, 1.95), 6 if d else 3, 0.42)
    if d:
        p.panier(m, -2.7, -3.0, 0.28, 0.34)
        p.tas_bois(m, r, 2.9, -2.7, 1.1, True, 20)
        for (x, y) in ((-3.6, 0.6), (3.5, 1.5), (-3.2, 2.6)):
            p.rocher(m, r, (x, y, 0.14), 0.32)


def atelier_lithique(m, d, r):
    """Atelier lithique : auvent de peau, enclume de pierre, blocs de silex et éclats."""
    p.sol(m, r, 4.2, 3.9)
    p.auvent(m, r, -0.4, 1.4, 4.8, 3.0, 2.3, d, "peau")
    p.rocher(m, r, (-0.3, -0.9, 0.30), 0.72, ech=(1.25, 0.85, 0.5), detail=d)      # enclume
    p.rocher(m, r, (1.5, -1.4, 0.24), 0.5, ech=(1.0, 0.9, 0.55), detail=d)
    # Réserve de rognons de silex.
    for i in range(14 if d else 4):
        a, q = r.uniform(0, 360), r.uniform(0.0, 0.62)
        x, y = pol(2.7, 0.5, q, a)
        m.boule((x, y, 0.16 + (0.62 - q) * 0.45), r.uniform(0.17, 0.27), "silex", 0, (1.1, 0.9, 0.8), 0.18, r)
    if d:
        for i in range(34):                                                       # éclats
            a, q = r.uniform(0, 360), 0.5 + abs(r.gauss(0, 0.7))
            x, y = pol(-0.2, -1.2, q, a)
            t, s = r.uniform(0, 6.28), r.uniform(0.05, 0.13)
            m.face([(x + s * math.cos(t), y + s * math.sin(t), 0.05), (x + s * math.cos(t + 2.2), y + s * math.sin(t + 2.2), 0.05),
                    (x + s * 1.3 * math.cos(t + 4), y + s * 1.3 * math.sin(t + 4), 0.09)], "silex", (0, 0, 1))
        for (x, y, a) in ((-0.5, -0.95, 30), (0.1, -0.8, -40)):                    # bifaces finis
            t = math.radians(a)
            m.barre((x, y, 0.68), (x + 0.32 * math.cos(t), y + 0.32 * math.sin(t), 0.70), 0.08, "silex", 4, 0.004)
        p.peau_tendue(m, -3.1, -0.7, 1.25, 1.6, -35, True)
    p.tronc_assis(m, (-1.5, -2.3), (0.2, -2.7), 0.18, d)
    p.lances(m, r, 2.0, 2.1, d, 4)


def camp_peche(m, d, r):
    """Camp de pêche : demi-tente, claies à poisson, pirogue creusée, nasses."""
    p.sol(m, r, 4.4, 4.0)
    p.auvent(m, r, -1.6, 2.0, 3.6, 2.6, 1.9, d, "peau_claire")
    p.claie(m, r, 1.9, 1.6, 2.9, 1.9, 0, d, "poisson")
    # Pirogue : tronc évidé, effilé aux deux bouts.
    k = 9 if d else 5
    def coque(l, h, creux):
        secs = []
        for i in range(k):
            t = i / (k - 1)
            e = math.sin(math.pi * t) ** 0.45 if 0 < t < 1 else 0.0
            x = -2.7 + 5.4 * t
            w = max(0.03, l * e)
            z0 = 0.10 + 0.24 * (1 - e) + creux * e
            z1 = h + 0.26 * (2 * t - 1) ** 4
            secs.append([(x, -2.6 - w, z1), (x, -2.6 - w * 0.72, z0 + (z1 - z0) * 0.3), (x, -2.6, z0), (x, -2.6 + w * 0.72, z0 + (z1 - z0) * 0.3),
                         (x, -2.6 + w, z1)])
        return secs
    ext, inte = coque(0.44, 0.62, 0.0), coque(0.34, 0.62, 0.12)
    for i in range(k - 1):
        for j in range(4):
            q = [ext[i][j], ext[i][j + 1], ext[i + 1][j + 1], ext[i + 1][j]]
            c = [sum(v[c_] for v in q) / 4 for c_ in range(3)]
            m.face(q, "bois_brut", (0, c[1] + 2.6, c[2] - 0.6))
            q = [inte[i][j], inte[i][j + 1], inte[i + 1][j + 1], inte[i + 1][j]]
            m.face(q, "bois_taille", (0, -(c[1] + 2.6), 1.0))
        for j in (0, 4):
            m.face([ext[i][j], ext[i + 1][j], inte[i + 1][j], inte[i][j]], "bois_taille", (0, 0, 1))
    m.barre((-1.6, -2.75, 0.66), (1.3, -2.2, 0.72), 0.03, "bois_taille", 4)         # pagaie
    m.boite((1.5, -2.16, 0.73), (0.5, 0.17, 0.03), "camp", 0.0, 0.19)
    p.foyer(m, r, -0.6, -0.6, 0.42, d)
    if d:
        for (x, y, rr) in ((3.4, -0.6, 0.3), (3.0, -1.2, 0.24)):
            p.panier(m, x, y, rr, 0.36, "poisson")
        # Filet tendu entre deux perches.
        A, B = (-3.7, -0.9), (-2.4, -1.5)
        for q in (A, B):
            p.perche(m, (*q, 0), (*q, 1.7), 0.045)
        for i in range(9):
            t = i / 8
            x, y = A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t
            m.barre((x, y, 1.55 - 0.25 * math.sin(math.pi * t)), (x, y, 0.15), 0.009, "corde", 3)
        for j in range(6):
            pts = [(A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t, 1.55 - 0.27 * j - 0.25 * (1 - j / 6) * math.sin(math.pi * t))
                   for t in (0, 0.33, 0.66, 1)]
            for a, b in zip(pts, pts[1:]):
                m.barre(a, b, 0.009, "corde", 3)


def camp_tribal(m, d, r):
    """Camp tribal (terrain 2 × 2) : grande tente, trois tentes, feu central, totem du joueur, pieux."""
    p.sol(m, r, 10.2, 9.8)
    p.tente(m, r, 0.0, 5.3, 3.5, 5.6, d, "peau", 0, 11)
    p.tente(m, r, -6.2, 1.4, 2.4, 3.9, d, "peau_claire", 65, 9)
    p.tente(m, r, 6.2, 1.8, 2.5, 4.1, d, "peau", -65, 9)
    p.tente(m, r, -5.3, -5.2, 2.2, 3.6, d, "peau", 130, 9)
    p.foyer(m, r, 0.0, -1.6, 1.05, d)
    for (a, b) in (((-2.6, -2.6), (-1.7, -4.0)), ((2.6, -2.6), (1.7, -4.0)), ((-2.7, -0.5), (-1.9, 0.6))):
        p.tronc_assis(m, a, b, 0.2, d)
    # Totem : mât gravé d'ocre, crâne, bannière de peau aux couleurs du joueur.
    m.barre((3.4, -6.6, 0), (3.4, -6.6, 4.3), 0.17, "bois_brut", 8 if d else 5, 0.12)
    for z in (1.2, 1.9, 2.6):
        m.cylindre((3.4, -6.6, z), 0.185, 0.22, "camp", 8 if d else 5)
    p.perche(m, (2.3, -6.6, 3.7), (4.5, -6.6, 3.7), 0.06, n=5 if d else 3)
    for s in (-1, 1):
        n_ = [(3.4 + s * 0.75 - 0.32, 3.66), (3.4 + s * 0.75 + 0.32, 3.66), (3.4 + s * 0.75 + 0.28, 2.5), (3.4 + s * 0.75, 2.2), (3.4 + s * 0.75 - 0.28, 2.5)]
        m.face([(x, -6.62, z) for (x, z) in n_], "camp", (0, -1, 0))
        m.face([(x, -6.58, z) for (x, z) in n_], "camp", (0, 1, 0))
    p.crane(m, 3.4, -6.6, 4.5, 1.25, d)
    p.claie(m, r, 6.4, -4.4, 3.0, 1.9, 75, d)
    # Pieux au bord du camp, côté rue.
    pts = []
    for i in range(9 if d else 5):
        a = -78 + 40 * i / (8 if d else 4)
        x, y = pol(0, 0, 9.3, a)
        pts.append((x, y, x / 9.3, y / 9.3))
    for i in range(5 if d else 3):
        a = 40 + 30 * i / (4 if d else 2)
        x, y = pol(0, 0, 9.5, a)
        pts.append((x, y, x / 9.5, y / 9.5))
    p.pieux(m, r, pts, d)
    p.lances(m, r, 3.3, 1.6, d, 5)
    if d:
        p.tas_bois(m, r, -2.6, 2.2, 1.3, True, 15)
        p.peau_tendue(m, 7.6, -1.6, 1.4, 1.8, -60)
        for (x, y, c) in ((2.4, 0.8, "baie"), (-3.2, -2.0, None), (4.4, 4.4, None)):
            p.panier(m, x, y, 0.32, 0.36, c)
        for (x, y, q) in ((8.3, 5.6, 0.7), (7.6, 6.6, 0.45), (-8.4, 5.2, 0.8), (-8.7, -1.6, 0.4)):
            p.rocher(m, r, (x, y, q * 0.45), q)


def foyer_communautaire(m, d, r):
    """Foyer communautaire : grand feu, bancs de troncs, pierres dressées, broche."""
    p.sol(m, r, 4.4, 4.4)
    p.foyer(m, r, 0, 0, 1.15, d)
    for i in range(5):
        a = 36 + 72 * i
        x0, y0 = pol(0, 0, 2.7, a - 16)
        x1, y1 = pol(0, 0, 2.7, a + 16)
        if a != 180:
            p.tronc_assis(m, (x0, y0), (x1, y1), 0.19, d)
            if d and i % 2 == 0:
                xm, ym = pol(0, 0, 2.7, a)
                m.boite((xm, ym, 0.37), (0.75, 0.5, 0.07), "fourrure", 0.03, math.radians(a))
    # Broche au-dessus du feu.
    for s in (-1, 1):
        p.perche(m, (s * 1.7, 0.35, 0), (s * 1.42, 0, 1.75), 0.06, n=5 if d else 3)
        p.perche(m, (s * 1.7, -0.35, 0), (s * 1.42, 0, 1.75), 0.06, n=5 if d else 3)
    m.barre((-1.8, 0, 1.55), (1.8, 0, 1.55), 0.04, "bois_taille", 5 if d else 3)
    m.boule((0, 0, 1.52), 0.21, "viande", 1 if d else 0, (2.1, 0.9, 0.9), 0.10, r)
    # Trois pierres dressées au fond, marquées d'ocre.
    for (x, h, w) in ((-1.5, 1.9, 0.55), (0.0, 2.6, 0.7), (1.5, 2.0, 0.55)):
        y = 3.75 - abs(x) * 0.22
        k = [r.uniform(-0.08, 0.08) for _ in range(8)]
        secs = []
        for (t, f) in ((0, 1.0), (0.45, 0.95), (0.85, 0.72), (1.0, 0.4)):
            secs.append([(x + w * f * (0.62 + k[j]) * math.cos(j * math.pi / 3) + k[6] * t, y + w * f * (0.42 + k[j]) * math.sin(j * math.pi / 3), h * t)
                         for j in range(6)])
        m.loft(secs, "roche")
        for (t0, t1, f0, f1) in ((0.50, 0.57, 0.925, 0.885), (0.62, 0.65, 0.855, 0.835)):   # ceintures d'ocre
            m.loft([[(x + w * f * 1.04 * (0.62 + k[j]) * math.cos(j * math.pi / 3) + k[6] * t, y + w * f * 1.04 * (0.42 + k[j]) * math.sin(j * math.pi / 3), h * t)
                     for j in range(6)] for (t, f) in ((t0, f0), (t1, f1))], "camp", False, False)
    if d:
        p.tas_bois(m, r, -3.4, 1.9, 1.3, True, 70)
        p.panier(m, 3.5, 1.2, 0.3, 0.34, "baie")


def collecte(m, d, r):
    """Installation légère de collecte : paniers pleins, table basse, arbustes à baies."""
    p.sol(m, r, 3.8, 3.4)
    p.auvent(m, r, 0.9, 1.7, 3.2, 2.2, 1.8, d, "feuille_seche")
    for (x, y, q) in ((-2.6, 1.9, 0.85), (-3.3, 0.7, 0.62), (3.6, 1.9, 0.7)):
        m.boule((x, y, q * 0.7), q, "feuillage", 1 if d else 0, (1, 1, 0.85), 0.2, r)
        if d:
            for _ in range(13):
                a, e = r.uniform(0, 6.28), r.uniform(0.1, 1.2)
                m.boule((x + q * math.cos(a) * math.cos(e), y + q * math.sin(a) * math.cos(e), q * 0.7 + q * 0.85 * math.sin(e)), 0.055, "baie", 0)
    # Claie basse où l'on trie la récolte.
    for (x, y) in ((-1.5, -1.6), (0.9, -1.6), (-1.5, -0.5), (0.9, -0.5)):
        p.perche(m, (x, y, 0), (x, y, 0.62), 0.05, n=5 if d else 3)
    m.boite((-0.3, -1.05, 0.62), (2.8, 1.4, 0.07), "vannerie")
    if d:
        for i in range(26):
            x, y = r.uniform(-1.5, 0.9), r.uniform(-1.6, -0.5)
            m.boule((x, y, 0.70), r.uniform(0.045, 0.075), "baie" if x < -0.4 else "feuillage_clair", 0)
    for k, (x, y, c) in enumerate(((1.9, -1.3, "baie"), (2.6, -0.8, "feuillage_clair"), (2.4, -1.9, "baie"), (-2.5, -1.4, "feuille_seche"))):
        if d or k < 2:
            p.panier(m, x, y, 0.34, 0.4, c, d)
    p.perche(m, (-3.2, -1.9, 0), (-3.2, -1.9, 1.9), 0.05, n=5 if d else 3)
    m.face([(-3.2, -1.93, 1.85), (-2.6, -1.93, 1.72), (-3.2, -1.93, 1.3)], "camp", (0, -1, 0))
    m.face([(-3.2, -1.90, 1.85), (-2.6, -1.90, 1.72), (-3.2, -1.90, 1.3)], "camp", (0, 1, 0))


def poste_observation(m, d, r):
    """Poste d'observation naturel : rocher élevé, tronc à encoches, coupe-vent, feu d'alerte."""
    p.sol(m, r, 4.4, 4.2)
    # Éperon rocheux : trois blocs empilés, sommet plat.
    for (x, y, rr, h, z0, g) in ((0.3, 0.9, 3.0, 2.3, 0.0, 9), (0.6, 1.3, 2.25, 2.0, 1.9, 8), (0.7, 1.4, 1.75, 1.3, 3.5, 8)):
        k = [r.uniform(-0.16, 0.12) for _ in range(g)]
        prof = ((0.0, 1.04), (0.35, 1.0), (0.8, 0.93), (1.0, 0.80)) if d else ((0.0, 1.04), (1.0, 0.82))
        m.loft([[(x + rr * (f + k[j] * (1 if i % 2 else 0.7)) * math.cos(2 * math.pi * j / g), y + rr * 0.9 * (f + k[(j + 3) % g]) * math.sin(2 * math.pi * j / g),
                  z0 + h * t) for j in range(g)] for i, (t, f) in enumerate(prof)], "roche")
    for (x, y, q) in ((-2.9, -0.9, 0.8), (3.1, -0.8, 0.7), (-2.1, -2.2, 0.45), (2.2, -1.9, 0.5)):
        p.rocher(m, r, (x, y, q * 0.4), q, detail=d)
    # Tronc à encoches pour monter.
    a, b = (-1.5, -2.9, 0.0), (-0.1, 0.1, 4.9)
    m.barre(a, b, 0.17, "bois_brut", 7 if d else 4, 0.13)
    if d:
        for i in range(9):
            t = 0.08 + 0.1 * i
            c = [a[k] + (b[k] - a[k]) * t for k in range(3)]
            m.boite((c[0], c[1] - 0.10, c[2] + 0.10), (0.34, 0.16, 0.07), "bois_taille")
    # Sommet : coupe-vent de peaux, feu, fanion.
    z = 4.8
    for (x, y) in ((-0.4, 2.3), (0.8, 2.75), (1.95, 2.2)):
        p.perche(m, (x, y, z - 0.2), (x, y - 0.12, z + 1.75), 0.05, n=5 if d else 3)
    for (A, B) in (((-0.4, 2.3), (0.8, 2.75)), ((0.8, 2.75), (1.95, 2.2))):
        q = [(A[0], A[1], z), (B[0], B[1], z), (B[0], B[1] - 0.1, z + 1.5), (A[0], A[1] - 0.1, z + 1.5)]
        m.face(q, "peau", (0, -1, 0))
        m.face([(x, y + 0.05, zz) for (x, y, zz) in q], "peau_claire", (0, 1, 0))
    p.perche(m, (1.95, 1.2, z - 0.2), (1.95, 1.2, z + 2.7), 0.045, n=5 if d else 3)
    for s, o in ((-1, 0.0), (1, 0.03)):
        m.face([(1.95, 1.2 + o, z + 2.6), (0.85, 1.2 + o, z + 2.3), (1.95, 1.2 + o, z + 1.95)], "camp", (0, s, 0))
    m.cylindre((0.7, 0.9, z + 0.05), 0.34, 0.10, "cendre", 8)
    m.cylindre((0.7, 0.9, z + 0.12), 0.2, 0.05, "braise", 7)
    for i in range(3 if d else 1):
        x, y = pol(0.7, 0.9, 0.0 if i == 0 else 0.12, 140 * i)
        m.revolution([(0.03, z + 0.1), (0.11, z + 0.3), (0.05, z + 0.55), (0.0, z + 0.8 - 0.15 * i)], (x, y, 0), "flamme", 5 if d else 3)


def campement_temporaire(m, d, r):
    """Zone de campement temporaire : deux petites tentes, un feu, des ballots prêts au départ."""
    p.sol(m, r, 4.4, 4.0)
    p.tente(m, r, -2.1, 1.7, 1.85, 3.0, d, "peau", 35, 7)
    p.tente(m, r, 2.1, 1.9, 1.75, 2.8, d, "peau_claire", -30, 7, bande=False)
    p.foyer(m, r, 0.0, -1.5, 0.5, d)
    p.tronc_assis(m, (-1.7, -2.4), (-0.5, -3.0), 0.16, d)
    # Travois : deux perches traînées, chargées de peaux roulées.
    for s in (-1, 1):
        p.perche(m, (3.4 + s * 0.55, -2.9, 0.05), (3.4 + s * 0.12, -0.4, 0.95), 0.05, n=5 if d else 3)
    for k in range(3 if d else 1):
        y = -2.4 + 0.42 * k
        m.barre((2.95, y, 0.38 + 0.13 * k), (3.85, y, 0.38 + 0.13 * k), 0.17, ("fourrure", "peau", "peau_claire")[k], 8 if d else 5)
    if d:
        p.panier(m, -3.4, -1.0, 0.28, 0.32, "baie")
        p.tas_bois(m, r, 1.3, -2.9, 0.9, True, -20)


def sechage(m, d, r):
    """Zone de conservation et de séchage : trois claies, fumoir, réserve perchée."""
    p.sol(m, r, 4.4, 4.1)
    p.claie(m, r, -1.8, -2.2, 3.2, 1.95, 0, d, "viande")
    p.claie(m, r, -1.8, -0.2, 3.2, 1.95, 0, d, "poisson")
    # Fumoir : trépied habillé de peaux, feu couvert.
    p.tente(m, r, 2.3, -1.4, 1.15, 2.5, d, "peau_claire", 0, 5, bande=False)
    # Réserve perchée, hors de portée des animaux.
    for (x, y) in ((0.6, 1.7), (3.0, 1.7), (0.6, 3.3), (3.0, 3.3)):
        p.perche(m, (x, y, 0), (x + (1.8 - x) * 0.12, y, 2.35), 0.09, n=6 if d else 4)
    for k in range(9 if d else 4):
        x = 0.45 + 2.7 * k / (8 if d else 3)
        p.perche(m, (x, 1.4, 2.3), (x, 3.6, 2.3), 0.09, n=5 if d else 3)
    secs = [[(1.8 + a * k, 2.5 + b * k, z) for (a, b) in ((-1.15, -0.85), (1.15, -0.85), (1.25, 0.0), (1.15, 0.85), (-1.15, 0.85), (-1.25, 0.0))]
            for (k, z) in ((1.0, 2.40), (1.04, 2.8), (0.78, 3.25), (0.25, 3.45))]
    m.loft(secs, "peau")
    p.fanions(m, (0.75, 1.60, 2.75), (2.85, 1.60, 2.75), 6 if d else 3, 0.34)
    m.barre((0.0, 1.0, 0.0), (0.75, 1.55, 2.4), 0.09, "bois_brut", 6 if d else 4)
    if d:
        for (x, y) in ((-3.5, 1.4), (-2.8, 1.9), (-3.5, 2.3)):
            p.panier(m, x, y, 0.33, 0.42, "viande" if y < 1.5 else None)
        p.tas_bois(m, r, -1.4, 2.4, 1.3, True)


def preparation(m, d, r):
    """Zone de préparation des aliments : meules, dalle de découpe, feu et broche, peaux au cadre."""
    p.sol(m, r, 4.3, 4.0)
    p.auvent(m, r, -1.7, 2.0, 3.8, 2.6, 2.1, d, "peau")
    p.foyer(m, r, 1.8, 0.4, 0.62, d)
    for s in (-1, 1):
        p.perche(m, (1.8 + s * 0.95, 0.65, 0), (1.8 + s * 0.8, 0.4, 1.25), 0.05, n=5 if d else 3)
        p.perche(m, (1.8 + s * 0.95, 0.15, 0), (1.8 + s * 0.8, 0.4, 1.25), 0.05, n=5 if d else 3)
    m.barre((0.75, 0.4, 1.14), (2.85, 0.4, 1.14), 0.03, "bois_taille", 4)
    m.boule((1.8, 0.4, 1.12), 0.15, "viande", 1 if d else 0, (1.8, 0.85, 0.85), 0.08, r)
    # Dalle de découpe sur deux blocs.
    for x in (-1.9, -0.6):
        p.rocher(m, r, (x, -1.7, 0.2), 0.34, detail=False)
    m.boite((-1.25, -1.7, 0.50), (2.1, 0.95, 0.17), "roche", 0.05 if d else 0.0)
    if d:
        for (x, y, e) in ((-1.7, -1.75, 0.18), (-1.0, -1.6, 0.14)):
            m.boule((x, y, 0.66), e, "viande", 0, (1.4, 0.9, 0.6), 0.1, r)
        m.barre((-0.55, -1.9, 0.62), (-0.35, -1.55, 0.62), 0.05, "silex", 4, 0.004)
        for (x, y) in ((1.0, -2.3), (2.2, -2.0)):                      # meules dormantes et molettes
            m.boule((x, y, 0.16), 0.42, "roche", 1, (1.2, 0.8, 0.45), 0.06, r)
            m.boule((x + 0.05, y, 0.38), 0.13, "roche", 0, (1.5, 1.0, 0.7))
        p.peau_tendue(m, 3.3, 2.3, 1.4, 1.8, 25)
    for k, (x, y, c) in enumerate(((3.1, -1.0, "feuille_seche"), (3.5, -1.8, "baie"), (-3.6, -0.6, None))):
        if d or k < 1:
            p.panier(m, x, y, 0.31, 0.36, c, d)


MODELES = [   # identifiant civ-1, nom, terrain (cases), fonction
    ("AGE01_BAT_CAMP_TRIBAL", "Camp tribal", (2, 2), camp_tribal),
    ("AGE01_BAT_ABRI_PREHISTORIQUE", "Abri préhistorique", (1, 1), abri_prehistorique),
    ("AGE01_BAT_FOYER_COMMUNAUTAIRE", "Foyer communautaire", (1, 1), foyer_communautaire),
    ("AGE01_BAT_ATELIER_LITHIQUE", "Atelier lithique", (1, 1), atelier_lithique),
    ("AGE01_BAT_CAMP_PECHE", "Camp de pêche", (1, 1), camp_peche),
    ("AGE01_BAT_ABRI_CHASSE_TEMPORAIRE", "Abri de chasse temporaire", (1, 1), abri_chasse),
    ("AGE01_BAT_INSTALLATION_LEGERE_COLLECTE", "Installation légère de collecte", (1, 1), collecte),
    ("AGE01_BAT_POSTE_OBSERVATION_NATUREL", "Poste d'observation naturel", (1, 1), poste_observation),
    ("AGE01_BAT_ZONE_CAMPEMENT_TEMPORAIRE", "Zone de campement temporaire", (1, 1), campement_temporaire),
    ("AGE01_BAT_ZONE_CONSERVATION_SECHAGE_ALIMENTS", "Zone de conservation et de séchage", (1, 1), sechage),
    ("AGE01_BAT_ZONE_PREPARATION_ALIMENTS", "Zone de préparation des aliments", (1, 1), preparation),
]
