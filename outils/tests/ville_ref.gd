extends RefCounted
## Ville de référence commune aux tests v11 (intervention I-00-03, plan de tests §2.2).
## Graine fixe, carte plaine, ville construite par diagnostics._auto_city() comme test_etat.
## Utilisation, dans un test « extends SceneTree » :
##   const VilleRef = preload("res://outils/tests/ville_ref.gd")
##   await VilleRef.build(g, 77)

const GRAINE := 77
const ARGENT := 900000.0
const HABITANTS := 3000      # appels à _spawn_one, comme test_phase45
const RESIDENTS := 4000.0    # population visée (révision 17 : les agents suivent _residents), comme test_phase45


## Construit la ville de référence dans la partie « g » (game_scene déjà démarrée).
## Renvoie un résumé (bâtiments, routes, agents) pour vérifier que la construction est stable.
static func build(g, graine: int = GRAINE, habitants: int = HABITANTS) -> Dictionary:
	g._ui._close_menu()
	seed(graine)
	await g._new_game(0, "Référence", ARGENT)
	g._diag._auto_city()
	for i in habitants:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0            # chantiers terminés : la ville est utilisable tout de suite
	g._settle_demand = RESIDENTS   # écriture tolérée ici, comme test_phase45 ; disparaît à I-02-02
	g._compute_effects()
	g._compute_stats()
	return summary(g)


static func summary(g) -> Dictionary:
	var roads := 0
	for i in g.N * g.N:
		roads += int(g._road[i] != 0)
	return {"batiments": g._bld.size(), "routes": roads,
		"agents": g._citizens.count if g._citizens else 0, "argent": g._money}
