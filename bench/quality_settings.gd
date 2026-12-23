## Réglages de qualité globaux du prototype P-02.
## À déclarer en Autoload sous le nom « Quality »
## (Projet > Paramètres du projet > Globals > Autoload).
##
## Groupes reconnus (à affecter aux nœuds dans l'éditeur) :
##   "sun"            → DirectionalLight3D : mode et distance des ombres
##   "lod_scaled"     → GeometryInstance3D : visibility ranges multipliés
##   "density_scaled" → MultiMeshInstance3D : nombre d'instances visibles réduit
extends Node

signal preset_changed(preset: int)

enum Preset { LOW, MEDIUM, ULTRA }

const SAVE_PATH := "user://quality.cfg"

## Valeurs de départ : à recaler après les premières mesures.
const PRESETS := {
	Preset.LOW: {
		"render_scale": 0.67,
		"msaa": Viewport.MSAA_DISABLED,
		"mesh_lod_threshold": 4.0,
		"lod_distance_mult": 0.5,
		"density": 0.4,
		"shadow_mode": DirectionalLight3D.SHADOW_ORTHOGONAL,
		"shadow_max_distance": 150.0,
		"shadow_atlas_size": 1024,
		"max_fps": 30,
	},
	Preset.MEDIUM: {
		"render_scale": 0.85,
		"msaa": Viewport.MSAA_DISABLED,
		"mesh_lod_threshold": 2.0,
		"lod_distance_mult": 0.75,
		"density": 0.7,
		"shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		"shadow_max_distance": 250.0,
		"shadow_atlas_size": 2048,
		"max_fps": 60,
	},
	Preset.ULTRA: {
		"render_scale": 1.0,
		"msaa": Viewport.MSAA_2X,
		"mesh_lod_threshold": 1.0,
		"lod_distance_mult": 1.0,
		"density": 1.0,
		"shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
		"shadow_max_distance": 400.0,
		"shadow_atlas_size": 4096,
		"max_fps": 60,
	},
}

var current: int = Preset.ULTRA


func _ready() -> void:
	_load()
	get_tree().node_added.connect(_on_node_added)
	apply.call_deferred()


## Change de préréglage, l'applique et le sauvegarde.
func set_preset(preset: int) -> void:
	if not PRESETS.has(preset):
		push_warning("Quality : préréglage inconnu %d" % preset)
		return
	current = preset
	apply()
	_save()
	preset_changed.emit(preset)


func preset_name() -> String:
	return Preset.keys()[current]


func get_value(key: String) -> Variant:
	return PRESETS[current][key]


## Applique le préréglage courant à toute la scène.
func apply() -> void:
	var cfg: Dictionary = PRESETS[current]
	Engine.max_fps = cfg["max_fps"]

	var vp := get_viewport()
	vp.scaling_3d_scale = cfg["render_scale"]
	vp.msaa_3d = cfg["msaa"]
	vp.mesh_lod_threshold = cfg["mesh_lod_threshold"]

	RenderingServer.directional_shadow_atlas_set_size(cfg["shadow_atlas_size"], true)

	for n in get_tree().get_nodes_in_group("sun"):
		_apply_sun(n)
	for n in get_tree().get_nodes_in_group("lod_scaled"):
		_apply_lod(n)
	for n in get_tree().get_nodes_in_group("density_scaled"):
		_apply_density(n)


# Les nœuds ajoutés après coup (quartier généré, etc.) reçoivent aussi les réglages.
func _on_node_added(node: Node) -> void:
	if node.is_in_group("sun"):
		_apply_sun(node)
	if node.is_in_group("lod_scaled"):
		_apply_lod(node)
	if node.is_in_group("density_scaled"):
		_apply_density(node)


func _apply_sun(node: Node) -> void:
	var light := node as DirectionalLight3D
	if light == null:
		return
	light.directional_shadow_mode = get_value("shadow_mode")
	light.directional_shadow_max_distance = get_value("shadow_max_distance")


func _apply_lod(node: Node) -> void:
	var geo := node as GeometryInstance3D
	if geo == null:
		return
	# On mémorise les distances d'origine pour pouvoir changer de préréglage à volonté.
	if not geo.has_meta("_vr_base"):
		geo.set_meta("_vr_base", Vector2(geo.visibility_range_begin, geo.visibility_range_end))
	var base: Vector2 = geo.get_meta("_vr_base")
	var mult: float = get_value("lod_distance_mult")
	geo.visibility_range_begin = base.x * mult
	geo.visibility_range_end = base.y * mult  # 0 = infini, reste 0


func _apply_density(node: Node) -> void:
	var mmi := node as MultiMeshInstance3D
	if mmi == null or mmi.multimesh == null:
		return
	var density: float = get_value("density")
	var mm := mmi.multimesh
	if density >= 1.0:
		mm.visible_instance_count = -1  # toutes les instances
	else:
		mm.visible_instance_count = int(round(mm.instance_count * density))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("quality", "preset", current)
	cfg.save(SAVE_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var p: int = cfg.get_value("quality", "preset", Preset.ULTRA)
		if PRESETS.has(p):
			current = p
