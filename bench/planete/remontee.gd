extends "res://bench/planete/descente.gd"
## De la ville à la planète sans écran de chargement : la descente à l'envers. Le joueur dézoome,
## rien d'autre ne déplace la caméra. La planète s'ouvre en silence derrière la ville dès que la
## caméra est assez haut (game_scene.gd, _zoomer) ; quand le joueur dépasse la hauteur du passage,
## la ville est enregistrée, la planète apparaît avec l'aspect de la ville (raccord.gd) sous la
## même caméra, et le même zoom continue. S'il redescend, la planète est rendue et la ville
## n'a pas cessé de vivre.
## Bouton « Retour à la planète » (directe) : pas de zoom, un fondu vers la vue habituelle du carré.

const SCENE := "res://bench/planete/planete.tscn"
const T_TUILES := 4.0      # s : attente la plus longue du sol détaillé [PI]
const R_VUE := 25000.0     # m : vue habituelle d'un carré
const OUBLI := 0.8         # part de la hauteur d'ouverture sous laquelle la planète est rendue [PI]

var directe := false       # par le bouton
var annule := false        # le joueur reste en ville : la planète, une fois ouverte, est rendue
var _b_rester: Button
var _t := 0.0
var _images := 0
var _vue_prete := false    # la ville vue de haut est calculée
var _ouverte := false      # la planète est ouverte
var _a := 0.0              # fondu : 0 la ville, 1 la planète
var _retour := false       # le joueur redescend pendant le fondu
var _adresse := {}         # ville de départ


## Ouvre la planète derrière la partie g. dem : demande de la planète.
static func ouvrir(g: Node3D, dem: Dictionary, directe_: bool) -> Node:
	var d: Node = (load("res://bench/planete/remontee.gd") as GDScript).new()
	d.name = "Remontee"
	d.jeu = g
	d.demande = dem
	d.directe = directe_
	d._adresse = g._planete
	g.get_tree().root.add_child(d)
	return d


func _ready() -> void:
	carre = Vector3i(int(demande.face), int(demande.x), int(demande.y))
	fin = jeu.haut_relais()
	if is_instance_valid(jeu.planete_gardee) and not jeu.planete_gardee.meme_planete(demande):
		jeu.planete_gardee.free()   # une autre planète, ou une autre partie
	if not is_instance_valid(jeu.planete_gardee):   # sinon, elle est déjà en mémoire
		_lister_planete()
	_creer_vue()
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_ecran.modulate.a = 0.0
	_ecran.visible = false
	_b_rester = Button.new()
	_b_rester.text = "La planète s'ouvre…  Rester en ville"
	_b_rester.add_theme_font_size_override("font_size", 22)
	_b_rester.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_b_rester.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_b_rester.offset_top = 24
	_b_rester.focus_mode = Control.FOCUS_NONE
	_b_rester.pressed.connect(rester)
	_b_rester.visible = directe
	_calque.add_child(_b_rester)
	_reduire()


func _lister_planete() -> void:
	_a_lire = [SCENE]
	var sg: Array = demande.get("systeme", []) if typeof(demande.get("systeme")) == TYPE_ARRAY else []
	if Gen.SOLAIRES.has(int(demande.graine)) or (sg.size() == 2 and Gen.SOLAIRES.has(int(sg[0]))):
		_lister(IMAGES_PLANETE, _a_lire)
	else:
		for f in ResourceLoader.list_directory(IMAGES_PLANETE):   # image lourde commune à toutes les planètes
			if f.begins_with("terre_masques."):
				_a_lire.append(IMAGES_PLANETE + f)


## Le bouton, alors que la planète s'ouvrait déjà pour un zoom arrière.
func en_direct() -> void:
	if etat >= FONDU:
		return
	directe = true
	annule = false
	_b_rester.visible = true
	if etat == PRETE:
		_placer()


func _reduire() -> void:
	var j := jeu
	await j.reduire_vue()
	if is_instance_valid(self) and not is_queued_for_deletion():
		_vue_prete = true


func _process(dt: float) -> void:
	if etat != RENONCE and not is_instance_valid(jeu):   # le joueur a quitté la partie
		queue_free()
		return
	image_max = maxi(image_max, int(dt * 1000000.0))
	if etat < FONDU and not annule and not directe and _inutile():
		annule = true
	match etat:
		LECTURE:
			if annule:
				_a_lire.clear()
			_lire()
		PREPARATION:
			if _ouverte and _vue_prete:
				if annule:
					_abandonner()
				else:
					_placer()
		PRETE:
			_t += dt
			_images += 1
			if annule:
				_abandonner()
			elif _chaude():
				if directe:
					_fondre()
				elif _vue.render_target_update_mode == SubViewport.UPDATE_ALWAYS:   # rien à dessiner avant le passage
					_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
					planete.set_process(false)
		FONDU:
			_fondu(dt)


## Le joueur est redescendu, ou cette ville n'est plus celle à l'écran.
func _inutile() -> bool:
	return jeu._goal_dist < fin * jeu.ANTICIPE * OUBLI or not is_same(jeu._planete, _adresse) or jeu._ui._menu.visible or jeu._flan.active


## Le sol détaillé de la planète est prêt (ou il a eu assez de temps) ?
func _chaude() -> bool:
	return _images > 5 and (planete.en_attente() == 0 or _t > T_TUILES)


func en_fondu() -> bool:
	return etat == FONDU


