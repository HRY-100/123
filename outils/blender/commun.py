# Outils communs des scripts d'assets de CITÉ pour Blender (4.2 et suivants, testé en 5.3).
#
# Conventions (les mêmes que bench/building_kit.gd, vues depuis Blender) :
#   - unités en mètres ; une case de la carte = 12 m ; un étage = 3 m ; travée de fenêtres = 3 m ;
#   - origine de chaque modèle au centre de son emprise, au niveau du sol ;
#   - façade principale (rue) vers -Y dans Blender, ce qui donne +Z dans Godot (export glTF Y vers
#     le haut) ; les véhicules ont l'avant vers -Y (+Z dans Godot), comme la voiture du kit ;
#   - les matériaux portent des noms fixes (« vitre », « peinture », « facade »…) : le jeu peut
#     les remplacer par ses propres matériaux et ombrages à l'import ;
#   - deux niveaux de détail par modèle : LOD0 (de près) et LOD1 (de loin, sans fenêtres en relief).

import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

CASE = 12.0          # largeur d'une case (city_data.gd, CELL)
ETAGE = 3.0          # hauteur d'un étage
TRAVEE = 3.0         # largeur d'une travée de fenêtres (building_kit.gd, BAY)
RETRAIT = 1.5        # recul du bâtiment par rapport au bord du lot (trottoir)

# --- Matériaux -------------------------------------------------------------------------------

# nom → (couleur RVB linéaire, rugosité, métal, émission)
MATERIAUX = {
    "facade":        ((0.78, 0.74, 0.66), 0.85, 0.0, None),
    "facade_claire": ((0.90, 0.88, 0.83), 0.85, 0.0, None),
    "facade_brique": ((0.55, 0.27, 0.20), 0.90, 0.0, None),
    "facade_bureau": ((0.60, 0.63, 0.66), 0.60, 0.1, None),
    "beton":         ((0.62, 0.62, 0.60), 0.90, 0.0, None),
    "beton_sombre":  ((0.35, 0.35, 0.35), 0.90, 0.0, None),
    "pierre":        ((0.80, 0.76, 0.68), 0.85, 0.0, None),
    "encadrement":   ((0.17, 0.18, 0.19), 0.50, 0.3, None),
    "menuiserie":    ((0.86, 0.86, 0.83), 0.45, 0.0, None),
    "volet":         ((0.20, 0.36, 0.38), 0.70, 0.0, None),
    "vitre":         ((0.08, 0.16, 0.21), 0.05, 0.6, None),
    "vitre_reflet":  ((0.20, 0.28, 0.34), 0.03, 0.8, None),
    "toit":          ((0.30, 0.30, 0.31), 0.90, 0.0, None),
    "pierre_taille": ((0.80, 0.75, 0.64), 0.80, 0.0, None),
    "vitre_fenetre": ((1.00, 1.00, 1.00), 0.08, 0.0, None),
    "panneau_solaire": ((0.05, 0.08, 0.18), 0.15, 0.3, None),
    "terre_cuite":   ((0.55, 0.25, 0.15), 0.85, 0.0, None),
    "fer_forge":     ((0.06, 0.06, 0.07), 0.50, 0.6, None),
    "tuile":         ((0.55, 0.23, 0.15), 0.80, 0.0, None),
    "ardoise":       ((0.22, 0.24, 0.28), 0.70, 0.0, None),
    "zinc":          ((0.45, 0.47, 0.50), 0.40, 0.6, None),
    "bois":          ((0.45, 0.30, 0.18), 0.70, 0.0, None),
    "metal":         ((0.60, 0.62, 0.64), 0.40, 0.8, None),
    "metal_sombre":  ((0.25, 0.26, 0.28), 0.50, 0.7, None),
    "chrome":        ((0.80, 0.80, 0.82), 0.12, 1.0, None),
    "bardage":       ((0.55, 0.58, 0.60), 0.55, 0.5, None),
    "bardage_rouge": ((0.55, 0.18, 0.14), 0.55, 0.4, None),
    "store":         ((0.75, 0.20, 0.18), 0.80, 0.0, None),
    "enseigne":      ((0.95, 0.85, 0.30), 0.40, 0.0, (0.95, 0.85, 0.30)),
    "herbe":         ((0.22, 0.42, 0.16), 0.95, 0.0, None),
    "feuillage":     ((0.18, 0.36, 0.14), 0.90, 0.0, None),
    "feuillage_fonce": ((0.10, 0.25, 0.12), 0.90, 0.0, None),
    "feuillage_clair": ((0.30, 0.48, 0.16), 0.90, 0.0, None),
    "ecorce":        ((0.28, 0.21, 0.15), 0.95, 0.0, None),
    "terre":         ((0.40, 0.30, 0.20), 0.95, 0.0, None),
    "eau":           ((0.10, 0.25, 0.32), 0.05, 0.0, None),
    "sol":           ((0.50, 0.50, 0.48), 0.90, 0.0, None),
    "piste":         ((0.65, 0.28, 0.22), 0.90, 0.0, None),
    "rouge":         ((0.75, 0.08, 0.06), 0.40, 0.1, None),
    "bleu":          ((0.08, 0.20, 0.55), 0.40, 0.1, None),
    "blanc":         ((0.92, 0.92, 0.90), 0.50, 0.0, None),
    "jaune":         ((0.95, 0.75, 0.10), 0.40, 0.1, None),
    "vert":          ((0.10, 0.45, 0.20), 0.50, 0.1, None),
    # Véhicules (noms repris de make_car_materials) : « peinture » est teintée par instance.
    "peinture":      ((0.70, 0.70, 0.72), 0.25, 0.5, None),
    "caoutchouc":    ((0.04, 0.04, 0.04), 0.90, 0.0, None),
    "jante":         ((0.70, 0.71, 0.73), 0.30, 0.9, None),
    "phare":         ((1.00, 0.97, 0.88), 0.10, 0.0, (1.0, 0.95, 0.85)),
    "feu_arriere":   ((0.70, 0.04, 0.03), 0.20, 0.0, (0.6, 0.02, 0.02)),
    "clignotant":    ((1.00, 0.45, 0.05), 0.20, 0.0, None),
    "gyrophare_bleu": ((0.10, 0.25, 1.00), 0.20, 0.0, (0.1, 0.25, 1.0)),
    "gyrophare_rouge": ((1.00, 0.08, 0.05), 0.20, 0.0, (1.0, 0.08, 0.05)),
    "plastique":     ((0.10, 0.10, 0.11), 0.70, 0.0, None),
    "plaque":        ((0.90, 0.90, 0.88), 0.40, 0.0, None),
    # Passants (teintés par instance dans le jeu : « haut », « bas »).
    "peau":          ((0.80, 0.62, 0.50), 0.60, 0.0, None),
    "haut":          ((0.20, 0.35, 0.70), 0.80, 0.0, None),
    "bas":           ((0.15, 0.15, 0.20), 0.80, 0.0, None),
    "chaussures":    ((0.08, 0.07, 0.07), 0.50, 0.0, None),
    "cheveux":       ((0.18, 0.12, 0.08), 0.70, 0.0, None),
    "sac":           ((0.30, 0.20, 0.12), 0.60, 0.0, None),
}

# Matériaux texturés : nom → (motif de textures.py, taille d'un pavé de texture en mètres, graine).
# La couleur du matériau est cuite dans l'image ; la carte de normales donne le relief fin.
TEXTURES = {
    "facade": ("enduit", 4.0, 11), "facade_claire": ("enduit", 4.0, 12), "facade_brique": ("brique", 2.0, 13),
    "facade_bureau": ("panneaux", 3.0, 14), "beton": ("beton", 3.0, 15), "beton_sombre": ("beton", 3.0, 16),
    "pierre": ("panneaux", 1.5, 17), "volet": ("bois", 1.0, 18), "toit": ("bitume", 4.0, 19),
    "tuile": ("tuile", 2.0, 20), "ardoise": ("ardoise", 2.0, 21), "bois": ("bois", 2.0, 22),
    "bardage": ("bardage", 2.0, 23), "bardage_rouge": ("bardage", 2.0, 24), "herbe": ("herbe", 4.0, 25),
    "terre": ("terre", 6.0, 26), "sol": ("paves", 4.0, 27), "piste": ("piste", 4.0, 28),
    "feuillage": ("feuillage", 2.0, 29), "feuillage_fonce": ("feuillage", 2.0, 30),
    "feuillage_clair": ("feuillage", 2.0, 31), "ecorce": ("bois", 1.0, 32), "metal": ("metal", 2.0, 33),
    "store": ("rayures", 2.0, 34), "pierre_taille": ("pierre_taille", 3.0, 35), "zinc": ("zinc", 2.0, 36),
    "panneau_solaire": ("solaire", 1.0, 37), "terre_cuite": ("tuile", 1.0, 38),
}

