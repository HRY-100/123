extends "res://bench/bench_scene.gd"

## TRANCHE VERTICALE v2 — le prototype devient un jeu.
##   • Caméra tactile libre : glisser = se déplacer, pincer = zoomer (vue de haut → ras du sol),
##     tourner deux doigts = pivoter.
##   • Routes habillées : trottoirs, marquage, passages piétons, lampadaires.
##   • 5 zones : résidentiel, commerce, bureaux, industrie, agriculture.
##   • Lots de 1, 2, 4 ou 6 cases (1×1, 2×1, 2×2, 2×3), selon la zone et la place disponible.
##   • Zones en profondeur (jusqu'à 3 cases de la route) ; cases non desservies en rouge.
##   • Demande par zone (jauges) : la croissance suit les besoins de la ville.
##   • Budget : coût des routes et des zones, impôts mensuels, entretien.
##   • Sauvegarde / chargement.
##   • Trafic simulé sur les routes du joueur : trajets domicile ↔ travail, feux aux carrefours.
##   • Services publics : électricité et eau (par réseau routier), santé, école, police,
##     pompiers, parcs (zone d'effet). Pollution, bruit, valeur foncière, satisfaction :
##     les bâtiments montent en gamme ou se dégradent, puis sont abandonnés.
##   • Vues thématiques (bouton des vues, à gauche).
##   • Routes : rue, avenue (terre-plein planté), autoroute (pas d'accès riverain) ; tracés
##     en diagonale (escalier lissé par des virages arrondis) ; ponts au-dessus de l'eau.
##   • Terrain : cartes Plaine, Rivière, Littoral, Collines, Lacs (eau inconstructible, pentes en terrasses : relief.gd).
##     Rendu par le module Terrain3D (addons/terrain_3d) s'il est présent : textures herbe /
##     roche / sable / neige mélangées, niveaux de détail, herbe en 3D ; sinon, maillage de secours.
##   • Variantes de bâtiments (toits à deux pentes, tours sur socle), monuments, places, parcs,
##     mobilier urbain (bancs, corbeilles, abribus, arbres d'alignement).
##   • Progression par paliers (Hameau → Métropole) qui débloquent outils et bâtiments.
##   • Économie : impôt par zone, budget par service, emprunts, risque de faillite.
##   • Événements : incendies, criminalité, maladies, accidents de la route.
##   • Chaîne fermes → industrie → commerces (importations / exportations, camions),
##     dépôts de bus (moins de voitures), éducation nécessaire aux bureaux.
##   • Rendu : MSAA 4×, ombres en 4 cascades adaptées au zoom, étalonnage, reflets (sonde),
##     météo (weather.gd). Mode Flânerie (flanerie.gd), piétons (peds.gd), vraies lignes de
##     bus et livraisons (fleet.gd), menu / sauvegardes / tutoriel / fiche (game_ui.gd).
##   • Simulation réaliste : calendrier et heures de pointe, habitants qui emménagent ou
##     partent (chômage, satisfaction), tranches d'âge, capacité des services, temps de
##     trajet domicile-travail, clientèle des commerces, chantiers (grues, échafaudages),
##     densité selon la valeur foncière.
##   • Habitants individuels (citizens.gd) : un agent par habitant, emploi, trajets en
##     semaine, loisirs le week-end ; ceux qui sont dehors sont les piétons et voitures.
##     Chômage par quartier : déclin, sans-abri (campements), soupes populaires, foyers.

## (Données de la ville : constantes, état, petits utilitaires communs.)
## Le jeu est réparti sur une chaîne d'héritage : city_data → city_terrain → city_build
## → city_life → game_scene. Un seul objet ; les fonctions « vides » ci-dessous sont
## redéfinies dans les fichiers suivants.

const CitySimScript := preload("res://bench/city_sim.gd")


## Cases par côté : 64 (768 m) par défaut, 96 ou 128 au choix de la nouvelle partie (taille
## de carte, 20 déc.). Variable, pas constante : changée seulement par _set_map_size, avant de
## générer ou de charger une ville ; tout le code la relit (game.N).
var N := 64
const MAP_SIZES := [64, 96, 128]   # 768 m, 1,15 km, 1,54 km

const CELL := 12.0            # une case = largeur d'une route

const CHUNK := 8              # cases par côté d'un bloc d'affichage

const ACCESS := 3             # profondeur constructible depuis une route (cases)

const DIST_MIN := 6.0

const DIST_MAX := 900.0

const GROW_EVERY := 0.3       # tentative de construction toutes les 0,3 s (à vitesse x1)

# Calendrier (modèle de temps du 10 décembre 2026, I-01-03) : une journée = DAY_LENGTH s à
# vitesse x1 (cycle jour / nuit, trajets, week-ends) ; vrais mois de 28 à 31 jours et semaine
# de 7 jours (table et calculs dans sim_clock.gd). L'argent circule chaque jour (1 / nombre
# de jours du mois en cours) ; le bilan, les emprunts et l'évolution des bâtiments sont
# mensuels, faits à la fin de chaque mois.
const DAY_LENGTH := 120.0

## Ancien mois fixe de 30 jours : sert seulement à relire les sauvegardes qui n'ont pas
## « month_start » (version 10 et antérieures). Le jeu utilise _month_len().
const DAYS_PER_MONTH := 30
## Statut d'occupation d'un bâtiment (I-01-09, décision D2, `05_03` §C.2) : « occ ».
const OCC_OCCUPIED := 0    # au moins un logement occupé (non résidentiel : une entreprise ou un service)
const OCC_VACANT := 1      # bâtiment résidentiel entièrement vide, depuis « vacant_since »
const OCC_ABANDONED := 2   # vide depuis plus de ABANDON_DAYS jours avec hp < HP_ABANDON
const OCC_CONDEMNED := 3   # hp < HP_CONDEMN : évacué, démoli DEMOLISH_DAYS jours après « condemned_on »
const OCC_NAMES := ["occupé", "vacant", "abandonné", "condamné"]
const ABANDON_DAYS := 6    # [PI]
const DEMOLISH_DAYS := 6   # [PI]
const HP_ABANDON := 30.0
const HP_CONDEMN := 10.0
## Une année de vie (âges, durées vécues, mandats) = 3 jours de jeu (P5.1-D1) ; utilisée à
## partir du lot L2.
const DEMO_YEAR_DAYS := 3

const EXPECT_POP := 25000.0   # population à laquelle l'exigence des habitants est maximale (réglage A + B du 4 déc. 2026)
const SAVE_VERSION := 11           # format 11 (I-01-08) : meta en tête, identifiants, horloge, registre, grand livre, bus, écriture atomique (lit 1 à 10 par save_migrations.gd)
const SAVE_PATH := "user://ville.json"          # ancienne sauvegarde (lue comme emplacement 1)

const SPEEDS := [0.0, 1.0, 2.0, 4.0, 8.0]


const COST_ROAD := 120

const COST_ZONE := 15

const COST_ERASE := 30


enum Tool { CAMERA, ROAD, RES, COM, OFF, IND, AGRI, ERASE, SERVICE, LEISURE, BUSLINE, DEFENSE }

const TOOL_NAMES := ["Caméra", "Route", "Résid.", "Comm.", "Bureaux", "Indus.", "Agri.", "Effacer", "Service", "Loisirs", "Lignes", "Défense"]

const WeatherScript := preload("res://bench/weather.gd")

const PedsScript := preload("res://bench/peds.gd")
const RoutesScript := preload("res://bench/routes.gd")

const FleetScript := preload("res://bench/fleet.gd")
const DispatchScript := preload("res://bench/dispatch.gd")

const FlanerieScript := preload("res://bench/flanerie.gd")

const GameUIScript := preload("res://bench/game_ui.gd")

const CitizensScript := preload("res://bench/citizens.gd")
const EventsScript := preload("res://bench/events.gd")
const LedgerScript := preload("res://bench/ledger.gd")
const EconomyScript := preload("res://bench/economy.gd")
const InstitutionsScript := preload("res://bench/institutions.gd")   # I-05-02
const AidScript := preload("res://bench/aid_programs.gd")             # I-05-04
const LogisticsScript := preload("res://bench/logistics.gd")         # I-06-04
const ClimateScript := preload("res://bench/climate.gd")             # I-07-04
const EnvironmentScript := preload("res://bench/environment.gd")     # I-07-05
const PoliciesScript := preload("res://bench/policies.gd")           # I-08-02
const GovernanceScript := preload("res://bench/governance.gd")       # I-08-03
const PoliticsScript := preload("res://bench/politics.gd")           # I-08-04
const SatisfactionScript := preload("res://bench/satisfaction.gd")   # I-07-01
const SocialScript := preload("res://bench/social.gd")               # I-07-02
const MobilityScript := preload("res://bench/mobility.gd")            # I-06-01
const DemographyScript := preload("res://bench/demography.gd")
const SimClockScript := preload("res://bench/sim_clock.gd")
const RegistryScript := preload("res://bench/registry.gd")

