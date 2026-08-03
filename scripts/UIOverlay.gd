extends CanvasLayer

# ── UI refs ────────────────────────────────────────────────────────
var _turn_label:      Label
var _timer_label:     Label
var _p_moral_bar:     ProgressBar
var _o_moral_bar:     ProgressBar
var _p_label:         Label
var _o_label:         Label
var _profile_label:   Label

var _onboarding_panel: Control
var _dilemma_idx:      int = 0

var _choice_panel:   Control
var _flavor_label:   Label
var _choice_btn_refs: Array[Array] = []   # [[Button, "choice_type"], ...]
var _opponent_panel: Control
var _reveal_panel:   Control
var _reveal_text:    Label
var _combat_panel:   Control
var _log_label:      Label
var _next_btn:       Button
var _restart_btn:    Button

func _ready() -> void:
	_build_top_bar()
	_build_onboarding_panel()
	_build_choice_panel()
	_build_opponent_panel()
	_build_reveal_panel()
	_build_combat_panel()

	GameManager.phase_changed.connect(_on_phase_changed)
	GameManager.turn_ended.connect(_on_turn_ended)
	GameManager.game_over.connect(_on_game_over)
	GameManager.opponent_choice_needed.connect(_on_opponent_choice_needed)
	PersonalitySystem.onboarding_complete.connect(_on_onboarding_complete)

	if PersonalitySystem.onboarding_done:
		_on_phase_changed("decision")
	else:
		_show_only(_onboarding_panel)
		_advance_dilemma()

func _process(_delta: float) -> void:
	if not PersonalitySystem.onboarding_done: return
	_p_moral_bar.value = GameManager.player_moral
	_o_moral_bar.value = GameManager.opponent_moral
	_p_label.text = "LÉZARDS  %.0f%%" % GameManager.player_moral
	_o_label.text = "%.0f%%  EGYPT"   % GameManager.opponent_moral
	if GameManager.current_phase == GameManager.Phase.DECISION:
		_timer_label.text = "%d" % ceili(GameManager.timer)

# ── Top bar ────────────────────────────────────────────────────────
func _build_top_bar() -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.anchor_left   = 0.0
	bar.anchor_top    = 0.0
	bar.anchor_right  = 1.0
	bar.anchor_bottom = 0.0
	bar.offset_bottom = 72.0
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.08, 0.92)
	bar.add_theme_stylebox_override("panel", bg)
	add_child(bar)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(hbox)

	var p_vb: VBoxContainer = VBoxContainer.new()
	p_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	p_vb.custom_minimum_size = Vector2(280.0, 0.0)
	hbox.add_child(p_vb)

	_p_label = Label.new()
	_p_label.text = "LÉZARDS  75%"
	_p_label.add_theme_color_override("font_color", Color(0.13, 0.77, 0.37))
	_p_label.add_theme_font_size_override("font_size", 12)
	p_vb.add_child(_p_label)

	_p_moral_bar = _make_bar(Color(0.13, 0.77, 0.37), 75.0, false)
	p_vb.add_child(_p_moral_bar)

	var center: VBoxContainer = VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.custom_minimum_size = Vector2(160.0, 0.0)
	hbox.add_child(center)

	_turn_label = Label.new()
	_turn_label.text = "TOUR 1"
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_label.add_theme_font_size_override("font_size", 14)
	_turn_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	center.add_child(_turn_label)

	_timer_label = Label.new()
	_timer_label.text = "20"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 26)
	_timer_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	center.add_child(_timer_label)

	_profile_label = Label.new()
	_profile_label.text = ""
	_profile_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_profile_label.add_theme_font_size_override("font_size", 10)
	_profile_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	center.add_child(_profile_label)

	var o_vb: VBoxContainer = VBoxContainer.new()
	o_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	o_vb.custom_minimum_size = Vector2(280.0, 0.0)
	hbox.add_child(o_vb)

	_o_label = Label.new()
	_o_label.text = "80%  EGYPT"
	_o_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_o_label.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	_o_label.add_theme_font_size_override("font_size", 12)
	o_vb.add_child(_o_label)

	_o_moral_bar = _make_bar(Color(0.96, 0.62, 0.04), 80.0, true)
	o_vb.add_child(_o_moral_bar)

