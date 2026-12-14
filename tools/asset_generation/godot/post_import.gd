@tool
extends EditorScenePostImport
# Replaces every surface material with res://assets/materials/<set>/<material name>.tres when one exists.

const ROOT := "res://assets/materials"

func _post_import(scene: Node) -> Object:
	var lib := {}
	for set_name in DirAccess.get_directories_at(ROOT):
		for f in DirAccess.get_files_at(ROOT + "/" + set_name):
			if f.ends_with(".tres"):
				lib[f.get_basename()] = ROOT + "/" + set_name + "/" + f
	_walk(scene, lib)
	return scene

func _walk(n: Node, lib: Dictionary) -> void:
	if n is MeshInstance3D and n.mesh:
		if n.get_child_count() > 0 and n.get_child(0) is StaticBody3D:  # '-col' meshes are collision only
			n.mesh = null
			return
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m and lib.has(m.resource_name):
				n.mesh.surface_set_material(i, load(lib[m.resource_name]))
	for c in n.get_children():
		_walk(c, lib)