# Matériaux dont la teinte varie d'un bâtiment à l'autre (couleur de sommet, multipliée à la
# texture : glTF COLOR_0). Les autres restent blancs (sans effet).
VARIABLES = {"facade", "facade_claire", "facade_brique", "facade_bureau", "beton", "beton_sombre", "pierre",
             "pierre_taille", "tuile", "ardoise", "bardage", "bardage_rouge", "toit", "zinc", "volet", "bois"}


def _groupe_gltf():
    """Groupe « glTF Material Output » : l'exporteur y lit l'occlusion (glTF occlusionTexture)."""
    g = bpy.data.node_groups.get("glTF Material Output")
    if g is None:
        g = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
        g.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
    return g

AVEC_TEXTURES = True   # False : matériaux unis (aucune image), comme la première version


def materiau(nom: str) -> bpy.types.Material:
    """Matériau partagé, créé une seule fois par fichier."""
    m = bpy.data.materials.get(nom)
    if m is not None:
        return m
    couleur, rugosite, metal, emission = MATERIAUX[nom]
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    m.diffuse_color = (*couleur, 1.0)
    m.use_backface_culling = True   # glTF : doubleSided = false (faces arrière non dessinées)
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if bsdf is None:
        return m
    bsdf.inputs["Base Color"].default_value = (*couleur, 1.0)
    bsdf.inputs["Roughness"].default_value = rugosite
    bsdf.inputs["Metallic"].default_value = metal
    if emission is not None:
        cle = "Emission Color" if "Emission Color" in bsdf.inputs else "Emission"
        bsdf.inputs[cle].default_value = (*emission, 1.0)
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = 2.0
    couleur_sortie = None
    if AVEC_TEXTURES and nom == "vitre_fenetre":
        import textures
        tc = nt.nodes.new("ShaderNodeTexImage")
        tc.image = textures.image_interieurs()
        couleur_sortie = tc.outputs["Color"]
    elif AVEC_TEXTURES and nom in TEXTURES:
        import textures
        motif, _pave, graine = TEXTURES[nom]
        ic, inn, iorm = textures.images(nom, motif, couleur, graine, metal)
        tc = nt.nodes.new("ShaderNodeTexImage")
        tc.image = ic
        tc.location = (-600, 300)
        couleur_sortie = tc.outputs["Color"]
        # Occlusion (R), rugosité (V), métal (B) : une seule image, disposition glTF.
        to = nt.nodes.new("ShaderNodeTexImage")
        to.image = iorm
        to.location = (-900, 0)
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        sep.location = (-600, 0)
        nt.links.new(to.outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
        nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
        grp = nt.nodes.new("ShaderNodeGroup")
        grp.node_tree = _groupe_gltf()
        grp.location = (0, -400)
        nt.links.new(sep.outputs["Red"], grp.inputs["Occlusion"])
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = inn
        tn.location = (-600, -100)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.location = (-300, -100)
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if couleur_sortie is not None:
        if nom in VARIABLES:   # teinte propre à chaque bâtiment (couleur de sommet)
            ca = nt.nodes.new("ShaderNodeVertexColor")
            ca.layer_name = "Col"
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            nt.links.new(couleur_sortie, mix.inputs[6])
            nt.links.new(ca.outputs["Color"], mix.inputs[7])
            couleur_sortie = mix.outputs[2]
        nt.links.new(couleur_sortie, bsdf.inputs["Base Color"])
    return m


# --- Construction d'un maillage -------------------------------------------------------------

LISSES_TOUJOURS = {"feuillage", "feuillage_fonce", "feuillage_clair", "peau", "cheveux", "caoutchouc",
                   "haut", "bas", "chaussures"}
ANGLE_LISSE = math.radians(50.0)   # arêtes plus vives que cet angle : ombrage dur ; sinon lissé


class Maillage:
    """Accumule des pièces (boîtes, cylindres, prismes, lofts) dans un seul maillage à plusieurs
    matériaux. À la fin (objet()) : coordonnées de texture en mètres, ombrage lissé par angle."""

    def __init__(self, nom: str):
        self.nom = nom
        self.bm = bmesh.new()
        self.mats: list[str] = []
        self._oriente = self.bm.faces.layers.int.new("oriente")
        self._uv_fixe = self.bm.faces.layers.int.new("uv_fixe")
        self._uvl = self.bm.loops.layers.uv.new("UVMap")

    def _mi(self, mat: str) -> int:
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def _faces(self, verts, mat: str) -> None:
        mi = self._mi(mat)
        for f in {f for v in verts for f in v.link_faces}:
            f.material_index = mi
            f[self._oriente] = 1   # primitives de bmesh : normales déjà tournées vers l'extérieur

    def _orienter(self, faces) -> None:
        """Oriente une pièce isolée vers l'extérieur, AVANT toute fusion avec ses voisines (une
        fois les sommets soudés, le calcul global se tromperait sur les pièces accolées)."""
        faces = list(faces)
        bmesh.ops.recalc_face_normals(self.bm, faces=faces)
        for f in faces:
            f[self._oriente] = 1

    def face(self, points, mat: str, normale=None, uv=None):
        """Face isolée (polygone) ; « normale » : direction vers laquelle elle doit regarder ;
        uv : coordonnées de texture imposées, une par point (sinon projection en mètres)."""
        vs = [self.bm.verts.new(p) for p in points]
        f = self.bm.faces.new(vs)
        f.material_index = self._mi(mat)
        if uv is not None:
            for lp, (u_, v_) in zip(f.loops, uv):
                lp[self._uvl].uv = (u_, v_)
            f[self._uv_fixe] = 1
        if normale is not None:
            f.normal_update()
            if f.normal.dot(Vector(normale)) < 0:
                f.normal_flip()
            f[self._oriente] = 1
        return f

    def boite(self, centre, taille, mat: str, chanfrein: float = 0.0, rot_z: float = 0.0) -> None:
        """Boîte de « taille » (x, y, z) centrée en « centre » ; chanfrein en mètres (0 : aucun)."""
        sx, sy, sz = taille
        if sx <= 0 or sy <= 0 or sz <= 0:
            return
        mat_t = (Matrix.Translation(Vector(centre)) @ Matrix.Rotation(rot_z, 4, "Z")
                 @ Matrix.Diagonal((sx, sy, sz, 1.0)))
        verts = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mat_t)["verts"]
        self._faces(verts, mat)
        if chanfrein > 0.0:
            c = min(chanfrein, 0.45 * min(sx, sy, sz))
            aretes = list({e for v in verts for e in v.link_edges})
            res = bmesh.ops.bevel(self.bm, geom=aretes, offset=c, segments=1, profile=0.5, affect="EDGES")
            mi = self._mi(mat)
            for f in res["faces"]:
                f.material_index = mi
                f[self._oriente] = 1

    def boite_min_max(self, mini, maxi, mat: str, chanfrein: float = 0.0) -> None:
        c = [(a + b) * 0.5 for a, b in zip(mini, maxi)]
        t = [b - a for a, b in zip(mini, maxi)]
        self.boite(c, t, mat, chanfrein)

    def cylindre(self, centre, rayon: float, hauteur: float, mat: str, segments: int = 12,
                 rayon_haut: float | None = None, axe: str = "Z") -> None:
        """Cylindre (ou cône si rayon_haut est donné) centré en « centre », le long de l'axe donné."""
        rot = Matrix.Identity(4)
        if axe == "X":
            rot = Matrix.Rotation(math.pi * 0.5, 4, "Y")
        elif axe == "Y":
            rot = Matrix.Rotation(math.pi * 0.5, 4, "X")
        verts = bmesh.ops.create_cone(
            self.bm, cap_ends=True, cap_tris=False, segments=segments,
            radius1=rayon, radius2=rayon if rayon_haut is None else rayon_haut, depth=hauteur,
            matrix=Matrix.Translation(Vector(centre)) @ rot)["verts"]
        self._faces(verts, mat)

    def barre(self, a, b, rayon: float, mat: str, segments: int = 6, rayon_b: float | None = None) -> None:
        """Cylindre (ou tronc de cône) entre les points a et b."""
        va, vb = Vector(a), Vector(b)
        d = vb - va
        L = d.length
        if L < 1e-5:
            return
        rot = Vector((0.0, 0.0, 1.0)).rotation_difference(d.normalized()).to_matrix().to_4x4()
        verts = bmesh.ops.create_cone(
            self.bm, cap_ends=True, cap_tris=False, segments=segments, radius1=rayon,
            radius2=rayon if rayon_b is None else rayon_b, depth=L,
            matrix=Matrix.Translation((va + vb) * 0.5) @ rot)["verts"]
        self._faces(verts, mat)

    def sphere(self, centre, rayon: float, mat: str, segments: int = 8, anneaux: int = 6,
               echelle=(1.0, 1.0, 1.0)) -> None:
        m = Matrix.Translation(Vector(centre)) @ Matrix.Diagonal((*echelle, 1.0))
        verts = bmesh.ops.create_uvsphere(self.bm, u_segments=segments, v_segments=anneaux,
                                          radius=rayon, matrix=m)["verts"]
        self._faces(verts, mat)

    def boule(self, centre, rayon: float, mat: str, subdiv: int = 1, echelle=(1.0, 1.0, 1.0),
              bosses: float = 0.0, rng: random.Random | None = None) -> None:
        """Icosphère, éventuellement bosselée (feuillage, rochers) : bosses = écart relatif du rayon.
        subdiv 0 : 20 faces, 1 : 80 faces, 2 : 320 faces."""
        m = Matrix.Translation(Vector(centre)) @ Matrix.Diagonal((*echelle, 1.0))
        verts = bmesh.ops.create_icosphere(self.bm, subdivisions=subdiv + 1, radius=rayon, matrix=m)["verts"]
        if bosses > 0.0:
            r = rng or random.Random(7)
            c = Vector(centre)
            for v in verts:
                v.co = c + (v.co - c) * (1.0 + r.uniform(-bosses, bosses))
        self._faces(verts, mat)

    def loft(self, sections, mat, fermer_debut: bool = True, fermer_fin: bool = True) -> None:
        """Surface passant par des sections successives (listes de points 3D de même longueur,
        boucles fermées). « mat » : un nom, ou une fonction (i_section, j_point) → nom."""
        bm = self.bm
        anneaux = [[bm.verts.new(p) for p in sec] for sec in sections]
        n = len(sections[0])
        choix = mat if callable(mat) else (lambda _i, _j: mat)
        for i in range(len(anneaux) - 1):
            a, b = anneaux[i], anneaux[i + 1]
            for j in range(n):
                k = (j + 1) % n
                f = bm.faces.new((a[j], a[k], b[k], b[j]))
                f.material_index = self._mi(choix(i, j))
        for anneau, ok, i in ((anneaux[0], fermer_debut, 0), (anneaux[-1], fermer_fin, len(anneaux) - 2)):
            if ok:
                f = bm.faces.new(anneau)
                f.material_index = self._mi(choix(i, -1))
        self._orienter({f for a in anneaux for v in a for f in v.link_faces})

    def revolution(self, profil, centre, mat: str, segments: int = 16, axe: str = "Z",
                   fermer: bool = True) -> None:
        """Solide de révolution : profil = liste de (rayon, hauteur) le long de l'axe, de bas en haut."""
        c = Vector(centre)
        secs = []
        for (r, h) in profil:
            sec = []
            for s in range(segments):
                a = 2 * math.pi * s / segments
                ca, sa = math.cos(a) * max(r, 1e-4), math.sin(a) * max(r, 1e-4)
                if axe == "Z":
                    p = (ca, sa, h)
                elif axe == "X":
                    p = (h, ca, sa)
                else:
                    p = (ca, h, sa)
                sec.append(c + Vector(p))
            secs.append(sec)
        self.loft(secs, mat, fermer, fermer)

    def prisme_x(self, profil, x0: float, x1: float, mat: str) -> None:
        """Profil (liste de points (y, z), sens quelconque) extrudé le long de X, de x0 à x1."""
        if len(profil) < 3:
            return
        bm = self.bm
        a = [bm.verts.new((x0, y, z)) for (y, z) in profil]
        b = [bm.verts.new((x1, y, z)) for (y, z) in profil]
        n = len(profil)
        nouvelles = [bm.faces.new(a[::-1]), bm.faces.new(b)]
        for i in range(n):
            j = (i + 1) % n
            nouvelles.append(bm.faces.new((a[i], a[j], b[j], b[i])))
        mi = self._mi(mat)
        for f in nouvelles:
            f.material_index = mi
        self._orienter(nouvelles)

    def prisme_y(self, profil, y0: float, y1: float, mat: str) -> None:
        """Profil (liste de points (x, z)) extrudé le long de Y, de y0 à y1."""
        if len(profil) < 3:
            return
        bm = self.bm
        a = [bm.verts.new((x, y0, z)) for (x, z) in profil]
        b = [bm.verts.new((x, y1, z)) for (x, z) in profil]
        n = len(profil)
        nouvelles = [bm.faces.new(a), bm.faces.new(b[::-1])]
        for i in range(n):
            j = (i + 1) % n
            nouvelles.append(bm.faces.new((a[j], a[i], b[i], b[j])))
        mi = self._mi(mat)
        for f in nouvelles:
            f.material_index = mi
        self._orienter(nouvelles)

    def plan(self, centre, taille_xy, mat: str) -> None:
        """Rectangle horizontal (sol, pelouse, plan d'eau), face vers le haut."""
        cx, cy, cz = centre
        sx, sy = taille_xy[0] * 0.5, taille_xy[1] * 0.5
        self.face([(cx - sx, cy - sy, cz), (cx + sx, cy - sy, cz), (cx + sx, cy + sy, cz),
                   (cx - sx, cy + sy, cz)], mat, (0, 0, 1))

    def _uv(self) -> None:
        """Coordonnées de texture en mètres, par face : projection sur le plan de la face, axe U
        horizontal, axe V vers le haut le long de la pente (briques et tuiles bien orientées)."""
        uvl = self.bm.loops.layers.uv.verify()
        haut = Vector((0.0, 0.0, 1.0))
        for f in self.bm.faces:
            if f[self._uv_fixe]:
                continue
            nom = self.mats[f.material_index] if f.material_index < len(self.mats) else ""
            pave = TEXTURES[nom][1] if nom in TEXTURES else 2.0
            if AVEC_TEXTURES and nom in TEXTURES:
                import textures
                pave = textures.pave(nom, pave)
            n = f.normal
            if abs(n.z) > 0.985:
                u_ax, v_ax = Vector((1.0, 0.0, 0.0)), Vector((0.0, 1.0, 0.0))
            else:
                u_ax = haut.cross(n).normalized()
                v_ax = n.cross(u_ax).normalized()
            for lp in f.loops:
                co = lp.vert.co
                lp[uvl].uv = (co.dot(u_ax) / pave, co.dot(v_ax) / pave)

    def _lisser_organique(self, me) -> None:
        """Feuillage, peau et cheveux : toujours lissés, quel que soit l'angle (formes bosselées)."""
        doux = {i for i, n in enumerate(self.mats) if n in LISSES_TOUJOURS}
        attr = me.attributes.get("sharp_edge")
        if not doux or attr is None:
            return
        index = {e.key: e.index for e in me.edges}
        compte, doux_compte = {}, {}
        for p in me.polygons:
            for k in p.edge_keys:
                i = index[k]
                compte[i] = compte.get(i, 0) + 1
                if p.material_index in doux:
                    doux_compte[i] = doux_compte.get(i, 0) + 1
        for i, n in doux_compte.items():
            if n == compte[i]:
                attr.data[i].value = False

    def _teintes(self, me) -> None:
        """Couleur de sommet « Col » : une teinte par matériau variable, propre à ce modèle (la
        même pour son LOD1), pour qu'une rue ne soit pas faite de clones ; blanc ailleurs."""
        import zlib
        rng = random.Random(zlib.crc32(self.nom.replace("_lod1", "").encode()))
        teinte = {}
        for i, n in enumerate(self.mats):
            if n in VARIABLES:
                v = rng.uniform(0.84, 1.0)
                teinte[i] = (min(1.0, v * rng.uniform(0.97, 1.03)), v, min(1.0, v * rng.uniform(0.95, 1.02)), 1.0)
        attr = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        blanc = (1.0, 1.0, 1.0, 1.0)
        valeurs = []
        for p in me.polygons:
            c = teinte.get(p.material_index, blanc)
            valeurs.extend(c * p.loop_total)
        attr.data.foreach_set("color", valeurs)

    def objet(self, collection: bpy.types.Collection) -> bpy.types.Object:
        """Maillage final : normales recalculées, UV, ombrage lissé par angle, objet ajouté."""
        libres = [f for f in self.bm.faces if not f[self._oriente]]
        if libres:
            bmesh.ops.recalc_face_normals(self.bm, faces=libres)
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0005)
        self.bm.normal_update()
        self._uv()
        me = bpy.data.meshes.new(self.nom)
        self.bm.to_mesh(me)
        self.bm.free()
        for nom in self.mats:
            me.materials.append(materiau(nom))
        me.shade_smooth()
        me.set_sharp_from_angle(angle=ANGLE_LISSE)
        self._lisser_organique(me)
        self._teintes(me)
        ob = bpy.data.objects.new(self.nom, me)
        collection.objects.link(ob)
        return ob