# ── Onboarding panel ───────────────────────────────────────────────
func _build_onboarding_panel() -> void:
	_onboarding_panel = _make_bottom_panel(0.52)
	_onboarding_panel.visible = false

func _advance_dilemma() -> void:
	# Clear previous children
	for c: Node in _onboarding_panel.get_children():
		c.queue_free()

	var d: Dictionary = PersonalitySystem.DILEMMAS[_dilemma_idx]

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_onboarding_panel.add_child(vb)

	var step: Label = Label.new()
	step.text = "Situation %d / %d" % [_dilemma_idx + 1, PersonalitySystem.DILEMMAS.size()]
	step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	step.add_theme_font_size_override("font_size", 11)
	step.add_theme_color_override("font_color", Color(0.45, 0.45, 0.55))
	vb.add_child(step)

	var sit: Label = Label.new()
	sit.text = str(d.get("situation", ""))
	sit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sit.add_theme_font_size_override("font_size", 14)
	sit.add_theme_color_override("font_color", Color(0.90, 0.88, 0.85))
	sit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sit.custom_minimum_size = Vector2(560.0, 0.0)
	vb.add_child(sit)

	var choices: Array = d.get("choices", [])
	for i: int in range(choices.size()):
		var c: Dictionary = choices[i]
		var btn: Button = Button.new()
		btn.text = str(c.get("label", ""))
		btn.custom_minimum_size = Vector2(540.0, 44.0)
		btn.add_theme_font_size_override("font_size", 13)
		var col: Color = [
			Color(0.55, 0.15, 0.10),
			Color(0.12, 0.35, 0.58),
			Color(0.30, 0.25, 0.10),
		][i]
		_style_btn(btn, col * 0.65, col * 1.0)
		var delta: Dictionary = c.get("delta", {})
		btn.pressed.connect(_on_dilemma_choice.bind(delta))
		vb.add_child(btn)

func _on_dilemma_choice(delta: Dictionary) -> void:
	PersonalitySystem.apply_delta(delta)
	_dilemma_idx += 1
	if _dilemma_idx >= PersonalitySystem.DILEMMAS.size():
		PersonalitySystem.onboarding_done = true
		PersonalitySystem.onboarding_complete.emit(PersonalitySystem.leader_name)
	else:
		_advance_dilemma()

func _on_onboarding_complete(_lname: String) -> void:
	_onboarding_panel.visible = false
	_profile_label.text = PersonalitySystem.get_dominant().to_upper()
	_refresh_choice_labels()
	_on_phase_changed("decision")

# ── Choice panel ───────────────────────────────────────────────────
func _build_choice_panel() -> void:
	_choice_panel = _make_bottom_panel(0.80)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_choice_panel.add_child(vb)

	var lbl: Label = Label.new()
	lbl.text = "Choisissez votre stratégie"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.72))
	vb.add_child(lbl)

	# _flavor_label doit exister avant _add_choice_btn qui le référence
	_flavor_label = Label.new()
	_flavor_label.text = ""
	_flavor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flavor_label.add_theme_font_size_override("font_size", 11)
	_flavor_label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
	_flavor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flavor_label.custom_minimum_size = Vector2(480.0, 0.0)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 18)
	vb.add_child(hb)

	_add_choice_btn(hb, "offensive", Color(0.80, 0.18, 0.16))
	_add_choice_btn(hb, "tactical",  Color(0.18, 0.42, 0.82))
	_add_choice_btn(hb, "defensive", Color(0.14, 0.62, 0.26))

	vb.add_child(_flavor_label)

func _add_choice_btn(parent: HBoxContainer, choice: String, col: Color) -> void:
	var btn: Button = Button.new()
	btn.text = choice   # placeholder, mis à jour après onboarding
	btn.custom_minimum_size = Vector2(168.0, 52.0)
	btn.add_theme_font_size_override("font_size", 14)
	_style_btn(btn, col * 0.55, col * 0.88)
	btn.mouse_entered.connect(_flavor_label.set.bind("text", PersonalitySystem.flavor_order(choice)))
	btn.mouse_exited.connect(_flavor_label.set.bind("text", ""))
	btn.pressed.connect(GameManager.select_choice.bind(choice))
	parent.add_child(btn)
	_choice_btn_refs.append([btn, choice])

