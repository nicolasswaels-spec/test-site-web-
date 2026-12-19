extends Node3D
## Bêtes corrompues de l'aventure : LOUP-GAROU (kind « wolf », toujours seul) et SANGLIER-RACINE (« boar »,
## seul ou à deux). Réglages : classeur, onglet Monstres (wolf.* / boar.*), niveaux AD.BEAST_LEVELS[kind]
## (1 à 40), apparitions par zone (onglet Zones, AD.ZONE_SPAWNS).
## Beaucoup de vie, corps à corps seulement :
##  - Griffes / coup de défenses : au contact ;
##  - Ruée / charge : il s'accroupit (loup) ou gratte le sol tête baissée (sanglier) pendant rush_windup — on le
##    voit venir — puis fonce tout droit sur rush_dist à rush_speed ; touché pendant la ruée = rush_dmg.
## Sanglier en plus (boar.*) : le coup de défenses le fait bondir en avant (gore_lunge) ; la charge corrige un
## peu sa trajectoire (rush_turn) pendant sa 1re moitié ; SILLON DE RACINES : il se cabre (root_windup, bande
## orange au sol = la ligne visée), puis frappe le sol : une ligne de racines file vers la cible (root_speed,
## root_range) ; touché à moins de root_width de la ligne. On l'esquive en s'écartant sur le côté.
## Loup : lent (moins que notre marche) mais SPRINT court de temps en temps (wolf.sprint_*, peu d'endurance) ;
## coup de patte lent et visible (wolf.claw_windup : il se dresse et grogne), esquivable en reculant ou sur le côté.
## Sanglier : il court un peu moins vite que notre sprint. Il chasse aussi les chats mousse (comme les autres monstres).
## Modèle Meshy sans squelette : animation faite en code (foulée, accroupi, élan).

const Mats = preload("res://scripts/mats.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Aggro = preload("res://scripts/aggro.gd")
const Prog = preload("res://scripts/progression.gd")
const Variants = preload("res://scripts/variants.gd")
const BrambleScript = preload("res://scripts/creature_bramble.gd")   # onde au sol (Wave) du piétinement
const MODEL_YAW := PI      # modèle Meshy tourné vers +Z

var kind := "wolf"
var display_name := ""
var hostile := true
var loot_k := 1.0               # donjon ancestral : chance de base du butin × (dungeon.anc_loot_mult)
var level := 1
var max_hp := 100.0
var hp := 100.0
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
var group: Dictionary = {}
var species := ""         # capture au filet (nets.gd, pets.gd) : = kind
var no_passive := false   # donjon : toujours agressif (aggro.gd)
var rng := RandomNumberGenerator.new()
var size := 2.0
var dmg_k := 1.0
var spd_k := 1.0
var pivot: Node3D
var model: Node3D
var body: StaticBody3D
var state := "idle"
var t := 0.0
var anim_t := 0.0
var yaw := 0.0
var speed := 0.0
var target := Vector3.ZERO
var foe: Node3D = null
var hit_done := false
var rush_cd := 3.0
var rush_dir := Vector3.ZERO
var rush_left := 0.0
var hunting := false
var root_cd := 4.0
var root_dir := Vector3.ZERO
var warn: MeshInstance3D = null   # bande au sol pendant la préparation du sillon
var hunt_check := 0.0
## Sanglier : 1 SANGLIER-RACINE (charge, sillon) · 2 MOUSSU (double charge, piétinement) · 3 CENDRÉ (triple sillon,
## pas de charge) ; 0 = tirée à l'apparition. Le loup-garou n'a pas de variante (1).
var variant := 0
var second_rush := false
var quake_cd := 5.0
var sprint_left := 0.0     # loup : sprint en cours (peu d'endurance)
var sprint_cd := 2.0


func P(key: String) -> float:
	return float(AD.V["%s.%s" % [kind, key]])


## Réglage facultatif (absent pour certains monstres : sprint, préparation des griffes).
func Pd(key: String, def: float) -> float:
	return float(AD.V.get("%s.%s" % [kind, key], def))


## Coup de griffes : préparation (patte armée, visible) puis frappe (CLAW_STRIKE s).
const CLAW_STRIKE := 0.3
func _claw_total() -> float:
	return Pd("claw_windup", 0.3) + CLAW_STRIKE


func _ready() -> void:
	add_to_group("creature_hostile")
	species = kind
	if boss_name == "" and boss_scale == 1.0:
		add_to_group("capturable")   # filet de capture (nets.gd) : sauf boss (et monstres de donjon, dungeon.gd)
	rng.seed = hash(home) + 91
	display_name = String(AD.V[kind + ".name"])
	if Variants.has(kind):
		if variant <= 0:
			variant = Variants.pick(kind, rng)
		display_name = Variants.vname(kind, variant)
	else:
		variant = 1
	var levels: Array = AD.BEAST_LEVELS[kind]
	level = clampi(level, 1, levels.size())
	var lv: Dictionary = levels[level - 1]
	max_hp = float(lv["hp"])
	hp = max_hp
	dmg_k = float(lv["dmg"])
	spd_k = float(lv["speed"])
	size = float(lv["size"]) * rng.randf_range(0.95, 1.05)
	if boss_scale != 1.0 or boss_hp != 1.0 or boss_name != "":
		size *= boss_scale
		max_hp *= boss_hp
		hp = max_hp
		if boss_name != "":
			display_name = boss_name
	pivot = Node3D.new()
	add_child(pivot)
	_build_model()
	pivot.scale = Vector3.ONE * size
	yaw = rng.randf() * TAU
	body = StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.set_meta("creature", self)
	var cs := CollisionShape3D.new()
	if _custom_shape(cs):
		pass
	elif kind == "wolf":   # debout : capsule (la tête en haut)
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3 * size
		cap.height = 1.0 * size
		cs.shape = cap
		cs.position.y = 0.5 * size
	else:                # à quatre pattes : boîte longue
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.6, 0.95, 1.4) * size
		cs.shape = bx
		cs.position.y = 0.48 * size
	body.add_child(cs)
	add_child(body)
	t = rng.randf_range(0.5, 3.0)
	if not group.has("members"):
		group["members"] = []
	(group["members"] as Array).append(self)


