# Âge V, Renaissance : l'armée. La manufacture d'armes et la fonderie d'artillerie (14 m sur 14), la forteresse bastionnée
# (22 m sur 22), le canon de campagne (l'affût, le tube et une roue, que le jeu assemble) et le fort bastionné des pillards :
# une longueur de mur de 2 m, sa porte, son bastion, son donjon. Mêmes pièces que age05_ville.py. Façade vers -Y.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age04_armee import _archere, _creneaux
from age04_batir import _chaines, _coffre, _muret, _planches, _puits
from age04_ville import _tonneau
from age05_batir import _boulets, _medaillon, _vitrail
from age05_ville import BRIQUE, CHAUX, PIERRE, _bandeau, _campanile, _cintre, _corniche, _corps, _croisee, _epi, _fronton, _lucarne, _pignons, _porte, _souche
from commun import cotes

NOYER, METAL = "bois_sombre", "fer_forge"


# --- Pièces ------------------------------------------------------------------------------------------------------

def _fut(m, x, y, z, L=2.0, R=0.13, a=0.0, cap=0.0, mat="bronze"):
    """Tube de canon : renforts, moulures, anses, bouton de culasse. x, y, z : ses tourillons ; la bouche vers -Y quand cap
    vaut 0 ; a : relevé (radians)."""
    d = (math.sin(cap) * math.cos(a), -math.cos(cap) * math.cos(a), math.sin(a))
    P = lambda t: (x + d[0] * t, y + d[1] * t, z + d[2] * t)
    g, b = -L * 0.42, L * 0.58
    m.barre(P(g), P(g + L * 0.3), R * 1.06, mat, 14)
    m.barre(P(g + L * 0.3), P(g + L * 0.52), R * 0.94, mat, 14, R * 0.88)
    m.barre(P(g + L * 0.52), P(b - 0.1), R * 0.82, mat, 14, R * 0.62)
    m.barre(P(b - 0.1), P(b), R * 0.66, mat, 14, R * 0.86)
    m.barre(P(b), P(b + 0.02), R * 0.5, "ombre", 12)
    for (t, k) in ((g + 0.03, 1.2), (g + L * 0.3, 1.14), (g + L * 0.52, 1.0), (g + L * 0.74, 0.84), (b - 0.12, 0.76), (b - 0.01, 0.92)):
        m.barre(P(t - 0.022), P(t + 0.022), R * k, mat, 14)
    m.barre(P(g - 0.05), P(g), R * 0.62, mat, 12, R * 1.1)
    m.sphere(P(g - 0.13), R * 0.42, mat, 8, 6)
    q = (math.cos(cap), math.sin(cap), 0.0)
    o = P(0.0)
    m.barre((o[0] - q[0] * R * 1.75, o[1] - q[1] * R * 1.75, o[2]), (o[0] + q[0] * R * 1.75, o[1] + q[1] * R * 1.75, o[2]), R * 0.42, mat, 9)
    for s in (-1, 1):                                                               # les anses
        e = [P(t) for t in (-0.02, 0.05, 0.15, 0.22)]
        h = (R * 0.8, R * 1.32, R * 1.32, R * 0.8)
        for i in range(3):
            m.barre((e[i][0] + s * q[0] * R * 0.4, e[i][1] + s * q[1] * R * 0.4, e[i][2] + h[i]), (e[i + 1][0] + s * q[0] * R * 0.4, e[i + 1][1] + s * q[1] * R * 0.4, e[i + 1][2] + h[i + 1]), R * 0.13, mat, 5)


def _affut_de_rempart(m, x, y, z, cap=0.0):
    """Petit affût à quatre roulettes et son canon, tourné vers cap (0 : la façade)."""
    c, s = math.cos(cap), math.sin(cap)
    Q = lambda u, v, h: (x + u * c - v * s, y + u * s + v * c, z + h)
    for e in (-1, 1):
        m.loft([[Q(e * k, a, b) for (a, b) in ((-0.55, 0.12), (0.6, 0.12), (0.6, 0.28), (0.15, 0.44), (-0.55, 0.52))] for k in (0.13, 0.2)], NOYER)
        for v in (-0.4, 0.42):
            m.barre(Q(e * 0.2, v, 0.12), Q(e * 0.29, v, 0.12), 0.12, NOYER, 9)
    m.boite(Q(0, 0.02, 0.18), (0.3, 0.9, 0.08), NOYER, 0.0, cap)
    _fut(m, *Q(0, -0.18, 0.55), 1.5, 0.115, 0.02, cap)


def _gabion(m, x, y, z, R=0.34, h=0.8):
    """Panier sans fond, plein de terre."""
    m.revolution([(R * 0.94, 0.0), (R, h * 0.4), (R * 0.96, h), (R * 0.84, h)], (x, y, z), "vannerie", 11)
    m.boule((x, y, z + h - 0.02), R * 0.84, "labour", 1, (1.0, 1.0, 0.38), 0.08)


def _faisceau(m, x, y, n=4, R=0.36):
    """Mousquets debout, appuyés les uns aux autres."""
    for i in range(n):
        a = 2 * math.pi * i / n + 0.4
        b = (x + R * math.cos(a), y + R * math.sin(a))
        h = (x + 0.05 * math.cos(a), y + 0.05 * math.sin(a))
        P = lambda t: (b[0] + (h[0] - b[0]) * t, b[1] + (h[1] - b[1]) * t, 0.05 + 1.42 * t)
        m.barre(P(0.0), P(0.3), 0.05, NOYER, 5, 0.03)
        m.barre(P(0.3), P(0.78), 0.028, NOYER, 5)
        m.barre(P(0.26), P(1.0), 0.02, METAL, 6)


def _ratelier(m, x, y, L=2.2, n=8, z=0.05, cap=0):
    """Mousquets rangés contre une barre."""
    P = lambda t, e, h: (x + t, y + e, z + h) if cap == 0 else (x + e, y + t, z + h)
    for s in (-1, 1):
        m.barre(P(s * L * 0.5, 0.12, 0.0), P(s * L * 0.5, 0.12, 1.25), 0.05, NOYER, 6)
    for (h, e) in ((0.2, 0.0), (1.0, 0.12)):
        m.barre(P(-L * 0.5 - 0.06, e, h), P(L * 0.5 + 0.06, e, h), 0.045, NOYER, 5)
    for i in range(n):
        t = -L * 0.5 + L * (i + 0.5) / n
        m.barre(P(t, -0.2, 0.0), P(t, -0.1, 0.45), 0.055, NOYER, 5, 0.032)
        m.barre(P(t, -0.1, 0.45), P(t, 0.06, 1.12), 0.028, NOYER, 5)
        m.barre(P(t, -0.11, 0.42), P(t, 0.14, 1.5), 0.02, METAL, 6)


def _haute_cheminee(m, x, y, z0, z1, l=0.9):
    """Cheminée de forge en brique, cerclée, la braise au bout."""
    m.loft([[(x + a * k, y + b * k, z) for (a, b) in ((-l / 2, -l / 2), (l / 2, -l / 2), (l / 2, l / 2), (-l / 2, l / 2))] for (k, z) in ((1.0, z0), (0.8, z1))], BRIQUE)
    for (t, e) in ((0.72, 0.05), (0.97, 0.1), (1.0, 0.16)):
        k = l * (1.0 - 0.2 * t) + 2 * e
        m.boite((x, y, z0 + (z1 - z0) * t), (k, k, 0.12), PIERRE, 0.02)
    m.boite((x, y, z1 + 0.07), (l * 0.5, l * 0.5, 0.05), "ombre")


