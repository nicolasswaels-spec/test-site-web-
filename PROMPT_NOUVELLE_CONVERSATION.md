# Prompt pour reprendre « Zone Zéro » dans une nouvelle conversation

Copier tout le bloc ci-dessous comme premier message.

---

Je développe « Zone Zéro », un jeu Godot 4.3 (je joue sous Godot 4.7.2, Mac M1 8 Go, manette Xbox) : un monde ouvert
d'aventure (forêt, stèle/sphère, quêtes, monstres, donjon, métiers, équipements) + un ancien mode défense.
Dépôt : nicolasswaels-spec/test-site-web-, branche `claude/godot-fortnite-game-yp1r6h`, projet dans `game/`.

AVANT TOUTE CHOSE : lis `RECAP_PROJET.md` à la racine (organisation du code, systèmes, réglages, historique,
conventions). Ne relis pas tout le code : cherche (grep) seulement les fichiers utiles à ma demande.

Règles de travail :
- Réponds en français, sois franc et objectif : corrige-moi si je me trompe, signale les failles de mes idées.
- Après chaque modification : commit + push sur la branche, et termine ta réponse par le lien
  https://github.com/nicolasswaels-spec/test-site-web-/archive/refs/heads/claude/godot-fortnite-game-yp1r6h.zip
- Montre-moi les rendus (captures) avec SendUserFile.
- Tout réglage de l'aventure doit être modifiable dans le classeur `equilibrage/aventure_zone_zero.xlsx` :
  modifier le générateur `game/tools/make_adventure_xlsx.py`, puis depuis `game/` :
  `python3 tools/make_adventure_xlsx.py ../equilibrage/aventure_zone_zero.xlsx` et
  `python3 tools/xlsx_to_adventure.py ../equilibrage/aventure_zone_zero.xlsx scripts/adventure_data.gd`
  (toujours les deux). Le jeu lit `scripts/adventure_data.gd` (AD.V["clé"], tableaux AD.*).
- Visuels : crédits OpenArt utilisables librement (projet « Zone Zéro », modèle nano-banana-pro en image2image avec
  une icône existante comme référence, fond blanc puis détourage). Crédits Meshy (3D) faibles : demande-moi avant.
- Actions sensibles en jeu : boîte de confirmation (hud.confirm / hud.choice).
- Godot pour tester : il n'est pas installé dans un nouvel environnement. Télécharge Godot 4.3 stable Linux
  (github.com/godotengine/godot/releases, Godot_v4.3-stable_linux.x86_64.zip) dans le dossier temporaire.
  Tests sans affichage : `godot --headless --path game -s test.gd` (script `extends SceneTree`, scène
  res://scenes/main.tscn avec Settings.world_mode = true, Settings.load_save = false ; joueur = main.players[0]).
  Captures : `xvfb-run -a -s "-screen 0 1600x900x24" godot --path game -s shot.gd --resolution 1600x900`
  (VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json si présent ; rendu lent : lancer en arrière-plan, peu d'images).
  Lancer `--import` après avoir ajouté des images.

Points en suspens / à trancher :
- Métier RÉCOLTE : le minerai de braise ne se récolte qu'au niveau 10 (~63 récoltes) alors qu'il est demandé tôt
  (passage VOYAGEUR, MANIEMENT 1, balles en argent) : baisser son niveau de déblocage ou ces coûts.
- Récompenses des niveaux de réputation 3 et 4 : à définir. Étape 11 de la quête principale : à venir.
- Coûts provisoires (passages de rang, métiers, grande potion) ; potions de réinitialisation sans recette.
- Sanglier : bond du coup de défenses et charge guidée pas encore testés en jeu par moi.

Ma demande : [À COMPLÉTER]