const LoadingScript := preload("res://bench/loading.gd")
const DiagScript := preload("res://bench/diagnostics.gd")
const MissionsScript := preload("res://bench/missions.gd")
const GestionScript := preload("res://bench/gestion.gd")
const FxScript := preload("res://bench/ui_fx.gd")


# Types de route (valeur stockée dans _road).
const R_STREET := 1

const R_AVENUE := 2

const R_HIGHWAY := 3

const ROAD_NAMES := ["", "Rue", "Avenue", "Autoroute", "Sens unique", "Rond-point"]

const ROAD_COST := [0, 120, 260, 600, 40, 1500]

## Phase 3b : modes de l'outil Route qui ne posent pas de route mais changent une règle.
const R_ONEWAY := 4                 # sens unique, tracé à la souris le long d'une rue (40 €/case)
const R_ROUNDABOUT := 5             # rond-point sur un carrefour existant (1 500 €)

const BRIDGE_MUL := 4          # un pont coûte 4 fois la route


# Terrain.
const MAP_TYPES := ["Plaine", "Rivière", "Littoral", "Collines", "Lacs", "Montagnes"]
const MAP_PLANETE := 6   # carte tirée d'un carré de la planète (étape 4) ; hors de la liste du menu
const PlaneteGen := preload("res://bench/planete/planete_gen.gd")
const Raccord := preload("res://bench/planete/raccord.gd")
const PlaneteTerra := preload("res://bench/planete/planete_terra.gd")

const T_LAND := 0

const T_WATER := 1

const T_HILL := 2

const MARGIN_CELLS := 26       # terrain décoratif autour de la carte (≈ 300 m)

const WATER_Y := -1.0

const TERRAIN_STEP := 6.0

const T3D_TEX := 512             # taille commune des textures de sol (exigée par Terrain3D)

const T3D_RES := 512            # 512 × 512 points (~2,7 m par point, 2 × 2 régions de 256)

const FLOWERS_PER_PX := 1.2    # fleurs des prés par point de terrain (prés fleuris seulement)

const GRASS_PER_PX := 0.6

const HEDGE_FILL := 0.55        # part des bords de champ plantés de haies       # touffes d'herbe 3D par point de terrain (avant densité locale)

const WATER_SHADER := """
shader_type spatial;
render_mode cull_disabled;
// Profondeur de l'eau (0 = rive, 1 = large) calculée depuis la carte : couleur turquoise
// près des rives, bleu profond au large, écume sur le rivage. Vagues en géométrie + normales.
uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform vec2 map_origin = vec2(0.0);
uniform float map_size = 1.0;
uniform float wave_amp = 0.3;
uniform vec4 shallow : source_color = vec4(0.09, 0.4, 0.4, 1.0);
uniform vec4 deep : source_color = vec4(0.015, 0.08, 0.15, 1.0);
uniform vec4 foam_col : source_color = vec4(0.88, 0.93, 0.93, 1.0);
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	VERTEX.y += wave_amp * (sin(wpos.x * 0.05 + t * 0.9) * 0.6 + sin(wpos.z * 0.07 - t * 1.1) * 0.4
		+ sin((wpos.x + wpos.z) * 0.11 + t * 1.7) * 0.25);
}

void fragment() {
	vec2 uv = (wpos.xz - map_origin) / map_size;
	float depth = 1.0;
	if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
		vec2 e = min(uv, 1.0 - uv) * map_size;   // m jusqu'au bord de la carte : pas de coupure avec le large
		depth = mix(1.0, texture(depth_map, uv).r, smoothstep(0.0, 70.0, min(e.x, e.y)));
	}
	vec2 p = wpos.xz;
	float t = TIME * 0.6;
	float amp = mix(0.35, 1.0, depth);
	vec3 n = normalize(vec3(
		(sin(p.x * 0.35 + t) * 0.07 + sin(p.y * 0.23 - t * 1.3) * 0.05 + sin((p.x - p.y) * 0.9 + t * 2.1) * 0.025) * amp,
		1.0,
		(cos(p.y * 0.31 + t * 0.8) * 0.07 + sin((p.x + p.y) * 0.17 + t) * 0.05 + cos((p.x + p.y) * 1.1 - t * 1.7) * 0.025) * amp));
	// Petites rides en plus des vagues : le reflet du soleil scintille.
	vec2 q = p * 2.3;
	float r1 = vnoise(q + vec2(t * 1.3, t * 0.4)) - vnoise(q * 1.7 - vec2(t * 0.9, t * 1.1));
	float r2 = vnoise(q * 3.1 + vec2(-t * 1.7, t)) - 0.5;
	n = normalize(n + vec3(r1, 0.0, r2) * 0.06 * amp);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// Couleur par profondeur : sable clair sur les hauts-fonds, vert d'eau, puis bleu sombre.
	vec3 sand_c = vec3(0.42, 0.45, 0.33);
	vec3 base = mix(sand_c, shallow.rgb, smoothstep(0.0, 0.18, depth));
	base = mix(base, vec3(0.03, 0.2, 0.24), smoothstep(0.15, 0.45, depth));
	base = mix(base, deep.rgb, smoothstep(0.4, 0.9, depth));
	// Reflets de lumière dansants sur les hauts-fonds.
	float caus = pow(1.0 - abs(vnoise(p * 0.9 + vec2(t * 0.8, -t * 0.5)) * 2.0 - 1.0), 6.0);
	base += vec3(0.18, 0.22, 0.16) * caus * (1.0 - smoothstep(0.05, 0.35, depth));
	// Fresnel : de loin et en vue rasante, l'eau reflète le ciel ; de dessus on voit le fond.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	base = mix(base, vec3(0.55, 0.66, 0.78), fres * 0.45);
	float foam = (1.0 - smoothstep(0.03, 0.14, depth)) * smoothstep(0.45, 0.72, vnoise(p * 0.35 + vec2(t, -t * 0.7)));
	foam += (1.0 - smoothstep(0.0, 0.04, depth)) * 0.7 * (0.6 + 0.4 * vnoise(p * 1.4 + vec2(t * 1.5, 0.0)));
	foam = clamp(foam, 0.0, 1.0);
	ALBEDO = mix(base, foam_col.rgb, foam);
	ROUGHNESS = mix(0.02, 0.7, foam);
	METALLIC = 0.0;
	SPECULAR = mix(0.9, 0.3, foam);
}
"""


## Chaussée : texture d'asphalte + usure (traces de pneus sur chaque voie, bords encrassés,
## rapiéçages, plaques d'égout). Couleur d'instance : R = rue dans l'axe Z, G = axe X,
## B = autoroute.
const ROAD_SHADER := """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform bool has_tex = false;
uniform float tile = 20.0;
uniform vec3 base_col : source_color = vec3(0.17, 0.17, 0.18);
uniform float wet = 0.0;
varying vec3 wpos;
varying vec3 inst;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inst = COLOR.rgb;
}

void fragment() {
	vec2 uv = wpos.xz / tile;
	vec3 col = has_tex ? texture(albedo_tex, uv).rgb : base_col;
	float rough = has_tex ? texture(rough_tex, uv).r : 0.9;
	// Coordonnée transversale dans la case (m, 0 = axe de la chaussée).
	float lat = 99.0;
	if (inst.r > 0.5) { lat = (UV.x - 0.5) * 12.0; }
	if (inst.g > 0.5) { lat = (UV.y - 0.5) * 12.0; }
	float a = abs(lat);
	float track = 0.0;
	if (lat < 50.0) {
		float l1 = inst.b > 0.5 ? 1.2 : 2.25;
		float l2 = inst.b > 0.5 ? 3.5 : 3.75;
		track = exp(-pow((a - l1) / 0.32, 2.0)) + exp(-pow((a - l2) / 0.32, 2.0));
		track *= 0.7 + 0.3 * vnoise2(wpos.xz * 0.8);
	}
	float edge = lat < 50.0 ? smoothstep(3.2, 4.0, a) : 0.0;
	float repair = step(0.82, vnoise2(floor(wpos.xz / 1.5) * 0.37 + 11.0)) * step(0.5, vnoise2(wpos.xz / 7.0));
	col *= 1.0 - 0.16 * track;
	col *= 1.0 - 0.22 * edge;
	col = mix(col, col * 0.72, repair);
	col *= 0.92 + 0.12 * vnoise2(wpos.xz / 5.0);
	rough = clamp(rough - 0.15 * track, 0.3, 1.0);
	// Plaque d'égout : une case sur sept environ.
	vec2 cid = floor(wpos.xz / 12.0 + 0.5);
	if (hash2(cid) > 0.86 && lat < 50.0) {
		vec2 mc = (cid * 12.0) + vec2(hash2(cid + 3.0) - 0.5, hash2(cid + 7.0) - 0.5) * 4.0;
		float dm = length(wpos.xz - mc);
		if (dm < 0.35) {
			col = vec3(0.12, 0.12, 0.12) * (0.8 + 0.4 * step(0.5, fract((wpos.x + wpos.z) * 9.0)));
			rough = 0.5;
		}
		col *= 1.0 - 0.5 * (1.0 - smoothstep(0.33, 0.4, dm)) * step(0.33, dm);
	}
	// Chaussée mouillée (réservé à la météo).
	col *= mix(1.0, 0.6, wet);
	rough = mix(rough, 0.08, wet);
	ALBEDO = col;
	ROUGHNESS = rough;
	if (has_tex) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
	}
}
"""


