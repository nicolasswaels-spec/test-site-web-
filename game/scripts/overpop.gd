extends RefCounted
## SURPOPULATION des zones nommées (monde ouvert). Réglages : classeur, onglet Zones, « Surpopulation » (overpop.*).
##  - Chaque zone qui a ses propres monstres (tableau « Qui apparaît où », AD.ZONE_SPAWNS) a un pourcentage de
##    0 à 100 % (Settings.overpop, enregistré ; overpop.start au début).
##  - Il monte avec le temps de jeu (overpop.rise_min % par minute, toutes les zones en même temps).
##  - Chaque monstre de la zone vaincu dans la zone le fait baisser (overpop.kill_drop %).
##  - Nombre de groupes qui apparaissent = chance du tableau × multiplicateur : overpop.min_mult à 0 %,
##    overpop.max_mult à 100 % (entre les deux : proportionnel). Appliqué quand un morceau de forêt se charge.
##  - Affiché sur la grande carte (sous le titre de la zone et dans sa fiche).
## Pas de surpopulation dans les donjons (monstres de donjon : no_passive) ni pendant qu'on est dans un donjon.

const AD = preload("res://scripts/adventure_data.gd")
const Zones = preload("res://scripts/zones.gd")


static func v(key: String, def: float) -> float:
	return float(AD.V.get(key, def))


## Zones concernées (celles qui ont une ligne dans « Qui apparaît où »), dans l'ordre du tableau.
static func zones() -> Array:
	var out := []
	for sp in AD.ZONE_SPAWNS:
		if not out.has(String(sp["zone"])):
			out.append(String(sp["zone"]))
	return out


static func has_zone(zid: String) -> bool:
	for sp in AD.ZONE_SPAWNS:
		if String(sp["zone"]) == zid:
			return true
	return false


## Pourcentage (0..100) de la zone.
static func pct(zid: String) -> float:
	return clampf(float(Settings.overpop.get(zid, v("overpop.start", 30.0))), 0.0, 100.0)


static func set_pct(zid: String, x: float) -> void:
	Settings.overpop[zid] = clampf(x, 0.0, 100.0)


## Multiplicateur du nombre de groupes de la zone.
static func mult(zid: String) -> float:
	return lerpf(v("overpop.min_mult", 0.5), v("overpop.max_mult", 3.0), pct(zid) / 100.0)


## Temps de jeu (main.gd, monde ouvert, hors pause) : toutes les zones montent.
static func tick(delta: float) -> void:
	var up := v("overpop.rise_min", 1.5) / 60.0 * delta
	if up <= 0.0:
		return
	for zid in zones():
		set_pct(zid, pct(zid) + up)


## Monstre vaincu (créatures, _die) : s'il est d'une espèce de la zone où il vivait, la surpopulation baisse.
static func on_kill(cr: Node3D, kind: String) -> void:
	if cr == null or cr.get("no_passive") == true or cr.get("boss_name") not in [null, ""]:
		return
	var home: Vector3 = cr.get("home") if cr.get("home") != null else cr.global_position
	for sp in AD.ZONE_SPAWNS:
		var zid := String(sp["zone"])
		if String(sp["monster"]) == kind and Zones.contains(zid, home.x, home.z):
			set_pct(zid, pct(zid) - v("overpop.kill_drop", 2.0))
			return


## Libellé et couleur (carte) : calme -> vert, peuplée -> orange, envahie -> rouge.
static func label(zid: String) -> String:
	var x := pct(zid)
	var word := "calme" if x < 25.0 else ("peuplée" if x < 50.0 else ("surpeuplée" if x < 80.0 else "envahie"))
	return "%d %% · %s" % [int(round(x)), word]


static func color(zid: String) -> Color:
	var k := pct(zid) / 100.0
	return Color(0.55, 1.0, 0.55).lerp(Color(1.0, 0.75, 0.3), clampf(k * 2.0, 0.0, 1.0)).lerp(Color(1.0, 0.35, 0.3), clampf(k * 2.0 - 1.0, 0.0, 1.0))
