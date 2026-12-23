# Bâtiments de service et lieux de CITÉ (city_data.gd, SVC), à leur emprise du jeu.
#
# Numéro de type → (nom de fichier, emprise en cases, fonction). La façade donne sur -Y (rue).

import math
import random

from commun import (CASE, ETAGE, RETRAIT, acrotere, arbre, balcons, cloture, fenetres, porte,
                    toit_deux_pans, toit_plat, vitrine)


def _emp(lot):
    return lot[0] * CASE - 2 * RETRAIT, lot[1] * CASE - 2 * RETRAIT


def centrale(m, lot, rng, detail):
    """10 Centrale électrique (2×2) : salle des machines, deux tours de refroidissement, poste."""
    W, D = _emp(lot)
    m.plan((0, 0, 0.02), (W, D), "sol")
    m.boite((-W * 0.25, -D * 0.2, 6.0), (W * 0.45, D * 0.45, 12.0), "bardage")
    m.boite((-W * 0.25, -D * 0.2, 12.4), (W * 0.47, D * 0.47, 0.8), "toit")
    for k, (x, y) in enumerate([(W * 0.22, D * 0.22), (W * 0.22, -D * 0.2)]):
        seg = 20 if detail else 8
        m.cylindre((x, y, 4.0), 5.0, 8.0, "beton", seg, rayon_haut=3.6)
        m.cylindre((x, y, 12.0), 3.6, 8.0, "beton", seg, rayon_haut=4.2)
    m.cylindre((-W * 0.4, D * 0.3, 14.0), 0.8, 28.0, "beton_sombre", 10 if detail else 6, rayon_haut=0.6)
    if detail:
        fenetres(m, -W * 0.25, -D * 0.2, W * 0.45, D * 0.45, 7.0, 1, "bandeau", cotes_pris=(0, 2))
        for i in range(3):   # poste électrique : transformateurs et pylônes
            x = -W * 0.45 + i * 3.5
            m.boite((x, D * 0.3, 1.2), (2.0, 1.6, 2.4), "metal_sombre", 0.05)
            m.boite((x, D * 0.3, 4.0), (0.2, 0.2, 8.0), "metal")
        cloture(m, -W * 0.5, D * 0.5, W * 0.5, D * 0.5, 2.0)
        cloture(m, -W * 0.5, -D * 0.5, W * 0.5, -D * 0.5, 2.0)


def chateau_eau(m, lot, rng, detail):
    """11 Château d'eau (1×1) : fût et réservoir évasé."""
    seg = 16 if detail else 8
    m.cylindre((0, 0, 9.0), 1.6, 18.0, "beton", seg)
    m.cylindre((0, 0, 20.0), 1.6, 4.0, "beton", seg, rayon_haut=5.0)
    m.cylindre((0, 0, 24.0), 5.0, 4.0, "beton_sombre" if detail else "beton", seg)
    m.cylindre((0, 0, 26.4), 5.1, 0.8, "beton", seg, rayon_haut=0.6)
    if detail:
        porte(m, 0, -1.6, 1.0, 2.2, False, "metal_sombre")
        cloture(m, -5, -5, 5, -5)
        cloture(m, -5, 5, 5, 5)


def clinique(m, lot, rng, detail):
    """12 Clinique (2×1) : 3 niveaux blancs, croix verte, auvent des urgences."""
    W, D = _emp(lot)
    h = 3 * ETAGE + 0.6
    m.boite((0, D * 0.05, h * 0.5), (W, D * 0.8, h), "blanc")
    if detail:
        fenetres(m, 0, D * 0.05, W, D * 0.8, 0.3, 3, "bandeau")
        toit_plat(m, 0, D * 0.05, W, D * 0.8, h, rng)
        m.boite((W * 0.25, -D * 0.35 - 1.6, 3.4), (9.0, 4.0, 0.3), "blanc")          # auvent urgences
        for sx in (-1, 1):
            m.boite((W * 0.25 + sx * 4.2, -D * 0.35 - 3.3, 1.7), (0.25, 0.25, 3.4), "metal")
        porte(m, -W * 0.25, -D * 0.35, 2.6, 2.6, True, "vitre")
        m.plan((0, D * 0.48, 0.03), (W, 1.0), "herbe")
    # Croix (enseigne) sur la façade.
    m.boite((0, -D * 0.35 - 0.15, h - 1.6), (2.4, 0.2, 0.8), "vert")
    m.boite((0, -D * 0.35 - 0.15, h - 1.6), (0.8, 0.2, 2.4), "vert")


