extends RefCounted
## Tous les essais automatiques d'Age Of Serenity, plusieurs à la fois, sans image. Chaque lancement a son propre
## dossier de données : aucune partie du joueur n'est touchée. Les parties d'un même essai se suivent dans un
## seul lancement tant qu'il reste court : ouvrir le jeu et sa carte ne se paie qu'une fois. Les durées vues
## servent la fois suivante à équilibrer les lancements, les plus longs d'abord.
## Depuis le jeu : accueil, « Environnement de test ». Sans le jeu : outils/tests/lancer_serie.gd.

const DOSSIER := "user://essais/serie/"
const ENSEMBLE := 45.0       # s : parties d'un même essai lancées ensemble, au plus
const D_ABORD := 12.0        # s : durée supposée d'une partie jamais vue
const LIMITE := 420.0        # s : un lancement plus long est arrêté, et compte comme un échec
const A_LA_FOIS := 4

## Essai → ses parties ; vide : l'essai est d'un seul tenant.
const ESSAIS := {
	"test_environnement": ["situations", "outils", "controles", "fenetre", "panneau", "parcours"],
	"test_age1": ["donnees", "gestes", "regles", "elevage", "sauver"],
	"test_age2": ["texte", "recherche", "voies", "ecran", "garder"],
	"test_age3": ["texte", "recherche", "voies", "ecran", "garder"],
	"test_age4": ["texte", "conditions", "recolte", "commerce", "raid", "defense", "passer", "rues", "ecran", "garder", "accueil"],
	"test_age5": ["texte", "conditions", "comptes", "passer", "rues", "ecran", "garder", "accueil"],
	"test_age6": ["texte", "conditions", "comptes", "passer", "rues", "ecran", "garder", "accueil"],
	"test_ville6": ["donnees", "charbon", "usines", "energie", "voyages", "soins", "ouvriers", "menus", "sauver"],
	"test_depart": ["arrivee", "tente", "garder", "loin", "souris"],
	"test_route": ["inactif", "trace", "neolithique", "reprise"],
	"test_village": ["donnees", "effets", "ateliers", "bateaux", "chariots", "palissade", "menus", "sauver"],
	"test_combat": ["former", "raid", "regles", "palissade", "ordres", "ecran", "reprise"],
	"test_cite": ["donnees", "effets", "marche", "voisins", "ponts", "villages", "menus", "vue", "sauver"],
	"test_armee": ["nombres", "soldats", "formations", "repaire", "assaut", "machine", "ecran", "reprise"],
	"test_zones": ["nombres", "tracer", "pousser", "installer", "seuls", "vivre", "quartier", "pouvoirs", "ecran", "reprise"],
	"test_ville4": ["donnees", "effets", "etages", "ateliers", "halle", "navires", "menus", "sauver"],
	"test_ville5": ["donnees", "fer", "ateliers", "mers", "tresor", "immeubles", "menus", "sauver"],
	"test_armee4": ["donnees", "former", "armure", "fort", "bombarde", "chateau", "ecran", "sauver"],
	"test_armee5": ["papiers", "ateliers", "mousquet", "bastions", "siege", "canons", "vue", "reprendre"],
	"test_bureaux": ["papiers", "ouverture", "services", "projet", "rayons", "argent", "fiches", "retour"],
	"test_equipes": ["tableau", "former", "feux", "voleurs", "malades", "ordures", "travaux", "hasard", "ecran_eq", "garder_eq"],
	"test_age7": ["lecture", "exigences", "passage7", "rues7", "ecran7", "garder7", "accueil7"],
	"test_armee6": ["texte", "formes", "cadence", "fort", "appel", "fusils", "prise", "fiches", "reouvrir"],
	"test_industrie": ["papiers", "ouverture", "equipe", "matieres", "commande", "fiches", "retour"],
	"test_bourse": ["tableau", "signer", "livrer", "repartir", "bourse", "rouvrir"],
	"test_paysans": ["calcul", "depart", "retenus", "annonces", "reserve", "suite"],
	"test_commerce": ["textes", "boutiques", "ventes", "commandes", "foire", "menus", "garder"],
	"test_terrains": ["modeles", "jeu", "colle"],
	"test_gestion_camp": ["ecran", "lieux", "agir", "jours"],
	"test_planete_camp": ["parcours", "retour", "mondes", "textes"],
	"test_interface": ["camp", "gestion_camp", "zones", "ville", "accueil", "accueil_ages", "gestion", "planete"],
	"test_orbite": ["ville", "accueil"],
	"test_vivante": ["chiffres", "plan", "jours", "recherche", "solutions", "reglages", "dossiers", "epingles", "sauvegarde", "mouvements"],
	"test_camp": [], "test_gestes": [], "test_cadran": [], "test_themes": [], "test_accueil": [], "test_musique": [], "test_ui": [], "test_input": [],
	"test_descente": [], "test_remontee": [], "test_approche": [], "test_memoire": [], "test_systeme": [], "test_solaire": [], "test_villes": [],
	"test_echanges": [], "test_zoom_joueur": [], "test_planete": [], "test_sol_reel": [], "test_relief": [], "test_fonder": [], "test_defense": [],
	"test_i0102": [], "test_i0108": []}

