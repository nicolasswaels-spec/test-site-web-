extends Node3D
## Habitant qui donne une quête (npc_quests.gd, classeur : onglet Quêtes, tableau npc_quests). Posé par pois.gd
## (lieu « npc_quest », clairière de nq.clear_r m sans monstre ni arbre). Aucun PV, aucune collision, dans aucun
## groupe de créature. Modèle selon la colonne « Modèle » : voyageur (le voyageur encapuchonné, teinté), ronceux,
## champignard, chat (chat mousse), faon. Au-dessus : son nom et « ! » (quête à prendre ; grisé si le rang de
## réputation ne suffit pas) ou « ? » (objectif rempli). E / X à nq.talk_r m : DISCUTER (dialogue_ui.gd).

const AD = preload("res://scripts/adventure_data.gd")
const Mats = preload("res://scripts/mats.gd")
const Variants = preload("res://scripts/variants.gd")
const NQ = preload("res://scripts/npc_quests.gd")

const MODELS := {
	"voyageur": ["res://assets/characters/traveler.glb", 1.0, "Idle"],
	"ronceux": ["res://assets/creatures/bramble.glb", 1.3, "Idle"],
	"champignard": ["res://assets/creatures/champignard.glb", 1.4, ""],
	"chat": ["res://assets/creatures/moss.glb", 1.0, ""],
	"faon": ["res://assets/creatures/fawn.glb", 1.0, ""],
}
const PORTRAITS := {"voyageur": "res://assets/ui/npc_traveler.png", "ronceux": "res://assets/ui/bestiary/bramble.png",
	"champignard": "res://assets/ui/bestiary/champi.png", "chat": "res://assets/ui/bestiary/moss.png", "faon": "res://assets/ui/bestiary/fawn.png"}

var quest_id := ""
var d: Dictionary
var pivot: Node3D
var model: Node3D
var label: Label3D
var mark: Label3D
var yaw := 0.0
var _t := 0.0
var _bob := 0.0


func setup(id: String) -> void:
	quest_id = id
	d = NQ.def(id)


func _ready() -> void:
	add_to_group("npc_talk")
	if d.is_empty():
		return
	pivot = Node3D.new()
	add_child(pivot)
	var m: Array = MODELS.get(String(d["model"]), MODELS["voyageur"])
	if ResourceLoader.exists(m[0]):
		model = (load(m[0]) as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(model, m[0])
		var k: float = m[1]
		if d["model"] == "ronceux":
			k *= float(AD.V["bramble.scale"])
		model.scale = Vector3.ONE * k
		model.rotation.y = PI   # les modèles regardent vers +Z
		pivot.add_child(model)
		if d["model"] == "voyageur":   # comme l'avatar du joueur : seulement le corps, la cape et le chapeau
			for mi in model.find_children("*", "MeshInstance3D", true, false):
				mi.visible = mi.get_parent() is Skeleton3D or mi.name.ends_with("_Cape") or mi.name.ends_with("_Hat")
		Variants.tint(model, Color(String(d["color"])))
		var found := model.find_children("*", "AnimationPlayer", true, false)
		if found.size() > 0 and m[2] != "" and (found[0] as AnimationPlayer).has_animation(m[2]):
			var ap := found[0] as AnimationPlayer
			ap.get_animation(m[2]).loop_mode = Animation.LOOP_LINEAR
			ap.play(m[2], 0.0, 0.8)
		elif m[2] == "":
			_bob = 1.0   # modèle sans animation : léger balancement
	var h := 2.35 if d["model"] in ["voyageur", "ronceux"] else 1.7
	label = _text(String(d["npc"]), 38, Color(1.0, 0.92, 0.7))
	label.position.y = h
	mark = _text("!", 110, Color(1.0, 0.85, 0.3))
	mark.position.y = h + 0.45


func _text(t: String, size: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = size
	l.pixel_size = 0.003
	l.outline_size = 10
	l.modulate = c
	l.outline_modulate = Color(0.05, 0.04, 0.03, 0.9)
	add_child(l)
	return l


func _process(delta: float) -> void:
	if d.is_empty():
		return
	_t += delta
	var sc := get_tree().current_scene
	var p: Node3D = null
	if sc and sc.get("players") and not sc.players.is_empty():
		p = sc.players[0]
	if p and p.global_position.distance_to(global_position) < 12.0:
		var dv := p.global_position - global_position
		yaw = lerp_angle(yaw, atan2(-dv.x, -dv.z), clampf(delta * 3.0, 0.0, 1.0))
	pivot.rotation.y = yaw
	if _bob > 0.0 and model:
		model.position.y = 0.04 * sin(_t * 2.0)
	var mk := NQ.marker(d, p)
	mark.visible = mk != ""
	mark.text = "?" if mk == "?" else "!"
	mark.modulate = Color(0.6, 0.6, 0.65, 0.8) if mk == "!rank" else Color(1.0, 0.85, 0.3)
	mark.position.y = label.position.y + 0.45 + 0.08 * sin(_t * 3.0)


func reach() -> float:
	return float(AD.V["nq.talk_r"])


func verb(_p) -> String:
	return "DISCUTER"


func interact(p) -> void:
	if p and p.hud:
		p.hud.open_dialogue(p, self)


## Pour la page de dialogue.
func npc_name() -> String:
	return String(d.get("npc", ""))


func portrait() -> String:
	return String(PORTRAITS.get(String(d.get("model", "")), ""))


func tint() -> Color:
	return Color(String(d.get("color", "#FFFFFF")))
