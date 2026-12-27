# Âge IV, Moyen Âge : le bâtiment administratif et ce qui se refait rue par rue. Deux fermes à toit de chaume (10 m sur
# 6), deux maisons de quartier et la maison posée à la main (10 m sur 10), toutes d'un voisin à l'autre. Soubassement de moellons, pans de bois et
# chaux, étage en saillie sur la rue, pignon aigu, tuile ou chaume. Façade vers -Y, sur la route. Les Techniques de
# construction ajoutent un étage aux maisons (« _ETAGE »).

import math

import commun
import pieces as p
from age03_cite import _dallage
from age03_zones import _ble, _bois
from commun import cotes


def _travees(L, pas):
    return max(2, int(round(L / pas)))


def _baies(L, pas, lesquelles=None):
    """Milieux des travées où poser une fenêtre, entre deux poteaux : une sur deux, sans rien de désaxé."""
    nb = _travees(L, pas)
    if lesquelles is None:
        lesquelles = [i for i in range((nb + 1) // 2) if i % 2 == 0]
        lesquelles = sorted(set(lesquelles + [nb - 1 - i for i in lesquelles]))
    return [(-0.5 + (i + 0.5) / nb) * L for i in lesquelles]


def _pans(m, x, y, W, D, z, h, pas=1.05, croix=True, remplit="enduit_chaux"):
    """Un niveau à pans de bois : remplissage de chaux ou de torchis, sablières, poteaux, écharpes basses aux angles."""
    m.boite((x, y, z + h * 0.5), (W, D, h), remplit)
    for c in cotes(x, y, W, D):
        L = c[2]
        for (q, e) in ((z + 0.09, 0.18), (z + h - 0.08, 0.16)):
            commun._piece_sur_cote(m, c, 0, q, L + 0.12, e, 0.06, 0.1, "bois_sombre")
        nb = _travees(L, pas)
        for i in range(nb + 1):
            commun._piece_sur_cote(m, c, -L * 0.5 + L * i / nb, z + h * 0.5, 0.14, h, 0.045, 0.08, "bois_sombre")
        for i in ((0, nb - 1) if croix else ()):
            t0, t1 = -L * 0.5 + L * i / nb, -L * 0.5 + L * (i + 1) / nb
            for (a, b) in ((t0, t1), (t1, t0)):                                    # sous l'appui des fenêtres
                m.barre(commun._P(c, a, z + 0.16, 0.0), commun._P(c, b, z + min(h - 0.16, 0.66), 0.0), 0.05, "bois_sombre", 4)


def _pignon(m, x, y, W, z, h, face, bois=True, mat="enduit_chaux"):
    """Triangle d'un pignon dans le plan y, tourné vers face (-1 : la rue), et ses pans de bois."""
    m.loft([[(x + a, yy, zz) for (a, zz) in ((-W * 0.5, z), (W * 0.5, z), (0, z + h))] for yy in (y, y - face * 0.14)], mat)
    if not bois:
        return
    q = y + face * 0.03
    k = lambda zz: W * 0.5 * (1 - (zz - z) / h)
    for s in (-1, 1):
        m.barre((x + s * W * 0.5, q, z + 0.05), (x, q, z + h), 0.085, "bois_sombre", 4)
    for f in (0.02, 0.42):
        zz = z + h * f
        m.barre((x - k(zz), q, zz), (x + k(zz), q, zz), 0.075, "bois_sombre", 4)
    m.barre((x, q, z), (x, q, z + h), 0.075, "bois_sombre", 4)
    for s in (-1, 1):
        m.barre((x + s * W * 0.25, q, z), (x + s * W * 0.25, q, z + h * 0.42), 0.065, "bois_sombre", 4)


def _rives(m, x, y, W, D, z, h, deb):
    """Planches de rive des deux pignons d'un toit d'axe Y."""
    for s in (-1, 1):
        q = y + s * (D * 0.5 + deb * 0.8)
        for c in (-1, 1):
            m.barre((x + c * (W * 0.5 + deb), q, z - deb * h / (W * 0.5) + 0.06), (x, q, z + h + 0.08), 0.08, "bois_sombre", 4)


def _corbeaux(m, x, y, W, z, saillie, n=4):
    """Bouts de solives et consoles qui portent l'étage en saillie, côté rue."""
    for i in range(n):
        q = x - W * 0.5 + 0.12 + (W - 0.24) * i / (n - 1)
        m.boite((q, y - saillie * 0.5, z - 0.07), (0.15, saillie + 0.12, 0.15), "bois_sombre", 0.02)
        m.barre((q, y, z - 0.75), (q, y - saillie * 0.9, z - 0.12), 0.06, "bois_sombre", 4)


def _volets(m, c, t, z, l, h):
    for s in (-1, 1):
        commun._piece_sur_cote(m, c, t + s * (l * 0.75 + 0.1), z + h * 0.5, l * 0.5, h, 0.07, 0.05, "bois_taille")


def _cheminee(m, x, y, z0, z1, l=0.62):
    m.boite((x, y, (z0 + z1) * 0.5), (l, l, z1 - z0), "moellons", 0.02)
    m.boite((x, y, z1 + 0.05), (l + 0.16, l + 0.16, 0.12), "moellons", 0.02)
    m.boite((x, y, z1 + 0.13), (l - 0.2, l - 0.2, 0.05), "ombre")


def _echoppe(m, c, t, l, z=0.85, h=1.15, toile="camp"):
    """Étal d'une boutique : l'ouverture, le volet rabattu qui sert de comptoir, l'auvent."""
    p.huis(m, c, t, l, h, "ombre", "bois_sombre", 0.16, z=z, bord=0.1)
    (mx, my, _l, _axe, _nx, ny) = c
    m.boite((mx + t, my + ny * 0.22, z - 0.03), (l + 0.1, 0.46, 0.07), "bois_taille", 0.01)
    m.loft([[(mx + t + q, my + ny * 0.03, z + h + 0.52), (mx + t + q, my + ny * 0.72, z + h + 0.2), (mx + t + q, my + ny * 0.72, z + h + 0.16), (mx + t + q, my + ny * 0.03, z + h + 0.48)]
            for q in (-l * 0.6, l * 0.6)], toile)


def _tonneau(m, x, y, R=0.3, h=0.78, z=0.05):
    m.revolution([(R * 0.82, 0.0), (R, h * 0.5), (R * 0.82, h), (R * 0.7, h), (R * 0.7, h - 0.05), (0.0, h - 0.05)], (x, y, z), "bois_taille", 11)
    for q in (0.16, 0.84):
        m.revolution([(R * 0.90, h * q - 0.03), (R * 0.93, h * q + 0.03)], (x, y, z), "fer_forge", 11)


def _claie_basse(m, r, a, b, h=0.6):
    """Clôture tressée d'un jardin, de a à b."""
    L = math.hypot(b[0] - a[0], b[1] - a[1])
    n = max(2, int(L / 0.45))
    P = lambda t, z: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z)
    for i in range(n + 1):
        m.barre(P(i / n, 0.0), P(i / n, h + r.uniform(0.02, 0.12)), 0.032, "bois_brut", 5)
    for k in range(3):
        m.barre(P(0, h * (0.25 + 0.3 * k)), P(1, h * (0.25 + 0.3 * k)), 0.055, "vannerie", 5)


def _choux(m, r, x, y, nx, ny, e=0.38):
    m.boite((x, y, 0.08), (nx * e + 0.15, ny * e + 0.15, 0.14), "labour", 0.04)
    for i in range(nx):
        for j in range(ny):
            m.boule((x + (i - (nx - 1) * 0.5) * e, y + (j - (ny - 1) * 0.5) * e, 0.22), 0.12, "feuillage_clair", 0, (1, 1, 0.8), 0.2, r)


def _chaume(m, x, y, W, D, z, h, axe="X", deb=0.4):
    """Toit de chaume épais, son faîtage de paille serré par des liens."""
    p.toit(m, x, y, W, D, z, h, "chaume", deb, 0.3, axe)
    A = (W if axe == "X" else D) * 0.5 + deb * 0.8
    P = (lambda t, u, v: (x + t, y + u, v)) if axe == "X" else (lambda t, u, v: (x + u, y + t, v))
    m.barre(P(-A, 0, z + h + 0.3), P(A, 0, z + h + 0.3), 0.2, "chaume", 7)
    n = int(A * 2 / 0.7)
    for i in range(n + 1):
        t = -A + 0.12 + (2 * A - 0.24) * i / n
        for s in (-1, 1):
            m.barre(P(t, 0, z + h + 0.52), P(t, s * 0.42, z + h + 0.02), 0.03, "bois_brut", 4)


def _bottes(m, r, x, y, n=3):
    for i in range(n):
        m.barre((x + 0.5 * i, y - 0.4, 0.27), (x + 0.5 * i, y + 0.4, 0.27), 0.25, "chaume", 9)
    for i in range(n - 1):
        m.barre((x + 0.25 + 0.5 * i, y - 0.38, 0.68), (x + 0.25 + 0.5 * i, y + 0.38, 0.68), 0.24, "chaume", 9)


# --- Les fermes ------------------------------------------------------------------------------------

def fermette(m, d, r):
    """Chaumière le long de la route : solin de moellons, pans de bois et torchis ; le même toit de chaume couvre, de
    chaque côté, le passage vers le champ."""
    p.sol(m, r, 2.95, 2.95, "terre_battue", irreg=0.05)
    x, y, W, D, h = 0.0, -0.25, 5.9, 4.6, 2.35
    m.boite((x, y, 0.35), (W + 0.12, D + 0.12, 0.7), "moellons", 0.03)
    _pans(m, x, y, W, D, 0.7, h - 0.7, 0.9, True, "torchis")
    C = cotes(x, y, W, D)
    p.huis(m, C[0], -0.45, 0.9, 1.8, "bois_taille", "bois_sombre", 0.17, z=0.08, bord=0.12)
    for t in (-2.1, 1.35):
        p.fen(m, C[0], t, 1.0, 0.6, 0.7, "bois_sombre", "ombre", 0.12, 0.08, (1, 1))
        _volets(m, C[0], t, 1.0, 0.6, 0.7)
    for k in (2, 3):
        p.fen(m, C[k], 0.0, 1.05, 0.45, 0.5, "bois_sombre", "ombre", 0.12, 0.08, (1, 1))
    for q in (-4.88, -W * 0.5 + 0.05, W * 0.5 - 0.05, 4.88):                      # pignons, poteaux des passages
        if abs(q) > 4.0:
            for i in range(3):
                m.boite((q - 0.06 * (1 if q > 0 else -1), y + (i - 1) * (D * 0.5 - 0.1), h * 0.5), (0.18, 0.18, h), "bois_sombre", 0.02)
        else:
            m.loft([[(q - e, yy, zz) for (yy, zz) in ((y - D * 0.5, h), (y + D * 0.5, h), (y, h + 2.45))] for e in (0.0, 0.1)], "torchis")
        m.barre((q, y - D * 0.5, h), (q, y + D * 0.5, h), 0.08, "bois_sombre", 4)
        m.barre((q, y, h), (q, y, h + 2.4), 0.07, "bois_sombre", 4)
        m.barre((q, y - 1.1, h + 1.2), (q, y + 1.1, h + 1.2), 0.07, "bois_sombre", 4)
    _chaume(m, x, y, 9.4, D, h, 2.5, "X", 0.4)
    _cheminee(m, x + 1.6, y + 0.75, 2.9, 5.6, 0.55)
    _bois(m, 3.05, 0.6, 1.5)
    for (a, b) in ((-3.25, 1.2), (-3.3, 0.7), (-3.25, 0.2)):
        _ble(m, a, b, 0.85)
    _tonneau(m, -3.35, -1.2, 0.27, 0.7)
    _tonneau(m, 3.35, -0.9, 0.27, 0.7)


def fermette_b(m, d, r):
    """Longère, le pignon et la porte de grange sur la route ; un bas-côté de chaume de chaque côté, ses ruches de paille."""
    p.sol(m, r, 2.95, 2.95, "terre_battue", irreg=0.05)
    x, y, W, D, h = 0.0, -0.2, 5.7, 4.8, 2.5
    m.boite((x, y, 0.35), (W + 0.12, D + 0.12, 0.7), "moellons", 0.03)
    _pans(m, x, y, W, D, 0.7, h - 0.7, 0.95, True, "torchis")
    C = cotes(x, y, W, D)
    p.huis(m, C[0], 0.95, 1.9, 2.0, "bois_taille", "bois_sombre", 0.17, z=0.06, bord=0.13)   # la grange
    commun._piece_sur_cote(m, C[0], 0.95, 1.05, 0.05, 1.95, 0.09, 0.05, "ombre")
    p.huis(m, C[0], -1.75, 0.85, 1.75, "bois_taille", "bois_sombre", 0.17, z=0.08, bord=0.11)
    for t in (-1.2, 1.0):
        p.fen(m, C[2], t, 1.05, 0.45, 0.5, "bois_sombre", "ombre", 0.12, 0.08, (1, 1))
        p.fen(m, C[3], t, 1.05, 0.45, 0.5, "bois_sombre", "ombre", 0.12, 0.08, (1, 1))
    for s in (-1, 1):
        _pignon(m, x, y + s * D * 0.5, W, h, 3.0, s, True, "torchis")
    p.fen(m, C[0], 0.0, h + 0.45, 0.7, 0.8, "bois_sombre", "ombre", 0.12, 0.08, (0, 0))       # le foin rentre par là
    m.barre((x, y - D * 0.5, h + 2.0), (x, y - D * 0.5 - 0.75, h + 2.0), 0.07, "bois_sombre", 5)
    m.barre((x, y - D * 0.5 - 0.68, h + 2.0), (x, y - D * 0.5 - 0.68, h + 0.5), 0.014, "corde", 4)
    _chaume(m, x, y, W, D, h, 3.0, "Y", 0.3)
    _cheminee(m, x + 1.2, y + 1.2, 3.3, 6.0, 0.55)
    for s in (-1, 1):
        p.bas_cote(m, s * (W * 0.5 - 0.05), s * 4.97, y, D, 2.35, 1.95, "chaume", "bois_sombre", 0.26)
    for i in range(3):                                                             # ruches
        m.boite((-3.2, 0.2 + 0.6 * i, 0.2), (0.45, 0.45, 0.06), "bois_taille", 0.01)
        m.revolution([(0.19, 0.0), (0.21, 0.14), (0.17, 0.3), (0.07, 0.41), (0.0, 0.43)], (-3.2, 0.2 + 0.6 * i, 0.23), "chaume", 10)
        m.boite((-3.41, 0.2 + 0.6 * i, 0.28), (0.04, 0.08, 0.05), "ombre")
    m.barre((3.2, 0.1, 0.27), (3.2, 0.9, 0.27), 0.25, "chaume", 9)
    m.barre((3.2, 1.0, 0.27), (3.2, 1.8, 0.27), 0.25, "chaume", 9)
    m.barre((3.2, 0.5, 0.7), (3.2, 1.4, 0.7), 0.24, "chaume", 9)


# --- Les maisons de ville ------------------------------------------------------------------------------

def _maison(m, x, y, W, D, h1, h2, ht, saillie=0.35, porte=0.0, boutique=None, moellons=True, toile="camp", d=True, etages=1, etal=1.15):
    """Pignon sur la rue : rez-de-chaussée de moellons, étages en saillie à pans de bois, toit aigu de tuiles."""
    if moellons:
        m.boite((x, y, h1 * 0.5), (W, D, h1), "moellons", 0.03)
        for s in (-1, 1):                                                         # chaînes d'angle
            for k in range(int(h1 / 0.42)):
                l = 0.42 if k % 2 else 0.28
                m.boite((x + s * (W * 0.5 - l * 0.5 + 0.03), y - D * 0.5 + 0.1, 0.24 + 0.42 * k), (l, 0.3, 0.34), "pierre_taille", 0.02)
    else:
        m.boite((x, y, 0.25), (W + 0.08, D + 0.08, 0.5), "moellons", 0.03)
        _pans(m, x, y, W, D, 0.5, h1 - 0.5, 1.0)
    C = cotes(x, y, W, D)
    p.huis(m, C[0], porte, 0.95, 1.95, "bois_taille", "bois_sombre", 0.18, z=0.06, bord=0.13)
    for k in range(3):
        commun._piece_sur_cote(m, C[0], porte, 0.45 + 0.6 * k, 0.8, 0.06, 0.09, 0.05, "fer_forge")
    if boutique is not None:
        _echoppe(m, C[0], boutique, etal, toile=toile)
    y2, D2, W2 = y - saillie * 0.5, D + saillie, W + 0.16
    _corbeaux(m, x, y - D * 0.5, W, h1, saillie, 6)
    _pans(m, x, y2, W2, D2, h1, h2, 0.95)
    E = cotes(x, y2, W2, D2)
    for (i, t) in enumerate(_baies(W2, 0.95)):
        p.fen(m, E[0], t, h1 + 0.75, 0.62, 1.05, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 2), piece=(i * 3 + int(x * 5)) % 16)
    for t in _baies(D2, 0.95, (1, _travees(D2, 0.95) - 2)):
        for k in (2, 3):
            p.fen(m, E[k], t, h1 + 0.8, 0.55, 0.9, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 1), piece=(k * 5 + int(t * 4)) % 16)
    z = h1 + h2
    if etages > 1:                                                                # le second, en saillie sur le premier
        _corbeaux(m, x, y2 - D2 * 0.5, W2, z, 0.3, 6)
        y2, D2, h2 = y2 - 0.13, D2 + 0.26, 2.05
        _pans(m, x, y2, W2, D2, z, h2, 0.95)
        E = cotes(x, y2, W2, D2)
        for (i, t) in enumerate(_baies(W2, 0.95)):
            p.fen(m, E[0], t, z + 0.65, 0.62, 1.0, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 2), piece=(i * 3 + 7 + int(x * 5)) % 16)
        for t in _baies(D2, 0.95, (1, _travees(D2, 0.95) - 2)):
            for k in (2, 3):
                p.fen(m, E[k], t, z + 0.7, 0.55, 0.9, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 1), piece=(k * 3 + int(t * 4)) % 16)
        z += h2
    for s in (-1, 1):
        _pignon(m, x, y2 + s * D2 * 0.5, W2, z, ht, s)
    p.fen(m, E[0], 0.0, z + ht * 0.16, 0.5, 0.7, "bois_sombre", ep=0.16, bord=0.08, croix=(1, 1), piece=9)
    p.toit(m, x, y2, W2, D2, z, ht, "tuile_ocre", 0.3, 0.16, "Y")
    _rives(m, x, y2, W2, D2, z, ht, 0.3)


