extends RefCounted
## Ambiances visuelles propres à certaines zones (monde ouvert, forêt de la zone 1). Réglages : classeur,
## onglet Zones, « Ambiances visuelles » (clés mood.*).
##  - wolf_den (Combe des loups)     : la nuit tombe à mesure qu'on s'approche puis qu'on s'enfonce
##                                     (ciel étoilé + lune, lumière froide), forêt plus dense (world_stream.tree_ok).
##  - twisted_wood (Bois tortueux)   : brume verdâtre épaisse, soleil voilé, feux follets, arbres morts tordus.
##  - mushroom_zone (champignons)    : lumière violette et turquoise, spores lumineuses, champignons géants.
## Poids d'une ambiance (0..1) : 0 à mood.fade_out m avant la bordure, 1 à mood.depth_in m dans la zone.
## main.gd _world_biome mélange l'environnement de base vers ces réglages ; world_stream.gd pose les décors.

const AD = preload("res://scripts/adventure_data.gd")
const Zones = preload("res://scripts/zones.gd")

const IDS := ["wolf_den", "twisted_wood", "mushroom_zone"]

## Réglages visés à ambiance complète (null : inchangé).
const MOODS := {
	"wolf_den": {"fog": Color(0.05, 0.07, 0.17), "amb": Color(0.18, 0.23, 0.48), "amb_e": 0.32, "dens": 1.3,
		"sun": 0.4, "sun_col": Color(0.6, 0.72, 1.0), "exposure": 0.88, "sky_aff": 0.5,
		"sky_top": Color(0.005, 0.008, 0.03), "sky_mid": Color(0.02, 0.03, 0.08), "sky_hor": Color(0.07, 0.1, 0.22), "sky_glow": Color(0.45, 0.55, 0.85),
		"sat": 0.8},
	"twisted_wood": {"fog": Color(0.2, 0.27, 0.13), "amb": Color(0.2, 0.26, 0.16), "amb_e": 0.28, "dens": -1.0,
		"sun": 0.35, "sun_col": Color(0.75, 0.85, 0.5), "exposure": 0.88, "sky_aff": 0.85,
		"sky_top": Color(0.1, 0.13, 0.09), "sky_mid": Color(0.22, 0.28, 0.17), "sky_hor": Color(0.38, 0.44, 0.26), "sky_glow": Color(0.6, 0.7, 0.4),
		"sat": 0.6},
	"mushroom_zone": {"fog": Color(0.26, 0.12, 0.34), "amb": Color(0.32, 0.22, 0.42), "amb_e": 0.4, "dens": 1.25,
		"sun": 1.1, "sun_col": Color(0.9, 0.6, 1.0), "exposure": 1.0, "sky_aff": 0.35,
		"sky_top": Color(0.08, 0.03, 0.2), "sky_mid": Color(0.42, 0.18, 0.6), "sky_hor": Color(0.35, 0.75, 0.85), "sky_glow": Color(0.6, 0.9, 1.0),
		"sat": 1.12},
}

static func v(key: String, def: float) -> float:
	return float(AD.V.get(key, def))


## Distance signée au contour : > 0 dans la zone (profondeur), < 0 dehors.
static func signed_dist(zid: String, x: float, z: float) -> float:
	var pts: Array = Zones.poly(zid)
	if pts.size() < 3:
		return -1e9
	var p := Vector2(x, z)
	var md := 1e9
	for i in pts.size():
		var cp := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])
		md = minf(md, p.distance_to(cp))
	return md if Zones.contains(zid, x, z) else -md


## Poids de l'ambiance d'une zone en (x, z).
static func weight(zid: String, x: float, z: float) -> float:
	var sd := signed_dist(zid, x, z)
	var a := -v("mood.fade_out", 120.0)
	var b := v("mood.depth_in", 160.0)
	return smoothstep(a, b, sd)


## Poids de chaque ambiance en (x, z) : {id: poids} (seulement les non nuls).
static func weights(x: float, z: float) -> Dictionary:
	var out := {}
	for zid in IDS:
		var w := weight(zid, x, z)
		if w > 0.001:
			out[zid] = w
	return out
