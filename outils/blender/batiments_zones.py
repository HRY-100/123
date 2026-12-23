# Bâtiments des zones de CITÉ : résidentiel, commerce, bureaux, industrie, agriculture.
#
# Pour chaque zone, trois générations (city_data.gd, DENS_NAMES) : 0 « Ancien », 1 « Récent »,
# 2 « Nouvelle génération », et les formes de lot du jeu : 1×1, 2×1, 2×2, 2×3 cases.
# Les étages suivent FLOOR_RANGE (city_data.gd) ; l'industrie, une hauteur en mètres.
#
# Chaque modèle est construit par une fonction f(m, detail) : detail=True donne le LOD0,
# detail=False le LOD1 (mêmes volumes, sans fenêtres en relief ni petits équipements).

import random

from commun import (CASE, ETAGE, RETRAIT, acrotere, arbre, balcon_filant, balcons, cloture, fenetres,
                    mansarde, porte, souche, toit_deux_pans, toit_plat, vitrine)

ZONES = {1: "res", 2: "com", 3: "off", 4: "ind", 5: "agri"}
GENERATIONS = ["ancien", "recent", "nouveau"]
FORMES = [(1, 1), (2, 1), (2, 2), (2, 3)]

# Étages [min, max] par zone et génération (FLOOR_RANGE de city_data.gd) ; industrie en mètres.
ETAGES = {
    1: [(1, 2), (3, 6), (8, 18)],
    2: [(1, 2), (2, 4), (4, 9)],
    3: [(2, 3), (4, 9), (12, 30)],
    4: [(5, 7), (7, 11), (11, 16)],
    5: [(1, 1), (1, 1), (1, 1)],
}

FACADES_RES = ["facade", "facade_claire", "facade_brique"]


def _emprise(lot):
    """Dimensions utiles du lot (m) : la façade (-Y) donne sur la rue."""
    return lot[0] * CASE - 2 * RETRAIT, lot[1] * CASE - 2 * RETRAIT


def _vitres_lod1(m, cx, cy, w, d, z0, etages, style="classique"):
    """LOD1 : une bande vitrée par étage et par côté (aucun relief)."""
    if style == "rideau":
        for (x, y, L, axe, nx, ny) in [(cx, cy - d * 0.5, w, "X", 0, -1), (cx, cy + d * 0.5, w, "X", 0, 1),
                                        (cx - w * 0.5, cy, d, "Y", -1, 0), (cx + w * 0.5, cy, d, "Y", 1, 0)]:
            hz = etages * ETAGE
            if axe == "X":
                m.boite((x, y + ny * 0.02, z0 + hz * 0.5), (L - 0.2, 0.04, hz - 0.2), "vitre")
            else:
                m.boite((x + nx * 0.02, y, z0 + hz * 0.5), (0.04, L - 0.2, hz - 0.2), "vitre")
        return
    for e in range(etages):
        z = z0 + e * ETAGE + 1.6
        m.boite((cx, cy - d * 0.5 - 0.02, z), (w - 0.6, 0.04, 1.6), "vitre")
        m.boite((cx, cy + d * 0.5 + 0.02, z), (w - 0.6, 0.04, 1.6), "vitre")
        m.boite((cx - w * 0.5 - 0.02, cy, z), (0.04, d - 0.6, 1.6), "vitre")
        m.boite((cx + w * 0.5 + 0.02, cy, z), (0.04, d - 0.6, 1.6), "vitre")


# --- Résidentiel ----------------------------------------------------------------------------

