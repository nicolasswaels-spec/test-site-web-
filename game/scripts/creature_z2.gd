extends "res://scripts/creature_beast.gd"
## Monstres de la ZONE 2 (volcanique) : SLIME DE LAVE (lavaslime), LIMULE DE BRAISE (limule), RONCEUX CALCINÉ
## (charred), DRAGONNET DE MAGMA (magmadrake). 2 variantes chacun (teinte, ressource commune propre), une ressource
## rare par famille. Réglages : classeur, onglet Monstres (sections ZONE 2), niveaux AD.BEAST_LEVELS[kind].
## Comportement repris du loup-garou (creature_beast.gd) : coup au contact + ruée annoncée (accroupi).
## Modèles GRATUITS (CC0, dépôt oosawak/cc0-monsters) animés par squelette : Idle / Walk / Attack / Die.
## Ils ne sont pas dans le style du jeu (demande de l'utilisateur : « même si ça ne correspond pas »).

## file : assets/creatures/z2/<file>.glb ; scale : ramène le modèle à ~1 m (puis × taille du niveau) ;
## dz : recentre le modèle (en unités du modèle) ; hide : maillages à masquer (ombre plate, sol) ; glow : lueur.
const MODELS := {
	"lavaslime": {"file": "slime", "scale": 0.385, "idle": "IDLE", "walk": "ROAM", "attack": "Attack", "die": "",
		"hide": ["Plane"], "glow": 0.6, "box": Vector3(1.0, 0.9, 1.0)},
	"limule": {"file": "limule", "scale": 0.12, "dz": 2.84, "idle": "Idle", "walk": "Forward", "attack": "Attack.000",
		"die": "OnBack", "hide": ["Plane"], "glow": 0.35, "box": Vector3(0.45, 0.2, 1.0)},
	"charred": {"file": "forest_monster", "scale": 0.0286, "idle": "Idle", "walk": "Walk", "attack": "Attack",
		"die": "Dying", "hide": [], "glow": 0.3, "box": Vector3(0.4, 1.0, 0.4)},
	"magmadrake": {"file": "dragon", "scale": 1.39, "idle": "Idle", "walk": "Walk", "attack": "Attack", "die": "Die",
		"hide": [], "glow": 0.22, "box": Vector3(0.45, 0.8, 1.2)},
}
static var _mats := {}   # [kind, variante, matériau] -> matériau teinté et lumineux

var ap: AnimationPlayer
var clip := ""


static func is_z2(k: String) -> bool:
	return MODELS.has(k)


func _build_model() -> void:
	var d: Dictionary = MODELS[kind]
	var path := "res://assets/creatures/z2/%s.glb" % d["file"]
	if not ResourceLoader.exists(path):
		return
	model = (load(path) as PackedScene).instantiate() as Node3D
	model.rotation.y = MODEL_YAW
	var sc: float = d["scale"]
	model.scale = Vector3.ONE * sc
	model.position.z = -float(d.get("dz", 0.0)) * sc
	pivot.add_child(model)
	var col := Variants.color(kind, variant)
	var glow: float = d["glow"]
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if String(m3.name) in d["hide"]:
			m3.visible = false
			continue
		m3.visibility_range_end = 140.0
		if m3.mesh == null:
			continue
		for si in m3.mesh.get_surface_count():
			var src := m3.get_active_material(si)
			var key := "%s_%d_%d" % [kind, variant, src.get_instance_id() if src else 0]
			if not _mats.has(key):
				var nm: StandardMaterial3D = (src as StandardMaterial3D).duplicate() if src is StandardMaterial3D else StandardMaterial3D.new()
				nm.albedo_color = Color(nm.albedo_color.r * col.r, nm.albedo_color.g * col.g, nm.albedo_color.b * col.b)
				nm.roughness = 0.75
				nm.emission_enabled = true
				nm.emission = Color(1.0, 0.38, 0.08) * col.r
				nm.emission_energy_multiplier = glow
				_mats[key] = nm
			m3.set_surface_override_material(si, _mats[key])
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		ap = aps[0]
		for c in [d["idle"], d["walk"]]:
			if ap.has_animation(c):
				ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR
		_play(d["idle"], 1.0)
		ap.seek(rng.randf() * 1.0, true)   # pas tous synchrones


func _custom_shape(cs: CollisionShape3D) -> bool:
	var bx := BoxShape3D.new()
	var b: Vector3 = MODELS[kind]["box"]
	bx.size = b * size
	cs.shape = bx
	cs.position.y = b.y * size * 0.5
	return true


func _reach() -> float:
	return P("claw_range") * maxf(0.6, size / 2.0)


func _play(c: String, spd: float) -> void:
	if ap == null or c == "" or not ap.has_animation(c):
		return
	ap.speed_scale = spd
	if clip != c:
		clip = c
		ap.play(c, 0.15)


func _animate(anim: String, delta: float) -> void:
	super._animate(anim, delta)   # écrasement / inclinaison (on voit venir la ruée)
	var d: Dictionary = MODELS[kind]
	match anim:
		"walk":
			_play(d["walk"], 1.0)
		"run":
			_play(d["walk"], 1.8)
		"rush":
			_play(d["walk"], 2.6)
		"claw", "rear":
			_play(d["attack"], 1.3)
		"crouch":
			_play(d["idle"], 2.5)
		_:
			_play(d["idle"], 1.0)


func _die(by: Node3D = null) -> void:
	super._die(by)
	var c: String = MODELS[kind]["die"]
	if ap and c != "" and ap.has_animation(c):
		ap.get_animation(c).loop_mode = Animation.LOOP_NONE
		clip = c
		ap.speed_scale = 1.0
		ap.play(c, 0.1)