def logis(m, d, r, etages=1):
    """Deux maisons mitoyennes, le pignon sur la rue, une échoppe chacune ; derrière, la cour, le puits et le bois."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    _maison(m, -2.47, -1.45, 4.76, 6.4, 2.6, 2.3, 3.7, 0.4, -1.5, 0.65, etages=etages, etal=2.1)
    _maison(m, 2.47, -1.7, 4.76, 5.9, 2.5, 2.1, 3.4, 0.35, 1.5, -0.65, False, "lin", etages=etages, etal=2.1)
    _cheminee(m, 0.0, 0.3, 2.4, 6.6 + 2.1 * etages)
    # L'enseigne en potence, à la couleur du joueur.
    m.barre((0.0, -4.9, 4.2), (0.0, -5.95, 4.2), 0.035, "fer_forge", 5)
    p.banniere(m, 0.0, -5.55, 4.18, 0.55, 0.85, (1, 0))
    m.revolution([(0.62, 0.0), (0.64, 0.68), (0.46, 0.7), (0.44, 0.35)], (-1.5, 3.55, 0.05), "moellons", 12)   # puits
    m.cylindre((-1.5, 3.55, 0.42), 0.45, 0.03, "eau", 12)
    for s in (-1, 1):
        m.barre((-1.5 + s * 0.58, 3.55, 0.6), (-1.5 + s * 0.58, 3.55, 1.95), 0.06, "bois_sombre", 5)
    m.barre((-2.15, 3.55, 1.9), (-0.85, 3.55, 1.9), 0.07, "bois_sombre", 6)
    m.barre((-1.5, 3.55, 1.85), (-1.5, 3.55, 0.9), 0.016, "corde", 4)
    p.toit(m, -1.5, 3.55, 1.7, 1.1, 1.95, 0.55, "bois_taille", 0.1, 0.06, "X")
    p.tas_bois(m, r, 1.2, 3.0, 1.6, True, 90)
    _tonneau(m, 2.9, 2.7)
    _tonneau(m, 3.45, 3.0, 0.27, 0.7)


def logis_b(m, d, r, etages=1):
    """Une grande maison d'angle, sa tourelle d'escalier et son jardin clos de murs."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.6, 4.6, 1.2)
    _maison(m, -1.97, -1.4, 5.76, 6.4, 2.7, 2.35, 4.0, 0.45, 1.95, -0.85, etages=etages, etal=2.4)
    _maison(m, 2.97, -1.95, 3.76, 5.3, 2.5, 2.0, 2.7, 0.3, -1.0, 0.75, False, "lin", etages=etages, etal=1.4)
    haut = 2.05 * (etages - 1)
    _cheminee(m, -3.7, 0.7, 4.6 + haut, 9.2 + haut)
    # Tourelle d'escalier, au coin.
    tx, ty = 1.3, 1.35
    m.cylindre((tx, ty, 2.95 + haut * 0.5), 0.95, 5.9 + haut, "moellons", 14)
    for (a, z) in ((60, 1.1), (100, 2.6), (60, 4.1), (100, 5.6), (60, 7.1))[:2 + etages + (etages > 1)]:
        x, y = p.pol(tx, ty, 0.95, a + 60)
        m.boite((x, y, z), (0.22, 0.22, 0.6), "ombre", 0.02, math.radians(a + 60))
    m.revolution([(1.2, 0.0), (0.95, 0.25), (0.45, 1.5), (0.0, 2.6)], (tx, ty, 5.85 + haut), "tuile_ocre", 14)
    m.sphere((tx, ty, 8.5 + haut), 0.1, "bronze", 8, 6)
    # Le jardin, derrière, clos de murs par colle.py.
    _choux(m, r, 3.5, 1.9, 5, 3, 0.4)
    _choux(m, r, 3.5, 3.7, 5, 4, 0.4)
    ax, ay = -2.9, 3.3
    m.barre((ax - 0.08, ay - 0.03, 0.0), (ax, ay, 1.5), 0.13, "bois_brut", 7, 0.08)       # pommier
    for i in range(6):
        x, y = p.pol(ax, ay, 0.5, 60 * i)
        m.boule((x, y, 1.95 + 0.2 * (i % 2)), 0.5, "feuillage", 1, (1, 1, 0.8), 0.2, r)
    m.boule((ax, ay, 2.35), 0.55, "feuillage_clair", 1, (1, 1, 0.8), 0.2, r)
    for i in range(12):
        x, y = p.pol(ax, ay, 0.88, 30 * i + r.uniform(-9, 9))
        m.boule((x, y, r.uniform(1.7, 2.35)), 0.06, "baie", 0)
    m.barre((1.02, -4.8, 4.35), (1.02, -5.95, 4.35), 0.035, "fer_forge", 5)
    p.banniere(m, 1.02, -5.5, 4.32, 0.6, 1.0, (1, 0))
    _tonneau(m, -0.6, 2.6)


