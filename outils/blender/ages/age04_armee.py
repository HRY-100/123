# Âge IV, Moyen Âge : l'armée. L'arsenal (14 m sur 14), le château fort (22 m sur 22, enceinte à huit côtés), la bombarde
# (affût, puis son tube, qui recule dans le jeu ; ses roues sont celles du chariot) et le fort de pierre des pillards :
# une longueur de mur de 2 m, sa porte, sa tour d'angle, son donjon. Mêmes pièces que age04_batir.py. Façade vers -Y.

import math

import pieces as p
from age04_batir import _chaines, _coffre, _epi, _muret, _pignon_x, _planches, _poteau, _puits, _tour
from age04_ville import _arc, _cheminee, _tonneau
from commun import cotes


# --- Pièces ------------------------------------------------------------------------------------------

def _cercle(x, y, R, a):
    """Point du cercle ; a en degrés, 0 = +X, -90 = la façade."""
    return (x + R * math.cos(math.radians(a)), y + R * math.sin(math.radians(a)))


def _creneaux(m, a, b, z, e=0.3, h=0.75, pas=1.1, mat="pierre_taille"):
    """Parapet et merlons au-dessus d'un mur, de a à b."""
    L, rot = math.hypot(b[0] - a[0], b[1] - a[1]), math.atan2(b[1] - a[1], b[0] - a[0])
    P = lambda t: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
    m.boite((*P(0.5), z + 0.22), (L, e, 0.44), "moellons", 0.0, rot)
    n = max(1, round(L / pas))
    for i in range(n):
        m.boite((*P((i + 0.5) / n), z + 0.44 + h * 0.5), (L / n * 0.58, e, h), "moellons", 0.0, rot)
        m.boite((*P((i + 0.5) / n), z + 0.48 + h), (L / n * 0.64, e + 0.1, 0.1), mat, 0.02, rot)


def _tour_ronde(m, x, y, R, h, n=16, merlons=9, toit=0.0, couvre="ardoise", archeres=(), z0=0.0):
    """Tour ronde : talus, mâchicoulis sur corbeaux, merlons ; un toit en poivrière par-dessus si on le veut."""
    m.revolution([(R * 1.22, z0), (R * 1.03, 1.3), (R, 1.4), (R, h - 0.6)], (x, y, 0), "moellons", n)
    m.revolution([(R * 1.03, 1.25), (R * 1.07, 1.35), (R * 1.02, 1.45)], (x, y, 0), "pierre_taille", n)
    for i in range(n):                                                              # corbeaux
        q = _cercle(x, y, R + 0.12, 360.0 * i / n)
        m.boite((*q, h - 0.72), (0.36, 0.16, 0.42), "pierre_taille", 0.0, math.radians(360.0 * i / n))
    m.revolution([(R + 0.02, h - 0.52), (R + 0.32, h - 0.5), (R + 0.32, h + 0.42), (R + 0.04, h + 0.42), (R + 0.04, h - 0.05), (0.0, h - 0.05)], (x, y, 0), "moellons", n)
    for i in range(merlons):
        a = 360.0 * (i + 0.5) / merlons
        q = _cercle(x, y, R + 0.18, a)
        m.boite((*q, h + 0.76), (0.28, 2 * math.pi * (R + 0.18) / merlons * 0.56, 0.7), "moellons", 0.0, math.radians(a))
        m.boite((*q, h + 1.15), (0.38, 2 * math.pi * (R + 0.18) / merlons * 0.62, 0.1), "pierre_taille", 0.02, math.radians(a))
    if toit > 0.0:
        m.revolution([(R - 0.15, h + 0.0), (R - 0.15, h + 1.5)], (x, y, 0), "moellons", n)
        m.revolution([(R + 0.3, h + 1.35), (R * 0.86, h + 1.5 + toit * 0.16), (R * 0.4, h + 1.5 + toit * 0.62), (0.0, h + 1.5 + toit)], (x, y, 0), couvre, n)
        m.barre((x, y, h + toit + 1.4), (x, y, h + toit + 2.1), 0.03, "fer_forge", 5)
    for (a, z) in archeres:
        _archere(m, *_cercle(x, y, R, a), z, a)


def _archere(m, x, y, z, a, h=1.0):
    """Fente d'où l'on tire, sa croix, tournée vers l'angle a."""
    r = math.radians(a)
    m.boite((x, y, z), (0.1, 0.34, h + 0.24), "pierre_taille", 0.02, r)
    q = (x + 0.055 * math.cos(r), y + 0.055 * math.sin(r))
    m.boite((*q, z), (0.04, 0.09, h), "ombre", 0.0, r)
    m.boite((*q, z + 0.12), (0.04, 0.3, 0.09), "ombre", 0.0, r)


