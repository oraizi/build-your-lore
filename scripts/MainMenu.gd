extends CanvasLayer

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	# Fond sombre
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.07)
	bg.anchor_right  = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.anchor_left   = 0.0
	vb.anchor_top    = 0.0
	vb.anchor_right  = 1.0
	vb.anchor_bottom = 1.0
	vb.add_theme_constant_override("separation", 24)
	add_child(vb)

	var title: Label = Label.new()
	title.text = "BUILD YOUR LORE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(0.92, 0.88, 0.75))
	vb.add_child(title)

	var sub: Label = Label.new()
	sub.text = "Commandez. Décidez. Incarnez."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.45, 0.45, 0.55))
	vb.add_child(sub)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 40)
	vb.add_child(spacer)

	var btn: Button = Button.new()
	btn.text = "Commencer l'aventure"
	btn.custom_minimum_size = Vector2(280, 58)
	btn.add_theme_font_size_override("font_size", 18)
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.20, 0.18, 0.10)
	s.corner_radius_top_left     = 10
	s.corner_radius_top_right    = 10
	s.corner_radius_bottom_left  = 10
	s.corner_radius_bottom_right = 10
	var sh: StyleBoxFlat = StyleBoxFlat.new()
	sh.bg_color = Color(0.55, 0.45, 0.15)
	sh.corner_radius_top_left     = 10
	sh.corner_radius_top_right    = 10
	sh.corner_radius_bottom_left  = 10
	sh.corner_radius_bottom_right = 10
	btn.add_theme_stylebox_override("normal", s)
	btn.add_theme_stylebox_override("hover",  sh)
	btn.add_theme_color_override("font_color", Color(0.92, 0.82, 0.50))
	btn.pressed.connect(_on_start)
	vb.add_child(btn)

	var version: Label = Label.new()
	version.text = "v0.1 — prototype"
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_font_size_override("font_size", 10)
	version.add_theme_color_override("font_color", Color(0.25, 0.25, 0.30))
	version.anchor_left   = 0.0
	version.anchor_top    = 1.0
	version.anchor_right  = 1.0
	version.anchor_bottom = 1.0
	version.offset_top    = -28.0
	add_child(version)

func _on_start() -> void:
	get_tree().change_scene_to_file("res://scenes/Onboarding.tscn")