## Ombre de contact au pied des bâtiments (le rendu mobile n'a pas d'occlusion ambiante) :
## halo sombre autour de l'emprise. Couleur d'instance : R, G = largeur, profondeur / 64 m.
const CONTACT_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying vec2 size;
void vertex() {
	size = COLOR.rg * 64.0;
}
void fragment() {
	vec2 outer = size + vec2(2.6);
	vec2 p = abs((UV - 0.5) * outer);
	vec2 q = max(p - size * 0.5, vec2(0.0));
	float d = length(q);
	ALBEDO = vec3(0.0);
	ALPHA = 0.42 * (1.0 - smoothstep(0.0, 1.3, d)) * step(0.001, d);
}
"""


const SKY_SHADER := """
shader_type sky;
// Ciel : dégradé selon le soleil (jour, coucher, nuit), disque solaire ou lunaire,
// étoiles la nuit, nuages procéduraux qui dérivent lentement.
uniform float night = 0.0;
uniform float cloud_cover = 0.45;
uniform float vide = 0.0;        // corps sans air : ciel noir, étoiles en plein jour, pas de nuages
uniform float nuages = 1.0;
uniform float overcast = 0.0;    // ciel couvert / pluie : plus sombre et plus gris
uniform vec3 zenith_day : source_color = vec3(0.16, 0.35, 0.72);
uniform vec3 horizon_day : source_color = vec3(0.62, 0.74, 0.87);
uniform vec3 sunset : source_color = vec3(1.0, 0.48, 0.22);
uniform vec3 zenith_night : source_color = vec3(0.004, 0.008, 0.025);
uniform vec3 horizon_night : source_color = vec3(0.025, 0.04, 0.075);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	float day = 1.0 - night;
	vec3 ld = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	vec3 lc = LIGHT0_ENABLED ? LIGHT0_COLOR : vec3(1.0);
	float sun_h = clamp(ld.y, -0.2, 1.0);
	vec3 zen = mix(zenith_night, zenith_day, day);
	vec3 hor = mix(horizon_night, horizon_day, day);
	float low = (1.0 - smoothstep(0.0, 0.35, sun_h)) * day * nuages;
	vec2 dh = normalize(d.xz + vec2(1e-4));
	vec2 lh = normalize(ld.xz + vec2(1e-4));
	float toward = pow(max(dot(dh, lh), 0.0), 2.0);
	hor = mix(hor, sunset, low * (0.3 + 0.7 * toward));
	vec3 col = mix(hor, zen, pow(up, 0.45));
	if (d.y < 0.0) {
		col = hor * mix(1.0, 0.55, clamp(-d.y * 3.0, 0.0, 1.0));
	}
	float sd = distance(d, ld);
	col += lc * mix(14.0, 1.6, night) * (1.0 - smoothstep(0.011, 0.016, sd));
	col += lc * pow(max(1.0 - sd, 0.0), 10.0) * 0.3 * day;
	float grey = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(grey) * 0.75, overcast);
	float t = AT_CUBEMAP_PASS ? 0.0 : TIME;
	if (d.y > 0.0) {
		float etoiles = max(night, vide);
		if (etoiles > 0.01) {
			vec2 sp = d.xz / (d.y + 0.3) * 140.0;
			float h = hash(floor(sp));
			col += vec3(step(0.996, h) * (0.6 + 0.4 * sin(t * 2.0 + h * 40.0))) * etoiles * up;
		}
		vec2 cp = d.xz / (d.y + 0.12) * 1.6 + vec2(t * 0.004, t * 0.002);
		float c = fbm(cp);
		float cov = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.32, c) * nuages;
		vec3 lit = mix(vec3(0.05, 0.06, 0.09), mix(vec3(1.0), sunset * 1.15, low * 0.75), day) * (1.0 - 0.55 * overcast);
		float shade = 0.62 + 0.38 * smoothstep(0.3, 0.9, fbm(cp * 1.7 + 3.0));
		col = mix(col, lit * shade, cov * smoothstep(0.0, 0.1, d.y) * 0.92);
	}
	COLOR = col;
}
"""


# Services publics (stockés comme des bâtiments, avec ces types).
const S_POWER := 10

const S_WATER := 11

const S_HEALTH := 12

const S_SCHOOL := 13

const S_POLICE := 14

const S_FIRE := 15

const S_PARK := 16

const SERVICES := [10, 11, 25, 26, 27, 12, 13, 14, 15, 21, 22, 24, 28, 29, 32]

const S_SHELTER := 22

const S_SOUP := 23

const SHELTER_CAP := 150

const S_BUS := 21

const S_PARKING := 24           # parking public (phase 3a) : 150 places pour les bâtiments à moins de 6 cases

const S_DUMP := 25              # décharge (phase 5) : collecte des déchets par réseau routier

const S_INCIN := 26             # incinérateur (phase 5, au Bourg) : plus de capacité, moins de nuisance

const S_SEWAGE := 27            # station d'épuration (phase 5) : eaux usées par réseau routier

# I-07-03 (05_06 §C.4) : équipements culturels et associatifs. 30 et 31 sont déjà des clés de
# budget (éclairage, aide d'urgence) : la maison des associations prend 32.
const S_LIBRARY := 28

const S_HALL := 29

const S_ASSOC := 32

const ACTIVITY := [28, 29]      # lieux d'activité (sorties) en plus des loisirs

const COV_SLOTS := 6            # santé, école, police, pompiers, agrément, transports

const L_PLAZA := 17

const L_BIGPARK := 18

const L_CLOCK := 19

const L_STADIUM := 20

const LEISURE := [16, 17, 18, 19, 20]

# Age Of Serenity : catégorie « Défense », les bâtiments militaires (dessin : defense.gd).
# Leurs types se suivent à partir de 33 : une seule clé de budget pour tous (B_DEF).
const D_CASERNE := 33

const D_TOUR := 34

const D_TERRAIN := 35

const D_ARSENAL := 36

const D_FORT := 37

const D_RADAR := 38

const D_AIR := 39

const DEFENSE := [34, 33, 35, 36, 37, 38, 39]   # du plus simple au plus avancé

## Outils qui posent un bâtiment choisi parmi une liste (le reste se zone).
const POSES := {Tool.SERVICE: SERVICES, Tool.LEISURE: LEISURE, Tool.DEFENSE: DEFENSE}

const NO_ROAD := [16, 17, 18]   # parcs et places : pas besoin d'être en bord de route

const SVC := {
	10: {"name": "Électr.", "full": "Centrale électrique", "size": Vector2i(2, 2), "cost": 8000, "upkeep": 300, "radius": 0},
	11: {"name": "Eau", "full": "Château d'eau", "size": Vector2i(1, 1), "cost": 5000, "upkeep": 200, "radius": 0},
	12: {"name": "Santé", "full": "Clinique", "size": Vector2i(2, 1), "cost": 4000, "upkeep": 250, "radius": 10},
	13: {"name": "École", "full": "École", "size": Vector2i(2, 2), "cost": 4000, "upkeep": 250, "radius": 10},
	14: {"name": "Police", "full": "Commissariat", "size": Vector2i(1, 1), "cost": 3000, "upkeep": 200, "radius": 12},
	15: {"name": "Pompiers", "full": "Caserne de pompiers", "size": Vector2i(1, 1), "cost": 3000, "upkeep": 200, "radius": 12},
	16: {"name": "Parc", "full": "Parc", "size": Vector2i(1, 1), "cost": 500, "upkeep": 20, "radius": 4},
	17: {"name": "Place", "full": "Place à fontaine", "size": Vector2i(1, 1), "cost": 1500, "upkeep": 30, "radius": 5},
	18: {"name": "G. parc", "full": "Grand parc", "size": Vector2i(2, 2), "cost": 3000, "upkeep": 60, "radius": 8},
	19: {"name": "Horloge", "full": "Tour de l'horloge (monument)", "size": Vector2i(1, 1), "cost": 15000, "upkeep": 100, "radius": 11},
	20: {"name": "Stade", "full": "Stade (monument)", "size": Vector2i(3, 3), "cost": 40000, "upkeep": 600, "radius": 14},
	21: {"name": "Bus", "full": "Dépôt de bus", "size": Vector2i(2, 1), "cost": 6000, "upkeep": 300, "radius": 14},
	22: {"name": "Foyer", "full": "Foyer d'hébergement (150 places)", "size": Vector2i(2, 1), "cost": 5000, "upkeep": 250, "radius": 0},
	23: {"name": "Soupe", "full": "Soupe populaire (association)", "size": Vector2i(1, 1), "cost": 0, "upkeep": 0, "radius": 5},
	24: {"name": "Parking", "full": "Parking public (150 places)", "size": Vector2i(2, 1), "cost": 2500, "upkeep": 60, "radius": 0},
	25: {"name": "Décharge", "full": "Décharge", "size": Vector2i(2, 2), "cost": 4000, "upkeep": 150, "radius": 0},
	26: {"name": "Incinér.", "full": "Incinérateur", "size": Vector2i(2, 1), "cost": 12000, "upkeep": 400, "radius": 0},
	27: {"name": "Épuration", "full": "Station d'épuration", "size": Vector2i(2, 2), "cost": 7000, "upkeep": 250, "radius": 0},
	28: {"name": "Biblio.", "full": "Bibliothèque", "size": Vector2i(2, 1), "cost": 3500, "upkeep": 120, "radius": 10},
	29: {"name": "Fêtes", "full": "Salle des fêtes", "size": Vector2i(2, 2), "cost": 5000, "upkeep": 150, "radius": 10},
	32: {"name": "Assoc.", "full": "Maison des associations", "size": Vector2i(1, 1), "cost": 2500, "upkeep": 80, "radius": 10},
	33: {"name": "Caserne", "full": "Caserne", "size": Vector2i(2, 2), "cost": 6000, "upkeep": 300, "radius": 0},
	34: {"name": "Tour", "full": "Tour de guet", "size": Vector2i(1, 1), "cost": 1500, "upkeep": 60, "radius": 0},
	35: {"name": "Exercice", "full": "Terrain d'exercice", "size": Vector2i(3, 2), "cost": 2500, "upkeep": 100, "radius": 0},
	36: {"name": "Arsenal", "full": "Arsenal", "size": Vector2i(2, 2), "cost": 8000, "upkeep": 250, "radius": 0},
	37: {"name": "Fort", "full": "Fort", "size": Vector2i(3, 3), "cost": 20000, "upkeep": 500, "radius": 0},
	38: {"name": "Radar", "full": "Poste radar", "size": Vector2i(1, 1), "cost": 5000, "upkeep": 200, "radius": 0},
	39: {"name": "Aérienne", "full": "Base aérienne", "size": Vector2i(4, 3), "cost": 45000, "upkeep": 1200, "radius": 0},
}


# --- Densités de zone (bloc « Gameplay ») ------------------------------------------
# Chaque zone se trace en Rural, Ville ou Grande ville. La densité fixe la hauteur, la
# taille des lots et le style ; le niveau (1 à 3) monte ensuite avec la prospérité.
# Générations (décision du propriétaire, 4 déc. 2026) : les trois densités de zone deviennent
# trois générations de bâtiments. Re-zoner un quartier le fait passer à la génération
# suivante, une étape à la fois (chantier puis reconstruction, city_life.gd).
const DENS_NAMES := ["Ancien", "Récent", "Nouvelle génération"]
const GEN_RENT := [0.8, 1.0, 1.35]       # loyer selon la génération (logements et locaux)
const DENS_UNLOCK := [0, 2, 3]            # paliers : Hameau, Bourg (1 000 hab.), Ville (3 000 hab.)
const DENS_ZONE_COST := [1.0, 1.6, 2.4]   # le zonage dense coûte plus cher (réseaux renforcés)
# Étages [min, max] par zone et densité (industrie : hauteur en mètres).
const FLOOR_RANGE := {
	1: [[1, 2], [3, 6], [8, 18]],         # logements : maisons, immeubles, tours
	2: [[1, 2], [2, 4], [4, 9]],          # commerces : boutiques, galeries, grands magasins
	3: [[2, 3], [4, 9], [12, 30]],        # bureaux : agences, immeubles, gratte-ciel
	4: [[5, 7], [7, 11], [11, 16]],       # industrie : ateliers, usines, complexes
	5: [[1, 1], [1, 1], [1, 1]],          # agriculture : maraîchage, céréales, exploitation
}
# Formes de lot autorisées (1×1, 2×1, 2×2, 2×3) : multiplicateur de poids par densité.
const DENS_SHAPE_MUL := [[1.0, 1.0, 0.25, 0.1], [1.0, 1.0, 1.0, 1.0], [0.3, 0.7, 1.4, 1.6]]

# --- Évolutions des services (3 niveaux) ---------------------------------------------
const SVC_LV_NAMES := {
	10: ["Centrale électrique", "Centrale à gaz", "Centrale à cycle combiné"],
	11: ["Château d'eau", "Station de pompage", "Usine de traitement des eaux"],
	12: ["Clinique", "Centre médical", "Hôpital"],
	13: ["École", "Groupe scolaire", "Collège-lycée"],
	14: ["Commissariat", "Hôtel de police", "Commissariat central"],
	15: ["Caserne de pompiers", "Centre de secours", "Centre de secours principal"],
	21: ["Dépôt de bus", "Dépôt de bus agrandi", "Centre des transports"],
	22: ["Foyer d'hébergement", "Foyer agrandi", "Centre d'hébergement"],
	25: ["Décharge", "Décharge contrôlée", "Centre de tri et de stockage"],
	27: ["Station d'épuration", "Station d'épuration agrandie", "Usine de dépollution"],
	28: ["Bibliothèque", "Médiathèque", "Grande médiathèque"],
	29: ["Salle des fêtes", "Salle polyvalente", "Centre culturel"],
	32: ["Maison des associations", "Maison des associations agrandie", "Centre associatif"],
}
const SVC_LV_UNLOCK := [0, 0, 2, 3]      # niveau 2 au Bourg, niveau 3 à la Ville
const SVC_LV_COST := [0.0, 0.0, 0.9, 1.6]    # × prix de construction
const SVC_LV_RADIUS := [0.0, 1.0, 1.25, 1.5]
const SVC_LV_CAP := [0.0, 1.0, 2.0, 3.2]     # capacité, électricité, eau, places
const SVC_LV_UPKEEP := [0.0, 1.0, 1.7, 2.5]
const SVC_LV_DAYS := [0.0, 0.0, 4.0, 7.0]    # durée des travaux (jours de jeu)
# Emprise au sol par niveau (cases) : un service agrandi occupe plus de place.
const SVC_LV_SIZE := {
	10: [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3)],
	11: [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
	12: [Vector2i(2, 1), Vector2i(2, 2), Vector2i(3, 2)],
	13: [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3)],
	14: [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
	15: [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
	21: [Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 2)],
	22: [Vector2i(2, 1), Vector2i(2, 2), Vector2i(3, 2)],
	25: [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3)],
	27: [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3)],
	28: [Vector2i(2, 1), Vector2i(2, 2), Vector2i(3, 2)],
	29: [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3)],
	32: [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)],
}

# Primes de palier (subvention de l'État) — versées à l'atteinte du palier.
const MILESTONE_BONUS := [0, 5000, 12000, 25000, 50000, 100000]

# Progression : [nom, population requise].
const MILESTONES := [["Hameau", 0], ["Village", 300], ["Bourg", 1000], ["Ville", 3000], ["Grande ville", 8000], ["Métropole", 20000]]

const TOOL_UNLOCK := {Tool.IND: 1, Tool.OFF: 2, Tool.BUSLINE: 1}

const SVC_UNLOCK := {12: 1, 13: 1, 14: 1, 15: 1, 17: 1, 21: 1, 22: 1, 24: 1, 18: 2, 19: 3, 20: 4, 26: 2, 28: 2, 29: 1, 32: 1,
	33: 1, 35: 1, 36: 2, 37: 2, 38: 3, 39: 4}

const ROAD_UNLOCK := {R_AVENUE: 2, R_HIGHWAY: 3, R_ONEWAY: 1, R_ROUNDABOUT: 1}

const BUDGET_KEYS := [10, 11, 12, 13, 14, 15, 21, 22, 25, 26, 27, 30, 31, 33]
const B_AID := 31                   # I-05-04 : clé de budget de l'aide d'urgence (aid_programs.gd)
const B_LIGHT := 30                 # clé de budget de l'éclairage public (phase 4)
const B_DEF := 33                   # Age Of Serenity : un seul budget pour toute la Défense (types 33 et plus)
const BUDGET_NOMS := {B_LIGHT: "Éclairage public", B_AID: "Aide d'urgence", B_DEF: "Défense"}   # les autres clés portent le nom de leur service
const LIGHT_COST := 0.6             # € par case de route et par mois, budget 100 %
const Q_SIZE := 8                   # un quartier = 8 × 8 cases (64 quartiers sur la carte)

const LOAN_AMOUNT := 20000

const LOAN_MONTHS := 24

const LOAN_PAYMENT := 1000      # 24 × 1 000 € = 24 000 € remboursés

const LOAN_MAX := 3

const MONTHS := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]

# Capacité de chaque service (habitants servis à budget 100 %) ; au-delà, il sature.
const SVC_CAPACITY := {12: 1500, 13: 450, 14: 3000, 15: 4000}   # école : élèves (enfants)

const POWER_CAP := 800       # unités d'électricité par centrale

const WATER_CAP := 600       # unités d'eau par château d'eau

const WASTE_CAP := {25: 700, 26: 1800}   # phase 5 : unités de déchets traitées (décharge, incinérateur)

const SEWAGE_CAP := 700      # phase 5 : unités d'eaux usées par station d'épuration

const NET_GRACE_DAYS := 30   # phase 5 : jours sans pénalité pour s'équiper (nouvelle ville, ancienne sauvegarde)

const VIEWS := ["Normal", "Électricité", "Eau", "Services", "Pollution", "Valeur foncière", "Satisfaction",
	"Criminalité", "Éducation", "Transports", "Chômage", "Éclairage", "Déchets", "Eaux usées", "Bruit de nuit", "Sols", "Chaleur", "Risque d'inondation"]

const DAYS := ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"]


# Zones : 0 aucune, 1 résidentiel, 2 commerce, 3 bureaux, 4 industrie, 5 agriculture
const Z_RES := 1

const Z_COM := 2

const Z_OFF := 3

const Z_IND := 4

const Z_AGRI := 5

const ZONE_KIND := ["", "res", "com", "off", "ind", "agri"]

const ZONE_SHORT := ["", "R", "C", "B", "I", "A"]

const ZONE_COLORS := [
	Color(0, 0, 0, 0), Color(0.3, 0.85, 0.35, 0.35), Color(0.3, 0.55, 1.0, 0.35),
	Color(1.0, 0.6, 0.2, 0.35), Color(1.0, 0.9, 0.15, 0.35), Color(0.62, 0.42, 0.22, 0.4)]

const NO_ACCESS := Color(1.0, 0.15, 0.15, 0.45)

## Terrain à bâtir : piquets aux coins, cordeau coloré au bord, herbe fauchée en bandes ;
## la couleur de la zone reste lisible sans aplat.
const ZONE_LOT_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 e = min(UV, 1.0 - UV);
	float edge = min(e.x, e.y);
	float line = 1.0 - smoothstep(0.018, 0.03, edge);
	float stake = (1.0 - smoothstep(0.04, 0.06, max(e.x, e.y))) ;
	float mow = 0.5 + 0.5 * sin(wpos.x * 1.6);
	vec3 c = COLOR.rgb;
	ALBEDO = mix(mix(vec3(0.42, 0.5, 0.26), c, 0.35) * (0.9 + 0.12 * mow), c, line);
	ALBEDO = mix(ALBEDO, vec3(0.85, 0.8, 0.7), stake);
	ALPHA = clamp(COLOR.a * (0.55 + 0.15 * mow) + line * 0.75 + stake, 0.0, 1.0);
	ROUGHNESS = 0.95;
}
"""