def ecole(m, lot, rng, detail):
    """13 École (2×2) : bâtiment en L de 2 niveaux, préau, cour clôturée, mât."""
    W, D = _emp(lot)
    h = 2 * ETAGE + 0.8
    m.boite((0, -D * 0.3, h * 0.5), (W, D * 0.35, h), "facade_claire")
    m.boite((-W * 0.35, D * 0.15, h * 0.5), (W * 0.3, D * 0.55, h), "facade_claire")
    toit_deux_pans(m, 0, -D * 0.3, W, D * 0.35, h, 2.2, "ardoise", 0.4, mat_pignon="facade_claire")
    toit_deux_pans(m, -W * 0.35, D * 0.15 + D * 0.05, W * 0.3, D * 0.45, h, 2.0, "ardoise", 0.3, long_x=False, mat_pignon="facade_claire")
    m.plan((W * 0.15, D * 0.2, 0.03), (W * 0.65, D * 0.55), "piste")
    if detail:
        fenetres(m, 0, -D * 0.3, W, D * 0.35, 0.4, 2, "classique", cotes_pris=(0, 1))
        fenetres(m, -W * 0.35, D * 0.15, W * 0.3, D * 0.55, 0.4, 2, "classique", cotes_pris=(3,))
        porte(m, 0, -D * 0.3 - D * 0.175, 2.4, 2.8, True, "bois")
        m.boite((W * 0.15, D * 0.45, 3.0), (W * 0.4, 3.0, 0.2), "metal_sombre")       # préau
        for k in range(4):
            m.boite((W * 0.15 - W * 0.18 + k * W * 0.12, D * 0.45 - 1.4, 1.5), (0.15, 0.15, 3.0), "metal")
        cloture(m, -W * 0.18, D * 0.5, W * 0.5, D * 0.5, 1.8)
        cloture(m, W * 0.5, -D * 0.1, W * 0.5, D * 0.5, 1.8)
        m.cylindre((W * 0.4, -D * 0.47, 4.0), 0.06, 8.0, "metal", 6)                   # mât
        m.boite((W * 0.4 + 0.6, -D * 0.47, 7.4), (1.2, 0.03, 0.8), "bleu")
        for k in range(3):
            arbre(m, W * 0.45, -D * 0.05 + k * 3.5, 5.0)


def commissariat(m, lot, rng, detail):
    """14 Commissariat (1×1) : 3 niveaux, bandeau bleu, antenne, cour de véhicules."""
    W, D = _emp(lot)
    h = 3 * ETAGE + 0.6
    d = D * 0.65
    cy = -D * 0.5 + d * 0.5
    m.boite((0, cy, h * 0.5), (W, d, h), "facade_claire")
    m.boite((0, cy - d * 0.5 - 0.1, 3.4), (W, 0.2, 0.6), "bleu")
    if detail:
        fenetres(m, 0, cy, W, d, 0.3, 3, "classique", rdc_saute=True)
        porte(m, 0, cy - d * 0.5, 2.0, 2.6, True, "vitre")
        toit_plat(m, 0, cy, W, d, h, rng, False)
        m.cylindre((W * 0.3, cy, h + 4.0), 0.1, 8.0, "metal", 6, rayon_haut=0.04)
        m.plan((0, D * 0.5 - (D - d) * 0.5, 0.03), (W, D - d), "sol")
        cloture(m, -W * 0.5, D * 0.5, W * 0.5, D * 0.5, 2.2)


