extends Node
## Descente vers une ville sans écran de chargement (étapes 1 et 2 du zoom sans chargement ; la remontée,
## étape 3, est dans remontee.gd).
## La planète reste affichée pendant que la partie se prépare derrière elle, par petites
## tranches ; la caméra descend au rythme de la préparation, puis la planète s'efface.
##
## La partie a besoin de la fenêtre principale (caméra, interface, ciel). La planète passe donc
## dans une vue à part (SubViewport, son propre monde 3D), dont l'image couvre la fenêtre.

const Lien := preload("res://bench/planete/planete_lien.gd")
const Gen := preload("res://bench/planete/planete_gen.gd")
const IMAGES_PLANETE := "res://textures/planete/"   # inutiles à la ville
const JEU := "res://bench/game_scene.tscn"

enum {LECTURE, PREPARATION, PRETE, ENTREE, FONDU, RENONCE}

const SEUIL := 9000.0      # m : au-dessous, au zoom, la ville visée commence à se préparer [PI]
const PART_LECTURE := 0.2  # part de la descente faite pendant la lecture des fichiers
const T_FONDU := 0.7       # s
const T_RACCORD := 1.8     # s : la planète prend l'aspect de la ville [PI]
const R_RACCORD := 3500.0  # m : recul où ce changement commence
const LECTURES := 2        # fichiers lus en même temps : pas d'à-coup à l'envoi des images

## Fichiers du jeu gardés en mémoire : la descente suivante commence tout de suite.
static var _garde := {}

var planete: Node3D
var jeu: Node3D
var etat := LECTURE
var auto := true           # bouton (la caméra descend seule) ou zoom du joueur
var demande := {}
var fin := 1100.0          # m : recul où la ville apparaît
var image_max := 0         # plus longue image, en µs (mesures)
var _dir := Vector3.UP
var _depart := 25000.0
var _u := 0.0              # avancement de la descente, 0 à 1
var _a_lire: Array = []
var _en_cours: Array = []
var _nb_lire := 1
var _vue: SubViewport
var _calque: CanvasLayer
var _ecran: TextureRect
var _echelle0 := 1.0
var _attente := 0
var _rendu_coupe := false


## Commence la descente de cette planète vers le carré de la demande.
static func lancer(p: Node3D, dem: Dictionary, seule: bool) -> Node:
	var d: Node = (load("res://bench/planete/descente.gd") as GDScript).new()
	d.name = "Descente"
	d.planete = p
	d.demande = dem
	d.auto = seule
	p.get_tree().root.add_child(d)
	return d


func _ready() -> void:
	var ad := Vector3i(int(demande.face), int(demande.x), int(demande.y))
	_dir = planete.gen.centre_carre(ad.x, ad.y, ad.z)
	_depart = maxf(planete._recul, fin)
	_a_lire = [JEU]
	_lister("res://textures")
	_a_lire = _a_lire.filter(func(f): return not _garde.has(f))
	_nb_lire = maxi(_a_lire.size(), 1)


func _lister(dossier: String) -> void:
	for f in ResourceLoader.list_directory(dossier):
		if f == "planete/":
			continue
		if f.ends_with("/"):
			_lister(dossier.path_join(f.trim_suffix("/")))
		elif f.get_extension() in ["jpg", "png", "webp"]:
			_a_lire.append(dossier.path_join(f))


func _process(dt: float) -> void:
	image_max = maxi(image_max, int(dt * 1000000.0))
	match etat:
		LECTURE:
			_lire()
		PRETE:
			_raccorder(dt)
			if planete._recul < fin * 1.005 and planete.raccord >= 1.0:
				_entrer()
		ENTREE:
			_attente -= 1
	if etat < ENTREE:
		_descendre(dt)
	elif etat == RENONCE and (jeu == null or not is_instance_valid(jeu)):
		_rendre()


## Avancement de la préparation, 0 à 1.
func avancement() -> float:
	match etat:
		LECTURE:
			return PART_LECTURE * (1.0 - float(_a_lire.size() + _en_cours.size()) / _nb_lire)
		PREPARATION:
			var a: float = jeu._loading._target if jeu and jeu._loading else 0.0
			return lerpf(PART_LECTURE, 0.75, a)
	return 1.0


## Recul le plus bas permis à cet instant : la caméra attend la ville, sans s'arrêter net.
func plancher() -> float:
	return exp(lerpf(log(maxf(_depart, fin)), log(fin), _u))


