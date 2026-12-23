extends Node
## Cadence réduite au repos (optimisation v1.0) : 30 images par seconde au plus quand rien
## d'important ne bouge (menu, pause, planète immobile) et que le joueur ne touche à rien.
## Le moindre geste rend aussitôt la cadence choisie dans les paramètres.
##
## La scène fournit « au_repos » (vrai si l'écran peut ralentir) et, au besoin, « changement »
## (prévenue à l'entrée et à la sortie du repos).

const IPS_REPOS := 30      # [PI]
const DELAI_MS := 1500     # sans aucun geste avant de ralentir [PI]

static var actif := DisplayServer.get_name() != "headless"   # les tests sans écran gardent leur cadence

var au_repos := Callable()
var changement := Callable()
var repos := false
var _geste_ms := 0
var _avant := 0            # limite d'images à rendre


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_geste_ms = Time.get_ticks_msec()


func _input(_ev: InputEvent) -> void:
	_geste_ms = Time.get_ticks_msec()
	if repos:
		lever()


func _process(_dt: float) -> void:
	if Input.is_anything_pressed():   # touche ou bouton tenu : aucun nouvel événement
		_geste_ms = Time.get_ticks_msec()
	var calme: bool = actif and Time.get_ticks_msec() - _geste_ms > DELAI_MS and au_repos.is_valid() and bool(au_repos.call())
	if calme and not repos:
		_avant = Engine.max_fps
		if _avant == 0 or _avant > IPS_REPOS:
			Engine.max_fps = IPS_REPOS
		repos = true
		if changement.is_valid():
			changement.call(true)
	elif repos and not calme:
		lever()


func lever() -> void:
	if not repos:
		return
	repos = false
	Engine.max_fps = _avant
	if changement.is_valid():
		changement.call(false)


func _exit_tree() -> void:
	lever()
