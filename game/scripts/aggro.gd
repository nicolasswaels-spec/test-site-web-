extends RefCounted
## Monstres passifs / agressifs (classeur, onglet Monstres, « Monstres passifs ou agressifs »).
## aggro.<type> : 2 = toujours agressif, 1 = selon le niveau, 0 = jamais (passif forcé tant qu'on ne le provoque pas).
## « Selon le niveau » : un groupe dont le niveau est inférieur d'au moins aggro.gap à celui du joueur reste passif
## (les champignards restent enterrés). Il ne s'en prend plus au joueur qui passe à côté ; il chasse toujours ses proies.
## Provocation : tirer sur un membre du groupe (shot) ou tirer à moins de aggro.provoke_r m du groupe (position du
## JOUEUR, pas de la balle) : tout le groupe attaque. Revenu chez lui (fin de poursuite), il redevient passif.
## Les monstres de donjon (no_passive) sont toujours agressifs.

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")


static func kind_of(c) -> String:
	var k = c.get("kind")
	return "champi" if k == null else String(k)


static func mode(kind: String) -> int:
	return int(AD.V.get("aggro." + kind, 1))


## Vrai : le monstre ignore le joueur (tant qu'il n'est pas provoqué).
static func passive(c) -> bool:
	if c.get("no_passive") == true or String(c.get("boss_name") if c.get("boss_name") != null else "") != "":
		return false
	var g = c.get("group")
	if g is Dictionary and g.get("provoked", false):
		return false
	match mode(kind_of(c)):
		2:
			return false
		0:
			return true
	return int(c.get("level")) <= Prog.level() - int(AD.V["aggro.gap"])


## Le groupe est provoqué : il attaque pl (dans tous les cas).
static func provoke(c, pl: Node3D) -> void:
	var g = c.get("group")
	if g is Dictionary:
		g["provoked"] = true
	if c.has_method("_alert"):
		c._alert(pl)


## Le joueur tire : les monstres passifs à moins de aggro.provoke_r m de lui sont provoqués (et leur groupe).
static func on_fire(pl: Node3D) -> void:
	var r := float(AD.V["aggro.provoke_r"])
	for c in pl.get_tree().get_nodes_in_group("creature_hostile"):
		if c.get("dead") == true or c.get("group") == null:
			continue
		if (c as Node3D).global_position.distance_to(pl.global_position) < r and passive(c):
			provoke(c, pl)
