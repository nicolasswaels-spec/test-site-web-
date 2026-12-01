extends ColorRect
## « Le Livre des Sphères » (posé devant la stèle de départ) : un livre ouvert, l'histoire à gauche,
## les illustrations à droite, puis le manuel du voyageur. ◀ / ▶ (flèches, A / D, LB / RB) pour
## tourner les pages, Échap / B pour fermer. Même interface que les autres menus du HUD
## (open(), next_page(), visible).

const UI = preload("res://scripts/ui.gd")

signal close_requested

const INK := Color(0.24, 0.15, 0.09)
const INK_SOFT := Color(0.38, 0.27, 0.17)
const PARCHMENT := Color(0.93, 0.86, 0.70)
const LEATHER := Color(0.27, 0.15, 0.10)

## Doubles pages : titre, texte (BBCode), images (dossier assets/book), légende.
const PAGES := [
	{"title": "LE LIVRE DES SPHÈRES",
	 "text": "[i]Si tu lis ces lignes, voyageur, c'est que tu t'es réveillé près de la stèle.[/i]\n\nCe livre raconte ce que l'on sait des sphères, et ce qui s'est passé dans cette forêt.\n\nLis-le jusqu'au bout : la dernière page explique ce que tu peux faire.",
	 "images": ["sphere"], "caption": "La sphère et sa stèle runique."},
	{"title": "I. LE VILLAGE DE LA CLAIRIÈRE",
	 "text": "Il y a longtemps, au cœur de cette forêt, vivait un village paisible.\n\nAu centre de la place se dressait une stèle de pierre gravée de runes. Sur elle reposait une sphère de verre turquoise, et dans la sphère brillait un losange de lumière.\n\nChaque jour, des fidèles encapuchonnés venaient prier autour d'elle.",
	 "images": ["village"], "caption": "Le village, au temps où la sphère était bleue."},
	{"title": "II. UN OBJET SACRÉ",
	 "text": "Un jour, un jeune garçon demanda à son père :\n\n[i]« Papa, c'est quoi, cette sphère ? »[/i]\n\nLe père s'agenouilla et répondit :\n\n[i]« C'est un objet sacré qui permet l'équilibre de notre monde. Il est précieux. »[/i]\n\nPersonne n'avait le droit de la toucher.",
	 "images": ["reponse"], "caption": "Le père et son fils, près de la stèle."},
	{"title": "III. LE CRÉPUSCULE",
	 "text": "Mais le garçon n'oublia pas la sphère.\n\nUn soir, quand la place fut vide et que les fidèles furent rentrés chez eux, il revint seul.\n\nLa sphère semblait l'appeler. Il s'approcha, et tendit la main.",
	 "images": ["crepuscule"], "caption": "La place déserte, au coucher du soleil."},
	{"title": "IV. LA SPHÈRE ROUGE",
	 "text": "À l'instant où ses doigts touchèrent le verre, le losange se mit à tourner.\n\nDes veines rouges coururent dans la sphère, puis elle tout entière devint rouge sang, et un grondement sourd s'éleva de la stèle.\n\nL'équilibre venait de se rompre.",
	 "images": ["rouge"], "caption": "La sphère s'embrase."},
	{"title": "V. LES AUTRES SPHÈRES",
	 "text": "La sphère du village n'était pas seule.\n\nAu même instant, loin d'ici, d'autres sphères rougirent elles aussi : dans les terres de feu, au pied du volcan, et tout là-haut, sur l'île des nuages.\n\nPartout, les créatures d'os se réveillèrent.",
	 "images": ["volcan", "ciel"], "caption": "Les sphères du volcan et des nuages."},
	{"title": "VI. L'ÉCLAIR",
	 "text": "Dans la forêt, la sphère rouge grandit encore, battant comme un cœur.\n\nPuis un éclair blanc, aveuglant, déchira la nuit.\n\nPersonne ne sait ce qu'il advint du village, ni du garçon.",
	 "images": ["foret_rouge"], "caption": "Avant l'éclair."},
	{"title": "VII. LE VOYAGEUR",
	 "text": "C'est ici que tu t'es réveillé, au pied de la stèle, sans aucun souvenir.\n\nLa sphère a retrouvé sa couleur bleue, mais sa lumière est faible, comme épuisée.\n\nQui es-tu ? Pourquoi es-tu là ? Peut-être les sphères le savent-elles.",
	 "images": ["voyageur"], "caption": "Le réveil, à l'aube."},
	{"title": "VIII. LE PISTOLET ÉTEINT",
	 "text": "Près de toi, dans la mousse, t'attendait ce vieux pistolet.\n\nSon cristal est gris, éteint, comme mort. Il tire encore, mais faiblement.\n\nOn raconte que les sphères peuvent rallumer les cristaux de ceux qui les défendent...",
	 "images": ["pistolet"], "caption": "Le pistolet usé, au cristal gris."},
	{"title": "MANUEL DU VOYAGEUR",
	 "text": "[b]Se déplacer[/b] : ZQSD / stick gauche, courir : Maj / stick enfoncé, sauter : Espace / A.\n[b]Tirer[/b] : clic gauche / RT, viser : clic droit / LT, recharger : R / X.\n[b]Inventaire[/b] : I / Select.\n[b]Interagir[/b] (livre, sphère, caresser un chat mousse) : E / X.\n\n[b]Explorer[/b] : la forêt est immense. Suis les sentiers : lacs, ruines, tour, cercle de pierres et camp t'attendent.",
	 "images": [], "caption": "",
	 "right": "[b]La sphère[/b]\n\nApproche-toi de la sphère et interagis avec elle :\n\n• ta [b]réputation[/b] auprès des sphères ;\n• les [b]quêtes[/b] et les [b]défis[/b] (bientôt) ;\n• [b]Lancer la défense[/b] : protège la sphère contre les vagues de squelettes.\n\n[i]Bonne route, voyageur.[/i]"},
]

