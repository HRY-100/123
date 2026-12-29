# Modèles du camp jouable. Âge I : grande tente communautaire, charrette du premier jour (age01_depart.py), ressources,
# bâtiments à construire, cultures. Âge II (--age 2) : les bâtiments qui changent de forme au passage (age02.py), ceux que l'on ajoute, le
# bateau et le chariot (age02_village.py). Âge III (--age 3) : les trois qui changent au passage (age03_cite.py), ceux
# que l'on ajoute, le rempart, sa porte et les ponts (age03_batir.py), l'armée et le repaire (age03_armee.py), les fermes et
# les maisons des zones (age03_zones.py). Âge IV (--age 4) : le bâtiment administratif, les fermes et les maisons
# (age04_ville.py), ceux que la ville ajoute, le moulin et le navire marchand (age04_batir.py), l'arsenal, le château,
# la bombarde et le fort des pillards (age04_armee.py). Âge V (--age 5) : l'hôtel de ville, la Bourse, la ferme royale, et les
# fermes, maisons et boutiques refaites (age05_ville.py) ; la fonderie, les manufactures, l'arsenal naval, l'intendance, la banque, les immeubles, le
# galion, le minerai et le charbon (age05_batir.py) ; la manufacture d'armes, la fonderie d'artillerie, la forteresse, le
# canon et le fort bastionné des pillards (age05_armee.py) ; les fabriques de la zone industrielle (age05_industrie.py). Âge VI (--age 6) : la Préfecture, la Halle
# aux grains, le Grand magasin (age06_monuments.py), et tout ce qui se refait rue par rue (age06_ville.py) ; la mine, le puits, la centrale, les usines,
# la gare, les transmissions, l'hôpital, l'école et le quartier ouvrier (age06_batir.py) ; le train, la voie, le camion et les pièces qui tournent (age06_machines.py) ;
# la manufacture d'armes, le fort moderne, le canon d'acier et le fort retranché des pillards (age06_armee.py) ; les bureaux, le commissariat, la caserne, la décharge et les voitures des équipes (age06_equipes.py). Mêmes pièces et mêmes matières que les autres modèles des âges. Chaque bâtiment sort aussi
# en charpente (« _OS ») : le même, sans ses peaux ni ses feuilles, montré pendant le chantier.
#
#   python outils/blender/ages/camp_jeu.py -- [--age 2 à 6] [--sortie DOSSIER]   (Blender comme module, ou blender -b -P …)
#   python outils/blender/ages/camp_jeu.py --images [--age 2 à 6] [--sortie DOSSIER]    (ensuite, avec Pillow, sans Blender)
#
# Sortie par défaut : modeles/age_01 à age_06 (versionnés : le jeu en a besoin). La seconde commande passe les
# images en JPEG, quatre fois plus légères, les range dans modeles/commun, une seule fois pour tous les âges, avec de
# quoi les compresser dans la mémoire de la carte graphique, et corrige les fichiers .gltf.

import glob
import math
import os
import re
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
AGE = int(sys.argv[sys.argv.index("--age") + 1]) if "--age" in sys.argv else 1
SORTIE = os.path.normpath(os.path.join(ICI, "..", "..", "..", "modeles", "age_%02d" % AGE))
if "--sortie" in sys.argv:
    SORTIE = os.path.abspath(sys.argv[sys.argv.index("--sortie") + 1])


COMMUN = os.path.normpath(os.path.join(SORTIE, "..", "commun"))
# Réglages d'importation : compressée pour la carte graphique (la couleur en haute qualité), avec ses images réduites.
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://modeles/commun/%s"

[params]

