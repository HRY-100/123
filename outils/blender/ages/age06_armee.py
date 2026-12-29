# Âge VI, Révolution industrielle : l'armée. Le fort moderne (murs bas couverts de terre et d'herbe, casemates, coupoles d'acier),
# la manufacture d'armes et son marteau-pilon, le canon d'acier rayé qui se charge par la culasse, et le fort retranché des
# pillards (rondins, terre, sacs, tôles). Mêmes pièces que age06_batir.py. Façade vers -Y, sur la route.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age04_batir import _coffre
from age04_ville import _tonneau
from age05_armee import NOYER, _toile
from age05_ville import _cadran
from age06_batir import METAL, OR, P, _lampe_a_arc, _lettres, _tas, _tuyau
from age06_ville import (BLANC, BRIQUE, FER, PEINT, PIERRE, _baie, _cheminee_ronde, _cordon, _corniche, _corps, _fenetre, _pignons, _porte,
                         _porte_charretiere, _reverbere, _sheds, _sur)
from commun import cotes

ACIER = METAL
SAC = "torchis"                      # la toile des sacs de terre


# --- Vocabulaire ------------------------------------------------------------------------------------------------

def _arc(m, c, t, z, l, h, mat="ombre", s=0.03, tour=0.12, n=8):
    """Une ouverture en plein cintre et son arc de pierre ; h : du seuil à la clef."""
    R = l * 0.5
    g = [(-R, z)] + [(-R * math.cos(math.pi * i / n), z + h - R + R * math.sin(math.pi * i / n)) for i in range(n + 1)] + [(R, z)]
    m.face([P(c, t + a, b, s) for (a, b) in g], mat, (c[4], c[5], 0))
    if tour:
        for (a, b) in zip(g[1:], g[2:-1]):
            m.barre(P(c, t + a[0], a[1], s), P(c, t + b[0], b[1], s), tour, PIERRE, 4)
        for e in (-1, 1):
            _sur(m, c, t + e * R, z + (h - R) * 0.5, tour * 1.7, h - R, s + tour * 0.8, tour * 1.5, PIERRE)


def _embrasure(m, c, t, z, l=0.8, h=0.5):
    """La bouche d'une casemate, dans son cadre d'acier."""
    _sur(m, c, t, z, l + 0.5, h + 0.44, 0.07, 0.12, PIERRE)
    _sur(m, c, t, z, l, h, 0.09, 0.04, "ombre")
    _sur(m, c, t, z + h * 0.5 + 0.05, l + 0.16, 0.12, 0.16, 0.1, METAL)


def _tube(m, x, y, z, L=2.6, R=0.12, a=0.0, cap=0.0):
    """Tube d'acier : lisse, fretté, plus épais à la culasse, que ferme une vis de cuivre. x, y, z : ses tourillons."""
    d = (math.sin(cap) * math.cos(a), -math.cos(cap) * math.cos(a), math.sin(a))
    Q = lambda t: (x + d[0] * t, y + d[1] * t, z + d[2] * t)
    g, b = -L * 0.3, L * 0.7
    m.barre(Q(g), Q(g + L * 0.2), R * 1.12, ACIER, 14)
    m.barre(Q(g + L * 0.2), Q(g + L * 0.42), R * 0.98, ACIER, 14, R * 0.94)
    m.barre(Q(g + L * 0.42), Q(b), R * 0.8, ACIER, 14, R * 0.56)
    m.barre(Q(b - 0.05), Q(b), R * 0.66, ACIER, 14)
    m.barre(Q(b), Q(b + 0.012), R * 0.44, "ombre", 12)
    for t in (g + L * 0.2, g + L * 0.31, g + L * 0.42):
        m.barre(Q(t - 0.02), Q(t + 0.02), R * 1.16 if t < g + L * 0.25 else R * 1.03, FER, 14)
    m.barre(Q(g - 0.03), Q(g), R * 1.0, "cuivre", 14)
    m.barre(Q(g - 0.11), Q(g - 0.03), R * 0.62, FER, 10)
    q = (math.cos(cap), math.sin(cap), 0.0)
    m.barre(Q(g - 0.08), tuple(Q(g - 0.08)[i] + (q[i] * R * 1.5 if i < 2 else -R * 0.5) for i in range(3)), R * 0.16, FER, 6)
    o = Q(0.0)
    m.barre((o[0] - q[0] * R * 1.7, o[1] - q[1] * R * 1.7, o[2]), (o[0] + q[0] * R * 1.7, o[1] + q[1] * R * 1.7, o[2]), R * 0.42, ACIER, 9)


def _canon_de_rempart(m, x, y, z, cap=0.0):
    """Une pièce d'acier sur son affût de fer, derrière le parapet, tournée vers cap (0 : la façade)."""
    c, s = math.cos(cap), math.sin(cap)
    Q = lambda u, v, h: (x + u * c - v * s, y + u * s + v * c, z + h)
    m.cylindre((x, y, z + 0.05), 0.82, 0.1, PIERRE, 16)
    for e in (-1, 1):
        m.loft([[Q(e * k, a, b) for (a, b) in ((-0.5, 0.12), (0.95, 0.12), (0.95, 0.22), (0.2, 0.86), (-0.12, 0.86))] for k in (0.18, 0.23)], PEINT)
        m.barre(Q(e * 0.26, -0.4, 0.16), Q(e * 0.26, 0.85, 0.16), 0.045, FER, 5)
    for v in (-0.3, 0.45):
        m.barre(Q(-0.2, v, 0.3), Q(0.2, v, 0.3), 0.04, FER, 5)
    _tube(m, *Q(0, 0.04, 0.88), 2.3, 0.115, 0.05, cap)


def _obus(m, x, y, z, n=4, rangs=2, cap=0.0):
    """Des obus debout, la ceinture de cuivre au pied."""
    c, s = math.cos(cap), math.sin(cap)
    for i in range(n):
        for j in range(rangs):
            (u, v) = ((i - (n - 1) * 0.5) * 0.2, (j - (rangs - 1) * 0.5) * 0.2)
            q = (x + u * c - v * s, y + u * s + v * c, z)
            m.revolution([(0.075, 0.0), (0.08, 0.04), (0.08, 0.24), (0.05, 0.36), (0.0, 0.43)], q, ACIER, 8)
            m.cylindre((q[0], q[1], z + 0.07), 0.086, 0.035, "cuivre", 8)


def _fusils(m, x, y, n=4, R=0.34, z=0.05):
    """Fusils debout en faisceau, baïonnette au canon."""
    for i in range(n):
        a = 2 * math.pi * i / n + 0.4
        b = (x + R * math.cos(a), y + R * math.sin(a))
        h = (x - 0.03 * math.cos(a), y - 0.03 * math.sin(a))
        Q = lambda t: (b[0] + (h[0] - b[0]) * t, b[1] + (h[1] - b[1]) * t, z + 1.3 * t)
        m.barre(Q(0.0), Q(0.28), 0.045, NOYER, 5, 0.028)
        m.barre(Q(0.28), Q(0.82), 0.024, NOYER, 5)
        m.barre(Q(0.26), Q(1.0), 0.016, ACIER, 6)
        m.barre(Q(1.0), Q(1.33), 0.011, "zinc", 4, 0.003)


def _ratelier(m, x, y, L=2.2, n=9, z=0.05):
    """Fusils rangés contre une barre, le long de X."""
    for s in (-1, 1):
        m.barre((x + s * L * 0.5, y + 0.12, z), (x + s * L * 0.5, y + 0.12, z + 1.15), 0.045, NOYER, 6)
    for (h, e) in ((0.16, 0.0), (0.95, 0.12)):
        m.barre((x - L * 0.5 - 0.06, y + e, z + h), (x + L * 0.5 + 0.06, y + e, z + h), 0.04, NOYER, 5)
    for i in range(n):
        t = x - L * 0.5 + L * (i + 0.5) / n
        m.barre((t, y - 0.2, z), (t, y - 0.1, z + 0.4), 0.05, NOYER, 5, 0.03)
        m.barre((t, y - 0.1, z + 0.4), (t, y + 0.05, z + 1.02), 0.026, NOYER, 5)
        m.barre((t, y - 0.11, z + 0.38), (t, y + 0.09, z + 1.28), 0.017, ACIER, 6)


