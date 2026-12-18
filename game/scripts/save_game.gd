extends RefCounted
## Sauvegarde de l'aventure (monde ouvert) dans user://aventure.cfg :
## position et orientation du joueur, PV, vies, feuilles de chat mousse, réputation, expérience,
## chats mousse tués, repère de la carte, lieux découverts.
## Écrite automatiquement (toutes les AUTOSAVE s, en quittant vers le menu, en lançant la défense,
## à la fermeture du jeu) ; relue par « CONTINUER L'AVENTURE » dans le menu.
## Le monde lui-même n'a pas besoin d'être sauvegardé : il est toujours généré à l'identique.

const PATH := "user://aventure.cfg"      # emplacement 1 (nom d'origine : les anciennes sauvegardes y restent)
const SLOTS := 3
const LAST := "user://sauvegardes.cfg"   # dernier emplacement joué (CONTINUER L'AVENTURE)
const Items = preload("res://scripts/items.gd")
const VERSION := 1
const AUTOSAVE := 20.0


## Fichier d'un emplacement (1 à 3) ; sans argument : l'emplacement en cours (Settings.save_slot).
static func path(slot := 0) -> String:
	if slot <= 0:
		slot = Settings.save_slot
	return PATH if slot <= 1 else "user://aventure_%d.cfg" % slot


## Une sauvegarde existe-t-elle (dans cet emplacement ; sans argument : dans au moins un) ?
static func exists(slot := 0) -> bool:
	if slot > 0:
		return FileAccess.file_exists(path(slot))
	for s in range(1, SLOTS + 1):
		if FileAccess.file_exists(path(s)):
			return true
	return false


## Premier emplacement libre (0 : les trois sont pris).
static func free_slot() -> int:
	for s in range(1, SLOTS + 1):
		if not exists(s):
			return s
	return 0


## Résumé d'un emplacement pour l'écran des sauvegardes : {nom, niveau, rang, date} ({} si vide).
static func info(slot: int) -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(path(slot)) != OK:
		return {}
	return {"nom": String(cf.get_value("meta", "nom", "Aventure %d" % slot)), "niveau": int(cf.get_value("meta", "niveau", 1)),
		"rang": String(cf.get_value("meta", "rang", "")), "date": String(cf.get_value("meta", "date", ""))}


static func delete(slot: int) -> void:
	if exists(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path(slot)))


## Dernier emplacement joué (s'il existe encore), sinon le premier occupé ; 0 : aucune sauvegarde.
static func last_slot() -> int:
	var cf := ConfigFile.new()
	if cf.load(LAST) == OK:
		var s := int(cf.get_value("sauvegardes", "dernier", 0))
		if s > 0 and exists(s):
			return s
	for s in range(1, SLOTS + 1):
		if exists(s):
			return s
	return 0


static func set_last(slot: int) -> void:
	var cf := ConfigFile.new()
	cf.set_value("sauvegardes", "dernier", slot)
	cf.save(LAST)


