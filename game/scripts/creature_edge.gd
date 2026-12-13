extends "res://scripts/creature_beast.gd"
## Monstres des BORDS DE LA ZONE 1 (haut niveau) : ARBRE ANCIEN (sylvan), DIABLOTIN (imp), SPECTRE DES BRUMES (wraith).
## 2 variantes chacun (ressource commune propre), une ressource rare par famille. Réglages : classeur, onglet Monstres
## (sections BORDS DE LA ZONE 1), niveaux AD.BEAST_LEVELS[kind] (1 à 60), zones et apparitions : onglet Zones.
## Comportement repris du loup-garou (creature_beast.gd) : coup au contact + ruée annoncée (accroupi).
## Modèles GRATUITS (CC0) : pack « Cute Animated Monsters » de Quaternius (assets/creatures/edge/, FBX + texture),
## animés par squelette : Idle / Walk / Bite_Front / Death / HitRecieve.

## files : modèle par variante (le diablotin et le spectre changent de modèle) ; tex : teinte appliquée en plus ;
## hover : flotte au-dessus du sol (m, × taille) ; glow : lueur (spectres) ; box : collision (× taille).
const MODELS := {
	"sylvan": {"files": ["Tree", "Tree"], "hover": 0.0, "glow": 0.0, "box": Vector3(0.8, 1.0, 0.8)},
	"imp": {"files": ["GreenDemon", "Demon"], "hover": 0.0, "glow": 0.0, "box": Vector3(0.8, 0.95, 0.8)},
	"wraith": {"files": ["Ghost", "Skull"], "hover": 0.35, "glow": 0.25, "box": Vector3(0.8, 1.0, 0.8)},
}
const PFX := "MonsterArmature|"
static var _mats := {}   # [kind, variante, fichier] -> matériau texturé (teinté)
static var _fit := {}    # fichier -> [échelle pour 1 m de haut, décalage vertical, centre x, centre z]

var ap: AnimationPlayer
var clip := ""
var bob := 0.0


static func is_edge(k: String) -> bool:
	return MODELS.has(k)


static func model_path(k: String, v: int) -> String:
	var fl: Array = MODELS[k]["files"]
	return "res://assets/creatures/edge/%s.fbx" % fl[clampi(v, 1, fl.size()) - 1]


## Ramène le modèle (FBX, unités variables) à 1 m de haut, posé au sol et centré.
static func fit(inst: Node3D, file: String) -> void:
	if not _fit.has(file):
		var box := AABB()
		var first := true
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var xf := Transform3D()
			var nn: Node = mi
			while nn != inst and nn is Node3D:
				xf = (nn as Node3D).transform * xf
				nn = nn.get_parent()
			var b: AABB = xf * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		var k := 1.0 / maxf(box.size.y, 0.001)
		_fit[file] = [k, -box.position.y * k, -box.get_center().x * k, -box.get_center().z * k]
	var f: Array = _fit[file]
	inst.scale = Vector3.ONE * float(f[0])
	inst.position = Vector3(f[2], f[1], f[3])


## Habille le modèle de sa texture (le FBX ne l'embarque pas), teintée selon la variante.
static func dress(inst: Node3D, k: String, v: int, col: Color, glow: float) -> void:
	var file := model_path(k, v).get_file().get_basename()
	var key := "%s_%d" % [k, v]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		var tp := "res://assets/creatures/edge/%s_Texture.png" % file
		if ResourceLoader.exists(tp):
			m.albedo_texture = load(tp)
		m.albedo_color = col
		m.roughness = 0.8
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col.lightened(0.3)
			m.emission_energy_multiplier = glow
		_mats[key] = m
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		m3.visibility_range_end = 140.0
		if m3.mesh == null:
			continue
		for si in m3.mesh.get_surface_count():
			m3.set_surface_override_material(si, _mats[key])


func _build_model() -> void:
	var path := model_path(kind, variant)
	if not ResourceLoader.exists(path):
		return
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	model = Node3D.new()      # le modèle est tourné vers +Z, comme les autres
	model.rotation.y = MODEL_YAW
	model.add_child(inst)
	fit(inst, path.get_file().get_basename())
	pivot.add_child(model)
	dress(inst, kind, variant, Variants.color(kind, variant), float(MODELS[kind]["glow"]))
	var aps := inst.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		ap = aps[0]
		for c in ["Idle", "Walk", "Flying"]:
			if ap.has_animation(PFX + c):
				ap.get_animation(PFX + c).loop_mode = Animation.LOOP_LINEAR
		_play("Idle", 1.0)
		ap.seek(rng.randf() * 1.0, true)   # pas tous synchrones


func _custom_shape(cs: CollisionShape3D) -> bool:
	var bx := BoxShape3D.new()
	var b: Vector3 = MODELS[kind]["box"]
	bx.size = b * size
	cs.shape = bx
	cs.position.y = (b.y * 0.5 + float(MODELS[kind]["hover"])) * size
	return true


func _reach() -> float:
	return P("claw_range") * maxf(0.6, size / 2.0)


func _play(c: String, spd: float) -> void:
	if ap == null or c == "" or not ap.has_animation(PFX + c):
		return
	ap.speed_scale = spd
	if clip != c:
		clip = c
		ap.play(PFX + c, 0.15)


func _animate(anim: String, delta: float) -> void:
	super._animate(anim, delta)   # écrasement / inclinaison (on voit venir la ruée)
	var hv: float = MODELS[kind]["hover"]
	if hv > 0.0 and model and not dead:   # les spectres flottent
		bob += delta
		model.position.y = hv + sin(bob * 2.2) * 0.08
	match anim:
		"walk":
			_play("Walk", 1.0)
		"run":
			_play("Walk", 1.8)
		"rush":
			_play("Walk", 2.6)
		"claw", "rear":
			_play("Bite_Front", 1.3)
		"crouch":
			_play("Idle", 2.5)
		_:
			_play("Idle", 1.0)


func _die(by: Node3D = null) -> void:
	super._die(by)
	if ap and ap.has_animation(PFX + "Death"):
		ap.get_animation(PFX + "Death").loop_mode = Animation.LOOP_NONE
		clip = "Death"
		ap.speed_scale = 1.0
		ap.play(PFX + "Death", 0.1)
