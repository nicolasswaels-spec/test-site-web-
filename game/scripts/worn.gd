extends RefCounted
## Version « usée » d'une arme (début de l'aventure) : texture ternie et sale, cristal gris
## éteint, aucune émission. Les matériaux sont dupliqués (le modèle d'origine n'est pas touché).

const TEX := "res://assets/weapons/pistol_worn.jpg"


static func apply(n: Node, tex: Texture2D = null) -> void:
	if tex == null:
		tex = load(TEX)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.name.begins_with("sight_crystal"):
			mi.material_override = dull_crystal()
		elif mi.mesh:
			mi.material_override = null
			for i in mi.mesh.get_surface_count():
				var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
				if src == null:
					continue
				var m := src.duplicate() as StandardMaterial3D
				m.albedo_texture = tex
				m.albedo_color = Color(0.82, 0.85, 0.92)   # ternit et refroidit (moins orangé au soleil)
				m.emission_enabled = false
				m.roughness_texture = null
				m.roughness = 0.9
				m.metallic = minf(m.metallic, 0.25)
				m.metallic_specular = 0.2
				mi.set_surface_override_material(i, m)
	for c in n.get_children():
		apply(c, tex)


## Annule apply() : matériaux d'origine du modèle, cristal-viseur rallumé (matériau « crystal » de l'arme).
static func restore(n: Node, crystal: Material = null) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.name.begins_with("sight_crystal"):
			mi.material_override = crystal
		elif mi.mesh:
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, null)
	for c in n.get_children():
		restore(c, crystal)


## Cristal-viseur éteint : pierre grise opaque, sans lumière.
static func dull_crystal() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.37, 0.39)
	m.roughness = 0.95
	m.metallic = 0.0
	return m
