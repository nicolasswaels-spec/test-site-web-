extends HBoxContainer
## Inventaire de l'aventure, onglet MÉTIERS (entre PERSONNAGE et BESTIAIRE) : une carte par métier
## (jobs.gd) : niveau, expérience, et ce que le métier apporte / débloque.

const AD = preload("res://scripts/adventure_data.gd")
const UI = preload("res://scripts/ui.gd")
const Jobs = preload("res://scripts/jobs.gd")
const Items = preload("res://scripts/items.gd")
const Prog = preload("res://scripts/progression.gd")

var p
var cards := {}   # métier -> {panel, lv, bar, xp, body}


func _init() -> void:
	add_theme_constant_override("separation", 18)
	alignment = BoxContainer.ALIGNMENT_CENTER
	for j in Jobs.JOBS:
		var pc := PanelContainer.new()
		var st := UI.box(Color(0.06, 0.05, 0.14, 0.9), 14, 18.0, 14.0)
		st.border_color = Color(1.0, 0.8, 0.42, 0.35)
		st.set_border_width_all(2)
		pc.add_theme_stylebox_override("panel", st)
		var fs := st.duplicate() as StyleBoxFlat   # carte choisie à la manette : liseré turquoise
		fs.border_color = Color(0.3, 0.95, 0.88, 0.9)
		fs.set_border_width_all(3)
		pc.set_meta("st", st)
		pc.set_meta("fs", fs)
		pc.focus_mode = Control.FOCUS_ALL
		pc.focus_entered.connect(func(): pc.add_theme_stylebox_override("panel", fs))
		pc.focus_exited.connect(func(): pc.add_theme_stylebox_override("panel", st))
		pc.custom_minimum_size = Vector2(300, 600)
		add_child(pc)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		pc.add_child(v)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 12)
		v.add_child(top)
		var ic := TextureRect.new()
		ic.texture = load(j["icon"]) if ResourceLoader.exists(j["icon"]) else null
		ic.custom_minimum_size = Vector2(72, 72)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		top.add_child(tv)
		var nm := Label.new()
		nm.text = j["name"]
		UI.style_title(nm, 21)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tv.add_child(nm)
		var lv := _lbl(tv, 19, Color(1.0, 0.9, 0.6))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		var bg := UI.box(Color(0.12, 0.1, 0.2, 0.9), 6, 0.0, 0.0)
		var fg := UI.box(Color(0.35, 0.85, 0.6, 0.95), 6, 0.0, 0.0)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		v.add_child(bar)
		var xp := _lbl(v, 14, Color(0.7, 0.8, 0.9))
		var desc := _lbl(v, 15, Color(0.8, 0.82, 0.9))
		desc.text = j["desc"]
		var sep := HSeparator.new()
		sep.modulate = Color(1, 0.85, 0.5, 0.4)
		v.add_child(sep)
		var body := RichTextLabel.new()
		body.bbcode_enabled = true
		body.fit_content = false
		body.scroll_active = true
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_theme_font_size_override("normal_font_size", 15)
		body.add_theme_font_size_override("bold_font_size", 15)
		body.add_theme_color_override("default_color", Color(0.88, 0.9, 0.95))
		v.add_child(body)
		cards[j["id"]] = {"panel": pc, "lv": lv, "bar": bar, "xp": xp, "body": body}


