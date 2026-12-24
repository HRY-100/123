extends SceneTree
## Test de la musique : fichiers, listes des douze âges, fondu, enchaînement, réglages de volume.
## Commande : godot --headless --path . -s res://outils/tests/test_musique.gd
## Codes de sortie : 0 succès, 1 échec.

const Musique := preload("res://bench/ui/musique.gd")
const Preferences := preload("res://bench/ui/preferences.gd")

var ok := 0
var ko := 0


func verifier(vrai: bool, quoi: String) -> void:
	if vrai:
		ok += 1
	else:
		ko += 1
		print("ÉCHEC : ", quoi)


func attendre(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _initialize() -> void:
	_tout.call_deferred()


func _tout() -> void:
	Preferences.chemin = "user://essai_musique.cfg"
	Preferences.appliquer(ConfigFile.new(), root)
	var bus := AudioServer.get_bus_index("Musique")
	verifier(bus > 0, "canal Musique créé avec les réglages")
	Preferences.appliquer(ConfigFile.new(), root)
	verifier(AudioServer.bus_count == 2, "canal créé une seule fois")

	var tous := {}
	for n in Musique.ACCUEIL:
		tous[n] = true
	for a in range(1, 13):
		var l := Musique.de_l_age(a)
		verifier(not l.is_empty(), "l'âge %d a une musique" % a)
		if a > 1:
			verifier(String(l[0]).begins_with("age_%02d" % a), "l'âge %d commence par la sienne" % a)
		for i in l.size():
			tous[l[i]] = true
			verifier(l[i] != l[(i + 1) % l.size()], "âge %d : jamais deux fois de suite le même morceau" % a)
	var presents := 0
	for n in tous:
		var st: AudioStream = load(Musique.DOSSIER % n)
		verifier(st != null and st.get_length() > 30.0, "morceau %s" % n)
	for f in DirAccess.get_files_at("res://musiques"):
		if f.ends_with(".ogg"):
			presents += 1
			verifier(tous.has(f.get_basename()), "%s est joué quelque part" % f)
	verifier(presents == 19, "dix-neuf morceaux")

	var m = Musique.jouer(root, Musique.ACCUEIL)
	await attendre(0.3)
	verifier(m.morceau == "accueil_1" and m._voix[m._active].playing, "l'accueil joue son premier morceau")
	verifier(m._voix[m._active].bus == &"Musique", "sur le canal Musique")
	verifier(m._voix[m._active].volume_db < -3.0, "il commence en fondu")
	await attendre(Musique.FONDU)
	verifier(absf(m._voix[m._active].volume_db) < 0.2, "plein volume après le fondu")
	var t0: float = m._voix[m._active].get_playback_position()
	verifier(Musique.jouer(root, Musique.ACCUEIL) == m, "un seul lecteur")
	await attendre(0.3)
	verifier(m.morceau == "accueil_1" and m._voix[m._active].get_playback_position() > t0, "la même liste continue sans coupure")

	paused = true
	m._voix[m._active].seek(m._voix[m._active].stream.get_length() - Musique.FONDU - 0.2)
	await attendre(0.8)
	verifier(m.morceau == "accueil_2", "le morceau suivant s'enchaîne, même en pause")
	verifier(m._voix[0].playing and m._voix[1].playing, "les deux se croisent")
	paused = false
	Musique.jouer_age(root, 1)
	await attendre(Musique.FONDU + 0.4)
	verifier(m.morceau == "commune_1", "l'Âge I joue sa musique")
	verifier(int(m._voix[0].playing) + int(m._voix[1].playing) == 1, "l'ancienne s'est tue")

	var c := ConfigFile.new()
	c.set_value("jeu", "son_musique", 0)
	Preferences.appliquer(c, root)
	verifier(AudioServer.is_bus_mute(bus), "musique à 0 % : muette")
	c.set_value("jeu", "son_musique", 4)
	Preferences.appliquer(c, root)
	verifier(not AudioServer.is_bus_mute(bus) and absf(AudioServer.get_bus_volume_db(bus)) < 0.01, "musique à 100 %")

	print("Musique : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko else 0)
