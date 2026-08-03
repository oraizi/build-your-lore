extends CanvasLayer

var _turn_label:     Label
var _timer_label:    Label
var _p_moral_bar:    ProgressBar
var _o_moral_bar:    ProgressBar
var _p_label:        Label
var _o_label:        Label
var _profile_label:  Label

var _choice_panel:       Control
var _choices_hbox:       HBoxContainer
var _flavor_label:       Label
var _opponent_panel:     Control
var _opp_choices_hbox:   HBoxContainer
var _reveal_panel:       Control
var _reveal_text:        Label
var _combat_panel:       Control
var _log_label:          Label
var _next_btn:           Button

func _ready() -> void:
	_build_top_bar()
	_build_back_to_hub_btn()
	_build_choice_panel()
	_build_opponent_panel()
	_build_reveal_panel()
	_build_combat_panel()

	GameManager.phase_changed.connect(_on_phase_changed)
	GameManager.turn_ended.connect(_on_turn_ended)
	GameManager.game_over.connect(_on_game_over)
	GameManager.opponent_choice_needed.connect(_on_opponent_choice_needed)

	_profile_label.text = PersonalitySystem.get_dominant().to_upper()
	_on_phase_changed("decision")

func _process(_delta: float) -> void:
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
	p_vb.custom_minimum_size = Vector2(200.0, 0.0)
	hbox.add_child(p_vb)

	_p_label = Label.new()
	_p_label.text = "LÉZARDS"
	_p_label.add_theme_color_override("font_color", Color(0.13, 0.77, 0.37))
	_p_label.add_theme_font_size_override("font_size", 12)
	p_vb.add_child(_p_label)

	_p_moral_bar = _make_bar(Color(0.13, 0.77, 0.37), 75.0, false)
	p_vb.add_child(_p_moral_bar)

	var center: VBoxContainer = VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.custom_minimum_size = Vector2(100.0, 0.0)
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
	o_vb.custom_minimum_size = Vector2(200.0, 0.0)
	hbox.add_child(o_vb)

	_o_label = Label.new()
	_o_label.text = "EGYPT"
	_o_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_o_label.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	_o_label.add_theme_font_size_override("font_size", 12)
	o_vb.add_child(_o_label)

	_o_moral_bar = _make_bar(Color(0.96, 0.62, 0.04), 80.0, true)
	o_vb.add_child(_o_moral_bar)

# ── Retour Hub ─────────────────────────────────────────────────────
func _build_back_to_hub_btn() -> void:
	var btn := Button.new()
	btn.text = "‹ Hub"
	btn.anchor_left   = 0.0
	btn.anchor_top    = 0.0
	btn.anchor_right  = 0.0
	btn.anchor_bottom = 0.0
	btn.offset_left   = 8.0
	btn.offset_top    = 12.0
	btn.offset_right  = 88.0
	btn.offset_bottom = 52.0
	btn.z_index = 10
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75))
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.06, 0.04, 0.85)
	s.corner_radius_top_left     = 8
	s.corner_radius_top_right    = 8
	s.corner_radius_bottom_left  = 8
	s.corner_radius_bottom_right = 8
	s.border_width_left   = 1
	s.border_width_right  = 1
	s.border_width_top    = 1
	s.border_width_bottom = 1
	s.border_color = Color(0.40, 0.32, 0.10, 0.9)
	btn.add_theme_stylebox_override("normal", s)
	btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/Hub.tscn")
	)
	add_child(btn)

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

	_choices_hbox = HBoxContainer.new()
	_choices_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_choices_hbox.add_theme_constant_override("separation", 12)
	vb.add_child(_choices_hbox)

	_flavor_label = Label.new()
	_flavor_label.text = ""
	_flavor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flavor_label.add_theme_font_size_override("font_size", 11)
	_flavor_label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
	_flavor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flavor_label.custom_minimum_size = Vector2(480.0, 0.0)
	vb.add_child(_flavor_label)

func _rebuild_choice_buttons() -> void:
	for child: Node in _choices_hbox.get_children():
		child.queue_free()

	var type_colors: Dictionary = {
		"offensive": Color(0.80, 0.18, 0.16),
		"tactical":  Color(0.18, 0.42, 0.82),
		"defensive": Color(0.14, 0.62, 0.26),
	}
	for i: int in range(GameManager.player_choices.size()):
		var choice: Dictionary = GameManager.player_choices[i]
		var ctype: String = str(choice.get("type", "tactical"))
		var col: Color = type_colors.get(ctype, Color(0.3, 0.3, 0.4))
		var btn: Button = Button.new()
		btn.text = str(choice.get("label", "?"))
		btn.custom_minimum_size = Vector2(168.0, 56.0)
		btn.add_theme_font_size_override("font_size", 13)
		_style_btn(btn, col * 0.55, col * 0.88)

		var narrative: String = str(choice.get("narrative", ""))
		var show_fn := func(n: String) -> void: _flavor_label.text = n
		btn.mouse_entered.connect(show_fn.bind(narrative))
		btn.mouse_exited.connect(func() -> void: _flavor_label.text = "")

		var press_fn := func(n: int) -> void: GameManager.select_choice(n)
		btn.pressed.connect(press_fn.bind(i))

		_choices_hbox.add_child(btn)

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

	_opp_choices_hbox = HBoxContainer.new()
	_opp_choices_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_opp_choices_hbox.add_theme_constant_override("separation", 12)
	vb.add_child(_opp_choices_hbox)

