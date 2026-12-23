extends RefCounted
## Catalogue des blocs du tableau de bord. Un bloc décrit ce qu'il montre, en petit (s), moyen (m),
## grand (g) ou dans sa propre fenêtre (x), par une liste de briques (briques.gd) ; le même bloc sert au tableau, à la fenêtre
## agrandie et aux épingles de l'écran de jeu. cockpit.gd dit où mènent les clics.

const Kit := preload("res://bench/ui/kit.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Chiffres := preload("res://bench/gestion/chiffres.gd")
const Plan := preload("res://bench/gestion/plan.gd")

## bloc : [nom, thème, chiffre qui l'explique, taille habituelle].
const NOMS := {
	"moral": ["Moral des habitants", "habitants", "moral", "m"],
	"causes": ["Ce qui fait baisser le moral", "habitants", "moral", "m"],
	"dimensions": ["Satisfaction, domaine par domaine", "habitants", "moral", "m"],
	"opinion": ["Ce qu'on pense de vos décisions", "habitants", "opinion", "s"],
	"reseaux": ["Capacité des réseaux", "reseaux", "cap0", "m"],
	"raccords": ["Bâtiments pas servis", "reseaux", "coupes", "m"],
	"couverture": ["Services assez proches", "securite", "cov0", "m"],
	"delinquance": ["Délinquance par quartier", "securite", "crime", "m"],
	"secours": ["Secours, hier", "securite", "interv", "m"],
	"emploi": ["Chômage et emploi", "travail", "chomage", "m"],
	"entreprises": ["Santé des entreprises", "travail", "difficulte", "s"],
	"caisse": ["Argent en caisse", "argent", "argent", "m"],
	"budget": ["Où va l'argent, par mois", "argent", "reel", "m"],
	"menages": ["Situation des ménages", "logement", "difficiles", "m"],
	"loyers": ["Part du revenu dans le loyer", "logement", "effort", "s"],
	"trajet": ["Trajet vers le travail", "deplacements", "trajet", "s"],
	"modes": ["Comment on se déplace", "deplacements", "mode0", "s"],
	"priorites": ["À régler en premier", "habitants", "moral", "m"],
	"carte": ["Carte de la ville", "habitants", "moral", "g"],
	"nouvelles": ["Ce qui vient de changer", "habitants", "moral", "m"],
	"decisions": ["Effet de vos décisions", "habitants", "moral", "m"],
	"mairie": ["Mairie", "habitants", "opinion", "m"],
	"batiments": ["Bâtiments", "logement", "capacite", "m"],
}

const TABLEAUX := {
	"essentiel": ["Essentiel", [["carte", "g"], ["priorites", "m"], ["moral", "m"], ["reseaux", "m"], ["causes", "m"], ["budget", "m"], ["emploi", "s"], ["loyers", "s"]]],
	"argent": ["Argent", [["caisse", "g"], ["budget", "m"], ["emploi", "m"], ["entreprises", "m"], ["menages", "m"], ["loyers", "s"], ["trajet", "s"], ["decisions", "m"]]],
	"habitants": ["Habitants", [["moral", "g"], ["causes", "m"], ["dimensions", "m"], ["couverture", "m"], ["delinquance", "m"], ["opinion", "m"], ["modes", "s"], ["trajet", "s"]]],
}

const FLUX_NOMS := {"impots_m": "Impôts habitants", "impots_e": "Impôts entreprises", "foncier": "Terrains", "echanges": "Échanges", "etat": "Aide de l'État", "tickets": "Tickets de bus",
	"politiques": "Politiques", "services": "Services et routes", "agents": "Agents publics", "aides_v": "Aides", "emprunts": "Emprunts", "pertes": "Vols et sinistres"}


## Briques d'un bloc. c : cockpit.gd (ch, per, calque, aller_*) ; h : hauteur des courbes (px de maquette).
static func parts(id: String, t: String, c) -> Array:
	var ch = c.ch
	var g = c.game
	var petit := t == "s"
	var h: float = {"s": 54.0, "m": 150.0, "g": 210.0}.get(t, 300.0)
	match id:
		"moral":
			return _suivi(c, "moral", t, h, {"aire": true, "min": 0.0, "actes": [10, 11, 12, 13, 14, 15, 16, 21, 25, 26, 27]})
		"opinion":
			if petit:
				return _suivi(c, "opinion", t, h)
			var l := []
			for k in ch.GROUPES:
				l.append(_part(c, "op_" + k, ch.GROUPES[k]))
			l.sort_custom(func(a, b): return a.v < b.v)
			return [_grand(ch, "opinion"), {"t": "lignes", "genre": "barre", "h": 38, "l": l}]
		"causes":
			var l := []
			var max_v := 1.0
			for x in ch.causes():
				if float(x[2]) >= 0.5:
					max_v = maxf(max_v, x[2])
					l.append({"k": x[0], "nom": x[1], "v": x[2], "f": "pts", "part": float(x[2]) / max_v, "coul": Briques.SERIES[1], "a": c.aller_cause.bind(x[0])})
			l = l.slice(0, 3 if petit else (6 if t == "m" else 14))
			if l.is_empty():
				return [_vide("Rien ne pèse sur le moral en ce moment.")]
			return [{"t": "lignes", "genre": "barre", "h": 42, "l": l}] + ([] if petit else [_note("Points de moral perdus, en moyenne par logement.")])
		"dimensions":
			var l := []
			for k in 7:
				l.append(_part(c, "dim%d" % k, ch.DIMS[k]))
			l.sort_custom(func(a, b): return a.v < b.v)
			return [{"t": "lignes", "genre": "barre", "h": 40, "l": l.slice(0, 3 if petit else 7)}]
		"reseaux":
			var l := []
			var noms := ["Électricité", "Eau", "Déchets", "Eaux usées"]
			for i in 4:
				var u: Array = ch.reseau(i)
				var sans: int = ch.passe.sans[i]
				var part: float = u[0] / u[1] if u[1] > 0.0 else 0.0
				l.append({"k": i, "nom": noms[i], "ic": ["elec", "eau", "trash", "vagues"][i], "val": "%s sur %s" % [ch.nb(u[0]), ch.nb(u[1])], "part": part,
					"coul": Briques.PLEIN_STATUT[2 if sans > 0 else (1 if part > 0.85 else 0)], "a": c.aller_pb.bind(["elec", "eau", "dechets", "egouts"][i]),
					"note": "%s bâtiment%s pas servi%s" % [ch.nb(sans), "s" if sans > 1 else "", "s" if sans > 1 else ""] if sans > 0 else ("Aucun bâtiment à servir" if ch.passe.n == 0 else "Tout le monde est servi")})
			return [{"t": "lignes", "genre": "reseau", "l": l.slice(0, 2 if petit else 4), "h": 60 if petit else 68}]
		"raccords":
			if petit:
				return _suivi(c, "coupes", t, h, {"cible": null})
			return [_courbe(c, [["Sans électricité", "coupes"], ["Sans ramassage", "sdechets"], ["Sans épuration", "segouts"]], h + 40.0, {"min": 0.0, "actes": [10, 25, 26, 27]})]
		"couverture":
			var l := []
			for k in 6:
				var x: Array = ch.COUVERTURE[k]
				l.append({"k": k, "nom": x[0], "ic": x[1], "v": ch.valeur("cov%d" % k), "f": "p", "part": ch.couv[k], "a": c.aller_pb.bind(x[2])})
			return [{"t": "lignes", "genre": "barre", "h": 42, "l": l.slice(0, 3 if petit else 6)}] + ([] if petit else [_note("Part des logements bien servis.")])
		"delinquance":
			if petit:
				return _suivi(c, "crime", t, h)
			return [_grand(ch, "crime"), _damier(c)]
		"secours":
			if petit:
				return _suivi(c, "interv", t, h)
			var d = g._dispatch
			if d == null:
				return [_vide("Aucun appel pour l'instant.")]
			var l := []
			for x in [["Pompiers", 0], ["Ambulances", 1], ["Police, accidents", 2], ["Police, vols", 3]]:
				var n := int(d.last.n[x[1]])
				var del: float = d.avg_delay(x[1], d.last)
				l.append([x[0], ch.nb(n), ch.nb(d.last.arrived[x[1]]), ch.ecrire("s", del) if del > 0.0 else "—"])
			var v := int(d.last.theft_loss)
			var p := int(d.last.theft_caught)
			return [{"t": "tableau", "tete": ["Service", "Appels", "Arrivés", "Attente"], "l": l},
				_note("%d cambriolage%s réussi%s, %d auteur%s arrêté%s." % [v, "s" if v > 1 else "", "s" if v > 1 else "", p, "s" if p > 1 else "", "s" if p > 1 else ""])]
		"emploi":
			if petit:
				return _suivi(c, "chomage", t, h)
			return [_grand(ch, "chomage", "de chômage"), _courbe(c, [["Postes proposés", "emplois"], ["Actifs", "actifs"], ["Postes occupés", "occupes"]], h, {"min": 0.0})]
		"entreprises":
			var e = g._economy
			var nb := int(ch.valeur("entreprises"))
			var mal := roundi(ch.valeur("difficulte") * nb / 100.0)
			if e == null or nb == 0:
				return [_vide("Aucune entreprise pour l'instant. Zonez des commerces, des bureaux ou des usines.")]
			var o := [{"t": "grand", "v": float(mal), "f": "n", "st": -1, "ec": ["en difficulté sur %s" % ch.nb(nb), 0, 0.0]},
				{"t": "partage", "parts": [[mal, Briques.PLEIN_STATUT[2]], [nb - mal, Briques.PLEIN_STATUT[0]]]}]
			if petit:
				return o + [_note(ch.ecart("difficulte")[2])]
			if e.by_type.is_empty():
				return o + [_note("Le détail par métier sera compté demain.")]
			var l := []
			var types: Array = e.by_type.keys()
			types.sort_custom(func(a, b): return int(e.by_type[a]) > int(e.by_type[b]))
			var mx: float = e.by_type[types[0]] if not types.is_empty() else 1
			for k in types.slice(0, 4 if t == "m" else 12):
				l.append({"k": k, "nom": str(k), "v": float(e.by_type[k]), "f": "n", "part": float(e.by_type[k]) / mx})
			return o + [{"t": "lignes", "genre": "barre", "h": 42, "l": l}]
		"caisse":
			return _suivi(c, "argent", t, h, {"actes": [10, 11, 12, 13, 14, 15, 25, 27]})
		"budget":
			var l := []
			var mx := 1.0
			var tot := 0.0
			for k in ch.FLUX:
				var v: float = ch.valeur(k)
				tot += v
				if absf(v) >= 1.0:
					mx = maxf(mx, absf(v))
					l.append([k, FLUX_NOMS[k], v])
			l.sort_custom(func(a, b): return absf(a[2]) > absf(b[2]))
			var place := 4 if petit else (8 if t == "m" else 12)
			if l.size() > place:   # la fin de la liste tient en une ligne : le total reste juste
				var reste := 0.0
				for x in l.slice(place - 1):
					reste += x[2]
				l = l.slice(0, place - 1) + [["autres", "Le reste", reste]]
			var lignes := l.map(func(x): return {"k": x[0], "nom": x[1], "v": x[2], "f": "ec", "div": x[2] / mx, "a": c.aller_fait.bind(x[0]) if ch.F.has(x[0]) else c.agrandir.bind("budget")})
			var mesure: int = ch.suivi.flux.size()
			var sous := "par mois, mesuré sur %d jour%s" % [mesure, "s" if mesure > 1 else ""] if mesure > 0 else "par mois, selon le budget"
			var li := {"t": "lignes", "genre": "flux", "l": lignes, "h": 26 if t == "m" else 29}
			if petit:
				return [li]
			return [{"t": "grand", "v": ch.valeur("reel"), "f": "ec", "st": -1, "ec": [sous, 0, 0.0]}, li, _note("À gauche ce qui sort, à droite ce qui rentre.")]
		"menages":
			if g._citizens == null or ch._somme(g._citizens.hh.by_state) < 1.0:
				return [_vide("Les ménages seront comptés à la fin du premier jour.")]
			var e: Array = g._citizens.hh.by_state
			var l := []
			var mx := 1.0
			for k in range(1, 7):
				mx = maxf(mx, e[k])
			for k in range(1, 7):
				l.append({"k": k, "nom": ch.MENAGES[k], "v": float(e[k]), "f": "n", "part": float(e[k]) / mx, "coul": Briques.SERIES[1]})
			var tete := {"t": "grand", "v": 100.0 * e[0] / ch._somme(e), "f": "p", "st": -1, "ec": ["des ménages sans difficulté" if not petit else "sans difficulté", 0, 0.0]}
			return [tete, {"t": "lignes", "genre": "barre", "h": 38, "l": l.slice(0, 1 if petit else 6)}]
		"loyers":
			if petit:
				return _suivi(c, "effort", t, h, {}, "du revenu part dans le loyer")
			return [_grand(ch, "effort", "du revenu part dans le loyer"), _courbe(c, [["Revenu médian", "revenu"], ["Loyer médian", "loyer"]], h, {"min": 0.0, "f": "e"})]
		"trajet":
			return _suivi(c, "trajet", t, h, {"min": 0.0})
		"modes":
			var tot := 0.0
			for k in 5:
				tot += ch.valeur("mode%d" % k)
			if tot < 1.0:
				return [_vide("Aucun trajet compté hier.")]
			var l := []
			for k in 5:
				var v: float = ch.valeur("mode%d" % k)
				l.append({"k": k, "nom": ch.MODES[k], "v": v / tot * 100.0, "f": "p", "part": v / tot, "a": c.aller_fait.bind("mode%d" % k)})
			return [{"t": "lignes", "genre": "barre", "h": 40, "l": l.slice(0, 3 if petit else 5)}] + ([] if petit else [_note("Part des trajets d'hier.")])
		"priorites":
			var l := []
			for p in ch.problemes().slice(0, 3 if petit else (6 if t == "m" else 20)):
				l.append({"k": p.id, "nom": p.court, "ic": p.ic, "ic_c": Briques.COUL_STATUT[p.sev], "val": "+%s" % ch.nb(p.gain) if p.gain >= 1.0 else "—", "bulle": p.titre, "a": c.aller_pb.bind(p.id)})
			if l.is_empty():
				return [_vide("Rien d'urgent. Zonez des logements pour accueillir vos premiers habitants." if ch.passe.n == 0 else "Rien d'urgent : la ville tourne bien.")]
			return [{"t": "lignes", "genre": "prio", "h": 38 if petit else 42, "l": l}] + ([] if petit else [_note("À droite, les points de moral à gagner.")])
		"carte":
			var o := [{"t": "plan", "calque": c.calque, "forme": t}]
			if not petit:
				var l := []
				for k in (Plan.CALQUES if t == "x" else Plan.COURT):
					l.append([k, Plan.CALQUES[k][0]])
				o.append({"t": "puces", "l": l, "choisi": c.calque, "a": c.choisir_calque})
			return o
		"nouvelles":
			var l := []
			var f: Array = ch.suivi.fil
			for i in range(f.size() - 1, maxi(-1, f.size() - 1 - (3 if petit else (7 if t == "m" else 30))), -1):
				var x: Array = f[i]
				var x_pb: String = x[4]
				var li := {"k": "%d%s" % [x[0], x[3]], "nom": x[3], "ic": x[2] if x[1] != "bon" else "check", "ic_c": Briques.COUL_STATUT[2] if x[1] == "mal" else (Briques.COUL_STATUT[0] if x[1] == "bon" else Kit.LIMBE), "bout": ch.jour_court(x[0]), "bulle": x[3]}
				if x_pb != "" and not ch.probleme(x_pb).is_empty():
					li["a"] = c.aller_pb.bind(x_pb)
				l.append(li)
			return [_vide("Rien de nouveau. Les prochains changements apparaîtront ici.")] if l.is_empty() else [{"t": "lignes", "genre": "fil", "l": l}]
		"decisions":
			var l := []
			for x in ch.decisions().slice(0, 2 if petit else (5 if t == "m" else 9)):
				var nom: String = g.SVC[x[0]].name
				var plus: String = ch.nb(x[2]) + (" " if ch.SANS.has(x[1]) else "\u00a0% ")
				l.append({"k": x[0], "ic": ch.ICONES[x[0]], "ic_c": Briques.COUL_STATUT[0], "nom": "+" + plus + x[3], "note": "%d × %s, depuis le %s" % [x[4], nom, ch.jour_court(x[5])] if x[4] > 1 else "%s, le %s" % [nom, ch.jour_court(x[5])], "a": c.aller_fait.bind(x[1])})
			return [_vide("Construisez quelque chose : son effet mesuré s'affichera ici le lendemain.")] if l.is_empty() else [{"t": "lignes", "genre": "effet", "l": l}]
		"mairie":
			var l := []
			if g._politics and int(g._politics.next_election) >= 0:
				var j := int(g._politics.next_election) - int(g._last_day)
				l.append({"k": "vote", "nom": "Prochaine élection", "ic": "flag", "val": "dans %s jours" % ch.nb(j) if j > 0 else "aujourd'hui", "a": c.aller_dossier.bind(5)})
			var n := 0
			if g._policies:
				for p in g._policies.list.values():
					n += int(str(p.etat) == "active" and str(p.m) != "contrat")
			l.append({"k": "pol", "nom": "Politiques en cours", "ic": "news", "val": ch.nb(n), "a": c.aller_dossier.bind(5)})
			if g._gov:
				var att := 0
				for s in g._gov.SERVICES:
					att += (g._gov.queues[s] as Array).size()
				l.append({"k": "dos", "nom": "Dossiers en attente", "ic": "folder", "val": ch.nb(att), "a": c.aller_dossier.bind(5)})
			l.append({"k": "imp", "nom": "Impôts et budgets", "ic": "regler", "val": "régler", "a": c.aller_reglages})
			return [_grand(ch, "opinion", "d'opinions favorables"), {"t": "lignes", "genre": "aller", "l": l.slice(0, 1 if petit else 4)}]
		"batiments":
			var l := []
			for x in [["Tous les bâtiments", "liste", g._bld.size(), 0], ["Sans électricité", "elec", ch.passe.sans[0], 2], ["Sans eau", "eau", ch.passe.sans[1], 3], ["Abandonnés", "home", ch.passe.abandon, 4],
					["Services saturés", "alert", ch.passe.satures.size(), 5], ["En chantier", "gear", ch.passe.chantiers, 6]]:
				l.append({"k": x[0], "nom": x[0], "ic": x[1], "v": float(x[2]), "f": "n", "a": c.aller_batiments.bind(x[3])})
			return [{"t": "lignes", "genre": "aller", "l": l.slice(0, 2 if petit else 6)}]
	return []


static func _note(x: String) -> Dictionary:
	return {"t": "note", "x": x}


static func _vide(x: String) -> Dictionary:
	return {"t": "note", "x": x, "forme": "v"}


static func _part(c, id: String, nom: String) -> Dictionary:
	var v: float = c.ch.valeur(id)
	return {"k": id, "nom": nom, "v": v, "f": "p", "part": v / 100.0, "a": c.aller_fait.bind(id)}


static func _grand(ch, id: String, mot := "") -> Dictionary:
	var e: Array = ch.ecart(id)
	var f: String = ch.F[id][2]
	return {"t": "grand", "v": ch.valeur(id), "f": f, "st": ch.statut(id), "ec": [mot, 0, 0.0] if mot != "" else [e[2], e[1], e[0]]}


## Un chiffre, son état, son changement et sa courbe.
static func _suivi(c, id: String, t: String, h: float, o := {}, mot := "") -> Array:
	var x: Array = c.ch.F[id]
	var g := _grand(c.ch, id, mot)
	if t == "s" and g.f == "e":
		g.f = "ec"
	var opt := {"h": h + (40.0 if t == "m" else 0.0), "nu": t == "s"}
	if not (x[3] as Array).is_empty() and float(x[3][0]) != 0.0:
		opt["cible"] = x[3][0]
		opt["ciblet"] = x[5]
	opt.merge(o, true)
	if t == "s":
		opt.erase("min")
	return [g, _courbe(c, [[x[1], id]], opt.h, opt)]


static func _courbe(c, s: Array, h: float, o := {}) -> Dictionary:
	var ch = c.ch
	var d := {"t": "courbe", "forme": str(s.size()), "h": h, "per": c.per, "f": ch.F[s[0][1]][2], "s": s.map(func(x): return {"nom": x[0], "v": ch.serie(x[1])})}
	d.merge(o, true)
	d.h = h
	return d


static func _damier(c) -> Dictionary:
	var g = c.game
	var n: PackedInt32Array = c.ch.passe.quartier
	var v := []
	for q in n.size():
		v.append(clampf(float(g._q_crime[q]), 0.0, 1.0) if n[q] > 0 and q < g._q_crime.size() else NAN)
	return {"t": "damier", "cote": int(g.N / float(g.Q_SIZE)), "v": v, "nom": func(q): return g._quarter_name(q),
		"dire": func(q): return "Quartier %s : %s de délinquance, %d bâtiments. Cliquez pour y aller." % [g._quarter_name(q), c.ch.ecrire("p", float(g._q_crime[q]) * 100.0), n[q]], "a": c.aller_quartier}
