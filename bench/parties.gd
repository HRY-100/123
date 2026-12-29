extends RefCounted
## Les parties : une partie = un système (le vrai système solaire ou un système tiré au sort),
## une difficulté et toutes les villes fondées dedans. Chacune a son dossier :
##   user://parties/<id>/partie.json   système, difficulté, dernier endroit
##   user://parties/<id>/p<graine>_n<niveau>/...   planètes et villes (planete_registre.gd)
## Les villes fondées avant (user://planetes/) restent jouables : une partie « d'avant » par
## système, sans fiche. Les villes hors planète (emplacements 1 à 3, sauvegarde automatique)
## sont aussi listées pour l'écran « Charger une partie ».

const Registre := preload("res://bench/planete/planete_registre.gd")
const Gen := preload("res://bench/planete/planete_gen.gd")
const Migrations := preload("res://bench/save_migrations.gd")
const AVANT := "user://planetes/"
const DIFFICULTES := [["Facile", 100000.0], ["Normale", 50000.0], ["Difficile", 25000.0]]   # argent de départ de chaque ville
const LIEUX := ["", "le camp de l'Âge I", "le village de l'Âge II", "la cité de l'Âge III", "la ville de l'Âge IV", "la ville de l'Âge V", "la ville de l'Âge VI", "la ville de l'Âge VII"]
const EMPLACEMENTS := 3
const AUTO_A := 101
const AUTO_B := 102

static var dossier := "user://parties/"    # les tests écrivent ailleurs
static var base_auto := "user://ville_auto"   # sauvegarde automatique d'une ville hors planète (idem)
static var courante := {}                  # fiche de la partie ouverte ; vide : aucune


## Nouvelle partie. systeme : « solaire » ou « aleatoire » (graine : celle du système). ages : elle commence
## par un camp de l'Âge I (Age Of Serenity) ; sinon, par une ville.
static func creer(systeme: String, difficulte: int, graine: int, ages := false) -> Dictionary:
	var id := "%d" % int(Time.get_unix_time_from_system())
	while DirAccess.dir_exists_absolute(dossier + id):
		id += "b"
	var solaire := systeme == "solaire"
	var g := Gen.SOL if solaire else graine
	courante = {"id": id, "systeme": systeme, "graine": g, "niveau": 8 if solaire else int(Gen.new(g, -1).niveau),
		"difficulte": clampi(difficulte, 0, DIFFICULTES.size() - 1), "cree": int(Time.get_unix_time_from_system()), "lieu": {"type": "ensemble"}}
	if ages:
		courante["ages"] = true
	Registre.racine = dossier + id + "/"
	noter(courante.lieu)
	return courante


static func existe(p: Dictionary) -> bool:
	return bool(p.get("avant", false)) or not _fiche(str(p.get("id", ""))).is_empty()


## Rouvre une partie de la liste. Faux si son dossier n'existe plus.
static func ouvrir(p: Dictionary) -> bool:
	if bool(p.get("avant", false)):
		courante = p.duplicate(true)
		Registre.racine = AVANT
		return true
	return ouvrir_id(str(p.get("id", "")))


static func ouvrir_id(id: String) -> bool:
	var f := _fiche(id)
	if f.is_empty():
		return false
	courante = f
	Registre.racine = dossier + id + "/"
	return true


## Plus de partie ouverte (retour à l'accueil, ville hors planète).
static func fermer() -> void:
	if not courante.is_empty():
		courante = {}
		Registre.racine = AVANT


static func id_courant() -> String:
	return "" if courante.is_empty() or bool(courante.get("avant", false)) else str(courante.id)


## Ville chargée depuis un emplacement : sa partie s'ouvre avec elle (pl : adresse sur la planète, ou {}).
static func suivre(pl: Dictionary) -> void:
	var id := str(pl.get("partie", ""))
	if id == "" or (id != id_courant() and not ouvrir_id(id)):
		fermer()


## Argent de départ des villes de la partie en cours (−1 : aucune partie).
static func argent_depart() -> float:
	return -1.0 if courante.is_empty() else float(DIFFICULTES[int(courante.get("difficulte", 1))][1])


## La partie en cours commence par un camp de l'Âge I ?
static func par_les_ages() -> bool:
	return bool(courante.get("ages", false))


