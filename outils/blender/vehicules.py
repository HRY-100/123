# Véhicules de CITÉ : voitures (citadine, berline, SUV), taxi, deux-roues (scooter, vélo), bus,
# camion de livraison, camion-benne, pompiers, ambulance, police.
#
# Avant vers -Y (+Z dans Godot), comme car_lod0 de building_kit.gd ; origine au sol, au centre.
# « peinture » est la couleur teintée par instance dans le jeu (voitures, bus selon la ligne) ;
# les véhicules de secours ont leurs couleurs propres.
#
# Les voitures sont des carrosseries lissées : une suite de sections transversales (bas de caisse,
# ligne de ceinture, toit) reliées entre elles ; le pare-brise, la lunette et les vitres latérales
# sont les faces de cette même surface, les montants restent peints ou noirs.

import math


# --- Roues ------------------------------------------------------------------------------------

def roue(m, x, y, r, larg, detail, cote=1):
    """Roue : pneu profilé (révolution), jante à cinq branches, moyeu. cote = +1 (droite) ou -1."""
    if not detail:
        m.cylindre((x, y, r), r, larg, "caoutchouc", 8, axe="X")
        return
    h = larg * 0.5
    prof = [(r * 0.62, -h), (r * 0.9, -h), (r * 0.98, -h + larg * 0.18), (r, 0.0), (r * 0.98, h - larg * 0.18),
            (r * 0.9, h), (r * 0.62, h)]
    m.revolution(prof, (x, y, r), "caoutchouc", 18, axe="X")
    xo = x + cote * (h - 0.005)            # face extérieure de la jante
    m.cylindre((xo - cote * 0.03, y, r), r * 0.6, 0.02, "metal_sombre", 14, axe="X")   # fond (frein)
    m.revolution([(r * 0.6, -0.03 * cote), (r * 0.6, 0.0), (r * 0.52, 0.0)], (xo, y, r), "jante", 18,
                 axe="X", fermer=False)
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.3
        m.barre((xo - cote * 0.012, y, r), (xo - cote * 0.012, y + math.cos(a) * r * 0.54, r + math.sin(a) * r * 0.54),
                0.028 + r * 0.03, "jante", 5, 0.02 + r * 0.02)
    m.cylindre((xo, y, r), r * 0.13, 0.03, "chrome", 10, axe="X")


def _passage(m, x, y, r, cote, z_bas):
    """Passage de roue : demi-disque sombre sur le flanc, au-dessus du bas de caisse."""
    R = r + 0.07
    pts = []
    for k in range(13):
        a = math.pi * k / 12
        zz = r + math.sin(a) * R
        if zz >= z_bas - 0.01:
            pts.append((x, y - math.cos(a) * R, zz))
    if len(pts) >= 3:
        pts = [(x, pts[0][1], z_bas - 0.01)] + pts + [(x, pts[-1][1], z_bas - 0.01)]
        m.face(pts, "plastique", (cote, 0.0, 0.0))


def roues(m, ys, demi_voie, r, larg, detail, x_flanc=None, z_bas=0.25):
    for y in ys:
        for sx in (-1, 1):
            roue(m, sx * demi_voie, y, r, larg, detail, sx)
            if detail and x_flanc is not None:
                _passage(m, sx * (x_flanc + 0.003), y, r, sx, z_bas)


# --- Carrosserie lissée -----------------------------------------------------------------------

