extends Control

func _ready() -> void:
	if GameData.load_save() and GameData.onboarding_done:
		EventBus.scene_requested.emit("hub")
		return
	_build_ui()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.04, 0.07)
	add_child(bg)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 24)
	add_child(vb)

	var title := Label.new()
	title.text = "BUILD YOUR LORE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Bataille tactique narrative"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	vb.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 40.0)
	vb.add_child(spacer)

	var play_btn := Button.new()
	play_btn.text = "Nouvelle partie"
	play_btn.custom_minimum_size = Vector2(220.0, 56.0)
	play_btn.pressed.connect(func(): SceneManager._go("onboarding"))
	vb.add_child(play_btn)