def caserne(m, lot, rng, detail):
    """15 Caserne de pompiers (1×1) : remise à 2 portes rouges, tour de séchage des tuyaux."""
    W, D = _emp(lot)
    h = 7.0
    m.boite((-1.0, 0, h * 0.5), (W - 2.0, D * 0.8, h), "facade_brique")
    m.boite((W * 0.5 - 1.6, D * 0.25, 8.0), (3.0, 3.0, 16.0), "facade_brique")      # tour
    m.boite((W * 0.5 - 1.6, D * 0.25, 16.3), (3.4, 3.4, 0.6), "beton")
    for k in range(2):
        x = -W * 0.25 + k * 4.6 - 1.0
        m.boite((x, -D * 0.4 - 0.05, 2.2), (3.8, 0.1, 4.4), "rouge")
        if detail:
            m.boite((x, -D * 0.4 - 0.08, 4.55), (4.2, 0.12, 0.3), "encadrement")
    if detail:
        fenetres(m, -1.0, 0, W - 2.0, D * 0.8, 3.6, 1, "classique", cotes_pris=(0,))
        toit_plat(m, -1.0, 0, W - 2.0, D * 0.8, h, rng, False)
        m.boite((-1.0, -D * 0.4 - 0.12, h - 0.8), (W * 0.6, 0.12, 0.7), "rouge")
        m.plan((0, -D * 0.45, 0.03), (W, D * 0.1), "beton")


def parc(m, lot, rng, detail):
    """16 Parc (1×1) : pelouse, allées, arbres, bancs."""
    W, D = lot[0] * CASE - 1.0, lot[1] * CASE - 1.0
    m.plan((0, 0, 0.03), (W, D), "herbe")
    m.boite((0, 0, 0.05), (W, 1.6, 0.04), "sol")
    m.boite((0, 0, 0.05), (1.6, D, 0.04), "sol")
    for (x, y) in [(-W * 0.3, -D * 0.3), (W * 0.3, -D * 0.25), (-W * 0.25, D * 0.3), (W * 0.28, D * 0.3)]:
        arbre(m, x, y, rng.uniform(5.0, 8.0), rng.random() < 0.25, detail)
    if detail:
        for (x, y) in [(-2.5, 1.2), (2.5, -1.2)]:
            m.boite((x, y, 0.45), (1.6, 0.45, 0.06), "bois")
            m.boite((x, y + 0.2, 0.75), (1.6, 0.06, 0.4), "bois")


def place_fontaine(m, lot, rng, detail):
    """17 Place à fontaine (1×1) : dallage, bassin, vasque, bancs."""
    W, D = lot[0] * CASE - 1.0, lot[1] * CASE - 1.0
    m.boite((0, 0, 0.06), (W, D, 0.12), "sol")
    seg = 20 if detail else 8
    m.cylindre((0, 0, 0.35), 3.0, 0.5, "beton", seg)
    m.cylindre((0, 0, 0.45), 2.7, 0.5, "eau", seg)
    m.cylindre((0, 0, 1.2), 0.3, 1.6, "beton", 8)
    m.cylindre((0, 0, 2.0), 1.0, 0.3, "beton", seg, rayon_haut=0.6)
    if detail:
        for a in range(4):
            ang = a * math.pi * 0.5 + math.pi * 0.25
            arbre(m, math.cos(ang) * W * 0.38, math.sin(ang) * D * 0.38, 5.5)


def grand_parc(m, lot, rng, detail):
    """18 Grand parc (2×2) : pelouses, étang, allées, bosquets."""
    W, D = lot[0] * CASE - 1.0, lot[1] * CASE - 1.0
    m.plan((0, 0, 0.03), (W, D), "herbe")
    m.cylindre((W * 0.15, D * 0.1, 0.05), 5.0, 0.1, "eau", 24 if detail else 10)
    m.boite((0, -D * 0.3, 0.05), (W, 1.8, 0.04), "sol")
    m.boite((-W * 0.25, 0, 0.05), (1.8, D, 0.04), "sol")
    for _ in range(12 if detail else 6):
        x, y = rng.uniform(-W * 0.45, W * 0.45), rng.uniform(-D * 0.45, D * 0.45)
        if math.hypot(x - W * 0.15, y - D * 0.1) < 6.0 or abs(y + D * 0.3) < 1.5 or abs(x + W * 0.25) < 1.5:
            continue
        arbre(m, x, y, rng.uniform(5.0, 9.0), rng.random() < 0.3, detail)


