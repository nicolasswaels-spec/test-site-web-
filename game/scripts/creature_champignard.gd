extends Node3D
## Champignard (aventure) : champignon corrompu, toujours en groupe (3 à 5), dans la zone aux champignons.
## Classeur, onglet Monstres (« CHAMPIGNARD ») : réglages champi.*, niveaux AD.CHAMPI_LEVELS (1 à 20).
## Niveau : 20 au sanctuaire de la Sphère Rouge, 1 à l'entrée de la zone (zones.gd level_t), posé par
## world_stream.gd. Les petits sont rapides et fragiles ; les gros, lents, encaissent et frappent fort.
##
## Comportement :
##  - au repos, à moitié enterré (on le prend pour un champignon) ; il surgit quand on approche (wake_r) ;
##  - un champignard qui nous voit, ou qu'on touche, alerte tout son groupe ;
##  - Coup de chapeau : il recule, puis bondit tête la première (corps à corps) ;
##  - Spore lancée : boule de spores en cloche (esquivable), à moyenne distance ;
##  - Nuage toxique : il secoue son chapeau (on le voit venir) puis libère un nuage qui brûle autour de lui ;
##  - Ronde mycélienne (attaque de groupe) : au moins ring_min membres à portée se figent et canalisent ;
##    des filaments les relient à un anneau de mycélium qui grandit sous le joueur pendant ring_time, puis
##    explose. Dégâts = ring_dmg × (somme des × dégâts des participants encore en vie) × (1 + ring_bonus ×
##    (participants − 1)) : en tuer pendant la canalisation la réduit, sortir de l'anneau l'évite.
## Modèle Meshy sans squelette : animation faite en code (dandinement, sauts, écrasement, secousses).

