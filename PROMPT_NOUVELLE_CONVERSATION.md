# Prompt pour reprendre « Zone Zéro » dans une nouvelle conversation

Copier tout le bloc ci-dessous comme premier message.

---

Je développe « Zone Zéro », un jeu Godot 4.7.2 (projet passé de 4.3 à 4.7.2 ; je joue sous Godot 4.7.2, Mac M1 8 Go, manette Xbox) : un monde ouvert
d'aventure (forêt, stèle/sphère, quêtes, monstres, donjon, métiers, équipements, potions) + un ancien mode défense.
Dépôt : nicolasswaels-spec/test-site-web-, branche `claude/godot-fortnite-game-yp1r6h`, projet dans `game/`.

## 1. Avant toute chose

1. `git fetch origin claude/godot-fortnite-game-yp1r6h` puis fusionne-la (d'autres sessions poussent sur la même
   branche : ne travaille jamais sur une version en retard, ne force jamais le push, ne réécris pas l'historique).
2. Lis `RECAP_PROJET.md` à la racine (organisation du code, systèmes, réglages, historique, conventions).
   Ne relis pas tout le code : cherche (grep) seulement les fichiers utiles à ma demande.
3. Installe Godot 4.7.2 (voir §3) AVANT de modifier quoi que ce soit : tu en auras besoin pour tester.

## 2. Règles de travail

- Réponds en français, sois franc et objectif : corrige-moi si je me trompe, signale les failles de mes idées,
  et dis-moi clairement ce que tu n'as PAS pu tester (ne prétends jamais qu'un truc marche sans l'avoir lancé).
- Après chaque modification : test (§3), commit + push sur la branche, et termine ta réponse par le lien
  https://github.com/nicolasswaels-spec/test-site-web-/archive/refs/heads/claude/godot-fortnite-game-yp1r6h.zip
- Pas de pull request sauf si je la demande. Pas de push sur une autre branche.
- Montre-moi les rendus (captures) avec SendUserFile quand c'est visuel.
- Tout réglage de l'aventure doit être modifiable dans le classeur `equilibrage/aventure_zone_zero.xlsx` :
  modifier le générateur `game/tools/make_adventure_xlsx.py` (jamais le .xlsx ni adventure_data.gd à la main),
  puis depuis `game/`, TOUJOURS les deux :
  `python3 tools/make_adventure_xlsx.py ../equilibrage/aventure_zone_zero.xlsx`
  `python3 tools/xlsx_to_adventure.py ../equilibrage/aventure_zone_zero.xlsx scripts/adventure_data.gd`
  Le jeu lit `scripts/adventure_data.gd` (AD.V["clé"], tableaux AD.*). Clés : `^[a-z_][a-z0-9_]*(\.[a-z0-9_]+)+$`.
- Visuels : crédits OpenArt utilisables librement (projet « Zone Zéro », modèle nano-banana-pro en image2image avec
  une icône existante comme référence, fond blanc puis détourage). Crédits Meshy (3D) faibles : demande-moi avant.
  Après ajout d'images : `godot --headless --path game --import`.
- Actions sensibles en jeu (consommer un objet rare, quitter un donjon, réinitialiser...) : boîte de confirmation
  (hud.confirm / hud.choice).
- Sauvegarde : ne renomme pas les clés existantes de save_game.gd (les anciennes sauvegardes doivent se charger) ;
  toute nouvelle donnée de Settings doit être sauvegardée ET remise à zéro dans menu.gd `_reset_adventure()` (une seule fonction pour toute nouvelle partie).
- Mets à jour `RECAP_PROJET.md` (et ce fichier si une règle change) à chaque fonctionnalité.

## 3. Tester le jeu : OBLIGATOIRE avant chaque commit

Une session précédente a poussé du code qui ne compilait pas (format `%g` dans un texte) : le jeu entier ne se
lançait plus. Ça ne doit plus arriver.

- Installation : télécharge Godot 4.7.2 stable Linux (github.com/godotengine/godot/releases/download/4.7.2-stable/,
  `Godot_v4.7.2-stable_linux.x86_64.zip`) dans ton dossier temporaire (scratchpad). Les fichiers `.uid` (un par script)
  font partie du projet depuis Godot 4.4 : les committer.
- Test minimum, à CHAQUE commit, même pour un changement d'une ligne :
  `godot --headless --path game --quit-after 300 > boot.log 2>&1 ; grep -E "SCRIPT ERROR|Parse Error" boot.log`
  → doit ne rien afficher. (`--check-only` sur un script seul ne suffit pas : les autoloads n'y sont pas connus.)
- Test fonctionnel de ce que tu as changé : script `extends SceneTree` lancé avec
  `godot --headless --path game -s test.gd`. Modèle :
  ```
  extends SceneTree
  var f := 0
  func _process(_d: float) -> bool:
      f += 1
      if f == 2:
          var St = root.get_node("Settings")
          St.world_mode = true
          St.load_save = false
          change_scene_to_file("res://scenes/main.tscn")
      if f == 15:
          var main = current_scene
          main.quest.intro.visible = false
          var p = main.players[0]
          var Items = load("res://scripts/items.gd")   # load() à l'exécution, pas preload/const
          # ... forcer l'état, appeler les fonctions, print() les résultats
      if f == 2000:
          quit()
      return false
  ```
- Captures : `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1600x900x24" godot --path game
  -s shot.gd --resolution 1600x900` (si lavapipe est présent ; rendu très lent : lancer en arrière-plan avec la sortie
  dans un fichier, puis attendre ; forcer les états dans le script plutôt qu'attendre qu'ils arrivent).

Pièges connus (déjà rencontrés) :
- GDScript ne connaît pas `%g` (ni d'autres formats C exotiques) : utiliser `%d`, `%.1f`, `%s`, `str(snappedf(x, 0.1))`.
- Dans un script de test `-s`, les autoloads (Settings, Sfx...) ne sont pas utilisables dans un `const X = preload(...)`
  ni avant la 2e image : passer par `root.get_node("Settings")` et `load()` à l'exécution.
- En headless, les images défilent très vite : un délai de 1,5 s peut ne pas être écoulé après 200 images.
  Attendre assez d'images (ou mesurer Time.get_ticks_msec()) avant de conclure qu'un timer ne marche pas.
- Les boucles de montée de niveau sont plafonnées par le rang de réputation : mettre `Settings.rep_rank` et un garde-fou.
- Propriétés inexistantes (ex. `p.invuln`) : vérifier avec grep avant de les utiliser dans un test.
- Écrire la sortie de Godot dans un fichier puis faire grep, plutôt que `| tail` (sorties énormes).

## 4. Points en suspens / à trancher

- Métier RÉCOLTE : le minerai de braise ne se récolte qu'au niveau 10 (~63 récoltes) alors qu'il est demandé tôt
  (passage VOYAGEUR, MANIEMENT 1, balles en argent) : baisser son niveau de déblocage ou ces coûts.
- Inventaire : les balles se fabriquent à la sphère, sans métier (pas dans le BRICOLEUR) ; potions de résurrection,
  de sphère et de réinitialisation : toujours sans recette (filtres HERBORISTE limités aux potions de vie).
- Défis hebdomadaires : temps du défi « 4 défenses en moins de 40 min » à ajuster par l'utilisateur (classeur, Défis).
  L'XP des défis est plafonnée par le rang (Prog.add_xp) : décision en attente sur une réserve d'XP.
- Récompenses des niveaux de réputation 3 et 4 : à définir. Étape 11 de la quête principale : à venir.
- Coûts provisoires (passages de rang, métiers, grande potion). Sans recette pour l'instant (menu TEST seulement) :
  potions de réinitialisation I à VI, potion de résurrection, potion de sphère.
- Sanglier : bond du coup de défenses, charge guidée et attaque SILLON DE RACINES pas encore validés en jeu par moi.
- Aide à la visée affaiblie (horizontale seulement, coupée sur la silhouette) et +5 PV max par niveau
  (stats.hp_per_level) : à valider en jeu ; au niveau 200 ça fait +995 PV, surveiller l'équilibrage.

- Élevage / filets / enclos / compagnon : chances de capture, recettes des filets, production et bonus du faon
  (0,2 % de butin par niveau) jamais testés en jeu par moi ; table, clôture et filets sont des formes simples.
  Compagnon qui suit le joueur : pas d'animation propre (glisse + petits bonds), peut traverser le décor ; nom au clavier
  seulement (manette : AU HASARD).
  L'ancienne XP du métier AMI DES ANIMAUX (caresses) compte désormais pour l'élevage (sauvegardes existantes).

- Variantes de monstres et quête « Un ronceux qui a du cœur » : jamais jouées par moi (tests automatiques seulement).
  Les variantes ne diffèrent que par la teinte (même modèle). L'XP de la quête (300) est plafonnée par le rang de
  réputation comme toute XP : au rang 0 (plafond 40 XP), l'excédent est perdu — à trancher (réserve comme la réputation ?).
  Grand Roncier : décor procédural (sphères + cônes), à remplacer par un modèle si besoin.
- Escalade du relief (55° praticables + 1,2 s d'escalade au-delà) : testée automatiquement seulement ; peut permettre de
  sortir de zones prévues fermées.
  Courbe d'XP : 40 / 80 / 120 / 250 / 700 puis 1350 (6→7).
- Quêtes des habitants (11) : testées automatiquement (accepter, tuer, examiner, dialogue) ; textes, récompenses et
  emplacements des PNJ à valider en jeu. Les PNJ « voyageur » partagent le même modèle (teinte différente).
- Zone 2 (terres de braise) : testée automatiquement (quête d'accès, faille, voyage, monstres, butin, carte, bestiaire),
  jamais jouée. À valider : difficulté (niveaux 20-40, dégâts de la lave), lisibilité des monstres CC0 (pas dans le style,
  attaques = celles du loup : pas d'attaque à distance), orientation de la limule, absence de récolte et de coffres
  en zone 2. Les ressources volcaniques servent au FUSIL D'ASSAUT (création + améliorations à la sphère de la braise).
- Fusil d'assaut (aventure) : testé automatiquement (forge, améliorations, ARME 1, sauvegarde), jamais joué. Coûts et
  stats (onglet Armes) à équilibrer ; pas d'aspect « usé » ni d'image 2D dédiée (icône w_rifle du mini-jeu).
- Donjons BAUGE / CHAMPIGNONNIÈRE / ANTRE DU LOUP et quête « Sauver les villageois » : testés automatiquement
  (entrée, salles, groupes, maîtres, renforts, mort scénarisée sans perte de réputation, fragments, recette, balles en
  argent ×2,5, sauvegarde), jamais joués. Durée des salles de la champignonnière (10 champignards niv. 16-26) et PV des
  maîtres à valider en jeu. Panoplies neutres et nouveaux critiques : testés automatiquement seulement.
- Le test de démarrage (`--quit-after`) ne charge pas la scène du monde : une erreur de script dans pois.gd / main.gd
  peut passer inaperçue. Toujours lancer aussi un test qui charge scenes/main.tscn en mode aventure.

- Bords de la zone 1 (arbre ancien, diablotin, spectre ; niveaux 30-60, 2 donjons) : jamais joués. À valider : style
  « mignon » des modèles Quaternius, difficulté (PV ~2 000 au niv. 30 à ~6 700 au niv. 60), forme des zones (bandes étroites à l'est, L au sud-est).

- Rangs : plafond 10 puis +5 par rang (max 35 au rang 6 LÉGENDE) ; paliers pistolet aux rangs 1/2/4/5 ; quête « Rallumer la flamme » (4 PNJ avec prérequis) puis FLAMME RANIMÉE (chat mousse niv. 20). Coûts provisoires, non testés en vraie partie. Monstres des bords jusqu'au niv. 60 > plafond 35 : à trancher.
- Menu pause : onglets QUÊTES / COMMANDES (tableau manette + clavier, pause_menu.gd CONTROLS) / OPTIONS.
- SUIVI + (menu pause > QUÊTES) : chemin doré vers l'objectif en cours d'une quête (scripts/guide.gd, Settings.quest_guide, sauvegarde progression/guidage_quete). Grande carte : contours + noms des zones, logo des entrées de donjons.
- Grande carte : icônes peintes (assets/ui/map, scripts/map_icons.gd), filtres par type (Settings.map_filters, sauvegarde progression/carte_filtres), titres peints des zones en transparence (rétrécissent au zoom), bordures de zone qui s'illuminent au survol + fiche de zone (niveau recommandé, monstres, donjon), cadres réutilisables UI.add_frame(control, "wood"|"gold", k, teinte).
- Mini-carte du HUD (monde ouvert) = vraie carte peinte (scripts/minimap_world.gd) avec les icônes / filtres de la grande carte, bordures de zones sans titres. Ressources propres à une zone : truffe noire (souille), herbe de lune (antre du loup), bois noueux (bois tordu), champignon luminescent (champignons) ; utilisées dans 3 équipements (ceinture de route, bottes de traque, anneau de racines). Non testé en vraie partie.
- Ambiances de zone (scripts/zone_mood.gd, clés mood.*) : nuit progressive dans la Combe des loups + forêt dense, brume verte + arbres morts au Bois tortueux, lumière violette + spores + champignons géants dans la zone aux champignons. À valider en jeu (performances sur Mac M1 : lumières des champignons géants).
- Monstres passifs / agressifs (scripts/aggro.gd, clés aggro.*), caresse 1 s annulable par TIR, capture de TOUS les monstres (hors boss / donjons), enclos refondu comme la récolte (AD.PETS : pen_lv, xp_res, xp_cap, ref_lv, stat, per_lv). Testé automatiquement, jamais joué : valeurs (chances, temps, bonus de compagnon) à revoir avec l'utilisateur.

## Ma demande

[À COMPLÉTER]
- Non testé en jeu par l'utilisateur : équipements multiples (le recyclage a été retiré : doublons vendus au marchand), nouvelle table de création, 6 nouvelles quêtes d'habitants, Ronceux capturables (enclos, compagnon). Lapin-luciole et hibou-boule (+ panoplie du crépuscule) ajoutés aussi. Meshy : 9 crédits restants. Animaux gentils validés restants (planche « Créatures retenues ») : chat mousse givré, escargot-champignon, grenouille-nénuphar, loutre-feuille (+ ceux du volcan) — toujours vérifier la planche avant de lancer un modèle.

- Dernier ajout (non testé par l'utilisateur) : monnaie GLANDOR (player.glandors), récompenses de quêtes relevées (ressources de monstre, potions, glandors), MARCHAND près de la sphère (shop.gd, merchant_menu.gd ; vend tout, achète seulement les ressources du tableau « shop » avec verrou de niveau), XP du bricoleur selon le niveau de l'objet. Réglages : onglet Marchand du classeur.

- Ajouts suivants (non testés par l'utilisateur) : quête de sphère « Le chant des sphères » (niveau 10 minimum, scripts/echo_quest.gd), 2e sphère de la forêt « Sphère des échos » (360 ; 600) au menu commun sauf l'arme, ONDE DE CHOC (création + améliorations s_range / s_reload / s_power aux rangs 3-6, crit 35 %). Puis emplacements ARME 1 / ARME 2 libres (arme ou filet dans chacun, player.hand_slot / held_net) et grille défilante des choix dans PERSONNAGE. Puis 3 emplacements de sauvegarde nommés (save_game.gd path/info/free_slot/last_slot, écran SAUVEGARDES du menu) et clavier à l'écran text_entry.gd (noms d'aventure et d'animaux, clavier + manette).
- Établi et étal du marchand : modèles CC0 KayKit (assets/kaykit_bits, assets/kaykit_medieval) posés dans homestead.gd (`_model`, `_tint`, `_solid`). Version plus détaillée possible seulement via Meshy (crédits à racheter, demander l'accord).
- Onde de choc (non testée par l'utilisateur) : 140 dégâts de base, PUISSANCE 20/30/40/50, munitions spéciales 10 par onde (bonus ×5), roue des munitions sur toutes les armes, chargeur propre à chaque arme (sauvegarde joueur/chargeurs).
- Godot 4.7.2 + sensation de jeu (non testé par l'utilisateur ; dernier commit avant : 30068ba, pour revenir en arrière) :
  interpolation physique (projet), caméra suivant la position interpolée (player.cam_rig / cam_fx), inertie, saut « coyote »
  et mémorisé, balancement de caméra, creux d'atterrissage, inclinaison, champ de vision en course, recul visuel
  de caméra (ressorts), retard de l'arme, pose de course, secousses lisses, flash d'impact (hit_flash.gd).
  Tout dans le classeur (clés feel.*). Visée : head.global_transform (jamais la caméra visuelle).


## Diagnostic « monstres figés et intouchables » (bug intermittent, cause non trouvée)
- `game/scripts/monster_diag.gd` : écrit dans `user://diagnostic_monstres.txt` (+ lignes « DIAG » dans la sortie Godot).
  - auto « TIR BLOQUÉ » : le rayon de tir touche autre chose qu'un monstre alors qu'un monstre hostile est sous le viseur (max 1 / 2 s) ;
  - auto « TIR SANS EFFET » : monstre touché mais PV inchangés (ou déjà mort) ;
  - F8 (mode monde) : état des 4 monstres hostiles les plus proches + ce qui bloque la ligne de vue.
- Écarté par tests : erreurs à la mort (41 monstres tués, 0 figé), index de niveau, filets, streaming, invulnérabilité, tir à bout portant.
- À retirer une fois la cause trouvée et corrigée.

## Tremblement de l'arme et des bras en marchant (corrigé)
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
- **Classeur restructuré** : onglets Carte (zones + apparitions + zone 2 + ambiances + coffres + lieux), Donjons (dont Ronceux alpha) ; plus d'onglets Zones/Coffres/Lieux/Compétences. Récolte = tableau large `harvest` (Métiers, repère colonne 40, colonnes J..M = déblocage, XP, rare, chance rare) ; caresses = `pet_caress` (Métiers) ; marchand = colonnes F/G du tableau `items`. Le convertisseur garde la compatibilité avec les anciens tableaux (job_harvest, job_pet, pet_harvest, shop) s'ils existent.
- Lumière : `light.sun_energy` (× éclairage direct soleil/lune, 0,92) en plus des réglages de halo/bloom.
- **Son** : audio_prefs.gd (bus Musique/Armes/Monde/Interface, user://options.cfg), curseurs dans Pause → OPTIONS. Fichiers assets/sfx/<nom>_N.wav (OpenArt text-to-sfx) remplacent les sons synthétisés de sfx.gd ; nouveaux noms « rifle » et « shock » (corne de brume). Sons des monstres : mob_voices.gd (pas, voix, apparitions, hurlements de loup audibles à 240 m ; volume selon la distance via unit_size ; classeur sfx.mob.*), fichiers mob_*.wav chargés par Sfx.ensure(). Son du pistolet au choix : pistol_cand_1..8.wav, Pause → OPTIONS → SON DU PISTOLET (options.cfg audio/pistol, défaut sfx.pistol_default). Récolte : taux d'obtention 100 % au niveau de déblocage.
- **Quête principale (quest.gd)** : 22 étapes ; 8 monter en puissance (gagner un niveau + répartir ses points, encart « LES 4 ÉLÉMENTS »), 9 capture chat mousse, 10 compagnon, 11 enclos, 12 pièce de la ronce (quest.prep_piece), 13-15 donjon/améliorations/réputation, 16 marchand, 17 habitants, 18 récolte, 19 loup, 20 chant des sphères, 21 zone 2 (niveau 50 + prérequis), 22 fin. Verrous : Prog.main_gate (quest.gate.<id>, quest.lvl.<id>), Settings.main_step. Sauvegarde v4 (v<4 : +1 dès l'étape 8 ; v2 : +3 dès l'étape 9).

- Caresses : verrou par niveau de RÉCOLTE (Jobs.can_pet), bonus 6 %/niveau, taux Jobs.pet_rate1/2 (même calcul et même affichage que les récoltes).
- Ronceux figés : corrigé (durée du vacillement fixe 0,35 s dans creature_bramble.shot).
- Tremblement de l'arme : non reproduit ; floor_constant_speed + effets réduits (feel.weapon_bob 0, cam_bob 0,015, sway 0,5). Si ça persiste : feel.cam_bob/sway à 0 pour isoler.
- **Potions de soin** : en combat (touché/tir < potion.combat_window s), délai potion.cooldown (3 s) entre deux potions ; décompte sur l'emplacement rapide (hud.quick_cd). player.gd : in_combat(), potion_wait().
- **XP de récolte** : par ressource obtenue (Jobs.gain_xp : XP × nombre + XP × rare_xp_mult × nombre de rares), récoltes et caresses.
- **XP du bricoleur** : formule du classeur (besoin du niveau de l'objet × part ; jobs.craft.eq_lo/eq_plateau/eq_hi/net/key/min). Trou d'équipements entre les niveaux 16 et 30.
- **Donjons** : menu d'entrée (dungeon_menu.gd) sur tous les donjons à clé ; MODE ANCESTRAL du Domaine de la ronce (clé key_ronce_anc = clé de ronce + écorce lunaire ascendante ; réglages dungeon.anc_* ; 2 maîtres niv. 15 ; loot_k = chance de base × 2). Ronceux niveaux 1-15 (8-15 réservés à l'ancestral). EAU = +2 % de butin / point.