def horloge(m, lot, rng, detail):
    """19 Tour de l'horloge (1×1, monument)."""
    m.boite((0, 0, 0.3), (8.0, 8.0, 0.6), "beton")
    m.boite((0, 0, 9.0), (4.0, 4.0, 18.0), "facade_brique")
    m.boite((0, 0, 19.0), (4.6, 4.6, 2.0), "beton")
    m.cylindre((0, 0, 23.0), 2.6, 6.0, "ardoise", 4 if not detail else 4, rayon_haut=0.05)
    for (x, y, rx) in [(0, -2.32, 0), (0, 2.32, 0), (-2.32, 0, 1), (2.32, 0, 1)]:
        m.cylindre((x, y, 15.5), 1.3, 0.12, "blanc", 16 if detail else 8, axe="X" if rx else "Y")


def stade(m, lot, rng, detail):
    """20 Stade (3×3, monument) : pelouse, piste, tribunes, mâts d'éclairage."""
    W, D = _emp(lot)
    m.plan((0, 0, 0.03), (W - 10.0, D - 10.0), "piste")
    m.plan((0, 0, 0.05), (W - 16.0, D - 18.0), "herbe")
    for (cx, cy, w, d, long_x) in [(0, -D * 0.5 + 2.5, W, 5.0, True), (0, D * 0.5 - 2.5, W, 5.0, True),
                                   (-W * 0.5 + 2.5, 0, 5.0, D - 10.0, False), (W * 0.5 - 2.5, 0, 5.0, D - 10.0, False)]:
        if long_x:
            s = 1 if cy > 0 else -1
            prof = [(cy - s * 2.5, 0.0), (cy + s * 2.5, 0.0), (cy + s * 2.5, 9.0), (cy - s * 2.5, 1.0)]
            m.prisme_x(prof, cx - w * 0.5, cx + w * 0.5, "beton")
        else:
            s = 1 if cx > 0 else -1
            prof = [(cx - s * 2.5, 0.0), (cx + s * 2.5, 0.0), (cx + s * 2.5, 7.0), (cx - s * 2.5, 1.0)]
            m.prisme_y(prof, cy - d * 0.5, cy + d * 0.5, "beton")
    m.boite((0, D * 0.5 - 2.5, 11.0), (W * 0.6, 6.0, 0.3), "metal")   # toit de la tribune principale
    for (x, y) in [(-W * 0.48, -D * 0.48), (W * 0.48, -D * 0.48), (-W * 0.48, D * 0.48), (W * 0.48, D * 0.48)]:
        m.cylindre((x, y, 12.0), 0.25, 24.0, "metal", 8)
        if detail:
            m.boite((x, y, 24.5), (3.0, 0.4, 1.6), "phare")
    if detail:
        for sx in (-1, 1):
            m.boite((sx * (W * 0.5 - 9.0), 0, 1.2), (0.12, 7.3, 0.12), "blanc")
            m.boite((sx * (W * 0.5 - 9.0), -3.6, 0.6), (0.12, 0.12, 1.2), "blanc")
            m.boite((sx * (W * 0.5 - 9.0), 3.6, 0.6), (0.12, 0.12, 1.2), "blanc")


def depot_bus(m, lot, rng, detail):
    """21 Dépôt de bus (2×1) : hangar à toit cintré, portes, bureau."""
    W, D = _emp(lot)
    n = 12 if detail else 6
    arc = [(-W * 0.05 + math.cos(math.pi * i / n) * W * 0.35, 6.0 + math.sin(math.pi * i / n) * 3.0)
           for i in range(n + 1)]
    m.prisme_y([(-W * 0.4, 0.0), (W * 0.3, 0.0)] + arc, -D * 0.45, D * 0.45, "bardage")
    m.boite((W * 0.4, -D * 0.2, 2.0), (W * 0.18, D * 0.5, 4.0), "facade_claire")
    for k in range(3):
        x = -W * 0.3 + k * W * 0.2
        m.boite((x, -D * 0.45 - 0.05, 2.4), (4.0, 0.1, 4.8), "metal" if detail else "bardage")
    if detail:
        fenetres(m, W * 0.4, -D * 0.2, W * 0.18, D * 0.5, 0.4, 1, "bandeau", cotes_pris=(0,))
        m.boite((W * 0.4, -D * 0.45 - 0.15, 4.4), (W * 0.18, 0.12, 0.6), "vert")


