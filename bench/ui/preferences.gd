extends RefCounted
## Réglages du joueur (user://parametres.cfg) et ceux qui s'appliquent sans partie en cours :
## fenêtre, cadence, volumes, taille de l'interface. Le reste est appliqué par game_ui.gd.

const Echelle := preload("res://bench/ui/echelle.gd")
const Musique := preload("res://bench/ui/musique.gd")
static var chemin := "user://parametres.cfg"   # les tests écrivent ailleurs
const VOLUMES := [["Master", "son_general", 4], ["Musique", "son_musique", 2], ["Ambiance", "son_ambiance", 3], ["Interface", "son_interface", 2]]

static var _fenetre_posee := ""   # mode et taille déjà appliqués


static func charger() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(chemin)
	return c


## Disposition de Gestion : à part, car game_ui.gd garde les réglages en mémoire et les réécrit en entier.
static func chemin_gestion() -> String:
	return chemin.get_basename() + "_gestion.cfg"


static func lire(c: ConfigFile, cle: String, defaut):
	return c.get_value("jeu", cle, defaut)


static func appliquer(c: ConfigFile, racine: Window) -> void:
	_fenetre(c)
	# Volumes (0 à 4 = 0 à 100 %) : bus audio qui existent. Ambiance et Interface arriveront avec leurs sons.
	Musique.preparer_bus()
	for p in VOLUMES:
		var bus := AudioServer.get_bus_index(p[0])
		if bus >= 0:
			var v := int(lire(c, p[1], p[2])) / 4.0
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.001)))
			AudioServer.set_bus_mute(bus, v <= 0.0)
	Echelle.appliquer(racine, float(lire(c, "echelle", 1.0)))


## Fenêtre (PC) : mode, taille, synchronisation verticale, limite d'images par seconde. Le mode
## et la taille ne sont appliqués que s'ils ont changé, pour ne pas défaire un redimensionnement
## fait à la souris.
static func _fenetre(c: ConfigFile) -> void:
	Engine.max_fps = [30, 60, 120, 0][clampi(int(lire(c, "limite_ips", 1)), 0, 3)]
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_min_size(Vector2i(960, 540))
	var vs := DisplayServer.VSYNC_ENABLED if bool(lire(c, "vsync", true)) else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != vs:
		DisplayServer.window_set_vsync_mode(vs)
	var plein := int(lire(c, "affichage", 1)) == 1
	var taille: Vector2i = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)][clampi(int(lire(c, "fenetre", 1)), 0, 2)]
	var cle := "%s %s" % [plein, taille]
	if cle == _fenetre_posee:
		return
	_fenetre_posee = cle
	var mode := DisplayServer.window_get_mode()
	if plein:
		if mode != DisplayServer.WINDOW_MODE_FULLSCREEN and mode != DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if mode != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var place := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	taille = taille.min(place.size)
	DisplayServer.window_set_size(taille)
	DisplayServer.window_set_position(place.position + (place.size - taille) / 2)
