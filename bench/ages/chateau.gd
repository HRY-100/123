extends RefCounted
## Le château fort de l'Âge IV tient une région : ses arbalétriers tirent sur les pillards qui y entrent. Il abrite
## aussi des habitants, et ceux qui s'y abritent tirent avec eux. À l'Âge V, les canons des pillards peuvent l'abattre ;
## la Fortification bastionnée en fait une forteresse, qui leur résiste mieux. À l'Âge VI, la Sidérurgie en fait un fort
## moderne, dont les fusils portent plus loin que ces canons. Sans affichage ; les nombres sont dans age4.gd à age6.gd.

const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const TRAVAUX := ["recolter", "cultiver", "elever", "fabriquer", "batir", "chasser"]   # ce qu'on reprend en sortant

var village                              # village.gd


## Personnes qui sont dedans.
func abrites(b: Dictionary) -> Array:
	return village.gens.gens.filter(func(p): return p.dedans() and p.bat() == b.n and p.ordre.type == "abriter")


## Celles qui y sont ou qui y vont.
func attendus(b: Dictionary) -> Array:
	return village.gens.gens.filter(func(p): return p.ordre.get("type", "") == "abriter" and p.bat() == b.n)


func places(b: Dictionary) -> int:
	return maxi(0, Age4.ABRI - attendus(b).size())


## Combien tirent à chaque volée.
func tireurs(b: Dictionary) -> int:
	@warning_ignore("integer_division")
	return Age4.TIREURS + abrites(b).size() / Age4.PAR_TIREUR


## Jusqu'où il défend (m).
func region() -> float:
	return Age6.REGION if moderne() else Age4.REGION


## Secondes entre deux volées ; les armes à répétition ne changent rien aux arbalètes.
func volee_s() -> float:
	return Age4.VOLEE_S / (Age6.CADENCE if bastionne() and village.sait("6E1") else 1.0)


## Les pillards entrés dans la région, le plus proche d'abord.
func cibles(b: Dictionary) -> Array:
	var l: Array = village.gens.combat.pillards.filter(func(x): return x.pos.distance_to(b.pos) <= region())
	l.sort_custom(func(x, y): return x.pos.distance_squared_to(b.pos) < y.pos.distance_squared_to(b.pos))
	return l


func avancer(b: Dictionary, dt: float) -> void:
	b["tir"] = minf(float(b.get("tir", 0.0)) + dt, volee_s())
	if b.tir < volee_s() or village.gens.combat.pillards.is_empty():
		return
	var l := cibles(b)
	if l.is_empty():
		return
	b.tir = 0.0
	var combat = village.gens.combat
	for k in tireurs(b):
		var x = l[k % l.size()]
		combat.tirer({"de": b.pos, "n": x.n, "t": 0.0, "duree": maxf(0.2, x.pos.distance_to(b.pos) / combat.TIR_VITE), "objet": "balle" if bastionne() else "carreau", "haut": Age4.CRENEAUX,
			"degats": Age4.VOLEE * village.degats() * (Age4.CARREAU if x.armure else 1.0), "par": 0})


## Qui viendrait si l'on sonnait : ceux qui entendent et n'ont pas d'arme, le plus proche d'abord. Qui est chez lui y reste.
func entendent(b: Dictionary) -> Array:
	var gens = village.gens
	var l: Array = gens.gens.filter(func(p): return p.arme == "" and p.equipe == "" and p.bateau == 0 and not p.dedans() and not p.ordre.get("type", "") in ["abriter", "installer"] and p.pos.distance_to(b.pos) <= Age4.CLOCHE)
	l.sort_custom(func(p, q): return p.pos.distance_squared_to(b.pos) < q.pos.distance_squared_to(b.pos))
	return l.slice(0, places(b))


## Tous ceux-là courent s'abriter ; ils ressortent d'eux-mêmes à la fin du raid.
func sonner(b: Dictionary) -> int:
	var l := entendent(b)
	village.gens.abriter(l, b, false, true)
	return l.size()


## Tout le monde sort de ce château et reprend son travail. Rend combien.
func sortir(b: Dictionary) -> int:
	var l := attendus(b)
	for p in l:
		village.gens.quitter_l_abri(p)
	return l.size()


# --- Sous le canon, à l'Âge V ---------------------------------------------------------------------------

func bastionne() -> bool:
	return village.sait("5E3")


## La Sidérurgie en a fait un fort moderne.
func moderne() -> bool:
	return village.age >= 6 and bastionne() and village.sait("6A2")


func _dit(chateau: String, forteresse: String, fort: String) -> String:
	return fort if moderne() else (forteresse if bastionne() else chateau)


func le_nom() -> String:
	return _dit("le château", "la forteresse", "le fort")


## « s'abriter au château »
func au() -> String:
	return _dit("au château", "à la forteresse", "au fort")


## « à l'abri du château »
func du() -> String:
	return _dit("du château", "de la forteresse", "du fort")


func complet() -> String:
	return _dit("Le château est plein.", "La forteresse est pleine.", "Le fort est plein.")


## Celui que des canons viseraient d'ici ; vide s'il n'y en a pas debout.
func vise(q: Vector2) -> Dictionary:
	var mieux := {}
	for b in village.finis("chateau"):
		if mieux.is_empty() or b.pos.distance_squared_to(q) < mieux.pos.distance_squared_to(q):
			mieux = b
	return mieux


## Un boulet le frappe.
func subir(b: Dictionary, n: float) -> void:
	b.pv = float(b.get("pv", village.gens.combat.mur_plein(b))) - n / (Age5.BASTION if bastionne() else 1.0)
	if b.pv <= 0.0:
		_tomber(b)


## Ses murs s'ouvrent : tous en sortent, et il faut finir de le rebâtir pour qu'il serve de nouveau.
func _tomber(b: Dictionary) -> void:
	sortir(b)
	for i in range(b.file.size() - 1, -1, -1):
		village.annuler(b, i)
	b.erase("pv")
	b.fini = false
	b.fait = Age5.RUINE
	b.paye = {}   # le démolir alors ne rend rien
	village._dire("chateau_tombe", {"b": b})


## Le raid est fini : ceux que la cloche avait appelés sortent.
func fin_d_alerte() -> void:
	for p in village.gens.gens.duplicate():
		if p.ordre.get("type", "") == "abriter" and p.ordre.get("alarme", false):
			village.gens.quitter_l_abri(p)
