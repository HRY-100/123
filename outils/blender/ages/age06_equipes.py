# Âge VI, Révolution industrielle : les bureaux de la zone de bureaux, et ce qu'il faut aux équipes de la ville. Deux
# immeubles de bureaux, le commissariat, la caserne de pompiers et sa tour, la décharge et son incinérateur ; la pompe à
# vapeur, l'ambulance et le tombereau, tirés par un cheval, les tas d'ordures devant les portes. Mêmes pièces que
# age06_ville.py et age06_batir.py. Façade vers -Y, sur la route. Les voitures ont l'avant vers -Y ; leurs roues, à part,
# tournent dans le jeu.

import math

import commun
import pieces as p
from age03_cite import _dallage
from age04_batir import _coffre
from age04_ville import _tonneau
from age05_ville import _buis, _cadran, _parterre
from age06_batir import METAL, OR, _arbre, _croix, _isolateurs, _lettres, _socle, _tas
from age06_monuments import _colonne, _drapeau
from age06_ville import (BLANC, BRIQUE, FER, PEINT, PIERRE, _baie, _balcon, _cheminee_ronde, _comble, _cordon, _corniche, _corps, _fenetre,
                         _grille, _lanterne, _mansarde, _marquise, _pignons, _porte, _porte_charretiere, _reverbere, _souche, _sur)
from commun import cotes

P = commun._P
ROUGE, SOMBRE = "enduit_rouge", "bois_sombre"


# --- Les bureaux ------------------------------------------------------------------------------------------------

def _entree(m, c, t, *a, **k):
    """Une porte, avancée devant le soubassement."""
    _porte(m, (c[0] + c[4] * 0.06, c[1] + c[5] * 0.06) + tuple(c[2:]), t, *a, **k)


def _bow(m, C, t, l, z0, h, niveaux, piece):
    """Travée de bureaux : une large baie de verre à petits fers à chaque niveau, entre deux piles, sur des allèges de fonte."""
    for e in range(niveaux):
        z = z0 + h * e
        p.fen(m, C, t, z + 0.62, l, h - 1.05, "metal_sombre", "vitre_fenetre", ep=0.1, bord=0.08, croix=(2, 1), piece=(piece + 5 * e) % 16)
        _sur(m, C, t, z + 0.34, l + 0.06, 0.5, 0.09, 0.1, METAL)
        for i in range(3):
            _sur(m, C, t - l * 0.33 + l * 0.33 * i, z + 0.34, l * 0.24, 0.3, 0.12, 0.05, PEINT)


def _fils(m, x, y, z, n=3):
    """Le télégraphe arrive par les toits : un mât, ses traverses, ses fils vers la rue."""
    m.barre((x, y, z), (x, y, z + 2.3), 0.06, FER, 6)
    for (k, q) in enumerate((1.5, 2.0)):
        _isolateurs(m, x, y, z + q, 1.2, n)
    for s in (-1, 1):
        m.barre((x + s * 0.5, y, z), (x, y, z + 1.4), 0.025, FER, 4)


