extends RefCounted
## Diagnostic des monstres « figés et intouchables » (bug intermittent signalé par le joueur).
## - Automatique : un tir arrêté par autre chose qu'un monstre alors qu'un monstre était sous le viseur.
## - F8 : état des monstres proches (état, PV, traitement, position par rapport au sol, ce qui bloque la vue).
## Fichier : user://diagnostic_monstres.txt (Mac : ~/Library/Application Support/Godot/app_userdata/<projet>/).

const PATH := "user://diagnostic_monstres.txt"
static var _last_block := -100000


static func log_line(txt: String) -> void:
	var line := "[%s] %s" % [Time.get_datetime_string_from_system(), txt]
	print("DIAG ", line)
	var f: FileAccess
	if FileAccess.file_exists(PATH):
		f = FileAccess.open(PATH, FileAccess.READ_WRITE)
		if f:
			f.seek_end()
	else:
		f = FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_line(line)
		f.close()


static func _desc_collider(c) -> String:
	if c == null or not is_instance_valid(c):
		return "rien"
	var n := c as Node
	var s := "%s (%s)" % [n.name, n.get_class()]
	if n is CollisionObject3D:
		s += " couche %d" % (n as CollisionObject3D).collision_layer
	var g := n.get_groups()
	if not g.is_empty():
		s += " groupes %s" % str(g)
	var par := n.get_parent()
	if par:
		s += " parent %s (%s)" % [par.name, (par.get_script().resource_path.get_file() if par.get_script() else par.get_class())]
	return s


static func _creature_desc(cr, pl: Node3D) -> String:
	var n := cr as Node3D
	var scr: String = n.get_script().resource_path.get_file() if n.get_script() else "?"
	var gy := 0.0
	var st = cr.get("stream")
	if st and st.has_method("ground_y"):
		gy = st.ground_y(n.global_position.x, n.global_position.z)
	var grp = cr.get("group")
	return "%s [%s] niv %s état=%s t=%.2f mort=%s PV=%.0f/%.0f traitement=%s dist=%.1f m y-sol=%.2f provoqué=%s corps=%s" % [
		str(cr.get("display_name")), scr, str(cr.get("level")), str(cr.get("state")),
		float(cr.get("t")) if cr.get("t") != null else 0.0, str(cr.get("dead")),
		float(cr.get("hp")) if cr.get("hp") != null else -1.0, float(cr.get("max_hp")) if cr.get("max_hp") != null else -1.0,
		str(n.is_processing()), n.global_position.distance_to(pl.global_position), n.global_position.y - gy,
		str(grp.get("provoked", false)) if grp is Dictionary else "-",
		("ok" if cr.get("body") != null and is_instance_valid(cr.get("body")) else "absent") if "body" in cr else "?"]


## Après un tir : si le rayon s'est arrêté sur autre chose qu'un monstre alors qu'un monstre était
## pratiquement sous le viseur, plus loin, on note ce qui l'a bloqué (au plus une ligne toutes les 2 s).
static func on_shot(pl: Node3D, from: Vector3, dir: Vector3, r: Dictionary) -> void:
	if not r.is_empty() and r.collider and (r.collider as Node).has_meta("creature"):
		return
	if Time.get_ticks_msec() - _last_block < 2000:
		return
	var hit_d: float = from.distance_to(r.position) if not r.is_empty() else INF
	for c in pl.get_tree().get_nodes_in_group("creature_hostile"):
		if c.get("dead") == true or not (c is Node3D):
			continue
		var center: Vector3 = (c as Node3D).global_position + Vector3(0, 0.7, 0)
		var to := center - from
		var d := to.length()
		if d > 80.0 or d < hit_d + 0.8:
			continue
		var ang := rad_to_deg(dir.angle_to(to))
		var tol := rad_to_deg(atan2(float(c.get("radius")) if c.get("radius") != null else 0.8, d)) + 1.0
		if ang < tol:
			_last_block = Time.get_ticks_msec()
			log_line("TIR BLOQUÉ à %.1f m par %s — monstre visé : %s" % [hit_d, _desc_collider(r.collider if not r.is_empty() else null), _creature_desc(c, pl)])
			return


## F8 : instantané des monstres à moins de 40 m (les 4 plus proches) et de ce qui bloque la vue vers eux.
static func dump(pl: Node3D) -> void:
	var list := []
	for c in pl.get_tree().get_nodes_in_group("creature_hostile"):
		if c is Node3D:
			var d := (c as Node3D).global_position.distance_to(pl.global_position)
			if d < 40.0:
				list.append([d, c])
	list.sort_custom(func(x, y): return x[0] < y[0])
	log_line("=== F8 : %d monstre(s) à moins de 40 m, joueur en %s" % [list.size(), str(pl.global_position.snapped(Vector3.ONE * 0.1))])
	var eye: Vector3 = pl.head.global_position
	for i in mini(4, list.size()):
		var c = list[i][1]
		var center: Vector3 = (c as Node3D).global_position + Vector3(0, 0.7, 0)
		var q := PhysicsRayQueryParameters3D.create(eye, center + (center - eye).normalized() * 2.0, pl.MASK_SHOOT)
		q.exclude = [pl.get_rid()]
		var r := pl.get_world_3d().direct_space_state.intersect_ray(q)
		var seen := "vue libre (touché)" if (not r.is_empty() and r.collider and (r.collider as Node).has_meta("creature") and (r.collider as Node).get_meta("creature") == c) \
			else "vue bloquée par %s" % _desc_collider(r.collider if not r.is_empty() else null)
		log_line("  %s — %s" % [_creature_desc(c, pl), seen])