# --- La manufacture d'armes ----------------------------------------------------------------------------------------

def manufacture_armes(m, d, r):
    """Le long corps des forges sur la rue, ses quatre cheminées, le portail aux mousquets croisés ; dans la cour, la
    forge des canons de fusil et son martinet, l'atelier des fûts, les râteliers, et la butte où l'on éprouve les armes."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.02)
    _dallage(m, r, 6.7, 6.7, 1.3)
    x, W, D = 0.0, 13.96, 5.0
    y = -6.72 + D * 0.5
    f = y - D * 0.5
    h1, h2 = 3.3, 2.6
    _corps(m, x, y, W, D, 0.0, h1, "moellons", True, True)
    m.boite((x, y, 0.28), (W, D + 0.1, 0.56), PIERRE, 0.03)
    _corps(m, x, y, W, D, h1, h2, BRIQUE, True, True)
    _bandeau(m, x, y, W - 0.04, D, h1 + 0.02, 0.1, 0.22)
    z = h1 + h2
    C = cotes(x, y, W, D)
    for (k, t) in enumerate((-5.55, -3.2, 3.2, 5.55)):                              # les forges, ouvertes sur la rue
        _cintre(m, C[0], t, 1.75, 2.55, 0.05, "ombre", 0.14)
        commun._piece_sur_cote(m, C[0], t, 0.55, 1.1, 0.7, 0.05, 0.05, BRIQUE)
        commun._piece_sur_cote(m, C[0], t, 0.95, 0.8, 0.12, 0.07, 0.05, "braise")
        for (e, l) in ((-0.55, 0.8), (0.55, 0.8)):                                   # le demi-vantail
            commun._piece_sur_cote(m, C[0], t + e * 1.02, 0.42, 0.5, 0.74, 0.09, 0.05, "bois_taille")
        _cintre(m, C[1], t, 1.5, 2.3, 0.05, "ombre", 0.12)
    for (i, t) in enumerate((-6.05, -4.7, -3.35, -2.0, 2.0, 3.35, 4.7, 6.05)):
        _croisee(m, C[0], t, h1 + 0.62, 0.8, 1.3, 3 * i + 1)
        if abs(t) < 5.0:
            _croisee(m, C[1], t, h1 + 0.62, 0.8, 1.3, 2 * i)
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    _pignons(m, x, y, W, D, z, 2.5, BRIQUE)
    p.toit(m, x, y, W - 0.44, D, z + 0.1, 2.5, "ardoise", 0.16, 0.14, "X")
    for t in (-5.55, -3.2, 3.2, 5.55):
        _haute_cheminee(m, x + t, y + 0.75, z + 1.0, z + 4.4, 0.85)
    for (i, t) in enumerate((-4.4, 4.4)):
        _lucarne(m, x + t, f + 0.12, z + 0.1, 0.7, 0.9, "ardoise", 1.6, bool(i), 7 * i + 2)
    # Le portail : deux colonnes, le fronton aux mousquets croisés.
    m.boite((x, f + 0.04, (z + 0.9) * 0.5), (3.2, 0.44, z + 0.9), PIERRE, 0.03)
    A = (x, f - 0.18, 3.2, "X", 0.0, -1.0)
    _cintre(m, A, 0.0, 1.9, 2.8, 0.05, "ombre", 0.1)
    for s in (-1, 1):
        commun._piece_sur_cote(m, A, s * 0.88, 1.0, 0.12, 1.9, 0.09, 0.05, "bois_taille")
        m.cylindre((x + s * 1.33, f - 0.36, 1.78), 0.15, 2.75, PIERRE, 12, 0.125)
        m.boite((x + s * 1.33, f - 0.36, 0.24), (0.42, 0.42, 0.44), PIERRE, 0.03)
        m.boite((x + s * 1.33, f - 0.36, 3.24), (0.4, 0.4, 0.2), PIERRE, 0.03)
        p.banniere(m, x + s * 1.95, f - 0.14, 5.75, 0.62, 1.9)
    m.boite((x, f - 0.34, 3.46), (3.3, 0.46, 0.24), PIERRE, 0.03)
    p.fen(m, A, 0.0, 4.0, 1.25, 1.35, PIERRE, ep=0.08, bord=0.13, croix=(2, 1), piece=11)
    _fronton(m, A, 0.0, z + 0.92, 3.4, 1.0, ep=0.12)
    p.toit(m, x, f + 1.3, 3.2, 3.0, z + 0.88, 1.0, "ardoise", 0.02, 0.1, "Y")
    for s in (-1, 1):
        a = (x - s * 0.75, f - 0.38, z + 1.02)
        b = (x + s * 0.6, f - 0.38, z + 1.62)
        P = lambda t: tuple(a[i] + (b[i] - a[i]) * t for i in range(3))
        m.barre(P(0.0), P(0.28), 0.075, NOYER, 6, 0.045)
        m.barre(P(0.28), P(1.0), 0.03, METAL, 6)
    _medaillon(m, x, f - 0.42, z + 1.32, 0.2)
    # La cour : à gauche la forge et son martinet, à droite l'atelier des fûts.
    g = y + D * 0.5
    for (s, l) in ((-1, 4.0), (1, 3.4)):
        ax, da = s * (6.98 - l * 0.5), 6.4
        ay = g + 0.02 + da * 0.5
        m.boite((ax + s * (l * 0.5 - 0.12), ay, 1.45), (0.24, da, 2.9), "moellons", 0.02)
        m.boite((ax, ay + da * 0.5 - 0.12, 1.45), (l, 0.24, 2.9), "moellons", 0.02)
        for k in range(4):
            q = g + 0.25 + (da - 0.5) * k / 3
            m.boite((ax - s * (l * 0.5 - 0.12), q, 1.45), (0.2, 0.2, 2.9), "bois_taille", 0.02)
            m.barre((ax - s * (l * 0.5 - 0.12), q, 2.35), (ax - s * (l * 0.5 - 0.7), q, 2.9), 0.06, "bois_taille", 5)
        m.boite((ax - s * (l * 0.5 - 0.12), ay, 2.92), (0.22, da, 0.2), "bois_taille", 0.02)
        p.toit(m, ax, ay, l - 0.2, da - 0.1, 3.0, 1.25, "tuile_ocre", 0.12, 0.13, "Y", 0.0, "moellons")
    m.boite((-5.9, 0.4, 0.45), (1.5, 1.5, 0.9), BRIQUE, 0.03)                           # le foyer, sa hotte, l'enclume
    m.boite((-5.9, 0.4, 0.93), (1.0, 1.0, 0.08), "braise")
    _haute_cheminee(m, -6.2, 0.4, 1.9, 6.3, 0.95)
    m.boite((-4.1, 0.5, 0.3), (0.5, 0.5, 0.6), NOYER, 0.03)
    m.boite((-4.1, 0.5, 0.7), (0.66, 0.24, 0.2), METAL, 0.04)
    m.boite((-5.3, 3.3, 0.35), (0.9, 0.7, 0.7), PIERRE, 0.03)                           # le martinet : l'arbre, le manche, la tête
    m.barre((-4.1, 1.9, 1.0), (-4.1, 4.4, 1.0), 0.2, "bois_taille", 9)
    m.barre((-6.4, 3.3, 1.05), (-4.0, 3.3, 1.18), 0.09, "bois_taille", 6)
    m.boite((-5.3, 3.3, 1.0), (0.34, 0.34, 0.6), METAL, 0.03)
    for k in range(3):                                                              # l'établi des fûts, des mousquets en cours
        m.boite((5.9, 0.0 + 1.8 * k, 0.78), (0.9, 1.5, 0.08), "bois_taille", 0.02)
        for (a, b) in ((-0.36, -0.6), (0.36, -0.6), (-0.36, 0.6), (0.36, 0.6)):
            m.boite((5.9 + a, 1.8 * k + b, 0.38), (0.09, 0.09, 0.74), NOYER)
        for i in range(3):
            q = 1.8 * k - 0.45 + 0.42 * i
            m.barre((5.55, q, 0.86), (6.25, q + 0.12, 0.86), 0.035, NOYER, 5, 0.022)
    _ratelier(m, 3.35, 2.2, 3.2, 9, 0.05, 1)
    _ratelier(m, -2.75, 3.6, 2.6, 8, 0.05, 1)
    _faisceau(m, 0.0, -0.4)
    _faisceau(m, 1.35, 0.7)
    for (a, b, q) in ((-1.4, -0.6, 0.1), (-0.5, 1.6, 0.0), (-0.5, 1.6, 0.0), (0.9, 2.6, 0.2)):
        _coffre(m, a, b, q, 1.5)
    m.loft([[(-2.0 + e, 4.95, 0.05), (2.0 - e, 4.95, 0.05), (2.0 - e, 6.9, 0.05 + h), (-2.0 + e, 6.9, 0.05 + h)] for (e, h) in ((0.0, 0.0), (0.35, 1.9))], "labour")   # la butte d'épreuve et ses cibles
    for (k, t) in enumerate((-1.0, 0.0, 1.0)):
        m.barre((t, 5.0, 0.0), (t, 5.0, 1.0), 0.05, "bois_brut", 5)
        for (q, c) in ((0.42, "lin"), (0.3, "camp"), (0.17, "lin"), (0.07, "ombre")):
            m.cylindre((t, 4.96 - 0.1 * (0.42 - q), 1.25), q, 0.04, c, 14, axe="Y")
    for (a, b) in ((2.6, 5.6), (3.2, 5.9), (2.7, 6.3)):
        _tonneau(m, a, b)


# --- La fonderie d'artillerie ----------------------------------------------------------------------------------------

def _mortier(m, x, y, z=0.05):
    """Gros mortier de bronze sur son plateau, la gueule en l'air."""
    m.boite((x, y, z + 0.16), (0.95, 1.2, 0.32), NOYER, 0.03)
    for s in (-1, 1):
        m.boite((x + s * 0.36, y, z + 0.45), (0.14, 0.7, 0.4), NOYER, 0.03)
    a = 0.95
    P = lambda t: (x, y - t * math.cos(a), z + 0.52 + t * math.sin(a))
    m.sphere(P(-0.12), 0.24, "bronze", 12, 8)
    m.barre(P(-0.1), P(0.62), 0.29, "bronze", 14, 0.27)
    for t in (0.05, 0.32, 0.6):
        m.barre(P(t - 0.03), P(t + 0.03), 0.325, "bronze", 14)
    m.barre(P(0.63), P(0.64), 0.2, "ombre", 12)