def residentiel(m, lot, gen, etages, rng, detail):
    W, D = _emprise(lot)
    fac = rng.choice(FACADES_RES)
    if gen == 0:
        # Maisons : une par case de façade, jardin à l'arrière, toit à deux pans (lucarnes,
        # panneaux solaires, antenne selon la maison).
        n = lot[0]
        for i in range(n):
            cx = (i - (n - 1) * 0.5) * CASE
            w, d = min(9.0, CASE - 3.0), min(8.0, D - 3.0)
            cy = -D * 0.5 + d * 0.5 + 1.0
            h = etages * ETAGE
            fac = rng.choice(FACADES_RES)
            ht = 3.0 + rng.uniform(-0.4, 0.4)
            m.boite((cx, cy, h * 0.5), (w, d, h), fac)
            if not detail:
                toit_deux_pans(m, cx, cy, w, d, h, ht, rng.choice(["tuile", "ardoise"]), mat_pignon=fac)
                _vitres_lod1(m, cx, cy, w, d, 0.0, etages)
                continue
            toit_deux_pans(m, cx, cy, w, d, h, ht, rng.choice(["tuile", "ardoise"]), mat_pignon=fac,
                           lucarnes=rng.choice([0, 0, 1, 2]), solaire=rng.random() < 0.3)
            fenetres(m, cx, cy, w, d, 0.0, etages, "classique", mat_mur=fac, volets=rng.random() < 0.7, rng=rng)
            porte(m, cx + rng.choice([-1.5, 1.5]), cy - d * 0.5 - 0.2, 1.1, 2.2, False)
            souche(m, cx + w * 0.3, cy + d * 0.15, h + ht * 0.55, 1.4)
            if rng.random() < 0.4:   # antenne râteau
                ax, ay, az = cx - w * 0.3, cy + 0.3, h + ht
                m.barre((ax, ay, az - 0.4), (ax, ay, az + 1.8), 0.025, "metal", 5)
                for k in range(4):
                    m.barre((ax - 0.45 + k * 0.08, ay, az + 1.2 + k * 0.15), (ax + 0.45 - k * 0.08, ay, az + 1.2 + k * 0.15),
                            0.01, "metal", 4)
            # Jardin : pelouse, haie, un arbre, clôture.
            m.plan((cx, (cy + d * 0.5 + D * 0.5) * 0.5, 0.02), (CASE - 1.0, max(0.5, D * 0.5 - cy - d * 0.5)), "herbe")
            arbre(m, cx + rng.uniform(-3, 3), D * 0.5 - 2.0, rng.uniform(4.5, 7.0))
            cloture(m, cx - CASE * 0.5 + 0.5, -D * 0.5, cx - w * 0.5 - 0.3, -D * 0.5, 1.0, "bois")
        return
    if gen == 1:
        # Immeuble : trois styles. « moderne » : enduit, balcons, toit plat équipé ;
        # « haussmann » : pierre de taille, boutiques au rez-de-chaussée, balcons filants au 2e et
        # au dernier étage, comble mansardé à lucarnes ; « brique » : brique et bandeaux de pierre.
        style = rng.choice(["moderne", "haussmann", "brique"])
        w, d = W, min(D, 14.0)
        cy = -D * 0.5 + d * 0.5
        h = etages * ETAGE
        mur = {"moderne": fac, "haussmann": "pierre_taille", "brique": "facade_brique"}[style]
        m.boite((0, cy, h * 0.5), (w, d, h), mur)
        if style != "haussmann":
            m.boite((0, cy, 0.5), (w + 0.1, d + 0.1, 1.0), "beton_sombre")
        if not detail:
            _vitres_lod1(m, 0, cy, w, d, 0.0, etages)
            if style == "haussmann":
                mansarde(m, 0, cy, w, d, h, rng, detail=False)
            else:
                acrotere(m, 0, cy, w, d, h)
            return
        if style == "haussmann":
            fenetres(m, 0, cy, w, d, 0.0, etages, "classique", rdc_saute=True, mat_mur=mur, rng=rng)
            vitrine(m, 0, cy - d * 0.5, w, ETAGE - 0.1, store=rng.random() < 0.6)
            for e in sorted({min(2, etages - 1), etages - 1}):
                if e >= 1:
                    balcon_filant(m, 0, cy - d * 0.5 - 0.2, w, e * ETAGE)
            porte(m, -w * 0.5 + 1.6, cy - d * 0.5 - 0.2, 1.4, 2.6, False)
            mansarde(m, 0, cy, w, d, h, rng)
        else:
            fenetres(m, 0, cy, w, d, 0.0, etages, "classique", rdc_saute=True, mat_mur=mur, rng=rng,
                     volets=style == "brique" and rng.random() < 0.4)
            if style == "moderne":
                balcons(m, 0, cy - d * 0.5 - 0.2, w, 0.0, etages, rng)
            porte(m, 0, cy - d * 0.5, 2.2, 2.6, True, "vitre")
            toit_plat(m, 0, cy, w, d, h, rng)
        if D - d > 4.0:
            m.plan((0, (cy + d * 0.5 + D * 0.5) * 0.5, 0.02), (W, D - d), "herbe")
            for k in range(max(1, lot[0])):
                arbre(m, (k - (lot[0] - 1) * 0.5) * 8.0, D * 0.5 - 3.0, 6.0)
        return
    # Tour : socle de 2 niveaux sur toute l'emprise, fût en retrait, couronnement.
    socle = 2
    m.boite((0, 0, socle * ETAGE * 0.5), (W, D, socle * ETAGE), "beton")
    fw, fd = W * 0.75, D * 0.7
    hz = (etages - socle) * ETAGE
    z0 = socle * ETAGE
    m.boite((0, 0, z0 + hz * 0.5), (fw, fd, hz), fac)
    m.boite((0, 0, z0 + hz + 1.5), (fw * 0.6, fd * 0.6, 3.0), "beton_sombre")
    if detail:
        vitrine(m, 0, -D * 0.5, W, socle * ETAGE - 0.4, store=False, enseigne=False)
        fenetres(m, 0, 0, fw, fd, z0, etages - socle, "classique", mat_mur=fac)
        balcons(m, 0, -fd * 0.5 - 0.2, fw, z0, etages - socle, rng)
        acrotere(m, 0, 0, fw, fd, z0 + hz)
        acrotere(m, 0, 0, W, D, socle * ETAGE, 1.0)
        m.cylindre((fw * 0.2, 0, z0 + hz + 5.0), 0.08, 4.0, "metal", 6)
    else:
        _vitres_lod1(m, 0, 0, fw, fd, z0, etages - socle)


