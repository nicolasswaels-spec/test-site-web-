extends VBoxContainer
## Annonce de chapitre réutilisable, dans le style du logo « Zone Zéro » :
##  - le mot CHAPITRE et le numéro : lettres de bois sculpté (images OpenArt, assets/ui/chapter/),
##    le numéro est composé de chiffres (digit_1 ... digit_9) : aucun chapitre ne demande d'image neuve ;
##  - une branche moussue en ornement ;
##  - le nom du chapitre en texte (police du jeu, couleurs du bois), sous l'ornement.
## Usage : ChapterBanner.make(1, "Une stèle, une forêt", hauteur_des_lettres)

const DIR := "res://assets/ui/chapter/"


static func make(number: int, title: String, letter_h := 110.0) -> VBoxContainer:
	var v = (load("res://scripts/chapter_banner.gd") as GDScript).new()
	v._build(number, title, letter_h)
	return v


func _build(number: int, title: String, letter_h: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", int(letter_h * 0.04))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(letter_h * 0.25))
	add_child(row)
	row.add_child(_img("chapitre", letter_h))
	var digits := HBoxContainer.new()
	digits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	digits.add_theme_constant_override("separation", int(-letter_h * 0.06))
	row.add_child(digits)
	for ch in str(number):
		var d := _img("digit_" + ch, letter_h * 1.05)
		if d:
			digits.add_child(d)
	var orn := _img("ornement", letter_h * 0.42)
	if orn:
		var oc := CenterContainer.new()
		oc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		oc.add_child(orn)
		add_child(oc)
	var name_l := Label.new()
	name_l.text = title
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_override("font", load("res://assets/fonts/LilitaOne-Regular.ttf"))
	name_l.add_theme_font_size_override("font_size", int(letter_h * 0.42))
	name_l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6))
	name_l.add_theme_color_override("font_outline_color", Color(0.24, 0.12, 0.22))
	name_l.add_theme_constant_override("outline_size", int(letter_h * 0.1))
	name_l.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.08, 0.6))
	name_l.add_theme_constant_override("shadow_offset_y", int(letter_h * 0.04))
	add_child(name_l)


## Image (hauteur imposée, largeur selon les proportions), ou null si absente.
func _img(name: String, h: float) -> TextureRect:
	var path := DIR + name + ".png"
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(h * tex.get_width() / float(tex.get_height()), h)
	return tr
