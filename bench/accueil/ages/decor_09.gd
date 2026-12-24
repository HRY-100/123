extends Control
## Accueil de la ville d'aujourd'hui (Âge IX) : la métropole de nuit, au bord de l'eau. Le menu est
## écrit devant ; un trait de laser part du bouton visé vers la ville.

const Kit := preload("res://bench/ui/kit.gd")
const Paysage := preload("res://bench/accueil/ages/paysage.gd")

signal prete

var menu
var fixe := false
var _paysage: Paysage
var _trait: Control
var _y := -1.0                       # hauteur du trait
var _x := 0.0                        # où il commence
var _bout := 0.0                     # part déjà tracée


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paysage = Paysage.new(9)
	_paysage.horizon = Vector2(0.56, 0.6)
	_paysage.echelle = 0.6
	_paysage.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_paysage)
	_trait = Control.new()
	_trait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_trait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trait.draw.connect(_tracer)
	add_child(_trait)


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	prete.emit()


func poser() -> void:
	pass


func viser(_i: int, _figure: int) -> void:
	_bout = 1.0 if fixe else 0.0


func toucher(p: Vector2) -> void:
	_paysage.toucher(p)


func _process(dt: float) -> void:
	var regard := ((get_viewport().get_mouse_position() / size - Vector2(0.5, 0.5)) * 2.0).clampf(-1.0, 1.0)
	_paysage.fixe = fixe
	_paysage.regard = _paysage.regard.lerp(Vector2.ZERO if fixe else regard, 1.0 - exp(-dt * 3.0))
	if menu == null:
		return
	var r: Rect2 = menu.place(menu.vise())
	_x = r.end.x + 14.0
	_y = r.get_center().y + r.size.y * 0.16
	_bout = lerpf(_bout, 1.0, 1.0 - exp(-dt * 7.0))
	_trait.queue_redraw()


func _tracer() -> void:
	if _y < 0.0:
		return
	var fin := Vector2(lerpf(_x, size.x * 0.66, _bout), _y)
	var n := 24
	var pts := PackedVector2Array()
	var cs := PackedColorArray()
	for i in n + 1:
		pts.append(Vector2(lerpf(_x, fin.x, i / float(n)), _y))
		cs.append(Color(Kit.ACCENT, smoothstep(0.0, 0.45, i / float(n))))
	_trait.draw_polyline_colors(pts, cs, 2.0, true)
	_trait.draw_line(fin, fin + Vector2(0, -size.y * 0.12) * _bout, Kit.ACCENT, 2.0, true)
	_trait.draw_circle(fin, 5.0, Kit.ACCENT, true, -1.0, true)
