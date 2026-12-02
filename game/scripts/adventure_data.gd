extends RefCounted
## FICHIER GÉNÉRÉ par game/tools/xlsx_to_adventure.py depuis equilibrage/aventure_zone_zero.xlsx.
## Ne pas modifier à la main : modifier le classeur puis relancer le script.

## Paramètres (onglets Personnage, Armes, Monstres, Créatures pacifiques, Quêtes, Créations).
const V := {
	"player.max_hp": 50.0,
	"player.start_hp": 30.0,
	"player.respawn_time": 4.0,
	"player.respawn_hp": 1.0,
	"player.pet_time": 2.0,
	"player.level_cap": 1.0,
	"weapon.pistol.name": "PISTOLET USÉ",
	"weapon.pistol.damage": 20.0,
	"weapon.pistol.interval": 0.3,
	"weapon.pistol.mag": 10.0,
	"weapon.pistol.reload": 1.2,
	"weapon.pistol.head": 2.0,
	"bramble.name": "RONCEUX",
	"bramble.aggro_r": 24.0,
	"bramble.leash_r": 55.0,
	"bramble.walk": 1.6,
	"bramble.run": 6.2,
	"bramble.scale": 1.25,
	"bramble.claw_dmg": 5.0,
	"bramble.claw_range": 2.3,
	"bramble.rock_dmg": 5.0,
	"bramble.rock_speed": 13.0,
	"bramble.rock_min": 8.0,
	"bramble.rock_max": 20.0,
	"bramble.leap_dmg": 10.0,
	"bramble.leap_radius": 2.6,
	"bramble.leap_cd": 12.0,
	"bramble.spawn_chance": 0.85,
	"bramble.count_min": 1.0,
	"bramble.count_max": 3.0,
	"bramble.safe_r": 350.0,
	"bramble.max_dist": 99999.0,
	"bramble.min_density": 0.55,
	"bramble.water_margin": 3.0,
	"bramble.lv_dist_min": 350.0,
	"bramble.lv_dist_max": 1700.0,
	"bramble.lv_spread": 0.6,
	"moss.name": "CHAT MOUSSE",
	"moss.hp": 15.0,
	"moss.leaves_pet": 1.0,
	"moss.leaves_death": 3.0,
	"moss.speed": 1.7,
	"moss.wander_r": 14.0,
	"moss.follow_time": 9.0,
	"moss.rep_loss": 1.0,
	"moss.rep_loss_step": 15.0,
	"moss.group_min": 1.0,
	"moss.group_max": 3.0,
	"moss.second_group": 0.35,
	"moss.home_r": 350.0,
	"moss.home_groups": 3.0,
	"moss.home_group_min": 2.0,
	"moss.alt_full": 8.0,
	"moss.alt_max": 40.0,
	"fawn.name": "FAON LUNAIRE",
	"fawn.hp": 40.0,
	"fawn.scale": 1.5,
	"fawn.alert_r": 26.0,
	"fawn.flee_r": 12.0,
	"fawn.shot_scare_r": 40.0,
	"fawn.run": 10.0,
	"fawn.safe_r": 55.0,
	"fawn.chance": 0.035,
	"fawn.chance_shore": 0.075,
	"fawn.min_dist": 150.0,
	"quest.leaves_goal": 10.0,
	"quest.potions_goal": 2.0,
	"quest.bark_goal": 1.0,
	"quest.prep_reward": 10.0,
	"rep.rank_cap": 2.0,
	"rep.death_loss": 0.2,
	"items.potion_heal.heal": 10.0,
	"harvest.bark.chance": 0.55,
	"harvest.bark.min": 1.0,
	"harvest.bark.max": 2.0,
	"harvest.bark.regrow": 600.0,
	"harvest.ore.chance": 0.4,
	"harvest.ore.min": 1.0,
	"harvest.ore.max": 2.0,
	"harvest.ore.regrow": 900.0,
	"harvest.flower.chance": 0.6,
	"harvest.flower.min": 2.0,
	"harvest.flower.max": 3.0,
	"harvest.flower.regrow": 480.0,
}

## Ronceux : un élément par niveau (1 à N).
const BRAMBLE_LEVELS := [
	{
		"level": 1,
		"hp": 100.0,
		"dmg": 1.0,
		"speed": 1.0,
		"scale": 1.0,
		"rep": 5,
		"xp": 5,
	},
	{
		"level": 2,
		"hp": 160.0,
		"dmg": 1.2,
		"speed": 1.04,
		"scale": 1.05,
		"rep": 5,
		"xp": 5,
	},
	{
		"level": 3,
		"hp": 230.0,
		"dmg": 1.4,
		"speed": 1.08,
		"scale": 1.1,
		"rep": 5,
		"xp": 5,
	},
	{
		"level": 4,
		"hp": 310.0,
		"dmg": 1.6,
		"speed": 1.12,
		"scale": 1.15,
		"rep": 5,
		"xp": 5,
	},
	{
		"level": 5,
		"hp": 400.0,
		"dmg": 1.8,
		"speed": 1.16,
		"scale": 1.2,
		"rep": 5,
		"xp": 5,
	},
]
const BRAMBLE_MAX_LEVEL := 5

## Expérience pour passer au niveau suivant (index 0 = du niveau 1 au 2).
const XP_LEVELS := [
	100,
	250,
	450,
	700,
	1000,
]

## Rangs de réputation : [nom, réputation requise].
const REPUTATION := [
	[
		"INCONNU",
		0,
	],
	[
		"VOYAGEUR",
		100,
	],
	[
		"AMI DE LA FORÊT",
		300,
	],
	[
		"PROTECTEUR",
		700,
	],
	[
		"GARDIEN DES SPHÈRES",
		1500,
	],
	[
		"HÉROS DES SPHÈRES",
		3000,
	],
]