compress/mode=2
compress/high_quality=%s
compress/normal_map=%d
mipmaps/generate=true
roughness/mode=1
detect_3d/compress_to=0
"""


def images() -> None:
    from PIL import Image, ImageChops, ImageStat
    os.makedirs(COMMUN, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(SORTIE, "tex_*.png"))):
        nom = os.path.basename(f)[:-4] + ".jpg"
        but, im = os.path.join(COMMUN, nom), Image.open(f).convert("RGB")
        if os.path.exists(but):   # déjà là pour un autre âge : ce doit être la même
            petit = lambda i: i.convert("RGB").resize((64, 64), Image.BOX)   # le grain fin se perd en JPEG
            ecart = max(ImageStat.Stat(ImageChops.difference(petit(im), petit(Image.open(but)))).mean)
            if ecart > 6.0:
                raise SystemExit("%s existe déjà, et diffère (%.1f) : donner un autre nom à cette matière" % (nom, ecart))
        else:
            im.save(but, quality=88 if "_normal" in f else 84, optimize=True)
        regler(nom)
        os.remove(f)
    for f in glob.glob(os.path.join(SORTIE, "*.gltf")):
        t = open(f, encoding="utf-8").read()
        t = t.replace("image/png", "image/jpeg").replace(".png", ".jpg")
        t = re.sub(r'("uri"\s*:\s*")(tex_[^"/]+\.jpg")', r"\1../commun/\2", t)
        open(f, "w", encoding="utf-8").write(t)
    print("images communes : %.1f Mo" % (sum(os.path.getsize(f) for f in glob.glob(os.path.join(COMMUN, "*.jpg"))) / 1e6))


# Écrit les réglages d'importation d'une image neuve ; Godot y ajoute le reste.
def regler(nom: str) -> None:
    f = os.path.join(COMMUN, nom + ".import")
    if not os.path.exists(f):
        genre = nom[:-4].rsplit("_", 1)[-1]
        open(f, "w", encoding="utf-8").write(IMPORT % (nom, str(genre not in ("normal", "orm")).lower(), genre == "normal"))


if __name__ == "__main__" and "--images" in sys.argv:
    images()
    sys.exit(0)

for _d in (os.path.dirname(ICI), ICI):
    if _d not in sys.path:
        sys.path.insert(0, _d)

import bpy         # noqa: E402,F401
import commun      # noqa: E402
import textures    # noqa: E402
import matieres    # noqa: E402,F401
import age01       # noqa: E402
import age01_depart as depart  # noqa: E402
import age02       # noqa: E402
import age02_village as village  # noqa: E402
import age03_cite as cite  # noqa: E402
import age03_batir as neuf  # noqa: E402
import age03_armee as armee  # noqa: E402
import age03_zones as zones  # noqa: E402
import age04_ville as ville  # noqa: E402
import age05_ville as renaissance  # noqa: E402
import age06_monuments as progres  # noqa: E402
import age06_ville as vapeur  # noqa: E402
import age06_batir as essor  # noqa: E402
import age06_machines as machines  # noqa: E402
import age06_armee as acier  # noqa: E402
import age06_equipes as service  # noqa: E402
import age07_ville as moderne  # noqa: E402
import age07_monuments as exposition  # noqa: E402
import age05_batir as royaume  # noqa: E402
import age05_armee as poudre  # noqa: E402
import age05_industrie as industrie  # noqa: E402
import age04_batir as bourg  # noqa: E402
import age04_armee as siege  # noqa: E402
import age04_commerce as negoce  # noqa: E402
import colle  # noqa: E402
import pieces as p  # noqa: E402


def grande_tente(m, d, r):
    """La tente où dorment les 8 personnes, son feu (sans flammes : le jeu les anime), le mât du joueur."""
    p.sol(m, r, 8.6, 8.2, irreg=0.09)
    p.tente(m, r, 0.0, 2.6, 4.3, 6.6, d, "peau", 0, 13)
    p.foyer(m, r, 0.0, -4.3, 0.95, d, False)
    for (a, b) in (((-2.4, -5.2), (-1.6, -6.4)), ((2.4, -5.2), (1.6, -6.4)), ((-2.6, -3.4), (-2.0, -2.4))):
        p.tronc_assis(m, a, b, 0.2, d)
    m.barre((4.6, -4.0, 0), (4.6, -4.0, 4.1), 0.15, "bois_brut", 8 if d else 5, 0.1)
    for z in (1.1, 1.75, 2.4):
        m.cylindre((4.6, -4.0, z), 0.165, 0.2, "camp", 8 if d else 5)
    p.perche(m, (3.6, -4.0, 3.5), (5.6, -4.0, 3.5), 0.055, n=5 if d else 3)
    for s in (-1, 1):
        x0 = 4.6 + s * 0.68
        n_ = [(x0 - 0.3, 3.46), (x0 + 0.3, 3.46), (x0 + 0.26, 2.4), (x0, 2.1), (x0 - 0.26, 2.4)]
        m.face([(x, -4.02, z) for (x, z) in n_], "camp", (0, -1, 0))
        m.face([(x, -3.98, z) for (x, z) in n_], "camp", (0, 1, 0))
    p.crane(m, 4.6, -4.0, 4.3, 1.15, d)
    p.lances(m, r, 4.3, 0.2, d, 5)
    p.claie(m, r, -5.6, -2.6, 2.6, 1.8, 80, d)
    p.tas_bois(m, r, -4.9, 0.9, 1.3, True, 15)
    if d:
        p.peau_tendue(m, 6.4, -1.6, 1.3, 1.7, -60)
        for (x, y, c) in ((2.7, -1.4, "baie"), (3.3, -1.9, None), (-3.0, -1.2, None)):
            p.panier(m, x, y, 0.32, 0.36, c)
        for (x, y, q) in ((6.6, 3.9, 0.6), (5.9, 4.8, 0.4), (-6.5, 4.0, 0.7), (-7.2, 2.6, 0.35)):
            p.rocher(m, r, (x, y, q * 0.45), q)


def grande_tente_os(m, d, r):
    """La même en chantier : sans ses peaux, on voit ses treize perches jusqu'au sol."""
    grande_tente(m, d, r)
    for i in range(13):
        a = 360.0 * (i + 0.5) / 13
        (x0, y0), (x1, y1) = p.pol(0.0, 2.6, 4.2, a), p.pol(0.0, 2.6, 4.3 * 0.12, a)
        m.barre((x0, y0, 0.0), (x1, y1, 6.6 * 0.86), 0.07, "bois_brut", 6, 0.045)
    m.cylindre((0.0, 2.6, 6.6 * 0.86), 0.56, 0.16, "corde", 10)


def buisson(m, d, r, baies=True):
    for (x, y, q) in ((0.0, 0.0, 0.95), (0.75, 0.25, 0.68), (-0.6, 0.45, 0.72), (0.1, -0.7, 0.6)):
        m.boule((x, y, q * 0.72), q, "feuillage", 1, (1, 1, 0.88), 0.24, r)
        if baies:
            for _ in range(16):
                a, e = r.uniform(0, 6.28), r.uniform(0.05, 1.35)
                m.boule((x + q * math.cos(a) * math.cos(e), y + q * math.sin(a) * math.cos(e), q * 0.72 + q * 0.86 * math.sin(e)),
                        0.065, "baie", 0)