def fonderie_artillerie(m, d, r):
    """La halle de coulée, pignon à volutes sur la rue et grande arche ; à gauche le four et sa haute cheminée, à droite la
    tour où l'on fore les tubes, pendus au treuil ; dans la cour, les canons finis, les mortiers, la chèvre et la poudrière."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.02)
    _dallage(m, r, 6.7, 6.7, 1.3)
    # La halle, faîtage vers la rue.
    x, W, D, h = -0.4, 6.4, 8.6, 5.0
    y = -6.7 + D * 0.5
    f = y - D * 0.5
    _corps(m, x, y, W, D, 0.0, h, BRIQUE, True, True)
    m.boite((x, y, 0.35), (W + 0.02, D + 0.1, 0.7), PIERRE, 0.03)
    _bandeau(m, x, y, W, D, h, 0.12, 0.2)
    p.toit(m, x, y, W, D - 0.95, h + 0.1, 3.0, "ardoise", 0.16, 0.15, "Y")
    C = cotes(x, y, W, D)
    g = [(-3.3, 0.0), (-3.25, 0.7), (-2.75, 1.05), (-2.3, 1.75), (-1.75, 1.95), (-1.5, 2.65), (-0.85, 3.0), (-0.75, 3.55), (0.75, 3.55), (0.85, 3.0), (1.5, 2.65), (1.75, 1.95), (2.3, 1.75), (2.75, 1.05), (3.25, 0.7), (3.3, 0.0)]
    for yy in (f + 0.16, y + D * 0.5 - 0.16):                                        # les pignons à volutes
        m.loft([[(x + a, yy + e, h + b) for (a, b) in g] for e in (-0.18, 0.18)], BRIQUE)
        for (a, b) in zip(g, g[1:]):
            m.barre((x + a[0], yy, h + a[1]), (x + b[0], yy, h + b[1]), 0.13, PIERRE, 5)
    m.boite((x, f + 0.1, h + 3.62), (1.7, 0.5, 0.16), PIERRE, 0.02)
    for (a, b) in ((-3.2, 0.75), (3.2, 0.75), (0.0, 3.7)):
        m.revolution([(0.16, 0.0), (0.1, 0.12), (0.2, 0.34), (0.12, 0.58), (0.0, 0.7)], (x + a, f + 0.14, h + b), PIERRE, 8)
    A = C[0]
    _cintre(m, A, 0.0, 3.2, 3.9, 0.05, "ombre", 0.2)
    commun._piece_sur_cote(m, A, 0.0, 0.3, 2.5, 0.5, 0.05, 0.05, "moellons")
    commun._piece_sur_cote(m, A, 0.0, 0.6, 1.9, 0.14, 0.07, 0.05, "braise")
    for s in (-1, 1):
        commun._piece_sur_cote(m, A, s * 1.82, 1.4, 0.34, 2.7, 0.14, 0.05, "bois_taille")
        commun._piece_sur_cote(m, A, s * 2.55, 2.55, 0.42, 4.9, 0.1, 0.1, PIERRE)
        p.banniere(m, x + s * 2.55, f - 0.16, 4.75, 0.62, 1.9)
        _vitrail(m, A, s * 1.35, 0.85, 1.35, h + 0.45, 0.12, 5 + s)
    _medaillon(m, x, f - 0.16, 4.5, 0.3)
    _vitrail(m, (A[0], A[1] - 0.02, *A[2:]), 0.0, 0.7, 1.1, h + 1.75, 0.1, 9)
    for k in (2, 3):
        for (i, t) in enumerate((-2.9, 0.0, 2.9)):
            _vitrail(m, C[k], t, 1.0, 2.0, 2.3, 0.13, 3 * i + k)
    for (i, t) in enumerate((-1.9, 0.0, 1.9)):
        _cintre(m, C[1], t, 1.4, 2.6 + (0.6 if i == 1 else 0.0), 0.05, "ombre", 0.13)
    zf = h + 3.05
    m.boite((x, y + 0.6, zf + 0.35), (1.1, 3.6, 0.8), NOYER, 0.03)                       # le lanterneau
    for i in range(8):
        for s in (-1, 1):
            m.boite((x + s * 0.57, y - 0.95 + 0.44 * i, zf + 0.36), (0.05, 0.27, 0.5), "ombre")
    p.toit(m, x, y + 0.6, 1.1, 3.6, zf + 0.72, 0.5, "ardoise", 0.16, 0.1, "Y")
    # Le four, voûté, et sa cheminée.
    fx, fy = -5.35, -2.3
    m.boite((fx, fy, 1.15), (3.1, 4.6, 2.3), BRIQUE, 0.03)
    m.revolution([(1.42, -2.2), (1.42, 2.2)], (fx, fy, 2.2), BRIQUE, 18, "Y")
    for t in (-1.9, -0.65, 0.65, 1.9):
        m.revolution([(1.47, t - 0.07), (1.47, t + 0.07)], (fx, fy, 2.2), METAL, 18, "Y")
    F = cotes(fx, fy, 3.1, 4.6)
    _cintre(m, F[0], 0.0, 1.1, 1.3, 0.1, "braise", 0.2)
    _haute_cheminee(m, fx - 0.2, fy + 3.0, 0.0, 10.4, 1.5)
    _muret(m, (-6.75, -6.7), (-4.2, -6.7), 1.0)
    for i in range(14):                                                                        # le charbon
        (a, b) = p.pol(-5.3, -5.6, r.uniform(0.0, 0.8), r.uniform(0, 360))
        p.rocher(m, r, (a, b, 0.1 + 0.16 * r.random()), r.uniform(0.15, 0.27), "charbon", detail=False)
    # La tour de forage : bas de pierre, chambre de bois, le tube pendu au treuil.
    tx, ty, l = 4.9, -4.6, 3.7
    _corps(m, tx, ty, l, l + 0.2, 0.0, 3.0, "moellons", True, True)
    T = cotes(tx, ty, l, l + 0.2)
    _porte(m, T[0], 0.0, 1.1, 2.1)
    for (a, b) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        m.boite((tx + a * (l * 0.5 - 0.16), ty + b * (l * 0.5 - 0.06), 5.0), (0.3, 0.3, 4.0), "bois_taille", 0.02)
    for z in (3.12, 5.0, 6.95):
        for b in (-1, 1):
            m.boite((tx, ty + b * (l * 0.5 - 0.06), z), (l, 0.26, 0.24), "bois_taille", 0.02)
            m.boite((tx + b * (l * 0.5 - 0.16), ty, z), (0.26, l + 0.1, 0.24), "bois_taille", 0.02)
    for b in (-1, 1):
        for s in (-1, 1):
            m.barre((tx + s * 1.6, ty + b * (l * 0.5 - 0.06), 5.1), (tx + s * 0.3, ty + b * (l * 0.5 - 0.06), 6.85), 0.08, "bois_taille", 5)
    m.boite((tx, ty + 0.1, 4.0), (l - 0.6, l - 0.5, 1.6), CHAUX, 0.0)
    p.toit(m, tx, ty, l, l + 0.2, 7.1, 2.1, "ardoise", 0.12, 0.13, "X", 1.7)
    _epi(m, tx, ty, 9.25)
    m.barre((tx - 1.5, ty - 1.2, 6.6), (tx + 1.5, ty - 1.2, 6.6), 0.13, NOYER, 8)
    m.barre((tx, ty - 1.2, 6.5), (tx, ty - 1.2, 6.2), 0.03, "corde", 5)
    _fut(m, tx, ty - 1.2, 5.3, 1.8, 0.15, -math.pi * 0.5)
    # La cour : les canons finis, les mortiers, les boulets, la chèvre, la poudrière.
    for k in range(4):
        q = -3.4 + 1.05 * k
        for e in (-0.6, 0.55):
            m.boite((q, 4.7 + e, 0.17), (0.7, 0.2, 0.24), "bois_taille", 0.02)
        _fut(m, q, 4.6, 0.44, 2.3, 0.17)
    for (a, b) in ((2.1, 1.2), (3.5, 1.2)):
        _mortier(m, a, b)
    _boulets(m, 2.0, 3.0, 4, 0.13)
    _boulets(m, 3.4, 3.0, 4, 0.13)
    _boulets(m, 0.95, 3.4, 3, 0.13)
    cx, cy = -4.9, 3.4
    for (a, b) in ((-1.4, -1.2), (1.4, -1.2), (0.0, 1.7)):
        m.barre((cx + a, cy + b, 0.0), (cx, cy, 4.0), 0.09, "bois_taille", 6)
    m.sphere((cx, cy, 3.75), 0.15, NOYER, 8, 6)
    m.barre((cx, cy, 3.7), (cx, cy, 1.45), 0.022, "corde", 4)
    _fut(m, cx, cy, 1.2, 1.9, 0.15, 0.06, 0.5)
    for (a, b) in ((0.0, 0.0), (0.0, 1.0)):
        m.barre((-1.3 + 0.9 * b, 6.4, 0.05), (-1.3 + 0.9 * b, 6.4, 0.06), 0.02, "corde", 4)
    q = (5.2, 5.1)                                                                         # poudrière de pierre, voûtée, à part
    m.boite((*q, 1.1), (3.2, 3.2, 2.2), "moellons", 0.03)
    _chaines(m, *q, 3.2, 3.2, 0.0, 2.2)
    p.toit(m, *q, 3.2, 3.2, 2.2, 1.5, "tuile_ocre", 0.2, 0.18, "X", 0.0, "moellons")
    p.huis(m, cotes(*q, 3.2, 3.2)[3], 0.0, 0.9, 1.7, METAL, PIERRE, 0.16, z=0.06, bord=0.14)
    for (a, b) in ((2.9, 5.0), (2.8, 5.75), (3.05, 6.4)):
        _tonneau(m, a, b)
    _planches(m, 0.3, 6.35, 1.8, 4)
    m.barre((5.9, 0.4, 0.0), (5.9, 0.4, 5.4), 0.07, NOYER, 8, 0.05)
    p.banniere(m, 6.3, 0.4, 5.3, 0.7, 1.8)


# --- La forteresse bastionnée ------------------------------------------------------------------------------------------

def _rempart(m, pts, i0, i1, h, talus, os_=False):
    """Bords i0 à i1 d'une enceinte, talutés vers le dehors : pied de moellons, brique, cordon et parapet de terre à
    embrasures. pts : le tracé du haut, dans le sens où l'on marche le dehors à droite."""
    for k in range(i0, i1):
        a, b = pts[k], pts[k + 1]
        L = math.dist(a, b)
        u = ((b[0] - a[0]) / L, (b[1] - a[1]) / L)
        n = (u[1], -u[0])
        rot = math.atan2(u[1], u[0])
        P = lambda t, e, z: (a[0] + u[0] * t + n[0] * e, a[1] + u[1] * t + n[1] * e, z)
        zm = h * 0.42
        for (z0, z1, mat) in ((0.0, zm, "moellons"), (zm, h, BRIQUE)):
            e0, e1 = talus * (1 - z0 / h), talus * (1 - z1 / h)
            m.face([P(-e0 * 0.4, e0, z0), P(L + e0 * 0.4, e0, z0), P(L + e1 * 0.4, e1, z1), P(-e1 * 0.4, e1, z1)], mat, (*n, 0.2))
            if os_:                                                                              # à demi bâtie : le pied seul, et l'échafaudage
                m.boite(P(L * 0.5, e1 - 0.45, zm * 0.5), (L, 0.8, zm), mat, 0.0, rot)
                for i in range(int(L / 2.2) + 1):
                    t = min(L - 0.2, 0.2 + 2.2 * i)
                    m.barre(P(t, -0.9, 0.0), P(t, -0.9, h + 0.5), 0.05, "bois_taille", 5)
                m.boite(P(L * 0.5, -0.9, h * 0.72), (L, 0.5, 0.06), "bois_taille", 0.0, rot)
                break
        if os_:
            continue
        m.boite(P(L * 0.5, 0.05, h), (L + 0.16, 0.26, 0.2), PIERRE, 0.04, rot)                 # le cordon
        c = max(1, round(L / 2.3))
        for i in range(c):                                                                      # merlons, épais, couverts d'herbe
            t0, t1 = L * i / c + (0.0 if i == 0 else 0.32), L * (i + 1) / c - (0.0 if i == c - 1 else 0.32)
            m.loft([[P(t, e, z) for (e, z) in ((0.0, h + 0.05), (-0.95, h + 0.05), (-0.8, h + 0.9), (-0.12, h + 0.98))] for t in (t0, t1)], BRIQUE)
            m.loft([[P(t, e, z) for (e, z) in ((-0.1, h + 0.96), (-0.84, h + 0.88), (-0.78, h + 1.02), (-0.18, h + 1.1))] for t in (t0 + 0.03, t1 - 0.03)], "herbe")
        if c > 1:
            for i in range(1, c):
                m.boite(P(L * i / c, -0.42, h + 0.12), (0.64, 0.9, 0.2), PIERRE, 0.0, rot)


