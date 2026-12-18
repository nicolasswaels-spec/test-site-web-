extends Node
## Quête guidée de l'aventure — CHAPITRE 1 : « Une stèle, une forêt ».
##  Étape 1 : consulter le livre aux abords de la stèle (validée en refermant le livre).
##  Étape 2 : récupérer 10 feuilles auprès des chats mousse (compteur ; le chat mousse le plus proche
##            est indiqué jusqu'à la première feuille).
##  Étape 3 : confectionner des potions de vie (2) à la stèle, puis en boire une depuis l'inventaire,
##            avec les boutons à utiliser mis en surbrillance.
##  Étape 4 : préparation au combat — 1. récolter de l'écorce lunaire (bouleau le plus proche indiqué),
##            2. fabriquer des balles en bois à la sphère (recette débloquée ici, boutons en surbrillance),
##            3. choisir les balles en bois (roue : maintenir R / X) ; récompense : réputation.
##  Étape 5 : vaincre une créature agressive (rien n'est indiqué : il faut explorer).
##  Étape 6 : défi « À bas les Ronceux » (5 Ronceux), puis le valider à la sphère (onglet DÉFIS).
##  Étape 7 : réputation au maximum puis passage au rang suivant (OFFRANDE : dons, passage de rang).
##  Étape 8 : monter en puissance — 1. gagner un niveau (le 1er rang débloque les niveaux), 2. répartir ses points
##            de caractéristiques (inventaire, PERSONNAGE, CARACTÉRISTIQUES) ; encart qui explique les 4 éléments.
##  (Les numéros ci-dessous sont décalés de +1 depuis la sauvegarde v4.)
##  Étape 9 : accepter une quête de la sphère (onglet QUÊTES, débloqué ici) : « Infiltrer le domaine des ronces »
##            (clé de ronce offerte) ; vaincre le maître du Domaine de la ronce (dungeon.gd), puis VALIDER à la
##            sphère (+réputation, +XP : onglet Quêtes du classeur).
##  Étape 8 (avant le donjon) : capturer un chat mousse — 1. fabriquer un filet de chanvre à la table de création
##            (BRICOLEUR), 2. l'équiper en ARME 2 (inventaire, PERSONNAGE), 3. le lancer sur un chat mousse.
##  Étape 9 : équiper le chat mousse en COMPAGNON (inventaire, ANIMAUX).
##  Étape 10 : capturer un 2e chat mousse et le mettre dans l'ENCLOS (près de la sphère).
##  Étape 11 : se préparer au combat — fabriquer une pièce de la panoplie de la ronce (quest.prep_piece : anneau de
##            ronce) à la table (BRICOLEUR), puis l'équiper ; récompense : réputation.
##  Étapes 12 à 14 : donjon (Infiltrer le domaine des ronces), amélioration d'arme, réputation niveau 5.
##  Étapes 15 à 17 (tour du jeu) : marchand (vendre + acheter), quêtes d'habitants (quest.npc_goal), RÉCOLTE niveau
##            quest.harvest_goal.
##  Étape 18 : « Sauver les villageois » (Grand méchant loup) ; étape 19 : « Le chant des sphères » (2e stèle, onde
##            de choc) ; étape 20 : « L'appel de la braise » (zone 2 : niveau quest.lvl.nq_zone2 = 50 + prérequis).
##            Ces quêtes n'apparaissent qu'à partir de leur étape (quest.gate.<id>, Prog.main_gate ; Settings.main_step).
##  Étape 21 : fin du chapitre 1.
##  Sauvegardes : v1 (avant la capture) +1 à partir de 8 ; v2 +3 à partir de 9 (compagnon, enclos, ronce insérés).
## Pendant les étapes 1 à 3 : un chemin lumineux au sol relie le joueur à la cible, et un losange
## flotte au-dessus d'elle. Progression sauvegardée (save_game.gd).

const UI = preload("res://scripts/ui.gd")
const Items = preload("res://scripts/items.gd")

const ChapterBanner = preload("res://scripts/chapter_banner.gd")
const CHAPTER_NUM := 1
const CHAPTER_NAME := "Une stèle, une forêt"
const AD = preload("res://scripts/adventure_data.gd")   # classeur de l'aventure, onglet Quêtes
const LEAVES_GOAL: int = int(AD.V["quest.leaves_goal"])
const POTIONS_GOAL: int = int(AD.V["quest.potions_goal"])
const BARK_GOAL: int = int(AD.V["quest.bark_goal"])
const PREP_REWARD: int = int(AD.V["quest.prep_reward"])
const CHALLENGE := "a_bas_ronceux"
const SIDE := "infiltrer_ronce"
const GOAL_RANK := 4            # étape 15 : niveau 5 de réputation (GARDIEN DES SPHÈRES, index 4)
const Prog = preload("res://scripts/progression.gd")
const NQ = preload("res://scripts/npc_quests.gd")
const Jobs = preload("res://scripts/jobs.gd")
const PATH_STEP := 1.4          # écart entre deux lumières du chemin (m)
const PATH_MAX := 110           # nombre max de lumières

var main
var p                           # joueur suivi (le premier)
var hud
var step := 1
var leaves := 0                 # étape 2 : feuilles récupérées pendant l'étape
var first_leaf := false
var crafted := 0                # étape 3 : potions confectionnées pendant l'étape
var intro_done := false
var sub := 0                    # sous-étape (étape 4)
var kills_start := 0            # étape 5 : Ronceux vaincus au début de l'étape
var cap_start := 0              # étape 8 : chats mousse capturés au début de l'étape
var _target_tree: Node3D = null

var _last_leaves := 0
var _last_potions := 0
var _book_was_open := false
var _target_moss: Node3D = null
var _retarget_t := 0.0
var _t := 0.0
var current_target: Variant = null   # position de la cible (carte)

# --- 3D : chemin lumineux + losange
var path_mm: MultiMeshInstance3D
var marker: Node3D
# --- interface (dans l'interface du joueur, par-dessus les menus)
var tracker: PanelContainer
var tr_step: Label
var _side_t := 0.0
var tr_side: Label          # quêtes secondaires suivies (quest_log.gd, menu pause : onglet QUÊTES)
var tr_main: Array[Control] = []   # bannière + séparateur + étape (masqués si la quête principale n'est plus suivie)
var intro: VBoxContainer
var hint: Label
var frames: Array[Panel] = []
var frame_targets: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # les menus mettent le jeu en pause
	p = main.players[0]
	hud = p.hud
	_last_leaves = p.moss_leaves
	_last_potions = p.potions
	Settings.main_step = step
	_build_3d()
	_build_ui()
	if intro_done:
		tracker.modulate.a = 1.0
		intro.visible = false
	else:
		_play_intro()
	_refresh_text()


# ------------------------------------------------------------------ construction

func _build_3d() -> void:
	path_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sp := SphereMesh.new()
	sp.radius = 0.11
	sp.height = 0.22
	sp.radial_segments = 8
	sp.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sp.material = m
	mm.mesh = sp
	mm.instance_count = PATH_MAX
	mm.visible_instance_count = 0
	path_mm.multimesh = mm
	path_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(path_mm)
	path_mm.top_level = true
	marker = Node3D.new()
	main.add_child(marker)
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color(1.0, 0.85, 0.35)
	for s in [1.0, -1.0]:
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0 if s > 0 else 0.32
		cm.bottom_radius = 0.32 if s > 0 else 0.0
		cm.height = 0.42
		cm.radial_segments = 4
		c.mesh = cm
		c.material_override = gold
		c.position.y = 0.21 * s
		marker.add_child(c)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.85, 0.4)
	li.light_energy = 1.2
	li.omni_range = 4.0
	marker.add_child(li)
	marker.visible = false


