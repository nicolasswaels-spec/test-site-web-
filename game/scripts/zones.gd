extends RefCounted
## Zones dessinées sur la carte (classeur, onglet « Zones » -> AD.ZONES) : contour en mètres (x, z),
## sommet (niveau max des monstres de la zone) et rayon du sommet.
##  - contains(id, x, z) / zone_at(x, z) : appartenance (polygone quelconque, règle pair-impair) ;
##  - level_t(id, x, z) : 0 à l'entrée de la zone -> 1 au sommet (distance au sommet rapportée à la
##    distance du sommet au bord, dans la même direction).

const AD = preload("res://scripts/adventure_data.gd")

static var _polys := {}


static func def(id: String) -> Dictionary:
	for z in AD.ZONES:
		if z["id"] == id:
			return z
	return {}


static func poly(id: String) -> PackedVector2Array:
	if not _polys.has(id):
		var pa := PackedVector2Array()
		for p in def(id).get("points", []):
			pa.append(Vector2(p[0], p[1]))
		_polys[id] = pa
	return _polys[id]


static func contains(id: String, x: float, z: float) -> bool:
	if id == "":
		return true
	var pa := poly(id)
	if pa.size() < 3:
		return false
	return Geometry2D.is_point_in_polygon(Vector2(x, z), pa)


## Première zone contenant ce point ("" : aucune).
static func zone_at(x: float, z: float) -> String:
	if x > 6500.0:
		return "ember_lands"      # zone 2 : terres de braise (world_stream.gd)
	if x > 4000.0:
		return "bramble_domain"   # donjon (dungeon.gd), loin du monde
	for zd in AD.ZONES:
		if contains(zd["id"], x, z):
			return zd["id"]
	return ""


static func zone_name(id: String) -> String:
	if id == "bramble_domain":   # donjon actif (dungeon.gd : ronce, bauge, champignonnière, antre)
		var sc = (Engine.get_main_loop() as SceneTree).current_scene
		if sc and sc.get("dungeon_ctl") and sc.dungeon_ctl.active:
			return sc.dungeon_ctl.dname()
		return String(AD.V["dungeon.name"])
	if id == "ember_lands":
		return "LES TERRES DE BRAISE"
	return String(def(id).get("name", ""))


## Avancement vers le sommet : 0 au bord de la zone, 1 au sommet (ou dans son rayon).
static func level_t(id: String, x: float, z: float) -> float:
	var zd := def(id)
	if zd.is_empty():
		return 0.0
	var peak := Vector2(zd["peak"][0], zd["peak"][1])
	var p := Vector2(x, z)
	var d := p.distance_to(peak)
	if d <= float(zd["peak_r"]):
		return 1.0
	# bord de la zone dans la direction sommet -> point (intersection la plus lointaine du rayon)
	var dir := (p - peak).normalized()
	var far := peak + dir * 10000.0
	var pa := poly(id)
	var edge := 0.0
	for i in pa.size():
		var hit = Geometry2D.segment_intersects_segment(peak, far, pa[i], pa[(i + 1) % pa.size()])
		if hit != null:
			edge = maxf(edge, peak.distance_to(hit))
	if edge <= float(zd["peak_r"]):
		return 0.0
	return clampf(1.0 - (d - float(zd["peak_r"])) / (edge - float(zd["peak_r"])), 0.0, 1.0)
