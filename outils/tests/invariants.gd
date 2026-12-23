extends RefCounted
## Invariants vérifiés après chaque jour simulé (intervention I-00-03, plan de tests §2.3).
## Un invariant porte l'intervention qui l'active : ceux qui n'ont pas encore d'objet dans la
## révision 17 sont listés mais désactivés, et n'échouent jamais.
## Utilisation :
##   const Inv = preload("res://outils/tests/invariants.gd")
##   var echecs: Array = Inv.check_all(g)   # [] si tout va bien ; sinon des textes

## id → [actif, intervention qui l'active, description]
const LISTE := {
	"INV-01": [false, "I-02-02", "population affichée = Σ taille × poids des ménages"],
	"INV-02": [true, "I-00-03", "chaque personne dans un seul ménage, ménage logé dans un bâtiment existant"],
	"INV-03": [false, "I-03-01", "titulaires ≤ postes ouverts, par entreprise et niveau"],
	"INV-04": [true, "I-00-03", "au plus un emploi ou une école par personne, compteurs de lieux exacts"],
	"INV-05": [true, "I-01-06", "Σ écritures du grand livre = variation du solde"],
	"INV-06": [true, "I-00-03", "aucune référence vers une entité disparue"],
	"INV-07": [true, "I-00-03", "aucun identifiant ≥ compteur ; personnes et ménages, tables identifiant → indice (I-01-04)"],
	"INV-08": [true, "I-00-03", "âges valides"],
	"INV-09": [true, "I-00-03", "valeurs dans leurs bornes"],
	"INV-10": [true, "I-01-05", "chaque cause renvoie à un événement existant et plus ancien"],
	"INV-11": [false, "I-07-02", "liens sociaux réciproques, 6 au plus hors famille"],
	"INV-12": [true, "I-01-05", "aucun événement traité deux fois par un même abonné"],
}


static func actifs() -> Array:
	var out := []
	for k in LISTE.keys():
		if LISTE[k][0]:
			out.append(k)
	return out


## Vérifie tous les invariants actifs. Renvoie la liste des échecs (au plus 5 par invariant).
static func check_all(g) -> Array:
	var out := []
	for k in LISTE.keys():
		if not LISTE[k][0]:
			continue
		var e: Array = call_inv(k, g)
		for i in mini(e.size(), 5):
			out.append("%s %s" % [k, e[i]])
		if e.size() > 5:
			out.append("%s … %d échecs au total" % [k, e.size()])
	return out


static func call_inv(k: String, g) -> Array:
	match k:
		"INV-02": return inv02(g)
		"INV-04": return inv04(g)
		"INV-05": return inv05(g)
		"INV-06": return inv06(g)
		"INV-07": return inv07(g)
		"INV-08": return inv08(g)
		"INV-09": return inv09(g)
		"INV-10": return inv10(g)
		"INV-12": return inv12(g)
	return []


## INV-02 : agent → ménage valide, même logement, et présent parmi les membres du ménage ;
## Σ tailles des ménages = nombre de personnes (agents et personnes sans agent, I-02-02) ; aucun
## ménage vide. Lot 5+ (I-05-00) : un ménage à la rue n'a pas de bâtiment (−1, D-99 A) ; les autres
## (logés ou hébergés) ont un bâtiment qui existe.
static func inv02(g) -> Array:
	var e := []
	var c = g._citizens
	if c == null:
		return e
	var hh = c.hh
	var total := 0
	for h in hh.n:
		total += int(hh.size[h])
		if int(hh.size[h]) == 0:
			e.append("ménage %d vide" % h)
		var rue: bool = "hstate" in hh and int(hh.hstate[h]) == 6   # HS_RUE (I-04-02)
		if rue:
			if int(hh.home[h]) != -1:
				e.append("ménage %d à la rue avec le bâtiment %d" % [h, hh.home[h]])
		elif not g._bld.has(int(hh.home[h])):
			e.append("ménage %d logé dans le bâtiment %d inexistant" % [h, hh.home[h]])
	var n_pers: int = c.n_pers if "n_pers" in c else c.count
	if total != n_pers:
		e.append("Σ tailles des ménages %d ≠ %d personnes" % [total, n_pers])
	for i in c.count:
		var h: int = c._hh[i]
		if h < 0 or h >= hh.n:
			e.append("agent %d : ménage %d hors liste" % [i, h])
			continue
		if int(hh.home[h]) != int(c._home[i]):
			e.append("agent %d : logement %d ≠ celui du ménage %d" % [i, c._home[i], hh.home[h]])
		var found := false
		for m in int(hh.size[h]):
			if hh.member(h, m) == i:
				found = true
				break
		if not found:
			e.append("agent %d absent des membres du ménage %d" % [i, h])
	return e