func _build_ui() -> void:
	var root: Control = hud.root
	# suivi de quête, à droite (sous la mini-carte)
	tracker = PanelContainer.new()
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := UI.box(Color(0.05, 0.04, 0.12, 0.62), 12, 18.0, 12.0)
	st.border_color = Color(1.0, 0.82, 0.4, 0.35)
	st.set_border_width_all(1)
	tracker.add_theme_stylebox_override("panel", st)
	tracker.anchor_left = 1.0
	tracker.anchor_right = 1.0
	tracker.offset_left = -380
	tracker.offset_right = -16
	tracker.offset_top = 250
	tracker.modulate.a = 0.0
	root.add_child(tracker)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	tracker.add_child(col)
	# même bannière que l'annonce, en petit
	col.add_child(ChapterBanner.make(CHAPTER_NUM, CHAPTER_NAME, 34.0))
	var sep := HSeparator.new()
	col.add_child(sep)
	tr_step = Label.new()
	tr_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr_step.custom_minimum_size = Vector2(340, 0)
	tr_step.add_theme_font_size_override("font_size", 17)
	tr_step.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	col.add_child(tr_step)
	tr_main = [col.get_child(0), sep, tr_step]
	tr_side = Label.new()
	tr_side.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr_side.custom_minimum_size = Vector2(340, 0)
	tr_side.add_theme_font_size_override("font_size", 16)
	tr_side.add_theme_color_override("font_color", Color(0.75, 1.0, 0.78))
	tr_side.visible = false
	col.add_child(tr_side)
	# titre de chapitre (grand, au centre en haut) au début d'une nouvelle partie
	intro = VBoxContainer.new()
	intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro.alignment = BoxContainer.ALIGNMENT_CENTER
	intro.anchor_left = 0.5
	intro.anchor_right = 0.5
	intro.anchor_top = 0.06
	intro.anchor_bottom = 0.06
	intro.offset_left = -760
	intro.offset_right = 760
	intro.modulate.a = 0.0
	root.add_child(intro)
	intro.add_child(ChapterBanner.make(CHAPTER_NUM, CHAPTER_NAME, 120.0))
	# phrase d'aide (bas de l'écran) et cadres de surbrillance : par-dessus les menus
	hint = Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -480
	hint.offset_right = 480
	hint.offset_top = -150
	hint.offset_bottom = -100
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	hint.add_theme_constant_override("outline_size", 10)
	hint.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.95))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := StyleBoxFlat.new()
	hb.bg_color = Color(0.04, 0.03, 0.1, 0.85)
	hb.set_corner_radius_all(10)
	hb.border_color = Color(1.0, 0.85, 0.35, 0.6)
	hb.set_border_width_all(2)
	hb.content_margin_left = 18
	hb.content_margin_right = 18
	hb.content_margin_top = 6
	hb.content_margin_bottom = 6
	hint.add_theme_stylebox_override("normal", hb)
	root.add_child(hint)
	for i in 4:   # jusqu'à 4 cadres (les 4 boutons + des caractéristiques)
		var f := Panel.new()
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fs := StyleBoxFlat.new()
		fs.bg_color = Color(1.0, 0.85, 0.3, 0.08)
		fs.border_color = Color(1.0, 0.85, 0.3)
		fs.set_border_width_all(4)
		fs.set_corner_radius_all(8)
		fs.shadow_color = Color(1.0, 0.8, 0.3, 0.5)
		fs.shadow_size = 14
		f.add_theme_stylebox_override("panel", fs)
		f.visible = false
		root.add_child(f)
		frames.append(f)


func _play_intro() -> void:
	intro.visible = true
	var tw := create_tween()
	tw.tween_property(intro, "modulate:a", 1.0, 1.2)
	tw.tween_interval(3.0)
	tw.tween_property(intro, "modulate:a", 0.0, 1.0)
	tw.tween_callback(func():
		intro.visible = false
		intro_done = true)
	tw.tween_property(tracker, "modulate:a", 1.0, 0.8)


# ------------------------------------------------------------------ logique