def _affut(m, x, y, z, cap, peint=PEINT, tube=0.06):
    """Un canon de campagne entier, posé là. cap : où il regarde (0 : la façade)."""
    c, s = math.cos(cap), math.sin(cap)
    Q = lambda u, v, h: (x + u * c - v * s, y + u * s + v * c, z + h)
    for e in (-1, 1):
        m.loft([[Q(e * k, a, b) for (a, b) in ((-0.4, 0.6), (0.3, 0.5), (2.0, 0.03), (2.05, 0.17), (0.4, 0.86), (-0.3, 0.96))] for k in (0.15, 0.2)], peint)
        _roue_d_affut(m, *Q(e * 0.7, -0.1, 0.68), cap)
    m.barre(Q(-0.86, -0.1, 0.68), Q(0.86, -0.1, 0.68), 0.05, FER, 8)
    m.boite(Q(0, 1.95, 0.12), (0.42, 0.22, 0.14), FER, 0.02, cap)
    _tube(m, *Q(0, -0.12, 0.98), 2.55, 0.115, tube, cap)


def _roue_d_affut(m, x, y, z, cap=0.0, R=0.68, rais=12):
    """Roue haute et légère : douze rais minces, bandage d'acier, moyeu de fer. L'axe suit X quand cap vaut 0."""
    c, s = math.cos(cap), math.sin(cap)
    Q = lambda u, a, q: (x + u * c - q * math.cos(a) * s, y + u * s + q * math.cos(a) * c, z + q * math.sin(a))
    for (u, v, k) in ((-0.15, -0.05, 0.07), (-0.06, 0.06, 0.115), (0.05, 0.15, 0.07)):
        m.barre(Q(u, 0, 0), Q(v, 0, 0), k, FER, 10)
    for k in range(rais):
        a = 2 * math.pi * k / rais
        m.barre(Q(0, a, 0.09), Q(0, a, R - 0.07), 0.028, "bois_taille", 5, 0.021)
    n = 28
    J = lambda q, u: [Q(u, 2 * math.pi * i / n, q) for i in range(n)]
    m.loft([J(R - 0.1, -0.036), J(R - 0.02, -0.036), J(R - 0.02, 0.036), J(R - 0.1, 0.036), J(R - 0.1, -0.036)], "bois_taille", False, False)
    m.loft([J(R - 0.025, -0.042), J(R, -0.042), J(R, 0.042), J(R - 0.025, 0.042), J(R - 0.025, -0.042)], FER, False, False)


# --- La manufacture d'armes ---------------------------------------------------------------------------------------

def _marteau_pilon(m, x, y, h=4.4):
    """Le marteau à vapeur : deux jambages d'acier en arche, le cylindre au-dessus, la masse, l'enclume et le lingot rouge."""
    for s in (-1, 1):
        m.loft([[(x + s * a, y - b, z), (x + s * (a + w), y - b, z), (x + s * (a + w), y + b, z), (x + s * a, y + b, z)]
                for (a, w, b, z) in ((0.95, 0.55, 0.42, 0.05), (0.85, 0.3, 0.3, 1.2), (0.55, 0.3, 0.26, h * 0.62), (0.22, 0.36, 0.26, h * 0.72))], METAL)
    m.boite((x, y, h * 0.73), (1.15, 0.62, 0.24), METAL, 0.03)
    m.revolution([(0.34, 0.0), (0.34, 0.12), (0.27, 0.14), (0.27, 1.05), (0.34, 1.07), (0.34, 1.16), (0.12, 1.22), (0.12, 1.4), (0.0, 1.42)], (x, y, h * 0.75), METAL, 14)
    m.barre((x, y, 1.7), (x, y, h * 0.74), 0.07, "zinc", 8)
    m.boite((x, y, 1.62), (0.62, 0.42, 0.66), FER, 0.03)
    m.boite((x, y, 0.42), (0.95, 0.75, 0.75), FER, 0.04)
    m.barre((x - 0.55, y, 0.92), (x + 0.6, y, 0.92), 0.13, "braise", 9)
    _tuyau(m, [(x + 0.3, y, h * 0.75 + 0.6), (x + 0.8, y, h * 0.75 + 0.6), (x + 0.8, y + 0.9, h * 0.75 + 0.6)], 0.06, "cuivre")


def _butte_de_tir(m, x, y, l=2.6):
    """La butte où l'on éprouve les fusils : la terre, les rondins et deux cibles."""
    m.loft([[(x - l * 0.5, a, b) for (a, b) in ((y - 0.75, 0.0), (y + 0.8, 0.0), (y + 0.8, 1.9), (y + 0.35, 1.95))],
            [(x + l * 0.5, a, b) for (a, b) in ((y - 0.75, 0.0), (y + 0.8, 0.0), (y + 0.8, 1.9), (y + 0.35, 1.95))]], "labour")
    for s in (-1, 1):
        for i in range(6):
            m.barre((x + s * l * 0.5, y - 0.6 + 0.28 * i, 0.0), (x + s * l * 0.5, y - 0.6 + 0.28 * i, 0.5 + 0.3 * i), 0.13, "bois_brut", 6)
        q = (x + s * 0.65, y - 0.62, 1.15)
        for (R, mat, e) in ((0.42, "lin", 0.0), (0.28, FER, 0.012), (0.18, "lin", 0.024), (0.08, "enduit_rouge", 0.036)):
            m.cylindre((q[0], q[1] - e, q[2]), R, 0.03, mat, 16, axe="Y")
        for e in (-0.3, 0.3):
            m.barre((q[0] + e, y - 0.5, 0.0), (q[0] + e, y - 0.58, 1.5), 0.035, "bois_taille", 5)


