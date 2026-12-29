extends Node
## Animations et retours visuels de l'interface : effets de tous les boutons (survol, focus,
## clic : ui/effets_boutons.gd), entrées des panneaux, compteurs animés, pulsations d'alerte,
## jeu d'icônes vectorielles. Les fenêtres ont leurs mouvements à part (ui/orbite.gd).
## Tout passe par des Tween sur modulate, scale et position (pas de recalcul de mise en page),
## et le réglage « Animations : réduites » coupe tout mouvement.

const Effets := preload("res://bench/ui/effets_boutons.gd")
const Kit := preload("res://bench/ui/kit.gd")

var game
var _appui := Vector2.ZERO         # dernier point touché, et quand (ms)
var _appui_t := -100000
var reduce := false          # animations réduites (réglage)
var _icons := {}             # cache des icônes rendues


func setup(g) -> void:
	game = g
	# Tout bouton ajouté à l'interface reçoit son retour au toucher, une seule fois.
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.has_meta("fx") and game.is_ancestor_of(n):   # pas ceux d'une autre scène : elle peut durer plus longtemps
		n.set_meta("fx", true)
		var b := n as BaseButton
		b.button_down.connect(_press.bind(b))
		b.button_up.connect(_release.bind(b))
		b.mouse_entered.connect(_approche.bind(b))
		b.focus_entered.connect(_approche.bind(b))


## Effets du bouton, créés à la première approche.
func _approche(b: BaseButton) -> void:
	if not is_instance_valid(b) or b.disabled:
		return
	effets(b).reveiller()


func effets(b: BaseButton) -> Effets:
	if not b.has_meta("fx_effets"):
		var e := Effets.new(b, self)
		b.add_child(e, false, Node.INTERNAL_MODE_BACK)
		b.set_meta("fx_effets", e)
	return b.get_meta("fx_effets")


## Point d'où part une fenêtre : le bouton qu'on vient de toucher, sinon le milieu.
func origine(milieu: Vector2) -> Vector2:
	return _appui if Time.get_ticks_msec() - _appui_t < 1200 else milieu


# --- Briques ---------------------------------------------------------------------------

func dur(s: float) -> float:
	return 0.0 if reduce else s


func arreter(c: Node, key: String) -> void:
	if c.has_meta(key):
		var old = c.get_meta(key)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()


func _tween(c: Node, key: String) -> Tween:
	arreter(c, key)
	var tw := c.create_tween()
	c.set_meta(key, tw)
	return tw


func _center_pivot(c: Control) -> void:
	c.pivot_offset = c.size * 0.5