func _process(delta: float) -> void:
	if not is_instance_valid(p):
		return
	_t += delta
	_side_t -= delta
	if _side_t <= 0.0:   # suivi des quêtes secondaires (distance, objets) : rafraîchi deux fois par seconde
		_side_t = 0.5
		_refresh_text()
	var target: Variant = null
	var guide_hint := ""
	var hl: Array = []
	match step:
		1:
			target = main.book.global_position + Vector3(0, 2.0, 0) if main.book else null
			var open: bool = hud.book_panel != null and hud.book_panel.visible
			if _book_was_open and not open:
				_next()
			_book_was_open = open
		2:
			var gained: int = p.moss_leaves - _last_leaves
			if gained > 0:
				leaves = mini(LEAVES_GOAL, leaves + gained)
				first_leaf = true
				_refresh_text()
			if leaves >= LEAVES_GOAL:
				_next()
			elif not first_leaf:
				_retarget_t -= delta
				if _retarget_t <= 0.0 or not is_instance_valid(_target_moss) or not _target_moss.is_in_group("creature_pet"):
					_retarget_t = 1.0
					_target_moss = _nearest_moss()
				if is_instance_valid(_target_moss):
					target = _target_moss.global_position + Vector3(0, 1.8, 0)
		3:
			var made: int = p.potions - _last_potions
			var om = hud.world_orb_panel
			var ct = hud.craft_table_panel
			var inv = hud.inventory_panel
			if made > 0:
				crafted += made
				_refresh_text()
			if ct != null and ct.visible:
				# guide dans la table de création (onglet HERBORISTE)
				if crafted < POTIONS_GOAL:
					if ct.job_id() != "herb":
						guide_hint = "Ouvre l'onglet HERBORISTE (LB / RB)"
						hl = [ct.tab_button("herb")]
					elif ct.recipe.is_empty() or ct.recipe["id"] != "potion_heal":
						guide_hint = "Choisis la POTION DE SOIN"
						hl = [ct.recipe_button("potion_heal")]
					else:
						guide_hint = "Règle la quantité sur %d, puis FABRIQUER" % (POTIONS_GOAL - crafted)
						hl = [ct.craft_spin, ct.craft_make]
				else:
					guide_hint = "Potions prêtes ! Ferme la table"
					hl = [ct.craft_back_btn]
			elif in_orb_or(om):
				var g := _orb_leave(om)
				guide_hint = g[0] + " (les potions se fabriquent à la table de création)"
				hl = g[1]
			elif crafted < POTIONS_GOAL:
				if main.homestead:
					target = main.homestead.table_pos() + Vector3(0, 2.4, 0)
			elif inv != null and inv.visible:
				if made < 0:
					_next()          # potion bue : étape validée
				elif p.hp >= p.max_hp() or p.potions <= 0:
					_next()          # santé déjà au maximum : rien à soigner, on ne bloque pas
				elif inv.selected != "potion_heal":
					guide_hint = "Choisis la POTION DE SOIN"
					hl = [inv.slot_of("potion_heal")]
				else:
					guide_hint = "Clique sur UTILISER pour boire la potion"
					hl = [inv.use_b]
			else:
				guide_hint = "Appuie sur %s pour ouvrir l'inventaire" % ("I" if p.kbm else "Select")
		4:
			var om = hud.world_orb_panel
			var in_orb: bool = om != null and om.visible
			match sub:
				0:
					if p.bark_pieces >= BARK_GOAL:
						sub = 1
						Settings.unlocks["wood_bullet"] = true
						hud.flash_message("Recette débloquée : BALLES EN BOIS")
						Sfx.play("coin", -2.0, 1.4)
						_refresh_text()
					elif in_orb:
						var g := _orb_leave(om)
						guide_hint = g[0]
						hl = g[1]
					else:
						_retarget_t -= delta
						if _retarget_t <= 0.0 or not is_instance_valid(_target_tree) or not _target_tree.ready_now:
							_retarget_t = 1.0
							_target_tree = _nearest_tree()
						if is_instance_valid(_target_tree):
							target = _target_tree.global_position + Vector3(0, 8.5, 0)
						else:
							guide_hint = "Cherche un bouleau lunaire (arbre argenté) dans la forêt"
				1:
					if p.wood_bullets > 0 or p.mag_type == "wood":
						sub = 2
						_refresh_text()
					elif in_orb:
						if om.main_view.visible:
							guide_hint = "Ouvre CRÉATION"
							hl = [om.craft_btn]
						elif om.offer_view.visible:
							guide_hint = "Reviens en arrière"
							hl = [om.offer_back_btn]
						elif om.recipe.is_empty() or om.recipe["id"] != "wood_bullet":
							guide_hint = "Choisis les BALLES EN BOIS"
							hl = [om.recipe_button("wood_bullet")]
						else:
							guide_hint = "Puis FABRIQUER (1 écorce lunaire = 10 balles)"
							hl = [om.craft_make]
					else:
						target = main.orb.global_position + Vector3(0, 3.4, 0)
				2:
					if p.ammo_type == "wood":
						var got := Prog.add_rep(PREP_REWARD)
						_next()
						hud.flash_message("Préparation terminée !  +%d réputation" % got)
					elif in_orb:
						var g := _orb_leave(om)
						guide_hint = g[0]
						hl = g[1]
					elif hud.ammo_wheel_open():
						guide_hint = "Vise les BALLES EN BOIS et relâche"
					else:
						guide_hint = "Maintiens %s pour ouvrir la roue des munitions" % ("R" if p.kbm and GameInput.last_kind != "pad" else "X")
		5:
			if Settings.bramble_kills > kills_start:
				_next()
		6:
			var om = hud.world_orb_panel
			if Prog.challenge_claimed(CHALLENGE):
				_next()
			elif Prog.challenge_done(CHALLENGE):
				if hud.confirm_panel.visible:
					guide_hint = "Confirme la validation du défi"
					hl = [hud.confirm_panel.get_meta("first")]
				elif om != null and om.visible:
					if om.offer_view.visible:
						guide_hint = "Reviens en arrière"
						hl = [om.offer_back_btn]
					elif om.craft_view.visible:
						guide_hint = "Reviens en arrière"
						hl = [om.craft_back_btn]
					elif om.upgrade_view.visible:
						guide_hint = "Reviens en arrière"
						hl = [om.upg_back_btn]
					elif om.main_view.visible:
						guide_hint = "Ouvre les DÉFIS"
						hl = [om.tab_challenges]
					elif om.chal_cat != "permanent":
						guide_hint = "Ouvre les défis PERMANENTS"
						hl = [om.chal_perm_btn]
					else:
						guide_hint = "Clique sur VALIDER"
						hl = [om.chal_btns.get(CHALLENGE)]
				else:
					target = main.orb.global_position + Vector3(0, 3.4, 0)
					guide_hint = "Défi réussi : retourne à la sphère pour le valider"
			var pr := Prog.challenge_progress(CHALLENGE)
			if tr_step and not tr_step.text.contains("%d / %d" % [pr[0], pr[1]]):
				_refresh_text()
		7:
			var om = hud.world_orb_panel
			if Settings.rep_rank >= 1:
				_next()
			elif hud.confirm_panel.visible:
				guide_hint = "Confirme l'offrande"
				hl = [hud.confirm_panel.get_meta("first")]
			elif om != null and om.visible:
				if om.craft_view.visible:
					guide_hint = "Reviens en arrière"
					hl = [om.craft_back_btn]
				elif om.main_view.visible:
					guide_hint = "Ouvre OFFRANDE"
					hl = [om.offer_btn]
				elif Prog.rank_full():
					if om.rankup_btn != null and not om.rankup_btn.disabled:
						guide_hint = "Passe au rang supérieur"
						hl = [om.rankup_btn]
					else:
						guide_hint = "Il te manque des ressources pour l'offrande de passage"
				else:
					guide_hint = "Fais des dons pour remplir ta réputation (%d / %d)" % [Settings.reputation, Prog.rep_max()]
					for id in om.donate_btns:
						if not om.donate_btns[id].disabled:
							hl = [om.donate_btns[id]]
							break
			else:
				target = main.orb.global_position + Vector3(0, 3.4, 0)
			if tr_step and _last_rep != Settings.reputation:
				_refresh_text()
		8:
			# monter en puissance : 1. gagner un niveau (débloqué par le 1er rang), 2. répartir ses points
			var inv = hud.inventory_panel
			var cp = inv.get("char_page") if inv != null else null
			if sub == 0:
				if Prog.points_total() > 0:
					sub = 1
					Sfx.play("win", -6.0, 1.3)
					hud.show_notice("NIVEAU %d !  Chaque niveau te donne des points de caractéristiques :\ninventaire, PERSONNAGE, CARACTÉRISTIQUES." % Prog.level(), 8.0)
					_refresh_text()
				else:
					var li := Prog.level_info()
					guide_hint = "Terrasse des créatures pour gagner de l'expérience (%d / %d XP)" % [int(li[1]), int(li[2])] if not hud.menu_open() else ""
			elif Prog.points_spent() > 0 and _pending_ok(cp):
				_next()
				hud.flash_message("Points répartis : tu es plus fort !")
			elif hud.confirm_panel.visible:
				guide_hint = "Confirme la répartition"
				hl = [hud.confirm_panel.get_meta("first")]
			elif inv != null and inv.visible:
				if inv.page != 1:
					guide_hint = "Ouvre l'onglet PERSONNAGE (LB / RB)"
					hl = [inv.tab_btns[1]]
				elif cp and cp.visible and cp.cur_tab != 1:
					guide_hint = "Ouvre CARACTÉRISTIQUES"
					hl = [cp.tab_stats2] if cp.tab_stats2 and cp.tab_stats2.is_visible_in_tree() else [cp.tab_stats]
				elif cp and cp._pending_total() <= 0:
					guide_hint = "Choisis un élément et appuie sur +  (l'encart à droite explique chacun)"
					for id in ["fire", "earth", "air", "water"]:
						if not (cp.rows[id]["plus"] as Button).disabled:
							hl.append(cp.rows[id]["plus"])
				elif cp:
					guide_hint = "Clique sur VALIDER (tu peux encore ajuster avec −)"
					hl = [cp.validate_b]
			else:
				guide_hint = "Appuie sur %s pour ouvrir l'inventaire" % ("I" if p.kbm else "Select")
			_show_stats_tuto(sub == 1 and inv != null and inv.visible and cp != null and cp.visible and cp.cur_tab == 1)
		9:
			var ct = hud.craft_table_panel
			var om = hud.world_orb_panel
			var nets: int = Items.count(p, "net_basic") + Items.count(p, "net_fine")
			if int(Settings.captures.get("moss", 0)) > cap_start:
				_next()
			else:
				if sub == 0 and nets > 0:
					sub = 1
					_refresh_text()
				if sub == 1 and p.equipped_net() != "":
					sub = 2
					_refresh_text()
				if sub > 0 and nets <= 0:   # plus de filet sans capture : en refabriquer
					sub = 0
					_refresh_text()
				match sub:
					0:
						if ct != null and ct.visible:
							if ct.job_id() != "craft":
								guide_hint = "Ouvre l'onglet BRICOLEUR (LB / RB)"
								hl = [ct.tab_button("craft")]
							elif ct.recipe.is_empty() or ct.recipe["id"] != "net_basic":
								guide_hint = "Choisis le FILET DE CHANVRE"
								hl = [ct.recipe_button("net_basic")]
							elif ct.craft_make.disabled:
								guide_hint = "Il te faut 2 écorces lunaires et 3 feuilles de chat mousse"
							else:
								guide_hint = "FABRIQUER (plusieurs filets : plus de chances)"
								hl = [ct.craft_spin, ct.craft_make]
						elif in_orb_or(om):
							var g := _orb_leave(om)
							guide_hint = g[0]
							hl = g[1]
						elif main.homestead:
							target = main.homestead.table_pos() + Vector3(0, 2.4, 0)
					1:
						var inv = hud.inventory_panel
						if ct != null and ct.visible:
							guide_hint = "Filet fabriqué ! Ferme la table"
							hl = [ct.craft_back_btn]
						elif inv != null and inv.visible:
							guide_hint = "Onglet PERSONNAGE (LB / RB), case ARME 2 (ou ARME 1), puis choisis le filet"
							var cp = inv.get("char_page")
							if cp and cp.visible and cp.cur_tab != 0:
								hl = [cp.tab_equip2]
							elif cp and cp.visible and cp.slot_btns.has("weapon2"):
								hl = [cp.slot_btns["weapon2"]]
						else:
							guide_hint = "Appuie sur %s pour ouvrir l'inventaire" % ("I" if p.kbm else "Select")
					2:
						if hud.inventory_panel != null and hud.inventory_panel.visible:
							guide_hint = "Ferme l'inventaire"
						elif not p.net_held:
							guide_hint = "Prends le filet en main : %s" % (str(p.net_slot()) if p.kbm else "Y")
						else:
							guide_hint = "Lance le filet (tir) sur un chat mousse"
						_retarget_t -= delta
						if _retarget_t <= 0.0 or not is_instance_valid(_target_moss) or not _target_moss.is_in_group("capturable"):
							_retarget_t = 1.0
							_target_moss = _nearest_capturable()
						if is_instance_valid(_target_moss):
							target = _target_moss.global_position + Vector3(0, 1.8, 0)
		10:
			if Settings.companion >= 0:
				_next()
			else:
				var gh := _guide_pet_tab("Choisis ton chat mousse", "ÉQUIPER EN COMPAGNON")
				guide_hint = gh[0]
				hl = gh[1]
		11:
			var pm = hud.get("pen_panel")
			if not Settings.pen.is_empty():
				_next()
			elif sub == 0:
				if _free_pet() >= 0:
					sub = 1
					_refresh_text()
				else:
					var nets: int = Items.count(p, "net_basic") + Items.count(p, "net_fine")
					if nets <= 0:
						guide_hint = "Plus de filet : fabriques-en un à la table de création (BRICOLEUR)"
						if main.homestead:
							target = main.homestead.table_pos() + Vector3(0, 2.4, 0)
					else:
						guide_hint = "Capture un autre chat mousse (filet : Y / %s, puis tir)" % str(p.net_slot())
						_retarget_t -= delta
						if _retarget_t <= 0.0 or not is_instance_valid(_target_moss) or not _target_moss.is_in_group("capturable"):
							_retarget_t = 1.0
							_target_moss = _nearest_capturable()
						if is_instance_valid(_target_moss):
							target = _target_moss.global_position + Vector3(0, 1.8, 0)
			else:
				if _free_pet() < 0 and Settings.pen.is_empty():
					sub = 0
					_refresh_text()
				elif pm != null and pm.visible:
					guide_hint = "Choisis un chat mousse dans la liste : il prend une place de l'enclos"
					for c in pm.list_box.get_children():
						if c is Button:
							hl = [c]
							break
				elif main.homestead:
					target = main.homestead.pen_pos() + Vector3(0, 2.4, 0)
					guide_hint = "Va à l'enclos, près de la sphère (E / X)"
		12:
			var ct = hud.craft_table_panel
			var om = hud.world_orb_panel
			var piece := String(AD.V.get("quest.prep_piece", "eq_ronce_ring"))
			if _ronce_equipped():
				var got := Prog.add_rep(PREP_REWARD)
				_next()
				hud.flash_message("Paré pour le Domaine des ronces !  +%d réputation" % got)
			elif sub == 0:
				if _ronce_owned():
					sub = 1
					_refresh_text()
				elif ct != null and ct.visible:
					if ct.job_id() != "craft":
						guide_hint = "Ouvre l'onglet BRICOLEUR (LB / RB)"
						hl = [ct.tab_button("craft")]
					elif ct.recipe.is_empty() or ct.recipe["id"] != piece:
						guide_hint = "Choisis l'%s (panoplie de la ronce)" % String(Items.LIST.get(piece, {}).get("name", piece))
						hl = [ct.recipe_button(piece)]
					elif ct.craft_make.disabled:
						guide_hint = _missing_text(piece)
					else:
						guide_hint = "FABRIQUER"
						hl = [ct.craft_make]
				elif in_orb_or(om):
					var g := _orb_leave(om)
					guide_hint = g[0]
					hl = g[1]
				elif main.homestead:
					target = main.homestead.table_pos() + Vector3(0, 2.4, 0)
			else:
				var inv = hud.inventory_panel
				if ct != null and ct.visible:
					guide_hint = "Ferme la table"
					hl = [ct.craft_back_btn]
				elif not load("res://scripts/equipment.gd").can_equip(piece):
					guide_hint = "Il faut être niveau %d pour porter cette pièce : gagne encore un peu d'expérience" % int(AD.EQUIPMENT.get(piece, {}).get("req", 1))
				elif inv != null and inv.visible:
					var slot := String(AD.EQUIPMENT.get(piece, {}).get("slot", "ring"))
					guide_hint = "Onglet PERSONNAGE (LB / RB), case %s, puis choisis la pièce de la ronce" % slot.to_upper()
					var cp = inv.get("char_page")
					if inv.page != 1:
						hl = [inv.tab_btns[1]]
					elif cp and cp.visible and cp.cur_tab != 0:
						hl = [cp.tab_equip2]
					elif cp and cp.visible and cp.slot_btns.has(slot):
						hl = [cp.slot_btns[slot]]
				else:
					guide_hint = "Appuie sur %s pour ouvrir l'inventaire" % ("I" if p.kbm else "Select")
		13:
			var om = hud.world_orb_panel
			var st := Prog.side_state(SIDE)
			var dctl = main.get("dungeon_ctl")
			var in_dungeon: bool = dctl != null and dctl.active
			if st == "claimed":
				_next()
			elif st == "active":
				if in_orb_or(om):
					var g := _orb_leave(om)
					guide_hint = g[0]
					hl = g[1]
				elif not in_dungeon and dctl:
					target = dctl.entrance("ronce") + Vector3(0, 5.2, 0)
			else:
				# à accepter, ou à valider (maître vaincu)
				if in_orb_or(om):
					if om.offer_view.visible:
						guide_hint = "Reviens en arrière"
						hl = [om.offer_back_btn]
					elif om.craft_view.visible:
						guide_hint = "Reviens en arrière"
						hl = [om.craft_back_btn]
					elif not om.quest_view.visible:
						guide_hint = "Ouvre le menu QUÊTES"
						hl = [om.tab_quests]
					else:
						guide_hint = "Accepte la quête « Infiltrer le domaine des ronces »" if st == "" else "Clique sur VALIDER"
						hl = [om.side_btns.get(SIDE)]
				elif not in_dungeon:
					target = main.orb.global_position + Vector3(0, 3.4, 0)
					if st == "done":
						guide_hint = "Maître vaincu : retourne à la sphère pour valider la quête"
		14:
			var om = hud.world_orb_panel
			var brs := Prog.tier1_branches()
			if Prog.tier1_done() >= brs.size():
				_next()
			elif hud.confirm_panel.visible:
				guide_hint = "Confirme l'amélioration"
				hl = [hud.confirm_panel.get_meta("first")]
			elif in_orb_or(om):
				if om.offer_view.visible:
					guide_hint = "Reviens en arrière"
					hl = [om.offer_back_btn]
				elif om.craft_view.visible:
					guide_hint = "Reviens en arrière"
					hl = [om.craft_back_btn]
				elif om.main_view.visible:
					guide_hint = "Ouvre AMÉLIORATIONS"
					hl = [om.upg_btn]
				elif om.upgrade_view.visible:
					hl = []
					for b in brs:
						if Prog.upgrade_level(b) < 1 and om.upg_cards.has(b):
							var bb: Button = om.upg_cards[b]["buy"]
							if not bb.disabled:
								hl = [bb]
								break
					if hl.is_empty():
						var lk := ""
						for b in brs:
							if Prog.upgrade_level(b) < 1:
								lk = Prog.upgrade_lock(Prog.upgrade_next(b))
								if lk != "":
									break
						guide_hint = lk if lk != "" else "Il te manque des ressources : regarde le coût de chaque pièce"
					else:
						guide_hint = "Clique sur AMÉLIORER"
			else:
				target = main.orb.global_position + Vector3(0, 3.4, 0)
		15:
			var om = hud.world_orb_panel
			if Prog.rank() >= GOAL_RANK:
				_next()
			elif not Prog.rank_full():
				if in_orb_or(om):
					guide_hint = "Gagne de la réputation : monstres, défis, quêtes, dons (OFFRANDE)"
			elif hud.confirm_panel.visible:
				guide_hint = "Confirme l'offrande"
				hl = [hud.confirm_panel.get_meta("first")]
			elif in_orb_or(om):
				if om.craft_view.visible:
					guide_hint = "Reviens en arrière"
					hl = [om.craft_back_btn]
				elif om.upgrade_view.visible:
					guide_hint = "Reviens en arrière"
					hl = [om.upg_back_btn]
				elif om.main_view.visible:
					guide_hint = "Ouvre OFFRANDE"
					hl = [om.offer_btn]
				elif om.rankup_btn != null and not om.rankup_btn.disabled:
					guide_hint = "Passe au rang supérieur"
					hl = [om.rankup_btn]
				else:
					guide_hint = "Il te manque des ressources pour l'offrande de passage"
			else:
				target = main.orb.global_position + Vector3(0, 3.4, 0)
				guide_hint = "Réputation au maximum : fais l'offrande de passage à la sphère"
	match step:
		16:
			var mp = hud.get("merchant_panel")
			var sold := int(Settings.counters.get("sold", 0))
			var bought := int(Settings.counters.get("bought", 0))
			if sold > 0 and bought > 0:
				_next()
			elif mp != null and mp.visible:
				if sold <= 0:
					guide_hint = "Onglet VENDRE : choisis un objet en trop (ressource, équipement en double...) et vends-le"
					hl = [mp.tab_sell] if mp.mode != "sell" else [mp.act_btn]
				else:
					guide_hint = "Onglet ACHETER : achète une ressource (elles se débloquent avec ton niveau)"
					hl = [mp.tab_buy] if mp.mode != "buy" else [mp.act_btn]
			elif main.homestead and main.homestead.get("merchant"):
				target = main.homestead.merchant.global_position + Vector3(0, 3.0, 0)
				guide_hint = "Le marchand est à son étal, près de la sphère (E / X)"
		17:
			if _npc_claimed() >= int(AD.V["quest.npc_goal"]):
				_next()
			else:
				var nq := _nearest_npc_quest()
				if not nq.is_empty() and hud.menu_open() == false:
					target = NQ.npc_pos(nq) + Vector3(0, 3.2, 0)
		18:
			if Jobs.level("harvest") >= int(AD.V["quest.harvest_goal"]):
				_next()
		19:
			var st := Prog.side_state("nq_loup")
			if st == "claimed":
				_next()
			elif st == "":
				var d := NQ.def("nq_loup")
				if not d.is_empty() and not hud.menu_open():
					target = NQ.npc_pos(d) + Vector3(0, 3.2, 0)
		20:
			if Prog.side_state("echos_spheres") == "claimed":
				_next()
			elif Prog.side_state("echos_spheres") == "" and Prog.level() >= int(Prog.side_def("echos_spheres").get("min_lv", 0)) and not hud.menu_open():
				target = main.orb.global_position + Vector3(0, 3.4, 0)
		21:
			var st := Prog.side_state("nq_zone2")
			if st == "claimed" or st == "done" or Settings.zone2_unlocked:
				_next()
			elif st == "" and NQ.rank_ok(NQ.def("nq_zone2")) and not hud.menu_open():
				target = NQ.npc_pos(NQ.def("nq_zone2")) + Vector3(0, 3.2, 0)
	if step != 8 and tuto != null and tuto.visible:
		tuto.visible = false
	_last_rep = Settings.reputation
	if step >= 4:
		_txt_t -= delta
		if _txt_t <= 0.0:
			_txt_t = 0.5
			_refresh_text()
	# interface DÉFIS ouverte alors que l'étape demande autre chose dans la sphère : en sortir
	var omc = hud.world_orb_panel
	if step != 6 and not hl.is_empty() and omc != null and omc.visible and omc.chal_view.visible and not hud.confirm_panel.visible:
		guide_hint = "Reviens en arrière"
		hl = [omc.chal_back_btn]
	_last_leaves = p.moss_leaves
	_last_potions = p.potions
	_update_path(target)
	_update_hint(guide_hint, hl)