def buisson_vide(m, d, r):
    buisson(m, d, r, False)


def pierre(m, d, r):
    """Affleurement où l'on ramasse la pierre."""
    for (x, y, q, h) in ((0.0, 0.0, 1.05, 0.9), (1.0, 0.45, 0.62, 0.8), (-0.95, 0.35, 0.7, 0.75), (0.25, -0.95, 0.5, 0.7), (-0.7, -0.75, 0.36, 0.7)):
        p.rocher(m, r, (x, y, q * h * 0.38), q, "roche", (1.0, 0.9, h), True, 0.22)
    for _ in range(9):
        a, k = r.uniform(0, 6.28), r.uniform(1.3, 1.9)
        q = r.uniform(0.09, 0.2)
        p.rocher(m, r, (k * math.cos(a), k * math.sin(a), q * 0.4), q, "silex" if r.random() < 0.4 else "roche", detail=False)


def souche(m, d, r):
    m.barre((0, 0, -0.1), (0.02, 0.01, 0.42), 0.24, "bois_brut", 9, 0.2)
    m.cylindre((0.02, 0.01, 0.43), 0.19, 0.03, "bois_taille", 9)
    for a in (20, 140, 250):
        x, y = p.pol(0, 0, 0.42, a)
        m.barre((0, 0, 0.12), (x, y, -0.03), 0.09, "bois_brut", 5, 0.04)


# --- Bâtiments. Façade vers -Y ; le terrain (demi-côté) est dans bench/ages/age1.gd ---------------

def abri(m, d, r):
    """Abri familial (terrain de 6 m) : la hutte d'os et de peaux du référentiel, ramenée à quatre personnes."""
    t = p.TERRAIN
    p.TERRAIN = t and (t[0] / 0.7, t[1] / 0.7)
    age01.abri_prehistorique(m, d, r)
    p.TERRAIN = t
    for v in m.bm.verts:
        v.co *= 0.70
        v.co.z *= 1.12


def _toit_feuilles(m, r, R, z0, h, rangs=4, n=16):
    """Toit rond de feuilles en rangs qui se recouvrent, sur ses perches."""
    for i in range(10):
        a = 36 * i
        m.barre((*p.pol(0, 0, R * 0.96, a), z0 + 0.02), (*p.pol(0, 0, 0.16, a + 8), z0 + h + 0.25), 0.05, "bois_brut", 5, 0.03)
    for k in range(rangs):
        t0, t1 = k / rangs, min(1.0, (k + 1.35) / rangs)
        ond = [r.uniform(-0.035, 0.035) for _ in range(n)]
        def rang(t, plus):
            q = R * (1 - t) + 0.12
            return [(*p.pol(0, 0, q * (1 + ond[i]) + plus, 360 * (i + 0.5 * (k % 2)) / n), z0 + h * t + 0.05 + plus * 0.4 + 0.5 * ond[(i * 3) % n]) for i in range(n)]
        m.loft([rang(t0, 0.13), rang(t0, 0.03), rang(t1, 0.02)], "feuille_seche", False, k == rangs - 1)
        if k == 0:                                   # dessous du bord
            m.loft([[(x, y, z - 0.07) for (x, y, z) in rang(t0, 0.02)], [(x * 0.7, y * 0.7, z0 + h * 0.2) for (x, y, _z) in rang(t0, 0.0)]], "ombre", False, False)


def hutte(m, d, r):
    """Hutte ronde : poteaux, claies tressées, toit de feuilles. Huit personnes."""
    p.sol(m, r, 4.5, 4.4)
    n = 14
    for i in range(n):
        a = 14 + 332 * i / (n - 1)
        x, y = p.pol(0, 0, 2.78, a)
        m.barre((x, y, 0), (x, y, 1.72), 0.085, "bois_brut", 6, 0.07)
    m.loft([[(*p.pol(0, 0, R, 16 + 328 * i / 20), z) for i in range(21)] + [(*p.pol(0, 0, R - 0.14, 16 + 328 * i / 20), z) for i in range(20, -1, -1)]
            for (R, z) in ((2.72, 0.0), (2.76, 0.8), (2.70, 1.62))], "vannerie")
    for s in (-1, 1):
        m.barre((s * 0.78, -2.72, 0), (s * 0.70, -2.70, 1.75), 0.1, "bois_brut", 7, 0.08)
    m.barre((-0.95, -2.74, 1.66), (0.95, -2.74, 1.66), 0.085, "bois_brut", 6)
    m.face([(-0.72, -2.56, 0.02), (0.72, -2.56, 0.02), (0.66, -2.56, 1.6), (-0.66, -2.56, 1.6)], "ombre", (0, -1, 0))
    m.loft([[(-0.72, -2.66, 0.0), (-0.28, -2.80, 0.0), (-0.26, -2.76, 1.6), (-0.68, -2.62, 1.6)], [(-0.72, -2.60, 0.0), (-0.28, -2.74, 0.0), (-0.26, -2.70, 1.6), (-0.68, -2.56, 1.6)]], "peau")
    _toit_feuilles(m, r, 3.45, 1.55, 2.0)
    p.fanions(m, (-0.85, -2.95, 1.62), (0.85, -2.95, 1.62), 5, 0.34)
    p.tas_bois(m, r, 3.3, -1.9, 1.2, True, 60)
    p.tronc_assis(m, (-2.9, -3.0), (-1.7, -3.6), 0.16, d)
    p.panier(m, 1.35, -3.2, 0.3, 0.36, "baie")
    for (x, y, q) in ((-3.9, 0.9, 0.4), (3.7, 1.7, 0.5), (-3.2, 2.7, 0.3)):
        p.rocher(m, r, (x, y, q * 0.45), q)