def _chaine_de_pointe(m, q, dehors, h, talus, haut=None):
    """Chaîne de pierre à l'angle d'un bastion."""
    for k in range(int((haut or h) / 0.42)):
        z = 0.2 + 0.42 * k
        e = talus * (1 - z / h) * 1.05
        l = 0.62 if k % 2 else 0.44
        m.boite((q[0] + dehors[0] * (e - 0.12), q[1] + dehors[1] * (e - 0.12), z), (l, l, 0.36), PIERRE, 0.03, math.atan2(dehors[1], dehors[0]))


def _echauguette(m, x, y, z, R=0.55):
    """Guérite de pierre à la pointe d'un bastion, sous son dôme."""
    m.revolution([(0.06, -1.1), (R * 0.7, -0.45), (R * 1.12, -0.1), (R, 0.0), (R, 1.75), (R * 1.18, 1.82), (R * 1.18, 1.95)], (x, y, z), PIERRE, 12)
    m.revolution([(R * 1.12, 1.95), (R * 0.98, 2.3), (R * 0.55, 2.62), (0.0, 2.78)], (x, y, z), "zinc", 12)
    m.sphere((x, y, z + 2.86), 0.1, "bronze", 7, 5)
    for k in range(6):
        a = math.pi * k / 3 + 0.4
        m.boite((x + R * 1.01 * math.cos(a), y + R * 1.01 * math.sin(a), z + 1.05), (0.04, 0.12, 0.6), "ombre", 0.0, a)