const MODEL := "res://assets/creatures/champignard.glb"
const Mats = preload("res://scripts/mats.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Aggro = preload("res://scripts/aggro.gd")
const Prog = preload("res://scripts/progression.gd")
const Variants = preload("res://scripts/variants.gd")
const BrambleScript = preload("res://scripts/creature_bramble.gd")   # cercle d'avertissement (Spikes) réutilisé
const MODEL_YAW := PI      # le modèle Meshy regarde vers +Z : on le tourne vers l'avant (-Z)

const WAKE_R: float = AD.V["champi.wake_r"]
const AGGRO_R: float = AD.V["champi.aggro_r"]
const LEASH_R: float = AD.V["champi.leash_r"]
const WALK: float = AD.V["champi.walk"]
const RUN: float = AD.V["champi.run"]
const BONK_DMG: float = AD.V["champi.bonk_dmg"]
const BONK_RANGE: float = AD.V["champi.bonk_range"]
const SPORE_DMG: float = AD.V["champi.spore_dmg"]
const SPORE_SPEED: float = AD.V["champi.spore_speed"]
const SPORE_MIN: float = AD.V["champi.spore_min"]
const SPORE_MAX: float = AD.V["champi.spore_max"]
const SPORE_LEAD: float = AD.V["champi.spore_lead"]
const BONK_WINDUP: float = AD.V["champi.bonk_windup"]
const BONK_TIME: float = AD.V["champi.bonk_time"]
const CLOUD_WINDUP: float = AD.V["champi.cloud_windup"]
const CLOUD_DPS: float = AD.V["champi.cloud_dps"]
const CLOUD_R: float = AD.V["champi.cloud_r"]
const CLOUD_TIME: float = AD.V["champi.cloud_time"]
const CLOUD_CD: float = AD.V["champi.cloud_cd"]
const RING_DMG: float = AD.V["champi.ring_dmg"]
const RING_BONUS: float = AD.V["champi.ring_bonus"]
const RING_MIN: int = int(AD.V["champi.ring_min"])
const RING_TIME: float = AD.V["champi.ring_time"]
const RING_R: float = AD.V["champi.ring_r"]
const RING_JOIN_R: float = AD.V["champi.ring_join_r"]
const RING_CD: float = AD.V["champi.ring_cd"]
const MAX_LEVEL := 40   # = AD.CHAMPI_LEVELS.size() (Bois tortueux)
const SPORE_COL := Color(0.75, 0.3, 1.0)

## Fiche affichée quand on le vise (hud.gd).
var display_name: String = AD.V["champi.name"]
var hostile := true
var loot_k := 1.0               # donjon ancestral : chance de base du butin × (dungeon.anc_loot_mult)
var level := 1
var max_hp := 30.0
var hp := 30.0
var dead := false
## Maître de donjon (dungeon.gd) : posés avant add_child.
signal slain
var boss_scale := 1.0
var boss_hp := 1.0
var boss_name := ""
var invulnerable := false      # tirs sans effet (Grand méchant loup, 1re rencontre)
var immune_hits := 0

var stream
var home := Vector3.ZERO
var species := "champi"   # capture au filet (nets.gd, pets.gd)
var no_passive := false   # donjon : toujours agressif (aggro.gd)
var group: Dictionary = {}   # partagé par le groupe : {members, alert, foe, ring_cd, ring}
var rng := RandomNumberGenerator.new()
var size := 0.55
var dmg_k := 1.0
var spd_k := 1.0
var model: Node3D
var pivot: Node3D            # porte le modèle : animation en code
var body: StaticBody3D
var glow: OmniLight3D
var state := "dormant"
var t := 0.0
var anim_t := 0.0
var yaw := 0.0
var speed := 0.0
var target := Vector3.ZERO
var foe: Node3D = null
var hit_done := false
var cloud_cd := 4.0
var spore_cd := 2.0
var lunge_from := Vector3.ZERO
var lunge_to := Vector3.ZERO
var bury := 1.0
var hunting := false     # poursuit un chat mousse (pas un joueur)
var variant := 0         # 1 CHAMPIGNARD (spore, nuage, ronde) · 2 AZUR (gerbe de spores, bond écrasant) · 3 ROUILLE (pluie de spores, ronde) ; 0 = tirée
var slam_cd := 5.0
var air_h := 0.0         # hauteur du bond écrasant
var rain_cd := 4.0
var hunt_check := 0.0              # 1 = à moitié enterré, 0 = debout


func _ready() -> void:
	add_to_group("creature_hostile")
	if boss_name == "":
		add_to_group("capturable")   # filet de capture (nets.gd) : sauf boss (et monstres de donjon, dungeon.gd)
	rng.seed = hash(home) + 77
	level = clampi(level, 1, MAX_LEVEL)
	if variant <= 0:
		variant = Variants.pick("champi", rng)
	display_name = Variants.vname("champi", variant)
	var lv: Dictionary = AD.CHAMPI_LEVELS[level - 1]
	max_hp = float(lv["hp"])
	hp = max_hp
	dmg_k = float(lv["dmg"])
	spd_k = float(lv["speed"])
	size = float(lv["size"]) * rng.randf_range(0.93, 1.07)
	if boss_scale != 1.0 or boss_hp != 1.0 or boss_name != "":
		size *= boss_scale
		max_hp *= boss_hp
		hp = max_hp
		if boss_name != "":
			display_name = boss_name
	pivot = Node3D.new()
	add_child(pivot)
	if ResourceLoader.exists(MODEL):
		model = (load(MODEL) as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(model, MODEL)
		model.rotation.y = MODEL_YAW
		pivot.add_child(model)
		Variants.tint(model, Variants.color("champi", variant))
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_end = 110.0
	pivot.scale = Vector3.ONE * size
	yaw = rng.randf() * TAU
	# corps touchable (couche 4) : capsule à sa taille (le chapeau = la tête)
	body = StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.set_meta("creature", self)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36 * size
	cap.height = 1.0 * size
	cs.shape = cap
	cs.position.y = 0.5 * size
	body.add_child(cs)
	add_child(body)
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.35, 0.3)
	glow.light_energy = 0.0
	glow.visible = false
	glow.omni_range = 2.0 + size * 1.5
	glow.position.y = 0.85 * size
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 40.0
	glow.distance_fade_length = 15.0
	add_child(glow)
	t = rng.randf_range(0.0, 2.0)
	if not group.has("members"):
		group["members"] = []
		group["alert"] = false
		group["foe"] = null
		group["ring_cd"] = 5.0   # première ronde tôt dans le combat
		group["ring"] = null
	(group["members"] as Array).append(self)


func _ground(p: Vector3) -> float:
	return stream.ground_y(p.x, p.z)


func _closest_player() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for p in stream.targets:
		if is_instance_valid(p) and not p.dead:
			var d: float = (p as Node3D).global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = p
	return best


func _members() -> Array:
	var out: Array = []
	for m in group.get("members", []):
		if is_instance_valid(m) and not m.dead:
			out.append(m)
	return out


## Alerte tout le groupe : chacun se réveille et poursuit le joueur.
func _alert(pl: Node3D) -> void:
	group["alert"] = true
	group["foe"] = pl
	for m in _members():
		if m.state in ["dormant", "wake", "wander", "idle"]:
			m.foe = pl
			if m.state == "dormant":
				m._wake()
			else:
				m.state = "chase"


func _wake() -> void:
	state = "wake"
	t = 0.55
	Sfx.play_3d("equip", global_position, -6.0, 0.6 + 0.4 / size)
	_puff(0.6, 10)


## Touché par un tir.
func shot(by: Node3D, dmg := 20.0) -> void:
	if dead:
		return
	if invulnerable:
		immune_hits += 1
		if by and by.get("hud") and by.hud and immune_hits % 2 == 1:
			by.hud.flash_message("AUCUN EFFET : les balles ricochent sur %s" % display_name)
		if by and by.has_method("add_resource"):
			Aggro.provoke(self, by)
		return
	hp -= dmg
	if hp <= 0.0:
		_die(by)
		return
	if by:
		Aggro.provoke(self, by)
	# petit sursaut (les petits sont repoussés)
	pivot.scale = Vector3(1.12, 0.85, 1.12) * size


func _give_loot(by: Node3D) -> void:
	if by == null or not by.has_method("add_resource"):
		return
	for e in AD.LOOT.get("champignard", []) + Variants.loot("champi", variant):
		if _is_owned_equip(by, e["item"]):
			continue   # équipement déjà possédé : un seul exemplaire
		var k := Prog.roll_drops(Prog.drop_rate(loot_k * float(e["chance"])))
		var q := 0
		for j in k:
			q += randi_range(int(e["min"]), int(e["max"]))
		if q > 0:
			var n: int = by.add_resource(e["item"], q)
			if n > 0 and by.hud:
				by.hud.loot_toast(e["item"], n)


## Filet raté (nets.gd) : il se débat et attaque celui qui l'a lancé (aggro.gd).
func escape_net(from: Node3D) -> void:
	if not dead and from and from.has_method("add_resource"):
		Aggro.provoke(self, from)


## Pris au filet (nets.gd) : ni butin ni expérience ; il rapetisse et disparaît (il rejoint les animaux du joueur).
func captured() -> void:
	if dead:
		return
	glow.light_energy = 0.0
	dead = true
	remove_from_group("capturable")
	remove_from_group("creature_hostile")
	if is_instance_valid(body):
		body.queue_free()
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(queue_free)


func _die(by: Node3D = null) -> void:
	if dead:
		return
	dead = true
	slain.emit()
	var lv: Dictionary = AD.CHAMPI_LEVELS[level - 1]
	load("res://scripts/challenges.gd").on_kill("champignard", variant)   # défis
	load("res://scripts/overpop.gd").on_kill(self, "champignard")   # surpopulation de sa zone
	_give_loot(by)
	if by and by.has_method("add_resource"):   # objectif des équipements portés (panoplie du Mycélium)
		load("res://scripts/equipment.gd").on_event("kill_champi", by.get("hud"))
	var rep := Prog.add_rep(int(lv["rep"]))
	var xp := Prog.add_xp(Prog.kill_xp("champi", level))
	if by and by.get("hud") and by.hud:
		var parts: Array[String] = []
		if rep > 0:
			parts.append("+%d réputation" % rep)
		if xp > 0:
			parts.append("+%d XP" % xp)
		by.hud.flash_message("%s vaincu%s" % [display_name, ("  ·  " + "  ·  ".join(parts)) if not parts.is_empty() else ""])
	body.queue_free()
	glow.light_energy = 0.0
	_puff(1.0 + size * 0.5, 26)
	Sfx.play_3d("hit", global_position, -3.0, 1.2 / sqrt(size))
	var tw := create_tween()
	tw.tween_property(pivot, "scale", Vector3(1.4, 0.1, 1.4) * size, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.6)
	tw.tween_callback(queue_free)


# ------------------------------------------------------------------ boucle

func _process(delta: float) -> void:
	if dead:
		return
	var pl := _closest_player()
	var pd := INF if pl == null else pl.global_position.distance_to(global_position)
	if pd > 140.0:
		return
	t -= delta
	anim_t += delta
	cloud_cd -= delta
	spore_cd -= delta
	slam_cd -= delta
	rain_cd -= delta
	if group.get("ring_cd", 0.0) > 0.0 and _members().size() > 0 and _members()[0] == self:
		group["ring_cd"] = float(group["ring_cd"]) - delta
	var want := 0.0
	var anim := "idle"
	match state:
		"dormant":
			bury = 1.0
			hunt_check -= delta
			if pl and pd < WAKE_R and not Aggro.passive(self):
				_alert(pl)
			elif hunt_check <= 0.0:
				hunt_check = 0.5
				var prey := _find_prey()
				if prey and prey.global_position.distance_to(global_position) < WAKE_R:
					foe = prey
					hunting = true
					_wake()
		"wake":
			bury = clampf(t / 0.55, 0.0, 1.0)
			anim = "hop"
			if t <= 0.0:
				bury = 0.0
				state = "chase" if foe else "idle"
		"idle", "wander":
			hunt_check -= delta
			if pl and pd < AGGRO_R and not Aggro.passive(self):
				hunting = false
				_alert(pl)
			elif hunt_check <= 0.0:
				hunt_check = 0.5
				var prey := _find_prey()
				if prey:
					foe = prey
					hunting = true
					state = "chase"
			elif state == "idle":
				if t <= 0.0:
					state = "wander"
					_pick_wander()
			else:
				var to := target - global_position
				to.y = 0.0
				if to.length() < 0.6 or t <= 0.0:
					state = "idle"
					t = rng.randf_range(2.0, 5.0)
				else:
					want = WALK * spd_k
					anim = "walk"
					_face(target, delta, 3.0)
		"chase":
			if not _foe_ok():
				return
			var fd := foe.global_position.distance_to(global_position)
			if fd > LEASH_R or home.distance_to(global_position) > LEASH_R * 1.6:
				state = "wander"
				target = home
				t = 15.0
				group["alert"] = false
				group.erase("provoked")   # rentré chez lui : de nouveau passif (aggro.gd)
				return
			if hunting and pl and pd < AGGRO_R and not Aggro.passive(self):
				hunting = false
				foe = pl
				_alert(pl)
				fd = pd
			_face(foe.global_position, delta, 7.0)
			if not hunting and variant != 2 and _try_ring(fd):
				return
			# contre un chat : coup de chapeau seulement
			if not hunting and variant == 2 and slam_cd <= 0.0 and fd > 3.0 and fd < 9.0 and rng.randf() < 0.04:
				state = "slam_charge"   # azur : bond écrasant
				t = 0.5
				slam_cd = V("champi.v2.slam_cd") + rng.randf_range(0.0, 3.0)
			elif not hunting and variant == 3 and rain_cd <= 0.0 and fd < SPORE_MAX and rng.randf() < 0.03:
				state = "shake_rain"    # rouille : pluie de spores sur le joueur
				t = 0.6
				rain_cd = V("champi.v3.rain_cd") + rng.randf_range(0.0, 3.0)
				_rain()
			elif not hunting and variant == 1 and cloud_cd <= 0.0 and fd < CLOUD_R * size + 1.5 and rng.randf() < 0.02:
				state = "cloud_charge"
				t = CLOUD_WINDUP
				cloud_cd = CLOUD_CD + rng.randf_range(0.0, 4.0)
			elif not hunting and variant != 3 and spore_cd <= 0.0 and fd > SPORE_MIN and fd < SPORE_MAX and rng.randf() < 0.03:
				state = "spore"
				t = 0.55
				hit_done = false
				spore_cd = rng.randf_range(2.0, 4.0)
			elif fd < BONK_RANGE * maxf(size, 0.7) + 1.2:
				state = "bonk_charge"
				t = BONK_WINDUP
			else:
				# les membres d'un groupe s'écartent un peu les uns des autres (encerclement)
				want = RUN * spd_k
				anim = "run"
				var side := 0.0
				for m in _members():
					if m != self and m.global_position.distance_to(global_position) < 1.6 * size + 0.6:
						side += 1.0 if (m.global_position - global_position).cross(foe.global_position - global_position).y > 0.0 else -1.0
				if side != 0.0:
					yaw += sign(side) * delta * 1.5
		"bonk_charge":
			anim = "lean_back"
			if _foe_ok():
				_face(foe.global_position, delta, 9.0)
			if t <= 0.0:
				state = "bonk"
				t = BONK_TIME
				hit_done = false
				lunge_from = global_position
				var dir := Vector3(-sin(yaw), 0, -cos(yaw))
				lunge_to = global_position + dir * (BONK_RANGE * maxf(size, 0.7) + 0.8)
		"bonk":
			anim = "lunge"
			var k := 1.0 - clampf(t / BONK_TIME, 0.0, 1.0)
			var np := lunge_from.lerp(lunge_to, k)
			if _ground(np) > stream.WATER_Y + 0.2:
				global_position.x = np.x
				global_position.z = np.z
			if not hit_done and k > 0.5 and _foe_ok() and foe.global_position.distance_to(global_position) < BONK_RANGE * maxf(size, 0.7) + 0.5:
				hit_done = true
				_hurt(BONK_DMG * dmg_k)
				Sfx.play_3d("hit", global_position, -4.0, 1.3 / sqrt(size))
			if t <= 0.0:
				state = "recover"
				t = rng.randf_range(0.6, 1.1) * (0.7 + size * 0.3)
		"recover":
			anim = "idle"
			if t <= 0.0:
				state = "chase"
		"slam_charge":
			anim = "lean_back"
			if _foe_ok():
				_face(foe.global_position, delta, 9.0)
			if t <= 0.0:
				state = "slam"
				t = 0.6
				lunge_from = global_position
				lunge_to = foe.global_position if _foe_ok() else global_position
		"slam":
			anim = "hop_air"
			var k3 := 1.0 - clampf(t / 0.6, 0.0, 1.0)
			var sp3 := lunge_from.lerp(lunge_to, k3)
			if _ground(sp3) > stream.WATER_Y + 0.2:
				global_position.x = sp3.x
				global_position.z = sp3.z
			air_h = sin(k3 * PI) * 2.0
			if t <= 0.0:
				_slam_land()
				state = "recover"
				t = 0.9
		"shake_rain":
			anim = "shake"
			if t <= 0.0:
				state = "chase"
		"spore":
			anim = "squash"
			if _foe_ok():
				_face(foe.global_position, delta, 7.0)
				if not hit_done and t < 0.25:
					hit_done = true
					_throw_spore()
			if t <= 0.0:
				state = "chase"
		"cloud_charge":
			anim = "shake"
			glow.light_energy = lerpf(glow.light_energy, 2.5, delta * 5.0)
			if t <= 0.0:
				_release_cloud()
				state = "recover"
				t = 0.6
		"ring":
			anim = "channel"
			glow.light_energy = lerpf(glow.light_energy, 3.0, delta * 3.0)
			if _foe_ok():
				_face(foe.global_position, delta, 4.0)
			var rg = group.get("ring")
			if rg == null or not is_instance_valid(rg):
				state = "recover"
				t = 0.8
	if state not in ["cloud_charge", "ring"]:
		glow.light_energy = lerpf(glow.light_energy, 0.0, delta * 3.0)
	glow.visible = glow.light_energy > 0.15   # lumière seulement pendant le nuage et la ronde (perfs : groupes nombreux)
	speed = lerpf(speed, want, clampf(delta * 6.0, 0.0, 1.0))
	if speed > 0.05:
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var np := global_position + fwd * speed * delta
		if _ground(np) > stream.WATER_Y + 0.2:
			global_position.x = np.x
			global_position.z = np.z
	global_position.y = _ground(global_position)
	rotation.y = yaw
	_animate(anim, delta)


## Animation en code (le modèle n'a pas de squelette).
func _animate(anim: String, delta: float) -> void:
	var sq := Vector3.ONE
	var tilt := Vector3.ZERO
	var lift := 0.0
	var f := 9.0 / sqrt(size)     # les petits trottinent plus vite
	match anim:
		"walk", "run":
			var k := 1.0 if anim == "run" else 0.6
			tilt.z = sin(anim_t * f * k) * 0.16
			tilt.x = -0.12 * k
			lift = absf(sin(anim_t * f * k)) * 0.08 * k
		"hop":
			lift = sin((1.0 - clampf(t / 0.55, 0.0, 1.0)) * PI) * 0.5
			sq = Vector3(0.9, 1.15, 0.9)
		"hop_air":   # bond écrasant : la hauteur est posée par l'état « slam »
			sq = Vector3(0.88, 1.18, 0.88)
			tilt.x = -0.3
			lift = air_h / maxf(size, 0.1)
		"lean_back":
			tilt.x = 0.35
			sq = Vector3(1.08, 0.9, 1.08)
		"lunge":
			tilt.x = -0.7
			sq = Vector3(0.9, 1.12, 0.9)
			lift = 0.15
		"squash":
			var k2 := 1.0 - clampf(t / 0.55, 0.0, 1.0)
			sq = Vector3(1.0 + 0.2 * sin(k2 * PI), 1.0 - 0.25 * sin(k2 * PI), 1.0 + 0.2 * sin(k2 * PI)) if k2 < 0.5 else Vector3(0.9, 1.15, 0.9)
		"shake":
			tilt.z = sin(anim_t * 40.0) * 0.18
			tilt.x = cos(anim_t * 33.0) * 0.1
			sq = Vector3(1.1, 0.92, 1.1)
		"channel":
			sq = Vector3(0.94, 1.08 + 0.04 * sin(anim_t * 6.0), 0.94)
			tilt.x = 0.15
			lift = 0.05 + 0.05 * sin(anim_t * 6.0)
		_:
			sq = Vector3(1.0 + 0.03 * sin(anim_t * 2.2), 1.0 - 0.03 * sin(anim_t * 2.2), 1.0 + 0.03 * sin(anim_t * 2.2))
	var cur := pivot.scale / size
	pivot.scale = cur.lerp(sq, clampf(delta * 10.0, 0.0, 1.0)) * size
	pivot.rotation = pivot.rotation.lerp(tilt, clampf(delta * 10.0, 0.0, 1.0))
	pivot.position.y = lerpf(pivot.position.y, lift * size - bury * 0.55 * size, clampf(delta * 12.0, 0.0, 1.0))


func _foe_ok() -> bool:
	if foe == null or not is_instance_valid(foe) or foe.dead:
		hunting = false
		state = "wander"
		_pick_wander()
		return false
	return true


func _pick_wander() -> void:
	t = 10.0
	for i in 8:
		var a := rng.randf() * TAU
		var p := home + Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.0, 9.0)
		if _ground(p) > stream.WATER_Y + 0.5:
			target = p
			return
	target = home