def reserve(m, d, r):
    """Réserve de matériaux : abri ouvert, rondins empilés, pierres triées."""
    p.sol(m, r, 4.6, 4.4)
    p.auvent(m, r, 0.0, 1.9, 6.0, 2.7, 2.3, d, "feuille_seche")
    for (x, y, a, L) in ((-1.9, 1.7, 0, 2.4), (-2.1, -1.6, 4, 2.6)):
        for rang, nb in enumerate((5, 4, 3, 2)):
            for k in range(nb):
                yy = y + (k - (nb - 1) / 2) * 0.36
                zz = 0.18 + rang * 0.3
                j = r.uniform(-0.12, 0.12)
                m.barre((x - L / 2 + j, yy, zz), (x + L / 2 + j, yy + math.radians(a), zz), 0.17, "bois_brut", 7, 0.15)
    for s in (-1, 1):                                # piquets qui tiennent la pile
        for yy in (-2.7, -0.55):
            m.barre((-2.1 + s * 0.9, yy, 0), (-2.1 + s * 0.9, yy, 1.35), 0.06, "bois_brut", 5)
    for (cx, cy, nb) in ((1.7, 1.7, 13), (1.9, -1.7, 17)):
        for _ in range(nb):
            a, q = r.uniform(0, 360), r.uniform(0.0, 0.95)
            x, y = p.pol(cx, cy, q, a)
            p.rocher(m, r, (x, y, 0.16 + (0.95 - q) * 0.5), r.uniform(0.24, 0.38), "silex" if r.random() < 0.2 else "roche", (1.1, 0.95, 0.75), False)
    p.panier(m, 0.1, -2.8, 0.34, 0.42)
    p.panier(m, 0.7, -3.2, 0.3, 0.36)
    p.fanions(m, (-2.6, 0.38, 2.12), (2.6, 0.38, 2.12), 9, 0.3)


def enclos(m, d, r):
    """Enclos rudimentaire : clôture de branches, auge, herbe sèche. Les bêtes sont animées par le jeu."""
    p.sol(m, r, 5.7, 5.7, irreg=0.04)
    p.cloture(m, r, 5.2, 3)
    p.auge(m, -2.9, 2.7, 1.8, 40)
    p.meule(m, r, 3.3, 2.7, 0.75, 0.95)
    for (x, y, q) in ((-6.0, -1.4, 0.35), (5.9, 1.2, 0.45)):
        p.rocher(m, r, (x, y, q * 0.4), q)


def ferme(m, d, r):
    """Ferme d'élevage : clôture, grand abri pour les bêtes, deux auges, réserve d'herbe, peaux et paniers."""
    p.sol(m, r, 6.4, 6.3, irreg=0.05)
    p.cloture(m, r, 5.3, 3, 14, 26, 1.2)
    p.auvent(m, r, 0.0, 3.1, 6.6, 2.7, 2.2, d, "feuille_seche", 0, False)
    p.auge(m, -3.6, -0.6, 2.0, 75)
    p.auge(m, 3.7, -0.4, 2.0, 100)
    p.meule(m, r, -2.6, 3.0, 0.8, 1.15)
    p.meule(m, r, 4.0, -6.2, 0.7, 1.0)
    p.panier(m, -2.0, -6.3, 0.32, 0.4, "feuille_seche")
    p.panier(m, -2.7, -6.1, 0.28, 0.34)
    p.peau_tendue(m, -4.2, -4.4, 1.3, 1.6, -30)


def parcelles(m, d, r):
    """Parcelles agricoles : dix sillons buttés, bordure de branches et de pierres. Les plants viennent du jeu."""
    n = 26
    p.sol(m, r, 4.95, 4.95, z=0.04, n=40, irreg=0.02)
    for k in range(10):
        x = -4.05 + 0.9 * k
        secs = []
        for i in range(n + 1):
            y = -4.4 + 8.8 * i / n
            e = 0.0 if i in (0, n) else 1.0
            w, h = 0.33 * (0.6 + 0.4 * e) * r.uniform(0.9, 1.1), 0.04 + 0.17 * e * r.uniform(0.8, 1.2)
            j = r.uniform(-0.04, 0.04)
            secs.append([(x - w + j, y, 0.02), (x - w * 0.45 + j, y, h * 0.85), (x + w * 0.1 + j, y, h), (x + w * 0.55 + j, y, h * 0.8), (x + w + j, y, 0.02)])
        m.loft(secs, "terre_battue")
    for s in (-1, 1):
        for i in range(6):
            y0 = -4.6 + 1.55 * i
            p.perche(m, (s * 4.75, y0, 0.12), (s * 4.75 + r.uniform(-0.1, 0.1), y0 + 1.5, 0.13), 0.055, n=5)
        for y in (-4.7, 4.7):
            m.barre((s * 4.75, y, 0), (s * 4.75, y, 0.85), 0.055, "bois_brut", 5)
            m.cylindre((s * 4.75, y, 0.72), 0.07, 0.14, "camp", 6)
    for i in range(9):
        q = r.uniform(0.12, 0.24)
        p.rocher(m, r, (-4.2 + 1.05 * i, 4.85 + r.uniform(-0.1, 0.1), q * 0.4), q, detail=False)