def _trace_bastionne():
    """Le tracé du haut des murs, le dehors à droite : depuis la porte, vers l'est, puis le nord, puis l'ouest."""
    q = [(4.4, 7.0), (4.4, 8.9), (10.3, 10.3), (8.9, 4.4), (7.0, 4.4)]
    T = []
    for (a, b, inv) in ((1, -1, False), (1, 1, True), (-1, 1, False), (-1, -1, True)):
        l = [(a * x, b * y) for (x, y) in q]
        T += l[::-1] if inv else l
    return T + [T[0]]


def _forteresse_a_demi(m, r, h, talus):
    """En chantier, ou quand les boulets l'ont ouverte : le pied des murs, la porte sans son comble, le rez-de-chaussée du logis."""
    T = _trace_bastionne()
    _rempart(m, T, 0, len(T) - 1, h, talus, True)
    w = 1 / math.sqrt(2)
    for (a, b) in ((1, -1), (1, 1), (-1, 1), (-1, -1)):
        _chaine_de_pointe(m, (a * 10.3, b * 10.3), (a * w, b * w), h, talus, h * 0.62)
        _chaine_de_pointe(m, (a * 4.4, b * 8.9), (-a * 0.6, b * 0.8), h, talus, h * 0.5)
        _chaine_de_pointe(m, (a * 8.9, b * 4.4), (a * 0.8, -b * 0.6), h, talus, h * 0.5)
        for i in range(9):                                                                     # la pierre qui attend, ou qui est tombée
            p.rocher(m, r, (a * r.uniform(4.6, 7.6), b * r.uniform(4.6, 7.6), 0.15), r.uniform(0.2, 0.45), "moellons", detail=False)
    f = -7.0
    m.boite((0, f + 0.6, 1.9), (4.6, 2.9, 3.8), PIERRE, 0.04)
    _cintre(m, (0, f - 0.85, 4.6, "X", 0.0, -1.0), 0.0, 2.1, 3.2, 0.05, "bois_sombre", 0.2)
    for s in (-1, 1):
        m.barre((s * 2.6, f - 1.5, 0.0), (s * 2.6, f - 1.5, 5.6), 0.06, "bois_taille", 5)
        m.barre((s * 2.6, f - 1.5, 0.3), (0, f - 1.5, 4.4), 0.04, "bois_taille", 4)
    m.boite((0, f - 1.35, 4.45), (5.6, 0.8, 0.07), "bois_taille")
    x, y, W, D = 0.0, 1.55, 7.0, 4.2
    m.boite((x, y, 0.3), (W, D, 0.6), PIERRE, 0.03)
    for s in (-1, 1):
        m.boite((x, y + s * (D * 0.5 - 0.2), 1.6), (W, 0.4, 3.2), PIERRE, 0.02)
        m.boite((x + s * (W * 0.5 - 0.2), y, 1.6), (0.4, D, 3.2), PIERRE, 0.02)
    for i in range(6):
        m.boite((x - 2.9 + 1.16 * i, y, 3.3), (0.18, D, 0.2), "bois_taille", 0.02)
    for (a, b) in ((-3.3, -2.0), (3.1, -2.4), (2.9, 4.0)):
        _planches(m, a, b, 1.8, 5)


