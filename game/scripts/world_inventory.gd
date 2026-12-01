extends ColorRect
## Inventaire du monde ouvert (provisoire) : « INVENTAIRE », le pistolet usé en grand (3D, il tourne
## lentement), et une grille de cases encore vides. Même interface que inventory_ui.gd
## (open(), next_page(), visible) pour que hud.gd puisse l'utiliser à sa place.

const UI = preload("res://scripts/ui.gd")
const PistolView = preload("res://scripts/pistol_view.gd")
const COLS := 8
const ROWS := 3

var p
var view
var slots: Array[PanelContainer] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.04, 0.03, 0.11, 0.7))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS     # le pistolet tourne même jeu en pause
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(col)

	var title := Label.new()
	title.text = "INVENTAIRE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 64)
	title.add_theme_color_override("font_color", UI.YELLOW)
	col.add_child(title)

	# --- le pistolet en gros plan
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.14, 0.75), 18, 10.0, 10.0))
	col.add_child(frame)
	view = PistolView.new(Vector2(980, 400))
	frame.add_child(view)

	var name_l := Label.new()
	name_l.text = "PISTOLET USÉ"
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override("font_size", 28)
	name_l.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	col.add_child(name_l)
	var desc := Label.new()
	desc.text = "Trouvé à ton réveil, près de la sphère. Son cristal est gris et éteint."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	col.add_child(desc)

	# --- cases (vides pour l'instant)
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var gc := CenterContainer.new()
	gc.add_child(grid)
	col.add_child(gc)
	for i in COLS * ROWS:
		var s := PanelContainer.new()
		s.custom_minimum_size = Vector2(84, 84)
		var st := UI.box(Color(0.08, 0.07, 0.18, 0.8), 10, 6.0, 6.0)
		st.border_color = Color(1.0, 0.8, 0.42, 0.22)
		st.set_border_width_all(2)
		s.add_theme_stylebox_override("panel", st)
		grid.add_child(s)
		slots.append(s)

	var hint := Label.new()
	hint.text = "I / Échap / Select : fermer"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	col.add_child(hint)


func open(player) -> void:
	p = player
	visible = true
	view.reset_pose()


func next_page(_dir: int) -> void:
	pass
