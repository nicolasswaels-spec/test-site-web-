extends Node3D
## Élément récoltable de la forêt (aventure) : quelques arbres, rochers et buissons au dessin bien
## particulier, posés par world_stream.gd (pas tous : réglages dans le classeur, onglet
## « Créations & ressources »).
##  - bouleau lunaire  -> écorce lunaire   (écorce argentée qui pèle, sève turquoise)
##  - rocher de braise -> minerai de braise (veines orange luisantes)
##  - buisson d'aurore -> fleur d'aurore    (grosses fleurs roses et dorées)
## Tant qu'il est récoltable : petites lueurs qui montent et une lumière douce. On s'approche,
## la touche d'action s'affiche (E / X) ; récolté, il s'éteint (et le buisson se referme) jusqu'à
## ce que le délai de repousse soit écoulé (main.harvested : clé de l'élément -> heure de repousse,
## en temps réel, enregistrée par save_game.gd).

const AD = preload("res://scripts/adventure_data.gd")
const Mats = preload("res://scripts/mats.gd")
const KINDS := {
	"bark": {"model": "res://assets/props/moon_birch.glb", "res": "bark", "reach": 3.2, "light": Color(0.4, 1.0, 0.9),
		"verb": "PRÉLEVER DE L'ÉCORCE", "rot": true},
	"ore": {"model": "res://assets/props/ember_rock.glb", "res": "ore", "reach": 2.9, "light": Color(1.0, 0.55, 0.2),
		"verb": "EXTRAIRE DU MINERAI", "rot": true},
	"flower": {"model": "res://assets/props/dawn_bush.glb", "res": "flower", "reach": 2.4, "light": Color(1.0, 0.6, 0.75),
		"verb": "CUEILLIR DES FLEURS", "rot": true},
}

var stream
var kind := "bark"
var home := Vector3.ZERO
var key := ""             # identifiant stable (même endroit à chaque génération)
var model: Node3D
var meshes: Array[MeshInstance3D] = []
var spent_mats := {}      # maillage -> matériau « éteint »
var sparkle: CPUParticles3D
var glow: OmniLight3D
var ready_now := true


func _ready() -> void:
	var d: Dictionary = KINDS[kind]
	key = "%s:%d:%d" % [kind, int(round(home.x)), int(round(home.z))]
	add_to_group("harvest")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	if ResourceLoader.exists(d["model"]):
		model = (load(d["model"]) as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(model, d["model"])
		model.rotation.y = rng.randf() * TAU
		model.scale = Vector3.ONE * rng.randf_range(0.9, 1.12)
		add_child(model)
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			meshes.append(mi)
			(mi as MeshInstance3D).visibility_range_end = 220.0
	# collisions (arbre : tronc ; rocher : sa forme ; buisson : on le traverse)
	if kind != "flower":
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body)
		var cs := CollisionShape3D.new()
		if kind == "bark":
			var cap := CylinderShape3D.new()
			cap.radius = 0.6
			cap.height = 6.0
			cs.shape = cap
			cs.position.y = 3.0
		else:
			var bx := BoxShape3D.new()
			bx.size = Vector3(1.8, 1.4, 1.8) * (model.scale.x if model else 1.0)
			cs.shape = bx
			cs.position.y = 0.6
		body.add_child(cs)
	# lueurs « récoltable »
	glow = OmniLight3D.new()
	glow.light_color = d["light"]
	glow.light_energy = 1.1
	glow.omni_range = 4.5
	glow.position.y = 1.2
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 50.0
	glow.distance_fade_length = 20.0
	add_child(glow)
	sparkle = CPUParticles3D.new()
	sparkle.amount = 14
	sparkle.lifetime = 2.2
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparkle.emission_sphere_radius = 0.9 if kind != "bark" else 1.4
	sparkle.direction = Vector3.UP
	sparkle.spread = 25.0
	sparkle.gravity = Vector3(0, 0.25, 0)
	sparkle.initial_velocity_min = 0.1
	sparkle.initial_velocity_max = 0.35
	sparkle.scale_amount_min = 0.6
	sparkle.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = (d["light"] as Color).lightened(0.3)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	sparkle.mesh = q
	sparkle.position.y = 1.0 if kind != "bark" else 2.0
	sparkle.visibility_range_end = 60.0
	add_child(sparkle)
	_set_ready(is_ready(), true)


func _main():
	return stream.get_parent() if stream else null


## Récoltable maintenant ? (délai de repousse écoulé)
func is_ready() -> bool:
	var main = _main()
	if main == null or main.get("harvested") == null:
		return true
	return Time.get_unix_time_from_system() >= float(main.harvested.get(key, 0.0))


func reach() -> float:
	return KINDS[kind]["reach"]


func verb() -> String:
	return KINDS[kind]["verb"]


var _check_t := 0.0

func _process(delta: float) -> void:
	# repousse (vérifiée de temps en temps)
	if ready_now:
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.5
		if is_ready():
			_set_ready(true)


## Récolte : ressource ajoutée au joueur, l'élément s'éteint jusqu'à la repousse.
func harvest(by: Node3D) -> void:
	if not ready_now:
		return
	var res: String = KINDS[kind]["res"]
	var lo := int(AD.V["harvest.%s.min" % kind])
	var hi := int(AD.V["harvest.%s.max" % kind])
	var n := randi_range(lo, hi)
	var got: int = by.add_resource(res, n) if by.has_method("add_resource") else 0
	var main = _main()
	if main:
		main.harvested[key] = Time.get_unix_time_from_system() + float(AD.V["harvest.%s.regrow" % kind])
	_set_ready(false)
	var Items = load("res://scripts/items.gd")
	var item: Dictionary = Items.LIST[res]
	if by.get("hud") and by.hud:
		by.hud.flash_message(("+%d %s" % [got, String(item["name"]).to_lower()]) if got > 0 else "Sac plein")
	Sfx.play_3d("equip" if kind == "flower" else "hit", global_position, -4.0, 1.5 if kind == "flower" else 0.9)
	# petit nuage de particules
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 22
	burst.lifetime = 0.9
	burst.explosiveness = 1.0
	burst.spread = 80.0
	burst.direction = Vector3.UP
	burst.initial_velocity_min = 1.5
	burst.initial_velocity_max = 3.0
	burst.gravity = Vector3(0, -4.0, 0)
	burst.mesh = sparkle.mesh
	burst.position = Vector3(0, 1.0, 0) if kind != "bark" else Vector3(0, 1.4, 0)
	add_child(burst)
	get_tree().create_timer(1.5).timeout.connect(burst.queue_free)


func _set_ready(r: bool, first := false) -> void:
	ready_now = r
	glow.visible = r
	sparkle.emitting = r
	for mi in meshes:
		if r:
			mi.material_override = null
		else:
			if not spent_mats.has(mi):
				var src := mi.get_active_material(0)
				var dm: Material = src.duplicate() if src else StandardMaterial3D.new()
				if dm is StandardMaterial3D:
					var sm := dm as StandardMaterial3D
					sm.emission_enabled = false
					sm.albedo_color = sm.albedo_color * Color(0.55, 0.55, 0.6)
				spent_mats[mi] = dm
			mi.material_override = spent_mats[mi]
	if model and kind == "flower":
		# buisson cueilli : il se referme un peu
		var k := 1.0 if r else 0.78
		if first:
			model.scale.y = model.scale.x * k
		else:
			create_tween().tween_property(model, "scale:y", model.scale.x * k, 0.4)
