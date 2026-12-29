# Matières des douze âges d'Age Of Serenity : complète les tableaux de commun.py et textures.py
# (outils de CITÉ) sans les modifier. Tout est calculé ici, aucune image externe.
#
# Règle de cohérence : un âge = une courte liste de matières (voir PALETTES). Un modèle n'emploie
# que les matières de son âge, plus « camp » (teinte du joueur), « ombre » et le feu.

import math

import numpy as np

import commun
import textures
from textures import _grille, _par_element, _rng, bruit, fbm


def _cellules(g, n_pts, deform=0.04):
    """Découpage irrégulier raccordable (Voronoï) : distance au bord des cellules, numéro de cellule."""
    n = textures.N
    u, v = _grille()
    u = u + deform * (bruit(g + 7, 60.0) - 0.5)
    v = v + deform * (bruit(g + 8, 60.0) - 0.5)
    d1, d2, ident = np.full((n, n), 9.0), np.full((n, n), 9.0), np.zeros((n, n))
    for k, (a, b) in enumerate(_rng(g).random((n_pts, 2))):
        du = np.abs(u - a) % 1.0
        dv = np.abs(v - b) % 1.0
        d = np.hypot(np.minimum(du, 1 - du), np.minimum(dv, 1 - dv))
        pres = d < d1
        d2 = np.where(pres, d1, np.minimum(d2, d))
        ident = np.where(pres, k, ident)
        d1 = np.where(pres, d, d1)
    return d2 - d1, ident


def peau(g):
    """Peaux cousues bord à bord : grandes pièces, point de couture visible, dos plus foncé."""
    bord, ident = _cellules(g, 6, 0.10)
    b = fbm(g + 1)
    couture = np.clip(1.0 - bord / 0.007, 0, 1)
    points = (np.abs(bord - 0.016) < 0.009) * (bruit(g + 3, 7.0) > 0.52)   # lacets de part et d'autre
    dos = np.clip((bord - 0.10) / 0.22, 0, 1)
    poil = bruit(g + 2, 2.0, etirement=5.0)
    t = _par_element(ident, g, 0.26) * (0.74 + 0.42 * b) * (1 - 0.28 * dos) * (0.9 + 0.2 * poil)
    t = t * (1.0 - 0.6 * couture) * (1.0 - 0.4 * points)
    return 0.30 * b + 0.10 * poil - 0.30 * couture, t


def fourrure(g):
    meches = bruit(g, 2.2, etirement=7.0)
    b = fbm(g + 1)
    return 0.7 * meches + 0.3 * b, 0.55 + 0.6 * meches + 0.35 * (b - 0.5)


def chaume(g):
    """Bottes de paille posées en rangs : fibres dans le sens de la pente, ombre sous chaque rang."""
    u, v = _grille()
    fibres = bruit(g, 1.8, etirement=12.0)
    v2 = v * 5 + 0.22 * (bruit(g + 1, 10.0) - 0.5)
    rang = v2 - np.floor(v2)
    ombre = np.clip((rang - 0.84) / 0.16, 0, 1)
    b = fbm(g + 2)
    return 0.45 * fibres + 0.55 * (1 - rang), (0.55 + 0.65 * fibres + 0.3 * (b - 0.5)) * (1 - 0.5 * ombre)


def torchis(g):
    """Terre et paille : fissures de séchage, brins clairs."""
    bord, _ = _cellules(g, 26, 0.1)
    b = fbm(g + 1)
    fissure = np.clip(1.0 - bord / 0.006, 0, 1) * (bruit(g + 2, 50.0) > 0.52)
    brins = np.clip((bruit(g + 3, 1.6, etirement=6.0) - 0.66) * 6, 0, 1)
    h = 0.6 * b + 0.15 * bruit(g + 4, 5.0) - 0.4 * fissure
    return h, (0.78 + 0.35 * b) * (1 - 0.45 * fissure) + 0.22 * brins


def roche(g):
    bord, ident = _cellules(g, 12, 0.14)
    b = fbm(g + 1)
    grain = bruit(g + 2, 3.0)
    fente = np.clip(1.0 - bord / 0.014, 0, 1)
    h = 0.6 * b + 0.2 * grain - 0.45 * fente
    return h, _par_element(ident, g, 0.10) * (0.62 + 0.55 * b + 0.18 * (grain - 0.5)) * (1 - 0.4 * fente)


def moellons(g):
    """Pierres irrégulières et mortier clair (murs du Moyen Âge)."""
    bord, ident = _cellules(g, 46, 0.03)
    masque = np.clip(bord / 0.02, 0, 1)
    b = fbm(g + 1)
    return 0.85 * np.sqrt(masque) + 0.15 * b, _par_element(ident, g, 0.2) * (0.8 + 0.3 * b), (
        np.clip(1.0 - bord / 0.013, 0, 1), (0.44, 0.39, 0.31))


