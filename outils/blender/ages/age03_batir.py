# Âge III, Antiquité : ce que la cité bâtit après le passage. Marché, bâtiment civique, temple, aqueduc, village ;
# rempart et sa porte, par longueurs de deux mètres comme la palissade ; travée de pont. Mêmes matières et mêmes
# pièces que age03_cite.py. Façade vers -Y.

import math

import commun
import pieces as p
from age02 import jarre
from age03_cite import _amphore, _colonne, _cypres, _dallage, _fronton, _soleil, _tuiles
from commun import cotes


def _arche(m, P, a, b, z0, r, haut, e, mat="pierre_taille", n=10):
    """Mur percé d'un arc en plein cintre, de a à b, d'épaisseur 2 e : P(u, v, z) place un point. L'arc part de z0."""
    c = (a + b) * 0.5
    arc = [(c - r * math.cos(math.pi * i / n), z0 + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    pts = [(a, z0)] + arc + [(b, z0)]
    du = [P(1, 0, 0)[k] - P(0, 0, 0)[k] for k in range(3)]
    dv = [P(0, 1, 0)[k] - P(0, 0, 0)[k] for k in range(3)]
    for (u0, w0), (u1, w1) in zip(pts, pts[1:]):
        if u1 - u0 < 1e-4:
            continue
        for s in (-1, 1):
            m.face([P(u0, s * e, w0), P(u1, s * e, w1), P(u1, s * e, haut), P(u0, s * e, haut)], mat, tuple(s * k for k in dv))
    for (u0, w0), (u1, w1) in zip(arc, arc[1:]):                                 # dessous de l'arc
        t = c - (u0 + u1) * 0.5
        m.face([P(u0, -e, w0), P(u1, -e, w1), P(u1, e, w1), P(u0, e, w0)], mat, tuple(du[k] * t for k in range(2)) + (-0.3,))
    for (u, s) in ((a, -1), (b, 1)):                                             # bouts du mur
        m.face([P(u, -e, z0), P(u, e, z0), P(u, e, haut), P(u, -e, haut)], mat, tuple(s * k for k in du))
    k = 1.13                                                                     # claveaux, un peu en avant
    for i in range(n):
        t0, t1 = math.pi * (i + 0.06) / n, math.pi * (i + 0.94) / n
        def Q(q, t):
            return (c - r * q * math.cos(t), z0 + r * q * math.sin(t))
        for s in (-1, 1):
            pts4 = [Q(1.0, t0), Q(k + 0.08, t0), Q(k + 0.08, t1), Q(1.0, t1)]
            m.loft([[P(u, s * (e - 0.02), w) for (u, w) in pts4], [P(u, s * (e + 0.05), w) for (u, w) in pts4]], mat)


def _etal(m, x, y, rot, toile, quoi, r):
    """Étal : table sur tréteaux, toile rayée sur quatre perches, marchandises."""
    c, s = math.cos(rot), math.sin(rot)
    def P(a, b, z):
        return (x + a * c - b * s, y + a * s + b * c, z)
    for a in (-0.95, 0.95):
        for b in (-0.6, 0.75):
            m.barre(P(a, b, 0), P(a, b, 2.0 if b < 0 else 2.35), 0.04, "bois_taille", 5)
    for k in range(6):                                                          # toile rayée, un peu creusée
        a0, a1 = -1.05 + 0.35 * k, -0.7 + 0.35 * k
        mat = toile if k % 2 == 0 else "lin"
        q = [(-0.95, 1.86), (-0.6, 2.02), (0.1, 2.12), (0.8, 2.38)]
        for (b0, z0), (b1, z1) in zip(q, q[1:]):
            m.face([P(a0, b0, z0), P(a1, b0, z0), P(a1, b1, z1), P(a0, b1, z1)], mat, (0, 0, 1))
            m.face([P(a0, b0, z0 - 0.02), P(a1, b0, z0 - 0.02), P(a1, b1, z1 - 0.02), P(a0, b1, z1 - 0.02)], mat, (0, 0, -1))
        am = (a0 + a1) * 0.5
        m.face([P(a0, -0.95, 1.86), P(a1, -0.95, 1.86), P(a1, -0.97, 1.68), P(am, -0.97, 1.58), P(a0, -0.97, 1.68)], mat, (s, -c, 0))
        m.face([P(a0, -0.94, 1.86), P(a1, -0.94, 1.86), P(a1, -0.96, 1.68), P(am, -0.96, 1.58), P(a0, -0.96, 1.68)], mat, (-s, c, 0))
    m.boite(P(0, 0, 0.78), (2.0, 0.85, 0.07), "bois_taille", 0.02, rot)
    m.boite(P(0, -0.4, 0.62), (1.96, 0.05, 0.3), toile, 0.0, rot)
    for a in (-0.8, 0.8):
        for e in (-1, 1):
            m.barre(P(a, e * 0.32, 0.0), P(a, -e * 0.12, 0.76), 0.035, "bois_taille", 5)
    for k in range(4):
        a = -0.72 + 0.48 * k
        q = P(a, -0.05 + 0.1 * (k % 2), 0.815)
        if quoi == "fruits":
            p.panier(m, q[0], q[1], 0.2, 0.2, ("baie", "chaume", "feuillage_clair", "tuile_ocre")[k], z=q[2])
        elif quoi == "pots":
            jarre_ = (0.42, 0.32, 0.5, 0.36)[k]
            m.revolution([(jarre_ * 0.18, 0), (jarre_ * 0.36, jarre_ * 0.4), (jarre_ * 0.3, jarre_ * 0.75), (jarre_ * 0.14, jarre_ * 0.86), (jarre_ * 0.2, jarre_)], q, "argile", 10)
        elif quoi == "tissus":
            for j in range(3 - k % 2):
                o = P(a, -0.3, 0.89 + 0.14 * j)
                m.barre(o, P(a, 0.32, 0.89 + 0.14 * j), 0.085, ("enduit_rouge", "lin", "enduit_ocre", "camp")[(k + j) % 4], 8)
        else:
            for j in range(3):
                m.boite(P(a - 0.1 + 0.1 * j, -0.1 + 0.15 * (j % 2), 0.84 + 0.03 * j), (0.1, 0.34, 0.06), ("cuivre", "bronze", "fer_forge")[(k + j) % 3], 0.01, rot)


def marche(m, d, r):
    """Le marché : place dallée, portique au fond, étals sous leurs toiles, balance et colonne au milieu."""
    p.sol(m, r, 6.7, 6.6, "sol", irreg=0.05)
    _dallage(m, r, 5.9, 5.8, 1.2)
    # Portique : mur de fond, boutiques, six colonnes, toit de tuiles.
    W, D, cy, h = 9.4, 3.0, 4.0, 3.0
    f = cy - D * 0.5
    m.boite((0, cy, 0.12), (W + 0.5, D + 0.5, 0.24), "pierre_taille", 0.03)
    m.boite((0, cy + 0.55, 0.24 + h * 0.5), (W - 0.2, D - 1.2, h), "enduit_ocre")
    m.boite((0, cy + 0.55, 0.24 + 0.45), (W - 0.14, D - 1.14, 0.9), "enduit_rouge")
    C = cotes(0, cy + 0.55, W - 0.2, D - 1.2)
    for i in range(4):                                                          # boutiques
        t = -3.3 + 2.2 * i
        p.huis(m, C[0], t, 1.25, 2.0, "ombre", "marbre", 0.14, z=0.24, bord=0.12)
        commun._piece_sur_cote(m, C[0], t, 0.24 + 0.45, 1.25, 0.9, 0.3, 0.3, "bois_taille")
        for k in range(3):
            q = commun._P(C[0], t - 0.38 + 0.38 * k, 0.24 + 0.9, 0.15)
            m.revolution([(0.05, 0), (0.12, 0.12), (0.08, 0.26), (0.1, 0.3)], q, "argile", 8)
    for i in range(6):
        _colonne(m, -W * 0.5 + 0.35 + (W - 0.7) * i / 5, f + 0.3, 0.24, h, 0.2)
    m.boite((0, cy, 0.24 + h + 0.14), (W, D, 0.28), "marbre", 0.02)
    m.boite((0, cy, 0.24 + h + 0.37), (W - 0.05, D - 0.05, 0.18), "camp")
    zt = 0.24 + h + 0.44
    _tuiles(m, 0, cy, W, D, zt, 0.85, 0.35, "X", 12)
    for s in (-1, 1):
        x = s * (W * 0.5 - 0.03)
        m.loft([[(x - s * e, y, z) for (y, z) in ((f, zt), (cy + D * 0.5, zt), (cy, zt + 0.86))] for e in (0.0, 0.12)], "enduit_ocre")
    # Étals.
    for (x, y, a, toile, quoi) in ((-3.7, -0.4, 0.9, "camp", "fruits"), (-2.1, -3.5, 0.35, "enduit_rouge", "pots"), (2.3, -3.4, -0.35, "camp", "tissus"), (3.8, -0.2, -0.9, "enduit_rouge", "metal")):
        _etal(m, x, y, a, toile, quoi, r)
    # Colonne et sa pièce de bronze.
    m.boite((0, 0.3, 0.18), (1.7, 1.7, 0.3), "pierre_taille", 0.03)
    m.boite((0, 0.3, 0.45), (1.15, 1.15, 0.26), "marbre", 0.03)
    _colonne(m, 0, 0.3, 0.58, 3.0, 0.21)
    m.cylindre((0, 0.3, 3.68), 0.18, 0.14, "marbre", 10)
    m.revolution([(0.0, -0.05), (0.42, -0.05), (0.46, 0.0), (0.42, 0.05), (0.0, 0.05)], (0, 0.3, 4.2), "bronze", 20, "Y")
    _soleil(m, 0, 0.23, 4.2, 0.17, -1)
    # Balance publique, amphores, sacs, caisses.
    m.boite((0, -1.75, 0.42), (0.9, 0.6, 0.8), "marbre", 0.03)
    m.barre((0, -1.75, 0.82), (0, -1.75, 1.6), 0.035, "bronze", 7)
    m.barre((-0.5, -1.75, 1.52), (0.5, -1.75, 1.6), 0.025, "bronze", 6)
    for (s, z) in ((-1, 1.52), (1, 1.6)):
        for k in range(3):
            q = p.pol(s * 0.5, -1.75, 0.17, 120 * k)
            m.barre((s * 0.5, -1.75, z), (*q, z - 0.5), 0.007, "bronze", 3)
        m.revolution([(0.05, 0.0), (0.18, 0.04), (0.19, 0.06), (0.05, 0.03)], (s * 0.5, -1.75, z - 0.53), "bronze", 10)
    for (x, y, h_) in ((-5.2, 1.2, 0.9), (-5.0, 1.8, 0.8), (-4.6, 1.45, 0.95), (5.0, 1.7, 0.9), (4.6, 1.3, 0.85), (-0.7, -4.9, 0.85), (-1.1, -5.3, 0.75)):
        _amphore(m, x, y, h_, 0.05)
    for (x, y, z, q) in ((5.3, -2.0, 0.05, 0.32), (5.0, -2.6, 0.05, 0.3), (5.2, -2.25, 0.5, 0.27), (-5.3, -2.4, 0.05, 0.3), (-4.9, -2.9, 0.05, 0.28)):
        m.boule((x, y, z + q * 0.75), q, "lin", 1, (1.0, 0.85, 0.95), 0.07, r)
        m.cylindre((x, y, z + q * 1.5), q * 0.26, q * 0.4, "lin", 7)
    m.boite((0.95, -5.1, 0.3), (0.9, 0.65, 0.5), "bois_taille", 0.03, 0.3)
    m.boite((1.0, -5.05, 0.7), (0.6, 0.5, 0.3), "bois_taille", 0.03, 0.55)


def civique(m, d, r):
    """La curie : haute salle au toit à croupes, porche à quatre colonnes, tribune pour parler au peuple, tables de la loi."""
    p.sol(m, r, 6.7, 6.6, "sol", irreg=0.05)
    _dallage(m, r, 6.0, 5.9, 1.3)
    W, D, cy, h, z0 = 7.4, 6.2, 1.9, 4.3, 0.6
    f = cy - D * 0.5
    for (k, z) in ((0.8, 0.0), (0.4, 0.2), (0.0, 0.4)):
        m.boite((0, cy, z + 0.1), (W + k, D + k, 0.2), "pierre_taille", 0.03)
    w, dd = W - 0.6, D - 0.6
    m.boite((0, cy, z0 + h * 0.5), (w, dd, h), "enduit_ocre")
    m.boite((0, cy, z0 + 0.6), (w + 0.08, dd + 0.08, 1.2), "pierre_taille")
    m.boite((0, cy, z0 + 1.24), (w + 0.16, dd + 0.16, 0.1), "marbre")
    C = cotes(0, cy, w, dd)
    for x in (-w * 0.5, w * 0.5):                                               # chaînes d'angle
        for y in (cy - dd * 0.5, cy + dd * 0.5):
            for k in range(9):
                q = 0.5 if k % 2 else 0.36
                m.boite((x, y, z0 + 0.24 + 0.48 * k), (q, 0.86 - q, 0.44), "pierre_taille", 0.03)
    for (c, ts) in ((C[0], (-2.45, 2.45)), (C[2], (-1.7, 0.0, 1.7)), (C[3], (-1.7, 0.0, 1.7)), (C[1], (-2.2, 0.0, 2.2))):
        for t in ts:                                                            # hautes baies en plein cintre
            commun._piece_sur_cote(m, c, t, z0 + 2.55, 0.86, 1.5, 0.05, 0.05, "ombre")
            for s in (-1, 1):
                commun._piece_sur_cote(m, c, t + s * 0.5, z0 + 2.55, 0.14, 1.5, 0.12, 0.12, "marbre")
            commun._piece_sur_cote(m, c, t, z0 + 1.76, 1.24, 0.12, 0.18, 0.18, "marbre")
            commun._piece_sur_cote(m, c, t, z0 + 2.55, 0.07, 1.5, 0.08, 0.06, "bronze")
            commun._piece_sur_cote(m, c, t, z0 + 2.75, 0.86, 0.07, 0.08, 0.06, "bronze")
            n = 8
            for i in range(n):
                a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
                def Q(q, a, s_, tt=t, cc=c):
                    return commun._P(cc, tt - q * math.cos(a), z0 + 3.3 + q * math.sin(a), s_)
                m.face([Q(0.0, 0.0, 0.05), Q(0.43, a0, 0.05), Q(0.43, a1, 0.05)], "ombre", commun._N(c))
                m.loft([[Q(q, a, s_) for (q, a) in ((0.43, a0), (0.6, a0), (0.6, a1), (0.43, a1))] for s_ in (0.0, 0.12)], "marbre")
    m.boite((0, cy, z0 + h - 0.2), (w + 0.05, dd + 0.05, 0.34), "camp")
    m.boite((0, cy, z0 + h + 0.08), (w + 0.45, dd + 0.45, 0.2), "marbre", 0.02)
    p.toit(m, 0, cy, w, dd, z0 + h + 0.16, 1.9, "tuile_ocre", 0.42, 0.18, "X", 2.4)
    for s in (-1, 1):
        for e in (-1, 1):                                                       # arêtiers
            zb = z0 + h + 0.16 - 0.42 * 1.9 / (dd * 0.5) + 0.22
            m.barre((s * (w * 0.5 + 0.42), cy + e * (dd * 0.5 + 0.42), zb), (s * (w * 0.5 - 2.4), cy, z0 + h + 2.27), 0.1, "tuile_ocre", 5)
        m.revolution([(0.1, 0), (0.22, 0.14), (0.08, 0.34), (0.16, 0.52), (0.0, 0.8)], (s * (w * 0.5 - 2.4), cy, z0 + h + 2.2), "bronze", 8)
    # Porche, fronton, portes de bronze.
    for i in range(4):
        _colonne(m, -1.95 + 1.3 * i, f - 1.05, 0.4, 3.0, 0.22)
    m.boite((0, f - 0.35, 0.2), (5.0, 2.4, 0.4), "pierre_taille", 0.03)
    for k in range(3):
        m.boite((0, f - 1.7 - 0.28 * k, 0.16 - 0.055 * k), (4.6, 0.32, 0.32 - 0.11 * k), "pierre_taille", 0.02)
    m.boite((0, f - 0.5, 3.55), (4.7, 1.75, 0.3), "marbre", 0.02)
    m.boite((0, f - 0.5, 3.79), (4.64, 1.7, 0.2), "camp")
    _fronton(m, 0, f - 1.32, 4.7, 3.92, 1.1)
    p.toit(m, 0, f - 0.4, 4.7, 1.9, 3.94, 1.12, "tuile_ocre", 0.25, 0.14, "Y")
    p.huis(m, C[0], 0.0, 1.6, 2.4, "bronze", "marbre", 0.24, z=z0, bord=0.2)
    commun._piece_sur_cote(m, C[0], 0.0, z0 + 1.2, 0.05, 2.35, 0.1, 0.08, "ombre")
    for s in (-1, 1):
        for i in range(4):
            commun._piece_sur_cote(m, C[0], s * 0.4, z0 + 0.38 + 0.54 * i, 0.52, 0.34, 0.1, 0.08, "bronze")
        p.banniere(m, s * 3.12, f - 0.02, z0 + 1.7 + 2.3, 0.7, 1.9)
    # Tribune, à droite ; tables de la loi, à gauche ; bancs.
    m.boite((3.6, -3.9, 0.5), (2.1, 1.5, 1.0), "marbre", 0.03)
    m.boite((3.6, -3.9, 1.04), (2.3, 1.7, 0.12), "pierre_taille", 0.02)
    for k in range(3):
        m.boite((3.6, -2.95 + 0.28 * k, 0.4 - 0.13 * k), (1.1, 0.3, 0.8 - 0.26 * k), "pierre_taille", 0.02)
    for i in range(3):                                                          # éperons de bronze
        m.revolution([(0.14, 0.0), (0.1, 0.2), (0.0, 0.55)], (2.9 + 0.7 * i, -4.65, 0.55), "bronze", 7, "Y")
        m.boite((2.9 + 0.7 * i, -4.72, 0.55), (0.34, 0.12, 0.34), "bronze", 0.03)
    for i in range(4):
        x, y, a = -4.9 + 0.95 * i, -3.3 - 0.35 * i, -0.35
        m.boite((x, y, 0.14), (0.8, 0.4, 0.2), "pierre_taille", 0.02, a)
        m.boite((x, y, 1.0), (0.66, 0.14, 1.55), "marbre", 0.02, a)
        m.boite((x + 0.075 * math.sin(a), y - 0.075 * math.cos(a), 1.05), (0.5, 0.03, 1.2), "bronze", 0.0, a)
        for k in range(7):
            m.boite((x + 0.095 * math.sin(a), y - 0.095 * math.cos(a), 1.52 - 0.15 * k), (0.38 - 0.06 * (k % 3), 0.015, 0.03), "ombre", 0.0, a)
    for (x, y, h_) in ((-5.2, 3.4, 4.6), (5.2, 3.4, 4.6)):
        _cypres(m, x, y, h_)


def temple(m, d, r):
    """Le temple : socle de trois marches, colonnes tout autour, deux frontons ; l'autel et ses braises devant."""
    p.sol(m, r, 6.6, 6.7, "sol", irreg=0.05)
    _dallage(m, r, 5.9, 6.0, 1.3)
    W, D, cy, h = 6.4, 8.6, 1.15, 3.7
    f, z0 = cy - D * 0.5, 0.9
    for (k, z) in ((0.9, 0.0), (0.45, 0.3), (0.0, 0.6)):
        m.boite((0, cy, z + 0.15), (W + k, D + k, 0.3), "marbre", 0.03)
    for k in range(5):                                                          # degrés du milieu, à la taille des pas
        m.boite((0, f - 0.55 + 0.11 * k, 0.09 + 0.09 * k), (1.7, 0.24, 0.18 + 0.18 * k), "pierre_taille", 0.02)
    w, dd = W - 2.2, D - 2.6                                                    # la salle
    m.boite((0, cy + 0.2, z0 + h * 0.5), (w, dd, h), "enduit_ocre")
    m.boite((0, cy + 0.2, z0 + 0.5), (w + 0.06, dd + 0.06, 1.0), "enduit_rouge")
    m.boite((0, cy + 0.2, z0 + 1.03), (w + 0.1, dd + 0.1, 0.08), "marbre")
    C = cotes(0, cy + 0.2, w, dd)
    p.huis(m, C[0], 0.0, 1.5, 2.7, "ombre", "marbre", 0.22, z=z0, bord=0.2)
    m.revolution([(0.5, 0.0), (0.5, 0.1), (0.3, 0.2), (0.34, 0.9), (0.2, 1.2), (0.13, 1.35), (0.18, 1.6), (0.0, 1.85)], (0, cy + 0.32 - dd * 0.5, z0), "bronze", 10)
    for i in range(5):                                                          # colonnes, tout autour
        for y in (f + 0.4, cy + D * 0.5 - 0.4):
            _colonne(m, -W * 0.5 + 0.4 + (W - 0.8) * i / 4, y, z0, h, 0.27)
    for i in range(1, 6):
        for s in (-1, 1):
            _colonne(m, s * (W * 0.5 - 0.4), f + 0.4 + (D - 0.8) * i / 6, z0, h, 0.27)
    m.boite((0, cy, z0 + h + 0.17), (W, D, 0.34), "marbre", 0.02)
    m.boite((0, cy, z0 + h + 0.47), (W - 0.06, D - 0.06, 0.28), "enduit_rouge")
    for i in range(11):                                                         # triglyphes
        x = -W * 0.5 + 0.2 + (W - 0.4) * i / 10
        for y in (f + 0.02, cy + D * 0.5 - 0.02):
            m.boite((x, y, z0 + h + 0.47), (0.2, 0.1, 0.28), "marbre")
    for i in range(15):
        y = f + 0.2 + (D - 0.4) * i / 14
        for s in (-1, 1):
            m.boite((s * (W * 0.5 - 0.02), y, z0 + h + 0.47), (0.1, 0.2, 0.28), "marbre")
    m.boite((0, cy, z0 + h + 0.68), (W + 0.4, D + 0.4, 0.15), "marbre", 0.02)
    zt = z0 + h + 0.76
    _fronton(m, 0, f + 0.02, W, zt, 1.35)
    _fronton(m, 0, cy + D * 0.5 - 0.02, W, zt, 1.35, 1)
    _tuiles(m, 0, cy, W, D + 0.1, zt + 0.02, 1.42, 0.34, "Y", 13)
    for y in (f - 0.15, cy + D * 0.5 + 0.15):                                   # acrotères
        m.revolution([(0.1, 0), (0.22, 0.12), (0.09, 0.34), (0.18, 0.56), (0.0, 0.9)], (0, y, zt + 1.62), "bronze", 9)
        for s in (-1, 1):
            m.revolution([(0.08, 0), (0.17, 0.1), (0.07, 0.26), (0.0, 0.5)], (s * (W * 0.5 + 0.1), y, zt + 0.12), "bronze", 8)
    # L'autel, ses braises, les trépieds, deux cyprès ; une bannière de chaque côté des marches.
    m.boite((0, -4.9, 0.12), (2.3, 1.7, 0.2), "pierre_taille", 0.03)
    m.boite((0, -4.9, 0.62), (1.5, 0.95, 0.85), "marbre", 0.03)
    m.boite((0, -4.9, 1.09), (1.7, 1.15, 0.13), "marbre", 0.03)
    m.boite((0, -4.9, 1.17), (1.1, 0.6, 0.06), "cendre")
    m.boite((0, -4.9, 1.21), (0.8, 0.4, 0.06), "braise", 0.02)
    for s in (-1, 1):
        x, y = s * 2.0, -4.2
        for k in range(3):
            q = p.pol(x, y, 0.3, 120 * k + 90)
            m.barre((*q, 0.05), (x + (q[0] - x) * 0.45, y + (q[1] - y) * 0.45, 1.05), 0.028, "bronze", 5)
        m.revolution([(0.05, 1.0), (0.26, 1.1), (0.33, 1.25), (0.28, 1.25), (0.1, 1.14)], (x, y, 0), "bronze", 12)
        m.cylindre((x, y, 1.2), 0.24, 0.05, "braise", 10)
        m.barre((s * 3.4, -3.95, 0), (s * 3.4, -3.95, 4.3), 0.07, "bois_taille", 7, 0.05)
        m.barre((s * 3.4 - 0.5, -3.97, 3.95), (s * 3.4 + 0.5, -3.97, 3.95), 0.035, "bronze", 5)
        p.banniere(m, s * 3.4, -4.03, 3.93, 0.9, 2.0)
        _cypres(m, s * 5.0, -1.6, 4.6)
        _cypres(m, s * 5.2, 2.0, 5.2)
    for (x, y, h_) in ((-1.35, -5.6, 0.6), (1.3, -5.7, 0.55), (1.6, -5.4, 0.45)):
        _amphore(m, x, y, h_, 0.05)


def aqueduc(m, d, r):
    """L'aqueduc : roue à godets côté rive, trois arches qui portent le canal, château d'eau et sa fontaine."""
    p.sol(m, r, 4.8, 4.8, "sol", irreg=0.05)
    def P(u, v, z):                                                             # le long de Y
        return (v, u, z)
    a, b, e = -2.6, 2.4, 0.42
    n, L, z0, haut = 2, 2.5, 2.35, 4.15
    for k in range(n + 1):                                                      # piles
        y = a + L * k
        m.boite((0, y, 0.2), (1.2, 0.86, 0.4), "pierre_taille", 0.04)
        m.boite((0, y, 1.25), (e * 2, 0.6, 2.2), "pierre_taille", 0.03)
        m.boite((0, y, z0 - 0.05), (e * 2 + 0.16, 0.74, 0.14), "marbre", 0.02)
    for k in range(n):
        _arche(m, P, a + L * k, a + L * (k + 1), z0, L * 0.5 - 0.3, haut, e)
    m.boite((0, (a + b) * 0.5, haut + 0.08), (e * 2 + 0.24, b - a + 0.6, 0.16), "marbre", 0.02)
    for s in (-1, 1):                                                           # le canal
        m.boite((s * (e - 0.1), (a + b) * 0.5, haut + 0.4), (0.2, b - a + 0.6, 0.5), "pierre_taille", 0.03)
    m.boite((0, (a + b) * 0.5, haut + 0.46), (e * 2 - 0.36, b - a + 0.6, 0.05), "eau")
    # Tour de prise d'eau et roue à godets.
    y = a - 0.75
    m.boite((0.25, y, 2.3), (1.5, 1.3, 4.6), "pierre_taille", 0.04)
    m.boite((0.25, y, 0.3), (1.8, 1.6, 0.6), "pierre_taille", 0.04)
    m.boite((0.25, y, 4.68), (1.75, 1.55, 0.18), "marbre", 0.02)
    m.boite((0.25, y, 4.3), (1.54, 1.34, 0.22), "camp")
    m.boite((0.25, y, 4.79), (1.15, 0.95, 0.06), "eau")
    for s in (-1, 1):
        m.boite((0.25 + s * 0.68, y, 4.95), (0.2, 1.4, 0.36), "pierre_taille", 0.03)
        m.boite((0.25, y + s * 0.58, 4.95), (1.2, 0.2, 0.36), "pierre_taille", 0.03)
    x, R, zc = -1.0, 2.15, 2.35
    for s in (-0.22, 0.22):
        for i in range(16):
            t0, t1 = 2 * math.pi * i / 16, 2 * math.pi * (i + 1) / 16
            m.barre((x + s, y + R * math.cos(t0), zc + R * math.sin(t0)), (x + s, y + R * math.cos(t1), zc + R * math.sin(t1)), 0.06, "bois_taille", 5)
        for i in range(8):
            t = 2 * math.pi * i / 8
            m.barre((x + s, y, zc), (x + s, y + R * math.cos(t), zc + R * math.sin(t)), 0.05, "bois_taille", 5)
    m.barre((x - 0.75, y, zc), (x + 0.9, y, zc), 0.11, "fer_forge", 8)
    for i in range(16):                                                         # godets
        t = 2 * math.pi * (i + 0.5) / 16
        m.boite((x, y + R * math.cos(t), zc + R * math.sin(t)), (0.4, 0.3, 0.3), "argile", 0.04)
    for s in (-1, 1):
        m.barre((x - 0.62, y + s * 0.8, 0), (x - 0.62, y, zc + 0.1), 0.1, "bois_taille", 7)
    m.boite((x - 0.1, y, 0.12), (1.5, 3.2, 0.22), "pierre_taille", 0.04)          # bief, où la roue puise
    m.boite((x - 0.1, y, 0.22), (1.1, 2.8, 0.05), "eau")
    # Château d'eau, bassin, têtes de bronze d'où l'eau coule.
    y = b + 1.05
    m.boite((0, y, 1.9), (2.5, 1.9, 3.8), "enduit_ocre")
    m.boite((0, y, 0.55), (2.6, 2.0, 1.1), "pierre_taille", 0.03)
    m.boite((0, y, 3.78), (2.8, 2.2, 0.16), "marbre", 0.02)
    m.boite((0, y, 4.2), (2.3, 1.7, 0.75), "enduit_ocre")
    p.toit(m, 0, y, 2.5, 1.9, 4.6, 0.75, "tuile_ocre", 0.3, 0.14, "X", 0.9)
    for s in (-1, 1):
        m.boite((s * 1.98, y, 0.3), (1.3, 1.9, 0.5), "pierre_taille", 0.04)
        m.boite((s * 1.98, y, 0.53), (1.0, 1.6, 0.06), "eau")
        for t in (-0.45, 0.45):
            m.revolution([(0.16, 0.0), (0.13, 0.12), (0.06, 0.2)], (s * 1.3, y + t, 1.35), "bronze", 9, "X")
            m.barre((s * 1.42, y + t, 1.33), (s * 1.62, y + t, 0.56), 0.035, "eau", 5, 0.05)
        p.banniere(m, s * 1.29, y, 3.5, 0.6, 1.5, (s, 0))
    for (x, y_, h_) in ((2.4, 1.7, 0.8), (2.9, 2.0, 0.7), (-2.6, 1.6, 0.75), (3.0, -0.6, 0.6)):
        _amphore(m, x, y_, h_, 0.04)
    for (x, y_) in ((-3.2, -3.3), (-2.9, -4.0), (2.4, -3.7)):                    # roseaux
        for i in range(11):
            u, v = p.pol(x, y_, r.uniform(0, 0.32), r.uniform(0, 360))
            m.barre((u, v, 0), (u + r.uniform(-0.12, 0.12), v + r.uniform(-0.12, 0.12), r.uniform(0.7, 1.2)), 0.018, "feuillage_clair", 3, 0.004)
    _cypres(m, 3.5, -2.0, 3.6)


def _maisonnette(m, x, y, W, D, h, rot, porte, r, axe=None, rangs=6):
    """Petite maison du village : enduit, soubassement rouge, tuiles."""
    axe = axe or ("X" if W >= D else "Y")
    m.boite((x, y, 0.1), (W + 0.25, D + 0.25, 0.2), "pierre_taille", 0.03)
    m.boite((x, y, 0.1 + h * 0.5), (W, D, h), "enduit_ocre")
    m.boite((x, y, 0.45), (W + 0.05, D + 0.05, 0.7), "enduit_rouge")
    C = cotes(x, y, W, D)
    p.huis(m, C[porte], 0.0, 0.85, 1.75, "bois_taille", "pierre_taille", 0.13, z=0.18, bord=0.11)
    for k in range(4):
        if k != porte and C[k][2] > 2.0:
            p.fen(m, C[k], 0.0, 1.15, 0.5, 0.55, "bois_taille", "ombre", 0.1, 0.09, (1, 1))
    zt = 0.1 + h
    _tuiles(m, x, y, W, D, zt, 0.27 * min(W, D), 0.32, axe, rangs)
    ht = 0.27 * min(W, D)
    if axe == "X":
        for s in (-1, 1):
            q = x + s * (W * 0.5 - 0.02)
            m.loft([[(q - s * e, yy, z) for (yy, z) in ((y - D * 0.5, zt), (y + D * 0.5, zt), (y, zt + ht))] for e in (0.0, 0.1)], "enduit_ocre")
    else:
        for s in (-1, 1):
            q = y + s * (D * 0.5 - 0.02)
            m.loft([[(xx, q - s * e, z) for (xx, z) in ((x - W * 0.5, zt), (x + W * 0.5, zt), (x, zt + ht))] for e in (0.0, 0.1)], "enduit_ocre")


def _olivier(m, r, x, y, h):
    m.barre((x, y, 0), (x + 0.1, y, h * 0.45), 0.13, "ecorce", 7, 0.09)
    for i in range(4):
        u, v = p.pol(x, y, h * 0.2, 90 * i + 30)
        m.barre((x + 0.1, y, h * 0.42), (u, v, h * 0.66), 0.06, "ecorce", 5, 0.03)
        m.boule((u, v, h * 0.76), h * 0.26, "feuillage", 1, (1.0, 1.0, 0.75), 0.16, r)
    m.boule((x, y, h * 0.86), h * 0.27, "feuillage", 1, (1.0, 1.0, 0.75), 0.16, r)


def village(m, d, r):
    """Le village des domaines : la maison du chef, trois maisons, une grange, le puits, les oliviers, les cultures."""
    p.sol(m, r, 8.5, 8.4, "sol", irreg=0.07)
    _dallage(m, r, 2.6, 5.4, 1.1)
    # La maison du chef, avec sa galerie.
    _maisonnette(m, 0, 4.7, 5.4, 3.0, 2.7, 0, 0, r)
    for i in range(4):
        _colonne(m, -2.4 + 1.6 * i, 2.5, 0.12, 2.0, 0.14)
    m.boite((0, 2.5, 0.08), (5.4, 0.6, 0.14), "pierre_taille", 0.02)
    m.boite((0, 2.5, 2.2), (5.3, 0.36, 0.18), "bois_taille", 0.02)
    m.boite((0, 2.31, 2.2), (5.3, 0.03, 0.14), "camp")
    m.loft([[(x, 2.2, 2.26), (x, 3.3, 2.72), (x, 3.3, 2.84), (x, 2.2, 2.38)] for x in (-2.8, 2.8)], "tuile_ocre")
    for i in range(9):
        x = -2.7 + 0.675 * i
        m.barre((x, 2.18, 2.38), (x, 3.3, 2.85), 0.06, "tuile_ocre", 5)
    # Les maisons, de part et d'autre de la cour.
    _maisonnette(m, -5.0, 0.6, 2.7, 3.4, 2.2, 0, 3, r)
    _maisonnette(m, 5.0, 1.0, 2.7, 3.2, 2.2, 0, 2, r)
    _maisonnette(m, -4.4, -4.2, 3.2, 2.5, 2.1, 0, 0, r)
    # La grange ouverte : grain, foin, araire.
    x, y = 4.4, -4.0
    m.boite((x, y, 0.08), (3.6, 2.7, 0.16), "pierre_taille", 0.03)
    for a in (-1.6, 0.0, 1.6):
        for b in (-1.15, 1.15):
            m.boite((x + a, y + b, 1.1), (0.22, 0.22, 2.0), "bois_taille", 0.02)
    m.boite((x, y + 1.2, 1.0), (3.4, 0.12, 1.8), "enduit_ocre")
    for b in (-1.15, 1.15):
        m.boite((x, y + b, 2.16), (3.7, 0.24, 0.18), "bois_taille", 0.02)
    _tuiles(m, x, y, 3.5, 2.6, 2.25, 0.8, 0.35, "X", 7)
    for (u, v, q) in ((-1.0, 0.4, 0.62), (0.1, 0.55, 0.7), (-0.4, -0.35, 0.5)):
        m.boule((x + u, y + v, 0.2 + q * 0.6), q, "chaume", 1, (1.1, 0.9, 0.8), 0.12, r)
    for (u, v) in ((1.2, 0.5), (1.35, -0.2), (0.95, -0.55)):
        m.boule((x + u, y + v, 0.4), 0.28, "lin", 1, (1.0, 0.85, 1.0), 0.07, r)
        m.cylindre((x + u, y + v, 0.7), 0.08, 0.12, "lin", 7)
    # Le puits, au milieu de la cour, et le mât du joueur.
    m.revolution([(0.72, 0.0), (0.74, 0.62), (0.56, 0.66), (0.54, 0.4)], (0, -0.9, 0.05), "pierre_taille", 14)
    m.cylindre((0, -0.9, 0.42), 0.56, 0.03, "eau", 14)
    for s in (-1, 1):
        m.barre((s * 0.72, -0.9, 0), (s * 0.72, -0.9, 1.9), 0.06, "bois_taille", 6)
    m.barre((-0.85, -0.9, 1.62), (0.85, -0.9, 1.62), 0.055, "bois_taille", 6)
    m.barre((0, -0.9, 1.6), (0, -0.9, 0.95), 0.015, "corde", 4)
    m.revolution([(0.1, 0.72), (0.15, 0.96), (0.13, 0.96), (0.08, 0.78)], (0, -0.9, 0), "bois_taille", 8)
    p.toit(m, 0, -0.9, 1.7, 1.2, 1.9, 0.45, "tuile_ocre", 0.18, 0.1, "X")
    m.barre((2.3, -1.9, 0), (2.3, -1.9, 4.6), 0.08, "bois_taille", 7, 0.05)
    m.barre((1.75, -1.92, 4.25), (2.85, -1.92, 4.25), 0.035, "bronze", 5)
    p.banniere(m, 2.3, -1.98, 4.23, 1.0, 1.8)
    # Jarres, bois, potager clos, oliviers, meule.
    for (u, v, h_) in ((-2.9, 1.9, 0.9), (-3.3, 2.4, 0.75), (2.9, 2.0, 0.85), (3.3, 2.5, 0.7), (-2.4, -3.1, 0.7)):
        jarre(m, u, v, h_)
    for (k, z) in ((0, 0.13), (1, 0.13), (2, 0.13), (0.5, 0.33), (1.5, 0.33), (1, 0.53)):   # tas de bois
        m.barre((-7.1 + 0.25 * k, 2.3, z), (-7.0 + 0.25 * k, 3.7, z), 0.12, "bois_taille", 7, 0.1)
    for (u, v) in ((-0.9, -6.1), (0.9, -6.1)):
        m.boite((u, v, 0.1), (1.5, 2.0, 0.16), "labour", 0.05)
        for i in range(3):
            for j in range(5):
                m.boule((u - 0.45 + 0.45 * i, v - 0.8 + 0.4 * j, 0.26), 0.13, "feuillage_clair", 0, (1, 1, 0.8), 0.2, r)
    for (u, v, h_) in ((-7.0, -1.8, 2.7), (7.1, -1.4, 2.8), (6.6, 4.3, 3.0), (-6.4, 5.0, 3.1), (-2.2, 7.3, 2.6), (3.0, 7.2, 2.7)):
        _olivier(m, r, u, v, h_)
    m.boule((7.2, 1.6, 0.5), 0.75, "chaume", 2, (1.0, 1.0, 1.05), 0.08, r)          # meule de foin


def rempart(m, d, r):
    """Deux mètres de rempart, le long de X : mur de pierre taillée, cordon, chemin de ronde, un merlon."""
    m.loft([[(x, -0.62, -0.25), (x, -0.5, 0.42), (x, 0.5, 0.42), (x, 0.62, -0.25)] for x in (-1.0, 1.0)], "pierre_taille")
    m.boite((0, 0, 1.55), (2.0, 0.92, 2.4), "pierre_taille")
    m.boite((0, -0.02, 2.62), (2.0, 1.08, 0.13), "marbre")
    m.boite((0, -0.36, 2.86), (2.0, 0.26, 0.36), "pierre_taille")
    m.boite((0, 0.4, 2.76), (2.0, 0.14, 0.16), "pierre_taille")
    m.boite((0, -0.36, 3.26), (1.06, 0.28, 0.46), "pierre_taille", 0.03)
    m.boite((0, -0.36, 3.51), (1.14, 0.36, 0.08), "marbre", 0.02)


def _baie(m, r):
    """Le passage de la porte : deux piles, un arc, les créneaux au-dessus."""
    def P(u, v, z):
        return (u, v, z)
    for s in (-1, 1):
        m.boite((s * 0.94, 0, 0.15), (0.34, 1.3, 0.8), "pierre_taille", 0.03)
        m.boite((s * 0.92, 0, 1.2), (0.26, 1.1, 1.9), "pierre_taille", 0.02)
        m.boite((s * 0.92, 0, 2.12), (0.32, 1.18, 0.12), "marbre", 0.02)
        m.boite((s * 0.72, -0.4, 4.05), (0.5, 0.28, 0.46), "pierre_taille", 0.03)
        m.boite((s * 0.72, -0.4, 4.3), (0.56, 0.36, 0.08), "marbre", 0.02)
    _arche(m, P, -1.05, 1.05, 2.16, 0.79, 3.36, 0.52, n=9)
    m.boite((0, 0, 3.42), (2.14, 1.2, 0.14), "marbre", 0.02)
    m.boite((0, -0.4, 3.66), (2.1, 0.26, 0.36), "pierre_taille", 0.02)
    m.boite((0, 0.44, 3.56), (2.1, 0.14, 0.16), "pierre_taille")
    p.banniere(m, 0, -0.58, 3.9, 0.62, 0.75)


def _vantail(m, s, ouvert):
    """Battant de chêne clouté : rabattu le long du passage, ou fermé."""
    for k in range(3):
        if ouvert:
            m.boite((s * 0.74, 0.62 + 0.25 * k, 1.2), (0.07, 0.24, 2.3), "bois_taille", 0.02)
        else:
            m.boite((s * (0.13 + 0.26 * k), 0.1, 1.2 + (0.6 - 0.3 * k) * 0.55), (0.25, 0.09, 2.3 + (0.6 - 0.3 * k) * 1.1), "bois_taille", 0.02)
    for z in (0.5, 1.25, 2.0):
        m.boite((s * 0.72, 0.87, z) if ouvert else (s * 0.4, 0.05, z), (0.05, 0.74, 0.12) if ouvert else (0.76, 0.05, 0.12), "fer_forge", 0.01)
        for k in range(3):
            m.boite((s * 0.69, 0.62 + 0.25 * k, z) if ouvert else (s * (0.13 + 0.26 * k), 0.02, z), (0.05, 0.06, 0.06) if ouvert else (0.06, 0.05, 0.06), "bronze", 0.01)


def porte(m, d, r):
    """La même longueur, où l'on passe : un arc entre deux piles, les battants ouverts."""
    _baie(m, r)
    for s in (-1, 1):
        _vantail(m, s, True)


def porte_close(m, d, r):
    """La porte fermée devant les pillards."""
    _baie(m, r)
    for s in (-1, 1):
        _vantail(m, s, False)


def pont(m, d, r):
    """Travée de pont de 4 m le long de X : une arche entre deux demi-piles qui descendent dans l'eau, tablier dallé, parapets.
    Le dessus du tablier est à la hauteur 0 ; le jeu met les travées bout à bout et les étire un peu."""
    def P(u, v, z):
        return (u, v, z)
    e = 1.7
    _arche(m, P, -2.0, 2.0, -1.75, 1.45, -0.16, e, n=12)
    for s in (-1, 1):
        m.boite((s * 1.77, 0, -3.4), (0.46, e * 2, 3.3), "pierre_taille")
        for t in (-1, 1):                                                       # avant-becs
            m.loft([[(s * 1.55, t * (e - 0.02), z), (s * 2.0, t * (e - 0.02), z), (s * 2.0, t * (e + 0.42), z)] for z in (-5.0, -1.55)], "pierre_taille")
            m.loft([[(s * 1.55, t * (e - 0.02), -1.55), (s * 2.0, t * (e - 0.02), -1.55), (s * 2.0, t * (e + 0.42), -1.55)], [(s * 1.9, t * (e - 0.02), -1.0), (s * 2.0, t * (e - 0.02), -1.0), (s * 2.0, t * (e + 0.02), -1.0)]], "pierre_taille")
        m.boite((0, s * (e - 0.12), 0.24), (4.0, 0.26, 0.62), "pierre_taille")
        m.boite((0, s * (e - 0.12), 0.58), (4.0, 0.36, 0.1), "marbre")
        m.boite((s * 1.97, e - 0.12, 0.42), (0.06, 0.4, 0.62), "marbre")
        m.boite((s * 1.97, -e + 0.12, 0.42), (0.06, 0.4, 0.62), "marbre")
    m.boite((0, 0, -0.09), (4.0, e * 2 + 0.16, 0.16), "marbre")
    m.boite((0, 0, 0.0), (4.0, e * 2 - 0.5, 0.05), "sol")