var _last_rep := -1
var _txt_t := 0.0


## « INFILTRER LE DOMAINE DES RONCES » -> « Infiltrer le domaine des ronces ».
func _sentence(t: String) -> String:
	var l := t.to_lower()
	return l.substr(0, 1).to_upper() + l.substr(1)


func in_orb_or(om) -> bool:
	return om != null and om.visible


## Dans le menu de la sphère alors qu'il n'y a rien à y faire : en sortir.
func _orb_leave(om) -> Array:
	if om.craft_view.visible:
		return ["Reviens en arrière", [om.craft_back_btn]]
	if om.offer_view.visible:
		return ["Reviens en arrière", [om.offer_back_btn]]
	if om.upgrade_view.visible:
		return ["Reviens en arrière", [om.upg_back_btn]]
	if om.chal_view.visible:
		return ["Reviens en arrière", [om.chal_back_btn]]
	return ["Quitte la stèle", [om.close_btn]]


func _nearest_tree() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for h in get_tree().get_nodes_in_group("harvest"):
		if h.kind != "bark" or not h.ready_now:
			continue
		var d: float = (h as Node3D).global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			best = h
	return best


## Début d'une étape (une seule fois).
func _enter_step() -> void:
	match step:
		5:
			kills_start = Settings.bramble_kills
		9:
			cap_start = int(Settings.captures.get("moss", 0))
		6:
			Prog.unlock_challenge(CHALLENGE)