## Note le dernier endroit joué : {"type": "ensemble" | "planete" | "ville", graine, niveau, face, x, y}.
static func noter(lieu: Dictionary) -> bool:
	if id_courant() == "":
		return false
	courante["lieu"] = lieu
	courante["maj"] = int(Time.get_unix_time_from_system())
	var d := dossier + str(courante.id) + "/"
	DirAccess.make_dir_recursive_absolute(d)
	var f := FileAccess.open(d + "partie.json.tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(courante, "  "))
	f.close()
	return DirAccess.rename_absolute(d + "partie.json.tmp", d + "partie.json") == OK


static func _fiche(id: String) -> Dictionary:
	if id == "" or not id.is_valid_filename():
		return {}
	var p := dossier + id + "/partie.json"
	if not FileAccess.file_exists(p):
		return {}
	var f = JSON.parse_string(FileAccess.get_file_as_string(p))
	if typeof(f) != TYPE_DICTIONARY or not (f as Dictionary).has_all(["systeme", "graine", "niveau"]):
		push_warning("Fiche de partie illisible : %s" % p)
		return {}
	f["id"] = id
	f["graine"] = int(f.graine)
	f["niveau"] = int(f.niveau)
	f["difficulte"] = clampi(int(f.get("difficulte", 1)), 0, DIFFICULTES.size() - 1)
	if typeof(f.get("lieu")) != TYPE_DICTIONARY:
		f["lieu"] = {"type": "ensemble"}
	return f


# --- Liste -------------------------------------------------------------------------------

## Parties sur des planètes, la plus récente d'abord. Chacune porte « villes » (résumés), « pop »,
## « maj » et « derniere » (résumé de la dernière ville jouée, ou {}).
static func liste() -> Array:
	var o: Array = []
	for id in DirAccess.get_directories_at(dossier) if DirAccess.dir_exists_absolute(dossier) else PackedStringArray():
		var f := _fiche(id)
		if not f.is_empty():
			o.append(_resumer(f, _villes(dossier + id + "/")))
	# Villes d'avant : une partie par système.
	var par_systeme := {}
	for v in _villes(AVANT):
		var cle := "%d_%d" % v.systeme
		if not par_systeme.has(cle):
			par_systeme[cle] = []
		par_systeme[cle].append(v)
	for cle in par_systeme:
		var vs: Array = par_systeme[cle]
		var s: Array = vs[0].systeme
		var p := _resumer({"avant": true, "id": "avant_" + cle, "systeme": "solaire" if int(s[0]) == Gen.SOL else "aleatoire",
			"graine": int(s[0]), "niveau": int(s[1]), "difficulte": 1, "maj": 0}, vs)
		p["lieu"] = _lieu_ville(p.derniere)
		o.append(p)
	o.sort_custom(func(a, b): return int(a.maj) > int(b.maj))
	return o


## Villes d'un dossier de planètes.
static func _villes(racine: String) -> Array:
	var o: Array = []
	if not DirAccess.dir_exists_absolute(racine):
		return o
	for nom in DirAccess.get_directories_at(racine):
		var p := racine + nom + "/planete.json"
		if not FileAccess.file_exists(p):
			continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		if typeof(d) != TYPE_DICTIONARY or typeof(d.get("villes")) != TYPE_DICTIONARY:
			continue
		var sg = d.get("systeme", [])
		var s: Array = [int(sg[0]), int(sg[1])] if typeof(sg) == TYPE_ARRAY and sg.size() == 2 else [int(d.get("graine", 0)), int(d.get("niveau", 0))]
		for k in d.villes:
			var v: Dictionary = (d.villes[k] as Dictionary).duplicate()
			if not v.has_all(["face", "x", "y"]) or not FileAccess.file_exists(racine + nom + "/ville_%s.json" % k):
				continue
			v["systeme"] = s
			v["graine"] = int(d.get("graine", 0))
			v["niveau"] = int(d.get("niveau", 0))
			o.append(v)
	return o


static func _resumer(p: Dictionary, vs: Array) -> Dictionary:
	p["villes"] = vs
	p["pop"] = 0
	p["derniere"] = {}
	var t := -1
	for v in vs:
		p.pop += int(v.get("pop", 0))
		if int(v.get("saved_unix", 0)) > t:
			t = int(v.get("saved_unix", 0))
			p.derniere = v
	p["maj"] = maxi(int(p.get("maj", 0)), t)
	return p


static func _lieu_ville(v: Dictionary) -> Dictionary:
	if v.is_empty():
		return {"type": "ensemble"}
	return {"type": "ville", "graine": int(v.graine), "niveau": int(v.niveau), "face": int(v.face), "x": int(v.x), "y": int(v.y)}


## « le camp de l'Âge I, jour 3, 8 personnes » : v a son âge, son jour et sa population.
static func dire_camp(v: Dictionary) -> String:
	var n := int(v.get("pop", 0))
	return "%s, jour %d, %d personne%s" % [LIEUX[clampi(int(v.get("age", 1)), 1, LIEUX.size() - 1)], int(v.get("jour", 1)), n, "s" if n > 1 else ""]


## Nom d'une partie à l'écran.
static func nom(p: Dictionary) -> String:
	return "Système solaire" if str(p.systeme) == "solaire" else "Système %d" % int(p.graine)


## Efface une partie et ses villes (jamais celles d'avant).
static func supprimer(p: Dictionary) -> bool:
	var id := str(p.get("id", ""))
	if bool(p.get("avant", false)) or id == "" or not id.is_valid_filename() or not DirAccess.dir_exists_absolute(dossier + id):
		return false
	if id == id_courant():
		fermer()
	_effacer(dossier + id)
	return not DirAccess.dir_exists_absolute(dossier + id)


static func _effacer(d: String) -> void:
	for s in DirAccess.get_directories_at(d):
		_effacer(d + "/" + s)
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d + "/" + f)
	DirAccess.remove_absolute(d)