def foyer(m, lot, rng, detail):
    """22 Foyer d'hébergement (2×1) : résidence de 3 niveaux, entrée abritée."""
    W, D = _emp(lot)
    h = 3 * ETAGE + 0.6
    d = min(D, 9.0)
    cy = -D * 0.5 + d * 0.5
    m.boite((0, cy, h * 0.5), (W, d, h), "facade_claire")
    if detail:
        fenetres(m, 0, cy, W, d, 0.3, 3, "classique")
        porte(m, 0, cy - d * 0.5, 2.2, 2.6, True, "vitre")
        toit_plat(m, 0, cy, W, d, h, rng, False)
        m.boite((-W * 0.3, cy - d * 0.5 - 0.1, 3.2), (4.0, 0.15, 0.5), "bleu")
        m.plan((0, cy + d * 0.5 + (D - d) * 0.5, 0.03), (W, D - d), "herbe")
    else:
        acrotere(m, 0, cy, W, d, h)


def soupe(m, lot, rng, detail):
    """23 Soupe populaire (1×1) : petite salle, auvent, tables dehors."""
    W, D = _emp(lot)
    m.boite((0, D * 0.1, 2.0), (W * 0.8, D * 0.6, 4.0), "facade")
    toit_deux_pans(m, 0, D * 0.1, W * 0.8, D * 0.6, 4.0, 2.0, "tuile")
    m.boite((0, -D * 0.2 - 1.4, 3.0), (W * 0.7, 2.8, 0.12), "store")
    if detail:
        porte(m, 0, D * 0.1 - D * 0.3, 1.6, 2.4, False)
        fenetres(m, 0, D * 0.1, W * 0.8, D * 0.6, 0.0, 1, "classique", cotes_pris=(0,))
        for k in range(2):
            m.boite((-2.0 + k * 4.0, -D * 0.35, 0.75), (2.0, 0.8, 0.06), "bois")


def parking(m, lot, rng, detail):
    """24 Parking public (2×1) : silo à 3 niveaux, rampe, poteaux."""
    W, D = _emp(lot)
    for n in range(4):
        z = n * 3.0
        m.boite((0, 0, z + 0.15), (W, D, 0.3), "beton")
        if n > 0:
            m.boite((0, -D * 0.5 + 0.1, z + 0.75), (W, 0.2, 0.9), "beton")
            m.boite((0, D * 0.5 - 0.1, z + 0.75), (W, 0.2, 0.9), "beton")
    for i in range(5):
        for j in range(3):
            x, y = -W * 0.45 + i * W * 0.225, -D * 0.4 + j * D * 0.4
            m.boite((x, y, 4.5), (0.4, 0.4, 9.0), "beton")
    m.boite((W * 0.42, 0, 10.0), (2.0, 2.0, 2.0), "beton_sombre")
    if detail:
        m.boite((-W * 0.3, -D * 0.5 - 0.15, 7.5), (4.0, 0.15, 1.2), "bleu")
        for n in range(1, 4):
            for i in range(8):
                m.boite((-W * 0.4 + i * W * 0.11, -D * 0.15, n * 3.0 + 0.31), (0.1, 4.5, 0.01), "blanc")


def decharge(m, lot, rng, detail):
    """25 Décharge (2×2) : buttes de déchets, clôture, bureau, bennes."""
    W, D = _emp(lot)
    m.plan((0, 0, 0.02), (W, D), "terre")
    for (x, y, r, h) in [(-W * 0.15, D * 0.1, 8.0, 4.5), (W * 0.2, D * 0.15, 6.0, 3.0), (0, -D * 0.15, 5.0, 2.5)]:
        m.cylindre((x, y, h * 0.5), r, h, "beton_sombre", 10 if detail else 6, rayon_haut=r * 0.3)
    m.boite((W * 0.38, -D * 0.4, 1.5), (5.0, 3.0, 3.0), "bardage")
    if detail:
        for k in range(3):
            m.boite((-W * 0.3 + k * 3.0, -D * 0.42, 0.8), (2.4, 1.6, 1.6), "vert", 0.05)
        for (a, b) in [((-W * 0.5, -D * 0.5), (W * 0.5, -D * 0.5)), ((W * 0.5, -D * 0.5), (W * 0.5, D * 0.5)),
                       ((W * 0.5, D * 0.5), (-W * 0.5, D * 0.5)), ((-W * 0.5, D * 0.5), (-W * 0.5, -D * 0.5))]:
            cloture(m, a[0], a[1], b[0], b[1], 2.2)


