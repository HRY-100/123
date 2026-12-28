# Âge VI, Révolution industrielle : ce qui se refait rue par rue. Brique rouge et pierre, grandes fenêtres blanches,
# linteaux droits, combles de zinc, cheminées en rang aux pots de terre, grilles et lanternes à gaz, devantures de
# fonte et de verre, ateliers en dents de scie sous leur haute cheminée ronde. Mêmes terrains qu'à l'Âge V, d'un voisin
# à l'autre, façade vers -Y, sur la route. Un étage de plus avec « _ETAGE », deux avec « _IMMEUBLE ».

import math

import commun
import pieces as p
from age03_cite import _dallage
from age03_zones import _ble, _bois
from age04_batir import _ballot, _coffre, _sac
from age04_commerce import _draps, _raies
from age04_ville import _choux, _tonneau
from age05_batir import _gueuse
from age05_industrie import _etabli, _planches, _roue
from age05_ville import _bocaux, _buis, _parterre
from commun import cotes

BRIQUE, PIERRE, FER, BLANC, PEINT = "brique_rouge", "pierre_taille", "fer_forge", "menuiserie", "volet"


# --- Vocabulaire ------------------------------------------------------------------------------------------------

def _sur(m, c, t, z, l, h, s, e, mat):
    commun._piece_sur_cote(m, c, t, z, l, h, s, e, mat)


def _corps(m, x, y, W, D, z, h, mat=BRIQUE):
    m.boite((x, y, z + h * 0.5), (W, D, h), mat)


def _cordon(m, x, y, W, D, z, s=0.06, e=0.16, mat=PIERRE):
    """Bandeau de pierre qui fait le tour."""
    m.boite((x, y, z), (W + 2 * s, D + 2 * s, e), mat, 0.02)


def _corniche(m, x, y, W, D, z, n=None, s=0.2):
    """Corniche et ses consoles, sur la rue."""
    _cordon(m, x, y, W, D, z - 0.3, s * 0.35, 0.1)
    _cordon(m, x, y, W, D, z, s, 0.16)
    n = n or max(4, int(W / 0.62))
    for i in range(n):
        m.boite((x - W * 0.5 + W * (i + 0.5) / n, y - D * 0.5 - s * 0.4, z - 0.16), (0.11, s * 0.8, 0.18), PIERRE)


def _fenetre(m, c, t, z, l=0.9, h=1.55, piece=0, clef=False, cad=BLANC):
    """Fenêtre à guillotine : châssis blanc, appui et linteau de pierre."""
    p.fen(m, c, t, z, l, h, cad, ep=0.07, bord=0.07, croix=(1, 1), piece=piece % 16)
    _sur(m, c, t, z - 0.13, l + 0.32, 0.12, 0.15, 0.15, PIERRE)
    _sur(m, c, t, z + h + 0.2, l + 0.36, 0.26, 0.06, 0.08, PIERRE)
    if clef:
        _sur(m, c, t, z + h + 0.25, 0.2, 0.4, 0.11, 0.12, PIERRE)


def _rang(m, c, z, n, l=0.9, h=1.55, piece=0, clef=False, marge=0.0):
    L = c[2] - 2 * marge
    for i in range(n):
        _fenetre(m, c, -L * 0.5 + L * (i + 0.5) / n, z, l, h, piece + 3 * i, clef)


def _porte(m, c, t, l=0.95, h=2.1, z=0.12, mat=PEINT, marches=2, imposte=True):
    """Porte peinte à quatre panneaux, son imposte vitrée, ses marches."""
    _sur(m, c, t, z + h * 0.5, l, h, 0.05, 0.05, mat)
    for i in (-1, 1):
        for (j, q) in ((0.27, 0.36), (0.72, 0.42)):
            _sur(m, c, t + i * l * 0.23, z + h * j, l * 0.34, h * q, 0.075, 0.03, mat)
        _sur(m, c, t + i * (l * 0.5 + 0.1), z + (h + 0.5) * 0.5, 0.2, h + 0.5, 0.09, 0.1, PIERRE)
    if imposte:
        commun.vitre_sur_cote(m, c, t, z + h + 0.24, l, 0.4, 0.03, "vitre_fenetre", 5)
    _sur(m, c, t, z + h + 0.02, l, 0.07, 0.09, 0.09, BLANC)
    _sur(m, c, t, z + h + 0.6, l + 0.5, 0.24, 0.13, 0.14, PIERRE)
    m.sphere(commun._P(c, t + l * 0.36, z + h * 0.48, 0.09), 0.035, "bronze", 6, 4)
    for k in range(marches):
        (a, b) = (0.2 * (marches - k), z * (k + 1) / marches)
        _sur(m, c, t, b * 0.5, l + 0.5, b, a, a, PIERRE)


def _souche(m, x, y, z0, z1, prof=1.6, n=4, l=0.55):
    """Souche de cheminée : brique, couronnement de pierre, ses pots de terre en rang."""
    m.boite((x, y, (z0 + z1) * 0.5), (l, prof, z1 - z0), BRIQUE)
    for (z, s, e) in ((z1 - 0.34, 0.05, 0.09), (z1, 0.09, 0.14)):
        m.boite((x, y, z), (l + 2 * s, prof + 2 * s, e), PIERRE, 0.02)
    for i in range(n):
        q = y - prof * 0.5 + prof * (i + 0.5) / n
        m.revolution([(0.13, 0.0), (0.1, 0.1), (0.1, 0.36), (0.135, 0.4), (0.135, 0.46), (0.07, 0.46)], (x, q, z1 + 0.06), "argile", 8)


def _pignons(m, x, y, W, D, z, ht, e=0.24):
    """Murs coupe-feu, de brique, un peu plus hauts que le toit, coiffés de pierre."""
    for s in (-1, 1):
        q = x + s * W * 0.5
        m.loft([[(q - s * a, yy, zz) for (yy, zz) in ((y - D * 0.5, z), (y + D * 0.5, z), (y, z + ht + 0.12))] for a in (0.0, e)], BRIQUE)
        for b in (-1, 1):
            m.barre((q - s * e * 0.5, y + b * (D * 0.5 + 0.04), z + 0.14), (q - s * e * 0.5, y, z + ht + 0.24), 0.13, PIERRE, 4)


def _comble(m, x, y, W, D, z, h=2.0, ht=0.8, mat="zinc", recul=0.55, e=0.22):
    """Comble brisé : deux pans presque droits, un faîte plat, entre deux murs coupe-feu. Rend le haut du brisis."""
    a, b = D * 0.5 + 0.06, D * 0.5 - recul
    m.loft([[(q, y - a, z), (q, y - b, z + h), (q, y, z + h + ht), (q, y + b, z + h), (q, y + a, z)] for q in (x - W * 0.5 + e, x + W * 0.5 - e)], mat)
    for s in (-1, 1):
        m.boite((x, y + s * b, z + h), (W - 2 * e, 0.16, 0.12), mat, 0.02)
        q = x + s * (W * 0.5 - e * 0.5)
        m.loft([[(q + k, y - a - 0.05, z), (q + k, y - b - 0.05, z + h + 0.1), (q + k, y, z + h + ht + 0.14), (q + k, y + b + 0.05, z + h + 0.1), (q + k, y + a + 0.05, z)] for k in (-e * 0.5, e * 0.5)], BRIQUE)
    return z + h