func _next() -> void:
	step += 1
	Settings.main_step = step
	Settings.counters["quests"] = int(Settings.counters.get("quests", 0)) + 1   # défi AVENTURIER (étapes de la quête principale)
	sub = 0
	_enter_step()
	_book_was_open = false
	_target_moss = null
	leaves = 0
	first_leaf = false
	crafted = 0
	Sfx.play("coin", -2.0, 1.4)
	if hud:
		hud.flash_message("Étape terminée !")
	_refresh_text()
	if main.has_method("save_now"):
		main.save_now()


func _refresh_text() -> void:
	if tr_step == null:
		return
	var QL = load("res://scripts/quest_log.gd")
	var main_on: bool = QL.tracked("main")
	for c in tr_main:
		c.visible = main_on
	var side: String = QL.tracker_text(p)
	tr_side.text = ("\n" if main_on else "") + side if side != "" else ""
	tr_side.visible = side != ""
	tracker.visible = main_on or side != ""
	match step:
		1:
			tr_step.text = "Étape 1 : consulter le livre aux abords de la stèle"
		2:
			tr_step.text = "Étape 2 : récupérer des feuilles auprès des chats mousse   %d / %d" % [leaves, LEAVES_GOAL]
		3:
			tr_step.text = "Étape 3 : confectionner des potions de vie à la table de création (près de la sphère) afin de récupérer votre santé   %d / %d" % [mini(crafted, POTIONS_GOAL), POTIONS_GOAL]
		4:
			var lines := ["Étape 4 : préparation au combat",
				"%s 1. Récolter de l'écorce lunaire   %d / %d" % ["✔" if sub > 0 else "▸", mini(p.bark_pieces, BARK_GOAL) if sub == 0 else BARK_GOAL, BARK_GOAL],
				"%s 2. Fabriquer des munitions en bois à la sphère" % ("✔" if sub > 1 else ("▸" if sub == 1 else "·")),
				"%s 3. Choisir les munitions en bois" % ("▸" if sub == 2 else "·")]
			tr_step.text = "\n".join(lines)
		5:
			tr_step.text = "Étape 5 : explore les environs, trouve des créatures agressives et terrasse-les pour gagner de l'expérience et de la réputation"
		6:
			var pr := Prog.challenge_progress(CHALLENGE)
			tr_step.text = "Étape 6 : un défi pour de la réputation\nLa sphère te met au défi : « À bas les Ronceux »   %d / %d" % [pr[0], pr[1]]
			if pr[0] >= pr[1]:
				tr_step.text += "\nRetourne à la sphère pour valider le défi"
		7:
			tr_step.text = "Étape 7 : une réputation grandissante\nRemplis ta réputation (%d / %d) puis fais l'offrande de passage à la sphère" % [Settings.reputation, Prog.rep_max()]
		8:
			var lines := ["Étape 8 : monter en puissance",
				"Ton nouveau rang débloque les niveaux d'expérience. Chaque niveau donne des points de caractéristiques à placer dans ton personnage.",
				"%s 1. Gagner un niveau   %s" % ["✔" if sub > 0 else "▸", ("niveau %d" % Prog.level()) if sub > 0 else ("%d / %d XP" % [int(Prog.level_info()[1]), int(Prog.level_info()[2])])],
				"%s 2. Répartir ses points : inventaire, PERSONNAGE, CARACTÉRISTIQUES" % ("▸" if sub == 1 else "·")]
			if sub == 1:
				lines.append("   Feu : PV · Terre : dégâts · Air : dégâts critiques · Eau : butin")
			tr_step.text = "\n".join(lines)
		9:
			var lines := ["Étape 9 : un compagnon de la forêt",
				"%s 1. Fabriquer un filet de chanvre à la table de création (bricoleur)" % ("✔" if sub > 0 else "▸"),
				"%s 2. L'équiper en ARME 2 (inventaire, PERSONNAGE)" % ("✔" if sub > 1 else ("▸" if sub == 1 else "·")),
				"%s 3. Capturer un chat mousse avec le filet (Y / 2, puis tir)" % ("▸" if sub == 2 else "·")]
			tr_step.text = "\n".join(lines)
		10:
			tr_step.text = "Étape 10 : un compagnon fidèle\nTon chat mousse peut te suivre : inventaire, onglet ANIMAUX, choisis-le puis ÉQUIPER EN COMPAGNON. Il gagne de l'expérience avec toi et te donne un bonus (PV pour le chat mousse)."
		11:
			var lines := ["Étape 11 : l'enclos",
				"%s 1. Capturer un autre chat mousse" % ("✔" if sub > 0 else "▸"),
				"%s 2. Le mettre dans l'enclos, près de la sphère (E / X) : il y produira des feuilles, à récupérer dans le coffre de l'enclos" % ("▸" if sub == 1 else "·")]
			tr_step.text = "\n".join(lines)
		12:
			var piece := String(AD.V.get("quest.prep_piece", "eq_ronce_ring"))
			var lines := ["Étape 12 : se préparer au combat",
				"Avant d'affronter le Domaine des ronces, forge-toi une première pièce d'équipement.",
				"%s 1. Fabriquer l'%s à la table de création (BRICOLEUR) — %s" % ["✔" if sub > 0 else "▸", String(Items.LIST.get(piece, {}).get("name", piece)), _cost_text(piece)],
				"%s 2. L'équiper : inventaire, PERSONNAGE" % ("▸" if sub == 1 else "·")]
			tr_step.text = "\n".join(lines)
		13:
			var st := Prog.side_state(SIDE)
			var d := Prog.side_def(SIDE)
			if st == "":
				tr_step.text = "Étape 13 : accepter une quête de la sphère\nL'onglet QUÊTES de la sphère est débloqué"
			else:
				tr_step.text = "Étape 13 : %s\n%s %s" % [_sentence(String(d.get("name", ""))), "✔" if st != "active" else "▸", d.get("goal", "")]
				var dctl = main.get("dungeon_ctl")
				if st == "active" and dctl and dctl.active and dctl.did == "ronce":
					tr_step.text += "\n" + dctl.status_text()
				if st == "done":
					tr_step.text += "\n▸ Retourne à la sphère pour valider la quête (+%d réputation, +%d XP)" % [int(d["rep"]), int(d["xp"])]
		14:
			tr_step.text = "Étape 14 : amélioration d'arme\nÀ la sphère (AMÉLIORATIONS), améliore toutes les pièces du pistolet au niveau 1   %d / %d" % [Prog.tier1_done(), Prog.tier1_branches().size()]
		15:
			tr_step.text = "Étape 15 : une réputation remarquable\nAtteins le niveau %d de réputation (%s)\nNiveau %d / %d  ·  réputation %d / %d" % [GOAL_RANK + 1, AD.REPUTATION[GOAL_RANK][0], Prog.rank() + 1, GOAL_RANK + 1, Settings.reputation, Prog.rep_max()]
			if Prog.rank_full():
				tr_step.text += "\n▸ Réputation au maximum : offrande de passage à la sphère"
		16:
			var sold := int(Settings.counters.get("sold", 0)) > 0
			var bought := int(Settings.counters.get("bought", 0)) > 0
			tr_step.text = "Étape 16 : le marchand\nÀ son étal près de la sphère, il rachète tout contre des GLANDORS et vend des ressources.\n%s Vendre un objet\n%s Acheter une ressource" % ["✔" if sold else "▸", "✔" if bought else ("▸" if sold else "·")]
		17:
			tr_step.text = "Étape 17 : les habitants de la forêt\nDes habitants ont besoin d'aide : cherche les « ! » sur la carte (M) et valide leurs quêtes   %d / %d" % [mini(_npc_claimed(), int(AD.V["quest.npc_goal"])), int(AD.V["quest.npc_goal"])]
		18:
			tr_step.text = "Étape 18 : les métiers\nRécolte arbres, fleurs et rochers pour monter ton métier de RÉCOLTE (inventaire, onglet MÉTIERS) : chaque niveau débloque de nouvelles ressources et augmente tes chances.\nRÉCOLTE niveau %d / %d" % [Jobs.level("harvest"), int(AD.V["quest.harvest_goal"])]
		19:
			var st := Prog.side_state("nq_loup")
			tr_step.text = "Étape 19 : le Grand méchant loup\nBertille, au hameau des collines, a besoin de toi : un loup énorme terrorise les villageois.\n%s « Sauver les villageois »%s" % ["▸", "" if st == "" else ("  (acceptée)" if st == "active" else "  (à rendre)")]
		20:
			var lv := int(Prog.side_def("echos_spheres").get("min_lv", 0))
			var st := Prog.side_state("echos_spheres")
			tr_step.text = "Étape 20 : le chant des sphères\nLa sphère n'est pas seule : suis l'écho jusqu'à la deuxième stèle et forges-y l'ONDE DE CHOC (quête de la sphère, onglet QUÊTES)."
			if st == "" and Prog.level() < lv:
				tr_step.text += "\n▸ Atteins le niveau %d (tu es niveau %d)" % [lv, Prog.level()]
		21:
			var need := int(AD.V["quest.lvl.nq_zone2"])
			var d := NQ.def("nq_zone2")
			var miss: Array = NQ.missing_prereqs(d) if not d.is_empty() else []
			var lines := ["Étape 21 : l'appel de la braise", "Une deuxième sphère s'éveille dans une terre de feu. La Gardienne, à la stèle, t'y enverra quand tu seras prêt :",
				"%s Niveau %d   (%d / %d)" % ["✔" if Prog.level() >= need else "▸", need, mini(Prog.level(), need), need],
				"%s Réputation : %s" % ["✔" if Prog.rank() >= NQ.rank_index(d) else "▸", String(d.get("rank", ""))]]
			for q in d.get("prereq", []):
				lines.append("%s « %s »" % ["✔" if Prog.quest_ok(String(q)) else "▸", _sentence(String(Prog.side_def(String(q)).get("name", q)))])
			tr_step.text = "\n".join(lines)
		22:
			tr_step.text = "Fin du chapitre 1 : la forêt te connaît, Gardien. La suite de l'histoire arrive bientôt."
		_:
			tr_step.text = "Étape à venir"