def prairie(m, d, r):
    """Prairie d'élevage : haies de branches aux coins, auge ; l'herbe haute vient du jeu. On y entre de tous côtés."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            pts = [(sx * 6.7, sy * (6.7 - 1.35 * i)) for i in range(3, 0, -1)] + [(sx * 6.7, sy * 6.7)] + [(sx * (6.7 - 1.35 * i), sy * 6.7) for i in range(1, 4)]
            for (x, y) in pts:
                m.barre((x, y, -0.1), (x, y, r.uniform(0.95, 1.15)), 0.06, "bois_brut", 5, 0.045)
            for z in (0.4, 0.82):
                for (a, b) in zip(pts, pts[1:]):
                    p.perche(m, (*a, z + r.uniform(-0.05, 0.05)), (*b, z + r.uniform(-0.05, 0.05)), 0.04, n=5)
            m.cylindre((sx * 6.7, sy * 6.7, 0.95), 0.075, 0.16, "camp", 6)
    p.auge(m, 3.9, 3.7, 2.0, 25)


def grenier(m, d, r):
    """Grenier : grande corbeille tressée sur pilotis, toit de feuilles, échelle ; les rongeurs n'y montent pas."""
    p.sol(m, r, 4.4, 4.2)
    for i in range(7):
        x, y = p.pol(0, 0, 1.75, 360 * i / 7 + 25)
        p.rocher(m, r, (x, y, 0.12), 0.3, detail=False)
        m.barre((x, y, 0.1), (x * 0.97, y * 0.97, 1.05), 0.12, "bois_brut", 7, 0.1)
    for k in range(9):
        x = -1.92 + 0.48 * k
        L = math.sqrt(max(0.05, 2.1 ** 2 - x * x))
        m.barre((x, -L, 1.1), (x, L, 1.1), 0.09, "bois_brut", 6)
    m.revolution([(1.72, 1.18), (2.02, 1.75), (2.0, 2.35), (1.78, 2.62), (1.55, 2.62)], (0, 0, 0), "vannerie", 20)
    for z in (1.5, 2.05):
        for i in range(20):
            a, b = p.pol(0, 0, 2.05, 18 * i), p.pol(0, 0, 2.05, 18 * (i + 1))
            m.barre((*a, z), (*b, z), 0.04, "corde", 4)
    _toit_feuilles(m, r, 2.5, 2.5, 1.35, 3, 14)
    m.face([(-0.36, -2.045, 1.62), (0.36, -2.045, 1.62), (0.33, -2.04, 2.28), (-0.33, -2.04, 2.28)], "ombre", (0, -1, 0))
    for s in (-1, 1):                                # échelle
        p.perche(m, (s * 0.3, -3.25, 0), (s * 0.24, -2.1, 1.75), 0.05, n=5)
    for k in range(5):
        t = 0.14 + 0.18 * k
        m.barre((-0.32, -3.25 + 1.15 * t, 1.75 * t), (0.32, -3.25 + 1.15 * t, 1.75 * t), 0.035, "bois_taille", 4)
    for (x, y, q) in ((1.7, -2.6, 0.36), (2.3, -2.1, 0.3), (-1.9, -2.6, 0.34)):
        p.panier(m, x, y, q, 0.42, "feuille_seche")
    m.boule((-2.7, -1.6, 0.14), 0.45, "roche", 1, (1.2, 0.8, 0.45), 0.06, r)      # meule et sa molette
    m.boule((-2.65, -1.6, 0.38), 0.13, "roche", 0, (1.5, 1.0, 0.7))
    p.fanions(m, (-1.2, -2.5, 2.5), (1.2, -2.5, 2.5), 6, 0.3)


def piege(m, d, r):
    """Piège : fosse couverte de branches, collet de corde pendu à une perche pliée."""
    m.cylindre((0, 0, 0.03), 0.95, 0.05, "ombre", 14)
    for i in range(22):
        a, L = r.uniform(0, 180), r.uniform(0.75, 1.15)
        x, y = r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3)
        dx, dy = p.pol(0, 0, L, a)
        m.barre((x - dx, y - dy, 0.08 + 0.004 * i), (x + dx, y + dy, 0.08 + 0.004 * i), 0.028, "bois_brut", 4, 0.015)
    for i in range(30):
        x, y = p.pol(0, 0, r.uniform(0.1, 1.0), r.uniform(0, 360))
        t, s = r.uniform(0, 6.28), r.uniform(0.12, 0.2)
        m.face([(x + s * math.cos(t + k * 1.57), y + s * math.sin(t + k * 1.57), 0.19 + 0.03 * (k % 2)) for k in range(4)], "feuille_seche", (0, 0, 1))
    pts = [(1.25, 0.2, 0.0), (1.28, 0.17, 0.7), (1.05, 0.12, 1.25), (0.55, 0.05, 1.45), (0.15, 0.0, 1.3)]
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        m.barre(a, b, 0.05 - 0.008 * k, "bois_brut", 5, 0.043 - 0.008 * k)
    m.barre(pts[-1], (0.1, 0, 0.75), 0.015, "corde", 4)
    for i in range(10):
        a, b = 2 * math.pi * i / 10, 2 * math.pi * (i + 1) / 10
        m.barre((0.1 + 0.26 * math.cos(a), 0, 0.49 + 0.26 * math.sin(a)), (0.1 + 0.26 * math.cos(b), 0, 0.49 + 0.26 * math.sin(b)), 0.016, "corde", 4)
    m.face([(1.27, 0.15, 0.95), (1.27, -0.2, 0.85), (1.27, 0.15, 0.7)], "camp", (1, 0, 0))
    m.face([(1.25, 0.15, 0.95), (1.25, -0.2, 0.85), (1.25, 0.15, 0.7)], "camp", (-1, 0, 0))


