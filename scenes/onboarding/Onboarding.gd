extends Control

var _current_step:  int  = 0
var _total_steps:   int  = Dilemmas.ALL.size()
var _selected_idx:  int  = -1

var _banner_lbl:    Label
var _body_lbl:      Label
var _choice_btns:   Array[Button] = []
var _choice_labels: Array[String] = []
var _continue_btn:  Button
var _dilemma_view:  Control
var _faction_panel: Control

# Summary step
var _step_lbl:      Label
var _name_edit:     LineEdit
var _profile_lbl:   Label
var _expanded_idx:  int = -1
var _expand_panels: Array = []

func _ready() -> void:
	_build_ui()
	_show_step()

func _show_step() -> void:
	if _current_step < _total_steps:
		_show_dilemma(_current_step)
	else:
		_show_summary()

func _show_dilemma(idx: int) -> void:
	_dilemma_view.visible  = true
	_faction_panel.visible = false

	var d: Dictionary = Dilemmas.ALL[idx]
	_banner_lbl.text = "Choix %d / %d" % [idx + 1, _total_steps]
	_body_lbl.text   = str(d.get("situation", ""))

	_selected_idx = -1
	_continue_btn.disabled = true
	_choice_labels.clear()

	var choices: Array = d.get("choices", [])
	for i: int in range(_choice_btns.size()):
		if i < choices.size():
			var label := str(choices[i].get("label", ""))
			_choice_labels.append(label)
			_choice_btns[i].text    = label
			_choice_btns[i].visible = true
		else:
			_choice_labels.append("")
			_choice_btns[i].visible = false

	_refresh_choice_styles()

func _on_choice_select(idx: int) -> void:
	_selected_idx = idx
	_continue_btn.disabled = false
	_refresh_choice_styles()

func _refresh_choice_styles() -> void:
	const STRIP     := Color(0.68, 0.58, 0.42)
	const STRIP_SEL := Color(0.92, 0.86, 0.72)
	for i: int in range(_choice_btns.size()):
		var b := _choice_btns[i]
		if i == _selected_idx:
			b.add_theme_stylebox_override("normal", UI._strip_box(STRIP_SEL))
			b.add_theme_stylebox_override("focus",  UI._strip_box(STRIP_SEL))
			if i < _choice_labels.size():
				b.text = "◁  " + _choice_labels[i]
		else:
			b.add_theme_stylebox_override("normal", UI._strip_box(STRIP))
			b.add_theme_stylebox_override("focus",  UI._strip_box(STRIP))
			if i < _choice_labels.size():
				b.text = _choice_labels[i]

func _on_continue() -> void:
	if _selected_idx < 0:
		return
	var d: Dictionary  = Dilemmas.ALL[_current_step]
	var choices: Array = d.get("choices", [])
	if _selected_idx >= choices.size():
		return
	PersonalitySystem.apply_delta(choices[_selected_idx].get("delta", {}))
	_current_step += 1
	_show_step()

func _show_summary() -> void:
	_dilemma_view.visible  = false
	_faction_panel.visible = true
	_banner_lbl.text       = "Votre Profil"

	var dom: String = PersonalitySystem.get_dominant()
	_profile_lbl.text = Dilemmas.SUMMARY_PHRASES.get(dom, "")
	if GameData.leader_name != "Commandant":
		_name_edit.text = GameData.leader_name

# ── Accordion factions ────────────────────────────────────────────
func _on_faction_header(idx: int) -> void:
	if _expanded_idx == idx:
		_expand_panels[idx].visible = false
		_expanded_idx = -1
		return
	if _expanded_idx >= 0 and _expanded_idx < _expand_panels.size():
		_expand_panels[_expanded_idx].visible = false
	_expanded_idx = idx
	_expand_panels[idx].visible = true

func _on_faction_selected(faction_id: String) -> void:
	var name_val := _name_edit.text.strip_edges()
	GameData.leader_name    = name_val if name_val != "" else "Commandant"
	GameData.faction_id     = faction_id
	GameData.onboarding_done = true
	ReputationSystem.init_faction(faction_id)
	GameData.save()
	EventBus.onboarding_complete.emit()
	EventBus.scene_requested.emit("hub")