def triangles(ob: bpy.types.Object) -> int:
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


# --- Pièces d'architecture ------------------------------------------------------------------

def cotes(cx: float, cy: float, w: float, d: float):
    """Les 4 côtés d'un volume : (milieu x, milieu y, longueur, axe le long, normale x, normale y)."""
    return [
        (cx, cy - d * 0.5, w, "X", 0.0, -1.0),   # façade (rue)
        (cx, cy + d * 0.5, w, "X", 0.0, 1.0),    # arrière
        (cx - w * 0.5, cy, d, "Y", -1.0, 0.0),
        (cx + w * 0.5, cy, d, "Y", 1.0, 0.0),
    ]


def _P(cote, t: float, z: float, s: float):
    """Point d'un côté : t le long du côté (0 au milieu), z la hauteur, s la saillie vers l'extérieur."""
    mx, my, _l, axe, nx, ny = cote
    if axe == "X":
        return (mx + t, my + ny * s, z)
    return (mx + nx * s, my + t, z)


def _N(cote):
    return (cote[4], cote[5], 0.0)


def _U(cote):
    return (1.0, 0.0, 0.0) if cote[3] == "X" else (0.0, 1.0, 0.0)


def _piece_sur_cote(m: Maillage, cote, t: float, z: float, larg: float, haut: float, saillie: float,
                    epais: float, mat: str) -> None:
    """Pièce plate posée sur un côté : t = position le long du côté (0 au milieu)."""
    mx, my, _l, axe, nx, ny = cote
    off = saillie - epais * 0.5
    if axe == "X":
        m.boite((mx + t, my + ny * off, z), (larg, epais, haut), mat)
    else:
        m.boite((mx + nx * off, my + t, z), (epais, larg, haut), mat)