# --- Commerce ---------------------------------------------------------------------------------

def commerce(m, lot, gen, etages, rng, detail):
    W, D = _emprise(lot)
    if gen == 0:
        # Boutiques en rang : une par case de façade, logement à l'étage.
        n = lot[0]
        for i in range(n):
            cx = (i - (n - 1) * 0.5) * CASE
            w, d = CASE - 0.6, min(D, 10.0)
            cy = -D * 0.5 + d * 0.5
            h = etages * ETAGE + 0.6
            fac = rng.choice(FACADES_RES)
            m.boite((cx, cy, h * 0.5), (w, d, h), fac)
            if detail:
                vitrine(m, cx, cy - d * 0.5, w - 0.4)
                if etages > 1:
                    fenetres(m, cx, cy, w, d, 0.6, etages, "classique", cotes_pris=(0, 1), rdc_saute=True,
                             mat_mur=fac, volets=rng.random() < 0.5)
                if rng.random() < 0.5:
                    toit_deux_pans(m, cx, cy, w, d, h, 2.4, "tuile", mat_pignon=fac)
                else:
                    toit_plat(m, cx, cy, w, d, h, rng, False)
            else:
                m.boite((cx, cy - d * 0.5 - 0.02, 1.6), (w - 0.6, 0.04, 2.4), "vitre")
                acrotere(m, cx, cy, w, d, h)
        return
    if gen == 1:
        # Galerie : rez-de-chaussée vitré sur trois côtés, étages de bureaux ou logements.
        h = etages * ETAGE + 1.0
        m.boite((0, 0, h * 0.5), (W, D, h), "facade_claire")
        if detail:
            vitrine(m, 0, -D * 0.5, W, 4.0)
            fenetres(m, 0, 0, W, D, 1.0, etages, "bandeau", rdc_saute=True)
            toit_plat(m, 0, 0, W, D, h, rng)
            m.boite((W * 0.5 - 1.5, -D * 0.5 - 0.3, h + 1.2), (2.5, 0.3, 2.4), "enseigne")
        else:
            m.boite((0, -D * 0.5 - 0.02, 2.0), (W - 0.6, 0.04, 3.2), "vitre")
            _vitres_lod1(m, 0, 0, W, D, 4.0, etages - 1)
            acrotere(m, 0, 0, W, D, h)
        return
    # Grand magasin : volume plein, angle vitré sur toute la hauteur, grande enseigne.
    h = etages * ETAGE + 1.5
    m.boite((0, 0, h * 0.5), (W, D, h), "facade_bureau")
    cw = min(10.0, W * 0.35)
    if detail:
        vitrine(m, 0, -D * 0.5, W, 4.5, store=False)
        fenetres(m, -W * 0.5 + cw * 0.5, -D * 0.5 + cw * 0.5, cw, cw, 4.5, etages - 1, "rideau", cotes_pris=(0, 2))
        fenetres(m, 0, 0, W, D, 4.5, etages - 1, "bandeau", cotes_pris=(1, 3))
        m.boite((W * 0.15, -D * 0.5 - 0.25, h - 2.0), (W * 0.45, 0.3, 2.6), "enseigne")
        toit_plat(m, 0, 0, W, D, h, rng)
        m.boite((0, -D * 0.5 - 2.0, 4.6), (W * 0.6, 4.0, 0.25), "metal_sombre")   # marquise
    else:
        m.boite((0, -D * 0.5 - 0.02, 2.4), (W - 0.6, 0.04, 4.0), "vitre")
        _vitres_lod1(m, 0, 0, W, D, 4.5, etages - 1)
        m.boite((W * 0.15, -D * 0.5 - 0.25, h - 2.0), (W * 0.45, 0.3, 2.6), "enseigne")


