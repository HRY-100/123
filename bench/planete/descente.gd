extends Node
## De la planète à la ville sans écran de chargement : le joueur zoome, rien d'autre ne déplace
## la caméra (la remontée est dans remontee.gd). La planète reste affichée pendant que la partie
## se prépare derrière elle, par petites tranches. Quand le joueur arrive à la hauteur du
## passage (raccord.gd : relais), la planète s'efface et le même zoom continue dans la ville.
## Si la ville n'est pas prête, le zoom s'arrête juste au-dessus de cette hauteur.
##
## La partie a besoin de la fenêtre principale (caméra, interface, ciel). La planète passe donc
## dans une vue à part (SubViewport, son propre monde 3D), dont l'image couvre la fenêtre.

const Lien := preload("res://bench/planete/planete_lien.gd")
const Gen := preload("res://bench/planete/planete_gen.gd")
const Raccord := preload("res://bench/planete/raccord.gd")
const Echelle := preload("res://bench/ui/echelle.gd")
const Terra := preload("res://bench/planete/planete_terra.gd")
const IMAGES_PLANETE := "res://textures/planete/"   # inutiles à la ville
const JEU := "res://bench/game_scene.tscn"
const CAMP := "res://bench/ages/camp.tscn"   # partie commencée à l'Âge I

enum {LECTURE, PREPARATION, PRETE, ENTREE, FONDU, RENONCE}

const SEUIL_LOIN := 60000.0   # m : au-dessous, la ville vers laquelle le joueur zoome se prépare, sans rien montrer [PI]
const PART_RAYON := 0.9    # × le rayon de l'astre : sur un petit corps, elle se prépare plus bas [PI]
const SEUIL := 20000.0     # m : au-dessous, le joueur va vers elle : textes effacés, la vue se centre [PI]
const PART_LECTURE := 0.2  # part de l'attente prise par la lecture des fichiers
const T_FONDU := 0.7       # s
const T_RACCORD := 0.8     # s : temps le plus court pour prendre ou quitter l'aspect de la ville [PI]
const ATTENTE := 1.15      # × la hauteur du passage : le zoom s'arrête là si la ville n'est pas prête
const ELAN := 0.2          # le zoom demandé pendant le passage continue dans la ville, jusqu'à cette part
const LECTURES := 2        # fichiers lus en même temps : pas d'à-coup à l'envoi des images

## Fichiers du jeu gardés en mémoire : la descente suivante commence tout de suite.
static var _garde := {}

var planete: Node3D
var jeu: Node3D
var etat := LECTURE
var choisie := true        # par un bouton ; sinon le joueur zoome vers une ville existante
var engagee := true        # le joueur va vers cette ville ; sinon elle se prépare sans rien changer à l'écran
var nom := ""
var demande := {}
var carre := Vector3i(-1, -1, -1)
var centre := Vector3.UP
var bord := 768.0          # m : demi-côté de la carte de la ville
var fin := 1100.0          # m : hauteur du passage à la ville
var image_max := 0         # plus longue image, en µs (mesures)
var _depart := 25000.0     # hauteur où la préparation a commencé
var _a_lire: Array = []
var _en_cours: Array = []
var _vue: SubViewport
var _calque: CanvasLayer
var _ecran: TextureRect
var _echelle0 := 1.0
var _attente := 0
var _rendu_coupe := false
var _reprise := false      # la ville est encore en mémoire


## Prépare la ville de la demande derrière la planète p.
static func lancer(p: Node3D, dem: Dictionary, nom_: String, choisie_: bool) -> Node:
	var d: Node = (load("res://bench/planete/descente.gd") as GDScript).new()
	d.name = "Descente"
	d.planete = p
	d.demande = dem
	d.nom = nom_
	d.choisie = choisie_
	d.carre = Vector3i(int(dem.face), int(dem.x), int(dem.y))
	d.centre = p.gen.centre_carre(d.carre.x, d.carre.y, d.carre.z)
	d.fin = Raccord.relais(int(dem.taille))
	d.bord = int(dem.taille) * Gen.CASE_M * 0.5
	d._depart = p._recul_but
	d.engagee = choisie_ or p._recul_but <= SEUIL
	p.get_tree().root.add_child(d)
	return d


