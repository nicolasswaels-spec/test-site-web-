extends RefCounted
## Quêtes des habitants (classeur, onglet Quêtes, tableau « npc_quests » : AD.NPC_QUESTS). Chaque quête est donnée
## par un PNJ posé dans le monde (npc_quest.gd, lieu « npc_quest » de pois.gd) et marquée sur la carte :
## « ! » doré (à prendre), « ! » gris (rang de réputation insuffisant), « ? » (objectif rempli : revenir le voir).
## Types :
##  - kill : vaincre `qty` monstres `target` (variante `variant`, 0 = toutes) ; compté par challenges.on_kill ;
##  - collect : rapporter `qty` objets `target` au PNJ (ils lui sont donnés) ;
##  - explore : aller au lieu (spot_x, spot_z), EXAMINER le repère lumineux (quest_spot.gd), revenir ;
##  - zone2 : franchir la FAILLE DE BRAISE (spot) : la quête se termine en arrivant dans la zone volcanique,
##    qui est débloquée (Settings.zone2_unlocked ; bouton VOYAGER de la sphère).
## État : Settings.side_quests[id] = {state: active / done / claimed, n: progression} (mêmes états que les quêtes
## de la sphère : Prog.accept_side / claim_side ; journal : quest_log.gd).

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const Items = preload("res://scripts/items.gd")

const MONSTER_NAMES := {"bramble": ["Ronceux", "bramble"], "champignard": ["Champignards", "champi"],
	"wolf": ["Loups-garous", ""], "boar": ["Sangliers", "boar"]}


static func defs() -> Array:
	return AD.NPC_QUESTS


static func def(id: String) -> Dictionary:
	for d in AD.NPC_QUESTS:
		if d["id"] == id:
			return d
	return {}


static func is_npc_quest(id: String) -> bool:
	return not def(id).is_empty()


static func state(id: String) -> String:
	return Prog.side_state(id)


static func npc_pos(d: Dictionary) -> Vector3:
	return Vector3(float(d["x"]), 0, float(d["z"]))


static func spot_pos(d: Dictionary) -> Vector3:
	return Vector3(float(d["spot_x"]), 0, float(d["spot_z"]))


## Index du rang de réputation requis (0 si vide ou inconnu).
static func rank_index(d: Dictionary) -> int:
	var n := String(d.get("rank", "")).to_upper()
	for i in AD.REPUTATION.size():
		if String(AD.REPUTATION[i][0]).to_upper() == n:
			return i
	return 0


static func rank_ok(d: Dictionary) -> bool:
	return Prog.rank() >= rank_index(d)


static func progress(id: String) -> int:
	return int(Settings.side_quests.get(id, {}).get("n", 0))


## Prête à rendre au PNJ : objectif rempli (state done) ou, pour « collect », les objets en poche.
static func ready(id: String, p) -> bool:
	var d := def(id)
	if d.is_empty():
		return false
	var st := state(id)
	if st == "done":
		return true
	return st == "active" and d["type"] == "collect" and p != null and Items.count(p, d["target"]) >= int(d["qty"])


## Repère d'un PNJ : "!" (à prendre), "!rank" (rang insuffisant), "?" (à rendre), "" (en cours ou terminée).
static func marker(d: Dictionary, p) -> String:
	var st := state(d["id"])
	if st == "":
		return "!" if rank_ok(d) else "!rank"
	if ready(d["id"], p):
		return "?"
	return ""


static func accept(id: String, p) -> bool:
	if not rank_ok(def(id)) or not Prog.accept_side(id, p):
		return false
	Settings.side_quests[id]["n"] = 0
	if not Settings.quest_track.has(id):
		Settings.quest_track[id] = true   # suivie d'office
	return true


## Monstre vaincu (challenges.on_kill) : avance les quêtes « kill » actives qui le visent.
static func on_kill(kind: String, variant := 0) -> void:
	for d in AD.NPC_QUESTS:
		if d["type"] != "kill" or d["target"] != kind or state(d["id"]) != "active":
			continue
		if int(d["variant"]) > 0 and int(d["variant"]) != variant:
			continue
		var n := progress(d["id"]) + 1
		Settings.side_quests[d["id"]]["n"] = n
		var hud = _hud()
		if n >= int(d["qty"]):
			Settings.side_quests[d["id"]]["state"] = "done"
			if hud:
				hud.show_center("OBJECTIF REMPLI", "%s\nRetourne voir %s." % [String(d["name"]), _cap(String(d["npc"]))], 3.5)
				Sfx.play("coin", -2.0, 1.3)
		elif hud and hud.has_method("show_notice"):
			hud.show_notice("%s : %d / %d" % [_cap(String(d["name"])), n, int(d["qty"])], 2.0)