func _descendre(dt: float) -> void:
	_u = move_toward(_u, lerpf(_u, avancement(), 1.0 - exp(-2.5 * dt)), 0.6 * dt)
	if etat == PRETE and _u > 0.995:
		_u = 1.0
	if auto:
		planete._recul_but = plancher()
		planete._dir = planete._dir.slerp(_dir, 1.0 - exp(-3.0 * dt)).normalized()
	else:
		planete._recul_but = maxf(planete._recul_but, plancher())
		if planete._recul_but > SEUIL * 1.5 or planete.gen.carre_de(planete._dir) != Vector3i(int(demande.face), int(demande.x), int(demande.y)):
			renoncer()   # le joueur remonte ou s'en va


## Près du sol, la planète prend l'angle, le relief, les couleurs et la lumière de la ville.
func _raccorder(dt: float) -> void:
	var bas: bool = planete._recul < R_RACCORD
	if jeu.vue_de_haut.is_empty():
		planete.raccord = 1.0 if bas else 0.0
		return
	_rac_u = move_toward(_rac_u, 1.0 if bas else 0.0, dt / T_RACCORD)
	planete.raccord = smoothstep(0.0, 1.0, _rac_u)
	if bas:
		planete._dir = planete._dir.slerp(_dir, 1.0 - exp(-5.0 * dt)).normalized()
		if planete._recul < fin * 1.3 and planete._recul_but < fin * 1.3:
			planete._recul_but = fin


var _rac_u := 0.0


# --- Préparation ---------------------------------------------------------------------------

func _lire() -> void:
	for f in _en_cours.duplicate():
		var s := ResourceLoader.load_threaded_get_status(f)
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_en_cours.erase(f)
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			_garde[f] = ResourceLoader.load_threaded_get(f)
	while _en_cours.size() < LECTURES and not _a_lire.is_empty():
		var f: String = _a_lire.pop_front()
		if ResourceLoader.load_threaded_request(f) == OK:
			_en_cours.append(f)
	if _en_cours.is_empty() and _a_lire.is_empty():
		_preparer()


func _preparer() -> void:
	etat = PREPARATION
	_isoler()
	demande["fond"] = true
	Lien.demande = demande
	jeu = ((_garde[JEU] if _garde.has(JEU) else load(JEU)) as PackedScene).instantiate()
	jeu.prete.connect(_sur_prete)
	jeu.montrable.connect(_sur_montrable)
	var arbre := get_tree()
	arbre.root.add_child(jeu)
	arbre.root.move_child(self, -1)   # dernier nœud : reçoit les entrées avant la partie
	arbre.current_scene = jeu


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
	_vue.size = t
	_vue.size_2d_override = Vector2i(Vector2(t) / _echelle0)


func _sur_prete() -> void:
	if etat == RENONCE:
		jeu.queue_free()   # rien n'a été enregistré
		return
	planete.preparer_raccord(jeu, int(demande.face), int(demande.x), int(demande.y))
	etat = PRETE


## La caméra est arrivée : la ville rattrape l'absence et se dessine derrière la planète.
func _entrer() -> void:
	etat = ENTREE
	planete._b_renoncer.visible = false   # trop tard pour renoncer
	_attente = 6   # premières images de la ville : cachées
	get_tree().root.disable_3d = false
	_rendu_coupe = false
	planete._recul = fin
	planete._recul_but = fin
	planete._dir = _dir
	if not jeu.vue_de_haut.is_empty():
		jeu.tenir_vue(fin, planete.cap_ville())
	jeu.feu_vert.emit()


func _sur_montrable() -> void:
	while _attente > 0:
		await get_tree().process_frame
	etat = FONDU
	if not is_instance_valid(jeu):   # partie déjà quittée
		queue_free()
		return
	if not jeu.vue_de_haut.is_empty():
		planete._suivie = jeu._cam   # les deux vues bougent ensemble pendant le fondu
		jeu.lacher_vue()
	var tw := create_tween()
	tw.tween_property(_ecran, "modulate:a", 0.0, T_FONDU)
	await tw.finished
	print("Descente terminée : plus longue image %d ms" % (image_max / 1000))
	queue_free()   # la planète part avec sa vue


# --- Renoncer ------------------------------------------------------------------------------

## Possible tant que la ville n'est pas entrée. La partie finit sa tranche, puis disparaît.
func renoncer() -> bool:
	if etat >= ENTREE:
		return etat == RENONCE
	var avant := etat
	etat = RENONCE
	planete.fin_descente()
	if avant == PRETE:
		jeu.queue_free()
	return true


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
	planete.descente = null
	queue_free()


## La planète reçoit les entrées tant qu'elle est à l'écran ; la partie, rien.
func _input(ev: InputEvent) -> void:
	if _vue == null or etat == FONDU:
		return
	var r := get_tree().root
	r.set_input_as_handled()
	if etat != ENTREE:
		_vue.push_input(ev.xformed_by(r.get_final_transform()))
