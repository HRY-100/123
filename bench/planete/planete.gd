extends Node3D
## Planète (prototype, étape 3 de 10_PLANETE_ZOOM_CONTINU.md).
## Cube gonflé découpé en arbre en quatre ; chaque nœud est une tuile de 16 × 16 mailles.
## Une tuile se divise quand la caméra s'approche (distance < DIVISE × taille) : le zoom
## passe sans coupure de l'orbite au sol. Niveau le plus fin : L + 3 (mailles de 12 m, une
## case de CITÉ). Origine flottante : la scène est recentrée chaque image sur le point visé,
## les positions sont calculées en nombres 64 bits.
## La fondation d'une ville (étape 4) ouvre une partie CITÉ dont le terrain vient du carré choisi.

const Gen := preload("res://bench/planete/planete_gen.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const FOV := Raccord.CHAMP_PLANETE
const Raccord := preload("res://bench/planete/raccord.gd")
const Descente := preload("res://bench/planete/descente.gd")
const Fils := preload("res://bench/fils.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Terra := preload("res://bench/planete/planete_terra.gd")
const Echanges := preload("res://bench/planete/planete_echanges.gd")
const SystemeGen := preload("res://bench/planete/systeme_gen.gd")
const Eph := preload("res://bench/planete/ephemerides.gd")
const Cadence := preload("res://bench/cadence.gd")
const Kit := preload("res://bench/ui/kit.gd")
const Fx := preload("res://bench/ui_fx.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Musique := preload("res://bench/ui/musique.gd")
const Parties := preload("res://bench/parties.gd")
const PausePlanete := preload("res://bench/planete/pause_planete.gd")
const LIM := 4.0e6                # m : au-delà, homothétie logarithmique autour de la caméra
const LOIN_SEG := 20              # mailles par côté de face pour un corps lointain
const MAX_VILLES := 64          # villes marquées sur la planète (tableau du shader)
const MAX_ROUTES := 32          # routes dessinées (tableau du shader)
const SEG := 16                   # mailles par côté de tuile
const DIVISE := 2.6               # seuil de division (distance / taille)
const VITESSES_SOL := {1.0: "temps réel", 3600.0: "1 heure par seconde", 86400.0: "1 jour par seconde", 864000.0: "10 jours par seconde"}
const TOUR_MIN := 12.0            # s : durée minimale à l'écran d'un tour du corps regardé de près [PI]
# Halo d'air vu de l'espace, par corps du système solaire (bleu ailleurs).
const COULEURS_AIR := {"Mars": Color(1.0, 0.66, 0.46), "Vénus": Color(0.72, 0.86, 1.0), "Titan": Color(1.0, 0.66, 0.25)}
# Vraies cartes des corps du système solaire (textures/planete, sources dans CREDITS.md) :
# [image, liseré vu de loin (couleur), force du liseré, crépuscule orangé 0 à 1].
const IMAGES := {
	"Terre": ["terre_jour", Color(0.32, 0.6, 1.0), 0.6, 1.0], "Lune": ["lune", Color(0.9, 0.88, 0.95), 0.10, 0.0],
	"Mercure": ["mercure", Color(0.85, 0.85, 1.0), 0.10, 0.0], "Vénus": ["venus", Color(0.72, 0.86, 1.0), 0.6, 0.3],
	"Mars": ["mars", Color(1.0, 0.66, 0.46), 0.35, 0.5], "Jupiter": ["jupiter", Color(0.9, 0.75, 0.55), 0.08, 0.2],
	"Saturne": ["saturne", Color(0.95, 0.82, 0.55), 0.08, 0.2], "Uranus": ["uranus", Color(0.6, 0.9, 1.0), 0.25, 0.0],
	"Neptune": ["neptune", Color(0.35, 0.65, 1.0), 0.3, 0.0], "Pluton": ["pluton", Color(0.6, 0.7, 1.0), 0.12, 0.0],
	"Io": ["io", Color(1.0, 0.95, 0.7), 0.06, 0.0], "Europe": ["europe", Color(1.0, 1.0, 1.0), 0.10, 0.0],
	"Ganymède": ["ganymede", Color(1.0, 1.0, 1.0), 0.08, 0.0], "Callisto": ["callisto", Color(1.0, 1.0, 1.0), 0.06, 0.0],
	"Titan": ["titan", Color(1.0, 0.66, 0.25), 0.4, 0.4], "Triton": ["triton", Color(1.0, 0.95, 0.95), 0.10, 0.0],
}
const R_AIR := 1.05               # rayon de la coquille d'air (× rayon du corps)
const R_NUAGES := 1.02            # nuages de la Terre : au-dessus du relief
const REGLAGES := "user://planete.cfg"
const BUDGET_MS := 7.0            # temps de génération par image

var gen
var _racines: Array = []
var _attente: Array = []          # tuiles sans maillage, à générer
var _mat: ShaderMaterial
var _cam: Camera3D
var _soleil: DirectionalLight3D
var _env: Environment
var _atmo: MeshInstance3D
var _info: Label
var _aide: Label
var _panneau: PanelContainer
var _p_texte: Label
var _p_tailles: Array = []
var _taille := 128
var resume := {}
var fiche := {}                  # fiche de la planète (villes et leur résumé, étape 5)
var _p_ville := {}               # ville du carré choisi, ou {}
var _p_ht: HBoxContainer
var _b_fonder: Button
var _b_entrer: Button
var _b_relier: Button
var _b_route: Button
var _b_zone: Button               # terraformer la zone
var _b_planete: Button            # terraformer le corps entier
var _relier_de := Vector3i(-1, -1, -1)   # étape 6 : ville de départ d'une route à construire
var _route_vers := Vector3i(-1, -1, -1)  # ville d'arrivée proposée (route possible)
var _nb_routes := 0
var _ville_k := -1               # Tab : ville suivante
var _nb_villes := 0
var _niveau_max := 0

# Caméra : point visé (direction), recul, cap.
var _dir := Vector3(0.3, 0.5, 0.8).normalized()
var _recul := 0.0
var _recul_but := 0.0
var _cap := 0.0
var _origine := [0.0, 0.0, 0.0]   # point visé, 64 bits
var _glisse := false
var _glisse_dist := 0.0
var _choix := Vector3i(-1, -1, -1)
var _survol := Vector3i(-1, -1, -1)
var nb_tuiles := 0
# --- Système planétaire -------------------------------------------------------------------
var sys                           # SystemeGen
var _foc := -1                    # indice du corps au premier plan (tuiles détaillées)
var _foyer: Node3D                # tuiles et atmosphère du corps au premier plan
var _univers: Node3D              # autres corps, orbites, ceinture, comètes
var _noeuds: Array = []           # nœud de chaque corps (vue lointaine)
var _cuits := {}                  # corps rocheux dont le maillage lointain est prêt
var _a_cuire: Array = []
var _rel: Array = []              # position de chaque corps − position du corps au premier plan (64 bits)
var _temps := 0.0                 # s (temps réel + avance)
var _avance := 0.0
var vitesse_t := 1.0              # T : temps ×1, ×30, ×300 (système solaire : VITESSES_SOL)
var _axes: Array = Eph.IDENTITE   # axes du corps au premier plan (repère de la scène) dans celui des orbites
var _frein := false               # temps ralenti près d'un corps qui tourne vite
var _vise := -1                   # corps visé hors du premier plan (géante, étoile) ou −1
var _tr := {}                     # transition en cours vers un corps
var _el := 0.95                   # élévation de la vue d'ensemble (rad)
var _orbites: Node3D
var _ceinture: MeshInstance3D
var _cometes: Array = []          # [noyau, queue] par comète
var _ciel: ShaderMaterial
var lumieres_reelles := false     # option : lumières des grandes villes du monde réel sur la Terre
var _t_nuages := 0.0
var _nuages: MeshInstance3D       # nuages de la Terre (photo de la NASA)
var _hud: Control
var _b_menu: Button
var _p_nom: LineEdit              # nom de la ville à fonder
var _pause: PausePlanete
var _mesures := false             # réglage « Mesures à l'écran »
var _marqueurs: Control
var _liste: VBoxContainer
var _liste_boite: PanelContainer
var _s2 := 0.0                    # 0 : vue de la planète ; 1 : vue d'ensemble
var _cam_abs := [0.0, 0.0, 0.0]   # caméra, repère du corps au premier plan (64 bits)
var _haut_cam := Vector3.UP
var _off := Vector3.ZERO          # caméra moins point visé (repère du corps au premier plan)
var _ref := 0.0                   # distance caméra – point visé (homothétie)
var nb_visibles := 0
var _cam_dir := Vector3.UP
var _horizon := PI


class Tuile:
	var face := 0
	var niv := 0
	var x := 0
	var y := 0
	var taille := 0.0             # longueur du bord, m
	var c := [0.0, 0.0, 0.0]      # centre, 64 bits
	var mi: MeshInstance3D
	var enfants: Array = []
	var prete := false
	var morte := false


var vitrine := false         # décor de l'écran d'accueil : ni touches, ni textes
var plan_camera := Callable()   # vue dirigée : (point visé, décalage, haut) → les mêmes, remplacés
var lacet := 0.0             # rad : la vue tourne vers la gauche, le sujet passe à droite

signal ouverte               # planète prête à être montrée (ouverture en fond, remontee.gd)
var _tranches := false       # ouverture en fond : le travail se répartit sur plusieurs images
var _tranche_us := 0


## Pause entre deux morceaux de l'ouverture ; sans effet hors d'une ouverture en fond.
func _souffler() -> void:
	if _tranches and Time.get_ticks_usec() - _tranche_us > 6000:
		await get_tree().process_frame
		_tranche_us = Time.get_ticks_usec()


func _init() -> void:
	if not bool(Lien.demande.get("fond", false)):   # ouverte derrière un camp : l'écran garde ses couleurs (_scene)
		Kit.prendre(Kit.AGE_VILLE)


func _ready() -> void:
	_tranches = bool(Lien.demande.get("fond", false))
	if _tranches:
		set_process(false)
	var args := OS.get_cmdline_user_args()
	var g := int(Time.get_unix_time_from_system()) % 100000
	var niv := -1
	# Sans demande : la dernière planète où une ville a été fondée (étape 5), sinon une nouvelle.
	var der: Array = Registre.derniere()
	if der.size() == 2:
		g = der[0]
		niv = der[1]
	for i in args.size() - 1:
		if args[i] == "--graine":
			g = int(args[i + 1])
		elif args[i] == "--niveau":
			niv = int(args[i + 1])
	Preferences.appliquer(Preferences.charger(), get_tree().root)
	if not _tranches:
		Musique.jouer_age(get_tree().root, Kit.AGE_VILLE)
	get_tree().root.size_changed.connect(_fenetre_changee)
	var cfg := ConfigFile.new()
	if cfg.load(REGLAGES) == OK:
		lumieres_reelles = bool(cfg.get_value("terre", "lumieres_reelles", false))
	var dem: Dictionary = Lien.demande
	if _tranches:
		Lien.demande = {}
		await get_tree().process_frame
		_tranche_us = Time.get_ticks_usec()
	_scene()
	await _souffler()
	if str(dem.get("action", "")) == "solaire":
		Lien.demande = {}
		ouvrir_solaire()
	elif str(dem.get("action", "")) == "ensemble":
		# Partie neuve, ou quittée dans l'espace : le système entier.
		Lien.demande = {}
		await ouvrir(int(dem.graine), int(dem.niveau), int(dem.graine), int(dem.niveau))
		voir_ensemble()
	elif str(dem.get("action", "")) == "planete":
		# Retour d'une ville : son corps (planète ou lune) dans son système, vue sur son carré.
		Lien.demande = {}
		var sg: Array = dem.get("systeme", []) if typeof(dem.get("systeme")) == TYPE_ARRAY else []
		await ouvrir(int(dem.graine), int(dem.niveau), int(sg[0]) if sg.size() == 2 else -1, int(sg[1]) if sg.size() == 2 else -1)
		if _tranches:
			_tranches = false
			ouverte.emit()
			return
		var c := Vector3i(int(dem.face), int(dem.x), int(dem.y))
		viser(gen.centre_carre(c.x, c.y, c.z), clampf(float(dem.get("recul", 25000.0)), 2000.0, gen.rayon * 6.0), 0.3)
		choisir(c)
	else:
		ouvrir(g, niv)


func _fenetre_changee() -> void:
	if not is_inside_tree():
		return   # gardée en mémoire : la ville s'en charge
	Preferences.Echelle.reappliquer(get_tree().root)


## La planète a les couleurs de la ville, même quand elle s'ouvre derrière un camp de l'Âge I.
func _scene() -> void:
	var ecran := Kit.age
	Kit.prendre(Kit.AGE_VILLE)
	_monter_scene()
	Kit.prendre(ecran)


func _monter_scene() -> void:
	var cad := Cadence.new()   # 30 images par seconde quand rien ne bouge (optimisation v1.0)
	cad.au_repos = _peut_ralentir
	add_child(cad)
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var ciel := Sky.new()
	_ciel = ShaderMaterial.new()
	var csh := Shader.new()
	csh.code = CIEL_SHADER
	_ciel.shader = csh
	ciel.sky_material = _ciel
	_env.sky = ciel
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.35, 0.4, 0.5)
	_env.ambient_light_energy = 0.35
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.55, 0.68, 0.85)
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_soleil = DirectionalLight3D.new()
	_soleil.light_energy = 1.3
	_soleil.shadow_enabled = false
	add_child(_soleil)
	_soleil.look_at_from_position(Vector3.ZERO, Vector3(-0.6, -0.35, -0.7), Vector3.UP)
	_cam = Camera3D.new()
	_cam.fov = FOV
	add_child(_cam)
	_cam.make_current()
	_foyer = Node3D.new()
	add_child(_foyer)
	_univers = Node3D.new()
	add_child(_univers)
	var sh := Shader.new()
	sh.code = SOL_SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	# Halo d'atmosphère vu de l'espace.
	_atmo = MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	sp.radial_segments = 96
	sp.rings = 48
	_atmo.mesh = sp
	var am := ShaderMaterial.new()
	var ash := Shader.new()
	ash.code = ATMO_SHADER
	am.shader = ash
	_atmo.material_override = am
	_foyer.add_child(_atmo)
	_nuages = MeshInstance3D.new()
	_nuages.mesh = sp
	var num := ShaderMaterial.new()
	num.shader = _shader(NUAGES_SHADER)
	num.render_priority = -1   # avant le halo
	_nuages.material_override = num
	_nuages.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nuages.visible = false
	_foyer.add_child(_nuages)
	_atmo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if chemin_image("terre_masques") != "":
		num.set_shader_parameter("masques", load(chemin_image("terre_masques")))
	# Affichage.
	var cl := CanvasLayer.new()
	add_child(cl)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.theme = Kit.theme()
	cl.add_child(_hud)
	# Marqueurs des corps (vue d'ensemble).
	_marqueurs = Control.new()
	_marqueurs.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marqueurs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marqueurs.draw.connect(_dessiner_marqueurs)
	_hud.add_child(_marqueurs)
	_info = Kit.texte(21, "", Kit.TEXTE, true)
	_info.add_theme_stylebox_override("normal", Kit.cadre(Color(Kit.FOND, 0.72), 18, Kit.RIEN, 16))
	_hud.add_child(_info)
	_aide = Kit.texte(19, "Glisser : se déplacer · Molette : zoom, du système entier à la rue · Clic : choisir un astre ou un carré · Tab : ville suivante · Origine : vue d'ensemble · Échap : menu et toutes les commandes", Kit.DOUX, true)
	_aide.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_aide.add_theme_constant_override("outline_size", 5)
	_hud.add_child(_aide)
	# Liste des corps.
	_liste_boite = PanelContainer.new()
	_liste_boite.add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.FOND, 0.72), 18, Kit.RIEN, 12))
	_hud.add_child(_liste_boite)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_liste_boite.add_child(sc)
	_liste = Kit.pile(4)
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_liste)
	_b_menu = Kit.bouton("Menu", func(): _pause.ouvrir(), 150.0, 60.0)
	_hud.add_child(_b_menu)
	# Carré choisi : fonder, entrer, relier, terraformer.
	_panneau = PanelContainer.new()
	_panneau.add_theme_stylebox_override("panel", Kit.cadre(Color(Kit.FOND, 0.9), 22, Kit.LISERE, 22))
	_panneau.visible = false
	_hud.add_child(_panneau)
	var sp2 := ScrollContainer.new()
	sp2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panneau.add_child(sp2)
	var vb := Kit.pile(12)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.add_child(vb)
	_p_texte = Kit.texte(22, "", Kit.TEXTE, true)
	vb.add_child(_p_texte)
	_p_nom = LineEdit.new()
	_p_nom.placeholder_text = "Nom de la ville"
	_p_nom.max_length = 28
	_p_nom.custom_minimum_size.y = 60
	_p_nom.text_submitted.connect(func(_t): _p_nom.release_focus())
	vb.add_child(_p_nom)
	_p_ht = Kit.rangee(8)
	vb.add_child(_p_ht)
	for n in [64, 96, 128]:
		var b := Kit.bouton({64: "768 m", 96: "1,15 km", 128: "1,54 km"}[n], _choisir_taille.bind(n), 0.0, 52.0)
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		_p_ht.add_child(b)
		_p_tailles.append(b)
	_b_fonder = Kit.principal(Kit.bouton("Fonder une ville ici", fonder, 0.0, 66.0))
	_b_entrer = Kit.principal(Kit.bouton("Entrer dans la ville", entrer, 0.0, 66.0))
	_b_relier = Kit.bouton("Relier à une autre ville", commencer_relier, 0.0, 58.0)
	_b_route = Kit.principal(Kit.bouton("Construire la route", construire_route, 0.0, 62.0))
	_b_zone = Kit.bouton("", terraformer.bind(false), 0.0, 54.0)
	_b_planete = Kit.bouton("", terraformer.bind(true), 0.0, 54.0)
	var ba := Kit.bouton("Annuler", annuler, 0.0, 54.0)
	for b in [_b_fonder, _b_entrer, _b_relier, _b_route, _b_zone, _b_planete, ba]:
		b.add_theme_font_size_override("font_size", 23 if b in [_b_fonder, _b_entrer, _b_route] else 20)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(b)
	_choisir_taille(128)
	var fx := Fx.new()
	add_child(fx)
	fx.setup(self)
	fx.reduce = not bool(Preferences.lire(Preferences.charger(), "animations", true))
	_mesures = bool(Preferences.lire(Preferences.charger(), "mesures", false))
	fx.set_icon(_b_menu, "menu", 26)
	_pause = PausePlanete.new()
	_pause.fx = fx
	_pause.accueil.connect(quitter_vers_accueil)
	var cp := CanvasLayer.new()   # par-dessus tout, et hors de ce que masquer() cache
	cp.layer = 5
	add_child(cp)
	var rp := Control.new()
	rp.set_anchors_preset(Control.PRESET_FULL_RECT)
	rp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rp.theme = _hud.theme
	cp.add_child(rp)
	rp.add_child(_pause)
	for c in [_info, _liste, vb, _aide]:
		c.minimum_size_changed.connect(_a_ranger)
	_hud.resized.connect(_a_ranger)
	_panneau.visibility_changed.connect(_a_ranger)
	_a_ranger()