## Rendre la quête au PNJ : objets rendus (collect), puis récompenses. [rep, réserve, xp] ou [].
static func turn_in(id: String, p) -> Array:
	var d := def(id)
	if not ready(id, p):
		return []
	if d["type"] == "collect" and state(id) == "active":
		Items.add(p, d["target"], -int(d["qty"]))
		Settings.side_quests[id]["state"] = "done"
	return Prog.claim_side(id, p)


## Repère d'une quête « explore » examiné : objectif rempli (retour au PNJ).
static func examine(id: String) -> bool:
	var d := def(id)
	if d.is_empty() or d["type"] != "explore" or state(id) != "active":
		return false
	Settings.side_quests[id]["state"] = "done"
	Settings.side_quests[id]["n"] = 1
	return true


## Arrivée dans la zone 2 par la faille : la quête est terminée et validée, la zone 2 débloquée.
static func arrived_zone2(p) -> Array:
	var out: Array = []
	for d in AD.NPC_QUESTS:
		if d["type"] == "zone2" and state(d["id"]) == "active":
			Settings.side_quests[d["id"]]["state"] = "done"
			Settings.side_quests[d["id"]]["n"] = 1
			out = Prog.claim_side(d["id"], p)
	Settings.zone2_unlocked = true
	return out


## Quêtes dont un repère de lieu doit être visible (explore / zone2 en cours) : [{id, pos, name, type}].
static func active_spots() -> Array:
	var out: Array = []
	for d in AD.NPC_QUESTS:
		if d["type"] in ["explore", "zone2"] and state(d["id"]) == "active":
			out.append({"id": d["id"], "pos": spot_pos(d), "name": String(d["spot_name"]), "type": d["type"]})
	return out


## Texte du suivi (HUD, menu pause).
static func track_text(id: String, p) -> String:
	var d := def(id)
	var st := state(id)
	var lines: Array[String] = []
	var npc := _cap(String(d["npc"]))
	if st == "claimed":
		return "✔ Terminée"
	match String(d["type"]):
		"kill":
			var n := mini(progress(id), int(d["qty"]))
			lines.append("%s %s   %d / %d" % ["✔" if st == "done" else "▸", String(d["goal"]), n, int(d["qty"])])
		"collect":
			var have := Items.count(p, d["target"]) if p else 0
			var ok := ready(id, p)
			lines.append("%s %s   %d / %d" % ["✔" if ok else "▸", String(d["goal"]), mini(have, int(d["qty"])), int(d["qty"])])
		"explore", "zone2":
			lines.append("%s %s%s" % ["✔" if st == "done" else "▸", String(d["goal"]), "" if st == "done" else where(p, spot_pos(d))])
	if ready(id, p):
		lines.append("▸ Retourne voir %s%s" % [npc, where(p, npc_pos(d))])
	return "\n".join(lines)


## Distance et direction d'un lieu (comme le Ronceux au cœur).
static func where(p, to: Vector3) -> String:
	if p == null or not (p is Node3D):
		return ""
	var d := Vector2(to.x - p.global_position.x, to.z - p.global_position.z)
	if d.length() > 5000.0:
		return ""   # autre zone
	if d.length() < 25.0:
		return "  (tout près)"
	var dirs := ["est", "sud-est", "sud", "sud-ouest", "ouest", "nord-ouest", "nord", "nord-est"]
	var a := fposmod(atan2(d.y, d.x), TAU)   # x vers l'est, z vers le sud
	return "  (%d m, %s)" % [int(d.length()), dirs[int(round(a / (TAU / 8.0))) % 8]]


static func pages(txt: String) -> Array:
	return Array(txt.split("|", false))


static func rewards_text(d: Dictionary) -> String:
	var t := "+%d réputation · +%d XP" % [int(d["rep"]), int(d["xp"])]
	for rw in d.get("rewards", []):
		t += " · %s ×%d" % [String(Items.LIST.get(rw[0], {}).get("name", rw[0])), int(rw[1])]
	return t


static func _cap(s: String) -> String:
	var l := s.to_lower()
	return l.substr(0, 1).to_upper() + l.substr(1)


static func _hud():
	var sc = (Engine.get_main_loop() as SceneTree).current_scene
	if sc and sc.get("players") and not sc.players.is_empty():
		return sc.players[0].get("hud")
	return null