# --- Bureaux ---------------------------------------------------------------------------------

def bureaux(m, lot, gen, etages, rng, detail):
    W, D = _emprise(lot)
    if gen == 0:
        # Agence : petit immeuble à fenêtres classiques, entrée centrale.
        w, d = W, min(D, 12.0)
        cy = -D * 0.5 + d * 0.5
        h = etages * ETAGE + 0.6
        m.boite((0, cy, h * 0.5), (w, d, h), "facade_claire")
        if detail:
            fenetres(m, 0, cy, w, d, 0.3, etages, "classique", mat_mur="facade_claire")
            porte(m, 0, cy - d * 0.5 - 0.2, 2.0, 2.6, True, "vitre")
            toit_plat(m, 0, cy, w, d, h, rng, False)
            m.plan((0, (cy + d * 0.5 + D * 0.5) * 0.5, 0.02), (W, max(0.5, D - d)), "sol")
        else:
            _vitres_lod1(m, 0, cy, w, d, 0.3, etages)
            acrotere(m, 0, cy, w, d, h)
        return
    if gen == 1:
        # Immeuble de bureaux : rubans vitrés, hall vitré à double hauteur.
        h = etages * ETAGE + 0.8
        m.boite((0, 0, h * 0.5), (W, D, h), "facade_bureau")
        if detail:
            fenetres(m, 0, 0, W, D, 0.0, etages, "bandeau", rdc_saute=True)
            m.boite((0, -D * 0.5 - 0.03, 2.9), (W * 0.5, 0.06, 5.6), "vitre")
            m.boite((0, -D * 0.5 - 1.5, 5.9), (W * 0.55, 3.0, 0.3), "beton")
            toit_plat(m, 0, 0, W, D, h, rng)
        else:
            _vitres_lod1(m, 0, 0, W, D, 0.0, etages)
            acrotere(m, 0, 0, W, D, h)
        return
    # Gratte-ciel : mur-rideau, retraits par tranches, couronne et antenne.
    tranches = 3 if etages >= 20 else 2
    z = 0.0
    w, d = W, D
    reste = etages
    for t in range(tranches):
        n = reste if t == tranches - 1 else max(2, int(etages / tranches))
        reste -= n
        hz = n * ETAGE
        m.boite((0, 0, z + hz * 0.5), (w - 0.3, d - 0.3, hz), "facade_bureau")
        if detail:
            fenetres(m, 0, 0, w, d, z, n, "rideau")
            acrotere(m, 0, 0, w, d, z + hz, 0.8, 0.3, "metal_sombre")
        else:
            _vitres_lod1(m, 0, 0, w, d, z, n, "rideau")
        z += hz
        w, d = w * 0.82, d * 0.82
    m.boite((0, 0, z + 2.0), (w, d, 4.0), "metal_sombre")
    if detail:
        m.cylindre((0, 0, z + 4.0 + 6.0), 0.15, 12.0, "metal", 8, rayon_haut=0.04)


