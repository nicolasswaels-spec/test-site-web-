extends RefCounted
## Flash d'impact : les maillages d'une créature touchée s'éclairent un court instant (classeur feel.hit_flash,
## durée en secondes ; 0 = désactivé). Ne touche qu'aux maillages sans surcouche (material_overlay vide).

const AD = preload("res://scripts/adventure_data.gd")
static var _mat: StandardMaterial3D


static func _material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.albedo_color = Color(1.0, 0.92, 0.8, 0.55)
	return _mat


static func flash(node) -> void:
	var dur := float(AD.V.get("feel.hit_flash", 0.07))
	if dur <= 0.0 or node == null or not is_instance_valid(node) or not (node is Node) or not (node as Node).is_inside_tree():
		return
	var n := node as Node
	var meshes: Array = n.get_meta("_hf_meshes") if n.has_meta("_hf_meshes") else []
	if meshes.is_empty():
		for m in n.find_children("*", "MeshInstance3D", true, false):
			meshes.append(m)
		n.set_meta("_hf_meshes", meshes)
	var mat := _material()
	var lit: Array = []
	for m in meshes:
		if is_instance_valid(m) and (m as MeshInstance3D).material_overlay == null:
			(m as MeshInstance3D).material_overlay = mat
			lit.append(m)
	if lit.is_empty():
		return
	n.get_tree().create_timer(dur, false).timeout.connect(func():
		for m in lit:
			if is_instance_valid(m) and (m as MeshInstance3D).material_overlay == mat:
				(m as MeshInstance3D).material_overlay = null)