## Ressources et objets : nom et description affichés.
const ITEMS := {
	"moss_leaf": {
		"name": "FEUILLE DE CHAT MOUSSE",
		"desc": "Offerte par un chat mousse qu'on caresse. Duveteuse et tiède, elle brille un peu dans le noir.",
		"how": "Caresser un chat mousse (1) ou le tuer (3).",
	},
	"bark": {
		"name": "ÉCORCE LUNAIRE",
		"desc": "Une lanière d'écorce argentée, souple, parcourue d'un fil de sève turquoise qui ne sèche jamais.",
		"how": "Bouleau lunaire (arbre argenté qui pèle, sève turquoise).",
	},
	"ore": {
		"name": "MINERAI DE BRAISE",
		"desc": "Un éclat de roche bleutée veiné d'orange : il reste tiède, comme une braise qui dort.",
		"how": "Rocher de braise (veines orange luisantes).",
	},
	"flower": {
		"name": "FLEUR D'AURORE",
		"desc": "Une grosse fleur en clochette, rose et or, qui garde un peu de la lumière du matin.",
		"how": "Buisson d'aurore (grosses fleurs roses et dorées).",
	},
	"potion_heal": {
		"name": "POTION DE SOIN",
		"desc": "Restaure 10 PV, sans dépasser le maximum.",
		"how": "Création à la sphère.",
	},
	"wood_bullet": {
		"name": "BALLES EN BOIS",
		"desc": "Taillées dans l'écorce lunaire, encore parcourues de sève : elles frappent plus fort que les balles ordinaires. Maintiens R / X pour les choisir.",
		"how": "Création à la sphère (1 écorce lunaire = 10 balles).",
	},
	"bramble_thorn": {
		"name": "RONCE",
		"desc": "Une bouture de ronce noire aux épines encore rougies. Souple et coriace.",
		"how": "Ronceux (commun).",
	},
	"bramble_heart": {
		"name": "CŒUR DE RONCE",
		"desc": "Un cœur d'épines tressées, où bat encore une lueur rouge. Rare.",
		"how": "Ronceux (rare).",
	},
	"spores": {
		"name": "SPORES DE CHAMPIGNARD",
		"desc": "Une petite bourse de spores luminescentes. Ne pas respirer.",
		"how": "Champignard (commun).",
	},
	"mycelium_heart": {
		"name": "CŒUR DE MYCÉLIUM",
		"desc": "Un noyau de filaments blancs où poussent de minuscules champignons lumineux. Rare.",
		"how": "Champignard (rare).",
	},
	"bark_fang": {
		"name": "CROC D'ÉCORCE",
		"desc": "Un croc de bois dur, aussi tranchant qu'une lame.",
		"how": "Loup-écorce (commun).",
	},
	"amber_eye": {
		"name": "ŒIL D'AMBRE",
		"desc": "Une gemme d'ambre en forme d'œil, tiède, qui semble encore regarder. Rare.",
		"how": "Loup-écorce (rare).",
	},
	"knotted_root": {
		"name": "RACINE NOUEUSE",
		"desc": "Un morceau de racine épais et noueux, encore plein de terre.",
		"how": "Sanglier-racine (commun).",
	},
	"ancestral_tusk": {
		"name": "DÉFENSE ANCESTRALE",
		"desc": "Une défense de racine polie, veinée de sève dorée et gravée de runes. Rare.",
		"how": "Sanglier-racine (rare).",
	},
}

## Offrande : réputation par objet donné.
const DONATIONS := {
	"moss_leaf": 1,
	"bark": 2,
	"potion_heal": 10,
}

## Offrande : passage au rang (nom du rang atteint -> coût).
const RANKUPS := {
	"VOYAGEUR": {
		"moss_leaf": 10,
		"bark": 3,
		"ore": 1,
	},
}

## Butin des monstres : identifiant -> [{item, chance, min, max, rare}].
const LOOT := {
	"bramble": [
		{
			"item": "bramble_thorn",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "bramble_heart",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"champignard": [
		{
			"item": "spores",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "mycelium_heart",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"wolf": [
		{
			"item": "bark_fang",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "amber_eye",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"boar": [
		{
			"item": "knotted_root",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "ancestral_tusk",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
}

## Défis de la sphère.
const CHALLENGES := [
	{
		"id": "a_bas_ronceux",
		"name": "À BAS LES RONCEUX",
		"desc": "Tuer 5 Ronceux.",
		"type": "kill_bramble",
		"goal": 5,
		"rep": 50,
	},
]

## Munitions (roue de sélection), dans l'ordre des emplacements.
const AMMO := [
	{
		"id": "base",
		"name": "BALLES ORDINAIRES",
		"bonus": 0.0,
		"item": "",
		"desc": "Infinies.",
	},
	{
		"id": "wood",
		"name": "BALLES EN BOIS",
		"bonus": 10.0,
		"item": "wood_bullet",
		"desc": "Plus de dégâts. Le chargeur se remplit avec ce qu'il reste ; à court, retour aux balles ordinaires.",
	},
]

## Recettes de la sphère (qty : exemplaires produits par fabrication).
const RECIPES := [
	{
		"id": "potion_heal",
		"cost": {
			"moss_leaf": 5,
		},
		"qty": 1,
	},
	{
		"id": "wood_bullet",
		"cost": {
			"bark": 1,
		},
		"qty": 10,
		"unlock": "wood_bullet",
	},
]