var resultats: Array[Dictionary] = []   # {essai, parties, reussis, rates, duree, notes}
var total := 0                          # lancements prévus
var _file: Array[Dictionary] = []       # {essai, parties, duree}
var _en_cours: Array[Dictionary] = []   # … et pid, depuis, journal
var _durees := {}
var _depuis := 0
var _fini := 0


## Lance toute la série, ou seulement ces essais : « test_zones », « test_zones ecran ».
func commencer(choix: Array = []) -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "durees.json")) if FileAccess.file_exists(DOSSIER + "durees.json") else null
	_durees = d if d is Dictionary else {}
	resultats = []
	_file = grouper(choix)
	total = _file.size()
	_depuis = Time.get_ticks_msec()
	_fini = 0
	suivre()


## Les lancements : des parties d'un même essai ensemble, sans dépasser ENSEMBLE ; les plus longs d'abord.
func grouper(choix: Array = []) -> Array[Dictionary]:
	var l: Array[Dictionary] = []
	for essai: String in ESSAIS:
		var veut := choix.filter(func(x): return str(x).get_slice(" ", 0) == essai)
		if not choix.is_empty() and veut.is_empty():
			continue
		var parties: Array = ESSAIS[essai]
		if not veut.is_empty() and veut.all(func(x): return " " in str(x)):
			parties = parties.filter(func(p): return (essai + " " + p) in veut)
		var g := {"essai": essai, "parties": [], "duree": 0.0}
		for p in parties if not parties.is_empty() else [""]:
			var s := float(_durees.get(essai + " " + p, D_ABORD))
			if g.duree > 0.0 and g.duree + s > ENSEMBLE:
				l.append(g)
				g = {"essai": essai, "parties": [], "duree": 0.0}
			if p != "":
				g.parties.append(p)
			g.duree += s
		l.append(g)
	l.sort_custom(func(a, b): return a.duree > b.duree)
	return l


func en_cours() -> bool:
	return not _file.is_empty() or not _en_cours.is_empty()


## À appeler souvent : relève ce qui est fini, lance la suite. Rend vrai si quelque chose a changé.
func suivre() -> bool:
	var change := false
	for e in _en_cours.duplicate():
		var trop: bool = Time.get_ticks_msec() - int(e.depuis) > LIMITE * 1000.0
		if OS.is_process_running(e.pid) and not trop:
			continue
		if trop:
			OS.kill(e.pid)
		_en_cours.erase(e)
		_relever(e, trop)
		change = true
	while not _file.is_empty() and _en_cours.size() < places():
		_lancer(_file.pop_front())
		change = true
	if change and not en_cours():
		_fini = Time.get_ticks_msec()
		var f := FileAccess.open(DOSSIER + "durees.json", FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(_durees))
	return change


## Lancements à la fois : un par processeur, quatre au plus.
static func places() -> int:
	return clampi(OS.get_processor_count(), 1, A_LA_FOIS)


func _lancer(e: Dictionary) -> void:
	var nom := " ".join([e.essai] + e.parties)
	var ici := ProjectSettings.globalize_path(DOSSIER + nom.replace(" ", "_").left(80)) + "/"
	DirAccess.make_dir_recursive_absolute(ici)
	e.journal = ici + "journal.txt"
	if FileAccess.file_exists(e.journal):
		DirAccess.remove_absolute(e.journal)
	var args := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", e.journal, "-s", "res://outils/tests/%s.gd" % e.essai])
	if not e.parties.is_empty():
		args.append("--")
		args.append_array(PackedStringArray(e.parties))
	# Ses données à part : Godot les range là où le dit cette variable du système.
	var cle := "APPDATA" if OS.get_name() == "Windows" else "XDG_DATA_HOME"
	var avant := OS.get_environment(cle)
	OS.set_environment(cle, ici.trim_suffix("/"))
	e.pid = OS.create_process(OS.get_executable_path(), args)
	if avant != "":
		OS.set_environment(cle, avant)
	else:
		OS.unset_environment(cle)
	e.depuis = Time.get_ticks_msec()
	_en_cours.append(e)