## Hauteur sous laquelle une ville se prépare, sur un astre de ce rayon (m).
static func seuil(rayon: float) -> float:
	return clampf(rayon * PART_RAYON, SEUIL, SEUIL_LOIN)


## En cours pour le joueur : ni silencieuse, ni abandonnée.
func active() -> bool:
	return engagee and etat != RENONCE


func _ready() -> void:
	_reprise = _ville_en_memoire()
	if _reprise:
		return   # rien à lire
	precharger(scene(demande))   # la liste, si elle n'a pas été faite au choix du carré
	_a_lire = _avance_lire
	_en_cours = _avance_cours


# Fichiers de la ville lus d'avance, dès qu'un carré est choisi : autant d'attente en moins.
static var _avance_lire: Array = []
static var _avance_cours: Array = []
static var _avance_nb := 0
static var _avance_scenes: Array = []


## La scène que demande ce carré : la ville, ou le camp d'une partie commencée à l'Âge I.
static func scene(dem: Dictionary) -> String:
	return CAMP if bool(dem.get("camp", false)) else JEU


## Un pas de lecture d'avance (planete.gd, à chaque image tant qu'un carré est choisi).
static func precharger(quoi: String) -> void:
	if _avance_nb == 0:
		_lister("res://textures", _avance_lire)
		_avance_nb = _avance_lire.size()
	if not quoi in _avance_scenes:
		_avance_scenes.append(quoi)
		_avance_lire.push_front(quoi)
		_avance_nb += 1
	_lire_un_pas(_avance_lire, _avance_cours)


static func _lister(dossier: String, liste: Array) -> void:
	for f in ResourceLoader.list_directory(dossier):
		if f == "planete/":
			continue
		if f.ends_with("/"):
			_lister(dossier.path_join(f.trim_suffix("/")), liste)
		elif f.get_extension() in ["jpg", "png", "webp"]:
			liste.append(dossier.path_join(f))


func _process(dt: float) -> void:
	image_max = maxi(image_max, int(dt * 1000000.0))
	match etat:
		LECTURE:
			_lire()
		PRETE:
			_raccorder()
			if planete._recul <= fin * 1.01 and _au_dessus() and (planete.raccord >= 1.0 or jeu.vue_de_haut.is_empty()):
				_entrer()
		ENTREE:
			_attente -= 1
	if etat < ENTREE:
		_suivre()
	elif etat == RENONCE and (jeu == null or not is_instance_valid(jeu)):
		_rendre()


## Avancement de la préparation, 0 à 1.
func avancement() -> float:
	match etat:
		LECTURE:
			return PART_LECTURE * (1.0 - float(_a_lire.size() + _en_cours.size()) / maxi(_avance_nb, 1))
		PREPARATION:
			var a: float = jeu._loading._target if jeu and jeu._loading else 0.0
			return lerpf(PART_LECTURE, 0.99, a)
	return 1.0


## Hauteur la plus basse que le zoom peut demander.
func plancher() -> float:
	if etat >= RENONCE:
		return 6.0
	return fin * (ELAN if etat >= PRETE else ATTENTE)


## Hauteur la plus haute que le zoom peut demander.
func plafond(haut: float) -> float:
	return fin if etat == ENTREE else haut


## La caméra de la planète ne passe pas sous cette hauteur : au-dessous, c'est la ville. Si le
## joueur était déjà plus bas (à r), elle ne descend plus.
func plus_bas(r: float) -> float:
	return 0.0 if etat == RENONCE else minf(r, fin)


## La caméra regarde un point de la carte de la ville ?
func _au_dessus() -> bool:
	if jeu.vue_de_haut.is_empty():
		return true
	var p: Vector2 = planete.plan_ville(planete._dir)
	return maxf(absf(p.x), absf(p.y)) <= bord