# Point de la section : (y en fraction de L, bas de caisse, ceinture, toit, demi-largeur relative
# en ceinture, demi-largeur relative du toit). Hauteurs en mètres ; toit None = capot (pas de vitre).
def _sections(style, L, H, haute):
    g = 0.42 if haute else 0.26          # bas de caisse
    c = 1.12 if haute else 0.90          # ceinture
    if style == "berline":
        return [(0.000, g + 0.08, c - 0.22, None, 0.80, 0), (0.025, g + 0.02, c - 0.10, None, 0.93, 0),
                (0.090, g, c - 0.04, None, 0.99, 0), (0.230, g, c, None, 1.0, 0),
                (0.300, g, c + 0.01, c + 0.06, 1.0, 0.92), (0.420, g, c + 0.01, H, 1.0, 0.80),
                (0.560, g, c + 0.01, H, 1.0, 0.80), (0.690, g, c + 0.01, H - 0.03, 1.0, 0.80),
                (0.810, g, c + 0.03, c + 0.10, 1.0, 0.92), (0.930, g, c + 0.03, None, 0.99, 0),
                (0.985, g + 0.03, c - 0.05, None, 0.94, 0), (1.000, g + 0.10, c - 0.14, None, 0.84, 0)]
    if style == "suv":
        return [(0.000, g + 0.08, c - 0.22, None, 0.84, 0), (0.030, g + 0.02, c - 0.08, None, 0.95, 0),
                (0.100, g, c - 0.02, None, 1.0, 0), (0.200, g, c, None, 1.0, 0),
                (0.250, g, c + 0.01, c + 0.06, 1.0, 0.93), (0.360, g, c + 0.01, H, 1.0, 0.86),
                (0.600, g, c + 0.01, H, 1.0, 0.86), (0.900, g, c + 0.01, H - 0.02, 1.0, 0.86),
                (0.960, g + 0.02, c - 0.02, c + 0.35, 0.99, 0.90), (1.000, g + 0.08, c - 0.10, None, 0.90, 0)]
    # Citadine à hayon.
    return [(0.000, g + 0.08, c - 0.24, None, 0.80, 0), (0.030, g + 0.02, c - 0.10, None, 0.94, 0),
            (0.110, g, c - 0.04, None, 0.99, 0), (0.230, g, c, None, 1.0, 0),
            (0.280, g, c + 0.01, c + 0.06, 1.0, 0.92), (0.430, g, c + 0.01, H, 1.0, 0.80),
            (0.640, g, c + 0.01, H, 1.0, 0.80), (0.840, g, c + 0.01, H - 0.04, 1.0, 0.80),
            (0.950, g + 0.02, c - 0.02, c + 0.28, 0.99, 0.86), (1.000, g + 0.08, c - 0.10, None, 0.90, 0)]