func _face(p: Vector3, delta: float, turn: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), clampf(delta * turn, 0.0, 1.0))


## Petit nuage de spores (réveil, mort).
func _puff(radius: float, amount: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = 1.0
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.4
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0, -0.6, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12) * maxf(size, 0.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = SPORE_COL
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.mesh = q
	stream.add_child(p)
	p.global_position = global_position + Vector3(0, 0.7 * size, 0)
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


func V(key: String) -> float:
	return float(AD.V[key])


## Bond écrasant (azur) : retombée, onde visuelle, dégâts dans le rayon.
func _slam_land() -> void:
	air_h = 0.0
	var rad := V("champi.v2.slam_radius") * maxf(size, 0.8)
	_puff(rad, 30)
	Sfx.play_3d("hit", global_position, 0.0, 0.7)
	if _foe_ok() and foe.global_position.distance_to(global_position) < rad:
		_hurt(V("champi.v2.slam_dmg") * dmg_k)


## Pluie de spores (rouille) : cercle d'avertissement sous le joueur, puis un nuage toxique y tombe.
func _rain() -> void:
	if not _foe_ok():
		return
	var at: Vector3 = foe.global_position
	var warn = BrambleScript.Spikes.new()   # cercle rouge qui pulse ; dmg 0, on remplace l'effet final
	warn.stream = stream
	warn.foe = null
	warn.src = self
	warn.dmg = 0.0
	warn.radius = CLOUD_R * maxf(size, 0.7)
	warn.delay = V("champi.v3.rain_delay")
	warn.no_spikes = true
	stream.add_child(warn)
	warn.global_position = Vector3(at.x, _ground(at) + 0.04, at.z)
	var c := Cloud.new()
	c.stream = stream
	c.foe = foe
	c.dps = CLOUD_DPS * dmg_k
	c.src = self
	c.radius = CLOUD_R * maxf(size, 0.7)
	c.life = CLOUD_TIME
	var st = stream
	var pos := Vector3(at.x, _ground(at) + 0.3, at.z)
	get_tree().create_timer(V("champi.v3.rain_delay")).timeout.connect(func():
		if is_instance_valid(st):
			st.add_child(c)
			c.global_position = pos
			Sfx.play_3d("equip", pos, -2.0, 0.5))
	Sfx.play_3d("equip", global_position, -4.0, 0.7)


func _throw_spore() -> void:
	if variant == 2:   # azur : gerbe de spores en éventail
		var n := int(V("champi.v2.burst_count"))
		for i in n:
			_spore_at((i - (n - 1) * 0.5) * V("champi.v2.burst_spread"))
		return
	_spore_at(0.0)


func _spore_at(ang: float) -> void:
	var from := global_position + Vector3(0, 0.95 * size, 0)
	var to: Vector3 = foe.global_position + Vector3(0, 1.0, 0)
	if ang != 0.0:
		to = from + (to - from).rotated(Vector3.UP, ang)
	# anticipation : vise en partie là où le joueur sera s'il garde sa course
	var fv: Vector3 = foe.get("velocity") if foe.get("velocity") != null else Vector3.ZERO
	var ft0 := maxf(Vector2(to.x - from.x, to.z - from.z).length() / SPORE_SPEED, 0.35)
	to += Vector3(fv.x, 0, fv.z) * ft0 * SPORE_LEAD
	var sp := Spore.new()
	sp.stream = stream
	sp.foe = foe
	sp.dmg = SPORE_DMG * dmg_k
	sp.src = self
	sp.radius = 0.12 + 0.05 * size
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	var ft := maxf(flat / SPORE_SPEED, 0.35)
	sp.vel = Vector3((to.x - from.x) / ft, (to.y - from.y + 0.5 * 9.8 * ft * ft) / ft, (to.z - from.z) / ft)
	stream.add_child(sp)
	sp.global_position = from
	Sfx.play_3d("equip", global_position, -6.0, 1.6)


func _release_cloud() -> void:
	var c := Cloud.new()
	c.stream = stream
	c.foe = foe
	c.dps = CLOUD_DPS * dmg_k
	c.src = self
	c.radius = CLOUD_R * maxf(size, 0.7)
	c.life = CLOUD_TIME
	stream.add_child(c)
	c.global_position = global_position + Vector3(0, 0.3, 0)
	Sfx.play_3d("equip", global_position, -2.0, 0.5)


## Ronde mycélienne : lancée par un membre qui poursuit, si assez de membres sont à portée.
func _try_ring(fd: float) -> bool:
	if float(group.get("ring_cd", 1.0)) > 0.0 or fd > RING_JOIN_R:
		return false
	var rg = group.get("ring")
	if rg != null and is_instance_valid(rg):
		return false
	var parts: Array = []
	for m in _members():
		if m.state in ["chase", "recover", "idle", "wander"] and m.global_position.distance_to(foe.global_position) < RING_JOIN_R:
			parts.append(m)
	if parts.size() < RING_MIN:
		return false
	var ring := Ring.new()
	ring.stream = stream
	ring.foe = foe
	ring.parts = parts
	ring.time = RING_TIME
	ring.radius = RING_R
	stream.add_child(ring)
	ring.global_position = Vector3(foe.global_position.x, _ground(foe.global_position) + 0.06, foe.global_position.z)
	group["ring"] = ring
	group["ring_cd"] = RING_CD
	for m in parts:
		m.state = "ring"
		m.speed = 0.0
	Sfx.play_3d("equip", ring.global_position, 0.0, 0.35)
	return true


# ------------------------------------------------------------------ chasse aux chats mousse
## Un chat mousse à portée (monsters.hunt_r), s'il n'y a pas de joueur à attaquer.
func _find_prey() -> Node3D:
	var best: Node3D = null
	var bd: float = float(AD.V["monsters.hunt_r"])
	for c in get_tree().get_nodes_in_group("moss_cat"):
		if is_instance_valid(c) and not c.dead:
			var d: float = (c as Node3D).global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = c
	return best


## Dégâts à la cible : le joueur (take_damage) ou un chat mousse (shot).
func _hurt(amount: float) -> void:
	if foe == null or not is_instance_valid(foe):
		return
	if foe.has_method("take_damage"):
		foe.take_damage(amount, self)
	elif foe.has_method("shot"):
		foe.shot(self, amount)


# ------------------------------------------------------------------ projectiles et effets

class Spore extends Node3D:
	var stream
	var foe: Node3D
	var vel := Vector3.ZERO
	var dmg := 3.0
	var src: Node = null
	var radius := 0.15
	var life := 4.0
	func _ready() -> void:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 2.0
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.7, 0.3, 1.0)
		m.emission_enabled = true
		m.emission = Color(0.8, 0.3, 1.0)
		m.emission_energy_multiplier = 2.5
		mi.material_override = m
		add_child(mi)
		var l := OmniLight3D.new()
		l.light_color = Color(0.8, 0.4, 1.0)
		l.omni_range = 2.5
		l.light_energy = 1.2
		add_child(l)
	func _process(delta: float) -> void:
		life -= delta
		vel.y -= 9.8 * delta
		global_position += vel * delta
		if is_instance_valid(foe) and not foe.dead and foe.global_position.distance_to(global_position - Vector3(0, 1.0, 0)) < 1.0:
			foe.take_damage(dmg, src)
			queue_free()
			return
		if life <= 0.0 or global_position.y < stream.ground_y(global_position.x, global_position.z):
			queue_free()