def _boulets(m, x, y, n=3, r=0.17, z=0.05):
    """Pyramide de boulets de pierre."""
    for k in range(n):
        c = n - k
        for i in range(c):
            for j in range(c):
                m.sphere((x + (i - (c - 1) * 0.5) * 2 * r, y + (j - (c - 1) * 0.5) * 2 * r, z + r + k * r * 1.42), r, "roche", 7, 5)


def _tube(m, x, y, z, L=2.5, R=0.24, a=0.0):
    """Tube de bombarde : douves et cercles de fer, la culasse plus étroite. La bouche vers -Y ; a : relevé (radians)."""
    c, s = math.cos(a), math.sin(a)
    P = lambda t: (x, y - t * c, z + t * s)
    ch = L * 0.34
    m.barre(P(-ch), P(0.0), R * 0.68, "fer_forge", 12)
    m.barre(P(-ch - 0.07), P(-ch), R * 0.4, "fer_forge", 10, R * 0.68)
    m.barre(P(0.0), P(L - ch), R, "fer_forge", 14)
    for t in (-ch + 0.03, -ch * 0.5, -0.02):
        m.barre(P(t - 0.045), P(t + 0.045), R * 0.82, "fer_forge", 12)
    n = 6
    for i in range(n + 1):
        t = 0.04 + (L - ch - 0.08) * i / n
        m.barre(P(t - 0.04), P(t + 0.04), R * (1.14 if i < n else 1.26), "fer_forge", 14)
    m.barre(P(L - ch), P(L - ch + 0.012), R * 0.74, "ombre", 14)


def _ecu(m, x, y, z, h=0.75, mat="camp", s=-1):
    """Écu accroché à un mur de façade."""
    l = h * 0.38
    pts = [(-l, h * 0.5), (l, h * 0.5), (l, 0.05), (l * 0.62, -h * 0.28), (0.0, -h * 0.5), (-l * 0.62, -h * 0.28), (-l, 0.05)]
    m.loft([[(x + a * k, y + e * -s * -1, z + b * k) for (a, b) in pts] for (k, e) in ((1.06, 0.0), (1.06, s * 0.05))], "fer_forge")
    m.face([(x + a, y + s * 0.06, z + b) for (a, b) in pts], mat, (0, s, 0))


# --- L'arsenal ------------------------------------------------------------------------------------------

