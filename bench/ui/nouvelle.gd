extends "res://bench/ui/fenetre.gd"
## Nouvelle partie, en deux temps : le système (solaire ou au hasard), puis la difficulté. On passe
## de l'un à l'autre par une rotation, dans un sens puis dans l'autre. La planète, la lumière de
## la fenêtre et le voile autour changent avec la difficulté choisie.

const Ambiance := preload("res://bench/ui/ambiance.gd")
const Apercu := preload("res://bench/ui/apercu_systeme.gd")
const Satellite := preload("res://bench/ui/satellite.gd")
const Parties := preload("res://bench/parties.gd")
const Gen := preload("res://bench/planete/planete_gen.gd")

const SYSTEMES := [
	["solaire", "Système solaire", "Le Soleil, ses planètes et leurs lunes, à leur place du jour. Commencez sur Terre, puis partez pour la Lune ou Mars."],
	["aleatoire", "Système aléatoire", "Une étoile et des mondes inconnus, différents à chaque partie."]]
const NIVEAUX := ["Une aube calme. La charrette est pleine, et les pillards viendront peu nombreux.",
	"Un jour comme les autres. La charrette porte la grande tente ; le reste se récolte.",
	"L'orage gronde. La charrette ne porte que la grande tente, et les pillards viendront en nombre."]
const DEPARTS := [["Tente et réserves", "100 nourriture et 100 bois en plus"], ["Tente seule", "de quoi la bâtir, rien d'autre"], ["Tente seule", "et des raids plus forts"]]

signal lancee(systeme: String, difficulte: int, graine: int)

var etape := 0
var systeme := "solaire"
var difficulte := 1
var graine := 0
var satellite := Satellite.new()
var _mat: ShaderMaterial
var _d := 1.0                # difficulté affichée (glisse vers celle choisie)
var _pas := 0.0              # étape affichée par les deux anneaux de l'en-tête
var _anneaux := Control.new()
var _page: VBoxContainer
var _sortante: VBoxContainer # page qui s'en va pendant la rotation
var _coulisse := Control.new()
var _rotation: Tween
var _rang: BoxContainer
var _phrase: Label
var _suivant: Button
var _sommes: Array = []      # ce que porte la charrette, de la couleur de la difficulté
var _choix: Array = []       # boutons des cartes de l'étape


func _init() -> void:
	super(1420.0, 600.0)
	_mat = Ambiance.matiere()
	_coulisse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coulisse.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_coulisse.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	cadre.add_child(_coulisse)
	cadre.move_child(_coulisse, 0)   # sous l'en-tête et les boutons
	cadre.add_child(satellite)
	_anneaux.custom_minimum_size = Vector2(96, 44)
	_anneaux.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_anneaux.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anneaux.draw.connect(_dessiner_anneaux)
	tete.add_child(_anneaux)
	sur_echap = reculer


func ouvrir() -> void:
	graine = randi() % 100000
	systeme = "solaire"
	difficulte = 1
	_d = 1.0
	_pas = 0.0
	satellite.fx = fx
	_montrer(0, 0)
	super()


func ajuster() -> void:
	if _rang and is_visible_in_tree():
		_rang.vertical = etroite()
	super()


func _elements() -> Array:
	return _page.get_children() if etape == 1 else _rang.get_children()


func _depart_clavier() -> Control:
	for b in _choix:
		if b.button_pressed:
			return b
	return null


## Étape précédente, ou retour à l'accueil.
func reculer() -> void:
	if etape == 0:
		fermer()
	else:
		_montrer(0, -1)


func avancer() -> void:
	if etape == 0:
		_montrer(1, 1)
		return
	_finir()
	if fx and not fx.reduce:   # « Départ » : la fenêtre file au loin, les étoiles s'étirent
		mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		Orbite.arreter(_centre)
		Orbite.s_eloigner(cadre, func(): visible = false; mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED; fermee.emit())
	else:
		fermer()
	lancee.emit(systeme, difficulte, Gen.SOL if systeme == "solaire" else graine)


func choisir_systeme(s: String) -> void:
	systeme = s
	_viser()


func choisir_difficulte(i: int) -> void:
	difficulte = i
	Orbite.dire(_phrase, NIVEAUX[i], fx == null or fx.reduce or _phrase.text == "")
	_viser()