func _refresh_choice_labels() -> void:
	var labels: Dictionary = PersonalitySystem.get_choice_labels()
	for pair: Array in _choice_btn_refs:
		var btn: Button  = pair[0]
		var key: String  = pair[1]
		btn.text = str(labels.get(key, key))

# ── Opponent choice panel ──────────────────────────────────────────
func _build_opponent_panel() -> void:
	_opponent_panel = _make_bottom_panel(0.80)
	_opponent_panel.visible = false

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_opponent_panel.add_child(vb)

	var lbl: Label = Label.new()
	lbl.text = "Stratégie de l'adversaire (EGYPT)"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	vb.add_child(lbl)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 18)
	vb.add_child(hb)

	_add_opp_btn(hb, "⚔  Offensive", "offensive", Color(0.80, 0.18, 0.16))
	_add_opp_btn(hb, "⚡  Tactique",  "tactical",  Color(0.18, 0.42, 0.82))
	_add_opp_btn(hb, "🛡  Défensive", "defensive", Color(0.14, 0.62, 0.26))

func _add_opp_btn(parent: HBoxContainer, txt: String, choice: String, col: Color) -> void:
	var btn: Button = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(158.0, 52.0)
	btn.add_theme_font_size_override("font_size", 15)
	_style_btn(btn, col * 0.55, col * 0.88)
	btn.pressed.connect(GameManager.select_opponent_choice.bind(choice))
	parent.add_child(btn)

# ── Reveal panel ───────────────────────────────────────────────────
func _build_reveal_panel() -> void:
	_reveal_panel = _make_bottom_panel(0.80)
	_reveal_panel.visible = false

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_reveal_panel.add_child(vb)

	_reveal_text = Label.new()
	_reveal_text.text = ""
	_reveal_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reveal_text.add_theme_font_size_override("font_size", 16)
	_reveal_text.add_theme_color_override("font_color", Color(0.92, 0.92, 0.96))
	_reveal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reveal_text.custom_minimum_size = Vector2(520.0, 0.0)
	vb.add_child(_reveal_text)

	var sub: Label = Label.new()
	sub.text = "Résolution en cours…"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color(0.48, 0.48, 0.58))
	sub.add_theme_font_size_override("font_size", 12)
	vb.add_child(sub)

# ── Combat result panel ────────────────────────────────────────────
func _build_combat_panel() -> void:
	_combat_panel = _make_bottom_panel(0.72)
	_combat_panel.visible = false

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_combat_panel.add_child(vb)

	_log_label = Label.new()
	_log_label.text = ""
	_log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log_label.add_theme_font_size_override("font_size", 13)
	_log_label.add_theme_color_override("font_color", Color(0.80, 0.80, 0.86))
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.custom_minimum_size = Vector2(520.0, 0.0)
	vb.add_child(_log_label)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)

	_next_btn = Button.new()
	_next_btn.text = "Tour suivant →"
	_next_btn.custom_minimum_size = Vector2(180.0, 46.0)
	_next_btn.add_theme_font_size_override("font_size", 15)
	_style_btn(_next_btn, Color(0.11, 0.26, 0.62), Color(0.16, 0.38, 0.82))
	_next_btn.pressed.connect(_on_next_pressed)
	hb.add_child(_next_btn)

	_restart_btn = Button.new()
	_restart_btn.text = "Recommencer"
	_restart_btn.custom_minimum_size = Vector2(180.0, 46.0)
	_restart_btn.add_theme_font_size_override("font_size", 15)
	_style_btn(_restart_btn, Color(0.38, 0.10, 0.10), Color(0.62, 0.14, 0.14))
	_restart_btn.pressed.connect(_on_restart_pressed)
	_restart_btn.visible = false
	hb.add_child(_restart_btn)

# ── Helpers ────────────────────────────────────────────────────────
func _make_bottom_panel(top_frac: float) -> PanelContainer:
	var pc: PanelContainer = PanelContainer.new()
	pc.anchor_left   = 0.0
	pc.anchor_top    = top_frac
	pc.anchor_right  = 1.0
	pc.anchor_bottom = 1.0
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.04, 0.10, 0.93)
	s.corner_radius_top_left  = 14
	s.corner_radius_top_right = 14
	pc.add_theme_stylebox_override("panel", s)
	add_child(pc)
	return pc