def arsenal(m, d, r):
    """La fonderie et ses deux grandes portes, le four et sa cheminée, la poudrière à l'écart, les tubes et les boulets."""
    p.sol(m, r, 6.9, 6.8, "terre_battue", irreg=0.05)
    x, y, W, D, h = -0.9, 2.6, 9.2, 6.2, 3.9
    m.boite((x, y, h * 0.5), (W, D, h), "moellons", 0.03)
    _chaines(m, x, y, W, D, 0.0, h)
    m.boite((x, y, 0.16), (W + 0.3, D + 0.3, 0.32), "pierre_taille", 0.03)
    m.boite((x, y, h - 0.02), (W + 0.22, D + 0.22, 0.2), "pierre_taille", 0.03)
    f = y - D * 0.5
    for s in (-1, 1):
        _arc(m, x + s * 2.35, f, 0.06, 2.5, 3.0, 0.34)
        for e in (-1, 1):                                                          # vantaux ouverts contre le mur
            m.boite((x + s * 2.35 + e * 1.68, f - 0.14, 1.12), (0.72, 0.1, 2.1), "bois_taille", 0.02)
            for z in (0.5, 1.75):
                m.boite((x + s * 2.35 + e * 1.68, f - 0.21, z), (0.7, 0.03, 0.09), "fer_forge")
    m.boite((x + 2.35, f + 0.06, 0.7), (1.5, 0.1, 0.9), "braise")                    # la fonte, au fond
    C = cotes(x, y, W, D)
    for t in (-1.7, 1.7):
        for k in (2, 3):
            p.fen(m, C[k], t, 1.6, 0.6, 1.3, "pierre_taille", ep=0.13, bord=0.12, croix=(1, 2), piece=(k * 3 + int(t)) % 16)
    for t in (-3.0, 0.0, 3.0):
        p.fen(m, C[1], t, 1.6, 0.6, 1.3, "pierre_taille", ep=0.13, bord=0.12, croix=(1, 2), piece=int(t) % 16)
    _ecu(m, x, f - 0.02, 2.75, 1.1)
    ht = 3.3
    for s in (-1, 1):
        _pignon_x(m, x + s * W * 0.5, y, D, h, ht + 0.2, s)
        p.fen(m, C[3] if s < 0 else C[2], 0.0, h + 0.75, 0.6, 0.95, "pierre_taille", ep=0.13, bord=0.11, croix=(1, 1), piece=5)
    p.toit(m, x, y, W - 0.3, D, h, ht, "tuile_ocre", 0.32, 0.17, "X")
    m.boite((x - 1.2, y, h + ht + 0.35), (2.6, 1.1, 0.75), "bois_sombre", 0.03)      # lanterneau : la fumée sort là
    for i in range(6):
        for s in (-1, 1):
            m.boite((x - 2.25 + 0.42 * i, y + s * 0.56, h + ht + 0.36), (0.26, 0.05, 0.5), "ombre")
    p.toit(m, x - 1.2, y, 2.6, 1.1, h + ht + 0.7, 0.5, "tuile_ocre", 0.16, 0.1, "X")
    # Le haut fourneau, adossé au pignon.
    fx, fy = x + W * 0.5 + 0.75, y + 0.9
    m.loft([[(fx + a * k, fy + b * k, z) for (a, b) in ((-1.25, -1.25), (1.25, -1.25), (1.25, 1.25), (-1.25, 1.25))] for (k, z) in ((1.0, 0.0), (0.92, 2.4), (0.5, 4.2), (0.42, 7.2))], "moellons")
    for z in (2.4, 4.25, 7.15):
        k = {2.4: 0.95, 4.25: 0.54, 7.15: 0.47}[z]
        m.boite((fx, fy, z), (2.5 * k, 2.5 * k, 0.16), "pierre_taille", 0.02)
    m.boite((fx, fy, 7.25), (0.62, 0.62, 0.06), "ombre")
    _arc(m, fx, fy - 1.24, 0.1, 0.95, 1.3, 0.24, "pierre_taille", "braise")
    m.boite((fx, fy - 1.9, 0.12), (0.7, 1.1, 0.16), "moellons", 0.03)
    # Devant : un tube sur ses chantiers, un autre au cabestan, les boulets, les établis.
    for q in (-0.75, 0.75):
        m.boite((-4.4, -2.9 + q, 0.2), (1.0, 0.24, 0.32), "bois_taille", 0.02)
    _tube(m, -4.4, -2.9, 0.58, 2.6, 0.25)
    for q in (-0.7, 0.7):
        m.boite((-3.3, -2.7 + q, 0.17), (0.9, 0.22, 0.26), "bois_taille", 0.02)
    _tube(m, -3.3, -2.7, 0.48, 2.2, 0.19)
    _boulets(m, -1.7, -3.6, 4, 0.17)
    _boulets(m, -0.35, -4.2, 3, 0.15)
    for s in (-1, 1):                                                               # la chèvre qui lève les tubes
        m.barre((-3.85 + s * 1.35, -4.6, 0.0), (-3.85, -3.0, 3.5), 0.075, "bois_taille", 6)
    m.barre((-3.85, -0.9, 0.0), (-3.85, -3.0, 3.5), 0.075, "bois_taille", 6)
    m.sphere((-3.85, -3.0, 3.2), 0.14, "bois_sombre", 8, 6)
    m.barre((-3.85, -3.0, 3.1), (-4.35, -2.95, 0.8), 0.02, "corde", 4)
    m.boite((1.0, -2.1, 0.78), (1.9, 0.7, 0.09), "bois_taille", 0.02)                # établi : arbalètes et carreaux
    for (a, b) in ((-0.85, -0.25), (0.85, -0.25), (-0.85, 0.25), (0.85, 0.25)):
        m.boite((1.0 + a, -2.1 + b, 0.39), (0.1, 0.1, 0.74), "bois_sombre")
    for q in (0.45, 1.25):
        m.barre((q, -2.35, 0.86), (q, -1.75, 0.86), 0.035, "bois_sombre", 5)
        m.barre((q - 0.32, -2.12, 0.87), (q, -2.32, 0.87), 0.022, "fer_forge", 4)
        m.barre((q + 0.32, -2.12, 0.87), (q, -2.32, 0.87), 0.022, "fer_forge", 4)
    m.barre((2.9, -1.3, 1.35), (2.9, -3.1, 1.35), 0.05, "bois_sombre", 6)            # râtelier de lances
    for q in (-1.3, -3.1):
        m.barre((2.9, q, 0.0), (2.9, q, 1.45), 0.06, "bois_sombre", 6)
    for i in range(6):
        q = -1.55 - 0.26 * i
        m.barre((2.6, q, 0.05), (3.0, q, 2.3), 0.025, "bois_taille", 5)
        m.barre((3.0, q, 2.3), (3.06, q, 2.62), 0.05, "fer_forge", 5, 0.004)
    # La poudrière : petite tour ronde, à part, sa porte de fer.
    _tour(m, 4.7, -4.4, 1.25, 2.5, 2.0, "moellons", 14, "ardoise")
    q = cotes(4.7, -4.4, 2.4, 2.46)
    p.huis(m, q[3], 0.0, 0.8, 1.6, "fer_forge", "pierre_taille", 0.16, z=0.06, bord=0.14)
    _muret(m, (3.0, -5.95), (6.3, -5.95), 0.8)
    for (a, b, c) in ((2.5, -4.6, 0.27), (2.35, -5.25, 0.27), (1.75, -5.0, 0.25), (-5.9, 1.3, 0.3), (-6.0, 2.1, 0.3)):
        _tonneau(m, a, b, c, c * 2.6)
    _coffre(m, 0.7, -5.2, 0.3)
    _planches(m, -5.6, -5.2, 1.7, 4)
    m.barre((-2.7, -5.9, 0.0), (-2.7, -5.9, 5.0), 0.07, "bois_sombre", 8, 0.05)
    p.banniere(m, -2.32, -5.9, 4.9, 0.7, 1.8)


