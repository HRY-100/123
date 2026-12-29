extends ColorRect
## Paysage animé d'un âge (paysage_NN.gdshader), derrière l'accueil : planches d'images éclairées à
## chaque image. L'horizon et l'échelle se donnent en parts de la hauteur.

const IMAGES := "res://bench/accueil/ages/images/%s"
const PLANCHES := {   # âge → [soleil ou lune, ciel, feux, profondeur, lutins]
	1: ["m1a.webp", "m1b.webp", "m1c.webp", "m1d.jpg", "l1.webp"],
	2: ["m2a.webp", "m2b.webp", "", "m2d.jpg", "l2.webp"],
	3: ["m3a.webp", "m3b.webp", "", "m3d.jpg", "l3.webp"],
	4: ["m4a.webp", "m4b.webp", "m4c.webp", "m4d.jpg", ""],
	5: ["m5a.webp", "m5b.webp", "m5c.webp", "m5d.jpg", "l5.webp"],
	6: ["m6a.webp", "m6b.webp", "m6c.webp", "m6d.jpg", "l6.webp"],
	7: ["m7a.webp", "m7b.webp", "m7c.webp", "m7d.jpg", ""],
	9: ["m9a.webp", "m9b.webp", "m9c.webp", "m9d.jpg", ""],
}

var horizon := Vector2(0.5, 0.56)    # parts de la largeur et de la hauteur de l'écran
var echelle := 0.72                  # hauteur d'écran par unité de paysage
var fixe := false                    # animations coupées dans les réglages
var regard := Vector2.ZERO           # souris, de -1 à 1
var _m: ShaderMaterial
var _t := 0.0
var _clic := 99.0


func _init(age: int) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_m = ShaderMaterial.new()
	_m.shader = load("res://bench/accueil/ages/paysage_%02d.gdshader" % age)
	material = _m
	for i in 5:
		if PLANCHES[age][i] != "":
			_m.set_shader_parameter(["tA", "tB", "tC", "tD", "tL"][i], load(IMAGES % PLANCHES[age][i]))
	_m.set_shader_parameter("tN", _hasard())
	_t = randf() * 200.0


## Bruit blanc 256 × 256, toujours le même.
static func _hasard() -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var d := PackedByteArray()
	d.resize(256 * 256)
	for i in d.size():
		d[i] = r.randi() & 255
	return ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_L8, d))


## Un clic dehors : rafale de neige, onde de lumière…
func toucher(p: Vector2) -> void:
	_clic = 0.0
	var ici := (p - _centre()) / (_ecran().y * echelle)
	_m.set_shader_parameter("EV", Vector4(ici.x, ici.y, 0.0, 0.0))


func _ecran() -> Vector2:
	return get_viewport_rect().size


func _centre() -> Vector2:
	return _ecran() * horizon


func _process(dt: float) -> void:
	if fixe:
		dt = 0.0
	_t += dt
	_clic += dt
	var u := maxf(_ecran().y * echelle, _ecran().x / 3.3)
	_m.set_shader_parameter("R", size)
	_m.set_shader_parameter("C0", _centre() - global_position)
	_m.set_shader_parameter("S", u)
	_m.set_shader_parameter("T", fmod(_t, 3600.0))
	_m.set_shader_parameter("PXL", u * get_window().size.y / maxf(_ecran().y, 1.0))
	_m.set_shader_parameter("CAM", Vector2(regard.x + 0.35 * sin(_t * 0.07), regard.y * 0.45 + 0.2 * sin(_t * 0.053)))
	var ev: Vector4 = _m.get_shader_parameter("EV") if _m.get_shader_parameter("EV") != null else Vector4(0, 0, 99, 0)
	ev.z = _clic
	_m.set_shader_parameter("EV", ev)
