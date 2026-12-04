extends RefCounted
## Variantes des monstres (classeur, onglet Monstres, section VARIANTES) : 3 par type pour le Ronceux (bramble),
## le champignard (champi) et le sanglier-racine (boar) ; le loup-garou reste unique.
##  - <type>.vN.name / .color (teinte multipliée sur le modèle) / .weight (part des apparitions).
##  - Même XP et mêmes ressources ; les équipements sont répartis : butin « <monstre>.vN » (AD.LOOT).
##  - Les attaques propres à chaque variante sont dans creature_bramble / champignard / beast (variant).

const AD = preload("res://scripts/adventure_data.gd")
const KINDS := ["bramble", "champi", "boar"]
const LOOT_ID := {"bramble": "bramble", "champi": "champignard", "boar": "boar"}

static var _tinted := {}   # [matériau d'origine, couleur] -> matériau teinté (partagé entre monstres)


static func has(kind: String) -> bool:
	return AD.V.has("%s.v1.name" % kind)


static func count(kind: String) -> int:
	var n := 0
	while AD.V.has("%s.v%d.name" % [kind, n + 1]):
		n += 1
	return n


## Variante tirée au hasard selon les parts (1 si le type n'a pas de variantes).
static func pick(kind: String, rng: RandomNumberGenerator = null) -> int:
	var n := count(kind)
	if n <= 1:
		return 1
	var tot := 0.0
	for i in n:
		tot += maxf(0.0, float(AD.V["%s.v%d.weight" % [kind, i + 1]]))
	var x := (rng.randf() if rng else randf()) * tot
	for i in n:
		x -= maxf(0.0, float(AD.V["%s.v%d.weight" % [kind, i + 1]]))
		if x <= 0.0:
			return i + 1
	return n


static func vname(kind: String, v: int) -> String:
	return String(AD.V.get("%s.v%d.name" % [kind, v], AD.V.get(kind + ".name", kind)))


static func color(kind: String, v: int) -> Color:
	return Color(String(AD.V.get("%s.v%d.color" % [kind, v], "#FFFFFF")))


## Butin propre à la variante (équipements) : AD.LOOT["<monstre>.vN"].
static func loot(kind: String, v: int) -> Array:
	return AD.LOOT.get("%s.v%d" % [LOOT_ID.get(kind, kind), v], [])


## Teinte le modèle (couleur multipliée sur l'albedo de chaque matériau). Blanc : rien.
static func tint(model: Node, c: Color) -> void:
	if model == null or c.is_equal_approx(Color.WHITE):
		return
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for si in m3.mesh.get_surface_count():
			var src := m3.get_active_material(si)
			if not (src is BaseMaterial3D):
				continue
			var key := "%d_%s" % [src.get_instance_id(), c.to_html()]
			if not _tinted.has(key):
				var d := (src as BaseMaterial3D).duplicate() as BaseMaterial3D
				d.albedo_color = d.albedo_color * c
				if d.emission_enabled:
					d.emission = d.emission * c
				_tinted[key] = d
			m3.set_surface_override_material(si, _tinted[key])