# --- Le château fort ---------------------------------------------------------------------------------------

def chateau_fort(m, d, r):
    """Enceinte carrée, comme son terrain : six tours, le châtelet et ses deux tours, le donjon carré à tourelles, le logis, la cour."""
    p.sol(m, r, 10.95, 10.9, "terre_battue", irreg=0.04)
    R, h = 9.25, 5.2                                                                  # sommets ; le côté 5 → 6 est la façade
    S = [(R, 0.6), (R, R), (-R, R), (-R, 0.6), (-R, -9.0), (-3.44, -9.0), (3.44, -9.0), (R, -9.0)]
    for k in range(8):
        a, b = S[k], S[(k + 1) % 8]
        u = (b[0] - a[0], b[1] - a[1])
        L, rot = math.hypot(*u), math.atan2(u[1], u[0])
        n = (u[1] / L, -u[0] / L)
        M = lambda e, z: (((a[0] + b[0]) * 0.5 + n[0] * e, (a[1] + b[1]) * 0.5 + n[1] * e, z))
        if k == 5:
            continue
        m.boite(M(0, h * 0.5), (L, 1.1, h), "moellons", 0.0, rot)
        m.loft([[(q[0] + n[0] * e, q[1] + n[1] * e, z) for (e, z) in ((0.3, 0.0), (1.05, 0.0), (0.56, 1.5), (0.3, 1.5))] for q in (a, b)], "moellons")
        m.boite(M(0.54, 1.52), (L, 0.16, 0.14), "pierre_taille", 0.0, rot)
        for i in range(int(L / 0.7)):                                               # corbeaux du parapet
            t = (i + 0.5) / int(L / 0.7) - 0.5
            c = M(0.62, h - 0.2)
            m.boite((c[0] + u[0] * t, c[1] + u[1] * t, c[2]), (0.16, 0.3, 0.34), "pierre_taille", 0.0, rot)
        _creneaux(m, (a[0] + n[0] * 0.62, a[1] + n[1] * 0.62), (b[0] + n[0] * 0.62, b[1] + n[1] * 0.62), h - 0.02, 0.32, 0.72, 1.15)
        for t in (-0.25, 0.25):
            c = M(0.55, 3.3)
            _archere(m, c[0] + u[0] * t, c[1] + u[1] * t, 3.3, math.degrees(math.atan2(n[1], n[0])))
    for k in (0, 1, 2, 3, 4, 7):
        a = (0, 45, 135, 180, 225, 0, 0, 315)[k]
        _tour_ronde(m, *S[k], 1.45, 7.4, 14, 8, 2.9 if k in (1, 2) else 0.0, "ardoise", ((a - 35, 2.9), (a + 35, 2.9), (a, 5.2)))
    # Le châtelet : deux tours, la porte en arc, le pont-levis baissé, la bannière.
    for q in (S[5], S[6]):
        x = q[0] * 0.8
        s = 1 if x > 0 else -1
        _tour_ronde(m, x, q[1], 1.6, 8.4, 16, 9, 3.4, "ardoise", ((-90, 3.4), (-90 + s * 40, 5.7), (-90 - s * 25, 5.9)))
        p.banniere(m, x, q[1] - 1.72, 7.4, 0.8, 2.3)
    y0 = S[5][1]
    m.boite((0, y0 + 0.2, 3.3), (2.6, 2.0, 6.6), "moellons", 0.0)
    _arc(m, 0, y0 - 0.81, 0.1, 1.9, 3.1, 0.34)
    for i in range(5):                                                              # la herse
        m.barre((-0.76 + 0.38 * i, y0 - 0.86, 1.75), (-0.76 + 0.38 * i, y0 - 0.86, 2.95 if i in (1, 2, 3) else 2.5), 0.045, "fer_forge", 4)
        m.barre((-0.76 + 0.38 * i, y0 - 0.86, 1.75), (-0.76 + 0.38 * i, y0 - 0.86, 1.5), 0.045, "fer_forge", 4, 0.005)
    for z in (1.95, 2.35):
        m.barre((-0.9, y0 - 0.88, z), (0.9, y0 - 0.88, z), 0.035, "fer_forge", 4)
    _creneaux(m, (-1.3, y0 - 0.78), (1.3, y0 - 0.78), 6.55, 0.3, 0.7, 0.87)
    _ecu(m, 0, y0 - 0.82, 4.6, 1.5)
    m.loft([[(q, y0 - 0.9, 0.16), (q, y0 - 2.35, 0.1), (q, y0 - 2.35, 0.0), (q, y0 - 0.9, 0.02)] for q in (-1.15, 1.15)], "bois_taille")
    for s in (-1, 1):
        m.barre((s * 1.0, y0 - 0.85, 3.7), (s * 1.0, y0 - 2.25, 0.16), 0.028, "fer_forge", 4)
    # Le donjon.
    x, y, W, H = -1.5, 2.2, 6.0, 11.2
    m.loft([[(x + a * k, y + b * k, z) for (a, b) in ((-W / 2, -W / 2), (W / 2, -W / 2), (W / 2, W / 2), (-W / 2, W / 2))] for (k, z) in ((1.14, 0.0), (1.0, 1.7), (1.0, H))], "moellons")
    _chaines(m, x, y, W, W, 1.8, H - 0.3, 0.36)
    for z in (4.4, 7.7):
        m.boite((x, y, z), (W + 0.18, W + 0.18, 0.18), "pierre_taille", 0.03)
    C = cotes(x, y, W, W)
    p.huis(m, C[0], 0.9, 1.1, 2.0, "bois_taille", "pierre_taille", 0.28, z=1.8, bord=0.22)   # la porte, à l'étage, et son escalier
    for i in range(6):
        m.boite((x + 2.6 - 0.22 * i, y - W * 0.5 - 0.95, 0.15 + 0.15 * i), (0.3, 1.0, 0.3 + 0.3 * i), "pierre_taille", 0.02)
    m.boite((x + 0.95, y - W * 0.5 - 0.75, 0.9), (1.7, 1.35, 1.8), "moellons", 0.03)
    for k in range(4):
        for (t, z, l, g) in ((-1.4, 5.2, 0.7, 1.4), (1.4, 5.2, 0.7, 1.4), (-1.4, 8.5, 0.7, 1.4), (1.4, 8.5, 0.7, 1.4)):
            p.fen(m, C[k], t, z, l, g, "pierre_taille", ep=0.15, bord=0.15, croix=(1, 1), piece=(k * 5 + int(z + t)) % 16)
    p.banniere(m, x, y - W * 0.5 - 0.2, 10.4, 1.3, 3.4)
    for (a, b, axe) in ((0, -1, 0), (0, 1, 0), (1, 0, 1), (-1, 0, 1)):               # mâchicoulis
        for i in range(9):
            t = (i - 4) * 0.68
            c = (x + (a * (W * 0.5 + 0.16) if axe else t), y + (t if axe else b * (W * 0.5 + 0.16)), H - 0.32)
            m.boite(c, (0.42, 0.18, 0.5) if axe else (0.18, 0.42, 0.5), "pierre_taille", 0.0)
    m.boite((x, y, H + 0.08), (W + 0.8, W + 0.8, 0.28), "pierre_taille", 0.03)
    e = W * 0.5 + 0.24
    for (a, b) in (((-e, -e), (e, -e)), ((e, -e), (e, e)), ((e, e), (-e, e)), ((-e, e), (-e, -e))):
        _creneaux(m, (x + a[0], y + a[1]), (x + b[0], y + b[1]), H + 0.2, 0.32, 0.75, 1.05)
    for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):                             # quatre tourelles d'angle
        q = (x + a * (W * 0.5 + 0.12), y + b * (W * 0.5 + 0.12))
        m.revolution([(0.1, H - 2.2), (0.78, H - 1.1), (0.8, H + 2.0)], (*q, 0), "moellons", 12)
        m.revolution([(0.98, H + 1.9), (0.66, H + 2.5), (0.0, H + 4.2)], (*q, 0), "ardoise", 12)
        _epi(m, *q, H + 4.1, 0.5)
        an = math.degrees(math.atan2(b, a))
        _archere(m, *_cercle(*q, 0.8, an), H + 0.6, an, 0.7)
    m.boite((x, y, H + 0.95), (W - 1.3, W - 1.3, 1.5), "moellons", 0.0)              # le comble, sous son haut toit
    p.toit(m, x, y, W - 1.3, W - 1.3, H + 1.7, 3.0, "ardoise", 0.25, 0.14, "X", 2.0)
    m.barre((x, y, H + 4.6), (x, y, H + 7.0), 0.05, "bois_sombre", 6)
    for s in (1, -1):                                                               # l'étendard
        m.face([(x, y - 0.01 * s, H + 6.95), (x + 1.7, y - 0.01 * s, H + 6.75), (x + 1.25, y - 0.01 * s, H + 6.35), (x + 1.7, y - 0.01 * s, H + 5.95), (x, y - 0.01 * s, H + 5.75)], "camp", (0, -s, 0))
    # Le logis, contre l'enceinte, et la cour.
    lx, ly = 4.6, 3.1
    m.boite((lx, ly, 1.9), (3.6, 5.2, 3.8), "moellons", 0.03)
    _chaines(m, lx, ly, 3.6, 5.2, 0.0, 3.8)
    L4 = cotes(lx, ly, 3.6, 5.2)
    for t in (-1.6, 1.6):
        p.fen(m, L4[3], t, 1.3, 0.8, 1.4, "pierre_taille", ep=0.14, bord=0.13, croix=(1, 1), piece=int(t * 3) % 16)
    p.huis(m, L4[0], 0.0, 0.95, 1.9, "bois_taille", "pierre_taille", 0.18, z=0.06, bord=0.15)
    p.toit(m, lx, ly, 3.6, 5.2, 3.8, 2.6, "tuile_ocre", 0.3, 0.16, "Y", 0.0, "moellons")
    _cheminee(m, lx + 0.6, ly + 1.4, 5.0, 7.4, 0.7)
    _puits(m, 3.2, -3.2)
    m.boite((-5.6, -2.0, 1.15), (0.14, 3.4, 0.14), "bois_sombre")                    # l'écurie : auvent, mangeoire, paille
    for q in (-3.5, -2.0, -0.5):
        _poteau(m, -4.6, q, 0.0, 2.3, ((0, 1), (0, -1)), 0.2, 0.5)
    m.loft([[(-7.2, q, 3.1), (-4.2, q, 2.35), (-4.2, q, 2.23), (-7.2, q, 2.98)] for q in (-4.0, 0.0)], "chaume")
    p.auge(m, -5.9, -2.0, 2.6, 90)
    for (a, b) in ((-5.2, -4.6), (-4.7, -4.9)):
        m.boule((a, b, 0.3), 0.4, "chaume", 1, (1, 1, 0.7), 0.1, r)
    for (a, b, c) in ((2.2, -5.6, 0.3), (2.9, -5.9, 0.3), (6.0, -1.4, 0.3)):
        _tonneau(m, a, b, c, c * 2.6)
    _boulets(m, 5.0, -3.4, 3, 0.17)