func _rebuild_opp_buttons() -> void:
	for child: Node in _opp_choices_hbox.get_children():
		child.queue_free()

	var type_colors: Dictionary = {
		"offensive": Color(0.80, 0.18, 0.16),
		"tactical":  Color(0.18, 0.42, 0.82),
		"defensive": Color(0.14, 0.62, 0.26),
	}
	for i: int in range(GameManager.opponent_choices.size()):
		var choice: Dictionary = GameManager.opponent_choices[i]
		var ctype: String = str(choice.get("type", "tactical"))
		var col: Color = type_colors.get(ctype, Color(0.3, 0.3, 0.4))
		var btn: Button = Button.new()
		btn.text = str(choice.get("label", "?"))
		btn.custom_minimum_size = Vector2(158.0, 52.0)
		btn.add_theme_font_size_override("font_size", 13)
		_style_btn(btn, col * 0.55, col * 0.88)

		var press_fn := func(n: int) -> void: GameManager.select_opponent_choice(n)
		btn.pressed.connect(press_fn.bind(i))

		_opp_choices_hbox.add_child(btn)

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
	_reveal_text.add_theme_font_size_override("font_size", 15)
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

# ── Combat log panel ───────────────────────────────────────────────
func _build_combat_panel() -> void:
	_combat_panel = _make_bottom_panel(0.75)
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

	_next_btn = Button.new()
	_next_btn.text = "Tour suivant →"
	_next_btn.custom_minimum_size = Vector2(200.0, 48.0)
	_next_btn.add_theme_font_size_override("font_size", 15)
	_style_btn(_next_btn, Color(0.11, 0.26, 0.62), Color(0.16, 0.38, 0.82))
	_next_btn.pressed.connect(func() -> void: GameManager.next_turn())
	vb.add_child(_next_btn)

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
	pb.custom_minimum_size = Vector2(200.0, 14.0)
	if rtl:
		pb.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = col
	fill.corner_radius_top_left     = 4
	fill.corner_radius_top_right    = 4
	fill.corner_radius_bottom_left  = 4
	fill.corner_radius_bottom_right = 4
	pb.add_theme_stylebox_override("fill", fill)
	var bg2: StyleBoxFlat = StyleBoxFlat.new()
	bg2.bg_color = Color(0.1, 0.1, 0.15)
	bg2.corner_radius_top_left     = 4
	bg2.corner_radius_top_right    = 4
	bg2.corner_radius_bottom_left  = 4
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

# ── Callbacks ──────────────────────────────────────────────────────
func _on_opponent_choice_needed() -> void:
	_rebuild_opp_buttons()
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
	if phase != "decision":
		_flavor_label.text = ""

	if phase == "decision":
		_rebuild_choice_buttons()

	if phase == "reveal":
		var p_idx: int = GameManager.player_selected_idx
		var o_idx: int = GameManager.opponent_selected_idx
		var p_narrative: String = ""
		var o_label: String     = "?"
		if p_idx >= 0 and p_idx < GameManager.player_choices.size():
			p_narrative = str(GameManager.player_choices[p_idx].get("narrative", ""))
		if o_idx >= 0 and o_idx < GameManager.opponent_choices.size():
			o_label = str(GameManager.opponent_choices[o_idx].get("label", "?"))
		_reveal_text.text = "\"%s\"\n\nAdversaire : %s" % [p_narrative, o_label]

func _on_turn_ended(result: Dictionary) -> void:
	var lines: Array   = result.get("log", [])
	var p_delta: int   = int(result.get("p_delta", 0))
	var o_delta: int   = int(result.get("o_delta", 0))
	var joined: String = "\n".join(PackedStringArray(lines))
	_log_label.text = joined + "\n\nMoral  %s%d    Adversaire  %s%d" % [
		"+" if p_delta >= 0 else "", p_delta,
		"+" if o_delta >= 0 else "", o_delta,
	]

func _on_game_over(_winner: String) -> void:
	get_tree().change_scene_to_file("res://scenes/GameOver.tscn")
