extends Control

var _current_step:  int  = 0
var _total_steps:   int  = Dilemmas.ALL.size()

var _step_lbl:      Label
var _card_lbl:      Label
var _choice_btns:   Array[Button] = []
var _summary_lbl:   Label
var _faction_panel: Control

func _ready() -> void:
	_build_ui()
	_show_step()

func _show_step() -> void:
	if _current_step < _total_steps:
		_show_dilemma(_current_step)
	else:
		_show_summary()

func _show_dilemma(idx: int) -> void:
	_faction_panel.visible = false
	_summary_lbl.visible   = false
	_card_lbl.visible      = true

	var d: Dictionary = Dilemmas.ALL[idx]
	_card_lbl.text = str(d.get("situation", ""))
	_step_lbl.text = "Question %d / %d" % [idx + 1, _total_steps]

	var choices: Array = d.get("choices", [])
	for i: int in range(_choice_btns.size()):
		if i < choices.size():
			_choice_btns[i].visible = true
			_choice_btns[i].text    = str(choices[i].get("label", ""))
		else:
			_choice_btns[i].visible = false

func _on_choice(idx: int) -> void:
	var d: Dictionary  = Dilemmas.ALL[_current_step]
	var choices: Array = d.get("choices", [])
	if idx >= choices.size():
		return
	PersonalitySystem.apply_delta(choices[idx].get("delta", {}))
	_current_step += 1
	_show_step()

func _show_summary() -> void:
	for btn: Button in _choice_btns:
		btn.visible = false
	_card_lbl.visible  = false
	_step_lbl.text     = "Votre profil"

	var dom: String = PersonalitySystem.get_dominant()
	_summary_lbl.text = Dilemmas.SUMMARY_PHRASES.get(dom, "") + "\n\n" + Dilemmas.FACTION_PROMPT
	_summary_lbl.visible = true
	_faction_panel.visible = true

func _on_faction_selected(faction_id: String) -> void:
	GameData.faction_id = faction_id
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
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	vb.add_child(UI.sp(44))

	# Compteur d'étape
	_step_lbl = UI.lbl("", 13, UI.TEXT_DIM)
	vb.add_child(_step_lbl)

	vb.add_child(UI.sep())

	# Carte situation
	var c := UI.card(16)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(c)

	_card_lbl = Label.new()
	_card_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_lbl.add_theme_font_size_override("font_size", 15)
	_card_lbl.add_theme_color_override("font_color", UI.TEXT)
	c.add_child(_card_lbl)

	# Résumé final (caché au départ)
	_summary_lbl = UI.lbl_wrap("", 14, UI.TEXT)
	_summary_lbl.visible = false
	vb.add_child(_summary_lbl)

	vb.add_child(UI.sp(4))

	# Boutons de choix
	for i: int in range(3):
		var btn := UI.make_btn(56)
		btn.pressed.connect(func(): _on_choice(i))
		vb.add_child(btn)
		_choice_btns.append(btn)

	# Panel de sélection de faction (caché au départ)
	_faction_panel = _build_faction_panel()
	_faction_panel.visible = false
	vb.add_child(_faction_panel)

	vb.add_child(UI.sp(24))

func _build_faction_panel() -> Control:
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 10)

	var title := UI.lbl("Choisissez votre armée", 15, UI.GOLD)
	panel.add_child(title)
	panel.add_child(UI.sep())
	panel.add_child(UI.sp(4))

	var factions: Array[Dictionary] = [
		{"id": "lizards", "label": "🦎  Armée des Lézards",              "color": Color(0.13, 0.77, 0.37)},
		{"id": "egypt",   "label": "🌙  Armée d'Égypte",                "color": Color(0.96, 0.62, 0.04)},
		{"id": "angels",  "label": "✦  Armée des Anges",                "color": Color(0.85, 0.85, 1.0)},
		{"id": "robots",  "label": "⚙  Armée des Samouraïs Mécaniques", "color": Color(0.6,  0.6,  0.85)},
	]

	for f: Dictionary in factions:
		var col: Color = f.get("color", UI.TEXT)
		var btn := UI.make_btn_tinted(col, 52)
		btn.text = str(f.get("label", ""))
		var fid := str(f.get("id", ""))
		btn.pressed.connect(func(): _on_faction_selected(fid))
		panel.add_child(btn)

	return panel