func _lbl(parent: Control, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func open(player) -> void:
	p = player
	refresh()


func focus_first() -> void:
	(cards["harvest"]["panel"] as Control).call_deferred("grab_focus")


func refresh() -> void:
	for id in cards:
		var c: Dictionary = cards[id]
		var lv := Jobs.level(id)
		var mx := Jobs.max_level(id)
		(c["lv"] as Label).text = "NIVEAU %d / %d" % [lv, mx]
		var bar: ProgressBar = c["bar"]
		if lv >= mx:
			bar.max_value = 1
			bar.value = 1
			(c["xp"] as Label).text = "Niveau maximum"
		else:
			bar.max_value = Jobs.need(lv)
			bar.value = Jobs.xp(id)
			(c["xp"] as Label).text = "Expérience %d / %d  ·  %s" % [Jobs.xp(id), Jobs.need(lv), _how(id)]
		(c["body"] as RichTextLabel).text = _body(id, lv)


func _how(id: String) -> String:
	match id:
		"harvest":
			return "+%d par récolte ou caresse" % int(AD.V["jobs.harvest.xp"])
		"pet":
			return "+%d par capture, +%d par ressource d'enclos" % [int(AD.V["jobs.pet.xp_capture"]), int(AD.V["jobs.pet.xp_produce"])]
		"craft":
			return "+XP par objet fabriqué"
	return "+XP par potion fabriquée"


## « ÉCORCE LUNAIRE » -> « Écorce lunaire ».
func _nice(n) -> String:
	var t := String(n).to_lower()
	return t.substr(0, 1).to_upper() + t.substr(1)


func _pct(x: float) -> String:
	return "%d %%" % int(round(x * 100.0))


func _body(id: String, lv: int) -> String:
	var t := ""
	if id == "harvest":
		t += "[color=#ffd98a]RESSOURCES[/color]\n"
		for e in AD.JOB_HARVEST:
			var nm := _nice(Items.LIST[e["item"]]["name"])
			if lv >= int(e["lv"]):
				var base := 1.0
				for h in AD.HARVEST:
					if h["item"] == e["item"]:
						base = float(h["drop"])
				var b := Jobs.harvest_bonus(e["item"])
				t += "[color=#8cf0b0]%s[/color] : taux %s%s\n" % [nm, _pct(base + b), ("  (+%s)" % _pct(b)) if b > 0.0 else ""]
			else:
				t += "[color=#7a7f90]%s : niveau %d[/color]\n" % [nm, int(e["lv"])]
		t += "\n[color=#a0a8c0]Chaque niveau gagné : +%s de taux sur la ressource en cours (jusqu'au déblocage de la suivante). Au-delà de 100 %% : parfois une de plus. CHANCE en plus.[/color]\n\n" % _pct(float(AD.V["jobs.harvest.bonus"]))
		t += "[color=#ffd98a]CARESSES[/color]\n"
		for e in AD.JOB_PET:
			var b := Jobs.pet_bonus(e["id"])
			if lv >= int(e["from"]):
				t += "[color=#8cf0b0]%s[/color] (niv. %d à %d) : +%s\n" % [_nice(e["name"]), int(e["from"]), int(e["to"]), _pct(b)]
			else:
				t += "[color=#7a7f90]%s : à partir du niveau %d[/color]\n" % [_nice(e["name"]), int(e["from"])]
		t += "\n[color=#a0a8c0]Caresser un animal est une récolte. Le bonus augmente ce que donne l'animal de la tranche (feuilles, velours, bois de lune).[/color]"
	elif id == "pet":
		var Pets = load("res://scripts/pets.gd")
		t += "[color=#ffd98a]ÉLEVAGE[/color]\n"
		t += "Production de l'enclos : [color=#8cf0b0]+%s[/color]\n" % _pct(Jobs.pen_bonus())
		t += "Animaux capturés : %d / %d\n" % [Settings.pets.size(), int(AD.V["pets.slots"])]
		t += "Dans l'enclos : %d / %d\n" % [Pets.pen_count(), int(AD.V["pen.slots"])]
		t += "\n[color=#a0a8c0]Capture des animaux au filet (table de création, bricoleur), puis place-les dans l'enclos près de la sphère : ils y produisent leurs ressources pendant que tu joues. Chaque niveau gagné : +%s de production.[/color]" % _pct(float(AD.V["jobs.pet.pen_bonus"]))
	else:
		t += "[color=#ffd98a]RECETTES[/color]\n"
		for r in AD.RECIPES:
			if r.get("job", "") != id:
				continue
			var nm := _nice(Items.LIST[r["id"]]["name"])
			if Jobs.recipe_lock(r) != "":
				t += "[color=#7a7f90]%s : niveau %d[/color]\n" % [nm, int(r["job_lv"])]
				continue
			var cur := Jobs.cost(r)
			var parts: Array[String] = []
			for k in cur:
				parts.append("%d × %s" % [int(cur[k]), String(Items.LIST[k]["name"]).to_lower()])
			var every := int(AD.V["jobs.herb.every"])
			var nxt := (lv / every + 1) * every
			t += "[color=#8cf0b0]%s[/color] : %s%s\n" % [nm, ", ".join(parts),
				("  [color=#a0a8c0](moins chère au niveau %d)[/color]" % nxt) if id == "herb" and nxt <= Jobs.max_level("herb") and Jobs.cost(r, Jobs.herb_tiers(r) + 1) != cur else ""]
		if id == "herb":
			t += "\n[color=#a0a8c0]Fabrique des potions à la table de création, près de la sphère. Tous les %d niveaux : -%s sur leur coût (jamais sous 1).[/color]" % [int(AD.V["jobs.herb.every"]), _pct(float(AD.V["jobs.herb.cut"]))]
		else:
			t += "\n[color=#a0a8c0]Fabrique filets, équipements et clés à la table de création, près de la sphère. Un équipement demande le niveau de bricoleur égal à son niveau requis.[/color]"
	return t
