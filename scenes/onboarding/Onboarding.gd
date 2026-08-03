extends Control

var _current_step:  int  = 0   # 0-4 = dilemmes, 5 = résumé+faction
var _total_steps:   int  = Dilemmas.ALL.size()   # 5

var _situation_lbl: RichTextLabel
var _choice_btns:   Array[Button] = []
var _step_lbl:      Label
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

	var d: Dictionary = Dilemmas.ALL[idx]
	_situation_lbl.text = str(d.get("situation", ""))
	_step_lbl.text      = "Question %d / %d" % [idx + 1, _total_steps]

	var choices: Array = d.get("choices", [])
	for i: int in range(_choice_btns.size()):
		if i < choices.size():
			_choice_btns[i].visible = true
			_choice_btns[i].text    = str(choices[i].get("label", ""))
		else:
			_choice_btns[i].visible = false

func _on_choice(idx: int) -> void:
	var d: Dictionary      = Dilemmas.ALL[_current_step]
	var choices: Array     = d.get("choices", [])
	if idx >= choices.size():
		return
	var delta: Dictionary  = choices[idx].get("delta", {})
	PersonalitySystem.apply_delta(delta)
	_current_step += 1
	_show_step()

func _show_summary() -> void:
	for btn: Button in _choice_btns:
		btn.visible = false
	_situation_lbl.visible = false
	_step_lbl.text         = ""
	_summary_lbl.visible   = true

	var dom: String = PersonalitySystem.get_dominant()
	var summary: String = Dilemmas.SUMMARY_PHRASES.get(dom, "")
	_summary_lbl.text = summary + "\n\n" + Dilemmas.FACTION_PROMPT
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
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.05, 0.08)
	add_child(bg)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 18)
	vb.offset_left   = 30.0
	vb.offset_right  = -30.0
	vb.offset_top    = 40.0
	vb.offset_bottom = -30.0
	add_child(vb)

	_step_lbl = Label.new()
	_step_lbl.add_theme_font_size_override("font_size", 11)
	_step_lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	vb.add_child(_step_lbl)

	_situation_lbl = RichTextLabel.new()
	_situation_lbl.bbcode_enabled = false
	_situation_lbl.custom_minimum_size = Vector2(0.0, 140.0)
	_situation_lbl.add_theme_font_size_override("normal_font_size", 15)
	_situation_lbl.add_theme_color_override("default_color", Color(0.92, 0.92, 0.95))
	vb.add_child(_situation_lbl)

	for i: int in range(3):
		var btn := Button.new()
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0.0, 54.0)
		btn.pressed.connect(func(): _on_choice(i))
		vb.add_child(btn)
		_choice_btns.append(btn)

	_summary_lbl = Label.new()
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.visible = false
	_summary_lbl.add_theme_font_size_override("font_size", 14)
	_summary_lbl.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	vb.add_child(_summary_lbl)

	_faction_panel = _build_faction_panel()
	_faction_panel.visible = false
	vb.add_child(_faction_panel)

func _build_faction_panel() -> Control:
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 10)

	var factions := [
		{"id": "lizards", "label": "🦎 Armée des Lézards",             "color": Color(0.13, 0.77, 0.37)},
		{"id": "egypt",   "label": "🌙 Armée d'Égypte",               "color": Color(0.96, 0.62, 0.04)},
		{"id": "angels",  "label": "✦ Armée des Anges",               "color": Color(0.85, 0.85, 1.0)},
		{"id": "robots",  "label": "⚙ Armée des Samouraïs Mécaniques", "color": Color(0.6, 0.6, 0.85)},
	]

	for f: Dictionary in factions:
		var btn := Button.new()
		btn.text = str(f.get("label", ""))
		btn.custom_minimum_size = Vector2(0.0, 52.0)
		var fid := str(f.get("id", ""))
		btn.pressed.connect(func(): _on_faction_selected(fid))
		panel.add_child(btn)

	return panel