## Étape 8 : rien en attente dans la page des caractéristiques (répartition confirmée).
func _pending_ok(cp) -> bool:
	return cp == null or cp._pending_total() <= 0


var tuto: PanelContainer = null

## Encart d'explication des caractéristiques (étape 8), à gauche de l'écran, par-dessus l'inventaire.
## Valeurs lues dans le classeur (AD.STATS, stats.crit_base, stats.crit_mult).
func _show_stats_tuto(on: bool) -> void:
	if not on:
		if tuto != null:
			tuto.visible = false
		return
	if tuto == null:
		tuto = PanelContainer.new()
		tuto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := UI.box(Color(0.05, 0.04, 0.12, 0.99), 14, 18.0, 14.0)
		st.border_color = Color(1.0, 0.82, 0.4, 0.7)
		st.set_border_width_all(2)
		tuto.add_theme_stylebox_override("panel", st)
		# Par-dessus le panneau de droite (« TOUTES MES CARACTÉRISTIQUES », informatif) : la colonne des
		# éléments et ses boutons + / − restent visibles.
		tuto.anchor_left = 0.5
		tuto.anchor_right = 0.5
		tuto.anchor_top = 0.5
		tuto.anchor_bottom = 0.5
		tuto.offset_left = 10
		tuto.offset_right = 10 + 580
		tuto.offset_top = -205
		hud.root.add_child(tuto)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		tuto.add_child(col)
		var t := Label.new()
		t.text = "LES 4 ÉLÉMENTS"
		t.add_theme_font_size_override("font_size", 24)
		t.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
		col.add_child(t)
		var colors := {"fire": Color(1.0, 0.5, 0.35), "earth": Color(0.75, 0.6, 0.35), "air": Color(0.65, 0.9, 1.0), "water": Color(0.45, 0.7, 1.0)}
		var what := {"fire": "PV maximum : tu encaisses plus de coups avant de tomber.",
			"earth": "Dégâts de toutes tes armes.",
			"air": "Dégâts des COUPS CRITIQUES.",
			"water": "Chance de butin : plus de ressources (communes et rares) sur les monstres, les récoltes et les caresses."}
		for d in AD.STATS:
			var id := String(d["id"])
			var l := Label.new()
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(370, 0)
			l.add_theme_font_size_override("font_size", 17)
			l.add_theme_color_override("font_color", colors.get(id, Color.WHITE))
			l.text = "%s (%s) : %s\n   %s par palier." % [String(d["element"]).to_upper(), String(d["name"]), what.get(id, ""), String(d["desc"])]
			col.add_child(l)
		var c := Label.new()
		c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.custom_minimum_size = Vector2(370, 0)
		c.add_theme_font_size_override("font_size", 16)
		c.add_theme_color_override("font_color", Color(0.85, 0.88, 0.95))
		c.text = "COUP CRITIQUE : chaque tir a %d %% de chance (plus avec certains équipements) d'être critique : il inflige alors %d %% des dégâts. L'AIR augmente ce bonus : avec +10 %%, un critique fait %d %%.\nLes paliers coûtent de plus en plus de points ; une fois validés, les points ne se retirent plus (sauf potion de réinitialisation)." % [
			int(round(float(AD.V["stats.crit_base"]) * 100.0)), int(round(float(AD.V["stats.crit_mult"]) * 100.0)), int(round(float(AD.V["stats.crit_mult"]) * 1.1 * 100.0))]
		col.add_child(c)
	tuto.visible = true


