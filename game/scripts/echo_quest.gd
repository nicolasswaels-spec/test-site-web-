extends RefCounted
## « LE CHANT DES SPHÈRES » (quête de la sphère, AD.SIDE_QUESTS id echos_spheres) : invisible et impossible à
## accepter avant le niveau d'expérience « min_lv » (10, classeur, colonne Niveau min.). Étapes
## (Settings.side_quests[ID].step) :
##   1 examiner le Cercle de pierres (echo.stone_*) ; 2 examiner les Ruines du guet (echo.ruin_*) ;
##   3 éveiller la Sphère des échos (echo.orb_*, main.gd orb_echo ; Settings.echo_awake) ;
##   4 y forger l'ONDE DE CHOC (world_orb_menu.gd, bouton ONDE DE CHOC ; Settings.shock_owned) -> state « done »,
##   VALIDER à une sphère (onglet QUÊTES).
## Repères : npc_quests.gd active_spots() (carte, mini-carte, quest_spot.gd type « echo ») ; suivi : quest_log.gd ;
## SUIVI + : guide.gd.

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")

const ID := "echos_spheres"


static func def() -> Dictionary:
	return Prog.side_def(ID)


static func state() -> String:
	return Prog.side_state(ID)


static func min_level() -> int:
	return int(def().get("min_lv", 0))


## Visible à la sphère : niveau atteint (ou déjà acceptée).
static func available() -> bool:
	return state() != "" or (Prog.level() >= min_level() and Prog.main_gate(ID) == "")


static func step() -> int:
	return int(Settings.side_quests.get(ID, {}).get("step", 1))


static func _set_step(s: int) -> void:
	Settings.side_quests[ID]["step"] = s
	Settings.side_quests[ID]["n"] = s


static func stone_pos() -> Vector3:
	return Vector3(float(AD.V["echo.stone_x"]), 0, float(AD.V["echo.stone_z"]))


static func ruin_pos() -> Vector3:
	return Vector3(float(AD.V["echo.ruin_x"]), 0, float(AD.V["echo.ruin_z"]))


static func orb_pos() -> Vector3:
	return Vector3(float(AD.V["echo.orb_x"]), 0, float(AD.V["echo.orb_z"]))


static func orb_name() -> String:
	return String(AD.V["echo.orb_name"])


## Repères de lieu de l'étape en cours : [{id, pos, name, type}] (« echo » : repère à examiner ;
## « echo_orb » : la sphère elle-même, seulement sur la carte).
static func spots() -> Array:
	if state() != "active":
		return []
	match step():
		1:
			return [{"id": ID + "#1", "pos": stone_pos(), "name": String(AD.V["echo.stone_name"]), "type": "echo"}]
		2:
			return [{"id": ID + "#2", "pos": ruin_pos(), "name": String(AD.V["echo.ruin_name"]), "type": "echo"}]
		3, 4:
			return [{"id": ID + "#orb", "pos": orb_pos(), "name": orb_name(), "type": "echo_orb"}]
	return []


## Repère examiné (quest_spot.gd) : texte découvert ("" si rien), étape suivante.
static func examine(spot_id: String) -> String:
	if state() != "active":
		return ""
	var i := int(spot_id.split("#")[1]) if spot_id.contains("#") else 0
	if i != step() or i > 2:
		return ""
	_set_step(i + 1)
	return String(AD.V["echo.t%d" % i])


## E / X sur la Sphère des échos endormie : l'éveille à l'étape 3. Renvoie le texte à afficher.
static func touch_dormant_orb() -> String:
	if Settings.echo_awake:
		return ""
	if state() == "active" and step() == 3:
		Settings.echo_awake = true
		_set_step(4)
		return String(AD.V["echo.t3"])
	if state() == "active":
		return "Une sphère éteinte, couverte de mousse. Elle reste froide sous ta main... Suis d'abord l'écho des sphères."
	if available():
		return "Une sphère éteinte, couverte de mousse. La sphère de la forêt en sait peut-être plus (onglet QUÊTES)."
	return "Une sphère éteinte, couverte de mousse. Elle semble dormir profondément."


## Onde de choc forgée à la Sphère des échos : objectif rempli.
static func on_shock_crafted() -> void:
	if state() == "active" and step() >= 3:
		Settings.side_quests[ID]["state"] = "done"
		_set_step(5)


## [position, nom] de l'objectif (SUIVI +).
static func target(main) -> Array:
	var st := state()
	if st == "done":
		return [main.orb.global_position if main and main.get("orb") else orb_pos(), "la sphère"]
	if st != "active":
		return []
	match step():
		1:
			return [stone_pos(), String(AD.V["echo.stone_name"]).to_lower()]
		2:
			return [ruin_pos(), String(AD.V["echo.ruin_name"]).to_lower()]
	return [orb_pos(), orb_name().to_lower()]


## Suivi (HUD, menu pause).
static func track_text(p) -> String:
	var st := state()
	if st == "claimed":
		return "✔ Terminée"
	var s := step() if st == "active" else 5
	var lines: Array[String] = []
	var steps := [
		"Examine la rune (%s)" % _cap(String(AD.V["echo.stone_name"])), "Examine la fresque (%s)" % _cap(String(AD.V["echo.ruin_name"])),
		"Éveille la sphère endormie (%s)" % _cap(orb_name()), "Forge l'ONDE DE CHOC à cette sphère (bouton ONDE DE CHOC)"]
	var places := [stone_pos(), ruin_pos(), orb_pos(), orb_pos()]
	for i in steps.size():
		if i + 1 < s:
			lines.append("✔ " + String(steps[i]))
		elif i + 1 == s:
			lines.append("▸ " + String(steps[i]) + load("res://scripts/npc_quests.gd").where(p, places[i]))
	if st == "done":
		lines.append("▸ Retourne à une sphère pour valider la quête")
	return "\n".join(lines)


static func _cap(s: String) -> String:
	var l := s.to_lower()
	return l.substr(0, 1).to_upper() + l.substr(1)
