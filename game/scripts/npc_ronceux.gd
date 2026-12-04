extends Node3D
## Le RONCEUX AU CŒUR (quête « Un ronceux qui a du cœur », ronceux_quest.gd) : PNJ au modèle de Ronceux, teinté
## (rc.npc_color), un cœur vert qui luit dans sa poitrine. Aucun PV, aucune collision, dans aucun groupe de
## créature : on ne peut ni le toucher ni le viser, et les monstres ne le ciblent pas. Posé par pois.gd (lieu
## « ronceux_pnj », clairière de rc.npc_clear m où rien n'apparaît). E / X à rc.talk_r m : DISCUTER (main.gd).
## Au-dessus de lui : « ! » (quête à prendre), « ? » (cœur de ronce à lui rendre).

const AD = preload("res://scripts/adventure_data.gd")
const Mats = preload("res://scripts/mats.gd")
const Variants = preload("res://scripts/variants.gd")
const RQ = preload("res://scripts/ronceux_quest.gd")
const Items = preload("res://scripts/items.gd")
const MODEL := "res://assets/creatures/bramble.glb"

var model: Node3D
var pivot: Node3D          # tourne vers le joueur (modèle + cœur)
var anim: AnimationPlayer
var label: Label3D
var mark: Label3D
var heart: OmniLight3D
var yaw := 0.0
var _t := 0.0


func _ready() -> void:
	add_to_group("npc_talk")
	pivot = Node3D.new()
	add_child(pivot)
	if ResourceLoader.exists(MODEL):
		model = (load(MODEL) as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(model, MODEL)
		model.scale = Vector3.ONE * float(AD.V["bramble.scale"]) * 1.3
		model.rotation.y = PI   # le modèle Meshy regarde vers +Z
		pivot.add_child(model)
		Variants.tint(model, Color(String(AD.V["rc.npc_color"])))
		var found := model.find_children("*", "AnimationPlayer", true, false)
		if found.size() > 0:
			anim = found[0]
			if anim.has_animation("Idle"):
				anim.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
				anim.play("Idle", 0.0, 0.7)
	heart = OmniLight3D.new()
	heart.light_color = Color(0.45, 1.0, 0.55)
	heart.light_energy = 1.6
	heart.omni_range = 4.0
	heart.position = Vector3(0, 1.15, -0.2)
	pivot.add_child(heart)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	core.mesh = sm
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.albedo_color = Color(0.55, 1.0, 0.6)
	core.material_override = cm
	core.position = Vector3(0, 1.1, -0.3)
	pivot.add_child(core)
	label = _text(String(AD.V["rc.npc_name"]), 40, Color(0.7, 1.0, 0.75))
	label.position.y = 2.45
	mark = _text("!", 110, Color(1.0, 0.85, 0.3))
	mark.position.y = 2.9


func _text(t: String, size: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = size
	l.pixel_size = 0.003
	l.outline_size = 10
	l.modulate = c
	l.outline_modulate = Color(0.03, 0.06, 0.03, 0.9)
	add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	var sc := get_tree().current_scene
	var p: Node3D = null
	if sc and sc.get("players") and not sc.players.is_empty():
		p = sc.players[0]
	# regarde le joueur quand il approche
	if p and p.global_position.distance_to(global_position) < 12.0:
		var d := p.global_position - global_position
		yaw = lerp_angle(yaw, atan2(-d.x, -d.z), clampf(delta * 3.0, 0.0, 1.0))
	pivot.rotation.y = yaw
	heart.light_energy = 1.3 + 0.5 * sin(_t * 2.2)
	var st := RQ.step()
	mark.visible = st == 0 or (st == 1 and p != null and Items.count(p, RQ.HEART) > 0)
	mark.text = "!" if st == 0 else "?"
	mark.position.y = 2.9 + 0.08 * sin(_t * 3.0)


func reach() -> float:
	return float(AD.V["rc.talk_r"])


func verb(_p) -> String:
	return "DISCUTER"


func interact(p) -> void:
	if p and p.hud:
		p.hud.open_dialogue(p, self)