def forteresse(m, d, r):
    """Quatre bastions en pointe, des courtines basses et épaisses que le boulet n'ébrèche guère, la porte royale ; au
    milieu, le logis du gouverneur, la place d'armes, le puits et les poudres."""
    p.sol(m, r, 10.95, 10.9, "sol", irreg=0.02)
    _dallage(m, r, 5.0, 5.0, 1.3)
    h, talus = 4.1, 0.62
    if m.nom.endswith("_OS"):
        _forteresse_a_demi(m, r, h, talus)
        return
    T = _trace_bastionne()
    _rempart(m, T, 0, len(T) - 1, h, talus)
    for (k, (a, b)) in enumerate(((1, -1), (1, 1), (-1, 1), (-1, -1))):
        # Le terre-plein du bastion, et sa rampe vers la cour.
        haut = [(a * x, b * y, h) for (x, y) in ((4.4, 4.4), (4.4, 8.9), (10.3, 10.3), (8.9, 4.4))]
        m.face(haut, "herbe", (0, 0, 1))
        for (s, e) in (((4.4, 4.4), (4.4, 7.0)), ((7.0, 4.4), (4.4, 4.4))):
            m.face([(a * s[0], b * s[1], 0.0), (a * e[0], b * e[1], 0.0), (a * e[0], b * e[1], h), (a * s[0], b * s[1], h)], "moellons", ((-a, 0, 0) if s[0] == e[0] else (0, -b, 0)))
        w = 1 / math.sqrt(2)
        _chaine_de_pointe(m, (a * 10.3, b * 10.3), (a * w, b * w), h, talus)
        _chaine_de_pointe(m, (a * 4.4, b * 8.9), (-a * 0.6, b * 0.8), h, talus)
        _chaine_de_pointe(m, (a * 8.9, b * 4.4), (a * 0.8, -b * 0.6), h, talus)
        _echauguette(m, a * 9.95, b * 9.95, h + 0.3)
        for (x, y, cap) in ((7.3, 8.75, 0.0), (8.75, 7.3, 1.0)):                               # deux canons par bastion
            c = (0.0 if b < 0 else math.pi) if cap == 0.0 else (math.pi * 0.5 if a > 0 else -math.pi * 0.5)
            _affut_de_rempart(m, a * (x - 0.55 * cap), b * (y - 0.55 * (1 - cap)), h + 0.02, c)
        _boulets_h(m, a * 6.2, b * 6.2, h, 3, 0.1)
        for i in range(8):                                                                     # la rampe
            m.boite((a * (4.4 - 0.32 - 0.36 * i), b * 5.0, (h - 0.5 * i) * 0.5), (0.38, 1.15, max(0.1, h - 0.5 * i)), "moellons")
    # Les courtines : leur terre-plein, derrière les parapets.
    for (x, y, lx, ly) in ((0, -5.7, 8.8, 2.6), (0, 5.7, 8.8, 2.6), (-5.7, 0, 2.6, 8.8), (5.7, 0, 2.6, 8.8)):
        m.boite((x, y, h * 0.5), (lx, ly, h), "moellons", 0.0)
        m.boite((x, y, h + 0.03), (lx - 0.1, ly - 0.1, 0.08), "herbe", 0.0)
    # La porte royale.
    f = -7.0
    m.boite((0, f + 0.6, 2.9), (4.6, 2.9, 5.8), PIERRE, 0.04)
    A = (0, f - 0.85, 4.6, "X", 0.0, -1.0)
    _cintre(m, A, 0.0, 2.1, 3.2, 0.05, "ombre", 0.2)
    for s in (-1, 1):
        commun._piece_sur_cote(m, A, s * 0.94, 1.15, 0.2, 2.2, 0.1, 0.05, "bois_taille")
        for e in (1.42, 2.02):
            m.cylindre((s * e, f - 1.08, 1.95), 0.17, 3.0, PIERRE, 12, 0.14)
            m.boite((s * e, f - 1.05, 0.25), (0.48, 0.5, 0.5), PIERRE, 0.03)
            m.boite((s * e, f - 1.05, 3.55), (0.44, 0.46, 0.22), PIERRE, 0.03)
        p.banniere(m, s * 3.0, f - 0.62, 4.0, 0.8, 2.4)
        m.barre((s * 0.95, f - 0.95, 3.5), (s * 0.95, f - 3.1, 0.2), 0.03, METAL, 4)
        m.boite((s * 1.95, f - 0.75, 6.1), (0.34, 0.34, 0.5), PIERRE, 0.03)
        m.sphere((s * 1.95, f - 0.75, 6.52), 0.24, METAL, 10, 7)
    m.boite((0, f - 1.0, 3.82), (4.9, 0.7, 0.34), PIERRE, 0.03)
    _bandeau(m, 0, f + 0.6, 4.6, 2.9, 5.8, 0.18, 0.2)
    _fronton(m, A, 0.0, 5.92, 3.2, 1.1, ep=0.4)
    _medaillon(m, 0, f - 1.28, 6.32, 0.34)
    p.fen(m, A, 0.0, 4.25, 1.3, 1.1, PIERRE, ep=0.08, bord=0.13, croix=(2, 1), piece=4)
    p.toit(m, 0, f + 0.75, 4.4, 2.6, 5.9, 1.3, "ardoise", 0.1, 0.12, "X", 1.0)
    m.loft([[(q, f - 0.95, 0.2), (q, f - 3.3, 0.12), (q, f - 3.3, 0.02), (q, f - 0.95, 0.06)] for q in (-1.15, 1.15)], "bois_taille")
    _cintre(m, (0, f + 2.06, 4.6, "X", 0.0, 1.0), 0.0, 2.1, 3.2, 0.05, "ombre", 0.16)
    # Le logis du gouverneur.
    x, y, W, D = 0.0, 1.55, 7.0, 4.2
    z = 0.0
    C = cotes(x, y, W, D)
    for (e, he) in enumerate((3.2, 2.8)):
        _corps(m, x, y, W, D, z, he, PIERRE if e == 0 else BRIQUE, True, True)
        if e:
            _bandeau(m, x, y, W - 0.04, D, z + 0.02, 0.1, 0.22)
        for k in (0, 1):
            for (i, t) in enumerate((-2.75, -1.55, 1.55, 2.75)):
                _croisee(m, C[k], t, z + 0.85, 0.75, 1.45, 3 * i + 2 * e + k, "" if e == 0 or k else ("rond" if i % 2 else "pointu"))
        z += he
    _porte(m, C[0], 0.0, 1.2, 2.2)
    _croisee(m, C[0], 0.0, 3.2 + 0.85, 1.1, 1.45, 9, "rond")
    _corniche(m, x, y, W - 0.1, D, z + 0.08)
    p.toit(m, x, y, W - 0.2, D, z + 0.1, 2.7, "ardoise", 0.16, 0.14, "X", 1.7)
    for (i, t) in enumerate((-1.9, 1.9)):
        _lucarne(m, x + t, y - D * 0.5 + 0.12, z + 0.1, 0.7, 0.9, "ardoise", 1.6, bool(i), 5 + i)
        _souche(m, x + t * 1.55, y + 0.95, z + 0.6, z + 3.4, 0.55, 1.0)
    _campanile(m, x, y, z + 2.35, 1.2, 0.95, 0.42)
    # La place d'armes.
    _puits(m, 3.2, -2.6)
    _faisceau(m, -3.0, -1.6)
    _faisceau(m, -3.6, -2.9)
    _boulets(m, 2.6, -1.3, 3, 0.13)
    for (a, b) in ((-3.9, 3.0), (-3.8, 3.7), (3.9, 3.4)):
        _tonneau(m, a, b)
    _coffre(m, 3.8, 2.4, 1.5, 1.0)