## Modèle (assets/creatures/<kind>.glb), teinté selon la variante. Remplacé par creature_z2.gd.
func _build_model() -> void:
	var path := "res://assets/creatures/%s.glb" % kind
	if ResourceLoader.exists(path):
		model = (load(path) as PackedScene).instantiate() as Node3D
		Mats.fix_glb_textures(model, path)
		model.rotation.y = MODEL_YAW
		pivot.add_child(model)
		if Variants.has(kind):
			Variants.tint(model, Variants.color(kind, variant))
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_end = 140.0


## Forme de collision propre (creature_z2.gd) : vrai si elle a été posée.
func _custom_shape(_cs: CollisionShape3D) -> bool:
	return false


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


## Le compagnon (sanglier à deux) rejoint l'attaque.
func _alert(pl: Node3D) -> void:
	for m in group.get("members", []):
		if is_instance_valid(m) and not m.dead and m.state in ["idle", "wander"]:
			m.foe = pl
			m.hunting = false
			m.state = "chase"
	foe = pl
	hunting = false
	if state in ["idle", "wander"]:
		state = "chase"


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
	if by and by.has_method("add_resource"):
		Aggro.provoke(self, by)


## Filet raté (nets.gd) : il se débat et attaque celui qui l'a lancé (aggro.gd).
func escape_net(from: Node3D) -> void:
	if not dead and from and from.has_method("add_resource"):
		Aggro.provoke(self, from)


## Pris au filet (nets.gd) : ni butin ni expérience ; il rapetisse et disparaît (il rejoint les animaux du joueur).
func captured() -> void:
	if dead:
		return
	_show_warn(false)
	dead = true
	remove_from_group("capturable")
	remove_from_group("creature_hostile")
	if is_instance_valid(body):
		body.queue_free()
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(queue_free)