def manufacture_armes(m, d, r):
    """Le long corps de brique sur la rue, sa porte entre deux tours, l'horloge et l'enseigne ; derrière, les ateliers en dents de
    scie, la forge ouverte où bat le marteau-pilon ; dans la cour, les canons prêts, les fusils en caisses, la butte de tir."""
    p.sol(m, r, 6.95, 6.95, "sol", irreg=0.02)
    _dallage(m, r, 6.7, 6.7, 1.4)
    W, D, z = 13.88, 4.0, 6.7
    y = -6.88 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    _corps(m, 0, y, W, D, 0.0, z)
    m.boite((0, y, 0.28), (W, D + 0.12, 0.56), PIERRE, 0.03)
    C = cotes(0, y, W, D)
    # Les travées : grandes baies d'atelier, et le magasin d'armes au-dessus.
    T = (-6.0, -4.35, -2.7, 2.7, 4.35, 6.0)
    for (i, t) in enumerate(T):
        _baie(m, C[0], t, 1.2, 3.0)
        for e in (-0.31, 0.31):
            _fenetre(m, C[0], t + e, 3.95, 0.5, 1.5, 2 * i + int(e > 0), False, METAL)
        _sur(m, C[0], t, 5.82, 1.35, 0.2, 0.09, 0.11, PIERRE)
    for t in (-6.82, -5.18, -3.52, 3.52, 5.18, 6.82):
        _sur(m, C[0], t, z * 0.5, 0.3, z, 0.13, 0.15, BRIQUE)
        _sur(m, C[0], t, z - 0.28, 0.42, 0.18, 0.19, 0.2, PIERRE)
        _sur(m, C[0], t, 3.42, 0.42, 0.2, 0.19, 0.2, PIERRE)
    for i in range(7):
        t = -5.7 + 1.9 * i
        _fenetre(m, C[1], t, 3.95, 0.8, 1.5, 3 * i + 1, False, METAL)
        if i not in (1, 5):
            _baie(m, C[1], t, 1.3, 2.8)
        else:
            _porte_charretiere(m, C[1], t, 1.5, 2.4, METAL)
    _cordon(m, 0, y, W - 0.14, D, 3.45, 0.06, 0.16)
    _corniche(m, 0, y, W - 0.24, D, z + 0.08, 26, 0.2)
    ht = 1.5
    p.toit(m, 0, y, W - 0.5, D, z + 0.1, ht, "zinc", 0.16, 0.12, "X")
    _pignons(m, 0, y, W, D, z, ht)
    for x in (-4.4, 4.4):                                                               # l'air et la fumée des ateliers
        m.boite((x, y, z + ht + 0.2), (2.6, 0.7, 0.5), FER)
        for i in range(6):
            for s in (-1, 1):
                m.boite((x - 1.05 + 0.42 * i, y + s * 0.36, z + ht + 0.2), (0.28, 0.05, 0.34), "ombre")
        p.toit(m, x, y, 2.6, 0.7, z + ht + 0.45, 0.28, "zinc", 0.12, 0.06, "X")
    # La porte, entre ses deux tours, sous l'horloge.
    A = (0.0, f - 0.34, 3.0, "X", 0.0, -1.0)
    m.boite((0, f + 0.5, 4.1), (3.0, 1.7, 8.2), BRIQUE)
    _sur(m, A, 0.0, 0.35, 3.0, 0.7, 0.05, 0.07, PIERRE)
    for s in (-1, 1):
        q = s * 1.62
        m.boite((q, f + 0.35, 4.4), (0.86, 1.62, 8.8), BRIQUE)
        for (h, k, e) in ((0.3, 0.07, 0.6), (3.45, 0.06, 0.18), (6.78, 0.08, 0.2), (8.8, 0.12, 0.2)):
            m.boite((q, f + 0.35, h), (0.86 + 2 * k, 1.62 + 2 * k, e), PIERRE, 0.02)
        p.toit(m, q, f + 0.35, 0.8, 1.56, 8.88, 0.75, "zinc", 0.1, 0.06, "Y", 0.35)          # le petit toit des tours, et son épi
        m.barre((q, f + 0.35, 9.5), (q, f + 0.35, 10.2), 0.03, FER, 5, 0.01)
        K = (q, f - 0.46, 0.86, "X", 0.0, -1.0)
        for h in (1.5, 4.3, 7.4):
            _sur(m, K, 0.0, h, 0.2, 1.1, 0.03, 0.04, "ombre")
            for e in (-1, 1):
                _sur(m, K, e * 0.16, h, 0.12, 1.3, 0.05, 0.06, PIERRE)
        p.banniere(m, q, f - 0.54, 5.95, 0.52, 1.5)
        _lampe_a_arc(m, K, 0.0, 2.95, 0.7)
    _arc(m, A, 0.0, 0.0, 2.1, 3.2, "ombre", 0.02, 0.15, 10)
    for s in (-1, 1):                                                                    # les vantaux ouverts, bardés de fer
        _sur(m, A, s * 0.86, 1.25, 0.3, 2.4, 0.1, 0.08, PEINT)
        for q in (0.4, 1.3, 2.1):
            _sur(m, A, s * 0.86, q, 0.3, 0.09, 0.13, 0.03, FER)
    _sur(m, A, 0.0, 3.95, 2.3, 0.62, 0.09, 0.09, PEINT)
    _lettres(m, A, 0.0, 3.95, 7, 0.2, 0.34, 0.13, OR, 0.28, 9)
    _cadran(m, A, 0.0, 5.35, 0.62)
    _sur(m, A, 0.0, 6.78, 2.3, 0.2, 0.1, 0.12, PIERRE)
    for s in (-1, 1):                                                                    # deux fusils croisés, l'emblème
        m.barre(P(A, -s * 0.62, 7.05, 0.09), P(A, s * 0.62, 8.0, 0.09), 0.045, OR, 6, 0.022)
        m.barre(P(A, -s * 0.72, 6.98, 0.09), P(A, -s * 0.4, 7.22, 0.09), 0.07, OR, 6, 0.045)
    m.sphere(P(A, 0.0, 7.5, 0.1), 0.17, OR, 10, 7)
    m.boite((0, f + 0.5, 8.24), (3.0, 1.8, 0.16), PIERRE, 0.02)
    m.barre((0, f + 0.5, 8.3), (0, f + 0.5, 11.9), 0.045, FER, 6, 0.03)
    for s in (1, -1):
        m.face([(0, f + 0.5 - 0.01 * s, 11.8), (1.75, f + 0.5 - 0.01 * s, 11.55), (1.6, f + 0.5 - 0.01 * s, 11.15), (1.75, f + 0.5 - 0.01 * s, 10.7), (0, f + 0.5 - 0.01 * s, 10.8)], "camp", (0, -s, 0))
    # Les ateliers des canons et des culasses.
    sw, sd = 8.4, 5.2
    sx, sy = -6.94 + sw * 0.5, g + sd * 0.5
    _corps(m, sx, sy, sw, sd, 0.0, 3.4)
    S = cotes(sx, sy, sw, sd)
    for i in range(4):
        t = -3.1 + 2.05 * i
        _baie(m, S[1], t, 1.5, 2.6) if i != 1 else _porte_charretiere(m, S[1], t, 1.7, 2.4, METAL)
    _sheds(m, sx, sy, sw, sd, 3.4, 5, 1.5)
    for (x, h, R) in ((-5.9, 12.2, 0.56), (-2.9, 10.6, 0.48)):
        _cheminee_ronde(m, x, 3.75 if h > 11 else 3.65, h, R, 2.2)
    # La forge, ouverte sur la cour : le marteau-pilon, le four, les lingots.
    fx, fy, fw, fd = 4.35, -0.55, 5.1, 4.2
    for a in (-1, 0, 1):
        for b in (-1, 1):
            m.barre((fx + a * fw * 0.48, fy + b * fd * 0.48, 0.05), (fx + a * fw * 0.48, fy + b * fd * 0.48, 5.2), 0.09, METAL, 7)
            m.boite((fx + a * fw * 0.48, fy + b * fd * 0.48, 0.2), (0.42, 0.42, 0.4), PIERRE, 0.02)
    for b in (-1, 1):
        m.boite((fx, fy + b * fd * 0.48, 5.2), (fw, 0.14, 0.22), METAL)
    for a in (-1, 0, 1):
        x = fx + a * fw * 0.48
        m.barre((x, fy - fd * 0.48, 5.2), (x, fy, 6.3), 0.06, METAL, 5)
        m.barre((x, fy + fd * 0.48, 5.2), (x, fy, 6.3), 0.06, METAL, 5)
        m.barre((x, fy - fd * 0.48, 5.2), (x, fy + fd * 0.48, 5.2), 0.045, METAL, 5)
        m.barre((x, fy, 5.2), (x, fy, 6.3), 0.04, METAL, 5)
    p.toit(m, fx, fy, fw - 0.24, fd, 5.3, 1.1, "zinc", 0.2, 0.08, "X")
    _marteau_pilon(m, fx + 0.2, fy + 0.15)
    m.boite((fx - 1.75, fy - 0.9, 0.95), (1.25, 1.35, 1.9), BRIQUE)
    m.boite((fx - 1.75, fy - 0.9, 1.94), (1.4, 1.5, 0.12), PIERRE, 0.02)
    m.boite((fx - 1.75, fy - 0.2, 0.85), (0.62, 0.08, 0.6), "braise")
    m.barre((fx - 1.75, fy - 1.1, 2.0), (fx - 1.75, fy - 1.1, 6.9), 0.16, METAL, 9)
    m.cylindre((fx - 1.75, fy - 1.1, 6.98), 0.24, 0.1, FER, 9)
    for (i, (a, b)) in enumerate(((1.8, 1.1), (1.8, 0.75), (1.8, 0.93))):               # les lingots
        m.boite((fx + a, fy - b, 0.2 + (0.24 if i == 2 else 0.0)), (0.95, 0.24, 0.22), "braise" if i == 2 else FER, 0.03)
    # La cour : deux canons finis, leurs tubes, les caisses de fusils, les obus, la butte.
    _affut(m, 2.0, 3.75, 0.05, 0.0)
    _affut(m, 3.95, 3.75, 0.05, 0.0)
    for (i, h) in ((0, 0.16), (1, 0.16), (2, 0.16), (0.5, 0.38), (1.5, 0.38)):           # les tubes forés, en pile
        m.barre((-6.4, 4.95 + 0.26 * i, h), (-3.9, 4.95 + 0.26 * i, h), 0.13, ACIER, 10, 0.085)
    _butte_de_tir(m, 5.45, 5.95, 2.7)
    _ratelier(m, -0.55, 3.25, 2.4, 10)
    for (a, b, q) in ((-2.9, 5.9, 0.05), (-1.8, 6.05, -0.04), (-0.7, 5.95, 0.02)):
        _coffre(m, a, b, q)
    _coffre(m, -2.35, 5.98, 0.0, z=0.55)
    _obus(m, 0.75, 5.7, 0.05, 6, 4)
    _tas(m, r, 6.15, 2.6, 0.7, 0.75, "charbon", 26)


# --- Le fort moderne ----------------------------------------------------------------------------------------------

def _enceinte():
    """Le tracé des murs, le dehors à droite, coins coupés : depuis l'angle avant droit, l'est, le nord, l'ouest."""
    return [(10.9, -6.9), (10.9, 7.1), (7.1, 10.85), (-7.1, 10.85), (-10.9, 7.1), (-10.9, -6.9)]