def carrosserie(m, L, W, H, style="citadine", haute=False, mat="peinture"):
    """Carrosserie lissée (avant en -Y). Renvoie les sections réelles (pour placer les détails)."""
    secs = _sections(style, L, H, haute)
    demi = W * 0.5
    anneaux, toits = [], []
    for (f, zb, zc, zt, kb, kt) in secs:
        y = -L * 0.5 + f * L
        wb = demi * kb
        vitre = zt is not None
        if not vitre:
            zt, wt = zc + 0.03, wb * 0.94
        else:
            wt = demi * kt
        toits.append(vitre)
        ring = [(wb * 0.86, zb), (wb, zb + 0.14), (wb, zc - 0.06), (wb * 0.97, zc),
                (wt, zt - 0.06), (wt * 0.86, zt), (-wt * 0.86, zt), (-wt, zt - 0.06),
                (-wb * 0.97, zc), (-wb, zc - 0.06), (-wb, zb + 0.14), (-wb * 0.86, zb)]
        anneaux.append([(x, y, z) for (x, z) in ring])
    n = len(secs)
    # Montant milieu (B) : la section à toit la plus proche du milieu de l'habitacle.
    vit = [i for i in range(n) if toits[i]]
    b_mid = vit[len(vit) // 2 - 1] if len(vit) >= 3 else -1

    def choix(i, j):
        if j == -1:
            return "plastique"                           # bouts (calandre, jupe arrière)
        if j == 11:
            return "plastique"                           # dessous
        if i + 1 >= n:
            return mat
        a, b = toits[i], toits[i + 1]
        za, zb_ = anneaux[i][5][2], anneaux[i + 1][5][2]
        incline = abs(zb_ - za) > 0.12
        if j in (3, 7):                                  # flancs vitrés
            if a and b:
                return "vitre"
            if (a or b) and incline:
                return "vitre"
            return mat
        if j in (4, 5, 6) and (a or b) and incline:      # pare-brise et lunette
            return "vitre"
        return mat

    m.loft(anneaux, choix)
    if b_mid >= 0:   # montant milieu, fin et noir, entre les deux vitres latérales
        ym = (anneaux[b_mid][0][1] + anneaux[b_mid + 1][0][1]) * 0.5
        for sg in (-1, 1):
            pa = anneaux[b_mid][3 if sg > 0 else 8]
            pb = anneaux[b_mid][4 if sg > 0 else 7]
            m.barre((pa[0] + sg * 0.012, ym, pa[2]), (pb[0] + sg * 0.012, ym, pb[2]), 0.045, "plastique", 4)
    return [(-L * 0.5 + s[0] * L, s) for s in secs]


def _optiques(m, L, W, z_av, z_ar, larg=0.36, detail=True):
    for sx in (-1, 1):
        m.boite((sx * (W * 0.5 - 0.3), -L * 0.5 + 0.06, z_av), (larg, 0.12, 0.12), "phare", 0.02)
        m.boite((sx * (W * 0.5 - 0.12), -L * 0.5 + 0.12, z_av), (0.08, 0.1, 0.08), "clignotant")
        m.boite((sx * (W * 0.5 - 0.22), L * 0.5 - 0.06, z_ar), (0.32, 0.12, 0.14), "feu_arriere", 0.02)
    if detail:
        m.boite((0, -L * 0.5 + 0.02, 0.42), (0.52, 0.03, 0.12), "plaque")
        m.boite((0, L * 0.5 - 0.02, z_ar - 0.18), (0.52, 0.03, 0.12), "plaque")


def voiture(m, detail, L=3.84, W=1.70, H=1.48, style="citadine", haute=False):
    """Voiture particulière à carrosserie lissée."""
    r = 0.37 if haute else 0.31
    secs = carrosserie(m, L, W, H, style, haute)
    g = secs[3][1][1]
    zc = secs[3][1][2]
    ea = 0.68 if L < 4.2 else 0.80
    ys = (-L * 0.5 + ea, L * 0.5 - ea - (0.08 if style == "berline" else 0.0))
    if detail:
        # Pare-chocs, calandre, optiques, rétroviseurs, poignées, plaques.
        m.boite((0, -L * 0.5 + 0.06, g + 0.12), (W * 0.92, 0.16, 0.22), "plastique", 0.05)
        m.boite((0, L * 0.5 - 0.06, g + 0.12), (W * 0.9, 0.16, 0.22), "plastique", 0.05)
        m.boite((0, -L * 0.5 + 0.03, zc - 0.2), (W * 0.42, 0.05, 0.14), "plastique", 0.02)   # calandre
        _optiques(m, L, W, zc - 0.13, zc - 0.1, detail=detail)
        y_av = [y for (y, s) in secs if s[3] is not None][0] + 0.12
        for sx in (-1, 1):
            m.boite((sx * (W * 0.5 + 0.08), y_av, zc + 0.1), (0.16, 0.08, 0.11), "peinture", 0.03)
            m.boite((sx * (W * 0.5 + 0.02), y_av + 0.02, zc + 0.06), (0.05, 0.05, 0.04), "plastique")
            for yy in (y_av + 0.55, y_av + 1.45 if L > 4.2 else y_av + 1.25):
                m.boite((sx * (W * 0.5 + 0.005), yy, zc - 0.08), (0.02, 0.16, 0.03), "chrome")
    roues(m, ys, W * 0.5 - 0.11, r, 0.21, detail, W * 0.5, g + 0.14)


def citadine(m, detail):
    voiture(m, detail)


def berline(m, detail):
    voiture(m, detail, L=4.60, W=1.80, H=1.45, style="berline")


def suv(m, detail):
    voiture(m, detail, L=4.45, W=1.86, H=1.72, style="suv", haute=True)
    if detail:
        for sx in (-1, 1):   # barres de toit
            m.boite((sx * 0.62, 0.35, 1.75), (0.05, 2.0, 0.05), "metal_sombre", 0.01)


def taxi(m, detail):
    voiture(m, detail, L=4.60, W=1.80, H=1.45, style="berline")
    m.boite((0, 0.05, 1.53), (0.7, 0.26, 0.18), "enseigne", 0.03)
    m.boite((0, 0.05, 1.45), (0.5, 0.18, 0.04), "plastique")


def rampe(m, y, z, larg, detail, couleurs=("gyrophare_bleu", "gyrophare_bleu")):
    """Rampe de gyrophares sur pied."""
    m.boite((0, y, z + 0.02), (larg, 0.3, 0.05), "plastique", 0.01)
    n = 4 if detail else 2
    for k in range(n):
        x = -larg * 0.5 + (k + 0.5) * larg / n
        m.boite((x, y, z + 0.1), (larg / n - 0.03, 0.26, 0.11), couleurs[k % 2], 0.02)


def police(m, detail):
    voiture(m, detail, L=4.60, W=1.80, H=1.45, style="berline")
    for sx in (-1, 1):
        m.boite((sx * 0.905, 0.1, 0.68), (0.02, 3.2, 0.16), "bleu")
        m.boite((sx * 0.905, 0.1, 0.78), (0.02, 3.2, 0.04), "blanc")
    rampe(m, 0.05, 1.47, 1.15, detail)


# --- Utilitaires et poids lourds ---------------------------------------------------------------

def _cabine_camion(m, detail, W, y_av, long_cab, H, mat):
    """Cabine avancée de camion (avant vers -Y) : volume chanfreiné, pare-brise incliné, vitres,
    calandre, pare-chocs, optiques, rétroviseurs à bras, marchepieds."""
    zb = 0.75
    m.boite((0, y_av + long_cab * 0.5, zb + (H - zb) * 0.5), (W, long_cab, H - zb), mat, 0.12)
    zp = zb + (H - zb) * 0.45
    m.prisme_x([(y_av - 0.02, zp), (y_av + 0.12, H - 0.12), (y_av + 0.14, H - 0.12), (y_av, zp)],
               -W * 0.5 + 0.12, W * 0.5 - 0.12, "vitre")
    for sx in (-1, 1):
        m.boite((sx * (W * 0.5 + 0.004), y_av + long_cab * 0.35, zp + (H - zp) * 0.45),
                (0.01, long_cab * 0.5, (H - zp) * 0.62), "vitre")
    m.boite((0, y_av + 0.05, zb + 0.25), (W - 0.1, 0.25, 0.5), "plastique", 0.04)       # pare-chocs
    if detail:
        m.boite((0, y_av - 0.005, zb + 0.75), (W * 0.55, 0.03, 0.5), "plastique")       # calandre
        for k in range(5):
            m.boite((0, y_av - 0.015, zb + 0.55 + k * 0.1), (W * 0.53, 0.02, 0.03), "metal_sombre")
        for sx in (-1, 1):
            m.boite((sx * (W * 0.5 - 0.3), y_av - 0.06, zb + 0.32), (0.32, 0.08, 0.16), "phare", 0.02)
            m.barre((sx * (W * 0.5), y_av + 0.4, zp + 0.25), (sx * (W * 0.5 + 0.3), y_av + 0.2, zp + 0.3),
                    0.02, "metal_sombre", 5)
            m.boite((sx * (W * 0.5 + 0.32), y_av + 0.2, zp + 0.1), (0.05, 0.18, 0.4), "plastique", 0.02)
            m.boite((sx * (W * 0.5 - 0.1), y_av + long_cab * 0.45, zb - 0.15), (0.25, 0.5, 0.06), "metal")
        m.boite((0, y_av + 0.03, zb + 0.08), (0.52, 0.03, 0.12), "plaque")


def _chassis(m, L, W, y0, y1):
    m.boite((0, (y0 + y1) * 0.5, 0.75), (0.9, y1 - y0, 0.3), "metal_sombre")
    for sx in (-1, 1):   # réservoir et coffre à batteries
        m.cylindre((sx * (W * 0.5 - 0.35), (y0 + y1) * 0.5 - 0.3, 0.75), 0.28, 1.1, "metal", 10, axe="Y")


def bus(m, detail):
    """Bus urbain de 12 m (peinture = couleur de la ligne)."""
    L, W, H = 12.0, 2.55, 3.10
    zb = 0.35
    m.boite((0, 0, zb + (H - zb) * 0.5), (W, L, H - zb), "peinture", 0.14)
    # Vitres latérales en panneaux (montants noirs), pare-brise incliné, lunette arrière.
    n = 7
    for sx in (-1, 1):
        x = sx * (W * 0.5 + 0.004)
        m.boite((x, 0.3, 2.05), (0.012, L - 1.7, 1.2), "plastique")
        for k in range(n):
            y = -L * 0.5 + 1.0 + (k + 0.5) * (L - 1.7) / n
            m.boite((x + sx * 0.004, y, 2.05), (0.012, (L - 1.7) / n - 0.12, 1.1), "vitre")
    m.prisme_x([(-L * 0.5 - 0.02, 0.95), (-L * 0.5 + 0.08, H - 0.15), (-L * 0.5 + 0.1, H - 0.15),
                (-L * 0.5 + 0.004, 0.95)], -W * 0.5 + 0.1, W * 0.5 - 0.1, "vitre")
    m.boite((0, L * 0.5 + 0.005, 2.2), (W - 0.5, 0.012, 0.9), "vitre")
    m.boite((0, -L * 0.5 + 0.05, zb + 0.2), (W - 0.05, 0.2, 0.35), "plastique", 0.05)
    m.boite((0, L * 0.5 - 0.05, zb + 0.2), (W - 0.05, 0.2, 0.35), "plastique", 0.05)
    if detail:
        for y in (-L * 0.5 + 1.3, 0.4, L * 0.5 - 2.4):   # portes doubles (côté droit, +X)
            m.boite((W * 0.5 + 0.012, y, 1.55), (0.02, 1.3, 2.5), "plastique")
            for dy in (-0.32, 0.32):
                m.boite((W * 0.5 + 0.02, y + dy, 1.6), (0.012, 0.56, 2.2), "vitre")
        m.boite((0, -L * 0.5 - 0.015, 2.92), (W - 0.6, 0.02, 0.22), "enseigne")      # girouette
        m.boite((0, 1.5, H + 0.15), (W - 0.6, 3.0, 0.3), "plastique", 0.06)            # climatisation
        for sx in (-1, 1):   # rétroviseurs « oreilles de lapin »
            m.barre((sx * (W * 0.5 - 0.1), -L * 0.5 + 0.05, 2.6), (sx * (W * 0.5 + 0.2), -L * 0.5 - 0.35, 2.4),
                    0.025, "metal_sombre", 5)
            m.boite((sx * (W * 0.5 + 0.22), -L * 0.5 - 0.36, 2.15), (0.06, 0.12, 0.45), "plastique", 0.02)
        _optiques(m, L, W, 0.75, 0.9, 0.3)
    roues(m, (-L * 0.5 + 2.6, L * 0.5 - 3.2), W * 0.5 - 0.16, 0.5, 0.3, detail, W * 0.5, zb)


def camion_livraison(m, detail):
    """Camion porteur de livraison (caisse fourgon)."""
    L, W = 7.5, 2.4
    _cabine_camion(m, detail, W, -L * 0.5, 1.9, 2.9, "peinture")
    m.boite((0, 1.0, 1.0 + 1.25), (W + 0.05, L - 2.1, 2.5), "blanc", 0.04)
    _chassis(m, L, W, -L * 0.5 + 0.3, L * 0.5 - 0.2)
    if detail:
        m.boite((0, L * 0.5 + 0.02, 2.2), (W - 0.1, 0.04, 2.3), "metal")
        m.boite((0, L * 0.5 + 0.05, 2.2), (0.04, 0.02, 2.2), "metal_sombre")
        for sx in (-1, 1):
            m.boite((sx * (W * 0.5 - 0.25), L * 0.5 + 0.03, 0.85), (0.25, 0.05, 0.15), "feu_arriere")
            m.boite((sx * (W * 0.5 + 0.03), 1.0, 1.05), (0.03, L - 2.3, 0.06), "metal_sombre")   # baguette
    roues(m, (-L * 0.5 + 1.2, L * 0.5 - 1.6), W * 0.5 - 0.15, 0.48, 0.3, detail)


def camion_benne(m, detail):
    """Camion-benne de collecte des déchets (phase 5)."""
    L, W = 8.5, 2.5
    _cabine_camion(m, detail, W, -L * 0.5, 2.0, 3.0, "blanc")
    prof = [(-L * 0.5 + 2.2, 1.0), (L * 0.5 - 0.2, 1.0), (L * 0.5 - 0.2, 2.6), (L * 0.5 - 1.2, 3.4),
            (-L * 0.5 + 2.2, 3.4)]
    m.prisme_x(prof, -W * 0.5, W * 0.5, "vert")
    _chassis(m, L, W, -L * 0.5 + 0.3, L * 0.5 - 0.2)
    if detail:
        m.boite((0, L * 0.5 - 0.1, 1.8), (W - 0.1, 0.25, 1.4), "metal_sombre", 0.04)     # trémie
        m.boite((0, L * 0.5 + 0.05, 1.0), (W - 0.3, 0.4, 0.06), "metal")                  # marchepied
        for sx in (-1, 1):
            m.boite((sx * (W * 0.5 + 0.01), 0.5, 1.9), (0.02, 3.0, 0.4), "jaune")
            for k in range(4):   # renforts de caisse
                m.boite((sx * (W * 0.5 + 0.02), -L * 0.5 + 2.8 + k * 1.5, 2.2), (0.04, 0.1, 2.3), "vert")
            m.barre((sx * 0.9, L * 0.5 - 0.3, 3.2), (sx * 0.9, L * 0.5 - 0.15, 1.3), 0.06, "metal", 6)   # vérins
        rampe(m, -L * 0.5 + 1.2, 3.0, 1.2, detail, ("jaune", "jaune"))
    roues(m, (-L * 0.5 + 1.3, L * 0.5 - 2.4, L * 0.5 - 1.1), W * 0.5 - 0.15, 0.5, 0.3, detail)


def pompiers(m, detail):
    """Fourgon pompe-tonne avec échelle."""
    L, W = 8.0, 2.5
    _cabine_camion(m, detail, W, -L * 0.5, 2.2, 3.0, "rouge")
    m.boite((0, 1.0, 1.0 + 1.1), (W, L - 2.3, 2.2), "rouge", 0.06)
    _chassis(m, L, W, -L * 0.5 + 0.3, L * 0.5 - 0.2)
    for sx in (-1, 1):
        m.boite((sx * (W * 0.5 + 0.01), 1.0, 1.45), (0.02, L - 2.4, 0.18), "blanc")
    rampe(m, -L * 0.5 + 1.0, 3.0, 1.6, detail)
    # Échelle sur le toit : deux longerons et des barreaux.
    for sx in (-1, 1):
        m.boite((sx * 0.4, 0.8, 3.35), (0.08, L - 1.6, 0.12), "metal", 0.02)
    if detail:
        for i in range(14):
            y = -L * 0.5 + 1.0 + i * (L - 1.8) / 13
            m.barre((-0.4, y, 3.35), (0.4, y, 3.35), 0.025, "metal", 5)
        for i in range(3):   # rideaux des coffres latéraux
            for sx in (-1, 1):
                y = -L * 0.5 + 2.8 + i * 1.6
                m.boite((sx * (W * 0.5 + 0.015), y, 2.05), (0.03, 1.4, 1.5), "metal")
                for k in range(6):
                    m.boite((sx * (W * 0.5 + 0.03), y, 1.4 + k * 0.25), (0.01, 1.38, 0.02), "metal_sombre")
        m.cylindre((0, L * 0.5 - 0.3, 1.9), 0.35, 0.4, "metal", 12, axe="Y")             # dévidoir
    roues(m, (-L * 0.5 + 1.3, L * 0.5 - 1.6), W * 0.5 - 0.15, 0.5, 0.3, detail)


def ambulance(m, detail):
    """Ambulance type fourgon, blanche à bande rouge."""
    L, W, H = 5.9, 2.05, 2.65
    m.boite((0, 0.45, 0.45 + (H - 0.45) * 0.5), (W, L - 0.9, H - 0.45), "blanc", 0.08)
    prof = [(-L * 0.5, 0.45), (-L * 0.5 + 0.95, 0.45), (-L * 0.5 + 0.95, H - 0.3), (-L * 0.5 + 0.55, H - 0.4),
            (-L * 0.5 + 0.1, 1.15), (-L * 0.5, 1.0)]
    m.prisme_x(prof, -W * 0.5, W * 0.5, "blanc")
    m.prisme_x([(-L * 0.5 + 0.92, 1.25), (-L * 0.5 + 0.55, H - 0.42), (-L * 0.5 + 0.2, 1.25)],
               -W * 0.46, W * 0.46, "vitre")
    for sx in (-1, 1):
        m.boite((sx * (W * 0.5 + 0.01), 0.3, 1.25), (0.02, L - 1.4, 0.3), "rouge")
        m.boite((sx * (W * 0.5 + 0.005), -L * 0.5 + 1.3, 1.75), (0.01, 0.7, 0.5), "vitre")
    rampe(m, -L * 0.5 + 1.2, H, 1.4, detail)
    if detail:
        m.boite((0, L * 0.5 + 0.01, 1.6), (W - 0.2, 0.03, 1.8), "blanc")
        m.boite((0, L * 0.5 + 0.03, 1.6), (0.03, 0.02, 1.8), "metal_sombre")
        m.boite((0, L * 0.5 + 0.02, 1.9), (0.5, 0.02, 0.16), "rouge")
        m.boite((0, L * 0.5 + 0.02, 1.9), (0.16, 0.02, 0.5), "rouge")
        m.boite((0, -L * 0.5 + 0.06, 0.62), (W - 0.1, 0.16, 0.25), "plastique", 0.05)
        _optiques(m, L, W, 0.85, 0.9, 0.3)
    roues(m, (-L * 0.5 + 1.0, L * 0.5 - 1.1), W * 0.5 - 0.13, 0.36, 0.23, detail, W * 0.5, 0.45)


# --- Deux-roues --------------------------------------------------------------------------------

def scooter(m, detail):
    """Deux-roues motorisé (peinture vive teintée par le jeu)."""
    for y in (-0.62, 0.62):
        if detail:
            m.revolution([(0.15, -0.055), (0.23, -0.055), (0.25, 0.0), (0.23, 0.055), (0.15, 0.055)],
                         (0, y, 0.25), "caoutchouc", 14, axe="X")
            m.cylindre((0, y, 0.25), 0.15, 0.1, "jante", 10, axe="X")
        else:
            m.cylindre((0, y, 0.25), 0.25, 0.11, "caoutchouc", 6, axe="X")
    # Coque arrière lissée, plancher, tablier.
    secs = []
    for (y, zb, zt, w) in ((-0.15, 0.35, 0.55, 0.12), (0.15, 0.33, 0.80, 0.19), (0.55, 0.36, 0.84, 0.19),
                           (0.80, 0.45, 0.78, 0.14), (0.92, 0.55, 0.68, 0.07)):
        secs.append([(w, y, zb), (w, y, zt - 0.05), (w * 0.6, y, zt), (-w * 0.6, y, zt), (-w, y, zt - 0.05),
                     (-w, y, zb)])
    m.loft(secs, "peinture")
    m.boite((0, -0.25, 0.33), (0.3, 0.45, 0.06), "plastique", 0.02)                   # plancher
    m.prisme_x([(-0.62, 0.45), (-0.42, 0.40), (-0.42, 1.0), (-0.52, 1.08), (-0.58, 1.0)], -0.21, 0.21, "peinture")
    m.barre((0, -0.62, 0.25), (0, -0.52, 1.05), 0.035, "metal_sombre", 6)            # fourche
    m.boite((0, 0.38, 0.9), (0.28, 0.62, 0.1), "plastique", 0.04)                     # selle
    m.barre((-0.33, -0.5, 1.1), (0.33, -0.5, 1.1), 0.02, "metal_sombre", 6)         # guidon
    for sx in (-1, 1):
        m.cylindre((sx * 0.3, -0.5, 1.1), 0.028, 0.1, "plastique", 6, axe="X")
    if detail:
        m.boite((0, -0.66, 0.95), (0.16, 0.06, 0.11), "phare", 0.02)
        m.boite((0, 0.93, 0.66), (0.12, 0.04, 0.07), "feu_arriere")
        m.boite((0, -0.55, 1.22), (0.34, 0.04, 0.2), "vitre")                          # bulle
        m.cylindre((0.12, 0.62, 0.38), 0.045, 0.45, "chrome", 8, axe="Y")             # pot


def velo(m, detail):
    """Vélo (cadre en barres, roues à rayons)."""
    for y in (-0.52, 0.52):
        if detail:
            m.revolution([(0.31, -0.018), (0.345, -0.018), (0.355, 0.0), (0.345, 0.018), (0.31, 0.018)],
                         (0, y, 0.355), "caoutchouc", 18, axe="X")
            for k in range(8):
                a = math.pi * k / 8
                m.barre((0, y - math.cos(a) * 0.3, 0.355 - math.sin(a) * 0.3),
                        (0, y + math.cos(a) * 0.3, 0.355 + math.sin(a) * 0.3), 0.004, "metal", 3)
            m.cylindre((0, y, 0.355), 0.04, 0.08, "metal", 6, axe="X")
        else:
            m.cylindre((0, y, 0.355), 0.355, 0.04, "caoutchouc", 6, axe="X")
    p = {"av": (0, -0.52, 0.355), "ar": (0, 0.52, 0.355), "ped": (0, 0.0, 0.3), "sel": (0, 0.2, 0.82),
         "dir": (0, -0.36, 0.82), "dirb": (0, -0.39, 0.72)}
    for a, b, r in [("ar", "ped", 0.016), ("ped", "sel", 0.02), ("sel", "ar", 0.014), ("ped", "dirb", 0.022),
                    ("sel", "dir", 0.02), ("dir", "av", 0.016)]:
        m.barre(p[a], p[b], r, "peinture", 6)
    m.barre((0, -0.36, 0.82), (0, -0.4, 1.0), 0.016, "metal_sombre", 6)
    m.barre((-0.28, -0.42, 1.02), (0.28, -0.42, 1.02), 0.013, "metal_sombre", 6)
    m.boite((0, 0.22, 0.88), (0.12, 0.25, 0.06), "plastique", 0.02)
    m.barre((0, 0.2, 0.82), (0, 0.22, 0.86), 0.013, "metal", 5)
    if detail:
        m.cylindre((0.05, 0.0, 0.3), 0.09, 0.01, "metal_sombre", 12, axe="X")           # plateau
        for sg in (-1, 1):
            m.barre((sg * 0.07, 0.0, 0.3), (sg * 0.07, sg * 0.14, 0.3 - sg * 0.08), 0.008, "metal", 4)
        m.boite((0, 0.6, 0.62), (0.12, 0.35, 0.02), "metal_sombre")                      # porte-bagages


MODELES = {
    "citadine": citadine, "berline": berline, "suv": suv, "taxi": taxi,
    "scooter": scooter, "velo": velo, "bus": bus, "camion_livraison": camion_livraison,
    "camion_benne": camion_benne, "pompiers": pompiers, "ambulance": ambulance, "police": police,
}

# Correspondance avec le jeu (fleet.gd, city_sim.gd) : nature du véhicule et mode.
JEU = {
    "citadine": "voiture (mode 1)", "berline": "voiture (mode 1)", "suv": "voiture (mode 1)",
    "taxi": "taxi (mode 4)", "scooter": "deux-roues (mode 3)", "velo": "deux-roues (mode 3)",
    "bus": "K_BUS", "camion_livraison": "K_TRUCK", "camion_benne": "K_GARBAGE",
    "pompiers": "K_FIRE", "ambulance": "K_AMB", "police": "K_POLICE",
}


def modeles():
    return [(nom, "vehicules", (lambda m, detail, _f=f: _f(m, detail)), {"famille": "vehicule", "jeu": JEU[nom]})
            for nom, f in MODELES.items()]