## INV-04 : un seul lieu (travail ou école) par agent, qui existe ; le compteur _work_n de chaque
## lieu est égal au nombre d'agents qui y sont affectés.
static func inv04(g) -> Array:
	var e := []
	var c = g._citizens
	if c == null:
		return e
	var n := {}
	for i in c.count:
		var w: int = c._work[i]
		if w < 0:
			continue
		if not g._bld.has(w):
			e.append("agent %d : lieu %d inexistant" % [i, w])
		n[w] = int(n.get(w, 0)) + 1
	for w in c._work_n.keys():
		if int(c._work_n[w]) != int(n.get(w, 0)):
			e.append("lieu %d : compteur %d ≠ %d agents affectés" % [w, c._work_n[w], n.get(w, 0)])
	for w in n.keys():
		if not c._work_n.has(w):
			e.append("lieu %d : %d agents mais aucun compteur" % [w, n[w]])
	return e


## INV-06 : logements des agents, incidents ouverts, arrêts de bus.
static func inv06(g) -> Array:
	var e := []
	var c = g._citizens
	if c:
		for i in c.count:
			if not g._bld.has(int(c._home[i])):
				e.append("agent %d : logement %d inexistant" % [i, c._home[i]])
	if g._dispatch:
		for inc in g._dispatch.incidents:
			if bool(inc.get("done", false)):
				continue
			var b := int(inc.bld)
			if b >= 0 and not g._bld.has(b):
				e.append("incident %d : bâtiment %d inexistant" % [int(inc.id), b])
	if g._fleet:
		for li in g._fleet.lines.size():
			for s in g._fleet.lines[li].stops:
				if int(s) < 0 or int(s) >= g.N * g.N or g._road[int(s)] == 0:
					e.append("ligne %d : arrêt %d hors route" % [li, int(s)])
	return e


## INV-07 : aucun identifiant ≥ compteur de son type dans le registre (I-01-04) : bâtiments
## (clés de _bld), personnes (pid) et ménages (hid), sans doublon ; tables identifiant →
## indice exactes.
static func inv07(g) -> Array:
	var e := []
	var r = g._registry
	for id in g._bld.keys():
		if not r.issued("bid", int(id)):
			e.append("bâtiment %d hors de [1 ; %d[" % [id, r.next_id.bid])
	var c = g._citizens
	if c == null:
		return e
	# Lot 5+ (I-05-00) : la table couvre toutes les personnes, agents et sans agent (I-02-02).
	var n_pers: int = c.n_pers if "n_pers" in c else c.count
	if c._pid_idx.size() != n_pers:
		e.append("table des personnes : %d entrées pour %d personnes" % [c._pid_idx.size(), n_pers])
	for i in n_pers:
		var p: int = c._pid[i]
		if not r.issued("pid", p):
			e.append("personne %d : pid %d hors de [1 ; %d[" % [i, p, r.next_id.pid])
		if int(c._pid_idx.get(p, -1)) != i:
			e.append("personne %d : pid %d → indice %d" % [i, p, int(c._pid_idx.get(p, -1))])
	var hh = c.hh
	if hh.index_of_hid.size() != hh.n:
		e.append("table des ménages : %d entrées pour %d ménages" % [hh.index_of_hid.size(), hh.n])
	for h in hh.n:
		var k: int = hh.hid[h]
		if not r.issued("hid", k):
			e.append("ménage %d : hid %d hors de [1 ; %d[" % [h, k, r.next_id.hid])
		if int(hh.index_of_hid.get(k, -1)) != h:
			e.append("ménage %d : hid %d → indice %d" % [h, k, int(hh.index_of_hid.get(k, -1))])
	return e


