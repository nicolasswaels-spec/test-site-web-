extends RefCounted
## Arbre de compétences du personnage : 3 branches (RÉCOLTE, ATTAQUE, DÉFENSE).
## Débloquer une compétence demande : la compétence parente, un prérequis lié à l'effet
## (ex. +10 % bois : avoir abattu 15 arbres) et 1 jeton de compétence.
## Jetons : 1 par vague terminée, 3 après le titan de lave.
##
## Chaque compétence : branche, position dans l'arbre (colonne 0-2, ligne 0-4), parent,
## nom, effet, statistique à atteindre (voir STAT_NAMES) et seuil.

const BRANCHES := [
	["farm", "RÉCOLTE", Color(0.35, 0.75, 0.35)],
	["attack", "ATTAQUE", Color(0.85, 0.32, 0.25)],
	["defense", "DÉFENSE", Color(0.3, 0.55, 0.95)],
]

const Bal = preload("res://scripts/balance_data.gd")

## Compétences : lues dans le classeur d'équilibrage (onglet Personnage) via balance_data.gd.
## id -> {branch, parent, name, desc, stat, need, tokens}. La position dans l'arbre est calculée
## par l'interface (profondeur dans l'arbre, enfants sous leur parent).
static var SKILLS := _load_skills()


static func _load_skills() -> Dictionary:
	var out := {}
	for sk in Bal.DATA["skills"]:
		var d: Dictionary = (sk as Dictionary).duplicate()
		out[d["id"]] = d
	return out


const STAT_NAMES := {
	"trees": "arbres abattus", "rocks": "rochers cassés", "targets": "cibles de récolte touchées",
	"harvested": "bois et pierre récoltés", "coins": "pièces ramassées", "magic": "ressources magiques obtenues",
	"built": "pièces construites", "bones": "os ramassés",
	"kills": "squelettes tués", "headshots": "tirs à la tête", "kills_axe": "squelettes tués à la hache",
	"kills_gun": "squelettes tués par balle", "kills_shock": "squelettes tués à l'onde de choc",
	"boss_kills": "boss tués", "kills_fire": "squelettes tués par le feu",
	"waves": "vagues survécues", "dmg_taken": "dégâts encaissés", "distance": "mètres parcourus",
	"shield_absorbed": "dégâts absorbés par le bouclier", "revives": "retours après une mort",
	"weapon_upgrades": "améliorations d'arme achetées", "nohit_best": "secondes d'affilée sans être touché (en combat)",
	"launch_50": "manches lancées avec au moins 50 s au compteur", "launch_60": "manches lancées avec au moins 60 s au compteur",
}


static func new_stats() -> Dictionary:
	var st := {}
	for k in STAT_NAMES:
		st[k] = 0.0
	return st
