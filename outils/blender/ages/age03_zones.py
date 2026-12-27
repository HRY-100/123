# Âge III, Antiquité : ce qui pousse dans les zones. Deux fermes de 10 m sur 6 devant leur champ, où l'on passe par un
# côté couvert de la maison, et deux maisons de quartier de 10 m sur 10. Toutes vont d'un voisin à l'autre, sans
# espace, la façade (vers -Y) sur la route.

import math

import pieces as p
from age02 import jarre
from age03_batir import _maisonnette, _olivier
from age03_cite import _amphore, _colonne, _dallage, _tuiles
from commun import cotes


def _bois(m, x, y, L=1.3):
    for (k, z) in ((0, 0.13), (1, 0.13), (2, 0.13), (0.5, 0.33), (1.5, 0.33), (1, 0.53)):
        m.barre((x + 0.25 * k, y - L * 0.5, z), (x + 0.05 + 0.25 * k, y + L * 0.5, z), 0.12, "bois_taille", 6, 0.1)


def _appentis(m, x, y, W, D, h):
    """Toit de tuiles à un pan sur deux poteaux, contre un mur au fond (+Y)."""
    for s in (-1, 1):
        m.boite((x + s * W * 0.5, y - D * 0.5, h * 0.5), (0.16, 0.16, h), "bois_taille", 0.02)
    m.boite((x, y - D * 0.5, h), (W + 0.4, 0.18, 0.16), "bois_taille", 0.02)
    m.loft([[(q, y - D * 0.5 - 0.3, h + 0.04), (q, y + D * 0.5, h + 0.5), (q, y + D * 0.5, h + 0.62), (q, y - D * 0.5 - 0.3, h + 0.16)] for q in (x - W * 0.5 - 0.3, x + W * 0.5 + 0.3)], "tuile_ocre")
    n = int(W / 0.55) + 1
    for i in range(n + 1):
        q = x - W * 0.5 - 0.25 + (W + 0.5) * i / n
        m.barre((q, y - D * 0.5 - 0.32, h + 0.17), (q, y + D * 0.5, h + 0.64), 0.055, "tuile_ocre", 5)