# --- Reprendre ---------------------------------------------------------------------------

## Demande à donner à la scène suivante (planete_lien.gd) pour reprendre la partie où elle en
## était, et scène à ouvrir : [demande, scène].
static func reprise(p: Dictionary) -> Array:
	var l: Dictionary = p.lieu
	var sys := [int(p.graine), int(p.niveau)]
	if str(l.get("type", "")) in ["ville", "planete"] and l.has_all(["graine", "niveau", "face", "x", "y"]):
		var dem := {"action": "planete", "graine": int(l.graine), "niveau": int(l.niveau), "face": int(l.face), "x": int(l.x), "y": int(l.y), "systeme": sys}
		var r := Registre.ville(Registre.lire(dem.graine, dem.niveau), dem.face, dem.x, dem.y)
		if str(l.type) == "ville" and not r.is_empty():
			dem.action = "entrer"
			dem["taille"] = int(r.get("taille", 128))
			dem["nom"] = str(r.get("nom", ""))
			if bool(r.get("camp", false)):
				dem["camp"] = true
				return [dem, "res://bench/ages/camp.tscn"]
			return [dem, "res://bench/game_scene.tscn"]
		return [dem, "res://bench/planete/planete.tscn"]
	return [{"action": "ensemble", "graine": sys[0], "niveau": sys[1]}, "res://bench/planete/planete.tscn"]


# --- Villes hors planète : emplacements 1 à 3 et sauvegarde automatique -------------------------

static func chemin(slot: int) -> String:
	if slot == AUTO_A or slot == AUTO_B:
		return base_auto + ("_a.json" if slot == AUTO_A else "_b.json")
	return "user://ville_%d.json" % slot


## Résumé d'un fichier de sauvegarde, ou {}. Format 11 : seul le bloc « meta », en tête du
## fichier, est lu (4 premiers Ko, S11) ; formats 1 à 10 : lecture complète (« complet »).
static func resume(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var debut := f.get_buffer(4096)
	f.close()
	var fin := Migrations.meta_end(debut)
	if fin > 0:
		var m = JSON.parse_string(debut.slice(8, fin + 1).get_string_from_utf8())
		if typeof(m) == TYPE_DICTIONARY:
			return {"map": int(m.get("map", 0)), "pop": int(m.get("pop", 0)), "date": str(m.get("saved_local", "")),
				"name": str(m.get("name", "Ma ville")), "format": int(m.get("format", 0)), "auto": int(m.get("auto", 0)), "complet": false}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY:
		return {"complet": true}
	return {"map": int(d.get("map", 0)), "pop": int(d.get("pop", 0)), "date": str(d.get("date", "")),
		"name": str(d.get("name", "Ma ville")), "format": int(d.get("version", 1)), "complet": true}


## Sauvegardes de ville présentes : [{slot, chemin, maj, resume}] ; une seule automatique, la plus récente.
static func sauvegardes() -> Array:
	var o: Array = []
	var auto := {}
	for s in range(1, EMPLACEMENTS + 1) + [AUTO_A, AUTO_B]:
		var c := chemin(s)
		if not FileAccess.file_exists(c) and FileAccess.file_exists(c + ".bak"):
			c += ".bak"
		elif s == 1 and not FileAccess.file_exists(c):
			c = "user://ville.json"   # ancienne sauvegarde unique
		var r := resume(c)
		if not r.has("name"):
			continue
		var e := {"slot": s, "chemin": c, "maj": FileAccess.get_modified_time(c), "resume": r}
		if s < AUTO_A:
			o.append(e)
		elif auto.is_empty() or int(r.get("auto", 0)) > int(auto.resume.get("auto", 0)):
			auto = e
	if not auto.is_empty():
		o.append(auto)
	return o


## Efface une sauvegarde de ville, avec sa copie de secours et son aperçu (S12) ; une copie
## « .v10.json » d'ancien format n'est jamais supprimée automatiquement (P7-D1).
static func supprimer_ville(slot: int) -> void:
	var c := chemin(slot)
	for path in [c, c + ".bak", c + ".tmp", c.trim_suffix(".json") + ".png"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## Ce que « Continuer » reprend : la partie ou la ville enregistrée en dernier, ou {}.
## {"partie": …} ou {"sauvegarde": …}, avec « texte ».
static func derniere() -> Dictionary:
	var best := {}
	var t := -1
	for p in liste():
		if int(p.maj) > t:
			t = int(p.maj)
			var d: Dictionary = p.derniere
			best = {"partie": p, "texte": "%s · %s" % [nom(p), str(d.get("nom", "aucune ville"))]}
			if bool(p.get("ages", false)):
				best["age"] = int(d.get("age", 1))
				best.texte = "%s · %s" % [nom(p), "%s, %s" % [str(d.get("nom", "")), dire_camp(d)] if not d.is_empty() else "le camp reste à installer"]
	for s in sauvegardes():
		if int(s.maj) > t:
			t = int(s.maj)
			best = {"sauvegarde": s, "texte": str(s.resume.name)}
	return best