## Le joueur s'en va : la préparation s'arrête. Sinon, le bouton dit où elle en est.
func _suivre() -> void:
	var h: float = planete._recul_but
	var ecart: float = planete._dir.angle_to(centre) * planete.gen.rayon
	if planete.gen.graine != int(demande.graine) or planete._vise >= 0 or not planete._tr.is_empty() \
			or h > (maxf(_depart * 3.0, SEUIL * 2.0) if choisie else seuil(planete.gen.rayon) * 1.25) or (not choisie and ecart > maxf(1500.0, h * 0.4)):
		renoncer()
		return
	if not engagee and h <= SEUIL:
		planete.engager_descente()
		if etat == RENONCE:
			return
	elif engagee and not choisie and h > SEUIL * 1.25:   # il s'éloigne : la ville reste prête, sans bruit
		planete.degager_descente()
	var attend := etat < PRETE and h <= fin * ATTENTE * 1.01
	if etat == PREPARATION:
		jeu.presse = attend and planete._recul < h * 1.02   # caméra arrêtée, le joueur attend : on va plus vite
	var b: Button = planete._b_renoncer
	b.visible = choisie or attend
	if b.visible:
		b.text = "%s est prêt%s : zoomez pour y entrer  ·  Renoncer" % [nom, "" if demande.get("camp", false) else "e"] if etat == PRETE \
			else "%s se prépare : %d %%  ·  Renoncer" % [nom, int(avancement() * 100.0)]


## Ville prête : la planète en prend l'aspect près du sol (planete.gd, _maj_raccord).
func _raccorder() -> void:
	if _aspect or jeu.vue_de_haut.is_empty():
		return
	if planete.aspect_autre(carre):   # celui de la ville précédente s'efface d'abord
		planete.effacer_aspect()
		return
	planete.preparer_raccord(jeu, carre.x, carre.y, carre.z)
	_aspect = true


var _aspect := false


# --- Préparation ---------------------------------------------------------------------------

## Avance la lecture ; vrai quand tout est lu.
static func _lire_un_pas(a_lire: Array, en_cours: Array) -> bool:
	for f in en_cours.duplicate():
		var s := ResourceLoader.load_threaded_get_status(f)
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		en_cours.erase(f)
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			_garde[f] = ResourceLoader.load_threaded_get(f)
	while en_cours.size() < LECTURES and not a_lire.is_empty():
		var f: String = a_lire.pop_front()
		if ResourceLoader.load_threaded_request(f) == OK:
			en_cours.append(f)
	return en_cours.is_empty() and a_lire.is_empty()


func _lire() -> void:
	if _lire_un_pas(_a_lire, _en_cours):
		_preparer()


## La dernière ville quittée est celle demandée, et rien n'a changé pour elle ?
func _ville_en_memoire() -> bool:
	var v: Node3D = planete.ville_gardee
	return is_instance_valid(v) and str(demande.action) == "entrer" \
		and v.meme_ville(demande, Terra.terraformee(planete.fiche, planete.gen, centre))


func _preparer() -> void:
	etat = PREPARATION
	_isoler()
	if _reprise:
		jeu = planete.ville_gardee
		planete.ville_gardee = null
	else:
		planete.lacher_ville()   # une seule ville en mémoire
		demande["fond"] = true
		Lien.demande = demande
		var s := scene(demande)
		jeu = ((_garde[s] if _garde.has(s) else load(s)) as PackedScene).instantiate()
	jeu.prete.connect(_sur_prete)
	jeu.montrable.connect(_sur_montrable)
	jeu.descente = self
	var arbre := get_tree()
	arbre.root.add_child(jeu)
	arbre.root.move_child(self, -1)   # dernier nœud : reçoit les entrées avant la partie
	arbre.current_scene = jeu
	if _reprise:
		jeu.reprendre()


## La planète passe dans sa propre vue, au-dessus de la partie.
func _isoler() -> void:
	_creer_vue()
	var r := get_tree().root
	r.remove_child(planete)
	_vue.add_child(planete)
	planete._cam.make_current()
	_vue.notify_mouse_entered()
	r.disable_3d = true   # la ville ne se dessine pas tant qu'elle n'est pas prête
	_rendu_coupe = true


## Vue à part (son propre monde 3D) dont l'image couvre la fenêtre.
func _creer_vue() -> void:
	var r := get_tree().root
	_echelle0 = r.content_scale_factor
	_vue = SubViewport.new()
	_vue.own_world_3d = true
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vue.msaa_3d = r.msaa_3d
	_vue.scaling_3d_scale = r.scaling_3d_scale
	_vue.size_2d_override_stretch = true
	_tailler()
	add_child(_vue)
	r.size_changed.connect(_tailler)
	_calque = CanvasLayer.new()
	_calque.layer = 200
	add_child(_calque)
	_ecran = TextureRect.new()
	_ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ecran.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ecran.texture = _vue.get_texture()
	_calque.add_child(_ecran)


