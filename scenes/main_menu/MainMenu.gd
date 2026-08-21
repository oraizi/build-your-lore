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

	# Bannière titre
	var banner := UI.make_banner("TACTILORD", 20)
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(banner)

	vb.add_child(UI.sp(36))

	# Texte d'accroche narratif
	var body := UI.lbl_title_wrap(
		"Les décisions que vous vous apprêtez à prendre façonneront l'âme de votre personnage et dicteront la suite de votre épopée…",
		16, UI.TEXT
	)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(body)

	vb.add_child(UI.sp(52))

	# Bouton principal
	var btn := UI.make_btn_green(58)
	btn.text = "Nouvelle partie"
	btn.pressed.connect(func(): SceneManager._go("onboarding"))
	vb.add_child(btn)

	vb.add_child(UI.sp(36))

	# Pied de page italique
	var footer := UI.lbl_wrap(
		"À mesure que l'aventure suivra son cours, son caractère continuera de s'affirmer ou se métamorphosera selon vos choix…",
		12, UI.TEXT_DIM
	)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(footer)

	vb.add_child(UI.sp_flex())
