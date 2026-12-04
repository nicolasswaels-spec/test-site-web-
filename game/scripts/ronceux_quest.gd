extends RefCounted
## Quête secondaire « UN RONCEUX QUI A DU CŒUR » (classeur, onglet Quêtes : tableau des quêtes secondaires,
## ligne ronceux_coeur, et section « lieux et dialogues », clés rc.*). Donnée par le RONCEUX AU CŒUR (npc_ronceux.gd),
## pas par la sphère.
##  - étape 1 (state active, step 1) : rapporter un CŒUR DE RONCE (bramble_heart) au Ronceux ;
##  - étape 2 (step 2) : il le change en CŒUR DE RONCEUX APAISÉ (bramble_heart_calm), à poser sur l'autel du GRAND
##    RONCIER (pois.gd, roncier) ;
##  - autel : le cœur est posé, la quête est validée (Prog.claim_side : MÛRE + 300 XP).
## État dans Settings.side_quests["ronceux_coeur"] (sauvegardé avec les autres quêtes secondaires).

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const Items = preload("res://scripts/items.gd")

const ID := "ronceux_coeur"
const HEART := "bramble_heart"
const CALM := "bramble_heart_calm"


static func npc_pos() -> Vector3:
	return Vector3(float(AD.V["rc.npc_x"]), 0, float(AD.V["rc.npc_z"]))


static func roncier_pos() -> Vector3:
	return Vector3(float(AD.V["rc.roncier_x"]), 0, float(AD.V["rc.roncier_z"]))


static func state() -> String:
	return Prog.side_state(ID)


## 0 : pas acceptée · 1 : chercher un cœur · 2 : poser le cœur apaisé · 3 : terminée.
static func step() -> int:
	match state():
		"":
			return 0
		"active":
			return int(Settings.side_quests[ID].get("step", 1))
		_:
			return 3


static func pages(key: String) -> Array:
	return Array(String(AD.V[key]).split("|", false))


static func accept(p) -> bool:
	if not Prog.accept_side(ID, p):
		return false
	Settings.side_quests[ID]["step"] = 1
	if not Settings.quest_track.has(ID):
		Settings.quest_track[ID] = true   # suivie d'office (menu pause, onglet QUÊTES)
	return true


## Donne le cœur de ronce au Ronceux : il rend un cœur apaisé.
static func give_heart(p) -> bool:
	if step() != 1 or Items.count(p, HEART) < 1:
		return false
	Items.add(p, HEART, -1)
	Items.add(p, CALM, 1)
	Settings.side_quests[ID]["step"] = 2
	return true


## Pose le cœur apaisé sur l'autel : quête validée (MÛRE, XP). [rep, réserve, xp] ou [].
static func place_heart(p) -> Array:
	if step() != 2 or Items.count(p, CALM) < 1:
		return []
	Items.add(p, CALM, -1)
	Settings.side_quests[ID]["state"] = "done"
	var res := Prog.claim_side(ID, p)
	return res


## Texte du suivi (HUD, menu pause), avec la distance et la direction du prochain lieu.
static func track_text(p) -> String:
	var lines: Array[String] = []
	match step():
		0:
			lines.append("▸ Parle au Ronceux au cœur")
		1:
			var has := p != null and Items.count(p, HEART) > 0
			lines.append("%s Obtenir un cœur de ronce (Ronceux)   %d / 1" % ["✔" if has else "▸", 1 if has else 0])
			lines.append("%s Le rapporter au Ronceux au cœur%s" % ["▸" if has else "·", _where(p, npc_pos()) if has else ""])
		2:
			lines.append("✔ Cœur de ronce rapporté")
			lines.append("▸ Poser le cœur apaisé sur l'autel du Grand Roncier" + _where(p, roncier_pos()))
		3:
			lines.append("✔ Le Grand Roncier refleurit")
	return "\n".join(lines)


static func _where(p, to: Vector3) -> String:
	if p == null or not (p is Node3D):
		return ""
	var d := Vector2(to.x - p.global_position.x, to.z - p.global_position.z)
	if d.length() < 25.0:
		return "  (tout près)"
	var dirs := ["est", "sud-est", "sud", "sud-ouest", "ouest", "nord-ouest", "nord", "nord-est"]
	var a := fposmod(atan2(d.y, d.x), TAU)   # x vers l'est, z vers le sud
	return "  (%d m, %s)" % [int(d.length()), dirs[int(round(a / (TAU / 8.0))) % 8]]