static func save(main) -> void:
	if main == null or main.players.is_empty():
		return
	var p = main.players[0]
	var cf := ConfigFile.new()
	cf.set_value("meta", "version", VERSION)
	cf.set_value("meta", "date", Time.get_datetime_string_from_system(false, true))
	cf.set_value("meta", "nom", Settings.save_name if Settings.save_name != "" else "Aventure %d" % Settings.save_slot)
	var Prog = load("res://scripts/progression.gd")
	cf.set_value("meta", "niveau", Prog.level())
	var AD = load("res://scripts/adventure_data.gd")
	var r: int = clampi(Prog.rank(), 0, AD.REPUTATION.size() - 1)
	cf.set_value("meta", "rang", String(AD.REPUTATION[r][0]))
	# dans le donjon : on reprendra devant son entrée
	var dctl = main.get("dungeon_ctl")
	cf.set_value("joueur", "position", dctl.exit_spot() if dctl and dctl.active else p.global_position)
	cf.set_value("joueur", "yaw", p.rotation.y)
	cf.set_value("joueur", "pitch", p.head.rotation.x)
	cf.set_value("joueur", "pv", p.hp)
	cf.set_value("joueur", "vies", p.lives)
	cf.set_value("joueur", "munition", p.ammo_type)
	cf.set_value("joueur", "chargeur", [p.mag_type, p.ammo])
	cf.set_value("joueur", "chargeurs", p.mag_state())   # chargeur de chaque arme (pistolet, fusil)
	for id in Items.LIST:   # toutes les ressources de l'aventure
		if Items.LIST[id]["prop"] != "":
			cf.set_value("ressources", Items.LIST[id]["prop"], p.get(Items.LIST[id]["prop"]))
	cf.set_value("ressources", "butin", p.loot)
	cf.set_value("progression", "recoltes", main.harvested)
	cf.set_value("progression", "reputation", Settings.reputation)
	cf.set_value("progression", "xp", Settings.xp)
	cf.set_value("progression", "rang", Settings.rep_rank)
	cf.set_value("progression", "reserve", Settings.rep_reserve)
	cf.set_value("progression", "ronceux_vaincus", Settings.bramble_kills)
	cf.set_value("progression", "defis", Settings.challenges)
	cf.set_value("progression", "compteurs", Settings.counters)
	cf.set_value("progression", "debloque", Settings.unlocks)
	cf.set_value("progression", "caracteristiques", Settings.stat_points)
	cf.set_value("progression", "ameliorations", Settings.weapon_upg)
	cf.set_value("progression", "quetes_finies", Settings.quests_done)
	cf.set_value("progression", "resurrection_active", Settings.revive_on)
	cf.set_value("progression", "equipement_porte", Settings.equipped)
	cf.set_value("progression", "equipement_niveaux", Settings.equip_prog)
	cf.set_value("progression", "equipement_exemplaires", Settings.equip_spares)
	cf.set_value("progression", "quetes_secondaires", Settings.side_quests)
	cf.set_value("progression", "zone2_debloquee", Settings.zone2_unlocked)
	cf.set_value("progression", "suivi_quetes", Settings.quest_track)
	cf.set_value("progression", "guidage_quete", Settings.quest_guide)
	cf.set_value("progression", "carte_filtres", Settings.map_filters)
	cf.set_value("progression", "donjon_course", Settings.dungeon_run)
	cf.set_value("progression", "donjons_courses", Settings.dungeon_runs)
	cf.set_value("progression", "surpopulation", Settings.overpop)
	cf.set_value("progression", "antre_retour", Settings.lair_respawn)
	cf.set_value("progression", "emplacement_rapide", Settings.quick_slot)
	cf.set_value("progression", "metiers", Settings.jobs)
	cf.set_value("progression", "animaux", Settings.pets)
	cf.set_value("progression", "animal_suivant", Settings.pet_next)
	cf.set_value("progression", "pistolet_ranime", Settings.pistol_flame)
	cf.set_value("progression", "compagnon", Settings.companion)
	cf.set_value("progression", "enclos", Settings.pen)
	cf.set_value("progression", "coffre_enclos", Settings.pen_chest)
	cf.set_value("progression", "arme2", Settings.weapon2)
	cf.set_value("progression", "fusil_assaut", Settings.rifle_owned)
	cf.set_value("progression", "arme1", Settings.weapon1)
	cf.set_value("progression", "onde_de_choc", Settings.shock_owned)
	cf.set_value("progression", "sphere_echos", Settings.echo_awake)
	cf.set_value("progression", "captures", Settings.captures)
	cf.set_value("progression", "chats_mousse_tues", Settings.moss_kills)
	cf.set_value("progression", "repere", main.waypoint)
	cf.set_value("progression", "lieux", main.discovered.keys())
	if main.quest:
		cf.set_value("quete", "etat", main.quest.to_dict())
	cf.save(path())
	set_last(Settings.save_slot)


static func load_data() -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(path()) != OK:
		return {}
	var d := {}
	for sec in cf.get_sections():
		for k in cf.get_section_keys(sec):
			d[sec + "/" + k] = cf.get_value(sec, k)
	return d