# Formes de lots (largeur × profondeur en cases) et poids par zone.
const SHAPES := [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)]

const SHAPE_WEIGHTS := {
	1: [3, 3, 2, 1],   # résidentiel : maisons de ville → résidences
	2: [3, 3, 2, 1],   # commerce : boutiques → grandes surfaces
	3: [2, 2, 3, 2],   # bureaux
	4: [1, 2, 3, 3],   # industrie : ateliers → entrepôts
	5: [1, 1, 3, 4],   # agriculture : serres → grandes exploitations
}

const OFFICE_PALETTE := [Color(0.62, 0.66, 0.72), Color(0.75, 0.76, 0.78), Color(0.52, 0.56, 0.6), Color(0.85, 0.84, 0.8)]

const IND_PALETTE := [Color(0.55, 0.62, 0.7), Color(0.78, 0.74, 0.62), Color(0.42, 0.52, 0.45), Color(0.8, 0.8, 0.78)]

const CROP_COLORS := [Color(0.85, 0.72, 0.35), Color(0.35, 0.55, 0.2), Color(0.55, 0.65, 0.25), Color(0.45, 0.33, 0.2)]


# --- État de la carte
var _road := PackedByteArray()      # 1 = route

var _zone := PackedByteArray()      # type de zone
var _zdens := PackedByteArray()     # densité de la zone (0 rural, 1 ville, 2 grande ville)
var _oneway := PackedByteArray()    # phase 3b : 0 double sens, sinon 1 + direction permise (0 +x, 1 +z, 2 −x, 3 −z) ; rues seulement
var _rbt := PackedByteArray()       # phase 3b : 1 = rond-point sur ce carrefour
var _density := 0                   # densité choisie pour le prochain zonage
var _dens_buttons: Array = []       # [densité, bouton] (une rangée par outil de zone)
var _mood := 0.0                    # humeur générale (décisions, fêtes…), s'estompe chaque mois
var _demand_bonus := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # demande ajoutée par les décisions
var _contracts: Array = []          # [mois restants, montant mensuel, libellé]
var _missions                       # missions, dilemmes, journal (missions.gd)
var _cranes: Array = []             # [position, phase, hauteur] des grues de chantier
var _crane_mm: MultiMesh
var _cadran: Cadran                  # planète du bas : outils, options, coins (ui/cadran.gd)
var _haut: Array[PanelContainer] = []    # pastilles du haut : ville, chiffres, Gestion
var _haut_boutons: Array[Button] = []    # argent, habitants
var _menu_button: Button
var _dock: Control                   # la planète elle-même
var _view_list: GridContainer        # boutons du panneau des vues
var _side_col: VBoxContainer         # boutons ronds de droite
var _meteo_button: Button
var _meteo_menu: PanelContainer
var _crane_acc := 0.0
var _road_fx_dirty := true            # bruit et verdure des routes à recalculer
var _road_noise := PackedFloat32Array()
var _road_cov := PackedFloat32Array()
var _com_cust := {}
var _fx_list: Array = []               # bâtiments figés pour les étapes de couverture
const FX_STAGES := 8                   # clientèle des commerces (étape « trajets »)
var _fx_step := -1                    # étape des effets en cours (une par image), -1 = au repos
var _arch_ctx := {}                    # tableaux du bloc en cours de construction (architecture)
var _arch_mods := {}