def vannerie(g):
    u, v = _grille()
    brin = np.sin(math.pi * v * 40) * np.where(np.floor(u * 24) % 2 == 0, 1.0, -1.0)
    arrondi = np.abs(np.sin(math.pi * v * 40)) * np.abs(np.sin(math.pi * u * 24)) ** 0.35
    h = arrondi * (0.7 + 0.3 * brin)
    return h, 0.45 + 0.6 * h + 0.25 * (bruit(g, 20.0) - 0.5)


def ecorce(g):
    """Bois rond non écorcé : fentes dans le sens du fil."""
    a = bruit(g, 5.0, etirement=9.0)
    b = bruit(g + 1, 14.0, etirement=6.0)
    crete = 1.0 - np.abs(a - 0.5) * 2.0
    return 0.7 * (1 - crete) + 0.3 * b, 0.6 + 0.35 * b + 0.45 * (1 - crete)


def bois_fil(g):
    """Bois équarri à la hache ou à la scie, sans joints : seulement le fil."""
    a = bruit(g, 2.2, etirement=16.0)
    b = bruit(g + 1, 30.0, etirement=5.0)
    return 0.5 * a + 0.2 * b, 0.68 + 0.34 * a + 0.24 * (b - 0.5)


def sol_nu(g):
    """Terre tassée, petits cailloux."""
    b = fbm(g)
    cailloux = np.clip((bruit(g + 1, 4.0) - 0.7) * 7, 0, 1)
    return 0.4 * b + 0.5 * cailloux + 0.1 * bruit(g + 2, 2.0), 0.7 + 0.45 * b + 0.3 * cailloux


def lisse(g):
    b = bruit(g, 60.0)
    return 0.05 * b, 0.94 + 0.1 * b


def nid(g):
    """Coque technique : panneaux d'un mètre, joints fins, rivets (âges X à XII)."""
    u, v = _grille()
    fu, fv = (u * 3) % 1.0, (v * 3) % 1.0
    ident = np.floor(u * 3) * 17 + np.floor(v * 3) * 5
    bord = np.minimum(np.minimum(fu, 1 - fu), np.minimum(fv, 1 - fv))
    joint = np.clip(1.0 - bord / 0.012, 0, 1)
    rivet = (np.hypot((fu * 8) % 1.0 - 0.5, (bord * 24) - 0.9) < 0.22) & (bord < 0.07)
    t = _par_element(ident, g, 0.05) * (0.95 + 0.08 * bruit(g, 50.0))
    return 0.6 - 0.5 * joint + 0.2 * rivet, t * (1 - 0.45 * joint) * (1 - 0.15 * rivet)


textures.MOTIFS.update({"peau": peau, "fourrure": fourrure, "chaume": chaume, "torchis": torchis, "roche": roche,
                        "moellons": moellons, "vannerie": vannerie, "ecorce": ecorce, "bois_fil": bois_fil,
                        "sol_nu": sol_nu, "lisse": lisse, "nid": nid})
textures.RELIEF.update({"peau": 1.3, "fourrure": 2.2, "chaume": 2.6, "torchis": 2.2, "roche": 4.0, "moellons": 4.0,
                        "vannerie": 2.6, "ecorce": 3.0, "bois_fil": 1.4, "sol_nu": 2.2, "lisse": 0.4, "nid": 1.4})
textures.MATIERE.update({
    "peau": ((0.88, 0.08), []), "fourrure": ((0.95, 0.04), []), "chaume": ((0.93, 0.05), []),
    "torchis": ((0.94, 0.05), []), "roche": ((0.88, 0.08), []), "moellons": ((0.88, 0.08), ["salissure"]),
    "vannerie": ((0.85, 0.08), []), "ecorce": ((0.93, 0.05), []), "bois_fil": ((0.80, 0.10), []),
    "sol_nu": ((0.96, 0.03), []), "lisse": ((0.60, 0.05), []), "nid": ((0.42, 0.10), [])})

