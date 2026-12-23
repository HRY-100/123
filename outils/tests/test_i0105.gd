extends SceneTree
## Intervention I-01-05 : bus d'événements (T-INT-10, INV-10, INV-12).
## godot --headless --path . -s res://outils/tests/test_i0105.gd
## Doit finir par « TEST i0105 : N réussis, 0 échecs ».
const VilleRef = preload("res://outils/tests/ville_ref.gd")
const Inv = preload("res://outils/tests/invariants.gd")

var g
var c
var ev
var t := 0.0
var step := 0
var ok := 0
var ko := 0
var recus := []          # [abonné, id, jour de l'événement, jour de réception]
var publie_40 := []      # identifiants publiés par l'étape 40


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


func noter(nom: String) -> Callable:
	return func(r): recus.append([nom, int(r.id), int(r.day), int(g._last_day)])


func de(nom: String) -> Array:
	return recus.filter(func(x): return x[0] == nom)


func _process(d: float) -> bool:
	t += d
	if step == 0 and g != null and g._booted:
		step = 1
		_run()
	return t > 1500.0


func _run() -> void:
	await VilleRef.build(g)
	await frames(30)
	g._set_speed(0.0)
	g._clock.flush()
	c = g._clock
	ev = g._ev
	check("bus présent, aucun abonné dans le jeu", ev != null and ev._abonnes.is_empty() and ev.en_attente() == 0)

	# --- Compatibilité : post() et le journal affiché ---
	var n0: int = ev.next_eid
	var t0: int = int(ev.total.get("info", 0))
	ev.post("info", "Essai de compatibilité")
	var e0: Array = ev.entries[0]
	check("post() : même ligne de journal qu'avant [date, type, texte]", e0.size() == 3 and e0[1] == "info" and e0[2] == "Essai de compatibilité" and e0[0] == g._date_text(), str(e0))
	var r0: Dictionary = ev.recents.back()
	check("post() : enregistrement numéroté, src « ? »", int(r0.id) == n0 and r0.src == "?" and r0.kind == "info" and int(r0.cause) == -1 and int(r0.day) == int(g._last_day) and ev.next_eid == n0 + 1, str(r0))
	check("post() : compteurs inchangés dans leur principe", int(ev.total.get("info", 0)) == t0 + 1)
	ev.post("arrivee", "", 4)
	check("post() sans texte : compté, pas de ligne de journal", ev.entries[0] == e0 and int(ev.recents.back().vals.n) == 4)
	var id1: int = ev.emit_record({"kind": "faillite", "src": "economy", "ids": {"bld": 12}, "vals": {"jobs": 3}, "text": "Faillite d'essai"})
	check("emit_record : ligne de journal et identifiant", ev.entries[0][2] == "Faillite d'essai" and id1 == n0 + 2 and ev.recents.back().src == "economy" and int(ev.recents.back().ids.bld) == 12)

	# --- T-INT-10 : publié à 40, reçu le jour même par 45, le lendemain par 20 ---
	ev.subscribe("essai", 45, noter("45"))
	ev.subscribe("essai", 20, noter("20"))
	ev.subscribe("essai", 45, noter("45b"))
	c.subscribe("day", 40, "essai publie", func():
		publie_40.append(ev.emit_record({"kind": "essai", "src": "test", "vals": {"k": 1}}))
		publie_40.append(ev.emit_record({"kind": "essai", "src": "test", "vals": {"k": 2}})))
	recus.clear()
	c.run_days(3)
	var a45 := de("45")
	var a20 := de("20")
	var meme := a45.size() == 6
	for x in a45:
		meme = meme and x[3] == x[2]
	check("T-INT-10 : la priorité 45 reçoit le jour même", meme, str(a45))
	var lend := a20.size() == 4
	for x in a20:
		lend = lend and x[3] == x[2] + 1
	check("T-INT-10 : la priorité 20 reçoit le lendemain", lend, str(a20))
	var ordre := []
	for x in recus:
		if x[0] != "20" and x[2] == a45[0][2]:
			ordre.append("%s:%d" % [x[0], x[1] - publie_40[0]])
	check("même priorité : ordre d'abonnement, puis ordre de publication", ordre == ["45:0", "45:1", "45b:0", "45b:1"], str(ordre))
	check("étape 40 : 6 événements publiés, avec la priorité 40", publie_40.size() == 6 and int(ev._par_id[publie_40[0]].prio) == 40)

	# --- Événement publié hors des étapes (image, joueur) : reçu par tous le lendemain ---
	recus.clear()
	var jh: int = g._last_day
	var idh: int = ev.emit_record({"kind": "essai", "src": "joueur"})
	c.run_days(1)
	var hors := recus.filter(func(x): return x[1] == idh)
	check("hors des étapes : reçu le lendemain par 20, 45 et 45b", hors.size() == 3 and hors.all(func(x): return x[3] == jh + 1), str(hors))

	# --- Idempotence (INV-12) ---
	var liv: int = ev.livraisons
	var jour: int = g._last_day
	ev.fin_de_jour(jour)
	ev.fin_de_jour(jour)
	ev.avant_etape(jour, 99)
	ev.apres_etape()
	check("idempotence : relancer la livraison du même jour ne livre rien de plus", ev.livraisons == liv, "(%d de plus)" % (ev.livraisons - liv))
	var avant_ids: int = ev.next_eid
	c.run_day_steps(jour, false)   # l'étape d'essai publie 2 nouveaux événements
	# L3 (accord du propriétaire, 16 déc. : « ● ») : rejouer les étapes du jour relance aussi le
	# recrutement (I-03-02), qui peut publier des « embauche » sans abonné ici. On compte les
	# seuls nouveaux événements d'essai, les seuls que les abonnés du test reçoivent.
	var neufs := 0
	for id in range(avant_ids, ev.next_eid):
		if ev._par_id.has(id) and str(ev._par_id[id].kind) == "essai":
			neufs += 1
	# Le jour même : les deux abonnés de priorité 45 ; l'abonné 20 les recevra le lendemain.
	check("jour rejoué : seuls les nouveaux événements sont livrés", neufs == 2 and ev.livraisons - liv == neufs * 2 and Inv.inv12(g).is_empty(), "(%d livraisons pour %d nouveaux événements d'essai, %d en tout, 2 abonnés de priorité 45)" % [ev.livraisons - liv, neufs, ev.next_eid - avant_ids])
	var dbl := {}
	var deux := 0
	for x in recus:
		var key := "%s:%d" % [x[0], x[1]]
		if dbl.has(key):
			deux += 1
		dbl[key] = true
	check("INV-12 vu de l'abonné : aucun événement reçu deux fois", deux == 0, "(%d)" % deux)

	# --- Cascades bornées ---
	ev.unsubscribe_all()
	recus.clear()
	var profs := []
	ev.subscribe("chaine", 50, func(r):
		profs.append(int(r.depth))
		ev.emit_record({"kind": "chaine2", "src": "test", "cause": int(r.id)}))
	ev.subscribe("chaine2", 60, func(r):
		profs.append(int(r.depth))
		ev.emit_record({"kind": "chaine", "src": "test", "cause": int(r.id)}))
	var b0: int = ev.bloques
	ev.emit_record({"kind": "chaine", "src": "test"})
	c.run_days(5)
	check("cascade : profondeur livrée bornée à %d" % ev.PROF_MAX, profs == [0, 1, 2, 3] and ev.bloques == b0 + 1, "(profondeurs %s, %d bloqués)" % [str(profs), ev.bloques - b0])
	check("cascade : file vide ensuite", ev.en_attente() == 0)

	# --- INV-10 : causes ---
	var idc: int = ev.emit_record({"kind": "info", "src": "test"})
	var idd: int = ev.emit_record({"kind": "info", "src": "test", "cause": idc})
	check("INV-10 : une cause plus ancienne est acceptée", Inv.inv10(g).is_empty() and int(ev._par_id[idd].depth) == 1)
	ev.emit_record({"kind": "info", "src": "test", "cause": ev.next_eid + 5})
	check("INV-10 : une cause future est signalée", not Inv.inv10(g).is_empty(), str(Inv.inv10(g)))
	ev.causes_invalides = 0
	ev.recents.pop_back()

	# --- Même règle en jouant à × 8 (images réelles) ---
	ev.unsubscribe_all()
	ev.subscribe("essai", 45, noter("45"))
	ev.subscribe("essai", 20, noter("20"))
	recus.clear()
	var dep: int = g._last_day
	g._set_speed(8.0)
	var tt := 0
	while g._last_day < dep + 3 and tt < 3000:
		await process_frame
		tt += 1
	g._set_speed(0.0)
	g._clock.flush()
	var f45 := de("45")
	var f20 := de("20")
	var okf := f45.size() >= 2 and f20.size() >= 2
	for x in f45:
		okf = okf and x[3] == x[2]
	for x in f20:
		okf = okf and x[3] == x[2] + 1
	check("× 8 : même règle de livraison", okf, "(%d et %d réceptions, %d images)" % [f45.size(), f20.size(), tt])

	# --- Invariants sur 10 jours, sauvegarde et rechargement ---
	var echecs := []
	for k in 10:
		c.run_days(1)
		await frames(10)
		echecs.append_array(Inv.check_all(g))
	check("invariants (dont INV-10 et INV-12) sur 10 jours", echecs.is_empty(), str(echecs.slice(0, 5)))
	# Décision D-1 A du 12 déc. 2026 (I-01-08) : au format 11, la file d'attente et le prochain
	# identifiant sont sauvegardés ; ils sont repris tels quels (avant : file vide, compteur à 1).
	g._save(9)
	var att_av: int = ev.en_attente()
	var eid_av: int = ev.next_eid
	var okl: bool = await g._load(9)
	var att_ap: int = ev.en_attente()
	var eid_ap: int = ev.next_eid   # relevés aussitôt, avant les images suivantes
	await frames(5)
	check("chargement : file d'attente et prochain identifiant repris tels qu'à la sauvegarde (format 11)", okl and att_ap == att_av and eid_ap == eid_av,
		"(file %d/%d, prochain identifiant %d/%d)" % [att_ap, att_av, eid_ap, eid_av])
	check("chargement : les abonnements des modules restent en place", ev._abonnes.size() == 2)
	ev.unsubscribe_all()

	print("TEST i0105 : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
