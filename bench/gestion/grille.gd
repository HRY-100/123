extends Control
## Grille du tableau : place les blocs dans l'ordre, sans laisser de trou, et les fait glisser vers leur
## nouvelle place quand on change l'ordre, une taille ou la largeur de la fenêtre.

const Briques := preload("res://bench/gestion/briques.gd")

const COLONNE := 330.0      # largeur voulue d'une colonne, en unités de la maquette
const RANG := 178.0         # hauteur d'un petit bloc
const ECART := 12.0

var blocs: Array = []       # bloc.gd, dans l'ordre
var tenu = null             # bloc que la souris déplace : il suit la souris, pas la grille
var _largeur := -1.0
var _rang := 0.0
var _a_faire := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resized.connect(func():
		if absf(size.x - _largeur) > 0.5:
			placer(false))


func colonnes() -> int:
	return clampi(int((size.x + ECART * Briques.e) / (COLONNE * Briques.e)), 1, 4)


func suivre(b: Control) -> void:
	b.minimum_size_changed.connect(_plus_tard)


## Un contenu a changé de hauteur : une seule remise en place par image.
func _plus_tard() -> void:
	if not _a_faire:
		_a_faire = true
		(func():
			_a_faire = false
			if absf(_hauteur_rang() - _rang) > 0.5:
				placer(false)).call_deferred()


## Hauteur d'un rang : celle de la maquette, ou plus si un contenu la dépasse.
func _hauteur_rang() -> float:
	var r := RANG * Briques.e
	var g := ECART * Briques.e
	for b in blocs:
		var h: float = b.get_combined_minimum_size().y
		r = maxf(r, h if b.t == "s" else (h - g) * 0.5)
	return ceilf(r)


func placer(anime := true) -> void:
	_largeur = size.x
	if size.x < 50.0:
		return
	var n := colonnes()
	var g := roundf(ECART * Briques.e)
	var lc := (size.x - g * (n - 1)) / n
	_rang = _hauteur_rang()
	var pris := {}
	var bas := 0
	for b in blocs:
		var l := mini(2, n) if b.t == "g" else 1
		var h := 1 if b.t == "s" else 2
		var c := 0
		var r := 0
		while true:
			var libre := c + l <= n
			for i in l:
				for j in h:
					libre = libre and not pris.has(Vector2i(c + i, r + j))
			if libre:
				break
			c += 1
			if c >= n:
				c = 0
				r += 1
		for i in l:
			for j in h:
				pris[Vector2i(c + i, r + j)] = true
		bas = maxi(bas, r + h)
		var avant: Vector2 = b.position + b.offset_transform_position
		var neuf: bool = b.place.size == Vector2.ZERO
		b.place = Rect2(roundf(c * (lc + g)), r * (_rang + g), floorf(lc * l + g * (l - 1)), _rang * h + g * (h - 1))
		b.position = b.place.position
		b.size = b.place.size
		if b != tenu and anime and not neuf and not Briques.fx.reduce:
			b.glisser_depuis(avant)
	custom_minimum_size.y = maxf(0.0, bas * (_rang + g) - g)


## Rang du bloc sous un point de la grille, ou -1.
func sous(p: Vector2) -> int:
	for i in blocs.size():
		if blocs[i] != tenu and blocs[i].place.has_point(p):
			return i
	return -1