## Le satellite va sur la carte choisie.
func _viser(glisse := true) -> void:
	for b in _choix:
		if b.button_pressed:
			satellite.viser(b, glisse)


## Fin immédiate de la rotation en cours.
func _finir() -> void:
	if _rotation:
		_rotation.kill()
		_rotation = null
	if _sortante:
		_sortante.queue_free()
		_sortante = null
	defil.clip_contents = true
	if _page:
		_page.offset_transform_enabled = false
		_page.modulate.a = 1.0
	satellite.modulate.a = 1.0


## sens : 1 étape suivante, -1 étape précédente, 0 ouverture.
func _montrer(e: int, sens: int) -> void:
	_finir()
	var tourne: bool = sens != 0 and fx != null and not fx.reduce and _page != null and is_visible_in_tree()
	if _page:
		if tourne:   # l'ancienne page passe dans la coulisse, à la même place
			var ici := _page.get_global_rect()
			corps.remove_child(_page)
			_coulisse.add_child(_page)
			_page.custom_minimum_size = ici.size
			_page.size = ici.size
			_page.global_position = ici.position
			_sortante = _page
		else:
			corps.remove_child(_page)
			_page.queue_free()
	etape = e
	_choix.clear()
	_sommes.clear()
	var sous: String = "Dans quel système ?" if e == 0 else SYSTEMES[0 if systeme == "solaire" else 1][1]
	_sous.visible = true
	Orbite.dire(_titre, "Nouvelle partie" if e == 0 else "Difficulté", not tourne)
	Orbite.dire(_sous, sous, not tourne)
	_page = Kit.pile(20)
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corps.add_child(_page)
	_rang = BoxContainer.new()
	_rang.add_theme_constant_override("separation", 22)
	_rang.size_flags_vertical = Control.SIZE_EXPAND_FILL if e == 0 else Control.SIZE_SHRINK_END
	var groupe := ButtonGroup.new()
	if e == 0:
		_page.add_child(_haut())
		_page.add_child(_rang)
		for s in SYSTEMES:
			var v := Kit.pile(12)
			var a := Apercu.new(Gen.SOL if s[0] == "solaire" else graine)
			a.anime = fx == null or not fx.reduce
			a.custom_minimum_size = Vector2(300, 210)
			a.size_flags_vertical = Control.SIZE_EXPAND_FILL
			v.add_child(a)
			var t := Kit.texte(28, s[1])
			t.add_theme_font_override("font", Kit.police("fort"))
			v.add_child(t)
			v.add_child(Kit.texte(20, s[2], Kit.DOUX, true))
			_carte(v, groupe, choisir_systeme.bind(s[0]), s[0] == systeme)
	else:
		var ciel := ColorRect.new()
		ciel.material = _mat
		ciel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ciel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ciel.resized.connect(func(): _mat.set_shader_parameter("taille", ciel.size))
		_page.add_child(ciel)
		_page.add_child(_rang)
		for i in Parties.DIFFICULTES.size():
			var v := Kit.pile(6)
			var t := Kit.texte(30, Parties.DIFFICULTES[i][0])
			t.add_theme_font_override("font", Kit.police("fort"))
			v.add_child(t)
			var somme := Kit.texte(25, DEPARTS[i][0], Ambiance.ACCENTS[difficulte])
			somme.add_theme_font_override("font", Kit.police("fort"))
			_sommes.append(somme)
			v.add_child(somme)
			v.add_child(Kit.texte(19, DEPARTS[i][1], Kit.DOUX, true))
			_carte(v, groupe, choisir_difficulte.bind(i), i == difficulte)
		_phrase = Kit.texte(23, "", Kit.TEXTE, true)
		_page.add_child(_phrase)
	if pied.get_child_count() == 0:
		pied.add_child(Kit.bouton("", reculer, 240.0, 72.0))
		pied.add_child(Kit.vide_extensible())
		_suivant = Kit.principal(Kit.bouton("", avancer, 260.0, 72.0))
		pied.add_child(_suivant)
	(pied.get_child(0) as Button).text = "Annuler" if e == 0 else "Précédent"
	_suivant.text = "Suivant"
	if e == 1:
		choisir_difficulte(difficulte)
	Kit.focaliser(self)
	for i in _choix.size():   # gauche et droite passent d'une carte à l'autre, même empilées
		_choix[i].focus_neighbor_left = _choix[i].get_path_to(_choix[maxi(i - 1, 0)])
		_choix[i].focus_neighbor_right = _choix[i].get_path_to(_choix[mini(i + 1, _choix.size() - 1)])
	ajuster()
	satellite.visible = false
	_viser(false)
	if tourne:
		defil.clip_contents = etroite() or defil.custom_minimum_size.y < hauteur - 1.0   # tout ne tient pas : on ne montre rien de plus
		satellite.modulate.a = 0.0
		_rotation = Orbite.tourner(_sortante, _page, sens)
		_rotation.tween_property(satellite, "modulate:a", 1.0, 0.25).set_delay(0.5)
		_rotation.finished.connect(_finir)
	if sens != 0:
		_viser_clavier()


