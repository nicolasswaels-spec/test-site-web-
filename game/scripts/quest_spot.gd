extends Node3D
## Repère lumineux d'une quête des habitants (npc_quests.gd) : lieu à EXAMINER (type « explore ») ou FAILLE DE
## BRAISE à franchir (type « zone2 »). Colonne de lumière dorée + « ? » ; E / X à nq.spot_r m. Présent seulement
## tant que la quête est en cours (main.gd : _update_quest_spots).

const AD = preload("res://scripts/adventure_data.gd")
const NQ = preload("res://scripts/npc_quests.gd")

var quest_id := ""
var kind := "explore"
var mark: Label3D
var beam: MeshInstance3D
var _t := 0.0


func setup(id: String, k: String) -> void:
	quest_id = id
	kind = k


func _ready() -> void:
	add_to_group("npc_talk")
	var col := Color(0.35, 0.95, 0.88) if kind == "echo" else (Color(1.0, 0.85, 0.35) if kind in ["explore", "part"] else Color(1.0, 0.45, 0.12))
	beam = MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.5
	cy.bottom_radius = 0.9
	cy.height = 14.0
	cy.cap_top = false
	cy.cap_bottom = false
	beam.mesh = cy
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, 0.22)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.material_override = m
	beam.position.y = 7.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var li := OmniLight3D.new()
	li.light_color = col
	li.light_energy = 2.0
	li.omni_range = 7.0
	li.position.y = 1.2
	add_child(li)
	mark = Label3D.new()
	mark.text = "?"
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.font_size = 120
	mark.pixel_size = 0.004
	mark.outline_size = 12
	mark.modulate = col
	mark.outline_modulate = Color(0.1, 0.05, 0.0, 0.9)
	mark.no_depth_test = false
	mark.position.y = 2.6
	add_child(mark)


func _process(delta: float) -> void:
	_t += delta
	mark.position.y = 2.6 + 0.12 * sin(_t * 2.5)
	beam.rotation.y += delta * 0.5


func reach() -> float:
	return float(AD.V["nq.spot_r"])


func verb(_p) -> String:
	return "EXAMINER" if kind in ["explore", "part", "echo"] else "FRANCHIR LA FAILLE"


func interact(p) -> void:
	if kind == "echo":   # Le chant des sphères (echo_quest.gd) : pierre gravée, fresque
		var EQ = load("res://scripts/echo_quest.gd")
		var txt: String = EQ.examine(quest_id)
		if txt != "" and p:
			Sfx.play("orb_hit", -6.0, 0.7)
			Sfx.play("coin", -4.0, 1.1)
			var nxt: Array = EQ.target(p.get("main"))
			if p.hud:
				p.hud.show_center(String(EQ.def()["name"]), txt + ("\n\nProchaine étape : %s." % String(nxt[1]) if not nxt.is_empty() else ""), 8.0)
			if p.get("main") and p.main.has_method("save_now"):
				p.main.save_now()
			queue_free()
		return
	if kind == "part":   # fragment de recette (Sauver les villageois)
		var msg := NQ.examine_part(quest_id, p)
		if msg != "" and p:
			Sfx.play("coin", -2.0, 1.1)
			var i := int(quest_id.split("#")[1])
			if p.hud:
				p.hud.show_center(String(AD.V["wq.part%d_name" % i]), String(AD.V["wq.part_text"]) + "\n\n" + msg, 5.0)
			if p.get("main") and p.main.has_method("save_now"):
				p.main.save_now()
			queue_free()
		return
	var d := NQ.def(quest_id)
	if d.is_empty() or p == null:
		return
	if kind == "explore":
		if NQ.examine(quest_id):
			Sfx.play("coin", -2.0, 1.1)
			if p.hud:
				p.hud.show_center(String(d["spot_name"]), String(d["spot_text"]) + "\n\nRetourne voir %s." % NQ._cap(String(d["npc"])), 6.0)
			if p.get("main") and p.main.has_method("save_now"):
				p.main.save_now()
			queue_free()
	elif p.get("main") and p.main.has_method("travel_zone"):
		if p.hud:
			p.hud.confirm("LA FAILLE DE BRAISE", String(d["spot_text"]) + "\n\nFranchir la faille ? Tu arriveras dans la zone volcanique.", func(): p.main.travel_zone(2, p, true))
		else:
			p.main.travel_zone(2, p, true)