var p
var page := 0
var title_l: Label
var text_l: RichTextLabel
var right_box: VBoxContainer
var page_l: Label
var prev_b: Button
var next_b: Button
var _tex := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.03, 0.02, 0.06, 0.72))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	cc.add_child(outer)
	# couverture de cuir
	var cover := PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = LEATHER
	cs.set_corner_radius_all(16)
	cs.border_color = Color(0.55, 0.40, 0.18)
	cs.set_border_width_all(4)
	cs.shadow_color = Color(0, 0, 0, 0.6)
	cs.shadow_size = 24
	cs.content_margin_left = 22
	cs.content_margin_right = 22
	cs.content_margin_top = 22
	cs.content_margin_bottom = 22
	cover.add_theme_stylebox_override("panel", cs)
	outer.add_child(cover)
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	cover.add_child(spread)
	# page de gauche : titre + texte
	var left := _page(true)
	spread.add_child(left)
	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 18)
	left.add_child(lcol)
	title_l = Label.new()
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_l.add_theme_font_size_override("font_size", 34)
	title_l.add_theme_color_override("font_color", Color(0.45, 0.20, 0.10))
	title_l.add_theme_constant_override("outline_size", 0)
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lcol.add_child(title_l)
	lcol.add_child(_ornament())
	text_l = RichTextLabel.new()
	text_l.bbcode_enabled = true
	text_l.fit_content = true
	text_l.scroll_active = false
	text_l.custom_minimum_size = Vector2(560, 0)
	text_l.add_theme_font_size_override("normal_font_size", 23)
	text_l.add_theme_font_size_override("italics_font_size", 23)
	text_l.add_theme_font_size_override("bold_font_size", 23)
	text_l.add_theme_color_override("default_color", INK)
	lcol.add_child(text_l)
	# reliure
	var spine := ColorRect.new()
	spine.color = Color(0.55, 0.45, 0.30)
	spine.custom_minimum_size = Vector2(6, 0)
	spread.add_child(spine)
	# page de droite : illustrations + légende
	var right := _page(false)
	spread.add_child(right)
	right_box = VBoxContainer.new()
	right_box.alignment = BoxContainer.ALIGNMENT_CENTER
	right_box.add_theme_constant_override("separation", 12)
	right.add_child(right_box)
	# navigation
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 30)
	outer.add_child(nav)
	prev_b = _nav_button("◀  PAGE PRÉCÉDENTE")
	prev_b.pressed.connect(func(): next_page(-1))
	nav.add_child(prev_b)
	page_l = Label.new()
	page_l.add_theme_font_size_override("font_size", 20)
	page_l.add_theme_color_override("font_color", Color(1, 0.9, 0.7))
	nav.add_child(page_l)
	next_b = _nav_button("PAGE SUIVANTE  ▶")
	next_b.pressed.connect(func(): next_page(1))
	nav.add_child(next_b)
	var close := _nav_button("FERMER")
	close.pressed.connect(func(): close_requested.emit())
	nav.add_child(close)
	var hint := Label.new()
	hint.text = "◀ ▶ / A D / LB RB : tourner les pages · Échap / B : fermer"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	outer.add_child(hint)