def _boulets_h(m, x, y, z, n, R):
    for k in range(n):
        for i in range(n - k):
            for j in range(n - k):
                m.sphere((x + (i - (n - k - 1) * 0.5) * 2 * R, y + (j - (n - k - 1) * 0.5) * 2 * R, z + R + k * R * 1.42), R, METAL, 7, 5)


# --- Le canon ----------------------------------------------------------------------------------------------------------

def canon(m, d, r):
    """L'affût sans son tube ni ses roues : deux flasques ferrées qui descendent jusqu'à la crosse, entretoises, essieu,
    écouvillon et seau. L'avant vers -Y ; l'essieu en (0 ; -0,1 ; 0,68)."""
    for s in (-1, 1):
        m.loft([[(s * q, a, b) for (a, b) in ((-0.62, 0.72), (-0.1, 0.62), (0.7, 0.5), (1.75, 0.05), (2.0, 0.03), (2.05, 0.2), (1.0, 0.72), (0.35, 0.93), (-0.5, 1.02), (-0.66, 0.9))] for q in (0.17, 0.27)], "bois_taille")
        for (a, z, h) in ((-0.5, 0.86, 0.36), (0.02, 0.8, 0.42), (0.6, 0.69, 0.42), (1.25, 0.42, 0.42)):
            m.boite((s * 0.22, a, z), (0.125, 0.07, h), METAL, 0.01)
        m.boite((s * 0.22, -0.12, 1.02), (0.13, 0.34, 0.05), METAL, 0.01)                     # la susbande des tourillons
        m.barre((s * 0.3, 1.8, 0.24), (s * 0.44, 1.8, 0.24), 0.03, METAL, 6)
    for (a, z) in ((-0.45, 0.8), (0.62, 0.62), (1.55, 0.26)):
        m.boite((0, a, z), (0.36, 0.14, 0.2), "bois_sombre", 0.02)
    m.boite((0, 1.95, 0.13), (0.5, 0.24, 0.16), METAL, 0.02)                                  # la crosse et son anneau
    m.barre((0, 2.05, 0.14), (0, 2.22, 0.16), 0.045, METAL, 6)
    m.barre((-0.86, -0.1, 0.68), (0.86, -0.1, 0.68), 0.055, METAL, 9)
    m.boite((0, -0.1, 0.68), (0.96, 0.2, 0.18), "bois_sombre", 0.02)
    m.boite((0, 0.42, 0.86), (0.3, 0.3, 0.1), "bois_taille", 0.02)                            # le coin de mire
    m.barre((0.36, -0.5, 0.66), (0.36, 1.55, 0.36), 0.022, "bois_taille", 5)                 # l'écouvillon, au flanc
    m.barre((0.36, -0.72, 0.69), (0.36, -0.5, 0.66), 0.062, "lin", 8)
    m.revolution([(0.1, 0.0), (0.13, 0.24)], (-0.42, 1.0, 0.3), "bois_sombre", 9)            # le seau
    m.barre((-0.42, 1.0, 0.54), (-0.3, 1.0, 0.66), 0.012, METAL, 4)


def canon_tube(m, d, r):
    """Le tube, de bronze. L'origine est à ses tourillons ; la bouche vers -Y, un peu relevée."""
    _fut(m, 0.0, 0.0, 0.0, 2.35, 0.155, 0.05)


def canon_roue(m, d, r):
    """Grande roue à dix rais, cerclée de fer. Axe X, l'origine au moyeu."""
    R = 0.68
    m.revolution([(0.07, -0.17), (0.1, -0.12), (0.125, -0.04), (0.125, 0.04), (0.1, 0.12), (0.07, 0.17)], (0, 0, 0), "bois_sombre", 10, "X")
    for k in range(10):
        a = 2 * math.pi * k / 10
        m.barre((0, 0.1 * math.cos(a), 0.1 * math.sin(a)), (0, (R - 0.08) * math.cos(a), (R - 0.08) * math.sin(a)), 0.034, "bois_taille", 6, 0.028)
    n = 30
    J = lambda q, x: [(x, q * math.cos(2 * math.pi * i / n), q * math.sin(2 * math.pi * i / n)) for i in range(n)]
    m.loft([J(R - 0.12, -0.045), J(R - 0.02, -0.045), J(R - 0.02, 0.045), J(R - 0.12, 0.045), J(R - 0.12, -0.045)], "bois_taille", False, False)
    m.loft([J(R - 0.025, -0.052), J(R, -0.052), J(R, 0.052), J(R - 0.025, 0.052), J(R - 0.025, -0.052)], METAL, False, False)


# --- Le fort bastionné des pillards ---------------------------------------------------------------------------------------

def _toile(m, x, y, z, l=0.7, h=1.3, n=(0, -1)):
    """Toile de guède pendue à un mur, face à n."""
    u = (-n[1], n[0])
    for s in (1, -1):
        m.face([(x + u[0] * a * l + n[0] * 0.01 * s, y + u[1] * a * l + n[1] * 0.01 * s, z + b * h) for (a, b) in ((-0.5, 0.0), (0.5, 0.0), (0.45, -0.8), (0.0, -1.0), (-0.45, -0.8))], "guede", (n[0] * s, n[1] * s, 0))


def fort_mur(m, d, r):
    """Deux mètres de courtine basse et épaisse, le long de X : long talus devant (-Y), cordon, gabions, banquette derrière."""
    m.loft([[(q, -1.35, -1.0), (q, -1.3, 0.0), (q, -0.72, 2.75), (q, 0.75, 2.75), (q, 0.95, 0.0), (q, 0.95, -1.0)] for q in (-1.02, 1.02)], "moellons")
    m.boite((0, -0.7, 2.78), (2.04, 0.28, 0.17), PIERRE, 0.0)
    m.loft([[(q, -0.68, 2.84), (q, -0.6, 3.45), (q, 0.0, 3.4), (q, 0.12, 2.75)] for q in (-1.02, 1.02)], "labour")
    for q in (-0.68, 0.0, 0.68):
        _gabion(m, q, -0.28, 3.3, 0.33, 0.72)
    m.boite((0, 0.62, 2.8), (2.04, 0.5, 0.1), "bois_brut", 0.0)


def fort_porte(m, d, r):
    """La porte du fort, close : arc bas dans un massif taluté, vantaux ferrés, terre et gabions au-dessus, crâne et toiles."""
    for s in (-1, 1):
        m.loft([[(s * q, -1.45, -1.0), (s * q, -1.4, 0.0), (s * q, -1.0, 3.5), (s * q, 0.9, 3.5), (s * q, 1.0, -1.0)] for q in (0.72, 1.12)], "moellons")
        m.boite((s * 0.35, -0.5, 1.2), (0.68, 0.16, 2.5), "bois_taille", 0.01)
        for z in (0.45, 1.25, 2.05):
            m.boite((s * 0.35, -0.6, z), (0.64, 0.05, 0.12), METAL)
            for k in range(3):
                m.boule((s * (0.14 + 0.21 * k), -0.64, z), 0.035, METAL, 0)
        _toile(m, s * 0.93, -1.12, 3.2, 0.36, 1.7)
    m.loft([[(q, -1.12, 2.45), (q, -1.0, 3.5), (q, 0.9, 3.5), (q, 0.9, 2.45)] for q in (-0.75, 0.75)], "moellons")
    _cintre(m, (0, -1.13, 2.2, "X", 0.0, -1.0), 0.0, 1.4, 0.75, 1.72, "bois_sombre", 0.16)
    m.boite((0, 0.0, 3.56), (2.3, 2.1, 0.18), PIERRE, 0.0)
    m.loft([[(q, -1.0, 3.62), (q, -0.9, 4.2), (q, -0.35, 4.15), (q, -0.25, 3.62)] for q in (-1.1, 1.1)], "labour")
    for q in (-0.72, 0.0, 0.72):
        _gabion(m, q, -0.62, 4.08, 0.34, 0.72)
    p.crane(m, 0, -1.3, 3.0, 1.2, True, 0.0)


