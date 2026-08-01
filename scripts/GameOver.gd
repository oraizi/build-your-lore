extends CanvasLayer

func _ready() -> void:
	# Récompense immédiate dès l'arrivée sur cet écran
	GameData.add_battle_reward(GameManager.winner == "player")
	_build_ui()

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.07)
	bg.anchor_right  = 1.0
	bg.anchor_bottom = 1.0
	add_child(bg)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment     = BoxContainer.ALIGNMENT_CENTER
	vb.anchor_left   = 0.0
	vb.anchor_top    = 0.0
	vb.anchor_right  = 1.0
	vb.anchor_bottom = 1.0
	vb.add_theme_constant_override("separation", 20)
	add_child(vb)

	var is_victory: bool = GameManager.winner == "player"

	# Résultat principal
	var result_lbl: Label = Label.new()
	result_lbl.text = "VICTOIRE !" if is_victory else "DÉFAITE…"
	result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_lbl.add_theme_font_size_override("font_size", 52)
	result_lbl.add_theme_color_override("font_color",
		Color(0.90, 0.80, 0.20) if is_victory else Color(0.65, 0.18, 0.14))
	vb.add_child(result_lbl)

	# Récompenses obtenues
	var reward_lbl: Label = Label.new()
	if is_victory:
		reward_lbl.text = "+50 💰  +10 ⭐"
	else:
		reward_lbl.text = "+10 💰  +2 ⭐"
	reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_lbl.add_theme_font_size_override("font_size", 18)
	reward_lbl.add_theme_color_override("font_color",
		Color(0.96, 0.82, 0.22) if is_victory else Color(0.60, 0.60, 0.72))
	vb.add_child(reward_lbl)

	# Trait dominant
	var dom_lbl: Label = Label.new()
	dom_lbl.text = PersonalitySystem.get_dominant().to_upper()
	dom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dom_lbl.add_theme_font_size_override("font_size", 14)
	dom_lbl.add_theme_color_override("font_color", Color(0.45, 0.45, 0.56))
	vb.add_child(dom_lbl)

	# Profil
	var profile_lbl: Label = Label.new()
	profile_lbl.text = PersonalitySystem.get_profile_description()
	profile_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	profile_lbl.add_theme_font_size_override("font_size", 15)
	profile_lbl.add_theme_color_override("font_color", Color(0.80, 0.77, 0.70))
	profile_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	profile_lbl.custom_minimum_size = Vector2(500.0, 0.0)
	vb.add_child(profile_lbl)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	vb.add_child(spacer)

	# Boutons
	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 20)
	vb.add_child(hb)

	var btn_replay: Button = Button.new()
	btn_replay.text = "Rejouer"
	btn_replay.custom_minimum_size = Vector2(200.0, 52.0)
	btn_replay.add_theme_font_size_override("font_size", 16)
	_style_btn(btn_replay, Color(0.12, 0.28, 0.58), Color(0.18, 0.40, 0.80))
	btn_replay.pressed.connect(_on_replay)
	hb.add_child(btn_replay)

	var btn_hub: Button = Button.new()
	btn_hub.text = "Retour au Hub"
	btn_hub.custom_minimum_size = Vector2(200.0, 52.0)
	btn_hub.add_theme_font_size_override("font_size", 16)
	_style_btn(btn_hub, Color(0.18, 0.14, 0.08), Color(0.38, 0.30, 0.10))
	btn_hub.pressed.connect(_on_hub)
	hb.add_child(btn_hub)

func _on_replay() -> void:
	GameManager.player_faction   = GameData.faction
	GameManager.opponent_faction = "egypt" if GameData.faction == "lizards" else "lizards"
	GameManager.restart()
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")

func _on_hub() -> void:
	get_tree().change_scene_to_file("res://scenes/Hub.tscn")

func _style_btn(btn: Button, normal_col: Color, hover_col: Color) -> void:
	for pair: Array in [[normal_col, "normal"], [hover_col, "hover"]]:
		var s: StyleBoxFlat = StyleBoxFlat.new()
		s.bg_color = pair[0] as Color
		s.corner_radius_top_left     = 8
		s.corner_radius_top_right    = 8
		s.corner_radius_bottom_left  = 8
		s.corner_radius_bottom_right = 8
		btn.add_theme_stylebox_override(pair[1] as String, s)
