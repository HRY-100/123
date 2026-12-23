extends CanvasLayer
## Écran de chargement animé et interactif : une ligne d'horizon se construit au rythme du
## chargement (fenêtres qui s'allument, nuages, lune) ; toucher l'écran fait surgir des
## immeubles avec des étincelles. Étape en cours, barre de progression, astuces.

const TIPS := [
	"Astuce : un bâtiment doit toucher une route pour être construit.",
	"Astuce : cliquez sur un bâtiment (outil Caméra) pour voir sa fiche et ses problèmes.",
	"Astuce : les emplois proches des logements font baisser le chômage.",
	"Astuce : une ligne de bus réduit les trajets et les bouchons.",
	"Astuce : la vue « Chômage » montre les quartiers en difficulté.",
	"Astuce : la Flânerie permet de se promener dans les rues de sa ville.",
	"Astuce : un service saturé perd en efficacité ; regardez sa fréquentation.",
	"Astuce : les avenues plantées rendent les quartiers plus agréables.",
]


const Kit := preload("res://bench/ui/kit.gd")


class Skyline extends Control:
	var progress := 0.0
	var shown := 0.0
	var built := 0
	var _b: Array = []        # [x, largeur, hauteur max, graine, apparition (0..1)]
	var _extra: Array = []    # immeubles posés au toucher : [x, largeur, hauteur, âge]
	var _sparks: Array = []   # [position, vitesse, vie]
	var _clouds: Array = []
	var _t := 0.0
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		_rng.seed = 7
		mouse_filter = Control.MOUSE_FILTER_STOP
		var x := 0.0
		while x < 1.0:
			var w := _rng.randf_range(0.025, 0.06)
			_b.append([x, w, _rng.randf_range(0.12, 0.62), _rng.randi(), _rng.randf()])
			x += w + _rng.randf_range(0.002, 0.012)
		for k in 6:
			_clouds.append(Vector3(_rng.randf(), _rng.randf_range(0.08, 0.35), _rng.randf_range(0.6, 1.4)))

	func _process(delta: float) -> void:
		_t += delta
		shown = lerpf(shown, progress, 1.0 - exp(-4.0 * delta))
		for e in _extra:
			e[3] += delta
		for s in _sparks:
			s[1].y += 900.0 * delta
			s[0] += s[1] * delta
			s[2] -= delta
		_sparks = _sparks.filter(func(s): return s[2] > 0.0)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var pos := Vector2(-1, -1)
		if event is InputEventScreenTouch and event.pressed:
			pos = event.position
		elif event is InputEventMouseButton and event.pressed:
			pos = event.position
		if pos.x < 0.0:
			return
		var w := _rng.randf_range(0.03, 0.07)
		_extra.append([pos.x / size.x - w * 0.5, w, _rng.randf_range(0.2, 0.75), 0.0])
		if _extra.size() > 40:
			_extra.pop_front()
		built += 1
		for k in 18:
			var a := _rng.randf_range(-PI, 0.0)
			_sparks.append([pos, Vector2(cos(a), sin(a)) * _rng.randf_range(250.0, 700.0), _rng.randf_range(0.5, 1.1)])

	func _bounce(t: float) -> float:
		# Montée avec léger rebond (0 → 1).
		t = clampf(t, 0.0, 1.0)
		return 1.0 - pow(1.0 - t, 3.0) + sin(t * PI) * 0.08

	func _draw_tower(x0: float, w: float, h: float, seed_v: int, lit_t: float) -> void:
		var W := size.x
		var H := size.y
		var r := Rect2(x0 * W, H - h * H, w * W, h * H)
		draw_rect(r, Color(0.07, 0.08, 0.12))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(0.25, 0.3, 0.42))
		var cols := maxi(1, int(r.size.x / 14.0))
		var rows := int(r.size.y / 18.0)
		for j in rows:
			for i in cols:
				var k := float(seed_v % 10007 + j * 131 + i * 7)
				var h1 := fposmod(sin(k) * 43758.5453, 1.0)
				var h2 := fposmod(sin(k * 1.7 + 3.1) * 24634.6345, 1.0)
				var on := h1 < 0.45 and fmod(_t * 0.3 + h2 * 10.0, 10.0) > 1.0 * (1.0 - lit_t)
				var c := Color(1.0, 0.8, 0.45, 0.9) if on else Color(0.12, 0.14, 0.2)
				draw_rect(Rect2(r.position + Vector2(5 + i * 14, 10 + j * 18), Vector2(7, 9)), c)

	func _draw() -> void:
		var W := size.x
		var H := size.y
		# Lune et nuages.
		draw_circle(Vector2(W * 0.82, H * 0.12), 46.0, Color(0.95, 0.93, 0.85, 0.9))
		for c in _clouds:
			var cx := fmod(c.x + _t * 0.012 * c.z, 1.2) - 0.1
			for k in 4:
				draw_circle(Vector2(cx * W + k * 34.0 * c.z, c.y * H + sin(k * 1.7) * 8.0), 30.0 * c.z, Color(1, 1, 1, 0.05))
		# Ligne d'horizon : chaque immeuble sort de terre quand le chargement l'atteint.
		for e in _b:
			var reveal := clampf((shown - e[4] * 0.9) / 0.1, 0.0, 1.0)
			if reveal > 0.0:
				_draw_tower(e[0], e[1], e[2] * _bounce(reveal), e[3], reveal)
		for e in _extra:
			_draw_tower(e[0], e[1], e[2] * _bounce(e[3] * 2.0), int(e[0] * 99991.0), 1.0)
		for s in _sparks:
			draw_rect(Rect2(s[0], Vector2(6, 6)), Color(1.0, 0.75, 0.3, clampf(s[2], 0.0, 1.0)))
		draw_rect(Rect2(0, H - 4, W, 4), Color(0.25, 0.3, 0.42))