## Bouton enfoncé : une onde part du point touché et le bouton se rétrécit (0,06 s) ; relâché :
## retour souple. Un grand bouton se rétrécit moins.
func _press(b: Control) -> void:
	if not is_instance_valid(b):
		return
	var r := Rect2(Vector2.ZERO, b.size)
	var p := b.get_local_mouse_position()
	if not r.has_point(p) or (b.has_focus(true) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		p = r.get_center()   # appuyé au clavier
	_appui = b.get_global_transform() * p
	_appui_t = Time.get_ticks_msec()
	if reduce:
		return
	effets(b as BaseButton).onde(p)
	_center_pivot(b)
	var tw := _tween(b, "fx_press")
	tw.tween_property(b, "scale", Vector2.ONE * (1.0 - clampf(12.0 / maxf(b.size.x, 1.0), 0.012, 0.05)), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _release(b: Control) -> void:
	if not is_instance_valid(b):
		return
	if reduce:
		b.scale = Vector2.ONE
		return
	var tw := _tween(b, "fx_press")
	tw.tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Apparition progressive : fondu et léger grossissement, avec un délai pour l'effet cascade.
func appear(c: CanvasItem, delay := 0.0, from_scale := 0.97) -> void:
	if not is_instance_valid(c):
		return
	if reduce:
		c.modulate.a = 1.0
		return
	c.modulate.a = 0.0
	if c is Control:
		(c as Control).scale = Vector2(from_scale, from_scale)
	_appear_later.call_deferred(c, delay, from_scale)


func _appear_later(c: CanvasItem, delay: float, from_scale: float) -> void:
	if not is_instance_valid(c):
		return
	if c is Control:
		_center_pivot(c as Control)
	var tw := _tween(c, "fx_appear")
	tw.set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.22).set_delay(delay)
	if c is Control and from_scale != 1.0:
		tw.tween_property(c, "scale", Vector2.ONE, 0.28).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Cascade : chaque enfant apparaît 30 ms après le précédent (au plus 12 décalages).
func stagger(parent: Node, step := 0.03, start := 0.0) -> void:
	var i := 0
	for ch in parent.get_children():
		if ch is CanvasItem and (ch as CanvasItem).visible:
			appear(ch, start + step * mini(i, 12), 0.98)
			i += 1


## Entrée d'un panneau : glisse depuis un côté (dx, dy) en fondu.
func slide_in(c: Control, dx: float, dy: float) -> void:
	if reduce or not is_instance_valid(c):
		c.modulate.a = 1.0
		return
	# Décalage à l'écran seulement : la mise en page garde la main sur la place du panneau.
	c.modulate.a = 0.0
	c.offset_transform_enabled = true
	c.offset_transform_position = Vector2(dx, dy)
	var tw := _tween(c, "fx_slide")
	tw.set_parallel(true)
	tw.tween_property(c, "offset_transform_position", Vector2.ZERO, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.2)


## Modale : grossit légèrement depuis 94 % en fondu.
func pop_in(c: Control) -> void:
	appear(c, 0.0, 0.94)


func _on_panel_shown(c: Control, kind: String, box: Node) -> void:
	if not c.is_visible_in_tree():
		return
	match kind:
		"left": slide_in(c, -60.0, 0.0)
		"right": slide_in(c, 60.0, 0.0)
		"down": slide_in(c, 0.0, -30.0)
		"up": slide_in(c, 0.0, 40.0)
		"fade": appear(c, 0.0, 1.0)
		_: pop_in(c)
	if box:
		stagger(box, 0.025, 0.05)


## Pulsation d'attention (alerte, nouvelle demande).
func pulse(c: Control, times := 2) -> void:
	if reduce or not is_instance_valid(c):
		return
	_center_pivot(c)
	var tw := _tween(c, "fx_pulse")
	for _i in times:
		tw.tween_property(c, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_SINE)
		tw.tween_property(c, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)


## Compteur animé (argent, habitants) : défile de l'ancienne à la nouvelle valeur.
func count(l: Label, from: float, to: float, fmt: Callable) -> void:
	if reduce or absf(to - from) < 1.0:
		l.text = fmt.call(to)
		return
	var tw := _tween(l, "fx_count")
	tw.tween_method(func(v: float): l.text = fmt.call(v), from, to, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Barre de progression qui se remplit.
func fill(pb: Range, to: float) -> void:
	if reduce:
		pb.value = to
		return
	pb.value = 0.0
	var tw := _tween(pb, "fx_fill")
	tw.tween_property(pb, "value", to, 0.6).set_delay(0.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Bouton en cours d'action : libellé d'attente, désactivé ; done() rétablit.
func busy(b: Button, text: String) -> void:
	if not b.has_meta("fx_label"):
		b.set_meta("fx_label", b.text)
	b.text = text
	b.disabled = true


func done(b: Button) -> void:
	if is_instance_valid(b) and b.has_meta("fx_label"):
		b.text = str(b.get_meta("fx_label"))
		b.remove_meta("fx_label")
		b.disabled = false


# --- Icônes (tracés au trait, 24 × 24, rendues en texture) --------------------------------

const ICON_PATHS := {
	"engrenage": "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8z M12 2v3 M12 19v3 M2 12h3 M19 12h3 M5 5l2 2 M17 17l2 2 M19 5l-2 2 M7 17l-2 2",
	"fabrique": "M2 21h20 M4 21V11l8-5 8 5v10 M8.500 21v-6l1.500-2.500h4l1.500 2.500v6 M16.500 8.500V3H19v7",
	"commande": "M5 3h11l3 3v15H5z M8.500 8.500h7 M8.500 12.500h7 M9 17l2 2 4.500-4.500",
	"manufacture": "M3 21V10l5-4 5 4v11 M13 21V13l4-3 4 3v8 M2 21h20 M6 21v-4h4v4 M6 12h4 M16 17h2 M8 6V3",
	"boussole": "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z M15.5 8.5l-2 5-5 2 2-5z",
	"galion": "M3 15h18l-3 6H7z M3 15l-1-4 M21 15l1-5 M9 15V3 M16 15V5 M5 5q5 2 4 6H5 M12 6q5 1 4 5h-3 M9 3l3 1",
	"coffre": "M3 11q0-6 5-6h8q5 0 5 6v8H3z M3 11h18 M10 9h4v5h-4z M6 5v14 M18 5v14",
	"immeuble": "M5 21V7l7-4 7 4v14z M3 21h18 M9 9h1 M14 9h1 M9 13h1 M14 13h1 M10 21v-4h4v4",
	"fer": "M2 18l3-6h6l3 6z M12 18l3-6h5l3 6z M7 12l3-6h6l3 6",
	"charbon": "M4 19l1-7 5-4 4 2 5 1 1 8z M10 8l1 6 M14 10l-3 4-6-2 M11 14l3 5 M19 11l-4 4",
	"camera": "M3 8h4l2-3h6l2 3h4v11H3z M12 17a4 4 0 1 0 0-8 4 4 0 0 0 0 8",
	"road": "M8 3L4 21 M16 3l4 18 M12 4v3 M12 10v3 M12 16v3",
	"home": "M4 11l8-7 8 7 M6 9.5V20h12V9.5 M10 20v-6h4v6",
	"shop": "M4 9l1.5-5h13L20 9 M4 9h16v2a3 3 0 0 1-6 0 3 3 0 0 1-4 0 3 3 0 0 1-6 0z M5 13v7h14v-7 M10 20v-4h4v4",
	"office": "M5 21V4h10v17 M15 9h4v12 M3 21h18 M8 7h4 M8 11h4 M8 15h4",
	"factory": "M3 21V11l5 3V11l5 3V7l4-3v17z M3 21h18 M17 21V4h3v17",
	"farm": "M12 21V10 M12 10c0-3 2-6 6-6 0 4-3 6-6 6z M12 14c0-3-2-5-6-5 0 4 3 5 6 5z M5 21h14",
	"eraser": "M19 20H8l-4-4 10-10 6 6-7 7 M14 6l6 6",
	"service": "M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z M12 9v6 M9 12h6",
	"park": "M12 21v-5 M8 16h8l-4-7-4 7z M7 12h10l-5-8-5 8z",
	"bus": "M5 17V6a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v11 M5 12h14 M5 17h14 M7 17v3 M17 17v3 M8 8h8",
	"defense": "M4 21V8h3v2h3V8h4v2h3V8h3v13z M10 21v-5a2 2 0 0 1 4 0v5 M12 8V3h5l-1.500 1.750L17 6.500h-5",
	"gestion": "M4 20V10 M10 20V4 M16 20v-7 M22 20H2",
	"layers": "M12 3l9 5-9 5-9-5z M3 13l9 5 9-5",
	"weather": "M7 18h10a4 4 0 0 0 0-8 6 6 0 0 0-11.5 1.5A3.3 3.3 0 0 0 7 18z",
	"walk": "M13 4a1.5 1.5 0 1 0 0 .1 M10 21l2-6 3 3v4 M12 15l-1-6 4 1 2 3 M11 9l-3 2v3",
	"undo": "M9 14L4 9l5-5 M4 9h10a6 6 0 0 1 0 12h-3",
	"bulb": "M9 18h6 M10 21h4 M12 3a6 6 0 0 0-4 10.5c1 1 1 2 1 2.5h6c0-.5 0-1.5 1-2.5A6 6 0 0 0 12 3z",
	"flag": "M5 21V4 M5 4h11l-2 4 2 4H5",
	"news": "M4 5h13v14a1 1 0 0 0 1 1H6a2 2 0 0 1-2-2z M17 9h3v10a1 1 0 0 1-2 0 M7 9h7 M7 13h7 M7 17h4",
	"menu": "M4 7h16 M4 12h16 M4 17h16",
	"close": "M6 6l12 12 M18 6L6 18",
	"search": "M10.5 17a6.5 6.5 0 1 0 0-13 6.5 6.5 0 0 0 0 13z M20 20l-4.8-4.8",
	"save": "M5 4h11l3 3v13H5z M8 4v5h7V4 M8 20v-6h8v6",
	"folder": "M3 7v12h18V9h-9l-2-2z",
	"gear": "M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z M19 12l2-1-1-3-2 .2-1.3-1.3.2-2-3-1-1 2h-1.8l-1-2-3 1 .2 2L6 7.2 4 7 3 10l2 1v2l-2 1 1 3 2-.2 1.3 1.3-.2 2 3 1 1-2h1.8l1 2 3-1-.2-2 1.3-1.3 2 .2 1-3-2-1z",
	"trash": "M4 7h16 M10 11v6 M14 11v6 M6 7l1 13h10l1-13 M9 7V4h6v3",
	"check": "M5 12l5 5L20 7",
	"alert": "M12 4l9 16H3z M12 10v4 M12 17v.5",
	"info": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z M12 11v6 M12 7.5v.5",
	"play": "M8 5l11 7-11 7z",
	"pause": "M8 5v14 M16 5v14",
	"target": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z M12 16a4 4 0 1 0 0-8 4 4 0 0 0 0 8z M12 12v.1",
	"arrow_up": "M12 19V5 M6 11l6-6 6 6",
	"chev_down": "M6 9l6 6 6-6",
	"ecran": "M3 5h18v11H3z M8 20h8 M12 16v4",
	"image": "M4 5h16v14H4z M4 16l5-5 4 4 3-3 4 4 M15.5 9a1 1 0 1 0 0 .1",
	"son": "M4 10v4h4l5 4V6l-5 4z M16 9a4 4 0 0 1 0 6 M18.5 6.5a8 8 0 0 1 0 11",
	"planete": "M12 18a6 6 0 1 0 0-12 6 6 0 0 0 0 12z M6.5 14.5C3 17 2 19 3 20c2 1.500 8-2 12-6s7-9 6-10.500c-1-1-3 0-5.500 2.500",
	"groupe": "M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6z M3 20c0-3.500 2.500-6 6-6s6 2.500 6 6 M16 5.500a3 3 0 0 1 0 5.500 M17.500 14.500c2.300.8 3.500 3 3.500 5.500",
	"quitter": "M14 4H5v16h9 M10 12h11 M17 8l4 4-4 4",
	"elec": "M13 3L5 14h6l-1 7 8-11h-6z",
	"eau": "M12 3c4 5 6 8 6 11a6 6 0 0 1-12 0c0-3 2-6 6-11z",
	"vagues": "M3 8c3-3 6 3 9 0s6 3 9 0 M3 15c3-3 6 3 9 0s6 3 9 0",
	"sante": "M9 4h6v5h5v6h-5v5H9v-5H4V9h5z",
	"ecole": "M3 9l9-5 9 5-9 5z M7 11.500V16c3 2.500 7 2.500 10 0v-4.500 M21 9v6",
	"feu": "M12 3c1 4 5 5 5 10a5 5 0 0 1-10 0c0-2 1-3 2-4 0 2 1 3 2 3 1-3-1-5 1-9z M7 21h10",
	"argent": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z M15.500 9a4 4 0 1 0 0 6 M7 11h6 M7 13.500h6",
	"moral": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z M8.500 14c2 2.500 5 2.500 7 0 M9 9.500v.5 M15 9.500v.5",
	"travail": "M4 8h16v11H4z M9 8V5h6v3 M4 13h16",
	"epingle": "M9 4h6l-1 6 3 3H7l3-3z M12 13v7",
	"plus": "M12 5v14 M5 12h14",
	"moins": "M5 12h14",
	"regler": "M4 7h10 M18 7h2 M16 5v4 M4 17h2 M10 17h10 M8 15v4",
	"demi": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z M12 3v18",
	"liste": "M9 6h11 M9 12h11 M9 18h11 M4 6h.1 M4 12h.1 M4 18h.1",
	"chev_droite": "M9 6l6 6-6 6",
	"chev_gauche": "M15 6l-6 6 6 6",
	"arrow_down": "M12 5v14 M6 13l6 6 6-6",
	# Âge I (bench/ages)
	"viande": "M20.500 9.500a6.500 6.500 0 0 0-6-6.500C10 3 7 7 7 11c0 1.500.400 2.600 1 3.300L5.300 17a2 2 0 1 0-2 3.200 2 2 0 1 0 3.200-2L9.200 15.500c.800.600 1.800 1 3.300 1 4 0 8-3 8-7z M13 6.500c-1.500.500-2.500 1.800-2.700 3.300",
	"baies": "M8 20a3.500 3.500 0 1 0 0-7 3.500 3.500 0 0 0 0 7z M16.500 18a3.500 3.500 0 1 0 0-7 3.500 3.500 0 0 0 0 7z M8 13c0-4 2-7 6-9 M16 11c0-3-1-5-2-7 M14 4c2-1 4-1 6 1-2 1.500-4 1-6-1z",
	"poisson": "M3 12c4-6 10-6 14-1l4-3v8l-4-3c-4 5-10 5-14-1z M7.500 11v.5",
	"bois": "M4 9.500a2.500 3.500 0 1 0 5 0 2.500 3.500 0 1 0-5 0z M6.500 6H18a2.500 3.500 0 0 1 0 7H6.500 M6 17h12 M8 20.500h9 M11 9.500h5",
	"pierre": "M4 18l2-8 6-5 6 4 3 9z M6 10l6 3 6-4 M12 13l-1 5",
	"echange": "M4 8h14l-4-4 M20 16H6l4 4",
	"tente": "M3 20L12 4l9 16z M12 11l-4 9 M12 11l4 9 M10.500 2.500L12 4l1.500-1.500",
	"oisif": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z M12 7v5l3.500 2",
	"stop": "M7 7h10v10H7z",
	"clavier": "M3 7h18v11H3z M7 10.500h.1 M10.500 10.500h.1 M14 10.500h.1 M17.500 10.500h.1 M8 14.500h8",
	"batir": "M12 4h5l3 3v3l-2 1-6-6z M13.500 8.500L4 18l2 2 9.500-9.500",
	"hache": "M5 21L15 8 M12.500 4.500c4-1.500 7.500.5 8.500 5l-5 2.500-5-4z",
	"houe": "M4 21L16 6 M13 3l8 6-2 4c-1-3-3-5-7-5.500z",
	"lance": "M3 21L17 7 M14.500 4.500L21 3l-1.500 6.500-3 .5-2.500-2.500z",
	"bouclier": "M12 3l8 2.500v6c0 5-3.500 8-8 9.500-4.500-1.500-8-4.500-8-9.500v-6z M12 7v10 M8 11h8",
	"fronde": "M4 4c1 5 3 8 7 10 M8 3c0 5 2 8 6 9 M11 14c0-2 1.500-3 3-2 M15.500 12.500a3.500 3.500 0 1 0 .01 0z",
	"massue": "M4 21L11 12 M10 11c1-4 4-7 8-8 3 0 3.500 3 2 6-2 3-5 5-8 4.500z M15 6l1 1.500 M18 8.500l-1.500-.5",
	"zone": "M3 4h18v16H3z M3 12h18 M9 4v8 M15 4v8 M12 12v8",
	"formation": "M5 21V8h3v13z M10.500 21V8h3v13z M16 21V8h3v13z M6.500 8V3 M12 8V3 M17.500 8V3",
	"epee": "M20 4L9.500 14.500 M20 4l-1 4-7.500 7.500-3-3L16 5z M6.500 12.500l5 5 M8.500 15.500L4 20",
	"hoplite": "M12 3c5 0 7.500 3.500 7.500 8v9h-4.500v-6.500l1-2.500h-3V9h-2v2H8l1 2.500V20H4.500v-9c0-4.500 2.500-8 7.500-8z",
	"belier": "M3 9h18 M5 9L8 4h8l3 5 M3 13h15l3 1.500L18 16H3z M7 9v4 M16 9v4 M7 21a2 2 0 1 0 0-4 2 2 0 0 0 0 4z M16 21a2 2 0 1 0 0-4 2 2 0 0 0 0 4z",
	"ligne": "M4 9.500a1.500 1.500 0 1 0 .01 0z M9.300 9.500a1.500 1.500 0 1 0 .01 0z M14.700 9.500a1.500 1.500 0 1 0 .01 0z M20 9.500a1.500 1.500 0 1 0 .01 0z M4 5.500h16",
	"colonne": "M12 8a1.500 1.500 0 1 0 .01 0z M12 13a1.500 1.500 0 1 0 .01 0z M12 18a1.500 1.500 0 1 0 .01 0z M8.500 5.500L12 2l3.500 3.500",
	"carre": "M4 4h16v16H4z M9 7.500a1.500 1.500 0 1 0 .01 0z M15 7.500a1.500 1.500 0 1 0 .01 0z M9 13.500a1.500 1.500 0 1 0 .01 0z M15 13.500a1.500 1.500 0 1 0 .01 0z",
	"repaire": "M3 21V10l2-3 2 3 2-3 2 3 2-3 2 3 2-3 2 3 2-3v14z M10 21v-5h4v5 M12 7V2l4 1.500L12 5",
	"arc": "M5 3c10 1 15 6 16 16 M5 3l16 16 M3 21L14 10 M9.500 10H14v4.500",
	"panier": "M4 10h16l-2 10H6z M7 10c0-4 2-6 5-6s5 2 5 6 M9.500 13.500v3.500 M14.500 13.500v3.500",
	"parole": "M4 5h16v11h-9l-5 4v-4H4z M8 9h8 M8 12h5",
	"oeil": "M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z",
	"piege": "M12 2v6 M12 8a5 5.500 0 1 0 .1 0z M4 21.500h16",
	"chevre": "M8.500 9C4 8.500 3 5 4 2c1 2.500 3 3.500 5.500 4 M15.500 9C20 8.500 21 5 20 2c-1 2.500-3 3.500-5.500 4 M8 8h8l-1.500 8.500L12 21l-2.500-4.500z M10.500 11.500h.1 M13.500 11.500h.1",
	"troupeau": "M2 15a3 3 0 0 1 3-3h5a3 3 0 0 1 3 3v2H2z M4 17v4 M11 17v4 M13 13.500l3.500-2 .5 3 M11 8a2.500 2.500 0 0 1 2.500-2.500h5A2.500 2.500 0 0 1 21 8v2 M21 8l1.500-2",
	"enclos": "M4 5v16 M12 5v16 M20 5v16 M2 10h20 M2 15.500h20",
	"prairie": "M5 21c0-5-1-8-3-10 M9 21c0-6-.500-10-2-14 M12.500 21c0-5 1-8 3-11 M16 21c0-6 1-9 3-13 M20 21c0-3 .5-5 2-7",
	"naissance": "M12 20.500s-8-4.500-8-10.500a4.300 4.300 0 0 1 8-2.200A4.300 4.300 0 0 1 20 10c0 6-8 10.500-8 10.500z",
	"feuille": "M5 19C4 10 10 4 20 4c0 10-6 16-15 15z M3 21l9-9",
	"graine": "M12 21c-4-2-6-6-6-10 0-4 3-7 6-8 3 1 6 4 6 8 0 4-2 8-6 10z M12 8v8",
	"epi": "M12 22V9 M12 9c-2-1-3-3-2-7 2 1 4 4 2 7z M12 14c-3 0-4.500-1.500-5-5 3 0 5 2 5 5z M12 14c3 0 4.500-1.500 5-5-3 0-5 2-5 5z M12 19c-3 0-4.500-1.500-5-5 3 0 5 2 5 5z M12 19c3 0 4.500-1.500 5-5-3 0-5 2-5 5z",
	"cycle": "M20 11a8 8 0 0 0-14-4L4 9 M4 4v5h5 M4 13a8 8 0 0 0 14 4l2-2 M20 20v-5h-5",
	"evolutions": "M10 3h4v4h-4z M3 16h4v4H3z M10 16h4v4h-4z M17 16h4v4h-4z M12 7v9 M5 16v-4h14v4",
	"acquis": "M4.500 12.500l5 5 10-11",
	# Âge II
	"brique": "M3 5h18v14H3z M3 12h18 M9 5v7 M15.500 12v7",
	"sceau": "M8 3h8v9H8z M8 6.500h8 M5 16h14v5H5z M12 12v4",
	"poterie": "M9 3h6 M9.500 3v3C5.500 8 4.500 11 4.500 13.500 4.500 17.500 7 20 9 21h6c2-1 4.500-3.500 4.500-7.500 0-2.500-1-5.500-5-7.500V3 M5 12.500h14",
	"tissu": "M4 4h16v12H4z M4 8h16 M4 12h16 M9.300 4v12 M14.700 4v12 M6 16v4 M12 16v4 M18 16v4",
	"cuivre": "M2 20l2-7h6l2 7z M12 20l2-7h6l2 7z M7 12l2-7h6l2 7z",
	"compte": "M5 3h14v18H5z M9 7.500h.1 M12 7.500h3.500 M9 12h.1 M12 12h3.500 M9 16.500h.1 M12 16.500h3.500",
	"bateau": "M2 14h20l-3.500 6h-13z M12 14V3 M12 4l6 7h-6",
	"chariot": "M9 6h13v7H9z M14 20.500a3 3 0 1 0 0-6 3 3 0 0 0 0 6z M9 11L2 14",
	"maillet": "M8 3h9v7H8z M12.500 10v11",
	"palissade": "M3 21V7l2.300-3.500L7.600 7v14z M9.700 21V7L12 3.500 14.300 7v14z M16.400 21V7l2.300-3.500L21 7v14z",
	"or": "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z M12 15.500a3.500 3.500 0 1 0 0-7 3.500 3.500 0 0 0 0 7z",
	# Âge III
	"territoire": "M3 8V3h5 M16 3h5v5 M21 16v5h-5 M8 21H3v-5 M8 17v-5l4-4 4 4v5z",
	"colonnes": "M3 8l9-5 9 5z M3 21h18 M6 8v13 M10 8v13 M14 8v13 M18 8v13",
	"enclume": "M3 6h18v3c-4 0-6 1.500-6 4v2H9v-2C9 10.500 7 9 3 9z M9 15l-2 5h10l-2-5",
	"pieces": "M8.500 8.500a5.500 2.750 0 1 0 0-5.500 5.500 2.750 0 0 0 0 5.500z M3 5.750v9c0 1.500 1.700 2.600 4 2.750 M14 5.750v2.500 M3 10.250c0 1.500 1.700 2.600 4 2.750 M15.500 15a5.500 2.750 0 1 0 0-5.500 5.500 2.750 0 0 0 0 5.500z M10 12.250v6c0 1.500 2.500 2.750 5.500 2.750s5.500-1.250 5.500-2.750v-6",
	"rouleau": "M18 17V3H5.500A2.500 2.500 0 0 0 3 5.500V8h5 M8 5.500V18a3 3 0 0 0 3 3h8a2.500 2.500 0 0 0 2.500-2.500V17H13v1.500 M11.500 8H15 M11.500 12.500H15",
	"balance": "M12 3v18 M7 21h10 M4.500 6h15 M4.500 6L2 13h5z M19.500 6L17 13h5z",
	"hameau": "M2 21v-7l4.500-4 4.500 4v7z M13 21v-7l4.500-4 4.500 4v7z M8 7.500L12 4l4 3.500",
	"flamme": "M12 21c-4 0-6.500-2.500-6.500-6 0-4 4-6 4.500-12 4 2 5 5 5 7 1-.5 1.500-1.500 1.500-3 1.500 2 2 4.500 2 7.500 0 4-2.500 6.500-6.500 6.500z",
	"pont": "M2 9h20 M2 5h20 M4 9v11 M20 9v11 M4 20c0-5 3.500-7.500 8-7.500s8 2.500 8 7.500",
	"alliance": "M9 18a6 6 0 1 0 0-12 6 6 0 0 0 0 12z M15 18a6 6 0 1 0 0-12 6 6 0 0 0 0 12z",
	"araire": "M2 5c7 0 9 3 11 8l3 7 3-5-6-2 M12 12l10-4 M2 5l3-2",
	"rempart": "M3 21V6h3.500v3h3.500V6h4v3h3.500V6H21v15z M9.500 21v-4a2.500 2.500 0 0 1 5 0v4",
	"halle": "M2 10L6 4h12l4 6z M4.500 10v11 M19.500 10v11 M9.500 10v11 M14.500 10v11 M2 21h20",
	"etages": "M4 21V9l8-6 8 6v12z M4 15h16 M10 21v-3h4v3 M10 9.500h4v3h-4z",
	"charrue": "M2 6h9l5 8 M11 6l4-4 M8 6v12 M12 18c4 0 7-1.500 8-6l-8 2z M5 21a2.500 2.500 0 1 0 0-5 2.500 2.500 0 0 0 0 5z",
	"moulin": "M9 21l1.500-9h3L15 21z M12 10L6 2.500 3.500 5z M12 10l7.500-6L17 1.500z M12 10l6 7.500 2.500-2.500z M12 10l-7.500 6L7 18.500z",
	"livre": "M12 6C9.500 4 6 3.500 2.500 4v14.500c3.500-.5 7 0 9.500 2 2.500-2 6-2.500 9.500-2V4C18 3.500 14.500 4 12 6z M12 6v14.500",
	"navire": "M3 15h18c-.5 3-2 5-4 6H7c-2-1-3.500-3-4-6z M12 15V2 M6 4.500h12c-1 3-1 5 0 7.500H6c1-2.500 1-4.500 0-7.500z",
	"collier": "M12 3c-4 0-6.500 4-6.500 9S8 21 12 21s6.500-4 6.500-9S16 3 12 3z M12 7c-1.800 0-3 2-3 5s1.200 5 3 5 3-2 3-5-1.200-5-3-5z M5.500 11L2 10 M18.500 11l3.500-1",
	"domaine": "M3 21V11l4-3 4 3v10z M11 21v-7h10v7z M11 14l2-3h6l2 3 M7 21v-4 M5.500 12.500h3 M7 8V3l3 1.500L7 6",
	"bombarde": "M2 9.5l15-4 1.500 5.500-15 4z M18.500 4.500l2 7 M9 21a3.500 3.500 0 1 0 0-7 3.500 3.500 0 0 0 0 7z M12 17.500l9 2.500",
	"chateau": "M2 21V8h2v2h2V8h2v13z M16 21V8h2v2h2V8h2v13z M8 13h8 M10 21v-3.500a2 2 0 0 1 4 0V21 M8 21h8 M12 13V3l4 1.500-4 1.500",
	"arbalete": "M12 3v18 M3 10c2-4.500 5-6 9-6s7 1.500 9 6 M3 10l9 3 9-3 M10 21h4",
	"armure": "M8 3L4 6v5l2 1v9h12v-9l2-1V6l-4-3c-1 2-2.500 3-4 3S9 5 8 3z M12 6v15 M6 13.500h12",
	"cheval": "M7 21c-1-6 1-9 4-11l-5 1.500-2-2.500 6-5 1-2 2 2c5 1 7 5 7 9v8z M10.500 6.500h.1 M14 8c2 2 2.500 5 2 8",
	"mousquet": "M2.500 20l2-6.500 3-1.500L20.500 3l1.500 2-12 9.500-2.500.5-2.500 5.500z M10.500 14l1.500 2.500 M8 11.500L7 9l2.500-.5",
	"fusil": "M2 19.500l3.500-6 3.500-1.500L22 3.500 M4.500 20.500l3-4.500 3.500-1.500L22 5 M2 19.500l2.500 1 M9.500 15.500l2 2.500 M20.500 2.500l2 3",
	"reserve": "M7.500 8.500a4.500 4.500 0 0 1 9 0z M6 8.500h12 M8.500 8.500v2a3.500 3.500 0 0 0 7 0v-2 M5 21c0-4 3-6 7-6s7 2 7 6 M8.500 15.500L15 21",
	"canon": "M3 11.500l14.500-6 2 4.500L5 16z M17 4l3 7 M10 21.500a4 4 0 1 0 0-8 4 4 0 0 0 0 8z M13.500 19l8 2.500",
	"forteresse": "M12 2l2.500 4.500L20 6l-1.500 5L22 15l-5 1.500L12 22l-5-5.500L2 15l3.500-4L4 6l5.500.5z M9 10h6v5H9z",
	"cloche": "M5 17c2-2 2-4 2-7a5 5 0 0 1 10 0c0 3 0 5 2 7z M10 20.500a2 2 0 0 0 4 0 M12 5V3",
	"vapeur": "M3 20h13 M5 20v-7h9v7 M7 13V9h3v4 M8.500 6c0-2 2-1.500 2-3.500 M17.500 13a3.500 3.500 0 1 0 .01 0 M17.500 16.500l3-6",
	"acier": "M3 17l3-6h8l3 6z M10 11l2.500-5h6L21 11h-6 M17 17l4-6",
	"camion": "M2 6h11v10H2z M13 9h4l4 4v3h-8z M5.500 18.500a2 2 0 1 0 4 0a2 2 0 1 0-4 0 M15 18.500a2 2 0 1 0 4 0a2 2 0 1 0-4 0",
	"train": "M3 16V8h7v8 M10 11h9l2 5H3 M15 11V6h3v5 M2 21h20 M4 18.500a1.800 1.800 0 1 0 3.600 0 M10 18.500a1.800 1.800 0 1 0 3.600 0 M16 18.500a1.800 1.800 0 1 0 3.600 0",
	"petrole": "M8 21L12 5l4 16 M9.500 15h5 M10.500 10h3 M4 21h16 M12 5V2 M19 8c1.800 2.300 2.500 3.400 2.500 4.500a2.500 2.500 0 0 1-5 0c0-1.100.7-2.200 2.500-4.500z",
	"telegraphe": "M12 22V8 M6 9h12 M8 13h8 M6 9V7 M18 9V7 M10 9V7 M14 9V7 M2 5c3 2 5 2 10 0c5 2 7 2 10 0",
	"bien": "M4 9h16v11H4z M4 9l3-4h10l3 4 M4 14.500h16 M10 9v3h4V9",
	"bureau": "M5 21V3h14v18 M3 21h18 M9 7h1.500 M13.500 7H15 M9 11h1.500 M13.500 11H15 M9 15h1.500 M13.500 15H15 M10.500 21v-3h3v3",
	"projet": "M4 4h12v16H4z M7 8h6 M7 12h4 M20 5l-7 12-0.500 3 2.500-2 7-11z",
	"police": "M12 2.500l7.500 3v6c0 5-3.500 8.500-7.500 10-4-1.500-7.500-5-7.500-10v-6z M12 7.500l1.400 2.900 3.100 0.400-2.300 2.200 0.600 3.100-2.800-1.500-2.800 1.500 0.600-3.100-2.300-2.200 3.100-0.400z",
	"pompiers": "M4 15c0-6 3-10 8-10s8 4 8 10 M2 15h20 M4 15c0 2 3 4 8 4s8-2 8-4 M12 5V2.500 M12 8.500c-2 2-2.500 3-2.500 4a2.500 2.500 0 0 0 5 0c0-1-0.500-2-2.500-4z",
	"ambulance": "M2 17V7h12v10 M14 10h4l4 4v3h-2 M2 17h2 M8 17h7 M8 9v5 M5.500 11.500h5 M6 17a2 2 0 1 0 0.010 0 M17.500 17a2 2 0 1 0 0.010 0",
	"ordures": "M5 7h14l-1.500 14h-11z M3 7h18 M9 7V4h6v3 M10 11l0.500 6.500 M14 11l-0.500 6.500",
	"voleur": "M3 10c2-2.500 5-3 9-1.500 4-1.500 7-1 9 1.500-0.500 3.500-2 5-4.500 5S13 13.500 12 12.500C11 13.500 10 15 7.500 15S3.500 13.500 3 10z M7 11.500h1.500 M15.500 11.500H17 M5 7c1-3 3.500-4.500 7-4.500S18 4 19 7 M8 19c2.500 1.500 5.500 1.500 8 0",
	"malade": "M3 19v-8 M3 16h18v3 M21 16v-2c0-2-1-3-3-3h-7v5 M7 11a1.800 1.800 0 1 0 0.010 0 M17 2v5 M14.500 4.500h5",
}


## Icône au trait, mise en cache (taille en px, couleur du trait).
func icon(name: String, size := 36, col := Kit.TEXTE) -> Texture2D:
	var key := "%s_%d_%s" % [name, size, col.to_html(false)]
	if _icons.has(key):
		return _icons[key]
	var d: String = ICON_PATHS.get(name, ICON_PATHS.info)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#%s" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="%s"/></svg>' % [col.to_html(false), d]
	var img := Image.new()
	var err := img.load_svg_from_string(svg, size / 24.0)
	var tex: Texture2D = null
	if err == OK:
		tex = ImageTexture.create_from_image(img)
	_icons[key] = tex
	return tex


## Pose une icône sur un bouton (à gauche, ou au-dessus du texte).
func set_icon(b: Button, name: String, size := 36, top := false) -> void:
	b.icon = icon(name, size, Color.WHITE)
	b.expand_icon = false
	if top:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	else:
		b.add_theme_constant_override("h_separation", 12)