def chantier(m, d, r):
    """Début d'un chantier de 10 m : le terrain nettoyé, les piquets, le bois et les peaux apportés."""
    p.sol(m, r, 4.7, 4.6, irreg=0.05)
    for k in range(8):
        x, y = p.sur_rectangle(4.2, 4.2, k / 8)
        m.barre((x, y, 0), (x, y, r.uniform(0.7, 1.0)), 0.06, "bois_brut", 5, 0.04)
        x1, y1 = p.sur_rectangle(4.2, 4.2, (k + 1) / 8)
        m.barre((x, y, 0.55), (x1, y1, 0.55), 0.014, "corde", 3)
    p.tas_bois(m, r, -1.4, -0.9, 2.2, True, 12)
    p.tas_bois(m, r, 1.5, 1.2, 1.8, True, -30)
    for k in range(3):
        m.barre((1.0, -1.9 + 0.42 * k, 0.2), (2.4, -1.7 + 0.42 * k, 0.2), 0.2, ("peau", "fourrure", "peau_claire")[k], 8)
    for i in range(7):
        x, y = p.pol(-1.7, 1.7, r.uniform(0, 0.6), r.uniform(0, 360))
        p.rocher(m, r, (x, y, 0.18), r.uniform(0.18, 0.3), detail=False)


def _plant(m, r, tige, tete, h, nb, epi):
    for i in range(nb):
        x, y = p.pol(0, 0, r.uniform(0.02, 0.17), 360 * i / nb + r.uniform(-20, 20))
        k = 1.9 + r.uniform(-0.2, 0.3)
        hh = h * r.uniform(0.85, 1.1)
        a = r.uniform(0, 6.28)
        dx, dy = 0.02 * math.cos(a), 0.02 * math.sin(a)
        haut = (x * k, y * k, hh)
        m.face([(x - dx, y - dy, 0), (x + dx, y + dy, 0), haut], tige, (0, 0, 1))
        if epi:
            m.barre((x * k, y * k, hh * 0.94), (x * k * 1.22, y * k * 1.22, hh * 1.13), 0.03, tete, 4, 0.012)
        else:
            m.face([(x * k * 0.6, y * k * 0.6, hh * 0.5), (x * k * 1.6 + dy * 3, y * k * 1.6 - dx * 3, hh * 0.72), (x * k * 2.0, y * k * 2.0, hh * 0.6)], tete, (0, 0, 1))


def pousse(m, d, r):
    """Jeune plant ; le jeu en pose des centaines et les fait grandir."""
    _plant(m, r, "feuillage_clair", "feuillage_clair", 0.62, 9, False)


def epi(m, d, r):
    """Le même, mûr."""
    _plant(m, r, "chaume", "chaume", 0.86, 9, True)


CHARPENTE = {"bois_brut", "bois_taille", "terre_battue", "roche", "os", "corde", "herbe"}
SIMPLES = [("GRANDE_TENTE", grande_tente), ("BUISSON_BAIES", buisson), ("BUISSON_VIDE", buisson_vide), ("PIERRE", pierre),
           ("SOUCHE", souche), ("PIEGE", piege), ("CHANTIER", chantier), ("POUSSE", pousse), ("EPI", epi),
           ("CHARRETTE", depart.charrette), ("CHARRETTE_CHARGE", depart.charge), ("CHARRETTE_ROUE", depart.roue)]
BATIMENTS = [("ABRI", abri), ("HUTTE", hutte), ("GARDE_MANGER", age01.sechage), ("RESERVE", reserve), ("ATELIER", age01.atelier_lithique),
             ("ENCLOS", enclos), ("FERME", ferme), ("PARCELLES", parcelles), ("PRAIRIE", prairie), ("GRENIER", grenier), ("CAMP_PECHE", age01.camp_peche)]


def garder(m, bon) -> None:
    """Ne garde que les faces des matières voulues."""
    import bmesh
    bmesh.ops.delete(m.bm, geom=[f for f in m.bm.faces if not bon(m.mats[f.material_index])], context="FACES")


if AGE == 2:
    SIMPLES = [("MAISON_COMMUNAUTAIRE", age02.maison_communautaire), ("CHAMP", age02.champ), ("PORTE", village.porte), ("BATEAU", village.bateau),
               ("CHARIOT", village.chariot), ("CHARGEMENT", village.chargement), ("ROUE", village.roue)]
    BATIMENTS = [("ENCLOS_ELEVAGE", age02.enclos_elevage), ("MAISON", village.maison), ("MAISON_BRIQUE", village.maison_brique), ("POINT_EAU", village.point_eau),
                 ("STOCKAGE", village.stockage), ("POTERIE", village.poterie), ("TISSAGE", village.tissage), ("METALLURGIE", village.metallurgie),
                 ("MENUISERIE", village.menuiserie), ("PALISSADE", village.palissade)]
