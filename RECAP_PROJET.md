# Récapitulatif du projet « Zone Zéro » (pour reprendre avec Claude)

Copie ce document (ou son lien) au début d'une nouvelle conversation avec Claude Code,
en lui demandant de travailler sur ce dépôt et cette branche.

## Où est le code

- Dépôt GitHub : `nicolasswaels-spec/test-site-web-`
- Branche de travail : `claude/godot-fortnite-game-yp1r6h`
- Téléchargement direct :
  https://github.com/nicolasswaels-spec/test-site-web-/archive/refs/heads/claude/godot-fortnite-game-yp1r6h.zip
- Le jeu est dans le dossier `game/` (projet Godot **4.7.2**, GDScript ; 4.3 jusqu'au commit 30068ba). On l'ouvre en important
  `game/project.godot` dans Godot 4.7.2.
- Documentation joueur (commandes, règles, crédits) : `game/README.md`. Elle est tenue à jour à
  chaque modification : c'est la référence des règles actuelles.

Phrase type pour une nouvelle conversation :
> « Travaille sur le dépôt nicolasswaels-spec/test-site-web-, branche claude/godot-fortnite-game-yp1r6h.
> Lis RECAP_PROJET.md et game/README.md avant de commencer. Après chaque modification,
> pousse sur la branche et redonne-moi le lien de téléchargement. »

## Le jeu en bref

Jeu de défense en vagues à la première personne, en français, inspiré de Fortnite (récolte à la
hache, construction sur grille), ambiance forêt stylisée au crépuscule (références : Firewatch,
The Pathless).

- **Aventure (en cours)** : COMMENCER L'AVENTURE mène directement au monde ouvert (la cinématique a été
  retirée, remplacée par le Livre des Sphères). Forêt de 3,6 km générée par morceaux (`world_stream.gd`) :
  relief (collines, montagnes, cuvettes) avec collisions HeightMapShape3D, lacs peu profonds (WATER_Y),
  roche sur les pentes et sentiers (GROUND_SHADER, world_mode), rochers, forêt, herbe de près.
  Lieux remarquables (`pois.gd`, annoncés à la découverte, losanges sur la mini-carte) : lac et ponton,
  ruines, tour, cercle de pierres, camp, grand arbre mort ; décors Meshy dans `assets/props`
  (OpenArt -> Meshy -> `tools/blender/finalize_prop.py` -> `tools/clean_glb_jpeg.py`).
  Devant la stèle : lutrin + Livre des Sphères (`book_ui.gd`, images `assets/book`) : histoire illustrée
  + manuel. Sphère (E / X) : menu runique (`world_orb_menu.gd`) : pistolet usé, réputation (niveaux
  provisoires, Settings.reputation), QUÊTES, bouton DÉFIS (interface à part), LANCER LA DÉFENSE (mini-jeu).
  Le joueur n'a que le pistolet usé (`worn.gd`), inventaire provisoire (`world_inventory.gd`).
  Créatures (`creature_moss.gd`, `creature_fawn.gd`, apparition par morceaux dans world_stream.gd) :
  chats mousse (0-3 par morceau) : caresse de 2 s (barre, main.gd PET_TIME) = 1 feuille, une seule fois
  par chat mousse (de nouveaux reviennent avec le terrain) ; un tir les tue : 3 feuilles au sol
  (ressource moss_leaf, icône assets/ui/moss_leaf.png, visible dans l'inventaire).
  Faon lunaire rare (FAWN_CHANCE 0,0525), fuit le joueur, squelette tools/blender/rig_quadruped.py.
  Sauvegarde (`save_game.gd`, user://aventure.cfg) : position, PV, vies, feuilles, réputation, lieux ;
  automatique toutes les 20 s, en quittant vers le menu, en lançant la défense, à la fermeture.
  Menu : CONTINUER L'AVENTURE / NOUVELLE AVENTURE quand une sauvegarde existe.
  PV de l'aventure : 30 / 50 au départ (player.gd EXPLORE_START_HP / EXPLORE_MAX_HP), pas de régénération.
  Caresse : joueur et chat mousse immobiles 2 s (player.move_lock), pas de cœurs.
  Objets : catalogue `items.gd` (LIST, RECIPES, TEST_ITEMS) commun à l'inventaire (cases cliquables,
  bouton UTILISER), à la sphère (OFFRANDE : « À venir » ; CRÉATION : potion de soin = 5 feuilles,
  +10 PV sans dépasser le max) et au menu pause > TEST (`test_panel.gd` : ajouter N objets).
  Quête guidée (`quest.gd`) : CHAPITRE 1 « Une stèle, une forêt » (titre au début d'une nouvelle partie,
  suivi à droite) ; étape 1 lire le livre, étape 2 10 feuilles (chat mousse le plus proche indiqué jusqu'à
  la 1re feuille), étape 3 2 potions à la stèle puis en boire une (boutons mis en surbrillance, aide
  « Appuie sur I »), étape 4 « Étape à venir ». Chemin lumineux au sol + losange doré sur la cible.
  État sauvegardé (save_game.gd, section « quete »).
  Carte (M / croix ▲ à la manette) : `world_map_ui.gd`, image calculée à partir du vrai relief
  par `tools/bake_world_map.gd` -> assets/ui/world_map.png (À RELANCER si le relief, les lacs ou les
  sentiers changent) ; joueur, stèle, lieux (dorés si découverts), cible de quête, zoom ×1 / ×2 / ×4.
  Monde : 3,6 km de côté (3,54 km jouables) ; ~6 % d'eau.
  Créatures : chats mousse 1 à 3 par groupe (1 groupe, parfois 2, par morceau), surtout en plaine
  et près de l'eau (MOSS_ALT_FULL / MOSS_ALT_MAX) ; faon : 3,5 %, 7,5 % si le morceau a des berges
  (il apparaît alors au bord de l'eau).
  Ennemis (`creature_bramble.gd`) : RONCEUX (1,5 m, 60 PV), forêts denses loin de l'eau, jamais à
  moins de 350 m de la stèle (BRAMBLE_CHANCE 0,45 par morceau) ; griffe 5 (puis il s'éloigne), caillou
  5 (lancé en cloche, 13 m/s, esquivable), bond d'épines 10 (préparation rougeoyante, toutes les ~12 s).
  Modèle : Meshy image-to-3d + rigging + animations (Idle 0, Sneaky Walk 559, Run Fast 16, Left Slash 97,
  Crouch Pull and Throw 239, Jump Attack 86, Hit Reaction 178, Dying Backwards 189) assemblés par
  `tools/blender/assemble_creature.py` -> assets/creatures/bramble.glb.
  Modèles prêts, pas encore dans le jeu (tâches Meshy image-to-3d, à squeletter le moment venu) :
  Champignard 01a2317b-6ddb-74a4-b140-92f31320ea59, Loup-écorce 01a2317b-78a2-76ef-a443-283a9620214e,
  Sanglier-racine 01a2317b-82c4-77a1-a7f6-d050db2302de (la bibliothèque Meshy a des animations
  Wolf / Dog / Deer pour les quadrupèdes).
  Mort dans l'aventure : réveil à la stèle après 4 s avec 1 PV (main.gd WORLD_RESPAWN_TIME).
  Près de la stèle (MOSS_HOME_R 320 m) : plus de chats mousse, pour refaire des potions.
- Menu : DÉFENSE DES SPHÈRES (le mini-jeu), JOUER À DEUX (écran scindé), MODE TEST (ressources infinies, toutes les armes,
  bouton ZONE SUIVANTE dans la pause),
  GRAPHISMES (qualité haute/basse), QUITTER.
- Zone 1 : une sphère à défendre, 2 min 30 de préparation puis 10 vagues de squelettes
  (pause de 60 s entre les vagues, lancer en avance reporte 50 % du temps restant).
- Après la 10ᵉ vague : un couloir s'ouvre au nord vers la zone 2 (autre biome, 2ᵉ sphère,
  10 vagues plus dures, qui démarrent seules au bout de 2 min).
- Zone 3 : volcan à l'ouest de la zone 2, TITAN DE LAVE (boss immobile, 4 attaques dont une invocation de squelettes), rejoint en 1 min.
- Zone « 4 » : 3e sphère à la place du titan, dans le volcan, défense au bout de 3 min, avec des squelettes archers.
- Zone 5 (ciel) : escalier de nuages au nord du volcan → île de nuages (SKY_Y 32), COLOSSE DES NUÉES (sky_titan.gd,
  1 min pour le rejoindre), puis 4e sphère à sa place, 10 vagues après 2 min 30,
  anges squelettes volants, ressource NUAGE (murs ×3 pierre), nuage magique 1/50. Code : main.gd (_build_sky, spawn_cloud), cloud_res.gd.
- Arbres / rochers magiques (4 par zone) : bois / pierre magique → pièces 5× plus solides.
- Récolte : bois (arbres) et pierre (rochers, récolte débloquée par la hache « bois » niveau 5 ; coffres) avec 3 cibles bonus qui apparaissent au 1er coup (+100 % sur le coup, +80 % du gain final par cible) ;
  pièces métalliques au sol (barbelés).
- Construction grille 4 m : murs, sols, rampes, en bois ou pierre ; réparation, 3 niveaux
  d'amélioration, modifications (porte, fenêtre, trappe), barbelés.
- Armes : pistolet (départ), fusil d'assaut (fabriqué après la zone 1), canon cryogénique (coffre),
  hache. 2 armes équipées + hache.
- Améliorations : 8 niveaux par branche (pistolet, fusil, cryo, hache, barbelés).
- Coffres gardés par des groupes de squelettes.
- Ennemis : squelettes de base, à capuche (traqueurs), boss.
- Vies : 5 par joueur, retour instantané sur place avec E / X ; sans vie, attente croissante
  (5 s, +2 s par mort) et réapparition à ~25 m de la sphère.
- Coop local à 2 en écran scindé (clavier/souris + manette, ou deux manettes).
- Os : os (50 % par squelette), os imposant (boss), os en flèche (archer), tas d'os imposant (titan) ;
  visibles seulement dans l'inventaire, usage à définir.
- Menu de la sphère (E / X) : LANCER + CRÉATION D'ARME (dès la 2e sphère : cryo, onde de choc).
- Onde de choc : 1 os par tir, cône 120°, 6 m, 225 dégâts (440 max), 4 s ; améliorations dégâts / rechargement / portée.
- Arbre de compétences (page PERSONNAGE de l'inventaire) : 27 compétences, prérequis + jetons (1 / vague, 3 après le titan).
- Fusil de précision (création d'arme) ; défense sans fin après la 4e sphère (flux continu, niveaux croissants,
  chronomètre et record dans user://records.cfg).
- Éclair de Zeus (création d'arme à la sphère des nuages seulement ; ZEUS_* dans upgrades.gd).
- Interface : thème dans ui.gd (polices Lilita One / Nunito, boutons principal / « SecondaryButton », fonds flous),
  menu principal 3D dans menu.gd, images OpenArt dans assets/ui/ (logo.png, keyart.jpg, icônes).
- Armes en main : modèles Blender faits par script (`tools/blender/<arme>.py`, outils communs dans `common.py`),
  exportés en `assets/weapons/<arme>.glb` ; chargés par `_gun_from_model()` / `_attach_model()` dans player.gd
  (repères muzzle / sight / hand_r / hand_l lus dans le modèle ; cristal « sight_crystal » qui s'estompe en visée).
- Personnage : voyageur encapuchonné (OpenArt → Meshy : image vers 3D, squelette, animations Idle / Walking_A /
  Running_A / Jump_Idle / Death_A) ; assemblé par tools/blender/assemble_character.py → assets/characters/traveler.glb ;
  bras 1re personne : modèle Meshy dédié (2 vues) + squelette doigt par doigt par rig_fp_arm.py -> fp_arm.glb ;
  player.gd : _add_arm (placement paume / coude / normale de paume, bras gauche en miroir), set_grip (poses GRIPS). Clé API Meshy enregistrée dans l'environnement
  (hôte api.meshy.ai), fichiers sur assets.meshy.ai. Préférence : générer UNE seule version à la fois et demander l'avis.
- Menu principal : vidéo menu_loop.ogv (OpenArt Wan 2.7, 8 s en boucle, convertie en Ogg Theora avec ffmpeg) ;
  image fixe menu_art.jpg en secours (animée par code : yeux, sphère, brume, lucioles).
- Armes Meshy (en cours, une par une avec validation) : visuel OpenArt -> image-to-3d Meshy -> glow_weapon.py (émission)
  -> finalize_meshy_weapon.py (orientation, taille, repères). Fait : Éclair de Zeus (rayons de lumière : _add_light_rays).
- Sphères : socle Meshy (orb_altar.glb, prepare_orb.py), sphère animée turquoise (orb.gd, CORE_Y 1.78) ; les sphères
  volcan / nuages sont centrées sur une case (main.gd : orb_cell()).
- Armes et bras : matériaux Meshy rendus mats (player.gd : matte()) car trop brillants sur un vrai GPU ;
  bras avec coude (os « upper » orienté vers l'épaule chaque image : _update_arms()).
- Musique : fichiers à déposer dans `game/assets/music/` (mp3/ogg/wav) : menu, game, battle, volcano, volcano_battle,
  volcano_boss, sky, sky_battle, sky_boss, endless (+ boss en secours) ; main.gd : music_region(), music.gd : play_region / play_any.

## Organisation du code (`game/`)

```
project.godot          scène de départ = menu ; autoloads GameInput, Sfx, Settings, Music
scenes/menu.tscn       scènes minimales : tout est construit par script
scenes/main.tscn
scripts/
  main.gd              monde, décor, zones 1 et 2, vagues, coffres, ramassables,
                       joueurs et écran scindé, vies/réapparition, mode test
  player.gd            joueur : déplacement, armes (GUNS), hache, construction, réparation,
                       améliorations, avatar 3D + bras FPS, vies
  zombie.gd            squelettes : IA (chasse, itinéraire, gardiens), statuts de glace,
                       struct_mult (dégâts aux constructions),
                       barbelés, recul
  structure.gd         pièces de construction (PV, niveaux, réparation, modifications, pièges)
  upgrades.gd          TOUS les coûts et effets des améliorations
  hud.gd               interface d'un joueur (barres, minimap, pause, fin, navigation manette)
  minimap_world.gd     mini-carte du monde ouvert (carte peinte + icônes de la grande carte)
  hud_group.gd         diffuse les messages généraux aux HUD des deux joueurs
  inventory_ui.gd      inventaire en cases (ressources, os, armes + fiche d'actions) et page Améliorations
  menu.gd              menu principal (illustration animée)
  skills.gd            arbre de compétences (données : effets, parents, prérequis) ; effets codés dans player.gd
  cloud_res.gd         petits nuages à récolter (couche 128 : traversables mais touchés par la hache)
  sky_titan.gd         colosse des nuées (variante du titan : grêle, éclairs, bourrasque, tempête < 30 %, anges)
  titan.gd             titan de lave (boss de la zone volcanique : boules de feu, onde de choc, éruptions)
  orb.gd               sphère à défendre
  tree.gd, rock.gd     ressources à la hache ; harvest.gd = cibles et bonus (HIT_BONUS, FINAL_PER_HIT) ; weak_spot.gd = cible
  chest.gd             coffres et tirage du butin
  pickup.gd            pièces métalliques ; resource_drop.gd = ressources lâchées au sol
  nature.gd            placement des modèles de nature
  input_setup.gd       actions clavier/manette par joueur (« action@index ») — autoload GameInput
  input_router.gd      répartit les entrées entre les joueurs en coop
  sfx.gd               sons générés par code — autoload Sfx
  music.gd             musique de fond avec fondus — autoload Music
  settings.gd          options (qualité, coop, mode test) — autoload Settings
  mats.gd, ui.gd       matériaux et style d'interface
assets/                modèles 3D CC0 : nature (Quaternius), skeletons, chests, characters (KayKit) ;
                       ui/ (icônes de ressources, générées par tools/make_icons.py) ;
                       music/ (tes morceaux)
```

## Où régler l'équilibrage

**Source de vérité : `equilibrage/equilibrage_zone_zero.xlsx`** (cellules bleues), converti en
`game/scripts/balance_data.gd` par `python3 game/tools/xlsx_to_balance.py equilibrage/equilibrage_zone_zero.xlsx game/scripts/balance_data.gd`.
Ne jamais enregistrer le classeur de l'utilisateur avec openpyxl sans `balance_sheets.reinject_ext` (listes x14).
`game/tools/balance_sheets.py` régénère les onglets Squelettes / Vagues et temps / Zones et récolte
avec les valeurs par défaut (écrase ces 3 onglets : seulement si l'utilisateur ne les a pas modifiés).

- Hache, Personnage (caractéristiques, compétences), Armes / Données armes.
- Squelettes : PV par niveau (repères, progression géométrique entre deux, + % par niveau au-delà),
  multiplicateurs boss / archer / ange, PV du titan et du colosse, gardiens des coffres.
- Vagues et temps : décomptes, pauses entre manches, rythme d'apparition (intervalle et nombre max
  en même temps, selon la difficulté), tableau des 4 sphères (difficulté, niveau max, nombre de squelettes,
  archers, anges), défense sans fin ; aperçus calculés.
- Zones et récolte : bonus de récolte par zone, nuages.

Encore dans le code : vitesse / dégâts des squelettes par niveau (`zombie.gd`), répartition des niveaux
sous le max (`main.gd` `_roll_level`), PV de la sphère (`orb.gd`), attaques du titan (`titan.gd`),
butin des coffres (`chest.gd`), pièces magiques (`structure.gd`).

### Aventure (monde ouvert) : classeur séparé

**Source de vérité : `equilibrage/aventure_zone_zero.xlsx`** (cellules bleues), converti en
`game/scripts/adventure_data.gd` par `python3 game/tools/xlsx_to_adventure.py equilibrage/aventure_zone_zero.xlsx game/scripts/adventure_data.gd`.
Créé (une seule fois, l'utilisateur le modifie ensuite) par `game/tools/make_adventure_xlsx.py` : ne pas le relancer
par-dessus un classeur modifié. Le convertisseur relit la colonne E « Clé » (valeur en colonne B) de tous les onglets
et les tableaux repérés par « table:… » en colonne L (bramble_levels, reputation, items, recipes).
On peut enregistrer ce classeur avec openpyxl (pas de listes x14), mais préférer le laisser à l'utilisateur.

- Onglets : Personnage (PV 50 / départ 30, réveil 4 s à 1 PV, caresse 2 s), Armes (pistolet usé : 20 dégâts,
  0,3 s, chargeur 10, rechargement 1,2 s), Monstres (Ronceux : attaques, apparition, niveaux 1 à 5 avec PV /
  × dégâts / × vitesse / × taille ; loi des niveaux selon la distance + aperçu ; Champignard, Loup-écorce,
  Sanglier-racine « à venir »), Créatures pacifiques (chat mousse 15 PV, faon lunaire 40 PV, apparition),
  Quêtes (objectifs du chapitre 1), Compétences (vierge), Réputation (rangs lus par le jeu, effets et gains à définir),
  Créations & ressources (noms, descriptions avec {soin}, recettes), Lieux (info : distance et niveau attendu).
- Progression (`scripts/progression.gd`, Settings.reputation / xp / moss_kills, sauvegardés) : Ronceux vaincu ->
  réputation + XP de son niveau (tableau des niveaux) ; chat mousse tué -> -1 réputation, +1 de perte tous les 15 tués.
  Plafonds « pour l'instant » : rep.rank_cap (1 = INCONNU, réputation bloquée à 100) et player.level_cap (XP bloquée à 100).
  Barre d'expérience stylisée en bas au centre (`scripts/xp_bar.gd`), XP_LEVELS dans le classeur (Personnage).
- Mort dans l'aventure : -rep.death_loss (20 %) de la réputation totale du rang en cours (progression.death_penalty).
- Récolte (`scripts/harvest_node.gd`, posés par world_stream._spawn_harvest) : bouleau lunaire -> écorce lunaire,
  rocher de braise -> minerai de braise, buisson d'aurore -> fleur d'aurore (modèles Meshy moon_birch / ember_rock /
  dawn_bush, icônes assets/ui/bark|ore|flower.png). Réglages harvest.<kind>.chance/min/max/regrow (classeur,
  « Créations & ressources »). Récolté : éteint jusqu'à la repousse (main.harvested, temps réel, sauvegardé).
- Bandeau « touche d'action » (hud.set_action, fond peint assets/ui/action_banner.png en NinePatch : alvéole de la touche à gauche, milieu étiré selon le texte) : touche E / X (selon GameInput.last_kind) + action, pour le livre,
  la sphère, les chats mousse et la récolte.
- Inventaire de l'aventure : clic sur un objet -> fiche (grande icône, quantité, description, provenance ; potion :
  effet + nombre à boire d'un coup). Échap / B revient à la grille (world_inventory.back).
- Quantités : `scripts/qty_picker.gd` (− / nombre / + / MAX, molette) remplace les SpinBox (création, menu TEST).
- Manette : stick gauche dans les menus = un pas par poussée puis répétition (hud._stick_nav en jeu,
  `scripts/stick_nav.gd` au menu principal) ; les axes du stick sont retirés des actions ui_*.
- Quête, chapitre 1 (quest.gd) : 4 préparation au combat (sous-étapes : écorce -> débloque la recette des balles en bois
  [Settings.unlocks], fabrication guidée, choix dans la roue ; +quest.prep_reward réputation), 5 vaincre une créature
  agressive (Settings.bramble_kills), 6 défi « À bas les Ronceux » puis VALIDER à la sphère, 7 passage de rang par
  offrande, 8 à venir.
- Réputation à rang explicite (Settings.rep_rank) : bornée entre le seuil du rang et celui du suivant ; passage par
  l'OFFRANDE (AD.RANKUPS, quand la réputation est au maximum) ; rep.rank_cap = rang max atteignable (2 = VOYAGEUR).
  Gains de défis au-delà du maximum gardés dans Settings.rep_reserve, versés au passage. Dons : AD.DONATIONS
  (sans dépasser le maximum).
- DÉFIS (`challenges.gd`, classeur onglet Défis : une ligne par ÉTAPE ; AD.CHALLENGES = {id, name, cat, type,
  tiers:[{goal, rep, xp, desc}]}). Interface à part entière dans la sphère (world_orb_menu.gd, chal_view : onglets
  PERMANENTS / HEBDOMADAIRES, LB / RB, cartes à étapes ◆◈◇, barre, VALIDER). État : Settings.challenges[id] =
  {tier, start} (permanent) ou {tier, week} (hebdo) ; ancien format {state} converti. Compteurs : Settings.counters
  (« compteurs » : kill.<type>, kill.<type>.vN, kill.all, chal_claimed, rep_earned, quests).
  Permanents (débloqués tous ensemble par la quête, étape 6, comptés depuis) : Ronceux 5→1500, champignards, sangliers,
  loups-garous, tous les monstres 25→10000, raretés (chal.rare_kinds : variantes 3, loups, alpha), MAÎTRE DES DÉFIS
  (étapes validées), RENOMMÉE (réputation gagnée), AVENTURIER (étapes de la quête principale + quêtes secondaires).
  Hebdomadaires (lundi 00:00 UTC) : mini-jeu de défense ; main.gd (non monde) écrit user://defis_semaine.cfg
  (zone1 / zone2 / zone3 / sky, endless = meilleur temps tenu en défense sans fin, speed = temps des 4 défenses depuis
  le lancement du mini-jeu, pauses du menu exclues, trajets compris). Rien n'est noté en mode test.
  VALIDER demande confirmation (« ATTENTION : XP PERDUE ») si plus de chal.xp_warn (50 %) de l'XP de l'étape serait
  perdue à cause du plafond d'XP du rang (Chal.xp_loss).
- Butin des monstres : AD.LOOT (onglet Monstres, « Butin des monstres » : chance, quantités ; commune 25 % / rare 5 %
  par défaut) ; 8 ressources (ronce / cœur de ronce, spores / cœur de mycélium, croc d'écorce / œil d'ambre,
  racine noueuse / défense ancestrale), icônes assets/ui/loot. Tiré à la mort (creature_bramble._give_loot), mis
  directement dans l'inventaire (player.loot, sauvegardé) avec une notification à droite (hud.loot_toast, cadre doré si rare).
- Munitions (aventure) : AD.AMMO (onglet Armes, « Munitions » : dégâts en plus, objet consommé). R / X court = recharger,
  maintenu (WHEEL_HOLD 0,28 s) = roue `scripts/ammo_wheel.gd` (6 emplacements, fond assets/ui/ammo_wheel.png, choix au
  stick ou à la souris, relâcher pour choisir). player : ammo_type (choisie), mag_type (dans le chargeur), _fill_mag
  (charge ce qui reste, rend les balles spéciales non tirées, retour aux ordinaires à court), ammo_bonus().
  Près d'une interaction à la manette (near_interact), X interagit au lieu de recharger. Balles en bois : recette
  1 écorce lunaire -> 10 (colonne « Quantité produite » des recettes).
- Barre d'expérience : cadre peint assets/ui/xp_frame.png (rainure et médaillon transparents).
- Cases d'armes (deux modes) : icônes (w_*.png, w_pistol_worn.png en aventure, w_build.png) au lieu des noms.
- Saut : bloqué après un menu tant que A n'est pas relâché (player.jump_lock).
- Repère (`scripts/waypoint.gd`, main.waypoint, sauvegardé) : clic / A sur la grande carte (curseur au stick), clic droit / X
  pour l'enlever ; épingle bleue sur la mini-carte, chemin lumineux bleu + colonne de lumière, disparaît à 6 m.
  La mini-carte n'affiche plus les lieux découverts (seulement la stèle et le repère).
- Grands lieux (Meshy, `assets/props`) : sanctuaire (temple + autel à la sphère rouge, 4 Ronceux), fort (palissades,
  porte, cabane, tour, 2 Ronceux), moulin (roue qui tourne, étang creusé : clé « pond » de pois.gd), mine (1 Ronceux).
  Clés de pois.gd : yaw, guards, base, pond. Collisions : `_mesh_solid` (convexe ou trimesh) — aussi pour les colonnes couchées.
  `finalize_prop.py` accepte un 6e argument « rouge » (émission rouge).
- Ronceux : modèle tourné de 180° (il regardait vers +Z). Faon lunaire : ×1,5, ne fuit qu'un joueur qui court (12 m)
  ou un coup de feu (40 m).
- Niveaux des monstres : `scripts/creature_level.gd` — attendu = 1 + 4 × (d − 350) / (1700 − 350) borné (clés <monstre>.lv_dist_min / lv_dist_max / lv_spread),
  poids gaussiens (dispersion 0,6) : à 350 m 80 % niv 1 / 20 % niv 2 ; à 1700 m et plus 80 % niv 5.
  Tiré dans `world_stream._spawn_creatures` avec l'aléa du morceau (même morceau = même niveau).
- Visée (player `_update_aimed_enemy`) : corps avec meta « creature » -> `hud.set_creature(c)` : nom + NIV + PV,
  barre rouge si `c.hostile`, bleue sinon (sans niveau). Chaque créature expose display_name, hostile, level,
  hp, max_hp, dead. Faon : boîte de collision calculée sur le modèle ; touché il fuit, à 0 PV il s'effondre (pas de butin).

- Passage de rang : la confirmation liste les récompenses du rang (AD.RANK_REWARDS, colonnes « Niveau max » / « Palier
  d'améliorations » du tableau rankups) ; VOYAGEUR : niveau d'expérience max 10, améliorations d'armes de niveau 1.
  Prog.level_cap() / upgrade_tier(). Table d'expérience sur 20 niveaux.
- Améliorations du pistolet usé (sphère, bouton AMÉLIORATIONS ; table weapon_upgrades, onglet Armes) : pistolet au centre,
  lignes pointillées vers la pièce concernée. CHARGEUR +2 balles (15 ronces + 20 feuilles), MANIABILITÉ −15 % de
  rechargement (5 minerais de braise + 15 écorces), PUISSANCE MAGIQUE +5 dégâts (1 cœur de ronce + quête
  « Premier voyage », verrouillée). Confirmation avant achat. Settings.weapon_upg, Settings.quests_done (sauvegardés).
- Caractéristiques façon Dofus (onglet Caractéristiques du classeur) : 5 points par niveau ; VITALITÉ (feu) +2 PV,
  FORCE (terre) +1 % dégâts, PRÉCISION (air) +1 % de critique, CHANCE (eau) +1 % de butin (chances multipliées
  par 1 + bonus). Paliers : table stat_costs (terre/air/eau : 1 point jusqu'à 15 paliers, 2 jusqu'à 30, puis 3).
  Coup critique : 5 % de base, dégâts ×1,5 (stats.crit_base / stats.crit_mult), « CRITIQUE ! » à l'écran.
- Inventaire de l'aventure : onglets OBJETS / PERSONNAGE (LB / RB). `scripts/character_page.gd` : héros peint
  (assets/ui/perso, OpenArt) entouré de 7 cases (ARME 1 = pistolet usé, ARME 2, AMULETTE, ANNEAU, CEINTURE, CAPE,
  BOTTES) avec choix de l'objet ; répartition des points en attente (+ / −), aperçu des effets, VALIDER (confirmation,
  définitif) / ANNULER. Les boîtes de confirmation recopient l'écran juste avant (BackBufferCopy) pour garder le menu visible dessous.

- Récolte, caresse et coffres : notification à droite (hud.loot_toast(id, n, étiquette) : RÉCOLTE / CARESSE /
  COFFRE …), nom + « ×N » si plus d'un ; plus de message au centre.
- Modèles blancs (Godot 4.7) : les nouveaux modèles (bouleau lunaire, rocher de braise, buisson d'aurore, lieux)
  avaient à nouveau des JPEG à balises ; tools/clean_glb_jpeg.py relancé, et désormais appelé automatiquement à la fin
  de finalize_prop.py / finalize_volcanic.py / finalize_meshy_weapon.py.
- Tirs sur les créatures : hit marker refait (plus grand, contour sombre ; doré = tête, rouge = coup fatal) et chiffres
  de dégâts peints (OpenArt, assets/ui/dmg/<normal|head|crit>_<0-9>.png ; hud.DamageNumbers) qui partent du point
  touché. Tir dans la tête = 28 % supérieurs de la forme de collision, dégâts × stats.head_mult (1,5), cumulable
  avec le critique.
- Apparitions : chats mousse un peu moins nombreux (moss.second_group 0,28, moss.home_group_min 1), Ronceux plus
  proches de la stèle (bramble.safe_r 280 m).
- Coffres de la forêt (`scripts/world_chest.gd`, onglet « Coffres » du classeur, AD.CHESTS) : 5 % par zone de 128 m
  (une quarantaine sur la carte), rareté tirée par emplacement : COMMUN 70 % (4-8 feuilles, +10 XP), RARE 25 %
  (2-4 écorces, +20 XP), LÉGENDAIRE 5 % (1-2 potions, coffre doré, +30 XP). Quantité × CHANCE (eau). Ouvert : couvercle,
  rayon de lumière, disparaît ; revient après chest.respawn (1 h, main.harvested, enregistré).

- Taux d'obtention (Prog.drop_rate / roll_drops) : taux du classeur × CHANCE (eau) ; au-delà de 100 % = obtention sûre
  + chance d'une de plus (110 % : 1 + 10 % d'une 2e ; 300 % : 3). Appliqué au butin des Ronceux, aux feuilles d'un chat
  mousse tué (directement dans l'inventaire désormais) et à la récolte.
- Récolte : tableau « harvest » (onglet Créations & ressources, AD.HARVEST : chance par zone, taux d'obtention, repousse,
  lieu, famille). Arbres 100 %, plantes 70 %, rochers 40 % ; ×1 par obtention (les anciennes quantités min / max sont
  supprimées) ; récolte ratée = « Rien cette fois... », l'élément repousse quand même.
- 4 nouvelles récoltes (harvest_node.gd, modèles construits en code sur les arbres / buissons / rochers de nature.gd) :
  pin à résine -> résine d'ambre, cercle de champignons -> champignon luminescent, buisson à baies -> baies de
  crépuscule, rocher de quartz -> quartz lunaire. Icônes OpenArt dans assets/ui/res/<id>.png (objets « harvest » de
  items.gd, comptés dans player.loot). Pas encore utilisées dans des recettes.
- Inventaire : onglets BESTIAIRE et RESSOURCES (`scripts/codex_page.gd`) : liste + fiche (portrait rendu depuis le modèle 3D :
  assets/ui/bestiary/<créature>.png, assets/ui/res/node_<élément>.png). Bestiaire : CORROMPU / NATIF, niveaux, PV
  min-max, butin avec le taux réel (et le taux de base si la CHANCE l'augmente). Ressources : ressource obtenue, taux
  réel, repousse, présence, lieu.
- Refonte de l'inventaire (décembre) :
  · OBJETS : plus de limite de cases (grille de 8 colonnes, défile au-delà de 3 lignes), filtres TOUT / ÉQUIPEMENTS /
    POTIONS / RESSOURCES / MUNITIONS & FILETS / QUÊTE (world_inventory.cat_of ; slot_of renvoie le filtre si l'objet
    est masqué, pour la quête).
  · RESSOURCES : n'affiche plus les éléments récoltables mais chaque RESSOURCE (objets « ressource » et « quête »)
    avec toutes ses provenances (scripts/resource_sources.gd : monstres et variantes, récolte, animaux / enclos,
    coffres, quêtes, fabrication) et taux réels ; filtre par provenance. Les éléments récoltables sont dans MÉTIERS,
    RÉCOLTE.
  · MÉTIERS (jobs_page.gd réécrit) : liste des métiers à gauche (niveau, barre d'XP) ; page du métier à droite :
    XP en grand (ce qu'il manque), lignes triées par niveau (débloquées / verrouillées), filtres par catégorie :
    récolte (arbres, rochers, plantes, animaux : taux actuel avec la CHANCE, progression de la tranche), enclos,
    recettes (amulettes, anneaux, ceintures, bottes, capes, filets, clés ; potions de vie...). Les balles se fabriquent
    à la sphère sans métier : pas dans le bricoleur.
  · PERSONNAGE : sous-onglets ÉQUIPEMENTS (héros + cases à gauche ; à droite tous les équipements, filtre par
    emplacement, fiche avec BONUS en grand et colorés : dégâts orange, poison vert, renvoi violet, résistances bleu,
    vie rouge, butin or ; description en petit) et CARACTÉRISTIQUES (points à gauche ; à droite le détail de chaque
    caractéristique avec ses sources : niveau, points, objets, panoplies, compagnon, pistolet).
  · Notification de butin : « ×3 » en grand devant le nom quand on reçoit plusieurs exemplaires.

- Inventaire habillé (OpenArt, même DA que le bandeau d'action et les cases : bois sombre sculpté, liseré doré, gemmes
  turquoise) : titre peint assets/ui/inv/title.png, onglets illustrés tab_<obj|perso|beast|res>.png (actif : plein
  éclat, autres assombris), boutons peints UI.painted_theme() (btn9.png / btn9_hi.png, StyleBoxTexture) posé sur la
  racine de l'inventaire à la place des boutons jaunes ; petits boutons + / − : cadre carré slot_frame.png.
  Portraits du bestiaire refaits de face.

- Zones de la carte (`scripts/zones.gd`, onglet « Zones » du classeur, AD.ZONES) : contour en mètres (tracé par
  l'utilisateur sur concepts/carte_reperes.png, converti en points), sommet et rayon du sommet. Première zone :
  « ZONE AUX CHAMPIGNONS » (nord-est, sommet = sanctuaire de la Sphère Rouge). En y entrant : titre peint (OpenArt,
  assets/ui/zones/<id>.png) en grand, puis rangé en haut à gauche tant qu'on y reste (hud.update_zone).
  Colonne « Zone » des récoltes (champignons lumineux : seulement dans la zone) ; bramble.avoid_zone (pas de Ronceux
  au hasard dans la zone ; les 4 gardiens du sanctuaire restent).
- Champignard (`scripts/creature_champignard.gd`, modèle Meshy assets/creatures/champignard.glb sans squelette :
  animation en code) : groupes de 3 à 5 (champi.group_chance 0,6 par zone de 128 m), niveaux 1 à 20 (AD.CHAMPI_LEVELS :
  PV 30 -> 960, × dégâts 1 -> 6,1, × vitesse 1,35 -> 0,75, taille 0,55 -> 2,45 m) selon zones.level_t (1 à l'entrée,
  20 au sanctuaire), ± 1. Au repos à moitié enterré, surgit à 11 m ; alerte de groupe. Attaques : coup de chapeau,
  spore lancée (esquivable), nuage toxique (annoncé), ronde mycélienne de groupe (anneau sous le joueur pendant 4 s,
  dégâts = ring_dmg × somme des × dégâts × (1 + 0,15 × (n − 1)) ; tuer des participants la réduit, sortir l'évite).
  Butin : spores / cœur de mycélium. Bestiaire : fiche CORROMPU, niveaux, PV, butin.
- Bestiaire / ressources : bouton VOIR SUR LA CARTE -> carte avec la zone en surbrillance (extérieur assombri,
  contour qui pulse) ou toute la carte si l'élément est partout (world_map_ui.open_highlight, hud.show_on_map).

- Aventure : plus d'affichage « VIES » (les vies ne servent qu'aux mini-jeux) ; la mort ramène à la stèle avec perte de
  réputation. Potion de résurrection (assets/ui/potion_revive.png, OpenArt) : ACTIVER / DÉSACTIVER dans sa fiche
  (Settings.revive_on, sauvegardé) ; activée, à la mort une potion est consommée et on revit sur place avec
  items.potion_revive.hp (10 %) de la vie max et items.potion_revive.invuln (3 s) d'invulnérabilité, sans perte de
  réputation (main._revive_with_potion). L'encadré en bas à gauche affiche « RÉSURRECTION ×N » si on en a. Pas encore
  obtenable (menu TEST). Inventaire : le pistolet en gros plan se masque quand une fiche est ouverte.

- Ronceux de retour dans la zone aux champignons, deux fois moins souvent (bramble.reduced_zone / reduced_mult 0,5) :
  le Ronceux est le monstre de base, partout (sauf la Prairie des chats).
- Chasse aux chats mousse : Ronceux et champignards (même endormis, s'il passe tout près) attaquent un chat mousse à
  moins de monsters.hunt_r (14 m) quand aucun joueur n'est à portée ; le joueur redevient prioritaire s'il approche.
  Contre un chat : griffe / coup de chapeau seulement. Le chat attaqué s'enfuit en bondissant ; tué par un monstre :
  pas de perte de réputation, pas de feuilles. Groupe « moss_cat ».
- Zone « PRAIRIE DES CHATS » (cat_meadow) : cercle de 280 m autour de la stèle (zones : contour vide + colonne
  « Cercle : rayon »), titre peint assets/ui/zones/cat_meadow.png ; le titre de zone n'apparaît qu'après l'intro.

- ÉQUIPEMENTS (`scripts/equipment.gd`, onglet « Équipements » du classeur : AD.EQUIP_STATS, EQUIP_SETS, EQUIPMENT) :
  3 panoplies × 5 objets (amulette, anneau, ceinture, bottes, cape), icônes OpenArt assets/ui/equip/<id>.png,
  fabriqués à la sphère (un seul exemplaire chacun ; recettes avec les ressources du monstre).
  Ronce Noire : dommages fixes (ajoutés à chaque tir) et renvoi de dommages (l'attaquant les subit) ; Mycélium :
  résistance % (plafond 60 %), résistance fixe, empoisonnement (% des dégâts réinfligés sur 3 s) ; Faon lunaire : vie,
  % de butin. Niveaux 1 à 5 : chaque objet porté progresse avec l'objectif de sa panoplie (Ronceux vaincus,
  champignards vaincus, récoltes réussies) ; Settings.equipped / equip_prog (sauvegardés).
  Points de panoplie = somme des niveaux des objets portés de la panoplie ; bonus = par point × (points − 1) dès 2
  points. Inventaire PERSONNAGE : cases d'équipement réelles (niveau N1-N5), choix de l'objet, BONUS PANOPLIE sous le
  personnage, effets de l'équipement dans le résumé ; fiche d'objet : panoplie, niveau, objectif, ÉQUIPER / RETIRER.
  Monstres : take_damage(montant, source) pour le renvoi. Faon : son butin (velours lunaire, bois de lune) est actif.

- Équipements : tous fabricables à la sphère, avec seulement les ressources de leur monstre (ronces + cœur de ronce,
  spores + cœur de mycélium, velours lunaire + bois de lune). Butin : chaque équipement 0,5 % sur son monstre
  (Ronceux, champignard, faon), seulement s'il n'est pas déjà possédé ; notification « ÉQUIPEMENT ! ». Bestiaire :
  ligne groupée des équipements (icônes, taux réel), butin du faon affiché.

- Faon lunaire caressable (comme le chat mousse, groupe creature_pet, pet_verb / pet_reach lus par main.gd) : on
  s'approche en marchant, caresse unique -> velours lunaire (fawn.pet_velvet) + fawn.pet_antler (10 %) de bois de
  lune. Panoplie du Faon : recettes légères (amulette 1 velours + 1 bois de lune, seul objet avec la ressource rare ;
  les autres 2 à 3 velours), caractéristiques et bonus de panoplie bien plus forts (vie ×2-3, butin ×2,5).

- Champignard plus dur à esquiver : spore plus rapide (17 m/s) et anticipée (champi.spore_lead 0,6 : vise en partie
  où l'on sera), lancée plus souvent (2-4 s) avec une préparation plus courte (0,55 s) ; coup de chapeau : préparation
  0,2 s, bond 0,22 s ; nuage : préparation 0,45 s ; ronde : 3 s, anneau de 5 m. Réglages dans l'onglet Monstres.

- Nouvelles zones (tracées par l'utilisateur, enveloppe convexe des traits) : BOIS TORTUEUX (nord-ouest : champignards,
  loups-garous, sangliers, niveaux 15 à 40), LA COMBE DES LOUPS (sud-ouest : loups-garous 12 à 30), LA BAUGE DES
  SANGLIERS (autour du moulin : sangliers 8 à 20). Titres peints (OpenArt) assets/ui/zones/<id>.png. Apparitions par
  zone dans le tableau « Qui apparaît où » (onglet Zones, AD.ZONE_SPAWNS : chance, taille de groupe, niveaux min/max ;
  niveau = min + (max − min) × avancement vers le sommet = centre de la zone). Ronceux partout, plus rares dans ces zones
  (bramble.reduced_zone : liste). Champignard : niveaux 1 à 40 (croissance plus douce après 20).
- Loup-garou et sanglier-racine (`scripts/creature_beast.gd`, kind wolf / boar ; modèles Meshy wolf.glb / boar.glb sans
  squelette, animation en code) : beaucoup de vie, corps à corps, course un peu sous notre sprint ; ruée / charge
  annoncée (accroupi ou tête baissée pendant rush_windup) puis foncée tout droit ; souffle entre deux coups. Loup
  toujours seul, sanglier seul ou à deux. Niveaux 1 à 40 (AD.BEAST_LEVELS), butin croc d'écorce / œil d'ambre et
  racine noueuse / défense ancestrale. Bestiaire : fiches, niveaux selon les zones, carte avec plusieurs zones.
- Aide à la visée (manette seulement, aventure) : ralentissement du stick ×0,8 sur un monstre (angle 4° ou sa
  silhouette), attraction légère (0,12 rad/s, 0,2 en visant) dans 5°, HORIZONTALE seulement (aim.pull_vertical = 0)
  et coupée dès que le viseur est sur la silhouette : la tête reste visable. Portée 60 m, jamais à travers un
  obstacle (player._aim_assist_target). Réglages aim.* (onglet Personnage).
- Donjon « LE DOMAINE DE LA RONCE » (`scripts/dungeon.gd`, onglet Donjon du classeur) : arche de ronces au portail
  rouge près du Grand Arbre Mort (pois.gd _bramble_gate, dungeon.entrance_x/z) ; entrer consomme une CLÉ DE RONCE
  (objet key_ronce, recette 10 ronces + 2 écorces lunaires, icône OpenArt assets/ui/key_ronce.png). Le donjon est
  construit loin du monde (x = 5000) : plan en grille (PLAN, cases de 6 m), murs de ronces de 7 m (collision),
  brouillard rouge ; world_stream.dungeon -> ground_y/height_at renvoient son sol (murs = −20 : infranchissables pour
  les créatures, qui glissent le long). 5 salles × 6 Ronceux (niveaux 1 → 5), puis le RONCEUX ALPHA (creature_bramble.gd,
  alpha = true ; onglet Monstres « Ronceux alpha ») : niveau 7 (niveaux 6-7 ajoutés au tableau, monde ouvert limité à
  bramble.world_max_level = 5), taille ×2, vitesse ×0,7, PV ×3, butin ×2 ; ONDE DE RONCES (anneau d'épines qui
  s'étend, on saute par-dessus) et ÉPINES SURGISSANTES (cercles rouges puis épines). Vaincu : portail de sortie.
  Portail de sortie aussi dans la salle d'entrée. Mort : réveil à la stèle, donjon refermé. Sauvegarde : devant l'entrée.
  Titre de zone peint assets/ui/zones/bramble_domain.png (Zones.zone_at renvoie « bramble_domain » au-delà de x 4000).
- Quête principale, étape 8 : accepter une quête de la sphère ; l'onglet QUÊTES de la sphère liste les quêtes
  secondaires (AD.SIDE_QUESTS, onglet Quêtes du classeur ; Settings.side_quests, sauvegardé) : « INFILTRER LE DOMAINE
  DES RONCES » (ACCEPTER : clé de ronce offerte ; maître vaincu -> VALIDER : +150 réputation, réserve au-delà du
  maximum, +200 XP dans la limite du niveau max du rang). Validée : étape 9 « Étape à venir ».
- Visuel du donjon refait avec le pack libre KayKit Dungeon Remastered (CC0, assets/dungeon/, licence jointe) :
  murs de pierre (une pièce de 4 m ×1,5 par bord sol/mur, face au sol : wall, wall_cracked, fenêtre, arche), piliers aux
  sommets de la grille (décorés chez le maître), dalles (salles) et terre battue (couloirs), torches murales avec flamme
  et lumière vacillante (22 lumières max), bannières rouges, tonneaux / caisses / gravats (avec collision simple), ronces
  grimpantes. Rendu en MultiMesh (dungeon._put / _flush). Ambiance : fond noir, soleil quasi éteint, brouillard sombre
  (dungeon._set_mood, restauré à la sortie).
- Ressource du Ronceux alpha : ÉPINE MAÎTRESSE (alpha_thorn, icône OpenArt assets/ui/loot/alpha_thorn.png), butin
  « bramble_alpha » à 10 % (non doublé par alpha.loot_mult). Récompense de la quête « Infiltrer le domaine des
  ronces » : colonne « Objets en récompense » (RONCE ×5, CŒUR DE RONCE ×1, ÉPINE MAÎTRESSE ×1).
- Clé de ronce : RONCE ×3 + ÉCORCE LUNAIRE ×2. PUISSANCE MAGIQUE niv. 1 : quête requise = la quête secondaire
  « INFILTRER LE DOMAINE DES RONCES » (validée ; Prog.quest_ok accepte un id/nom de quête secondaire).
- Quête principale : étape 9 « Amélioration d'arme » (toutes les branches dont le niveau 1 est au rang VOYAGEUR au
  niveau 1 : Prog.tier1_branches / tier1_done ; guidage sphère > AMÉLIORATIONS > AMÉLIORER) ; étape 10 « Une
  réputation remarquable » (rang index 4 = GARDIEN DES SPHÈRES = niveau 5 ; quest.GOAL_RANK) ; étape 11 à venir.
- Réputation : rep.rank_cap = 5 ; passages AMI DE LA FORÊT / PROTECTEUR / GARDIEN DES SPHÈRES avec coûts provisoires
  (jaune dans le classeur). GARDIEN : palier d'améliorations 2 (CHARGEUR 2, MANIABILITÉ 2, PUISSANCE MAGIQUE 2,
  BALLES EN ARGENT). Récompenses des niveaux 3 et 4 : à définir par l'utilisateur.
- Munitions : colonnes « Débloquée par (amélioration) », « Cible favorite », « × dégâts contre elle ». BALLES EN ARGENT
  (silver_bullet, +15, ×1,5 contre les loups-garous : player.ammo_vs) ; l'amélioration « ammo » met
  Settings.unlocks[silver_bullet] (recette QUARTZ LUNAIRE + MINERAI DE BRAISE = 10 balles). Fiche « BALLES EN ARGENT »
  reliée au canon dans AMÉLIORATIONS. Icônes OpenArt assets/ui/ammo_{rock,silver,lava,lightning}.png (roche, lave,
  éclair : pas encore en jeu). Roue : munition verrouillée = cadenas. Réserve des munitions via Items.count/add.
- Équipements : « Niveau requis » (AD.EQUIPMENT[id].req ; Ronce 1-5, Faon 3-7, Mycélium 6-10 dans l'ordre amulette,
  anneau, ceinture, bottes, cape). Equip.can_equip / equip() refuse ; enforce_levels() au chargement et à l'ouverture.
  Onglet PERSONNAGE : sous-onglets CARACTÉRISTIQUES / ÉQUIPEMENTS ; ÉQUIPEMENTS = tous les objets par panoplie
  (non possédés grisés, niveau requis en coin, ✓ porté), fiche : niveau requis, défi + barre, aperçu des niveaux 1-5,
  aperçu du bonus de panoplie (porté, en l'équipant, panoplie complète niv. 1/3/5), ÉQUIPER / RETIRER. Un clic sur
  une case du héros filtre par emplacement.
- Donjon salle par salle (dungeon.gd) : portes KayKit (assets/dungeon/wall_doorway.glb, battant animé) entre chaque
  salle et son couloir. Entrer dans la salle suivante (ROOMS[cleared]) la ferme ; ses Ronceux apparaissent un par un
  (dungeon.first_spawn, puis dungeon.spawn_delay = 5 s) ; tous vaincus : SEULE la porte vers la salle suivante s'ouvre (sortie de la salle libérée + entrée de la suivante, dr.out calculé par dungeon._leads_to ; pas de retour en arrière), course sauvegardée
  (Settings.dungeon_run = {cleared}, « progression/donjon_course »). À l'entrée avec une course en cours : choix
  REPRENDRE (sans clé, au centre de la dernière salle libérée) / RECOMMENCER (une clé) via hud.choice(). Une salle
  quittée en plein combat (mort) est à refaire en entière. Maître : renforts alpha.add_first = 5 s (niv. 1), puis toutes
  les alpha.add_every = 10 s un niveau de plus jusqu'à alpha.add_lv_max = 5, puis niv. 5 ; au plus alpha.adds_max = 6
  en vie à la fois ; ils se fanent quand le maître tombe (course terminée : Settings.dungeon_run = {}).
- Ancien titre texte du donjon retiré (flash_message à l'entrée ; le titre peint de la zone reste). hud._process :
  bandeau d'action et invites cachés quand un menu est ouvert (le jeu en pause ne les mettait pas à jour).
- Emplacement rapide : case RAPIDE sur la page PERSONNAGE (Settings.quick_slot, sauvegardé « emplacement_rapide ») ;
  action quick_use = croix droite (manette) / H (clavier). player.quick_use() refuse aux PV max ou sans potion
  (message) ; player.drink(id) boit toute potion ayant un paramètre items.<id>.heal. Indicateur en bas à gauche du HUD.
- MÉTIERS (scripts/jobs.gd, onglet MÉTIERS de l'inventaire = jobs_page.gd, entre PERSONNAGE et BESTIAIRE ; onglet
  « Métiers » du classeur ; Settings.jobs = {id: {lv, xp}}, sauvegardé « metiers ») ; XP pour L→L+1 =
  jobs.xp_first + jobs.xp_step × (L−1).
  · RÉCOLTE : +1 XP par récolte ; ressources débloquées par niveau (AD.JOB_HARVEST : écorce 1, minerai 10, fleur 20,
    résine 30, baies 40, champignon 50, quartz 60) ; +12 points de taux par niveau gagné depuis le déblocage, SANS
    PLAFOND (écorce : 448 % au niveau 30, 928 % au niveau 70) (harvest_node : verbe « (RÉCOLTE NIV. n) » et refus si verrouillé).
  · RÉCOLTE inclut aussi les CARESSES (chat mousse, faon) : jobs.harvest.pet_xp par caresse ; niveau de départ AD.JOB_PET
    (chats mousse 1, faons 11) : +jobs.harvest.pet_bonus (12 %) par niveau sur ce que donne l'animal, sans plafond.
  · AMI DES ANIMAUX = ÉLEVAGE : XP par capture (jobs.pet.xp_capture) et par ressource produite à l'enclos
    (jobs.pet.xp_produce) ; +jobs.pet.pen_bonus (2 %) de production d'enclos par niveau (Jobs.pen_bonus).
  · BRICOLEUR (id craft, jobs.craft.max 50) : filets, équipements (niveau de bricoleur = niveau de l'équipement), clé
    du donjon (bricoleur 5). Le pistolet, ses améliorations et les munitions restent à la sphère.
  · HERBORISTE : XP par potion fabriquée (colonnes Métier / Niveau du métier / XP du métier des recettes) ; coût
    × (1 − 0,15 × paliers), paliers aux niveaux multiples de 5 au-delà du niveau requis, arrondi bas, min 1
    (Items.cost / Jobs.cost). GRANDE POTION DE SOIN (potion_big, 15 feuilles + 3 écorces, +30 PV, herboriste 20,
    icône OpenArt assets/ui/potion_big.png). Icônes des métiers assets/ui/job_*.png, onglet peint inv/tab_jobs.png.
  · Attention signalée : minerai verrouillé au niveau 10 de récolte alors qu'il est demandé tôt (VOYAGEUR, MANIEMENT 1).
- Emplacement rapide : icône + quantité + « ▶ / H » sous la fiole de vie (hud.quick_box).
- Sanglier-racine (creature_beast.gd, boar.*) : course 8 → 6,8 m/s (marche du joueur 6,5), pas 1,6 → 1,2 ;
  coup de défenses avec bond en avant (gore_lunge 2,5 m : reculer ne suffit plus) ; charge qui corrige sa trajectoire
  (rush_turn 1,2 rad/s, 1re moitié) ; 3e attaque SILLON DE RACINES : cabré root_windup 0,8 s avec bande orange au sol
  (direction figée au début), puis ligne de racines (classe RootLine) à 14 m/s sur 18 m, touche à 1,2 m de la ligne
  (root_dmg 7 × dégâts du niveau), lancée entre 5 et 16 m, recharge 7 s + 0-3 s. On l'esquive de côté (ou en sautant).
- POTION DE SPHÈRE (potion_orb, items.gd BASE ; icône OpenArt assets/ui/potion_orb.png) : BOIRE dans sa fiche
  (confirmation) -> lueur turquoise, puis après items.potion_orb.cast (1,5 s) on réapparaît devant la sphère, PV
  conservés ; depuis le donjon, il se referme mais Settings.dungeon_run est gardé (REPRENDRE à la même salle). Refusée à moins de items.potion_orb.min_dist (15 m) de la
  sphère, à terre ou pendant une téléportation (main.orb_potion_block / orb_potion_teleport). Pas encore de recette
  (menu TEST seulement).
- POTIONS DE RÉINITIALISATION I à VI (potion_reset1..6, Items._build ; icônes OpenArt assets/ui/potion_reset<n>.png) :
  rendent tous les points de caractéristiques investis (Settings.stat_points = {}), avec confirmation, si niveau ≤
  items.potion_reset<n>.max_level (20 / 50 / 100 / 150 / 190 / 200, onglet Créations du classeur). Pas encore de
  recette (menu TEST seulement). Logique : world_inventory._reset_block / _use. xlsx_to_adventure accepte maintenant
  des chiffres dans les clés (items.potion_reset1.max_level).

### Concepts de créatures en attente de validation (OpenArt, projet Zone Zéro)

- 1. Chat mousse givré : resource:Q6QLKptGIHKXhudt9e4P
- 2. Chat mousse d'automne : resource:jsCeC73Q0jEDKLafuT7G
- 3. Cerf lunaire (faon adulte) : resource:BHItbdJEfEC1LEJ0bIB7
- 4. Luciole-lanterne : resource:NQiPIJLgmNMw7dimhmSY
- 5. Escargot-champignon : resource:QemUOnoph2DuuhaHSW3J
- 6. Hérisson-glands : resource:jwu4ty4Ssrrv6ncTTc5y
- 7. Lièvre-feuille : resource:LUU9xVzeXrx2kpzeEBf0
- 8. Grenouille-nénuphar : resource:6E1g8kAe3CGKjGS1LL0p
- 9. Hibou-écorce : resource:7i5b7wuEy0jDMgFKGbta
- 10. Loutre-feuille : resource:BPZLUoRz9Xxu6DeXXslj
- 11. Ronceux ancien : resource:V5H2sGsWTgD5n5rPMPdv
- 12. Ronceux archer : resource:r3Xq5dwwcpJLyKiZmbu8
- 13. Sanglier-racine alpha : resource:MZuZMcpSoB9Uk36KEv0B
- 14. Champignard toxique : resource:BJ0xZMcUWA2CYePilrrC
- 15. Araignée-racine : resource:ozTWFgX4yzA5YOcFkgXZ
- 16. Corbeau d'ombre : resource:rttkL1iicq8Knn1r8m9c
- 17. Golem runique corrompu : resource:CkAjfvHW3Fm8F9gxBzgn
- 18. Feu follet malin : resource:SQ3W8s48iFSdOY3tgu0b
- 19. Mante-épine : resource:mPlseE1UaTaV9zskSGGs
- 20. Crapaud des tourbières : resource:5tdnDatdxqWIwMi6JKJk

(1-10 gentilles, 11-20 méchantes ; à modéliser sur Meshy une fois validées. Le 16 contient un texte parasite à régénérer.)

**Retenus par l'utilisateur (forêt) : 1, 5, 8, 10, 11, 13, 14, 17.**

### Concepts de créatures — zone volcanique (en attente de validation)

- V1. Chat de braise : resource:UmxjiJMEwqDG0X035yun
- V2. Faon de cendre : resource:YvRaKTPBooFeI9Rf7OBl
- V3. Escargot d'obsidienne : resource:zoI26lBbJFsmHSqZTxCg
- V4. Salamandre de lave : resource:ko7xO2UTn7ft9UfMhblA
- V5. Tortue-volcan : resource:4VQQzGen9Moh2Do1NPH8
- V6. Phalène de cendre : resource:AFQN3UJ3zlS9NQntFlmC
- V7. Poussin phénix : resource:ZzlQe7Mo1dZTAUF0fOB4
- V8. Taupe-charbon : resource:qn3Pdyz5pFofYi7gLXl0
- V9. Ronceux calciné : resource:g0ekVygZ9Ufcg6sfU0pI
- V10. Sanglier de magma : resource:rz53AtiOO0GYsaTz5cNz
- V11. Champignard de cendre : resource:lVahyMQRKetSMeoTpRj4
- V12. Golem d'obsidienne : resource:Sp2hsZ9qlnIwjrF3mpvV
- V13. Ronceux ancien des cendres : resource:3r4zAnfDbMwqCvIILB4e
- V14. Scorpion de basalte : resource:plZr5Wotf3caxfZIjcM7
- V15. Chauve-souris de braise : resource:6mWaSBrvILICGvYbWull
- V16. Serpent de magma : resource:UsCh3ZW4yLGogldJG5yy
- V17. Diablotin de soufre : resource:yRWebOVMAVo2EQzzWUke
- V18. Spectre de cendre : resource:5mvYKBL0otvHck7kp72O

(V1-V8 gentilles, V9-V18 méchantes. Référence d'ambiance de la zone : resource:tuJ4ibsECZaRCZzerIP2.)

**Retenus par l'utilisateur (volcan) : V1, V3, V5, V7, V8 (gentilles) et V9, V10, V11, V12, V13, V16, V18 (méchantes).**
Planches de toutes les créatures retenues et de leurs ressources : dossier `concepts/` à la racine du dépôt.

Ressources des créatures (commune / rare) : `game/tools/loot_defs.py` (identifiant, nom, rareté, créature, description,
sujet de l'icône) -> classeur (objets + tableau « Butin des monstres », 25 % / 5 % par défaut) -> AD.LOOT / AD.ITEMS
(« loot »: true). items.gd construit LIST automatiquement (BASE + butin, icônes assets/ui/loot/<id>.png) : ajouter une
ressource = une ligne dans loot_defs.py + l'icône, puis régénérer le classeur et adventure_data.gd.

## Conventions et méthode de travail

- Interface et commentaires en français.
- Les scènes ne sont presque pas utilisées : objets créés par code.
- En coop, chaque joueur a ses propres actions (`interact@0`, `interact@1`…) ; utiliser `p.a("action")`.
- Tests : scripts Godot lancés sans écran (`godot --headless -s test.gd` depuis `game/`),
  captures d'écran avec un rendu logiciel.
- Après chaque modification : mettre à jour `game/README.md`, committer, pousser sur la branche,
  donner le lien de téléchargement.
- Préférence de l'utilisateur : réponses franches et objectives, corriger les erreurs
  sans complaisance.

### Retours de test (sphère, bras)
- Sphère : la boule est désormais celle du modèle Meshy (objet « ball » séparé du socle, texturé), qui flotte et tourne ; plus de noyau/coquille/anneaux lumineux, lumière ramenée à ~1,4.
- Bras FPS : épaules placées très bas (manchon hors champ), armes rapprochées de la caméra (fusils z −0,5, pistolet −0,34 ; crosse hors écran), paume posée contre la poignée (GRIP_HALF) et doigts moins serrés pour ne plus traverser la poignée, index tendu sur la gâchette.

### Interface et zone volcanique
- Messages d'information en bas de l'écran (au-dessus de la barre d'armes), plus au milieu de la vue.
- Barres de vie stylisées (scripts/hp_bar.gd, même dessin en 3D et dans l'interface) : bouts biseautés, liseré doré, reflet, graduations, traîne claire qui rattrape les dégâts. Utilisées pour les murs, le monstre visé, et la barre du haut (sphère en turquoise, titan de lave et colosse des nuées en orange).
- Barre de vie d'une construction : seulement quand on la vise (ou pendant sa réparation).
- Radar tournant : la flèche du joueur pointe toujours vers le haut, la carte tourne, le « N » suit le nord.
- Zone volcanique (scripts/volcanic.gd + tools/blender/volcanic_props.py) : rochers de basalte à facettes avec fissures de lave, volcans à cratère avec coulées sur les flancs et panache de fumée, arbres calcinés (charbon + braises), vraies coulées de lave animées (croûte qui dérive, bourrelets de roche) qui remplacent les mares (zone de dégâts suivant la coulée), braises plus nombreuses et cendres qui tombent, brouillard enfumé rouge au lieu du rose.
- Arbres à couper de la zone volcanique : arbres calcinés modélisés (tools/blender/charred_trees.py, 4 variantes : tronc crevassé, racines, branches mortes cassées, sans feuillage), aussi utilisés en décor.
- Rochers à miner de la zone volcanique : rochers magmatiques (formes de volcanic_props.py, veines de lave irrégulières, Volcanic.magma_material).
- Bras FPS, nouvelle piste : le voyageur exporté sans squelette pour Mixamo (game/tools/mixamo/traveler_for_mixamo.fbx, tools/blender/export_for_mixamo.py) ; le fichier riggé par Mixamo est attendu dans game/tools/mixamo/.
- Vie et bouclier du joueur : fioles verticales le long du bord gauche (HpBar.VIAL) : verre, bouchon doré, liquide qui ondule, s'agite quand la valeur change, bulles, traîne claire ; vie en rouge (clignote sous 25 %), bouclier en bleu (visible seulement s'il est débloqué). Le panneau en bas à gauche n'affiche plus que les vies.
- Zone volcanique d'après le visuel OpenArt (concept validé) : arbres calcinés et rochers magmatiques modélisés sur Meshy (tools/blender/finalize_volcanic.py : taille + émission des veines de lave), textures peintes OpenArt pour la lave (tex_lava, deux couches qui coulent), les berges et plaques flottantes (tex_crust) et le sol de cendre (tex_ash, deux échelles) ; textures rendues répétables par tools/seamless.py.
- Fioles de vie / bouclier illustrées (OpenArt, détourées par tools/key_vial.py : assets/ui/vial/vial_frame.png + vial_mask.png) ; le liquide (HpBar.VIAL_LIQUID) est dessiné dans l'intérieur du verre et entre en ébullition sous 55 % de vie (bulles, écume, vapeur, couleur qui chauffe), à fond sous 10 %.
- Bras FPS (actifs, USE_MIXAMO_ARMS dans player.gd) : voyageur régénéré en T-pose doigts écartés (Meshy), riggé par Mixamo avec 65 os (5 doigts séparés). tools/blender/extract_mixamo_arms.py garde les bras (poids limités aux os du bras) ; scripts/fp_arms.gd pose chaque main sur la poignée de l'arme visible par cinématique inverse à deux os (épaule hors champ, coude vers le bas), oriente la main (doigts, paume contre la poignée) et plie les doigts selon la prise. Calque de rendu par joueur (arms_layer) : les petites lumières des armes ne l'éclairent pas (gants verdâtres), l'autre joueur ne le voit pas. Animations Mixamo dans game/tools/mixamo (exclues de l'import Godot).
- Modèles blancs sur Mac : Mats.fix_glb_textures() rebranche explicitement les textures extraites des .glb (albedo, émission) et coupe l'émission si sa texture manque (sinon Godot met du blanc ×2-3 : modèle entièrement blanc). Appelé pour les armes, arbres/rochers volcaniques, socle de la sphère, coffres, avatar.
- Prises des mains (fp_arms.GRIPS) : écart paume-poignée par prise (« half »), index presque tendu sur la gâchette, main d'appui moins refermée pour ne pas traverser le garde-main.
- Modèles blancs sous Godot 4.7 (vraie cause, reproduite avec Godot 4.7.2) : libjpeg-turbo de Godot 4.7 refuse les JPEG écrits par Blender avec des balises de métadonnées (APP1 « NeoGeo », profil ICC, commentaires) ; les .glb se chargeaient sans texture et l'émission blanche ×3 rendait tout blanc. tools/clean_glb_jpeg.py retire ces balises (sans réencoder) dans les .glb et les .jpg extraits : à relancer après chaque export Blender.
- Bras FPS : direction des doigts explicite par main (main d'appui en travers sous le garde-main, poing de hache) au lieu de la déduire de l'avant-bras ; bras recalés juste avant le rendu (RenderingServer.frame_pre_draw), après recul/balancement/coup de hache : plus d'image de retard entre l'arme et les mains. Canon de Zeus agrandi (0,62 -> 0,85). Coup de hache moins ample (hache presque verticale, avant-bras horizontal), hache remontée de 9 cm.
- Prises façon jeux de tir (références CoD) : arme longue en diagonale, main droite presque cachée en bas à droite, avant-bras gauche long qui traverse l'écran jusqu'au flanc gauche du garde-main ; pistolet au centre à deux mains ; Zeus à une main. Calage automatique sur le modèle de l'arme (fp_arms.fit) : paume posée sur la surface réelle, chaque doigt se ferme jusqu'au contact (test des phalanges et de leur épaisseur contre les triangles de l'arme), poignet limité à 38° de flexion. Squelette mis à jour dans la même image que l'arme (NOTIFICATION_UPDATE_SKELETON juste avant le rendu). Mains 8 % plus petites.
- Icônes d'armes de l'inventaire rendues depuis les modèles 3D (tools/blender/render_weapon_icons.py). Barre de vie du monstre visé plus petite ; barre d'une construction au milieu de la pièce visée.
- Épaules ancrées sur la caméra (player.ARM_ANCHORS, en bas hors champ) au lieu d'une direction liée à l'arme : pendant le coup de hache ou le recul, le bras remonte toujours vers le bas de l'écran (plus de bras qui flotte avec sa coupure visible). Main droite des armes longues réglée comme celle du pistolet. Sniper agrandi (0,82 -> 1,2). Canon de Zeus tenu comme le pistolet (deux mains, même place, taille proche : 0,6).

### Rééquilibrage (demande du joueur)
- Récolte : 1 bois / pierre par coup, 10 quand l'arbre tombe (rocher cassé) ; pas de cibles au départ.
- Hache (7 niveaux par branche ; bois payée en bois, pierre en pierre) : 60, 140, 350, 500, 1500, 4000, 8000. Niv. 1 ×2 ; niv. 2 cibles (+50 % sur le coup, +50 % par cible sur le gain final) ; niv. 3 ×2 ; niv. 4 cibles +100 % et (bois) débloque la pierre ; niv. 5 ×2 ; niv. 6 ×2 ; niv. 7 ×2 et cibles +200 %.
- Pistolet et fusil : branches cadence, dégâts, chargeur+rechargement (fusionnés), défense ; coût unique par niveau. Cadence +2/5/8/12/17/23/30/40 % ; dégâts +3/10/20/35/55/80/120/200 % ; chargeur 14, 14 (-5 %), 16 (-5 %), 16 (-10 %), 18 (-12 %), 20 (-15 %), 22 (-25 %), 26 (-50 %) (le fusil suit les mêmes proportions sur 27) ; défense +5 %/niveau. Pistolet : 5, 20, 60, 150 bois ; 100 b + 10 p ; 200 b + 50 p ; 350 b + 150 p ; 800 b + 300 p + 24 pièces. Fusil : 150 b, 300 b, 100 p, 200 p, 500 b + 300 p, 700 b + 400 p + 15 pièces, 1000 b + 600 p + 20 pièces + 1 os imposant, 1500 b + 800 p + 30 pièces + 1 os imposant. Cadence de base du fusil divisée par 3.
- Canon cryo : dégâts de base doublés ; fabrication 1500 bois, 800 pierre, 5 bois magique, 3 pierre magique.
- Hache : épaule propre (derrière le poing) pour que l'avant-bras arrive dans l'axe du manche. Zeus agrandi (0,9) et tenu comme le pistolet.
- Rééquilibrage 2 : hache (bois et pierre) 150, 400, 1200, 2500, 5000, 8000, 20000 ; bois et pierre portables jusqu'à 100 000 (WOOD_STONE_MAX). Pistolet : 20, 70, 150, 300 bois ; 500 b + 10 p ; 800 b + 50 p ; 1200 b + 300 p ; 2500 b + 600 p + 10 pièces. Fusil : 600 b ; 1500 b ; 1500 b + 100 p ; 2000 b + 300 p ; 2800 b + 600 p ; 4500 b + 800 p + 10 pièces ; 6000 b + 1000 p + 15 pièces + 1 os imposant ; 8000 b (à confirmer) + 1200 p + 20 pièces + 1 os imposant. Cadence : +3/7/12/20/30/45/65/100 %. Mur en pierre : 660 PV de base, niveau 1 ×4 (puis ×8, ×32).
- Rééquilibrage 3 : hache (bois et pierre) 120, 350, 1000, 3000, 5000, 12000, puis 20000 (7e niveau, à confirmer). Départ sans aucune ressource. Fin de la défense de la zone 1 : +500 bois à chaque joueur. Coffres selon la zone (chest.zone) ; zone 1 : commun 60 % (10-100 bois), rare 25 % (100-150 bois ou 20-62 pierre), très rare 10 % (150-200 bois et 50-100 pierre), légendaire 5 % (canon cryo + 200 bois + 100 pierre). Zones 2 et 3 : ancien tirage en attendant.
- Temps : 2 min 30 avant la première manche (START_TIME) ; 2 min entre les zones (zone 1 -> 2 : ZONE2_TIME ; zone 2 -> volcan et volcan -> nuages : BOSS_TRAVEL_TIME, réveil du titan / colosse).
- Ajustements : hache 120, 350, 500, 1000, 3000, 5000, 12000 (7 niveaux). 5 min avant la 1re manche et entre les zones (ZONE2_TIME, BOSS_TRAVEL_TIME) ; 2 min entre les manches (BREAK_TIME) ; 3 min après la mort du titan et du colosse (ZONE4_TIME, SKY_TIME). Le titan / colosse ne se réveille plus en s'approchant : à la fin du compte à rebours (les joueurs hors de sa zone y sont téléportés, _bring_players_to_boss) ou plus tôt avec E / X près de lui. Coffres ouverts : disparaissent au bout de 3 s.

### Équilibrage piloté par le classeur
- Le classeur equilibrage/equilibrage_zone_zero.xlsx est la référence. `python3 game/tools/xlsx_to_balance.py equilibrage/equilibrage_zone_zero.xlsx game/scripts/balance_data.gd` génère balance_data.gd (hache, caractéristiques du personnage, 38 compétences, armes : valeurs de base, branches, coûts, fabrication). upgrades.gd, player.gd (GUNS, PV, vies, vitesses, ressources de départ), skills.gd et main.gd (jetons, bois de fin de manche / zone 1) lisent ces données : plus de valeurs d'équilibrage en dur.
- Nouvelles compétences : ABONDANCE + (F11), FERRAILLEUR + (F10, 75 %), CHAROGNARD + (F12, 75 %), TIREUR + (A10), MAÎTRE D'ARME / + / ++ (A11-A13 : améliorations d'arme -10/-25/-50 %, variantes de Dieu 3/3/3 avec ++), ENDURANCE + (D10, +30 PV, 5 min d'affilée sans être touché en combat), VIE BONUS + (D11, 1 vie toutes les 3 min), PRESSÉ / + (D12-D13, pause entre vagues +20 / +50 %, lancer une manche avec ≥ 50 / 60 s au compteur). Coût en jetons par compétence. Arbre affiché automatiquement (position calculée depuis les parents).
- Effets modifiés : BÛCHERON / TAILLEUR +25 %, ABONDANCE +50 %, ENTRAÎNEMENT +10 %, TIREUR +15 % toutes armes (cumulables avec TIREUR +), BRAS DE FER +500 % à la hache, RENAISSANCE 10 s, boule de feu 800 dégâts dans 5 m puis zone de brûlure 2,5 m 150 dégâts/s pendant 5 s, recharge 25 s ; FOURNAISE : portées ×2 et +50 % de dégâts.
- Temps : 3 min avant la 1re manche, entre les zones, avant les boss et après eux ; pause entre manches 1 min (après les manches 1-2), 1 min 20 (3-4), 1 min 40 (5-6), puis 2 min (main.break_time).
- Bonus de zone (main.zone_harvest_mult, selon l'emplacement de l'arbre / du rocher) : zone 2 bois ×2 ; zone volcanique bois ×2,5 et pierre ×2.
- Nuages : 10 nuages + bois (65 %, 1-4) ou pierre (35 %, 1-2) × hache de la branche × compétences × un coup sur cible (player.cloud_harvest_mult) ; max 180 bois / 90 pierre (sans compétences), 743 / 371 avec BÛCHERON/TAILLEUR, ABONDANCE, ABONDANCE +, ŒIL DU FORESTIER. Nuage magique 6 % (+1 nuage magique, bois magique 65 % / pierre magique 35 %) ; super nuage magique 1 % (multicolore) : +2 nuages magiques, 1-5 bois magiques, 1-3 pierres magiques (chaque valeur deux fois moins probable que la précédente).
- Passage de niveau : en plus des points de caractéristiques, +stats.hp_per_level PV maximum (5) par niveau au-delà du 1er
  (Prog.level_hp(), ajouté dans player.max_hp() et le résumé de la page PERSONNAGE) ; les PV actuels montent d'autant
  au moment du passage (xp_bar.gd), et l'annonce « NIVEAU n ! » l'indique.

### Élevage, filets, table de création (demande « Tu vas changer les métiers… »)
- TABLE DE CRÉATION et ENCLOS près de la sphère de départ (scripts/homestead.gd, posé par main._start_world ;
  TABLE_OFF / PEN_OFF relatifs à la sphère ; E / X pour ouvrir). Table : craft_table.gd, onglets BRICOLEUR / HERBORISTE
  (LB / RB) ; toute recette avec une colonne Métier s'y fait (Items.at_table), la sphère ne garde que les munitions.
- FILETS (onglet Animaux du classeur, nets.*) : FILET DE CHANVRE (net_basic, 2 écorces + 3 feuilles, bricoleur 1 ;
  chat mousse 50 %, faon 15 %) et FILET LUNAIRE (net_fine, 2 velours + 3 écorces, bricoleur 5 ; 100 % / 50 %). Par lots
  (stack). Équipés en ARME 2 (Settings.weapon2, « arme2 ») sur la page PERSONNAGE ; arme 2 / changement d'arme =
  filet en main, tir = lancer (scripts/nets.gd : cloche, rayon nets.radius, groupe « capturable »).
- ANIMAUX (scripts/pets.gd ; Settings.pets « animaux », pet_next « animal_suivant ») : pets.slots 15 places, capturés
  niveau 1, onglet ANIMAUX de l'inventaire (pets_page.gd : compagnon, relâcher avec confirmation). Case COMPAGNON
  (Settings.companion « compagnon ») : gagne la même XP que le joueur (Prog.add_xp → Pets.on_player_xp) jusqu'au
  niveau pets.max_level (100), courbe propre bien plus douce que celle du personnage (XP L→L+1 = pets.xp_first 20 + pets.xp_step 8 × (L−1) : niv. 10 ≈ 470 XP, niv. 100 ≈ 41 000 XP). Chat mousse : +pets.moss.hp PV par niveau au-delà du 1er.
  Faon : +1 point de panoplie « faon » (pets.fawn.set_points) quel que soit le niveau, +pets.fawn.loot % de butin par
  niveau au-delà du 1er.
- Le COMPAGNON équipé marche à côté du joueur 1 (scripts/companion_follow.gd, posé par main._start_world) : visuel
  seulement (aucune collision, aucun groupe, pas de PV, pas attaquable), à droite un peu devant
  (pets.follow.side / ahead / speed), réapparaît à côté au-delà de pets.follow.teleport (voyage, donjon) ; nom + niveau
  au-dessus (Label3D). Modèles communs enclos / compagnon : Pets.make_model (tailles pets.moss/fawn.model_scale).
- NOM des animaux : clé « name » dans chaque animal de Settings.pets (sauvegardé avec « animaux », vide = nom de
  l'espèce, Pets.display_name, 16 caractères max) ; onglet ANIMAUX : champ (clavier) ou AU HASARD (manette, Pets.NAMES).
- ENCLOS (pen_menu.gd ; Settings.pen « enclos », pen_chest « coffre_enclos ») : pen.slots 3 places ; les animaux s'y
  promènent ; production en temps de jeu (Pets.pen_tick dans homestead._process) selon le tableau « pets » : chat
  mousse 1 feuille / 60 s, rare perle de mousse 0,1 % ; faon 1 velours / 120 s, rare bois de lune 0,5 % ; le niveau
  raccourcit le temps et augmente la chance rare ; le métier ajoute pen_bonus.
- Quête : nouvelle étape 8 « un compagnon de la forêt » (fabriquer un filet → l'équiper → capturer un chat mousse,
  Settings.captures « captures ») ; anciennes étapes 8-10 → 9-11 (quest.to_dict v=2, migration des anciennes sauvegardes).
  Étape 3 (potions) guide vers la table de création.
- Visuels procéduraux (table, clôture, filets) à remplacer ; icônes OpenArt : job_craft, net_basic, net_fine,
  moss_pearl, inv/tab_pets.

### Expérience des monstres (type × niveau × écart de niveau)
- Classeur, onglet Monstres, en haut : xp.<type>.base / xp.<type>.per_level (bramble 5 / 2,5 ; champi 10 / 5 ; wolf 12 / 4 ;
  boar 9 / 3 ; alpha 60 / 0 au niveau alpha.level) ; XP au même niveau = plancher(base + par niveau × (niv − 1)).
- Écart : 100 % jusqu'à xp.gap.free (2) niveaux d'écart, puis −xp.gap.below_step (8 %) par niveau si le monstre est plus
  faible, −xp.gap.above_step (10 %) s'il est plus fort, jamais sous xp.gap.min (5 %) ; au moins xp.min (1) XP.
- Code : Prog.kill_xp(kind, niveau du monstre) / Prog.xp_gap_mult / Prog.level() (progression.gd), appelés dans _die des
  créatures. Les anciennes colonnes « Expérience gagnée » des tableaux de niveaux sont devenues des formules (XP au même
  niveau, affichage seulement) ; tableau d'exemples calculé par le classeur ; alpha.xp supprimé.

### Variantes de monstres (3 ronceux, 3 champignards, 3 sangliers ; le loup reste unique)
- Classeur, onglet Monstres, section VARIANTES : <type>.vN.name / .color (teinte multipliée sur le modèle) / .weight
  (part des apparitions : 50 / 30 / 20 %), plus les réglages des attaques propres (bramble.v2.*, bramble.v3.*,
  champi.v2.*, champi.v3.*, boar.v2.*, boar.v3.*). Code commun : scripts/variants.gd (pick, vname, color, tint, loot).
- Même XP et mêmes ressources ; équipements répartis (butin « <monstre>.vN », AD.LOOT) : v1 anneau + amulette,
  v2 ceinture + bottes, v3 cape (ronceux et champignards ; les sangliers n'ont pas de panoplie, rien à répartir).
- Attaques : RONCEUX (griffe commune) v1 caillou + bond ; ÉPINEUX v2 volée de 3 épines + épines surgissantes ;
  ÉCARLATE v3 griffe souvent double + onde de ronces. CHAMPIGNARD v1 anneau + nuage + spore ; AZUR v2 gerbe de 3 spores
  + bond écrasant ; ROUILLE v3 anneau + pluie de spores (zone annoncée). SANGLIER-RACINE v1 charge + sillon de racines ;
  MOUSSU v2 piétinement (onde) + double charge ; CENDRÉ v3 triple sillon, pas de charge. Bestiaire : une ligne par variante.

### Quête secondaire « Un ronceux qui a du cœur »
- Données : classeur, onglet Quêtes, tableau des quêtes secondaires (ligne ronceux_coeur, nouvelle colonne « Donnée
  par » : sphère / ronceux — la sphère ne propose que les siennes) et section « lieux et dialogues » (clés rc.* :
  positions, rayon sans monstres 20 m, textes du dialogue, pages séparées par « | »).
- RONCEUX AU CŒUR (scripts/npc_ronceux.gd) à (-222, -212), ~307 m de la stèle (les Ronceux apparaissent au-delà de 280 m) :
  lieu « ronceux_pnj » de pois.gd (clairière de rc.npc_clear m : Pois.blocks empêche toute apparition et les arbres).
  Aucune collision, aucun groupe de créature, pas de PV ; « ! » / « ? » au-dessus. E / X : DISCUTER (main._npc_near,
  groupe npc_talk : reach / verb / interact).
- Dialogue : scripts/dialogue_ui.gd (panneau du HUD, hud.open_dialogue). VOLONTIERS accepte, UN RONCEUX RESTE UN RONCEUX
  ferme (on peut lui reparler). Avec un cœur de ronce : DONNER (confirmation) → CŒUR DE RONCEUX APAISÉ.
- GRAND RONCIER (lieu « roncier », pois._roncier) à (-467, -384), ~300 m du PNJ vers le nord-ouest : buissons de ronces,
  arches d'épines, 5 Ronceux autour, autel (scripts/roncier_altar.gd). POSER LE CŒUR APAISÉ : mûres visibles, cœur vert,
  quête validée (Prog.claim_side : MÛRE ×1 + 300 XP). Logique : scripts/ronceux_quest.gd (étapes dans
  Settings.side_quests["ronceux_coeur"].step).
- Nouveaux objets : bramble_heart_calm, blackberry (icônes assets/ui/quest/<id>.png, items.gd les ajoute d'office).
  La CAPE DE RONCES NOIRES demande RONCE ×12 + MÛRE ×1 (au lieu du cœur de ronce).

### Menu pause à onglets (aventure)
- scripts/pause_menu.gd, style de l'inventaire (titre et onglets peints : assets/ui/inv/title_pause.png, tab_quests,
  tab_options). QUÊTES : quête principale + quêtes secondaires en cours, ARCHIVES (terminées), fiche + SUIVRE /
  NE PLUS SUIVRE. OPTIONS : REPRENDRE, TEST, MENU PRINCIPAL. LB / RB : onglets.
- Suivi : Settings.quest_track (sauvegarde « suivi_quetes », remis à zéro dans les deux blocs « nouvelle partie » de
  menu.gd) ; journal : scripts/quest_log.gd ; panneau de droite (quest.gd) : quête principale (masquable) + quêtes
  secondaires suivies, avec distance et direction du prochain lieu, rafraîchi 2 fois / s.

### Équilibrage : rang VOYAGEUR, recettes, XP, récolte sans plafond, escalade du relief
- Offrande VOYAGEUR : FEUILLE DE CHAT MOUSSE ×10 + ÉCORCE LUNAIRE ×3 (plus de minerai de braise).
- Recettes d'équipements : un seul équipement par panoplie demande le cœur rare (AMULETTE D'ÉPINES : cœur de ronce ;
  AMULETTE DE SPORES : cœur de mycélium) ; les autres : ronces (ou spores) seules, ou + écorces lunaires / feuilles
  de chat mousse. Cape de ronces : RONCE ×12 + MÛRE ×1 (inchangée).
- XP du personnage : 40 / 80 / 120 / 250 pour les niveaux 1→5, 700 pour 5→6 (avant : 100 / 250 / 450 / 700 / 1000).
- Récolte : bonus de taux et de caresses sans plafond (jobs.harvest.bonus et pet_bonus = 12 %/niveau) ; le tableau
  job_pet n'a plus de « dernier niveau ».
- Relief (aventure) : on marche jusqu'à 55° (move.slope_max, floor_max_angle du joueur) ; au-delà, en avançant contre
  le terrain (StaticBody du groupe « terrain », world_stream), on l'escalade à move.climb_speed (3 m/s) pendant
  move.climb_time (1,2 s), rechargé au sol (player.gd : scramble_t / scrambling). Test : paroi de 70° → +2,8 m.

### Ressources communes par variante, quêtes des habitants
- Butin : une ressource COMMUNE par variante (AD.LOOT["<monstre>.vN"]), la ressource RARE reste une par famille
  (AD.LOOT["<monstre>"]). Ronceux : RONCE / RONCE ÉPINEUSE / RONCE ÉCARLATE + CŒUR DE RONCE ; champignards :
  SPORES / SPORES AZUR / SPORES ROUILLE + CŒUR DE MYCÉLIUM ; sangliers : RACINE NOUEUSE / MOUSSUE / CENDRÉE +
  DÉFENSE ANCESTRALE ; loup inchangé. 6 icônes nouvelles = re-teintes des icônes de base (tools/tint_variant_icons.py).
  Recettes mises à jour (ceintures/bottes/capes, CHARGEUR 2, passage PROTECTEUR) ; le bestiaire liste « ×N · <variante> seulement ».
- Quêtes des habitants : 11 quêtes (classeur, onglet Quêtes des habitants, table npc_quests ; source Python
  tools/npc_quests_defs.py) → AD.NPC_QUESTS. Types : kill (famille, variante facultative), collect (objet à donner,
  avec confirmation), explore (lieu à EXAMINER : colonne de lumière, main._update_quest_spots), zone2 (FAILLE DE BRAISE).
  PNJ : scripts/npc_quest.gd (modèle voyageur/ronceux/champignard, « ! » / « ? » au-dessus de la tête), posés comme
  lieux par pois.gd (feu de camp). Logique : scripts/npc_quests.gd ; dialogue générique dans dialogue_ui.gd ; carte :
  pastilles « ! » (or ; grise si rang insuffisant) et « ? », cercles pulsants pour les lieux à examiner.
  Rang requis par quête (INCONNU → GARDIEN DES SPHÈRES). Réglages : nq.talk_r, nq.clear_r, nq.spot_r.

### Zone 2 : les TERRES DE BRAISE (volcanique)
- Accès : quête d'habitant « L'APPEL DE LA BRAISE » (LA GARDIENNE, près de la stèle ; rang GARDIEN DES SPHÈRES = rang 5).
  Elle fait apparaître la FAILLE DE BRAISE (lieu au nord-est de la forêt, (1250, -1000)) ; la franchir (confirmation)
  téléporte en zone 2 et termine la quête (npc_quests.arrived_zone2) → Settings.zone2_unlocked (sauvegarde
  « progression/zone2_debloquee »). Ensuite : bouton ✦ VOYAGER du menu de la sphère (caché tant que ce n'est pas débloqué),
  dans les deux sens. Dans la zone 2 : « SPHÈRE DE LA BRAISE », pas de défense (mini-jeu de la forêt).
- Monde : région à part loin à l'est (world_stream.gd : Z2_X0..Z2_X1 = 7040..8576, Z2_Z0..Z2_Z1 = −768..768 ; sphère
  Z2_ORB (7808, 450), volcan Z2_VOLCANO (7808, −330)). Relief propre (_z2_height : basalte bosselé, volcan à cratère
  + lac de lave, coulées de lave interrompues par des passages de roche, murailles sur les bords). Le plan d'eau devient
  une nappe de lave (Volcanic.lava_material) ; lave = z2.lava_dps PV/s. Décor : rochers et arbres calcinés Meshy du
  mini-jeu (assets/nature/volcanic), sol cendre du biome volcan (shader : uniform z2_x0), braises / cendres et brouillard
  rougeoyant (main._world_biome), musique « volcano ». 2e sphère : main.orb_z2 ; main.orb suit la zone du joueur 1
  (réapparition à la sphère de la zone). main.travel_zone(z, p, via_quest), main.in_zone2(pos).
- Carte : assets/ui/world_map_z2.png générée d'après le terrain (tools/make_z2_map.py ; hauteurs dumpées par Godot) ;
  world_map_ui.MapView.region() choisit la forêt ou la zone 2 selon la position du joueur.
- Monstres (scripts/creature_z2.gd, sous-classe de creature_beast.gd : coup au contact + ruée annoncée) — modèles
  GRATUITS CC0 du dépôt oosawak/cc0-monsters (assets/creatures/z2), animés par squelette, teintés + lueur :
  SLIME DE LAVE (slime.glb) / SLIME D'OBSIDIENNE ; LIMULE DE BRAISE (limule.glb, « Swamp Limule ») / LIMULE DE CENDRE ;
  RONCEUX CALCINÉ (forest_monster.glb) / RONCEUX ARDENT ; DRAGONNET DE MAGMA (dragon.glb, « Cethiel's Dragon ») /
  DRAGONNET D'OBSIDIENNE. Ressources communes par variante, rare par famille : PIERRE PONCE / ÉCLAT D'OBSIDIENNE +
  CŒUR DE CRATÈRE ; CHARBON / CENDRE TIÈDE + DIAMANT BRUT ; RONCE CALCINÉE / ÉPINE ARDENTE + CŒUR DE BRAISE ;
  ÉCAILLE DE MAGMA / PLAQUE DE BASALTE + CROC DE LAVE. Classeur, onglet Monstres : sections ZONE 2 (stats, variantes,
  niveaux 1-40) et « ZONE 2 : apparitions et dangers » (z2.lv_min 20 → z2.lv_max 40 selon la distance à la sphère,
  parts des familles, lave). Bestiaire : 4 fiches (portraits rendus, assets/ui/bestiary/<kind>.png), visibles une fois
  la zone 2 débloquée. Le rat (« Evil Giant Rat ») a été écarté : import cassé (poils éparpillés).
- Menu TEST : « RANG (± n rangs) » et « ZONE 2 (ajouter : débloquer) ».
- SPHÈRE DE LA BRAISE = sphère du FUSIL D'ASSAUT : le bouton AMÉLIORATIONS y devient « FUSIL D'ASSAUT »
  (world_orb_menu.rifle_view ; le pistolet 3D de gauche est remplacé par le fusil, PistolView(size, path, worn)).
  Tant qu'il n'existe pas : CRÉATION (AD.RIFLE_CRAFT, classeur onglet Armes, table « Création du fusil d'assaut » :
  CŒUR DE BRAISE ×1, ÉCAILLE DE MAGMA ×10, RONCE CALCINÉE ×15, CHARBON ×10) avec confirmation → Settings.rifle_owned
  (sauvegarde « progression/fusil_assaut ») et équipé en ARME 1 (Settings.weapon1 = "rifle", sauvegarde
  « progression/arme1 »). Ensuite : 4 fiches d'AMÉLIORATIONS (table « Améliorations du fusil d'assaut », ids r_mag,
  r_handling, r_power, r_rate ; 2 niveaux chacune, rang GARDIEN DES SPHÈRES, ressources volcaniques), mêmes règles et
  fonctions Prog.upgrade_* que le pistolet (les lignes vont dans AD.WEAPON_UPGRADES). Stats de base : onglet Armes,
  weapon.rifle.* (16 dégâts, 0,12 s, 30 balles, 2 s). CADENCE : intervalle réduit de x %.
- ARME 1 (PERSONNAGE) : PISTOLET USÉ ou FUSIL D'ASSAUT (une fois forgé). player.explore_gun() / refresh_explore_gun()
  (appelé au passage en exploration, au chargement, à la forge et au changement d'ARME 1). En aventure, seule l'ARME 1
  choisie est en main (+ filet en ARME 2) ; gun_mag / gun_interval / gun_damage / rechargement ont une branche fusil.
- Portrait des PNJ voyageurs : assets/ui/npc_traveler.png (rendu du modèle traveler, capuche).

## Donjons sanglier / champignon, antre du loup, panoplies neutres, critiques

- Domaine de la ronce : 8 s entre deux Ronceux dans les salles (dungeon.spawn_delay), renforts du maître toutes les
  15 s (alpha.add_every), 3 renforts en vie au plus (alpha.adds_max).
- dungeon.gd = contrôleur MULTI-DONJONS (un actif à la fois, `did`) : DEFS (préfixe du classeur, clé, quête, monstre),
  THEMES (lumières, brouillard, ambiante, décor) et V(k) (réglage du donjon actif ; ronce : maître/renforts en alpha.*).
  Même plan (PLAN, 5 salles + maître) pour ronce / bauge / champignonnière ; PLAN_LAIR (entrée + une grande salle à une
  porte) pour l'antre. Classeur, onglet Donjon : sections dg_boar.*, dg_champi.*, dg_wolf.* (entrée, clés, monstres par
  salle, niveaux, délais, taille de groupe, maître : nom / niveau / taille / PV, renforts) + wq.* (quête du loup).
  * LA BAUGE DU GRAND SANGLIER (494, 883) : sangliers niv. 8 → 13, 6 par salle, 8 s ; GRAND SANGLIER niv. 15
    (alpha 7 + 8), ×2,3 taille, ×4 PV, renforts sangliers (max 3, toutes les 15 s). CLÉ DE LA BAUGE (key_boar :
    RACINE NOUEUSE ×4 + DÉFENSE ANCESTRALE ×1, bricoleur 12). Quête de la sphère « INFILTRER LA BAUGE ».
  * LA CHAMPIGNONNIÈRE PROFONDE (615, -797) : champignards niv. 16 → 26, 10 par salle, apparus par GROUPES de 3 à 5
    (dg_champi.group_min/max, alertés ensemble) toutes les 10 s ; CHAMPIGNARD ANCESTRAL niv. 30 SEUL, ×2,2 taille
    (≈ 6 m), ×4 PV. CLÉ MYCÉLIENNE (key_champi : SPORES DE CHAMPIGNARD ×6 + CŒUR DE MYCÉLIUM ×1, bricoleur 20).
    Quête « INFILTRER LA CHAMPIGNONNIÈRE ».
  * Progression : ronce = Settings.dungeon_run (« progression/donjon_course ») ; autres =
    Settings.dungeon_runs[id] (nouvelle clé « progression/donjons_courses », remise à zéro dans les 2 blocs de menu.gd).
  * Entrées : lieux « dg_gate » de pois.gd (arche + voile aux couleurs du donjon, GATE_COLORS). Ambiances : bauge
    ambre + flaques de boue + racines ; champignonnière violet/cyan + champignons lumineux et filaments ; antre bleu
    froid + os. KayKit n'a que des bannières rouges : elles ne restent que dans la ronce.
  * creature_beast.gd / creature_champignard.gd : boss_scale, boss_hp, boss_name, invulnerable (tirs « AUCUN EFFET »,
    immune_hits), signal slain.
- Quête des habitants « SAUVER LES VILLAGEOIS » (type « sauvetage » = wolf, npc_quests.gd wolf_*), BERTILLE LA
  VILLAGEOISE au hameau des collines (-676, 1215), rang AMI DE LA FORÊT. Étapes (side_quests.nq_loup.step) :
  1 aller à L'ANTRE DU GRAND MÉCHANT LOUP (-1093, 1118) : GRAND MÉCHANT LOUP niv. 25 (×1,6, ×6 PV) INVULNÉRABLE ; après
  wq.immune_hits tirs ou wq.enrage_time s il ENRAGE (grandit, lumière rouge) et bondit : player.scripted_kill(),
  main.scripted_death → ni potion de résurrection ni perte de réputation ; 2 revenir voir Bertille ; 3 trois
  fragments (repères lumineux, wq.part1..3 : LE VIEUX PUITS, LA SOUCHE CREUSE, LE CAIRN DU CHASSEUR) → items
  silver_recipe_1/2/3, réunis en RECETTE DES BALLES EN ARGENT ; 4 la rapporter : Settings.unlocks.silver_bullet (recette
  à la sphère) ; avec 30 balles en argent, l'antre rouvre : loup vulnérable, renforts loups (max 3) ; vaincu → state done
  → récompense chez Bertille. Icônes OpenArt : key_champi, silver_recipe_1..3, silver_recipe (assets/ui/quest).
- BALLES EN ARGENT : plus d'amélioration « ammo » du pistolet (ligne et fiche retirées). Recette = MINERAI DE BRAISE ×2
  + FLEUR D'AURORE ×1 → 10, débloquée par la quête ; utilisables dès qu'on en possède (Maëlle en donne aussi). +15
  dégâts (bois +10), ×2,5 contre les loups (kind « wolf » : loups-garous et Grand méchant loup).
- PANOPLIES NEUTRES (même système que les autres : niveaux, objectifs, bonus de panoplie) : VOYAGEUR (FORCE + VITALITÉ,
  objectif « kill » = tous monstres), ERMITE (CHANCE + PV, récolte), CHASSEUR (COUP CRITIQUE % + DÉGÂTS CRITIQUES %).
  15 objets eq_voy_* / eq_erm_* / eq_cha_*, icônes OpenArt (assets/ui/equip). Stats st_fire / st_earth / st_air /
  st_water = points d'élément (Prog.equip_tiers, ajoutés à stat_bonus).
- CRITIQUES : l'AIR (PRÉCISION) ne donne plus de chance de critique mais +2 % de DÉGÂTS CRITIQUES par point.
  Prog.crit_chance() = stats.crit_base + objets « crit » ; Prog.crit_mult() = stats.crit_mult + PRÉCISION + « crit_dmg ».
  Page PERSONNAGE : lignes COUP CRITIQUE et DÉGÂTS CRITIQUES détaillées.

## Menu QUÊTES de la sphère, vérification du butin
- Les cartes des quêtes de la sphère ne sont plus dans le corps du menu principal (elles poussaient OFFRANDE /
  CRÉATION / LANCER hors de l'écran) : bouton « QUÊTES ▸ (n à valider) » → interface QUÊTES (world_orb_menu.quest_view,
  comme DÉFIS) : quête principale en haut, cartes en grille de 2 colonnes défilante (à valider, à prendre, en cours,
  terminées), message, RETOUR. Le corps du menu principal résume : quête principale + « n en cours, n à valider ».
  Guidage de l'étape 9 (quest.gd) : « Ouvre le menu QUÊTES ».
- Butin du Ronceux vérifié (3 000 Ronceux simulés, CHANCE 0) : RONCE 27,6 % des Ronceux de base (25 % attendu),
  RONCE ÉPINEUSE / ÉCARLATE ~25 % de leurs variantes, CŒUR DE RONCE 4,7 % de tous (5 %), équipements ~1 %. La RONCE
  « classique » ne tombe que du Ronceux de base (~52 % des Ronceux) : ~13 % des Ronceux tués, contre 5 % de cœurs.

## Confirmation de défense, équipements multiples et recyclage, création lisible, potions, quêtes, Ronceux capturables
- LANCER LA DÉFENSE (sphère) : boîte de confirmation (hud.confirm) avant de lancer le mini-jeu.
- ÉQUIPEMENTS EN PLUSIEURS EXEMPLAIRES (plus de limite à un : fabrication et butin) ; chaque exemplaire a son niveau.
  Settings.equip_prog[id] = exemplaire actif (porté), Settings.equip_spares[id] = les autres [{lv, n}] (nouvelle clé
  « progression/equipement_exemplaires », remise à zéro dans les deux blocs de menu.gd). Nombre = quantité en inventaire.
  Equip.copies / select_copy / recycle_pct / recycle_gain / recycle. Fiche (PERSONNAGE) : bouton « EXEMPLAIRE n/N ▸ »
  (si plusieurs), « PORTER CELUI-CI », SUPPRIMER (confirmation) → rend equip.recycle_lv1 (70 %) à equip.recycle_max
  (150 %) du coût de la recette selon le niveau de l'exemplaire (70/90/110/130/150, arrondi en dessous).
- Recettes de la Ronce noire moins chères (RONCE 8→6, ÉPINEUSE 14→10 et 10→8, ÉCARLATE 12→9).
- cost_tiles.gd : coûts en cases (icône, GROS « ×N », « possédé / requis » vert ou rouge) partout : table de création,
  sphère (CRÉATION, fusil, améliorations, passage de rang).
- TABLE DE CRÉATION refaite : grille de cases (icône, nom, « NIV. n » si verrouillée, ✓ si fabricable, couleur de
  panoplie), filtres BRICOLEUR (TOUT, FABRICABLE, ÉQUIPEMENTS, FILETS, CLÉS ET AUTRES) / HERBORISTE (TOUT, FABRICABLE),
  détail : icône + nom, ingrédients en grosses cases.
- POTIONS fabricables (herboriste) : POTION DE SPHÈRE niv. 5 (6 feuilles + 2 écorces), POTION DE RÉINITIALISATION I
  niv. 10 (1 cœur de ronce + 8 feuilles).
- PANOPLIES NEUTRES nettement renforcées (×3 à ×5 ; bonus de panoplie VOYAGEUR/ERMITE 2 paliers par point, CHASSEUR
  0,8 % crit + 3 % dégâts crit par point). Règle notée au classeur : plus le niveau requis est haut, plus c'est fort.
- 6 QUÊTES D'HABITANTS en plus (tools/npc_quests_defs.py) : LE POTAGER RAVAGÉ (Germain, sangliers ×6), DU VELOURS POUR
  LA TISSERANDE (Agathe, velours ×3), L'ÉCLAIREUR DISPARU (capitaine Roland, explorer le moulin), LE MIEL D'AURORE
  (Barnabé, fleurs d'aurore ×4), LES ÉPINEUX DE LA BERGÈRE (Solène, Ronceux épineux ×6), LA CARTE DU CARTOGRAPHE
  (Émile, explorer le lac de l'ouest). Positions vérifiées hors de l'eau.
- RONCEUX CAPTURABLES au filet (toutes variantes sauf l'alpha/boss ; groupe « capturable », species « bramble ») :
  chances nets.net_basic.bramble 15 % / nets.net_fine.bramble 30 %, × (1 − nets.level_pen × (niveau − 1)), plancher
  nets.level_min. Capturé = simple RONCEUX (pets.gd, modèle bramble.glb réduit). Enclos (90 s) : une ronce par
  production, RONCE 50 % / ÉPINEUSE 30 % / ÉCARLATE 20 % (pets.bramble.thorn1..3), rare CŒUR DE RONCE. Compagnon :
  +1 dommage fixe et +1 renvoi tous les pets.bramble.lv_step (5) niveaux (Pets.equip_stat, ajouté à Equip.stat).

## Lapin-luciole et hibou-boule (animaux gentils de la zone 1) + panoplie du crépuscule
- Modèles Meshy (assets/creatures/bunny.glb, owl.glb) : centrés sur leur milieu, ~1,9 m ; Pets.fit_model les pose au
  sol, à la hauteur <espèce>.height, tournés vers -Z. Il reste 9 crédits Meshy (≈ aucun modèle de plus possible).
- NB : la planche « Créatures retenues · gentilles » validée avec l'utilisateur proposait d'autres animaux (chat mousse
  givré, escargot-champignon, grenouille-nénuphar, loutre-feuille ; ressources déjà dans tools/loot_defs.py). Ces deux-là
  ont été faits par erreur ; l'utilisateur les a gardés. À l'avenir : vérifier la planche validée avant de dépenser.
- creature_critter.gd (générique, props {"species": "bunny" / "owl"}) : sautille (lapin) ou se dandine (hibou) comme le
  chat mousse ; groupes creature_pet + capturable. Caresse (une fois) : <espèce>.pet_qty de la ressource commune
  (DUVET DE LUCIOLE / PLUME CRÉPUSCULE) + chance <espèce>.pet_rare de la rare (LUEUR DE LUCIOLE / PLUME D'ÉTOILE), bonus
  du métier (tranches JOB_PET : lapin dès RÉCOLTE 5, hibou dès 15). Tué : butin AD.LOOT[espèce] et perte de réputation
  comme un chat mousse (Prog.moss_killed).
- Apparition (world_stream.gd, après le faon) : <espèce>.chance par morceau, au-delà de <espèce>.min_dist de la stèle,
  sous l'altitude moss.alt_max ; lapins 1 à 2, hibou seul.
- Filets : chanvre 40 % / lunaire 80 % (lapin), 20 % / 50 % (hibou). Enclos (AD.PETS) : 75 s et 100 s.
  Compagnon : lapin +pets.bunny.res × (niv − 1) % de résistance (avant le plafond), hibou +pets.owl.crit_dmg × (niv − 1) %
  de dégâts critiques (Pets.equip_stat).
- PANOPLIE DU CRÉPUSCULE (« crepu », bricoleur dès 5, objectif récoltes) : bonus 2,5 % dégâts critiques + 6 PV par point ;
  PENDENTIF DE LUCIOLE, ANNEAU DE PLUMES, CEINTURE DE DUVET, CHAUSSONS DE PLUMES, CAPE DU CRÉPUSCULE (icônes OpenArt).
- Bestiaire (codex_page), provenances (resource_sources), compagnon / enclos (bonds), couleur de panoplie lilas.

## Table de création : niveau du métier, niveau des recettes, XP gagnée
- Sous les filtres : « BRICOLEUR · NIVEAU n / max » + barre d'expérience vers le niveau suivant (« x / y XP ») ;
  rafraîchie à chaque fabrication et changement d'onglet (craft_table.gd _refresh_job).
- Chaque case affiche à gauche le niveau de métier requis : vert = atteint, orange = 3 niveaux ou moins, rouge = plus loin.
  La quantité (×N) passe en bas à droite de l'icône.
- À droite de FABRIQUER : « +N XP » (XP de la recette × quantité choisie).

## Bords de la zone 1 : 3 familles de haut niveau, 4 zones, 3 panoplies, 4 quêtes de PNJ, 2 donjons
- Modèles GRATUITS CC0 : pack « Cute Animated Monsters » de Quaternius (assets/creatures/edge/, FBX + texture, LICENSE.txt).
  Style « mignon » : à valider (pas très effrayant pour du très haut niveau).
- creature_edge.gd (hérite de creature_beast.gd : coup + ruée comme le loup) : ARBRE ANCIEN « sylvan » (Tree ; variante
  ARBRE CENDRÉ teintée), DIABLOTIN « imp » (GreenDemon vert / Demon écarlate : un modèle par variante), SPECTRE DES BRUMES
  « wraith » (Ghost, flotte, lueur / CRÂNE ERRANT : Skull). Le modèle est ramené à 1 m (fit) puis × taille du niveau ;
  texture posée à la main (dress) ; animations « MonsterArmature|Idle / Walk / Bite_Front / Death ».
- Classeur, onglet Monstres : sections « BORDS DE LA ZONE 1 » (13 réglages, 2 variantes) + tables de niveaux 1 à 60
  (<id>_levels ; ajoutées à la liste beast_levels de xlsx_to_adventure.py) ; XP xp.sylvan/imp/wraith.*.
  Ressources (tools/loot_defs.py) : ÉCORCE ANCIENNE / BRANCHE CENDRÉE + rare GRAINE DU PREMIER ARBRE ; CORNE VERTE /
  CORNE ÉCARLATE + rare CŒUR DE DIABLOTIN ; VOILE SPECTRAL / ÉCLAT D'OS + rare LARME DE BRUME (icônes OpenArt).
- Zones (onglet Zones) : edge_north LISIÈRE DES ANCIENS (arbres 30-45), edge_east CRÊTES DU SOUFRE (diablotins 32-47),
  edge_south VAL DES BRUMES (spectres 35-50), edge_se CONFINS MAUDITS (les trois, 45-60 ; en L). Contours tracés à ~120 m
  des lieux des quêtes de bas niveau (Tour de l'est, mine, ruines du nord, cercle du sud, camp du sud-est). Moins de Ronceux
  (bramble.reduced_zone). world_stream._spawn_zone_monsters → EdgeScript.
- Panoplies (bricoleur = niveau requis) : ARBRE ANCIEN « sylve » (niv. 30-34 : vie, résistance fixe, vitalité ; bonus
  20 PV + 0,5 résistance fixe / point), DIABLOTIN « diable » (35-39 : dommages fixes, critique, force ; 1,5 dommage + 0,8 %
  crit), BRUMES « brume » (40-44 : dégâts critiques, résistance %, précision ; 5 % + 0,6 %). Objectifs kill_sylvan /
  kill_imp / kill_wraith. Chaque objet tombe aussi à 0,5 % sur sa variante (2 variantes : la cape tombe de la 2e).
- Quêtes de PNJ (rang PROTECTEUR, GARDIEN pour la dernière) : nq_sylvain (8 arbres), nq_alchimiste (10 cornes écarlates),
  nq_fossoyeur (10 spectres), nq_confins (explorer LA PIERRE DES CONFINS, au fond de la zone mixte).
- 2 donjons (dungeon.gd DEFS / THEMES, pois.gd dg_gate + GATE_COLORS, réglages dg_sylvan.* / dg_imp.*) : LE CŒUR DE LA
  SOUCHE (arbres 40→48, maître LE PREMIER ARBRE niv. 52) et LA FOURNAISE DES DIABLOTINS (diablotins 44→52 par 1-2,
  ARCHIDIABLOTIN niv. 56). Clés CLÉ DE LA SOUCHE (bricoleur 38) / CLÉ DU SOUFRE (42) ; quêtes de la sphère
  infiltrer_souche / infiltrer_fournaise. Pas de donjon pour le spectre (demande de l'utilisateur).

## Menu TEST avec filtres + passages de rang graduels
- Menu pause > TEST (scripts/test_panel.gd) : les 154 objets du catalogue (vérifié : aucun manquant) + EXPÉRIENCE, RÉPUTATION, RANG, ZONE 2, niveaux des 4 MÉTIERS (± n niveaux) et ANIMAUX (capturer / relâcher par espèce).
  Filtres : TOUT, PROGRESSION, RÉCOLTE, BUTIN, ÉQUIPEMENTS, POTIONS, MUNITIONS & FILETS, QUÊTE & CLÉS, POSSÉDÉS ; tri par catégorie puis nom ; quantité possédée sur chaque bouton ; bouton « +10 de chaque objet du filtre ». 3 colonnes (noms entiers).
- Offrandes de passage de rang (classeur, onglet Réputation) rendues graduelles : AMI DE LA FORÊT = feuille 20 + écorce 10 + ronce épineuse 5 ; PROTECTEUR = ronce épineuse 15 + spores azur 15 + minerai de braise 5 (récolte niv. 10) ; GARDIEN inchangé. L'ancien PROTECTEUR demandait du quartz (récolte niv. 60).
- Plafonds de niveau provisoires : AMI 15, PROTECTEUR 20, GARDIEN 21 (avant : bloqué à 10 après VOYAGEUR, car les rangs suivants ne donnaient rien).

## Rangs 1→6, paliers du pistolet, « Rallumer la flamme », piles d'équipements
- Plafond de niveau : 10 au rang 1 (VOYAGEUR), puis +5 par rang : 15, 20, 25, 30, 35 (table d'expérience étendue jusqu'au niveau 35). Nouveau rang 6 : LÉGENDE DES SPHÈRES (6000 réputation ; rep.rank_cap = 7). Offrandes HÉROS et LÉGENDE ajoutées (provisoires).
- Pistolet : 4 paliers (CHARGEUR, MANIABILITÉ, PUISSANCE MAGIQUE niveaux 1 à 4) débloqués aux rangs 1, 2, 4 et 5 (colonne palier de l'onglet Réputation).
- Rang 6 : chaîne de 4 quêtes d'habitants « RALLUMER LA FLAMME » (nq_flamme1 Balthazar l'armurier près de la stèle → nq_flamme2 Irmine la charbonnière → nq_flamme3 Frère Ansgar → nq_flamme4 la Veilleuse des brumes), avec PRÉREQUIS (nouvelle colonne du tableau npc_quests : quêtes à valider avant ; ex. les 5 donjons, Rogatien, Anselin, l'éclaireuse).
  Puis amélioration FLAMME RANIMÉE à la sphère (+15 dégâts, larmes de brume + cœurs de diablotin + un chat mousse capturé niv. 20+, flame.pet_lv, retiré de la collection) : le pistolet retrouve le cristal bleuté de la défense de sphère (Settings.pistol_flame, sauvegarde progression/pistolet_ranime ; worn.gd restore).
- Équipements : les exemplaires s'empilent seulement s'ils sont au même stade (niveau + avancée du défi) ; l'exemplaire porté a sa pile ; une case par pile (personnage et inventaire), bouton PILE n/N.
- Recettes : colonne « Équipement fourni (×1) » ; ermite ← faon, chasseur ← voyageur, sylve ← ronce, diable ← chasseur, brume ← myc (pièce du même emplacement). Consommé : l'exemplaire le moins avancé ; un équipement porté ne compte pas comme ingrédient.
- Menu TEST : interrupteur PISTOLET RANIMÉ.

## SUIVI + (chemin doré vers une quête) et carte enrichie
- Menu pause, onglet QUÊTES : bouton « ✦ SUIVI + (chemin) » sur une quête secondaire / d'habitant en cours ou à valider (une seule à la fois, Settings.quest_guide, sauvegarde progression/guidage_quete). La quête est aussi suivie à l'écran.
- scripts/guide.gd (hérite de waypoint.gd, couleur dorée) : chemin lumineux + colonne dorée vers l'objectif EN COURS, qui suit l'avancée :
  donjons → entrée puis la sphère pour valider ; habitant « tuer » / « apporter » → zone du monstre (rien si on y est déjà) ; explorer / faille → le lieu ; objectif rempli → l'habitant ; sauvetage → antre / fragments ; Ronceux au cœur → Ronceux puis autel.
  Le suivi + s'arrête seul quand la quête est rendue ou abandonnée. Épingle dorée sur la mini-carte (bord si hors champ) et sur la grande carte (« SUIVI + : lieu »).
- Grande carte (forêt) : contours de toutes les zones avec leur nom (la zone où l'on est plus marquée) ; logo d'arche aux couleurs du portail + nom à l'entrée de chaque donjon (ronce, bauge, champignons, loup, souche, fournaise), affichés même avant découverte.

## Grande carte : icônes peintes, filtres, noms de zones en filigrane, cadres réutilisables
- Icônes OpenArt (assets/ui/map, 128 px) : sphere, dungeon (arche + portail), lair (antre du loup), place (lieu découvert), unknown (lieu inconnu), quest « ! », turnin « ? », npc (habitant ; grisé = rang / quêtes manquantes), objective (objectif de quête, pulse), pin (SUIVI +). scripts/map_icons.gd : MI.tex(type), MI.FILTERS, MI.zone_font().
- Filtres (colonne « AFFICHER » à droite de la carte) : sphère, donjons, quêtes à prendre / rendre, objectifs, habitants, lieux découverts, lieux inconnus, noms des zones. Clic, ou à la manette croix ◀ ▶ (▼) puis Y. Settings.map_filters (type -> faux si masqué), sauvegarde progression/carte_filtres.
- Noms des lieux / habitants : au survol (souris ou curseur manette) dans un bandeau, pour garder la carte lisible ; sphère toujours nommée, donjons nommés dès le zoom ×2.
- Zones sur la carte : titre PEINT de chaque zone (assets/ui/zones/<id>.png, le même qu'en y entrant ; 4 nouveaux pour les bords : edge_north/east/south/se) en transparence au centre, couché le long des zones étroites ; il rétrécit au zoom (largeur ÷ √zoom). Bordure stylisée (ruban sombre + trait à la couleur de la zone MI.ZONE_COLORS + filet clair, losanges dorés aux angles) qui s'illumine sous le pointeur (souris / curseur manette), intérieur éclairé ; plus marquée pour la zone où l'on est.
- Fiche de zone (sous les filtres) : zone survolée, sinon la zone actuelle : titre peint, niveau recommandé (min–max des monstres : Ronceux selon la distance à la stèle + lignes AD.ZONE_SPAWNS ; vert / orange / rouge selon ton niveau), monstres, donjon. MI.zone_info(id).
- Cadres peints (assets/ui/map/frame_wood.png bois et lianes, frame_gold.png or runique), 9 tranches : UI.add_frame(control, "wood"|"gold", épaisseur, teinte) pose le cadre par-dessus n'importe quel Control (il suit sa taille). Carte : bois ; colonne des filtres : or ×0,5.

## Menu pause : onglet COMMANDES
- Onglets QUÊTES / COMMANDES / OPTIONS (tab_controls.png = plaque de tab_options + emblème manette OpenArt + texte Lilita).
- Tableau ACTION | MANETTE | CLAVIER / SOURIS (icônes ctl_pad / ctl_kbm), sections EXPLORATION, MENUS, CARTE, DÉFENSE DE LA SPHÈRE ; pastilles A B X Y colorées, touches en « keycaps ». Liste : pause_menu.gd CONTROLS (à tenir à jour si input_setup.gd change).

## Vraie mini-carte + ressources propres à une zone
- Monde ouvert : le radar du HUD (en haut à droite) est remplacé par une vraie mini-carte (scripts/minimap_world.gd, hérite de world_map_ui.gd MapView) : morceau de la carte peinte (ou de la carte de la zone 2) centré sur le joueur, nord en haut, ~500 m de côté (SPAN), sous le cadre en bois de la grande carte (UI.add_frame ×0,42).
  Mêmes informations et mêmes filtres (Settings.map_filters) que la grande carte : sphère, donjons, « ! » / « ? », habitants, objectifs, lieux connus / inconnus, repère, épingle SUIVI +, ennemis des vagues, autres joueurs. Bordures des zones (la zone actuelle ressort), PAS de titres. Sphère, objectif principal, repère et SUIVI + restent épinglés au bord quand ils sont hors du cadre.
  Le radar tournant (hud.gd Minimap) reste pour la défense de sphère hors monde ouvert.
- 3 nouvelles récoltes, chacune dans UNE seule zone (colonne « Zone » du tableau des récoltes) :
  terrier à truffes → TRUFFE NOIRE (souille des sangliers, boar_wallow ; récolte niv. 5),
  touffe d'herbe de lune → HERBE DE LUNE (antre du loup, wolf_den ; niv. 10),
  souche tordue → BOIS NOUEUX (bois tordu, twisted_wood ; niv. 20). S'ajoutent au cercle de champignons (zone aux champignons).
  Modèles construits en code (harvest_node.gd), icônes OpenArt assets/ui/res/<id>.png, icônes d'élément node_<id>.png (rendu Godot du modèle).
- Utilisation : CEINTURE DE ROUTE (voyageur) demande 4 truffes noires au lieu de 6 écorces lunaires ; BOTTES DE TRAQUE (chasseur) 5 herbes de lune au lieu de 10 feuilles ; ANNEAU DE RACINES (arbre ancien) 8 bois noueux au lieu de 10 racines noueuses.
- Rééquilibrage : GRANDE POTION DE SOIN (30 PV) = 4 feuilles de chat mousse + 2 fleurs d'aurore (avant 15 feuilles + 3 écorces lunaires).
  Lapin-luciole et hibou-boule donnent moins que le chat mousse : caresse = 50 % de chance d'un duvet / 40 % d'une plume (bunny.pet_qty 0,5 / owl.pet_qty 0,4 ; moins de 1 = chance) ; enclos : production toutes les 150 s / 200 s (avant 75 / 100 ; chat mousse 60 s).

## Ambiances visuelles par zone (monde ouvert, zone 1)
- scripts/zone_mood.gd : poids d'ambiance par zone selon la distance signée à la bordure (0 à mood.fade_out = 120 m avant d'entrer, 1 à mood.depth_in = 160 m dans la zone) ; main.gd _world_biome mélange l'environnement (brouillard, lumière ambiante, soleil, exposition, saturation, couleurs du ciel) vers chaque ambiance, lissé ; la zone 2 passe par-dessus.
  - COMBE DES LOUPS (wolf_den) : la nuit tombe en approchant et en s'enfonçant (ciel nuit, beaucoup plus d'étoiles, lune — uniforme « night » du shader du ciel —, lumière froide) ; forêt très dense de sapins sombres, sans érables (~3 fois plus d'arbres, mood.wolf_den.trees = 2).
  - BOIS TORTUEUX (twisted_wood) : brume verdâtre ×3,5, soleil voilé, feux follets verts autour du joueur, jusqu'à 6 arbres morts tordus et sombres par morceau (mood.twisted_wood.*).
  - ZONE AUX CHAMPIGNONS : lumière violette / turquoise, spores lumineuses qui flottent ; presque plus d'arbres : 92 % retirés au cœur (moins sur les bords, poids calculé arbre par arbre), dont 35 % remplacés par des champignons géants lumineux violets ou turquoise (3 à 11 m, MultiMesh par pièce, collision du pied, lueur sous les deux plus grands de chaque morceau ; mood.mushroom_zone.replace / giant_share).
- Réglages : classeur, onglet Zones, « Ambiances visuelles des zones ».

## Monstres passifs / agressifs, caresse annulable, capture de tous les monstres, refonte de l'enclos
- Apparitions (onglet Zones, « Qui apparaît où ») : la colonne accepte plus de 100 % (180 % = 1 groupe sûr + 80 % d'un 2e, world_stream.gd `_spawn_zone_group`). Champignards ×3 (0,6 → 1,8), autres monstres de zone ×1,5 ; Ronceux 0,85 → 0,6 (bramble.spawn_chance).
- scripts/aggro.gd : aggro.<type> = 2 toujours agressif (loup-garou ; les Ronceux le sont toujours, hors de ce système), 1 selon le niveau, 0 passif forcé (arbre ancien). « Selon le niveau » : groupe de niveau ≤ niveau du joueur − aggro.gap (5) passif (champignards enterrés). Provoqué (tout le groupe, `group["provoked"]`) si on lui tire dessus, si un filet le rate, ou si on tire en étant à moins de aggro.provoke_r (8 m) — position du joueur (player.gd `_update_weapons`, toutes les 0,4 s au plus). Fin de poursuite : de nouveau passif. Monstres de donjon et boss (`no_passive`) toujours agressifs. Branché dans creature_beast.gd (+ bords et zone 2) et creature_champignard.gd.
- Caresse : 1 s (player.pet_time) ; TIR pendant la caresse l'annule sans tirer (main.gd, `player.hold_fire` jusqu'au relâchement), la suivante repart de 0.
- Feuilles de chat mousse : il n'y avait PAS de plafond. Différences avec l'écorce corrigées : la caresse suit maintenant le même calcul qu'une récolte (feuilles × (1 + bonus RÉCOLTE) × CHANCE, roll_drops), et un chat redevient caressable après moss.pet_again = 120 s (avant : une seule caresse par chat).
- Capture : tous les monstres (hors boss et monstres de donjon, sauf Ronceux comme avant) sont dans le groupe « capturable » (species = kind, « champi » pour le champignard). Filet raté sur un monstre : il attaque. Chances nets.<filet>.<espèce> par palier, × (1 − nets.level_pen (0,02) × (niveau − niveau de référence de l'espèce)), plancher nets.level_min (0,5) : arbre ancien niv. 55 = 1,5 % / 2,5 %.
- Enclos (AD.PETS, onglet Animaux, tableau large repère colonne 40) : 15 espèces. Colonnes ajoutées : niveau AMI DES ANIMAUX requis pour l'enclos (pen_lv : chat mousse 1, Ronceux 3, lapin 5, hibou 10, champignard 13, faon 20, sanglier 23, loup 26, zone 2 29-36, bords 40-45), XP par ressource (xp_res) et par capture (xp_cap) selon le palier, niveau de référence (capture), bonus de compagnon (caractéristique d'équipement + par niveau ; vide = réglage historique). Production comme la récolte : taux 1 + jobs.pet.pen_bonus (0,08) × (niveau − pen_lv), sans plafond ; ressource rare : jobs.pet.xp_rare. Champignard produit des spores des 3 variantes (chances des ronces).
- Modèles des monstres apprivoisés : construits par leur propre script (pets.gd `_monster_model`, variante 1, taille niveau 1 × pets.monster_scale 0,6).
- Sauvegardes existantes : un animal déjà dans l'enclos y reste même si le niveau requis n'est pas atteint.

## Monnaie GLANDOR, récompenses de quêtes revues, marchand, XP du bricoleur
- Monnaie : GLANDOR (gland d'or frappé de la rune de la stèle), objet « glandor » (items.gd, `money: true`), variable player.glandors (sauvegarde ressources/glandors), icône OpenArt assets/ui/glandor.png. Pas de plafond.
- Quêtes d'habitants (26) : XP ×1,3 environ ; récompenses = ressources de monstre communes, rares sur les quêtes dures, potions, et 30 à 900 glandors (make_adventure_xlsx.py, dict QREW). Quêtes secondaires : XP relevée + glandors (60 à 700) + potions.
- Marchand : étal près de la sphère (homestead.gd `_build_merchant`, MERCHANT_OFF (8 ; 3,5), voyageur teinté or, auvent rayé), action MARCHAND (main.gd). Menu scripts/merchant_menu.gd (onglets VENDRE / ACHETER, LB/RB pour changer, −/+/×10/MAX, confirmation). Logique scripts/shop.gd.
  - VENDRE : tout sauf objets de quête et glandors ; ressources = valeur du tableau « shop » (onglet Marchand), équipements = shop.equip_base (20) + shop.equip_lv (8) × niveau requis (exemplaires non portés seulement), objets fabriqués = somme des ingrédients × shop.craft_ratio (0,8) ÷ quantité, sinon shop.default (10).
  - ACHETER : uniquement les 54 ressources du tableau « shop », prix = valeur × shop.buy_mult (3), verrouillées par niveau de personnage (feuille de chat mousse niv. 1, ronce 2, cœur de ronce 3 … larme de brume 35).
- Suppression / recyclage des équipements retirés (bouton SUPPRIMER, equip.recycle_*) : les doublons se vendent au marchand.
- Bricoleur : XP d'une recette = 2 + 0,8 × niveau de l'objet (niveau requis de l'équipement ; filets et clés selon leur palier), arrondi. Colonne XP du tableau des recettes.

## Quête « Le chant des sphères » (niveau 10), Sphère des échos, onde de choc
- Quête de la sphère echos_spheres (classeur, Quêtes : nouvelle colonne « Niveau min. » du tableau des quêtes secondaires = 10). Avant le niveau 10 : absente de l'onglet QUÊTES et refusée par Prog.accept_side ; au passage du niveau, annonce « LA SPHÈRE T'APPELLE » (Prog._announce_level_quests).
- scripts/echo_quest.gd : étapes Settings.side_quests[id].step — 1 examiner la rune du Cercle de pierres (echo.stone_*), 2 la fresque des Ruines du guet (echo.ruin_*), 3 éveiller la Sphère des échos (E / X, main.gd `_touch_echo_orb`, Settings.echo_awake), 4 y forger l'ONDE DE CHOC → « done », VALIDER à une sphère. Textes echo.t1 à t3 dans le classeur. Repères : npc_quests.active_spots (carte, mini-carte, quest_spot.gd type « echo »), suivi quest_log.gd, SUIVI + guide.gd.
- Sphère des échos : main.gd orb_echo (orb.gd : hue / tint / glow dorés, `dormant` = éteinte), parvis de piliers brisés (pois.gd « sphere_echos », kind echo_orb) en (360 ; 600), ~700 m de la première sphère, vers la Bauge des sangliers. Sphère courante = la plus proche (main.gd `_update_zone2`). Tout est commun (réputation, offrande, création, défis, quêtes) sauf l'arme : menu (world_orb_menu.gd `_at_echo`) avec l'onde de choc au lieu du pistolet, bouton ONDE DE CHOC (création AD.SHOCK_CRAFT puis améliorations), pas de défense. VOYAGER (travel_echo_b / main.travel_zone(3)) relie les deux sphères de la forêt.
- Onde de choc en aventure (player.gd `_shoot_shock_world`) : éventail de 2 × weapon.shock.angle (60°) devant soi, portée weapon.shock.range (7 m), weapon.shock.damage (60) × FORCE + dommages fixes, rechargement weapon.shock.cooldown (2 s), sans os ; touche toutes les créatures hostiles ; critique weapon.shock.crit (35 %) + CHANCE CRITIQUE des équipements, × dégâts critiques ; poison des équipements. Settings.shock_owned, ARME 1 « shock ». Création : 15 racines noueuses, 8 moussues, 5 cendrées, 6 truffes noires, 1 défense ancestrale (zone des sangliers).
- Améliorations s_range (PORTÉE), s_reload (RECHARGEMENT), s_power (PUISSANCE), 4 niveaux : PROTECTEUR, GARDIEN, HÉROS, LÉGENDE (2 rangs au-dessus du pistolet pour les niveaux 1-2, puis limité par le dernier rang) ; seul le rang compte (pas de palier, Prog.upgrade_lock « weapon » = shock).
- PERSONNAGE : onde de choc proposée en ARME 1 / ARME 2, CARACTÉRISTIQUES propres (dégâts par monstre, critique 35 %, portée, rechargement, éventail).
- HUD : grands messages (show_center) avec retour à la ligne et titres longs réduits.

## Emplacements ARME 1 / ARME 2 libres, choix des animaux en grille
- Settings.weapon1 et Settings.weapon2 (mêmes clés de sauvegarde arme1 / arme2) acceptent chacun : "pistol", "rifle" (si rifle_owned), "shock" (si shock_owned), un id de filet (Items.LIST[..].net) ou "" (vide). Deux armes, deux filets, arme + filet : tout est permis ; choisir dans une case ce qui est dans l'autre les échange, re-choisir vide la case.
- player.gd : hand_slot (1 / 2, emplacement en main), held_net (filet en main), slot_key, gun_for, is_net_key, equipped_net, net_slot, `_apply_hand(s)` (touches 1 / 2, Y / LB / RB = autre emplacement), refresh_explore_gun (loadout = armes des deux cases ; chaque arme garde son chargeur), `_net_empty` (plus de filet : l'autre case, sinon pistolet de secours). Aucune arme équipée et aucun filet : PISTOLET de secours (évite de se retrouver sans rien), assumé.
- equip_new_gun : une arme forgée à une sphère va en ARME 1, l'ancien contenu passe en ARME 2 si elle est vide.
- HUD : la case de la barre montre ce qui est en main (arme ou filet). Quête du chat mousse : n'importe quelle case avec un filet compte.
- PERSONNAGE (character_page.gd) : les choix (armes, filets, animaux, potions) sont dans une grille de 3 colonnes à largeur fixe (PICK_W) qui défile verticalement (follow_focus), au lieu d'une rangée qui élargissait tout le menu avec beaucoup d'animaux ; le focus manette reste sur le bouton choisi après un clic.

- Barre d'armes (hud.gd) en aventure : les DEUX emplacements sont affichés en bas à droite (icône de l'arme ou du filet, « 2 ×3 » pour un filet), celui en main est encadré. Filet en main : l'affichage FILET ×N l'emporte sur celui de l'arme gardée dessous.

## PERSONNAGE : grille des équipements
- Clic sur une case du héros (BOTTES, ANNEAU…) : la grille ne montre que les objets POSSÉDÉS de cet emplacement (owned_only) ; les filtres du haut (TOUT, BOTTES…) montrent toujours tout, possédé ou non.
- A / clic sur un objet le CHOISIT (sel_locked, cadre doré) : passer sur d'autres objets en allant vers ÉQUIPER ne change plus l'aperçu ; A sur un autre objet change le choix. Le verrou tombe au rafraîchissement de la grille (équiper, changer de filtre ou de case).

## 3 emplacements de sauvegarde, noms, clavier à l'écran
- save_game.gd : emplacement 1 = user://aventure.cfg (anciennes sauvegardes conservées), 2 et 3 = user://aventure_2.cfg / _3.cfg ; path(slot), exists(slot) (sans argument : au moins une), free_slot, info (meta/nom, meta/niveau, meta/rang, meta/date écrits à chaque sauvegarde), delete, last_slot / set_last (user://sauvegardes.cfg). Settings.save_slot / save_name (emplacement et nom en cours).
- Menu : CONTINUER L'AVENTURE (dernière jouée), SAUVEGARDES (liste des 3 : reprendre, SUPPRIMER avec confirmation, emplacement vide = nouvelle aventure), NOUVELLE AVENTURE (premier emplacement libre ; les 3 pris : choisir celle à effacer, confirmation « EFFACER », effacée seulement au lancement). Toute nouvelle aventure se nomme (« Aventure N » proposé). Remise à zéro : menu.gd `_reset_adventure()` (remplace les deux blocs copiés).
- scripts/text_entry.gd (TextEntry.open) : fenêtre de saisie au-dessus de tout (CanvasLayer 120, marche en pause), capte clavier et manette (rien ne passe au jeu) ; clavier physique : on tape (accents compris), Entrée / Échap / Retour arrière ; manette : clavier à l'écran (croix ou stick, A touche, B efface, X espace, Y au hasard, Start valide, Select annule) ; majuscule automatique sur la 1re lettre.
- ANIMAUX : le champ du nom n'est plus éditable directement (il ne recevait pas les touches) ; RENOMMER (ou clic sur le nom) ouvre TextEntry, avec AU HASARD.

## Modèles CC0 KayKit pour l'établi et l'étal du marchand
- homestead.gd : la table de création et l'étal du marchand ne sont plus faits de boîtes. Modèles CC0 KayKit (Kay Lousberg, licence dans chaque dossier) :
  - assets/kaykit_bits/ (Complete KayKit Collection) : table_medium_long (teintée TABLE_TINT), plan, rabot, marteau, scie, lanterne, enclume, meule, corde, pièces, paniers et caisses de fruits.
  - assets/kaykit_medieval/ (Medieval Hexagon Pack) : building_market_red (MARKET_SCALE 3,4, MARKET_Z −1,3), tonneaux, sacs, caisses.
- Helpers `_model(parent, chemin, pos, échelle, rot_y, rot)`, `_tint(n, couleur)` (multiplie l'albedo), `_solid(parent, taille, pos)` (collision boîte invisible).
- Limite : les CC0 accessibles (KayKit, Kenney, Quaternius) sont low-poly. Un établi plus détaillé demanderait image OpenArt → Meshy image-to-3D (plus de crédits Meshy).

## Onde de choc : dégâts relevés et munitions
- weapon.shock.damage 60 → 140 ; PUISSANCE (s_power) 10/15/20/25 → 20/30/40/50 (max 280 par monstre touché, × FORCE). Toujours + dommages fixes des équipements, critique (35 % + équipements), poison.
- Roue des munitions (R / X maintenu) disponible avec l'onde de choc. Balles ordinaires : gratuites. Balles spéciales : weapon.shock.ammo_cost (10) par onde, bonus de la balle × weapon.shock.ammo_mult (5) par monstre touché, et le ×N contre une famille (balles en argent contre les loups). Pas assez de balles : retour aux balles ordinaires avec un message. HUD : réserve et coût « 25 (−10) », icône de la munition.
- Chargeur propre à chaque arme (player.mag_types) : changer d'arme ne transfère plus la munition chargée du pistolet au fusil. L'onde tire la munition choisie (ammo_type). Sauvegarde : nouvelle clé joueur/chargeurs (mag_state / restore_mag_state) ; joueur/chargeur gardée pour les anciennes sauvegardes.

## Passage à Godot 4.7.2 et sensation de jeu
- Projet en 4.7.2 (config/features), fichiers `.uid` des scripts committés. Retour en arrière possible : commit 30068ba = dernière version 4.3.
- Interpolation physique activée (project.godot, physics/common/physics_interpolation). Settings._ready la coupe pour tout l'arbre ; seuls le joueur et les squelettes (déplacés en _physics_process) la réactivent. Les créatures et effets (déplacés image par image) ne changent pas.
- Caméra : player.cam_rig (top_level, suit get_global_transform_interpolated() + rotation actuelle, aucun retard de visée) → cam_fx (effets) → cam. Téléportation détectée (> 2 m) → reset_physics_interpolation(). Les tirs visent avec head.global_transform (la caméra visuelle bouge avec les effets).
- Déplacements : accélération / freinage exponentiels (feel.accel_ground 10, feel.decel_ground 8, feel.accel_air 3), saut « coyote » et saut mémorisé (0,12 s).
- Caméra : balancement de marche, creux d'atterrissage (ressort), inclinaison en pas chassé, +6° de champ de vision en course, lissage léger du stick (souris jamais lissée), recul visuel par arme (ressorts, purement visuel), secousses lisses (somme de sinus), secousse quand on est touché ou qu'on tue.
- Arme en main : retard sur la rotation de la caméra, pose de course, inclinaison en pas chassé, plongée à l'atterrissage, recul avec dérive latérale, changement d'arme avec rotation.
- Flash d'impact (scripts/hit_flash.gd) : surcouche additive 0,07 s sur les maillages du monstre touché.
- Réglages : classeur, onglet des paramètres, section « Sensation de jeu » (27 clés feel.*).


## « Ronceux figés » — cause trouvée et corrigée
- creature_bramble.gd `shot()` : un tir sur un Ronceux en promenade le passe en chasse puis, 1 fois sur 2, en « stagger » avec `t = maxf(t, 0.35)` ; or `t` contenait encore le minuteur de l'état précédent (promenade 12 s, retour au gîte 15 s, repli 1,4–2,4 s) → animation « Hit » (recul) puis figé sur sa dernière image jusqu'à 15 s, avant de repartir. Correctif : `t = 0.35` fixe + sécurité (stagger jamais > 0,5 s). Les autres monstres n'ont pas ce mécanisme.
- Le diagnostic ci-dessous (monster_diag.gd) peut être retiré si plus aucun cas n'est signalé.

## Diagnostic « monstres figés et intouchables » (ancien, voir ci-dessus)
- `game/scripts/monster_diag.gd` : écrit dans `user://diagnostic_monstres.txt` (+ lignes « DIAG » dans la sortie Godot).
  - auto « TIR BLOQUÉ » : le rayon de tir touche autre chose qu'un monstre alors qu'un monstre hostile est sous le viseur (max 1 / 2 s) ;
  - auto « TIR SANS EFFET » : monstre touché mais PV inchangés (ou déjà mort) ;
  - F8 (mode monde) : état des 4 monstres hostiles les plus proches + ce qui bloque la ligne de vue.
- Écarté par tests : erreurs à la mort (41 monstres tués, 0 figé), index de niveau, filets, streaming, invulnérabilité, tir à bout portant.
- À retirer une fois la cause trouvée et corrigée.

## Tremblement de l'arme et des bras en marchant (signalé à nouveau)
- Mesures (marche, 60 et 144 images/s) : position de l'arme, caméra interpolée et champ de vision parfaitement réguliers → cause non reproduite ici. Ombres de l'arme/bras déjà coupées ; caméra des vues sans interpolation (désormais explicite dans main.add_player).
- Correctifs appliqués : `floor_constant_speed = true` (vitesse constante sur pentes/bosses, plus d'à-coups de move_and_slide) ; effets réduits dans le classeur : feel.weapon_bob 1 → 0 (balancement propre à l'arme coupé), feel.cam_bob 0,03 → 0,015, feel.sway 1 → 0,5.
- Si ça tremble encore : tester feel.cam_bob = 0 et feel.sway = 0 dans le classeur pour isoler.

## Tremblement de l'arme et des bras en marchant (premier correctif)
- Cause : caméra et arme balançaient sur deux rythmes indépendants (bob_freq 1,1 vs 1,6 fixe) + rebond vertical de l'arme en |cos| (pointe à chaque pas) → vibration ; balancement/pose de course coupés à chaque clignotement de is_on_floor() sur terrain bosselé.
- Correctif (player.gd `_process`) : un seul cycle de marche (fx_bob_t / fx_bob_k) partagé caméra + arme, courbes sinus lisses, arme à contretemps léger ; « au sol » filtré (`since_floor < 0.15`). Réglages inchangés : feel.cam_bob, feel.bob_freq, feel.weapon_bob.

## Équilibrage reçu du joueur (classeur modifié à la main) — intégré
- Ses retouches sont reportées dans `tools/make_adventure_xlsx.py` (source de vérité) : recettes CHARGEUR/MANIABILITÉ/PUISSANCE 2-4, fusil 22, onde 120 dégâts / 5 s, CHANCE +3 %/palier, coûts de paliers (terre/air 50/100, eau 20/50), chances de butin (`LOOT_CHANCE`), donjons sanglier/champignon, PV au réveil 10, places animaux 30, tableau de l'enclos.
- **Formules dans le classeur** : courbes d'XP (personnage : N−1 + 5 × N², 101 niveaux ; métiers : `jobs.xp_mult` 3 × N² ; animaux : `pets.xp_mult` 2 × N²). `xlsx_to_adventure.py` lit les résultats ; fichier sans résultats (généré par openpyxl) → recalcul automatique par LibreOffice (`soffice --headless`, ~8 s).
- Dégâts : munition ajoutée AVANT les % (FORCE) sur toutes les armes (`gun_damage`, `shock_damage`) ; dommages fixes après. Onde : bonus de munition × `weapon.shock.ammo_mult` (5).
- Critique : `crit_mult = stats.crit_mult × (1 + PRÉCISION + DÉGÂTS CRITIQUES équipement)`.
- Donjon : salle vidée avec monstres à venir → délai ÷ `dungeon.empty_speed` (3), pas en salle du maître.
- Récolte : XP par ressource (colonne du tableau `job_harvest`, = niveau par défaut) ; ressource rare « ascendante » par ressource (`*_asc`, 5 % × (1 + bonus métier) × CHANCE), XP × `jobs.harvest.rare_xp_mult` (10). Icônes : `tools/make_ascendant_icons.py`.
- Caresses : tableau `pet_harvest` (onglet Créatures pacifiques : ressource 1 / 2 + chances), `Jobs.pet_reward()` commun (chat mousse, faon, lapin, hibou) ; XP par caresse dans `job_pet`.
- Enclos : bonus de production propre à l'espèce (colonne H, `AD.PETS[sp].pen_bonus`) × (niveau − niveau d'obtention) ; la rare est × (1 + ce bonus). `jobs.pet.pen_bonus` supprimé.

## Lumière, loups, surpopulation, antre qui se repeuple
- **Éblouissement face au soleil** réduit (classeur, onglet Zones, section « Lumière », clés `light.*`) : halo du ciel × 0,55 et disque × 0,45 (uniformes `sun_halo` / `sun_disc` du SKY_SHADER), bloom 0,9 → 0,6 (diffusion 0,12 → 0,04, seuil 0,9 → 1,1), brouillard éclairé face au soleil 0,35 → 0,15, rayons volumétriques moins concentrés (anisotropie 0,7 → 0,45, énergie 2,5 → 1,5). Lus au lancement (main._build_environment).
- **Combe des loups** moins sombre dos à la lune : lumière ambiante 0,32 → 0,6 (`mood.wolf_den.ambient`), exposition 0,88 → 1 (`mood.wolf_den.exposure`) ; main._world_biome lit `mood.<zone>.ambient` / `.exposure` s'ils existent.
- **Balles en argent** : c'est le BONUS de la balle qui est × `vs_mult` (15 × 2,5 = 37,5), plus les dégâts finaux. `player.ammo_vs_extra(cr, mult)` rend le supplément (bonus × (vs_mult − 1) × FORCE), ajouté avant critique / tête ; onde de choc : × `weapon.shock.ammo_mult`.
- **Loups-garous** : PV ×2 (160 + 60 (N−1) + 2 (N−1)²), course 8,5 → 4,8 m/s (moins que notre marche) + SPRINT court (`wolf.sprint_*` : 10,5 m/s pendant 1,4 s, recharge 7 s, seulement à plus de 6 m), griffes 6 → 12 avec PRÉPARATION visible (`wolf.claw_windup` 0,8 s : il se dresse, grogne, pivote lentement ; la frappe ne touche que devant lui et à portée → on l'esquive en reculant ou sur le côté). `Pd(key, def)` = réglage facultatif (le sanglier garde 0,3 s). Grand méchant loup : `dg_wolf.boss_hp` 6 → 3 (même vie qu'avant, PV de base doublés).
- **Densités de zone relevées** : Combe des loups 0,7 → 2 groupes / morceau, Bauge 0,75 → 1,5, bords 0,8 → 1,2 (Lisière sud-est 0,45 → 0,6), Bois tortueux 0,45/0,5 → 0,7. Mesure avant : 66 morceaux touchent la combe, 92 % des groupes se placent → ~40 loups seulement sur toute la zone.
- **Surpopulation** (`scripts/overpop.gd`, `Settings.overpop` enregistré « surpopulation ») : 0..100 % par zone du tableau « Qui apparaît où » ; départ `overpop.start` 30, + `overpop.rise_min` 1,5 point par minute de jeu (main._process, hors donjon), − `overpop.kill_drop` 2 points par monstre de la zone vaincu dans sa zone (creature_beast / champignard `_die` ; pas les boss ni les monstres de donjon). Chance des groupes × lerp(`overpop.min_mult` 0,5, `overpop.max_mult` 3). Appliqué quand un morceau se charge. Affiché sur la grande carte (jauge + « SURPOPULATION 45 % · PEUPLÉE » sous le titre, ligne dans la fiche de zone).
- **Antre du loup** : quête finie → le Grand méchant loup revient après `dg_wolf.respawn` (600 s de jeu, `Settings.lair_respawn` enregistré « antre_retour ») ; `NQ.wolf_lair_phase` rend 2 (vrai combat) quand le minuteur est à 0. Panneau Label3D au-dessus de la porte (dungeon._update_lair_sign, < 90 m) : « REVIENT DANS m:ss » puis « EST REVENU ».

## Classeur aventure restructuré (une seule saisie par information)
- Onglet « Zones » → **Carte** : zones, qui apparaît où, surpopulation, zone 2 (apparitions et dangers, venue de Monstres), ambiances et lumière, **coffres** (ancien onglet Coffres) et **lieux** (ancien onglet Lieux).
- Onglet « Donjon » → **Donjons** : le Ronceux alpha (venu de Monstres) est avec les autres maîtres de donjon.
- Onglet « Compétences » (vide) supprimé.
- **Récolte** : un seul tableau large (onglet Métiers, repère colonne 40 `table:harvest`) = élément, chances, repousse, zone + niveau de déblocage, XP, ressource rare. Le convertisseur en déduit JOB_HARVEST.
- **Caresses** : un seul tableau `pet_caress` (Métiers) → JOB_PET + PET_HARVEST.
- **Marchand** : valeur et niveau d'achat = colonnes F/G du tableau des ressources (Créations & ressources) ; le convertisseur accepte encore l'ancien tableau `shop`.
- Paramètres AMI DES ANIMAUX (jobs.pet.*) déplacés dans l'onglet Animaux.
- Fiche d'objet de l'inventaire : provenance calculée (resource_sources.gd), le texte « Comment l'obtenir » n'est plus qu'un secours.
- Lisez-moi réécrit (liste des onglets + « où trouver quoi »).
- Classeur du 18/12 (d844e60a) : seuls les 7 niveaux de déblocage de récolte étaient nouveaux ; tout le reste était déjà intégré.
- Lumière : encore un cran plus bas (halo 0,47, disque 0,38, bloom 0,52, brouillard 0,12, rayons 1,3) + nouveau `light.sun_energy` 0,92 (éclairage direct soleil/lune).

## Son : bus séparés, réglages, nouveaux bruitages
- `scripts/audio_prefs.gd` : bus Musique / Armes / Monde / Interface (créés par l'autoload Sfx), volumes 0..1 enregistrés dans **user://options.cfg** (commun à toutes les sauvegardes, pas une clé de sauvegarde). Pause → OPTIONS → SON : 5 curseurs (général, musique, armes et combat, créatures et monde, interface), réglables à la manette (haut/bas, gauche/droite).
- `sfx.gd` : un fichier `assets/sfx/<nom>_N.wav` remplace le son synthétisé (plusieurs prises = tirage au hasard). Sons 2D → bus Armes (ou Interface pour coin/win/lose/equip/build), sons 3D → Monde. Paramètre optionnel `bus_name`.
- Nouveaux sons générés avec OpenArt (text-to-sfx, ~4 crédits la prise, projet Zone Zéro) puis découpés/normalisés : shot (pistolet, 2 prises), rifle (fusil d'assaut, 2 prises ; aussi fusil de précision plus grave), shock (**corne de brume** de l'onde de choc), hit (2), headshot, reload, empty, hurt (2).

## Quête principale refondue (chapitre 1 : 21 étapes)
1-8 inchangées (livre, feuilles, potions, préparation balles en bois, chasse, défi, rang, capture d'un chat mousse).
- **9 Un compagnon fidèle** : inventaire → ANIMAUX → le chat mousse → ÉQUIPER EN COMPAGNON (guidé, cadres dorés).
- **10 L'enclos** : capturer un 2e chat mousse (chat mousse indiqué ; s'il n'y a plus de filet, la table est indiquée), puis l'enclos → une place.
- **11 Se préparer au combat** : fabriquer `quest.prep_piece` (ANNEAU DE RONCE : 6 ronces + 4 feuilles, BRICOLEUR 2, niveau perso 2) à la table, puis l'équiper (toute pièce de la ronce valide) ; +`quest.prep_reward` réputation.
- 12-14 = anciennes 9-11 (Domaine des ronces, améliorations du pistolet, réputation niveau 5).
- **Tour du jeu** : 15 marchand (vendre + acheter : `Settings.counters` « sold »/« bought », comptés par shop.gd), 16 habitants (`quest.npc_goal` = 2 quêtes d'habitants validées ; le PNJ « ! » le plus proche est indiqué), 17 métiers (RÉCOLTE niveau `quest.harvest_goal` = 5).
- **18 Le Grand méchant loup**, **19 Le chant des sphères**, **20 L'appel de la braise** (niveau 50 + loup, chant des sphères, Bauge, Champignonnière + rang GARDIEN), 21 fin du chapitre.
- **Verrous** : `Prog.main_gate(id)` lit `quest.gate.<id>` (étape) et `quest.lvl.<id>` (niveau) ; `Settings.main_step` (copie de l'étape, tenue par quest.gd, non sauvegardée à part). Appliqué : rank_ok (PNJ), dialogue (« Ce n'est pas encore le moment »), accept_side, liste de la sphère, echo_quest.available, annonce du niveau 10.
- Onglet QUÊTES de la sphère débloqué à l'étape 12 (avant : 9).
- Sauvegarde quête « v »: 3. Ancienne v2 : étape ≥ 9 → +3 (une partie au donjon passe de 9 à 12 ; les étapes 9-11 ne sont pas imposées après coup).
- ATTENTION joueurs avancés : une sauvegarde au-delà de l'ancienne étape 11 arrive à l'étape 15 (marchand) ; les étapes du tour se valident d'elles-mêmes si déjà faites (habitants, récolte, loup, chant des sphères), sauf le marchand (compteurs nouveaux : il faut vendre et acheter une fois).


## Caresses : verrou de niveau, 6 %, affichage harmonisé
- Le classeur du joueur avait `jobs.harvest.pet_bonus` = 0,12 (d'où +12 %) ; mis à 0,06 comme la récolte (`jobs.harvest.bonus`).
- `Jobs.can_pet(animal)` / `pet_unlock(animal)` (colonne « dès » du tableau `pet_caress`) : pas de caresse avant ce niveau de RÉCOLTE (main.gd : invite « CARESSER LE … (RÉCOLTE NIV. X) », message et son si on insiste ; bestiaire : « RÉCOLTE niv. X requis »).
- Taux calculés comme une récolte : `Jobs.pet_rate1` = (chance + bonus) × CHANCE (points de %, comme l'écorce lunaire), `pet_rate2` (rare) = chance × (1 + bonus) × CHANCE. Utilisés par `pet_reward`, le bestiaire et la page Métiers (lignes CARESSE au même format que les récoltes : « Dès le niveau N : X %, puis +6 % par niveau », valeur = taux actuel).
- Changement de règle : la ressource 1 du lapin / hibou gagne désormais +6 points par niveau (avant : × (1 + bonus)).

## Étape « Monter en puissance », récolte à 100 %, sons des monstres, choix du pistolet
- **Quête principale, nouvelle étape 8** (juste après le 1er rang, qui débloque les niveaux) : 1. gagner un niveau (`Prog.points_total() > 0`), 2. ouvrir inventaire → PERSONNAGE → CARACTÉRISTIQUES, mettre au moins un point et VALIDER (cadres dorés sur chaque bouton). Encart « LES 4 ÉLÉMENTS » à gauche de l'inventaire (`quest._show_stats_tuto`) : feu = PV, terre = dégâts, air = dégâts critiques, eau = butin, avec l'explication du coup critique (chance `stats.crit_base`, ×`stats.crit_mult`). Les anciennes étapes 8-21 deviennent 9-22 (chapitre 1 : 22 étapes). Sauvegarde quête « v »: 4 (v<4 et étape ≥ 8 → +1). Onglet QUÊTES de la sphère : étape ≥ 13. Verrous `quest.gate.*` décalés (nq_loup 19, echos_spheres 20, nq_zone2 21).
- **Récolte** : toutes les ressources ont un « taux d'obtention » de 100 % (tableau HARVEST) ; le bonus de niveau compte à partir du niveau de déblocage → au niveau où une ressource se débloque, on en obtient toujours au moins une, puis +6 % par niveau.
- **Sons des monstres** (`scripts/mob_voices.gd`, un seul nœud « MobVoices » ajouté par main.gd) : pas (un son tous les N mètres parcourus, selon la famille), voix de temps en temps (grognement si le monstre poursuit/attaque, bavardage sinon ; plus fréquent en colère), son d'apparition quand un monstre apparaît près du joueur (pas au chargement). Familles : Ronceux, champignards, loups, sangliers, sylvains, diablotins, spectres, slimes de lave/limules, calcinés (voix de Ronceux plus grave), drakes de magma ; hauteur abaissée pour les boss (`boss_scale`). Fichiers `assets/sfx/mob_<famille>_<chat|growl|spawn>_N.wav`, `mob_step_<sol>_N.wav` (OpenArt text-to-sfx, découpés pas par pas, normalisés). `Sfx.ensure(nom)` charge à la demande ; `Sfx.play_3d` renvoie maintenant le lecteur. Classeur : section « Bruitages des monstres » (`sfx.mob.*` : volumes -20/-14/-12 dB, portées 18/35 m, délais 7-18 s, ×0,5 en colère, 4 voix et 6 pas simultanés au plus). Bus « Créatures et monde ».
- **Son du pistolet** : 8 candidats `assets/sfx/pistol_cand_N.wav` (1-6 générés, 7-8 = ancien son accéléré). Pause → OPTIONS → SON → « SON DU PISTOLET » (0 = ancien, chaque cran rejoue le tir). Enregistré dans user://options.cfg (`audio/pistol`, pas une clé de sauvegarde) ; défaut `sfx.pistol_default` = 6. Écoute hors jeu : `equilibrage/sons_pistolet/candidats_pistolet_ecoute.wav` (ancien son puis 1 à 8, deux fois chacun).

## Hurlements de loup et volume selon la distance
- 6 hurlements typiques (`assets/sfx/mob_wolf_howl_1..6.wav`, OpenArt, fondamentale 300-680 Hz). Chaque loup hurle toutes les `sfx.mob.howl_min`-`howl_max` s (40-100), et aussi quand il te prend en chasse (`howl_chase`). Un seul hurlement à la fois dans le monde (`howl_gap` 18 s).
- Portée 240 m (`howl_range`) : on l'entend avant de voir le loup. Volume -3 dB de près, plein volume jusqu'à 20 m (`howl_unit`), puis -6 dB à chaque doublement de distance (150 m ≈ -20 dB) ; Godot étouffe aussi les aigus au loin (filtre d'atténuation de AudioStreamPlayer3D).
- Toutes les voix/pas de monstres suivent la même règle avec `sfx.mob.unit` (8 m). `Sfx.play_3d(son, pos, db, pitch, unit_size, max_dist)`.

## Potions de soin : délai en combat
- En combat (touché, ou tir pistolet/fusil/onde, dans les `potion.combat_window` = 5 dernières secondes), une potion de soin bloque la suivante pendant `potion.cooldown` = 3 s (classeur, section « Potions de soin en combat »). Hors combat : pas de délai (boire plusieurs potions d'affilée depuis l'inventaire reste possible).
- player.gd : `mark_combat()`, `in_combat()`, `potion_wait()`, `potion_ready_ms` (temps réel) ; `drink()` refuse tant que le délai court. quick_use : « En combat : potion prête dans N s » + son « empty ». Inventaire : une seule potion bue si le délai s'enclenche.
- HUD (hud.gd `quick_cd`) : gros décompte 3, 2, 1 sur l'icône assombrie de l'emplacement rapide.

## Récolte : XP selon les quantités obtenues
- `Jobs.gain_xp(x, n, n_rare)` = x × n + x × `jobs.harvest.rare_xp_mult` × n_rare. Récolte (`on_harvest(res, n, kr)`, quantités tirées, même sac plein) et caresse (`on_pet(animal, n1, n2)`). Ex. : 3 écorces lunaires (1 XP) = 3 XP ; 1 écorce + 1 ascendante = 11 ; 2 minerais de braise (5 XP) = 10 ; + 1 ascendant = 60. Une récolte qui ne donne rien ne rapporte plus d'XP (n'arrive plus : taux 100 % au déblocage).

## Bricoleur : XP des recettes revue à la hausse
- Colonne « XP du métier » des recettes bricoleur = formule du classeur : MAX(jobs.craft.min, ARRONDI(expérience pour passer le niveau de l'objet (courbe des métiers) × part)).
  - Équipements : part `jobs.craft.eq_lo` (100 %) jusqu'au niveau `jobs.craft.eq_plateau` (10), puis baisse linéaire jusqu'à `jobs.craft.eq_hi` (30 %) au niveau max (50) → 1 équipement = 1 niveau jusqu'au niveau 10, ~1,6 au niveau 31, ~2,4 au niveau 43.
  - Filets : `jobs.craft.net` (12 %) → chanvre 2 XP, lunaire 20 XP. Clés de donjon : `jobs.craft.key` (30 %).
- Trou connu : aucun équipement entre les niveaux 16 et 30 → ~46 capes du chasseur (niv. 16) pour aller de 16 à 30.

## Donjon en mode ANCESTRAL + menu d'entrée des donjons
- Menu d'entrée (`scripts/dungeon_menu.gd`, `hud.open_dungeon`) sur chaque donjon à clé (pas l'antre du loup, qui garde son invite de quête) : lieu, monstres et niveaux (1re → dernière salle), nombre par salle et délai, maître et niveau, renforts, butin, clés possédées (normale + ancestrale), course gardée ; onglets MODE NORMAL / MODE ANCESTRAL (LB/RB) ; ENTRER, REPRENDRE, RECOMMENCER (confirmation), FERMER. Changer de mode avec une course gardée de l'autre mode demande confirmation (la course est perdue).
- CLÉ DE RONCE ANCESTRALE (`key_ronce_anc`, icône `assets/ui/quest/key_ronce_anc.png`) : table de création, bricoleur niv. 8, clé de ronce ×1 + écorce lunaire ascendante ×1.
- Réglages (classeur, onglet Donjon, section « MODE ANCESTRAL ») : `dungeon.anc_key_name`, `anc_mobs_mult` (3 : 18 Ronceux par salle), `anc_lv_first` 5 / `anc_lv_last` 15, `anc_spawn_mult` 0,667 (délais × 2/3), `anc_boss_count` 2, `anc_boss_level` 15, `anc_add_lv` 10 (renforts 10 → 15), `anc_loot_mult` 2 (chance de base du butin × 2, avant CHANCE et équipements : `loot_k` sur creature_bramble/beast/champignard). Un donjon n'a de mode ancestral que si `<préfixe>anc_key_name` existe et que l'objet `<clé>_anc` existe (aujourd'hui : ronce seulement).
- dungeon.gd : `anc`, `AV(k)`, `anc_key(id)`, `bosses` (le combat finit quand TOUS les maîtres sont morts : `_on_one_boss_slain`), course sauvegardée `{"cleared": n, "anc": true}` (clé historique Settings.dungeon_run inchangée).
- Ronceux : niveaux 8 à 15 ajoutés au tableau « Niveaux du Ronceux » (réservés au mode ancestral ; le monde reste ≤ 5). `creature_bramble.alpha_level` impose le niveau du maître ; XP du maître calculée sur son vrai niveau.
- Caractéristique EAU (CHANCE) : +2 % de butin par point (au lieu de 3 %).