## Le satellite dépasse un peu au-dessus des cartes.
func _haut() -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = 2.0
	return c


func _carte(contenu: Control, groupe: ButtonGroup, action: Callable, choisie: bool) -> void:
	var c := Kit.carte_choix(contenu, groupe, action)
	var b: Button = c[1]
	Kit.teinter_choix(b, Ambiance.ACCENTS[difficulte] if etape == 1 else Kit.LIMBE)
	b.button_pressed = choisie
	var fond := (c[0] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	fond.bg_color = Kit.CHOISI if choisie else Kit.CARTE
	b.toggled.connect(func(o: bool): b.create_tween().tween_property(fond, "bg_color", Kit.CHOISI if o else Kit.CARTE, 0.01 if fx and fx.reduce else 0.35))
	b.focus_entered.connect(func():   # au clavier, passer d'une carte à l'autre la choisit
		if b.has_focus(true) and not b.button_pressed:
			b.button_pressed = true
			action.call())
	_rang.add_child(c[0])
	_choix.append(b)


## La lumière glisse d'une difficulté à l'autre.
func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var vite: bool = fx != null and fx.reduce
	var k := 1.0 if vite else 1.0 - exp(-4.2 * dt)
	var but := float(difficulte) if etape == 1 else 1.0
	if absf(_d - but) > 0.001 or teinte != Ambiance.melange(Ambiance.ACCENTS, but):
		_d = but if absf(_d - but) < 0.004 else lerpf(_d, but, k)
		teinte = Ambiance.melange(Ambiance.ACCENTS, _d)
		if not sur_pierre:
			voile.color = Ambiance.melange(Ambiance.VOILES, _d)
		satellite.lumiere = teinte
		_eclairer()
		for l in _sommes:
			l.add_theme_color_override("font_color", teinte)
		if etape == 1:
			for b in _choix:
				for st in ["pressed", "hover_pressed"]:
					var s := b.get_theme_stylebox(st) as StyleBoxFlat
					s.border_color = teinte
					s.bg_color = Color(teinte, 0.03)
	_mat.set_shader_parameter("difficulte", _d)
	_mat.set_shader_parameter("teinte", teinte)
	_mat.set_shader_parameter("anime", 0.0 if vite else 1.0)
	if absf(_pas - etape) > 0.0005 or _pas != float(etape):
		_pas = float(etape) if vite or absf(_pas - etape) < 0.002 else lerpf(_pas, float(etape), 1.0 - exp(-7.0 * dt))
	_anneaux.queue_redraw()


## Deux anneaux reliés par un arc : une petite planète passe de l'un à l'autre.
func _dessiner_anneaux() -> void:
	var y := _anneaux.size.y * 0.5 + 6.0
	var a := Vector2(14.0, y)
	var b := Vector2(_anneaux.size.x - 14.0, y)
	var gris := Color(Kit.DISCRET, 0.7)
	var pts := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		pts.append(a.lerp(b, t) + Vector2(0.0, -13.0 * sin(PI * t)))
	_anneaux.draw_polyline(pts, gris, 2.0, true)
	for p in [a, b]:
		_anneaux.draw_circle(p, 7.0, Kit.FOND)
		_anneaux.draw_arc(p, 7.0, 0.0, TAU, 32, gris, 2.0, true)
	var p := a.lerp(b, _pas) + Vector2(0.0, -13.0 * sin(PI * _pas))
	_anneaux.draw_circle(p, 10.0, teinte, true, -1.0, true)


## Entrée sur la carte déjà choisie : étape suivante.
func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		return
	var f := get_viewport().gui_get_focus_owner()
	if f == null or (f in _choix and (f as Button).button_pressed):
		get_viewport().set_input_as_handled()
		avancer()