# --- La bombarde ----------------------------------------------------------------------------------------------

def bombarde(m, d, r):
    """L'affût, sans son tube ni ses roues : deux flasques de chêne ferrées, la flèche qui traîne, le coin. L'avant vers -Y."""
    for s in (-1, 1):
        m.loft([[(s * q, a, b) for (a, b) in ((-1.0, 0.62), (0.55, 0.52), (1.95, 0.05), (2.15, 0.05), (2.15, 0.22), (0.75, 0.86), (0.1, 0.98), (-1.0, 0.98))] for q in (0.3, 0.46)], "bois_taille")
        for (a, z) in ((-0.8, 0.8), (0.1, 0.78), (0.85, 0.62)):
            m.boite((s * 0.38, a, z), (0.19, 0.09, 0.5 if a < 0.5 else 0.42), "fer_forge", 0.01)
        m.barre((s * 0.62, 1.95, 0.32), (s * 0.44, 1.95, 0.18), 0.03, "fer_forge", 5)
    for (a, z, e) in ((-0.7, 0.7, 0.2), (0.65, 0.62, 0.18), (1.9, 0.16, 0.16)):
        m.boite((0, a, z), (0.64, 0.2, e), "bois_sombre", 0.02)
    m.barre((-0.98, -0.25, 0.62), (0.98, -0.25, 0.62), 0.075, "bois_sombre", 8)      # l'essieu
    m.boite((0, 0.78, 0.86), (0.4, 0.5, 0.16), "bois_taille", 0.02)                  # le coin qui règle la hauteur
    m.barre((0.52, 0.9, 0.55), (0.52, 2.3, 0.9), 0.025, "bois_taille", 5)            # l'écouvillon, accroché au flanc
    m.barre((0.52, 2.3, 0.9), (0.52, 2.6, 0.98), 0.075, "lin", 7)
    m.boite((-0.62, 0.9, 0.5), (0.26, 0.5, 0.3), "bois_sombre", 0.02)                # la caisse à poudre