def fort_tour(m, d, r):
    """Le bastion d'un angle, la pointe vers +X et -Y : murs talutés, parapet de gabions, abri de guet et brasero."""
    Q = [(-0.6, 1.5), (-1.5, 0.6), (-1.5, -1.6), (2.4, -2.4), (1.6, 1.5)]
    c = (0.3, -0.3)
    S = lambda k, z: [(c[0] + (x - c[0]) * k, c[1] + (y - c[1]) * k, z) for (x, y) in Q]
    m.loft([S(1.16, -1.0), S(1.15, 0.0), S(1.0, 3.3)], "moellons")
    m.loft([S(1.03, 3.26), S(1.05, 3.36), S(1.03, 3.48)], PIERRE)
    m.loft([S(0.99, 3.45), S(0.93, 4.0)], "labour")
    for (a, b, n) in (((-1.35, -1.35), (2.0, -2.05), 5), ((2.0, -2.05), (1.35, 1.2), 5)):
        for i in range(n):
            t = i / (n - 1)
            if i == n - 1 and b == (2.0, -2.05):
                continue
            _gabion(m, a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 3.85, 0.35, 0.78)
    for k in range(8):                                                              # la chaîne de la pointe
        z = 0.2 + 0.42 * k
        e = 0.16 * (1 - z / 3.3) * 2.6
        l = 0.6 if k % 2 else 0.42
        m.boite((2.3 + e * 0.7, -2.3 - e * 0.7, z), (l, l, 0.36), PIERRE, 0.03, -math.pi * 0.25)
    for (x, y) in ((-0.9, -0.5), (0.5, -0.5), (-0.9, 0.8), (0.5, 0.8)):               # l'abri de guet
        m.barre((x, y, 3.8), (x, y, 6.0), 0.07, "bois_brut", 6)
    p.toit(m, -0.2, 0.15, 1.6, 1.5, 5.95, 0.85, "bois_taille", 0.28, 0.1, "X", 0.7)
    m.barre((1.55, -1.55, 3.8), (1.55, -1.55, 7.6), 0.06, "bois_brut", 6)               # l'étendard
    for s in (1, -1):
        m.face([(1.55, -1.55 - 0.01 * s, 7.5), (2.85, -1.55 - 0.01 * s, 7.2), (1.55, -1.55 - 0.01 * s, 6.55)], "guede", (0, -s, 0))
    m.revolution([(0.05, 0.0), (0.06, 0.5), (0.26, 0.62), (0.3, 0.86), (0.22, 0.86)], (0.95, -0.95, 3.95), METAL, 8)
    m.boule((0.95, -0.95, 4.78), 0.2, "braise", 0)


def fort_donjon(m, d, r):
    """Le réduit du chef : bloc de pierre taluté à deux étages, tourelles d'angle, plate-forme à gabions, toiles et crânes."""
    W, L, H = 5.0, 5.6, 6.2
    m.loft([[(a * k, b * k, z) for (a, b) in ((-W / 2, -L / 2), (W / 2, -L / 2), (W / 2, L / 2), (-W / 2, L / 2))] for (k, z) in ((1.2, -0.9), (1.17, 0.0), (1.0, 2.6), (1.0, H))], "moellons")
    _chaines(m, 0, 0, W, L, 2.7, H, 0.36)
    for z in (2.66, H - 0.05):
        m.boite((0, 0, z), (W + 0.24, L + 0.24, 0.2), PIERRE, 0.03)
    f = -L * 0.5
    m.boite((0, f - 0.3, 1.35), (2.3, 0.7, 2.7), "moellons", 0.03)
    _cintre(m, (0, f - 0.66, 2.3, "X", 0.0, -1.0), 0.0, 1.3, 2.2, 0.0, "ombre", 0.2)
    C = cotes(0, 0, W, L)
    for k in range(4):
        for t in (-1.4, 1.4):
            _croisee(m, C[k], t, 3.6, 0.7, 1.25, 3 * k + int(t + 2))
    for s in (-1, 1):
        _toile(m, s * 1.95, f - 0.16, 3.3, 0.7, 2.3)
        p.defense_os(m, s * 1.15, f - 1.05, -s * 0.7, 0.0, 2.5, 0.14)
        for y in (-1.5, 1.5):
            _archere(m, s * (W * 0.5 + 0.12), y, 1.75, 0 if s > 0 else 180, 0.8)
    p.crane(m, 0, f - 0.76, 2.95, 1.3, True, 0.0)
    for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):                              # tourelles sur corbeaux
        q = (a * (W * 0.5 + 0.05), b * (L * 0.5 + 0.05))
        m.revolution([(0.08, H - 2.1), (0.62, H - 1.1), (0.7, H - 1.0), (0.7, H + 1.5)], (*q, 0), "moellons", 12)
        m.revolution([(0.9, H + 1.4), (0.6, H + 1.95), (0.0, H + 3.1)], (*q, 0), "bois_taille", 10)
        _archere(m, q[0] + 0.7 * a * 0.707, q[1] + 0.7 * b * 0.707, H + 0.4, math.degrees(math.atan2(b, a)), 0.6)
    _creneaux(m, (-1.7, f + 0.12), (1.7, f + 0.12), H, 0.4, 0.6, 1.1)
    _creneaux(m, (-1.7, -f - 0.12), (1.7, -f - 0.12), H, 0.4, 0.6, 1.1)
    for s in (-1, 1):
        _creneaux(m, (s * (W * 0.5 - 0.12), -2.0), (s * (W * 0.5 - 0.12), 2.0), H, 0.4, 0.6, 1.1)
    m.boite((0, 0.3, H + 0.8), (3.0, 3.2, 1.5), "moellons", 0.02)
    p.toit(m, 0, 0.3, 3.0, 3.2, H + 1.5, 1.9, "bois_taille", 0.3, 0.14, "Y", 1.3)
    m.barre((0, 0.3, H + 3.2), (0, 0.3, H + 5.8), 0.06, "bois_brut", 6)
    for s in (1, -1):
        m.face([(0, 0.3 - 0.01 * s, H + 5.7), (1.7, 0.3 - 0.01 * s, H + 5.35), (0, 0.3 - 0.01 * s, H + 4.45)], "guede", (0, -s, 0))
    for (x, y) in ((-W * 0.5 - 1.0, 1.4), (W * 0.5 + 1.0, -0.4)):                    # le butin
        _tonneau(m, x, y, 0.3)
        _coffre(m, x, y - 0.85, 0.4)
