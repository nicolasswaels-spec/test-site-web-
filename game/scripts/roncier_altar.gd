extends Node3D
## Autel du GRAND RONCIER (pois.gd, lieu « roncier ») : un nid de ronces sèches autour d'un creux en forme de
## cœur. Avec le CŒUR DE RONCEUX APAISÉ (quête « Un ronceux qui a du cœur », étape 2) : POSER LE CŒUR APAISÉ
## -> le cœur s'y loge et brille en vert, les ronces se couvrent de mûres ; quête validée (MÛRE, XP).
## Sinon : EXAMINER (texte rc.altar_empty). Une fois la quête finie, le cœur reste en place.

const AD = preload("res://scripts/adventure_data.gd")
const RQ = preload("res://scripts/ronceux_quest.gd")
const Items = preload("res://scripts/items.gd")

var heart: MeshInstance3D
var light: OmniLight3D
var berries: Node3D
var _t := 0.0


func _ready() -> void:
	add_to_group("npc_talk")
	heart = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.32
	sm.height = 0.6
	heart.mesh = sm
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.3, 0.75, 0.35)
	hm.emission_enabled = true
	hm.emission = Color(0.4, 1.0, 0.5)
	hm.emission_energy_multiplier = 1.6
	heart.material_override = hm
	heart.position = Vector3(0, 1.35, 0)
	add_child(heart)
	light = OmniLight3D.new()
	light.light_color = Color(0.45, 1.0, 0.55)
	light.light_energy = 2.4
	light.omni_range = 10.0
	light.position = Vector3(0, 1.8, 0)
	add_child(light)
	berries = get_parent().get_node_or_null("Berries")
	_sync()


func _sync() -> void:
	var placed := RQ.step() >= 3
	heart.visible = placed
	light.visible = placed
	if berries:
		berries.visible = placed


func _process(delta: float) -> void:
	_t += delta
	if heart.visible:
		heart.scale = Vector3.ONE * (1.0 + 0.06 * sin(_t * 3.0))
		light.light_energy = 2.2 + 0.6 * sin(_t * 3.0)


func reach() -> float:
	return 3.4


func verb(p) -> String:
	if RQ.step() == 2 and Items.count(p, RQ.CALM) > 0:
		return "POSER LE CŒUR APAISÉ"
	return "EXAMINER L'AUTEL"


func interact(p) -> void:
	if p == null or p.hud == null:
		return
	if RQ.step() == 2 and Items.count(p, RQ.CALM) > 0:
		var res := RQ.place_heart(p)
		if res.is_empty():
			return
		_sync()
		Sfx.play("coin", 0.0, 0.9)
		p.hud.show_center("UN RONCEUX QUI A DU CŒUR", String(AD.V["rc.altar_done"]) + "\nQuête terminée · +%d XP" % int(res[2]), 5.0)
		var sc := get_tree().current_scene
		if sc and sc.has_method("save_now"):
			sc.save_now()
	elif RQ.step() >= 3:
		p.hud.show_center("LE GRAND RONCIER", "Le cœur apaisé bat doucement au milieu des ronces en fleurs.", 3.0)
	else:
		p.hud.show_center("L'AUTEL DU GRAND RONCIER", String(AD.V["rc.altar_empty"]), 3.5)