## Premier animal capturé qui n'est ni compagnon ni dans l'enclos (-1 : aucun).
func _free_pet() -> int:
	for pt in Settings.pets:
		var id := int(pt["id"])
		if id != Settings.companion and not Settings.pen.has(id):
			return id
	return -1


## Guide dans l'onglet ANIMAUX de l'inventaire : [texte, contrôles à mettre en évidence].
func _guide_pet_tab(pick_text: String, action: String) -> Array:
	var inv = hud.inventory_panel
	if inv == null or not inv.visible:
		return ["Appuie sur %s pour ouvrir l'inventaire" % ("I" if p.kbm else "Select"), []]
	if inv.page != 3:
		return ["Ouvre l'onglet ANIMAUX (LB / RB)", [inv.tab_btns[3]]]
	var pp = inv.pets_page
	if Settings.pets.is_empty():
		return ["Aucun animal : capture un chat mousse", []]
	var k := 0
	for i in Settings.pets.size():
		if String(Settings.pets[i]["sp"]) == "moss":
			k = i
			break
	if pp.sel != int(Settings.pets[k]["id"]):
		return [pick_text, [pp.cells[k]]]
	return ["Clique sur " + action, [pp.d_comp]]


func _ronce_owned() -> bool:
	for id in AD.EQUIPMENT:
		if String(AD.EQUIPMENT[id].get("set", "")) == "ronce" and Items.count(p, id) > 0:
			return true
	return false