var _lot := PackedInt32Array()      # id du bâtiment occupant la case, -1 si libre

var _dist := PackedInt32Array()     # distance (en cases) à la route la plus proche

var _bld := {}                      # id → bâtiment (id donné par _registry, jamais réutilisé)

var _registry = RegistryScript.new()   # identifiants stables : bâtiments, personnes, ménages (I-01-04)
var _ledger = LedgerScript.new()       # grand livre : seul écrivain de _money (I-01-06)
# Générateurs de la simulation (I-01-07) ; _rng (bench_scene) ne sert plus qu'au rendu.
var _rng_croissance: RandomNumberGenerator = _registry.rng("croissance")
var _rng_evenements: RandomNumberGenerator = _registry.rng("evenements")
var _rng_logement: RandomNumberGenerator = _registry.rng("logement")

var _candidates: Array[int] = []

var _road_count := 0


# --- Services et effets
var _svc_type := S_POWER

var _cov := PackedFloat32Array()      # couvertures par case (0..1), 5 cartes à la suite

const COV_TYPES := [12, 13, 14, 15, 16]  # santé, école, police, pompiers, parcs

var _pollution := PackedFloat32Array()

var _noise := PackedFloat32Array()

var _land := PackedFloat32Array()     # valeur foncière par case (0..1)
var _land_use := PackedFloat32Array() # I-04-03 : valeur d'usage par case (formule d'avant L4)
var _land_m := PackedFloat32Array()   # I-04-03 : facteur de tension par quartier (0,85 à 1,15), lissé à 2 % par jour
const LAND_STEP := 0.02               # déplacement de la valeur foncière vers sa cible : 2 % par jour au plus