func _die(by: Node3D = null) -> void:
	_show_warn(false)
	dead = true
	slain.emit()
	var lv: Dictionary = AD.BEAST_LEVELS[kind][level - 1]
	load("res://scripts/challenges.gd").on_kill(kind, variant)   # défis
	load("res://scripts/overpop.gd").on_kill(self, kind)   # surpopulation de sa zone
	_give_loot(by)
	var rep := Prog.add_rep(int(lv["rep"]))
	var xp := Prog.add_xp(Prog.kill_xp(kind, level))
	if by and by.get("hud") and by.hud:
		var parts: Array[String] = []
		if rep > 0:
			parts.append("+%d réputation" % rep)
		if xp > 0:
			parts.append("+%d XP" % xp)
		by.hud.flash_message("%s vaincu%s" % [display_name, ("  ·  " + "  ·  ".join(parts)) if not parts.is_empty() else ""])
	if by and by.has_method("add_resource"):
		load("res://scripts/equipment.gd").on_event("kill_" + kind, by.get("hud"))
	body.queue_free()
	Sfx.play_3d("hit", global_position, -2.0, 0.6)
	var tw := create_tween()
	tw.tween_property(pivot, "rotation:z", PI * 0.5, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_interval(2.5)
	tw.tween_property(pivot, "position:y", -1.5 * size, 1.2)
	tw.tween_callback(queue_free)


func _give_loot(by: Node3D) -> void:
	if by == null or not by.has_method("add_resource"):
		return
	for e in AD.LOOT.get(kind, []) + (Variants.loot(kind, variant) if Variants.has(kind) else []):
		var k := Prog.roll_drops(Prog.drop_rate(loot_k * float(e["chance"])))
		var q := 0
		for j in k:
			q += randi_range(int(e["min"]), int(e["max"]))
		if q > 0:
			var n: int = by.add_resource(e["item"], q)
			if n > 0 and by.hud:
				by.hud.loot_toast(e["item"], n)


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


func _hurt(amount: float) -> void:
	if foe == null or not is_instance_valid(foe):
		return
	if foe.has_method("take_damage"):
		foe.take_damage(amount, self)
	elif foe.has_method("shot"):
		foe.shot(self, amount)


func _foe_ok() -> bool:
	if foe == null or not is_instance_valid(foe) or foe.dead:
		hunting = false
		state = "wander"
		_pick_wander()
		return false
	return true


func _pick_wander() -> void:
	t = 12.0
	for i in 8:
		var a := rng.randf() * TAU
		var p := home + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, 16.0)
		if _ground(p) > stream.WATER_Y + 0.5:
			target = p
			return
	target = home


func _face(p: Vector3, delta: float, turn: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), clampf(delta * turn, 0.0, 1.0))


func _reach() -> float:
	return P("claw_range") * (size / (2.0 if kind == "wolf" else 1.0))