def _mansarde(m, x, f, z, l=0.8, h=1.2, piece=9, rond=False, mat="zinc", prof=1.0):
    """Fenêtre de comble, à l'aplomb de la façade (plan f) : jambages et petit fronton de pierre, joues de zinc."""
    m.boite((x, f + prof * 0.5, z + (h + 0.36) * 0.5), (l + 0.34, prof, h + 0.36), mat, 0.01)
    c = cotes(x, f + prof * 0.5, l + 0.34, prof)[0]
    p.fen(m, c, 0.0, z + 0.14, l, h, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=piece % 16)
    for s in (-1, 1):
        _sur(m, c, s * (l * 0.5 + 0.16), z + h * 0.5 + 0.12, 0.18, h + 0.3, 0.1, 0.12, PIERRE)
    zt = z + h + 0.34
    _sur(m, c, 0.0, zt, l + 0.6, 0.12, 0.18, prof * 0.6, PIERRE)
    n = 8 if rond else 2
    g = [(-(l * 0.5 + 0.26) + (l + 0.52) * i / n, zt + 0.05 + 0.34 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    m.loft([[commun._P(c, a, b, e) for (a, b) in g] for e in (-prof * 0.9, 0.12)], mat)


def _balcon(m, c, t, z, l, s=0.62, consoles=2):
    """Balcon : dalle de pierre sur consoles, garde-corps de fonte."""
    _sur(m, c, t, z, l, 0.12, s, s, PIERRE)
    for i in range(consoles):
        q = t - l * 0.5 + l * (i + 0.5) / consoles
        _sur(m, c, q, z - 0.2, 0.16, 0.3, s * 0.6, s * 0.6, PIERRE)
    for h in (0.16, 0.92):
        m.barre(commun._P(c, t - l * 0.5, z + h, s - 0.05), commun._P(c, t + l * 0.5, z + h, s - 0.05), 0.026, FER, 4)
        for e in (-1, 1):
            m.barre(commun._P(c, t + e * l * 0.5, z + h, 0.0), commun._P(c, t + e * l * 0.5, z + h, s - 0.05), 0.022, FER, 4)
    n = max(3, int(l / 0.2))
    for i in range(n + 1):
        q = t - l * 0.5 + l * i / n
        m.barre(commun._P(c, q, z + 0.06, s - 0.05), commun._P(c, q, z + 0.92, s - 0.05), 0.013 if i % n else 0.03, FER, 4)


def _lanterne(m, c, t, z=3.0, s=0.75):
    """Lanterne à gaz, sur sa potence."""
    m.barre(commun._P(c, t, z + 0.5, 0.0), commun._P(c, t, z + 0.62, s), 0.026, FER, 5)
    m.barre(commun._P(c, t, z + 0.05, 0.0), commun._P(c, t, z + 0.58, s * 0.7), 0.018, FER, 4)
    q = commun._P(c, t, z, s)
    m.revolution([(0.07, 0.0), (0.09, 0.02), (0.16, 0.38), (0.0, 0.4)], q, "lumiere_chaude", 6)
    m.revolution([(0.2, 0.0), (0.2, 0.03), (0.07, 0.17), (0.05, 0.25), (0.0, 0.27)], (q[0], q[1], q[2] + 0.38), FER, 6)
    m.revolution([(0.0, -0.08), (0.05, -0.04), (0.09, 0.02)], q, FER, 6)


def _reverbere(m, x, y, h=3.4):
    """Bec de gaz, sur son candélabre de fonte."""
    m.revolution([(0.24, 0.0), (0.24, 0.1), (0.13, 0.22), (0.1, 0.8), (0.12, 0.86), (0.055, 0.95), (0.045, h - 0.1), (0.1, h)], (x, y, 0.05), FER, 8)
    m.barre((x - 0.26, y, h - 0.35), (x + 0.26, y, h - 0.35), 0.022, FER, 4)
    m.revolution([(0.09, 0.0), (0.2, 0.46), (0.0, 0.48)], (x, y, h + 0.05), "lumiere_chaude", 6)
    m.revolution([(0.25, 0.0), (0.24, 0.04), (0.08, 0.22), (0.05, 0.32), (0.0, 0.36)], (x, y, h + 0.52), FER, 6)


def _grille(m, a, b, h=1.15, pas=0.2, muret=0.3):
    """Grille de fer sur un muret de pierre."""
    L = math.dist(a, b)
    P = lambda t, z: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z)
    (tx, ty) = ((L, 0.24) if abs(b[0] - a[0]) > abs(b[1] - a[1]) else (0.24, L))
    if muret:
        m.boite(P(0.5, muret * 0.5), (tx, ty, muret), PIERRE, 0.02)
    for z in (muret + 0.12, h - 0.14):
        m.barre(P(0, z), P(1, z), 0.024, FER, 4)
    n = max(2, int(L / pas))
    for i in range(n + 1):
        m.barre(P(i / n, muret), P(i / n, h), 0.016, FER, 4, 0.006)


def _devanture(m, x, f, l, h=2.75, montants=3, piece=0, bandeau=PEINT, soubassement=0.5):
    """Vitrine de fonte et de verre, posée sur la façade (plan f) : soubassement peint, colonnettes, bandeau d'enseigne."""
    c = cotes(x, f + 0.5, l, 1.0)[0]
    _sur(m, c, 0.0, soubassement * 0.5 + 0.03, l, soubassement, 0.16, 0.16, bandeau)
    _sur(m, c, 0.0, soubassement + 0.05, l + 0.06, 0.08, 0.24, 0.24, PIERRE)
    hv = h - soubassement - 0.1
    for i in range(montants):
        w = l / montants
        t = -l * 0.5 + w * (i + 0.5)
        commun.vitre_sur_cote(m, c, t, soubassement + 0.09 + hv * 0.5, w - 0.06, hv, 0.1, "vitre_fenetre", (piece + i * 5) % 16)
        _sur(m, c, t, soubassement + 0.09 + hv * 0.78, w, 0.05, 0.14, 0.05, bandeau)
    for i in range(montants + 1):
        t = -l * 0.5 + l * i / montants
        m.barre(commun._P(c, t, soubassement + 0.08, 0.14), commun._P(c, t, h, 0.14), 0.045, FER, 7)
        m.revolution([(0.05, 0.0), (0.11, 0.12), (0.11, 0.17)], commun._P(c, t, h - 0.17, 0.14), FER, 7)
    _sur(m, c, 0.0, h + 0.24, l + 0.1, 0.48, 0.2, 0.2, bandeau)
    _sur(m, c, 0.0, h + 0.52, l + 0.24, 0.1, 0.32, 0.32, PIERRE)
    for z in (h + 0.08, h + 0.4):
        _sur(m, c, 0.0, z, l - 0.1, 0.035, 0.225, 0.03, "bronze")
    n = int(l / 0.34)
    for i in range(n):                                                              # les lettres de l'enseigne, de loin
        if i % 5 != 4:
            _sur(m, c, (i - (n - 1) * 0.5) * 0.3, h + 0.24, 0.17, 0.19, 0.225, 0.03, "bronze")


def _marquise(m, x, f, z, l, s=1.2):
    """Auvent de verre et de fer au-dessus d'une porte."""
    for (h, e) in ((0.0, 0.0), (-0.015, 0.0)):
        m.face([(x - l * 0.5, f, z + 0.42 + h), (x + l * 0.5, f, z + 0.42 + h), (x + l * 0.5, f - s, z + h), (x - l * 0.5, f - s, z + h)], "vitre", (0, 0, 1 if h == 0.0 else -1))
    n = max(2, int(l / 0.5))
    for i in range(n + 1):
        q = x - l * 0.5 + l * i / n
        m.barre((q, f, z + 0.43), (q, f - s, z), 0.022, FER, 4)
    m.boite((x, f - s, z - 0.04), (l + 0.08, 0.05, 0.16), FER)
    for e in (-1, 1):
        m.barre((x + e * l * 0.42, f, z - 0.35), (x + e * l * 0.42, f - s * 0.8, z), 0.03, FER, 5)
        m.barre((x + e * l * 0.42, f, z + 1.1), (x + e * l * 0.42, f - s * 0.9, z + 0.06), 0.014, FER, 4)


def _cheminee_ronde(m, x, y, z1, r=0.55, socle=1.5, z0=0.0):
    """Haute cheminée d'usine : socle carré, fût de brique qui s'amincit, bagues de pierre, cercles de fer."""
    m.boite((x, y, z0 + socle * 0.5), (r * 2.5, r * 2.5, socle), BRIQUE)
    m.boite((x, y, z0 + socle), (r * 2.7, r * 2.7, 0.16), PIERRE, 0.02)
    (a, h) = (z0 + socle + 0.08, z1 - z0 - socle - 0.08)
    k = lambda t: r * (1.0 - 0.34 * t)
    m.revolution([(k(0.0), 0.0), (k(0.3), h * 0.3), (k(0.6), h * 0.6), (k(0.9), h * 0.9)], (x, y, a), BRIQUE, 14)
    m.revolution([(k(0.9), 0.0), (k(0.9) + 0.1, h * 0.03), (k(0.9) + 0.12, h * 0.07), (k(0.9) + 0.04, h * 0.08), (k(1.0) + 0.04, h * 0.1), (k(1.0) * 0.7, h * 0.1), (k(1.0) * 0.68, h * 0.02)], (x, y, a + h * 0.9), BRIQUE, 14)
    m.cylindre((x, y, z1 - h * 0.05), k(1.0) * 0.7, 0.04, "ombre", 12)
    m.cylindre((x, y, a + h * 0.9), k(0.9) + 0.09, 0.12, PIERRE, 14)
    for t in (0.2, 0.42, 0.64):
        m.cylindre((x, y, a + h * t), k(t) + 0.025, 0.07, FER, 14)
    for i in range(int(h / 0.45)):                                                   # les échelons
        q = a + 0.3 + 0.45 * i
        e = k((q - a) / h)
        if q < z1 - 0.9:
            m.barre((x - 0.13, y - e - 0.07, q), (x + 0.13, y - e - 0.07, q), 0.016, FER, 4)


def _sheds(m, x, y, W, D, z, n, h=1.35):
    """Toits en dents de scie : un pan de zinc, un pan de verre tourné vers la gauche."""
    w = W / n
    for i in range(n):
        a = x - W * 0.5 + w * i
        m.loft([[(a, q, z), (a, q, z + h), (a + w, q, z)] for q in (y - D * 0.5, y + D * 0.5)], "zinc")
        for s in (-1, 1):                                                           # les pignons, en brique
            q = y + s * D * 0.5
            m.loft([[(a, q + s * e, z), (a, q + s * e, z + h + 0.06), (a + w, q + s * e, z + 0.06), (a + w, q + s * e, z)] for e in (0.0, 0.07)], BRIQUE)
            m.barre((a, q + s * 0.03, z + h + 0.08), (a + w, q + s * 0.03, z + 0.1), 0.07, PIERRE, 4)
        k = 7
        for j in range(k):
            (b0, b1) = (y - D * 0.5 + D * j / k + 0.05, y - D * 0.5 + D * (j + 1) / k - 0.05)
            m.face([(a - 0.02, b0, z + 0.16), (a - 0.02, b1, z + 0.16), (a - 0.02, b1, z + h - 0.1), (a - 0.02, b0, z + h - 0.1)], "vitre", (-1, 0, 0))
        for j in range(k + 1):
            m.boite((a - 0.03, y - D * 0.5 + D * j / k, z + h * 0.5), (0.05, 0.05, h), FER)
        m.boite((a - 0.02, y, z + h), (0.1, D, 0.08), FER)


def _lessive(m, a, b, h=2.1, toiles=("lin", "guede", "lin", "camp")):
    """La lessive, sur sa corde ; a et b : ses deux poteaux."""
    for q in (a, b):
        m.barre((*q, 0.0), (*q, h + 0.1), 0.045, "bois_taille", 5)
    m.barre((*a, h), (*b, h), 0.012, "corde", 4)
    (ux, uy) = ((b[0] - a[0]), (b[1] - a[1]))
    n = len(toiles)
    for (i, t) in enumerate(toiles):
        (u, v) = ((i + 0.16) / n, (i + 0.84) / n)
        g = [(a[0] + ux * k, a[1] + uy * k, z) for (k, z) in ((u, h - 0.02), (v, h - 0.02), (v, h - 1.0 + 0.12 * (i % 2)), (u, h - 1.0 + 0.12 * (i % 2)))]
        for s in (-1, 1):
            m.face([(q[0] - uy * 0.002 * s, q[1] + ux * 0.002 * s, q[2]) for q in g], t, (-uy * s, ux * s, 0))


# --- Les maisons ------------------------------------------------------------------------------------------------

def logis(m, d, r, etages=1):
    """Trois maisons ouvrières en bande : même porte, mêmes fenêtres, une rangée de pots de cheminée ; trois courettes."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    x, W, D, h1 = 0.0, 9.96, 5.7, 2.95
    y = -4.86 + D * 0.5
    f = y - D * 0.5
    z = h1 + sum(2.6 if e == 0 else 2.45 for e in range(etages))
    _corps(m, x, y, W, D, 0.0, z)
    m.boite((x, y, 0.18), (W, D + 0.1, 0.36), PIERRE, 0.02)
    C = cotes(x, y, W, D)
    for i in range(3):
        t = (i - 1) * 3.32
        _porte(m, C[0], t - 0.95, 0.88, 2.05, mat=(PEINT, "bois_sombre", PEINT)[i])
        _fenetre(m, C[0], t + 0.62, 0.95, 1.15, 1.5, 4 * i + 1)
        p.huis(m, C[1], t - 0.9, 0.85, 1.95, PEINT, BLANC, 0.1, z=0.06, bord=0.1)
        p.fen(m, C[1], t + 0.6, 1.05, 0.9, 1.2, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=5 * i + 2, appui=PIERRE)
        q = h1
        for e in range(etages):
            h = 2.6 if e == 0 else 2.45
            for (k, s) in enumerate((-0.8, 0.8)):
                _fenetre(m, C[0], t + s, q + 0.55, 0.82, 1.42, 3 * i + 7 * e + k)
            p.fen(m, C[1], t, q + 0.6, 0.9, 1.3, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=2 * i + 5 * e + 8, appui=PIERRE)
            q += h
    q = h1
    for e in range(etages):
        _cordon(m, x, y, W - 0.02, D, q, 0.05, 0.14)
        q += 2.6 if e == 0 else 2.45
    _corniche(m, x, y, W - 0.1, D, z + 0.06, 15, 0.16)
    ht = 2.25
    p.toit(m, x, y, W - 0.44, D, z + 0.08, ht, "ardoise", 0.12, 0.12, "X")
    _pignons(m, x, y, W, D, z, ht)
    m.boite((x, y, z + ht + 0.2), (W - 0.5, 0.14, 0.12), "argile")
    for s in (-1, 1):                                                                # les murs coupe-feu et leurs cheminées
        q = x + s * 1.66
        m.loft([[(q + a, yy, zz) for (yy, zz) in ((y - D * 0.5 - 0.02, z + 0.2), (y + D * 0.5 + 0.02, z + 0.2), (y, z + ht + 0.36))] for a in (-0.11, 0.11)], BRIQUE)
        _souche(m, q, y, z + ht - 0.7, z + ht + 1.0, 1.9, 4)
        _souche(m, x + s * 4.62, y, z + ht - 0.7, z + ht + 1.0, 1.9, 4)
        m.barre((q, f - 0.07, 0.2), (q, f - 0.07, z - 0.35), 0.05, "zinc", 6)        # les descentes
    _lanterne(m, C[0], 1.66, 3.05)
    p.banniere(m, -1.66, f - 0.42, 4.9, 0.5, 0.95, (1, 0))
    m.barre((-1.66, f, 4.93), (-1.66, f - 0.8, 4.93), 0.03, FER, 5)
    for s in (-1, 1):                                                                # les courettes
        m.boite((s * 1.66, 2.9, 0.75), (0.16, 3.9, 1.5), BRIQUE)
        m.boite((s * 1.66, 2.9, 1.53), (0.26, 3.94, 0.1), PIERRE)
    for i in range(3):
        t = (i - 1) * 3.32
        m.boite((t + 0.95, 4.35, 0.95), (1.05, 0.95, 1.9), BRIQUE)
        m.loft([[(t + 0.36, q, 1.9), (t + 1.54, q, 1.9), (t + 1.54, q, 2.0), (t + 0.36, q, 2.2)] for q in (3.78, 4.9)], "zinc")
        m.boite((t + 0.95, 3.87, 0.85), (0.6, 0.05, 1.6), PEINT)
    _lessive(m, (-4.6, 2.3), (-2.1, 3.3))
    _tonneau(m, 0.0, 1.5)
    p.tas_bois(m, r, -0.7, 4.2, 1.1, True, 90)
    _choux(m, r, 3.0, 2.7, 3, 4, 0.36)


def logis_b(m, d, r, etages=1):
    """Un immeuble de rapport : rez-de-chaussée de pierre, étages de brique et de pierre, balcon filant, comble de zinc."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    x, W, D, h1 = 0.0, 9.96, 5.9, 3.1
    y = -4.86 + D * 0.5
    f = y - D * 0.5
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    C = cotes(x, y, W, D)
    for k in range(5):                                                               # les refends
        _sur(m, C[0], 0.0, 0.62 + 0.52 * k, W, 0.022, 0.02, 0.03, "ombre")
    m.boite((x, y, 0.2), (W, D + 0.12, 0.4), PIERRE, 0.03)
    _porte(m, C[0], 0.0, 1.35, 2.25, 0.1, "bois_sombre", 1)
    for (k, t) in enumerate((-3.75, -2.0, 2.0, 3.75)):
        p.fen(m, C[0], t, 0.85, 1.0, 1.75, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=3 * k + 2, appui=PIERRE)
        _sur(m, C[0], t, 2.82, 0.26, 0.4, 0.12, 0.13, PIERRE)
    _rang(m, C[1], 0.95, 4, 0.8, 1.4, 5)
    z = h1
    for e in range(etages):
        h = 2.85 if e == 0 else 2.55
        _corps(m, x, y, W, D, z, h)
        _cordon(m, x, y, W - 0.02, D, z, 0.08, 0.2)
        for i in range(5):
            t = -4.0 + 2.0 * i
            _fenetre(m, C[0], t, z + (0.32 if e == 0 else 0.55), 0.95, h - (0.95 if e == 0 else 1.15), 2 + 4 * e + 3 * i, True)
            p.fen(m, C[1], t * 0.9, z + 0.6, 0.8, h - 1.3, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=9 + e + i, appui=PIERRE)
        for t in (-4.8, -3.0, -1.0, 1.0, 3.0, 4.8):                                   # les chaînes de pierre
            _sur(m, C[0], t, z + h * 0.5, 0.3, h, 0.05, 0.07, PIERRE)
        if e == 0:
            _balcon(m, C[0], 0.0, z + 0.1, 9.7, 0.6, 7)
        elif e == 1:
            for i in range(5):
                _balcon(m, C[0], -4.0 + 2.0 * i, z + 0.42, 1.2, 0.22, 1)
        z += h
    _corniche(m, x, y, W - 0.1, D, z + 0.06, None, 0.26)
    zt = _comble(m, x, y, W, D, z + 0.14, 2.0, 0.7)
    for (i, t) in enumerate((-4.0, -2.0, 0.0, 2.0, 4.0)):
        _mansarde(m, t * 0.95, f + 0.1, z + 0.2, 0.75, 1.15, 5 * i + 3, i % 2 == 0)
        m.boite((t * 0.95, y + D * 0.5 - 0.35, z + 1.05), (0.95, 0.7, 1.3), "zinc", 0.01)
        p.fen(m, cotes(t * 0.95, y + D * 0.5 - 0.35, 0.95, 0.7)[1], 0.0, z + 0.55, 0.62, 0.95, BLANC, ep=0.06, bord=0.06, croix=(1, 0), piece=4 * i + 1)
    for s in (-1, 1):
        _souche(m, x + s * 4.66, y, zt - 0.3, zt + 1.75, 2.5, 6)
    _souche(m, x + 1.0, y + 0.9, zt - 0.1, zt + 1.5, 1.3, 3, 0.5)
    _lanterne(m, C[0], -1.05, 2.45, 0.6)
    _lanterne(m, C[0], 1.05, 2.45, 0.6)
    for s in (-1, 1):
        p.banniere(m, s * 3.0, f - 0.12, h1 + 2.75, 0.45, 1.25)
    m.boite((-3.3, 1.9, 1.35), (3.1, 1.9, 2.7), BRIQUE)                                # sur la cour : la remise et son toit de zinc
    m.loft([[(-4.86, q, 2.7), (-1.72, q, 2.7), (-1.72, q, 2.8), (-4.86, q, 3.2)] for q in (0.98, 2.92)], "zinc")
    R = cotes(-3.3, 1.9, 3.1, 1.9)
    _sur(m, R[1], 0.0, 1.05, 1.9, 2.05, 0.05, 0.05, PEINT)
    for t in (-0.48, 0.48):
        _sur(m, R[1], t, 1.05, 0.06, 2.0, 0.08, 0.04, "bois_sombre")
    m.revolution([(0.2, 0.0), (0.2, 0.08), (0.1, 0.16), (0.09, 1.0), (0.13, 1.06), (0.07, 1.2), (0.0, 1.28)], (0.6, 2.1, 0.05), FER, 8)   # la pompe
    m.barre((0.6, 2.1, 1.0), (0.6, 2.5, 0.92), 0.04, FER, 5)
    m.barre((0.6, 2.05, 1.12), (0.6, 1.6, 0.75), 0.022, FER, 4)
    m.boite((0.6, 2.62, 0.22), (0.6, 0.5, 0.36), PIERRE, 0.03)
    m.boite((0.6, 2.62, 0.39), (0.48, 0.38, 0.03), "eau")
    _parterre(m, 2.9, 3.6, 3.4, 2.0, 1)
    _buis(m, r, -4.2, 4.2, 0.36)
    _tonneau(m, -1.2, 4.3)
    _tonneau(m, -0.7, 4.4, 0.25, 0.66)


def _oriel(m, c, t, z0, z1, l=1.7, s=0.62, niveaux=((0.9, 1.6),), piece=0):
    """Avancée vitrée à trois pans, de bas en haut de la façade."""
    a = l * 0.5
    g = [(t - a, 0.0), (t - a * 0.55, s), (t + a * 0.55, s), (t + a, 0.0)]
    m.loft([[commun._P(c, q, z, e) for (q, e) in g] for z in (z0, z1)], BRIQUE)
    for z in (z0 + 0.12, z1):
        h = [(t - a - 0.08, 0.0), (t - a * 0.55 - 0.06, s + 0.08), (t + a * 0.55 + 0.06, s + 0.08), (t + a + 0.08, 0.0)]
        m.loft([[commun._P(c, q, z + k, e) for (q, e) in h] for k in (-0.1, 0.1)], PIERRE)
    for (i, (z, hf)) in enumerate(niveaux):
        commun.vitre_sur_cote(m, c, t, z + hf * 0.5, l * 0.42, hf, s + 0.02, "vitre_fenetre", (piece + 3 * i) % 16)
        commun.cadre(m, c, t, z + hf * 0.5, l * 0.42, hf, 0.07, s, s + 0.06, BLANC)
        _sur(m, c, t, z + hf * 0.5, l * 0.42, 0.05, s + 0.05, 0.05, BLANC)
        for e in (-1, 1):                                                           # les pans de côté
            (q0, s0, q1, s1) = (t + e * a * 0.93, s * 0.16, t + e * a * 0.62, s * 0.84)
            n = [u - v for (u, v) in zip(commun._P(c, t + e, 0, 0.7), commun._P(c, t, 0, 0))]
            g = [commun._P(c, q0, z, s0), commun._P(c, q1, z, s1), commun._P(c, q1, z + hf, s1), commun._P(c, q0, z + hf, s0)]
            o = [0.03 * k for k in n]
            m.face([tuple(v + w for (v, w) in zip(k, o)) for k in g], "vitre_fenetre", tuple(n), commun.uv_piece(piece + i + 5 + e))
            for (u, v) in ((0, 1), (1, 2), (2, 3), (3, 0)):
                m.barre(tuple(k + w for (k, w) in zip(g[u], o)), tuple(k + w for (k, w) in zip(g[v], o)), 0.045, BLANC, 4)


def maison(m, d, r, etages=1):
    """La maison bourgeoise que l'on bâtit soi-même : deux avancées vitrées, un pignon, une véranda sur le jardin."""
    p.sol(m, r, 4.7, 4.6, "sol", irreg=0.05)
    _dallage(m, r, 4.2, 4.2, 1.2)
    x, W, D, h1 = 0.0, 9.9, 5.2, 3.05
    y = -4.36 + D * 0.5
    f = y - D * 0.5
    H = [2.7, 2.45, 2.35][:etages]
    z = h1 + sum(H)
    _corps(m, x, y, W, D, 0.0, z)
    m.boite((x, y, 0.22), (W, D + 0.1, 0.44), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    niveaux, q = [(0.85, 1.65)], h1
    for h in H:
        niveaux.append((q + 0.6, h - 1.15))
        q += h
    for (i, s) in enumerate((-1, 1)):
        _oriel(m, C[0], s * 3.0, 0.02, z - 0.35, 2.5, 0.48, niveaux, 4 * i)
    _porte(m, C[0], 0.0, 1.15, 2.2, 0.16, PEINT, 2)
    for s in (-1, 1):
        m.cylindre((x + s * 0.95, f - 0.36, 1.45), 0.1, 2.5, PIERRE, 10, 0.085)
        m.boite((x + s * 0.95, f - 0.36, 0.14), (0.3, 0.3, 0.28), PIERRE, 0.02)
    m.boite((x, f - 0.24, 2.92), (2.4, 0.5, 0.26), PIERRE, 0.03)
    q = h1
    for (e, h) in enumerate(H):
        _cordon(m, x, y, W - 0.02, D, q + 0.02, 0.06, 0.16)
        _fenetre(m, C[0], 0.0, q + 0.58, 1.05, h - 1.12, 6 + 3 * e, True)
        _rang(m, C[1], q + 0.62, 5, 0.85, h - 1.2, 8 + e)
        q += h
    _corniche(m, x, y, W - 0.1, D, z + 0.06, None, 0.18)
    ht = 2.7
    p.toit(m, x, y, W - 0.44, D, z + 0.1, ht, "ardoise", 0.14, 0.12, "X")
    _pignons(m, x, y, W, D, z, ht)
    for (i, s) in enumerate((-1, 1)):                                                 # deux pignons sur la rue
        X = x + s * 3.0
        m.loft([[(X - 1.3, q, z + 0.1), (X + 1.3, q, z + 0.1), (X, q, z + 2.0)] for q in (f - 0.05, f + 0.2)], BRIQUE)
        for e in (-1, 1):
            m.barre((X + e * 1.42, f - 0.06, z + 0.06), (X, f - 0.06, z + 2.12), 0.09, BLANC, 4)
        p.toit(m, X, f + 1.0, 2.5, 2.2, z + 0.1, 1.9, "ardoise", 0.12, 0.1, "Y")
        m.barre((X, f - 0.1, z + 1.9), (X, f - 0.1, z + 2.75), 0.035, FER, 4)
        L = cotes(X, f + 0.45, 2.0, 1.0)[0]
        _fenetre(m, L, 0.0, z + 0.4, 0.6, 0.75, 7 * i + 3)
        _souche(m, x + s * 4.6, y, z + 1.3, z + ht + 1.1, 1.5, 3)
    m.boite((x, y, z + ht + 0.16), (W - 0.5, 0.12, 0.14), "argile")
    _lanterne(m, C[0], 1.3, 2.3, 0.55)
    p.banniere(m, -1.3, f - 0.45, 4.6, 0.5, 0.95, (1, 0))
    m.barre((-1.3, f, 4.63), (-1.3, f - 0.8, 4.63), 0.03, FER, 5)
    g = y + D * 0.5                                                                  # la véranda, de fer et de verre
    (vx, vl, vp, vh) = (-1.6, 4.6, 1.9, 2.3)
    m.boite((vx, g + vp * 0.5, 0.3), (vl, vp, 0.6), BRIQUE)
    m.boite((vx, g + vp * 0.5, 0.62), (vl + 0.08, vp + 0.08, 0.08), PIERRE)
    V = cotes(vx, g + vp * 0.5, vl, vp)
    for (k, n) in ((1, 6), (2, 3), (3, 3)):
        w = V[k][2] / n
        for i in range(n):
            t = -V[k][2] * 0.5 + w * (i + 0.5)
            commun.vitre_sur_cote(m, V[k], t, 0.66 + (vh - 0.66) * 0.5, w - 0.04, vh - 0.66, 0.0, "vitre")
            _sur(m, V[k], t + w * 0.5, 0.66 + (vh - 0.66) * 0.5, 0.05, vh - 0.66, 0.03, 0.05, BLANC)
        _sur(m, V[k], 0.0, vh, V[k][2] + 0.06, 0.09, 0.05, 0.08, BLANC)
        _sur(m, V[k], 0.0, vh - 0.5, V[k][2], 0.05, 0.03, 0.05, BLANC)
    m.loft([[(q, g, vh), (q, g + vp, vh), (q, g + vp, vh + 0.03), (q, g, vh + 0.75)] for q in (vx - vl * 0.5, vx + vl * 0.5)], "vitre")
    for i in range(8):
        q = vx - vl * 0.5 + vl * i / 7
        m.barre((q, g, vh + 0.78), (q, g + vp, vh + 0.05), 0.025, BLANC, 4)
    p.huis(m, C[1], 2.4, 0.95, 2.05, PEINT, BLANC, 0.1, z=0.08, bord=0.1)
    _parterre(m, -1.6, 3.75, 5.2, 1.5, 2)
    _choux(m, r, 3.2, 3.6, 4, 4, 0.38)
    _tonneau(m, 4.4, 1.6)


# --- Les boutiques ----------------------------------------------------------------------------------------------

def _commerce(m, r, etages, piece, stores, etalage):
    """Rez-de-chaussée tout en vitrines, étages de brique à chaînes de pierre, comble de zinc. Rend (y, D, z, côtés)."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    x, W, D, h1 = 0.0, 9.96, 5.7, 3.5
    y = -4.72 + D * 0.5
    f = y - D * 0.5
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    C = cotes(x, y, W, D)
    for (i, s) in enumerate((-1, 1)):
        _devanture(m, s * 3.0, f, 3.5, 2.75, 3, piece + 3 * i)
        if stores:
            _raies(m, s * 3.0 - 1.85, s * 3.0 + 1.85, f - 0.22, 2.86, f - 1.12, 2.3, stores[i], 10)
    _sur(m, C[0], 0.0, 1.7, 2.0, 3.4, 0.05, 0.06, PEINT)                             # l'entrée, entre les deux vitrines
    for s in (-1, 1):
        commun.vitre_sur_cote(m, C[0], s * 0.32, 1.5, 0.52, 1.6, 0.075, "vitre_fenetre", piece + 6 + s)
        _sur(m, C[0], s * 0.32, 0.4, 0.5, 0.45, 0.08, 0.04, "bois_sombre")
        _sur(m, C[0], s * 0.86, 1.7, 0.26, 3.4, 0.14, 0.15, PIERRE)
    commun.vitre_sur_cote(m, C[0], 0.0, 2.75, 1.2, 0.5, 0.075, "vitre_fenetre", piece + 2)
    _sur(m, C[0], 0.0, 3.3, 2.1, 0.22, 0.22, 0.22, PIERRE)
    _sur(m, C[0], 0.0, 0.07, 1.4, 0.14, 0.28, 0.28, PIERRE)
    p.huis(m, C[1], 1.6, 1.3, 2.1, PEINT, BLANC, 0.1, z=0.06, bord=0.12)
    for t in (-3.4, -1.2, 3.7):
        p.fen(m, C[1], t, 1.05, 0.9, 1.3, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=int(t) + 7, appui=PIERRE)
    z = h1
    for e in range(etages):
        h = 2.75 if e == 0 else 2.45
        _corps(m, x, y, W, D, z, h)
        _cordon(m, x, y, W - 0.02, D, z, 0.1, 0.2)
        for i in range(3):                                                           # trois larges baies d'atelier
            t = -3.25 + 3.25 * i
            p.fen(m, C[0], t, z + 0.55, 2.2, h - 1.15, BLANC, ep=0.08, bord=0.08, croix=(3, 1), piece=piece + 4 * i + 5 * e)
            _sur(m, C[0], t, z + 0.42, 2.6, 0.12, 0.17, 0.17, PIERRE)
            _sur(m, C[0], t, z + h - 0.4, 2.6, 0.3, 0.07, 0.09, PIERRE)
            _sur(m, C[0], t, z + h - 0.36, 0.26, 0.42, 0.13, 0.14, PIERRE)
        for t in (-4.78, -1.62, 1.62, 4.78):
            _sur(m, C[0], t, z + h * 0.5, 0.36, h, 0.08, 0.1, PIERRE)
        _rang(m, C[1], z + 0.65, 4, 0.85, h - 1.25, 7 + e)
        z += h
    _corniche(m, x, y, W - 0.1, D, z + 0.06, None, 0.24)
    zt = _comble(m, x, y, W, D, z + 0.14, 1.9, 0.7)
    for (i, t) in enumerate((-3.25, 0.0, 3.25)):
        _mansarde(m, t, f + 0.1, z + 0.2, 1.05, 1.1, piece + 5 * i, i == 1)
    for s in (-1, 1):
        _souche(m, x + s * 4.66, y + 0.3, zt - 0.3, zt + 1.6, 1.9, 4)
    return (y, D, z, C)


def boutique(m, d, r, etages=1):
    """Le magasin de nouveautés : robes et draps en vitrine, toiles rayées ; derrière, les ballots et la voiture à bras."""
    (y, D, z, C) = _commerce(m, r, etages, 1, ("camp", "guede"), "draps")
    f = y - D * 0.5
    for s in (-1, 1):                                                                # sur le trottoir : les coupons
        m.boite((s * 3.0, f - 0.42, 0.62), (2.3, 0.32, 0.07), "bois_taille", 0.01)
        for e in (-1, 1):
            m.boite((s * 3.0 + e * 1.0, f - 0.42, 0.31), (0.08, 0.28, 0.6), "bois_sombre")
        _draps(m, s * 3.0, f - 0.42, 0.66, 6, 0.3)
    p.banniere(m, 1.62, f - 0.55, 5.95, 0.6, 1.15, (1, 0))
    m.barre((1.62, f, 5.98), (1.62, f - 0.95, 5.98), 0.03, FER, 5)
    _lanterne(m, C[0], -1.62, 3.75, 0.7)
    for (a, b, c, t) in ((-3.9, 3.0, 0.2, "camp"), (-3.5, 3.05, 0.2, "lin"), (-3.7, 3.02, 0.46, "guede"), (-3.8, 4.1, 0.2, "lin")):
        _ballot(m, a, b, c, 0.95, t, math.pi * 0.5)
    for (a, b, q) in ((-1.9, 4.1, 0.1), (-1.0, 4.2, 0.0), (-1.45, 4.1, 0.2)):
        _coffre(m, a, b, q, **({"z": 0.55} if q == 0.2 else {}))
    m.boite((2.6, 3.0, 0.72), (1.9, 1.05, 0.1), "bois_taille", 0.01)                   # la voiture à bras
    for s in (-1, 1):
        m.boite((2.6, 3.0 + s * 0.5, 0.92), (1.9, 0.05, 0.32), PEINT)
        _roue(m, 2.6, 3.0 + s * 0.66, 0.55, 0.5)
        m.barre((3.5, 3.0 + s * 0.4, 0.74), (4.75, 3.0 + s * 0.3, 0.9), 0.035, "bois_taille", 5)
    _ballot(m, 2.4, 3.0, 0.98, 0.9, "guede", math.pi * 0.5)


def boutique_b(m, d, r, etages=1):
    """La pharmacie et l'épicerie : bocaux de couleur en vitrine, globes de verre éclairés, conserves et sacs dans la cour."""
    (y, D, z, C) = _commerce(m, r, etages, 8, None, "pots")
    f = y - D * 0.5
    _bocaux(m, -3.0, f - 0.17, 0.6, 9, 3.2)
    for (i, t) in enumerate((2.0, 2.65, 3.3, 3.95)):                                  # de l'autre côté : les pyramides de boîtes
        for k in range(3):
            for j in range(3 - k):
                m.cylindre((t + (j - (2 - k) * 0.5) * 0.17, f - 0.17, 0.68 + 0.17 * k), 0.075, 0.15, ("camp", "cuivre", "guede", "bronze")[i], 9)
    for (t, coul) in ((-0.86, "guede"), (0.86, "camp")):                             # les globes
        m.barre((t, f, 3.75), (t, f - 0.7, 3.75), 0.028, FER, 5)
        m.sphere((t, f - 0.68, 3.45), 0.2, "lumiere_chaude", 10, 7)
        m.cylindre((t, f - 0.68, 3.68), 0.1, 0.1, FER, 8)
        m.cylindre((t, f - 0.68, 3.45), 0.212, 0.07, coul, 10)
    p.banniere(m, -1.62, f - 0.55, 5.95, 0.6, 1.15, (1, 0))
    m.barre((-1.62, f, 5.98), (-1.62, f - 0.95, 5.98), 0.03, FER, 5)
    m.boite((2.9, 2.35, 1.25), (3.6, 2.0, 2.5), BRIQUE)                                # le laboratoire, au toit de verre
    L = cotes(2.9, 2.35, 3.6, 2.0)
    _rang(m, L[1], 0.95, 3, 0.75, 1.1, 3)
    m.loft([[(q, 1.35, 2.5), (q, 3.35, 2.5), (q, 2.35, 3.3)] for q in (1.12, 4.68)], "vitre")
    for i in range(7):
        q = 1.12 + 3.56 * i / 6
        for s in (-1, 1):
            m.barre((q, 2.35 + s * 1.02, 2.5), (q, 2.35, 3.33), 0.028, FER, 4)
    m.barre((1.05, 2.35, 3.34), (4.75, 2.35, 3.34), 0.04, FER, 4)
    m.barre((1.4, 3.1, 2.3), (1.4, 3.1, 4.1), 0.09, "zinc", 7)
    for (a, b, c) in ((-3.9, 3.0, 0.05), (-3.4, 3.1, 0.05), (-3.65, 3.05, 0.5), (-2.8, 3.0, 0.05)):
        _sac(m, r, a, b, c, 0.32)
    for (a, b) in ((-4.3, 4.3), (-3.7, 4.4), (-3.1, 4.3)):
        _tonneau(m, a, b)
    for (a, b, q) in ((-1.6, 4.2, 0.1), (-0.6, 4.25, 0.0)):
        _coffre(m, a, b, q)


# --- Les fermes ------------------------------------------------------------------------------------------------

def _porte_charretiere(m, c, t, l, h, mat=PEINT):
    """Porte de grange à deux vantaux, sur son rail, sous un linteau de pierre."""
    _sur(m, c, t, h * 0.5 + 0.04, l, h, 0.02, 0.03, "ombre")
    for s in (-1, 1):
        q = t + s * l * 0.27
        _sur(m, c, q, h * 0.5 + 0.06, l * 0.5, h - 0.06, 0.08, 0.05, mat)
        for (z, e) in ((0.35, 0.12), (h * 0.5, 0.12), (h - 0.2, 0.12)):
            _sur(m, c, q, z, l * 0.5, e, 0.11, 0.04, BLANC)
        m.barre(commun._P(c, q - l * 0.22, 0.42, 0.1), commun._P(c, q + l * 0.22, h * 0.5 - 0.06, 0.1), 0.035, BLANC, 4)
        m.barre(commun._P(c, q + l * 0.22, h * 0.5 + 0.06, 0.1), commun._P(c, q - l * 0.22, h - 0.26, 0.1), 0.035, BLANC, 4)
    _sur(m, c, t, h + 0.2, l + 0.7, 0.28, 0.1, 0.12, PIERRE)
    m.barre(commun._P(c, t - l * 0.62, h + 0.06, 0.13), commun._P(c, t + l * 0.62, h + 0.06, 0.13), 0.03, FER, 4)


def fermette(m, d, r):
    """La ferme de brique le long de la route : le logis, la grange à sa grande porte peinte, un toit d'ardoise."""
    p.sol(m, r, 2.95, 2.95, "terre_battue", irreg=0.05)
    x, y, W, D, h = 0.0, -0.2, 9.96, 5.0, 3.1
    f = y - D * 0.5
    _corps(m, x, y, W, D, 0.0, h)
    m.boite((x, y, 0.2), (W, D + 0.08, 0.4), PIERRE, 0.02)
    C = cotes(x, y, W, D)
    _porte(m, C[0], -2.2, 0.95, 2.05, mat=PEINT, marches=1, imposte=False)
    for (k, t) in enumerate((-3.9, -0.6)):
        _fenetre(m, C[0], t, 0.95, 0.95, 1.35, 3 + 5 * k)
    _porte_charretiere(m, C[0], 2.95, 2.5, 2.45)
    for (k, t) in enumerate((-3.4, -1.0, 1.4, 3.8)):
        p.fen(m, C[1], t, 1.05, 0.8, 1.1, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=3 * k + 6, appui=PIERRE)
    _corniche(m, x, y, W - 0.1, D, h + 0.04, 16, 0.12)
    ht = 2.3
    p.toit(m, x, y, W - 0.44, D, h + 0.06, ht, "ardoise", 0.14, 0.12, "X")
    _pignons(m, x, y, W, D, h, ht)
    m.boite((x, y, h + ht + 0.2), (W - 0.5, 0.13, 0.12), "argile")
    m.boite((0.95, y, h + 1.2), (0.24, D - 0.2, 0.1), BRIQUE)
    m.loft([[(0.95 + a, yy, zz) for (yy, zz) in ((y - D * 0.5, h + 0.2), (y + D * 0.5, h + 0.2), (y, h + ht + 0.36))] for a in (-0.11, 0.11)], BRIQUE)
    for (i, t) in enumerate((-3.9, -2.2, -0.6)):
        _mansarde(m, t, f + 0.25, h + 0.16, 0.6, 0.78, 6 + i, i == 1, prof=1.2)
    _souche(m, -4.62, y, h + 0.9, h + ht + 1.05, 1.0, 2)
    _souche(m, 0.6, y, h + 1.4, h + ht + 1.05, 1.0, 2)
    m.revolution([(0.34, 0.0), (0.3, 0.1), (0.3, 0.5), (0.42, 0.56), (0.05, 0.86), (0.0, 1.1)], (3.0, y, h + ht + 0.1), "zinc", 8)   # l'aérateur de la grange
    p.banniere(m, 1.3, f - 0.1, 2.9, 0.4, 0.75)
    _bois(m, -2.6, 2.62, 0.9)
    for (a, b) in ((2.2, 2.62), (2.7, 2.66), (3.2, 2.6), (3.7, 2.64)):
        _ble(m, a, b, 0.75)
    _tonneau(m, -4.3, 2.6, 0.25, 0.66)


def _eolienne(m, x, y, h, R=1.15):
    """La pompe à vent : pylône de fer en croix, roue à palettes de zinc, gouvernail à la couleur du joueur."""
    b = 0.72
    for (i, j) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.barre((x + i * b, y + j * b, 0.0), (x + i * 0.12, y + j * 0.12, h), 0.045, FER, 4, 0.03)
    n = 4
    for k in range(n):
        (z0, z1) = (h * k / n, h * (k + 1) / n)
        (a, c) = (b - (b - 0.12) * k / n, b - (b - 0.12) * (k + 1) / n)
        for ((i, j), (u, v)) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            m.barre((x + u * c, y + v * c, z1), (x + i * c, y + j * c, z1), 0.022, FER, 4)
            m.barre((x + i * a, y + j * a, z0), (x + u * c, y + v * c, z1), 0.014, FER, 4)
    m.barre((x, y, 0.0), (x, y, h + 0.15), 0.025, "zinc", 5)
    zc, yc = h + 0.2, y - 0.42
    m.barre((x, yc - 0.08, zc), (x, y + 0.35, zc), 0.07, "metal_sombre", 7)
    N = 16
    for i in range(N):
        a = 2 * math.pi * i / N
        (ca, sa) = (math.cos(a), math.sin(a))
        (cb, sb) = (math.cos(a + 0.26), math.sin(a + 0.26))
        g = [(x + R * 0.34 * ca, yc - 0.03, zc + R * 0.34 * sa), (x + R * ca, yc - 0.06, zc + R * sa), (x + R * cb, yc + 0.08, zc + R * sb), (x + R * 0.34 * cb, yc + 0.04, zc + R * 0.34 * sb)]
        m.face(g, "zinc", (0, -1, 0))
        m.face([(q[0], q[1] + 0.012, q[2]) for q in g], "zinc", (0, 1, 0))
        (c2, s2) = (math.cos(2 * math.pi * (i + 1) / N), math.sin(2 * math.pi * (i + 1) / N))
        for k in (0.36, 0.86):
            m.barre((x + R * k * ca, yc, zc + R * k * sa), (x + R * k * c2, yc, zc + R * k * s2), 0.016, FER, 4)
        if i % 4 == 0:
            m.barre((x, yc, zc), (x + R * 0.95 * ca, yc, zc + R * 0.95 * sa), 0.02, FER, 4)
    m.barre((x, y, zc), (x, y + 1.25, zc), 0.025, FER, 4)
    for (s, q) in ((-1, -0.008), (1, 0.008)):
        m.face([(x + q, y + 0.95, zc - 0.12), (x + q, y + 1.6, zc - 0.34), (x + q, y + 1.6, zc + 0.34), (x + q, y + 0.95, zc + 0.12)], "camp", (s, 0, 0))


def fermette_b(m, d, r):
    """La ferme à la pompe à vent : le logis de brique, l'étable basse sous son toit de zinc, la citerne."""
    p.sol(m, r, 2.95, 2.95, "terre_battue", irreg=0.05)
    x, y, W, D, h = -2.0, -0.2, 5.96, 5.0, 4.4
    f = y - D * 0.5
    _corps(m, x, y, W, D, 0.0, h)
    m.boite((x, y, 0.2), (W, D + 0.08, 0.4), PIERRE, 0.02)
    C = cotes(x, y, W, D)
    _porte(m, C[0], 0.0, 0.95, 2.05, mat="bois_sombre", marches=1)
    for (k, s) in enumerate((-1, 1)):
        _fenetre(m, C[0], s * 1.9, 0.95, 0.95, 1.35, 3 + 5 * k)
        _fenetre(m, C[0], s * 1.9, 3.05, 0.85, 0.95, 6 + 5 * k)
        p.fen(m, C[1], s * 1.6, 1.05, 0.8, 1.2, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=k + 9, appui=PIERRE)
        p.fen(m, C[1], s * 1.6, 3.05, 0.8, 0.9, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=k + 12, appui=PIERRE)
    _fenetre(m, C[0], 0.0, 3.05, 0.85, 0.95, 1)
    _cordon(m, x, y, W - 0.02, D, 2.75, 0.05, 0.14)
    _corniche(m, x, y, W - 0.06, D, h + 0.04, 10, 0.12)
    ht = 2.1
    p.toit(m, x, y, W - 0.44, D, h + 0.06, ht, "ardoise", 0.14, 0.12, "X")
    _pignons(m, x, y, W, D, h, ht)
    for s in (-1, 1):
        _souche(m, x + s * 2.66, y, h + 0.9, h + ht + 1.0, 1.0, 2)
    ex, el = 2.98, 3.98                                                              # l'étable, son toit de zinc en pente
    _corps(m, ex, y + 0.55, el, D - 1.1, 0.0, 2.3)
    m.loft([[(q, f + 0.98, 2.3), (q, y + D * 0.5 + 0.06, 2.3), (q, y + D * 0.5 + 0.06, 2.42), (q, f + 0.98, 3.3)] for q in (0.99, 4.97)], "zinc")
    m.boite((ex, f + 1.08, 2.75), (el, 0.06, 0.95), PEINT)
    E = cotes(ex, y + 0.55, el, D - 1.1)
    _porte_charretiere(m, E[0], 0.75, 1.7, 1.95)
    p.fen(m, E[0], -1.15, 1.0, 0.8, 0.8, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=4, appui=PIERRE)
    for t in (-1.2, 0.0, 1.2):
        p.fen(m, E[1], t, 1.25, 0.7, 0.6, BLANC, ep=0.06, bord=0.06, croix=(1, 0), piece=2)
    _eolienne(m, 3.9, 0.55, 6.0)
    m.cylindre((2.0, f + 0.5, 0.42), 0.42, 0.84, "zinc", 14)                           # la citerne, au bord de la rue
    m.cylindre((2.0, f + 0.5, 0.86), 0.38, 0.02, "eau", 14)
    for z in (0.12, 0.45, 0.78):
        m.cylindre((2.0, f + 0.5, z), 0.44, 0.05, FER, 14)
    for (a, b) in ((-3.9, 2.62), (-3.3, 2.66), (-2.7, 2.6)):
        _ble(m, a, b, 0.75)
    _tonneau(m, -1.0, 2.6, 0.25, 0.66)


# --- Les fabriques ----------------------------------------------------------------------------------------------

def _usine(m, r, h1, etages, n, sheds):
    """Corps de brique à piles saillantes et grandes baies en arc sur la rue, ateliers en dents de scie derrière."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.3)
    x, W, D = 0.0, 9.96, 3.6
    y = -4.86 + D * 0.5
    f = y - D * 0.5
    H = [h1] + [2.5] * etages
    z = sum(H)
    _corps(m, x, y, W, D, 0.0, z)
    m.boite((x, y, 0.25), (W, D + 0.1, 0.5), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    w = W / n
    for i in range(n + 1):                                                           # les piles
        t = min(W * 0.5 - 0.2, max(0.2 - W * 0.5, -W * 0.5 + w * i))
        _sur(m, C[0], t, z * 0.5, 0.4, z, 0.13, 0.15, BRIQUE)
        _sur(m, C[0], t, z - 0.25, 0.5, 0.16, 0.19, 0.2, PIERRE)
    q = h1
    for e in range(etages):
        _cordon(m, x, y, W - 0.02, D, q, 0.06, 0.14)
        for i in range(n):
            t = -W * 0.5 + w * (i + 0.5)
            p.fen(m, C[0], t, q + 0.45, w - 0.85, 1.55, "metal_sombre", "vitre", ep=0.08, bord=0.06, croix=(3, 3), appui=PIERRE)
            _sur(m, C[0], t, q + 2.14, w - 0.6, 0.2, 0.07, 0.09, PIERRE)
        q += 2.5
    m.boite((x, y, z + 0.12), (W, D + 0.36, 0.24), PIERRE, 0.03)                       # l'attique, et son toit de zinc
    m.boite((x, y, z + 0.5), (W, D + 0.1, 0.6), BRIQUE)
    m.boite((x, y, z + 0.84), (W, D + 0.3, 0.12), PIERRE, 0.02)
    m.boite((x, y, z + 0.9), (W - 0.6, D - 0.5, 0.06), "zinc")
    g = y + D * 0.5                                                                  # l'atelier
    pr, hs = 3.5, 3.0
    _corps(m, x, g + pr * 0.5, W, pr, 0.0, hs)
    S = cotes(x, g + pr * 0.5, W, pr)
    for i in range(5):
        t = -W * 0.4 + W * 0.2 * i
        if i != 2:
            p.fen(m, S[1], t, 0.95, 1.3, 1.5, "metal_sombre", "vitre", ep=0.07, bord=0.06, croix=(2, 2), appui=PIERRE)
    _porte_charretiere(m, S[1], 0.0, 1.8, 2.3)
    _sheds(m, x, g + pr * 0.5, W, pr, hs, sheds)
    return (x, y, W, D, z, w, C, g + pr)


def _baie(m, c, t, l, h):
    """Grande baie d'usine en arc surbaissé : petits fers, arc de brique et de pierre."""
    zi, R = h - l * 0.22, l * 0.5
    g = [(-R, 0.55)] + [(-R + l * i / 8, zi + l * 0.22 * math.sin(math.pi * i / 8)) for i in range(9)] + [(R, 0.55)]
    m.face([commun._P(c, t + a, b, 0.02) for (a, b) in g], "ombre", (c[4], c[5], 0))
    commun.vitre_sur_cote(m, c, t, 0.6 + (zi - 0.6) * 0.5, l - 0.08, zi - 0.62, 0.035)
    for (a, b) in zip(g[1:], g[2:-1]):
        m.barre(commun._P(c, t + a[0], a[1], 0.03), commun._P(c, t + b[0], b[1], 0.03), 0.11, PIERRE, 4)
    for i in range(1, 5):
        a = -R + l * i / 5
        _sur(m, c, t + a, (0.55 + zi + 0.1) * 0.5, 0.05, zi - 0.4, 0.07, 0.05, "metal_sombre")
    for z in (0.62, 1.1, 1.6, 2.1):
        if z < zi:
            _sur(m, c, t, z, l, 0.05, 0.07, 0.05, "metal_sombre")
    _sur(m, c, t, 0.5, l + 0.2, 0.14, 0.18, 0.18, PIERRE)


def fabrique(m, d, r):
    """La fabrique de meubles : trois baies sur la rue, deux étages d'atelier, dents de scie, machine à vapeur et sa cheminée."""
    (x, y, W, D, z, w, C, g) = _usine(m, r, 3.3, 2, 3, 4)
    f = y - D * 0.5
    for s in (-1, 1):
        _baie(m, C[0], s * w, 2.3, 2.75)
    _porte_charretiere(m, C[0], 0.0, 2.1, 2.55, "bois_taille")
    _cheminee_ronde(m, 4.05, g + 0.15, 13.4, 0.62, 2.6)
    _sur(m, C[0], 0.0, z + 0.52, 5.2, 0.5, 0.12, 0.08, PEINT)                         # l'enseigne, sur l'attique
    for i in range(14):
        if i % 6 != 5:
            _sur(m, C[0], (i - 6.5) * 0.34, z + 0.52, 0.2, 0.26, 0.15, 0.04, "bronze")
    p.banniere(m, 0.0, f - 0.2, 5.75, 0.8, 1.6)
    _lanterne(m, C[0], -1.66, 3.0)
    _lanterne(m, C[0], 1.66, 3.0)
    m.barre((-3.0, f, z - 0.35), (-3.0, f - 1.0, z - 0.35), 0.06, FER, 6)              # la potence et sa charge
    m.barre((-3.0, f - 0.9, z - 0.35), (-3.0, f - 0.9, z - 2.6), 0.014, "corde", 4)
    _coffre(m, -3.0, f - 0.9, 0.0, z=z - 3.15)
    for k in range(3):                                                               # la cour : grumes, planches, roues
        for i in range(3 - k):
            m.barre((-4.75, 4.6 - 0.42 * i - 0.21 * k, 0.24 + 0.37 * k), (-2.4, 4.6 - 0.42 * i - 0.21 * k, 0.24 + 0.37 * k), 0.21, "bois_brut", 8, 0.19)
    _planches(m, -0.9, 4.1, 2.2, 4, 8)
    _planches(m, -0.9, 2.95, 1.8, 2, 5)
    _roue(m, 1.0, 4.4, 0.62, 0.55, "X")
    _roue(m, 1.25, 4.45, 0.62, 0.55, "X")
    _coffre(m, 2.1, 4.2, 0.1)
    _coffre(m, 2.15, 4.2, 0.0, z=0.55)
    _etabli(m, 2.2, 3.1, 1.5)


def fabrique_b(m, d, r):
    """La ferronnerie : fours rougeoyants derrière ses quatre baies, deux cheminées, grue de fonte, fer et charbon dans la cour."""
    (x, y, W, D, z, w, C, g) = _usine(m, r, 3.5, 1, 4, 3)
    f = y - D * 0.5
    for i in range(4):
        t = -W * 0.5 + w * (i + 0.5)
        if i == 2:
            _porte_charretiere(m, C[0], t, 1.75, 2.6, "metal_sombre")
        else:
            _baie(m, C[0], t, 1.85, 2.85)
            for (q, h) in ((-0.42, 0.95), (0.42, 0.95)):                              # la lueur des fours
                _sur(m, C[0], t + q, h, 0.5, 0.5, 0.05, 0.02, "braise")
    for (a, h, e) in ((3.95, 14.2, 0.66), (2.0, 11.6, 0.5)):
        _cheminee_ronde(m, a, g + 0.2, h, e, 2.6)
    _sur(m, C[0], 0.0, z + 0.52, 4.4, 0.5, 0.12, 0.08, "metal_sombre")
    for i in range(12):
        if i % 5 != 4:
            _sur(m, C[0], (i - 5.5) * 0.34, z + 0.52, 0.2, 0.26, 0.15, 0.04, "bronze")
    for s in (-1, 1):
        p.banniere(m, s * w, f - 0.22, 5.85, 0.6, 1.4)
    _lanterne(m, C[0], 0.0, 3.05)
    m.revolution([(0.0, 0.0), (0.62, 0.02), (0.62, 0.9), (0.5, 1.3), (0.2, 1.55), (0.2, 2.1), (0.0, 2.1)], (-4.1, 3.2, 0.05), "metal_sombre", 14)   # la chaudière
    for h in (0.3, 0.75):
        m.cylindre((-4.1, 3.2, h), 0.64, 0.05, "bronze", 14)
    m.barre((-2.6, 3.6, 0.0), (-2.6, 3.6, 2.9), 0.1, FER, 7)                           # la grue
    m.barre((-2.6, 3.6, 2.8), (-0.9, 3.6, 2.8), 0.07, FER, 5)
    m.barre((-2.6, 3.6, 1.7), (-1.3, 3.6, 2.75), 0.045, FER, 5)
    m.barre((-1.0, 3.6, 2.8), (-1.0, 3.6, 1.35), 0.014, "corde", 4)
    _gueuse(m, -1.0, 3.6, 1.2, 1.0)
    for k in range(3):
        for i in range(5 - k):
            m.barre((-2.0, 4.65 - 0.26 * i - 0.13 * k, 0.14 + 0.17 * k), (0.6, 4.65 - 0.26 * i - 0.13 * k, 0.14 + 0.17 * k), 0.075, FER, 5)
    for i in range(24):
        (a, b) = (r.uniform(0.0, 1.0), r.uniform(0.0, math.pi))
        p.rocher(m, r, (-4.0 + 0.9 * a * math.cos(b), 4.75 - 0.9 * a * math.sin(b), 0.1 + 0.6 * (1.0 - a)), r.uniform(0.18, 0.28), "charbon", detail=False)


# --- Les étages -------------------------------------------------------------------------------------------------

def _etages(fab, n):
    return lambda m, d, r: fab(m, d, r, n)


ETAGES = [("%s%s%s" % (nom, suite, b), _etages(fab, n)) for (n, suite) in ((2, "_ETAGE"), (3, "_IMMEUBLE"))
          for (nom, b, fab) in (("LOGIS", "", logis), ("LOGIS", "_B", logis_b), ("MAISON", "", maison), ("BOUTIQUE", "", boutique), ("BOUTIQUE", "_B", boutique_b))]