if AGE == 3:
    SIMPLES = [("CENTRE_ADMINISTRATIF", cite.centre_administratif), ("PORTE", neuf.porte), ("PORTE_CLOSE", neuf.porte_close), ("PONT", neuf.pont),
               ("BELIER", armee.belier), ("BELIER_POUTRE", armee.belier_poutre), ("REPAIRE_MUR", armee.repaire_mur), ("REPAIRE_PORTE", armee.repaire_porte),
               ("REPAIRE_TOUR", armee.repaire_tour), ("REPAIRE_MAISON", armee.repaire_maison), ("REPAIRE_TENTE", armee.repaire_tente), ("REPAIRE_FEU", armee.repaire_feu)]
    BATIMENTS = [("GRENIER", cite.grenier), ("FORGE", cite.forge), ("MARCHE", neuf.marche), ("CIVIQUE", neuf.civique), ("TEMPLE", neuf.temple),
                 ("AQUEDUC", neuf.aqueduc), ("VILLAGE", neuf.village), ("REMPART", neuf.rempart),
                 ("CAMP_MILITAIRE", armee.camp_militaire), ("FERMETTE", zones.fermette), ("FERMETTE_B", zones.fermette_b),
                 ("LOGIS", zones.logis), ("LOGIS_B", zones.logis_b)]
    CHARPENTE = {"pierre_taille", "bois_taille", "sol", "terre_battue", "herbe"}
if AGE == 4:
    SIMPLES = [("BATIMENT_ADMINISTRATIF", ville.batiment_administratif), ("AILES", bourg.ailes), ("NAVIRE", bourg.navire), ("VOILURE", bourg.voilure),
               ("BOMBARDE", siege.bombarde), ("BOMBARDE_TUBE", siege.bombarde_tube), ("FORT_MUR", siege.fort_mur), ("FORT_PORTE", siege.fort_porte),
               ("FORT_TOUR", siege.fort_tour), ("FORT_DONJON", siege.fort_donjon),
               ("ETAL", negoce.etal), ("ETAL_B", negoce.etal_b), ("ETAL_C", negoce.etal_c), ("MAT_FOIRE", negoce.mat_foire)]
    BATIMENTS = [("FERMETTE", ville.fermette), ("FERMETTE_B", ville.fermette_b), ("LOGIS", ville.logis), ("LOGIS_B", ville.logis_b), ("MAISON", ville.maison),
                 ("LOGIS_ETAGE", ville.logis_etage), ("LOGIS_ETAGE_B", ville.logis_b_etage), ("MAISON_ETAGE", ville.maison_etage), ("DOMAINE", bourg.domaine),
                 ("ATELIER", bourg.atelier), ("GRANDE_HALLE", bourg.grande_halle), ("MOULIN", bourg.moulin), ("IMPRIMERIE", bourg.imprimerie),
                 ("CHANTIER_NAVAL", bourg.chantier_naval), ("UNIVERSITE", bourg.universite), ("ARSENAL", siege.arsenal), ("CHATEAU_FORT", siege.chateau_fort),
                 ("BOUTIQUE", negoce.drapier), ("BOUTIQUE_B", negoce.boulanger), ("BOUTIQUE_ETAGE", negoce.drapier_etage), ("BOUTIQUE_ETAGE_B", negoce.boulanger_etage)]
    CHARPENTE = {"pierre_taille", "moellons", "bois_sombre", "sol", "terre_battue", "herbe"}
if AGE == 5:
    SIMPLES = [("HOTEL_DE_VILLE", renaissance.hotel_de_ville), ("GALION", royaume.galion), ("GALION_VOILURE", royaume.galion_voilure),
               ("MINERAI", royaume.minerai), ("CHARBON", royaume.charbon), ("CANON", poudre.canon), ("CANON_TUBE", poudre.canon_tube), ("CANON_ROUE", poudre.canon_roue),
               ("FORT_MUR", poudre.fort_mur), ("FORT_PORTE", poudre.fort_porte), ("FORT_TOUR", poudre.fort_tour), ("FORT_DONJON", poudre.fort_donjon),
               ("CHARGE_BOIS", industrie.charge_bois), ("CHARGE_FER", industrie.charge_fer), ("CHARGE_CHARBON", industrie.charge_charbon)]
    BATIMENTS = [("FERME_ROYALE", renaissance.ferme_royale), ("BOURSE", renaissance.bourse), ("FERMETTE", renaissance.fermette), ("FERMETTE_B", renaissance.fermette_b),
                 ("LOGIS", renaissance.logis), ("LOGIS_B", renaissance.logis_b), ("LOGIS_ETAGE", renaissance.logis_etage), ("LOGIS_ETAGE_B", renaissance.logis_b_etage),
                 ("MAISON", renaissance.maison), ("MAISON_ETAGE", renaissance.maison_etage), ("BOUTIQUE", renaissance.drapier), ("BOUTIQUE_B", renaissance.apothicaire),
                 ("BOUTIQUE_ETAGE", renaissance.drapier_etage), ("BOUTIQUE_ETAGE_B", renaissance.apothicaire_etage),
                 ("FONDERIE", royaume.fonderie), ("MANUFACTURE", royaume.manufacture), ("MANUFACTURE_TISSUS", royaume.manufacture_tissus),
                 ("ARSENAL_NAVAL", royaume.arsenal_naval), ("INTENDANCE", royaume.intendance), ("BANQUE", royaume.banque),
                 ("MANUFACTURE_ARMES", poudre.manufacture_armes), ("FONDERIE_ARTILLERIE", poudre.fonderie_artillerie), ("FORTERESSE", poudre.forteresse),
                 ("LOGIS_IMMEUBLE", royaume.logis_immeuble), ("LOGIS_IMMEUBLE_B", royaume.logis_b_immeuble), ("MAISON_IMMEUBLE", royaume.maison_immeuble),
                 ("BOUTIQUE_IMMEUBLE", royaume.boutique_immeuble), ("BOUTIQUE_IMMEUBLE_B", royaume.boutique_b_immeuble),
                 ("FABRIQUE", industrie.fabrique), ("FABRIQUE_B", industrie.fabrique_b)]
    CHARPENTE = {"pierre_taille", "moellons", "bois_sombre", "bois_taille", "sol", "terre_battue", "herbe"}