def bombarde_tube(m, d, r):
    """Le tube. L'origine est là où il repose sur l'affût ; la bouche vers -Y, un peu relevée."""
    _tube(m, 0.0, 0.35, 0.0, 2.7, 0.27, 0.09)
    for s in (-1, 1):
        m.barre((s * 0.26, -0.1, 0.04), (s * 0.42, -0.1, 0.04), 0.06, "fer_forge", 8)
    for a in (-0.62, 0.62):
        m.barre((0, -0.35 + a, 0.32 + 0.03), (0, -0.2 + a, 0.32 + 0.03), 0.03, "fer_forge", 6)


# --- Le fort des pillards ----------------------------------------------------------------------------------------

def _embleme(m, x, y, z, l=0.6, h=1.0):
    """Toile de guède pendue au mur."""
    for s in (1, -1):
        m.face([(x + a * l, y - 0.01 * s, z + b * h) for (a, b) in ((-0.5, 0.0), (0.5, 0.0), (0.45, -0.8), (0.0, -1.0), (-0.45, -0.8))], "guede", (0, -s, 0))


def fort_mur(m, d, r):
    """Deux mètres de courtine, le long de X : talus devant (-Y), chemin de ronde à l'arrière, deux merlons."""
    m.boite((0, 0.05, 1.35), (2.04, 1.1, 4.7), "moellons")
    m.loft([[(q, -0.4, -1.0), (q, -1.05, -1.0), (q, -0.98, 0.0), (q, -0.52, 1.25), (q, -0.4, 1.25)] for q in (-1.02, 1.02)], "moellons")
    m.boite((0, -0.53, 1.27), (2.04, 0.14, 0.13), "pierre_taille", 0.0)
    m.boite((0, 0.05, 3.72), (2.04, 1.24, 0.12), "pierre_taille", 0.0)
    _creneaux(m, (-1.02, -0.44), (1.02, -0.44), 3.74, 0.34, 0.68, 1.02)
    for i in range(4):
        m.boite((-0.76 + 0.51 * i, -0.56, 3.52), (0.18, 0.24, 0.3), "pierre_taille")
    _archere(m, 0.0, -0.5, 2.4, -90)
    for q in (-0.72, 0.72):                                                         # étais du chemin de ronde
        m.barre((q, 1.0, -0.6), (q, 0.58, 3.55), 0.07, "bois_brut", 5)