var _root: Control
var _sky: Skyline
var _step: Label
var _pct: Label
var _bar: ProgressBar
var _tip: Label
var _count: Label
var _tip_t := 0.0
var _tip_i := 0
var _active := false
var _fondu := 0                    # numéro du fondu de sortie en cours (0 : aucun)
var _nb_fondus := 0
var _target := 0.0


func _ready() -> void:
	layer = 127
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = Kit.theme()
	add_child(_root)
	var bg := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.04, 0.09))
	g.set_color(1, Color(0.2, 0.12, 0.2))
	g.add_point(0.75, Color(0.09, 0.1, 0.2))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	bg.texture = gt
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	_sky = Skyline.new()
	_sky.anchor_right = 1.0
	_sky.anchor_top = 0.38
	_sky.anchor_bottom = 1.0
	_root.add_child(_sky)
	var col := VBoxContainer.new()
	col.anchor_left = 0.5
	col.anchor_right = 0.5
	col.offset_left = -580
	col.offset_right = 580
	col.offset_top = 70
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(col)
	var title := _lbl(64, Kit.TEXTE)
	title.add_theme_font_override("font", Kit.police("titre"))
	title.text = "Age Of Serenity"
	col.add_child(title)
	_step = _lbl(30, Color(1, 1, 1, 0.85))
	col.add_child(_step)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(900, 14)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Kit.LIMBE
	fill.set_corner_radius_all(7)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.1)
	back.set_corner_radius_all(7)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", back)
	col.add_child(_bar)
	_pct = _lbl(24, Color(1, 1, 1, 0.6))
	col.add_child(_pct)
	_tip = _lbl(24, Color(1, 1, 1, 0.75))
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_tip)
	_count = _lbl(22, Color(1.0, 0.85, 0.55, 0.85))
	_count.anchor_top = 1.0
	_count.anchor_bottom = 1.0
	_count.anchor_right = 1.0
	_count.offset_top = -56
	_root.add_child(_count)
	_root.visible = false


func _lbl(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Préparation derrière la planète : rien ne s'affiche, l'avancement reste lisible (_target).
var fond := false


func commencer_en_fond() -> void:
	fond = true
	_active = true
	_target = 0.0
	_root.visible = false


func finir_en_fond() -> void:
	fond = false
	_active = false


## Affiche l'écran (le jeu en dessous continue de se préparer). Déjà affiché et pas terminé :
## seul le texte change, la barre continue (un seul chargement pour le joueur).
func start(text: String) -> void:
	if fond:
		_step.text = text
		return
	if _active and _fondu == 0:
		_step.text = text
		return
	_fondu = 0   # un fondu de sortie commencé est abandonné
	_active = true
	_target = 0.0
	_sky.progress = 0.0
	_sky.shown = 0.0
	_bar.value = 0.0
	_root.visible = true
	_root.modulate = Color(1, 1, 1, 1)
	_step.text = text
	_tip_i = randi() % TIPS.size()
	_tip.text = TIPS[_tip_i]


func step(text: String, p: float) -> void:
	_step.text = text
	progress(p)


func progress(p: float) -> void:
	_target = maxf(_target, clampf(p, 0.0, 1.0))
	_sky.progress = _target


## Termine : la barre se remplit, puis l'écran s'efface en fondu.
func finish() -> void:
	if fond:
		return
	progress(1.0)
	_step.text = "Prêt !"
	_nb_fondus += 1
	var moi := _nb_fondus
	_fondu = moi
	await get_tree().create_timer(0.5).timeout
	if _fondu != moi:
		return   # un autre chargement a repris l'écran
	var tw := create_tween()
	tw.tween_method(func(a: float):
		if _fondu == moi:
			_root.modulate = Color(1, 1, 1, a), 1.0, 0.0, 0.6)
	await tw.finished
	if _fondu != moi:
		return
	_fondu = 0
	_root.visible = false
	_active = false


func _process(delta: float) -> void:
	if not _active:
		return
	_bar.value = lerpf(_bar.value, _target * 100.0, 1.0 - exp(-6.0 * delta))
	_pct.text = "%d %%" % int(_bar.value)
	_count.text = "Cliquez pour bâtir — %d immeuble%s posé%s" % [_sky.built, "s" if _sky.built > 1 else "", "s" if _sky.built > 1 else ""]
	_tip_t += delta
	if _tip_t > 4.5:
		_tip_t = 0.0
		_tip_i = (_tip_i + 1) % TIPS.size()
		_tip.text = TIPS[_tip_i]