func _process(delta: float) -> void:
	if dead:
		return
	var pl := _closest_player()
	var pd := INF if pl == null else pl.global_position.distance_to(global_position)
	if pd > 150.0:
		return
	t -= delta
	anim_t += delta
	rush_cd -= delta
	root_cd -= delta
	quake_cd -= delta
	sprint_cd -= delta
	var want := 0.0
	var anim := "idle"
	match state:
		"idle", "wander":
			hunt_check -= delta
			if pl and pd < P("aggro_r") and not Aggro.passive(self):
				_alert(pl)
				Sfx.play_3d("equip", global_position, -2.0, 0.4)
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
				if to.length() < 0.8 or t <= 0.0:
					state = "idle"
					t = rng.randf_range(2.0, 6.0)
				else:
					want = P("walk") * spd_k
					anim = "walk"
					_face(target, delta, 3.0)
		"chase":
			if not _foe_ok():
				return
			if hunting and pl and pd < P("aggro_r") and not Aggro.passive(self):
				_alert(pl)
			var fd := foe.global_position.distance_to(global_position)
			if fd > P("leash_r") or home.distance_to(global_position) > P("leash_r") * 1.5:
				state = "wander"
				target = home
				t = 15.0
				hunting = false
				group.erase("provoked")   # rentré chez lui : de nouveau passif (aggro.gd)
				return
			_face(foe.global_position, delta, 7.0)
			if kind == "boar" and variant == 2 and not hunting and quake_cd <= 0.0 and fd < float(AD.V["boar.v2.stomp_radius"]) * 0.8 and rng.randf() < 0.05:
				state = "quake"   # moussu : piétinement, onde au sol
				t = 0.7
				quake_cd = float(AD.V["boar.v2.stomp_cd"]) + rng.randf_range(0.0, 3.0)
				Sfx.play_3d("equip", global_position, 0.0, 0.35)
			elif kind == "boar" and variant != 2 and not hunting and root_cd <= 0.0 and fd > P("root_min") and fd < P("root_max") and rng.randf() < 0.04:
				state = "stomp"
				t = P("root_windup")
				var dd := foe.global_position - global_position
				root_dir = Vector3(dd.x, 0, dd.z).normalized()
				_show_warn(true)
				Sfx.play_3d("equip", global_position, 0.0, 0.3)
			elif not hunting and variant != 3 and rush_cd <= 0.0 and fd > P("rush_min") and fd < P("rush_max") and rng.randf() < 0.05:
				second_rush = false
				state = "windup"
				t = P("rush_windup")
				Sfx.play_3d("equip", global_position, 0.0, 0.35 if kind == "wolf" else 0.5)
			elif fd < _reach():
				state = "claw"
				t = _claw_total()
				hit_done = false
				sprint_left = 0.0
				if Pd("claw_windup", 0.3) > 0.45:   # coup de patte lent : grognement d'avertissement
					Sfx.play_3d("equip", global_position, 0.0, 0.3)
			else:
				want = P("run") * spd_k
				anim = "run"
				# sprint (loup) : courte pointe de vitesse quand il est loin, puis il reprend son souffle
				var sp := Pd("sprint_speed", 0.0)
				if sp > 0.0 and not hunting:
					if sprint_left <= 0.0 and sprint_cd <= 0.0 and fd > Pd("sprint_min", 6.0):
						sprint_left = Pd("sprint_time", 1.4)
						sprint_cd = Pd("sprint_cd", 7.0) + Pd("sprint_time", 1.4) + rng.randf_range(0.0, 3.0)
					if sprint_left > 0.0:
						sprint_left -= delta
						want = sp * spd_k
						anim = "sprint"
		"claw":
			anim = "claw"
			if _foe_ok():
				var slow_claw := Pd("claw_windup", 0.3) > 0.45
				# coup de patte lent : il pivote lentement pendant qu'il arme (s'écarter sur le côté marche aussi)
				_face(foe.global_position, delta, 2.5 if slow_claw and t > CLAW_STRIKE else 8.0)
				if kind == "boar" and t > CLAW_STRIKE and foe.global_position.distance_to(global_position) > _reach() * 0.6:
					# coup de boutoir : il bondit en avant en frappant (reculer ne suffit plus)
					var fw := Vector3(-sin(yaw), 0, -cos(yaw))
					var lp := global_position + fw * (P("gore_lunge") / 0.3) * delta
					if _ground(lp) > stream.WATER_Y + 0.2:
						global_position.x = lp.x
						global_position.z = lp.z
				if not hit_done and t < CLAW_STRIKE:
					hit_done = true
					var to_f := foe.global_position - global_position
					to_f.y = 0.0
					var in_front := not slow_claw or to_f.length() < 0.8 or to_f.normalized().dot(Vector3(-sin(yaw), 0, -cos(yaw))) > 0.35
					if in_front and to_f.length() < _reach() + 0.4:
						_hurt(P("claw_dmg") * dmg_k)
						Sfx.play_3d("hit", global_position, -4.0, 0.8)
			if t <= 0.0:
				state = "recover"   # souffle entre deux coups (sinon les griffes s'enchaînent)
				t = rng.randf_range(0.8, 1.2) if kind == "wolf" else rng.randf_range(0.6, 1.0)
		"windup":
			anim = "crouch"
			if _foe_ok():
				_face(foe.global_position, delta, 10.0)
			if t <= 0.0:
				state = "rush"
				hit_done = false
				rush_dir = Vector3(-sin(yaw), 0, -cos(yaw))
				rush_left = P("rush_dist")
		"stomp":   # sanglier cabré : le sillon de racines va partir le long de la bande orange
			anim = "rear"
			if t <= 0.0:
				_show_warn(false)
				# cendré : trois sillons en éventail
				var angs: Array = [0.0] if variant != 3 else [-float(AD.V["boar.v3.root_spread"]), 0.0, float(AD.V["boar.v3.root_spread"])]
				for ang in angs:
					var rl := RootLine.new()
					rl.stream = stream
					rl.foe = foe if _foe_ok() else null
					rl.src = self
					rl.dir = root_dir.rotated(Vector3.UP, ang)
					rl.dmg = P("root_dmg") * dmg_k
					rl.speed = P("root_speed")
					rl.max_d = P("root_range")
					rl.width = P("root_width")
					stream.add_child(rl)
					rl.global_position = global_position + rl.dir * size * 0.6
				Sfx.play_3d("hit", global_position, 2.0, 0.4)
				state = "recover"
				t = rng.randf_range(0.6, 0.9)
				root_cd = P("root_cd") + rng.randf_range(0.0, 3.0)
				if foe == null:
					state = "wander"
		"rush":
			anim = "rush"
			if kind == "boar" and rush_left > P("rush_dist") * 0.5 and _foe_ok():
				var td := foe.global_position - global_position
				td.y = 0.0
				if td.length() > 0.5:
					var ang := rush_dir.signed_angle_to(td.normalized(), Vector3.UP)
					rush_dir = rush_dir.rotated(Vector3.UP, clampf(ang, -P("rush_turn") * delta, P("rush_turn") * delta))
					yaw = atan2(-rush_dir.x, -rush_dir.z)
			var step := P("rush_speed") * delta
			var np := global_position + rush_dir * step
			rush_left -= step
			if _ground(np) > stream.WATER_Y + 0.2:
				global_position.x = np.x
				global_position.z = np.z
			else:
				rush_left = 0.0
			if not hit_done and _foe_ok() and foe.global_position.distance_to(global_position) < _reach() + 0.6:
				hit_done = true
				_hurt(P("rush_dmg") * dmg_k)
				Sfx.play_3d("hit", global_position, 0.0, 0.6)
			if rush_left <= 0.0 and kind == "boar" and variant == 2 and not second_rush and _foe_ok():
				second_rush = true   # moussu : il se retourne et recharge aussitôt
				state = "windup"
				t = P("rush_windup") * 0.6
			elif rush_left <= 0.0:
				state = "recover"
				t = rng.randf_range(0.7, 1.1)
				rush_cd = P("rush_cd") + rng.randf_range(0.0, 3.0)
		"quake":   # cabré puis retombe : onde de racines (saute par-dessus)
			anim = "rear"
			if t <= 0.0:
				var w = BrambleScript.Wave.new()
				w.stream = stream
				w.foe = foe if _foe_ok() else null
				w.src = self
				w.dmg = float(AD.V["boar.v2.stomp_dmg"]) * dmg_k
				w.max_r = float(AD.V["boar.v2.stomp_radius"])
				w.speed = 8.0
				stream.add_child(w)
				w.global_position = Vector3(global_position.x, _ground(global_position) + 0.05, global_position.z)
				Sfx.play_3d("hit", global_position, 2.0, 0.45)
				state = "recover"
				t = rng.randf_range(0.7, 1.0)
		"recover":
			anim = "idle"
			if t <= 0.0:
				state = "chase" if foe else "wander"
	speed = lerpf(speed, want, clampf(delta * 5.0, 0.0, 1.0))
	if speed > 0.05 and state not in ["rush"]:
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var np := global_position + fwd * speed * delta
		if _ground(np) > stream.WATER_Y + 0.2:
			global_position.x = np.x
			global_position.z = np.z
	global_position.y = _ground(global_position)
	rotation.y = yaw
	_animate(anim, delta)