## Nuage toxique : dégâts par seconde au joueur qui reste dedans.
class Cloud extends Node3D:
	var stream
	var foe: Node3D
	var dps := 2.0
	var src: Node = null
	var radius := 3.0
	var life := 3.5
	var tick := 0.0
	var parts: CPUParticles3D
	func _ready() -> void:
		parts = CPUParticles3D.new()
		parts.amount = 60
		parts.lifetime = 1.6
		parts.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		parts.emission_sphere_radius = radius * 0.8
		parts.direction = Vector3.UP
		parts.spread = 90.0
		parts.initial_velocity_min = 0.1
		parts.initial_velocity_max = 0.5
		parts.gravity = Vector3(0, 0.15, 0)
		parts.scale_amount_min = 3.0
		parts.scale_amount_max = 6.0
		var q := QuadMesh.new()
		q.size = Vector2(0.25, 0.25)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.6, 0.25, 0.85, 0.28)
		q.material = m
		parts.mesh = q
		add_child(parts)
	func _process(delta: float) -> void:
		life -= delta
		tick -= delta
		if life <= 0.0:
			parts.emitting = false
			if life < -1.6:
				queue_free()
			return
		if tick <= 0.0:
			tick = 0.5
			if is_instance_valid(foe) and not foe.dead and Vector2(foe.global_position.x - global_position.x, foe.global_position.z - global_position.z).length() < radius:
				foe.take_damage(dps * 0.5, src if is_instance_valid(src) else null)