var _power_use := 0

var _power_cap := 0

var _water_use := 0

var _water_cap := 0

var _avg_sat := 0.5

var _view := 0

var _view_mmi: MultiMeshInstance3D

var _svc_buttons := {}

var _sub_rows := {}                   # outil → panneau de boutons secondaires

var _theme: Theme

var _hud_root: Control

var _hud_city: Label

var _hud_date: Label
var _hud_meteo: Label
var _hud_palier: Label

var _hud_money: Label

var _hud_pop: Label

var _hud_sat: Label
var _hud_net: Label
var _flow_income := 0.0               # détail du bilan mensuel (tableau de bord)
var _flow_income_res := 0.0           # dont impôts des ménages (grand livre, I-01-06)
var _flow_upkeep := 0.0
var _flow_pubwage := 0.0               # I-05-02 : salaires publics (compris dans _flow_upkeep)
var _flow_loans := 0.0
var _flow_deals := 0.0
var _gestion                          # tableau de bord « Gestion » (gestion.gd)
var _fx                               # animations et icônes de l'interface (ui_fx.gd)
var _toast_icon: TextureRect
var _view_menu: PanelContainer
var _hud_shown := {}                  # valeurs affichées (compteurs animés)

var _toast_panel: PanelContainer

var _info_panel: PanelContainer

var _advice_button: Button

var _budget_button: Button

var _flan_button: Button

var _tuto_mmi: MultiMeshInstance3D

var _city_name := "Ma ville"

var _loading

var _booted := false                  # faux tant que l'initialisation n'est pas finie

var _slice_us := 0
# --- Performances
var _res_table := PackedFloat32Array()   # table cumulée des logements
var _shop_table := PackedFloat32Array()  # table cumulée des commerces
var _prof := {}                          # temps CPU par partie (µs, moyenne glissante)
var _grass_asset: Resource              # herbe en 3D de Terrain3D (pour la couper si besoin)

var _flower_asset: Resource             # fleurs des prés de Terrain3D

static var _t3d_cache := {}           # textures de sol préparées (gardées d'une ville à l'autre)

var _bush_mesh: ArrayMesh              # buissons (haies, lisières)

var _t3d_node: Node3D                   # nœud Terrain3D (null avec le maillage de secours)
var _shadow_cap := 450.0                 # portée maximale des ombres (qualité)
var _diag

# --- Jouabilité
var _undo: Array = []                 # actions annulables (10 dernières)

var _cost_panel: PanelContainer

var _cost_label: Label

var _toasts: Array[String] = []

var _markers: MultiMesh

var _last_tap_ms := 0

var _last_tap_pos := Vector2.ZERO

var _subsidy := 0.0

var _road_type := R_STREET

var _road_buttons := {}

var _map_button: Button

var _curve_outer: ArrayMesh

var _curve_inner: ArrayMesh


# --- Terrain
var _terrain := PackedByteArray()     # T_LAND / T_WATER / T_HILL par case de la carte

var _map_type := 1
var _sol_nu := false         # sol sans végétation (corps non terraformé, désert, glacier)
var _sol_couleur := Color(0.5, 0.5, 0.5)   # couleur du sol nu, lue sur la carte du corps
var _ciel := {}              # ciel d'un corps non terraformé : {vide, zenith, horizon} ; vide = ciel terrestre
var _planete := {}   # carte « Planète » : {graine, niveau, face, x, y} ; vide sinon
var _pgen            # générateur de la planète pendant la création du terrain
var _pbase := 0.0    # altitude de référence du carré (m)

var _map_seed := 1234

var _terrain_root: Node3D

var _heights := PackedFloat32Array()  # hauteurs des sommets du terrain (pour poser les arbres)

var _hv_n := 0

var _hv_origin := 0.0

var _rtype := PackedByteArray()       # types sur la carte + marge (côté _rsize)

var _rh := PackedFloat32Array()       # hauteurs de colline (adoucies) sur la même grille

var _rsize := 0

var _relief   # relief.gd : altitude des cases construites sur les pentes

var use_terrain3d := true             # sol Terrain3D si le module est présent (décision du propriétaire)

var terrain_grass := true            # herbe en 3D à la campagne et sur les collines

var _ht_on := false

var _ht_noise: FastNoiseLite

var _mtn_noise: FastNoiseLite         # chaînes de montagnes autour de la carte

var _sky_mat: ShaderMaterial

var _water_mat: ShaderMaterial

var _rock_mesh: Mesh

var _view_button: Button

var _effects_acc := 0.0

var _tree0: Mesh

var _tree1: Mesh


# --- Dynamiques : progression, économie fine, événements, chaînes
var _milestone := 0

var _tax := [0, 9, 9, 9, 9, 9]        # impôt par zone (%) appliqué (I-08-01 : taux voté le mois précédent)
var _tax_vote := [0, 9, 9, 9, 9, 9]   # I-08-01 : taux votés, appliqués à la clôture du mois (05_08 §C.2)
var _tax_fonc := 3                    # I-08-01 : impôt foncier appliqué (taux, 0 à 20)
var _tax_fonc_vote := 3               # I-08-01 : impôt foncier voté
var _flow_fonc := 0.0                 # I-08-01 : impôt foncier du mois (projeté)

var _budget := {10: 100, 11: 100, 12: 100, 13: 100, 14: 100, 15: 100, 21: 100, 22: 100, 25: 100, 26: 100, 27: 100, 30: 100, 31: 100, 33: 100}  # % par service (30 : éclairage public ; 31 : aide d'urgence ; 33 : Défense)

var _loans: Array = []                # [mois restants, mensualité]

var _neg_months := 0

var _crime := PackedFloat32Array()

var _crime_avg := 0.0

# --- Phase 4 : éclairage public et délinquance par quartier ---------------------------
var _lit := PackedFloat32Array()        # éclairage de chaque case de route la nuit (0 éteint, 0,5 à 1,5 selon le budget)
var _lit_sig := -1                      # empreinte des rues allumées au dernier dessin des lampadaires
var _waste_cap := 0                     # phase 5 : capacités et besoins des réseaux déchets / eaux usées
var _waste_use := 0
var _sewage_cap := 0
var _sewage_use := 0
var _net_grace := 0                     # jour de jeu jusqu'auquel le manque n'est pas pénalisé
var _flow_light := 0.0                  # coût mensuel de l'éclairage public
var _light_hash := -1                   # empreinte des rues allumées et du budget au dernier calcul de _cell_light
var _cell_light := PackedFloat32Array() # éclairage de chaque case (meilleure route voisine)
var _lit_share := 1.0                   # part des cases de route éclairées
var _q_unemp := PackedFloat32Array()    # chômage moyen de chaque quartier (Q_SIZE × Q_SIZE cases)
var _q_crime := PackedFloat32Array()    # criminalité moyenne de chaque quartier
var _q_relief := PackedFloat32Array()   # baisse temporaire de la criminalité (interpellations, patrouilles)

var _sick_avg := 0.0

var _educated := 0

var _transit_avg := 0.0

var _goods := 0

var _goods_need := 0

var _raw_need := 0

var _trade_net := 0.0

# Planète, étape 6 : échanges avec les villes reliées par une route (vides hors planète).
var _pl_part: Array = []         # offres des villes reliées (résumés figés), planete_echanges.offres()
var _pl_credits := {}            # clé d'une ville reliée → € qui lui sont dus (versés en quittant la ville)
var _pl_migr := {}               # clé d'une ville reliée → ménages partis chez elle
var _pl_migr_acc := 0.0          # part de ménage en cours (PART_MIGR par départ)
var _pl_imp_pw := 0              # capacité d'électricité offerte par les villes reliées (réseau principal)
var _pl_imp_wa := 0
var _pl_used_pw := 0             # unités importées réellement consommées
var _pl_used_wa := 0
var _trade_villes := 0.0         # commerce entre villes du mois (négatif : achats)
var _pl_flux := {}               # détail du dernier calcul (planete_echanges.mois)
var _pl_main := -1               # composante routière qui reçoit l'électricité et l'eau importées

var _events: Array[String] = []

var _locked_text := {}                # bouton → texte d'origine
var _locked_tip := {}                 # outil → infobulle d'origine