def uv_piece(k: int):
    """Coordonnées de texture d'une des 16 pièces de l'atlas des intérieurs (textures.CASES = 4)."""
    i, j = divmod(k % 16, 4)
    u0, v0, e = j / 4.0, i / 4.0, 0.25
    return [(u0 + 0.004, v0 + 0.004), (u0 + e - 0.004, v0 + 0.004), (u0 + e - 0.004, v0 + e - 0.004),
            (u0 + 0.004, v0 + e - 0.004)]


def vitre_sur_cote(m: Maillage, cote, t: float, zc: float, larg: float, haut: float, s: float,
                   mat: str = "vitre", piece: int | None = None) -> None:
    """Vitre (une seule face, tournée vers l'extérieur). mat « vitre_fenetre » et piece (0 à 15) :
    une pièce intérieure de l'atlas est visible derrière le verre."""
    a, b = larg * 0.5, haut * 0.5
    uv = uv_piece(piece) if (mat == "vitre_fenetre" and piece is not None) else None
    m.face([_P(cote, t - a, zc - b, s), _P(cote, t + a, zc - b, s), _P(cote, t + a, zc + b, s),
            _P(cote, t - a, zc + b, s)], mat, _N(cote), uv)


def cadre(m: Maillage, cote, t: float, zc: float, larg: float, haut: float, bord: float, s0: float,
          s1: float, mat: str) -> None:
    """Encadrement creux autour d'une ouverture larg × haut : bord de « bord », du plan s0 au plan s1.
    Douze faces seulement (face avant, côtés extérieurs, tableaux intérieurs)."""
    u = Vector(_U(cote))
    zv = Vector((0.0, 0.0, 1.0))
    a, b = larg * 0.5, haut * 0.5
    ri = [(t - a, zc - b), (t + a, zc - b), (t + a, zc + b), (t - a, zc + b)]
    ro = [(t - a - bord, zc - b - bord), (t + a + bord, zc - b - bord), (t + a + bord, zc + b + bord),
          (t - a - bord, zc + b + bord)]
    dehors = [-zv, u, zv, -u]
    for k in range(4):
        j = (k + 1) % 4
        m.face([_P(cote, *ro[k], s1), _P(cote, *ro[j], s1), _P(cote, *ri[j], s1), _P(cote, *ri[k], s1)],
               mat, _N(cote))
        m.face([_P(cote, *ro[k], s0), _P(cote, *ro[j], s0), _P(cote, *ro[j], s1), _P(cote, *ro[k], s1)],
               mat, dehors[k])
        m.face([_P(cote, *ri[k], s0), _P(cote, *ri[j], s0), _P(cote, *ri[j], s1), _P(cote, *ri[k], s1)],
               mat, -dehors[k])


def _intervalles_libres(z0: float, z1: float, trous):
    """[z0, z1] privé des intervalles « trous » (triés, disjoints)."""
    out, z = [], z0
    for (a, b) in trous:
        if a > z + 1e-4:
            out.append((z, a))
        z = max(z, b)
    if z1 > z + 1e-4:
        out.append((z, z1))
    return out


