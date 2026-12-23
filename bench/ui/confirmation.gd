extends "res://bench/ui/fenetre.gd"
## Confirmation d'une action importante.

var _texte: Label
var _ok: Button
var _annuler: Button
var _action := Callable()


func _init() -> void:
	super(900.0)
	_texte = Kit.texte(23, "", Kit.DOUX, true)
	corps.add_child(_texte)
	_annuler = Kit.bouton("Annuler", fermer, 0.0, 76.0)
	_annuler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pied.add_child(_annuler)
	_ok = Kit.bouton("Confirmer", _accepter, 0.0, 76.0)
	_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pied.add_child(_ok)


## action n'est appelée que si le joueur confirme.
func demander(titre: String, texte: String, ok: String, action: Callable, grave := true) -> void:
	titrer(titre)
	_texte.text = texte
	_ok.text = ok
	_action = action
	_annuler.visible = true
	Kit.principal(_ok, Color(0.74, 0.22, 0.17) if grave else Kit.IVOIRE)
	teinte = Color(1.0, 0.416, 0.333) if grave else Kit.LIMBE
	ouvrir()


## Simple nouvelle : un seul bouton.
func informer(titre: String, texte: String, ok: String) -> void:
	demander(titre, texte, ok, Callable(), false)
	_annuler.visible = false


func _depart_clavier() -> Control:   # une action grave demande un geste de plus
	return _annuler if _annuler.visible else _ok


func _accepter() -> void:
	fermer()
	if _action.is_valid():
		_action.call()