func _relever(e: Dictionary, trop: bool) -> void:
	var t := FileAccess.get_file_as_string(e.journal) if FileAccess.file_exists(e.journal) else ""
	var r := lire(t)
	r.merge({"essai": e.essai, "parties": e.parties, "duree": (Time.get_ticks_msec() - int(e.depuis)) / 1000.0})
	if trop:
		r.notes.append("arrêté après %d s" % int(LIMITE))
	elif OS.get_process_exit_code(e.pid) != 0 and r.rates == 0:
		r.notes.append("sorti en erreur (%d)" % OS.get_process_exit_code(e.pid))
	elif r.reussis + r.rates == 0:
		r.notes.append("aucun résultat")
	if not r.notes.is_empty() and r.rates == 0:
		r.rates = 1
	resultats.append(r)
	var cles: Array = e.parties.map(func(p): return e.essai + " " + p) if not e.parties.is_empty() else [e.essai + " "]
	for c in cles:   # à parts égales : on ne sait pas ce que chacune a pris
		_durees[c] = snappedf(r.duree / cles.size(), 0.1)


## Ce que dit le journal d'un essai : {reussis, rates, notes : les échecs et les erreurs}.
static func lire(t: String) -> Dictionary:
	var o := {"reussis": 0, "rates": 0, "notes": []}
	var fin := RegEx.create_from_string("(\\d+) réussis?, (\\d+) éch").search_all(t)
	for l in t.split("\n"):
		if l.begins_with("TEST OK"):
			o.reussis += 1
		elif l.contains("ÉCHEC") or l.begins_with("SCRIPT ERROR: Parse Error") or l.begins_with("SCRIPT ERROR: Compile Error"):
			o.notes.append(l.strip_edges().left(220))
	if not fin.is_empty():
		o.reussis = int(fin[-1].get_string(1))
		o.rates = int(fin[-1].get_string(2))
	else:
		o.rates = o.notes.size()
		var boutons := RegEx.create_from_string("(\\d+) boutons, (\\d+) sans action").search(t)   # test_ui compte des boutons
		if boutons != null:
			o.reussis = int(boutons.get_string(1)) - int(boutons.get_string(2))
			o.rates = maxi(o.rates, int(boutons.get_string(2)))
	return o


func arreter() -> void:
	_file.clear()
	for e in _en_cours:
		OS.kill(e.pid)
	_en_cours.clear()


func compter(quoi: String) -> int:
	return resultats.reduce(func(n, r): return n + int(r[quoi]), 0)


func dire() -> String:
	var s := int(((Time.get_ticks_msec() if en_cours() else _fini) - _depuis) / 1000.0)
	var t := "%d min %02d" % [int(s / 60.0), s % 60]
	if en_cours():
		return "%d sur %d, %s. %d contrôles réussis, %d échoués." % [resultats.size(), total, t, compter("reussis"), compter("rates")]
	if resultats.size() < total:
		return "Arrêtés après %d sur %d. %d contrôles réussis, %d échoués." % [resultats.size(), total, compter("reussis"), compter("rates")]
	return "Terminés en %s : %d contrôles réussis, %s." % [t, compter("reussis"), "aucun échec" if compter("rates") == 0 else "%d échoués" % compter("rates")]


## Une ligne par échec : l'essai, puis ce qu'il a dit.
func echecs() -> Array:
	var l := []
	for r in resultats:
		if r.rates > 0:
			l.append("%s %s : %s" % [r.essai, ", ".join(r.parties), " ; ".join(r.notes.slice(0, 3))])
	return l


func rapport() -> String:
	var l := ["Age Of Serenity, essais automatiques", dire()] + echecs()
	for r in resultats:
		l.append("%s %s : %d réussis, %d échoués, %d s" % [r.essai, ", ".join(r.parties), r.reussis, r.rates, roundi(r.duree)])
	return "\n".join(l)
