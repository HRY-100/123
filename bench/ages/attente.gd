extends CanvasLayer
## Écran d'attente du camp : le titre de l'âge, l'avancement, une phrase sur les contrôles.

const Kit := preload("res://bench/ui/kit.gd")
const PHRASES := ["Clic gauche : choisir une personne. Glisser : en choisir plusieurs.",
	"Clic droit : aller là, ou récolter ce qui est visé.",
	"Une personne chargée rapporte au dépôt le plus proche, puis repart d'elle-même.",
	"Maj + clic droit : donner plusieurs ordres à la suite.",
	"Ctrl + chiffre : former un groupe. Le chiffre seul le rappelle."]

var muette := false        # le camp se prépare derrière la planète : rien à l'écran
var _target := 0.0         # avancement, lu par planete/descente.gd
var _fond: ColorRect
var _etape: Label
var _barre: ProgressBar


func _ready() -> void:
	layer = 127
	if muette:
		return
	_fond = ColorRect.new()
	_fond.color = Kit.FOND.darkened(0.5)
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.theme = Kit.theme()
	add_child(_fond)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.add_child(c)
	var v := Kit.pile(26)
	c.add_child(v)
	for l in [Kit.titre(66, "Âge " + Kit.ROMAINS[Kit.age]), Kit.texte(32, Kit.NOMS[Kit.age], Kit.LIMBE)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	_barre = ProgressBar.new()
	_barre.show_percentage = false
	_barre.custom_minimum_size = Vector2(760, 10)
	_barre.add_theme_stylebox_override("fill", Kit.cadre(Kit.LIMBE, 5, Kit.RIEN, 0))
	_barre.add_theme_stylebox_override("background", Kit.cadre(Color(Kit.TEXTE, 0.1), 5, Kit.RIEN, 0))
	v.add_child(_barre)
	_etape = Kit.texte(24, "", Kit.DOUX)
	var p := Kit.texte(24, PHRASES[randi() % PHRASES.size()], Kit.DISCRET)
	for l in [_etape, p]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)


func step(t: String, p: float) -> void:
	_target = maxf(_target, p)
	if muette:
		return
	_etape.text = t
	_barre.value = maxf(_barre.value, p * 100.0)


func finish() -> void:
	step("Prêt", 1.0)
	if muette:
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(_fond, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)