def incinerateur(m, lot, rng, detail):
    """26 Incinérateur (2×1) : halle, fosse, grande cheminée."""
    W, D = _emp(lot)
    m.boite((-W * 0.1, 0, 7.0), (W * 0.7, D * 0.85, 14.0), "bardage")
    m.boite((W * 0.35, -D * 0.1, 4.0), (W * 0.22, D * 0.6, 8.0), "beton")
    m.cylindre((W * 0.35, D * 0.3, 20.0), 1.5, 40.0, "beton", 14 if detail else 6, rayon_haut=1.1)
    if detail:
        m.cylindre((W * 0.35, D * 0.3, 38.5), 1.15, 1.0, "rouge", 14)
        m.cylindre((W * 0.35, D * 0.3, 34.5), 1.2, 1.0, "blanc", 14)
        fenetres(m, -W * 0.1, 0, W * 0.7, D * 0.85, 9.0, 1, "bandeau", cotes_pris=(0, 2))
        for k in range(2):
            m.boite((-W * 0.35 + k * 6.0, -D * 0.425 - 0.05, 2.5), (4.4, 0.1, 5.0), "metal")


def epuration(m, lot, rng, detail):
    """27 Station d'épuration (2×2) : bassins ronds et rectangulaires, local technique."""
    W, D = _emp(lot)
    m.plan((0, 0, 0.02), (W, D), "sol")
    seg = 24 if detail else 10
    for (x, y) in [(-W * 0.22, -D * 0.2), (W * 0.22, -D * 0.2)]:
        m.cylindre((x, y, 0.8), 5.5, 1.6, "beton", seg)
        m.cylindre((x, y, 1.0), 5.0, 1.6, "eau", seg)
        if detail:
            m.boite((x, y, 1.9), (11.0, 0.5, 0.2), "metal")
    m.boite((0, D * 0.22, 0.8), (W * 0.7, D * 0.25, 1.6), "beton")
    m.boite((0, D * 0.22, 1.0), (W * 0.66, D * 0.21, 1.62), "eau")
    m.boite((-W * 0.4, D * 0.4, 2.0), (5.0, 3.0, 4.0), "facade_claire")
    if detail:
        toit_deux_pans(m, -W * 0.4, D * 0.4, 5.0, 3.0, 4.0, 1.2, "bardage", 0.2, mat_pignon="facade_claire")


def bibliotheque(m, lot, rng, detail):
    """28 Bibliothèque (2×1) : façade à colonnes, fronton, perron."""
    W, D = _emp(lot)
    h = 8.0
    d = D * 0.75
    cy = D * 0.5 - d * 0.5
    m.boite((0, cy, h * 0.5), (W * 0.9, d, h), "facade_claire")
    toit_deux_pans(m, 0, cy, W * 0.9, d, h, 2.2, "ardoise", 0.3, mat_pignon="facade_claire")
    yf = cy - d * 0.5
    for k in range(3):
        m.boite((0, yf - 0.4 - k * 0.45, 0.15 + k * 0.15), (W * 0.6, 0.45 + k * 0.0, 0.3 + k * 0.3), "beton")
    n = 6 if detail else 0
    for i in range(n):
        x = -W * 0.28 + i * W * 0.56 / (n - 1)
        m.cylindre((x, yf - 1.2, h * 0.5 + 0.3), 0.35, h - 0.6, "blanc", 10)
    m.prisme_x([(yf - 1.8, h), (yf, h), (yf, h + 2.2)], -W * 0.32, W * 0.32, "blanc")
    m.boite((0, yf - 0.9, h - 0.2), (W * 0.64, 2.0, 0.4), "blanc")
    if detail:
        fenetres(m, 0, cy, W * 0.9, d, 0.5, 2, "classique", cotes_pris=(2, 3), h_etage=3.6)
        porte(m, 0, yf, 2.4, 3.6, False, "bois")