def fenetres(m: Maillage, cx, cy, w, d, z0: float, etages: int, style: str = "classique",
             h_etage: float = ETAGE, cotes_pris=(0, 1, 2, 3), mat_vitre="vitre",
             mat_cadre="encadrement", rdc_saute: bool = False, mat_mur: str | None = None,
             volets: bool = False, rng: random.Random | None = None) -> None:
    """Fenêtres sur les côtés d'un volume rectangulaire.

    style « classique » : une fenêtre par travée et par étage (vitre, menuiserie à meneau, appui) ;
      avec mat_mur, le mur reçoit un parement de 0,20 m (trumeaux et allèges) : les fenêtres sont
      en retrait, avec soubassement et corniche ; sans mat_mur, chaque fenêtre a un encadrement
      saillant en pierre. volets : persiennes ouvertes de part et d'autre.
    « bandeau » : un ruban vitré continu par étage, montants tous les 1,5 m ;
    « rideau » : mur-rideau (vitrages de reflets variés, montants à chaque travée, nez de dalle).
    """
    r = rng or random.Random(int(w * 100 + d * 10 + z0 * 7 + etages))
    tous = cotes(cx, cy, w, d)
    E = 0.20 if (mat_mur and style == "classique") else 0.0
    for k in cotes_pris:
        cote = tous[k]
        L = cote[2]
        n = max(1, int(L // TRAVEE))
        pas = L / n
        if style == "rideau":
            hz = etages * h_etage
            for e in range(etages):
                for i in range(n):
                    t = -L * 0.5 + (i + 0.5) * pas
                    vitre_sur_cote(m, cote, t, z0 + (e + 0.5) * h_etage, pas, h_etage, 0.03,
                                   r.choice(("vitre", "vitre", "vitre_reflet")))
            for i in range(n + 1):
                _piece_sur_cote(m, cote, -L * 0.5 + i * pas, z0 + hz * 0.5, 0.12, hz, 0.10, 0.12, mat_cadre)
            for e in range(1, etages + 1):
                _piece_sur_cote(m, cote, 0.0, z0 + e * h_etage, L, 0.25, 0.08, 0.10, mat_cadre)
            continue
        if style == "bandeau":
            for e in range(etages):
                if rdc_saute and e == 0:
                    continue
                ze = z0 + e * h_etage
                vitre_sur_cote(m, cote, 0.0, ze + 1.55, L - 0.6, 1.5, 0.02, mat_vitre)
                nm = max(1, int((L - 0.6) // 1.5))
                for i in range(nm + 1):
                    _piece_sur_cote(m, cote, -(L - 0.6) * 0.5 + i * (L - 0.6) / nm, ze + 1.55, 0.06, 1.5,
                                    0.07, 0.06, mat_cadre)
                _piece_sur_cote(m, cote, 0.0, ze + 0.75, L - 0.4, 0.08, 0.10, 0.12, mat_cadre)
                _piece_sur_cote(m, cote, 0.0, ze + 2.33, L - 0.4, 0.06, 0.06, 0.08, mat_cadre)
            continue
        # Classique.
        lw, hw, allege = pas * 0.5625, 1.875, 0.65
        e_fen = [e for e in range(etages) if not (rdc_saute and e == 0)]
        if E > 0.0 and e_fen:
            ext = E if cote[3] == "X" else 0.0
            zs0 = z0 + e_fen[0] * h_etage
            zs1 = z0 + etages * h_etage
            # Trumeaux (pleine hauteur) entre les fenêtres, prolongés jusqu'aux angles.
            for i in range(n + 1):
                ti = -L * 0.5 + i * pas
                a = -L * 0.5 - ext if i == 0 else ti - (pas - lw) * 0.5
                b = L * 0.5 + ext if i == n else ti + (pas - lw) * 0.5
                # 1 cm en retrait des bandeaux : aucune face commune (sinon scintillement).
                _piece_sur_cote(m, cote, (a + b) * 0.5, (zs0 + zs1) * 0.5, b - a, zs1 - zs0, E - 0.01, E - 0.01,
                                mat_mur)
            # Allèges et linteaux : tout ce qui n'est pas fenêtre, sur toute la longueur.
            trous = [(z0 + e * h_etage + allege, z0 + e * h_etage + allege + hw) for e in e_fen]
            for (a, b) in _intervalles_libres(zs0, zs1, trous):
                _piece_sur_cote(m, cote, 0.0, (a + b) * 0.5, L + 2 * ext, b - a, E, E, mat_mur)
            # Pièces saillantes : la façade et l'arrière couvrent les angles, les côtés s'arrêtent
            # contre elles (aucun recouvrement).
            def lg(S):
                return L + 2 * S if cote[3] == "X" else L
            if zs0 < 0.5:   # soubassement
                _piece_sur_cote(m, cote, 0.0, 0.3, lg(E + 0.05), 0.6, E + 0.05, E + 0.05, "beton_sombre")
            # Corniche et bandeaux d'étage.
            _piece_sur_cote(m, cote, 0.0, zs1 - 0.15, lg(E + 0.12), 0.3, E + 0.12, E + 0.12, "pierre")
            for e in e_fen[1:]:
                _piece_sur_cote(m, cote, 0.0, z0 + e * h_etage + 0.1, lg(E + 0.04), 0.12, E + 0.04, 0.1, "pierre")
        meneau = etages <= 8
        vf = "vitre_fenetre" if mat_vitre == "vitre" else mat_vitre
        if E > 0.0 and e_fen and z0 + e_fen[0] * h_etage < 0.5 and k in (0, 1):   # soupiraux grillagés dans le soubassement
            for i in range(0, n, 2):
                t = -L * 0.5 + (i + 0.5) * pas
                _piece_sur_cote(m, cote, t, 0.3, 0.6, 0.25, E + 0.07, 0.03, "fer_forge")
        for e in e_fen:
            ze = z0 + e * h_etage
            zc = ze + allege + hw * 0.5
            for i in range(n):
                t = -L * 0.5 + (i + 0.5) * pas
                vitre_sur_cote(m, cote, t, zc, lw - 0.1, hw - 0.1, 0.02, vf, r.randrange(16))
                if e > 0 and r.random() < 0.08:          # climatiseur sous la fenêtre
                    _piece_sur_cote(m, cote, t + lw * 0.2, ze + 0.3, 0.8, 0.5, E + 0.35, 0.3, "metal")
                    _piece_sur_cote(m, cote, t + lw * 0.2 + 0.12, ze + 0.3, 0.36, 0.36, E + 0.36, 0.01,
                                    "metal_sombre")
                elif e > 0 and r.random() < 0.04:        # parabole
                    p = _P(cote, t + lw * 0.5 + 0.35, ze + 2.2, E + 0.25)
                    nx, ny, _ = _N(cote)
                    m.barre(_P(cote, t + lw * 0.5 + 0.35, ze + 2.2, E), p, 0.02, "metal_sombre", 4)
                    m.barre((p[0] - nx * 0.05, p[1] - ny * 0.05, p[2]), (p[0] + nx * 0.08, p[1] + ny * 0.08, p[2] + 0.04),
                            0.3, "blanc", 12, 0.25)
                cadre(m, cote, t, zc, lw - 0.12, hw - 0.12, 0.06, 0.0, 0.07, "menuiserie")
                if meneau:
                    _piece_sur_cote(m, cote, t, zc, 0.06, hw - 0.1, 0.06, 0.04, "menuiserie")
                    _piece_sur_cote(m, cote, t, zc + hw * 0.18, lw - 0.1, 0.05, 0.06, 0.04, "menuiserie")
                if E == 0.0:
                    cadre(m, cote, t, zc, lw, hw, 0.14, 0.0, 0.10, "pierre")
                _piece_sur_cote(m, cote, t, ze + allege - 0.04, lw + 0.24, 0.08, E + 0.12, E + 0.12, "pierre")
                if volets:   # assez étroits pour ne pas chevaucher ceux de la fenêtre voisine
                    lv = min(lw * 0.5, (pas - lw) * 0.5 - 0.06)
                    for sg in (-1, 1):
                        _piece_sur_cote(m, cote, t + sg * (lw * 0.5 + lv * 0.5 + 0.03), zc, lv, hw, E + 0.05,
                                        0.04, "volet")


def acrotere(m: Maillage, cx, cy, w, d, z: float, h: float = 0.6, e: float = 0.25, mat="beton") -> None:
    """Rebord de toit plat (4 murets) et sa couvertine en zinc."""
    for (x, y, sx, sy) in ((cx, cy - d * 0.5 + e * 0.5, w, e), (cx, cy + d * 0.5 - e * 0.5, w, e),
                           (cx - w * 0.5 + e * 0.5, cy, e, d - 2 * e), (cx + w * 0.5 - e * 0.5, cy, e, d - 2 * e)):
        m.boite((x, y, z + h * 0.5), (sx, sy, h), mat)
    m.boite((cx, cy - d * 0.5 + e * 0.5, z + h + 0.03), (w + 0.06, e + 0.06, 0.06), "zinc")
    m.boite((cx, cy + d * 0.5 - e * 0.5, z + h + 0.03), (w + 0.06, e + 0.06, 0.06), "zinc")
    m.boite((cx - w * 0.5 + e * 0.5, cy, z + h + 0.03), (e + 0.06, d - 2 * e - 0.06, 0.06), "zinc")
    m.boite((cx + w * 0.5 - e * 0.5, cy, z + h + 0.03), (e + 0.06, d - 2 * e - 0.06, 0.06), "zinc")


def toit_plat(m: Maillage, cx, cy, w, d, z: float, rng: random.Random, equipements: bool = True) -> None:
    m.boite((cx, cy, z + 0.1), (w - 0.1, d - 0.1, 0.2), "toit")
    acrotere(m, cx, cy, w, d, z)
    if not equipements:
        return
    for _ in range(rng.randint(1, max(1, int(w * d // 80)))):
        bx = cx + rng.uniform(-w * 0.3, w * 0.3)
        by = cy + rng.uniform(-d * 0.3, d * 0.3)
        lx, ly = rng.uniform(1.2, 2.4), rng.uniform(1.0, 1.8)
        m.boite((bx, by, z + 0.8), (lx, ly, 1.2), "metal", 0.05)                       # climatiseur
        m.cylindre((bx, by, z + 1.42), min(lx, ly) * 0.35, 0.06, "metal_sombre", 12)   # ventilateur
    for _ in range(rng.randint(1, 3)):                                                # ventilations
        m.cylindre((cx + rng.uniform(-w * 0.4, w * 0.4), cy + rng.uniform(-d * 0.4, d * 0.4), z + 0.6),
                   0.12, 0.8, "zinc", 8)
    for sg in (-1, 1):   # descentes d'eau pluviale aux angles de la façade
        m.barre((cx + sg * (w * 0.5 - 0.35), cy - d * 0.5 - 0.27, z + 0.2), (cx + sg * (w * 0.5 - 0.35), cy - d * 0.5 - 0.27, 0.0),
                0.05, "zinc", 6)
    if rng.random() < 0.35 and w * d > 40:   # champ de panneaux solaires inclinés
        nr = max(1, int(d * 0.35 // 2.2))
        for k in range(nr):
            y0 = cy - d * 0.3 + k * 2.2
            m.prisme_x([(y0, z + 0.5), (y0 + 1.6, z + 0.5), (y0 + 1.6, z + 0.55), (y0, z + 1.35)],
                       cx - w * 0.35, cx - w * 0.05, "panneau_solaire")
    if rng.random() < 0.5:   # antenne
        ax, ay = cx - w * 0.3, cy + d * 0.3
        m.barre((ax, ay, z), (ax, ay, z + 3.0), 0.03, "metal", 5)
        for k in range(3):
            m.barre((ax - 0.5 + k * 0.1, ay, z + 2.2 + k * 0.3), (ax + 0.5 - k * 0.1, ay, z + 2.2 + k * 0.3), 0.012,
                    "metal", 4)
    if w * d > 60:
        m.boite((cx + w * 0.25, cy + d * 0.2, z + 1.4), (2.2, 2.2, 2.4), "beton")   # cage d'escalier
        m.boite((cx + w * 0.25 - 1.12, cy + d * 0.2, z + 1.2), (0.04, 0.9, 2.0), "metal_sombre")


def toit_deux_pans(m: Maillage, cx, cy, w, d, z: float, h: float, mat: str = "tuile",
                   debord: float = 0.4, long_x: bool = True, mat_pignon: str | None = None,
                   lucarnes: int = 0, solaire: bool = False) -> None:
    """Toit à deux pans : faîtage le long de X (long_x) ou de Y. Pans épais avec débord, pignons
    dans la matière du mur, faîtière et, pour la tuile et l'ardoise, gouttières et descentes."""
    A = w * 0.5 if long_x else d * 0.5   # demi-longueur le long du faîtage
    B = d * 0.5 if long_x else w * 0.5   # demi-largeur en travers

    def pt(a, b, zz):
        return (cx + a, cy + b, zz) if long_x else (cx + b, cy + a, zz)

    pente = h / max(B, 0.01)
    ep = 0.14
    be = B + debord
    ze = z - debord * pente
    for sg in (-1, 1):
        sec = [(sg * be, ze), (0.0, z + h), (0.0, z + h + ep), (sg * be, ze + ep)]
        m.loft([[pt(a, b, zz) for (b, zz) in sec] for a in (-A - debord, A + debord)], mat)
    pignon = mat_pignon or "facade"
    tri = [(-B, z), (B, z), (0.0, z + h)]
    m.loft([[pt(a, b, zz) for (b, zz) in tri] for a in (-A, A)], pignon)
    m.barre(pt(-A - debord, 0.0, z + h + ep), pt(A + debord, 0.0, z + h + ep), 0.1, mat, 6)
    if mat in ("tuile", "ardoise"):
        for sg in (-1, 1):
            m.barre(pt(-A - debord, sg * (be + 0.05), ze - 0.02), pt(A + debord, sg * (be + 0.05), ze - 0.02),
                    0.07, "zinc", 6)
            m.barre(pt(A - 0.15, sg * (B + 0.08), ze - 0.05), pt(A - 0.15, sg * (B + 0.08), 0.0), 0.05, "zinc", 6)
    # Lucarnes sur le pan avant (côté -Y si long_x) : petit volume, fronton, fenêtre à intérieur.
    if lucarnes > 0 and long_x:
        lw_, hl = 1.2, 1.3
        bl = -B * 0.45                                     # front de la lucarne, en travers
        zb = z + h * (1 - abs(bl) / B)                     # hauteur du toit à ce front
        prof_ = abs(bl) - 0.1                              # profondeur jusqu'au faîtage (presque)
        for k in range(lucarnes):
            a = -A + (k + 0.5) * 2 * A / lucarnes
            cyl = cy + bl
            m.boite((cx + a, cyl + prof_ * 0.5, zb + hl * 0.5 - 0.15), (lw_ + 0.2, prof_, hl + 0.3), mat_pignon or "facade")
            m.loft([[(cx + a + dx, yy, zz) for (dx, zz) in ((-(lw_ * 0.5 + 0.25), zb + hl), (lw_ * 0.5 + 0.25, zb + hl),
                                                         (0.0, zb + hl + 0.6))]
                    for yy in (cyl - 0.15, cyl + prof_)], mat)
            cote_l = (cx + a, cyl, lw_ + 0.2, "X", 0.0, -1.0)
            vitre_sur_cote(m, cote_l, 0.0, zb + hl * 0.5 - 0.05, lw_ - 0.3, hl - 0.4, 0.02, "vitre_fenetre",
                           (k * 5 + int(cx)) % 16)
            cadre(m, cote_l, 0.0, zb + hl * 0.5 - 0.05, lw_ - 0.3, hl - 0.4, 0.06, 0.0, 0.07, "menuiserie")
    if solaire and long_x:   # panneaux posés sur le pan arrière (+Y), parallèles à la pente
        n_p = max(1, int((2 * A - 1.0) // 1.1))
        for k in range(n_p):
            a = -A + 0.5 + (k + 0.5) * (2 * A - 1.0) / n_p
            sec = [(B * 0.15, z + h * 0.85 + 0.06), (B * 0.85, z + h * 0.15 + 0.06), (B * 0.85, z + h * 0.15 + 0.1),
                   (B * 0.15, z + h * 0.85 + 0.1)]
            m.loft([[pt(a + da, b, zz + ep) for (b, zz) in sec] for da in (-0.5, 0.5)], "panneau_solaire")


def souche(m: Maillage, x, y, z_base, h: float = 1.6) -> None:
    """Souche de cheminée en brique, chapeau de béton et deux pots en terre cuite."""
    m.boite((x, y, z_base + h * 0.5), (0.7, 0.5, h), "facade_brique")
    m.boite((x, y, z_base + h + 0.05), (0.85, 0.65, 0.1), "beton")
    for dx in (-0.15, 0.15):
        m.cylindre((x + dx, y, z_base + h + 0.25), 0.1, 0.3, "terre_cuite", 8, rayon_haut=0.08)


def mansarde(m: Maillage, cx, cy, w, d, z: float, rng: random.Random, mat: str = "zinc",
             mat_lucarne: str = "pierre_taille", detail: bool = True) -> float:
    """Comble à la Mansart : brisis très raide (zinc ou ardoise), terrasson presque plat, lucarnes
    sur la façade et à l'arrière, souches de cheminée. Renvoie la hauteur du faîte."""
    r1, h1, r2, h2 = 0.9, 2.7, 2.2, 0.6
    anneaux = []
    for (rr, zz) in ((0.0, z), (r1, z + h1), (r2, z + h1 + h2)):
        x0, x1, y0, y1 = cx - w * 0.5 + rr, cx + w * 0.5 - rr, cy - d * 0.5 + rr, cy + d * 0.5 - rr
        anneaux.append([(x0, y0, zz), (x1, y0, zz), (x1, y1, zz), (x0, y1, zz)])
    m.loft(anneaux, mat, fermer_debut=False)
    if not detail:
        return z + h1 + h2
    m.barre((cx - w * 0.5, cy - d * 0.5 - 0.05, z), (cx + w * 0.5, cy - d * 0.5 - 0.05, z), 0.08, "zinc", 6)
    n = max(1, int(w // TRAVEE))
    pas = w / n
    for cote_y, sg in ((cy - d * 0.5, -1.0), (cy + d * 0.5, 1.0)):
        for i in range(n):
            if i % 2 == 1 and n > 3:
                continue
            x = cx - w * 0.5 + (i + 0.5) * pas
            yf = cote_y - sg * 0.35                          # front de la lucarne, dans le brisis
            m.boite((x, yf - sg * 0.45, z + 1.15), (1.3, 0.9, 1.9), mat_lucarne)
            m.prisme_x([(yf, z + 2.1), (yf - sg * 0.9, z + 2.1), (yf - sg * 0.9, z + 2.55), (yf, z + 2.35)],
                       x - 0.72, x + 0.72, mat)
            cl = (x, yf, 1.3, "X", 0.0, sg)
            vitre_sur_cote(m, cl, 0.0, z + 1.15, 0.8, 1.35, 0.02, "vitre_fenetre", rng.randrange(16))
            cadre(m, cl, 0.0, z + 1.15, 0.8, 1.35, 0.06, 0.0, 0.07, "menuiserie")
            cadre(m, cl, 0.0, z + 1.15, 0.92, 1.47, 0.1, 0.0, 0.1, "pierre")
    for k in range(2):
        souche(m, cx - w * 0.3 + k * w * 0.6, cy + d * 0.15, z + h1 + h2 - 0.3, 1.2)
    return z + h1 + h2


def balcon_filant(m: Maillage, cx, y_facade: float, L: float, z: float, profondeur: float = 0.7) -> None:
    """Balcon filant sur toute la façade : dalle moulurée en pierre, consoles, garde-corps en fer
    forgé à barreaux et main courante."""
    m.boite((cx, y_facade - profondeur * 0.5, z + 0.09), (L, profondeur, 0.18), "pierre", 0.03)
    n_c = max(2, int(L // 1.5))
    for k in range(n_c + 1):   # consoles
        x = cx - L * 0.5 + 0.1 + k * (L - 0.2) / n_c
        m.prisme_x([(y_facade, z), (y_facade - profondeur * 0.8, z), (y_facade, z - 0.45)], x - 0.08, x + 0.08, "pierre")
    yr = y_facade - profondeur + 0.05
    m.boite((cx, yr, z + 1.0), (L, 0.06, 0.05), "fer_forge")
    m.boite((cx, yr, z + 0.25), (L, 0.04, 0.04), "fer_forge")
    nb = int(L / 0.14)
    for k in range(nb + 1):
        x = cx - L * 0.5 + k * L / nb
        m.boite((x, yr, z + 0.6), (0.018, 0.018, 0.8), "fer_forge")
    for k in range(int(L / 1.4)):   # volutes suggérées : petits anneaux entre les barreaux
        x = cx - L * 0.5 + 0.7 + k * 1.4
        m.cylindre((x, yr, z + 0.75), 0.12, 0.02, "fer_forge", 10, axe="Y")


def porte(m: Maillage, x: float, y_facade: float, larg: float = 1.4, haut: float = 2.4,
          auvent: bool = True, mat: str = "bois") -> None:
    """Porte sur la façade (-Y) en x : encadrement profond (passe devant un parement), vantail,
    poignée, seuil et auvent."""
    p = 0.30                                            # profondeur de l'encadrement
    cad = "pierre" if mat == "bois" else "encadrement"
    for sg in (-1, 1):
        m.boite((x + sg * (larg * 0.5 + 0.1), y_facade - p * 0.5, haut * 0.5), (0.2, p, haut), cad)
    m.boite((x, y_facade - p * 0.5, haut + 0.1), (larg + 0.4, p, 0.2), cad)
    m.boite((x, y_facade - p + 0.06, haut * 0.5), (larg, 0.06, haut), mat)
    if mat == "vitre":
        m.boite((x, y_facade - p + 0.04, haut * 0.5), (0.06, 0.08, haut), "encadrement")
    else:
        for k in range(2):   # panneaux moulurés
            m.boite((x, y_facade - p + 0.02, haut * (0.3 + 0.42 * k)), (larg * 0.7, 0.03, haut * 0.3), mat)
    m.boite((x + larg * 0.35, y_facade - p, 1.05), (0.03, 0.06, 0.18), "chrome")
    m.boite((x + larg * 0.5 + 0.38, y_facade - 0.06, 1.35), (0.14, 0.04, 0.2), "metal_sombre")   # digicode
    m.boite((x + larg * 0.5 + 0.38, y_facade - 0.08, 1.35), (0.08, 0.02, 0.1), "chrome")
    m.boite((x - larg * 0.5 - 0.55, y_facade - 0.12, 1.1), (0.4, 0.2, 0.32), "jaune" if larg < 1.3 else "metal_sombre",
            0.02)                                                                             # boîte aux lettres
    m.boite((x, y_facade - p - 0.2, 0.06), (larg + 0.6, 0.5, 0.12), "beton")   # seuil
    if auvent:
        m.boite((x, y_facade - 0.7, haut + 0.4), (larg + 1.0, 1.4, 0.12), "metal_sombre")
        for sg in (-1, 1):
            m.barre((x + sg * (larg * 0.5 + 0.4), y_facade - 1.35, haut + 0.35),
                    (x + sg * (larg * 0.5 + 0.4), y_facade, haut + 1.2), 0.02, "metal_sombre", 5)


def vitrine(m: Maillage, cx, y_facade: float, L: float, h: float = 3.2, store: bool = True,
            enseigne: bool = True) -> None:
    """Rez-de-chaussée commercial : vitrage, piliers, porte, store rayé et bandeau d'enseigne."""
    m.boite((cx, y_facade - 0.03, 0.3 + (h - 0.6) * 0.5), (L - 0.6, 0.06, h - 0.6), "vitre_reflet")
    n = max(1, int(L // 4.0))
    for i in range(n + 1):
        x = cx - L * 0.5 + 0.3 + i * (L - 0.6) / n
        m.boite((x, y_facade - 0.08, h * 0.5), (0.3, 0.16, h), "encadrement")
    for i in range(n):   # traverse haute et porte vitrée dans la première travée
        x = cx - L * 0.5 + 0.3 + (i + 0.5) * (L - 0.6) / n
        m.boite((x, y_facade - 0.07, h - 0.75), ((L - 0.6) / n, 0.08, 0.06), "encadrement")
    xp = cx - L * 0.5 + 0.3 + (L - 0.6) / n * 0.5
    m.boite((xp, y_facade - 0.08, 1.15), (1.0, 0.04, 2.3), "vitre")
    m.boite((xp, y_facade - 0.1, 1.15), (0.05, 0.05, 2.3), "chrome")
    m.boite((cx, y_facade - 0.05, 0.15), (L, 0.1, 0.3), "beton_sombre")
    if enseigne:
        m.boite((cx, y_facade - 0.08, h + 0.35), (L * 0.8 + 0.1, 0.06, 0.7), "encadrement")
        m.boite((cx, y_facade - 0.12, h + 0.35), (L * 0.8, 0.04, 0.6), "metal_sombre")
        # Lettres en relief (largeurs variées, comme un mot), éclairées.
        rng = random.Random(int(cx * 100 + L * 10))
        nl = max(3, int(L * 0.8 / 0.5))
        x = cx - L * 0.4 + 0.2
        for _ in range(nl):
            lg = rng.choice((0.22, 0.28, 0.32, 0.12))
            if x + lg > cx + L * 0.4 - 0.2:
                break
            if rng.random() < 0.88:
                m.boite((x + lg * 0.5, y_facade - 0.17, h + 0.35), (lg, 0.06, 0.42), "enseigne")
            x += lg + 0.08
    if store:
        prof = [(y_facade, h - 0.2), (y_facade - 1.6, h - 0.8), (y_facade - 1.6, h - 0.9), (y_facade, h - 0.35)]
        m.prisme_x(prof, cx - L * 0.45, cx + L * 0.45, "store")
        m.prisme_x([(y_facade - 1.6, h - 0.9), (y_facade - 1.62, h - 0.9), (y_facade - 1.62, h - 1.15),
                    (y_facade - 1.6, h - 1.15)], cx - L * 0.45, cx + L * 0.45, "store")   # lambrequin


def balcons(m: Maillage, cx, y_facade: float, L: float, z0: float, etages: int, rng: random.Random) -> None:
    """Balcons en béton, un étage sur deux ou tous ; garde-corps vitré ou à barreaux."""
    n = max(1, int(L // 6.0))
    pas = L / n
    tous = rng.random() < 0.5
    verre = rng.random() < 0.5
    for e in range(1, etages):
        if not tous and e % 2 == 0:
            continue
        z = z0 + e * ETAGE
        for i in range(n):
            x = cx - L * 0.5 + (i + 0.5) * pas
            lb = pas * 0.7
            yb = y_facade - 1.28
            m.boite((x, y_facade - 0.65, z + 0.08), (lb, 1.3, 0.16), "beton", 0.03)
            m.barre((x - lb * 0.5, yb, z + 1.05), (x + lb * 0.5, yb, z + 1.05), 0.03, "metal", 6)   # main courante
            if verre:
                m.boite((x, yb, z + 0.6), (lb - 0.1, 0.03, 0.8), "vitre_reflet")
            else:
                nb = max(2, int(lb / 0.3))
                for k in range(nb + 1):
                    xx = x - lb * 0.5 + k * lb / nb
                    m.boite((xx, yb, z + 0.6), (0.03, 0.03, 0.9), "metal_sombre")
            for sg in (-1, 1):
                m.boite((x + sg * (lb * 0.5 - 0.03), y_facade - 0.65, z + 0.6), (0.05, 1.3, 0.9), "metal_sombre")


def arbre(m: Maillage, x: float, y: float, h: float = 6.0, conifere: bool = False, detail: bool = True) -> None:
    """Arbre : tronc effilé, charpentières et houppier en touffes bosselées de deux verts ;
    conifère : étages de cônes décalés. LOD1 : tronc et une seule masse."""
    rng = random.Random(int(x * 1000) * 7919 + int(y * 1000) * 104729 + int(h * 100))
    if conifere:
        tronc = h * 0.2
        m.cylindre((x, y, tronc * 0.5), 0.12 * h / 6.0, tronc, "ecorce", 6 if detail else 4)
        if not detail:
            m.cylindre((x, y, tronc + (h - tronc) * 0.5), h * 0.22, h - tronc, "feuillage_fonce", 6, rayon_haut=0.05)
            return
        etages = 4
        for k in range(etages):
            z0 = tronc * 0.8 + k * (h - tronc) / (etages + 0.6)
            ht = (h - tronc) * 0.42
            r = h * 0.24 * (1.0 - k / (etages + 0.5))
            m.cylindre((x + rng.uniform(-0.1, 0.1), y + rng.uniform(-0.1, 0.1), z0 + ht * 0.5), r, ht,
                       "feuillage_fonce", 9, rayon_haut=0.04)
        return
    tronc = h * 0.42
    rt = 0.14 * h / 6.0
    if not detail:
        m.cylindre((x, y, tronc * 0.5), rt, tronc, "ecorce", 4)
        m.boule((x, y, tronc + h * 0.22), h * 0.3, "feuillage", 1, (1.0, 1.0, 0.85))
        return
    m.barre((x, y, 0.0), (x, y, tronc), rt, "ecorce", 7, rt * 0.6)
    centre = Vector((x, y, tronc + h * 0.24))
    for k in range(3):   # charpentières
        a = 2 * math.pi * k / 3 + rng.uniform(-0.4, 0.4)
        bout = centre + Vector((math.cos(a) * h * 0.18, math.sin(a) * h * 0.18, rng.uniform(-0.05, 0.12) * h))
        m.barre((x, y, tronc * 0.85), tuple(bout), rt * 0.55, "ecorce", 5, rt * 0.2)
    touffes = 6
    for k in range(touffes):
        a = 2 * math.pi * k / touffes + rng.uniform(-0.3, 0.3)
        d = h * rng.uniform(0.10, 0.20)
        c = centre + Vector((math.cos(a) * d, math.sin(a) * d, rng.uniform(-0.08, 0.1) * h))
        m.boule(tuple(c), h * rng.uniform(0.14, 0.19), rng.choice(("feuillage", "feuillage_clair")), 1,
                (1.0, 1.0, 0.85), 0.18, rng)
    m.boule(tuple(centre + Vector((0, 0, h * 0.12))), h * 0.2, "feuillage", 1, (1.0, 1.0, 0.85), 0.15, rng)


def cloture(m: Maillage, x0, y0, x1, y1, h: float = 1.6, mat: str = "metal_sombre") -> None:
    """Clôture droite entre deux points (poteaux + lisses)."""
    L = math.hypot(x1 - x0, y1 - y0)
    if L <= 0.01:
        return
    ang = math.atan2(y1 - y0, x1 - x0)
    cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
    m.boite((cx, cy, h - 0.05), (L, 0.05, 0.08), mat, rot_z=ang)
    m.boite((cx, cy, 0.3), (L, 0.05, 0.08), mat, rot_z=ang)
    n = max(1, int(L // 2.5))
    for i in range(n + 1):
        t = i / n
        m.boite((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, h * 0.5), (0.08, 0.08, h), mat)


# --- Scène et export -----------------------------------------------------------------------

def scene_vide() -> None:
    """Scène de travail vide. En ligne de commande (blender -b) : fichier vierge. Depuis
    l'interface : une nouvelle scène « CITE_assets », sans toucher aux scènes ouvertes."""
    if bpy.app.background:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        return
    sc = bpy.data.scenes.get("CITE_assets")
    if sc is None:
        sc = bpy.data.scenes.new("CITE_assets")
    bpy.context.window.scene = sc


def collection(nom: str) -> bpy.types.Collection:
    c = bpy.data.collections.get(nom)
    if c is None:
        c = bpy.data.collections.new(nom)
        bpy.context.scene.collection.children.link(c)
    return c


def exporter(objets: list, chemin: str, format_: str = "gltf") -> str:
    """Exporte les objets donnés (et eux seuls), Y vers le haut. « chemin » sans extension.

    format_ « gltf » : .gltf + .bin, les textures restent les PNG partagés du dossier textures/
    (référencés par chemin relatif, rien n'est dupliqué) ; « glb » : un seul fichier, textures
    incluses (plus lourd). Renvoie le chemin écrit."""
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    vl = bpy.context.view_layer
    for ob in list(vl.objects):
        if ob is not None and ob not in objets:
            ob.select_set(False)
    for ob in objets:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objets[0]
    if format_ == "glb":
        fichier = chemin + ".glb"
        bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLB", use_selection=True,
                                  export_apply=True, export_yup=True, export_materials="EXPORT")
    else:
        fichier = chemin + ".gltf"
        bpy.ops.export_scene.gltf(filepath=fichier, export_format="GLTF_SEPARATE", use_selection=True,
                                  export_apply=True, export_yup=True, export_materials="EXPORT",
                                  export_keep_originals=True)
    return fichier


def nettoyer(objets: list) -> None:
    """Retire les objets et leurs maillages (garde les matériaux partagés)."""
    for ob in objets:
        me = ob.data
        bpy.data.objects.remove(ob, do_unlink=True)
        if me is not None and me.users == 0:
            bpy.data.meshes.remove(me)
