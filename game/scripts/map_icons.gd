extends RefCounted
## Icônes peintes de la carte (assets/ui/map/<type>.png, OpenArt) et police des noms de zones.
## Types : sphere, dungeon, lair, place, unknown, quest (« ! »), turnin (« ? »), npc, objective, pin.
## FILTERS : ce que le joueur peut montrer / masquer sur la grande carte (Settings.map_filters).

const UI = preload("res://scripts/ui.gd")
const DIR := "res://assets/ui/map/"
## [clé du filtre, libellé, icône]
const FILTERS := [
	["sphere", "Sphère", "sphere"],
	["dungeon", "Donjons", "dungeon"],
	["quest", "Quêtes à prendre / rendre", "quest"],
	["objective", "Objectifs de quête", "objective"],
	["npc", "Habitants", "npc"],
	["place", "Lieux découverts", "place"],
	["unknown", "Lieux inconnus", "unknown"],
	["zones", "Noms des zones", ""],
]

static var _zone_font: FontVariation


static func tex(kind: String) -> Texture2D:
	return UI.texture(DIR + kind + ".png")


## Lettres espacées de la police des titres (noms des zones en filigrane).
static func zone_font() -> Font:
	if _zone_font == null:
		_zone_font = FontVariation.new()
		_zone_font.base_font = UI.title_font()
		_zone_font.spacing_glyph = 3
	return _zone_font


## Couleur d'accent de chaque zone (bordure de la carte), accordée à son titre peint.
const ZONE_COLORS := {
	"cat_meadow": Color(0.55, 0.95, 0.5), "mushroom_zone": Color(0.8, 0.45, 1.0),
	"twisted_wood": Color(0.95, 0.65, 0.3), "wolf_den": Color(0.6, 0.78, 1.0),
	"boar_wallow": Color(0.95, 0.55, 0.25), "edge_north": Color(1.0, 0.82, 0.3),
	"edge_east": Color(0.75, 1.0, 0.3), "edge_south": Color(0.75, 0.88, 1.0), "edge_se": Color(0.7, 0.4, 1.0),
}


static func zone_color(id: String) -> Color:
	return ZONE_COLORS.get(id, Color(1.0, 0.95, 0.8))


## Titre peint d'une zone (celui qui s'affiche en y entrant) ; null s'il n'existe pas.
static func zone_title(id: String) -> Texture2D:
	var path := "res://assets/ui/zones/%s.png" % id
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		return null
	return UI.texture(path)


## Fiche d'une zone : niveaux des monstres (min, max), noms des monstres, donjons dont l'entrée y est.
## Ronceux : partout, niveau attendu selon la distance à la stèle (creature_level.gd) ; les autres :
## lignes de l'onglet « Zones » (AD.ZONE_SPAWNS).
static func zone_info(id: String) -> Dictionary:
	var AD = load("res://scripts/adventure_data.gd")
	var Z = load("res://scripts/zones.gd")
	var NQ = load("res://scripts/npc_quests.gd")
	var lo := 999
	var hi := 0
	var mons: Array = []
	# Ronceux : du point le plus proche au plus loin de la stèle
	var pts: PackedVector2Array = Z.poly(id)
	if not pts.is_empty():
		var dmin := 1e9
		var dmax := 0.0
		for q in pts:
			dmin = minf(dmin, q.length())
			dmax = maxf(dmax, q.length())
		if Z.contains(id, 0.0, 0.0):
			dmin = 0.0
		var nmax: int = int(AD.V["bramble.world_max_level"])
		var d0: float = AD.V["bramble.lv_dist_min"]
		var d1: float = AD.V["bramble.lv_dist_max"]
		var l0 := int(round(1.0 + (nmax - 1) * clampf((dmin - d0) / maxf(d1 - d0, 1.0), 0.0, 1.0)))
		var l1 := int(round(1.0 + (nmax - 1) * clampf((dmax - d0) / maxf(d1 - d0, 1.0), 0.0, 1.0)))
		lo = l0
		hi = l1
		mons.append("Ronceux (niv. %d–%d)" % [l0, l1])
	var own := false   # monstres propres à la zone : ce sont eux qui fixent le niveau recommandé
	for sp in AD.ZONE_SPAWNS:
		if String(sp["zone"]) != id:
			continue
		if not own:
			own = true
			lo = 999
			hi = 0
		lo = mini(lo, int(sp["lv_min"]))
		hi = maxi(hi, int(sp["lv_max"]))
		var nm: String = NQ.MONSTER_NAMES.get(String(sp["monster"]), [String(sp["monster"])])[0]
		mons.append("%s (niv. %d–%d)" % [nm, int(sp["lv_min"]), int(sp["lv_max"])])
	var dgs: Array = []
	for pre in ["dungeon.", "dg_boar.", "dg_champi.", "dg_wolf.", "dg_sylvan.", "dg_imp."]:
		if AD.V.has(pre + "entrance_x") and Z.zone_at(float(AD.V[pre + "entrance_x"]), float(AD.V[pre + "entrance_z"])) == id:
			dgs.append(NQ._cap(String(AD.V.get(pre + "name", "Donjon"))))
	return {"lo": lo if hi > 0 else 1, "hi": hi, "monsters": mons, "dungeons": dgs}