func _page(is_left: bool) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(660, 640)
	var st := StyleBoxFlat.new()
	st.bg_color = PARCHMENT
	st.border_color = Color(0.72, 0.60, 0.40)
	st.set_border_width_all(2)
	if is_left:
		st.corner_radius_top_left = 8
		st.corner_radius_bottom_left = 8
	else:
		st.corner_radius_top_right = 8
		st.corner_radius_bottom_right = 8
	st.content_margin_left = 46
	st.content_margin_right = 46
	st.content_margin_top = 40
	st.content_margin_bottom = 36
	pc.add_theme_stylebox_override("panel", st)
	return pc


func _ornament() -> Label:
	var o := Label.new()
	o.text = "◆ ── ◇ ── ◆"
	o.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	o.add_theme_font_size_override("font_size", 18)
	o.add_theme_color_override("font_color", Color(0.55, 0.38, 0.18))
	o.add_theme_constant_override("outline_size", 0)
	return o


func _nav_button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(0, 44)
	return b


func _texture(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load("res://assets/book/%s.jpg" % name)
	return _tex[name]


func _show() -> void:
	var d: Dictionary = PAGES[page]
	title_l.text = d["title"]
	text_l.text = d["text"]
	for c in right_box.get_children():
		c.queue_free()
	var imgs: Array = d["images"]
	for im in imgs:
		var frame := PanelContainer.new()
		var fs := StyleBoxFlat.new()
		fs.bg_color = Color(0.35, 0.24, 0.14)
		fs.set_content_margin_all(5)
		frame.add_theme_stylebox_override("panel", fs)
		var tr := TextureRect.new()
		tr.texture = _texture(im)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(560, 313 if imgs.size() == 1 else 240)
		frame.add_child(tr)
		right_box.add_child(frame)
	if d.has("right"):
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.fit_content = true
		rt.scroll_active = false
		rt.custom_minimum_size = Vector2(560, 0)
		rt.add_theme_font_size_override("normal_font_size", 23)
		rt.add_theme_font_size_override("italics_font_size", 23)
		rt.add_theme_font_size_override("bold_font_size", 23)
		rt.add_theme_color_override("default_color", INK)
		rt.text = d["right"]
		right_box.add_child(rt)
	if d["caption"] != "":
		var cap := Label.new()
		cap.text = d["caption"]
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.add_theme_font_size_override("font_size", 19)
		cap.add_theme_color_override("font_color", INK_SOFT)
		cap.add_theme_constant_override("outline_size", 0)
		right_box.add_child(cap)
	page_l.text = "%d / %d" % [page + 1, PAGES.size()]
	prev_b.disabled = page == 0
	next_b.disabled = page == PAGES.size() - 1


func open(player) -> void:
	p = player
	visible = true
	_show()
	(next_b if not next_b.disabled else prev_b).call_deferred("grab_focus")


func next_page(dir: int) -> void:
	var np := clampi(page + dir, 0, PAGES.size() - 1)
	if np == page:
		return
	page = np
	Sfx.play("equip", -10.0)
	_show()


## Touches propres au livre (appelé par hud.gd) ; renvoie vrai si l'évènement est utilisé.
func handle(ev: InputEvent) -> bool:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_LEFT, KEY_A, KEY_Q:
				next_page(-1)
				return true
			KEY_RIGHT, KEY_D:
				next_page(1)
				return true
	return false