if AGE == 6:
    SIMPLES = [("PREFECTURE", progres.prefecture)] + machines.MODELES + acier.MODELES + service.MODELES
    BATIMENTS = [("HALLE_AUX_GRAINS", progres.halle_aux_grains), ("GRAND_MAGASIN", progres.grand_magasin), ("FERMETTE", vapeur.fermette), ("FERMETTE_B", vapeur.fermette_b),
                 ("LOGIS", vapeur.logis), ("LOGIS_B", vapeur.logis_b), ("MAISON", vapeur.maison), ("BOUTIQUE", vapeur.boutique), ("BOUTIQUE_B", vapeur.boutique_b),
                 ("FABRIQUE", vapeur.fabrique), ("FABRIQUE_B", vapeur.fabrique_b), ("MINE", essor.mine), ("PUITS", essor.puits), ("CENTRALE", essor.centrale),
                 ("USINE_MECANIQUE", essor.usine_mecanique), ("USINE_SIDERURGIQUE", essor.usine_siderurgique), ("GARE", essor.gare),
                 ("TRANSMISSIONS", essor.transmissions), ("HOPITAL", essor.hopital), ("ECOLE", essor.ecole),
                 ("LOGIS_OUVRIER", essor.logis_ouvrier), ("LOGIS_OUVRIER_B", essor.logis_ouvrier_b),
                 ("MANUFACTURE_ARMES", acier.manufacture_armes), ("FORT", acier.fort)] + service.BATIMENTS + vapeur.ETAGES
    CHARPENTE = {"pierre_taille", "bois_taille", "bois_sombre", "fer_forge", "metal_sombre", "sol", "terre_battue", "herbe"}
if AGE == 7:
    SIMPLES = exposition.MONUMENTS[:1]
    BATIMENTS = exposition.MONUMENTS[1:] + moderne.VILLE
    CHARPENTE = {"beton", "beton_sombre", "metal_sombre", "sol", "terre_battue", "herbe"}
MODELES = [(nom, fab, False) for (nom, fab) in SIMPLES] + [(nom, fab, False) for (nom, fab) in BATIMENTS] + \
    [(nom + "_OS", fab, True) for (nom, fab) in BATIMENTS if nom not in ("ENCLOS", "PARCELLES", "PRAIRIE")]   # déjà tout en bois et en terre
COLLES = {nom for (nom, _fab) in BATIMENTS} | {"GRANDE_TENTE", "MAISON_COMMUNAUTAIRE", "CENTRE_ADMINISTRATIF", "BATIMENT_ADMINISTRATIF", "HOTEL_DE_VILLE", "PREFECTURE", "CENTRE_DE_CONTROLE", "CHAMP", "CHANTIER"}
if AGE == 1:                        # la grande tente se bâtit, comme les autres
    MODELES.append(("GRANDE_TENTE_OS", grande_tente_os, True))
if "--seulement" in sys.argv:       # pour essayer un modèle : --seulement HUTTE,GRENIER
    _v = sys.argv[sys.argv.index("--seulement") + 1].split(",")
    MODELES = [e for e in MODELES if e[0] in _v]


def main() -> None:
    commun.scene_vide()
    textures.N = 512
    textures.dossier_textures(SORTIE)
    col = commun.collection("AOS_export")
    for (nom, fab, os_) in MODELES:      # les niveaux de détail sont faits par Godot à l'import
        ident = "AGE%02d_%s" % (AGE, nom)
        m = p.MaillageAge(ident)
        p.TERRAIN = colle.terrain(AGE, nom.removesuffix("_OS")) if (nom.removesuffix("_OS") in COLLES) else None
        fab(m, True, p.alea(nom.removesuffix("_OS")))
        if p.TERRAIN:                   # la façade sur la route, les murs contre les voisins
            colle.coller(m, AGE, nom)
        if os_:                         # ce qui se monte d'abord : le sol, les bois, les pierres
            garder(m, lambda x: x in CHARPENTE)
        garder(m, lambda x: x != "flamme")   # les feux sont animés par le jeu
        ob = m.objet(col)
        commun.exporter([ob], os.path.join(SORTIE, ident), "gltf")
        print("%-28s %5d triangles" % (ident, commun.triangles(ob)))
        commun.nettoyer([ob])


main()
