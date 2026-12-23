extends PanelContainer
## Réglage à plusieurs choix : le curseur ivoire roule jusqu'au nouveau choix (« Roulis ») : il se
## resserre, roule, puis reprend sa largeur. Le texte s'assombrit quand le curseur passe dessous.

const Kit := preload("res://bench/ui/kit.gd")
const DUREE := 0.44        # s [PI]
const CLAIR := Color(0.8, 0.827, 0.875)

signal choisi(i: int)

var fx
var boutons: Array[Button] = []
var rang := 0
var _pouce: Control
var _boite := Kit.cadre(Kit.IVOIRE, Kit.ROND, Kit.RIEN, 0)
var _t := 1.0
var _de := 0


func _init(choix: Array, i: int, largeur: float, fx_ = null) -> void:
	fx = fx_
	rang = i
	add_theme_stylebox_override("panel", Kit.cadre(Color(0.078, 0.106, 0.173), Kit.ROND, Kit.RIEN, 4))
	_pouce = Control.new()
	_pouce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pouce.draw.connect(_dessiner)
	add_child(_pouce)
	var h := Kit.rangee(4)
	add_child(h)
	var groupe := ButtonGroup.new()
	for k in choix.size():
		var b := Kit.bouton(choix[k], Callable(), largeur / choix.size() - 4.0, 50.0)
		b.toggle_mode = true
		b.button_group = groupe
		b.button_pressed = k == i
		b.add_theme_font_size_override("font_size", 20)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, Kit.cadre(Kit.RIEN, Kit.ROND, Kit.RIEN, 6))
		b.pressed.connect(func(): aller(k); choisi.emit(k))
		h.add_child(b)
		boutons.append(b)
	h.sort_children.connect(_pouce.queue_redraw)
	_teinter()


func aller(i: int) -> void:
	if i == rang:
		return
	_de = rang
	rang = i
	_t = 1.0 if fx == null or fx.reduce else 0.0
	_teinter()
	_pouce.queue_redraw()


func _process(dt: float) -> void:
	if _t >= 1.0:
		return
	_t = minf(1.0, _t + dt / DUREE)
	_teinter()
	_pouce.queue_redraw()


## Place du curseur, dans le repère des boutons.
func _place() -> Rect2:
	if boutons.is_empty():
		return Rect2()
	var b := boutons[rang].get_rect()
	if _t >= 1.0:
		return b
	var a := boutons[_de].get_rect()
	var e := 1.0 - pow(1.0 - _t, 3.0) if _t > 0.5 else 3.5 * _t * _t
	var serre := sin(PI * _t)
	var l := lerpf(lerpf(a.size.x, b.size.x, e), b.size.y, serre * 0.75)
	var c := lerpf(a.get_center().x, b.get_center().x, e)
	return Rect2(c - l * 0.5, b.position.y + b.size.y * 0.06 * serre, l, b.size.y * (1.0 - 0.12 * serre))


func _teinter() -> void:
	var p := _place()
	for k in boutons.size():
		var b := boutons[k]
		var c := CLAIR.lerp(Kit.ENCRE, 1.0 if k == rang else 0.0)
		if _t < 1.0:
			var r := b.get_rect()
			var commun := minf(p.end.x, r.end.x) - maxf(p.position.x, r.position.x)
			c = CLAIR.lerp(Kit.ENCRE, smoothstep(0.35, 0.8, commun / maxf(1.0, minf(p.size.x, r.size.x))))
		for e in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(e, c)


func _dessiner() -> void:
	_pouce.draw_style_box(_boite, _place())