# --- Mise en page --------------------------------------------------------------------------

const BORD := 24.0
var _rangement := false


## Plusieurs textes changent dans la même image : une seule mise en page, à la fin.
func _a_ranger() -> void:
	if not _rangement:
		_rangement = true
		_ranger.call_deferred()


## Place textes et panneaux selon la taille de l'écran : informations et liste à gauche, menu et
## carré choisi à droite, aide en bas. Ce qui ne tient pas en hauteur défile.
func _ranger() -> void:
	_rangement = false
	var vu := _hud.size
	if vu.x <= 0.0:
		return
	var lg := clampf(vu.x * 0.26, 340.0, 560.0)
	var ld := clampf(vu.x * 0.25, 380.0, 520.0)
	_aide.size = Vector2(vu.x - 2.0 * BORD, 0.0)
	_aide.position = Vector2(BORD, vu.y - BORD * 0.6 - _aide.get_combined_minimum_size().y)
	var bas := _aide.position.y - 12.0
	_info.position = Vector2(BORD, BORD)
	_info.size = Vector2(lg, 0.0)
	var h := BORD + _info.get_combined_minimum_size().y + 12.0
	_etirer(_liste_boite, _liste, Vector2(BORD, h), lg, bas - h)
	_b_menu.position = Vector2(vu.x - BORD - _b_menu.get_combined_minimum_size().x, BORD)
	h = BORD + _b_menu.custom_minimum_size.y + 12.0
	_etirer(_panneau, _panneau.get_child(0).get_child(0), Vector2(vu.x - BORD - ld, h), ld, bas - h)


## Panneau à défilement : la hauteur de son contenu si elle tient, sinon la place qui reste.
func _etirer(p: PanelContainer, contenu: Control, pos: Vector2, l: float, reste: float) -> void:
	var st := p.get_theme_stylebox("panel")
	p.position = pos
	p.size = Vector2(l, minf(reste, contenu.get_combined_minimum_size().y + st.content_margin_top + st.content_margin_bottom))


## Retour à l'écran d'accueil ; la partie reprendra au même endroit.
func quitter_vers_accueil() -> void:
	noter_lieu()
	Parties.fermer()
	if descente:
		descente.quitter()
	get_tree().change_scene_to_file("res://bench/accueil/accueil.tscn")


## Note l'endroit regardé dans la fiche de la partie : « Continuer » y revient.
func noter_lieu() -> void:
	if sys == null or gen == null or Parties.id_courant() == "":
		return
	if _vise >= 0 or _s2 > 0.5 or not _tr.is_empty():
		Parties.noter({"type": "ensemble"})
		return
	var c := _choix if _choix.x >= 0 else _carre_sous(get_viewport().get_visible_rect().size * 0.5)
	if c.x < 0:
		Parties.noter({"type": "ensemble"})
		return
	Parties.noter({"type": "planete", "graine": gen.graine, "niveau": gen.niveau, "face": c.x, "x": c.y, "y": c.z, "recul": _recul})


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST and _suivie == null and not _tranches:
		noter_lieu()
	elif quoi == NOTIFICATION_PREDELETE and is_instance_valid(ville_gardee):
		ville_gardee.free()


## Remplace la planète affichée (graine, niveau L ; niveau < 0 : tiré de la graine).
## Ouvre le corps (graine, niveau) dans son système (sys_g, sys_niv : graine et niveau de la
## planète maison ; < 0 : lus dans la fiche du corps, sinon le corps est la maison).
func ouvrir(g: int, niv := -1, sys_g := -1, sys_niv := -1) -> void:
	if Gen.SOLAIRES.has(g):
		sys_g = Gen.SOL
		sys_niv = 8
	if sys_g < 0:
		var gn: int = niv if niv >= 0 else Gen.new(g, -1).niveau
		var fsv = Registre.lire(g, gn).get("systeme", [])
		var fs: Array = fsv if typeof(fsv) == TYPE_ARRAY else []
		if fs.size() == 2:
			sys_g = int(fs[0])
			sys_niv = int(fs[1])
		else:
			sys_g = g
			sys_niv = gn
	var s_ := SystemeGen.new(sys_g, sys_niv)
	var i := s_.indice_de(g, niv if niv >= 0 else Gen.new(g, -1).niveau)
	if i < 0:
		s_ = SystemeGen.new(g, niv)   # corps inconnu de ce système : il devient la maison du sien
		i = s_.maison
	if sys == null or sys.graine != s_.graine or int(sys.corps[sys.maison].niveau) != int(s_.corps[s_.maison].niveau):
		sys = s_
		maintenant()   # les vitesses ne sont pas les mêmes dans un système au hasard
		await _souffler()
		await _construire_systeme()
	_vise = -1
	_tr = {}
	await _focaliser(i)
	_recul = gen.rayon * 3.2
	_recul_but = _recul


## Vue d'ensemble du système, sans voyage.
func voir_ensemble() -> void:
	aller_vers(0)
	_tr.duree = 0.0001
	_transition_pas(1.0)


## Le vrai système solaire, la Terre au premier plan.
func ouvrir_solaire() -> void:
	ouvrir(Gen.SOL, 8, Gen.SOL, 8)
	_dir = _cote_eclaire()


## Lumières de nuit : celles des villes fondées, toujours ; celles du monde réel, au choix.
func basculer_lumieres() -> void:
	lumieres_reelles = not lumieres_reelles
	var cfg := ConfigFile.new()
	cfg.load(REGLAGES)
	cfg.set_value("terre", "lumieres_reelles", lumieres_reelles)
	cfg.save(REGLAGES)
	_remplir_liste()


## Force des lumières d'une ville (0 à 1) selon sa population : 1 à partir de 100 000 habitants.
static func force_lumiere(pop: int) -> float:
	return clampf(0.2 + 0.16 * log(maxf(pop, 1.0)) / log(10.0), 0.2, 1.0)


## Direction (corps au premier plan) d'où l'on voit surtout le jour.
func _cote_eclaire() -> Vector3:
	return (_v3(_rel[0]).normalized() + Vector3(0.0, 0.35, 0.0)).normalized()


## Système solaire : revient à la date et à l'heure de l'ordinateur.
func maintenant() -> void:
	_avance = 0.0
	vitesse_t = 1.0


static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## Repère des orbites → scène (axes du corps au premier plan), et l'inverse.
func _scene_de(v: Vector3) -> Vector3:
	return _v3(Eph.vers_corps(_axes, [v.x, v.y, v.z]))


func _orbites_de(v: Vector3) -> Vector3:
	return _v3(Eph.vers_vue(_axes, [v.x, v.y, v.z]))


## Compatibilité (tests, étapes 3 à 6) : planète (graine, niveau) dans son système.
func nouvelle_planete(g: int, niv := -1) -> void:
	ouvrir(g, niv)


## Met le corps i au premier plan : ses tuiles détaillées remplacent sa vue lointaine.
func _focaliser(i: int) -> void:
	for r in _racines:
		_liberer(r)
	_racines.clear()
	_attente.clear()
	_foc = i
	raccord = 0.0   # l'aspect de la ville était sur l'autre corps
	_rac = {}
	var c: Dictionary = sys.corps[i]
	gen = Gen.new(int(c.graine), int(c.niveau), str(c.genre))
	_positions()
	_niveau_max = gen.niveau + 3
	_choix = Vector3i(-1, -1, -1)
	_relier_de = Vector3i(-1, -1, -1)
	_route_vers = Vector3i(-1, -1, -1)
	_mat.set_shader_parameter("carres", float(gen.carres_par_face()))
	_mat.set_shader_parameter("rayon", float(gen.rayon))
	_mat.set_shader_parameter("face_n", PackedVector3Array(Gen.N))
	_mat.set_shader_parameter("face_u", PackedVector3Array(Gen.U))
	_mat.set_shader_parameter("face_v", PackedVector3Array(Gen.V))
	_mat.set_shader_parameter("sel_face", -1)
	if _panneau:
		_panneau.visible = false
	fiche = Registre.lire(gen.graine, gen.niveau)
	fiche["systeme"] = [sys.graine, int(sys.corps[sys.maison].niveau)]
	fiche["genre"] = gen.genre
	_marquer_villes()
	await _souffler()
	if a_image(_foc):
		_poser_textures(_mat, c.nom)
	# Vénus et Titan : l'image montre les nuages ; dessous, le sol vient de gen.couleur().
	_mat.set_shader_parameter("carte", 1.0 if a_image(_foc) and gen.sol_reel() and not c.nom in ["Vénus", "Titan"] else 0.0)
	_marquer_terra()
	_atmo.visible = gen.air
	for k in _noeuds.size():
		(_noeuds[k] as Node3D).visible = k != _foc
	for f in 6:
		await _souffler()
		var t := _tuile(f, 0, 0, 0)
		_generer(t)
		_racines.append(t)


func _tuile(f: int, niv: int, x: int, y: int) -> Tuile:
	var t := Tuile.new()
	t.face = f
	t.niv = niv
	t.x = x
	t.y = y
	t.taille = gen.rayon * PI * 0.5 / float(1 << niv)
	var n := float(1 << niv)
	var d: Vector3 = Gen.dir_de(f, (x + 0.5) / n, (y + 0.5) / n)
	var r: float = gen.rayon + maxf(gen.altitude(d), 0.0)
	t.c = [float(d.x) * r, float(d.y) * r, float(d.z) * r]
	nb_tuiles += 1
	return t


# --- Génération d'une tuile ------------------------------------------------------------

func _generer(t: Tuile) -> void:
	_poser(t, _calculer(t.face, t.niv, t.x, t.y, t.c, t.taille, gen))