def fort_porte(m, d, r):
    """La porte du fort, close : arc de pierre, vantaux ferrés, mâchicoulis, crâne et toiles bleues."""
    for s in (-1, 1):
        m.boite((s * 0.94, 0.0, 1.9), (0.34, 1.7, 5.8), "moellons")
        m.boite((s * 0.36, -0.12, 1.1), (0.7, 0.16, 2.3), "bois_taille", 0.01)
        for z in (0.45, 1.2, 1.95):
            m.boite((s * 0.36, -0.22, z), (0.66, 0.05, 0.12), "fer_forge")
            for k in range(3):
                m.boule((s * (0.14 + 0.22 * k), -0.26, z), 0.035, "fer_forge", 0)
        _embleme(m, s * 0.94, -0.9, 3.4, 0.36, 1.5)
    m.boite((0, 0.0, 3.6), (1.6, 1.7, 2.4), "moellons")
    _arc(m, 0, -0.86, 0.0, 1.55, 2.55, 0.3, "pierre_taille", "bois_taille")
    for (q, z) in ((-0.36, 0.5), (0.36, 0.5), (-0.36, 1.5), (0.36, 1.5)):
        m.boite((q, -0.91, z), (0.62, 0.04, 0.13), "fer_forge")
    m.boite((0, 0.0, 4.82), (2.2, 1.9, 0.14), "pierre_taille", 0.0)
    for i in range(5):
        m.boite((-0.84 + 0.42 * i, -0.98, 4.55), (0.17, 0.3, 0.4), "pierre_taille")
    _creneaux(m, (-1.05, -0.95), (1.05, -0.95), 4.86, 0.32, 0.68, 0.7)
    _creneaux(m, (-1.05, 0.8), (1.05, 0.8), 4.86, 0.32, 0.68, 0.7)
    p.crane(m, 0, -0.98, 3.55, 1.1, True, 0.0)