## Applique une sauvegarde au monde qui vient d'être créé.
static func apply(main) -> bool:
	var d := load_data()
	if d.is_empty() or main.players.is_empty():
		return false
	var p = main.players[0]
	var pos: Vector3 = d.get("joueur/position", p.global_position)
	main.stream.preload_around(pos)          # le terrain doit exister sous les pieds
	pos.y = maxf(pos.y, main.stream.ground_y(pos.x, pos.z) + 0.3)
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.rotation.y = d.get("joueur/yaw", p.rotation.y)
	p.head.rotation.x = d.get("joueur/pitch", 0.0)
	p.hp = d.get("joueur/pv", p.hp)
	p.lives = d.get("joueur/vies", p.lives)
	p.ammo_type = d.get("joueur/munition", "base")
	var mg: Array = d.get("joueur/chargeur", ["base", p.ammo])
	p.mag_type = mg[0]
	p.ammo = mg[1]
	for id in Items.LIST:
		var prop: String = Items.LIST[id]["prop"]
		if prop != "":
			p.set(prop, d.get("ressources/" + prop, 0))
	p.loot = d.get("ressources/butin", {})
	main.harvested = d.get("progression/recoltes", {})
	Settings.reputation = d.get("progression/reputation", 0)
	Settings.xp = d.get("progression/xp", 0)
	Settings.rep_rank = d.get("progression/rang", 0)
	Settings.rep_reserve = d.get("progression/reserve", 0)
	Settings.bramble_kills = d.get("progression/ronceux_vaincus", 0)
	Settings.challenges = d.get("progression/defis", {})
	Settings.counters = d.get("progression/compteurs", {})
	Settings.unlocks = d.get("progression/debloque", {})
	Settings.stat_points = d.get("progression/caracteristiques", {})
	Settings.weapon_upg = d.get("progression/ameliorations", {})
	Settings.quests_done = d.get("progression/quetes_finies", {})
	Settings.revive_on = d.get("progression/resurrection_active", true)
	Settings.equipped = d.get("progression/equipement_porte", {})
	Settings.equip_prog = d.get("progression/equipement_niveaux", {})
	Settings.equip_spares = d.get("progression/equipement_exemplaires", {})
	load("res://scripts/equipment.gd").enforce_levels()   # niveau requis (sauvegardes d'avant)
	Settings.side_quests = d.get("progression/quetes_secondaires", {})
	Settings.zone2_unlocked = d.get("progression/zone2_debloquee", false)
	Settings.quest_track = d.get("progression/suivi_quetes", {})
	Settings.quest_guide = String(d.get("progression/guidage_quete", ""))
	Settings.map_filters = d.get("progression/carte_filtres", {})
	Settings.dungeon_run = d.get("progression/donjon_course", {})
	Settings.dungeon_runs = d.get("progression/donjons_courses", {})
	Settings.overpop = d.get("progression/surpopulation", {})
	Settings.lair_respawn = float(d.get("progression/antre_retour", 0.0))
	Settings.quick_slot = d.get("progression/emplacement_rapide", "")
	Settings.jobs = d.get("progression/metiers", {})
	Settings.pets = d.get("progression/animaux", [])
	Settings.pet_next = d.get("progression/animal_suivant", 1)
	Settings.pistol_flame = bool(d.get("progression/pistolet_ranime", false))
	Settings.companion = d.get("progression/compagnon", -1)
	Settings.pen = d.get("progression/enclos", [])
	Settings.pen_chest = d.get("progression/coffre_enclos", {})
	Settings.weapon2 = d.get("progression/arme2", "")
	Settings.rifle_owned = d.get("progression/fusil_assaut", false)
	Settings.weapon1 = d.get("progression/arme1", "pistol")
	Settings.shock_owned = d.get("progression/onde_de_choc", false)
	Settings.echo_awake = d.get("progression/sphere_echos", false)
	var keep_ammo: int = p.ammo
	p.refresh_explore_gun()          # ARME 1 de la sauvegarde (pistolet usé ou fusil d'assaut)
	if d.has("joueur/chargeurs"):
		p.restore_mag_state(d["joueur/chargeurs"])
	else:   # anciennes sauvegardes : seul le chargeur de l'arme en main
		p.ammo = mini(keep_ammo, p.gun_mag(p.weapon))
		p.mag_type = p.ammo_type if p.weapon == 5 else String(mg[0])   # 5 : W.SHOCK
	Settings.captures = d.get("progression/captures", {})
	Settings.moss_kills = d.get("progression/chats_mousse_tues", 0)
	main.waypoint = d.get("progression/repere", null)
	for id in d.get("progression/lieux", []):
		main.discovered[id] = true
	if main.quest and d.has("quete/etat"):
		main.quest.from_dict(d["quete/etat"])
	return true