def _en_retrait(T, e):
    """Les points du tracé ramenés vers la cour de e mètres : chaque sommet, au croisement des deux côtés décalés."""
    def droite(a, b):
        L = math.dist(a, b)
        n = (-(b[1] - a[1]) / L, (b[0] - a[0]) / L)                                       # vers la gauche : la cour
        return ((a[0] + n[0] * e, a[1] + n[1] * e), ((b[0] - a[0]) / L, (b[1] - a[1]) / L))
    S = [droite(a, b) for (a, b) in zip(T, T[1:])]
    out = [S[0][0]]
    for ((p0, u), (p1, v)) in zip(S, S[1:]):
        k = u[0] * v[1] - u[1] * v[0]
        t = ((p1[0] - p0[0]) * v[1] - (p1[1] - p0[1]) * v[0]) / k
        out.append((p0[0] + u[0] * t, p0[1] + u[1] * t))
    (q, u) = S[-1]
    L = math.dist(T[-2], T[-1])
    out.append((q[0] + u[0] * L, q[1] + u[1] * L))
    return out


def _bande(m, T, e0, z0, e1, z1, mat, haut=0.3):
    """Une bande continue le long de l'enceinte, du retrait e0 (hauteur z0) au retrait e1 (hauteur z1)."""
    (A, B) = (_en_retrait(T, e0), _en_retrait(T, e1))
    for i in range(len(T) - 1):
        L = math.dist(T[i], T[i + 1])
        n = ((T[i + 1][1] - T[i][1]) / L, -(T[i + 1][0] - T[i][0]) / L)
        m.face([(*A[i], z0), (*A[i + 1], z0), (*B[i + 1], z1), (*B[i], z1)], mat, (n[0], n[1], haut))


def _coupole(m, x, y, z, cap, R=1.05):
    """Tourelle cuirassée : l'avant-cuirasse de béton de pierre, la calotte d'acier, deux tubes courts."""
    m.revolution([(R * 1.75, 0.0), (R * 1.6, 0.28), (R * 1.18, 0.46), (R * 1.12, 0.3)], (x, y, z), PIERRE, 20)
    m.revolution([(R, 0.2), (R, 0.7), (R * 0.93, 0.95), (R * 0.68, 1.2), (R * 0.34, 1.33), (0.0, 1.37)], (x, y, z), ACIER, 22)
    for h in (0.52, 0.72):
        m.cylindre((x, y, z + h), R + 0.03, 0.06, FER, 22)
    for k in range(14):
        a = 2 * math.pi * k / 14
        m.boule((x + R * 0.86 * math.cos(a), y + R * 0.86 * math.sin(a), z + 1.03), 0.04, FER, 0)
    (c, s) = (math.cos(cap), math.sin(cap))
    for e in (-0.32, 0.32):
        q = lambda u, h: (x + e * c + u * s, y + e * s - u * c, z + h)
        m.barre(q(0.75, 0.86), q(1.02, 0.9), 0.17, FER, 10)
        m.barre(q(0.9, 0.88), q(2.05, 1.0), 0.1, ACIER, 10, 0.075)
        m.barre(q(2.05, 1.0), q(2.07, 1.0), 0.055, "ombre", 8)
    m.cylindre((x - 0.25 * s, y + 0.25 * c, z + 1.36), 0.2, 0.12, FER, 10)


def _traverse(m, a, b, l, h, z):
    """Un masque de terre et d'herbe entre deux pièces : il arrête les éclats. a, b : ses deux bouts."""
    L = math.dist(a, b)
    (u, n) = (((b[0] - a[0]) / L, (b[1] - a[1]) / L), (-(b[1] - a[1]) / L, (b[0] - a[0]) / L))
    Q = lambda t, e, w: (a[0] + u[0] * t + n[0] * e, a[1] + u[1] * t + n[1] * e, w)
    m.loft([[Q(t, -l * 0.5 * k, z), Q(t, l * 0.5 * k, z), Q(t, l * 0.24 * k, z + h * k), Q(t, -l * 0.24 * k, z + h * k)] for (t, k) in ((0.0, 0.62), (0.3, 1.0), (L - 0.12, 1.0))], "herbe")
    m.loft([[Q(t, -l * 0.5, z), Q(t, l * 0.5, z), Q(t, l * 0.24, z + h + 0.05), Q(t, -l * 0.24, z + h + 0.05)] for t in (L - 0.14, L)], PIERRE)
    c = (*Q(L, 0.0, 0.0)[:2], l, "X", u[0], u[1])
    m.boite(Q(L + 0.02, 0.0, z + h * 0.42), (0.06, 0.62, h * 0.78), PEINT, 0.0, math.atan2(u[1], u[0]))
    return c


def _fort_a_demi(m, r, h):
    """En chantier, ou quand les obus l'ont ouvert : le pied des murs, les casemates sans leur terre, la porte sans son étage."""
    T = _enceinte()
    (E, F) = (_en_retrait(T, 0.0), _en_retrait(T, 0.55))
    for i in range(len(T) - 1):
        (a, b, c, e) = (E[i], E[i + 1], F[i + 1], F[i])
        n = max(2, int(math.dist(a, b) / 2.3))
        for k in range(n):                                                               # brèches et pans inégaux
            (t0, t1) = (k / n, (k + 1) / n)
            hh = h * (0.42 + 0.3 * r.random())
            q = lambda u, v, t: (u[0] + (v[0] - u[0]) * t, u[1] + (v[1] - u[1]) * t)
            m.loft([[(*q(a, b, t0), w), (*q(a, b, t1), w), (*q(e, c, t1), w), (*q(e, c, t0), w)] for w in (-0.2, hh)], PIERRE)
        for k in range(n + 1):
            t = k / n
            (x, y) = (F[i][0] + (F[i + 1][0] - F[i][0]) * t, F[i][1] + (F[i + 1][1] - F[i][1]) * t)
            m.barre((x * 0.97, y * 0.97, 0.0), (x * 0.97, y * 0.97, h + 0.9), 0.055, "bois_taille", 5)
        (x0, y0, x1, y1) = (F[i][0] * 0.965, F[i][1] * 0.965, F[i + 1][0] * 0.965, F[i + 1][1] * 0.965)
        m.loft([[(x0, y0, w), (x1, y1, w), (x1 * 0.94, y1 * 0.94, w), (x0 * 0.94, y0 * 0.94, w)] for w in (h * 0.72, h * 0.72 + 0.06)], "bois_taille")
    for (x0, x1, y0, y1) in ((-6.4, 6.4, 6.1, 6.6), (6.1, 6.6, -5.4, 6.4), (-6.6, -6.1, -5.4, 6.4)):   # les piles des casemates
        long = max(x1 - x0, y1 - y0)
        n = int(long / 2.1)
        for k in range(n + 1):
            (x, y) = ((x0 + (x1 - x0) * k / n, (y0 + y1) * 0.5) if x1 - x0 > 1 else ((x0 + x1) * 0.5, y0 + (y1 - y0) * k / n))
            m.boite((x, y, 1.25), (0.5, 0.5, 2.5), PIERRE, 0.03)
        for w in (2.6,):
            m.boite(((x0 + x1) * 0.5, (y0 + y1) * 0.5, w), (x1 - x0, y1 - y0, 0.22), "bois_taille", 0.02)
    f = -10.9
    m.boite((0, f + 2.0, 0.3), (21.7, 3.9, 0.6), PIERRE, 0.03)
    for (x, l, hh) in ((-8.3, 5.2, 2.6), (-3.9, 2.6, 1.7), (3.9, 2.6, 2.1), (8.3, 5.2, 1.5)):
        m.boite((x, f + 0.25, hh * 0.5), (l, 0.5, hh), PIERRE, 0.03)
        m.boite((x, f + 3.7, hh * 0.45), (l, 0.4, hh * 0.9), PIERRE, 0.03)
    for s in (-1, 1):
        m.boite((s * 1.9, f + 1.6, 2.2), (1.1, 3.2, 4.4), PIERRE, 0.04)
        m.barre((s * 2.9, f + 0.6, 0.0), (s * 2.9, f + 0.6, 5.8), 0.06, "bois_taille", 5)
        m.barre((s * 2.9, f + 0.6, 0.3), (0, f + 0.6, 4.6), 0.045, "bois_taille", 4)
        for i in range(12):                                                              # la pierre qui attend, ou qui est tombée
            p.rocher(m, r, (s * r.uniform(3.0, 5.6), r.uniform(-4.5, 5.0), 0.14), r.uniform(0.18, 0.42), PIERRE, detail=False)
    m.boite((0, f + 0.9, 4.5), (6.2, 1.0, 0.08), "bois_taille")
    for s in (-1, 1):                                                                    # les puits des coupoles, cerclés d'acier
        m.revolution([(1.5, 0.0), (1.5, 2.6), (1.15, 2.6), (1.15, 0.0)], (s * 7.4, 7.2, 0.0), PIERRE, 16)
        m.cylindre((s * 7.4, 7.2, 2.64), 1.5, 0.1, METAL, 16)