# ── Construction UI ───────────────────────────────────────────────
func _build_ui() -> void:
	UI.bg(self)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",  28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	margin.add_child(vb)

	vb.add_child(UI.sp(40))

	# Bannière toujours visible (titre de l'étape)
	var banner_pc := UI.make_banner("", 17)
	banner_pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banner_lbl = banner_pc.get_child(0)
	vb.add_child(banner_pc)

	vb.add_child(UI.sp(24))

	# ── Vue dilemme ──────────────────────────────────────────────
	_dilemma_view = VBoxContainer.new()
	_dilemma_view.add_theme_constant_override("separation", 0)
	vb.add_child(_dilemma_view)

	# Texte de situation (grand, blanc, sur le fond)
	_body_lbl = UI.lbl_title_wrap("", 16, UI.TEXT)
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dilemma_view.add_child(_body_lbl)

	_dilemma_view.add_child(UI.sp(20))

	# Carte-scroll parchemin : choix + bouton continuer
	var scroll_card := UI.card_scroll(18)
	scroll_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dilemma_view.add_child(scroll_card)

	var card_vb := VBoxContainer.new()
	card_vb.add_theme_constant_override("separation", 8)
	scroll_card.add_child(card_vb)

	for i: int in range(3):
		var btn := UI.make_btn_scroll_choice(52)
		var ii  := i
		btn.pressed.connect(func(): _on_choice_select(ii))
		card_vb.add_child(btn)
		_choice_btns.append(btn)

	card_vb.add_child(UI.sp(10))

	_continue_btn = UI.make_btn_green(50)
	_continue_btn.text     = "Continuer"
	_continue_btn.disabled = true
	_continue_btn.pressed.connect(_on_continue)
	card_vb.add_child(_continue_btn)

	# ── Vue résumé / factions (cachée au départ) ─────────────────
	_faction_panel = _build_faction_panel()
	_faction_panel.visible = false
	vb.add_child(_faction_panel)

	vb.add_child(UI.sp(20))

	# Pied de page
	var footer := UI.lbl_wrap(
		"À mesure que l'aventure suivra son cours, son caractère continuera de s'affirmer ou se métamorphosera selon vos choix…",
		12, UI.TEXT_DIM
	)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(footer)

	vb.add_child(UI.sp(32))

func _build_faction_panel() -> Control:
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 12)

	_step_lbl = UI.lbl_title("", 13, UI.TEXT)
	_step_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	panel.add_child(_step_lbl)

	# Champ nom
	var nom_lbl := UI.lbl_title("NOM :", 13, UI.TEXT)
	nom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	panel.add_child(nom_lbl)

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Votre nom de commandant"
	_name_edit.custom_minimum_size = Vector2(0, 48)
	var input_style := StyleBoxFlat.new()
	input_style.bg_color = UI.CARD
	input_style.corner_radius_top_left     = 5
	input_style.corner_radius_top_right    = 5
	input_style.corner_radius_bottom_left  = 5
	input_style.corner_radius_bottom_right = 5
	input_style.content_margin_left   = 14
	input_style.content_margin_right  = 14
	input_style.content_margin_top    = 10
	input_style.content_margin_bottom = 10
	_name_edit.add_theme_stylebox_override("normal", input_style)
	_name_edit.add_theme_stylebox_override("focus",  input_style)
	_name_edit.add_theme_color_override("font_color",
		UI.TEXT_CARD)
	_name_edit.add_theme_color_override("font_placeholder_color",
		Color(UI.TEXT_CARD.r, UI.TEXT_CARD.g, UI.TEXT_CARD.b, 0.45))
	_name_edit.text_changed.connect(func(t: String): GameData.leader_name = t)
	panel.add_child(_name_edit)

	_profile_lbl = UI.lbl_title_wrap("", 13, UI.TEXT)
	_profile_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	panel.add_child(_profile_lbl)

	panel.add_child(UI.sp(4))

	var prompt := UI.lbl_title_wrap(Dilemmas.FACTION_PROMPT, 13, UI.TEXT)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	panel.add_child(prompt)

	panel.add_child(UI.sp(8))

	var factions: Array[Dictionary] = [
		{"id": "lizards", "label": "Armée des Lézards",
		 "color": Color(0.13, 0.77, 0.37),
		 "desc": "Les lézards sont des combattants féroces et passionnés par la guerre, leur honneur est basé sur la victoire. Vos actes sur le champ de bataille vous fera gagner leur confiance."},
		{"id": "egypt", "label": "Armée d'Égypte",
		 "color": Color(0.96, 0.62, 0.04),
		 "desc": "Héritiers d'une civilisation millénaire, les soldats d'Égypte combattent avec discipline et mysticisme. La gloire de leurs pharaons les guide vers la victoire éternelle."},
		{"id": "angels", "label": "Armée des Anges",
		 "color": Color(0.85, 0.85, 1.0),
		 "desc": "Guerriers célestes animés par une foi inébranlable, les Anges protègent les innocents et châtient les oppresseurs. Leur lumière est à la fois bouclier et lame."},
		{"id": "robots", "label": "Armée des Samouraïs Robotiques",
		 "color": Color(0.6, 0.6, 0.85),
		 "desc": "Alliance redoutable entre l'acier du samouraï et la précision de la machine, ces guerriers synthétiques combinent honneur ancestral et efficacité mécanique."},
	]

	_expand_panels = []

	for i: int in range(factions.size()):
		var f    := factions[i]
		var fid  := str(f["id"])
		var flbl := str(f["label"])
		var fdsc := str(f["desc"])
		var ii   := i

		var hdr := UI.make_btn(52)
		hdr.text = flbl + "   ▾"
		hdr.pressed.connect(func(): _on_faction_header(ii))
		panel.add_child(hdr)

		var expand_card := UI.card(16)
		expand_card.visible = false
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 14)
		expand_card.add_child(cvb)

		cvb.add_child(UI.lbl_title(flbl, 15, UI.TEXT_CARD))

		var dlbl := UI.lbl_wrap(fdsc, 13, UI.TEXT_CARD)
		dlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvb.add_child(dlbl)

		var choisir := UI.make_btn_dark(48)
		choisir.text = "Choisir"
		choisir.pressed.connect(func(): _on_faction_selected(fid))
		cvb.add_child(choisir)

		panel.add_child(expand_card)
		_expand_panels.append(expand_card)

	return panel