func _make_bar(col: Color, val: float, rtl: bool) -> ProgressBar:
	var pb: ProgressBar = ProgressBar.new()
	pb.max_value = 100.0
	pb.value = val
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(280.0, 14.0)
	if rtl:
		pb.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = col
	fill.corner_radius_top_left    = 4
	fill.corner_radius_top_right   = 4
	fill.corner_radius_bottom_left = 4
	fill.corner_radius_bottom_right = 4
	pb.add_theme_stylebox_override("fill", fill)
	var bg2: StyleBoxFlat = StyleBoxFlat.new()
	bg2.bg_color = Color(0.1, 0.1, 0.15)
	bg2.corner_radius_top_left    = 4
	bg2.corner_radius_top_right   = 4
	bg2.corner_radius_bottom_left = 4
	bg2.corner_radius_bottom_right = 4
	pb.add_theme_stylebox_override("background", bg2)
	return pb

func _style_btn(btn: Button, normal_col: Color, hover_col: Color) -> void:
	for pair: Array in [[normal_col, "normal"], [hover_col, "hover"]]:
		var s: StyleBoxFlat = StyleBoxFlat.new()
		s.bg_color = pair[0] as Color
		s.corner_radius_top_left     = 8
		s.corner_radius_top_right    = 8
		s.corner_radius_bottom_left  = 8
		s.corner_radius_bottom_right = 8
		btn.add_theme_stylebox_override(pair[1] as String, s)

func _show_only(panel: Control) -> void:
	for p: Control in [_onboarding_panel, _choice_panel, _opponent_panel,
					   _reveal_panel, _combat_panel]:
		if p != null:
			p.visible = (p == panel)

# ── Callbacks ──────────────────────────────────────────────────────
func _on_next_pressed()    -> void: GameManager.next_turn()
func _on_restart_pressed() -> void:
	PersonalitySystem.onboarding_done = false
	PersonalitySystem.onboarding_complete.disconnect(_on_onboarding_complete)
	PersonalitySystem.onboarding_complete.connect(_on_onboarding_complete)
	for key: String in PersonalitySystem.traits:
		PersonalitySystem.traits[key] = 25.0
	_dilemma_idx = 0
	GameManager.restart()
	_show_only(_onboarding_panel)
	_advance_dilemma()

func _on_opponent_choice_needed() -> void:
	_choice_panel.visible   = false
	_opponent_panel.visible = true
	_timer_label.visible    = false

func _on_phase_changed(phase: String) -> void:
	_turn_label.text        = "TOUR %d" % GameManager.turn
	_choice_panel.visible   = phase == "decision"
	_opponent_panel.visible = false
	_reveal_panel.visible   = phase == "reveal"
	_combat_panel.visible   = phase == "combat"
	_timer_label.visible    = phase == "decision"
	_flavor_label.text      = "" if phase != "decision" else _flavor_label.text

	if phase == "reveal":
		var p_flavor: String = PersonalitySystem.flavor_order(GameManager.player_selected)
		var o: String        = _choice_name(GameManager.opponent_selected)
		_reveal_text.text    = "\"%s\"\n\nAdversaire : %s" % [p_flavor, o]

	if phase == "decision":
		_next_btn.visible    = true
		_restart_btn.visible = false

func _on_turn_ended(result: Dictionary) -> void:
	var lines: Array   = result.get("log", [])
	var p_delta: int   = int(result.get("p_delta", 0))
	var o_delta: int   = int(result.get("o_delta", 0))
	var joined: String = "\n".join(PackedStringArray(lines))
	_log_label.text = joined + "\n\nMoral  %s%d    Adversaire  %s%d" % [
		"+" if p_delta >= 0 else "", p_delta,
		"+" if o_delta >= 0 else "", o_delta
	]

func _on_game_over(w: String) -> void:
	_combat_panel.visible = true
	_choice_panel.visible = false
	_reveal_panel.visible = false
	if w == "player":
		_log_label.text = "VICTOIRE !\n\n%s" % PersonalitySystem.get_profile_description()
	else:
		_log_label.text = "DÉFAITE…\n\n%s" % PersonalitySystem.get_profile_description()
	_next_btn.visible    = false
	_restart_btn.visible = true

func _choice_name(c: String) -> String:
	match c:
		"offensive": return "Offensive"
		"tactical":  return "Tactique"
		"defensive": return "Défensive"
	return c
