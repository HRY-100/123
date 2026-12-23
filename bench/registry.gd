extends RefCounted
## Registre des identifiants (intervention I-01-04, architecture §7.1, 07_01 §3).
##
## Donne à chaque entité un identifiant entier positif, jamais réutilisé dans une partie :
##   « bid » bâtiment (clé de _bld), « pid » personne (agent de citizens.gd),
##   « hid » ménage (households.gd), « fid » entreprise (economy.gd, I-03-01).
## Le registre ne stocke pas les entités, seulement le prochain identifiant de chaque type.
## Les tableaux compacts de citizens et households restent indexés par position ; ils ont
## une colonne d'identifiant et une table identifiant → position.
##
## Sauvegarde : les compteurs (save_data / load_data) et les identifiants eux-mêmes seront
## écrits à partir du format 11 (I-01-08). D'ici là, un chargement renumérote tout, comme
## la révision 17.

const KINDS := ["bid", "pid", "hid", "fid", "oid"]   # I-03-01 : « fid » entreprise ; I-06-04 : « oid » commande de livraison
const ID_MAX := 2147483647   # entiers sur 32 bits (07_01 §3.2)

## Générateurs aléatoires de la simulation (I-01-07, décision P7-D3, 07_01 §5.4) : un par
## système, semé depuis la graine de la partie et le nom du système. Noms utilisés :
##   croissance (construction, densification, modernisation des bâtiments),
##   evenements (incendies, délinquance, épidémies, accidents de city_life),
##   logement (précarité, soupes populaires, campements), demographie (arrivées,
##   logement choisi, déménagements, horaires), emploi (embauches, licenciements,
##   employeur), mobilite (mode de transport, sorties, trajets), economie (entreprises),
##   secours (dispatch), climat (météo), missions (missions, dilemmes, titres), flotte
##   (camions, bennes, épaves), migrations (départs pour chômage, I-02-05).
## Le rendu, le terrain, les piétons et le trafic gardent leurs propres générateurs.
## Les objets ne sont jamais remplacés : set_game_seed les ressème sur place, et un module
## peut garder la référence reçue une fois.

var next_id := {}
var game_seed := 0
var _rngs := {}


func _init() -> void:
	reset()


## Nouvelle partie ou chargement d'une sauvegarde sans identifiants : compteurs à 1.
func reset() -> void:
	for k in KINDS:
		next_id[k] = 1


## Nouvel identifiant du type « kind », jamais donné auparavant dans la partie.
func new_id(kind: String) -> int:
	var v: int = next_id[kind]
	assert(v < ID_MAX, "registre : plus d'identifiant libre pour " + kind)
	next_id[kind] = v + 1
	return v


## Vrai si « id » a déjà été donné pour ce type (sert aux contrôles).
func issued(kind: String, id: int) -> bool:
	return id >= 1 and id < int(next_id[kind])


## Générateur du système « nom » (créé au premier appel).
func rng(nom: String) -> RandomNumberGenerator:
	if not _rngs.has(nom):
		var r := RandomNumberGenerator.new()
		r.seed = _seed_for(nom)
		_rngs[nom] = r
	return _rngs[nom]


## Nouvelle partie ou chargement : graine de la partie, tous les générateurs ressemés.
func set_game_seed(s: int) -> void:
	game_seed = s
	for nom in _rngs:
		_rngs[nom].seed = _seed_for(nom)


## Graine d'un système : dérivée de la graine de la partie et du nom (hachages sur 32 bits,
## stables d'une exécution à l'autre).
func _seed_for(nom: String) -> int:
	var a := hash("%d:%s" % [game_seed, nom]) & 0xFFFFFFFF
	var b := hash("%s#%d" % [nom, game_seed]) & 0xFFFFFFFF
	return (a << 32) | b


## États des générateurs, en texte (entiers sur 64 bits) : écrits à partir du format 11
## (I-01-08), pas encore branchés sur la sauvegarde.
func rng_states() -> Dictionary:
	var out := {}
	for nom in _rngs:
		out[nom] = str(_rngs[nom].state)
	return out


func load_rng_states(d: Dictionary) -> void:
	for nom in d:
		rng(str(nom)).state = int(str(d[nom]))


func save_data() -> Dictionary:
	return next_id.duplicate()


func load_data(d: Dictionary) -> void:
	reset()
	for k in KINDS:
		next_id[k] = clampi(int(d.get(k, 1)), 1, ID_MAX)
