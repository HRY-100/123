extends Control
## Écran d'accueil : le titre, les boutons posés sur une orbite et leurs fenêtres. Un satellite
## suit le bouton visé. Le décor derrière est à part (accueil/accueil.gd) ; ce menu marche aussi
## seul, devant n'importe quelle scène.

const Kit := preload("res://bench/ui/kit.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Reglages := preload("res://bench/ui/reglages.gd")
const Nouvelle := preload("res://bench/ui/nouvelle.gd")
const Charger := preload("res://bench/ui/charger.gd")
const Credits := preload("res://bench/ui/credits.gd")
const Confirmation := preload("res://bench/ui/confirmation.gd")
const Parties := preload("res://bench/parties.gd")
const Camp := preload("res://bench/ages/sauvegarde.gd")
const Ouverture := preload("res://bench/ages/fenetres.gd").Ouverture
const Lien := preload("res://bench/planete/planete_lien.gd")
const Fx := preload("res://bench/ui_fx.gd")
const Orbite := preload("res://bench/ui/orbite.gd")
const Satellite := preload("res://bench/ui/satellite.gd")
const VERSION := "cite-baseline_v1.0-optimisation"   # le même nom dans project.godot
const CORPS_TITRE := 84          # px à 1080 : « Age Of Serenity » tient dans la colonne
const ACCUEIL := "res://bench/accueil/accueil.tscn"
const JEU := "res://bench/game_scene.tscn"
const CAMP := "res://bench/ages/camp.tscn"

signal depart                        # une partie s'ouvre : l'accueil va disparaître

var cfg: ConfigFile                  # réglages ; ceux de la partie si elle en a déjà
var apres_reglage := Callable()      # appelée après chaque changement de réglage
var fx: Fx
var nouvelle: Nouvelle
var charger: Charger
var reglages: Reglages
var credits: Credits
var confirmation: Confirmation
var ouverture: Ouverture             # Âge I : reprendre le camp enregistré, ou recommencer
var boutons := {}                    # nom → Button
var satellite := Satellite.new(Satellite.ARC)
var _vise: Button                    # bouton visé, agrandi
var _arc: Control                    # l'orbite, derrière les boutons
var _fleche := 60.0                  # avancée de l'arc vers la droite
var _colonne: VBoxContainer
var _titre: Label
var _devise: Label
var _liste: VBoxContainer
var _version: Label
var _noir: ColorRect
var _attente: Label
var _derniere := {}
var _parti := false


func _init(c: ConfigFile = null) -> void:
	cfg = c if c else Preferences.charger()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Kit.theme()


func _ready() -> void:
	fx = Fx.new()
	add_child(fx)
	fx.setup(self)
	fx.reduce = not bool(Preferences.lire(cfg, "animations", true))
	# Voile sombre à gauche : le décor reste visible à droite.
	var voile := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.014, 0.018, 0.037, 0.88))
	g.set_color(1, Color(0.014, 0.018, 0.037, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 1024
	gt.height = 1
	gt.fill_to = Vector2(1.0, 0.0)
	voile.texture = gt
	voile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	voile.stretch_mode = TextureRect.STRETCH_SCALE
	voile.anchor_right = 0.62
	voile.anchor_bottom = 1.0
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)
	_colonne = Kit.pile(30)
	_colonne.anchor_bottom = 1.0
	_colonne.alignment = BoxContainer.ALIGNMENT_CENTER
	_colonne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_colonne)
	var tete := Kit.pile(2)
	_titre = Kit.titre(CORPS_TITRE, "Age Of Serenity")
	tete.add_child(_titre)
	_devise = Kit.texte(27, "Bâtissez, gérez, flânez dans votre ville.", Kit.DOUX)
	tete.add_child(_devise)
	_colonne.add_child(tete)
	_liste = Kit.pile(0)
	_colonne.add_child(_liste)
	_arc = Control.new()
	_arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arc.draw.connect(_dessiner_arc)
	add_child(_arc)
	satellite.fx = fx
	satellite.liste = _liste
	satellite.courbe = courbe
	satellite.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(satellite)
	_liste.sort_children.connect(_poser_sur_arc)
	for b in [["Continuer", "play", continuer], ["Âge I : le camp", "tente", ouvrir_camp], ["Nouvelle partie", "planete", func(): nouvelle.ouvrir()], ["Charger une partie", "folder", func(): charger.ouvrir()],
			["Paramètres", "gear", func(): reglages.ouvrir()], ["Crédits", "groupe", func(): credits.ouvrir()], ["Quitter", "quitter", quitter]]:
		_liste.add_child(_bouton(b[0], b[1], b[2]))
	_version = Kit.texte(18, VERSION + " · Godot 4.7", Color(1, 1, 1, 0.6))
	_version.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	_version.add_theme_constant_override("shadow_outline_size", 6)
	_version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_version)
	nouvelle = Nouvelle.new()
	charger = Charger.new()
	reglages = Reglages.new(func(k, d): return Preferences.lire(cfg, k, d), _regler)
	credits = Credits.new()
	confirmation = Confirmation.new()
	ouverture = Ouverture.new()
	for f in [nouvelle, charger, reglages, credits, confirmation, ouverture]:
		f.fx = fx
		add_child(f)
		f.visibility_changed.connect(_fenetre_changee)
	charger.confirmation = confirmation
	charger.fermee.connect(rafraichir)
	nouvelle.lancee.connect(func(s: String, d: int, g_: int): partir(func(): return Parties.reprise(Parties.creer(s, d, g_))))
	charger.partie_choisie.connect(reprendre)
	ouverture.choisi.connect(_partir_au_camp)
	charger.ville_choisie.connect(_charger_ville)
	_noir = ColorRect.new()
	_noir.color = Color(0, 0, 0, 0)
	_noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_noir)
	_attente = Kit.texte(28, "Ouverture…", Kit.DOUX)
	_attente.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_attente.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_attente.visible = false
	add_child(_attente)
	resized.connect(_adapter)
	_adapter()
	rafraichir()
	if not fx.reduce:   # l'entrée en scène : le titre se lève, puis les boutons un par un
		Orbite.lever_contenu([_titre, _devise] + _liste.get_children(), 0.35)
		for c in [_arc, satellite]:
			c.modulate.a = 0.0
			c.create_tween().tween_property(c, "modulate:a", 1.0, 0.9).set_delay(0.7)
	_viser.call_deferred(_premier())