def maison(m, d, r, etages=1):
    """La maison que l'on bâtit soi-même : trois niveaux, toit à deux pans sur la rue, lucarnes, galerie sur la cour."""
    p.sol(m, r, 4.7, 4.6, "sol", irreg=0.05)
    _dallage(m, r, 4.2, 4.2, 1.2)
    x, y, W, D = 0.0, -1.95, 9.7, 5.4
    m.boite((x, y, 1.3), (W, D, 2.6), "moellons", 0.03)
    for (a, b) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        for k in range(6):
            l = 0.5 if k % 2 else 0.34
            m.boite((x + a * (W * 0.5 - l * 0.5 + 0.03), y + b * (D * 0.5 - 0.1), 0.24 + 0.42 * k), (l, 0.3, 0.34), "pierre_taille", 0.02)
    C = cotes(x, y, W, D)
    p.huis(m, C[0], 0.0, 1.2, 2.05, "bois_taille", "pierre_taille", 0.2, z=0.06, bord=0.2)
    for t in (-3.7, -1.85, 1.85, 3.7):
        p.fen(m, C[0], t, 0.95, 0.85, 1.05, "pierre_taille", ep=0.12, bord=0.12, croix=(1, 1), piece=4 + int(t))
        _volets(m, C[0], t, 0.95, 0.85, 1.05)
    for k in (1, 2, 3):
        p.fen(m, C[k], 0.0, 1.1, 0.7, 0.9, "pierre_taille", ep=0.12, bord=0.1, croix=(1, 1), piece=k)
    y2, D2, W2 = y - 0.2, D + 0.4, W + 0.2
    _corbeaux(m, x, y - D * 0.5, W, 2.6, 0.4, 11)
    _pans(m, x, y2, W2, D2, 2.6, 2.2, 0.95)
    E = cotes(x, y2, W2, D2)
    for (i, t) in enumerate(_baies(W2, 0.95)):
        p.fen(m, E[0], t, 3.35, 0.65, 1.0, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 2), piece=i * 3)
        p.fen(m, E[1], t, 3.35, 0.6, 0.9, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 1), piece=i * 2 + 1)
    for k in (2, 3):
        for t in _baies(D2, 0.95, (1, 3)):
            p.fen(m, E[k], t, 3.4, 0.6, 0.9, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 1), piece=k + 6)
    z, ht = 4.8, 3.7
    if etages > 1:                                                                 # un étage de plus, en saillie
        _corbeaux(m, x, y2 - D2 * 0.5, W2, z, 0.3, 11)
        y2, D2 = y2 - 0.13, D2 + 0.26
        _pans(m, x, y2, W2, D2, z, 2.1, 0.95)
        E = cotes(x, y2, W2, D2)
        for (i, t) in enumerate(_baies(W2, 0.95)):
            for k in (0, 1):
                p.fen(m, E[k], t, z + 0.7, 0.62, 0.95, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 2), piece=i * 4 + 2 + k)
        for k in (2, 3):
            for t in _baies(D2, 0.95, (1, 3)):
                p.fen(m, E[k], t, z + 0.72, 0.6, 0.9, "bois_sombre", ep=0.12, bord=0.09, croix=(1, 1), piece=k + 9)
        z += 2.1
    for s in (-1, 1):                                                              # pignons sur les côtés
        q = x + s * W2 * 0.5
        m.loft([[(q - s * e, yy, zz) for (yy, zz) in ((y2 - D2 * 0.5, z), (y2 + D2 * 0.5, z), (y2, z + ht))] for e in (0.0, 0.14)], "enduit_chaux")
        for (a, b) in (((-1, 0), (0, 1)), ((1, 0), (0, 1)), ((0, 0), (0, 1)), ((-0.55, 0.45), (0.55, 0.45)), ((-0.5, 0), (-0.5, 0.45)), ((0.5, 0), (0.5, 0.45))):
            m.barre((q + s * 0.03, y2 + a[0] * D2 * 0.5, z + a[1] * ht), (q + s * 0.03, y2 + b[0] * D2 * 0.5, z + b[1] * ht), 0.075, "bois_sombre", 4)
    p.toit(m, x, y2, W2, D2, z, ht, "tuile_ocre", 0.32, 0.17, "X")
    for s in (-1, 0, 1):                                                           # lucarnes
        lx, ly = x + s * 3.0, y2 - D2 * 0.5 + 0.75
        m.boite((lx, ly + 0.3, z + 0.95), (0.95, 1.7, 1.2), "enduit_chaux")
        L = cotes(lx, ly + 0.3, 0.95, 1.7)
        p.fen(m, L[0], 0.0, z + 0.65, 0.5, 0.7, "bois_sombre", ep=0.12, bord=0.1, croix=(1, 1), piece=11)
        _pignon(m, lx, ly - 0.55, 0.95, z + 1.55, 0.65, -1)
        p.toit(m, lx, ly + 0.45, 0.95, 2.0, z + 1.55, 0.65, "tuile_ocre", 0.16, 0.12, "Y")
    for s in (-1, 1):
        _cheminee(m, x + s * 3.9, y2 + 0.75, z + 1.6, z + 4.55)
    m.barre((0.95, -4.9, 4.4), (0.95, -6.0, 4.4), 0.035, "fer_forge", 5)
    p.banniere(m, 0.95, -5.55, 4.37, 0.6, 1.0, (1, 0))
    p.tas_bois(m, r, -2.0, 3.1, 1.7, True, 0)
    _tonneau(m, 1.9, 2.95)
    _tonneau(m, 2.55, 2.9, 0.27, 0.7)
    m.boite((-0.4, 1.2, 0.4), (1.3, 0.34, 0.08), "bois_taille", 0.02)
    for s in (-1, 1):
        m.boite((-0.4 + s * 0.5, 1.2, 0.2), (0.1, 0.3, 0.34), "bois_taille", 0.01)


