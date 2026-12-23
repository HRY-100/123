# La lignée : le même logement, sur le même terrain (une case), du premier au douzième âge.
# Sert d'étalon : matières, silhouette, hauteur, place de la couleur du joueur (entrée et sommet).

import math

import commun
import pieces as p
from age01 import abri_prehistorique
from commun import cotes, _piece_sur_cote as sur
from pieces import pol


def age02(m, d, r):
    """Maison longue : torchis sur poteaux, chaume épais, pignon sur rue, jarres, potager clos."""
    p.sol(m, r, 5.0, 5.0)
    W, D, cy = 4.9, 7.0, 0.7
    m.boite((0, cy, 0.95), (W, D, 1.9), "torchis", 0.06 if d else 0)
    p.toit(m, 0, cy, W, D, 1.85, 3.7, "chaume", 0.75, 0.42, "Y", 0, "torchis")
    C = cotes(0, cy, W, D)
    for s in (-1, 1):                                                         # poteaux porteurs apparents
        for i in range(6 if d else 0):
            y = -2.75 + 1.38 * i
            p.perche(m, (s * 2.52, y, 0), (s * 2.52, y, 1.75), 0.09, n=6)
        p.perche(m, (s * 0.95, -2.95, 0), (s * 0.95, -2.95, 4.0), 0.11, n=6 if d else 4)
        for y in (-2.72, 4.12):                                               # bois croisés au faîte
            p.perche(m, (s * 0.42, y - 0.45, 4.95), (-s * 0.62, y - 0.45, 6.75), 0.08, n=6 if d else 3)
    p.perche(m, (0, -2.95, 2.0), (0, -2.95, 5.2), 0.12, n=6 if d else 4)
    p.perche(m, (-2.3, -2.93, 2.02), (2.3, -2.93, 2.02), 0.10, n=6 if d else 4)
    p.huis(m, C[0], 0.0, 1.2, 1.72, "ombre", "bois_taille", 0.2)
    p.fanions(m, (-1.75, -3.12, 2.15), (1.75, -3.12, 2.15), 9 if d else 4, 0.42)
    for k, (x, y, h) in enumerate(((1.7, -3.7, 0.95), (2.35, -3.4, 0.72), (2.3, -4.05, 0.55), (-1.6, -3.5, 0.8))):
        if d or k < 1:                                                        # jarres
            m.revolution([(h * 0.2, 0), (h * 0.42, h * 0.45), (h * 0.36, h * 0.75), (h * 0.18, h * 0.88), (h * 0.24, h)], (x, y, 0.03), "argile", 10 if d else 6)
    for i in range(7 if d else 3):                                            # clayonnage du potager
        y = -1.6 + (3.6 * i / 6 if d else 1.8 * i)
        p.perche(m, (-4.7, y, 0), (-4.7, y, 0.75), 0.045, n=4)
    m.boite((-4.7, 0.2, 0.36), (0.06, 3.7, 0.5), "vannerie")
    if d:
        for i in range(14):
            m.boule((-4.2 + 0.6 * (i % 2), -1.4 + 0.52 * (i // 2), 0.12), 0.18, "feuillage_clair", 0, (1, 1, 0.8), 0.2, r)
        p.tas_bois(m, r, 3.7, 1.4, 1.5, True, 90)
        p.panier(m, 3.4, -1.0, 0.3, 0.34, "chaume")


def age03(m, d, r):
    """Domus : murs ocre à soubassement rouge, tuiles basses, portique de marbre, cour plantée."""
    m.boite((0, 0, 0.06), (10.4, 10.0, 0.12), "sol")
    n = 12 if d else 6
    def aile(cx, cy, w, h_, z=3.3):
        m.boite((cx, cy, z * 0.5 + 0.1), (w, h_, z), "enduit_ocre")
        m.boite((cx, cy, 0.65), (w + 0.06, h_ + 0.06, 1.1), "enduit_rouge")
    aile(0, 3.4, 9.6, 2.8, 3.9)
    aile(-3.6, 0.0, 2.4, 4.2)
    aile(3.6, 0.0, 2.4, 4.2)
    aile(0, -2.6, 9.6, 1.6)
    p.toit(m, 0, 3.4, 9.6, 2.8, 4.0, 0.85, "tuile_ocre", 0.35, 0.14, "X", 1.3)
    p.toit(m, -3.6, 0.0, 2.4, 4.4, 3.4, 0.6, "tuile_ocre", 0.2, 0.12, "Y")
    p.toit(m, 3.6, 0.0, 2.4, 4.4, 3.4, 0.6, "tuile_ocre", 0.2, 0.12, "Y")
    p.toit(m, 0, -3.0, 9.6, 3.0, 3.45, 0.75, "tuile_ocre", 0.3, 0.14, "X", 0, "enduit_ocre")
    m.boite((0, -4.25, 3.25), (9.6, 0.5, 0.42), "marbre")                     # architrave
    m.boite((0, -4.0, 0.16), (9.9, 1.5, 0.22), "marbre")
    for i in range(6):
        if i in (2, 3) and not d:
            pass
        x = -4.5 + 1.8 * i
        m.revolution([(0.30, 0.26), (0.30, 0.36), (0.22, 0.44), (0.235, 1.4), (0.18, 2.80), (0.29, 2.95), (0.29, 3.05)], (x, -4.25, 0), "marbre", n)
    C = cotes(0, -2.6, 9.6, 1.6)
    p.huis(m, C[0], 0, 1.5, 2.4, "bois_taille", "marbre", 0.2, 0.1, 0.2)
    for s in (-1, 1):
        p.banniere(m, s * 1.8, -3.46, 3.0, 0.7, 1.9)
    m.boite((0, -4.52, 3.27), (9.6, 0.04, 0.14), "camp")
    m.boite((0, 0, 0.14), (4.4, 3.4, 0.05), "herbe")                          # atrium et bassin
    m.boite((0, 0.1, 0.24), (2.0, 1.4, 0.18), "marbre")
    m.boite((0, 0.1, 0.335), (1.7, 1.1, 0.02), "eau")
    if d:
        for (x, y) in ((-1.7, 1.2), (1.7, 1.2), (-1.7, -1.1), (1.7, -1.1)):   # cyprès de la cour
            m.revolution([(0.05, 0.1), (0.30, 0.7), (0.26, 2.2), (0.0, 4.3)], (x, y, 0), "feuillage_fonce", 7)
        for x in (-3.0, 3.0):
            sur(m, C[0], x, 2.2, 0.5, 0.7, 0.03, 0.03, "ombre")
            m.revolution([(0.12, 0.27), (0.3, 0.6), (0.24, 0.95), (0.12, 1.05), (0.17, 1.15)], (x * 0.45, -3.8, 0), "argile", 10)


def age04(m, d, r):
    """Maison de bourg : soubassement de moellons, étages à pans de bois en encorbellement, toit raide."""
    p.sol(m, r, 5.3, 5.2, "terre_battue")
    W, D = 6.4, 7.6
    m.boite((0, 0.3, 1.5), (W, D, 3.0), "moellons")
    def etage(w, dd, z0, z1, cy):
        m.boite((0, cy, (z0 + z1) * 0.5), (w, dd, z1 - z0), "enduit_chaux")
        for (k, c) in enumerate(cotes(0, cy, w, dd)):
            L = c[2]
            sur(m, c, 0, z0 + 0.12, L + 0.1, 0.24, 0.06, 0.12, "bois_sombre")
            sur(m, c, 0, z1 - 0.1, L + 0.1, 0.2, 0.05, 0.10, "bois_sombre")
            if not d:
                continue
            nb = int(L // 1.25)
            for i in range(nb + 1):
                sur(m, c, -L * 0.5 + L * i / nb, (z0 + z1) * 0.5, 0.17, z1 - z0, 0.045, 0.08, "bois_sombre")
            for i in (0, nb - 1):                                             # croix de Saint-André
                t0, t1 = -L * 0.5 + L * i / nb, -L * 0.5 + L * (i + 1) / nb
                for (a, b) in ((t0, t1), (t1, t0)):
                    m.barre(commun._P(c, a, z0 + 0.2, 0.0), commun._P(c, b, z1 - 0.2, 0.0), 0.075, "bois_sombre", 4)
    etage(W + 0.5, D + 0.7, 3.0, 5.7, 0.2)
    p.toit(m, 0, 0.0, W + 0.9, D + 1.1, 5.75, 4.3, "tuile_ocre", 0.35, 0.2, "Y", 0, None)
    # Pignon sur rue à pans de bois.
    for y in (-4.05, 4.05):
        m.loft([[(x, yy, z) for (x, z) in ((-3.45, 5.7), (3.45, 5.7), (0, 9.75))] for yy in (y, y - math.copysign(0.4, y))], "enduit_chaux")
        if d:
            for (a, b) in (((-3.4, 5.8), (0, 9.7)), ((3.4, 5.8), (0, 9.7)), ((0, 5.8), (0, 9.6)), ((-1.75, 7.6), (1.75, 7.6)), ((-1.7, 5.8), (0, 7.6)), ((1.7, 5.8), (0, 7.6))):
                m.barre((a[0], y, a[1]), (b[0], y, b[1]), 0.10, "bois_sombre", 4)
    C0, C1 = cotes(0, 0.3, W, D), cotes(0, 0.2, W + 0.5, D + 0.7)
    p.huis(m, C0[0], -1.5, 1.2, 2.2, "bois_taille", "bois_sombre", 0.2)
    p.fen(m, C0[0], 1.3, 0.95, 1.5, 1.2, "bois_sombre", piece=3, croix=(2, 1))
    for t in (-1.75, 0.0, 1.75) if d else (0.0,):
        p.fen(m, C1[0], t, 3.75, 0.85, 1.2, "bois_sombre", ep=0.1, piece=int(t * 3) % 16)
    for k in (2, 3):
        for t in (-1.9, 1.9):
            p.fen(m, C1[k], t, 3.75, 0.85, 1.2, "bois_sombre", ep=0.1, piece=5)
    p.fen(m, (0, -4.05, 1, "X", 0, -1), 0.0 if not d else 0.62, 6.0, 0.7, 1.0, "bois_sombre", ep=0.12, piece=7)
    m.boite((2.2, 2.0, 8.6), (0.95, 0.95, 4.2), "moellons")                   # cheminée
    m.boite((2.2, 2.0, 10.75), (1.15, 1.15, 0.16), "moellons")
    p.banniere(m, 2.75, -4.75, 4.9, 0.75, 1.7)
    m.barre((2.75, -4.1, 4.95), (2.75, -5.2, 4.95), 0.04, "fer_forge", 5)
    p.banniere(m, 2.75, -4.75, 4.9, 0.75, 1.7, (1, 0))
    if d:
        for x in (-2.4, 2.4):
            m.barre((x, -3.5, 2.2), (x, -4.0, 3.0), 0.09, "bois_sombre", 4)    # corbeaux
        p.tas_bois(m, r, 4.1, 1.2, 1.6, True, 90)
        m.revolution([(0.30, 0.05), (0.38, 0.45), (0.30, 0.85)], (-3.7, -3.0, 0), "bois_taille", 10)
        for z in (0.2, 0.7):
            m.revolution([(0.352, z - 0.03), (0.36, z + 0.03)], (-3.7, -3.0, 0), "fer_forge", 10)


def age05(m, d, r):
    """Hôtel : brique à chaînes de pierre, fenêtres à croisée, toit d'ardoise très haut, lucarnes, tourelle."""
    m.boite((0, 0, 0.06), (10.6, 10.2, 0.12), "sol")
    W, D, cy = 8.6, 6.0, 1.0
    m.boite((0, cy, 3.6), (W, D, 7.0), "brique_rouge")
    C = cotes(0, cy, W, D)
    for z, h_, s in ((0.45, 0.7, 0.12), (3.75, 0.28, 0.1), (7.0, 0.4, 0.2)):
        m.boite((0, cy, z), (W + 2 * s, D + 2 * s, h_), "pierre_taille")
    if d:
        for c in C:                                                           # chaînes d'angle en harpe
            for s in (-1, 1):
                for k in range(11):
                    l = 0.75 if k % 2 else 0.5
                    sur(m, c, s * (c[2] * 0.5 - l * 0.5 + 0.05), 1.05 + 0.54 * k, l, 0.5, 0.05, 0.1, "pierre_taille")
    p.toit(m, 0, cy, W, D, 7.2, 4.2, "ardoise", 0.25, 0.16, "X", 2.2)
    m.boite((0, cy, 11.6), (4.6, 0.14, 0.26), "zinc")
    for t in (-2.9, 0.0, 2.9):
        for z in (1.2, 4.35):
            if z < 2 and t == 0.0:
                continue
            p.fen(m, C[0], t, z, 1.25, 2.1, "pierre_taille", ep=0.10, bord=0.22, croix=(1, 1), piece=int(t * 7 + z) % 16)
            p.fen(m, C[1], t, z, 1.25, 2.1, "pierre_taille", ep=0.10, bord=0.22, croix=(1, 1), piece=int(t * 5 + z) % 16)
    for t in (-1.5, 1.5):
        for k in (2, 3):
            p.fen(m, C[k], t, 4.35, 1.1, 2.0, "pierre_taille", ep=0.10, bord=0.2, piece=2)
    p.huis(m, C[0], 0, 1.5, 2.6, "bois_sombre", "pierre_taille", 0.3, 0.1, 0.3)
    m.loft([[(x, y, z) for (x, z) in ((-1.35, 3.1), (1.35, 3.1), (0, 3.85))] for y in (-2.5, -2.0)], "pierre_taille")   # fronton
    for x in (-2.9, 0.0, 2.9) if d else (0.0,):                               # lucarnes de pierre
        m.boite((x, -1.55, 8.15), (1.3, 1.2, 1.7), "pierre_taille")
        m.loft([[(x + a, y, z) for (a, z) in ((-0.85, 9.0), (0.85, 9.0), (0, 9.85))] for y in (-2.25, -0.4)], "ardoise")
        p.fen(m, (x, -2.15, 1.3, "X", 0, -1), 0, 7.55, 0.75, 1.15, "menuiserie", ep=0.05, bord=0.06, piece=int(x) % 16)
    for x in (-3.3, 3.3):                                                     # souches
        m.boite((x, 2.2, 10.2), (0.8, 1.2, 3.6), "brique_rouge")
        m.boite((x, 2.2, 12.0), (1.0, 1.4, 0.2), "pierre_taille")
    n = 14 if d else 7                                                        # tourelle d'escalier
    m.cylindre((-4.2, -2.0, 4.4), 1.15, 8.7, "brique_rouge", n)
    for z in (3.75, 8.65):
        m.cylindre((-4.2, -2.0, z), 1.27, 0.28, "pierre_taille", n)
    m.cylindre((-4.2, -2.0, 10.5), 1.45, 3.4, "ardoise", n, 0.03)
    m.barre((-4.2, -2.0, 12.0), (-4.2, -2.0, 13.4), 0.04, "fer_forge", 4)
    m.face([(-4.2, -2.01, 13.3), (-3.1, -2.01, 13.05), (-4.2, -2.01, 12.65)], "camp", (0, -1, 0))
    m.face([(-4.2, -1.99, 13.3), (-3.1, -1.99, 13.05), (-4.2, -1.99, 12.65)], "camp", (0, 1, 0))
    for s in (-1, 1):
        p.banniere(m, s * 1.45, -2.25, 6.6, 0.6, 2.2)
    if d:
        for (x, y) in ((-1.9, -4.2), (1.9, -4.2), (3.9, -4.2)):               # buis taillés
            m.boite((x, y, 0.3), (0.9, 0.9, 0.4), "pierre_taille", 0.04)
            m.boule((x, y, 0.85), 0.48, "feuillage_fonce", 1, (1, 1, 1), 0.06, r)


def age06(m, d, r):
    """Maisons ouvrières : brique de série, linteaux de pierre, cheminées en rang, bec de gaz, grille."""
    m.boite((0, 0, 0.06), (10.6, 10.2, 0.12), "sol")
    W, D, cy = 10.0, 6.4, 1.2
    m.boite((0, cy, 3.4), (W, D, 6.6), "brique_rouge")
    C = cotes(0, cy, W, D)
    m.boite((0, cy, 0.35), (W + 0.12, D + 0.12, 0.5), "pierre_taille")
    m.boite((0, cy, 6.65), (W + 0.3, D + 0.3, 0.24), "pierre_taille")
    p.toit(m, 0, cy, W, D, 6.75, 2.5, "zinc", 0.3, 0.12, "X", 0, "brique_rouge")
    for k in range(4):
        t = -3.75 + 2.5 * k
        porte = k in (1, 2)
        if porte:
            p.huis(m, C[0], t, 1.0, 2.2, "camp", "pierre_taille", 0.16, 0.35, 0.18)
            m.boite((t, -2.35, 0.24), (1.4, 0.7, 0.24), "pierre_taille")
        else:
            p.fen(m, C[0], t, 1.15, 1.05, 1.75, "menuiserie", ep=0.08, bord=0.07, croix=(1, 1), piece=k * 3, appui="pierre_taille")
        p.fen(m, C[0], t, 4.05, 1.05, 1.75, "menuiserie", ep=0.08, bord=0.07, croix=(1, 1), piece=k * 5 + 1, appui="pierre_taille")
        for z in ((2.98, 5.88) if not porte else (5.88,)):
            sur(m, C[0], t, z + 0.12, 1.5, 0.28, 0.05, 0.08, "pierre_taille")
        for z in (1.15, 4.05):
            p.fen(m, C[1], t, z, 0.95, 1.6, "menuiserie", ep=0.08, bord=0.07, piece=k + 8, appui="pierre_taille")
    for x in (-4.6, 0.0, 4.6):                                                # murs coupe-feu et cheminées
        m.boite((x, cy, 9.75), (0.7, 2.0, 1.9), "brique_rouge")
        m.boite((x, cy, 10.72), (0.85, 2.15, 0.14), "pierre_taille")
        for j in range(4 if d else 0):
            m.cylindre((x, cy - 0.72 + 0.48 * j, 11.05), 0.14, 0.55, "argile", 8, 0.11)
    m.barre((0.0, -2.0, 6.2), (0.0, -2.0, 0.3), 0.06, "zinc", 6)
    if d:
        for x in (-3.75, 3.75):
            m.boite((x, -2.35, 3.35), (1.9, 0.5, 0.06), "fer_forge")
        for i in range(27):                                                   # grille de rue
            x = -5.0 + 10.0 * i / 26
            if abs(abs(x) - 1.25) > 0.6:
                m.barre((x, -4.7, 0.1), (x, -4.7, 1.05), 0.022, "fer_forge", 4)
        for (a, b) in ((-5.0, -1.9), (-0.62, 0.62), (1.9, 5.0)):
            m.boite(((a + b) / 2, -4.7, 0.92), (b - a, 0.05, 0.05), "fer_forge")
    m.cylindre((4.4, -3.6, 1.9), 0.06, 3.6, "fer_forge", 6)                   # bec de gaz
    m.revolution([(0.12, 3.7), (0.2, 4.15), (0.05, 4.4)], (4.4, -3.6, 0), "lumiere_chaude", 6)
    m.cylindre((4.4, -3.6, 4.42), 0.26, 0.1, "fer_forge", 6, 0.06)


def age07(m, d, r):
    """Immeuble des années 1930 : angle arrondi, bandeaux horizontaux, hublots, garde-corps de paquebot."""
    m.boite((0, 0, 0.06), (10.6, 10.2, 0.12), "sol")
    n = 14 if d else 5
    def plan(e, x0=-4.6, x1=4.6, y0=-3.0, y1=4.2, R=3.0):
        """Contour : rectangle à l'angle avant droit arrondi, agrandi de e."""
        pts = [(x0 - e, y1 + e), (x0 - e, y0 - e)]
        pts += [(x1 - R + (R + e) * math.sin(a), y0 + R - (R + e) * math.cos(a)) for a in [math.pi / 2 * i / n for i in range(n + 1)]]
        return pts + [(x1 + e, y1 + e)]
    def dalle(e, z0, z1, mat, **k):
        m.loft([[(x, y, z) for (x, y) in plan(e, **k)] for z in (z0, z1)], mat)
    dalle(0.0, 0.1, 9.9, "facade_claire")
    for z in (3.35, 6.65, 9.85):
        dalle(0.16, z, z + 0.22, "beton")
    for z in (1.15, 4.35, 7.65):                                              # fenêtres en bandeau dans l'arrondi
        dalle(-0.06, z, z + 1.45, "facade_claire")
        pts = plan(0.03)
        for i in range(2, len(pts) - 2):
            (xa, ya), (xb, yb) = pts[i], pts[i + 1]
            m.face([(xa, ya, z), (xb, yb, z), (xb, yb, z + 1.45), (xa, ya, z + 1.45)], "vitre", (xa + xb - 3.2, ya + yb, 0))
            if d:
                m.barre((xa, ya, z), (xa, ya, z + 1.45), 0.04, "metal_sombre", 4)
        if z > 2:
            c = (-1.0, -3.0, 4.6, "X", 0, -1)
            p.fen(m, c, 0.4, z, 3.4, 1.45, "metal_sombre", "vitre", 0.06, 0.06, (3, 0))
        for k, c in enumerate(cotes(0, 0.6, 9.2, 7.2)):
            if k == 1:
                for t in (-2.6, 2.6):
                    p.fen(m, c, t, z, 2.6, 1.4, "metal_sombre", "vitre", 0.06, 0.06, (2, 0))
            if k == 2:
                p.fen(m, c, 0.8, z, 2.6, 1.4, "metal_sombre", "vitre", 0.06, 0.06, (2, 0))
    dalle(-0.25, 10.05, 10.35, "beton_sombre")
    dalle(-0.9, 10.3, 12.7, "facade_claire", x0=-3.4, x1=2.6, y0=-1.2, y1=3.6, R=2.2)   # étage en retrait
    dalle(-0.6, 12.6, 12.85, "beton", x0=-3.4, x1=2.6, y0=-1.2, y1=3.6, R=2.2)
    pts = plan(-0.12)                                                         # garde-corps de pont de navire
    for z in (10.55, 10.8, 11.05) if d else ():
        for i in range(1, len(pts) - 1):
            m.barre((*pts[i], z), (*pts[i + 1], z), 0.03, "metal_sombre", 4)
    for i in range(1, len(pts), 2 if d else 4):
        m.barre((*pts[i], 10.0), (*pts[i], 11.08), 0.035, "metal_sombre", 4 if d else 3)
    c = (-3.4, -3.0, 2.0, "X", 0, -1)
    p.huis(m, c, 0, 1.3, 2.4, "vitre", "beton_sombre", 0.12, 0.1, 0.16)
    m.boite((-3.1, -3.7, 2.85), (2.6, 1.5, 0.18), "camp", 0.05)               # marquise
    m.boite((-3.4, -3.07, 6.9), (0.5, 0.12, 5.4), "camp")                     # bandeau vertical d'escalier
    if d:
        for z in (4.9, 6.6, 8.3):
            m.cylindre((-4.2, -3.03, z), 0.34, 0.1, "metal_sombre", 14, axe="Y")
            m.cylindre((-4.2, -3.07, z), 0.26, 0.06, "vitre", 14, axe="Y")
        m.barre((-2.6, 2.4, 12.8), (-2.6, 2.4, 15.6), 0.04, "metal_sombre", 4)
        commun.arbre(m, 3.6, -4.2, 2.6)


def age08(m, d, r):
    """Barre d'immeuble : panneaux de béton préfabriqués, allèges de couleur, loggias, antennes."""
    m.boite((0, 0, 0.06), (10.6, 10.2, 0.12), "toit")
    W, D, cy, E = 10.0, 6.6, 1.2, 7
    H = 3.0 + 2.8 * E
    m.boite((0, cy, H * 0.5), (W, D, H), "beton")
    C = cotes(0, cy, W, D)
    for e in range(E):
        z = 3.0 + 2.8 * e
        for k in (0, 1):
            for i in range(4):
                t = -3.75 + 2.5 * i
                loggia = k == 0 and i in (0, 3)
                if loggia:
                    if not d:
                        commun.vitre_sur_cote(m, C[k], t, z + 1.65, 2.2, 1.9, 0.03, "vitre_fenetre", (e * 5 + i) % 16)
                        commun.vitre_sur_cote(m, C[k], t, z + 0.45, 2.3, 0.95, 0.85, "camp" if (e + i) % 3 == 0 else "panneaux_couleur")
                        continue
                    sur(m, C[k], t, z + 1.35, 2.2, 2.4, 0.02, 0.02, "ombre")
                    commun.vitre_sur_cote(m, C[k], t, z + 1.4, 1.9, 2.0, 0.03, "vitre_fenetre", (e * 5 + i) % 16)
                    sur(m, C[k], t, z + 0.06, 2.36, 0.14, 0.85, 0.85, "beton")
                    sur(m, C[k], t, z + 0.6, 2.36, 0.95, 0.85, 0.07, "camp" if (e + i) % 3 == 0 else "panneaux_couleur")
                    for s in (-1, 1):
                        if d:
                            sur(m, C[k], t + s * 1.15, z + 1.4, 0.08, 2.75, 0.82, 0.82, "beton")
                else:
                    if d:
                        sur(m, C[k], t, z + 0.5, 2.1, 0.8, 0.05, 0.06, "panneaux_couleur")
                    else:
                        commun.vitre_sur_cote(m, C[k], t, z + 0.5, 2.1, 0.8, 0.05, "panneaux_couleur")
                    commun.vitre_sur_cote(m, C[k], t, z + 1.65, 2.0, 1.35, 0.03, "vitre_fenetre", (e * 3 + i * 7) % 16)
                    if d:
                        commun.cadre(m, C[k], t, z + 1.65, 2.0, 1.35, 0.06, 0.0, 0.07, "encadrement")
                        sur(m, C[k], t, z + 1.65, 0.06, 1.35, 0.06, 0.04, "encadrement")
        for c in C if d else ():                                              # joints des panneaux
            sur(m, c, 0, z - 0.02, c[2], 0.07, 0.02, 0.03, "beton_sombre")
    m.boite((0, cy, H + 0.25), (W + 0.2, D + 0.2, 0.5), "beton_sombre")
    m.boite((1.8, cy + 0.5, H + 1.4), (2.8, 2.6, 2.0), "beton")
    m.boite((0, -2.7, 2.75), (4.6, 1.7, 0.2), "beton")                        # auvent sur piliers
    for s in (-1, 1):
        m.boite((s * 1.9, -3.3, 1.35), (0.24, 0.24, 2.6), "beton_sombre")
    commun.vitre_sur_cote(m, C[0], 0, 1.35, 3.6, 2.4, 0.03, "vitre")
    for t in (-1.8, -0.6, 0.6, 1.8):
        sur(m, C[0], t, 1.35, 0.08, 2.4, 0.08, 0.08, "encadrement")
    for (x, y) in ((-3.0, 1.5), (-1.4, 2.6), (3.8, 0.0)) if d else ((-3.0, 1.5),):   # râteaux
        m.barre((x, y, H + 0.4), (x, y, H + 3.4), 0.035, "metal", 4)
        for k in range(4 if d else 1):
            m.barre((x - 0.6 + k * 0.08, y, H + 2.4 + 0.28 * k), (x + 0.6 - k * 0.08, y, H + 2.4 + 0.28 * k), 0.02, "metal", 4)
    if d:
        m.boite((-3.8, -4.2, 0.14), (2.4, 1.3, 0.12), "herbe")
        commun.arbre(m, -3.8, -4.1, 3.4)


def age09(m, d, r):
    """Résidence connectée : verre et bois, terrasses plantées, toiture solaire, antenne discrète."""
    m.boite((0, 0, 0.06), (10.6, 10.2, 0.12), "sol")
    vol = [(0.0, 0.6, 9.4, 7.4, 0.12, 6.4), (-0.7, 1.0, 8.0, 6.6, 6.4, 12.6), (0.6, 1.5, 6.6, 5.6, 12.6, 18.8)]
    for k, (cx, cy, w, D, z0, z1) in enumerate(vol):
        m.boite((cx, cy, (z0 + z1) * 0.5), (w - 0.1, D - 0.1, z1 - z0), "encadrement")
        ne = round((z1 - z0) / 3.1)
        for e in range(ne):
            z = z0 + (z1 - z0) * e / ne
            hz = (z1 - z0) / ne
            for c in cotes(cx, cy, w - 0.1, D - 0.1):
                nb = max(2, int(c[2] // 1.5))
                for i in range(nb):
                    t = -c[2] * 0.5 + c[2] * (i + 0.5) / nb
                    commun.vitre_sur_cote(m, c, t, z + hz * 0.5 + 0.1, c[2] / nb - 0.1, hz - 0.5, 0.03,
                                          "vitre_fenetre" if r.random() < 0.45 else "vitre_reflet", r.randrange(16))
                if d:                                                         # lames de bois devant une partie
                    for i in range(int(c[2] / 0.32)):
                        t = -c[2] * 0.5 + 0.16 + 0.32 * i
                        if math.sin(t * 1.3 + e * 1.9 + k) > 0.35:
                            sur(m, c, t, z + hz * 0.5 + 0.1, 0.07, hz - 0.3, 0.26, 0.12, "bois")
            m.boite((cx, cy, z + hz - 0.12), (w + 0.5, D + 0.5, 0.24), "facade_claire", 0.04 if d else 0)
        # Terrasse plantée au retrait.
        if k < 2:
            for i in range(9 if d else 3):
                a = -w * 0.5 + 0.3 + (w - 0.6) * i / (8 if d else 2)
                m.boule((cx + a, cy - D * 0.5 + 0.15, z1 + 0.32), 0.34, ("feuillage", "feuillage_clair")[i % 2], 1 if d else 0, (1, 0.9, 1), 0.2, r)
    cx, cy, w, D, _z, z1 = vol[-1]
    for i in range(4 if d else 2):                                            # panneaux solaires inclinés
        y = cy - 2.0 + 1.25 * i * (1 if d else 2)
        m.prisme_x([(y, z1 + 0.35), (y + 1.0, z1 + 0.85), (y + 1.0, z1 + 0.92), (y, z1 + 0.42)], cx - 2.7, cx + 1.7, "panneau_solaire")
    m.cylindre((cx + 2.5, cy + 1.6, z1 + 1.6), 0.07, 3.2, "metal", 6)
    for z in (1.9, 2.6):
        m.cylindre((cx + 2.5, cy + 1.6, z1 + z), 0.22, 0.5, "facade_claire", 8)
    m.boite((0, -3.75, 3.05), (4.2, 1.6, 0.16), "camp", 0.03)                 # auvent d'entrée
    m.boite((0, -3.17, 1.5), (2.6, 0.08, 2.9), "lumiere_chaude")
    m.boite((vol[1][0] + 4.12, vol[1][1], 9.5), (0.14, 0.5, 6.0), "camp")     # bandeau du joueur
    if d:
        commun.arbre(m, -3.9, -4.2, 3.6)
        commun.arbre(m, 4.1, -4.2, 3.0)


def age10(m, d, r):
    """Habitat de surface : deux modules pressurisés sur pieds, sas, réservoirs dorés, ailes solaires."""
    p.sol(m, r, 5.4, 5.2, "regolithe", herbe=False)
    n = 18 if d else 7
    def module(cy, z, R, L):
        prof = [(0.3 * R, -L * 0.5 - 0.45), (0.8 * R, -L * 0.5 - 0.2), (R, -L * 0.5), (R, L * 0.5), (0.8 * R, L * 0.5 + 0.2), (0.3 * R, L * 0.5 + 0.45)]
        m.revolution(prof, (0, cy, z), "coque", n, "X")
        for x in (-L * 0.5 + 0.1, -L * 0.17, L * 0.17, L * 0.5 - 0.1) if d else ():
            m.revolution([(R + 0.07, x - 0.09), (R + 0.07, x + 0.09)], (0, cy, z), "coque_grise", n, "X")
        for s in (-1, 1):
            for x in (-L * 0.36, L * 0.36):
                p.perche(m, (x, cy + s * R * 0.55, z - R * 0.7), (x, cy + s * R * 0.95, 0.12), 0.09, "metal_sombre", 6 if d else 4)
                m.cylindre((x, cy + s * R * 0.95, 0.09), 0.32, 0.1, "metal_sombre", 8 if d else 5)
    module(-0.6, 2.15, 1.5, 6.4)
    module(2.9, 2.0, 1.25, 5.4)
    m.cylindre((0, 1.2, 2.1), 0.75, 2.2, "coque_grise", 12 if d else 6, axe="Y")
    for i in range(4):                                                        # hublots
        x = -2.4 + 1.6 * i
        if abs(x) < 0.5:
            continue
        m.cylindre((x, -2.02, 2.45), 0.36, 0.16, "metal_sombre", 12 if d else 6, axe="Y")
        m.cylindre((x, -2.07, 2.45), 0.26, 0.12, "lumiere_chaude", 12 if d else 6, axe="Y")
    m.boite((0.0, -2.35, 1.75), (1.7, 1.5, 2.5), "coque", 0.14)               # sas
    m.boite((0.0, -3.13, 1.65), (1.0, 0.1, 1.9), "coque_grise", 0.04)
    m.boite((0.0, -3.12, 2.82), (1.72, 0.06, 0.22), "camp")
    m.prisme_x([(-3.1, 0.55), (-3.1, 0.42), (-4.6, 0.02), (-4.6, 0.12)], -0.6, 0.6, "metal_sombre")
    m.revolution([(1.53, -0.62), (1.53, -0.28)], (0, -0.6, 2.15), "camp", n, "X", fermer=False)   # anneau du joueur
    for s in (-1, 1):                                                         # réservoirs isolés d'or
        m.boule((s * 4.15, -2.6, 0.95), 0.72, "film_or", 2 if d else 0)
        m.barre((s * 3.5, -2.2, 0.9), (s * 2.8, -1.3, 1.6), 0.07, "metal", 5)
        m.cylindre((s * 4.15, -2.6, 0.2), 0.45, 0.35, "metal_sombre", 8 if d else 5)
    m.barre((0, 2.9, 3.2), (0, 2.9, 5.0), 0.12, "metal", 6)                   # mât et ailes solaires
    m.barre((-4.9, 2.9, 4.95), (4.9, 2.9, 4.95), 0.06, "metal", 5)
    for s in (-1, 1):
        for k in range(3 if d else 1):
            l = 1.35 if d else 4.3
            x = s * (1.15 + 1.45 * k) if d else s * 2.6
            m.prisme_x([(2.05, 4.55), (3.75, 5.35), (3.72, 5.42), (2.02, 4.62)], x - l * 0.5, x + l * 0.5, "panneau_solaire")
    if d:
        m.revolution([(0.05, 0.0), (0.45, 0.16), (0.62, 0.42), (0.58, 0.42), (0.4, 0.2), (0.0, 0.08)], (2.4, -0.6, 3.65), "coque", 14)
        m.barre((2.4, -0.6, 3.6), (2.4, -0.6, 4.4), 0.03, "metal", 4)
        for _ in range(8):
            a = r.uniform(100, 260)
            x, y = pol(0, 0, 4.9, a)
            m.boule((x, y, 0.1), r.uniform(0.15, 0.35), "regolithe", 0, (1, 1, 0.7), 0.2, r)


def age11(m, d, r):
    """Dôme d'habitation : base en régolithe imprimé, coupole de verre plantée, sas éclairés, serres."""
    p.sol(m, r, 5.5, 5.3, "regolithe", herbe=False)
    n = 20 if d else 9
    R = 3.7
    # Base imprimée en couches.
    for k in range(5 if d else 2):
        z, h_ = (0.34 * k, 0.3) if d else (0.85 * k, 0.85)
        m.cylindre((0, 0.5, z + h_ * 0.5), R + 0.62 - 0.055 * k * (1 if d else 3), h_, "beton_imprime", n, R + 0.56 - 0.055 * k * (1 if d else 3))
    m.revolution([(R + 0.26, 1.66), (R + 0.3, 1.9), (R - 0.1, 1.95), (R - 0.12, 1.66)], (0, 0.5, 0), "coque", n)
    b_ = 0.50 if d else 0.74                                                    # devant les couches
    m.revolution([(R + b_, 1.24), (R + b_ - 0.03, 1.62)], (0, 0.5, 0), "camp", n, fermer=False)
    m.cylindre((0, 0.5, 1.72), R - 0.12, 0.1, "herbe", n)
    # Intérieur visible : logements en gradins et arbres.
    for (x, y, w, h_) in ((0.0, 1.5, 2.6, 2.6), (-1.5, 0.2, 1.5, 1.6), (1.6, 0.4, 1.5, 1.9)):
        m.boite((x, y, 1.75 + h_ * 0.5), (w, 1.5, h_), "coque", 0.08 if d else 0)
        for e in range(int(h_ / 0.8)):
            m.boite((x, y - 0.76, 2.1 + 0.8 * e), (w * 0.8, 0.04, 0.34), "lumiere_chaude")
    for (x, y, h_) in ((-0.3, -1.4, 1.9), (-2.2, 1.7, 1.6), (2.1, -0.9, 1.5)):
        m.barre((x, y, 1.75), (x, y, 1.75 + h_ * 0.5), 0.06, "ecorce", 4)
        m.boule((x, y, 1.75 + h_ * 0.75), h_ * 0.34, "feuillage", 1 if d else 0, (1, 1, 0.9), 0.15, r)
    # Coupole : nervures et cercles ; le vitrage n'est posé que par bandes, l'intérieur reste visible.
    Z = lambda a: (R * math.cos(a), 1.85 + R * 0.95 * math.sin(a))
    m_ = 12 if d else 6
    an = [math.radians(x) for x in ((0, 18, 36, 54, 72, 88) if d else (0, 45, 88))]
    for i in range(m_):
        t = 2 * math.pi * i / m_
        for a, b in zip(an, an[1:]):
            (ra, za), (rb, zb) = Z(a), Z(b)
            m.barre((ra * math.cos(t), 0.5 + ra * math.sin(t), za), (rb * math.cos(t), 0.5 + rb * math.sin(t), zb), 0.055, "coque", 5 if d else 3)
            if (i + an.index(a)) % 3 == 0:
                t2 = 2 * math.pi * (i + 1) / m_
                q = [(ra * math.cos(t), 0.5 + ra * math.sin(t), za), (ra * math.cos(t2), 0.5 + ra * math.sin(t2), za),
                     (rb * math.cos(t2), 0.5 + rb * math.sin(t2), zb), (rb * math.cos(t), 0.5 + rb * math.sin(t), zb)]
                m.face(q, "vitre_reflet", (math.cos((t + t2) / 2), math.sin((t + t2) / 2), 0.6))
    for a in an[1:-1]:
        ra, za = Z(a)
        k_ = m_
        for i in range(k_):
            t, t2 = 2 * math.pi * i / k_, 2 * math.pi * (i + 1) / k_
            m.barre((ra * math.cos(t), 0.5 + ra * math.sin(t), za), (ra * math.cos(t2), 0.5 + ra * math.sin(t2), za), 0.045, "coque", 4 if d else 3)
    m.cylindre((0, 0.5, 1.85 + R * 0.95), 0.4, 0.22, "coque_grise", 10)
    m.cylindre((0, 0.5, 1.85 + R * 0.95 + 0.16), 0.22, 0.12, "lumiere_froide", 8)
    # Sas d'entrée en demi-cylindre, liserés lumineux.
    prof = [(1.0 * math.cos(math.pi * i / 8), 1.55 * math.sin(math.pi * i / 8)) for i in range(9)]
    m.prisme_y(prof, -5.0, -3.2, "coque")
    m.prisme_y([(x * 1.05, z * 1.05) for x, z in prof], -4.72, -4.36, "camp")
    for y in (-5.06, -4.1) if d else ():
        for i in range(8):
            (x0, z0), (x1, z1) = prof[i], prof[i + 1]
            m.barre((x0 * 1.04, y, z0 * 1.04), (x1 * 1.04, y, z1 * 1.04), 0.05, "lumiere_froide", 4)
    m.boite((0, -5.02, 0.7), (1.0, 0.08, 1.25), "coque_grise", 0.02)
    for s in (-1, 1):                                                         # réservoirs à demi enterrés
        m.revolution([(0.25, -1.5), (0.62, -1.25), (0.62, 1.25), (0.25, 1.5)], (s * 3.6, -3.4, 0.25), "coque_grise", 12 if d else 6, "Y")


def age12(m, d, r):
    """Habitat interstellaire : tour de nacre à corolles décalées, jardins, bandes de lumière, anneau."""
    n = 28 if d else 8
    m.cylindre((0, 0, 0.08), 5.35, 0.16, "coque_grise", n)
    m.revolution([(5.0, 0.17), (5.0, 0.21), (4.85, 0.21), (4.85, 0.17)], (0, 0, 0), "lumiere_froide", n, fermer=False)
    fut = [(2.6, 0.15), (1.7, 1.3), (1.15, 3.2), (0.95, 7.0), (1.0, 11.0), (0.75, 15.0), (0.36, 18.5), (0.0, 22.0)]
    m.revolution(fut if d else fut[::2] + fut[-1:], (0, 0, 0), "nacre", n if d else 6)
    for k, (z, R, a0) in enumerate(((4.0, 3.5, 20), (7.0, 2.9, 200), (9.9, 3.2, 80), (12.9, 2.3, 260))):
        ox, oy = pol(0, 0, 0.95 if k else 0.5, a0)                            # corolles déportées en spirale
        prof = [(0.55, z - 0.95), (R * 0.70, z - 0.30), (R, z + 0.05), (R * 0.985, z + 0.18), (R * 0.90, z + 0.16)]
        m.revolution(prof if d else [prof[0], prof[2], prof[4]], (ox, oy, 0), "nacre", n, fermer=False)
        m.cylindre((ox, oy, z + 0.15), R * 0.91, 0.06, "feuillage", n)        # jardin suspendu
        w = R * 0.62                                                          # logements vitrés sous une voile
        m.revolution([(w, z + 0.18), (w, z + 1.05)], (ox, oy, 0), "vitre_reflet", n, fermer=False)
        m.revolution([(w + 0.05, z + 0.98), (w + 0.42, z + 1.05), (w * 0.80, z + 1.38), (0.7, z + 1.72)], (ox, oy, 0), "nacre", n)
        m.revolution([(R * 0.80, z - 0.21), (R * 0.90, z - 0.09)], (ox, oy, -0.03), "lumiere_froide", n, fermer=False)
        if d:
            for i in range(9):
                x, y = pol(ox, oy, R * 0.79, 40 * i + 13 * k)
                m.boule((x, y, z + 0.38), 0.21 + 0.06 * (i % 3), ("feuillage_fonce", "feuillage_clair")[i % 2], 0, (1, 1, 0.9), 0.15, r)
    m.revolution([(0.90, 15.1), (0.93, 15.15), (0.86, 15.8), (0.83, 15.85)], (0, 0, 0), "camp", n, fermer=False)
    for i in range(n):                                                        # anneau suspendu, incliné
        a0, a1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        def Q(a, R_, dz):
            return (R_ * math.cos(a), R_ * math.sin(a), 17.6 + dz + 0.2 * R_ * math.cos(a))
        m.face([Q(a0, 3.0, 0.1), Q(a1, 3.0, 0.1), Q(a1, 3.6, 0.1), Q(a0, 3.6, 0.1)], "nacre", (0, 0, 1))
        m.face([Q(a0, 3.0, 0.0), Q(a1, 3.0, 0.0), Q(a1, 3.6, 0.0), Q(a0, 3.6, 0.0)], "lumiere_froide", (0, 0, -1))
        m.face([Q(a0, 3.6, 0.0), Q(a1, 3.6, 0.0), Q(a1, 3.6, 0.1), Q(a0, 3.6, 0.1)], "camp", (math.cos(a0), math.sin(a0), 0))
        m.face([Q(a0, 3.0, 0.0), Q(a1, 3.0, 0.0), Q(a1, 3.0, 0.1), Q(a0, 3.0, 0.1)], "nacre", (-math.cos(a0), -math.sin(a0), 0))
    for i in range(3):                                                        # nervures qui tiennent la première corolle
        x, y = pol(0, 0, 4.4, 60 + 120 * i)
        m.barre((x, y, 0.15), (*pol(0, 0, 2.2, 60 + 120 * i), 3.4), 0.15, "nacre", 8 if d else 4, 0.09)
    m.boite((0, -2.35, 1.15), (1.3, 0.7, 2.0), "coque_grise", 0.1 if d else 0)
    m.boite((0, -2.72, 1.1), (0.85, 0.06, 1.6), "lumiere_froide")
    m.boite((0, -2.72, 2.03), (1.1, 0.08, 0.16), "camp")


NOMS = {1: "Abri préhistorique", 2: "Maison longue", 3: "Domus", 4: "Maison à pans de bois", 5: "Hôtel de brique et pierre",
        6: "Maisons ouvrières", 7: "Immeuble années 1930", 8: "Barre d'immeuble", 9: "Résidence connectée",
        10: "Habitat de surface", 11: "Dôme d'habitation", 12: "Habitat interstellaire"}
FAB = {1: abri_prehistorique, 2: age02, 3: age03, 4: age04, 5: age05, 6: age06, 7: age07, 8: age08, 9: age09, 10: age10, 11: age11, 12: age12}
MODELES = [("AGE%02d_LOGEMENT" % k, NOMS[k], (1, 1), FAB[k], k) for k in range(1, 13)]