## Animation en code : foulée, griffes, accroupi avant la ruée, élan pendant la ruée.
func _animate(anim: String, delta: float) -> void:
	var sq := Vector3.ONE
	var tilt := Vector3.ZERO
	var lift := 0.0
	var f := 7.0 / sqrt(maxf(size, 0.5))
	match anim:
		"walk", "run", "sprint":
			var k := 1.0 if anim == "run" else (1.35 if anim == "sprint" else 0.5)
			var fm := 1.6 if anim == "run" else (2.4 if anim == "sprint" else 1.0)
			tilt.z = sin(anim_t * f * fm) * 0.07 * k
			tilt.x = -0.15 * k - (0.15 if anim == "sprint" else 0.0)
			lift = absf(sin(anim_t * f * fm)) * 0.06 * k
		"claw":
			var wu := Pd("claw_windup", 0.3)
			if t > CLAW_STRIKE and wu > 0.45:
				# patte armée : il se dresse, se tord et recule le buste (on le voit venir)
				var kw := clampf(1.0 - (t - CLAW_STRIKE) / wu, 0.0, 1.0)
				var e := sin(kw * PI * 0.5)
				tilt.x = 0.4 * e
				tilt.y = -0.45 * e
				lift = 0.1 * e
				tilt.z = sin(anim_t * 28.0) * 0.025 * e
			else:
				var k2 := 1.0 - clampf(t / (CLAW_STRIKE if wu > 0.45 else _claw_total()), 0.0, 1.0)
				tilt.x = -0.45 * sin(k2 * PI) - (0.15 if wu > 0.45 else 0.0)
				tilt.y = 0.3 * sin(k2 * PI * 2.0) + (0.35 * (1.0 - k2) if wu > 0.45 else 0.0)
		"crouch":   # accroupi (loup) / tête baissée qui gratte le sol (sanglier) : on le voit venir
			sq = Vector3(1.1, 0.72, 1.1) if kind == "wolf" else Vector3(1.05, 0.88, 1.05)
			tilt.x = -0.35 if kind == "wolf" else -0.2
			tilt.z = sin(anim_t * 30.0) * (0.03 if kind == "wolf" else 0.06)
		"rear":   # sanglier cabré, avant de frapper le sol
			var k3 := 1.0 - clampf(t / maxf(0.01, P("root_windup")), 0.0, 1.0)
			tilt.x = 0.45 * sin(k3 * PI * 0.5)
			lift = 0.12 * k3
			tilt.z = sin(anim_t * 26.0) * 0.03
		"rush":
			sq = Vector3(0.92, 1.0, 1.15)
			tilt.x = -0.55 if kind == "wolf" else -0.12
			lift = absf(sin(anim_t * 18.0)) * 0.08
		_:
			sq = Vector3(1.0, 1.0 + 0.02 * sin(anim_t * 2.0), 1.0)
	var cur := pivot.scale / size
	pivot.scale = cur.lerp(sq, clampf(delta * 12.0, 0.0, 1.0)) * size
	pivot.rotation = pivot.rotation.lerp(tilt, clampf(delta * 12.0, 0.0, 1.0))
	pivot.position.y = lerpf(pivot.position.y, lift * size, clampf(delta * 12.0, 0.0, 1.0))


