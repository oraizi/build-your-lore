extends CanvasLayer

var _dilemma_idx:  int = 0
var _content_vb:   VBoxContainer
var _name_edit:    LineEdit

func _ready() -> void:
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
	outer.alignment     = BoxContainer.ALIGNMENT_CENTER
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

# ── Helpers ────────────────────────────────────────────────────────────
func _clear_content() -> void:
	for c: Node in _content_vb.get_children():
		c.queue_free()

func _spacer(h: float) -> Control:
	var s: Control = Control.new()
	s.custom_minimum_size = Vector2(0.0, h)
	return s

func _style_btn(btn: Button, normal_col: Color, hover_col: Color) -> void:
	for pair: Array in [[normal_col, "normal"], [hover_col, "hover"]]:
		var s: StyleBoxFlat = StyleBoxFlat.new()
		s.bg_color = pair[0] as Color
		s.corner_radius_top_left     = 8
		s.corner_radius_top_right    = 8
		s.corner_radius_bottom_left  = 8
		s.corner_radius_bottom_right = 8
		btn.add_theme_stylebox_override(pair[1] as String, s)

# ── Step 1-3 : Dilemmes ────────────────────────────────────────────────
func _show_dilemma() -> void:
	_clear_content()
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

	_content_vb.add_child(_spacer(8.0))

	var choices: Array = d.get("choices", [])
	var colors: Array  = [Color(0.55, 0.15, 0.10), Color(0.12, 0.35, 0.58), Color(0.30, 0.25, 0.10)]
	for i: int in range(choices.size()):
		var c: Dictionary = choices[i]
		var btn: Button = Button.new()
		btn.text = str(c.get("label", ""))
		btn.custom_minimum_size = Vector2(580.0, 48.0)
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_color_override("font_color", Color(0.90, 0.88, 0.85))
		_style_btn(btn, colors[i] * 0.65, colors[i])
		var delta: Dictionary = c.get("delta", {})
		btn.pressed.connect(_on_dilemma_choice.bind(delta))
		_content_vb.add_child(btn)

func _on_dilemma_choice(delta: Dictionary) -> void:
	PersonalitySystem.apply_delta(delta)
	_dilemma_idx += 1
	if _dilemma_idx >= PersonalitySystem.DILEMMAS.size():
		PersonalitySystem.onboarding_done = true
		_show_name_input()
	else:
		_show_dilemma()

# ── Step 4 : Nom du dirigeant ──────────────────────────────────────────
func _show_name_input() -> void:
	_clear_content()

	var title: Label = Label.new()
	title.text = "Comment s'appelle votre dirigeant ?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.80, 0.75, 0.60))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(560.0, 0.0)
	_content_vb.add_child(title)

	_content_vb.add_child(_spacer(16.0))

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Votre nom…"
	_name_edit.custom_minimum_size = Vector2(480.0, 58.0)
	_name_edit.add_theme_font_size_override("font_size", 18)
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content_vb.add_child(_name_edit)

	_content_vb.add_child(_spacer(16.0))

	var btn: Button = Button.new()
	btn.text = "Confirmer"
	btn.custom_minimum_size = Vector2(280.0, 52.0)
	btn.add_theme_font_size_override("font_size", 16)
	_style_btn(btn, Color(0.12, 0.26, 0.54), Color(0.18, 0.38, 0.76))
	btn.pressed.connect(_on_name_confirmed)
	_content_vb.add_child(btn)

func _on_name_confirmed() -> void:
	var n: String = _name_edit.text.strip_edges() if _name_edit != null else ""
	GameData.dirigeant_name = n if n.length() > 0 else "Dirigeant"
	_show_faction_choice()

# ── Step 5 : Choix de faction ──────────────────────────────────────────
func _show_faction_choice() -> void:
	_clear_content()

	var narrative: Label = Label.new()
	narrative.text = "Après avoir été mené dans de nombreuses batailles en tant que mercenaire, c'est à ton tour de choisir quelle faction tu veux mener aux combats."
	narrative.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	narrative.add_theme_font_size_override("font_size", 15)
	narrative.add_theme_color_override("font_color", Color(0.80, 0.78, 0.72))
	narrative.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	narrative.custom_minimum_size = Vector2(580.0, 0.0)
	_content_vb.add_child(narrative)

	_content_vb.add_child(_spacer(24.0))

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 24)
	_content_vb.add_child(hb)

	var btn_l: Button = Button.new()
	btn_l.text = "⚔  LÉZARDS"
	btn_l.custom_minimum_size = Vector2(240.0, 72.0)
	btn_l.add_theme_font_size_override("font_size", 18)
	btn_l.add_theme_color_override("font_color", Color(0.13, 0.77, 0.37))
	_style_btn(btn_l, Color(0.05, 0.22, 0.10), Color(0.08, 0.35, 0.17))
	btn_l.pressed.connect(_finish.bind("lizards"))
	hb.add_child(btn_l)

	var btn_e: Button = Button.new()
	btn_e.text = "☥  EGYPT"
	btn_e.custom_minimum_size = Vector2(240.0, 72.0)
	btn_e.add_theme_font_size_override("font_size", 18)
	btn_e.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	_style_btn(btn_e, Color(0.28, 0.16, 0.02), Color(0.45, 0.26, 0.04))
	btn_e.pressed.connect(_finish.bind("egypt"))
	hb.add_child(btn_e)

	_content_vb.add_child(_spacer(16.0))

	var profile_lbl: Label = Label.new()
	profile_lbl.text = PersonalitySystem.get_profile_description()
	profile_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	profile_lbl.add_theme_font_size_override("font_size", 12)
	profile_lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.58))
	profile_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	profile_lbl.custom_minimum_size = Vector2(560.0, 0.0)
	_content_vb.add_child(profile_lbl)

func _finish(chosen_faction: String) -> void:
	GameData.faction = chosen_faction
	GameData.save()
	get_tree().change_scene_to_file("res://scenes/Hub.tscn")
