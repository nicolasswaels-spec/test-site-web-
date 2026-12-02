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
	"stats.points_per_level": 5.0,
	"stats.crit_base": 0.05,
	"stats.crit_mult": 1.5,
	"stats.head_mult": 1.5,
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
	"bramble.safe_r": 280.0,
	"bramble.max_dist": 99999.0,
	"bramble.min_density": 0.55,
	"bramble.water_margin": 3.0,
	"bramble.reduced_zone": "mushroom_zone",
	"bramble.reduced_mult": 0.5,
	"monsters.hunt_r": 14.0,
	"bramble.lv_dist_min": 350.0,
	"bramble.lv_dist_max": 1700.0,
	"bramble.lv_spread": 0.6,
	"champi.name": "CHAMPIGNARD",
	"champi.zone": "mushroom_zone",
	"champi.group_chance": 0.6,
	"champi.group_min": 3.0,
	"champi.group_max": 5.0,
	"champi.wake_r": 11.0,
	"champi.aggro_r": 18.0,
	"champi.leash_r": 60.0,
	"champi.walk": 1.4,
	"champi.run": 4.6,
	"champi.bonk_dmg": 3.0,
	"champi.bonk_range": 1.7,
	"champi.spore_dmg": 3.0,
	"champi.spore_speed": 11.0,
	"champi.spore_min": 6.0,
	"champi.spore_max": 16.0,
	"champi.cloud_dps": 2.0,
	"champi.cloud_r": 3.0,
	"champi.cloud_time": 3.5,
	"champi.cloud_cd": 10.0,
	"champi.ring_dmg": 2.0,
	"champi.ring_bonus": 0.15,
	"champi.ring_min": 3.0,
	"champi.ring_time": 4.0,
	"champi.ring_r": 4.5,
	"champi.ring_join_r": 22.0,
	"champi.ring_cd": 22.0,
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
	"moss.second_group": 0.28,
	"moss.home_r": 350.0,
	"moss.home_groups": 3.0,
	"moss.home_group_min": 1.0,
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
	"equip.pct_res_cap": 60.0,
	"equip.poison_time": 3.0,
	"chest.chance": 0.05,
	"chest.respawn": 3600.0,
	"chest.reach": 2.6,
	"rep.rank_cap": 2.0,
	"rep.death_loss": 0.2,
	"items.potion_heal.heal": 10.0,
	"items.potion_revive.hp": 0.1,
	"items.potion_revive.invuln": 3.0,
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
	1350,
	1750,
	2200,
	2700,
	3250,
	3850,
	4500,
	5200,
	5950,
	6750,
	7600,
	8500,
	9450,
	10450,
	11500,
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
		"harvest": true,
	},
	"ore": {
		"name": "MINERAI DE BRAISE",
		"desc": "Un éclat de roche bleutée veiné d'orange : il reste tiède, comme une braise qui dort.",
		"how": "Rocher de braise (veines orange luisantes).",
		"harvest": true,
	},
	"flower": {
		"name": "FLEUR D'AURORE",
		"desc": "Une grosse fleur en clochette, rose et or, qui garde un peu de la lumière du matin.",
		"how": "Buisson d'aurore (grosses fleurs roses et dorées).",
		"harvest": true,
	},
	"resin": {
		"name": "RÉSINE D'AMBRE",
		"desc": "Une goutte de résine dorée, durcie, qui sent le pin chaud. Une minuscule lueur y est prise.",
		"how": "Pin à résine (coulures d'ambre luisantes sur le tronc).",
		"harvest": true,
	},
	"mushroom": {
		"name": "CHAMPIGNON LUMINESCENT",
		"desc": "Un petit champignon au chapeau bleu nuit, piqueté de points qui brillent comme des étoiles.",
		"how": "Cercle de champignons (sous-bois humides).",
		"harvest": true,
	},
	"berry": {
		"name": "BAIES DE CRÉPUSCULE",
		"desc": "Une grappe de baies violettes, couvertes d'une pruine argentée. Sucrées, un peu acides.",
		"how": "Buisson à baies (lisières et plaines).",
		"harvest": true,
	},
	"quartz": {
		"name": "QUARTZ LUNAIRE",
		"desc": "Un prisme de quartz laiteux qui capte la lumière de la lune et la rend en reflets bleus.",
		"how": "Rocher de quartz (hauteurs).",
		"harvest": true,
	},
	"potion_revive": {
		"name": "POTION DE RÉSURRECTION",
		"desc": "Une fiole ailée de lumière dorée, où flotte une plume de phénix. Activée, elle te relève sur place quand tu tombes, avec un peu de vie.",
		"how": "Pas encore obtenable (menu TEST).",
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
	"moss_pearl": {
		"name": "PERLE DE MOUSSE",
		"desc": "Une petite perle verte et duveteuse que les chats mousse gardent au creux de leur pelage.",
		"how": "Chat mousse (rare).",
		"loot": true,
		"rare": true,
	},
	"moon_velvet": {
		"name": "VELOURS LUNAIRE",
		"desc": "Le duvet tombé des bois d'un faon lunaire, doux comme un nuage.",
		"how": "Faon lunaire (commun).",
		"loot": true,
		"rare": false,
	},
	"moon_antler": {
		"name": "BOIS DE LUNE",
		"desc": "Un fragment de bois en croissant de lune, qui luit doucement la nuit.",
		"how": "Faon lunaire (rare).",
		"loot": true,
		"rare": true,
	},
	"frost_moss": {
		"name": "MOUSSE GIVRÉE",
		"desc": "Une touffe de mousse pâle couverte de givre, qui ne fond jamais.",
		"how": "Chat mousse givré (commun).",
		"loot": true,
		"rare": false,
	},
	"frost_crystal": {
		"name": "CRISTAL DE GIVRE",
		"desc": "Un cristal de glace bleu clair, froid au toucher, qui scintille.",
		"how": "Chat mousse givré (rare).",
		"loot": true,
		"rare": true,
	},
	"snail_jelly": {
		"name": "GELÉE D'ESCARGOT",
		"desc": "Une petite fiole de gelée turquoise, collante et lumineuse.",
		"how": "Escargot-champignon (commun).",
		"loot": true,
		"rare": false,
	},
	"mushroom_shell": {
		"name": "COQUILLE-CHAMPIGNON",
		"desc": "Une coquille vide en forme de petite maison champignon, avec sa porte ronde.",
		"how": "Escargot-champignon (rare).",
		"loot": true,
		"rare": true,
	},
	"lily_petal": {
		"name": "PÉTALE DE NÉNUPHAR",
		"desc": "Un grand pétale rose de nénuphar, encore perlé d'eau.",
		"how": "Grenouille-nénuphar (commun).",
		"loot": true,
		"rare": false,
	},
	"pond_pearl": {
		"name": "PERLE D'ÉTANG",
		"desc": "Une perle irisée turquoise, trouvée au fond des étangs.",
		"how": "Grenouille-nénuphar (rare).",
		"loot": true,
		"rare": true,
	},
	"smooth_pebble": {
		"name": "GALET POLI",
		"desc": "Un galet lisse et doux, poli par la rivière.",
		"how": "Loutre-feuille (commun).",
		"loot": true,
		"rare": false,
	},
	"singing_shell": {
		"name": "COQUILLAGE CHANTANT",
		"desc": "Un coquillage nacré : on y entend une petite mélodie.",
		"how": "Loutre-feuille (rare).",
		"loot": true,
		"rare": true,
	},
	"warm_ash": {
		"name": "CENDRE TIÈDE",
		"desc": "Une petite bourse de cendre grise encore tiède.",
		"how": "Chat de braise (commun).",
		"loot": true,
		"rare": false,
	},
	"eternal_ember": {
		"name": "BRAISE ÉTERNELLE",
		"desc": "Une braise qui ne s'éteint jamais, chaude mais douce.",
		"how": "Chat de braise (rare).",
		"loot": true,
		"rare": true,
	},
	"obsidian_shard": {
		"name": "ÉCLAT D'OBSIDIENNE",
		"desc": "Un éclat d'obsidienne noire, tranchant et brillant.",
		"how": "Escargot d'obsidienne (commun).",
		"loot": true,
		"rare": false,
	},
	"obsidian_lantern": {
		"name": "LANTERNE D'OBSIDIENNE",
		"desc": "Une minuscule fenêtre d'obsidienne d'où filtre une lumière chaude.",
		"how": "Escargot d'obsidienne (rare).",
		"loot": true,
		"rare": true,
	},
	"pumice": {
		"name": "PIERRE PONCE",
		"desc": "Une pierre ponce grise, légère comme une plume.",
		"how": "Tortue-volcan (commun).",
		"loot": true,
		"rare": false,
	},
	"crater_heart": {
		"name": "CŒUR DE CRATÈRE",
		"desc": "Un petit cœur de lave refroidie qui fume encore doucement.",
		"how": "Tortue-volcan (rare).",
		"loot": true,
		"rare": true,
	},
	"phoenix_down": {
		"name": "DUVET DE PHÉNIX",
		"desc": "Une touffe de duvet orangé, chaude comme un soleil levant.",
		"how": "Poussin phénix (commun).",
		"loot": true,
		"rare": false,
	},
	"phoenix_feather": {
		"name": "PLUME DE PHÉNIX",
		"desc": "Une plume flamboyante dont la pointe brûle sans se consumer.",
		"how": "Poussin phénix (rare).",
		"loot": true,
		"rare": true,
	},
	"coal": {
		"name": "CHARBON",
		"desc": "Un morceau de charbon noir, bon combustible.",
		"how": "Taupe-charbon (commun).",
		"loot": true,
		"rare": false,
	},
	"rough_diamond": {
		"name": "DIAMANT BRUT",
		"desc": "Un diamant brut, déniché au fond des galeries.",
		"how": "Taupe-charbon (rare).",
		"loot": true,
		"rare": true,
	},
	"ancient_thorn": {
		"name": "ÉPINE ANCIENNE",
		"desc": "Une grande épine noire, dure comme du fer.",
		"how": "Ronceux ancien (commun).",
		"loot": true,
		"rare": false,
	},
	"red_sphere_shard": {
		"name": "ÉCLAT DE SPHÈRE ROUGE",
		"desc": "Un éclat de la sphère rouge qui corrompt la forêt. Il pulse.",
		"how": "Ronceux ancien (rare).",
		"loot": true,
		"rare": true,
	},
	"armor_bark": {
		"name": "ÉCORCE D'ARMURE",
		"desc": "Une plaque d'écorce épaisse, presque une armure.",
		"how": "Sanglier-racine alpha (commun).",
		"loot": true,
		"rare": false,
	},
	"back_crystal": {
		"name": "CRISTAL DORSAL",
		"desc": "Une pointe de cristal rouge arrachée au dos d'un alpha.",
		"how": "Sanglier-racine alpha (rare).",
		"loot": true,
		"rare": true,
	},
	"toxic_spores": {
		"name": "SPORES TOXIQUES",
		"desc": "Une fiole de spores vert pâle. Surtout ne pas ouvrir.",
		"how": "Champignard toxique (commun).",
		"loot": true,
		"rare": false,
	},
	"poison_gland": {
		"name": "GLANDE À POISON",
		"desc": "Une glande violette gorgée de poison luminescent.",
		"how": "Champignard toxique (rare).",
		"loot": true,
		"rare": true,
	},
	"rune_stone": {
		"name": "PIERRE RUNIQUE",
		"desc": "Un bloc de pierre gravé d'une rune éteinte.",
		"how": "Golem runique corrompu (commun).",
		"loot": true,
		"rare": false,
	},
	"red_rune_core": {
		"name": "NOYAU RUNIQUE ROUGE",
		"desc": "Le cœur rouge d'un golem corrompu, encore chaud.",
		"how": "Golem runique corrompu (rare).",
		"loot": true,
		"rare": true,
	},
	"charred_thorn": {
		"name": "RONCE CALCINÉE",
		"desc": "Une ronce noircie par le feu, aux épines encore rougeoyantes.",
		"how": "Ronceux calciné (commun).",
		"loot": true,
		"rare": false,
	},
	"ember_heart": {
		"name": "CŒUR DE BRAISE",
		"desc": "Un cœur de ronces brûlées où couve une braise vive.",
		"how": "Ronceux calciné (rare).",
		"loot": true,
		"rare": true,
	},
	"basalt_plate": {
		"name": "PLAQUE DE BASALTE",
		"desc": "Une plaque de basalte noir veinée de lave refroidie.",
		"how": "Sanglier de magma (commun).",
		"loot": true,
		"rare": false,
	},
	"obsidian_tusk": {
		"name": "DÉFENSE D'OBSIDIENNE",
		"desc": "Une défense d'obsidienne parcourue de lave.",
		"how": "Sanglier de magma (rare).",
		"loot": true,
		"rare": true,
	},
	"spore_ash": {
		"name": "CENDRE DE SPORES",
		"desc": "Des spores calcinées, chaudes et étouffantes.",
		"how": "Champignard de cendre (commun).",
		"loot": true,
		"rare": false,
	},
	"burning_cap": {
		"name": "CHAPEAU ARDENT",
		"desc": "Un morceau de chapeau de champignon qui brûle doucement.",
		"how": "Champignard de cendre (rare).",
		"loot": true,
		"rare": true,
	},
	"obsidian_block": {
		"name": "BLOC D'OBSIDIENNE",
		"desc": "Un bloc d'obsidienne lourd et parfaitement lisse.",
		"how": "Golem d'obsidienne (commun).",
		"loot": true,
		"rare": false,
	},
	"molten_core": {
		"name": "NOYAU EN FUSION",
		"desc": "Le cœur en fusion d'un golem d'obsidienne. Ne pas toucher.",
		"how": "Golem d'obsidienne (rare).",
		"loot": true,
		"rare": true,
	},
	"burning_thorn": {
		"name": "ÉPINE ARDENTE",
		"desc": "Une longue épine brûlante, qui fume encore.",
		"how": "Ronceux ancien des cendres (commun).",
		"loot": true,
		"rare": false,
	},
	"ember_crown": {
		"name": "COURONNE DE BRAISE",
		"desc": "La couronne d'épines ardentes d'un ancien. Précieuse.",
		"how": "Ronceux ancien des cendres (rare).",
		"loot": true,
		"rare": true,
	},
	"magma_scale": {
		"name": "ÉCAILLE DE MAGMA",
		"desc": "Une écaille de croûte noire, chaude, bordée de lave.",
		"how": "Serpent de magma (commun).",
		"loot": true,
		"rare": false,
	},
	"lava_fang": {
		"name": "CROC DE LAVE",
		"desc": "Un croc incandescent qui goutte de lave.",
		"how": "Serpent de magma (rare).",
		"loot": true,
		"rare": true,
	},
	"ash_veil": {
		"name": "VOILE DE CENDRE",
		"desc": "Un lambeau de voile de cendre qui flotte tout seul.",
		"how": "Spectre de cendre (commun).",
		"loot": true,
		"rare": false,
	},
	"spectral_essence": {
		"name": "ESSENCE SPECTRALE",
		"desc": "Une fiole où tourbillonne une âme de cendre et de braises.",
		"how": "Spectre de cendre (rare).",
		"loot": true,
		"rare": true,
	},
	"bramble_thorn": {
		"name": "RONCE",
		"desc": "Une bouture de ronce noire aux épines encore rougies. Souple et coriace.",
		"how": "Ronceux (commun).",
		"loot": true,
		"rare": false,
	},
	"bramble_heart": {
		"name": "CŒUR DE RONCE",
		"desc": "Un cœur d'épines tressées, où bat encore une lueur rouge. Rare.",
		"how": "Ronceux (rare).",
		"loot": true,
		"rare": true,
	},
	"spores": {
		"name": "SPORES DE CHAMPIGNARD",
		"desc": "Une petite bourse de spores luminescentes. Ne pas respirer.",
		"how": "Champignard (commun).",
		"loot": true,
		"rare": false,
	},
	"mycelium_heart": {
		"name": "CŒUR DE MYCÉLIUM",
		"desc": "Un noyau de filaments blancs où poussent de minuscules champignons lumineux. Rare.",
		"how": "Champignard (rare).",
		"loot": true,
		"rare": true,
	},
	"bark_fang": {
		"name": "CROC D'ÉCORCE",
		"desc": "Un croc de bois dur, aussi tranchant qu'une lame.",
		"how": "Loup-écorce (commun).",
		"loot": true,
		"rare": false,
	},
	"amber_eye": {
		"name": "ŒIL D'AMBRE",
		"desc": "Une gemme d'ambre en forme d'œil, tiède, qui semble encore regarder. Rare.",
		"how": "Loup-écorce (rare).",
		"loot": true,
		"rare": true,
	},
	"knotted_root": {
		"name": "RACINE NOUEUSE",
		"desc": "Un morceau de racine épais et noueux, encore plein de terre.",
		"how": "Sanglier-racine (commun).",
		"loot": true,
		"rare": false,
	},
	"ancestral_tusk": {
		"name": "DÉFENSE ANCESTRALE",
		"desc": "Une défense de racine polie, veinée de sève dorée et gravée de runes. Rare.",
		"how": "Sanglier-racine (rare).",
		"loot": true,
		"rare": true,
	},
	"eq_ronce_amulet": {
		"name": "AMULETTE D'ÉPINES",
		"desc": "Un nœud de ronces noires serré autour d'un cœur d'épines qui rougeoie.",
		"how": "Création à la sphère (panoplie de la ronce noire).",
		"equip": true,
	},
	"eq_ronce_ring": {
		"name": "ANNEAU DE RONCE",
		"desc": "Une tige de ronce enroulée sur elle-même ; ses épines piquent qui s'approche trop.",
		"how": "Création à la sphère (panoplie de la ronce noire).",
		"equip": true,
	},
	"eq_ronce_belt": {
		"name": "CEINTURE TRESSÉE",
		"desc": "Des ronces tressées serré, fermées par un nœud d'épines encore chaud.",
		"how": "Création à la sphère (panoplie de la ronce noire).",
		"equip": true,
	},
	"eq_ronce_boots": {
		"name": "BOTTES ÉPINEUSES",
		"desc": "Du cuir d'écorce hérissé d'épines rougies : on ne les frappe pas impunément.",
		"how": "Création à la sphère (panoplie de la ronce noire).",
		"equip": true,
	},
	"eq_ronce_cape": {
		"name": "CAPE DE RONCES NOIRES",
		"desc": "Une cape de ronces et de feuilles sombres ; des braises couvent entre les épines.",
		"how": "Création à la sphère (panoplie de la ronce noire).",
		"equip": true,
	},
	"eq_myc_amulet": {
		"name": "AMULETTE DE SPORES",
		"desc": "Un petit chapeau violet serti de racines ; il souffle des spores à chaque tir.",
		"how": "Création à la sphère (panoplie du mycélium).",
		"equip": true,
	},
	"eq_myc_ring": {
		"name": "ANNEAU MYCÉLIEN",
		"desc": "Une racine pâle cerclée de mycélium luisant.",
		"how": "Création à la sphère (panoplie du mycélium).",
		"equip": true,
	},
	"eq_myc_belt": {
		"name": "CEINTURE DE RACINES",
		"desc": "Des racines tressées où poussent de petits champignons en console.",
		"how": "Création à la sphère (panoplie du mycélium).",
		"equip": true,
	},
	"eq_myc_boots": {
		"name": "BOTTES DE CHAMPIGNARD",
		"desc": "Des pieds de racine solides comme ceux d'un champignard.",
		"how": "Création à la sphère (panoplie du mycélium).",
		"equip": true,
	},
	"eq_myc_cape": {
		"name": "CAPE-CHAPEAU",
		"desc": "Un grand chapeau violet en guise de capuche, des lamelles pour manteau.",
		"how": "Création à la sphère (panoplie du mycélium).",
		"equip": true,
	},
	"eq_faon_amulet": {
		"name": "AMULETTE DE BOIS DE LUNE",
		"desc": "Un fragment de bois de faon et un croissant d'argent ; il guide vers les trésors.",
		"how": "Création à la sphère (panoplie du faon lunaire).",
		"equip": true,
	},
	"eq_faon_ring": {
		"name": "ANNEAU DE VELOURS",
		"desc": "Du bois de faon poli, incrusté de velours lilas.",
		"how": "Création à la sphère (panoplie du faon lunaire).",
		"equip": true,
	},
	"eq_faon_belt": {
		"name": "CEINTURE DE VELOURS",
		"desc": "Un velours lilas tacheté de blanc, boucle en croissant de lune.",
		"how": "Création à la sphère (panoplie du faon lunaire).",
		"equip": true,
	},
	"eq_faon_boots": {
		"name": "BOTTES DU FAON",
		"desc": "Légères comme des sabots de faon : on court vers ce qui brille.",
		"how": "Création à la sphère (panoplie du faon lunaire).",
		"equip": true,
	},
	"eq_faon_cape": {
		"name": "CAPE DE VELOURS LUNAIRE",
		"desc": "Un velours lunaire, et deux petits bois sur la capuche.",
		"how": "Création à la sphère (panoplie du faon lunaire).",
		"equip": true,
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
	"moss": [
		{
			"item": "moss_pearl",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"fawn": [
		{
			"item": "moon_velvet",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "moon_antler",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"frost_cat": [
		{
			"item": "frost_moss",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "frost_crystal",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"mushroom_snail": [
		{
			"item": "snail_jelly",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "mushroom_shell",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"lily_frog": [
		{
			"item": "lily_petal",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "pond_pearl",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"leaf_otter": [
		{
			"item": "smooth_pebble",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "singing_shell",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"ember_cat": [
		{
			"item": "warm_ash",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "eternal_ember",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"obsidian_snail": [
		{
			"item": "obsidian_shard",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "obsidian_lantern",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"volcano_turtle": [
		{
			"item": "pumice",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "crater_heart",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"phoenix_chick": [
		{
			"item": "phoenix_down",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "phoenix_feather",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"coal_mole": [
		{
			"item": "coal",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "rough_diamond",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"elder_bramble": [
		{
			"item": "ancient_thorn",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "red_sphere_shard",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"alpha_boar": [
		{
			"item": "armor_bark",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "back_crystal",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"toxic_shroom": [
		{
			"item": "toxic_spores",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "poison_gland",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"rune_golem": [
		{
			"item": "rune_stone",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "red_rune_core",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"charred_bramble": [
		{
			"item": "charred_thorn",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "ember_heart",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"magma_boar": [
		{
			"item": "basalt_plate",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "obsidian_tusk",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"ash_shroom": [
		{
			"item": "spore_ash",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "burning_cap",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"obsidian_golem": [
		{
			"item": "obsidian_block",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "molten_core",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"cinder_elder": [
		{
			"item": "burning_thorn",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "ember_crown",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"magma_serpent": [
		{
			"item": "magma_scale",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "lava_fang",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
	"ash_wraith": [
		{
			"item": "ash_veil",
			"chance": 0.25,
			"min": 1,
			"max": 1,
			"rare": false,
		},
		{
			"item": "spectral_essence",
			"chance": 0.05,
			"min": 1,
			"max": 1,
			"rare": true,
		},
	],
}

## Récompenses des passages de rang : rang -> {level_cap, upgrade_tier}.
const RANK_REWARDS := {
	"VOYAGEUR": {
		"level_cap": 10,
		"upgrade_tier": 1,
	},
}

## Caractéristiques (éléments) et coût des paliers : id -> [[à partir de, points par palier]...].
const STATS := [
	{
		"id": "fire",
		"name": "VITALITÉ",
		"element": "Feu",
		"desc": "+2 PV maximum",
		"value": 2.0,
	},
	{
		"id": "earth",
		"name": "FORCE",
		"element": "Terre",
		"desc": "+1 % de dégâts",
		"value": 0.01,
	},
	{
		"id": "air",
		"name": "PRÉCISION",
		"element": "Air",
		"desc": "+1 % de chance de coup critique",
		"value": 0.01,
	},
	{
		"id": "water",
		"name": "CHANCE",
		"element": "Eau",
		"desc": "+1 % de butin (ressources communes et rares)",
		"value": 0.01,
	},
]
const STAT_COSTS := {
	"fire": [
		[
			0,
			1,
		],
	],
	"earth": [
		[
			0,
			1,
		],
		[
			15,
			2,
		],
		[
			30,
			3,
		],
	],
	"air": [
		[
			0,
			1,
		],
		[
			15,
			2,
		],
		[
			30,
			3,
		],
	],
	"water": [
		[
			0,
			1,
		],
		[
			15,
			2,
		],
		[
			30,
			3,
		],
	],
}

## Améliorations du pistolet usé (une entrée par niveau).
const WEAPON_UPGRADES := [
	{
		"id": "mag",
		"name": "CHARGEUR",
		"level": 1,
		"value": 2.0,
		"unit": "balles en plus",
		"rank": "VOYAGEUR",
		"quest": "",
		"cost": {
			"bramble_thorn": 15,
			"moss_leaf": 20,
		},
	},
	{
		"id": "handling",
		"name": "MANIABILITÉ",
		"level": 1,
		"value": 0.15,
		"unit": "rechargement plus rapide (%)",
		"rank": "VOYAGEUR",
		"quest": "",
		"cost": {
			"ore": 5,
			"bark": 15,
		},
	},
	{
		"id": "power",
		"name": "PUISSANCE MAGIQUE",
		"level": 1,
		"value": 5.0,
		"unit": "dégâts en plus",
		"rank": "VOYAGEUR",
		"quest": "PREMIER VOYAGE",
		"cost": {
			"bramble_heart": 1,
		},
	},
]

## Récolte : éléments de la forêt (chance par zone, taux d'obtention, repousse).
const HARVEST := [
	{
		"id": "bark",
		"name": "BOULEAU LUNAIRE",
		"item": "bark",
		"chance": 0.55,
		"drop": 1.0,
		"regrow": 600.0,
		"where": "En forêt, au sec, loin des chemins.",
		"family": "arbre",
		"zone": "",
	},
	{
		"id": "ore",
		"name": "ROCHER DE BRAISE",
		"item": "ore",
		"chance": 0.4,
		"drop": 0.4,
		"regrow": 900.0,
		"where": "Pentes et hauteurs.",
		"family": "rocher",
		"zone": "",
	},
	{
		"id": "flower",
		"name": "BUISSON D'AURORE",
		"item": "flower",
		"chance": 0.6,
		"drop": 0.7,
		"regrow": 480.0,
		"where": "Plaines et bords de l'eau.",
		"family": "fleur",
		"zone": "",
	},
	{
		"id": "resin",
		"name": "PIN À RÉSINE",
		"item": "resin",
		"chance": 0.4,
		"drop": 1.0,
		"regrow": 720.0,
		"where": "Forêt, pentes douces.",
		"family": "arbre",
		"zone": "",
	},
	{
		"id": "mushroom",
		"name": "CERCLE DE CHAMPIGNONS",
		"item": "mushroom",
		"chance": 0.9,
		"drop": 0.7,
		"regrow": 540.0,
		"where": "Zone aux champignons.",
		"family": "fleur",
		"zone": "mushroom_zone",
	},
	{
		"id": "berry",
		"name": "BUISSON À BAIES",
		"item": "berry",
		"chance": 0.5,
		"drop": 0.7,
		"regrow": 480.0,
		"where": "Lisières et plaines.",
		"family": "fleur",
		"zone": "",
	},
	{
		"id": "quartz",
		"name": "ROCHER DE QUARTZ",
		"item": "quartz",
		"chance": 0.3,
		"drop": 0.4,
		"regrow": 1200.0,
		"where": "Hauteurs et montagnes.",
		"family": "rocher",
		"zone": "",
	},
]

## Zones de la carte : contour (x, z), sommet (niveau max des monstres de la zone).
const ZONES := [
	{
		"id": "cat_meadow",
		"name": "PRAIRIE DES CHATS",
		"points": [
			[
				282.0,
				2.0,
			],
			[
				279.6,
				38.5,
			],
			[
				272.5,
				74.5,
			],
			[
				260.7,
				109.2,
			],
			[
				244.5,
				142.0,
			],
			[
				224.1,
				172.5,
			],
			[
				200.0,
				200.0,
			],
			[
				172.5,
				224.1,
			],
			[
				142.0,
				244.5,
			],
			[
				109.2,
				260.7,
			],
			[
				74.5,
				272.5,
			],
			[
				38.5,
				279.6,
			],
			[
				2.0,
				282.0,
			],
			[
				-34.5,
				279.6,
			],
			[
				-70.5,
				272.5,
			],
			[
				-105.2,
				260.7,
			],
			[
				-138.0,
				244.5,
			],
			[
				-168.5,
				224.1,
			],
			[
				-196.0,
				200.0,
			],
			[
				-220.1,
				172.5,
			],
			[
				-240.5,
				142.0,
			],
			[
				-256.7,
				109.2,
			],
			[
				-268.5,
				74.5,
			],
			[
				-275.6,
				38.5,
			],
			[
				-278.0,
				2.0,
			],
			[
				-275.6,
				-34.5,
			],
			[
				-268.5,
				-70.5,
			],
			[
				-256.7,
				-105.2,
			],
			[
				-240.5,
				-138.0,
			],
			[
				-220.1,
				-168.5,
			],
			[
				-196.0,
				-196.0,
			],
			[
				-168.5,
				-220.1,
			],
			[
				-138.0,
				-240.5,
			],
			[
				-105.2,
				-256.7,
			],
			[
				-70.5,
				-268.5,
			],
			[
				-34.5,
				-275.6,
			],
			[
				2.0,
				-278.0,
			],
			[
				38.5,
				-275.6,
			],
			[
				74.5,
				-268.5,
			],
			[
				109.2,
				-256.7,
			],
			[
				142.0,
				-240.5,
			],
			[
				172.5,
				-220.1,
			],
			[
				200.0,
				-196.0,
			],
			[
				224.1,
				-168.5,
			],
			[
				244.5,
				-138.0,
			],
			[
				260.7,
				-105.2,
			],
			[
				272.5,
				-70.5,
			],
			[
				279.6,
				-34.5,
			],
		],
		"peak": [
			2.0,
			2.0,
		],
		"peak_r": 0.0,
	},
	{
		"id": "mushroom_zone",
		"name": "ZONE AUX CHAMPIGNONS",
		"points": [
			[
				347.0,
				-65.0,
			],
			[
				250.0,
				-79.0,
			],
			[
				135.0,
				-195.0,
			],
			[
				176.0,
				-373.0,
			],
			[
				117.0,
				-472.0,
			],
			[
				79.0,
				-626.0,
			],
			[
				85.0,
				-799.0,
			],
			[
				172.0,
				-989.0,
			],
			[
				250.0,
				-1079.0,
			],
			[
				373.0,
				-1138.0,
			],
			[
				559.0,
				-1156.0,
			],
			[
				589.0,
				-1136.0,
			],
			[
				789.0,
				-1128.0,
			],
			[
				825.0,
				-1089.0,
			],
			[
				840.0,
				-1011.0,
			],
			[
				977.0,
				-1001.0,
			],
			[
				1135.0,
				-1124.0,
			],
			[
				1234.0,
				-1166.0,
			],
			[
				1270.0,
				-1118.0,
			],
			[
				1367.0,
				-1089.0,
			],
			[
				1401.0,
				-1054.0,
			],
			[
				1427.0,
				-1022.0,
			],
			[
				1413.0,
				-896.0,
			],
			[
				1362.0,
				-767.0,
			],
			[
				1060.0,
				-570.0,
			],
			[
				992.0,
				-444.0,
			],
			[
				821.0,
				-302.0,
			],
			[
				721.0,
				-146.0,
			],
			[
				563.0,
				-154.0,
			],
		],
		"peak": [
			921.0,
			-528.0,
		],
		"peak_r": 40.0,
	},
]

## Champignard : un élément par niveau (1 à 20).
const CHAMPI_LEVELS := [
	{
		"level": 1,
		"hp": 30.0,
		"dmg": 1.0,
		"speed": 1.35,
		"size": 0.55,
		"rep": 2,
		"xp": 5,
	},
	{
		"level": 2,
		"hp": 35.0,
		"dmg": 1.27,
		"speed": 1.32,
		"size": 0.65,
		"rep": 3,
		"xp": 8,
	},
	{
		"level": 3,
		"hp": 45.0,
		"dmg": 1.54,
		"speed": 1.29,
		"size": 0.75,
		"rep": 4,
		"xp": 11,
	},
	{
		"level": 4,
		"hp": 50.0,
		"dmg": 1.81,
		"speed": 1.26,
		"size": 0.85,
		"rep": 5,
		"xp": 14,
	},
	{
		"level": 5,
		"hp": 60.0,
		"dmg": 2.08,
		"speed": 1.22,
		"size": 0.95,
		"rep": 6,
		"xp": 17,
	},
	{
		"level": 6,
		"hp": 75.0,
		"dmg": 2.35,
		"speed": 1.19,
		"size": 1.05,
		"rep": 7,
		"xp": 20,
	},
	{
		"level": 7,
		"hp": 90.0,
		"dmg": 2.62,
		"speed": 1.16,
		"size": 1.15,
		"rep": 8,
		"xp": 23,
	},
	{
		"level": 8,
		"hp": 105.0,
		"dmg": 2.89,
		"speed": 1.13,
		"size": 1.25,
		"rep": 9,
		"xp": 26,
	},
	{
		"level": 9,
		"hp": 130.0,
		"dmg": 3.16,
		"speed": 1.1,
		"size": 1.35,
		"rep": 10,
		"xp": 29,
	},
	{
		"level": 10,
		"hp": 155.0,
		"dmg": 3.43,
		"speed": 1.07,
		"size": 1.45,
		"rep": 11,
		"xp": 32,
	},
	{
		"level": 11,
		"hp": 185.0,
		"dmg": 3.7,
		"speed": 1.03,
		"size": 1.55,
		"rep": 12,
		"xp": 35,
	},
	{
		"level": 12,
		"hp": 225.0,
		"dmg": 3.97,
		"speed": 1.0,
		"size": 1.65,
		"rep": 13,
		"xp": 38,
	},
	{
		"level": 13,
		"hp": 265.0,
		"dmg": 4.24,
		"speed": 0.97,
		"size": 1.75,
		"rep": 14,
		"xp": 41,
	},
	{
		"level": 14,
		"hp": 320.0,
		"dmg": 4.51,
		"speed": 0.94,
		"size": 1.85,
		"rep": 15,
		"xp": 44,
	},
	{
		"level": 15,
		"hp": 385.0,
		"dmg": 4.78,
		"speed": 0.91,
		"size": 1.95,
		"rep": 16,
		"xp": 47,
	},
	{
		"level": 16,
		"hp": 460.0,
		"dmg": 5.05,
		"speed": 0.88,
		"size": 2.05,
		"rep": 17,
		"xp": 50,
	},
	{
		"level": 17,
		"hp": 555.0,
		"dmg": 5.32,
		"speed": 0.84,
		"size": 2.15,
		"rep": 18,
		"xp": 53,
	},
	{
		"level": 18,
		"hp": 665.0,
		"dmg": 5.59,
		"speed": 0.81,
		"size": 2.25,
		"rep": 19,
		"xp": 56,
	},
	{
		"level": 19,
		"hp": 800.0,
		"dmg": 5.86,
		"speed": 0.78,
		"size": 2.35,
		"rep": 20,
		"xp": 59,
	},
	{
		"level": 20,
		"hp": 960.0,
		"dmg": 6.13,
		"speed": 0.75,
		"size": 2.45,
		"rep": 21,
		"xp": 62,
	},
]

## Équipements : caractéristiques, panoplies (bonus par point de panoplie), objets (niveaux 1 à 5).
const EQUIP_STATS := [
	{
		"id": "flat_dmg",
		"name": "DOMMAGES FIXES",
		"unit": "pt",
		"desc": "Ajoutés à chaque tir qui touche (avant critique et tir dans la tête).",
	},
	{
		"id": "thorns",
		"name": "RENVOI DE DOMMAGES",
		"unit": "pt",
		"desc": "Un monstre qui nous frappe subit ces dégâts.",
	},
	{
		"id": "flat_res",
		"name": "RÉSISTANCE FIXE",
		"unit": "pt",
		"desc": "Retirée de chaque coup reçu (3 dégâts − 1 = 2).",
	},
	{
		"id": "pct_res",
		"name": "RÉSISTANCE",
		"unit": "%",
		"desc": "Part des dégâts reçus annulée (plafond : paramètre ci-dessous).",
	},
	{
		"id": "poison",
		"name": "EMPOISONNEMENT",
		"unit": "%",
		"desc": "Part des dégâts d'un tir réinfligée en poison sur 3 s.",
	},
	{
		"id": "hp",
		"name": "VIE",
		"unit": "pt",
		"desc": "PV maximum en plus.",
	},
	{
		"id": "loot",
		"name": "BUTIN",
		"unit": "%",
		"desc": "Ajouté aux chances d'obtention (comme la CHANCE).",
	},
]
const EQUIP_SETS := [
	{
		"id": "ronce",
		"name": "PANOPLIE DE LA RONCE NOIRE",
		"stat1": "flat_dmg",
		"per1": 0.6,
		"stat2": "thorns",
		"per2": 1.0,
		"goal": "kill_bramble",
		"goal_name": "Ronceux vaincus",
	},
	{
		"id": "myc",
		"name": "PANOPLIE DU MYCÉLIUM",
		"stat1": "pct_res",
		"per1": 0.5,
		"stat2": "poison",
		"per2": 1.0,
		"goal": "kill_champi",
		"goal_name": "Champignards vaincus",
	},
	{
		"id": "faon",
		"name": "PANOPLIE DU FAON LUNAIRE",
		"stat1": "hp",
		"per1": 2.0,
		"stat2": "loot",
		"per2": 1.0,
		"goal": "harvest",
		"goal_name": "Récoltes réussies",
	},
]
const EQUIPMENT := {
	"eq_ronce_amulet": {
		"name": "AMULETTE D'ÉPINES",
		"set": "ronce",
		"slot": "amulet",
		"stat1": "flat_dmg",
		"stat2": "",
		"desc": "Un nœud de ronces noires serré autour d'un cœur d'épines qui rougeoie.",
		"levels": [
			{
				"v1": 2.0,
				"v2": 0.0,
				"next": 20,
			},
			{
				"v1": 3.0,
				"v2": 0.0,
				"next": 60,
			},
			{
				"v1": 4.0,
				"v2": 0.0,
				"next": 150,
			},
			{
				"v1": 5.0,
				"v2": 0.0,
				"next": 300,
			},
			{
				"v1": 7.0,
				"v2": 0.0,
				"next": 0,
			},
		],
	},
	"eq_ronce_ring": {
		"name": "ANNEAU DE RONCE",
		"set": "ronce",
		"slot": "ring",
		"stat1": "flat_dmg",
		"stat2": "thorns",
		"desc": "Une tige de ronce enroulée sur elle-même ; ses épines piquent qui s'approche trop.",
		"levels": [
			{
				"v1": 1.0,
				"v2": 1.0,
				"next": 20,
			},
			{
				"v1": 2.0,
				"v2": 1.0,
				"next": 60,
			},
			{
				"v1": 3.0,
				"v2": 2.0,
				"next": 150,
			},
			{
				"v1": 4.0,
				"v2": 2.0,
				"next": 300,
			},
			{
				"v1": 5.0,
				"v2": 3.0,
				"next": 0,
			},
		],
	},
	"eq_ronce_belt": {
		"name": "CEINTURE TRESSÉE",
		"set": "ronce",
		"slot": "belt",
		"stat1": "thorns",
		"stat2": "",
		"desc": "Des ronces tressées serré, fermées par un nœud d'épines encore chaud.",
		"levels": [
			{
				"v1": 2.0,
				"v2": 0.0,
				"next": 20,
			},
			{
				"v1": 3.0,
				"v2": 0.0,
				"next": 60,
			},
			{
				"v1": 4.0,
				"v2": 0.0,
				"next": 150,
			},
			{
				"v1": 5.0,
				"v2": 0.0,
				"next": 300,
			},
			{
				"v1": 7.0,
				"v2": 0.0,
				"next": 0,
			},
		],
	},
	"eq_ronce_boots": {
		"name": "BOTTES ÉPINEUSES",
		"set": "ronce",
		"slot": "boots",
		"stat1": "thorns",
		"stat2": "flat_dmg",
		"desc": "Du cuir d'écorce hérissé d'épines rougies : on ne les frappe pas impunément.",
		"levels": [
			{
				"v1": 1.0,
				"v2": 1.0,
				"next": 20,
			},
			{
				"v1": 2.0,
				"v2": 1.0,
				"next": 60,
			},
			{
				"v1": 3.0,
				"v2": 2.0,
				"next": 150,
			},
			{
				"v1": 4.0,
				"v2": 2.0,
				"next": 300,
			},
			{
				"v1": 5.0,
				"v2": 3.0,
				"next": 0,
			},
		],
	},
	"eq_ronce_cape": {
		"name": "CAPE DE RONCES NOIRES",
		"set": "ronce",
		"slot": "cape",
		"stat1": "flat_dmg",
		"stat2": "thorns",
		"desc": "Une cape de ronces et de feuilles sombres ; des braises couvent entre les épines.",
		"levels": [
			{
				"v1": 1.0,
				"v2": 1.0,
				"next": 20,
			},
			{
				"v1": 2.0,
				"v2": 2.0,
				"next": 60,
			},
			{
				"v1": 2.0,
				"v2": 3.0,
				"next": 150,
			},
			{
				"v1": 3.0,
				"v2": 4.0,
				"next": 300,
			},
			{
				"v1": 4.0,
				"v2": 5.0,
				"next": 0,
			},
		],
	},
	"eq_myc_amulet": {
		"name": "AMULETTE DE SPORES",
		"set": "myc",
		"slot": "amulet",
		"stat1": "poison",
		"stat2": "pct_res",
		"desc": "Un petit chapeau violet serti de racines ; il souffle des spores à chaque tir.",
		"levels": [
			{
				"v1": 5.0,
				"v2": 1.0,
				"next": 30,
			},
			{
				"v1": 7.0,
				"v2": 1.0,
				"next": 90,
			},
			{
				"v1": 9.0,
				"v2": 2.0,
				"next": 200,
			},
			{
				"v1": 11.0,
				"v2": 2.0,
				"next": 400,
			},
			{
				"v1": 14.0,
				"v2": 3.0,
				"next": 0,
			},
		],
	},
	"eq_myc_ring": {
		"name": "ANNEAU MYCÉLIEN",
		"set": "myc",
		"slot": "ring",
		"stat1": "pct_res",
		"stat2": "flat_res",
		"desc": "Une racine pâle cerclée de mycélium luisant.",
		"levels": [
			{
				"v1": 2.0,
				"v2": 0.0,
				"next": 30,
			},
			{
				"v1": 3.0,
				"v2": 0.0,
				"next": 90,
			},
			{
				"v1": 4.0,
				"v2": 1.0,
				"next": 200,
			},
			{
				"v1": 5.0,
				"v2": 1.0,
				"next": 400,
			},
			{
				"v1": 6.0,
				"v2": 1.0,
				"next": 0,
			},
		],
	},
	"eq_myc_belt": {
		"name": "CEINTURE DE RACINES",
		"set": "myc",
		"slot": "belt",
		"stat1": "flat_res",
		"stat2": "",
		"desc": "Des racines tressées où poussent de petits champignons en console.",
		"levels": [
			{
				"v1": 1.0,
				"v2": 0.0,
				"next": 30,
			},
			{
				"v1": 1.0,
				"v2": 0.0,
				"next": 90,
			},
			{
				"v1": 2.0,
				"v2": 0.0,
				"next": 200,
			},
			{
				"v1": 2.0,
				"v2": 0.0,
				"next": 400,
			},
			{
				"v1": 3.0,
				"v2": 0.0,
				"next": 0,
			},
		],
	},
	"eq_myc_boots": {
		"name": "BOTTES DE CHAMPIGNARD",
		"set": "myc",
		"slot": "boots",
		"stat1": "flat_res",
		"stat2": "pct_res",
		"desc": "Des pieds de racine solides comme ceux d'un champignard.",
		"levels": [
			{
				"v1": 1.0,
				"v2": 1.0,
				"next": 30,
			},
			{
				"v1": 1.0,
				"v2": 2.0,
				"next": 90,
			},
			{
				"v1": 1.0,
				"v2": 3.0,
				"next": 200,
			},
			{
				"v1": 2.0,
				"v2": 4.0,
				"next": 400,
			},
			{
				"v1": 2.0,
				"v2": 5.0,
				"next": 0,
			},
		],
	},
	"eq_myc_cape": {
		"name": "CAPE-CHAPEAU",
		"set": "myc",
		"slot": "cape",
		"stat1": "poison",
		"stat2": "pct_res",
		"desc": "Un grand chapeau violet en guise de capuche, des lamelles pour manteau.",
		"levels": [
			{
				"v1": 3.0,
				"v2": 2.0,
				"next": 30,
			},
			{
				"v1": 4.0,
				"v2": 3.0,
				"next": 90,
			},
			{
				"v1": 6.0,
				"v2": 4.0,
				"next": 200,
			},
			{
				"v1": 8.0,
				"v2": 5.0,
				"next": 400,
			},
			{
				"v1": 10.0,
				"v2": 6.0,
				"next": 0,
			},
		],
	},
	"eq_faon_amulet": {
		"name": "AMULETTE DE BOIS DE LUNE",
		"set": "faon",
		"slot": "amulet",
		"stat1": "loot",
		"stat2": "hp",
		"desc": "Un fragment de bois de faon et un croissant d'argent ; il guide vers les trésors.",
		"levels": [
			{
				"v1": 3.0,
				"v2": 2.0,
				"next": 20,
			},
			{
				"v1": 4.0,
				"v2": 3.0,
				"next": 60,
			},
			{
				"v1": 5.0,
				"v2": 4.0,
				"next": 150,
			},
			{
				"v1": 7.0,
				"v2": 5.0,
				"next": 300,
			},
			{
				"v1": 10.0,
				"v2": 6.0,
				"next": 0,
			},
		],
	},
	"eq_faon_ring": {
		"name": "ANNEAU DE VELOURS",
		"set": "faon",
		"slot": "ring",
		"stat1": "hp",
		"stat2": "",
		"desc": "Du bois de faon poli, incrusté de velours lilas.",
		"levels": [
			{
				"v1": 5.0,
				"v2": 0.0,
				"next": 20,
			},
			{
				"v1": 7.0,
				"v2": 0.0,
				"next": 60,
			},
			{
				"v1": 9.0,
				"v2": 0.0,
				"next": 150,
			},
			{
				"v1": 12.0,
				"v2": 0.0,
				"next": 300,
			},
			{
				"v1": 15.0,
				"v2": 0.0,
				"next": 0,
			},
		],
	},
	"eq_faon_belt": {
		"name": "CEINTURE DE VELOURS",
		"set": "faon",
		"slot": "belt",
		"stat1": "hp",
		"stat2": "",
		"desc": "Un velours lilas tacheté de blanc, boucle en croissant de lune.",
		"levels": [
			{
				"v1": 6.0,
				"v2": 0.0,
				"next": 20,
			},
			{
				"v1": 8.0,
				"v2": 0.0,
				"next": 60,
			},
			{
				"v1": 10.0,
				"v2": 0.0,
				"next": 150,
			},
			{
				"v1": 13.0,
				"v2": 0.0,
				"next": 300,
			},
			{
				"v1": 16.0,
				"v2": 0.0,
				"next": 0,
			},
		],
	},
	"eq_faon_boots": {
		"name": "BOTTES DU FAON",
		"set": "faon",
		"slot": "boots",
		"stat1": "hp",
		"stat2": "loot",
		"desc": "Légères comme des sabots de faon : on court vers ce qui brille.",
		"levels": [
			{
				"v1": 3.0,
				"v2": 2.0,
				"next": 20,
			},
			{
				"v1": 4.0,
				"v2": 3.0,
				"next": 60,
			},
			{
				"v1": 5.0,
				"v2": 4.0,
				"next": 150,
			},
			{
				"v1": 7.0,
				"v2": 5.0,
				"next": 300,
			},
			{
				"v1": 9.0,
				"v2": 6.0,
				"next": 0,
			},
		],
	},
	"eq_faon_cape": {
		"name": "CAPE DE VELOURS LUNAIRE",
		"set": "faon",
		"slot": "cape",
		"stat1": "hp",
		"stat2": "loot",
		"desc": "Un velours lunaire, et deux petits bois sur la capuche.",
		"levels": [
			{
				"v1": 4.0,
				"v2": 2.0,
				"next": 20,
			},
			{
				"v1": 6.0,
				"v2": 3.0,
				"next": 60,
			},
			{
				"v1": 8.0,
				"v2": 4.0,
				"next": 150,
			},
			{
				"v1": 10.0,
				"v2": 6.0,
				"next": 300,
			},
			{
				"v1": 12.0,
				"v2": 8.0,
				"next": 0,
			},
		],
	},
}

## Coffres de la forêt : raretés (chance, expérience, contenu).
const CHESTS := [
	{
		"id": "common",
		"name": "COMMUN",
		"chance": 0.7,
		"xp": 10,
		"item": "moss_leaf",
		"min": 4,
		"max": 8,
	},
	{
		"id": "rare",
		"name": "RARE",
		"chance": 0.25,
		"xp": 20,
		"item": "bark",
		"min": 2,
		"max": 4,
	},
	{
		"id": "legendary",
		"name": "LÉGENDAIRE",
		"chance": 0.05,
		"xp": 30,
		"item": "potion_heal",
		"min": 1,
		"max": 2,
	},
]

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
	{
		"id": "eq_ronce_amulet",
		"cost": {
			"bramble_thorn": 8,
			"bramble_heart": 1,
		},
		"qty": 1,
	},
	{
		"id": "eq_ronce_ring",
		"cost": {
			"bramble_thorn": 6,
			"bramble_heart": 1,
		},
		"qty": 1,
	},
	{
		"id": "eq_ronce_belt",
		"cost": {
			"bramble_thorn": 10,
			"bark": 3,
		},
		"qty": 1,
	},
	{
		"id": "eq_ronce_boots",
		"cost": {
			"bramble_thorn": 8,
			"ore": 2,
		},
		"qty": 1,
	},
	{
		"id": "eq_ronce_cape",
		"cost": {
			"bramble_thorn": 12,
			"bramble_heart": 1,
		},
		"qty": 1,
	},
	{
		"id": "eq_myc_amulet",
		"cost": {
			"spores": 8,
			"mycelium_heart": 1,
		},
		"qty": 1,
	},
	{
		"id": "eq_myc_ring",
		"cost": {
			"spores": 6,
			"mycelium_heart": 1,
		},
		"qty": 1,
	},
	{
		"id": "eq_myc_belt",
		"cost": {
			"spores": 10,
			"mushroom": 4,
		},
		"qty": 1,
	},
	{
		"id": "eq_myc_boots",
		"cost": {
			"spores": 8,
			"bark": 3,
		},
		"qty": 1,
	},
	{
		"id": "eq_myc_cape",
		"cost": {
			"spores": 12,
			"mycelium_heart": 1,
		},
		"qty": 1,
	},
	{
		"id": "eq_faon_amulet",
		"cost": {
			"moon_velvet": 2,
			"moon_antler": 1,
		},
		"qty": 1,
	},
	{
		"id": "eq_faon_ring",
		"cost": {
			"moon_velvet": 3,
			"quartz": 2,
		},
		"qty": 1,
	},
	{
		"id": "eq_faon_belt",
		"cost": {
			"moon_velvet": 3,
			"berry": 3,
		},
		"qty": 1,
	},
	{
		"id": "eq_faon_boots",
		"cost": {
			"moon_velvet": 2,
			"resin": 3,
		},
		"qty": 1,
	},
	{
		"id": "eq_faon_cape",
		"cost": {
			"moon_velvet": 4,
			"moon_antler": 1,
		},
		"qty": 1,
	},
]