# --- Rendu, météo, Flânerie, trajets, interface (nœuds séparés)
var _ui_layer: CanvasLayer

var _weather

var _peds
var _routes                          # itinéraires sur le réseau routier (routes.gd)

var _fleet
var _dispatch                       # secours (phase 4, dispatch.gd)

var _flan

var _ui

var _probe: ReflectionProbe
var vibrations := true                # réglage « Vibrations »
var use_probe := false                # sonde de reflets (réglage « Reflets sur les vitres »)

var _tap_pos := Vector2.ZERO

# --- Simulation réaliste
var _month_index := 0                 # mois écoulés depuis le début de la partie (janvier)
var _month_start := 0                 # jour où le mois en cours a commencé (sauvegardé : « month_start »)

var _settle_demand := 0.0            # I-02-02 (D-10 A) : demande d'installation ; la population est la
                                     # somme des ménages (citizens.total). I-02-05 (D-49 A) : plus de flux
                                     # agrégé ; elle suit la population (arrivées, naissances, départs,
                                     # décès) et ne sert plus que de consigne de remplissage (outils,
                                     # tests, anciennes sauvegardes)
var _attract := 0.45                 # I-02-05 : dernière attractivité calculée (affichage, sondes) ; les
                                     # arrivées lisent attractiveness() (city_life.gd)

var _fx_loading := false             # I-02-04b (D-39 A) : effets calculés par _load
var _housing := 0                     # capacité totale des logements

var _kids := 0

var _adults := 0

var _seniors := 0

var _unemployment := 0.0

var _vacancy := 0.0                   # postes non pourvus

var _commute_avg := 0.0               # minutes

var _hour := 8.0

var _citizens
var _flow_social := 0.0              # aide de la ville au logement social (€/mois)
var _clock = null                    # horloge simulée (sim_clock.gd), créée par game_scene
var _ev                               # système d'événements (events.gd)
var _economy                          # entreprises des bâtiments d'emploi (economy.gd)
var _institutions                     # I-05-02 : institutions publiques (institutions.gd)
var _aids                             # I-05-04 : programmes d'aide (aid_programs.gd)
var _social                           # I-07-02 : liens, préférences, plaintes, humeur (social.gd)
var _satisf                           # I-07-01 : satisfaction en sept dimensions (satisfaction.gd)
var _logistics                        # I-06-04 : commandes et livraisons des commerces (logistics.gd)
var _climate                          # I-07-04 : météo simulée du jour (climate.gd), affichée par weather.gd
var _catching_up := false             # I-07-06 : rattrapage d'absence en cours (posé par I-09-01) : aucun épisode n'y démarre
var _saved_unix := 0                  # I-09-01 : heure (Unix) de la sauvegarde chargée, pour la durée d'absence
var _catchup_left := 0                # I-09-01 : jours de rattrapage restants (écrits dans « meta » : reprise après une fermeture)
var catchup_on_day := Callable()      # I-09-01 : tests (T-SIM-09) : appelé après chaque jour rattrapé
var catchup_last := {}                # I-09-01 : résumé du dernier rattrapage (jours, durée, écarts)
var _environ                          # I-07-05 : air persistant, bruit jour et nuit, sols, plans d'eau (environment.gd)
var _policies                         # I-08-02 : politiques municipales et contrats (policies.gd)
var _gov                              # I-08-03 : administration, opinion, crises, tutelle (governance.gd)
var _politics                         # I-08-04 : partis, promesses, élections, direction du mandat (politics.gd)
var _air_src := PackedFloat32Array()  # I-07-05 : sources d'air tamponnées par la passe d'effets (lues par _env)
var _mobility                         # I-06-01 : voitures des ménages et choix du mode (mobility.gd)
var _demography                       # naissances, vieillissement, décès (demography.gd, I-02-03)

var _homeless := 0.0                  # personnes sans logement (rue + foyers)

var _street := 0                      # dont à la rue

var _camps: Array[Vector3] = []       # emplacements de campements

var _misery := PackedFloat32Array()   # nuisance des campements par case

var _camp_root: Node3D

var _tap_ms := 0


# --- Économie
var _money := 50000.0

var _last_net := 0.0

var _last_day := -1

var _demand := [0.0, 0.35, 0.0, 0.0, 0.0, 0.2]

var _pop := 0

var _jobs := 0

var _food := 0

var _stats_acc := 1.0


# --- Affichage
var _meshes := []

var _mod_meshes := {}

var _road_mat: Material

var _contact_mat: ShaderMaterial

var _curb_mat: StandardMaterial3D

var _slab_mat: Material

var _mark_mat: StandardMaterial3D

var _overlay_mat: StandardMaterial3D

var _zone_mmi: MultiMeshInstance3D

var _preview_mmi: MultiMeshInstance3D

var _road_root: Node3D

var _chunks := {}

var _dirty := {}


# --- Simulation
var _sim

var _sim_vehicles := 0

var _grow_acc := 0.0
var _frame_dt := 0.0        # durée RÉELLE de l'image (s, plafonnée à 0,1) : horloge commune à tous les systèmes

var _sim_speed := 1.0


# --- Caméra
var _cam: Camera3D

var _target := Vector3.ZERO

var _goal_target := Vector3.ZERO

var _dist_cam := 260.0

var _goal_dist := 260.0

var _yaw := 0.6

var _goal_yaw := 0.6

var _last_frame_us := 0


# --- Toucher et interface
var _tool: int = Tool.CAMERA

var _touches := {}

var _pinch := []

var _dragging := false

var _drag_a := Vector2i(-1, -1)

var _drag_b := Vector2i(-1, -1)

var _tool_buttons := {}

var _speed_buttons := {}

var _stats_label: Label

var _toast: Label

var _toast_t := 0.0

var _demand_bars := {}


## Bâtiment hors service : abandonné ou condamné (I-01-09, `05_03` §C.2). Seul point de
## lecture de cet état pour tous les modules ; le statut « occ » n'est écrit que par
## city_life.set_occupancy.
func is_abandoned(b: Dictionary) -> bool:
	return int(b.get("occ", OCC_OCCUPIED)) >= OCC_ABANDONED


## Nombre de jours du mois qui contient « day ». Par défaut : le mois auquel appartiennent
## les étapes en cours (celles du jour d terminent la journée d - 1, voir sim_clock.gd).
func _month_len(day: int = -1) -> int:
	if _clock == null:
		return DAYS_PER_MONTH
	return _clock.month_length_of_day(_last_day - 1 if day < 0 else day)


## Rend la main au moteur si la tranche de calcul dépasse ~14 ms (l'écran de chargement
## reste animé pendant la génération).
## Mesure du temps CPU d'une partie du jeu (moyenne glissante, en µs).
func _prof_add(key: String, us: int) -> void:
	_prof[key] = lerpf(float(_prof.get(key, us)), float(us), 0.1)


func _slice() -> void:
	var fond := (_fond or _en_tranches) and not presse
	var fait := Time.get_ticks_usec() - _slice_us
	if fait > (_tranche if fond else 14000):
		await get_tree().process_frame
		var n := Time.get_ticks_usec()
		if fond and fait < _tranche * 2:   # sinon : un seul morceau trop long, ou une attente
			_regler_tranche(n - _slice_us)
		_slice_us = n


## Préparation en fond : tant que l'image tient sa cadence, la part de travail grandit ; dès
## qu'elle tarde, la part revient. us : durée de l'image qui vient de passer.
func _regler_tranche(us: int) -> void:
	var ips := float(Engine.max_fps)
	if ips <= 0.0:
		ips = DisplayServer.screen_get_refresh_rate()
	var image := 1000000.0 / (clampf(ips, 30.0, 240.0) if ips > 0.0 else 60.0)
	if us > image * 1.4:
		_tranche = maxi(_tranche - 2000, TRANCHE_FOND)
	elif us < image * 1.15:
		_tranche = mini(_tranche + 500, maxi(int(image * PART_FOND), TRANCHE_FOND))


## Pause entre deux préparatifs, seulement quand la ville se prépare derrière la planète.
func _souffler() -> void:
	if _fond or _en_tranches:
		await _slice()


# --- Ville préparée derrière la planète (planete/descente.gd) -----------------------------
signal prete        # tout est construit : la ville attend le feu vert
signal montrable    # la planète peut s'effacer


## La caméra arrive : la ville peut commencer à vivre. Un objet par entrée : une entrée
## abandonnée disparaît avec le sien et n'est jamais réveillée par la suivante.
class FeuVert:
	signal donne
var _feu: FeuVert

