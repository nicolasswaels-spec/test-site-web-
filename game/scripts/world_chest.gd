extends Node3D
## Coffre de la forêt (aventure), posé au hasard par world_stream.gd (classeur, onglet « Coffres »).
## Rareté tirée une fois par emplacement (AD.CHESTS) : COMMUN (feuilles de chat mousse), RARE (écorces lunaires),
## LÉGENDAIRE (potions de soin). On l'ouvre avec E / X (même mécanique que les récoltes : groupe « harvest »,
## ready_now / reach() / verb() / harvest()). Ouvert : couvercle, rayon de lumière de sa couleur, butin dans
## l'inventaire (notification à droite) et expérience ; il disparaît puis revient après chest.respawn secondes
## (main.harvested : clé -> heure de retour, enregistrée).

const AD = preload("res://scripts/adventure_data.gd")
const Mats = preload("res://scripts/mats.gd")
const Prog = preload("res://scripts/progression.gd")
const MODEL := "res://assets/chests/chest.glb"
const MODEL_GOLD := "res://assets/chests/chest_gold.glb"
const COLORS := {"common": Color(0.75, 0.95, 0.7), "rare": Color(0.35, 0.65, 1.0), "legendary": Color(1.0, 0.72, 0.2)}

var stream
var home := Vector3.ZERO
var rarity := "common"
var kind := "chest"       # (groupe « harvest » : la quête cherche kind == "bark")
var key := ""
var ready_now := true
var model: Node3D
var lid: Node3D
var glow: OmniLight3D
var sparkle: CPUParticles3D
var body: StaticBody3D


static func def(id: String) -> Dictionary:
	for c in AD.CHESTS:
		if c["id"] == id:
			return c
	return AD.CHESTS[0]


## Rareté d'après un tirage entre 0 et 1 (chances du classeur).
static func pick_rarity(x: float) -> String:
	var acc := 0.0
	for c in AD.CHESTS:
		acc += float(c["chance"])
		if x < acc:
			return c["id"]
	return AD.CHESTS[AD.CHESTS.size() - 1]["id"]


func _ready() -> void:
	key = "chest:%d:%d" % [int(round(home.x)), int(round(home.z))]
	add_to_group("harvest")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var path := MODEL_GOLD if rarity == "legendary" else MODEL
	model = (load(path) as PackedScene).instantiate() as Node3D
	Mats.fix_glb_textures(model, path)
	model.scale = Vector3.ONE * (1.3 if rarity == "legendary" else 1.15)
	model.rotation.y = rng.randf() * TAU
	add_child(model)
	lid = model.find_child("*_lid", true, false)
	if rarity == "rare":   # coffre bleuté
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			var src = (mi as MeshInstance3D).get_active_material(0)
			if src is StandardMaterial3D:
				var mat := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				mat.albedo_color = Color(0.7, 0.85, 1.25)
				(mi as MeshInstance3D).material_override = mat
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.3, 1.0, 0.95) * model.scale.x / 1.15
	cs.shape = bs
	cs.position.y = 0.5
	cs.rotation.y = model.rotation.y
	body.add_child(cs)
	var col: Color = COLORS.get(rarity, Color.WHITE)
	glow = OmniLight3D.new()
	glow.light_color = col
	glow.light_energy = 1.3
	glow.omni_range = 4.5
	glow.position.y = 1.3
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 50.0
	glow.distance_fade_length = 20.0
	add_child(glow)
	sparkle = CPUParticles3D.new()
	sparkle.amount = 12
	sparkle.lifetime = 2.0
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparkle.emission_sphere_radius = 0.7
	sparkle.direction = Vector3.UP
	sparkle.spread = 20.0
	sparkle.gravity = Vector3(0, 0.3, 0)
	sparkle.initial_velocity_min = 0.1
	sparkle.initial_velocity_max = 0.3
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = col.lightened(0.3)
	q.material = m
	sparkle.mesh = q
	sparkle.position.y = 0.9
	sparkle.visibility_range_end = 60.0
	add_child(sparkle)
	_set_ready(is_ready())


func _main():
	return stream.get_parent() if stream else null


func is_ready() -> bool:
	var main = _main()
	if main == null or main.get("harvested") == null:
		return true
	return Time.get_unix_time_from_system() >= float(main.harvested.get(key, 0.0))


func reach() -> float:
	return float(AD.V["chest.reach"])


func verb() -> String:
	return "OUVRIR LE COFFRE"


func _set_ready(v: bool) -> void:
	ready_now = v
	visible = v
	body.collision_layer = 1 if v else 0
	if v:
		scale = Vector3.ONE
		if lid:
			lid.rotation.x = 0.0


var _check_t := 0.0

func _process(delta: float) -> void:
	if ready_now:
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 1.0
		if is_ready():
			_set_ready(true)


## Ouverture : butin + expérience, puis le coffre disparaît jusqu'à son retour.
func harvest(by: Node3D) -> void:
	if not ready_now:
		return
	ready_now = false
	var d := def(rarity)
	var main = _main()
	if main:
		main.harvested[key] = Time.get_unix_time_from_system() + float(AD.V["chest.respawn"])
	var Items = load("res://scripts/items.gd")
	var n := randi_range(int(d["min"]), int(d["max"]))
	n = int(round(n * Prog.loot_mult()))   # CHANCE (eau)
	var before: int = Items.count(by, d["item"])
	Items.add(by, d["item"], n)
	var got: int = Items.count(by, d["item"]) - before
	var xp: int = Prog.add_xp(int(d["xp"]))
	if by.get("hud") and by.hud:
		if got > 0:
			by.hud.loot_toast(d["item"], got, "COFFRE %s" % d["name"])
		by.hud.flash_message("Coffre %s ouvert%s" % [String(d["name"]).to_lower(), ("  ·  +%d XP" % xp) if xp > 0 else ""])
	Sfx.play("win" if rarity == "legendary" else "coin", -2.0)
	if lid:
		create_tween().tween_property(lid, "rotation:x", deg_to_rad(-110.0), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var col: Color = COLORS.get(rarity, Color.WHITE)
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 0.3
	cm.height = 8.0
	beam.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(col.r, col.g, col.b, 0.5)
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = 4.5
	add_child(beam)
	var tw := beam.create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(m, "albedo_color:a", 0.0, 1.2)
	tw.tween_callback(beam.queue_free)
	var gone := create_tween()
	gone.tween_interval(2.6)
	gone.tween_property(self, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	gone.tween_callback(func(): _set_ready(false))
