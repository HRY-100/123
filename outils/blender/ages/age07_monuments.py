# Âge VII, Ère moderne : les monuments de la ville. Le Centre de contrôle, bâtiment principal : sa tour ronde et sa salle de
# verre ; le Palais des expositions, monument du commerce : une grande nef de béton et de verre ; la Ferme mécanisée,
# monument de la zone agricole : les silos, l'élévateur à grain, les machines. Mêmes pièces que age07_ville.py.
# Façade vers -Y, sur la route.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age04_batir import _coffre
from age05_ville import _buis
from age06_batir import _arbre
from age06_ville import _sur
from age07_ville import (BETON, CAMP, ENDUIT, FER, SOMBRE, VOLET, Ligne, _antenne, _arriere, _bac, _corde, _garde, _gerbe, _lame, _lettres,
                         _marquise, _pave_de_verre, _porte, _ruban, _souche, _tracteur, _transat, _verriere)
from commun import cotes

P = commun._P


def _cercle(x, y, R, n=28):
    """Une ligne de façade qui fait le tour d'un cylindre, en partant du fond."""
    li = Ligne([(x - 1.0, y), (x + 1.0, y)])
    li.pts = [(x + R * math.sin(a), y - R * math.cos(a), math.sin(a), -math.cos(a)) for a in (-math.pi + 2 * math.pi * i / n for i in range(n + 1))]
    li.s = [0.0]
    for (a, b) in zip(li.pts, li.pts[1:]):
        li.s.append(li.s[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    li.L = li.s[-1]
    return li


def _corps(m, li, yb, z0, z1, mat=ENDUIT, e=0.0):
    av = [li.en(s, e)[:2] for s in li.entre(0.0, li.L)]
    m.loft([[(x, y, z) for (x, y) in av] + [(av[-1][0], yb, z), (av[0][0], yb, z)] for z in (z0, z1)], mat)


def _mat(m, x, y, z, h, sens=1):
    """Un mât et son drapeau, à la couleur du joueur."""
    m.barre((x, y, z), (x, y, z + h), 0.05, "zinc", 7, 0.03)
    m.sphere((x, y, z + h), 0.08, "zinc", 8, 6)
    n = 5
    for e in (1, -1):
        for i in range(n):
            (a, b) = (i / n, (i + 1) / n)
            q = lambda t: (x + sens * (0.04 + 1.3 * t), y + 0.012 * e + 0.09 * math.sin(6.0 * t))
            (A, B) = (q(a), q(b))
            m.face([(A[0], A[1], z + h - 0.15), (B[0], B[1], z + h - 0.15), (B[0], B[1], z + h - 0.95), (A[0], A[1], z + h - 0.95)], CAMP, (0, -e, 0))


def centre_de_controle(m, d, r):
    """Le bâtiment principal : deux ailes blanches aux bouts ronds, fenêtres en bandeau ; au milieu la tour ronde, que coiffe la
    salle de contrôle, toute de verre ; les antennes, les drapeaux, le parvis et ses pelouses."""
    p.sol(m, r, 8.95, 8.95, "sol", irreg=0.015)
    _dallage(m, r, 8.7, 8.7, 1.5)
    f, yb = -5.2, 2.6
    h0, h, n = 3.6, 3.1, 2
    z = h0 + h * n
    for s in (-1, 1):                                                                # les deux ailes
        if s < 0:
            li = Ligne([(-8.9, 2.0), (-8.9, f, 2.6), (-1.5, f)], 9)
        else:
            li = Ligne([(1.5, f), (8.9, f, 2.6), (8.9, 2.0)], 9)
        _corps(m, li, yb, 0.0, z)
        if m.nom.endswith("_OS"):
            for e in range(n + 1):
                _corps(m, li, yb - 0.05, h * e + 0.05, h * e + 0.25, BETON, -0.05)
        _lame(m, li, 0.0, li.L, 0.0, 0.06, 0.0, 0.5, SOMBRE)
        for e in range(n + 1):
            zz = 0.0 if e == 0 else h0 + h * (e - 1)
            (a, b) = (0.5, li.L - 0.7) if s < 0 else (0.7, li.L - 0.5)
            _ruban(m, li, a, b, zz + 1.0, 1.55 if e else 1.7, 1.0, 3 * e + (2 if s < 0 else 7), 0.5)
            if e:
                _lame(m, li, 0.0, li.L, 0.0, 0.14, zz - 0.1, zz + 0.12, BETON)
        _lame(m, li, 0.0, li.L, 0.02, 0.09, h0 + 0.24, h0 + 0.62, CAMP)
        _lame(m, li, 0.0, li.L, -0.22, 0.0, z - 0.02, z + 0.55, ENDUIT)
        _lame(m, li, 0.0, li.L, -0.28, 0.16, z + 0.55, z + 0.68, BETON)
        _garde(m, li, 0.1, li.L - 0.1, -0.08, z + 0.68, 0.5, 2)
        _corps(m, li, yb - 0.1, z, z + 0.08, "toit", -0.2)
        x = s * 5.4
        C = cotes(x, yb - 1.0, 7.0, 2.0)[1]
        for e in range(n + 1):
            zz = 0.0 if e == 0 else h0 + h * (e - 1)
            for k in range(3):
                p.fen(m, C, -2.3 + 2.3 * k, zz + 1.05, 1.5, 1.4, FER, ep=0.06, bord=0.06, croix=(2, 0), piece=(3 * k + 5 * e) % 16, appui=BETON)
        for (k, q) in enumerate((-1.0, 1.4)):
            _souche(m, s * 8.4, q, z + 0.05, 1.2, 2)
    # La tour et la salle de contrôle.
    (tx, ty, R) = (0.0, -3.4, 2.75)
    zt = 12.2
    t = _cercle(tx, ty, R)
    m.cylindre((tx, ty, zt * 0.5), R, zt, ENDUIT, 28)
    m.boite((0.0, -0.4, (zt - 0.6) * 0.5), (3.4, 6.0, zt - 0.6), ENDUIT)                     # l'escalier, derrière la tour
    m.boite((0.0, -0.4, zt - 0.54), (3.6, 6.2, 0.14), BETON, 0.02)
    (q0, q1) = (t.L * 0.5 - 1.15, t.L * 0.5 + 1.15)
    _pave_de_verre(m, t, q0, q1, h0 + 0.9, zt - 0.7, 0.38)
    for e in (-1, 1):
        for k in range(3):
            _lame(m, t, t.L * 0.5 + e * 1.55 - 0.12 + e * 0.32 * k, t.L * 0.5 + e * 1.55 + 0.12 + e * 0.32 * k, 0.0, 0.14, h0 + 0.8, zt - 0.6, BETON if k != 1 else CAMP)
    for zz in (h0 - 0.1, zt - 0.3):
        _lame(m, t, 0.0, t.L, 0.0, 0.16, zz, zz + 0.24, BETON)
    porte = Ligne([(-X9, ty - R - 0.02), (X9, ty - R - 0.02)])
    _sur(m, (0.0, ty - R + 0.3, 4.0, "X", 0, -1), 0.0, 1.6, 3.2, 3.2, 0.32, 0.6, BETON)
    _porte(m, porte, porte.a(0.0), 1.8, 2.5, 0.36, marquise=0.0)
    _marquise(m, 0.0, ty - R + 0.1, 3.3, 5.2, 1.75)
    _lettres(m, Ligne([(-3.0, ty - R - 1.62), (3.0, ty - R - 1.62)]), 3.0, 3.72, 13, 0.24, 0.42, 0.33, "menuiserie", 6, 0.02)
    m.boite((0.0, ty - R - 1.58, 3.47), (4.4, 0.05, 0.06), "zinc")
    for (k, e) in enumerate((1.3, 0.85, 0.42)):                                        # le perron
        m.boite((0.0, ty - R - 0.5 * e, 0.06 + 0.12 * k), (4.4 + e, 1.0 + e, 0.12), BETON, 0.01)
    m.revolution([(R, 0.0), (R + 0.55, 0.5), (R + 0.95, 0.75), (R + 0.95, 0.95), (R + 0.6, 0.95)], (tx, ty, zt), BETON, 28)
    g = _cercle(tx, ty, R + 0.88)
    _garde(m, g, 0.0, g.L, 0.0, zt + 0.95, 0.8, 3)
    v = _cercle(tx, ty, R + 0.2)
    m.cylindre((tx, ty, zt + 1.15), R + 0.2, 0.5, ENDUIT, 28)
    m.cylindre((tx, ty, zt + 2.2), R - 0.3, 1.7, SOMBRE, 24)                                  # la salle, sombre derrière son verre
    m.revolution([(R + 0.12, 0.0), (R + 0.24, 1.7)], (tx, ty, zt + 1.4), "vitre", 28, "Z", False)
    for i in range(14):
        q = v.en(v.L * i / 14, 0.0)
        m.barre((q[0], q[1], zt + 1.4), (tx + (q[0] - tx) * 1.03, ty + (q[1] - ty) * 1.03, zt + 3.1), 0.04, FER, 4)
    _corde(m, v, 0.0, v.L, 0.0, zt + 1.42, 0.05)
    m.revolution([(0.0, 0.0), (R + 0.75, 0.0), (R + 0.75, 0.2), (R + 0.2, 0.42), (0.9, 0.62), (0.0, 0.66)], (tx, ty, zt + 3.05), BETON, 28)
    m.cylindre((tx, ty, zt + 3.17), R + 0.79, 0.14, CAMP, 28)
    for i in range(8):                                                                # les lampes des pupitres
        a = 2 * math.pi * i / 8
        m.sphere((tx + (R - 0.15) * math.cos(a), ty + (R - 0.15) * math.sin(a), zt + 1.75), 0.09, "lumiere_chaude", 6, 5)
    zz = zt + 3.7                                                                    # les antennes
    m.barre((tx, ty, zz), (tx, ty, zz + 4.2), 0.07, FER, 7, 0.035)
    for k in range(4):
        m.barre((tx - 1.1 + 0.2 * k, ty, zz + 1.4 + 0.6 * k), (tx + 1.1 - 0.2 * k, ty, zz + 1.4 + 0.6 * k), 0.028, FER, 5)
        for e in (-1, 1):
            m.sphere((tx + e * (1.1 - 0.2 * k), ty, zz + 1.4 + 0.6 * k), 0.06, "zinc", 6, 5)
    m.sphere((tx, ty, zz + 4.25), 0.12, "lumiere_chaude", 8, 6)
    for a in (0.6, 2.2, 3.9, 5.4):
        m.barre((tx + 1.9 * math.cos(a), ty + 1.9 * math.sin(a), zz - 0.1), (tx, ty, zz + 3.0), 0.012, FER, 3)
    # Le parvis.
    for s in (-1, 1):
        m.boite((s * 5.7, -7.1, 0.14), (5.2, 2.2, 0.24), BETON, 0.03)
        m.boite((s * 5.7, -7.1, 0.24), (4.9, 1.9, 0.08), "herbe")
        for k in range(4):
            _buis(m, r, s * (3.8 + 1.25 * k), -7.1, 0.42)
        _mat(m, s * 2.75, -7.6, 0.1, 7.6, s)
        for q in (4.2, 7.2):
            m.barre((s * q, -8.55, 0.1), (s * q, -8.55, 2.7), 0.05, FER, 6)
            m.sphere((s * q, -8.55, 2.85), 0.2, "lumiere_chaude", 10, 7)
        p.banniere(m, s * 2.55, f - 0.16, z - 0.3, 0.8, 4.4)
        _transat(m, s * 6.2, -0.8, z + 0.08, 0.3 * s)
        _bac(m, s * 4.0, 1.6, z + 0.05, 1.8)
    # Derrière : la salle des machines, voûtée, et la cour des voitures.
    (W, y0, y1, hm, hv, k) = (9.0, yb - 0.1, 8.7, 3.2, 2.2, 12)
    arc = [(-W * 0.5 * math.cos(math.pi * i / k), hm + hv * math.sin(math.pi * i / k)) for i in range(k + 1)]
    m.loft([[(-W * 0.5, y, 0.0)] + [(u, y, w) for (u, w) in arc] + [(W * 0.5, y, 0.0)] for y in (y0, y1)], ENDUIT)
    for i in range(5):
        y = y0 + 0.3 + (y1 - y0 - 0.45) * i / 4
        for (a, b) in zip(arc, arc[1:]):
            m.barre((a[0], y, a[1] + 0.02), (b[0], y, b[1] + 0.02), 0.13, BETON, 5)
        for s in (-1, 1):
            m.boite((s * (W * 0.5 + 0.02), y, hm * 0.5), (0.26, 0.26, hm), BETON)
    H = cotes(0.0, (y0 + y1) * 0.5, W, y1 - y0)
    for (c, L) in ((2, 4), (3, 4)):
        for i in range(L):
            _verriere(m, H[c], -2.1 + 1.45 * i, 1.1, 0.95, 1.7, 3 * i + c, 3, 3)
    _verriere(m, H[1], 0.0, 4.2, 0.9, 2.6, 7, 7, 4)
    p.huis(m, H[1], 3.2, 1.1, 2.2, VOLET, BETON, 0.09, z=0.06, bord=0.1)
    for s in (-1, 1):
        for (x0, y0_, x1, y1_) in ((s * 8.85, 2.7, s * 8.85, 8.85), (s * 4.6, 8.85, s * 8.85, 8.85)):
            m.boite(((x0 + x1) * 0.5, (y0_ + y1_) * 0.5, 0.6), (max(0.18, abs(x1 - x0)), max(0.18, abs(y1_ - y0_)), 1.2), ENDUIT)
            m.boite(((x0 + x1) * 0.5, (y0_ + y1_) * 0.5, 1.25), (max(0.26, abs(x1 - x0) + 0.08), max(0.26, abs(y1_ - y0_) + 0.08), 0.1), BETON, 0.02)
        _arbre(m, s * 7.2, 6.8, 4.2)
        for (a, b, q) in ((6.0, 4.0, 0.1), (6.9, 4.2, -0.1)):
            _coffre(m, s * a, b, q)


X9 = 8.9


def palais_des_expositions(m, d, r):
    """Le monument du commerce : une grande nef dont les arcs de béton descendent jusqu'au sol, une façade toute de verre, deux
    pylônes et leurs bannières, le nom en lettres de lumière."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.015)
    _dallage(m, r, 6.7, 6.7, 1.4)
    (W, f, yb, H, n) = (13.0, -5.7, 6.2, 11.2, 22)
    courbe = lambda t, k=1.0: (-W * 0.5 * k * math.cos(math.pi * t), H * k * math.sin(math.pi * t) ** 0.72)   # une anse de panier
    arc = [courbe(i / n) for i in range(n + 1)]
    m.loft([[(u, y, w) for (u, w) in arc] for y in (f + 0.5, yb)], ENDUIT)
    for i in range(6):                                                               # les arcs, qui sortent de la voûte
        y = f + 0.25 + (yb - f - 0.45) * i / 5
        e = 1.035
        m.loft([[(u * q, y + s, w * q) for (q, s) in ((0.995, -0.2), (e, -0.2), (e, 0.2), (0.995, 0.2))] for (u, w) in arc], BETON)
    for s in (-1, 1):                                                                # les jours de la voûte, entre les arcs
        for i in range(5):
            y = f + 0.25 + (yb - f - 0.45) * (i + 0.5) / 5
            for (a, b) in ((3, 4), (4, 5), (5, 6)):
                (A, B) = (courbe(a / n, 1.008), courbe(b / n, 1.008))
                m.face([(s * A[0], y - 0.8, A[1]), (s * A[0], y + 0.8, A[1]), (s * B[0], y + 0.8, B[1]), (s * B[0], y - 0.8, B[1])], "vitre", (-s * 1.0 * (1 if A[0] < 0 else -1) * -1, 0, 0.6))
    # La façade de verre.
    k = 0.93
    ga = [(courbe(i / n, k)) for i in range(n + 1)]
    m.face([(u, f + 0.42, w) for (u, w) in ga], "vitre", (0, -1, 0))
    m.loft([[(u, y, w) for (u, w) in [courbe(i / n, 0.995) for i in range(n + 1)] + [courbe(i / n, 0.93) for i in range(n, -1, -1)]] for y in (f, f + 0.6)], BETON)
    def demi(z):                                                                     # la demi-largeur du vitrage à cette hauteur
        t = math.asin(min(1.0, (z / (H * k)) ** (1 / 0.72)))
        return W * 0.5 * k * math.cos(t)
    for i in range(1, 12):                                                          # les meneaux
        x = -W * 0.5 * k + W * k * i / 12
        h = H * k * math.sqrt(max(0.0, 1.0 - (x / (W * 0.5 * k)) ** 2)) ** 0.72
        m.boite((x, f + 0.36, h * 0.5), (0.1 if i % 3 else 0.2, 0.16 if i % 3 else 0.3, h), FER if i % 3 else BETON)
    for z in (4.2, 5.6, 7.0, 8.4, 9.6):
        l = demi(z)
        m.boite((0.0, f + 0.34, z), (2 * l, 0.12, 0.1), FER)
    for (x, z, q) in ((-2.6, 5.0, 0), (0.6, 5.0, 1), (2.7, 6.4, 2), (-0.8, 7.8, 3)):          # les lustres, derrière le verre
        m.sphere((x, f + 0.4, z), 0.16, "lumiere_chaude", 8, 6)
    # L'entrée.
    m.boite((0.0, f + 0.0, 1.75), (9.6, 1.1, 3.5), ENDUIT, 0.02)
    li = Ligne([(-4.8, f - 0.55), (4.8, f - 0.55)])
    for (i, x) in enumerate((-3.3, -1.1, 1.1, 3.3)):
        _porte(m, li, li.a(x), 1.45, 2.4, 0.3, marquise=0.0)
    _marquise(m, 0.0, f - 0.5, 3.1, 10.4, 0.66)
    m.boite((0.0, f - 0.42, 3.68), (9.4, 0.3, 0.72), CAMP, 0.02)
    _lettres(m, Ligne([(-4.8, f - 0.57), (4.8, f - 0.57)]), 4.8, 3.68, 23, 0.26, 0.42, 0.36, "lumiere_chaude", 6, 0.0)
    for (q, e) in enumerate((0.5, 0.25)):
        m.boite((0.0, f - 0.55 - e * 0.5, 0.08 + 0.13 * q), (10.6 + e, 0.5 + e, 0.13), BETON, 0.01)
    for s in (-1, 1):                                                                # les deux pylônes
        (x, y) = (s * 6.15, f - 0.42)
        m.loft([[(x + a * q, y + b * q, z) for (a, b) in ((-0.72, -0.6), (0.72, -0.6), (0.72, 0.6), (-0.72, 0.6))] for (q, z) in ((1.0, 0.0), (1.0, 11.4), (0.82, 11.4), (0.82, 12.8), (0.6, 12.8), (0.6, 13.8))], ENDUIT)
        for (q, z) in ((1.05, 11.4), (0.88, 12.8), (0.66, 13.8)):
            m.boite((x, y, z + 0.04), (1.44 * q, 1.2 * q, 0.12), BETON, 0.02)
        C = cotes(x, y, 1.44, 1.2)
        for t in (-0.45, 0.45):
            _sur(m, C[0], t, 6.4, 0.12, 9.0, 0.06, 0.08, "lumiere_chaude")
        _sur(m, C[0], 0.0, 0.3, 1.44, 0.6, 0.06, 0.08, SOMBRE)
        p.banniere(m, x, y - 0.72, 10.6, 0.66, 6.6)
        _mat(m, x, y, 13.8, 2.6, s)
    # Le fond, et la cour de livraison.
    m.boite((0.0, yb - 0.05, 2.0), (W - 0.4, 0.16, 4.0), BETON)
    B = cotes(0.0, yb - 1.0, W, 2.1)[1]
    for i in range(5):
        _verriere(m, B, -4.6 + 2.3 * i, 1.7, 4.4 if i in (1, 2, 3) else 4.0, 2.0 if i in (1, 2, 3) else 1.2, 3 * i + 1, 4, 3)
    for s in (-1, 1):
        p.huis(m, B, s * 2.6, 2.2, 2.6, VOLET, BETON, 0.12, z=0.08, bord=0.12)
    for (a, b, q) in ((-5.6, 6.5, 0.0), (5.4, 6.5, 0.1)):
        _coffre(m, a, b, q, 0.6)


def ferme_mecanisee(m, d, r):
    """Le monument de la zone agricole : quatre silos de béton et l'élévateur à grain, le quai de chargement sous son auvent, le
    garage des machines, un tracteur et une moissonneuse dans la cour."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.02)
    _dallage(m, r, 4.7, 4.7, 1.3)
    f = -4.86
    # À gauche, la tour de l'élévateur, sur la rue ; à droite, le garage et la grange basse.
    (tx, W, D, z) = (-3.6, 2.76, 3.4, 12.6)
    li = Ligne([(-4.98, f), (-2.22, f, 0.7), (-2.22, f + D)], 6)
    m.loft([[(q[0], q[1], zz) for q in li.pts] + [(-4.98, f + D, zz)] for zz in (0.0, z)], ENDUIT)
    if m.nom.endswith("_OS"):
        for e in range(5):
            m.loft([[(q[0], q[1], zz) for q in li.pts] + [(-4.98, f + D, zz)] for zz in (2.6 * e, 2.6 * e + 0.2)], BETON)
        for (a, b) in ((-4.8, f + 0.2), (-2.5, f + 0.9), (-4.8, f + D - 0.2), (-2.4, f + D - 0.2)):
            m.boite((a, b, z * 0.5), (0.26, 0.26, z), BETON)
    _porte(m, li, 0.85, 1.0, 2.2, marquise=0.0)
    for e in range(3):
        _ruban(m, li, 0.35, li.L * 0.62, 3.6 + 2.7 * e, 1.3, 0.8, 3 * e + 2)
    for zz in (3.0, 5.7, 8.4, 11.1):
        _lame(m, li, 0.0, li.L, 0.0, 0.1, zz, zz + 0.16, BETON)
    _lame(m, li, 0.0, li.L, 0.0, 0.16, z, z + 0.2, BETON)
    _lame(m, li, 0.1, li.L * 0.6, 0.02, 0.09, 11.4, 12.4, CAMP)
    _lettres(m, li, li.L * 0.3, 11.9, 6, 0.22, 0.5, 0.33, "menuiserie", 9, 0.1)
    m.boite((tx, f + D * 0.5, z + 0.75), (1.7, 2.2, 1.3), "zinc", 0.03)                     # la tête de l'élévateur
    for (k, (a, b)) in enumerate(((-3.75, -0.25), (-3.75, 1.85), (-1.68, -0.25), (-1.68, 1.85))):      # les quatre silos
        m.cylindre((a, b, 5.2), 1.05, 10.4, ENDUIT, 22)
        for q in range(6):
            m.cylindre((a, b, 0.8 + 1.8 * q), 1.07, 0.09, BETON, 22)
        m.revolution([(1.14, 0.0), (1.14, 0.14), (0.25, 0.6), (0.2, 0.75), (0.0, 0.75)], (a, b, 10.4), BETON, 22)
    m.boite((-2.7, 0.8, 11.6), (3.5, 3.4, 0.16), BETON, 0.02)                                # la galerie, au-dessus des silos
    m.boite((-2.7, 0.8, 12.4), (1.5, 3.6, 1.5), ENDUIT, 0.02)
    m.boite((-2.7, 0.8, 13.2), (1.7, 3.8, 0.14), BETON, 0.02)
    for s in (-1, 1):
        m.face([(-2.7 + s * 0.76, -0.8, 12.1), (-2.7 + s * 0.76, 2.4, 12.1), (-2.7 + s * 0.76, 2.4, 12.8), (-2.7 + s * 0.76, -0.8, 12.8)], "vitre", (s, 0, 0))
    m.barre((tx, f + D * 0.5 + 0.6, z + 1.2), (-2.7, 0.0, 12.9), 0.16, "zinc", 8)
    m.barre((-1.68, -1.0, 10.2), (0.6, -2.2, 4.3), 0.13, "zinc", 8)                          # la goulotte, vers le quai
    # Le garage, sous sa voûte.
    (gx, gw, hm, hv, n, yb) = (1.38, 7.2, 3.1, 1.9, 14, -0.6)
    arc = [(gx - gw * 0.5 * math.cos(math.pi * i / n), hm + hv * math.sin(math.pi * i / n)) for i in range(n + 1)]
    m.loft([[(gx - gw * 0.5, y, 0.0)] + [(u, y, w) for (u, w) in arc] + [(gx + gw * 0.5, y, 0.0)] for y in (f, yb)], ENDUIT)
    for i in range(4):
        y = f + 0.12 + (yb - f - 0.24) * i / 3
        for (a, b) in zip(arc, arc[1:]):
            m.barre((a[0], y, a[1] + 0.02), (b[0], y, b[1] + 0.02), 0.12, BETON, 5)
        if m.nom.endswith("_OS"):
            for s in (-1, 1):
                m.boite((gx + s * (gw * 0.5 - 0.14), y, hm * 0.5), (0.24, 0.24, hm), BETON)
    C = cotes(gx, (f + yb) * 0.5, gw, yb - f)
    for s in (-1, 1):
        _sur(m, C[0], s * 1.72, 1.45, 3.1, 2.9, 0.02, 0.03, "ombre")
        for e in (-1, 1):
            _sur(m, C[0], s * 1.72 + e * 1.62, 1.5, 0.16, 3.0, 0.12, 0.14, BETON)
    _tracteur(m, gx - 1.72, f + 1.0, 0.0, 1.0)
    for k in range(6):                                                               # l'autre porte, à demi baissée
        _sur(m, C[0], 1.72, 1.55 + 0.25 * k, 3.05, 0.2, 0.07, 0.05, VOLET)
    _sur(m, C[0], 0.0, 3.14, gw - 0.2, 0.42, 0.1, 0.1, CAMP)
    _lettres(m, Ligne([(gx - gw * 0.5, f), (gx + gw * 0.5, f)]), gw * 0.5, 3.14, 17, 0.22, 0.28, 0.32, "menuiserie", 8, 0.1)
    pts = [(gx + (u - gx) * 0.8, f - 0.03, 3.45 + (w - hm) * 0.72) for (u, w) in arc]
    m.face(pts, "vitre", (0, -1, 0))
    for (a, b) in zip(pts, pts[1:]):
        m.barre(a, b, 0.045, FER, 5)
    for i in range(2, n - 1, 2):
        m.barre((pts[i][0], f - 0.05, 3.45), pts[i], 0.028, FER, 4)
    # La cour : le quai, son auvent, la moissonneuse, les gerbes.
    m.boite((1.9, 0.4, 0.42), (5.4, 1.7, 0.84), BETON, 0.02)
    m.boite((2.0, 0.6, 3.0), (5.8, 2.6, 0.14), BETON, 0.02)
    for x in (-0.5, 2.0, 4.6):
        m.cylindre((x, 1.6, 1.5), 0.09, 3.0, BETON, 8)
    for (a, b, c) in ((0.2, 0.2, 0.86), (0.9, 0.3, 0.86), (0.5, 0.2, 1.42), (3.4, 0.3, 0.86)):
        m.boite((a, b, c + 0.26), (0.66, 0.5, 0.52), "lin", 0.1)
    (x, y) = (2.6, 3.2)                                                              # la moissonneuse
    m.boite((x, y, 1.15), (2.6, 1.3, 1.1), CAMP, 0.04)
    m.boite((x + 0.5, y, 1.85), (1.2, 1.1, 0.4), "zinc", 0.03)
    m.barre((x + 1.0, y + 0.2, 1.9), (x + 1.0, y - 1.1, 2.5), 0.09, FER, 7)
    m.boite((x - 1.75, y, 0.4), (0.5, 2.6, 0.34), FER, 0.02)
    for i in range(5):                                                               # le rabatteur
        a = 2 * math.pi * i / 5
        m.barre((x - 1.9 + 0.5 * math.cos(a), y - 1.25, 0.95 + 0.5 * math.sin(a)), (x - 1.9 + 0.5 * math.cos(a), y + 1.25, 0.95 + 0.5 * math.sin(a)), 0.03, "bois_taille", 4)
        for e in (-1.2, 0.0, 1.2):
            m.barre((x - 1.9, y + e, 0.95), (x - 1.9 + 0.5 * math.cos(a), y + e, 0.95 + 0.5 * math.sin(a)), 0.02, FER, 4)
    m.barre((x - 1.9, y - 1.3, 0.95), (x - 1.9, y + 1.3, 0.95), 0.04, FER, 6)
    for (a, R) in ((-0.8, 0.58), (0.9, 0.42)):
        for e in (-1, 1):
            m.cylindre((x + a, y + e * 0.78, R), R, 0.2, "caoutchouc", 16, axe="Y")
            m.cylindre((x + a, y + e * 0.8, R), R * 0.55, 0.22, CAMP, 12, axe="Y")
    for (i, a) in enumerate((-4.4, -3.9, -3.4, -2.9)):
        _gerbe(m, a, 4.2 + 0.1 * (i % 2))
    p.banniere(m, 4.6, f - 0.1, 4.2, 0.5, 1.2)


MONUMENTS = [("CENTRE_DE_CONTROLE", centre_de_controle), ("PALAIS_DES_EXPOSITIONS", palais_des_expositions), ("FERME_MECANISEE", ferme_mecanisee)]