def salle_fetes(m, lot, rng, detail):
    """29 Salle des fêtes (2×2) : grande salle à toit cintré, hall vitré, parvis."""
    W, D = _emp(lot)
    n = 12 if detail else 6
    prof = [(-W * 0.4, 0.0), (W * 0.4, 0.0)] + [
        (math.cos(math.pi * i / n) * W * 0.4, 7.0 + math.sin(math.pi * i / n) * 4.0) for i in range(n + 1)]
    m.prisme_y(prof, -D * 0.15, D * 0.45, "bardage_rouge")
    m.boite((0, -D * 0.27, 3.0), (W * 0.6, D * 0.24, 6.0), "facade_claire")
    m.boite((0, -D * 0.39 - 0.03, 2.8), (W * 0.5, 0.06, 5.0), "vitre")
    m.plan((0, -D * 0.45, 0.03), (W, D * 0.1), "sol")
    if detail:
        m.boite((0, -D * 0.39 - 0.2, 5.6), (W * 0.4, 0.2, 0.7), "enseigne")
        for k in range(4):
            arbre(m, -W * 0.45 + k * 0.3 * W, -D * 0.47, 5.0)


def associations(m, lot, rng, detail):
    """32 Maison des associations (1×1) : maison de 2 niveaux, panneau d'affichage."""
    W, D = _emp(lot)
    w, d = W * 0.8, D * 0.6
    cy = -D * 0.5 + d * 0.5 + 0.5
    m.boite((0, cy, 3.3), (w, d, 6.6), "facade")
    toit_deux_pans(m, 0, cy, w, d, 6.6, 2.6, "tuile")
    if detail:
        fenetres(m, 0, cy, w, d, 0.3, 2, "classique")
        porte(m, 0, cy - d * 0.5, 1.6, 2.4, True)
        m.boite((w * 0.3, cy - d * 0.5 - 1.2, 1.2), (1.6, 0.1, 1.0), "bois")
        m.plan((0, cy + d * 0.5 + (D * 0.5 - cy - d * 0.5) * 0.5, 0.03), (W, max(0.5, D * 0.5 - cy - d * 0.5)), "herbe")


SERVICES = {
    10: ("centrale_electrique", (2, 2), centrale),
    11: ("chateau_eau", (1, 1), chateau_eau),
    12: ("clinique", (2, 1), clinique),
    13: ("ecole", (2, 2), ecole),
    14: ("commissariat", (1, 1), commissariat),
    15: ("caserne_pompiers", (1, 1), caserne),
    16: ("parc", (1, 1), parc),
    17: ("place_fontaine", (1, 1), place_fontaine),
    18: ("grand_parc", (2, 2), grand_parc),
    19: ("tour_horloge", (1, 1), horloge),
    20: ("stade", (3, 3), stade),
    21: ("depot_bus", (2, 1), depot_bus),
    22: ("foyer_hebergement", (2, 1), foyer),
    23: ("soupe_populaire", (1, 1), soupe),
    24: ("parking_public", (2, 1), parking),
    25: ("decharge", (2, 2), decharge),
    26: ("incinerateur", (2, 1), incinerateur),
    27: ("station_epuration", (2, 2), epuration),
    28: ("bibliotheque", (2, 1), bibliotheque),
    29: ("salle_des_fetes", (2, 2), salle_fetes),
    32: ("maison_associations", (1, 1), associations),
}


def modeles(graine: int = 11):
    out = []
    for kind, (nom, lot, fab) in SERVICES.items():
        def f(m, detail, _fab=fab, _lot=lot, _k=kind):
            _fab(m, _lot, random.Random(graine * 1000 + _k), detail)
        out.append((nom, "services", f, {"famille": "service", "type": kind, "lot": list(lot)}))
    return out
