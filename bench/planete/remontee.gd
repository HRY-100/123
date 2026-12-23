extends "res://bench/planete/descente.gd"
## Remontée de la ville vers la planète sans écran de chargement (étape 3 du zoom sans
## chargement) : la descente à l'envers. La caméra de la ville monte pendant que la planète
## s'ouvre dans une vue à part, invisible ; la planète apparaît avec l'aspect de la ville
## (raccord.gd), la partie est rendue, puis la planète reprend sa forme et la caméra continue.
## La ville est enregistrée avant ; on peut rester en ville jusqu'au fondu.

const SCENE := "res://bench/planete/planete.tscn"
const R_FIN := 1100.0      # m : hauteur la plus basse du relais, celle de la descente
const T_TUILES := 4.0      # s : attente la plus longue du sol détaillé [PI]

var annule := false        # le joueur reste en ville : la planète, une fois ouverte, est rendue
var _b_rester: Button
var _t := 0.0
var _images := 0
var _vue_prete := false    # la ville vue de haut est calculée
var _ouverte := false      # la planète est ouverte


## Commence la remontée depuis la partie g, déjà enregistrée. dem : demande de la planète.
static func remonter(g: Node3D, dem: Dictionary) -> Node:
	var d: Node = (load("res://bench/planete/remontee.gd") as GDScript).new()
	d.name = "Remontee"
	d.jeu = g
	d.demande = dem
	g.get_tree().root.add_child(d)
	return d


func _ready() -> void:
	_a_lire = [SCENE]
	var sg: Array = demande.get("systeme", []) if typeof(demande.get("systeme")) == TYPE_ARRAY else []
	if Gen.SOLAIRES.has(int(demande.graine)) or (sg.size() == 2 and Gen.SOLAIRES.has(int(sg[0]))):
		_lister(IMAGES_PLANETE)
	else:
		for f in ResourceLoader.list_directory(IMAGES_PLANETE):   # image lourde commune à toutes les planètes
			if f.begins_with("terre_masques."):
				_a_lire.append(IMAGES_PLANETE + f)
	_nb_lire = _a_lire.size()
	_creer_vue()
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_ecran.modulate.a = 0.0
	_b_rester = Button.new()
	_b_rester.text = "Remontée vers la planète…  Rester en ville"
	_b_rester.add_theme_font_size_override("font_size", 22)
	_b_rester.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_b_rester.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_b_rester.offset_top = 24
	_b_rester.focus_mode = Control.FOCUS_NONE
	_b_rester.pressed.connect(rester)
	_calque.add_child(_b_rester)
	reprendre()
	_reduire()


## Lance ou relance la montée de la caméra (relance : le joueur était resté, puis a changé d'avis).
func reprendre() -> void:
	annule = false
	_t = 0.0
	_b_rester.visible = true
	fin = maxf(R_FIN, jeu._goal_dist)   # déjà plus haut : la caméra ne redescend pas
	jeu.quitter_vue(fin)
	if _vue_prete:   # la ville a pu changer entre-temps
		_vue_prete = false
		_reduire()


func _reduire() -> void:
	var j := jeu
	await j.reduire_vue()
	if is_instance_valid(self):
		_vue_prete = true


func _process(dt: float) -> void:
	image_max = maxi(image_max, int(dt * 1000000.0))
	match etat:
		LECTURE:
			_lire()
		PREPARATION:
			if _ouverte and annule:
				_abandonner()
			elif _ouverte and _vue_prete:
				_placer()
		PRETE:
			_t += dt
			_images += 1
			if annule:
				_abandonner()
			elif _images > 5 and (planete.en_attente() == 0 or _t > T_TUILES) and jeu._dist_cam > fin * 0.97:
				_fondre()


## La planète s'ouvre par tranches dans sa vue, encore invisible.
func _preparer() -> void:
	etat = PREPARATION
	var dem := demande.duplicate()
	dem["fond"] = true
	Lien.demande = dem
	planete = (_garde[SCENE] as PackedScene).instantiate()
	planete.ouverte.connect(func():
		_ouverte = true
		for f in _garde.keys():   # tenus par la planète désormais, si elle s'en sert
			if f == SCENE or str(f).begins_with(IMAGES_PLANETE):
				_garde.erase(f))
	_vue.add_child(planete)


## Planète ouverte : au-dessus de la ville, avec son aspect, et la même caméra.
func _placer() -> void:
	etat = PRETE
	_t = 0.0
	_images = 0
	var c := Vector3i(int(demande.face), int(demande.x), int(demande.y))
	planete.viser(planete.gen.centre_carre(c.x, c.y, c.z), fin)
	planete._cam.make_current()
	if not jeu.vue_de_haut.is_empty():
		planete.preparer_raccord(jeu, c.x, c.y, c.z)
		planete._cap = planete.cap_planete(jeu._yaw)
		planete.raccord = 1.0
		planete._suivie = jeu._cam
	planete.masquer()
	planete.set_process(true)
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _fondre() -> void:
	etat = FONDU
	_b_rester.visible = false
	var tw := create_tween()
	tw.tween_property(_ecran, "modulate:a", 1.0, T_FONDU)
	await tw.finished
	while jeu._dist_cam < fin * 0.9995:   # la caméra de la ville finit sa montée
		await get_tree().process_frame
	_relayer()


## La partie est rendue, la planète prend la fenêtre et la caméra continue seule.
func _relayer() -> void:
	var r := get_tree().root
	var c := Vector3i(int(demande.face), int(demande.x), int(demande.y))
	planete._suivie = null
	planete._recul = jeu._dist_cam
	planete._recul_but = planete._recul
	jeu.set_process(false)
	jeu._set_minimized(false)   # fenêtre réduite : le rendu coupé par la ville est rendu
	r.disable_3d = true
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
	planete.monter(c)
	print("Remontée terminée : plus longue image %d ms" % (image_max / 1000))
	queue_free()


# --- Rester en ville -----------------------------------------------------------------------

## Possible jusqu'au fondu : la caméra redescend où elle était, la ville reprend.
func rester() -> void:
	if etat >= FONDU or annule:
		return
	annule = true
	_b_rester.visible = false
	jeu.reprendre_vue()


## La planète, ouverte pour rien, est rendue.
func _abandonner() -> void:
	set_process(false)
	get_tree().root.size_changed.disconnect(_tailler)
	jeu.remontee = null
	queue_free()


## Pendant la montée, ni la ville ni la planète ne reçoivent d'entrées ; seul le bouton.
func _input(ev: InputEvent) -> void:
	if annule:
		return
	if ev.is_action_pressed("cite_echap") or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP):
		rester()
	elif _b_rester.visible and (ev is InputEventMouse or ev is InputEventScreenTouch) \
			and _b_rester.get_global_rect().has_point(_calque.get_final_transform().affine_inverse() * ev.position):
		return
	get_tree().root.set_input_as_handled()

