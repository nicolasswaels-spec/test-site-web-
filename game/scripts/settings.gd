extends Node
## Réglages globaux (choisis dans le menu).

## true = graphismes élevés (brouillard volumétrique, herbe dense, ombres fines).
var high_quality := true

## true = la partie démarre directement à deux en écran scindé (bouton « JOUER À DEUX »).
var coop := false

## true = mode test : toutes les armes dès le début et ressources illimitées.
var test_mode := false

## true = monde ouvert (aventure) ; false = mini-jeu de défense des sphères.
var world_mode := false
var save_slot := 1           # aventure : emplacement de sauvegarde en cours (1 à 3, save_game.gd)
var save_name := ""          # aventure : nom donné à la sauvegarde en cours
var load_save := false       # « CONTINUER L'AVENTURE » : reprendre la sauvegarde
var reputation := 0          # monde ouvert : réputation auprès des sphères (règles de gain à définir)
var xp := 0                  # monde ouvert : expérience du personnage (progression.gd)
var moss_kills := 0          # monde ouvert : chats mousse tués (pertes de réputation croissantes)
var rep_rank := 0             # monde ouvert : rang de réputation (index ; passage par offrande à la sphère)
var rep_reserve := 0          # monde ouvert : réputation des défis gardée au-delà du maximum
var bramble_kills := 0        # monde ouvert : Ronceux vaincus (quête, défis)
var challenges := {}          # monde ouvert : défis (challenges.gd) : id -> {tier, start} / {tier, week}
var counters := {}            # monde ouvert : compteurs des défis (monstres vaincus, réputation gagnée, quêtes...)
var unlocks := {}             # monde ouvert : recettes débloquées par la quête (id -> true)
var stat_points := {}          # monde ouvert : points de caractéristiques investis (élément -> points)
var weapon_upg := {}           # monde ouvert : améliorations du pistolet (branche -> niveau)
var equipped := {}           # monde ouvert : emplacement -> équipement porté (equipment.gd)
var equip_prog := {}         # monde ouvert : équipement -> {lv, n} (niveau, objectif rempli)
var equip_spares := {}       # monde ouvert : autres exemplaires d'un équipement -> [{lv, n}, ...] (equipment.gd)
var quick_slot := ""         # monde ouvert : objet de l'emplacement rapide (croix droite / H), ex. potion_heal
var jobs := {}               # monde ouvert : métiers (jobs.gd) : id -> {lv, xp}
var pets := []               # monde ouvert : animaux capturés (pets.gd) : [{id, sp, lv, xp, t}]
var pet_next := 1            # prochain identifiant d'animal
var pistol_flame := false    # monde ouvert : pistolet ranimé (amélioration FLAMME RANIMÉE, quête « Rallumer la flamme »)
var main_step := 1           # étape de la quête principale (copie tenue par quest.gd ; débloque des quêtes : Prog.main_gate)
var companion := -1          # animal équipé en COMPAGNON (id), -1 : aucun
var pen := []                # ids des animaux dans l'enclos
var pen_chest := {}          # coffre de l'enclos : objet -> quantité
var captures := {}           # monde ouvert : animaux capturés depuis le début (espèce -> nombre ; quête)
var rifle_owned := false   # monde ouvert : fusil d'assaut créé (sphère de la braise, zone 2)
var shock_owned := false   # monde ouvert : onde de choc créée (sphère des échos, quête « Le chant des sphères »)
var echo_awake := false    # monde ouvert : Sphère des échos éveillée (quête « Le chant des sphères », étape 3)
var weapon1 := "pistol"     # monde ouvert : ARME 1 équipée ("pistol" : pistolet usé, "rifle" : fusil d'assaut, "shock" : onde de choc)
var weapon2 := ""            # monde ouvert : filet équipé en ARME 2 (net_basic, net_fine) ; "" : rien
var dungeon_runs := {}       # autres donjons (dungeon.gd DEFS) : {id: {cleared}}
var dungeon_run := {}        # monde ouvert : course du donjon en cours ({cleared: salles libérées}) ; {} = aucune
var zone2_unlocked := false  # monde ouvert : zone 2 (volcanique) débloquée (quête « L'appel de la braise »)
var side_quests := {}        # monde ouvert : quêtes secondaires de la sphère (id -> {state: active / done / claimed})
var map_filters := {}       # grande carte : type d'icône -> faux si masqué (map_icons.gd FILTERS)
var quest_guide := ""       # monde ouvert : quête en SUIVI + (chemin doré vers son objectif, guide.gd ; "" : aucune)
var quest_track := {}       # suivi de quête (menu pause, onglet QUÊTES) : id -> vrai si affichée à l'écran ("main" : quête principale)
var revive_on := true         # monde ouvert : potion de résurrection activée (inventaire)
var overpop := {}              # monde ouvert : surpopulation des zones nommées (overpop.gd) : zone -> 0..100 %
var lair_respawn := 0.0         # monde ouvert : secondes de jeu avant le retour du Grand méchant loup (0 : il est là)
var quests_done := {}          # monde ouvert : quêtes terminées (nom -> true), ex. « PREMIER VOYAGE »


## Interpolation physique (projet) : désactivée par défaut pour tout l'arbre ; seuls les corps déplacés
## dans _physics_process la réactivent (joueur, squelettes du mini-jeu). Les nœuds animés image par image
## (créatures, effets) restent tels quels.
func _ready() -> void:
	get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
