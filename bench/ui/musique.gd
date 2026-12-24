extends Node
## Musique du jeu : un seul lecteur, posé sur la racine, qui survit aux changements de scène. Chaque
## écran donne sa liste ; les morceaux s'enchaînent sans fin, en fondu. Fichiers : musiques/,
## fournis par le propriétaire, ramenés au même volume (−18 LUFS).

const BUS := "Musique"
const DOSSIER := "res://musiques/%s.ogg"
const FONDU := 3.0                   # s : d'un morceau au suivant, d'un écran à l'autre
const MUET := -60.0                  # dB
const AVANCE := 15.0                 # s : le morceau suivant est chargé à côté (8 à 10 ms sinon)

const ACCUEIL := ["accueil_1", "accueil_2"]
const COMMUNES := ["commune_1", "commune_2"]   # « tout âge » : après celles de l'âge ; seules à l'Âge I
const AGES := {
	1: [], 2: ["age_02_1"], 3: ["age_03_1", "age_03_2"], 4: ["age_04_1"], 5: ["age_05_1", "age_05_2"], 6: ["age_06_1"],
	7: ["age_07_1"], 8: ["age_08_1"], 9: ["age_09_1"], 10: ["age_10_1"], 11: ["age_11_1", "age_11_2"], 12: ["age_12_1", "age_12_2"],
}

const AGE_VILLE := 9                 # la ville de CITÉ est celle d'aujourd'hui (1991-2026) [PI]

static var _seul: Node

var liste: Array = []
var morceau := ""                    # celui qu'on entend
var _rang := 0
var _voix: Array[AudioStreamPlayer] = []
var _active := 0
var _charge := ""


## Les morceaux d'un âge, puis un morceau commun, l'un après l'autre.
static func de_l_age(n: int) -> Array:
	var siens: Array = AGES.get(n, [])
	if siens.is_empty():
		return COMMUNES.duplicate()
	var l := []
	for commune in COMMUNES:
		l.append_array(siens)
		l.append(commune)
	return l


## Passe à cette liste ; la même liste continue sans coupure.
static func jouer(racine: Node, l: Array) -> Node:
	if not is_instance_valid(_seul):
		_seul = load("res://bench/ui/musique.gd").new()
		_seul.name = "Musique"
		racine.add_child.call_deferred(_seul)
	_seul._demander(l)
	return _seul


static func jouer_age(racine: Node, n: int) -> Node:
	return jouer(racine, de_l_age(n))


## Le bus où va la musique : son volume est celui des réglages.
static func preparer_bus() -> void:
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # elle continue pendant la pause
	preparer_bus()
	for k in 2:
		var v := AudioStreamPlayer.new()
		v.bus = BUS
		v.volume_db = MUET
		add_child(v)
		_voix.append(v)


func _demander(l: Array) -> void:
	if l == liste:
		return
	liste = l.duplicate()
	_rang = 0
	if is_inside_tree():
		_lancer()


func _ready() -> void:
	_lancer()


func _lancer() -> void:
	if liste.is_empty():
		return
	var nom: String = liste[_rang % liste.size()]
	if nom == morceau and _voix[_active].playing and _reste() > FONDU:
		return
	morceau = nom
	var avant := _voix[_active]
	_active = 1 - _active
	var v := _voix[_active]
	v.stream = ResourceLoader.load_threaded_get(DOSSIER % nom) if nom == _charge else load(DOSSIER % nom)
	_charge = ""
	v.volume_db = MUET
	v.play()
	_fondre(v, 0.0)
	if avant.playing:
		_fondre(avant, MUET)


## En puissance, pas en décibels : le volume reste égal pendant le croisement.
func _fondre(v: AudioStreamPlayer, vers_db: float) -> void:
	if v.has_meta("fondu") and (v.get_meta("fondu") as Tween).is_valid():
		(v.get_meta("fondu") as Tween).kill()
	var tw := create_tween().set_ignore_time_scale()
	v.set_meta("fondu", tw)
	tw.tween_method(func(x: float): v.volume_db = maxf(MUET, linear_to_db(sqrt(maxf(x, 0.000001)))),
		db_to_linear(v.volume_db) ** 2.0, db_to_linear(vers_db) ** 2.0 if vers_db > MUET else 0.0, FONDU)
	if vers_db <= MUET:
		tw.tween_callback(v.stop)


func _reste() -> float:
	var v := _voix[_active]
	return v.stream.get_length() - v.get_playback_position() if v.stream else 0.0


func _process(_dt: float) -> void:
	if liste.is_empty() or morceau == "":
		return
	var reste := _reste()
	if not _voix[_active].playing or reste <= FONDU:
		_rang += 1
		_lancer()
	elif reste < AVANCE and _charge == "":
		_charge = liste[(_rang + 1) % liste.size()]
		ResourceLoader.load_threaded_request(DOSSIER % _charge)


func _exit_tree() -> void:
	for v in _voix:
		v.stop()
		v.stream = null