## Maillage d'une tuile (aussi dans un fil de calcul : ne lit que ses arguments).
static func _calculer(face: int, niv: int, tx: int, ty: int, c: Array, taille: float, corps: Gen) -> Array:
	var n := float(1 << niv)
	var m := SEG + 3                       # une rangée de plus de chaque côté pour les normales
	var pos := PackedVector3Array()
	pos.resize(m * m)
	var hs := PackedFloat32Array()
	hs.resize(m * m)
	var dirs := PackedVector3Array()
	dirs.resize(m * m)
	var r0: float = corps.rayon
	var cx: float = c[0]
	var cy: float = c[1]
	var cz: float = c[2]
	for j in m:
		for i in m:
			var s := (tx + float(i - 1) / SEG) / n
			var u := (ty + float(j - 1) / SEG) / n
			var d: Vector3 = Gen.dir_de(face, s, u)
			var h: float = corps.altitude(d)
			var r := r0 + maxf(h, 0.0)
			var k := j * m + i
			pos[k] = Vector3(float(d.x) * r - cx, float(d.y) * r - cy, float(d.z) * r - cz)
			hs[k] = h
			dirs[k] = d
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var co := PackedColorArray()
	var uv := PackedVector2Array()
	var nc := float(corps.carres_par_face())
	for j in range(1, SEG + 2):
		for i in range(1, SEG + 2):
			var k := j * m + i
			v.append(pos[k])
			var nn := (pos[k + 1] - pos[k - 1]).cross(pos[k + m] - pos[k - m]).normalized()
			if hs[k] < 0.0:
				nn = dirs[k]
			no.append(nn)
			co.append(corps.couleur(dirs[k], hs[k]))
			uv.append(Vector2((tx + float(i - 1) / SEG) / n * nc, (ty + float(j - 1) / SEG) / n * nc))
	var w := SEG + 1
	var idx := PackedInt32Array()
	for j in SEG:
		for i in SEG:
			var a := j * w + i
			idx.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
	# Jupes : le bord de la tuile descend sous le sol pour cacher les fentes entre niveaux.
	var jupe := taille * 0.02 + 15.0
	var bord: Array = []
	for i in w:
		bord.append(i)
	for j in range(1, w):
		bord.append(j * w + SEG)
	for i in range(SEG - 1, -1, -1):
		bord.append(SEG * w + i)
	for j in range(SEG - 1, -1, -1):
		bord.append(j * w)
	var base := v.size()
	for b in bord:
		var k2: int = ((b / w) + 1) * m + (b % w) + 1
		v.append(v[b] - dirs[k2] * jupe)
		no.append(no[b])
		co.append(co[b])
		uv.append(uv[b])
	var nb := bord.size()
	for q in nb:
		var a2: int = bord[q]
		var b2: int = bord[(q + 1) % nb]
		var a3 := base + q
		var b3 := base + (q + 1) % nb
		idx.append_array([a2, b2, a3, b2, b3, a3, a2, a3, b2, b2, a3, b3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = no
	arr[Mesh.ARRAY_COLOR] = co
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


func _poser(t: Tuile, arr: Array) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	mi.extra_cull_margin = 1500.0   # le raccord avec une ville déplace les sommets
	_foyer.add_child(mi)
	mi.set_instance_shader_parameter("face_id", t.face)
	t.mi = mi
	t.prete = true


func _liberer(t: Tuile) -> void:
	t.morte = true
	for e in t.enfants:
		_liberer(e)
	t.enfants.clear()
	if t.mi:
		t.mi.queue_free()
		t.mi = null
	nb_tuiles -= 1


# --- Arbre en quatre ---------------------------------------------------------------------

func _dist(t: Tuile, cam: Array) -> float:
	var dx: float = t.c[0] - cam[0]
	var dy: float = t.c[1] - cam[1]
	var dz: float = t.c[2] - cam[2]
	return maxf(sqrt(dx * dx + dy * dy + dz * dz) - t.taille * 0.5, 1.0)


func _maj(t: Tuile, cam: Array) -> void:
	var td := Vector3(t.c[0], t.c[1], t.c[2]).normalized()
	if t.niv > 0 and acos(clampf(td.dot(_cam_dir), -1.0, 1.0)) > _horizon + t.taille / gen.rayon * 0.75:
		_cacher(t)
		for e in t.enfants:
			_liberer(e)
		t.enfants.clear()
		return
	var d := _dist(t, cam)
	var veut := t.niv < _niveau_max and d < DIVISE * t.taille
	var garde := t.niv < _niveau_max and d < DIVISE * 1.25 * t.taille
	if veut and t.enfants.is_empty():
		for k in 4:
			var e := _tuile(t.face, t.niv + 1, t.x * 2 + (k & 1), t.y * 2 + (k >> 1))
			t.enfants.append(e)
			_attente.append(e)
	if not t.enfants.is_empty() and not garde:
		for e in t.enfants:
			_liberer(e)
		t.enfants.clear()
	var prets := not t.enfants.is_empty()
	for e in t.enfants:
		if not e.prete:
			prets = false
	if prets and (veut or garde):
		t.mi.visible = false
		for e in t.enfants:
			_maj(e, cam)
	else:
		_montrer(t)
		for e in t.enfants:
			_cacher(e)


func _montrer(t: Tuile) -> void:
	t.mi.visible = true
	t.mi.position = Vector3(t.c[0] - _origine[0], t.c[1] - _origine[1], t.c[2] - _origine[2])
	nb_visibles += 1


func _cacher(t: Tuile) -> void:
	if t.mi:
		t.mi.visible = false
	for e in t.enfants:
		_cacher(e)


func _generer_attente(cam: Array) -> void:
	var t0 := Time.get_ticks_usec()
	# 1. Les tuiles calculées sont posées, dans la limite de temps de l'image.
	for id: int in _calculs.keys():
		if Time.get_ticks_usec() - t0 > BUDGET_MS * 1000.0:
			break
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			var e: Array = _calculs[id]
			_calculs.erase(id)
			if not e[0].morte:
				_poser(e[0], e[1][0])
	# 2. Les plus proches partent sur les autres cœurs ; quelques-unes d'avance pour qu'ils ne
	#    s'arrêtent pas entre deux images.
	if _attente.is_empty():
		return
	_attente = _attente.filter(func(t: Tuile) -> bool: return not t.morte)
	while not _attente.is_empty() and _calculs.size() < Fils.nombre() * 3:
		var best := 0
		var bd := INF
		for i in _attente.size():
			var d := _dist(_attente[i], cam) / (_attente[i] as Tuile).taille
			if d < bd:
				bd = d
				best = i
		var t: Tuile = _attente[best]
		_attente.remove_at(best)
		var r := [null]
		_calculs[WorkerThreadPool.add_task(_calcul_tuile.bind(r, t.face, t.niv, t.x, t.y, t.c, t.taille, gen), true, "Tuile de planète")] = [t, r]


static func _calcul_tuile(r: Array, face: int, niv: int, x: int, y: int, c: Array, taille: float, corps: Gen) -> void:
	r[0] = _calculer(face, niv, x, y, c, taille, corps)


var _calculs := {}   # tâche → [tuile, [maillage calculé]]


## La planète disparaît ou quitte l'écran : ses calculs se terminent, ces tuiles restent à faire.
func _exit_tree() -> void:
	for id: int in _calculs:
		WorkerThreadPool.wait_for_task_completion(id)
		_attente.append(_calculs[id][0])
	_calculs.clear()


## Rien ne bouge à l'écran : la planète peut passer à 30 images par seconde (cadence.gd).
func _peut_ralentir() -> bool:
	return not vitrine and descente == null and _suivie == null and _tr.is_empty() and (raccord <= 0.0 or raccord >= 1.0) \
		and en_attente() == 0 and _a_cuire.is_empty() and vitesse_t <= 1.0 and absf(_recul / _recul_but - 1.0) < 0.002


func en_attente() -> int:
	return _attente.size() + _calculs.size()


# --- Système planétaire : positions, caméra, transitions ----------------------------------

## Position de chaque corps moins celle du corps au premier plan (64 bits).
func _positions() -> void:
	var ps: Array = sys.positions(_temps)
	_axes = sys.axes(_foc, _temps)
	_rel.resize(sys.corps.size())
	for i in sys.corps.size():
		var v := SystemeGen.moins(ps[i], ps[_foc])
		_rel[i] = Eph.vers_corps(_axes, v) if sys.solaire else v


## Vitesse du temps : celle choisie, ralentie si le corps regardé de près tournait en moins de
## TOUR_MIN secondes (sinon le jour et la nuit clignoteraient).
func _vitesse() -> float:
	_frein = false
	var i := _foc if _vise < 0 else _vise
	var tour: float = sys.tour(i)
	if tour <= 0.0 or i == 0 or _recul > float(sys.corps[i].rayon) * 60.0:
		return vitesse_t
	_frein = vitesse_t > tour / TOUR_MIN
	return minf(vitesse_t, tour / TOUR_MIN)


## En altitude, la caméra ne suit pas le sol : on voit le corps tourner sous elle. Près du sol,
## elle reste au-dessus du même endroit et c'est le Soleil qui se déplace.
func _laisser_tourner(avant: Array) -> void:
	var r: float = _recul if _tr.is_empty() else float(_tr.r1)
	var f := smoothstep(1.3, 2.4, r / float(gen.rayon))
	if _vise >= 0 or f <= 0.0:
		return
	var d := _v3(Eph.vers_corps(_axes, Eph.vers_vue(avant, [_dir.x, _dir.y, _dir.z])))
	_dir = _dir.lerp(d, f).normalized()


## Point visé hors transition : le sol sous _dir (corps au premier plan) ou le corps visé.
func _cible_stable() -> Array:
	if _vise >= 0:
		return (_rel[_vise] as Array).duplicate()
	var r: float = gen.rayon + _sol(_dir)
	return [float(_dir.x) * r, float(_dir.y) * r, float(_dir.z) * r]


func _off_ensemble(recul: float) -> Vector3:
	return _scene_de(Vector3.UP * sin(_el) + Vector3(sin(_cap), 0.0, cos(_cap)) * cos(_el)) * recul


## Décalage de la caméra et vecteur haut hors transition : vue de la planète (inclinée près du
## sol, verticale en altitude) qui bascule vers la vue d'ensemble (au-dessus du plan des
## orbites) quand on s'éloigne. [décalage, haut]
func _vue_stable(recul: float) -> Array:
	if _vise >= 0:
		_s2 = 1.0
		return [_off_ensemble(recul), _scene_de(Vector3.UP)]
	var rp := _repere()
	var haut: Vector3 = rp[0]
	var avant: Vector3 = rp[1]
	var R: float = gen.rayon
	var e := Raccord.inclinaison(recul, R)
	var off_p := haut * sin(e) * recul - avant * cos(e) * recul
	var up_p := avant if e > 1.5 else haut
	_s2 = smoothstep(log(8.0 * R), log(300.0 * R), log(recul))
	if _s2 <= 0.0:
		return [off_p, up_p]
	var os := _off_ensemble(recul).normalized()
	return [off_p.normalized().slerp(os, _s2) * recul, up_p.slerp(_scene_de(Vector3.UP), _s2).normalized()]


## Facteur de l'homothétie autour de la caméra (distance d ; ref : distance au point visé).
## Jusqu'à 4 × ref, réduction uniforme (ref ramené à LIM) : les proportions autour du point visé
## restent justes. Au-delà, réduction logarithmique : les corps lointains sont rapprochés et
## réduits d'autant (même taille apparente, ordre de profondeur gardé, rendu dans les bornes).
static func facteur(d: float, ref := 0.0) -> float:
	var r0 := maxf(ref, LIM)
	var s := LIM / r0
	var d0 := 4.0 * r0
	if d <= d0:
		return s
	return d0 * s * (1.0 + log(d / d0)) / d


## Corps au premier plan : homothétie autour de la caméra si elle est loin de son centre.
func _homothetie(n: Node3D, v_centre: Array, cam_off: Vector3) -> void:
	var k := facteur(SystemeGen.norme(v_centre), _ref)
	n.scale = Vector3.ONE * k
	n.position = -cam_off * k


## Place les autres corps (et le repère de l'étoile) autour de la caméra.
func _placer_corps(off: Vector3) -> void:
	var rep := Eph.base(_axes).transposed() if sys.solaire else Basis.IDENTITY   # orbites → scène
	for i in sys.corps.size():
		var nd: Node3D = _noeuds[i]
		if i == _foc:
			continue
		var v := SystemeGen.moins(_rel[i], _cam_abs)
		var k := facteur(SystemeGen.norme(v), _ref)
		nd.position = Vector3(float(v[0]), float(v[1]), float(v[2])) * k
		var mi := nd.get_child(0) as MeshInstance3D
		if sys.solaire:
			nd.basis = rep * k
			var bc := Eph.base(sys.axes(i, _temps))
			mi.basis = bc
			if nd.has_node("anneaux"):
				(nd.get_node("anneaux") as Node3D).basis = bc
			if nd.has_node("orbites_lunes"):
				for ol in nd.get_node("orbites_lunes").get_children():
					var no_ := _v3(Eph.nord_orbite(sys.corps[int(ol.get_meta("corps"))].nom, _temps))
					(ol as Node3D).basis = Basis(Quaternion(Vector3.UP, no_))
		else:
			nd.scale = Vector3.ONE * k
		if mi and mi.material_override is ShaderMaterial and i > 0:
			var ls := SystemeGen.moins(_rel[0], _rel[i])
			var sl := Vector3(float(ls[0]), float(ls[1]), float(ls[2])).normalized()
			(mi.material_override as ShaderMaterial).set_shader_parameter("soleil", sl)
			if sys.solaire and nd.has_node("anneaux"):
				((nd.get_node("anneaux") as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("soleil", sl)
	# Repère de l'étoile : orbites, ceinture, comètes.
	var v0 := SystemeGen.moins(_rel[0], _cam_abs)
	var k0 := facteur(SystemeGen.norme(v0), _ref)
	_orbites.position = Vector3(float(v0[0]), float(v0[1]), float(v0[2])) * k0
	_orbites.basis = rep * k0
	var mo := _orbites.get_meta("mat") as StandardMaterial3D
	# Repère de l'étoile dans la partie logarithmique (vue rapprochée d'un corps lointain de
	# l'étoile) : ses orbites ne tombent plus sur les corps, on les efface.
	var juste := clampf((k0 / facteur(0.0, _ref) - 0.6) / 0.35, 0.0, 1.0)
	mo.albedo_color.a = 0.35 * clampf((_s2 - 0.3) / 0.5, 0.0, 1.0) * juste
	_orbites.get_node("lignes").visible = mo.albedo_color.a > 0.002
	if sys.solaire:
		_ceinture.rotation.y = TAU * fmod(_temps / (SystemeGen.ANNEE_VRAIE * pow(2.7, 1.5)), 1.0)   # vers l'est, comme les planètes
	else:
		_ceinture.rotation.y = -TAU * fmod(_temps / SystemeGen._annee((float(sys.ceinture.a0) + float(sys.ceinture.a1)) * 0.5), 1.0)
	for k in _cometes.size():
		var pc: Array = sys.position_comete(k, _temps)
		var pv := Vector3(float(pc[0]), float(pc[1]), float(pc[2]))
		var no: Node3D = _cometes[k]
		no.position = pv
		var dist := pv.length()
		var lq := clampf(8.0e27 / (dist * dist), 0.0, 1.5e9)   # queue plus longue près de l'étoile [PI]
		var q := no.get_child(1) as MeshInstance3D
		q.visible = lq > 1.0e6
		if q.visible:
			var dirq := pv.normalized()
			no.basis = Basis(Quaternion(Vector3.UP, dirq))
			q.scale = Vector3(lq * 0.04, lq, lq * 0.04)
			q.position = Vector3(0.0, lq * 0.5, 0.0)


## Va vers le corps i (clic, liste, Origine) : rocheuse ou lune au premier plan (zoom jusqu'au
## sol possible) ; étoile ou géante visée (vue d'ensemble autour d'elle). Transition de 2,5 s.
func aller_vers(i: int, recul_fin := -1.0) -> void:
	if i < 0 or i >= sys.corps.size():
		return
	var c: Dictionary = sys.corps[i]
	var de_corps := _foc if _vise < 0 else _vise
	if not _tr.is_empty():
		de_corps = int(_tr.vers)
	var de_off := SystemeGen.moins(_origine, _rel[de_corps])
	# Gardé dans le repère des orbites : celui de la scène change avec le corps au premier plan.
	var tr := {"de_corps": de_corps, "de_off": Eph.vers_vue(_axes, de_off), "de_dir": _orbites_de(_off.normalized()), "de_haut": _orbites_de(_haut_cam),
		"r0": _recul, "t": 0.0, "duree": 2.5, "u": 0.0, "vers": i}
	choisir(Vector3i(-1, -1, -1))
	if SystemeGen.habitable(c):
		if i != _foc:
			_focaliser(i)
			_positions()
		_vise = -1
		_dir = _cote_eclaire()
		tr.r1 = recul_fin if recul_fin > 0.0 else gen.rayon * 3.2
	else:
		_vise = i
		if i > 0:   # géante : arriver du côté éclairé
			var vs := SystemeGen.moins(_rel[0], _rel[i])
			var ve := _orbites_de(_v3(vs).normalized())
			_cap = atan2(ve.x, ve.z) + 0.5
			_el = 0.75 if bool(c.anneaux) else 0.4
		else:
			_el = 0.95
		tr.r1 = recul_fin if recul_fin > 0.0 else (sys.taille() * 1.7 if i == 0 else float(c.rayon) * 7.0)
	_tr = tr


func _transition_pas(dt: float) -> void:
	_tr.t = float(_tr.t) + dt
	var u := smoothstep(0.0, 1.0, float(_tr.t) / float(_tr.duree))
	_tr.u = u
	_recul = exp(lerpf(log(float(_tr.r0)), log(float(_tr.r1)), u))
	_recul_but = _recul
	if float(_tr.t) >= float(_tr.duree):
		_tr = {}


## La transition est-elle finie ? (tests)
func en_transition() -> bool:
	return not _tr.is_empty()


## Corps sous un point de l'écran (marqueur à moins de 24 px), ou -1.
func corps_sous(ecran: Vector2) -> int:
	var best := -1
	var bd := 24.0
	for i in sys.corps.size():
		var e := _ecran_corps(i)
		if e.z < 0.0:
			continue
		var d := Vector2(e.x, e.y).distance_to(ecran) - e.z
		if d < bd:
			bd = d
			best = i
	return best


## Position à l'écran d'un corps et son rayon apparent en pixels (z < 0 : derrière la caméra).
func _ecran_corps(i: int) -> Vector3:
	var pos: Vector3
	if i != _foc and cache_par_foyer(_rel[i]):
		return Vector3(0.0, 0.0, -1.0)
	if i == _foc:
		var k := _foyer.scale.x
		pos = _foyer.position + Vector3(-float(_origine[0]), -float(_origine[1]), -float(_origine[2])) * k
	else:
		pos = (_noeuds[i] as Node3D).position
	if _cam.is_position_behind(pos):
		return Vector3(0.0, 0.0, -1.0)
	var sp := _cam.unproject_position(pos)
	var d := maxf(pos.distance_to(_cam.position), 1e-3)
	var k2: float = (_noeuds[i] as Node3D).scale.x if i != _foc else _foyer.scale.x
	var px: float = float(sys.corps[i].rayon) * k2 / d * get_viewport().get_visible_rect().size.y * 0.5 / tan(deg_to_rad(_cam.fov) * 0.5)
	return Vector3(sp.x, sp.y, px)


## Un point (repère du corps au premier plan) est-il caché derrière ce corps ? (64 bits)
func cache_par_foyer(p: Array) -> bool:
	var v := SystemeGen.moins(p, _cam_abs)
	var d := SystemeGen.norme(v)
	if d < 1.0:
		return false
	var b := -(float(_cam_abs[0]) * float(v[0]) + float(_cam_abs[1]) * float(v[1]) + float(_cam_abs[2]) * float(v[2])) / d
	if b <= 0.0 or b >= d:
		return false
	var c := SystemeGen.norme(_cam_abs)
	return c * c - b * b < float(gen.rayon) * float(gen.rayon)


func _dessiner_marqueurs() -> void:
	if sys == null or _rel.size() != sys.corps.size() or _orbites == null:
		return
	var police := ThemeDB.fallback_font
	var poses: Array = []   # noms déjà écrits : pas deux noms l'un sur l'autre
	for i in _ordre_noms():
		var c: Dictionary = sys.corps[i]
		var e := _ecran_corps(i)
		if e.z < 0.0:
			continue
		var noms := _s2 > 0.35 or _vise >= 0
		if i == _foc and not noms:
			continue
		var col := Color(1.0, 0.9, 0.5) if c.type == "etoile" else (Color(0.9, 0.7, 0.5) if c.type == "geante" else (Color(0.7, 0.85, 1.0) if c.type == "rocheuse" else Color(0.78, 0.78, 0.78)))
		var pos := Vector2(e.x, e.y)
		if e.z < 4.0:
			_marqueurs.draw_circle(pos, 3.5 if c.type != "lune" else 2.5, col)
		if i == _foc or i == _vise:
			_marqueurs.draw_arc(pos, maxf(e.z, 4.0) + 6.0, 0.0, TAU, 32, Color(0.3, 0.8, 1.0), 2.0)
		var libre := true
		for q in poses:
			if (q as Vector2).distance_to(pos) < 16.0:
				libre = false
		if libre and noms and (c.type != "lune" or _s2 < 0.97 or _vise == int(c.parent) or _foc == int(c.parent) or i == _foc):
			poses.append(pos)
			_marqueurs.draw_string(police, pos + Vector2(maxf(e.z, 4.0) + 6.0, 5.0), str(c.nom), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
	if _s2 > 0.35:
		for k in _cometes.size():
			var no: Node3D = _cometes[k]
			var wp := no.global_position
			if not _cam.is_position_behind(wp):
				var sp := _cam.unproject_position(wp)
				_marqueurs.draw_circle(sp, 2.0, Color(0.7, 0.95, 1.0))
				var seul := true
				for q in poses:
					if (q as Vector2).distance_to(sp) < 16.0:
						seul = false
				if not seul:
					continue
				poses.append(sp)
				_marqueurs.draw_string(police, sp + Vector2(6, 5), str(sys.cometes[k].nom), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.7, 0.95, 1.0, 0.8))


## Ordre d'écriture des noms : corps visé et au premier plan, étoile, planètes, puis lunes.
func _ordre_noms() -> Array:
	var o: Array = []
	for i in [_vise, _foc, 0]:
		if i >= 0 and not i in o:
			o.append(i)
	for type in ["rocheuse", "geante", "lune"]:
		for i in sys.corps.size():
			if sys.corps[i].type == type and not i in o:
				o.append(i)
	return o


func _remplir_liste() -> void:
	for ch in _liste.get_children():
		ch.queue_free()
	var bv := Button.new()
	bv.text = "Vue d'ensemble"
	bv.add_theme_font_size_override("font_size", 20)
	bv.pressed.connect(aller_vers.bind(0))
	_liste.add_child(bv)
	var bs := Button.new()
	bs.text = "Autre système (au hasard)" if sys.solaire else "Aller au système solaire"
	bs.add_theme_font_size_override("font_size", 19)
	bs.pressed.connect(func():
		if sys.solaire:
			ouvrir(randi() % 100000)
		else:
			ouvrir_solaire())
	_liste.add_child(bs)
	bs.visible = Parties.courante.is_empty()   # une partie garde son système
	if sys.solaire:
		var bm := Button.new()
		bm.text = "Revenir à maintenant"
		bm.add_theme_font_size_override("font_size", 19)
		bm.pressed.connect(maintenant)
		_liste.add_child(bm)
		var bl := Button.new()
		bl.text = "Lumières du monde réel : %s" % ("oui" if lumieres_reelles else "non")
		bl.add_theme_font_size_override("font_size", 19)
		bl.pressed.connect(basculer_lumieres)
		_liste.add_child(bl)
	for i in sys.corps.size():
		var c: Dictionary = sys.corps[i]
		var b := Button.new()
		var retrait := "      " if c.type == "lune" else ("" if c.type == "etoile" else "   ")
		var genre := {"etoile": "étoile", "geante": "géante gazeuse", "lune": "lune", "rocheuse": {"": "terre et océans", "desert": "désert", "glace": "glace"}.get(str(c.genre), "")}
		b.text = "%s%s · %s%s" % [retrait, c.nom, c.get("desc", genre[c.type]), " · maison" if i == sys.maison and not sys.solaire else ""]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.flat = true
		b.clip_text = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(aller_vers.bind(i))
		_liste.add_child(b)


## Construit la vue lointaine du système : étoile, géantes (anneaux), rocheuses et lunes
## (maillage simplifié cuit au fil des images), orbites, ceinture, comètes.
func _construire_systeme() -> void:
	for n in _noeuds:
		(n as Node3D).queue_free()
	_noeuds.clear()
	_cuits.clear()
	_a_cuire.clear()
	if _orbites:
		_orbites.queue_free()
	_cometes.clear()
	for i in sys.corps.size():
		await _souffler()
		var c: Dictionary = sys.corps[i]
		var nd := Node3D.new()
		_univers.add_child(nd)
		_noeuds.append(nd)
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nd.add_child(mi)
		var r: float = c.rayon
		if c.type == "etoile":
			var sp := SphereMesh.new()
			sp.radius = r
			sp.height = r * 2.0
			mi.mesh = sp
			var m := ShaderMaterial.new()
			m.shader = _shader(ETOILE_SHADER)
			m.set_shader_parameter("couleur", c.couleur)
			mi.material_override = m
			var halo := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(r * 14.0, r * 14.0)
			halo.mesh = q
			var hm := ShaderMaterial.new()
			hm.shader = _shader(HALO_SHADER)
			hm.set_shader_parameter("couleur", c.couleur)
			halo.material_override = hm
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nd.add_child(halo)
		elif c.type == "geante":
			var sp2 := SphereMesh.new()
			sp2.radius = r
			sp2.height = r * 2.0
			sp2.radial_segments = 64
			sp2.rings = 32
			mi.mesh = sp2
			var m2 := ShaderMaterial.new()
			m2.shader = _shader(GEANTE_SHADER)
			m2.set_shader_parameter("c1", c.couleur)
			m2.set_shader_parameter("c2", c.couleur2)
			m2.set_shader_parameter("graine", float(i * 13 % 97))
			mi.material_override = m2
			if a_image(i):
				_vetir(mi, c)
			if c.anneaux:
				var an := MeshInstance3D.new()
				an.mesh = _anneau(float(c.anneau_in), float(c.anneau_out))
				var am := ShaderMaterial.new()
				am.shader = _shader(ANNEAU_SHADER)
				am.set_shader_parameter("c1", c.couleur)
				am.set_shader_parameter("graine", float(i * 7 % 31))
				if a_image(i) and chemin_image("saturne_anneaux") != "":
					am.shader = _shader(ANNEAU_PHOTO_SHADER)
					am.set_shader_parameter("photo", load(chemin_image("saturne_anneaux")))
					am.set_shader_parameter("rayon", r)
				an.material_override = am
				an.name = "anneaux"
				an.rotation = Vector3(0.35 + float(c.incl) * 4.0, 0.0, 0.18)
				an.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				nd.add_child(an)
		else:
			var sp3 := SphereMesh.new()   # en attendant le maillage cuit
			sp3.radius = r
			sp3.height = r * 2.0
			sp3.radial_segments = 24
			sp3.rings = 12
			mi.mesh = sp3
			var m3 := ShaderMaterial.new()
			m3.shader = _shader(LOIN_SHADER)
			mi.material_override = m3
			_a_cuire.append(i)
		# Orbites des lunes autour de leur planète.
		var lunes := []
		for j in sys.corps.size():
			if int(sys.corps[j].parent) == i and i > 0:
				lunes.append(j)
		if not lunes.is_empty():
			var ol := Node3D.new()
			ol.name = "orbites_lunes"
			for j in lunes:
				var ce := _cercle(float(sys.corps[j].a), float(sys.corps[j].incl), _mat_ligne(Color(0.75, 0.75, 0.8, 0.25)))
				ce.set_meta("corps", j)
				ol.add_child(ce)
			nd.add_child(ol)
	# Repère de l'étoile.
	_orbites = Node3D.new()
	_univers.add_child(_orbites)
	var mo := _mat_ligne(Color(0.55, 0.7, 1.0, 0.35))
	_orbites.set_meta("mat", mo)
	var lignes := Node3D.new()
	lignes.name = "lignes"
	_orbites.add_child(lignes)
	for i in sys.corps.size():
		var c: Dictionary = sys.corps[i]
		if int(c.parent) == 0:
			await _souffler()
			lignes.add_child(_ligne(sys.trace(i, Time.get_unix_time_from_system(), 257), mo) if sys.solaire else _cercle(float(c.a), float(c.incl), mo))
	await _souffler()
	_ceinture = MeshInstance3D.new()
	_ceinture.mesh = _points_ceinture()
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.vertex_color_use_as_albedo = true
	pm.use_point_size = true
	pm.point_size = 1.5
	_ceinture.material_override = pm
	_ceinture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orbites.add_child(_ceinture)
	await _souffler()
	for k in sys.cometes.size():
		var no := Node3D.new()
		var noyau := MeshInstance3D.new()
		var sp4 := SphereMesh.new()
		sp4.radius = 8000.0
		sp4.height = 16000.0
		noyau.mesh = sp4
		var nm := StandardMaterial3D.new()
		nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		nm.albedo_color = Color(0.8, 0.95, 1.0)
		noyau.material_override = nm
		no.add_child(noyau)
		var queue := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.0
		cy.bottom_radius = 0.05
		cy.height = 1.0
		cy.radial_segments = 12
		cy.cap_top = false
		cy.cap_bottom = false
		cy.rings = 1
		queue.mesh = cy
		var qm := ShaderMaterial.new()
		qm.shader = _shader(QUEUE_SHADER)
		queue.material_override = qm
		queue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(queue)
		_orbites.add_child(no)
		_cometes.append(no)
	_remplir_liste()


## Chemin d'une image de planète, "" si elle manque ou n'est pas encore importée.
static func chemin_image(nom: String) -> String:
	for ext in [".jpg", ".png"]:
		if ResourceLoader.exists("res://textures/planete/" + nom + ext):
			return "res://textures/planete/" + nom + ext
	return ""


## Vrai si le corps a sa carte réelle ; sinon il garde les couleurs du jeu.
func a_image(i: int) -> bool:
	var nom: String = sys.corps[i].nom
	return sys.solaire and IMAGES.has(nom) and chemin_image(IMAGES[nom][0]) != ""


## Donne à un matériau la carte, le relief, les masques et le liseré d'un corps.
func _poser_textures(m: ShaderMaterial, nom: String) -> void:
	var q: Array = IMAGES[nom]
	m.set_shader_parameter("photo", load(chemin_image(q[0])))
	var rel := chemin_image(str(q[0]) + "_relief")
	m.set_shader_parameter("relief", load(rel) if rel != "" else null)
	m.set_shader_parameter("a_relief", 1.0 if rel != "" else 0.0)
	var mas := chemin_image("terre_masques") if nom == "Terre" else ""
	m.set_shader_parameter("masques", load(mas) if mas != "" else null)
	m.set_shader_parameter("a_nuages", 1.0 if mas != "" else 0.0)
	m.set_shader_parameter("lisere", q[1])
	m.set_shader_parameter("force_lisere", q[2])
	m.set_shader_parameter("crepuscule", q[3])


## Mouvement des nuages, à l'horloge de l'écran pour être visible même en temps réel [PI] :
## un tour en 6 minutes vers l'est, vents par latitude et formes qui changent (GEO, nuages()).
func _vent(m: ShaderMaterial) -> void:
	m.set_shader_parameter("derive", fposmod(-_t_nuages / 360.0, 1.0))
	m.set_shader_parameter("vent", Vector2(fposmod(_t_nuages / 80.0, 1.0), fposmod(_t_nuages * 0.05, TAU)))


var _shaders := {}
func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var sh := Shader.new()
		sh.code = code
		_shaders[code] = sh
	return _shaders[code]


func _mat_ligne(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


## Cercle d'orbite (rayon a, inclinaison incl autour de X), comme SystemeGen.position.
func _cercle(a: float, incl: float, m: Material) -> MeshInstance3D:
	var pts := PackedVector3Array()
	for k in 257:
		var ang := TAU * k / 256.0
		var x := cos(ang) * a
		var z := sin(ang) * a
		pts.append(Vector3(x, z * sin(incl), z * cos(incl)))
	return _ligne(pts, m)


func _ligne(pts: PackedVector3Array, m: Material) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, m)
	for p in pts:
		im.surface_add_vertex(p)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _anneau(r0: float, r1: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := 128
	for k in n + 1:
		var ang := TAU * k / n
		var d := Vector3(cos(ang), 0.0, sin(ang))
		v.append(d * r0)
		uv.append(Vector2(0.0, k / float(n)))
		v.append(d * r1)
		uv.append(Vector2(1.0, k / float(n)))
	for k in n:
		var a := k * 2
		idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _points_ceinture() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(sys.ceinture.graine)
	var v := PackedVector3Array()
	var co := PackedColorArray()
	var a0: float = sys.ceinture.a0
	var a1: float = sys.ceinture.a1
	for k in int(sys.ceinture.n):
		var ang := rng.randf() * TAU
		var r := lerpf(a0, a1, pow(rng.randf(), 0.8))
		v.append(Vector3(cos(ang) * r, rng.randfn(0.0, 0.012) * r, sin(ang) * r))
		var g := rng.randf_range(0.12, 0.3)
		co.append(Color(g, g * 0.95, g * 0.88))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = co
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arr)
	return m


## Corps lointain avec sa carte réelle.
func _vetir(mi: MeshInstance3D, c: Dictionary) -> void:
	var sp := SphereMesh.new()
	sp.radius = c.rayon
	sp.height = float(c.rayon) * 2.0
	sp.radial_segments = 96
	sp.rings = 48
	mi.mesh = sp
	(mi.material_override as ShaderMaterial).shader = _shader(LOIN_PHOTO_SHADER)
	_poser_textures(mi.material_override, c.nom)
	mi.material_override.set_shader_parameter("rayon", float(c.rayon))
	_verdir_loin(mi, c)


## Corps vu de près sans être au premier plan (écran d'accueil) : contour bien rond.
func affiner(i: int) -> void:
	var mi := (_noeuds[i] as Node3D).get_child(0) as MeshInstance3D
	if not a_image(i):
		return
	if not _cuits.has(i):
		_a_cuire.erase(i)
		_vetir(mi, sys.corps[i])
		_cuits[i] = true
	(mi.mesh as SphereMesh).radial_segments = 360
	(mi.mesh as SphereMesh).rings = 180


## Vue lointaine d'un corps : verte s'il est terraformé en entier.
func _verdir_loin(mi: MeshInstance3D, c: Dictionary) -> void:
	if int(c.graine) != 0 and SystemeGen.habitable(c):
		mi.material_override.set_shader_parameter("terra_tout", 1.0 if Terra.tout(Registre.lire(int(c.graine), int(c.niveau))) else 0.0)


## Cuit le maillage lointain d'un corps rocheux par image (6 faces de LOIN_SEG mailles).
func _cuire_un() -> void:
	if _a_cuire.is_empty():
		return
	var i: int = _a_cuire.pop_front()
	var c: Dictionary = sys.corps[i]
	if a_image(i):   # carte réelle sur une sphère : rien à calculer
		_vetir((_noeuds[i] as Node3D).get_child(0) as MeshInstance3D, c)
		_cuits[i] = true
		return
	var g = Gen.new(int(c.graine), int(c.niveau), str(c.genre))
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var co := PackedColorArray()
	var idx := PackedInt32Array()
	var seg := LOIN_SEG
	var w := seg + 1
	for f in 6:
		var base := v.size()
		for j in w:
			for k in w:
				var d: Vector3 = Gen.dir_de(f, float(k) / seg, float(j) / seg)
				var h: float = g.altitude(d)
				v.append(d * (float(g.rayon) + maxf(h, 0.0)))
				no.append(d)
				co.append(g.couleur(d, h))
		for j in seg:
			for k in seg:
				var a := base + j * w + k
				idx.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = no
	arr[Mesh.ARRAY_COLOR] = co
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var ml := (_noeuds[i] as Node3D).get_child(0) as MeshInstance3D
	ml.mesh = m
	_verdir_loin(ml, c)
	_cuits[i] = true


## Corps cuits (tests).
func nb_cuits() -> int:
	return _cuits.size()


# --- Caméra et commandes ------------------------------------------------------------------

func _repere() -> Array:
	var haut := _dir
	var ref := Vector3.UP if absf(haut.y) < 0.995 else Vector3.RIGHT
	var nord := (ref - haut * ref.dot(haut)).normalized()
	var est := nord.cross(haut)
	var avant := nord * cos(_cap) + est * sin(_cap)
	var droite := avant.cross(haut)
	return [haut, avant, droite]


func _sol(d: Vector3) -> float:
	return maxf(gen.altitude(d), 0.0)


func _process(dt: float) -> void:
	if not vitrine:
		_guetter_ville()
		_clavier(dt)
	_avance += (_vitesse() - 1.0) * dt
	_temps = Time.get_unix_time_from_system() + _avance
	var axes0 := _axes
	_positions()
	if sys.solaire:
		_laisser_tourner(axes0)
	var k := 1.0 - exp(-8.0 * dt)
	if not _tr.is_empty():
		_transition_pas(dt)
	else:
		var r0 := _recul
		_recul = exp(lerpf(log(_recul), log(_recul_but), k))
		if descente:
			_recul = maxf(_recul, descente.plus_bas(r0))   # au-dessous, c'est la ville qui prend la suite
			if _tirer > 0.0:   # le zoom du joueur va vers la ville
				_dir = _dir.slerp(descente.centre, 1.0 - exp(-_tirer * k)).normalized()
				_tirer *= 1.0 - k
	_maj_raccord(dt)
	# Point visé (64 bits, repère du corps au premier plan) et décalage de la caméra.
	var cible := _cible_stable()
	var vue := _vue_stable(_recul)
	if not _tr.is_empty():
		var u: float = _tr.u
		var de: Array = SystemeGen.moins(_rel[int(_tr.de_corps)], [0.0, 0.0, 0.0])
		var do_ := Eph.vers_corps(_axes, _tr.de_off)
		de = [float(de[0]) + float(do_[0]), float(de[1]) + float(do_[1]), float(de[2]) + float(do_[2])]
		cible = [lerpf(de[0], cible[0], u), lerpf(de[1], cible[1], u), lerpf(de[2], cible[2], u)]
		var d0 := _scene_de(_tr.de_dir)
		vue = [d0.slerp((vue[0] as Vector3).normalized(), u) * _recul, _scene_de(_tr.de_haut).slerp(vue[1], u)]
	if raccord > 0.0 and _suivie == null and _tr.is_empty() and _vise < 0:
		vue = _vue_a_plat(cible, vue, k)
		cible = vue[2]
	if plan_camera.is_valid():
		var plan: Array = plan_camera.call(cible, vue[0], vue[1])
		cible = plan[0]
		vue = [plan[1], plan[2]]
	_origine = cible
	var off: Vector3 = vue[0]
	var haut_cam: Vector3 = vue[1]
	if _suivie and is_instance_valid(_suivie):   # fondu : la même vue que la caméra de la ville
		_origine = _rac_abs()
		off = _rac_base * _suivie.position
	_haut_cam = haut_cam
	# Jamais sous le sol : au moins 2 m au-dessus du terrain sous la caméra.
	var pcx: float = float(_origine[0]) + off.x
	var pcy: float = float(_origine[1]) + off.y
	var pcz: float = float(_origine[2]) + off.z
	var lc := sqrt(pcx * pcx + pcy * pcy + pcz * pcz)
	var dc := Vector3(pcx, pcy, pcz).normalized()
	var sol_c := _sol(dc)
	var rc: float = lerpf(gen.rayon + sol_c + 2.0, 0.0, smoothstep(0.5, 1.0, raccord))   # près d'une ville : son sol à elle
	if lc < rc:
		off += dc * (rc - lc)
		pcx = float(_origine[0]) + off.x
		pcy = float(_origine[1]) + off.y
		pcz = float(_origine[2]) + off.z
		lc = rc
	_cam_abs = [pcx, pcy, pcz]
	# La caméra reste à l'origine de la scène : tout est placé autour d'elle (précision).
	_cam.position = Vector3.ZERO
	_off = off
	_ref = off.length()
	var vers := -off.normalized()
	if vers.length() < 0.5:
		vers = Vector3.DOWN
	if absf(vers.dot(haut_cam.normalized())) > 0.999 or haut_cam.length() < 0.5:
		haut_cam = Vector3.FORWARD if absf(vers.y) < 0.9 else Vector3.RIGHT
	_cam.basis = Basis.looking_at(vers, haut_cam)
	if lacet != 0.0:
		_cam.basis = _cam.basis * Basis(Vector3.UP, lacet)
	_cam.fov = Raccord.champ(_recul) if _vise < 0 and _tr.is_empty() else FOV
	if _suivie and is_instance_valid(_suivie):
		_cam.basis = _rac_base * _suivie.basis
	var alt: float = lc - gen.rayon
	var haut_sol := maxf(alt - sol_c, 0.5)
	_cam.near = clampf(haut_sol * 0.05, 0.05, 2000.0)
	var dmax: float = sys.taille() * 3.0 + _ref
	_cam.far = dmax * facteur(dmax, _ref) * 1.3
	# Corps au premier plan : homothétie si la caméra est loin.
	_homothetie(_foyer, [-pcx, -pcy, -pcz], off)
	var cam := [pcx, pcy, pcz]
	_cam_dir = dc
	var rr: float = gen.rayon
	_horizon = acos(clampf(rr / (rr + maxf(alt, 0.0)), -1.0, 1.0)) + acos(clampf(rr / (rr + gen.relief_max()), -1.0, 1.0))
	# Ciel et atmosphère selon l'altitude (pas d'air sur une lune).
	var a := clampf(inverse_lerp(log(30000.0), log(2500.0), log(maxf(alt, 1.0))), 0.0, 1.0) if gen.air else 0.0
	_ciel.set_shader_parameter("jour", Color(0.45, 0.62, 0.86) if gen.genre != "desert" else Color(0.78, 0.62, 0.48))
	_ciel.set_shader_parameter("a", a)
	_env.sky_rotation = Eph.base(_axes).transposed().get_euler() if sys.solaire else Vector3.ZERO   # étoiles fixes
	_env.fog_density = lerpf(0.0, 0.00004, a * a)
	_env.fog_enabled = a > 0.001
	_atmo.position = Vector3.ZERO
	_atmo.visible = gen.air and alt > 8000.0 and alt < gen.rayon * 400.0
	_atmo.scale = Vector3.ONE * gen.rayon * R_AIR
	_atmo.position = Vector3(-float(_origine[0]), -float(_origine[1]), -float(_origine[2]))
	(_atmo.material_override as ShaderMaterial).set_shader_parameter("force", smoothstep(float(gen.rayon) * (R_AIR - 1.0) * 1.05, float(gen.rayon) * 0.25, alt))
	# Soleil : de l'étoile vers le corps au premier plan.
	var ve := Vector3(-float(_rel[0][0]), -float(_rel[0][1]), -float(_rel[0][2])).normalized()
	if ve.length() > 0.5:
		_soleil.look_at_from_position(Vector3.ZERO, ve, Vector3.UP if absf(ve.y) < 0.99 else Vector3.RIGHT)
	_eclairer(alt, _raccorder(ve))
	# Arbre.
	nb_visibles = 0
	for rt in _racines:
		_maj(rt, cam)
	_generer_attente(cam)
	_placer_corps(off)
	_cuire_un()
	_survol = _carre_sous(get_viewport().get_mouse_position()) if _s2 < 0.5 and _tr.is_empty() else Vector3i(-1, -1, -1)
	_mat.set_shader_parameter("sur_face", _survol.x)
	_mat.set_shader_parameter("sur_carre", Vector2(_survol.y, _survol.z))
	_marqueurs.queue_redraw()
	_afficher(alt)


## Rendu vu de l'espace : nuit noire, halo du côté du jour ; vraies cartes ; Terre : nuages,
## lumières des villes. Près du sol, les couleurs du jeu et une nuit plus claire pour pouvoir bâtir.
func _eclairer(alt: float, sol: Vector3) -> void:
	var haut: float = smoothstep(log(0.12 * gen.rayon), log(0.45 * gen.rayon), log(maxf(alt, 1.0)))
	var photo := a_image(_foc)
	var terre: bool = gen.terre and photo
	_env.ambient_light_energy = lerpf(0.35, 0.035, haut) if sys.solaire else 0.35
	if raccord > 0.0:
		_env.ambient_light_energy = lerpf(_env.ambient_light_energy, _rac.amb_e, raccord)
	_mat.set_shader_parameter("terre", haut if photo else 0.0)
	_mat.set_shader_parameter("centre", _foyer.position + _atmo.position * _foyer.scale.x)
	_mat.set_shader_parameter("echelle", _foyer.scale.x)
	_mat.set_shader_parameter("soleil", sol)
	_mat.set_shader_parameter("haut", haut)
	_mat.set_shader_parameter("monde", 1.0 if lumieres_reelles and terre else 0.0)
	if not terre and sys.solaire and sys.maison < _noeuds.size():
		var ml := ((_noeuds[sys.maison] as Node3D).get_child(0) as MeshInstance3D).material_override as ShaderMaterial
		ml.set_shader_parameter("monde", 1.0 if lumieres_reelles else 0.0)
		_t_nuages = Time.get_ticks_msec() / 1000.0
		_vent(ml)
	_t_nuages = Time.get_ticks_msec() / 1000.0
	_vent(_mat)
	var am := _atmo.material_override as ShaderMaterial
	am.set_shader_parameter("soleil", sol)
	am.set_shader_parameter("couleur", COULEURS_AIR.get(sys.corps[_foc].nom, Color(0.32, 0.6, 1.0)))
	_nuages.visible = terre and haut > 0.01
	if _nuages.visible:
		_nuages.position = _atmo.position
		_nuages.scale = Vector3.ONE * gen.rayon * R_NUAGES
		var num := _nuages.material_override as ShaderMaterial
		num.set_shader_parameter("soleil", sol)
		_vent(num)
		num.set_shader_parameter("force", haut)


func _afficher(alt: float) -> void:
	var lat := rad_to_deg(asin(clampf(_dir.y, -1.0, 1.0)))
	var lon := rad_to_deg(atan2(_dir.x, _dir.z))
	var ad := _carre_sous(get_viewport().get_visible_rect().size * 0.5) if _s2 < 0.5 else Vector3i(-1, -1, -1)
	var cf: Dictionary = sys.corps[_foc]
	var txt := "%s · %s%s · temps ×%d\n" % [sys.nom, cf.nom, " (maison)" if _foc == sys.maison else "", int(vitesse_t)]
	if sys.solaire:
		txt = "%s · %s\n%s · %s%s\n" % [sys.nom, cf.nom, date_texte(_temps), VITESSES_SOL.get(vitesse_t, "×%d" % int(vitesse_t)), " (ralenti près de ce corps)" if _frein else ""]
	if _vise >= 0:
		txt += "Vue : %s · distance %s\n" % [sys.corps[_vise].nom, _km(_recul)]
	txt += "%s · rayon %s\n" % [str(cf.nom) if sys.solaire else "%s %d" % ["Lune" if cf.type == "lune" else "Planète", gen.graine], _km(gen.rayon)]
	if _s2 < 0.5:
		txt += "Altitude %s · %.2f° %s, %.2f° %s · %s\n" % [_km(alt), absf(lat), "N" if lat >= 0.0 else "S", absf(lon), "E" if lon >= 0.0 else "O", gen.biome(_dir)]
	if ad.x >= 0 and _mesures:
		txt += "Carré visé : face %d, x %d, y %d\n" % [ad.x, ad.y, ad.z]
	if _choix.x >= 0 and _mesures:
		txt += "Carré choisi : face %d, x %d, y %d\n" % [_choix.x, _choix.y, _choix.z]
	var nv := _nb_villes
	if nv > 0:
		txt += "%d ville%s sur cette planète (Tab : aller à la suivante)" % [nv, "s" if nv > 1 else ""]
		txt += " · %d route%s\n" % [_nb_routes, "s" if _nb_routes > 1 else ""] if _nb_routes > 0 else "\n"
	if _relier_de.x >= 0:
		txt += "Nouvelle route : cliquez sur la ville à relier (Échap : annuler)\n"
	if _mesures:
		txt += "Niveau L = %d · %s carrés de ville\n%d tuiles, %d affichées, %d en attente · %d img/s" % [gen.niveau, _nombre(gen.nb_carres()),
			nb_tuiles, nb_visibles, en_attente(), Engine.get_frames_per_second()]
	txt = txt.strip_edges()
	if _info.text != txt:
		_info.text = txt


## Date et heure de l'ordinateur (décalage horaire du moment).
static func date_texte(t: float) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(floor(t)) + int(Time.get_time_zone_from_system().bias) * 60)
	var mois := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
	return "%d%s %s %d, %02d h %02d" % [d.day, "er" if d.day == 1 else "", mois[d.month - 1], d.year, d.hour, d.minute]


func _km(m: float) -> String:
	if absf(m) >= 10000.0:
		return "%s km" % _nombre(int(round(m / 1000.0)))
	if absf(m) >= 1000.0:
		return "%.1f km" % (m / 1000.0)
	return "%d m" % int(round(m))


func _nombre(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Carré de ville sous un point de l'écran (intersection avec la sphère du niveau de la mer).
func _carre_sous(ecran: Vector2) -> Vector3i:
	var o := _off   # la caméra est à l'origine de la scène ; ici, repère du point visé
	var dv := _cam.project_ray_normal(ecran)
	var c := Vector3(-_origine[0], -_origine[1], -_origine[2])
	var r: float = gen.rayon + _sol(_dir)
	var oc := o - c
	var b := oc.dot(dv)
	var q := oc.dot(oc) - r * r
	var disc := b * b - q
	if disc < 0.0:
		return Vector3i(-1, -1, -1)
	var tt := -b - sqrt(disc)
	if tt < 0.0:
		return Vector3i(-1, -1, -1)
	return gen.carre_de((oc + dv * tt).normalized())


func _deplacer(dx: float, dy: float) -> void:
	if _au_relais():
		return
	if _s2 > 0.5:
		# Vue d'ensemble : glisser fait tourner autour du point visé.
		_cap -= dx * 2.5
		_el = clampf(_el + dy * 2.0, 0.08, 1.5)
		return
	var rp := _repere()
	var avant: Vector3 = rp[1]
	var droite: Vector3 = rp[2]
	var ang: float = _recul / gen.rayon * 1.2
	_dir = _dir.rotated(droite, -dy * ang).rotated(avant, dx * ang).normalized()


func _clavier(dt: float) -> void:
	var v := Vector2.ZERO
	if _au_relais() or _pause.is_visible_in_tree() or _p_nom.has_focus():
		return
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if v != Vector2.ZERO and _s2 > 0.5:
		_cap += v.x * 1.2 * dt
		_el = clampf(_el + v.y * 0.9 * dt, 0.08, 1.5)
	elif v != Vector2.ZERO:
		var rp := _repere()
		var ang: float = _recul / gen.rayon * 0.8 * dt
		_dir = _dir.rotated(rp[2], v.y * ang).rotated(rp[1], v.x * ang).normalized()
	if Input.is_physical_key_pressed(KEY_Q):
		_cap -= 1.4 * dt
	if Input.is_physical_key_pressed(KEY_E):
		_cap += 1.4 * dt
	var z := 0.0   # les mêmes touches que dans la ville : tenues, le zoom passe de l'une à l'autre
	for t in [KEY_PAGEUP, KEY_KP_ADD, KEY_PLUS, KEY_EQUAL]:
		z -= 1.0 if Input.is_key_pressed(t) else 0.0
	for t in [KEY_PAGEDOWN, KEY_KP_SUBTRACT, KEY_MINUS]:
		z += 1.0 if Input.is_key_pressed(t) else 0.0
	if z != 0.0:
		_zoom(exp(signf(z) * 1.6 * dt))


func _zoom(f: float) -> void:
	if not _tr.is_empty():
		return
	_approche = f < 1.0
	if f < 1.0:
		_guet = AUCUN   # le joueur s'approche : la ville quittée peut se préparer à nouveau
	var mini := 6.0 if _vise < 0 else float(sys.corps[_vise].rayon) * 1.6
	var haut: float = sys.taille() * 4.0
	if descente:
		mini = descente.plancher()
		haut = descente.plafond(haut)
		if f < 1.0 and descente.engagee:
			_viser_en_zoomant(f)
	_recul_but = clampf(_recul_but * f, minf(mini, _recul_but), haut)


## Chaque cran vers la ville qui se prépare rapproche aussi la vue de son centre, juste assez
## pour qu'elle soit au milieu de l'écran en bas. Rien ne bouge sans le joueur.
func _viser_en_zoomant(f: float) -> void:
	var ecart: float = maxf(_dir.angle_to(descente.centre) * float(gen.rayon) / (descente.bord * 0.6), 0.001)
	var reste_e := log(ecart) - _tirer
	if reste_e <= 0.0:
		return
	var reste_z := maxf(log(_recul_but / (descente.fin * 1.05)), 0.15)
	_tirer += minf(-log(f) / reste_z, 1.0) * reste_e


var _approche := false      # le dernier zoom du joueur va vers le sol
var _tirer := 0.0           # rapprochement demandé, pas encore fait (logarithme)


func _unhandled_input(ev: InputEvent) -> void:
	if vitrine:
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom(Lien.cran(mb, 0.85))
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom(Lien.cran(mb, 1.18))
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_glisse = true
				_glisse_dist = 0.0
			else:
				_glisse = false
				if _glisse_dist < 6.0:
					if _s2 > 0.5 or _vise >= 0:
						var i := corps_sous(mb.position)
						if i >= 0:
							aller_vers(i)
					elif _tr.is_empty():
						choisir(_carre_sous(mb.position))
	elif ev is InputEventMouseMotion and _glisse:
		var mm := ev as InputEventMouseMotion
		_glisse_dist += mm.relative.length()
		var h := get_viewport().get_visible_rect().size.y
		_deplacer(-mm.relative.x / h, mm.relative.y / h)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if descente and (ev as InputEventKey).keycode in [KEY_N, KEY_HOME, KEY_TAB]:
			if descente.active():
				return   # une ville se prépare : Échap d'abord
			descente.renoncer()
		match (ev as InputEventKey).keycode:
			KEY_N:
				if Parties.courante.is_empty():   # une partie garde son système
					ouvrir(randi() % 100000)
			KEY_HOME:
				aller_vers(0)
			KEY_L:
				_liste_boite.visible = not _liste_boite.visible
			KEY_T:
				_changer_vitesse()
			KEY_TAB:
				ville_suivante()
			KEY_ESCAPE:
				if (descente and descente.active()) or not _ensuite.is_empty():
					_renoncer()
				elif _relier_de.x >= 0:
					annuler()
				else:
					_pause.ouvrir()


func _changer_vitesse() -> void:
	var l: Array = VITESSES_SOL.keys() if sys.solaire else [1.0, 30.0, 300.0]
	vitesse_t = l[(l.find(vitesse_t) + 1) % l.size()]


func choisir(ad: Vector3i) -> void:
	if descente and descente.active():
		if descente.choisie or ad.x < 0 or ad == descente.carre or not descente.renoncer():
			return   # sinon : un autre carré que la ville survolée, qui cesse de se préparer
	elif descente and ad.x >= 0 and ad != descente.carre:
		descente.renoncer()
	if not _ensuite.is_empty() and ad != _choix:   # le joueur a changé d'avis
		_ensuite = []
		_b_renoncer.visible = false
	if _relier_de.x >= 0 and ad.x >= 0:
		_proposer_route(ad)
		return
	_choix = ad
	_mat.set_shader_parameter("sel_face", ad.x)
	_mat.set_shader_parameter("sel_carre", Vector2(ad.y, ad.z))
	_panneau.visible = ad.x >= 0
	if ad.x < 0:
		return
	_p_ville = Registre.ville(fiche, ad.x, ad.y, ad.z)
	_p_ht.visible = _p_ville.is_empty()
	_p_nom.visible = _p_ville.is_empty()
	if _p_ville.is_empty():
		_p_nom.text = nom_propose(ad)
	var ages := Parties.par_les_ages()   # partie commencée à l'Âge I : on fonde un camp, et l'argent n'existe pas encore
	_p_nom.placeholder_text = "Nom du camp" if ages else "Nom de la ville"
	_b_fonder.text = "Installer le camp ici" if ages else "Fonder une ville ici"
	_b_fonder.visible = _p_ville.is_empty()
	_b_entrer.text = "Entrer : %s" % Parties.LIEUX[clampi(int(_p_ville.get("age", 1)), 1, Parties.LIEUX.size() - 1)] if _p_ville.get("camp", false) else "Entrer dans la ville"
	_b_entrer.visible = not _p_ville.is_empty()
	_b_relier.visible = not _p_ville.is_empty() and _nb_villes > 1 and not ages
	_b_route.visible = false
	if not _p_ville.is_empty():
		_p_texte.text = texte_ville(_p_ville, int(Time.get_unix_time_from_system())) + texte_liens(fiche, Echanges.cle_v(ad))
		_proposer_terra(ad)
		return
	resume = gen.resume_carre(ad.x, ad.y, ad.z)
	_dire_carre(ad)
	_proposer_terra(ad)


## Ce que vaut ce carré vide, et s'il y a la place d'y installer un camp.
func _dire_carre(ad: Vector3i) -> void:
	var ages := Parties.par_les_ages()
	var txt := "Carré face %d, x %d, y %d\n" % [ad.x, ad.y, ad.z]
	txt += "%s · altitude %d m\n" % [str(resume.biome).capitalize(), int(resume.altitude)]
	txt += "Constructible %d %% · eau %d %% · relief %d %%" % [roundi(resume.terre), roundi(resume.eau), roundi(resume.relief)]
	_b_fonder.disabled = ages and plat_d_un_tenant(resume.types, _taille) < PLACE_CAMP
	if _b_fonder.disabled:
		txt += "\nPas assez de terrain plat pour un camp : choisissez un autre carré%s." % (" ou une carte plus grande" if plat_d_un_tenant(resume.types, 128) >= PLACE_CAMP else "")
	elif resume.terre < 30.0:
		txt += "\nPeu de place pour bâtir : choisissez plutôt un autre carré."
	if ages and resume.eau < 0.5:
		txt += "\nPas d'eau : pas de poisson."
	txt += "\nTaille de la carte :" if ages else "\nTaille de la ville :"
	_p_texte.text = txt


## Le plus grand terrain plat d'un seul tenant au milieu d'un carré, sur une carte de taille cases : nombre
## de points de planete_gen.resume_carre (48 m de l'un à l'autre).
static func plat_d_un_tenant(types: PackedByteArray, taille: int) -> int:
	@warning_ignore("integer_division")
	var o := (128 - taille) / 8
	var vus := {}
	var mieux := 0
	for y in range(o, 32 - o):
		for x in range(o, 32 - o):
			var file := [Vector2i(x, y)]
			var n := 0
			while not file.is_empty():
				var q: Vector2i = file.pop_back()
				if vus.has(q) or mini(q.x, q.y) < o or maxi(q.x, q.y) >= 32 - o or types[q.y * 32 + q.x] != Gen.TERRE:
					continue
				vus[q] = true
				n += 1
				file.append_array([q + Vector2i.RIGHT, q + Vector2i.LEFT, q + Vector2i.UP, q + Vector2i.DOWN])
			mieux = maxi(mieux, n)
	return mieux


func _choisir_taille(n: int) -> void:
	_taille = n
	for i in _p_tailles.size():
		(_p_tailles[i] as Button).button_pressed = [64, 96, 128][i] == n
	if _choix.x >= 0 and _p_ville.is_empty() and resume.has("types"):
		_dire_carre(_choix)


## Résumé d'une ville hors de vue (étape 5) : ce qu'elle était en la quittant, et le temps
## de jeu qu'elle rattrapera en y entrant (un jour par minute d'absence, 30 au plus).
static func texte_ville(v: Dictionary, maintenant: int) -> String:
	if bool(v.get("camp", false)):   # rien n'y bouge pendant l'absence du joueur
		return dire_camp(v)
	var minutes := maxi(0, (maintenant - int(v.get("saved_unix", maintenant))) / 60)
	var jours := mini(minutes, 30)
	var txt := "%s\n" % str(v.get("nom", "Ville"))
	txt += "%s hab. · trésorerie %s € · %s\n" % [_nombre_s(int(v.get("pop", 0))), _nombre_s(int(v.get("argent", 0))), str(v.get("date_jeu", ""))]
	if minutes < 1:
		txt += "Quittée à l'instant."
	else:
		txt += "Quittée il y a %s : elle aura vécu %d jour%s de plus." % [_duree(minutes), jours, "s" if jours > 1 else ""]
	return txt


const PLACE_CAMP := 24      # points plats d'un seul tenant au moins pour installer un camp : 55 000 m² [PI]


## Un camp, un village… hors de vue : tel qu'on l'a laissé.
static func dire_camp(v: Dictionary) -> String:
	return "%s, %s.\nLe temps s'y est arrêté à votre départ." % [str(v.get("nom", "")), Parties.dire_camp(v)]


static func _duree(minutes: int) -> String:
	if minutes < 60:
		return "%d min" % minutes
	if minutes < 60 * 48:
		return "%d h" % (minutes / 60)
	return "%d jours" % (minutes / 1440)


static func _nombre_s(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Étape 6 : routes de la ville et ce qui l'attend (crédits, ménages, coûts de route).
static func texte_liens(f: Dictionary, k: String) -> String:
	var txt := ""
	var vs: Array = Echanges.voisines(f, k)
	if not vs.is_empty():
		var noms := []
		for o in vs:
			noms.append(str(f.villes[o].get("nom", o)))
		txt += "\nReliée à : %s" % ", ".join(noms)
	var v: Dictionary = f.get("villes", {}).get(k, {})
	if int(v.get("commerce_villes", 0)) != 0:
		txt += "\nAchats aux villes reliées : %s €/mois" % _nombre_s(-int(v.commerce_villes))
	var at: Dictionary = f.get("attente", {}).get(k, {}) if typeof(f.get("attente")) == TYPE_DICTIONARY else {}
	var m: Array = []
	if absf(float(at.get("argent", 0.0))) >= 1.0:
		m.append("ventes %s €" % _nombre_s(int(round(float(at.argent)))))
	if int(at.get("menages", 0)) > 0:
		m.append("%d ménage%s" % [int(at.menages), "s" if int(at.menages) > 1 else ""])
	if float(at.get("routes", 0.0)) > 0.0:
		m.append("routes −%s €" % _nombre_s(int(at.routes)))
	if float(at.get("terra", 0.0)) > 0.0:
		m.append("terraformation −%s €" % _nombre_s(int(at.terra)))
	if not m.is_empty():
		txt += "\nÀ son ouverture : " + ", ".join(m)
	return txt


## Étape 6 : « Relier à une autre ville » — le prochain clic choisit la ville d'arrivée.
func commencer_relier() -> void:
	if _choix.x < 0 or _p_ville.is_empty() or (descente and not descente.renoncer()):
		return
	_relier_de = _choix
	_route_vers = Vector3i(-1, -1, -1)
	_b_relier.visible = false
	_b_entrer.visible = false
	_b_route.visible = false
	_b_zone.visible = false
	_b_planete.visible = false
	_p_texte.text = "Nouvelle route depuis %s\nCliquez sur la ville à relier (%d carrés au plus, %s € par carré)." % [
		str(_p_ville.get("nom", "")), int(Echanges.DIST_MAX), _nombre_s(Echanges.COUT_CARRE)]


## Ville d'arrivée cliquée : coût et distance, ou la raison du refus.
func _proposer_route(b: Vector3i) -> void:
	var va: Dictionary = fiche.villes.get(Echanges.cle_v(_relier_de), {})
	var vb: Dictionary = fiche.villes.get(Echanges.cle_v(b), {})
	var refus := Echanges.refus_route(fiche, gen, _relier_de, b, int(va.get("argent", 0)))
	_mat.set_shader_parameter("sel_face", b.x)
	_mat.set_shader_parameter("sel_carre", Vector2(b.y, b.z))
	var txt := "Nouvelle route depuis %s\n" % str(va.get("nom", ""))
	if refus != "":
		_route_vers = Vector3i(-1, -1, -1)
		_b_route.visible = false
		_p_texte.text = txt + refus + "\nCliquez sur une autre ville, ou Annuler."
		return
	_route_vers = b
	var d := Echanges.distance_carres(gen, _relier_de, b)
	_p_texte.text = txt + "Vers %s : %.1f carrés (%s)\nCoût %s €, payé par %s à sa prochaine ouverture (trésorerie %s €)." % [
		str(vb.get("nom", "")), d, _km(d * Echanges.CARRE_M), _nombre_s(Echanges.cout_route(d)), str(va.get("nom", "")), _nombre_s(int(va.get("argent", 0)))]
	_b_route.visible = true


## Construit la route proposée : elle est notée dans la fiche de la planète (écrite aussitôt).
func construire_route() -> bool:
	if _relier_de.x < 0 or _route_vers.x < 0:
		return false
	var va: Dictionary = fiche.villes.get(Echanges.cle_v(_relier_de), {})
	if Echanges.refus_route(fiche, gen, _relier_de, _route_vers, int(va.get("argent", 0))) != "":
		return false
	var copie := fiche.duplicate(true)
	Echanges.ajouter_route(fiche, gen, _relier_de, _route_vers)
	if not Registre.ecrire(fiche):
		fiche = copie
		_p_texte.text = "La route n'a pas pu être enregistrée."
		return false
	var de := _relier_de
	_relier_de = Vector3i(-1, -1, -1)
	_route_vers = Vector3i(-1, -1, -1)
	_marquer_villes()
	choisir(de)
	return true


func annuler() -> void:
	_relier_de = Vector3i(-1, -1, -1)
	_route_vers = Vector3i(-1, -1, -1)
	choisir(Vector3i(-1, -1, -1))


## Liste des villes de la planète (fiche), triée par adresse.
func villes() -> Array:
	var out: Array = []
	var cles: Array = fiche.get("villes", {}).keys()
	cles.sort()
	for k in cles:
		var v: Dictionary = fiche.villes[k]
		if not Registre.ville(fiche, int(v.face), int(v.x), int(v.y)).is_empty():
			out.append(v)
	return out


## Zones terraformées du corps au premier plan.
func _marquer_terra() -> void:
	var z := Terra.centres(fiche, gen)
	_mat.set_shader_parameter("terra_tout", 1.0 if Terra.tout(fiche) else 0.0)
	_mat.set_shader_parameter("nb_terra", z.size())
	_mat.set_shader_parameter("terra_rayon", Terra.rayon_m(gen))
	z.resize(MAX_VILLES)
	_mat.set_shader_parameter("terra_zones", z)


## Boutons et texte de la terraformation pour le carré choisi.
func _proposer_terra(ad: Vector3i) -> void:
	var inh: bool = not gen.habitable() and not Parties.par_les_ages()
	_b_zone.visible = inh
	_b_planete.visible = inh
	if not inh:
		return
	var fait := Terra.terraformee(fiche, gen, gen.centre_carre(ad.x, ad.y, ad.z))
	var rz := Terra.refus(fiche, gen, ad, false)
	var rp := Terra.refus(fiche, gen, ad, true)
	_b_zone.text = "Terraformer cette zone (%s €)" % _nombre_s(Terra.cout(gen, false))
	_b_planete.text = "Terraformer tout l'astre (%s €)" % _nombre_s(Terra.cout(gen, true))
	_b_zone.disabled = rz != ""
	_b_planete.disabled = rp != ""
	_p_texte.text = ("Zone terraformée.\n" if fait else "Zone non terraformée : sol nu.\n") + _p_texte.text
	if not fait and rz != "":
		_p_texte.text += "\nTerraformer : " + rz


## Terraforme la zone choisie, ou le corps entier. Renvoie true si c'est fait et enregistré.
func terraformer(planete: bool) -> bool:
	if _choix.x < 0 or Terra.refus(fiche, gen, _choix, planete) != "" or (descente and not descente.renoncer()):
		return false
	var avant := fiche.duplicate(true)
	Terra.appliquer(fiche, gen, _choix, planete)
	if not Registre.ecrire(fiche):
		fiche = avant
		_p_texte.text = "La terraformation n'a pas pu être enregistrée."
		return false
	_marquer_terra()
	_verdir_loin((_noeuds[_foc] as Node3D).get_child(0) as MeshInstance3D, sys.corps[_foc])
	choisir(_choix)
	return true


## Villes marquées sur le sol (teinte orangée de leur carré).
func _marquer_villes() -> void:
	var arr := PackedVector3Array()
	var lum := PackedVector4Array()   # direction du centre et force des lumières
	_centres = []
	for v in villes():
		_centres.append([Vector3i(int(v.face), int(v.x), int(v.y)), gen.centre_carre(int(v.face), int(v.x), int(v.y))])
		if arr.size() < MAX_VILLES:
			arr.append(Vector3(int(v.face), int(v.x), int(v.y)))
			var cv: Vector3 = gen.centre_carre(int(v.face), int(v.x), int(v.y)).normalized()
			lum.append(Vector4(cv.x, cv.y, cv.z, 0.0 if v.get("camp", false) else force_lumiere(int(v.get("pop", 0)))))   # un feu de camp ne se voit pas de l'espace
	lum.resize(MAX_VILLES)
	_mat.set_shader_parameter("villes_lum", lum)
	var n := arr.size()
	_nb_villes = n
	arr.resize(MAX_VILLES)
	_mat.set_shader_parameter("villes", arr)
	_mat.set_shader_parameter("nb_villes", n)
	# Étape 6 : routes entre villes (arcs de grand cercle entre les centres des carrés).
	var ra := PackedVector3Array()
	var rb := PackedVector3Array()
	for r in Echanges.routes(fiche):
		if typeof(r) != TYPE_DICTIONARY or ra.size() >= MAX_ROUTES:
			continue
		var a := Echanges.adr(str(r.get("a", "")))
		var b := Echanges.adr(str(r.get("b", "")))
		if a.x < 0 or b.x < 0:
			continue
		ra.append(gen.centre_carre(a.x, a.y, a.z))
		rb.append(gen.centre_carre(b.x, b.y, b.z))
	_nb_routes = ra.size()
	ra.resize(MAX_ROUTES)
	rb.resize(MAX_ROUTES)
	_mat.set_shader_parameter("routes_a", ra)
	_mat.set_shader_parameter("routes_b", rb)
	_mat.set_shader_parameter("nb_routes", _nb_routes)


# --- Descente sans écran de chargement (descente.gd) ---------------------------------------

const AUCUN := Vector3i(-1, -1, -1)
var descente: Node          # ville qui se prépare derrière la planète (descente.gd), ou null
var _b_renoncer: Button
var _masques: Array = []    # textes et panneaux cachés pendant la descente
var _guet := AUCUN          # ville déjà proposée par _guetter_ville
var _centres: Array = []    # [carré, direction du centre] de chaque ville


## La ville prend la place de la planète : la caméra ne bouge plus pendant ces quelques images.
func _au_relais() -> bool:
	return descente != null and descente.etat == Descente.ENTREE


## Prépare la ville du carré demandé derrière la planète. choisie : par un bouton ; sinon, le
## joueur s'approche d'elle. La caméra ne bouge pas : c'est le joueur qui zoome.
func _descendre(dem: Dictionary, nom: String, choisie: bool) -> void:
	if descente:   # une seule à la fois
		_enchainer(dem, nom)
		return
	if _b_renoncer == null:
		_b_renoncer = Button.new()
		_b_renoncer.add_theme_font_size_override("font_size", 22)
		_b_renoncer.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_b_renoncer.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_b_renoncer.offset_top = 24
		_b_renoncer.focus_mode = Control.FOCUS_NONE
		_b_renoncer.pressed.connect(_renoncer)
		_hud.add_child(_b_renoncer)
	_tirer = 0.0
	_b_renoncer.visible = false
	descente = Descente.lancer(self, dem, nom, choisie)
	if descente.engagee:
		_panneau.visible = false
		masquer()


var _ensuite: Array = []    # [demande, nom] : ce que le joueur a demandé pendant qu'une autre préparation s'arrête


## Le joueur choisit une ville alors qu'une autre se prépare en silence, ou finit de s'arrêter :
## la sienne suit. Si c'est la même, elle devient son choix.
func _enchainer(dem: Dictionary, nom: String) -> void:
	if descente.choisie and descente.etat != Descente.RENONCE:
		return
	if descente.etat < Descente.ENTREE and str(dem.action) == "entrer" and descente.carre == _choix:
		descente.choisie = true
		descente._depart = _recul_but
		descente.engagee = true
		_panneau.visible = false
		masquer()
	elif descente.renoncer():
		_ensuite = [dem, nom]
		if is_instance_valid(descente.jeu):
			descente.jeu.presse = true   # le joueur attend
		_b_renoncer.text = "%s se prépare…  ·  Renoncer" % nom
		_b_renoncer.visible = true


## La préparation précédente est arrêtée, la planète est libre (descente.gd).
func apres_descente() -> void:
	descente = null
	if not _ensuite.is_empty():
		var e := _ensuite
		_ensuite = []
		_descendre(e[0], e[1], true)


func _renoncer() -> void:
	_ensuite = []
	_b_renoncer.visible = false
	if descente:
		descente.renoncer()


## La ville préparée en silence est maintenant celle vers laquelle le joueur va, ou plus du tout.
func engager_descente() -> void:
	var c := _ville_visee()
	if c == AUCUN:
		return
	if c != descente.carre:
		descente.renoncer()
		return
	choisir(c)
	descente.engagee = true
	_panneau.visible = false
	masquer()


## Le joueur remonte : l'écran de la planète revient, la ville reste prête un moment.
func degager_descente() -> void:
	descente.engagee = false
	_tirer = 0.0
	demasquer()
	_panneau.visible = _choix.x >= 0


# --- Raccord avec la vue de la ville (étape 2, raccord.gd) ---------------------------------

var raccord := 0.0          # 0 : planète ; 1 : même forme, mêmes couleurs, même lumière que la ville
var _rac := {}              # {f, x, y, dir, alt, carte, soleil, env, ...}
var _rac_base := Basis.IDENTITY   # axes de la ville (x, haut, z) dans le repère de la planète
var _suivie: Camera3D       # caméra de la ville, suivie pendant le fondu


## Prépare le raccord vers la ville prête (jeu), sur le carré (f, x, y).
func preparer_raccord(jeu: Node, f: int, x: int, y: int) -> void:
	if jeu.vue_de_haut.is_empty():
		return
	var d: Vector3 = gen.centre_carre(f, x, y)
	var ax: Vector3 = gen.dir_metres(f, x, y, 60.0, 0.0, true) - gen.dir_metres(f, x, y, -60.0, 0.0, true)
	var az: Vector3 = gen.dir_metres(f, x, y, 0.0, 60.0, true) - gen.dir_metres(f, x, y, 0.0, -60.0, true)
	ax = (ax - d * ax.dot(d)).normalized()
	az = (az - d * az.dot(d)).normalized()
	ax = (ax + d.cross(az)).normalized()   # près des coins d'une face, le carré est de biais : au mieux
	_rac_base = Basis(ax, d, ax.cross(d))
	var avant := _rac if raccord > 0.0 else {}   # même ville : la lumière glisse de l'ancienne à la nouvelle
	avant.erase("avant")
	_rac = {"dir": d, "alt": _sol(d) - float(jeu.vue_de_haut.sol), "jeu": jeu, "carre": Vector3i(f, x, y), "haut": float(jeu.haut_relais()),
		"relief": jeu.vue_de_haut.relief, "sol": float(jeu.vue_de_haut.sol), "avant": avant, "t": 0.0 if avant.size() > 0 else 1.0}
	_mat.set_shader_parameter("rac_face", f)
	_mat.set_shader_parameter("rac_carre", Vector2(x + 0.5, y + 0.5))
	_mat.set_shader_parameter("rac_x", _rac_base.x)
	_mat.set_shader_parameter("rac_y", _rac_base.y)
	_mat.set_shader_parameter("rac_z", _rac_base.z)
	_mat.set_shader_parameter("rac_hauteur", jeu.vue_de_haut.hauteur)
	_mat.set_shader_parameter("rac_couleur", jeu.vue_de_haut.couleur)
	_mat.set_shader_parameter("rac_demi", Raccord.demi())
	_relever_lumiere()


## Lumière, ciel et brume de la ville du raccord, à cet instant.
func _relever_lumiere() -> void:
	var j: Node = _rac.jeu
	_rac.lumiere = -(j._sun as DirectionalLight3D).global_basis.z
	_rac.energie = j._sun.light_energy
	_rac.teinte = j._sun.light_color
	_rac.nuit = float(j._night)
	_rac.vide = float(j._ciel.get("vide", 0.0))
	_rac.brume = float(j._env.fog_density) / float(j.brume_k())
	_rac.brume_c = j._env.fog_light_color
	_rac.ciel = j._ciel.get("zenith", Color(0.16, 0.35, 0.72))
	_rac.horizon = j._ciel.get("horizon", Color(0.62, 0.74, 0.87))
	_rac.amb_c = j._env.ambient_light_color
	_rac.amb_e = float(j._env.ambient_light_energy)
	_rac.part_ciel = float(j._env.ambient_light_sky_contribution)


## La planète porte encore l'aspect d'une autre ville que celle du carré c ?
func aspect_autre(c: Vector3i) -> bool:
	return raccord > 0.0 and not _rac.is_empty() and _rac.carre != c


## L'aspect de la ville s'efface, quelle que soit la hauteur.
func effacer_aspect() -> void:
	if not _rac.is_empty():
		_rac.fini = true


## Aspect de la ville selon la hauteur de la caméra, donc selon le zoom du joueur, et selon la
## distance à la ville. La durée ne compte que si la ville est prête après l'arrivée du joueur.
func _maj_raccord(dt: float) -> void:
	if _suivie != null or _rac.is_empty():
		return
	var but := 0.0
	if not _rac.has("fini") and _vise < 0:
		var p := plan_ville(_dir)
		but = Raccord.part(_recul, _rac.haut) * (1.0 - smoothstep(800.0, 1500.0, maxf(absf(p.x), absf(p.y))))
	raccord = move_toward(raccord, but, dt / Descente.T_RACCORD)
	if raccord <= 0.0 and _rac.has("fini"):
		_rac = {}


## Position (m) de la direction d dans le repère de la ville du raccord.
func plan_ville(d: Vector3) -> Vector2:
	var c: Vector3i = _rac.carre
	if d.dot(_rac.dir) < 0.5:
		return Vector2(1.0e6, 1.0e6)
	var n := float(gen.carres_par_face())
	var q := d / d.dot(Gen.N[c.x])
	var s := (atan(q.dot(Gen.U[c.x])) * 4.0 / PI + 1.0) * 0.5
	var t := (atan(q.dot(Gen.V[c.x])) * 4.0 / PI + 1.0) * 0.5
	return Vector2(s * n - c.y - 0.5, -(t * n - c.z - 0.5)) * Gen.CARRE_M


## Hauteur du sol de la ville au point p (image de raccord.gd, interpolée).
func sol_ville(p: Vector2) -> float:
	var im: Image = _rac.relief
	var u := clampf((p.x + Raccord.demi()) / Raccord.PAS - 0.5, 0.0, Raccord.COTE - 1.001)
	var v := clampf((p.y + Raccord.demi()) / Raccord.PAS - 0.5, 0.0, Raccord.COTE - 1.001)
	var i := int(u)
	var j := int(v)
	return maxf(lerpf(lerpf(im.get_pixel(i, j).r, im.get_pixel(i + 1, j).r, u - i), lerpf(im.get_pixel(i, j + 1).r, im.get_pixel(i + 1, j + 1).r, u - i), v - j), 0.0)


## La ville est plate, la planète est ronde : près d'une ville, la caméra passe d'un repère à
## l'autre avec le raccord ; à 1, c'est exactement celle de la ville. [décalage, haut, point visé]
func _vue_a_plat(cible: Array, vue: Array, k: float) -> Array:
	var w := smoothstep(0.0, 1.0, raccord)
	var p := plan_ville(_dir)
	if maxf(absf(p.x), absf(p.y)) > 50000.0:   # la vue a sauté loin de la ville : son aspect s'arrête net
		raccord = 0.0
		return [vue[0], vue[1], cible]
	_rac.sol = lerpf(float(_rac.sol), sol_ville(p), k)
	var o := _rac_abs()
	var d: Vector3 = _rac_base.x * p.x + _rac_base.y * float(_rac.sol) + _rac_base.z * p.y
	var e := Raccord.inclinaison(_recul, gen.rayon)
	var cap := cap_ville()
	var off: Vector3 = _rac_base.y * sin(e) + (_rac_base.x * sin(cap) + _rac_base.z * cos(cap)) * cos(e)
	return [(vue[0] as Vector3).normalized().slerp(off, w) * _recul, (vue[1] as Vector3).slerp(_rac_base.y, w).normalized(),
		[lerpf(cible[0], float(o[0]) + d.x, w), lerpf(cible[1], float(o[1]) + d.y, w), lerpf(cible[2], float(o[2]) + d.z, w)]]


## Cap de la caméra de la ville qui regarde dans la même direction.
func cap_ville() -> float:
	var avant: Vector3 = _repere()[1]
	return atan2(-avant.dot(_rac_base.x), -avant.dot(_rac_base.z))


## Origine de la ville (centre de la carte, hauteur 0) en 64 bits, dans le repère du corps.
func _rac_abs() -> Array:
	var r: float = gen.rayon + float(_rac.alt)
	var d: Vector3 = _rac.dir
	return [float(d.x) * r, float(d.y) * r, float(d.z) * r]


## Lumière, brume et rendu glissent vers ceux de la ville. ve : direction de la lumière du
## Soleil. Renvoie la direction du Soleil vu du sol.
func _raccorder(ve: Vector3) -> Vector3:
	_mat.set_shader_parameter("raccord", raccord)
	if raccord <= 0.0:
		if _rac_actif:
			_rac_actif = false
			_soleil.light_energy = 1.3
			_soleil.light_color = Color.WHITE
			_env.ambient_light_color = Color(0.35, 0.4, 0.5)
			_env.fog_light_color = Color(0.55, 0.68, 0.85)
			_env.fog_light_energy = 1.0
			_env.fog_sun_scatter = 0.0
			_env.tonemap_exposure = 1.0
			_env.adjustment_enabled = false
		return -ve
	_rac_actif = true
	var o := _rac_abs()
	_mat.set_shader_parameter("rac_pos", Vector3(float(o[0]) - float(_cam_abs[0]), float(o[1]) - float(_cam_abs[1]), float(o[2]) - float(_cam_abs[2])))
	if is_instance_valid(_rac.get("jeu")) and _rac.jeu.is_inside_tree():   # sinon : les dernières valeurs suffisent
		_relever_lumiere()
	if float(_rac.t) < 1.0:   # la ville a changé d'heure depuis la dernière visite
		_rac.t = minf(float(_rac.t) + get_process_delta_time(), 1.0)
		for cle in ["lumiere", "energie", "teinte", "nuit", "vide", "brume", "brume_c", "ciel", "horizon", "amb_c", "amb_e", "part_ciel"]:
			if _rac.avant.has(cle):
				_rac[cle] = lerp(_rac.avant[cle], _rac[cle], float(_rac.t))
	var r := raccord
	var but := _rac_base * (_rac.lumiere as Vector3)
	if ve.dot(but) < -0.98:   # presque opposées : passer par le côté
		ve = (ve + _rac_base.x * 0.3).normalized()
	ve = ve.slerp(but, r).normalized()
	_soleil.look_at_from_position(Vector3.ZERO, ve, Vector3.UP if absf(ve.y) < 0.99 else Vector3.RIGHT)
	_soleil.light_energy = lerpf(1.3, _rac.energie, r)
	_soleil.light_color = Color.WHITE.lerp(_rac.teinte, r)
	var noir: float = float(_rac.nuit) * float(_rac.nuit)   # le ciel garde sa clarté au crépuscule
	# Lumière du ciel de la ville : moyenne du zénith et de l'horizon (nuit : city_data.gd, SKY_SHADER).
	var ciel: Color = (_rac.ciel as Color).lerp(_rac.horizon, 0.5).lerp(Color(0.015, 0.025, 0.05), noir)
	# Aube et couchant (lumière orangée), pluie (brume dense) : la brume prend leur couleur.
	var dore: float = clampf((0.9 - (_rac.teinte as Color).b) / 0.66, 0.0, 1.0) * (1.0 - float(_rac.nuit))
	var pluie := clampf(float(_rac.brume) / 0.00045 - 1.0, 0.0, 1.0)
	var loin: Color = (_rac.horizon as Color).lerp(_rac.brume_c, maxf(dore * 0.5, pluie)).lerp(Color(0.025, 0.04, 0.075), noir)
	_rac.amb = (_rac.amb_c as Color).lerp(ciel, _rac.part_ciel)
	_env.ambient_light_color = Color(0.35, 0.4, 0.5).lerp(_rac.amb, r)
	_env.fog_density = lerpf(_env.fog_density, float(_rac.brume) * _brume(_rac.jeu._dist_cam if _suivie else _recul), r)
	_env.fog_enabled = _env.fog_density > 0.0000001
	_env.fog_light_color = Color(0.55, 0.68, 0.85).lerp((_rac.brume_c as Color).lerp(loin, 0.75), r)
	_env.fog_light_energy = lerpf(1.0, lerpf(rac_reglage.brume, 0.75, dore), r)
	_env.fog_sun_scatter = 0.25 * r
	_env.tonemap_exposure = lerpf(1.0, rac_reglage.expo, r)
	_env.adjustment_enabled = true
	_env.adjustment_contrast = lerpf(1.0, rac_reglage.contraste, r)
	_env.adjustment_saturation = lerpf(1.0, rac_reglage.saturation, r)
	return -ve


var _rac_actif := false
# Écart restant entre les deux rendus (la ville utilise un autre étalonnage), réglé sur captures [PI].
func _brume(d: float) -> float:
	return Raccord.brume(d) * (float(_rac.jeu.brume_vitrine(d)) if is_instance_valid(_rac.get("jeu")) else 1.0)


static var rac_reglage := {"brume": 0.5, "expo": 0.8, "contraste": 1.0, "saturation": 1.0}


## Pendant une descente ou une remontée, seule la planète reste à l'écran.
func masquer() -> void:
	for c in _panneau.get_parent().get_children():
		if c is Control and c.visible and c != _b_renoncer and c != _b_menu:
			c.visible = false
			_masques.append(c)


func demasquer() -> void:
	for c in _masques:
		c.visible = true
	_masques = []


# --- Remontée depuis une ville (étape 3, remontee.gd) --------------------------------------

## Cap de la planète pour regarder dans la même direction que la ville (inverse de cap_ville).
func cap_planete(yaw: float) -> float:
	var avant := -(_rac_base.x * sin(yaw) + _rac_base.z * cos(yaw))
	var cap0 := _cap
	_cap = 0.0
	var rp := _repere()   # à cap nul : avant = nord, droite = est
	_cap = cap0
	return atan2(avant.dot(rp[2]), avant.dot(rp[1]))


var ville_gardee: Node3D   # dernière ville quittée, hors de la scène, telle que son fichier la décrit


## Rend la mémoire de la ville gardée.
func lacher_ville() -> void:
	if is_instance_valid(ville_gardee):
		ville_gardee.queue_free()
	ville_gardee = null


## La planète quitte la scène pendant la visite d'une ville : elle ne guette plus rien.
func attendre_en_memoire() -> void:
	set_process(false)   # rendu quand elle est à sa place (remontee.gd, _placer)
	get_parent().remove_child(self)
	_suivie = null
	descente = null
	set_meta("partie", Parties.id_courant())


## Elle revient comme si elle venait de s'ouvrir : heure réelle, aspect d'aucune ville.
func revenir() -> void:
	raccord = 0.0
	_rac = {}
	_tirer = 0.0
	_glisse = false
	maintenant()


## Cette planète, gardée en mémoire, est celle de la demande (corps, système, partie) ?
func meme_planete(dem: Dictionary) -> bool:
	var sg: Array = dem.get("systeme", []) if typeof(dem.get("systeme")) == TYPE_ARRAY else []
	return sys != null and gen != null and sg.size() == 2 and gen.graine == int(dem.graine) and gen.niveau == int(dem.niveau) \
		and sys.graine == int(sg[0]) and int(sys.corps[sys.maison].niveau) == int(sg[1]) \
		and str(get_meta("partie", "")) == Parties.id_courant()


## La partie est rendue : la caméra reste où le joueur l'a mise ; la planète reprend sa forme
## à mesure qu'il s'éloigne (_maj_raccord).
func quitter_ville(c: Vector3i) -> void:
	Kit.prendre(Kit.AGE_VILLE)
	Musique.jouer_age(get_tree().root, Kit.AGE_VILLE)
	fiche = Registre.lire(gen.graine, gen.niveau)   # la ville a pu être enregistrée depuis l'ouverture
	fiche["systeme"] = [sys.graine, int(sys.corps[sys.maison].niveau)]
	fiche["genre"] = gen.genre
	_marquer_villes()
	demasquer()
	choisir(c)
	_guet = c   # ne pas la préparer à nouveau, sauf si le joueur zoome vers elle


## La préparation s'arrête : la caméra ne bouge pas, les textes reviennent.
func fin_descente() -> void:
	_b_renoncer.visible = false
	demasquer()
	_guet = descente.carre
	_tirer = 0.0
	effacer_aspect()
	_panneau.visible = _choix.x >= 0


## Ville au milieu de l'écran à cette hauteur, ou AUCUN.
func _ville_visee() -> Vector3i:
	var mieux: float = maxf(1000.0, _recul_but * 0.15) / float(gen.rayon)
	var out := AUCUN
	for v in _centres:
		var a: float = _dir.angle_to(v[1])
		if a < mieux:
			mieux = a
			out = v[0]
	return out


## Le joueur zoome vers une ville : elle se prépare en silence avant qu'il l'atteigne.
func _guetter_ville() -> void:
	if descente:
		return
	if _choix.x >= 0 and _tr.is_empty():
		Descente.precharger(Descente.scene({"camp": Parties.par_les_ages()}))
	if _recul_but > Descente.seuil(gen.rayon):
		_guet = AUCUN
		return
	var loin := _recul_but > Descente.SEUIL
	if loin and (not _approche or (_choix.x >= 0 and _p_ville.is_empty())):
		return   # il ne zoome pas, ou il a choisi un terrain où fonder
	if _s2 > 0.5 or _vise >= 0 or not _tr.is_empty() or _relier_de.x >= 0 or _centres.is_empty() or _glisse:
		return
	var c := _ville_visee()
	if c == _guet:
		return
	_guet = c
	if c != AUCUN:
		if not loin:
			choisir(c)
		_entrer_dans(c, Registre.ville(fiche, c.x, c.y, c.z), false)


## Entre dans la ville du carré choisi (étape 5).
func entrer() -> void:
	if _choix.x >= 0 and not _p_ville.is_empty():
		_entrer_dans(_choix, _p_ville, true)


func _entrer_dans(c: Vector3i, v: Dictionary, choisie: bool) -> void:
	_descendre({"action": "entrer", "graine": gen.graine, "niveau": gen.niveau, "face": c.x, "x": c.y, "y": c.z,
		"taille": int(v.get("taille", 128)), "systeme": fiche.systeme, "genre": gen.genre, "camp": bool(v.get("camp", false))}, str(v.get("nom", "la ville")), choisie)


## Tab : vue sur la ville suivante.
func ville_suivante() -> void:
	var vs := villes()
	if vs.is_empty():
		return
	_ville_k = (_ville_k + 1) % vs.size()
	var v: Dictionary = vs[_ville_k]
	viser(gen.centre_carre(int(v.face), int(v.x), int(v.y)), 25000.0, _cap)
	choisir(Vector3i(int(v.face), int(v.x), int(v.y)))


## Nom proposé pour une ville à fonder : toujours le même pour un carré donné.
func nom_propose(c: Vector3i) -> String:
	const A := ["Bel", "Clair", "Mont", "Val", "Haute", "Port", "Fon", "Roche", "Beau", "Saint-", "Ville", "Aigue"]
	const B := ["fort", "mont", "lieu", "rive", "bourg", "champ", "val", "pré", "fontaine", "tour", "maure", "garde"]
	var h := absi(hash([gen.graine, c.x, c.y, c.z]))
	var b: String = B[(h / 12) % B.size()]
	var a: String = A[h % A.size()]
	if a.to_lower() == b:
		b = "neuve"
	return a + (b.capitalize() if a.ends_with("-") else b)


## Ouvre une ville sur le carré choisi (étape 4), ou le camp de l'Âge I d'une partie qui commence par lui.
func fonder() -> void:
	if _choix.x < 0 or not _p_ville.is_empty() or _b_fonder.disabled:
		return
	var ages := Parties.par_les_ages()
	_descendre({"action": "fonder", "graine": gen.graine, "niveau": gen.niveau, "face": _choix.x, "x": _choix.y, "y": _choix.z,
		"taille": _taille, "nom": _p_nom.text.strip_edges() if _p_nom.text.strip_edges() != "" else nom_propose(_choix), "systeme": fiche.systeme, "genre": gen.genre, "sol": gen.version, "endroit": true, "camp": ages}, "Votre camp" if ages else "Votre nouvelle ville", true)


## Place la caméra (tests et captures) : direction visée et recul en mètres.
func viser(d: Vector3, recul: float, cap := 0.0) -> void:
	_guet = AUCUN
	_approche = false
	raccord = 0.0   # la vue saute ailleurs
	_vise = -1
	_tr = {}
	_dir = d.normalized()
	_recul = recul
	_recul_but = recul
	_cap = cap


const GEO := """
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D masques : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 soleil = vec3(1.0, 0.0, 0.0);
uniform sampler2D relief : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float a_relief = 0.0;
uniform vec4 lisere : source_color = vec4(0.32, 0.6, 1.0, 1.0);
uniform float force_lisere = 0.0;
uniform float crepuscule = 1.0;
uniform float a_nuages = 0.0;
uniform float derive = 0.0;

// Normale du vrai relief (pentes vers l'est et le nord) autour de la verticale p.
vec3 pente(vec3 p, vec2 g) {
	if (a_relief < 0.5) {
		return p;
	}
	vec2 r = texture(relief, g).rg * 2.0 - 1.0;
	vec3 est = normalize(vec3(p.z, 0.0, -p.x) + vec3(1e-6, 0.0, 0.0));
	return normalize(est * r.x + cross(p, est) * r.y + p * sqrt(max(1.0 - dot(r, r), 0.05)));
}

// Longitude et latitude → image. Deux écritures de u, la plus régulière évite le trait à 180°.
vec2 geo(vec3 p) {
	float u = atan(p.x, p.z) / 6.2831853 + 0.5;
	float u2 = fract(u + 0.5) - 0.5;
	u = fwidth(u) <= fwidth(u2) + 1e-5 ? u : u2;
	return vec2(u, 0.5 - asin(clamp(p.y, -1.0, 1.0)) / 3.14159265);
}

// Nuages : glissement général, alizés vers l'ouest et vents d'ouest plus haut, ondulations.
// Deux copies décalées d'une demi-période se relaient pour que l'étirement ne s'accumule pas.
uniform vec2 vent = vec2(0.0);
float nuages(vec2 g) {
	float lat = (0.5 - g.y) * 3.14159265;
	float w = -0.030 * cos(lat * 4.0);   // tours par période
	float lon = g.x * 6.2831853;
	vec2 onde = vec2(sin(lon * 5.0 + g.y * 23.0 + vent.y), sin(lon * 7.0 - g.y * 17.0 - vent.y * 2.0)) * vec2(0.0022, 0.0030);
	vec2 q = g + vec2(derive, 0.0) + onde * cos(lat);
	float a = vent.x;
	float b = fract(vent.x + 0.5);
	float na = texture(masques, q - vec2(w * (a - 0.5), 0.0)).g;
	float nb = texture(masques, q - vec2(w * (b - 0.5), 0.0)).g;
	return mix(nb, na, smoothstep(0.15, 0.85, 1.0 - abs(2.0 * a - 1.0)));
}

// Terraformation : zones (disques) ou corps entier ; prairies et forêts à la place du sol nu.
uniform float terra_tout = 0.0;
float vh(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float vn3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(vh(i), vh(i + vec3(1.0, 0.0, 0.0)), f.x), mix(vh(i + vec3(0.0, 1.0, 0.0)), vh(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(vh(i + vec3(0.0, 0.0, 1.0)), vh(i + vec3(1.0, 0.0, 1.0)), f.x), mix(vh(i + vec3(0.0, 1.0, 1.0)), vh(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
vec3 verdir(vec3 c, vec3 p) {
	float n = vn3(p * 0.21 + 40.0) * 0.45 + vn3(p * 0.7 + 90.0) * 0.3 + vn3(p * 2.3 + 20.0) * 0.17 + vn3(p * 7.0) * 0.08;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	return mix(vec3(0.016, 0.050, 0.012), vec3(0.075, 0.130, 0.030), smoothstep(0.35, 0.65, n)) * (0.45 + 2.2 * clamp(l, 0.0, 0.6));
}

// Lumière du jour : blanche, orangée au ras du terminateur.
vec3 lumiere(float s) {
	return mix(vec3(1.0), mix(vec3(1.0, 0.42, 0.18), vec3(1.0), smoothstep(0.0, 0.28, s)), crepuscule);
}
"""

const SOL_SHADER := """
shader_type spatial;
render_mode cull_back;
""" + GEO + """
uniform vec4 villes_lum[64];
uniform vec3 terra_zones[64];
uniform int nb_terra = 0;
uniform float terra_rayon = 3840.0;
uniform float carte = 0.0;   // 1 : le sol garde les couleurs de la vraie carte jusqu'en bas
uniform float haut = 0.0;    // 0 : près du sol ; 1 : vu de l'espace
uniform float monde = 0.0;   // lumières du monde réel
uniform float terre = 0.0;   // 0 : couleurs du jeu ; 1 : vraie carte, vue de l'espace
uniform vec3 centre;
uniform float echelle = 1.0;
instance uniform int face_id = 0;
uniform float carres = 64.0;
uniform float cases = 128.0;
uniform int sel_face = -1;
uniform vec2 sel_carre = vec2(-1.0);
uniform int sur_face = -1;
uniform vec2 sur_carre = vec2(-1.0);
uniform vec3 villes[64];
uniform int nb_villes = 0;
uniform vec3 routes_a[32];
uniform vec3 routes_b[32];
uniform int nb_routes = 0;
uniform float rayon = 100000.0;
uniform vec3 face_n[6];
uniform vec3 face_u[6];
uniform vec3 face_v[6];
varying float eau;
// Raccord avec la ville (raccord.gd) : hauteur et couleur du sol de la ville, vues de haut.
uniform float raccord = 0.0;
uniform float marques = 1.0;   // 0 : ni grille, ni repères (écran d'accueil)
uniform int rac_face = -1;
uniform vec2 rac_carre;
uniform vec3 rac_pos;
uniform vec3 rac_x;
uniform vec3 rac_y;
uniform vec3 rac_z;
uniform float rac_demi = 1920.0;
uniform sampler2D rac_hauteur : filter_linear, repeat_disable;
uniform sampler2D rac_couleur : source_color, filter_linear, repeat_disable;

// Position dans la ville (m), et poids du raccord à cet endroit.
vec2 rac_plan(vec2 uv) {
	vec2 q = uv - rac_carre;
	return vec2(q.x, -q.y) * 1536.0;
}
float rac_poids(vec2 p, int f) {
	return f == rac_face ? raccord * (1.0 - smoothstep(rac_demi * 0.9, rac_demi * 2.2, max(abs(p.x), abs(p.y)))) : 0.0;
}

void vertex() {
	eau = 1.0 - COLOR.a;
	vec2 rp = rac_plan(UV);
	float rw = rac_poids(rp, face_id);
	if (rw > 0.0) {   // sol plat autour de la ville, à la hauteur du terrain de la ville
		float h = textureLod(rac_hauteur, rp / (2.0 * rac_demi) + 0.5, 0.0).r;
		vec3 but = rac_pos + rac_x * rp.x + rac_z * rp.y + rac_y * h;
		VERTEX = mix(VERTEX, (inverse(MODEL_MATRIX) * vec4(but, 1.0)).xyz, rw);
	}
	if (terre > 0.0) {   // le relief inventé s'efface sous la vraie carte
		vec3 d = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centre;
		float ld = length(d);
		VERTEX += d / ld * (rayon * echelle - ld) * terre / echelle;
	}
}

// Trait d'environ « px » pixels sur les lignes entières de g, effacé quand elles se serrent.
float trait(vec2 g, float px, float f0, float f1) {
	vec2 fw = max(fwidth(g), vec2(1e-7));
	vec2 d = abs(fract(g - 0.5) - 0.5) / fw;
	float l = 1.0 - clamp(min(d.x, d.y) - px * 0.5, 0.0, 1.0);
	return l * (1.0 - smoothstep(f0, f1, max(fw.x, fw.y)));
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float eau2 = eau;
	vec3 lum = vec3(0.0);
	vec2 abt = tan((2.0 * UV / carres - 1.0) * 0.78539816);
	vec3 pt = normalize(face_n[face_id] + face_u[face_id] * abt.x + face_v[face_id] * abt.y);
	float s = dot(pt, soleil);
	float nuit = smoothstep(0.08, -0.12, s);
	float px = max(length(fwidth(pt)) * rayon, 1e-3);   // taille d'un pixel au sol, m
	if (nuit > 0.0) {
		// Villes fondées : halo selon la population, points de lumière de près.
		vec2 cell = floor(UV * 64.0);
		float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float pres = 1.0 - smoothstep(12.0, 60.0, px);
		for (int i = 0; i < nb_villes; i++) {
			float k = villes_lum[i].w;
			float r = max(350.0 + 500.0 * k, px * (0.8 + 1.6 * k));
			float dm = distance(pt, villes_lum[i].xyz) * rayon;
			float g = exp(-dm * dm / (r * r)) * k;
			vec2 fc = fract(UV * 64.0) - 0.5;
			float point = step(1.0 - 0.75 * k, h) * smoothstep(0.35, 0.1, length(fc)) * 1.6;
			lum += mix(vec3(1.0, 0.55, 0.2), vec3(1.0, 0.86, 0.6), g) * g * mix(1.0, 0.12 + point, pres) * 3.5 * nuit;
		}
	}
	if (carte > 0.0 && terre < 1.0) {
		// Près du sol : la vraie carte, avec un grain de plus en plus fin quand on descend.
		vec2 g0 = geo(pt);
		vec3 q = pt * rayon;
		float gr = (vn3(q / 900.0) - 0.5) * (1.0 - smoothstep(150.0, 500.0, px)) + (vn3(q / 140.0) - 0.5) * (1.0 - smoothstep(25.0, 80.0, px))
			+ (vn3(q / 22.0) - 0.5) * (1.0 - smoothstep(4.0, 12.0, px));
		c = mix(c, texture(photo, g0).rgb * 0.95 * (1.0 + 0.22 * gr), carte * (1.0 - eau) * (1.0 - texture(masques, g0).b));
	}
	float tz = terra_tout;
	for (int i = 0; i < nb_terra; i++) {
		tz = max(tz, 1.0 - smoothstep(0.82, 1.05, distance(pt, terra_zones[i]) * rayon / terra_rayon + (vn3(pt * rayon / 1300.0) + vn3(pt * rayon / 350.0) * 0.5 - 0.75) * 0.35));
	}
	tz *= 1.0 - eau;
	if (tz > 0.0) {
		c = mix(c, verdir(c, pt * rayon / 6000.0), tz);
	}
	if (terre > 0.0) {
		vec2 g = geo(pt);
		vec3 m = texture(masques, g).rgb;
		// Ombre des nuages, décalée à l'opposé du Soleil.
		float ombre = nuages(g + vec2(0.0015, 0.0)) * step(0.5, a_nuages);
		vec3 ph = texture(photo, g).rgb;
		vec3 fond = ph * mix(vec3(0.011, 0.011, 0.017), vec3(0.001), m.b) + vec3(0.0003, 0.0004, 0.0012);   // clair de lune
		ph = mix(ph * 0.95, vec3(0.003, 0.016, 0.058) + ph * 0.07, m.b);   // océan uni : le fond marin de la photo passerait pour des terres
		ph = mix(ph, verdir(ph, pt * rayon / 6000.0), tz);
		ph *= lumiere(s) * (1.0 - 0.55 * ombre) * smoothstep(-0.12, 0.05, s);   // pas de pente éclairée côté nuit
		c = mix(c, ph, terre);
		eau2 = mix(eau, m.b * (1.0 - ombre), terre);
		NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(pente(pt, g), 0.0)).xyz), terre));
		float bord = pow(1.0 - clamp(dot(normalize((VIEW_MATRIX * vec4(pt, 0.0)).xyz), VIEW), 0.0, 1.0), 4.0);
		lum += lisere.rgb * bord * smoothstep(0.0, 0.5, s) * (a_relief > 0.5 || force_lisere < 0.2 ? force_lisere : 0.0) * terre;
		lum += fond * terre * nuit;
		lum += mix(vec3(1.0, 0.50, 0.16), vec3(1.0, 0.80, 0.50), m.r) * pow(m.r, 1.4) * 2.6 * nuit * (1.0 - 0.7 * ombre) * terre * monde;
	}
	vec2 rp = rac_plan(UV);
	float rw = rac_poids(rp, face_id);
	if (rw > 0.0) {
		vec2 ru = rp / (2.0 * rac_demi) + 0.5;
		vec4 rc = texture(rac_couleur, ru);
		c = mix(c, rc.rgb, rw);
		eau2 = mix(eau2, rc.a, rw);
		float e = 12.0 / (2.0 * rac_demi);
		float hx = texture(rac_hauteur, ru + vec2(e, 0.0)).r - texture(rac_hauteur, ru - vec2(e, 0.0)).r;
		float hz = texture(rac_hauteur, ru + vec2(0.0, e)).r - texture(rac_hauteur, ru - vec2(0.0, e)).r;
		vec3 rn = normalize(rac_y * 24.0 - rac_x * hx - rac_z * hz);
		NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(rn, 0.0)).xyz), rw));
		lum *= 1.0 - rw;
	}
	float hors = (1.0 - raccord) * marques;   // la grille et les repères s'effacent
	vec2 carre = floor(UV);
	// Teinte du carré survolé ou choisi : effacée quand le carré dépasse l'écran (au sol).
	float loin = smoothstep(0.0015, 0.005, max(fwidth(UV).x, fwidth(UV).y));
	if (face_id == sur_face && carre == sur_carre) {
		c = mix(c, vec3(1.0, 0.85, 0.35), 0.22 * loin * hors);
	}
	bool ville = false;
	for (int i = 0; i < nb_villes; i++) {
		if (float(face_id) == villes[i].x && carre == villes[i].yz) {
			ville = true;
		}
	}
	if (ville) {
		c = mix(c, vec3(1.0, 0.45, 0.1), 0.35 * max(loin, 0.3) * hors);
	}
	if (face_id == sel_face && carre == sel_carre) {
		c = mix(c, vec3(0.25, 0.75, 1.0), 0.4 * loin * hors);
	}
	float lc = trait(UV, 1.3, 0.012, 0.04);   // carrés : effacés sous ~40 px
	float lk = trait(UV * cases, 1.0, 0.06, 0.15);   // cases : effacées sous ~10 px
	c = mix(c, vec3(0.04), lk * 0.25 * hors);
	c = mix(c, vec3(1.0, 0.95, 0.75), lc * 0.5 * hors);
	if (ville) {
		// Bordure orange épaisse, visible même quand la grille des carrés est effacée.
		vec2 fw = max(fwidth(UV), vec2(1e-7));
		vec2 d = min(fract(UV), 1.0 - fract(UV)) / fw;
		float b = 1.0 - clamp(min(d.x, d.y) - 2.5, 0.0, 1.0);
		b *= hors * (1.0 - 0.9 * nuit * haut);   // de nuit et de loin, seules les lumières se voient
		c = mix(c, vec3(1.0, 0.5, 0.08), b);
		EMISSION = vec3(1.0, 0.42, 0.05) * b * 1.2;
	}
	if (nb_routes > 0) {
		// Routes : arc de grand cercle entre deux centres de villes, ~3 px ou 24 m de large.
		vec3 p = pt;
		float best = 1e9;
		for (int i = 0; i < nb_routes; i++) {
			vec3 a = routes_a[i];
			vec3 b = routes_b[i];
			vec3 n = normalize(cross(a, b));
			float d = abs(dot(p, n));
			if (dot(cross(a, p), n) < 0.0 || dot(cross(p, b), n) < 0.0) {
				d = min(distance(p, a), distance(p, b));
			}
			best = min(best, d);
		}
		float dm = best * rayon;
		float fw = max(fwidth(dm), 1e-3);
		float r = 1.0 - clamp((dm - max(12.0, fw * 1.5)) / fw, 0.0, 1.0);
		r *= hors;
		c = mix(c, vec3(0.95, 0.85, 0.55), r * 0.9);
		EMISSION += vec3(0.9, 0.7, 0.3) * r * 0.6;
	}
	EMISSION += lum;
	ALBEDO = c;
	ROUGHNESS = mix(0.95, mix(0.45, 0.30, terre), eau2);
	SPECULAR = mix(mix(0.25, 0.05, terre), mix(0.4, 0.22, terre), eau2) * (1.0 - 0.8 * rw);
}
"""

const ATMO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, depth_test_disabled;
uniform float force = 1.0;
uniform vec3 soleil = vec3(1.0, 0.0, 0.0);
uniform vec3 couleur : source_color = vec3(0.32, 0.6, 1.0);
const float R_AIR = 1.05;
varying flat vec3 centre;
varying flat float r_sol;

void vertex() {
	centre = MODELVIEW_MATRIX[3].xyz;
	r_sol = length(MODELVIEW_MATRIX[0].xyz) / R_AIR;
}

void fragment() {
	// Distance du rayon de vue au centre du corps : devant le sol, ou dans l'air du bord.
	vec3 d = normalize(VERTEX);
	float t = dot(centre, d);
	vec3 q = d * t - centre;
	float b = length(q) / r_sol;
	vec3 L = normalize((VIEW_MATRIX * vec4(soleil, 0.0)).xyz);
	float a;
	vec3 n;
	if (b < 1.0) {
		float h = sqrt(1.0 - b * b);
		n = q / r_sol - d * h;
		a = exp(-h * 5.5) * 0.8 + 0.012;
	} else {
		n = q / max(length(q), 1e-6);
		float x = (b - 1.0) / (R_AIR - 1.0);
		a = exp(-x * 5.0) * (1.0 - smoothstep(0.7, 1.0, x)) * 0.75;
	}
	float s = dot(n, L);
	float jour = smoothstep(-0.18, 0.35, s);
	vec3 c = mix(vec3(0.75, 0.28, 0.12) * dot(couleur, vec3(0.5)), couleur, smoothstep(-0.08, 0.16, s));
	ALBEDO = c * a * jour * force * 1.25;
}
"""

const NUAGES_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never;
""" + GEO + """
uniform float force = 1.0;
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec3 p = normalize(lp);
	float n = nuages(geo(p));
	float s = dot(p, soleil);
	float jour = smoothstep(-0.06, 0.45, s);
	ALBEDO = lumiere(s + 0.04) * (0.004 + 0.92 * jour);
	ALPHA = clamp(n * 1.15, 0.0, 0.96) * force * mix(0.35, 1.0, smoothstep(-0.15, 0.1, s));
}
"""

const LOIN_PHOTO_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back;
""" + GEO + """
uniform float monde = 0.0;
uniform float rayon = 100000.0;
varying vec3 lp;
varying flat vec3 sl;

void vertex() {
	lp = VERTEX;
	sl = normalize(transpose(mat3(MODEL_MATRIX)) * soleil);   // Soleil vu du corps
}

void fragment() {
	vec3 p = normalize(lp);
	vec2 g = geo(p);
	vec3 m = texture(masques, g).rgb;
	float s = dot(p, sl);
	float dif = max(dot(pente(p, g), sl), 0.0) * smoothstep(-0.12, 0.06, s);
	vec3 ph = texture(photo, g).rgb;
	ph = mix(ph, vec3(0.003, 0.016, 0.058) + ph * 0.07, m.b);
	ph = mix(ph, verdir(ph, p * rayon / 6000.0), terra_tout);
	vec3 c = mix(ph, vec3(0.9), a_nuages > 0.5 ? nuages(g) : 0.0);
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	c = c * (lumiere(s) * dif * 1.2 + 0.006) + lisere.rgb * bord * smoothstep(-0.1, 0.4, s) * force_lisere;
	ALBEDO = c + vec3(1.0, 0.62, 0.25) * pow(m.r, 1.4) * smoothstep(0.08, -0.12, s) * 2.0 * monde;
}
"""

const ANNEAU_PHOTO_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 soleil = vec3(1.0, 0.0, 0.0);
uniform float rayon = 1.0;
varying flat vec3 centre;
varying flat float rp;

void vertex() {
	centre = MODELVIEW_MATRIX[3].xyz;
	rp = length(MODELVIEW_MATRIX[0].xyz) * rayon;
}

void fragment() {
	vec4 t = texture(photo, vec2(UV.x, 0.5));
	// Ombre de la planète sur les anneaux.
	vec3 p = VERTEX - centre;
	vec3 L = normalize((VIEW_MATRIX * vec4(soleil, 0.0)).xyz);
	float along = dot(p, L);
	float clair = along > 0.0 ? 1.0 : smoothstep(0.985, 1.015, length(p - L * along) / rp);
	ALBEDO = t.rgb * mix(0.015, 0.95, clair);
	ALPHA = t.a;
}
"""


const CIEL_SHADER := """
shader_type sky;
uniform vec4 jour : source_color = vec4(0.45, 0.62, 0.86, 1.0);
uniform float a = 0.0;

float h3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float bruit(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 0.0)), h3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(h3(i + vec3(0.0, 0.0, 1.0)), h3(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h3(i + vec3(0.0, 1.0, 1.0)), h3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return bruit(p) * 0.5 + bruit(p * 2.1 + 5.0) * 0.27 + bruit(p * 4.3 + 11.0) * 0.15 + bruit(p * 8.9 + 2.0) * 0.08;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 col = vec3(0.0015, 0.002, 0.004);
	// Voiles de poussière et de gaz, bruns et bleus, le long d'une bande.
	float b = d.y * 1.5 + sin(d.x * 2.3 + d.z * 1.1) * 0.35;
	float v1 = fbm(d * 2.1 + 3.7);
	float v2 = fbm(d * 3.3 - 9.2);
	float bande = 0.35 + 0.65 * exp(-b * b);
	col += vec3(0.036, 0.020, 0.013) * pow(smoothstep(0.42, 0.85, v1), 1.5) * bande;
	col += vec3(0.010, 0.019, 0.032) * pow(smoothstep(0.40, 0.85, v2), 1.5) * bande;
	// Étoiles : un point au plus par cellule, trois tailles de grille.
	for (int k = 0; k < 3; k++) {
		float g = 90.0 + float(k) * 110.0;
		vec3 p = d * g;
		vec3 c = floor(p);
		float r = h3(c + float(k) * 17.0);
		if (r > 0.93) {
			vec3 o = vec3(h3(c + 1.3), h3(c + 2.7), h3(c + 5.1));
			float dist = length(fract(p) - o);
			float e = smoothstep(0.11, 0.0, dist) * (r - 0.93) / 0.07;
			vec3 t = mix(vec3(1.0, 0.82, 0.65), vec3(0.75, 0.85, 1.0), h3(c + 9.0));
			col += t * e * 1.6;
		}
	}
	col += (h3(vec3(FRAGCOORD.xy, 7.0)) - 0.5) * 0.0012;   // casse les bandes de couleur
	COLOR = mix(max(col, vec3(0.0)), jour.rgb, a);
}
"""

const LOIN_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 soleil = vec3(1.0, 0.0, 0.0);
uniform float terra_tout = 0.0;

void fragment() {
	vec3 L = normalize((VIEW_MATRIX * vec4(soleil, 0.0)).xyz);
	float dif = max(dot(NORMAL, L), 0.0);
	ALBEDO = mix(pow(COLOR.rgb, vec3(2.2)), vec3(0.045, 0.09, 0.02), terra_tout * COLOR.a) * (0.02 + 1.1 * dif);
}
"""

const GEANTE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 soleil = vec3(1.0, 0.0, 0.0);
uniform vec4 c1 : source_color = vec4(0.8, 0.6, 0.4, 1.0);
uniform vec4 c2 : source_color = vec4(0.6, 0.4, 0.3, 1.0);
uniform float graine = 0.0;
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec3 p = normalize(lp);
	float lat = p.y;
	float tourb = sin(p.x * 3.0 + p.z * 2.0 + lat * 9.0 + graine) * 0.8;
	float b = (sin(lat * 23.0 + graine + tourb) * 0.5 + 0.5) * 0.6 + (sin(lat * 61.0 + graine * 2.0) * 0.5 + 0.5) * 0.4;
	vec3 c = mix(c1.rgb, c2.rgb, b);
	vec3 L = normalize((VIEW_MATRIX * vec4(soleil, 0.0)).xyz);
	float dif = max(dot(NORMAL, L), 0.0);
	ALBEDO = pow(c, vec3(2.2)) * (0.02 + 1.1 * dif);
}
"""

const ETOILE_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec4 couleur : source_color = vec4(1.0, 0.95, 0.8, 1.0);

void fragment() {
	float bord = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.4);
	ALBEDO = couleur.rgb * (2.5 + 1.5 * bord);
}
"""

const HALO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 couleur : source_color = vec4(1.0, 0.95, 0.8, 1.0);

void vertex() {
	float sc = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc, INV_VIEW_MATRIX[1] * sc, INV_VIEW_MATRIX[2] * sc, MODEL_MATRIX[3]);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = exp(-d * 6.5) * 0.9 + exp(-d * 20.0) * 0.8;
	ALBEDO = couleur.rgb * a * (1.0 - smoothstep(0.35, 1.0, d));
}
"""

const ANNEAU_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 c1 : source_color = vec4(0.8, 0.7, 0.55, 1.0);
uniform float graine = 0.0;

void fragment() {
	float r = UV.x;
	float b = sin(r * 97.0 + graine) * 0.25 + sin(r * 41.0 + graine * 2.0) * 0.25 + 0.6;
	b *= sin(r * 13.0 + graine * 3.0) * 0.3 + 0.75;
	b *= 1.0 - (1.0 - smoothstep(0.0, 0.025, abs(r - 0.62 - fract(graine * 0.13) * 0.1))) * 0.95;   // division
	float bord = smoothstep(0.0, 0.06, r) * (1.0 - smoothstep(0.9, 1.0, r));
	ALBEDO = pow(c1.rgb * vec3(1.05, 1.0, 0.92), vec3(2.2)) * 0.8;
	ALPHA = clamp(b * bord * 0.75, 0.0, 1.0);
}
"""

const QUEUE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

void fragment() {
	float t = clamp(UV.y * 2.0, 0.0, 1.0);   // 0 au bout de la queue, 1 au noyau (côtés : UV.y de 0 à 0,5)
	ALBEDO = vec3(0.45, 0.75, 1.0) * pow(t, 2.0) * 0.8;
}
"""