func _tailler() -> void:
	var t := get_tree().root.size
	_echelle0 = Echelle.facteur(Vector2(t), Echelle.choisie)
	_vue.size = t
	_vue.size_2d_override = Vector2i(Vector2(t) / _echelle0)


func _sur_prete() -> void:
	if etat == RENONCE:
		_ranger()
		return
	fin = jeu.haut_relais()
	etat = PRETE


## Le joueur est arrivé : la ville se dessine derrière la planète, sous la même caméra.
func _entrer() -> void:
	etat = ENTREE
	planete._b_renoncer.visible = false   # trop tard pour renoncer
	_attente = 6   # premières images de la ville : cachées
	get_tree().root.disable_3d = false
	_rendu_coupe = false
	planete._tirer = 0.0
	if not jeu.vue_de_haut.is_empty():
		jeu.tenir_vue(planete._recul, planete.cap_ville(), planete.plan_ville(planete._dir), float(planete._rac.sol))
	jeu.donner_feu()


func _sur_montrable() -> void:
	while _attente > 0:
		await get_tree().process_frame
	etat = FONDU
	if not is_instance_valid(jeu):   # partie déjà quittée
		queue_free()
		return
	if not jeu.vue_de_haut.is_empty():
		planete._suivie = jeu._cam   # les deux vues bougent ensemble pendant le fondu
		jeu.lacher_vue(planete._recul_but / planete._recul)
	var tw := create_tween()
	tw.tween_property(_ecran, "modulate:a", 0.0, T_FONDU)
	await tw.finished
	print("Descente terminée : plus longue image %d ms" % (image_max / 1000))
	if Raccord.place_en_memoire():   # elle resservira au zoom arrière
		planete.attendre_en_memoire()
		jeu.planete_gardee = planete
	queue_free()   # sinon, la planète part avec sa vue


# --- Renoncer ------------------------------------------------------------------------------

## Possible tant que la ville n'est pas entrée. La partie finit sa tranche, puis disparaît.
func renoncer() -> bool:
	if etat >= ENTREE:
		return etat == RENONCE
	var avant := etat
	etat = RENONCE
	planete.fin_descente()
	if avant == PRETE:
		_ranger()
	return true


## La ville préparée ne sert pas cette fois ; rien n'a été enregistré. Si elle existe déjà sur la
## planète, elle reste en mémoire : le joueur peut changer d'avis.
func _ranger() -> void:
	if str(demande.action) == "entrer" and jeu.gardable() and Raccord.place_en_memoire():
		get_tree().root.remove_child(jeu)
		planete.lacher_ville()
		planete.ville_gardee = jeu
		jeu = null
	else:
		jeu.queue_free()


## Le joueur quitte la planète pour l'écran d'accueil : la préparation disparaît avec elle.
func quitter() -> void:
	set_process(false)
	if _rendu_coupe:
		get_tree().root.disable_3d = false
	if is_instance_valid(jeu):
		jeu.free()   # tout de suite : sa préparation, hors de la scène, n'aurait plus d'images à attendre
	queue_free()


## La planète retrouve la fenêtre principale.
func _rendre() -> void:
	set_process(false)
	var r := get_tree().root
	if _vue:
		r.size_changed.disconnect(_tailler)
		if _rendu_coupe:
			r.disable_3d = false
		r.content_scale_factor = _echelle0
		_vue.remove_child(planete)
		r.add_child(planete)
		get_tree().current_scene = planete
		planete._cam.make_current()
	name = "DescenteFinie"
	queue_free()
	planete.apres_descente()


## La planète reçoit les entrées tant qu'elle est à l'écran ; la partie, rien.
func _input(ev: InputEvent) -> void:
	if _vue == null or etat == FONDU:
		return
	var r := get_tree().root
	r.set_input_as_handled()
	if etat != ENTREE:
		_vue.push_input(ev.xformed_by(r.get_final_transform()))