def logis_etage(m, d, r):
    logis(m, d, r, 2)


def logis_b_etage(m, d, r):
    logis_b(m, d, r, 2)


def maison_etage(m, d, r):
    maison(m, d, r, 2)


# --- Le bâtiment administratif ------------------------------------------------------------------------------

def _arc(m, x, y, z, l, h, ep=0.3, mat="pierre_taille", fond="ombre"):
    """Baie en arc brisé dans un mur de façade (plan y) : l'ombre, et les claveaux autour."""
    R = l * 0.98
    pts = []
    for i in range(7):                                                              # du pied gauche au sommet
        a = math.pi - math.acos((R - l * 0.5) / R) * i / 6
        pts.append((R - l * 0.5 + R * math.cos(a), R * math.sin(a)))
    zi = z + h - pts[-1][1]
    g = [(-l * 0.5, z)] + [(a, zi + b) for (a, b) in pts]
    tour = g + [(-a, b) for (a, b) in reversed(g[:-1])]
    m.face([(x + a, y - 0.02, b) for (a, b) in tour], fond, (0, -1, 0))
    for (a, b) in zip(tour, tour[1:]):
        m.barre((x + a[0], y - 0.02, a[1]), (x + b[0], y - 0.02, b[1]), ep * 0.5, mat, 4)


