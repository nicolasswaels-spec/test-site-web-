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