def fort(m, d, r):
    """Des murs bas à coins coupés, sous la terre et l'herbe où l'obus se perd ; la caserne et la porte sur la route ; les
    casemates autour de la cour, les pièces d'acier entre leurs masques, deux coupoles cuirassées, le mât."""
    p.sol(m, r, 10.95, 10.95, "sol", irreg=0.02)
    _dallage(m, r, 5.9, 5.9, 1.4)
    h = 3.2
    if m.nom.endswith("_OS"):
        _fort_a_demi(m, r, h)
        return
    T = _enceinte()
    for (a, b) in ((1, 1), (-1, 1)):                                                      # les coins coupés : le glacis
        m.loft([[(a * 10.9, b * 7.15, w), (a * 10.9, b * 10.88, w2), (a * 7.15, b * 10.88, w)] for (w, w2) in ((-0.1, -0.1), (0.12, 1.1))], "herbe")
    # L'escarpe, son cordon, la terre par-dessus, la plate-forme des pièces, le mur de la cour.
    _bande(m, T, 0.0, 0.0, 0.06, 0.9, PIERRE)
    _bande(m, T, 0.06, 0.9, 0.12, h, BRIQUE)
    for (e0, z0, e1, z1) in ((0.12, h - 0.12, -0.0, h - 0.06), (-0.0, h - 0.06, -0.0, h + 0.1), (-0.0, h + 0.1, 0.35, h + 0.16)):
        _bande(m, T, e0, z0, e1, z1, PIERRE)
    zp, zt = h + 1.45, h + 0.45                                                          # la crête, la plate-forme
    _bande(m, T, 0.35, h + 0.12, 1.15, zp, "herbe", 0.8)
    _bande(m, T, 1.15, zp, 1.9, zp, "herbe", 9.0)
    (A, B, F) = (_en_retrait(T, 1.9), _en_retrait(T, 2.0), _en_retrait(T, 4.4))
    for i in range(len(T) - 1):
        L = math.dist(T[i], T[i + 1])
        n = (-(T[i + 1][1] - T[i][1]) / L, (T[i + 1][0] - T[i][0]) / L)
        m.face([(*A[i], zp), (*A[i + 1], zp), (*B[i + 1], zt), (*B[i], zt)], PIERRE, (n[0], n[1], 0.05))
        m.face([(*B[i], zt), (*B[i + 1], zt), (*F[i + 1], zt), (*F[i], zt)], "terre_battue", (0, 0, 1))
        m.face([(*F[i], zt), (*F[i + 1], zt), (*F[i + 1], 0.0), (*F[i], 0.0)], PIERRE, (n[0], n[1], 0))
        m.barre((*F[i], zt + 0.02), (*F[i + 1], zt + 0.02), 0.13, PIERRE, 4)
        k = max(2, int(math.dist(F[i], F[i + 1]) / 1.6))                                   # le garde-corps
        for j in range(k + 1):
            q = (F[i][0] + (F[i + 1][0] - F[i][0]) * j / k, F[i][1] + (F[i + 1][1] - F[i][1]) * j / k)
            m.barre((*q, zt), (*q, zt + 0.95), 0.025, FER, 4)
        for w in (0.5, 0.95):
            m.barre((*F[i], zt + w), (*F[i + 1], zt + w), 0.02, FER, 4)
        # Les casemates : portes et fenêtres cintrées sur la cour, embrasures sur le dehors.
        LF = math.dist(F[i], F[i + 1])
        c = ((F[i][0] + F[i + 1][0]) * 0.5, (F[i][1] + F[i + 1][1]) * 0.5)
        _casemates(m, F[i], F[i + 1], n, LF, zt, i)
        nb = max(1, int(L / 3.4))
        for j in range(nb):
            t = (j + 0.5) / nb
            q = (T[i][0] + (T[i + 1][0] - T[i][0]) * t, T[i][1] + (T[i + 1][1] - T[i][1]) * t)
            _embrasure_libre(m, q, (-n[0], -n[1]), 1.95)
        for s in (0.02, 0.98):                                                            # les chaînes de pierre des angles
            q = (T[i][0] + (T[i + 1][0] - T[i][0]) * s, T[i][1] + (T[i + 1][1] - T[i][1]) * s)
            for w in range(6):
                m.boite((q[0] + n[0] * 0.14, q[1] + n[1] * 0.14, 0.95 + 0.4 * w), (0.62 if w % 2 else 0.42, 0.34, 0.34), PIERRE, 0.02, math.atan2(-n[0], n[1]))
    # Les pièces et leurs masques, de part et d'autre et derrière.
    for s in (-1, 1):
        cap = math.pi * 0.5 * s
        for y in (-3.9, 0.3, 4.5):
            _canon_de_rempart(m, s * 8.35, y, zt, cap)
            _creux(m, (s * 9.4, y), (s, 0.0), zp)
        for y in (-1.8, 2.4):
            _traverse(m, (s * 9.5, y), (s * 6.95, y), 1.35, 1.75, zt)
        _obus(m, s * 7.0, 0.3, zt, 4, 2, math.pi * 0.5)
        _canon_de_rempart(m, s * 2.6, 8.3, zt, math.pi)
        _creux(m, (s * 2.6, 9.35), (0.0, 1.0), zp)
        _coupole(m, s * 7.35, 7.35, zt, math.pi + s * math.pi * 0.25 * -1.0)
        _obus(m, s * 1.35, 7.1, zt, 3, 2)
    _traverse(m, (0.0, 9.45), (0.0, 6.9), 1.35, 1.75, zt)
    # La caserne, sur la route : deux niveaux de pierre et de brique, sous sa terre.
    f, D, z = -10.9, 3.95, 5.2
    y = f + D * 0.5
    for s in (-1, 1):
        x, W = s * 6.52, 8.75
        _corps(m, x, y, W, D, 0.0, z, BRIQUE)
        m.boite((x, y, 0.35), (W, D + 0.12, 0.7), PIERRE, 0.03)
        C = cotes(x, y, W, D)
        for i in range(4):
            t = -3.25 + 2.16 * i
            for (k, c) in ((0, C[0]), (1, C[1])):
                _arc(m, c, t, 0.95 if k == 0 else 0.1, 1.05, 1.6 if k == 0 else 2.35, "ombre", 0.03, 0.12)
                if k == 0:                                                                # la grille des meurtrières
                    for e in (-0.33, -0.11, 0.11, 0.33):
                        m.barre(P(c, t + e, 0.98, 0.07), P(c, t + e, 2.36, 0.07), 0.018, FER, 4)
                else:
                    _sur(m, c, t, 0.95, 0.92, 1.7, 0.05, 0.05, PEINT)
                    _sur(m, c, t, 1.86, 0.98, 0.07, 0.08, 0.06, BLANC)
                _fenetre(m, c, t, 3.25, 0.82, 1.25, 3 * i + k + s, k == 0, BLANC)
        for i in range(5):
            t = -4.28 + 2.14 * i
            for (k, c) in ((0, C[0]), (1, C[1])):
                _sur(m, c, t, z * 0.5, 0.34, z, 0.12, 0.14, PIERRE)
        _cordon(m, x, y, W - 0.16, D, 2.85, 0.07, 0.18)
        _corniche(m, x, y, W - 0.24, D, z + 0.06, 16, 0.18)
        m.loft([[(x + a * (W * 0.5 - k), y + b * (D * 0.5 - k * 0.8), w) for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for (k, w) in ((0.12, z + 0.12), (0.55, z + 0.62), (1.15, z + 0.78))], "herbe")
        for e in (-2.4, 0.4, 2.7):                                                        # les cheminées sortent de l'herbe
            m.boite((x + e, y + 0.5, z + 1.15), (0.42, 0.62, 1.0), BRIQUE)
            m.boite((x + e, y + 0.5, z + 1.68), (0.56, 0.76, 0.12), PIERRE, 0.02)
            for q in (-0.15, 0.15):
                m.revolution([(0.1, 0.0), (0.08, 0.3), (0.1, 0.34)], (x + e, y + 0.5 + q, z + 1.72), "argile", 8)
    # La porte : bossages, arc, pont de fer replié sur ses chaînes, le nom et l'horloge ; le mât au-dessus.
    A = (0.0, f - 0.0, 4.3, "X", 0.0, -1.0)
    m.boite((0, y + 0.05, 3.25), (4.3, D, 6.5), PIERRE, 0.04)
    for i in range(9):
        for s in (-1, 1):
            _sur(m, A, s * 1.78, 0.42 + 0.68 * i, 0.72 if i % 2 else 0.52, 0.56, 0.07, 0.08, PIERRE)
    _arc(m, A, 0.0, 0.0, 2.3, 3.35, "ombre", 0.03, 0.17, 10)
    _arc(m, (0.0, f + D + 0.05, 4.3, "X", 0.0, 1.0), 0.0, 0.0, 2.3, 3.35, "ombre", 0.03, 0.15, 10)
    for s in (-1, 1):
        _sur(m, A, s * 0.9, 1.3, 0.38, 2.5, 0.1, 0.08, PEINT)
        for q in (0.45, 1.3, 2.15):
            _sur(m, A, s * 0.9, q, 0.38, 0.1, 0.13, 0.03, FER)
        p.banniere(m, s * 1.78, f - 0.16, 5.75, 0.62, 1.9)
    _sur(m, A, 0.0, 3.95, 2.6, 0.5, 0.09, 0.09, PIERRE)
    _lettres(m, A, 0.0, 3.95, 9, 0.17, 0.3, 0.13, OR, 0.25, 4)
    _cadran(m, A, 0.0, 5.15, 0.5)
    m.boite((0, y, 6.56), (4.6, D + 0.3, 0.2), PIERRE, 0.03)
    for i in range(5):
        m.boite((-1.92 + 0.96 * i, f + 0.02, 6.9), (0.52, 0.34, 0.5), PIERRE, 0.03)
        m.boite((-1.92 + 0.96 * i, f + D + 0.02, 6.9), (0.52, 0.34, 0.5), PIERRE, 0.03)
    m.barre((0, y, 6.6), (0, y, 10.4), 0.06, FER, 7, 0.035)
    m.sphere((0, y, 10.45), 0.09, OR, 8, 6)
    for s in (1, -1):
        m.face([(0, y - 0.01 * s, 10.3), (2.0, y - 0.01 * s, 10.05), (1.85, y - 0.01 * s, 9.6), (2.0, y - 0.01 * s, 9.05), (0, y - 0.01 * s, 9.15)], "camp", (0, -s, 0))
    # La cour : les fusils en faisceaux, le canon attelé, l'eau, les obus, les réverbères.
    for (a, b) in ((-3.4, -3.2), (-2.2, -4.2), (-3.9, -1.4)):
        _fusils(m, a, b)
    _affut(m, 3.0, -2.6, 0.05, -0.5)
    _affut(m, 3.6, 1.4, 0.05, -0.5)
    _obus(m, 4.7, 3.6, 0.05, 5, 3)
    for (a, b) in ((-4.7, 3.2), (-4.1, 3.9), (-4.75, 4.2)):
        _tonneau(m, a, b)
    _coffre(m, -2.6, 4.7, 0.05)
    _coffre(m, -1.5, 4.75, -0.04)
    for s in (-1, 1):
        _reverbere(m, s * 1.9, -5.4, 2.9)
    _rampe(m, 1.6, 5.2, zt)


def _casemates(m, a, b, n, L, zt, k):
    """Le mur de la cour : une arche par casemate, porte ou fenêtre. a, b : ses bouts ; n : vers la cour."""
    axe = "X" if abs(n[1]) > 0.99 else ("Y" if abs(n[0]) > 0.99 else "")
    if not axe:                                                                           # les pans coupés : une seule porte, d'aplomb
        (x, y) = ((a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5)
        m.boite((x + n[0] * 0.02, y + n[1] * 0.02, 1.15), (1.15, 0.1, 2.3), "ombre", 0.0, math.atan2(-n[0], n[1]))
        m.boite((x + n[0] * 0.05, y + n[1] * 0.05, 2.42), (1.6, 0.16, 0.26), PIERRE, 0.02, math.atan2(-n[0], n[1]))
        return
    c = ((a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5, L, axe, n[0], n[1])
    nb = max(2, int(L / 2.05))
    for i in range(nb):
        t = -L * 0.5 + L * (i + 0.5) / nb
        _arc(m, c, t, 0.06, 1.35, 2.75, "ombre", 0.03, 0.13)
        if (i + k) % 2:
            _sur(m, c, t, 0.98, 1.18, 1.85, 0.06, 0.05, PEINT)
            for q in (0.4, 1.5):
                _sur(m, c, t, q, 1.18, 0.08, 0.09, 0.03, FER)
        else:
            commun.vitre_sur_cote(m, c, t, 1.72, 1.2, 1.1, 0.05, "vitre_fenetre", (3 * i + k) % 16)
            _sur(m, c, t, 0.6, 1.24, 1.1, 0.07, 0.06, BRIQUE)
            for q in (-0.2, 0.2):
                _sur(m, c, t + q, 1.7, 0.05, 1.15, 0.08, 0.04, METAL)


def _embrasure_libre(m, q, n, z):
    """Une embrasure dans un mur de n'importe quelle orientation. n : vers le dehors."""
    a = math.atan2(-n[0], n[1])
    for (l, h, s, e, mat) in ((1.15, 0.92, 0.0, 0.16, PIERRE), (0.72, 0.46, 0.03, 0.14, "ombre")):
        m.boite((q[0] + n[0] * (s - 0.06), q[1] + n[1] * (s - 0.06), z), (l, e, h), mat, 0.02 if mat == PIERRE else 0.0, a)
    m.boite((q[0] + n[0] * 0.0, q[1] + n[1] * 0.0, z + 0.3), (0.9, 0.18, 0.1), METAL, 0.0, a)


def _creux(m, q, n, z):
    """La genouillère d'une pièce : une dalle au sommet du parapet, là où passe le tube."""
    a = math.atan2(-n[0], n[1])
    m.boite((q[0], q[1], z + 0.02), (0.95, 1.5, 0.1), PIERRE, 0.03, a)
    for s in (-1, 1):
        t = (math.cos(a) * s * 0.62, math.sin(a) * s * 0.62)
        for k in (-0.5, 0.0, 0.5):
            m.boite((q[0] + t[0] - n[0] * k, q[1] + t[1] - n[1] * k, z + 0.15), (0.27, 0.48, 0.19), SAC, 0.065, a)
        m.boite((q[0] + t[0], q[1] + t[1], z + 0.32), (0.27, 0.48, 0.19), SAC, 0.065, a)


def _rampe(m, l, y, zt):
    """L'escalier de pierre qui monte aux pièces du fond, contre le mur."""
    n = 11
    for i in range(n):
        w = zt * (i + 1) / n
        m.boite((-1.75 + 0.32 * i, y + 0.72, w * 0.5), (0.34, 1.0, w), PIERRE)


# --- Le canon d'acier -----------------------------------------------------------------------------------------------

def canon(m, d, r):
    """L'affût de tôle peinte, sans son tube ni ses roues : deux flasques rivetées, le siège, le frein, l'écouvillon. L'avant
    vers -Y ; l'essieu en (0 ; -0,1 ; 0,68), comme celui de l'Âge V."""
    for s in (-1, 1):
        m.loft([[(s * q, a, b) for (a, b) in ((-0.5, 0.62), (0.3, 0.52), (1.85, 0.03), (2.08, 0.03), (2.1, 0.18), (0.95, 0.66), (0.3, 0.9), (-0.28, 1.06), (-0.5, 0.98))] for q in (0.16, 0.215)], PEINT)
        for (a, z, q) in ((-0.42, 0.86, 0.0), (0.2, 0.8, -0.25), (0.9, 0.55, -0.35), (1.5, 0.32, -0.35)):   # les rivets
            for e in (-0.12, 0.0, 0.12):
                m.boule((s * 0.222, a + e, z + q * e), 0.018, FER, 0)
        m.loft([[(s * q, a, b) for (a, b) in ((-0.3, 1.0), (0.1, 0.96), (0.06, 1.05), (-0.22, 1.1))] for q in (0.15, 0.235)], FER)
        m.barre((s * 0.23, 1.62, 0.26), (s * 0.4, 1.62, 0.26), 0.022, FER, 6)
        m.barre((s * 0.4, 1.5, 0.26), (s * 0.4, 1.74, 0.26), 0.022, FER, 6)
        m.barre((s * 0.22, 0.35, 0.6), (s * 0.62, -0.02, 0.74), 0.024, FER, 5)
        m.boite((s * 0.5, -0.3, 0.92), (0.3, 0.24, 0.05), "bois_taille", 0.02)                # les deux sièges, sur l'essieu
        m.barre((s * 0.5, -0.2, 0.7), (s * 0.5, -0.3, 0.9), 0.018, FER, 5)
    for (a, z) in ((-0.42, 0.78), (0.55, 0.62), (1.35, 0.3)):
        m.boite((0, a, z), (0.33, 0.07, 0.2), FER, 0.01)
    m.boite((0, 1.98, 0.1), (0.46, 0.3, 0.16), FER, 0.03)                                     # la bêche et l'anneau d'attelage
    m.loft([[(q, 2.02, 0.1), (q, 2.24, -0.02), (q, 2.24, 0.03), (q, 2.05, 0.18)] for q in (-0.2, 0.2)], FER)
    m.barre((0, 2.1, 0.16), (0, 2.28, 0.18), 0.04, FER, 6)
    m.barre((-0.86, -0.1, 0.68), (0.86, -0.1, 0.68), 0.05, FER, 9)
    m.boite((0, 0.46, 0.84), (0.26, 0.4, 0.09), PEINT, 0.02)                                  # la vis de pointage et son volant
    m.barre((0, 0.5, 0.6), (0, 0.5, 0.95), 0.03, "cuivre", 7)
    m.revolution([(0.1, -0.012), (0.12, 0.0), (0.1, 0.012), (0.085, 0.0)], (0.27, 0.42, 0.74), "cuivre", 12, "X")
    m.barre((0.2, 0.42, 0.74), (0.28, 0.42, 0.74), 0.015, FER, 5)
    m.barre((-0.26, -0.35, 0.6), (-0.26, 1.6, 0.28), 0.02, "bois_taille", 5)                 # l'écouvillon, au flanc
    m.barre((-0.26, -0.58, 0.64), (-0.26, -0.35, 0.6), 0.055, "lin", 8)
    m.boite((0, 1.12, 0.6), (0.34, 0.4, 0.2), "bois_taille", 0.02)                            # le coffret des fusées


def canon_tube(m, d, r):
    """Le tube d'acier rayé. L'origine est à ses tourillons ; la bouche vers -Y, un peu relevée."""
    _tube(m, 0.0, 0.0, 0.0, 2.85, 0.125, 0.06)


def canon_roue(m, d, r):
    """Roue haute à douze rais, bandage d'acier. Axe X, l'origine au moyeu."""
    _roue_d_affut(m, 0, 0, 0)


# --- Le fort retranché des pillards ---------------------------------------------------------------------------------

def _sac(m, x, y, z, a=0.0, k=1.0):
    m.boite((x, y, z), (0.5 * k, 0.29, 0.18), SAC, 0.065, a)


def _sacs(m, r, x0, x1, y, z, rangs=3, creneau=None):
    """Un parapet de sacs de terre le long de X ; creneau : le milieu d'une meurtrière."""
    for k in range(rangs):
        t = x0 + 0.24 + (0.24 if k % 2 else 0.0)
        while t < x1 - 0.1:
            if creneau is None or k not in (1, 2) or abs(t - creneau) > 0.3:
                _sac(m, t, y + r.uniform(-0.03, 0.03), z + 0.09 + 0.165 * k, r.uniform(-0.1, 0.1), min(1.0, (x1 + 0.02 - t) / 0.25))
            t += 0.48


def _rondins(m, x0, x1, y0, y1, z0, z1, pas=0.22):
    """Un mur de rondins debout, de (x0, y0) à (x1, y1)."""
    L = math.dist((x0, y0), (x1, y1))
    n = max(2, round(L / pas))
    for i in range(n):
        t = (i + 0.5) / n
        (x, y) = (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t)
        m.barre((x, y, z0), (x, y, z1 + 0.05 * ((i * 7) % 3 - 1)), L / n * 0.53, "bois_brut", 6)


def fort_mur(m, d, r):
    """Deux mètres de retranchement, le long de X : le talus de terre devant (-Y), les rondins, les sacs, l'abri de tôle derrière."""
    m.loft([[(q, -1.4, -1.0), (q, -1.38, 0.0), (q, -0.35, 2.0), (q, 0.1, 2.0), (q, 0.1, -1.0)] for q in (-1.02, 1.02)], "labour")
    _rondins(m, -1.0, 1.0, -0.12, -0.12, -1.0, 2.45)
    _sacs(m, r, -1.0, 1.0, -0.32, 2.0, 3, 0.0)
    m.boite((0, 0.62, 1.5), (2.04, 0.9, 0.1), "bois_taille", 0.0)                             # la banquette de tir, et ce qui la porte
    for q in (-0.9, 0.0, 0.9):
        m.barre((q, 0.98, -1.0), (q, 0.98, 3.4), 0.065, "bois_brut", 6)
        m.barre((q, 0.98, 0.3), (q, 0.2, 1.45), 0.045, "bois_brut", 5)
    for i in range(6):                                                                      # le toit de tôle, posé à la hâte
        t = -0.85 + 0.34 * i
        m.boite((t, 0.42, 3.42 + (0.02 if i % 2 else 0.0)), (0.36, 1.35, 0.035), "zinc", 0.0, 0.03 * (i % 3 - 1))
    m.barre((-1.0, 0.98, 3.38), (1.0, 0.98, 3.38), 0.05, "bois_brut", 5)
    for q in (-0.9, 0.9):
        m.barre((q, -0.1, 2.4), (q, -0.1, 3.4), 0.05, "bois_brut", 5)


def fort_porte(m, d, r):
    """La porte du fort, close : deux vantaux bardés de tôle entre deux massifs de rondins, une passerelle et ses sacs au-dessus."""
    for s in (-1, 1):
        m.loft([[(s * q, -1.2, -1.0), (s * q, -1.15, 0.0), (s * q, -0.75, 2.6), (s * q, 0.8, 2.6), (s * q, 0.9, -1.0)] for q in (0.78, 1.12)], "labour")
        for y in (-0.72, 0.0, 0.7):
            m.barre((s * 0.84, y, -1.0), (s * 0.84, y, 4.1), 0.12, "bois_brut", 7)
        m.boite((s * 0.36, -0.42, 1.25), (0.7, 0.12, 2.5), "bois_taille", 0.01)
        for (z, h) in ((0.42, 0.7), (1.28, 0.74), (2.12, 0.66)):                              # les tôles rivetées
            m.boite((s * 0.36, -0.5, z), (0.64, 0.045, h), METAL, 0.01)
            for a in (-0.25, 0.25):
                for b in (-0.4, 0.4):
                    m.boule((s * 0.36 + a, -0.53, z + b * h), 0.028, FER, 0)
        _toile(m, s * 0.95, -0.9, 3.4, 0.4, 1.6)
        _sac(m, s * 0.95, -0.95, 2.7, 0.1)
        _sac(m, s * 0.95, -0.55, 2.7, -0.1)
        _sac(m, s * 0.95, -0.75, 2.86, 0.05)
    m.barre((-1.1, -0.72, 2.72), (1.1, -0.72, 2.72), 0.13, "bois_brut", 7)
    m.boite((0, 0.0, 2.9), (2.2, 1.7, 0.12), "bois_taille", 0.01)
    _sacs(m, r, -1.1, 1.1, -0.72, 2.95, 4, 0.0)
    for i in range(6):
        t = -0.95 + 0.38 * i
        m.boite((t, 0.0, 4.16 + (0.02 if i % 2 else 0.0)), (0.4, 1.95, 0.035), "zinc", 0.0, 0.03 * (i % 3 - 1))
    p.crane(m, 0, -0.95, 3.0, 1.1, True, 0.0)


def fort_tour(m, d, r):
    """Le blockhaus d'un angle, la pointe vers +X et -Y : rondins et terre, meurtrières, toit de tôle, lanterne et étendard."""
    Q = [(-1.35, 1.35), (-1.35, -1.35), (1.35, -1.35), (1.35, 1.35)]
    S = lambda k, z: [(x * k, y * k, z) for (x, y) in Q]
    m.loft([S(1.55, -1.0), S(1.5, 0.0), S(1.08, 1.7)], "labour")
    for (a, b) in zip(Q, Q[1:] + Q[:1]):
        _rondins(m, a[0], b[0], a[1], b[1], 0.6, 4.3, 0.25)
    for (x, y, a) in ((0.0, -1.5, 0.0), (1.5, 0.0, math.pi * 0.5)):                              # les meurtrières et leur tôle
        for e in (-0.62, 0.62):
            q = (x + math.cos(a) * e, y + math.sin(a) * e)
            m.boite((*q, 3.0), (0.85, 0.08, 0.62), METAL, 0.01, a)
            m.boite((q[0] + math.sin(a) * 0.045, q[1] - math.cos(a) * 0.045, 3.02), (0.5, 0.03, 0.16), "ombre", 0.0, a)
    for (i, z) in enumerate((1.78, 1.95, 2.12)):                                              # des sacs au pied des rondins
        for t in (-1.2, -0.72, -0.24, 0.24, 0.72, 1.2):
            _sac(m, t + 0.12 * (i % 2), -1.62, z, r.uniform(-0.08, 0.08))
            _sac(m, 1.62, t + 0.12 * (i % 2), z, math.pi * 0.5 + r.uniform(-0.08, 0.08))
    m.boite((0, 0, 4.36), (3.1, 3.1, 0.14), "bois_taille", 0.01)
    p.toit(m, 0, 0, 2.9, 2.9, 4.4, 0.85, "zinc", 0.25, 0.08, "X", 1.1)
    _tube(m, 1.35, -1.35, 2.35, 1.5, 0.1, 0.03, math.pi * 0.25)                                 # une vieille pièce, prise à une ville
    m.barre((-0.95, 0.95, 4.3), (-0.95, 0.95, 7.9), 0.06, "bois_brut", 6)
    for s in (1, -1):
        m.face([(-0.95, 0.95 - 0.01 * s, 7.8), (0.4, 0.95 - 0.01 * s, 7.5), (-0.95, 0.95 - 0.01 * s, 6.85)], "guede", (0, -s, 0))
    m.barre((1.2, -1.2, 4.9), (1.9, -1.9, 4.9), 0.025, FER, 5)
    m.revolution([(0.1, 0.0), (0.14, 0.05), (0.14, 0.3), (0.05, 0.4), (0.0, 0.42)], (1.85, -1.85, 4.45), "lumiere_chaude", 8)


def fort_donjon(m, d, r):
    """Le réduit du chef : un grand blockhaus de rondins et de pierre à deux étages, le second en surplomb, bardé de tôles,
    couvert de terre ; la vigie, l'étendard, le butin."""
    W, L = 5.0, 5.4
    R = lambda k, z, w=W, l=L: [(a * w * 0.5 * k, b * l * 0.5 * k, z) for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    m.loft([R(1.22, -0.9), R(1.18, 0.0), R(1.0, 2.7)], "moellons")
    f = -L * 0.5
    for (a, b) in ((-1.5, -0.5), (0.5, 1.5)):                                                  # la terre contre la pierre
        m.loft([[(x, f - 1.5, 0.0), (x, f - 0.1, 0.0), (x, f + 0.1, 1.6), (x, f - 0.35, 1.7)] for x in ((a - 1.3, b - 0.55) if a < 0 else (a + 0.55, b + 1.3))], "labour")
    m.boite((0, f - 0.25, 1.35), (1.9, 0.8, 2.7), "bois_brut", 0.03)
    m.boite((0, f - 0.68, 1.15), (1.15, 0.08, 2.3), METAL, 0.01)
    for (a, z) in ((-0.42, 0.3), (0.42, 0.3), (-0.42, 1.15), (0.42, 1.15), (-0.42, 2.0), (0.42, 2.0)):
        m.boule((a, f - 0.73, z), 0.04, FER, 0)
    m.boite((0, 0, 2.78), (W + 1.1, L + 1.1, 0.2), "bois_taille", 0.02)                        # l'étage, en surplomb
    w2, l2 = W + 0.8, L + 0.8
    for i in range(9):                                                                        # rondins couchés, croisés aux angles
        z = 3.02 + 0.27 * i
        for s in (-1, 1):
            m.barre((-w2 * 0.5 - 0.22, s * l2 * 0.5, z), (w2 * 0.5 + 0.22, s * l2 * 0.5, z), 0.15, "bois_brut", 7)
            m.barre((s * w2 * 0.5, -l2 * 0.5 - 0.22, z + 0.13), (s * w2 * 0.5, l2 * 0.5 + 0.22, z + 0.13), 0.15, "bois_brut", 7)
    m.boite((0, 0, 4.1), (w2 - 0.1, l2 - 0.1, 2.4), "ombre")
    for s in (-1, 1):
        for t in (-1.7, 0.0, 1.7):
            for (q, a) in (((t, s * (l2 * 0.5 + 0.17)), 0.0), ((s * (w2 * 0.5 + 0.17), t), math.pi * 0.5)):
                m.boite((*q, 4.25), (1.0, 0.07, 0.78), METAL, 0.01, a)
                (nx, ny) = ((0.0, s) if a == 0.0 else (s, 0.0))
                m.boite((q[0] + nx * 0.04, q[1] + ny * 0.04, 4.3), (0.56, 0.03, 0.18), "ombre", 0.0, a)
        _toile(m, s * 2.3, f - 0.68, 5.1, 0.6, 1.9)
        p.defense_os(m, s * 1.25, f - 1.3, -s * 0.7, 0.0, 2.4, 0.13)
    H = 5.55
    m.boite((0, 0, H), (w2 + 0.5, l2 + 0.5, 0.2), "bois_taille", 0.02)
    m.loft([R(1.0, H + 0.1, w2 + 0.3, l2 + 0.3), R(0.9, H + 0.65, w2 + 0.3, l2 + 0.3), R(0.62, H + 0.95, w2 + 0.3, l2 + 0.3)], "labour")
    for s in (-1, 1):
        _sacs(m, r, -2.6, 2.6, s * (l2 * 0.5 - 0.1), H + 0.25, 3)
    p.crane(m, 0, f - 0.8, 2.95, 1.3, True, 0.0)
    for (x, y) in ((-0.9, -0.9), (0.9, -0.9), (0.9, 0.9), (-0.9, 0.9)):                        # la vigie, sous sa tôle
        m.barre((x, y, H + 0.8), (x * 0.88, y * 0.88, H + 3.0), 0.08, "bois_brut", 6)
    for z in (H + 1.55,):
        for (a, b) in (((-0.9, -0.9), (0.9, -0.9)), ((0.9, -0.9), (0.9, 0.9)), ((0.9, 0.9), (-0.9, 0.9)), ((-0.9, 0.9), (-0.9, -0.9))):
            m.barre((*a, z), (*b, z), 0.05, "bois_brut", 5)
            m.barre((*a, H + 0.85), (*b, z), 0.035, "bois_brut", 5)
    _sacs(m, r, -0.95, 0.95, -0.95, H + 0.95, 3)
    p.toit(m, 0, 0, 1.8, 1.8, H + 3.0, 0.7, "zinc", 0.3, 0.07, "X", 0.7)
    m.barre((0, 0, H + 3.5), (0, 0, H + 6.0), 0.06, "bois_brut", 6)
    for s in (1, -1):
        m.face([(0, -0.01 * s, H + 5.9), (1.8, -0.01 * s, H + 5.5), (0, -0.01 * s, H + 4.6)], "guede", (0, -s, 0))
    for (x, y) in ((-W * 0.5 - 1.2, 1.4), (W * 0.5 + 1.2, -0.4)):                              # le butin
        _tonneau(m, x, y, 0.3)
        _coffre(m, x, y - 0.85, 0.4)
    _obus(m, W * 0.5 + 1.2, 1.2, 0.05, 3, 3)


MODELES = [("CANON", canon), ("CANON_TUBE", canon_tube), ("CANON_ROUE", canon_roue), ("FORT_MUR", fort_mur), ("FORT_PORTE", fort_porte),
           ("FORT_TOUR", fort_tour), ("FORT_DONJON", fort_donjon)]