## INV-08 : tranche d'âge 0, 1 ou 2 (révision 17 ; dates de naissance à partir de I-02-01).
static func inv08(g) -> Array:
	var e := []
	var c = g._citizens
	if c:
		for i in c.count:
			if int(c._age[i]) > 2:
				e.append("agent %d : tranche d'âge %d" % [i, c._age[i]])
	return e


## INV-09 : points de vie, suie, satisfaction, impôts, argent fini.
static func inv09(g) -> Array:
	var e := []
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		var hp := float(b.get("hp", 100.0))
		if hp < 0.0 or hp > 100.0:
			e.append("bâtiment %d : hp %.2f" % [id, hp])
		var so := float(b.get("soot", 0.0))
		if so < 0.0 or so > 1.0:
			e.append("bâtiment %d : suie %.3f" % [id, so])
		var sat := float(b.get("sat", 0.5))
		if sat < 0.0 or sat > 1.0 or is_nan(sat):
			e.append("bâtiment %d : satisfaction %.3f" % [id, sat])
	for z in range(1, 6):
		if int(g._tax[z]) < 0 or int(g._tax[z]) > 20:
			e.append("impôt de la zone %d : %d" % [z, g._tax[z]])
	if is_nan(float(g._money)) or is_inf(float(g._money)):
		e.append("argent non fini")
	return e


## INV-10 (I-01-05) : la cause de chaque événement récent est −1 ou un événement plus ancien,
## encore connu s'il est dans la fenêtre des récents ; aucune cause invalide refusée par le bus.
static func inv10(g) -> Array:
	var e := []
	var ev = g._ev
	if ev == null:
		return e
	if int(ev.causes_invalides) > 0:
		e.append("%d causes invalides publiées" % ev.causes_invalides)
	var plus_ancien: int = int(ev.recents[0].id) if not ev.recents.is_empty() else 0
	for r in ev.recents:
		var c := int(r.cause)
		if c < 0:
			continue
		if c >= int(r.id):
			e.append("événement %d : cause %d pas plus ancienne" % [r.id, c])
		elif c >= plus_ancien and not ev._par_id.has(c):
			e.append("événement %d : cause %d inconnue" % [r.id, c])
	return e


## INV-12 (I-01-05) : aucun abonné n'a reçu deux fois le même événement.
static func inv12(g) -> Array:
	var e := []
	var ev = g._ev
	if ev == null:
		return e
	for rang in ev.recus.keys():
		var vu := {}
		for id in ev.recus[rang]:
			if vu.has(id):
				e.append("abonné %d : événement %d reçu deux fois" % [rang, id])
			vu[id] = true
	return e


## INV-05 (I-01-06) : solde = solde d'ouverture + somme des écritures du grand livre (au
## centime près) ; aucune catégorie hors liste.
static func inv05(g) -> Array:
	var e := []
	var l = g.get("_ledger")
	if l == null:
		return e
	var d: float = l.ecart()
	if absf(d) > 0.01:
		e.append("solde %.2f, ouverture + écritures %.2f : écart %.4f €" % [g._money, l.solde_ref + l.cumul, d])
	if int(l.categories_inconnues) > 0:
		e.append("%d écritures sous une catégorie inconnue" % l.categories_inconnues)
	return e

