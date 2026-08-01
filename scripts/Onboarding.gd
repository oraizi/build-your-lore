extends CanvasLayer

var _dilemma_idx: int = 0
var _content_vb:  VBoxContainer

func _ready() -> void:
	# Reset la personnalité à chaque onboarding
	for key: String in PersonalitySystem.traits:
		PersonalitySystem.traits[key] = 25.0
	PersonalitySystem.onboarding_done = false
	_dilemma_idx = 0

	_build_shell()
	_show_dilemma()

func _build_shell() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.07)
	bg.anchor_right  = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)

	var outer: VBoxContainer = VBoxContainer.new()
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.anchor_left   = 0.0
	outer.anchor_top    = 0.0
	outer.anchor_right  = 1.0
	outer.anchor_bottom = 1.0
	outer.add_theme_constant_override("separation", 20)
	add_child(outer)

	var header: Label = Label.new()
	header.text = "Définissez votre commandement"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 20)
	header.add_theme_color_override("font_color", Color(0.75, 0.70, 0.55))
	outer.add_child(header)

	_content_vb = VBoxContainer.new()
	_content_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_content_vb.add_theme_constant_override("separation", 16)
	_content_vb.custom_minimum_size = Vector2(600.0, 0.0)
	outer.add_child(_content_vb)

func _show_dilemma() -> void:
	for c: Node in _content_vb.get_children():
		c.queue_free()

	var d: Dictionary = PersonalitySystem.DILEMMAS[_dilemma_idx]

	var step: Label = Label.new()
	step.text = "Situation %d / %d" % [_dilemma_idx + 1, PersonalitySystem.DILEMMAS.size()]
	step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	step.add_theme_font_size_override("font_size", 12)
	step.add_theme_color_override("font_color", Color(0.40, 0.40, 0.50))
	_content_vb.add_child(step)

	var situation: Label = Label.new()
	situation.text = str(d.get("situation", ""))
	situation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	situation.add_theme_font_size_override("font_size", 15)
	situation.add_theme_color_override("font_color", Color(0.88, 0.85, 0.80))
	situation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	situation.custom_minimum_size = Vector2(580.0, 0.0)
	_content_vb.add_child(situation)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	_content_vb.add_child(spacer)

	var choices: Array = d.get("choices", [])
	var colors: Array  = [Color(0.55, 0.15, 0.10), Color(0.12, 0.35, 0.58), Color(0.30, 0.25, 0.10)]
	for i: int in range(choices.size()):
		var c: Dictionary = choices[i]
		var btn: Button = Button.new()
		btn.text = str(c.get("label", ""))
		btn.custom_minimum_size = Vector2(580.0, 48.0)
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_color_override("font_color", Color(0.90, 0.88, 0.85))
		var col: Color = colors[i]
		_style_btn(btn, col * 0.65, col)
		var delta: Dictionary = c.get("delta", {})
		btn.pressed.connect(func(): _on_choice(delta))
		_content_vb.add_child(btn)

func _on_choice(delta: Dictionary) -> void:
	PersonalitySystem.apply_delta(delta)
	_dilemma_idx += 1
	if _dilemma_idx >= PersonalitySystem.DILEMMAS.size():
		PersonalitySystem.onboarding_done = true
		get_tree().change_scene_to_file("res://scenes/Battle.tscn")
	else:
		_show_dilemma()

func _style_btn(btn: Button, normal_col: Color, hover_col: Color) -> void:
	for pair: Array in [[normal_col, "normal"], [hover_col, "hover"]]:
		var s: StyleBoxFlat = StyleBoxFlat.new()
		s.bg_color = pair[0] as Color
		s.corner_radius_top_left     = 8
		s.corner_radius_top_right    = 8
		s.corner_radius_bottom_left  = 8
		s.corner_radius_bottom_right = 8
		btn.add_theme_stylebox_override(pair[1] as String, s)