func _bouton(nom: String, icone: String, action: Callable) -> Button:
	var b := Kit.bouton(nom, action)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, Kit.cadre(Kit.RIEN, Kit.ROND, Kit.RIEN, 8))
	b.add_theme_font_override("font", Kit.police())
	b.add_theme_color_override("font_color", Color(0.835, 0.847, 0.878))
	fx.set_icon(b, icone, 28)
	b.add_theme_constant_override("h_separation", 16)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.offset_transform_pivot_ratio = Vector2(0.0, 0.5)
	b.mouse_entered.connect(_viser.bind(b))
	b.focus_entered.connect(_viser.bind(b))
	boutons[nom] = b
	return b


## Premier bouton utilisable : « Continuer », ou « Nouvelle partie » sans partie enregistrée.
func _premier() -> Button:
	return boutons["Nouvelle partie" if boutons["Continuer"].disabled else "Continuer"]


## Le satellite passe à ce bouton ; son texte s'avance et grandit, l'ancien reprend sa taille.
func _viser(b: Button) -> void:
	if b.disabled:
		return
	if not b.has_focus() and b.is_inside_tree() and not fenetre_ouverte():
		b.grab_focus(true)   # les flèches partent de là ; l'anneau attend la première touche
	if b == _vise:
		return
	for x in [_vise, b]:
		if x:
			var ici: bool = x == b
			x.add_theme_color_override("font_color", Color.WHITE if ici else Color(0.835, 0.847, 0.878))
			var tw: Tween = Orbite.elan(x, false)
			var d := 0.01 if fx.reduce else 0.35
			tw.tween_property(x, "offset_transform_scale", Vector2.ONE * (1.1 if ici else 1.0), d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(x, "offset_transform_position", Vector2(14.0 if ici else 0.0, 0.0), d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(x, "modulate:a", 1.0, d)
	_vise = b
	satellite.viser(b)


# --- L'orbite ----------------------------------------------------------------------------

## Abscisse de l'orbite à la hauteur y, dans le repère de la liste : un arc de cercle.
func courbe(y: float) -> float:
	var h := maxf(1.0, _liste.size.y * 0.5 + 60.0)
	var r := (h * h + _fleche * _fleche) / (2.0 * _fleche)
	var d := clampf(y - _liste.size.y * 0.5, -h, h)
	return _fleche - (r - sqrt(maxf(0.0, r * r - d * d))) - 22.0


## Chaque bouton commence juste à droite de l'arc.
func _poser_sur_arc() -> void:
	for n in boutons:
		var b: Button = boutons[n]
		var x := courbe(b.position.y + b.size.y * 0.5) + 34.0
		if absf(b.get_theme_stylebox("normal").content_margin_left - x) > 0.5:
			for st in ["normal", "hover", "pressed", "disabled"]:
				b.get_theme_stylebox(st).content_margin_left = maxf(6.0, x)
				b.get_theme_stylebox(st).content_margin_right = 26.0
			b.set_meta("gauche", maxf(0.0, x - 18.0))
	_arc.position = _liste.get_global_rect().position - get_global_rect().position
	_arc.queue_redraw()


func _dessiner_arc() -> void:
	var pts := PackedVector2Array()
	var cs := PackedColorArray()
	var h := _liste.size.y + 120.0
	for i in 61:
		var y := -60.0 + h * i / 60.0
		pts.append(Vector2(courbe(y), y))
		cs.append(Color(0.84, 0.91, 1.0, 0.42 * smoothstep(0.0, 0.16, i / 60.0) * smoothstep(1.0, 0.84, i / 60.0)))
	_arc.draw_polyline_colors(pts, cs, 2.0, true)


func fenetre_ouverte() -> bool:
	for f in [nouvelle, charger, reglages, credits, confirmation, ouverture]:
		if f and f.visible:
			return true
	return false


## Une fenêtre est ouverte : le menu reste derrière le voile, sans clavier ; il le reprend après.
func _fenetre_changee() -> void:
	var o := fenetre_ouverte()
	_colonne.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if o else Control.FOCUS_BEHAVIOR_INHERITED
	if not o and _vise and not _parti and is_inside_tree():
		_vise.grab_focus(true)


## Tailles selon la place : la colonne tient toujours entière à l'écran.
func _adapter() -> void:
	var vu := size
	if vu.y <= 0.0:
		return
	var k := clampf(vu.y / 1080.0, 0.70, 1.15)
	var marge := clampf(vu.x * 0.06, 48.0, 150.0)
	_colonne.offset_left = marge
	_colonne.offset_right = marge + minf(780.0 * maxf(k, 0.85), vu.x - 2.0 * marge)
	_titre.add_theme_font_size_override("font_size", int(CORPS_TITRE * k))
	_fleche = 74.0 * k
	_devise.add_theme_font_size_override("font_size", int(27 * maxf(k, 0.8)))
	_colonne.add_theme_constant_override("separation", int(34 * k))
	for n in boutons:
		var b: Button = boutons[n]
		b.custom_minimum_size.y = 74.0 * k
		b.add_theme_font_size_override("font_size", int(30 * maxf(k, 0.85)))
	_borner()


## « Continuer » dit ce qu'il reprend ; sans partie enregistrée, il est grisé.
func rafraichir() -> void:
	_derniere = Parties.derniere()
	var b: Button = boutons["Continuer"]
	b.disabled = _derniere.is_empty()
	b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
	b.text = "Continuer"
	b.tooltip_text = ""
	if not _derniere.is_empty():
		b.text = "Continuer  ·  %s" % _derniere.texte
		b.tooltip_text = str(_derniere.texte)
	_borner()
	if _vise and _vise.disabled:
		_viser(_premier())


## Un nom de partie trop long est coupé au bord de la colonne.
func _borner() -> void:
	var b: Button = boutons["Continuer"]
	b.clip_text = false
	var trop := b.get_combined_minimum_size().x > _colonne.offset_right - _colonne.offset_left
	b.clip_text = trop
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if trop else TextServer.OVERRUN_NO_TRIMMING
	b.size_flags_horizontal = Control.SIZE_FILL if trop else Control.SIZE_SHRINK_BEGIN


func continuer() -> void:
	if _derniere.has("partie"):
		reprendre(_derniere.partie)
	elif _derniere.has("sauvegarde"):
		_charger_ville(int(_derniere.sauvegarde.slot))


## Ouvre une partie là où elle en était.
func reprendre(p: Dictionary) -> void:
	if not Parties.existe(p):
		confirmation.demander("Partie introuvable", "Son dossier n'existe plus.", "Fermer", rafraichir, false)
		return
	partir(func(): return Parties.reprise(Parties.courante) if Parties.ouvrir(p) else [{}, ACCUEIL])


func _charger_ville(slot: int) -> void:
	partir(func(): return [{"action": "charger", "slot": slot}, JEU])


## Âge I : le camp a sa propre sauvegarde. Sans camp enregistré, il commence aussitôt.
func ouvrir_camp() -> void:
	var d := Camp.lire()
	if d.is_empty():
		_partir_au_camp(false)
	else:
		ouverture.proposer(d)


func _partir_au_camp(suite: bool) -> void:
	partir(func(): return [{"action": "reprendre"} if suite else {"action": "nouveau", "graine": randi() % 1000000}, CAMP])


## « Départ » : les étoiles s'étirent jusqu'au noir, puis la scène suivante. preparer() →
## [demande, scène] : appelé une fois le décor parti, car il change le dossier où sont lues les
## villes.
func partir(preparer: Callable) -> void:
	if _parti:
		return
	_parti = true
	_noir.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	if fx.reduce:
		tw.tween_property(_noir, "color:a", 1.0, 0.13)
	else:
		var m := Orbite.matiere(Orbite.ETOILES)
		m.set_shader_parameter("ratio", size.x / maxf(1.0, size.y))
		_noir.material = m
		tw.tween_method(func(t: float): m.set_shader_parameter("t", t), 0.0, 1.0, Orbite.DEPART)
	await tw.finished
	_noir.material = null
	_noir.color = Color(0.004, 0.006, 0.012)
	_attente.visible = true
	depart.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var r: Array = preparer.call()
	Lien.demande = r[0]
	get_tree().change_scene_to_file(r[1])


func quitter() -> void:
	get_tree().quit()


func _regler(cle: String, valeur) -> void:
	cfg.load(Preferences.chemin)   # le jeu y note aussi le niveau de qualité
	cfg.set_value("jeu", cle, valeur)
	cfg.save(Preferences.chemin)
	Preferences.appliquer(cfg, get_tree().root)
	fx.reduce = not bool(Preferences.lire(cfg, "animations", true))
	if apres_reglage.is_valid():
		apres_reglage.call()