## Ronde mycélienne : anneau au sol qui grandit sous le joueur, filaments vers les participants, explosion.
class Ring extends Node3D:
	var stream
	var foe: Node3D
	var parts: Array = []
	var time := 4.0
	var radius := 4.5
	var t := 0.0
	var disc: MeshInstance3D
	var edge: MeshInstance3D
	var mat: StandardMaterial3D
	var edge_mat: StandardMaterial3D
	var lines: MeshInstance3D
	var im: ImmediateMesh
	func _ready() -> void:
		disc = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 0.02
		cm.radial_segments = 48
		disc.mesh = cm
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.7, 0.2, 1.0, 0.18)
		disc.material_override = mat
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disc)
		edge = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.95
		tm.outer_radius = 1.0
		tm.rings = 48
		edge.mesh = tm
		edge_mat = StandardMaterial3D.new()
		edge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		edge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		edge_mat.albedo_color = Color(1.0, 0.45, 0.9, 0.9)
		edge.material_override = edge_mat
		edge.scale = Vector3(radius, 1.0, radius)
		add_child(edge)
		im = ImmediateMesh.new()
		lines = MeshInstance3D.new()
		lines.mesh = im
		var lm := StandardMaterial3D.new()
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.albedo_color = Color(0.85, 0.5, 1.0)
		lines.material_override = lm
		lines.top_level = true
		add_child(lines)
	func _alive() -> Array:
		var out: Array = []
		for m in parts:
			if is_instance_valid(m) and not m.dead and m.state == "ring":
				out.append(m)
		return out
	func _process(delta: float) -> void:
		t += delta
		var k := clampf(t / time, 0.0, 1.0)
		var alive := _alive()
		disc.scale = Vector3(radius * k, 1.0, radius * k)
		mat.albedo_color.a = 0.12 + 0.3 * k + 0.1 * sin(t * 12.0) * k
		edge_mat.albedo_color.a = 0.5 + 0.5 * absf(sin(t * (4.0 + 8.0 * k)))
		# filaments : de chaque participant au centre
		im.clear_surfaces()
		if not alive.is_empty():
			im.surface_begin(Mesh.PRIMITIVE_LINES)
			for m in alive:
				var a: Vector3 = m.global_position + Vector3(0, 0.6 * m.size, 0)
				var b := global_position + Vector3(0, 0.1, 0)
				var mid := (a + b) * 0.5 + Vector3(0, 0.6 + 0.2 * sin(t * 8.0), 0)
				im.surface_add_vertex(a)
				im.surface_add_vertex(mid)
				im.surface_add_vertex(mid)
				im.surface_add_vertex(b)
			im.surface_end()
		if alive.size() < 2 and t > 0.3:
			_fizzle()
			return
		if k >= 1.0:
			_explode(alive)
	func _fizzle() -> void:
		for m in _alive():
			m.state = "recover"
			m.t = 0.8
		queue_free()
	func _explode(alive: Array) -> void:
		var n := alive.size()
		var sum_k := 0.0
		for m in alive:
			sum_k += m.dmg_k
		var dmg := float(AD.V["champi.ring_dmg"]) * sum_k * (1.0 + float(AD.V["champi.ring_bonus"]) * maxf(n - 1, 0))
		if is_instance_valid(foe) and not foe.dead and Vector2(foe.global_position.x - global_position.x, foe.global_position.z - global_position.z).length() < radius:
			foe.take_damage(dmg)
		Sfx.play_3d("hit", global_position, 2.0, 0.4)
		# éclair de l'explosion
		var flash := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 1.0
		flash.mesh = sm
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.albedo_color = Color(0.8, 0.3, 1.0, 0.7)
		flash.material_override = fm
		stream.add_child(flash)
		flash.global_position = global_position
		flash.scale = Vector3(radius, 1.2, radius) * 0.4
		var tw := flash.create_tween()
		tw.tween_property(flash, "scale", Vector3(radius, 1.5, radius), 0.3)
		tw.parallel().tween_property(fm, "albedo_color:a", 0.0, 0.35)
		tw.tween_callback(flash.queue_free)
		for m in alive:
			m.state = "recover"
			m.t = 1.0
		queue_free()


## Équipement déjà possédé (il ne tombe qu'une fois).
func _is_owned_equip(_by: Node, _item: String) -> bool:
	return false   # plusieurs exemplaires autorisés (chacun son niveau)
