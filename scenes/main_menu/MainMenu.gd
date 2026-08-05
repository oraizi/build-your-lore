extends Control

func _ready() -> void:
	if GameData.load_save() and GameData.onboarding_done:
		EventBus.scene_requested.emit("hub")
		return
	_build_ui()

func _build_ui() -> void:
	UI.bg(self)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)
	vb.offset_left  = 36.0
	vb.offset_right = -36.0
	add_child(vb)

	vb.add_child(UI.sp_flex())

	var title := UI.lbl("BUILD YOUR LORE", 30, UI.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	vb.add_child(UI.sp(10))

	var deco := UI.lbl("─── ◆ ───", 13, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.45))
	deco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(deco)

	vb.add_child(UI.sp(10))

	var sub := UI.lbl("Bataille tactique narrative", 15, UI.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	vb.add_child(UI.sp(60))

	var btn := UI.make_cta(60)
	btn.text = "✦  Nouvelle partie"
	btn.pressed.connect(func(): SceneManager._go("onboarding"))
	vb.add_child(btn)

	vb.add_child(UI.sp_flex())
