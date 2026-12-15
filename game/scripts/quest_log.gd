extends RefCounted
## Journal de quêtes (menu pause, onglet QUÊTES ; suivi à l'écran, quest.gd) :
##  - « main » : la quête principale (chapitre 1, texte de l'étape en cours) ;
##  - les quêtes secondaires acceptées (AD.SIDE_QUESTS, Settings.side_quests) : en cours, ou ARCHIVÉES une fois
##    validées (state « claimed »).
## Suivi : Settings.quest_track (id -> vrai) ; la quête principale est suivie sauf si on la retire, une quête
## secondaire l'est dès qu'on l'accepte (sauf si on la retire). Les quêtes archivées ne sont plus affichées.

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const RQ = preload("res://scripts/ronceux_quest.gd")
const NQ = preload("res://scripts/npc_quests.gd")


static func tracked(id: String) -> bool:
	if id != "main" and Prog.side_state(id) in ["", "claimed"]:
		return false
	return bool(Settings.quest_track.get(id, true))


static func set_tracked(id: String, on: bool) -> void:
	Settings.quest_track[id] = on


## Quêtes secondaires acceptées : [{id, name, desc, goal, rep, xp, rewards, giver, state}], en cours d'abord.
static func side_list(archived: bool) -> Array:
	var out := []
	for d in AD.SIDE_QUESTS + AD.NPC_QUESTS:
		var st := Prog.side_state(d["id"])
		if st == "" or ((st == "claimed") != archived):
			continue
		var e: Dictionary = d.duplicate()
		e["state"] = st
		out.append(e)
	return out


## Objectif en cours d'une quête secondaire (avec étapes pour le Ronceux au cœur).
static func side_text(id: String, p) -> String:
	if id == RQ.ID:
		return RQ.track_text(p)
	if id == "echos_spheres":
		return load("res://scripts/echo_quest.gd").track_text(p)
	if NQ.is_npc_quest(id):
		return NQ.track_text(id, p)
	var d := Prog.side_def(id)
	match Prog.side_state(id):
		"active":
			return "▸ " + String(d.get("goal", ""))
		"done":
			return "✔ %s\n▸ Retourne à la sphère pour valider la quête" % String(d.get("goal", ""))
		"claimed":
			return "✔ Terminée"
	return ""


## Texte des quêtes secondaires suivies, pour le panneau de suivi (vide si aucune).
static func tracker_text(p) -> String:
	var parts: Array[String] = []
	for e in side_list(false):
		if tracked(e["id"]):
			parts.append("%s\n%s" % [_cap(String(e["name"])), side_text(e["id"], p)])
	return "\n\n".join(parts)


static func _cap(s: String) -> String:
	var l := s.to_lower()
	return l.substr(0, 1).to_upper() + l.substr(1)