def _muret(m, a, b, h=0.8):
    """Mur bas enduit, coiffé de tuiles, de a à b (parallèle à un axe)."""
    L = math.hypot(b[0] - a[0], b[1] - a[1])
    x, y = (a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5
    long_x = abs(b[0] - a[0]) > abs(b[1] - a[1])
    m.boite((x, y, h * 0.5), (L, 0.24, h) if long_x else (0.24, L, h), "enduit_ocre", 0.02)
    m.boite((x, y, h + 0.05), (L + 0.08, 0.42, 0.1) if long_x else (0.42, L + 0.08, 0.1), "tuile_ocre", 0.03)


def _ble(m, x, y, h=0.8):
    """Gerbe liée."""
    m.revolution([(0.2, 0.0), (0.09, h * 0.5), (0.12, h * 0.62), (0.26, h)], (x, y, 0.05), "chaume", 8)
    m.cylindre((x, y, 0.05 + h * 0.5), 0.11, 0.07, "corde", 8)


def _ossature(m, x, y, W, D, h, z=0.1):
    """Pans de bois du chantier (« _OS ») : poteaux, sablières, écharpes. Dans le bâtiment fini, les murs les cachent."""
    if not m.nom.endswith("_OS"):
        return
    def Q(a, b, zz):
        return (x + a * (W * 0.5 - 0.08), y + b * (D * 0.5 - 0.08), z + zz)
    for (a, b) in ((-1, -1), (1, -1), (-1, 1), (1, 1), (0, -1), (0, 1), (-1, 0), (1, 0)):
        m.barre(Q(a, b, 0), Q(a, b, h), 0.08, "bois_taille", 5)
    for (a, b, c, e) in ((-1, -1, 1, -1), (-1, 1, 1, 1), (-1, -1, -1, 1), (1, -1, 1, 1)):
        m.barre(Q(a, b, h), Q(c, e, h), 0.08, "bois_taille", 5)
        m.barre(Q(a, b, 0), Q((a + c) * 0.5, (b + e) * 0.5, h), 0.05, "bois_taille", 5)


def fermette(m, d, r):
    """La ferme d'une famille, le long de la route : la maison au milieu, un passage couvert de chaque côté vers le champ."""
    p.sol(m, r, 2.95, 2.95, "sol", irreg=0.05)
    y, W, D, h = -0.35, 5.9, 4.7, 2.35
    _maisonnette(m, 0.0, y, W, D, h, 0, 0, r, "X", 10)
    _ossature(m, 0.0, y, W, D, h)
    C = cotes(0.0, y, W, D)
    for t in (-1.75, 1.75):
        p.fen(m, C[0], t, 1.15, 0.6, 0.6, "bois_taille", "ombre", 0.1, 0.09, (1, 1))
    for s in (-1, 1):
        p.bas_cote(m, s * W * 0.5, s * 4.97, y, D, 2.3, 1.95, "tuile_ocre")
    _bois(m, 3.1, 0.9, 1.4)                                                       # le long des murs, le passage reste libre
    for (x, y_) in ((-3.25, 0.6), (-3.3, 1.1), (-3.25, 1.6)):
        _ble(m, x, y_)
    m.barre((3.2, -1.2, 0.0), (3.02, -1.1, 1.7), 0.03, "bois_taille", 5)          # fourche et houe
    m.barre((3.2, -0.8, 0.0), (3.02, -0.75, 1.6), 0.03, "bois_taille", 5)
    for (x, y_, h_) in ((-3.3, -1.3, 0.8), (-3.35, -0.75, 0.62)):
        jarre(m, x, y_, h_)


def fermette_b(m, d, r):
    """La même, le pignon sur la route ; d'un côté le passage des gerbes, de l'autre la porte charretière et l'olivier."""
    p.sol(m, r, 2.95, 2.95, "sol", irreg=0.05)
    y, W, D, h = -0.2, 5.9, 5.0, 2.35
    _maisonnette(m, 0.0, y, W, D, h, 0, 0, r, "Y", 8)
    _ossature(m, 0.0, y, W, D, h)
    C = cotes(0.0, y, W, D)
    for t in (-1.75, 1.75):
        p.fen(m, C[0], t, 1.15, 0.6, 0.6, "bois_taille", "ombre", 0.1, 0.09, (1, 1))
    p.fen(m, C[0], 0.0, h + 0.35, 0.5, 0.45, "bois_taille", "ombre", 0.1, 0.09, (0, 0))
    p.bas_cote(m, W * 0.5, 4.97, y, D, 2.3, 1.95, "tuile_ocre")
    f = y - D * 0.5
    for x in (-4.86, -3.08):                                                      # la porte charretière
        m.boite((x, f + 0.13, 1.15), (0.26, 0.34, 2.3), "enduit_ocre", 0.02)
        m.boite((x, f + 0.13, 0.4), (0.3, 0.38, 0.8), "enduit_rouge", 0.02)
    m.boite((-3.97, f + 0.13, 2.22), (2.05, 0.3, 0.24), "bois_taille", 0.02)
    m.loft([[(x, f - 0.25, 2.3), (x, f + 0.13, 2.55), (x, f + 0.51, 2.3), (x, f + 0.51, 2.42), (x, f + 0.13, 2.67), (x, f - 0.25, 2.42)] for x in (-4.99, -2.95)], "tuile_ocre")
    _muret(m, (-4.88, f + 0.3), (-4.88, 2.9), 1.3)
    _olivier(m, r, -3.95, 1.9, 2.4)
    m.boule((3.55, 1.5, 0.35), 0.5, "chaume", 2, (1.0, 1.0, 1.0), 0.08, r)
    _amphore(m, -3.2, -0.9, 0.9)
    _amphore(m, -3.22, -0.4, 0.8)
    _ble(m, 3.25, 0.4, 0.75)
    _ble(m, 3.25, 0.85, 0.8)


def _etage(m, x, y, W, D, z, h):
    """Un étage en retrait, à balcon de bois sur la rue."""
    m.boite((x, y, z + h * 0.5), (W, D, h), "enduit_ocre")
    m.boite((x, y - D * 0.5 - 0.03, z + 0.06), (W + 0.1, 0.12, 0.14), "bois_taille", 0.02)
    C = cotes(x, y, W, D)
    n = max(2, int(W / 1.3))
    for i in range(n):
        p.fen(m, C[0], (-0.5 + (i + 0.5) / n) * W, z + 0.75, 0.55, 0.8, "bois_taille", "ombre", 0.1, 0.09, (1, 1))
    for k in (1, 2, 3):
        p.fen(m, C[k], 0.0, z + 0.85, 0.5, 0.6, "bois_taille", "ombre", 0.1, 0.09, (1, 1))


def _pignons(m, x, y, W, D, z, h, axe):
    for s in (-1, 1):
        if axe == "X":
            q = x + s * (W * 0.5 - 0.02)
            m.loft([[(q - s * e, yy, zz) for (yy, zz) in ((y - D * 0.5, z), (y + D * 0.5, z), (y, z + h))] for e in (0.0, 0.1)], "enduit_ocre")
        else:
            q = y + s * (D * 0.5 - 0.02)
            m.loft([[(xx, q - s * e, zz) for (xx, zz) in ((x - W * 0.5, z), (x + W * 0.5, z), (x, z + h))] for e in (0.0, 0.1)], "enduit_ocre")


def logis(m, d, r):
    """Maison à cour : boutiques et porche sur la rue, un étage, deux ailes, la fontaine et l'olivier. Dix personnes."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    # Le corps de rue, à deux niveaux.
    W, D, y, h = 9.7, 3.2, -3.2, 2.5
    m.boite((0, y, 0.1), (W + 0.25, D + 0.25, 0.2), "pierre_taille", 0.03)
    m.boite((0, y, 0.1 + h * 0.5), (W, D, h), "enduit_ocre")
    m.boite((0, y, 0.55), (W + 0.05, D + 0.05, 0.9), "enduit_rouge")
    C = cotes(0, y, W, D)
    p.huis(m, C[0], 0.0, 1.0, 1.9, "bois_taille", "marbre", 0.15, z=0.18, bord=0.12)
    f = y - D * 0.5
    for s in (-1, 1):                                                             # deux boutiques
        p.huis(m, C[0], s * 2.75, 2.5, 1.45, "ombre", "bois_taille", 0.18, z=0.75, bord=0.11)
        m.boite((s * 2.75, f - 0.14, 0.72), (2.7, 0.36, 0.1), "bois_taille", 0.02)
        m.loft([[(s * 2.75 + q, f - 0.02, 2.5), (s * 2.75 + q, f - 0.8, 2.17), (s * 2.75 + q, f - 0.8, 2.13), (s * 2.75 + q, f - 0.02, 2.46)] for q in (-1.45, 1.45)], "lin" if s < 0 else "camp")
    _ossature(m, 0, y, W, D, h)
    _etage(m, 0, y + 0.05, W - 0.1, D - 0.2, 0.1 + h, 1.85)
    _ossature(m, 0, y + 0.05, W - 0.1, D - 0.2, 1.85, 0.1 + h)
    _tuiles(m, 0, y + 0.05, W - 0.1, D - 0.2, 4.45, 0.75, 0.3, "X", 13)
    _pignons(m, 0, y + 0.05, W - 0.1, D - 0.2, 4.45, 0.75, "X")
    # Les ailes et la galerie de la cour.
    yc, L = 1.68, 6.4
    for s in (-1, 1):
        x = s * 3.95
        m.boite((x, yc, 0.1), (2.0, L + 0.15, 0.2), "pierre_taille", 0.03)
        m.boite((x, yc, 1.2), (1.8, L, 2.2), "enduit_ocre")
        m.boite((x, yc, 0.45), (1.85, L + 0.05, 0.7), "enduit_rouge")
        _ossature(m, x, yc, 1.8, L, 2.2)
        E = cotes(x, yc, 1.8, L)
        for t in (-1.6, 0.2, 2.0):
            p.huis(m, E[3 if s < 0 else 2], t, 0.75, 1.65, "bois_taille", "pierre_taille", 0.12, z=0.18, bord=0.1)
            p.fen(m, E[2 if s < 0 else 3], t, 1.2, 0.5, 0.5, "bois_taille", "ombre", 0.1, 0.09, (1, 1))
        _tuiles(m, x, yc, 1.8, L, 2.3, 0.5, 0.2, "Y", 13)
        _pignons(m, x, yc, 1.8, L, 2.3, 0.5, "Y")
    for i in range(5):
        _colonne(m, -2.3 + 1.15 * i, -0.4, 0.1, 1.95, 0.12)
    m.boite((0, -0.4, 2.1), (6.0, 0.26, 0.15), "bois_taille", 0.02)
    m.loft([[(q, -0.15, 2.14), (q, -1.62, 2.5), (q, -1.62, 2.61), (q, -0.15, 2.25)] for q in (-3.02, 3.02)], "tuile_ocre")
    m.revolution([(0.52, 0.0), (0.54, 0.48), (0.4, 0.52), (0.38, 0.3)], (0.35, 1.5, 0.05), "marbre", 14)
    m.cylindre((0.35, 1.5, 0.38), 0.39, 0.03, "eau", 14)
    _muret(m, (-3.0, 4.86), (3.0, 4.86), 1.4)
    _olivier(m, r, -1.4, 3.1, 3.0)
    m.boite((1.5, 4.0, 0.1), (1.9, 1.0, 0.16), "labour", 0.05)
    for i in range(5):
        m.boule((0.8 + 0.35 * i, 4.0, 0.3), 0.17, "feuillage_clair", 0, (1, 1, 0.8), 0.2, r)
    for (x, y_, h_) in ((1.1, 2.6, 0.85), (1.2, 2.15, 0.7)):
        _amphore(m, x, y_, h_)


def logis_b(m, d, r):
    """Deux maisons mitoyennes : l'une à étage et balcon, l'autre basse, à terrasse sous la treille. Dix personnes."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    x, y, W, D, h = -2.45, -1.65, 4.8, 6.3, 2.5                                      # la haute, pignon sur la rue
    m.boite((x, y, 0.1), (W + 0.25, D + 0.25, 0.2), "pierre_taille", 0.03)
    m.boite((x, y, 0.1 + h * 0.5), (W, D, h), "enduit_ocre")
    m.boite((x, y, 0.55), (W + 0.05, D + 0.05, 0.9), "enduit_rouge")
    C = cotes(x, y, W, D)
    p.huis(m, C[0], -1.35, 1.0, 1.9, "bois_taille", "marbre", 0.15, z=0.18, bord=0.12)
    p.huis(m, C[0], 0.9, 2.0, 1.25, "ombre", "bois_taille", 0.18, z=0.85, bord=0.1)
    for t in (-1.7, 0.6):
        p.fen(m, C[2], t, 1.3, 0.55, 0.6, "bois_taille", "ombre", 0.1, 0.09, (1, 1))
    _ossature(m, x, y, W, D, h)
    _etage(m, x, y, W - 0.1, D - 0.1, 0.1 + h, 1.85)
    _ossature(m, x, y, W - 0.1, D - 0.1, 1.85, 0.1 + h)
    _tuiles(m, x, y, W - 0.1, D - 0.1, 4.45, 1.2, 0.28, "Y", 11)
    _pignons(m, x, y, W - 0.1, D - 0.1, 4.45, 1.2, "Y")
    f = y - D * 0.5
    m.boite((x, f - 0.36, 2.56), (4.4, 0.72, 0.12), "bois_taille", 0.02)              # balcon
    for i in range(12):
        m.boite((x - 2.15 + 4.3 * i / 11, f - 0.68, 2.95), (0.07, 0.07, 0.7), "bois_taille", 0.01)
    m.boite((x, f - 0.68, 3.32), (4.4, 0.1, 0.08), "bois_taille", 0.01)
    for s in (-1, 0, 1):
        m.barre((x + s * 1.95, f, 1.85), (x + s * 1.95, f - 0.62, 2.5), 0.07, "bois_taille", 6)
    x2, y2, W2, D2, h2 = 2.45, -2.6, 4.8, 4.4, 2.7                                    # la basse, à terrasse
    m.boite((x2, y2, 0.1), (W2 + 0.25, D2 + 0.25, 0.2), "pierre_taille", 0.03)
    m.boite((x2, y2, 0.1 + h2 * 0.5), (W2, D2, h2), "enduit_ocre")
    m.boite((x2, y2, 0.55), (W2 + 0.05, D2 + 0.05, 0.9), "enduit_rouge")
    _ossature(m, x2, y2, W2, D2, h2)
    C = cotes(x2, y2, W2, D2)
    p.huis(m, C[0], 0.9, 1.0, 1.9, "bois_taille", "marbre", 0.15, z=0.18, bord=0.12)
    for t in (-1.5, -0.4, 2.0):
        p.fen(m, C[0], t, 1.25, 0.6, 0.7, "bois_taille", "ombre", 0.1, 0.1, (1, 1))
    for t in (-1.1, 0.9):
        p.fen(m, C[3], t, 1.3, 0.55, 0.6, "bois_taille", "ombre", 0.1, 0.09, (1, 1))
    zt = 0.1 + h2
    for (a, b, w, l) in ((x2, y2 - D2 * 0.5 + 0.1, W2, 0.2), (x2, y2 + D2 * 0.5 - 0.1, W2, 0.2), (x2 + W2 * 0.5 - 0.1, y2, 0.2, D2), (x2 - W2 * 0.5 + 0.1, y2, 0.2, D2)):
        m.boite((a, b, zt + 0.3), (w, l, 0.6), "enduit_ocre", 0.02)
        m.boite((a, b, zt + 0.63), (w + 0.1, l + 0.1, 0.08), "pierre_taille", 0.02)
    m.boite((x2, y2, zt + 0.02), (W2 - 0.3, D2 - 0.3, 0.05), "terre_battue")
    for (a, b) in ((-2.0, -1.6), (0.0, -1.6), (2.0, -1.6), (-2.0, 0.6), (0.0, 0.6), (2.0, 0.6)):   # treille
        m.boite((x2 + a, y2 + b, zt + 1.05), (0.12, 0.12, 2.1), "bois_taille", 0.01)
    for b in (-1.6, -0.85, -0.15, 0.6):
        m.barre((x2 - 2.3, y2 + b, zt + 2.12), (x2 + 2.3, y2 + b, zt + 2.12), 0.05, "bois_taille", 5)
    for i in range(14):
        m.boule((x2 + r.uniform(-1.9, 1.9), y2 + r.uniform(-1.5, 0.5), zt + 2.2), 0.4, "feuillage", 1, (1.0, 1.0, 0.4), 0.2, r)
    m.boite((x2 + 0.1, y2 + 1.4, zt + 0.3), (1.1, 0.5, 0.5), "bois_taille", 0.03)
    _olivier(m, r, 3.3, 3.0, 3.0)                                                     # le jardin, clos par colle.py
    m.boite((1.0, 2.6, 0.1), (1.9, 2.4, 0.16), "labour", 0.05)
    for i in range(5):
        for j in range(6):
            m.boule((0.3 + 0.35 * i, 1.7 + 0.35 * j, 0.26), 0.13, "feuillage_clair", 0, (1, 1, 0.8), 0.2, r)
    for (u, v, h_) in ((4.3, 0.3, 0.75), (4.35, 0.8, 0.85), (-4.3, 2.0, 0.8)):
        _amphore(m, u, v, h_)