var _en_tranches := false    # calcul long pendant que la ville est à l'écran (remontée)
const TRANCHE_FOND := 6000   # µs de préparation par image, au moins [PI] : la planète reste fluide
const PART_FOND := 0.6       # part de la durée d'une image, au plus, quand la machine suit [PI]
var _tranche := TRANCHE_FOND # µs par image, réglés selon la machine (_regler_tranche)
var presse := false          # le joueur attend la ville, caméra arrêtée : tranches plus longues
var _fond := false           # vrai de la descente jusqu'au feu vert et à la fin de l'entrée


func _buildable(idx: int) -> bool:
	return _terrain[idx] == T_LAND


## Constructible sans nouveau terrassement : terrain plat, ou pente déjà mise en terrasse.
func _constructible(idx: int) -> bool:
	return _terrain[idx] == T_LAND or (_terrain[idx] == T_HILL and _relief.etat[idx] == _relief.TERRASSE)


func _cell_pos(x: float, z: float) -> Vector3:
	var half := (N - 1) * 0.5
	return Vector3((x - half) * CELL, _relief.alt(int(x), int(z)) if _relief else 0.0, (z - half) * CELL)


func _rect(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for z in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			out.append(Vector2i(x, z))
	return out


func _has_road(x: int, z: int) -> bool:
	return x >= 0 and z >= 0 and x < N and z < N and _road[z * N + x] != 0


## Route desservant les riverains (rue ou avenue ; pas l'autoroute).
func _has_street(x: int, z: int) -> bool:
	if x < 0 or z < 0 or x >= N or z >= N:
		return false
	var t := _road[z * N + x]
	return t == R_STREET or t == R_AVENUE


## Pseudo-aléatoire stable par case (le décor ne change pas à chaque reconstruction).
func _rng_hash(x: int, z: int, salt: int) -> float:
	var h := (x * 73856093) ^ (z * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float((h >> 8) & 0xFFFF) / 65535.0


func _budget_f(kind: int) -> float:
	return int(_budget.get(mini(kind, B_DEF), 100)) / 100.0


## Outil du cadran qui pose ce type de bâtiment.
func outil_de(kind: int) -> int:
	for t in POSES:
		if kind in POSES[t]:
			return t
	return Tool.SERVICE


# --- Événements ----------------------------------------------------------------------

func _log_event(text: String, kind: String = "info") -> void:
	if _ev:
		_ev.post(kind, text)   # bandeau, derniers événements, Quotidien si important (events.gd)
		return
	_events.push_front(text)
	if _events.size() > 3:
		_events.pop_back()
	_show_toast(text)


## Niveau d'un service (1 à 3) et ses multiplicateurs.
func _svc_lv(b: Dictionary) -> int:
	return clampi(int(b.get("level", 1)), 1, 3)


func _svc_name(b: Dictionary) -> String:
	var k := int(b.kind)
	if SVC_LV_NAMES.has(k):
		return SVC_LV_NAMES[k][_svc_lv(b) - 1]
	return SVC[k].full


## Argent gagné : versé, annoncé en grand au-dessus du compteur, petite vibration.
func _reward(amount: int, why: String) -> void:
	_ledger.post("recompenses", amount)
	if _missions:
		_missions.float_money(amount, why)
	else:
		_show_toast("%s%s € — %s" % ["+" if amount >= 0 else "", _fmt(amount), why])


func _count_kind(k: int) -> int:
	var n := 0
	for b in _bld.values():
		n += int(int(b.kind) == k)
	return n


# --- Charte de l'interface : celle de ui/kit.gd, à l'âge de la ville ----------------------------
const Charte := preload("res://bench/ui/kit.gd")
const Cadran := preload("res://bench/ui/cadran.gd")
var UI_BG: Color:  # panneaux
	get: return Charte.UI_BG
var UI_CARD: Color:  # cartes
	get: return Charte.CARTE
var UI_CARD2: Color:  # cartes du tableau de bord
	get: return Charte.CARTE.lerp(Charte.TEXTE, 0.03)
var UI_LINE: Color:  # liserés
	get: return Charte.LISERE
var UI_BTN: Color:  # boutons
	get: return Charte.BOUTON
var UI_ACCENT: Color:  # lumière : traits, textes mis en avant, jauges
	get: return Charte.LIMBE
var UI_TEXT: Color:
	get: return Charte.TEXTE
var UI_MUTED: Color:  # texte secondaire
	get: return Charte.DISCRET
const UI_GOOD := Color(0.29, 0.87, 0.5)
const UI_WARN := Color(0.98, 0.75, 0.14)
const UI_BAD := Color(0.97, 0.44, 0.44)


func _sbox(bg: Color, radius: int = 18, border: Color = Color(0, 0, 0, 0), margin: int = 18) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(radius)
	if border.a > 0.0:
		st.set_border_width_all(2)
		st.border_color = border
	st.set_content_margin_all(margin)
	return st


## Bouton d'action principal (ivoire).
func _accent_button(b: Button) -> Button:
	return Charte.principal(b)


## Bouton discret (contour seul).
func _ghost_button(b: Button, fg: Color = UI_TEXT) -> Button:
	return Charte.discret(b, fg)


func _text(size: int, text: String, col: Color = UI_TEXT, wrap_w: float = 0.0) -> Label:
	var l := _label(size, false)
	l.text = text
	l.add_theme_color_override("font_color", col)
	if wrap_w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# Largeur demandée pour un écran large ; les conteneurs élargissent le texte s'il y a la place.
		var vue: float = _hud_root.size.x if _hud_root else 0.0
		l.custom_minimum_size = Vector2(wrap_w * (clampf(vue / 2000.0, 0.45, 1.0) if vue > 0.0 else 1.0), 0)
	return l


## Pastille colorée (statut, effet d'un choix).
func _chip(text: String, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sbox(Color(fg.r * 0.25, fg.g * 0.25, fg.b * 0.25, 0.9), 999, Color(0, 0, 0, 0), 6))
	var l := _text(18, text, fg)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _panel_style(col: Color, radius: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.set_corner_radius_all(radius)
	st.set_content_margin_all(14)
	st.content_margin_left = 18
	st.content_margin_right = 18
	return st


func _label(size: int, outline := true) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	if outline:
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _make_button(text: String, width: float, toggle: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = toggle
	b.custom_minimum_size = Vector2(width, 78)
	b.focus_mode = Control.FOCUS_NONE
	return b


## Notifications en file : chacune reste lisible ~2,5 s ; au-delà de 3 en attente, les
## plus anciennes sont abandonnées.
func _show_toast(text: String) -> void:
	if _gestion and _gestion.visible_now():   # les notifications de la ville sont dessous
		_gestion.dire(text)
	if _toast_t > 0.0 and _toast.text != text:
		if not (text in _toasts):
			_toasts.append(text)
			if _toasts.size() > 3:
				_toasts.pop_front()
		return
	_toast.text = text
	_toast_t = 2.2 + minf(text.length() / 40.0, 2.5)   # le temps de lire
	if _toast_panel:
		# Notification typée : erreur (rouge), dépense, réussite (vert), information (bleu).
		var kind := _toast_kind(text)
		var col: Color = [UI_ACCENT, UI_GOOD, UI_WARN, UI_BAD][kind]
		_toast_panel.add_theme_stylebox_override("panel", _sbox(Color(0.024, 0.031, 0.047, 0.94), 36, col, 16))
		if _toast_icon and _fx:
			_toast_icon.texture = _fx.icon(["info", "check", "alert", "alert"][kind], 30, col)
		var was := _toast_panel.visible
		_toast_panel.visible = true
		if _fx and not was:
			_fx.slide_in(_toast_panel, 0.0, -24.0)
		elif _fx:
			_fx.pulse(_toast_panel, 1)


## 0 information, 1 réussite, 2 attention, 3 erreur (d'après le texte du message).
func _toast_kind(text: String) -> int:
	var t := text.to_lower()
	for w in ["impossible", "insuffisant", "faillite", "refus", "pas de place", "pas plus de", "échec", "illisible", "incompatible"]:
		if t.contains(w):
			return 3
	for w in ["incendie", "épidémie", "cambriolage", "colère", "accident", "sans électricité", "négative", "−"]:
		if t.contains(w):
			return 2
	for w in ["+", "terminé", "sauvegardée", "chargée", "accomplie", "palier", "promesse", "annulé"]:
		if t.contains(w):
			return 1
	return 0


func _fmt(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out


## Nom du type de carte (MAP_TYPES, ou « Planète »).
func _map_name(t: int = -1) -> String:
	if t < 0:
		t = _map_type
	if t == MAP_PLANETE:
		return "Planète"
	return MAP_TYPES[clampi(t, 0, MAP_TYPES.size() - 1)]