func _exit_tree() -> void:
	_show_warn(false)


## Bande orange au sol, de la longueur du sillon, pendant que le sanglier se cabre.
func _show_warn(on: bool) -> void:
	if not on:
		if warn and is_instance_valid(warn):
			warn.queue_free()
		warn = null
		return
	if warn and is_instance_valid(warn):
		warn.queue_free()
	warn = MeshInstance3D.new()
	var bm := BoxMesh.new()
	var L := P("root_range")
	bm.size = Vector3(P("root_width") * 2.0, 0.05, L)
	warn.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.95, 0.35, 0.08, 0.16)
	m.no_depth_test = false
	warn.material_override = m
	warn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stream.add_child(warn)
	var mid := global_position + root_dir * (L * 0.5 + size * 0.6)
	warn.global_position = Vector3(mid.x, _ground(mid) + 0.08, mid.z)
	warn.rotation.y = atan2(root_dir.x, root_dir.z)
	var tw := warn.create_tween().set_loops()
	tw.tween_property(m, "albedo_color:a", 0.34, 0.15)
	tw.tween_property(m, "albedo_color:a", 0.14, 0.15)


## Sillon de racines : des racines jaillissent du sol les unes après les autres, en ligne droite.
class RootLine extends Node3D:
	var stream
	var foe: Node3D
	var src: Node
	var dir := Vector3.FORWARD
	var dmg := 7.0
	var speed := 14.0
	var max_d := 18.0
	var width := 1.2
	var d := 0.0
	var hit := false
	var t := 0.0
	var mm: MultiMeshInstance3D
	var born: Array[float] = []      # instant d'apparition de chaque touffe
	var spots: Array[Vector3] = []
	const STEP := 0.8
	const PER := 3
	func _ready() -> void:
		top_level = true
		mm = MultiMeshInstance3D.new()
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.2
		cone.height = 1.3
		cone.radial_segments = 5
		cone.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.3, 0.19, 0.1)
		mat.roughness = 1.0
		mat.emission_enabled = true
		mat.emission = Color(0.9, 0.4, 0.1)
		mat.emission_energy_multiplier = 0.15
		cone.material = mat
		m.mesh = cone
		var n := int(ceil(max_d / STEP)) + 1
		m.instance_count = n * PER
		for i in m.instance_count:
			m.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
		mm.multimesh = m
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mm)
		mm.top_level = true   # positions des touffes en coordonnées du monde
		mm.global_transform = Transform3D.IDENTITY
	func _process(delta: float) -> void:
		t += delta
		if d < max_d:
			d = minf(max_d, d + speed * delta)
			while spots.size() * STEP <= d and spots.size() * PER < mm.multimesh.instance_count:
				var p := global_position + dir * (spots.size() * STEP)
				var gy: float = stream.ground_y(p.x, p.z)
				spots.append(Vector3(p.x, gy, p.z))
				born.append(t)
				if spots.size() % 4 == 1:
					Sfx.play_3d("hit", p, -10.0, 0.5)
		var side := dir.cross(Vector3.UP)
		for i in spots.size():
			var e := t - born[i]
			var k := clampf(e / 0.08, 0.0, 1.0) * (1.0 if e < 0.5 else maxf(0.0, 1.0 - (e - 0.5) / 0.3))
			var low: bool = spots[i].y < stream.WATER_Y + 0.2
			for j in PER:
				var off := side * (float(j) - 1.0) * 0.45 + dir * (0.2 * j)
				var h := (0.8 + 0.35 * sin(i * 1.7 + j)) * k * (0.0 if low else 1.0)
				var b := Basis().rotated(side, -0.35 + 0.15 * j).rotated(dir, (float(j) - 1.0) * 0.35)
				mm.multimesh.set_instance_transform(i * PER + j, Transform3D(b.scaled(Vector3.ONE * maxf(h, 0.001)), spots[i] + off + Vector3(0, 0.55 * h, 0)))
		if not hit and foe and is_instance_valid(foe) and not foe.dead:
			var rel: Vector3 = foe.global_position - global_position
			rel.y = 0.0
			var along := rel.dot(dir)
			var lat := (rel - dir * along).length()
			var air: bool = foe.has_method("is_on_floor") and not foe.is_on_floor() and foe.global_position.y - stream.ground_y(foe.global_position.x, foe.global_position.z) > 0.6
			if along > 0.0 and along <= d and d - along < 1.5 and lat < width and not air:
				hit = true
				if foe.has_method("take_damage"):
					foe.take_damage(dmg, src)
				elif foe.has_method("shot"):
					foe.shot(src, dmg)
		if d >= max_d and t - born[born.size() - 1] > 0.9:
			queue_free()