def bureau(m, d, r):
    """Le comptoir des affaires : rez-de-chaussée de pierre, trois niveaux de bureaux derrière de grandes baies de fonte et
    de verre, l'horloge au fronton, le télégraphe sur le toit."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    x, W, D, h1 = 0.0, 9.96, 6.4, 3.4
    y = -4.86 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    z = h1 + 2.75 * 3
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    _corps(m, x, y, W, D, h1, z - h1)
    m.boite((x, y, 0.24), (W, D + 0.1, 0.48), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for k in range(6):
        _sur(m, C[0], 0.0, 0.7 + 0.48 * k, W, 0.022, 0.02, 0.03, "ombre")
    for (k, t) in enumerate((-3.35, 3.35)):                                          # les guichets
        for s in (-0.82, 0.82):
            p.fen(m, C[0], t + s, 0.9, 1.25, 2.0, SOMBRE, "vitre_fenetre", ep=0.09, bord=0.08, croix=(1, 1), piece=4 * k + int(s) + 3, appui=PIERRE)
        _sur(m, C[0], t, 3.06, 3.1, 0.24, 0.12, 0.12, PIERRE)
    _entree(m, C[0], 0.0, 1.5, 2.35, 0.14, SOMBRE, 2)
    for s in (-1, 1):
        _colonne(m, x + s * 1.18, f - 0.34, 0.16, 2.75, 0.16)
    m.boite((x, f - 0.26, 3.06), (3.1, 0.62, 0.32), PIERRE, 0.03)
    _cordon(m, x, y, W - 0.02, D, h1, 0.12, 0.26)
    for t in (-3.35, 0.0, 3.35):                                                     # les travées, entre leurs piles de brique
        _bow(m, C[0], t, 2.55, h1 + 0.1, 2.75, 3, int(t) + 6)
    for t in (-4.8, -1.68, 1.68, 4.8):
        _sur(m, C[0], t, h1 + (z - h1) * 0.5, 0.36, z - h1, 0.16, 0.18, BRIQUE)
        _sur(m, C[0], t, z - 0.45, 0.48, 0.34, 0.22, 0.24, PIERRE)
        _sur(m, C[0], t, h1 + 0.32, 0.48, 0.3, 0.2, 0.22, PIERRE)
    for e in range(3):
        for t in (-3.6, -1.2, 1.2, 3.6):
            p.fen(m, C[1], t, h1 + 2.75 * e + 0.8, 1.1, 1.5, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=int(t + 4) + 3 * e, appui=PIERRE)
    p.huis(m, C[1], 0.0, 1.1, 2.1, PEINT, BLANC, 0.1, z=0.06, bord=0.1)
    _corniche(m, x, y, W - 0.04, D, z + 0.06, 18, 0.3)
    zt = _comble(m, x, y, W, D, z + 0.14, 1.5, 0.5, recul=0.5)
    for t in (-3.35, 3.35):
        _mansarde(m, t, f + 0.1, z + 0.2, 1.1, 0.95, 5 + int(t), True)
    m.boite((x, f + 0.42, z + 1.25), (2.5, 0.84, 2.3), PIERRE, 0.03)                   # le fronton et l'horloge
    H = cotes(x, f + 0.42, 2.5, 0.84)
    _cadran(m, H[0], 0.0, z + 1.32, 0.72)
    m.loft([[(-1.5, q, z + 2.4), (1.5, q, z + 2.4), (0.0, q, z + 3.15)] for q in (f - 0.08, f + 0.9)], PIERRE)
    _sur(m, C[0], 0.0, h1 - 0.02, 5.2, 0.44, 0.24, 0.05, METAL)
    _lettres(m, C[0], 0.0, h1 - 0.02, 15, s=0.28)
    for s in (-1, 1):
        p.banniere(m, x + s * 1.68, f - 0.36, z - 0.7, 0.55, 2.4)
        _lanterne(m, C[0], s * 1.68, 2.5, 0.7)
        _souche(m, x + s * 4.66, y + 0.6, zt - 0.3, zt + 1.5, 1.6, 4)
    _fils(m, 2.2, y + 0.8, zt + 0.4)
    for s in (-1, 1):                                                                # la cour : deux jardinières, un banc, des vélos
        _parterre(m, s * 3.0, 3.6, 2.6, 1.3, 1)
    m.boite((0.0, 4.3, 0.45), (1.7, 0.42, 0.07), "bois_taille", 0.01)
    for s in (-1, 1):
        m.boite((s * 0.7, 4.3, 0.22), (0.07, 0.36, 0.44), FER)
    _reverbere(m, 0.0, 2.5, 2.9)


def bureau_b(m, d, r):
    """La compagnie d'assurances : l'angle marqué d'une tourelle de zinc, un balcon filant, des enseignes de lettres dorées."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    x, W, D, h1 = 0.0, 9.96, 6.2, 3.5
    y = -4.86 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    H = [2.85, 2.7]
    z = h1 + sum(H)
    _corps(m, x, y, W, D, 0.0, h1, PIERRE)
    _corps(m, x, y, W, D, h1, z - h1)
    m.boite((x, y, 0.24), (W, D + 0.1, 0.48), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for (k, t) in enumerate((-3.6, -1.35, 0.9)):                                      # le hall, en trois arches vitrées
        _baie(m, C[0], t, 1.75, 2.9)
    _entree(m, C[0], 3.55, 1.35, 2.3, 0.14, SOMBRE, 2)
    _sur(m, C[0], -1.35, h1 - 0.18, 6.4, 0.42, 0.16, 0.05, METAL)
    _lettres(m, C[0], -1.35, h1 - 0.18, 17, s=0.2)
    q = h1
    for (e, h) in enumerate(H):
        _cordon(m, x, y, W - 0.02, D, q, 0.1, 0.22)
        for (i, t) in enumerate((-4.0, -2.35, -0.7, 0.95)):
            _fenetre(m, C[0], t, q + (0.36 if e == 0 else 0.62), 0.95, h - (1.0 if e == 0 else 1.25), 3 * i + 5 * e + 2, True)
        for t in (-3.6, -1.2, 1.2, 3.6):
            p.fen(m, C[1], t, q + 0.7, 1.05, 1.5, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=int(t + 5) + 4 * e, appui=PIERRE)
        if e == 0:
            _balcon(m, C[0], -1.52, q + 0.14, 6.5, 0.6, 5)
        q += h
    p.huis(m, C[1], -1.2, 1.1, 2.1, PEINT, BLANC, 0.1, z=0.06, bord=0.1)
    _corniche(m, x, y, W - 0.04, D, z + 0.06, 18, 0.26)
    zt = _comble(m, x, y, W, D, z + 0.14, 1.9, 0.6)
    for (i, t) in enumerate((-4.0, -2.35, -0.7, 0.95)):
        _mansarde(m, t, f + 0.1, z + 0.2, 0.72, 1.1, 5 * i + 2, i % 2 == 0)
    # La tourelle, au-dessus de l'entrée.
    (tx, ty, R) = (3.55, f + 1.02, 1.28)
    m.revolution([(0.5, 0.0), (R, 0.55), (R, z - h1 + 1.9), (R + 0.16, z - h1 + 2.0), (R + 0.16, z - h1 + 2.2), (0.0, z - h1 + 2.2)], (tx, ty, h1 - 0.35), PIERRE, 16)
    for e in range(3):
        zf = h1 + 0.72 + 2.8 * e
        for a in (-1.05, 0.0, 1.05):
            (ca, sa) = (math.sin(a), -math.cos(a))
            c = (tx + ca * R * 0.96, ty + sa * R * 0.96)
            u = (-sa, ca)
            haut = 1.55 if e < 2 else 1.0
            pt = lambda t, zz, s: (c[0] + u[0] * t + ca * s, c[1] + u[1] * t + sa * s, zz)
            m.face([pt(-0.36, zf, 0.1), pt(0.36, zf, 0.1), pt(0.36, zf + haut, 0.1), pt(-0.36, zf + haut, 0.1)], "vitre_fenetre", (ca, sa, 0), commun.uv_piece(3 + e * 4 + int(a * 2)))
            for (a0, b0) in ((pt(-0.4, zf, 0.1), pt(-0.4, zf + haut, 0.1)), (pt(0.4, zf, 0.1), pt(0.4, zf + haut, 0.1)), (pt(-0.4, zf + haut, 0.1), pt(0.4, zf + haut, 0.1)),
                             (pt(-0.4, zf, 0.1), pt(0.4, zf, 0.1)), (pt(0.0, zf, 0.1), pt(0.0, zf + haut, 0.1)), (pt(-0.4, zf + haut * 0.55, 0.1), pt(0.4, zf + haut * 0.55, 0.1))):
                m.barre(a0, b0, 0.035, BLANC, 4)
    zd = z + 1.88
    m.revolution([(R + 0.1, 0.0), (R * 0.98, 0.5), (R * 0.72, 1.15), (R * 0.3, 1.7), (0.12, 2.0), (0.1, 2.5), (0.16, 2.6), (0.0, 3.0)], (tx, ty, zd), "zinc", 16)
    m.barre((tx, ty, zd + 2.9), (tx, ty, zd + 3.9), 0.03, FER, 5)
    m.face([(tx, ty, zd + 3.85), (tx + 0.95, ty, zd + 3.75), (tx + 0.95, ty, zd + 3.3), (tx, ty, zd + 3.35)], "camp", (0, -1, 0))
    m.face([(tx, ty + 0.01, zd + 3.85), (tx + 0.95, ty + 0.01, zd + 3.75), (tx + 0.95, ty + 0.01, zd + 3.3), (tx, ty + 0.01, zd + 3.35)], "camp", (0, 1, 0))
    for t in (-4.7, 2.0):
        p.banniere(m, t, f - 0.2, z - 0.5, 0.5, 2.2)
    _lanterne(m, C[0], 2.5, 2.7, 0.7)
    _souche(m, x - 4.66, y + 0.4, zt - 0.3, zt + 1.5, 1.8, 4)
    _fils(m, -1.6, y + 0.9, zt + 0.45)
    for (a, b, q) in ((-3.7, 3.4, 0.05), (-2.9, 3.5, -0.1), (-3.3, 4.2, 0.2)):         # les caisses de papier, dans la cour
        _coffre(m, a, b, q)
    _buis(m, r, 0.0, 4.2, 0.4)
    _buis(m, r, 1.2, 4.2, 0.36)
    _parterre(m, 3.2, 3.6, 2.6, 1.6, 2)


# --- Le commissariat -------------------------------------------------------------------------------------------------

def commissariat(m, d, r):
    """Le poste de police : deux niveaux de brique et de pierre, le perron entre ses deux lanternes bleues, les cellules à
    barreaux du côté de la cour, la tour et sa cloche."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.2)
    x, W, D, h1, h2 = 0.0, 9.96, 6.0, 3.3, 3.0
    y = -4.86 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    z = h1 + h2
    _corps(m, x, y, W, D, 0.0, z)
    m.boite((x, y, 0.4), (W, D + 0.12, 0.8), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for (k, t) in enumerate((-3.75, -2.1, 2.1, 3.75)):
        _fenetre(m, C[0], t, 1.15, 0.95, 1.6, 3 * k + 1, True)
        _fenetre(m, C[0], t, h1 + 0.7, 0.95, 1.55, 3 * k + 8)
    _corps(m, x, f + 0.1, 2.7, 0.5, 0.0, z + 0.5, PIERRE)                               # l'avant-corps
    A = cotes(x, f + 0.1, 2.7, 0.5)
    _entree(m, A[0], 0.0, 1.35, 2.3, 0.36, PEINT, 3)
    _fenetre(m, A[0], 0.0, h1 + 0.75, 1.15, 1.55, 6, True)
    _sur(m, A[0], 0.0, 3.35, 2.5, 0.42, 0.08, 0.06, METAL)
    _lettres(m, A[0], 0.0, 3.35, 6, 0.2, 0.28, 0.12, OR, 0.32, 9)
    m.loft([[(-1.6, q, z + 0.5), (1.6, q, z + 0.5), (0.0, q, z + 1.35)] for q in (f - 0.25, f + 0.6)], PIERRE)
    for s in (-1, 1):                                                                # les deux lanternes bleues
        q = P(A[0], s * 1.12, 2.55, 0.5)
        m.barre(P(A[0], s * 1.12, 2.35, 0.0), (q[0], q[1], q[2] - 0.12), 0.03, FER, 5)
        m.sphere(q, 0.2, "bleu", 10, 7)
        m.cylindre((q[0], q[1], q[2] + 0.22), 0.13, 0.08, FER, 8)
        m.sphere((q[0], q[1], q[2]), 0.1, "lumiere_froide", 8, 6)
    _cordon(m, x, y, W - 0.02, D, h1, 0.08, 0.2)
    for i in range(5):                                                               # les cellules, sur la cour
        t = -3.8 + 1.9 * i
        if i == 2:
            _entree(m, C[1], t, 1.0, 2.1, mat=METAL, marches=1, imposte=False)
            continue
        p.fen(m, C[1], t, 1.7, 0.9, 0.75, METAL, "ombre", ep=0.07, bord=0.08, croix=(0, 0), appui=PIERRE)
        for k in range(5):
            m.barre(P(C[1], t - 0.36 + 0.18 * k, 1.68, 0.1), P(C[1], t - 0.36 + 0.18 * k, 2.47, 0.1), 0.02, FER, 4)
    for t in (-3.6, -1.2, 1.2, 3.6):
        p.fen(m, C[1], t, h1 + 0.75, 0.95, 1.4, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=int(t + 6), appui=PIERRE)
    _corniche(m, x, y, W - 0.06, D, z + 0.06, 15, 0.18)
    ht = 1.9
    p.toit(m, x, y, W - 0.44, D, z + 0.1, ht, "ardoise", 0.14, 0.12, "X")
    _pignons(m, x, y, W, D, z, ht)
    m.boite((-3.3, y, z + ht + 0.5), (1.5, 1.5, 1.7), BRIQUE)                           # la tour de guet et sa cloche
    m.boite((-3.3, y, z + ht + 1.4), (1.75, 1.75, 0.16), PIERRE, 0.02)
    for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.boite((-3.3 + a * 0.62, y + b * 0.62, z + ht + 2.05), (0.16, 0.16, 1.2), BLANC)
    m.revolution([(0.3, 0.0), (0.24, 0.12), (0.18, 0.36), (0.0, 0.46)], (-3.3, y, z + ht + 1.75), OR, 10)
    m.loft([[(-3.3 + a * k, y + b * k, q) for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for (k, q) in ((0.95, z + ht + 2.65), (0.5, z + ht + 3.1), (0.06, z + ht + 3.9))], "zinc")
    _drapeau(m, -3.3, y, z + ht + 3.7, 1.7, 0.95)
    _souche(m, 4.62, y + 0.5, z + 0.9, z + ht + 1.0, 1.2, 3)
    for s in (-1, 1):
        p.banniere(m, s * 1.02, f - 0.24, z + 0.1, 0.45, 1.6)
    m.boite((-3.4, 3.1, 1.3), (2.8, 2.4, 2.6), BRIQUE)                                 # l'écurie, dans la cour
    p.toit(m, -3.4, 3.1, 2.9, 2.5, 2.6, 0.9, "ardoise", 0.12, 0.1, "X")
    E = cotes(-3.4, 3.1, 2.8, 2.4)
    _porte_charretiere(m, E[2], 0.0, 1.4, 2.0)
    for (a, b) in (((4.8, 1.2), (4.8, 4.8)), ((-1.8, 4.8), (4.8, 4.8))):
        _grille(m, a, b, 1.7, 0.22, 0.4)
    _reverbere(m, 0.4, 3.0, 2.9)
    _tonneau(m, 3.9, 4.2)
    for (a, b, q) in ((2.7, 4.2, 0.05), (3.2, 3.6, 0.2)):
        _coffre(m, a, b, q)


# --- La caserne de pompiers ------------------------------------------------------------------------------------------------

def caserne(m, d, r):
    """La caserne : deux grandes portes rouges sur la rue, le dortoir au-dessus et son mât de descente, la haute tour où sèchent
    les tuyaux et d'où l'on guette, la cloche d'alarme."""
    p.sol(m, r, 4.95, 4.95, "sol", irreg=0.03)
    _dallage(m, r, 4.7, 4.7, 1.3)
    tw = 2.7                                                                         # la tour, à gauche
    x, W, D, h1, h2 = tw * 0.5, 9.96 - tw, 6.6, 3.9, 2.9
    y = -4.86 + D * 0.5
    f, g = y - D * 0.5, y + D * 0.5
    z = h1 + h2
    _corps(m, x, y, W, D, 0.0, z)
    m.boite((x, y, 0.25), (W, D + 0.1, 0.5), PIERRE, 0.03)
    C = cotes(x, y, W, D)
    for s in (-1, 1):                                                                # les remises
        t = s * 1.78
        _sur(m, C[0], t, 1.62, 2.7, 3.24, 0.02, 0.03, "ombre")
        for e in (-1, 1):
            q = t + e * 0.67
            _sur(m, C[0], q, 1.2, 1.28, 2.3, 0.09, 0.07, ROUGE)
            commun.vitre_sur_cote(m, C[0], q, 2.72, 1.1, 0.72, 0.09, "vitre_fenetre", 5 + s + e)
            for (zz, hh) in ((0.75, 0.9), (1.78, 0.8)):
                _sur(m, C[0], q, zz, 0.98, hh, 0.11, 0.03, "camp" if hh == 0.8 else ROUGE)
            for zz in (0.24, 1.3, 2.3, 3.12):
                _sur(m, C[0], q, zz, 1.3, 0.08, 0.13, 0.05, BLANC)
            m.sphere(P(C[0], q - e * 0.52, 1.3, 0.16), 0.05, OR, 6, 4)
        _sur(m, C[0], t, 3.42, 3.1, 0.34, 0.14, 0.15, PIERRE)
        _sur(m, C[0], t, 3.46, 0.34, 0.5, 0.2, 0.2, PIERRE)
    for t in (-3.46, 0.0, 3.46):
        _sur(m, C[0], t, h1 * 0.5, 0.42, h1, 0.16, 0.18, BRIQUE)
        _sur(m, C[0], t, h1 - 0.1, 0.54, 0.22, 0.22, 0.24, PIERRE)
    _cordon(m, x, y, W - 0.02, D, h1 + 0.02, 0.1, 0.2)
    _sur(m, C[0], 0.0, h1 + 0.32, 5.4, 0.42, 0.1, 0.06, ROUGE)
    _lettres(m, C[0], 0.0, h1 + 0.32, 17, s=0.14)
    for (i, t) in enumerate((-2.7, -0.9, 0.9, 2.7)):                                  # le dortoir
        _fenetre(m, C[0], t, h1 + 0.95, 0.95, 1.35, 4 * i + 2, True)
        p.fen(m, C[1], t, h1 + 0.8, 0.95, 1.4, BLANC, ep=0.07, bord=0.07, croix=(1, 1), piece=4 * i + 1, appui=PIERRE)
    for s in (-1, 1):
        _porte_charretiere(m, C[1], s * 1.8, 2.2, 2.7, ROUGE)
    _corniche(m, x, y, W - 0.06, D, z + 0.06, 13, 0.18)
    ht = 1.9
    p.toit(m, x, y, W - 0.3, D, z + 0.1, ht, "ardoise", 0.14, 0.12, "X")
    k = x + W * 0.5
    m.loft([[(k - a, yy, zz) for (yy, zz) in ((y - D * 0.5, z), (y + D * 0.5, z), (y, z + ht + 0.12))] for a in (0.0, 0.24)], BRIQUE)
    _souche(m, k - 0.4, y + 0.9, z + 0.7, z + ht + 1.0, 1.2, 3)
    tx, ty, th = -4.98 + tw * 0.5, f + tw * 0.5 + 0.02, 12.2                              # la tour
    _corps(m, tx, ty, tw, tw, 0.0, th)
    m.boite((tx, ty, 0.35), (tw, tw + 0.12, 0.7), PIERRE, 0.03)
    T = cotes(tx, ty, tw, tw)
    for (i, t) in enumerate((-1.18, 1.18)):
        for k in (0, 1, 2, 3):
            _sur(m, T[k], t, th * 0.5, 0.3, th, 0.05, 0.07, BRIQUE)
    _entree(m, T[0], 0.0, 0.95, 2.1, mat=ROUGE, marches=2)
    for k in (0, 1, 2, 3):
        for zz in (3.7, 6.2, 8.5):
            if k in (0, 3) or zz > 7.0:
                p.fen(m, T[k], 0.0, zz, 0.7, 1.25, BLANC, ep=0.07, bord=0.06, croix=(1, 1), piece=int(zz) + k, appui=PIERRE)
    for zz in (3.2, 5.8, 10.3):
        _cordon(m, tx, ty, tw, tw, zz, 0.07, 0.16)
    for k in (0, 1, 2, 3):                                                           # le guet : une baie ouverte de chaque côté
        _sur(m, T[k], 0.0, 11.2, 1.5, 1.35, 0.02, 0.03, "ombre")
        for t in (-0.42, 0.42):
            _sur(m, T[k], t, 11.2, 0.12, 1.35, 0.06, 0.08, PIERRE)
        _sur(m, T[k], 0.0, 10.5, 1.8, 0.1, 0.12, 0.12, PIERRE)
    _cordon(m, tx, ty, tw, tw, th + 0.05, 0.22, 0.2)
    m.loft([[(tx + a * q, ty + b * q, zz) for (a, b) in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for (q, zz) in ((1.55, th + 0.15), (0.95, th + 1.2), (0.08, th + 2.6))], "ardoise")
    _drapeau(m, tx, ty, th + 2.4, 1.6, 0.95)
    q = P(T[0], 0.95, 9.7, 0.55)                                                      # la cloche d'alarme
    m.barre(P(T[0], 0.95, 10.0, 0.0), (q[0], q[1], q[2] + 0.36), 0.03, FER, 5)
    m.revolution([(0.26, 0.0), (0.2, 0.1), (0.15, 0.3), (0.0, 0.4)], q, OR, 10)
    p.banniere(m, x, f - 0.32, z - 0.3, 0.6, 1.5)
    _lanterne(m, C[0], -3.2, 3.0, 0.8)
    _lanterne(m, C[0], 3.2, 3.0, 0.8)
    for (i, a) in enumerate((-0.9, -0.3, 0.3, 0.9)):                                  # dans la cour, les tuyaux qui sèchent et les seaux
        m.barre((-3.6 + a, 2.6, 2.4), (-3.6 + a, 2.6, 0.35), 0.05, "lin", 6)
    for s in (-1, 1):
        m.barre((-3.6 + s * 1.25, 2.6, 0.0), (-3.6 + s * 1.25, 2.6, 2.5), 0.05, "bois_taille", 5)
    m.barre((-4.85, 2.6, 2.45), (-2.35, 2.6, 2.45), 0.05, "bois_taille", 5)
    for i in range(6):
        m.revolution([(0.11, 0.0), (0.15, 0.28), (0.12, 0.28), (0.09, 0.05)], (-1.4 + 0.36 * i, 4.4, 0.06), ROUGE, 9)
    m.boite((2.8, 3.6, 0.42), (2.6, 1.3, 0.8), PIERRE, 0.03)                            # le bassin
    m.boite((2.8, 3.6, 0.8), (2.3, 1.0, 0.05), "eau")


# --- La décharge ----------------------------------------------------------------------------------------------------------

def _ordures(m, r, x, y, R, h, n, z=0.05):
    """Un tas d'ordures : cendres, caisses crevées, tessons, chiffons, os et boîtes de fer."""
    _tas(m, r, x, y, R, h, "cendre", int(n * 0.5), z)
    for i in range(n):
        (a, b) = (r.uniform(0, 2 * math.pi), math.sqrt(r.random()))
        c = (x + R * b * math.cos(a), y + R * b * math.sin(a), z + h * (1.0 - b) + 0.05)
        k = i % 6
        if k == 0:
            m.boite(c, (r.uniform(0.18, 0.4), r.uniform(0.12, 0.3), 0.05), "bois_taille", 0.0, r.uniform(0, 3.1))
        elif k == 1:
            m.cylindre((c[0], c[1], c[2] + 0.04), 0.07, 0.15, "zinc", 7)
        elif k == 2:
            p.rocher(m, r, c, r.uniform(0.1, 0.17), "lin", (1.0, 1.0, 0.5), False, 0.4)
        elif k == 3:
            p.rocher(m, r, c, r.uniform(0.09, 0.15), "argile", (1.0, 1.0, 0.6), False, 0.4)
        elif k == 4:
            p.rocher(m, r, c, r.uniform(0.09, 0.15), "herbe", (1.0, 1.0, 0.6), False, 0.4)
        else:
            m.barre(c, (c[0] + r.uniform(-0.3, 0.3), c[1] + r.uniform(-0.3, 0.3), c[2] + 0.06), 0.022, "os", 4)


def decharge(m, d, r):
    """La décharge, close de planches : la bascule et sa cabane à l'entrée, l'incinérateur et sa cheminée, les fosses où les
    tombereaux versent, le hangar des chiffonniers."""
    _socle(m, 6.95, 6.95, 0.6)
    p.sol(m, r, 6.95, 6.95, "terre_battue", irreg=0.02, herbe=False)
    p.sol(m, r, 6.2, 5.4, "cendre", 0.07, 0.2, 1.0, irreg=0.16, herbe=False)
    f = -6.88
    for (a, b, u, v) in ((-6.88, 6.88, 6.88, 6.88), (-6.88, -6.88, -6.88, 6.88), (6.88, -6.88, 6.88, 6.88), (-6.88, -6.88, -2.6, -6.88), (2.2, -6.88, 6.88, -6.88)):
        L = math.dist((a, b), (u, v))                                               # la palissade
        n = int(L / 0.34)
        for i in range(n):
            t = (i + 0.5) / n
            c = (a + (u - a) * t, b + (v - b) * t)
            h = 1.85 + 0.12 * ((i * 7) % 3)
            m.boite((c[0], c[1], h * 0.5), (0.3, 0.06, h) if b == v else (0.06, 0.3, h), "bois_taille" if (i * 5) % 4 else SOMBRE)
        for zz in (0.55, 1.45):
            m.barre((a, b, zz), (u, v, zz), 0.045, SOMBRE, 4)
    for s in (-2.6, 2.2):                                                            # l'entrée
        m.boite((s, f, 1.5), (0.5, 0.5, 3.0), BRIQUE)
        m.boite((s, f, 3.06), (0.66, 0.66, 0.16), PIERRE, 0.03)
    m.boite((-0.2, f, 3.6), (5.4, 0.14, 0.6), PEINT)
    _lettres(m, (-0.2, f - 0.02, 5.4, "X", 0, -1), 0.0, 3.6, 13, s=0.1)
    for s in (-2.6, 2.2):
        m.barre((s, f, 3.0), (s, f, 3.9), 0.06, FER, 5)
    m.boite((-0.2, -5.0, 0.11), (3.4, 2.6, 0.1), METAL, 0.01)                          # la bascule
    for t in (-1.0, 0.0, 1.0):
        m.boite((-0.2, -5.0 + t, 0.17), (3.3, 0.08, 0.03), FER)
    x, y, W, D, h = 4.75, -5.35, 4.1, 2.9, 2.8                                           # la cabane du peseur
    _corps(m, x, y, W, D, 0.0, h)
    C = cotes(x, y, W, D)
    _entree(m, C[3], 0.4, 0.9, 2.0, mat=PEINT, marches=1, imposte=False)
    _fenetre(m, C[0], 0.0, 1.05, 1.5, 1.2, 7)
    p.toit(m, x, y, W + 0.1, D, h, 1.0, "ardoise", 0.16, 0.12, "X")
    m.loft([[(q, yy, zz) for (yy, zz) in ((y - D * 0.5, h), (y + D * 0.5, h), (y, h + 1.0))] for q in (x - W * 0.5, x - W * 0.5 + 0.2)], BRIQUE)
    _souche(m, x + 1.2, y, h + 0.4, h + 1.9, 0.6, 1, 0.45)
    p.banniere(m, 2.55, f - 0.32, 2.9, 0.5, 1.3)
    ix, iy, iw, idp = 3.5, 4.2, 5.6, 4.0                                                # l'incinérateur
    _corps(m, ix, iy, iw, idp, 0.0, 3.6)
    m.boite((ix, iy, 0.25), (iw + 0.1, idp + 0.1, 0.5), PIERRE, 0.03)
    I = cotes(ix, iy, iw, idp)
    for t in (-1.6, 0.0, 1.6):
        _sur(m, I[0], t, 1.15, 1.1, 1.25, 0.03, 0.04, METAL)
        _sur(m, I[0], t, 1.15, 0.72, 0.62, 0.07, 0.03, "braise")
        _sur(m, I[0], t, 1.9, 1.35, 0.2, 0.1, 0.12, PIERRE)
        _sur(m, I[0], t, 0.42, 1.3, 0.12, 0.3, 0.3, PIERRE)
    for t in (-2.4, -0.8, 0.8, 2.4):
        _sur(m, I[0], t, 1.8, 0.3, 3.6, 0.1, 0.12, BRIQUE)
    _corniche(m, ix, iy, iw - 0.06, idp, 3.66, 9, 0.14)
    p.toit(m, ix, iy, iw + 0.1, idp, 3.72, 1.1, "zinc", 0.16, 0.12, "X")
    _cheminee_ronde(m, 5.6, 5.2, 12.6, 0.66, 3.4)
    for s in (0.7, 1.35):                                                            # la rampe où l'on verse
        m.barre((s, 1.6, 0.1), (s, 3.2, 2.6), 0.06, FER, 5)
    m.loft([[(0.55, 1.5, 0.06), (1.5, 1.5, 0.06), (1.5, 3.4, 2.6), (0.55, 3.4, 2.6)], [(0.55, 1.5, 0.14), (1.5, 1.5, 0.14), (1.5, 3.4, 2.7), (0.55, 3.4, 2.7)]], METAL)
    _ordures(m, r, -3.9, 4.3, 2.4, 1.75, 90)
    _ordures(m, r, -4.2, -0.1, 1.9, 1.15, 60)
    _ordures(m, r, 0.3, 0.2, 1.3, 0.7, 34)
    hx, hy = -4.6, -4.4                                                              # le hangar des chiffonniers
    for (a, b) in ((-6.5, -5.9), (-2.9, -5.9), (-6.5, -2.9), (-2.9, -2.9)):
        m.barre((a, b, 0.0), (a, b, 2.5 if b < -4 else 2.9), 0.09, "bois_brut", 7)
    m.loft([[(q, -6.2, 2.5), (q, -2.6, 2.95), (q, -2.6, 3.03), (q, -6.2, 2.58)] for q in (-6.8, -2.6)], "zinc")
    for (a, b, c, t) in ((-6.0, -5.3, 0.05, "lin"), (-5.2, -5.35, 0.05, "camp"), (-4.4, -5.3, 0.05, "lin"), (-5.6, -5.3, 0.6, "lin")):
        m.boite((a, b, c + 0.3), (0.75, 0.7, 0.55), t, 0.08)
    for (a, b) in ((-3.6, -5.3), (-3.6, -4.6), (-6.1, -3.6)):
        _tonneau(m, a, b)


# --- Les voitures -----------------------------------------------------------------------------------------------------------

def _roue_bois(m, x, y, z, R, mat="camp", n=12, s=1):
    """Roue à rayons, cerclée de fer, dans le plan YZ."""
    N = 20
    for i in range(N):
        (a, b) = (2 * math.pi * i / N, 2 * math.pi * (i + 1) / N)
        g = lambda t, q: (x, y + q * math.cos(t), z + q * math.sin(t))
        m.barre(g(a, R - 0.03), g(b, R - 0.03), 0.035, FER, 5)
        m.barre(g(a, R - 0.09), g(b, R - 0.09), 0.04, mat, 5)
    for i in range(n):
        a = 2 * math.pi * i / n
        m.barre((x, y + 0.06 * math.cos(a), z + 0.06 * math.sin(a)), (x, y + (R - 0.1) * math.cos(a), z + (R - 0.1) * math.sin(a)), 0.022, mat, 5)
    m.cylindre((x, y, z), 0.085, 0.2, OR, 10, axe="X")


def _essieu(R, mat, voie):
    def f(m, d, r):
        for s in (-1, 1):
            _roue_bois(m, s * voie, 0, 0, R, mat)
        m.barre((-voie, 0, 0), (voie, 0, 0), 0.04, FER, 6)
    return f


def _brancards(m, y0, y1, z0, z1, l=0.5):
    """Les deux bras entre lesquels marche le cheval."""
    for s in (-1, 1):
        m.barre((s * l, y0, z0), (s * l * 0.92, (y0 + y1) * 0.5, z1), 0.042, "bois_taille", 6)
        m.barre((s * l * 0.92, (y0 + y1) * 0.5, z1), (s * l * 0.86, y1, z1 + 0.04), 0.036, "bois_taille", 6)


def _siege(m, y, z, l=1.3):
    m.boite((0, y, z), (l, 0.46, 0.1), SOMBRE, 0.02)
    m.boite((0, y, z + 0.09), (l - 0.08, 0.42, 0.1), "labour", 0.04)
    m.boite((0, y + 0.24, z + 0.32), (l, 0.07, 0.42), "labour", 0.03)
    for s in (-1, 1):
        m.barre((s * l * 0.5, y + 0.24, z + 0.3), (s * l * 0.5, y - 0.2, z + 0.24), 0.02, FER, 4)


def pompe(m, d, r):
    """La pompe à vapeur : chaudière de cuivre et son foyer, cylindres, volant, tuyaux enroulés, seaux et lanternes. Essieux à
    y = −0,95 (R 0,45) et 0,95 (R 0,62) ; le cheval, devant, entre les brancards."""
    for s in (-1, 1):
        m.boite((s * 0.36, 0.0, 0.82), (0.09, 2.9, 0.13), ROUGE)
        for (y, z) in ((-0.95, 0.6), (0.95, 0.72)):
            m.boite((s * 0.42, y, z), (0.08, 0.8, 0.05), FER)
    m.boite((0, -0.75, 0.92), (1.05, 1.1, 0.08), ROUGE)
    m.boite((0, 1.45, 0.62), (1.0, 0.5, 0.07), SOMBRE)                                   # le marchepied du chauffeur
    for s in (-1, 1):
        m.barre((s * 0.4, 1.25, 0.82), (s * 0.4, 1.45, 0.62), 0.03, FER, 4)
    m.revolution([(0.4, 0.0), (0.44, 0.06), (0.44, 0.4), (0.4, 0.46), (0.4, 1.15), (0.43, 1.2), (0.3, 1.4), (0.16, 1.5), (0.14, 1.95), (0.2, 2.02), (0.2, 2.1), (0.1, 2.1)], (0, 0.85, 0.55), "cuivre", 18)
    for z in (0.62, 1.02, 1.72):
        m.cylindre((0, 0.85, z), 0.455 if z < 1.5 else 0.43, 0.05, OR, 18)
    m.boite((0, 1.28, 0.78), (0.34, 0.06, 0.28), METAL)
    m.boite((0, 1.315, 0.78), (0.24, 0.02, 0.16), "braise")
    for s in (-1, 1):                                                                # les cylindres et leurs bielles
        m.cylindre((s * 0.2, 0.2, 1.25), 0.13, 0.42, OR, 12)
        m.cylindre((s * 0.2, 0.2, 1.48), 0.15, 0.05, METAL, 12)
        m.barre((s * 0.2, 0.2, 1.05), (s * 0.2, 0.2, 0.9), 0.03, METAL, 6)
        m.barre((s * 0.2, 0.34, 1.3), (s * 0.2, 0.5, 1.4), 0.04, "cuivre", 6)
        m.sphere((s * 0.24, -0.12, 1.12), 0.17, "cuivre", 10, 8)                           # les cloches à air
        m.barre((s * 0.4, 0.05, 0.98), (s * 0.66, 0.05, 0.98), 0.055, OR, 8)
        m.cylindre((s * 0.68, 0.05, 0.98), 0.085, 0.06, OR, 10, axe="X")
        q = (s * 0.62, -1.35, 1.35)                                                     # les lanternes
        m.boite(q, (0.17, 0.17, 0.24), "lumiere_chaude", 0.02)
        m.boite((q[0], q[1], q[2] + 0.16), (0.21, 0.21, 0.05), OR, 0.02)
        m.barre((q[0], q[1], q[2] - 0.12), (s * 0.5, -1.2, 0.94), 0.02, OR, 4)
        for i in range(3):                                                            # les seaux
            m.revolution([(0.09, 0.0), (0.12, 0.22), (0.1, 0.22), (0.075, 0.03)], (s * 0.62, -0.32 + 0.26 * i - 0.1, 0.62), ROUGE, 8)
    N = 14
    for i in range(N):                                                               # le volant
        (a, b) = (2 * math.pi * i / N, 2 * math.pi * (i + 1) / N)
        m.barre((0, 0.2 + 0.3 * math.cos(a), 1.02 + 0.3 * math.sin(a)), (0, 0.2 + 0.3 * math.cos(b), 1.02 + 0.3 * math.sin(b)), 0.03, ROUGE, 5)
    for k in range(3):                                                               # les tuyaux, enroulés sous le siège
        for i in range(16):
            (a, b) = (2 * math.pi * i / 16, 2 * math.pi * (i + 1) / 16)
            R = 0.24 - 0.07 * k
            m.barre((0.05, -0.55 + R * math.cos(a), 1.22 + R * math.sin(a)), (0.05, -0.55 + R * math.cos(b), 1.22 + R * math.sin(b)), 0.036, "lin", 5)
    m.boite((0, -0.98, 1.2), (1.05, 0.5, 0.5), ROUGE, 0.02)
    for s in (-1, 1):
        m.boite((s * 0.535, -0.98, 1.2), (0.02, 0.36, 0.3), "camp")
    _siege(m, -1.0, 1.5, 1.1)
    m.loft([[(q, -1.3, 0.94), (q, -1.62, 1.02), (q, -1.62, 1.07), (q, -1.3, 0.99)] for q in (-0.5, 0.5)], SOMBRE)
    _brancards(m, -1.35, -3.6, 0.78, 1.02)


def ambulance(m, d, r):
    """La voiture d'ambulance : caisse blanche à la croix verte, siège du cocher sous l'auvent, porte à l'arrière. Essieux à
    y = −0,95 (R 0,45) et 1,0 (R 0,58)."""
    for s in (-1, 1):
        m.boite((s * 0.42, 0.1, 0.72), (0.08, 3.0, 0.1), METAL)
        for (y, z) in ((-0.95, 0.58), (1.0, 0.66)):
            m.boite((s * 0.46, y, z), (0.08, 0.8, 0.05), FER)
    m.boite((0, 0.72, 1.62), (1.34, 2.05, 1.6), BLANC, 0.04)
    m.boite((0, 0.72, 0.86), (1.38, 2.1, 0.12), "camp", 0.02)
    m.boite((0, 0.72, 2.3), (1.37, 2.08, 0.06), "camp")
    n = 6                                                                             # le toit bombé, jusqu'au-dessus du cocher
    t = [(-0.76 + 1.52 * i / n, 2.42 + 0.14 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    m.loft([[(x, y, q) for (x, q) in t] + [(x, y, q - 0.05) for (x, q) in reversed(t)] for y in (-1.3, 1.85)], METAL)
    S = cotes(0, 0.72, 1.34, 2.05)
    for k in (2, 3):
        _croix(m, S[k], 0.1, 1.5, 0.52, 0.03, False)
        for q in (-0.62, 0.72):
            commun.vitre_sur_cote(m, S[k], q, 2.0, 0.36, 0.34, 0.02, "vitre_fenetre", 4 + k)
            commun.cadre(m, S[k], q, 2.0, 0.36, 0.34, 0.04, 0.0, 0.03, SOMBRE)
    _sur(m, S[1], 0.0, 1.55, 0.05, 1.4, 0.03, 0.03, SOMBRE)                            # la porte, à l'arrière
    _croix(m, S[1], 0.0, 1.45, 0.36, 0.05, False)
    m.boite((0, 1.98, 0.62), (0.7, 0.3, 0.05), FER)
    for s in (-1, 1):
        m.barre((s * 0.3, 1.76, 0.8), (s * 0.3, 1.98, 0.62), 0.022, FER, 4)
        m.barre((s * 0.7, -1.22, 1.2), (s * 0.7, -1.22, 2.44), 0.024, FER, 5)
        q = (s * 0.74, -0.42, 1.75)
        m.boite(q, (0.15, 0.17, 0.24), "lumiere_chaude", 0.02)
        m.boite((q[0], q[1], q[2] + 0.16), (0.19, 0.2, 0.05), OR, 0.02)
    m.boite((0, -0.9, 0.86), (1.24, 1.0, 0.08), SOMBRE)
    m.boite((0, -0.6, 1.1), (1.2, 0.44, 0.44), SOMBRE, 0.02)
    _siege(m, -0.66, 1.36, 1.2)
    m.loft([[(q, -1.3, 0.88), (q, -1.55, 1.12), (q, -1.55, 1.17), (q, -1.3, 0.93)] for q in (-0.55, 0.55)], SOMBRE)
    _brancards(m, -1.3, -3.6, 0.76, 1.02)


def tombereau(m, d, r):
    """Le tombereau des éboueurs : caisse de planches évasée, haute sur ses deux roues, bavette de tôle, balais et pelles.
    Essieu à y = 0,35 (R 0,7)."""
    k = lambda e, z: [(-0.55 - e, -0.75 - e * 0.6, z), (0.55 + e, -0.75 - e * 0.6, z), (0.55 + e, 1.4 + e, z), (-0.55 - e, 1.4 + e, z)]
    m.loft([k(0.0, 0.84), k(0.06, 1.1), k(0.14, 1.62)], PEINT)
    m.loft([k(-0.06, 1.5), k(0.06, 1.625)], "ombre")
    for (e, z) in ((0.02, 0.9), (0.07, 1.2), (0.15, 1.6)):
        q = k(e, z)
        for (a, b) in zip(q, q[1:] + q[:1]):
            m.barre(a, b, 0.032, FER if z > 1.0 else SOMBRE, 4)
    for s in (-1, 1):
        for y in (-0.7, 0.35, 1.35):
            m.barre((s * 0.56, y, 0.84), (s * 0.72, y * 1.05, 1.64), 0.032, SOMBRE, 4)
        m.boite((s * 0.42, 0.2, 0.76), (0.09, 2.5, 0.12), SOMBRE)
        m.boite((s * 0.68, 0.35, 1.3), (0.02, 0.62, 0.34), "camp", 0.0)
    _brancards(m, -1.0, -3.5, 0.76, 1.02)
    m.boite((0, -0.98, 1.3), (1.2, 0.36, 0.07), SOMBRE, 0.01)                              # la planche du conducteur
    for (x, mat) in ((-0.3, "feuille_seche"), (0.25, "feuille_seche")):                # les balais, à l'arrière
        m.barre((x, 1.66, 0.7), (x + 0.05, 1.7, 2.1), 0.022, "bois_taille", 5)
        m.revolution([(0.03, 0.0), (0.13, 0.28), (0.14, 0.4), (0.0, 0.4)], (x + 0.05, 1.7, 2.05), mat, 8)
    m.barre((0.0, 1.62, 0.65), (0.02, 1.66, 1.9), 0.022, "bois_taille", 5)
    m.boite((0.0, 1.6, 0.52), (0.26, 0.03, 0.32), METAL)
    q = (0.72, -0.85, 1.55)
    m.boite(q, (0.14, 0.14, 0.2), "lumiere_chaude", 0.02)
    m.boite((q[0], q[1], q[2] + 0.13), (0.18, 0.18, 0.04), FER, 0.01)


def charge_ordures(m, d, r):
    """Ce que contient le tombereau : posé dans sa caisse, plus ou moins haut selon la charge."""
    _ordures(m, r, 0.0, 0.0, 0.62, 0.42, 34, 0.0)


def ordures(m, d, r):
    """Devant une porte que les éboueurs oublient : poubelles de zinc, caisses, épluchures."""
    for (x, y, R, h) in ((-0.45, 0.0, 0.24, 0.62), (0.1, 0.08, 0.22, 0.55)):
        m.revolution([(R * 0.86, 0.0), (R, h), (R * 0.9, h), (R * 0.78, 0.08)], (x, y, 0.0), "zinc", 12)
        for z in (0.12, h * 0.6, h - 0.03):
            m.cylindre((x, y, z), R * (0.88 + 0.12 * z / h) + 0.015, 0.03, FER, 12)
        for i in range(8):
            a = r.uniform(0, 6.28)
            p.rocher(m, r, (x + R * 0.5 * math.cos(a), y + R * 0.5 * math.sin(a), h + r.uniform(0.0, 0.08)), r.uniform(0.07, 0.12), ("lin", "argile", "herbe", "cendre")[i % 4], (1, 1, 0.7), False, 0.4)
    _ordures(m, r, 0.62, -0.05, 0.42, 0.28, 24, 0.0)
    m.boite((0.55, 0.3, 0.17), (0.5, 0.34, 0.3), "bois_taille", 0.01, 0.3)


MODELES = [("POMPE", pompe), ("AMBULANCE", ambulance), ("TOMBEREAU", tombereau), ("CHARGE_ORDURES", charge_ordures), ("ORDURES", ordures),
           ("ROUE_045", _essieu(0.45, ROUGE, 0.62)), ("ROUE_062", _essieu(0.62, ROUGE, 0.66)), ("ROUE_058", _essieu(0.58, "bois_taille", 0.66)), ("ROUE_070", _essieu(0.70, PEINT, 0.82))]
BATIMENTS = [("BUREAU", bureau), ("BUREAU_B", bureau_b), ("COMMISSARIAT", commissariat), ("CASERNE", caserne), ("DECHARGE", decharge)]