# --- Industrie --------------------------------------------------------------------------------

def industrie(m, lot, gen, hauteur, rng, detail):
    W, D = _emprise(lot)
    h = float(hauteur)
    bardage = rng.choice(["bardage", "bardage", "bardage_rouge"])
    if gen == 0:
        # Atelier : toit en sheds (dents de scie vitrées), portes sectionnelles.
        w, d = W, D * 0.8
        cy = -D * 0.5 + d * 0.5
        hm = h * 0.7
        m.boite((0, cy, hm * 0.5), (w, d, hm), bardage)
        n = max(2, int(d // 5.0))
        pas = d / n
        for i in range(n):
            y0 = cy - d * 0.5 + i * pas
            prof = [(y0, hm), (y0 + pas, hm), (y0 + pas, hm + h * 0.3)]
            m.prisme_x(prof, -w * 0.5, w * 0.5, "toit")
            if detail:
                m.boite((0, y0 + pas - 0.05, hm + h * 0.15), (w - 0.4, 0.06, h * 0.26), "vitre")
        if detail:
            for k in range(max(1, lot[0])):
                x = (k - (lot[0] - 1) * 0.5) * CASE
                m.boite((x, cy - d * 0.5 - 0.05, 2.2), (4.0, 0.1, 4.4), "metal")
                m.boite((x, cy - d * 0.5 - 0.1, 4.55), (4.4, 0.2, 0.3), "encadrement")
            porte(m, w * 0.5 - 2.0, cy - d * 0.5, 1.1, 2.2, False, "metal_sombre")
            m.plan((0, cy + d * 0.5 + (D - d) * 0.5, 0.02), (W, D - d), "sol")
        return
    if gen == 1:
        # Usine : grand volume, bureaux accolés, cheminée et cuves.
        m.boite((0, D * 0.1, h * 0.5), (W, D * 0.8, h), bardage)
        m.boite((-W * 0.3, -D * 0.4 + 2.5, 3.5), (W * 0.35, 5.0, 7.0), "facade_claire")
        m.boite((0, D * 0.1, h + 0.6), (W * 0.9, D * 0.6, 1.2), "toit")
        m.cylindre((W * 0.35, D * 0.35, h + 8.0), 0.9, h + 16.0 - h, "beton", 12 if detail else 6,
                   rayon_haut=0.7)
        m.cylindre((W * 0.35, D * 0.35, h * 0.5), 1.1, h, "beton", 12 if detail else 6)
        if detail:
            fenetres(m, -W * 0.3, -D * 0.4 + 2.5, W * 0.35, 5.0, 0.3, 2, "bandeau", cotes_pris=(0,))
            for k in range(2):
                m.cylindre((W * 0.15 + k * 3.5, -D * 0.4 + 2.0, 3.0), 1.4, 6.0, "metal", 12)
            m.boite((W * 0.2, -D * 0.3 - 0.05, 2.5), (5.0, 0.1, 5.0), "metal")
            m.boite((0, D * 0.1, h + 1.6), (W * 0.4, 1.5, 0.8), "vitre")
        return
    # Complexe : halles, silos, tour de process, passerelles, cheminées.
    m.boite((-W * 0.2, 0, h * 0.5), (W * 0.55, D * 0.9, h), bardage)
    m.boite((W * 0.3, -D * 0.25, h * 0.35), (W * 0.35, D * 0.4, h * 0.7), "bardage")
    nsil = 3 if lot[0] >= 2 else 2
    for k in range(nsil):
        x = W * 0.2 + k * 3.8
        m.cylindre((x, D * 0.25, h * 0.6), 1.7, h * 1.2, "metal", 14 if detail else 6)
        if detail:
            m.cylindre((x, D * 0.25, h * 1.2 + 0.6), 1.7, 1.2, "metal", 14, rayon_haut=0.3)
    for k in range(2):
        m.cylindre((-W * 0.4 + k * 4.0, D * 0.35, h + 6.0), 0.7, 12.0, "beton", 10 if detail else 6,
                   rayon_haut=0.55)
    if detail:
        m.boite((W * 0.05, D * 0.25, h * 0.9), (W * 0.5, 1.0, 1.0), "metal_sombre")   # passerelle
        m.boite((W * 0.3, -D * 0.45 - 0.05, 2.5), (5.0, 0.1, 5.0), "metal")
        fenetres(m, W * 0.3, -D * 0.25, W * 0.35, D * 0.4, 0.5, max(1, int(h * 0.7 // 4)), "bandeau",
                 cotes_pris=(0,))


# --- Agriculture ------------------------------------------------------------------------------

def agriculture(m, lot, gen, _etages, rng, detail):
    W, D = _emprise(lot)
    # Champ sur tout le lot (le jeu le colore selon la culture).
    m.plan((0, 0, 0.02), (W, D), "terre")
    if detail:
        n = int(D // 1.5)
        for i in range(n):
            m.boite((0, -D * 0.5 + (i + 0.5) * D / n, 0.12), (W - 1.0, 0.35, 0.2), "herbe")
    if gen == 0:
        # Ferme : grange en bois, silo, petite maison.
        bw, bd = min(10.0, W * 0.5), min(8.0, D * 0.4)
        bx, by = -W * 0.5 + bw * 0.5 + 0.5, D * 0.5 - bd * 0.5 - 0.5
        m.boite((bx, by, 2.5), (bw, bd, 5.0), "bardage_rouge")
        toit_deux_pans(m, bx, by, bw, bd, 5.0, 3.5, "ardoise", 0.5, long_x=False, mat_pignon="bardage_rouge")
        m.cylindre((bx + bw * 0.5 + 2.0, by, 5.0), 1.6, 10.0, "metal", 12 if detail else 6)
        m.sphere((bx + bw * 0.5 + 2.0, by, 10.0), 1.6, "metal", 10 if detail else 6, 5 if detail else 3,
                 (1.0, 1.0, 0.6))
        if detail:
            m.boite((bx, by - bd * 0.5 - 0.05, 2.0), (3.0, 0.1, 4.0), "bois")
            if lot[0] >= 2:
                m.boite((W * 0.3, D * 0.3, 2.5), (7.0, 6.0, 5.0), "facade")
                toit_deux_pans(m, W * 0.3, D * 0.3, 7.0, 6.0, 5.0, 2.6, "tuile", mat_pignon="facade")
                fenetres(m, W * 0.3, D * 0.3, 7.0, 6.0, 0.0, 1, "classique", cotes_pris=(0, 2, 3),
                         volets=True)
        return
    if gen == 1:
        # Serres en tunnel.
        n = max(1, int(W // 8.0))
        for i in range(n):
            x = -W * 0.5 + (i + 0.5) * W / n
            prof = [(x - 3.0, 0.0), (x + 3.0, 0.0), (x + 2.6, 2.4), (x + 1.4, 3.4), (x - 1.4, 3.4), (x - 2.6, 2.4)]
            m.prisme_y(prof, -D * 0.4, D * 0.4, "vitre")
            if detail:
                for k in range(int(D * 0.8 // 4.0) + 1):
                    y = -D * 0.4 + k * 4.0
                    m.boite((x, y, 3.42), (2.8, 0.08, 0.08), "metal")
        return
    # Exploitation moderne : hangar métallique ouvert, silos, panneaux solaires.
    hw, hd = min(14.0, W * 0.6), min(10.0, D * 0.4)
    hx, hy = -W * 0.5 + hw * 0.5 + 0.5, D * 0.5 - hd * 0.5 - 0.5
    m.boite((hx, hy + hd * 0.45, 3.5), (hw, 0.3, 7.0), "bardage")
    for k in range(4):
        x = hx - hw * 0.5 + k * hw / 3.0
        for y in (hy - hd * 0.5, hy + hd * 0.5):
            m.boite((x, y, 3.5), (0.3, 0.3, 7.0), "metal_sombre")
    toit_deux_pans(m, hx, hy, hw, hd, 7.0, 1.5, "bardage", 0.3, mat_pignon="bardage")
    for k in range(2):
        m.cylindre((hx + hw * 0.5 + 2.5, hy - 3.0 + k * 4.0, 6.0), 1.5, 12.0, "metal", 12 if detail else 6,
                   rayon_haut=1.5)
    if detail:
        for k in range(3):
            m.prisme_x([(hy - hd * 0.5 + k * 3.0, 7.2), (hy - hd * 0.5 + k * 3.0 + 2.6, 7.2),
                        (hy - hd * 0.5 + k * 3.0 + 2.6, 7.4)], hx - hw * 0.45, hx + hw * 0.45, "vitre")


FABRIQUES = {1: residentiel, 2: commerce, 3: bureaux, 4: industrie, 5: agriculture}


def modeles(variantes: int = 2, graine: int = 7):
    """Liste des modèles à produire : (nom, sous-dossier, fonction f(m, detail), métadonnées)."""
    out = []
    for zone, code in ZONES.items():
        for gen in range(3):
            formes = FORMES if zone != 5 else [(1, 1), (2, 1), (2, 2)]
            for lot in formes:
                for v in range(variantes):
                    rng0 = random.Random(hash((graine, zone, gen, lot, v)) & 0xFFFFFFFF)
                    lo, hi = ETAGES[zone][gen]
                    if zone == 4:
                        etages = round(rng0.uniform(lo, hi), 1)
                    else:
                        # Grands lots : le haut de la fourchette ; petits lots de tours : plafonnés.
                        etages = rng0.randint(lo, hi)
                        if gen == 2 and lot == (1, 1):
                            etages = min(etages, lo + 4)
                    s = rng0.randrange(1 << 30)
                    nom = "%s_%s_%dx%d_v%d" % (code, GENERATIONS[gen], lot[0], lot[1], v + 1)

                    def f(m, detail, _z=zone, _l=lot, _g=gen, _e=etages, _s=s):
                        FABRIQUES[_z](m, _l, _g, _e, random.Random(_s), detail)

                    out.append((nom, "batiments/" + code, f, {
                        "famille": "zone", "zone": zone, "code": code, "generation": gen,
                        "lot": list(lot), "etages" if zone != 4 else "hauteur_m": etages}))
    return out