# nom → (couleur linéaire, rugosité, métal, émission) ; motif et taille d'une répétition en mètres.
_NOUVEAUX = {
    # --- Âge I et II : matières de la nature, à peine travaillées
    "peau": ((0.245, 0.135, 0.064), 0.88, 0.0, None, "peau", 2.6),
    "peau_claire": ((0.44, 0.31, 0.175), 0.88, 0.0, None, "peau", 2.2),
    "fourrure": ((0.10, 0.06, 0.034), 0.95, 0.0, None, "fourrure", 1.0),
    "chaume": ((0.47, 0.32, 0.125), 0.93, 0.0, None, "chaume", 2.4),
    "torchis": ((0.42, 0.285, 0.165), 0.94, 0.0, None, "torchis", 3.0),
    "roche": ((0.27, 0.25, 0.215), 0.88, 0.0, None, "roche", 3.2),
    "silex": ((0.075, 0.08, 0.092), 0.35, 0.0, None, None, 1.0),
    "os": ((0.56, 0.47, 0.32), 0.65, 0.0, None, "lisse", 1.0),
    "vannerie": ((0.38, 0.23, 0.095), 0.85, 0.0, None, "vannerie", 1.2),
    "terre_battue": ((0.215, 0.150, 0.080), 0.96, 0.0, None, "sol_nu", 4.0),
    "cendre": ((0.075, 0.07, 0.065), 0.96, 0.0, None, "sol_nu", 1.5),
    "bois_brut": ((0.17, 0.115, 0.072), 0.93, 0.0, None, "ecorce", 0.8),
    "bois_taille": ((0.40, 0.255, 0.135), 0.80, 0.0, None, "bois_fil", 1.2),
    "bois_sombre": ((0.085, 0.052, 0.032), 0.80, 0.0, None, "bois_fil", 1.2),
    "corde": ((0.42, 0.30, 0.155), 0.9, 0.0, None, None, 1.0),
    "viande": ((0.20, 0.045, 0.026), 0.55, 0.0, None, None, 1.0),
    "poisson": ((0.42, 0.46, 0.48), 0.35, 0.2, None, None, 1.0),
    "baie": ((0.42, 0.03, 0.05), 0.4, 0.0, None, None, 1.0),
    "feuille_seche": ((0.36, 0.27, 0.095), 0.92, 0.0, None, "feuillage", 1.2),
    # --- Âges III à V : la pierre et la brique
    "marbre": ((0.80, 0.76, 0.68), 0.5, 0.0, None, "lisse", 3.0),
    "enduit_rouge": ((0.42, 0.085, 0.05), 0.8, 0.0, None, "lisse", 3.0),
    "laque_verte": ((0.03, 0.27, 0.13), 0.55, 0.0, None, "lisse", 3.0),
    "enduit_ocre": ((0.66, 0.46, 0.24), 0.86, 0.0, None, "enduit", 4.0),
    "enduit_chaux": ((0.70, 0.62, 0.47), 0.88, 0.0, None, "enduit", 4.0),
    "tuile_ocre": ((0.40, 0.135, 0.055), 0.80, 0.0, None, "tuile", 2.0),
    "brique_rouge": ((0.34, 0.105, 0.058), 0.88, 0.0, None, "brique", 2.0),
    "argile": ((0.40, 0.165, 0.075), 0.80, 0.0, None, "lisse", 1.5),
    "moellons": ((0.36, 0.325, 0.265), 0.88, 0.0, None, "moellons", 3.0),
    "bronze": ((0.42, 0.24, 0.085), 0.35, 0.85, None, None, 1.0),
    # --- Âges X à XII : coques
    "coque": ((0.66, 0.66, 0.63), 0.42, 0.15, None, "nid", 3.0),
    "coque_grise": ((0.27, 0.29, 0.31), 0.45, 0.35, None, "nid", 3.0),
    "film_or": ((0.80, 0.47, 0.10), 0.28, 0.9, None, None, 1.0),
    "regolithe": ((0.30, 0.205, 0.145), 0.96, 0.0, None, "sol_nu", 5.0),
    "beton_imprime": ((0.36, 0.27, 0.205), 0.92, 0.0, None, "torchis", 3.0),
    "nacre": ((0.70, 0.72, 0.74), 0.25, 0.3, None, "lisse", 4.0),
    # --- Communs
    "camp": ((0.33, 0.030, 0.014), 0.85, 0.0, None, None, 1.0),   # teinte du joueur, réglée dans le jeu
    "ombre": ((0.012, 0.010, 0.008), 1.0, 0.0, None, None, 1.0),
    "braise": ((0.9, 0.22, 0.03), 0.9, 0.0, (1.0, 0.25, 0.04), None, 1.0),
    "flamme": ((0.5, 0.16, 0.02), 0.9, 0.0, (1.0, 0.27, 0.03), None, 1.0),
    "lumiere_chaude": ((1.0, 0.78, 0.45), 0.4, 0.0, (1.0, 0.70, 0.36), None, 1.0),
    "lumiere_froide": ((0.45, 0.85, 1.0), 0.3, 0.0, (0.35, 0.80, 1.0), None, 1.0),
    "lin": ((0.62, 0.55, 0.42), 0.95, 0.0, None, "fourrure", 1.0),   # Âge II : laine et toile écrues ; en dernier, car la graine suit le rang
    "labour": ((0.105, 0.062, 0.032), 0.97, 0.0, None, "sol_nu", 3.0),   # Âge II : terre retournée, plus sombre : le blé s'y détache
    "brique_crue": ((0.40, 0.255, 0.135), 0.94, 0.0, None, "brique", 2.4),   # Âge II : terre et paille moulées, séchées au soleil
    "cuivre": ((0.56, 0.20, 0.075), 0.35, 0.8, None, None, 1.0),
    "minerai": ((0.045, 0.16, 0.085), 0.75, 0.0, None, "roche", 1.2),   # malachite, verte
    "guede": ((0.012, 0.045, 0.16), 0.9, 0.0, None, None, 1.0),   # Âge III : la teinture bleue des pillards
    "minerai_fer": ((0.30, 0.105, 0.052), 0.86, 0.0, None, "roche", 2.4),   # Âge V : la rouille du minerai de fer
    "charbon": ((0.016, 0.016, 0.019), 0.42, 0.0, None, None, 1.0),   # Âge V : charbon de terre, noir et luisant
}
for _k, (_nom, (_c, _r, _m, _e, _motif, _pave)) in enumerate(_NOUVEAUX.items()):
    commun.MATERIAUX[_nom] = (_c, _r, _m, _e)
    if _motif:
        commun.TEXTURES[_nom] = (_motif, _pave, 200 + _k * 13)
