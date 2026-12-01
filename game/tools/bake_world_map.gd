extends SceneTree
## Calcule la carte du monde ouvert à partir du VRAI relief (world_stream.gd : hauteur, lacs, sentiers,
## densité de forêt) et l'enregistre dans assets/ui/world_map.png (style carte peinte, ombrage du relief).
## À relancer si le relief, les lacs ou les sentiers changent :
##   godot --headless --path game -s tools/bake_world_map.gd

const SIZE := 1024
const OUT := "res://assets/ui/world_map.png"


func _initialize() -> void:
	var WS = load("res://scripts/world_stream.gd")
	var st = WS.new()
	st.clear_center = Vector3(2, 0, 2)
	var world: float = 3600.0
	var px := world / SIZE
	var t0 := Time.get_ticks_msec()
	# hauteurs (une case = px mètres)
	var h := PackedFloat32Array()
	h.resize(SIZE * SIZE)
	for j in SIZE:
		var z := -world * 0.5 + (j + 0.5) * px
		for i in SIZE:
			var x := -world * 0.5 + (i + 0.5) * px
			h[j * SIZE + i] = st.height_at(x, z)
	print("hauteurs : ", Time.get_ticks_msec() - t0, " ms")
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var light := Vector3(-0.6, 0.75, -0.45).normalized()
	var noise := FastNoiseLite.new()
	noise.frequency = 0.08
	for j in SIZE:
		var z := -world * 0.5 + (j + 0.5) * px
		for i in SIZE:
			var x := -world * 0.5 + (i + 0.5) * px
			var hv := h[j * SIZE + i]
			var hl := h[j * SIZE + maxi(i - 1, 0)]
			var hr := h[j * SIZE + mini(i + 1, SIZE - 1)]
			var hu := h[maxi(j - 1, 0) * SIZE + i]
			var hd := h[mini(j + 1, SIZE - 1) * SIZE + i]
			var n := Vector3(hl - hr, 2.0 * px, hu - hd).normalized()
			var shade := clampf(n.dot(light) * 1.15, 0.35, 1.25)
			var slope := 1.0 - n.y
			var c: Color
			if hv < st.WATER_Y + 0.05:
				# lac : plus clair près des berges
				var depth := clampf((st.WATER_Y - hv) / st.MAX_DEPTH, 0.0, 1.0)
				c = Color(0.30, 0.55, 0.62).lerp(Color(0.12, 0.30, 0.42), depth)
				img.set_pixel(i, j, c)
				continue
			# sol : forêt basse (vert sombre) -> collines -> roche violette en altitude
			c = Color(0.36, 0.50, 0.36).lerp(Color(0.27, 0.40, 0.33), clampf(hv / 25.0, 0.0, 1.0))
			c = c.lerp(Color(0.48, 0.44, 0.52), clampf((hv - 28.0) / 30.0, 0.0, 1.0))
			c = c.lerp(Color(0.62, 0.60, 0.66), clampf((hv - 70.0) / 30.0, 0.0, 1.0))
			c = c.lerp(Color(0.45, 0.42, 0.50), clampf((slope - 0.12) * 4.0, 0.0, 0.7))
			# densité de forêt (même formule que les arbres) : petits points d'arbres plus sombres
			var dens := 0.5 + 0.5 * sin(x * 0.011 + 1.3) * cos(z * 0.013 - 0.4) + 0.35 * sin(x * 0.031 + z * 0.027)
			var speck := noise.get_noise_2d(i * 3.0, j * 3.0)
			if hv < 40.0 and speck > 0.45 - clampf(dens, 0.0, 1.0) * 0.5:
				c = c.darkened(0.22)
			# berges claires
			if hv < st.WATER_Y + 0.9:
				c = c.lerp(Color(0.62, 0.58, 0.45), 0.6)
			c = c * shade
			# sentiers
			if st.on_path(Vector3(x, 0, z), 0.0):
				c = c.lerp(Color(0.80, 0.70, 0.50), 0.75)
			img.set_pixel(i, j, Color(c.r, c.g, c.b))
	# ton parchemin : léger voile chaud et vignette
	for j in SIZE:
		for i in SIZE:
			var c := img.get_pixel(i, j)
			var dx := (i - SIZE * 0.5) / (SIZE * 0.5)
			var dy := (j - SIZE * 0.5) / (SIZE * 0.5)
			var v := clampf(1.0 - (dx * dx + dy * dy) * 0.18, 0.75, 1.0)
			c = c.lerp(Color(0.85, 0.76, 0.58), 0.12) * v
			img.set_pixel(i, j, c)
	img.save_png(OUT)
	print("carte : ", OUT, " en ", Time.get_ticks_msec() - t0, " ms")
	quit()
