extends "res://bench/ui/fenetre.gd"
## Menu de la planète (Échap ou bouton « Menu ») : reprendre, paramètres, aide, accueil.

const Preferences := preload("res://bench/ui/preferences.gd")
const Reglages := preload("res://bench/ui/reglages.gd")
const AIDE := [["Se déplacer", "Glisser, ou Z Q S D"], ["Zoomer", "Molette, ou + et −, du système entier à la rue"], ["Tourner", "A et E"],
	["Choisir un astre ou un carré", "Clic"], ["Ville suivante", "Tab"], ["Vue d'ensemble", "Origine"], ["Liste des astres", "L"], ["Vitesse du temps", "T"]]

signal accueil

var reglages: Reglages
var _cfg: ConfigFile


func _init() -> void:
	super(760.0)


func _ready() -> void:
	titrer("Pause")
	for b in [["Reprendre", fermer], ["Paramètres", func(): reglages.ouvrir()], ["Quitter vers le menu principal", func(): accueil.emit()]]:
		var x := Kit.bouton(b[0], b[1], 0.0, 76.0)
		x.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if b[0] == "Reprendre":
			Kit.principal(x)
		corps.add_child(x)
	corps.add_child(Kit.texte(21, "Commandes", Kit.DISCRET))
	for a in AIDE:
		var r := Kit.rangee(16)
		r.add_child(Kit.texte(20, a[0], Kit.DOUX, true))
		r.add_child(Kit.texte(20, a[1], Kit.TEXTE, true))
		corps.add_child(r)
	_cfg = Preferences.charger()
	reglages = Reglages.new(func(k, d): return Preferences.lire(_cfg, k, d), func(k, v):
		_cfg.load(Preferences.chemin)
		_cfg.set_value("jeu", k, v)
		_cfg.save(Preferences.chemin)
		Preferences.appliquer(_cfg, get_tree().root))
	reglages.fx = fx
	get_parent().add_child.call_deferred(reglages)   # par-dessus ce menu


func ouvrir() -> void:
	_cfg.load(Preferences.chemin)   # la ville a pu les changer
	super()
