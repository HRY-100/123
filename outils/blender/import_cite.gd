@tool
extends EditorScenePostImport
## Script d'import des modèles CITÉ (Blender → glTF).
## La teinte propre à chaque bâtiment est rangée dans les couleurs de sommet (COLOR_0).
## L'importeur glTF de Godot oublie parfois d'activer « couleur de sommet comme albédo »
## sur la première surface : ce script l'active sur toutes les surfaces qui en ont.
## À choisir dans le dock Import : Scène → Script d'import → ce fichier.

func _post_import(scene: Node) -> Object:
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s) as BaseMaterial3D
			if mat != null and mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR:
				mat.vertex_color_use_as_albedo = true
	return scene