## Le joueur dépasse la hauteur du passage : vrai si la planète prend la suite.
func passer() -> bool:
	if etat != PRETE or directe or not _chaude() or not jeu.partir():
		return false
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	planete.set_process(true)
	_fondre()
	return true


func _lire() -> void:
	if annule and _a_lire.is_empty() and _en_cours.is_empty():
		if _vue_prete:
			_abandonner()
		return
	super()


## La planète s'ouvre par tranches dans sa vue, encore invisible.
func _preparer() -> void:
	if annule:
		return
	etat = PREPARATION
	if is_instance_valid(jeu.planete_gardee):
		planete = jeu.planete_gardee
		jeu.planete_gardee = null
		_vue.add_child(planete)
		planete.revenir()
		_ouverte = true
		return
	var dem := demande.duplicate()
	dem["fond"] = true
	Lien.demande = dem
	planete = (_garde[SCENE] as PackedScene).instantiate()
	planete.ouverte.connect(func():
		_ouverte = true
		_oublier_images())   # tenues par la planète désormais, si elle s'en sert
	_vue.add_child(planete)


func _oublier_images() -> void:
	for f in _garde.keys():
		if f == SCENE or str(f).begins_with(IMAGES_PLANETE):
			_garde.erase(f)


## Planète ouverte : au-dessus de la ville avec son aspect et la même caméra ; ou, par le
## bouton, la vue habituelle du carré.
func _placer() -> void:
	etat = PRETE
	_t = 0.0
	_images = 0
	planete.viser(planete.gen.centre_carre(carre.x, carre.y, carre.z), R_VUE if directe else fin)
	planete._guet = carre
	planete._cam.make_current()
	planete._suivie = null
	planete.raccord = 0.0
	if not jeu.vue_de_haut.is_empty() and not directe:
		planete.preparer_raccord(jeu, carre.x, carre.y, carre.z)
		planete.raccord = 1.0
		planete._suivie = jeu._cam
	planete.masquer()
	planete.set_process(true)
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _fondre() -> void:
	etat = FONDU
	_a = 0.0
	_retour = false
	_ecran.visible = true
	_b_rester.visible = false


## La planète apparaît ; si le joueur redescend, elle s'efface et la ville reprend.
func _fondu(dt: float) -> void:
	if not directe:
		_retour = jeu._goal_dist < fin * 0.97
	_a = move_toward(_a, 0.0 if _retour else 1.0, dt / T_FONDU)
	_ecran.modulate.a = _a
	if _a >= 1.0:
		etat = RENONCE   # la ville est rendue
		_relayer()
	elif _a <= 0.0 and _retour:
		_ecran.visible = false
		etat = PRETE
		jeu.rester()


## La partie est rendue, la planète prend la fenêtre ; la caméra reste au joueur.
func _relayer() -> void:
	var r := get_tree().root
	if planete._suivie:
		planete._suivie = null
		planete._dir = planete.gen.dir_metres(carre.x, carre.y, carre.z, jeu._target.x, jeu._target.z, true)
		planete._cap = planete.cap_planete(jeu._yaw)
		planete._rac.sol = jeu._cam_sol
		planete._recul = jeu._dist_cam
		planete._recul_but = jeu._goal_dist
	jeu.set_process(false)
	jeu._set_minimized(false)   # fenêtre réduite : le rendu coupé par la ville est rendu
	r.disable_3d = true
	if jeu.gardable() and Raccord.place_en_memoire():   # y revenir ne rechargera rien
		r.remove_child(jeu)
		jeu.remontee = null
		planete.ville_gardee = jeu
	else:
		jeu.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	r.size_changed.disconnect(_tailler)
	_vue.remove_child(planete)
	r.add_child(planete)
	r.disable_3d = false
	get_tree().current_scene = planete
	planete._cam.make_current()
	_calque.visible = false
	planete.quitter_ville(carre)
	print("Remontée terminée : plus longue image %d ms" % (image_max / 1000))
	queue_free()


# --- Rester en ville -----------------------------------------------------------------------

## Après le bouton, possible jusqu'au fondu : la ville reprend.
func rester() -> void:
	if etat >= FONDU or annule:
		return
	annule = true
	_b_rester.visible = false
	jeu.rester()


## La planète, ouverte pour rien, est mise de côté pour le prochain zoom arrière.
func _abandonner() -> void:
	set_process(false)
	_oublier_images()
	if planete and _ouverte and Raccord.place_en_memoire():
		planete.attendre_en_memoire()
		jeu.planete_gardee = planete
	get_tree().root.size_changed.disconnect(_tailler)
	jeu.remontee = null
	queue_free()


## Avant le passage, la ville reçoit tout. Pendant, seulement ce qui déplace la caméra ; après,
## la planète. Par le bouton : seul « Rester en ville » répond.
func _input(ev: InputEvent) -> void:
	if etat == RENONCE:   # la ville est rendue
		get_tree().root.set_input_as_handled()
		_vue.push_input(ev.xformed_by(get_tree().root.get_final_transform()))
		return
	if directe and not annule:
		if ev.is_action_pressed("cite_echap"):
			rester()
		elif _b_rester.visible and (ev is InputEventMouse or ev is InputEventScreenTouch) \
				and _b_rester.get_global_rect().has_point(_calque.get_final_transform().affine_inverse() * ev.position):
			return
		get_tree().root.set_input_as_handled()
	elif etat == FONDU:
		var molette: bool = ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
		var doigts: bool = ev is InputEventScreenDrag or (ev is InputEventScreenTouch and not ev.pressed)
		if not molette and not doigts:
			get_tree().root.set_input_as_handled()