def fort_tour(m, d, r):
    """Tour d'angle ronde, couverte de bois, un brasier de guet et une toile bleue. Sa base tient dans une maille."""
    _tour_ronde(m, 0, 0, 1.22, 6.3, 14, 8, 0.0, "ardoise", ((-90, 2.6), (0, 3.8), (90, 2.6), (180, 3.8)), -1.0)
    for a in (45, 135, 225, 315):
        q = _cercle(0, 0, 1.0, a)
        m.barre((*q, 6.2), (*q, 8.5), 0.07, "bois_brut", 6)
    m.revolution([(1.75, 8.25), (0.95, 8.95), (0.0, 9.9)], (0, 0, 0), "bois_taille", 10)
    for a in (-90, 180, 0, 90):
        n = (math.cos(math.radians(a)), math.sin(math.radians(a)))
        for s in (1, -1):
            m.face([(n[0] * (1.6 + 0.01 * s) - n[1] * u * 0.7, n[1] * (1.6 + 0.01 * s) + n[0] * u * 0.7, 6.5 - 1.9 * v) for (u, v) in ((-0.5, 0.0), (0.5, 0.0), (0.45, 0.8), (0.0, 1.0), (-0.45, 0.8))], "guede", (n[0] * s, n[1] * s, 0))


def fort_donjon(m, d, r):
    """Le donjon du chef : tour carrée de pierre, hourds de bois, toit de bardeaux, crânes et toiles à l'entrée."""
    W, L, H = 5.0, 5.6, 7.6
    m.loft([[(a * k, b * k, z) for (a, b) in ((-W / 2, -L / 2), (W / 2, -L / 2), (W / 2, L / 2), (-W / 2, L / 2))] for (k, z) in ((1.16, -0.9), (1.12, 0.0), (1.0, 1.7), (1.0, H))], "moellons")
    _chaines(m, 0, 0, W, L, 1.8, H, 0.36)
    m.boite((0, 0, 4.3), (W + 0.18, L + 0.18, 0.18), "pierre_taille", 0.03)
    f = -L * 0.5
    _arc(m, 0, f - 0.32, 0.0, 1.3, 2.3, 0.3, "pierre_taille", "ombre")
    m.boite((0, f - 0.14, 1.2), (2.2, 0.36, 2.4), "moellons", 0.03)
    for s in (-1, 1):
        _embleme(m, s * 1.65, f - 0.1, 3.95, 0.8, 2.0)
        p.defense_os(m, s * 1.05, f - 0.95, -s * 0.7, 0.0, 2.6, 0.14)
        for (y, z) in ((-1.4, 5.0), (1.4, 5.0), (0.0, 2.6)):
            _archere(m, s * W * 0.5, y, z, 0 if s > 0 else 180)
        _archere(m, s * 1.2, f, 5.4, -90)
        _archere(m, s * 1.2, -f, 5.0, 90)
    p.crane(m, 0, f - 0.36, 3.1, 1.35, True, 0.0)
    m.boite((0, 0, H + 0.02), (W + 1.5, L + 1.5, 0.16), "bois_taille", 0.02)         # les hourds
    for (a, b) in ((0, -1), (0, 1), (1, 0), (-1, 0)):
        g = (L if a else W) + 1.4
        c = (a * (W * 0.5 + 0.68), b * (L * 0.5 + 0.68))
        n = int(g / 0.42)
        for i in range(n):
            t = (i + 0.5) / n * g - g * 0.5
            m.boite((c[0] + (0 if a else t), c[1] + (t if a else 0), H + 0.72), (0.09, g / n - 0.03, 1.3) if a else (g / n - 0.03, 0.09, 1.3), "bois_brut" if i % 3 else "bois_taille", 0.01)
        for i in range(4):                                                          # consoles, et fentes de tir
            t = (i - 1.5) * g / 4.4
            q = (0 if a else t, t if a else 0)
            m.barre((q[0] + a * W * 0.5, q[1] + b * L * 0.5, H - 0.95), (q[0] + a * (W * 0.5 + 0.62), q[1] + b * (L * 0.5 + 0.62), H - 0.05), 0.08, "bois_sombre", 5)
            m.boite((q[0] + a * (W * 0.5 + 0.73), q[1] + b * (L * 0.5 + 0.73), H + 0.85), (0.03, 0.5, 0.2) if a else (0.5, 0.03, 0.2), "ombre")
    p.toit(m, 0, 0, W + 1.5, L + 1.5, H + 1.36, 3.0, "bois_taille", 0.3, 0.16, "Y", 2.0)
    m.barre((0, 0, H + 4.2), (0, 0, H + 6.6), 0.06, "bois_brut", 6)
    for s in (1, -1):
        m.face([(0, -0.01 * s, H + 6.5), (1.6, -0.01 * s, H + 6.15), (0, -0.01 * s, H + 5.3)], "guede", (0, -s, 0))
    for (x, y) in ((-W * 0.5 - 1.0, 1.4), (W * 0.5 + 1.0, -0.4)):                    # le butin
        _tonneau(m, x, y, 0.3)
        _coffre(m, x, y - 0.85, 0.4)
        m.boule((x * 1.02, y + 0.7, 0.28), 0.3, "lin", 1, (1.0, 0.85, 1.0), 0.07, r)