def batiment_administratif(m, d, r):
    """La ville se dirige d'ici : halle de pierre à trois arcs, grande salle à pans de bois, beffroi et sa cloche. Le feu
    et le mât restent où ils étaient."""
    p.sol(m, r, 8.8, 8.4, "sol", irreg=0.07)
    _dallage(m, r, 7.9, 7.5)
    x, y, W, D = -0.9, 2.9, 7.6, 6.2
    m.boite((x, y, 0.15), (W + 0.5, D + 0.5, 0.3), "pierre_taille", 0.03)
    h1 = 3.3
    m.boite((x, y, 0.3 + h1 * 0.5), (W, D, h1), "moellons", 0.03)
    f = y - D * 0.5
    for i in range(3):
        _arc(m, x + (i - 1) * 2.4, f, 0.32, 1.75, 2.75)
    p.huis(m, (x, f, W, "X", 0.0, -1.0), 0.0, 1.35, 1.95, "bois_taille", "bois_sombre", 0.1, z=0.32, bord=0.06)
    for i in range(4):                                                              # contreforts
        q = x + (i - 1.5) * 2.4
        m.boite((q, f - 0.18, 1.35), (0.42, 0.5, 2.1), "pierre_taille", 0.03)
        m.boite((q, f - 0.1, 2.75), (0.36, 0.3, 0.75), "pierre_taille", 0.03)
    C = cotes(x, y, W, D)
    for k in (1, 2, 3):
        for t in (-1.8, 0.0, 1.8) if k > 1 else (-2.4, 0.0, 2.4):
            p.fen(m, C[k], t, 1.35, 0.55, 1.35, "pierre_taille", ep=0.14, bord=0.13, croix=(0, 2), piece=(k * 4 + int(t * 2)) % 16)
    z1 = 0.3 + h1
    W2, D2, y2 = W + 0.35, D + 0.55, y - 0.2
    _corbeaux(m, x, f, W, z1, 0.45, 8)
    h2 = 2.5
    pas = W2 / 5
    _pans(m, x, y2, W2, D2, z1, h2, pas)
    E = cotes(x, y2, W2, D2)
    for (i, t) in enumerate(_baies(W2, pas, range(5))):                             # la grande salle : une rangée de hautes fenêtres
        p.fen(m, E[0], t, z1 + 0.65, 0.95, 1.45, "bois_sombre", ep=0.13, bord=0.1, croix=(2, 2), piece=i * 3)
    for k in (1, 2, 3):
        for t in _baies(E[k][2], pas):
            p.fen(m, E[k], t, z1 + 0.75, 0.7, 1.2, "bois_sombre", ep=0.13, bord=0.1, croix=(1, 2), piece=(k + int(t)) % 16)
    z2, ht = z1 + h2, 4.2
    for s in (-1, 1):
        q = x + s * W2 * 0.5
        m.loft([[(q - s * e, yy, zz) for (yy, zz) in ((y2 - D2 * 0.5, z2), (y2 + D2 * 0.5, z2), (y2, z2 + ht))] for e in (0.0, 0.14)], "enduit_chaux")
        for (a, b) in (((-1, 0), (0, 1)), ((1, 0), (0, 1)), ((0, 0), (0, 1)), ((-0.6, 0.4), (0.6, 0.4)), ((-0.3, 0.7), (0.3, 0.7)), ((-0.5, 0), (-0.5, 0.4)), ((0.5, 0), (0.5, 0.4))):
            m.barre((q + s * 0.03, y2 + a[0] * D2 * 0.5, z2 + a[1] * ht), (q + s * 0.03, y2 + b[0] * D2 * 0.5, z2 + b[1] * ht), 0.085, "bois_sombre", 4)
    p.toit(m, x, y2, W2, D2, z2, ht, "tuile_ocre", 0.42, 0.2, "X")
    for s in (-1, 1):                                                               # lucarnes
        lx, ly = x + s * 2.2, y2 - D2 * 0.5 + 0.9
        m.boite((lx, ly + 0.35, z2 + 1.2), (1.2, 2.0, 1.4), "enduit_chaux")
        p.fen(m, cotes(lx, ly + 0.35, 1.2, 2.0)[0], 0.0, z2 + 0.8, 0.65, 0.9, "bois_sombre", ep=0.13, bord=0.11, croix=(1, 1), piece=12)
        _pignon(m, lx, ly - 0.65, 1.2, z2 + 1.9, 0.85, -1)
        p.toit(m, lx, ly + 0.55, 1.2, 2.4, z2 + 1.9, 0.85, "tuile_ocre", 0.2, 0.14, "Y")
    # Le beffroi, à l'angle de la rue : pierre, chambre de la cloche ouverte, flèche de tuiles.
    bx, by, bw, hb = 4.0, 1.55, 2.5, 9.2
    m.boite((bx, by, 0.35), (bw + 0.4, bw + 0.4, 0.7), "pierre_taille", 0.04)
    m.boite((bx, by, hb * 0.5), (bw, bw, hb), "moellons", 0.03)
    for (a, b) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        for k in range(21):
            l = 0.46 if k % 2 else 0.3
            m.boite((bx + a * (bw * 0.5 - l * 0.5 + 0.04), by + b * (bw * 0.5 - 0.11), 0.9 + 0.4 * k), (l, 0.32, 0.32), "pierre_taille", 0.02)
    T = cotes(bx, by, bw, bw)
    p.huis(m, T[0], 0.0, 0.9, 1.9, "bois_taille", "pierre_taille", 0.2, z=0.68, bord=0.18)
    for z in (3.9, 6.3):
        m.boite((bx, by, z), (bw + 0.2, bw + 0.2, 0.18), "pierre_taille", 0.03)
        for k in (0, 1, 3):
            p.fen(m, T[k], 0.0, z + 0.55, 0.4, 1.0, "pierre_taille", "ombre", 0.14, 0.1, (0, 0))
    p.banniere(m, bx, by - bw * 0.5 - 0.14, 6.1, 1.1, 2.1)
    m.boite((bx, by, hb + 0.1), (bw + 0.45, bw + 0.45, 0.24), "pierre_taille", 0.03)
    zc = hb + 0.22
    for (a, b) in ((-1, -1), (1, -1), (-1, 1), (1, 1), (0, -1), (0, 1), (-1, 0), (1, 0)):   # chambre de la cloche
        e = 0.3 if a and b else 0.16
        m.boite((bx + a * (bw * 0.5 - 0.1), by + b * (bw * 0.5 - 0.1), zc + 0.85), (e, e, 1.7), "bois_sombre", 0.02)
    for c in cotes(bx, by, bw, bw):
        commun._piece_sur_cote(m, c, 0, zc + 0.45, bw, 0.12, 0.02, 0.12, "bois_sombre")
        commun._piece_sur_cote(m, c, 0, zc + 1.66, bw + 0.15, 0.2, 0.08, 0.2, "bois_sombre")
    m.revolution([(0.62, 0.0), (0.5, 0.22), (0.4, 0.6), (0.3, 0.82), (0.0, 0.92)], (bx, by, zc + 0.45), "bronze", 14)
    m.barre((bx - 1.1, by, zc + 1.42), (bx + 1.1, by, zc + 1.42), 0.09, "bois_sombre", 6)
    zt = zc + 1.78
    b0 = [(bx + a * (bw * 0.5 + 0.35), by + b * (bw * 0.5 + 0.35), zt - 0.12) for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    b1 = [(bx + a * (bw * 0.5 - 0.25), by + b * (bw * 0.5 - 0.25), zt + 0.75) for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    haut = (bx, by, zt + 4.0)
    for i in range(4):
        j = (i + 1) % 4
        n = ((b0[i][0] + b0[j][0]) * 0.5 - bx, (b0[i][1] + b0[j][1]) * 0.5 - by, 0.6)
        m.face([b0[i], b0[j], b1[j], b1[i]], "tuile_ocre", n)
        m.face([b1[i], b1[j], haut], "tuile_ocre", n)
        m.barre(b1[i], haut, 0.06, "tuile_ocre", 4)
    m.face(b0, "bois_sombre", (0, 0, -1))
    m.barre((bx, by, zt + 3.9), (bx, by, zt + 5.0), 0.04, "fer_forge", 5)
    m.face([(bx, by, zt + 4.95), (bx + 0.7, by, zt + 4.75), (bx, by, zt + 4.5)], "camp", (0, -1, 0))
    m.face([(bx, by, zt + 4.95), (bx + 0.7, by, zt + 4.75), (bx, by, zt + 4.5)], "camp", (0, 1, 0))
    _cheminee(m, x - 2.6, y2 + 1.4, z2 + 1.6, z2 + ht + 1.0, 0.75)
    for s in (-1, 1):
        p.banniere(m, x + s * 1.2, f - 0.46, z1 - 0.1, 0.6, 1.6)
    # Devant : le foyer, au même endroit, dans une vasque de moellons ; le mât du joueur ; le puits, l'étal des actes.
    m.revolution([(1.12, 0.0), (1.2, 0.1), (1.12, 0.42), (0.92, 0.44), (0.86, 0.16)], (0, -4.3, 0.05), "moellons", 18)
    m.cylindre((0, -4.3, 0.17), 0.9, 0.08, "cendre", 16)
    for i in range(5):
        a, b = p.pol(0, -4.3, 0.62, 72 * i + 20)
        m.barre((a, b, 0.25), (0, -4.3, 0.72), 0.06, "bois_taille", 5)
    m.boite((4.6, -4.0, 0.25), (1.2, 1.2, 0.5), "moellons", 0.05)
    m.barre((4.6, -4.0, 0.5), (4.6, -4.0, 6.2), 0.1, "bois_sombre", 9, 0.07)
    m.sphere((4.6, -4.0, 6.3), 0.13, "bronze", 10, 7)
    m.barre((4.6, -4.0, 5.6), (6.0, -4.0, 5.6), 0.045, "fer_forge", 6)               # bannière en potence
    m.barre((4.6, -4.0, 5.0), (5.3, -4.0, 5.55), 0.035, "fer_forge", 5)
    p.banniere(m, 5.35, -4.0, 5.56, 1.2, 2.3)
    for s in (-1, 1):
        m.boite((s * 2.4, -5.4, 0.42), (1.6, 0.42, 0.1), "bois_taille", 0.02, s * 0.9)
        for e in (-1, 1):
            m.boite((s * 2.4 + e * 0.55 * math.cos(0.9), -5.4 + s * e * 0.55 * math.sin(0.9), 0.2), (0.12, 0.34, 0.36), "bois_taille", 0.02, s * 0.9)
    m.revolution([(0.78, 0.0), (0.8, 0.8), (0.58, 0.82), (0.55, 0.4)], (-5.4, -3.2, 0.05), "moellons", 14)
    m.cylindre((-5.4, -3.2, 0.5), 0.57, 0.03, "eau", 14)
    for s in (-1, 1):
        m.barre((-5.4 + s * 0.72, -3.2, 0.7), (-5.4 + s * 0.72, -3.2, 2.3), 0.08, "bois_sombre", 5)
    m.barre((-6.25, -3.2, 2.2), (-4.55, -3.2, 2.2), 0.08, "bois_sombre", 6)
    m.barre((-5.4, -3.2, 2.15), (-5.4, -3.2, 1.0), 0.018, "corde", 4)
    p.toit(m, -5.4, -3.2, 2.1, 1.5, 2.3, 0.75, "tuile_ocre", 0.14, 0.09, "X")
    for (a, b, q) in ((-6.0, 1.2, 0.3), (-6.3, 1.9, 0.3), (-5.9, 2.5, 0.27), (6.3, 0.2, 0.3), (6.1, -0.6, 0.27)):
        _tonneau(m, a, b, q, q * 2.6)
    p.tas_bois(m, r, -6.1, 4.4, 1.8, True, 90)