commun.VARIABLES |= {"peau", "peau_claire", "chaume", "torchis", "roche", "enduit_ocre", "enduit_chaux", "moellons",
                     "tuile_ocre", "brique_rouge", "bois_taille", "bois_sombre"}
commun.LISSES_TOUJOURS |= {"fourrure"}

# Matières dont le fil suit la longueur de la pièce (et non la verticale).
FIL = {"bois_brut", "bois_taille", "bois_sombre"}

# La palette de chaque âge : tout modèle de l'âge s'y tient (vérifié à la génération).
COMMUNS = {"camp", "ombre", "braise", "flamme", "cendre", "lumiere_chaude", "corde", "feuillage", "feuillage_clair",
           "feuillage_fonce", "ecorce", "herbe", "vitre_fenetre", "viande", "poisson", "baie", "eau"}
PALETTES = {
    1: ("Préhistoire", {"peau", "peau_claire", "fourrure", "os", "bois_brut", "roche", "silex", "terre_battue",
                        "vannerie", "feuille_seche", "bois_taille"}),
    2: ("Néolithique", {"torchis", "chaume", "bois_brut", "bois_taille", "vannerie", "terre_battue", "roche",
                        "argile", "lin", "labour", "brique_crue", "cuivre", "minerai"}),
    3: ("Antiquité", {"marbre", "enduit_ocre", "enduit_rouge", "tuile_ocre", "bois_taille", "sol", "bronze", "pierre_taille",
                      "argile", "fer_forge", "cuivre", "lin", "labour", "vannerie", "chaume"}),
    4: ("Moyen Âge", {"moellons", "enduit_chaux", "bois_sombre", "ardoise", "tuile_ocre", "vitre", "bois_taille",
                      "terre_battue", "fer_forge", "bois_brut"}),
    5: ("Renaissance", {"pierre_taille", "brique_rouge", "ardoise", "vitre", "menuiserie", "bois_sombre", "sol",
                        "fer_forge", "zinc"}),
    6: ("Révolution industrielle", {"brique_rouge", "pierre_taille", "zinc", "vitre", "menuiserie", "fer_forge",
                                    "metal_sombre", "sol", "argile", "volet"}),
    7: ("Ère moderne", {"facade_claire", "beton", "beton_sombre", "vitre", "metal_sombre", "tuile_ocre", "menuiserie",
                        "sol", "volet"}),
    8: ("Ère atomique", {"beton", "beton_sombre", "panneaux_couleur", "vitre", "vitre_reflet", "metal", "encadrement",
                         "toit", "sol", "facade_claire"}),
    9: ("Ère numérique", {"vitre", "vitre_reflet", "facade_claire", "encadrement", "panneau_solaire", "bois", "toit",
                          "metal", "sol", "beton"}),
    10: ("Exploitation spatiale", {"coque", "coque_grise", "film_or", "panneau_solaire", "vitre", "metal_sombre",
                                   "regolithe", "metal"}),
    11: ("Colonisation planétaire", {"beton_imprime", "coque", "coque_grise", "vitre", "regolithe", "metal_sombre",
                                     "lumiere_froide", "vitre_reflet"}),
    12: ("Ère interstellaire", {"nacre", "vitre", "vitre_reflet", "lumiere_froide", "coque_grise", "metal_sombre"}),
}
commun.MATERIAUX["panneaux_couleur"] = ((0.16, 0.33, 0.38), 0.6, 0.0, None)


def hors_palette(age: int, mats) -> list:
    return sorted(m for m in mats if m not in PALETTES[age][1] and m not in COMMUNS)