func _ronce_equipped() -> bool:
	for slot in Settings.equipped:
		var id := String(Settings.equipped[slot])
		if AD.EQUIPMENT.has(id) and String(AD.EQUIPMENT[id].get("set", "")) == "ronce":
			return true
	return false


## « 6 ronces, 4 feuilles de chat mousse (tu en as 3 / 6...) » pour une recette.
func _cost_text(id: String) -> String:
	for r in AD.RECIPES:
		if r["id"] == id:
			var parts := []
			for k in r["cost"]:
				parts.append("%s ×%d (tu en as %d)" % [String(Items.LIST.get(k, {}).get("name", k)).to_lower(), int(r["cost"][k]), Items.count(p, k)])
			return ", ".join(parts)
	return ""


func _missing_text(id: String) -> String:
	for r in AD.RECIPES:
		if r["id"] == id:
			var miss := []
			for k in r["cost"]:
				if Items.count(p, k) < int(r["cost"][k]):
					miss.append("%s ×%d" % [String(Items.LIST.get(k, {}).get("name", k)).to_lower(), int(r["cost"][k]) - Items.count(p, k)])
			var jl := int(r.get("job_lv", 1))
			if Jobs.level("craft") < jl:
				return "BRICOLEUR niveau %d requis : fabrique d'autres objets (filets...) pour monter" % jl
			if not miss.is_empty():
				return "Il te manque : " + ", ".join(miss) + " (ronces : sur les Ronceux)"
	return "Il te manque des ingrédients"


## Quêtes d'habitants validées (toutes).
func _npc_claimed() -> int:
	var n := 0
	for d in AD.NPC_QUESTS:
		if Prog.side_state(String(d["id"])) == "claimed":
			n += 1
	return n


## Quête d'habitant disponible ou à rendre la plus proche (étape 16).
func _nearest_npc_quest() -> Dictionary:
	var best := {}
	var bd := INF
	for d in AD.NPC_QUESTS:
		var mk := NQ.marker(d, p)
		if mk != "!" and mk != "?":
			continue
		var dist: float = NQ.npc_pos(d).distance_to(p.global_position)
		if dist < bd:
			bd = dist
			best = d
	return best


## Chat mousse capturable le plus proche (étape 8).
func _nearest_capturable() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for c in get_tree().get_nodes_in_group("capturable"):
		if c.get("species") != "moss" or c.get("dead") == true:
			continue
		var d: float = (c as Node3D).global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			best = c
	return best


func _nearest_moss() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for c in get_tree().get_nodes_in_group("creature_pet"):
		var d: float = (c as Node3D).global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			best = c
	return best


## Chemin lumineux : des lumières posées au sol entre le joueur et la cible, avec une vague
## qui avance vers la cible ; le losange flotte au-dessus de la cible.
func _update_path(target: Variant) -> void:
	current_target = target
	var mm := path_mm.multimesh
	if target == null:
		mm.visible_instance_count = 0
		marker.visible = false
		return
	var tgt: Vector3 = target
	marker.visible = true
	marker.global_position = tgt + Vector3(0, sin(_t * 2.5) * 0.15, 0)
	marker.rotation.y = _t * 1.5
	var a: Vector3 = p.global_position
	var flat := Vector2(tgt.x - a.x, tgt.z - a.z)
	var dist := flat.length()
	var n := mini(PATH_MAX, int(dist / PATH_STEP))
	var dir := flat.normalized()
	var k := 0
	for i in n:
		var d := 1.5 + i * PATH_STEP
		if d > dist - 1.0:
			break
		var x := a.x + dir.x * d
		var z := a.z + dir.y * d
		var y: float = main.stream.ground_y(x, z) + 0.18
		mm.set_instance_transform(k, Transform3D(Basis(), Vector3(x, y, z)))
		var wave := 0.5 + 0.5 * sin(i * 0.45 - _t * 6.0)
		mm.set_instance_color(k, Color(1.0, 0.85 + 0.1 * wave, 0.45, 0.35 + 0.6 * wave))
		k += 1
	mm.visible_instance_count = k


## Phrase d'aide + cadres dorés pulsants autour des éléments d'interface à utiliser.
func _update_hint(text: String, controls: Array) -> void:
	hint.text = text
	hint.visible = text != ""
	# dans un menu : suivi masqué, aide en haut de l'écran (le bas est occupé par les boutons)
	var in_menu: bool = hud.menu_open()
	tracker.visible = not in_menu
	intro.visible = not in_menu and not intro_done
	if in_menu:
		hint.anchor_top = 0.0
		hint.anchor_bottom = 0.0
		hint.offset_top = 6
		hint.offset_bottom = 50
	else:
		hint.anchor_top = 1.0
		hint.anchor_bottom = 1.0
		hint.offset_top = -150
		hint.offset_bottom = -100
	for i in frames.size():
		var f := frames[i]
		var c: Control = controls[i] if i < controls.size() else null
		if c != null and is_instance_valid(c) and c.is_visible_in_tree():
			var r := c.get_global_rect().grow(6)
			f.global_position = r.position
			f.size = r.size
			f.visible = true
			f.modulate.a = 0.6 + 0.4 * sin(_t * 6.0)
		else:
			f.visible = false


# ------------------------------------------------------------------ sauvegarde

func to_dict() -> Dictionary:
	return {"step": step, "sub": sub, "kills_start": kills_start, "leaves": leaves, "first_leaf": first_leaf, "crafted": crafted,
		"intro": intro_done or step > 1, "cap_start": cap_start, "v": 4}


func from_dict(d: Dictionary) -> void:
	step = int(d.get("step", 1))
	if int(d.get("v", 1)) < 2 and step >= 8:   # sauvegarde d'avant l'étape de capture : donjon 8 -> 9, etc.
		step += 1
	if int(d.get("v", 1)) < 3 and step >= 9:   # v3 : compagnon, enclos, panoplie de la ronce insérés avant le donjon (9 -> 12...)
		step += 3
	if int(d.get("v", 1)) < 4 and step >= 8:   # v4 : étape « niveau + caractéristiques » insérée en 8 (8 -> 9...)
		step += 1
	Settings.main_step = step
	cap_start = int(d.get("cap_start", 0))
	sub = int(d.get("sub", 0))
	kills_start = int(d.get("kills_start", Settings.bramble_kills))
	leaves = int(d.get("leaves", 0))
	first_leaf = bool(d.get("first_leaf", false))
	crafted = int(d.get("crafted", 0))
	intro_done = bool(d.get("intro", false))
