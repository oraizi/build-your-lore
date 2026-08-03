extends CanvasLayer

@onready var game_manager: GameManager = $"../GameManager"
@onready var game_board:   GameBoard    = $"../GameBoard"

var _turn_lbl:    Label
var _timer_lbl:   Label
var _p_bar:       ProgressBar
var _o_bar:       ProgressBar
var _p_moral_lbl: Label
var _o_moral_lbl: Label
var _map_lbl:     Label

var _choice_panel:  Control
var _choice_btns:   Array = []
var _flavor_lbl:    Label

var _reveal_panel:  Control
var _reveal_lbl:    Label

var _combat_panel:  Control
var _log_lbl:       Label
var _quality_lbl:   Label
var _next_btn:      Button

var _back_btn:      Button

func _ready() -> void:
	_build_ui()
	game_manager.phase_changed.connect(_on_phase)
	game_manager.turn_ended.connect(_on_turn_ended)
	game_manager.game_over.connect(_on_game_over)
	game_manager.choices_ready.connect(_on_choices_ready)
	EventBus.moral_changed.connect(_on_moral_changed)

func _process(_delta: float) -> void:
	_turn_lbl.text = "TOUR %d" % game_manager.turn
	if game_manager.current_phase == GameManager.Phase.DECISION:
		_timer_lbl.text = "%d" % ceili(game_manager.timer)
	_p_bar.value = game_manager.player_moral
	_o_bar.value = game_manager.opponent_moral

# ── Phases ────────────────────────────────────────────────────────
func _on_phase(phase: String) -> void:
	_choice_panel.visible  = phase == "decision"
	_reveal_panel.visible  = phase == "reveal"
	_combat_panel.visible  = phase == "combat"

func _disconnect_hover(btn: Button) -> void:
	for conn: Dictionary in btn.mouse_entered.get_connections():
		btn.mouse_entered.disconnect(conn["callable"])
	for conn: Dictionary in btn.mouse_exited.get_connections():
		btn.mouse_exited.disconnect(conn["callable"])

func _on_choices_ready(choices: Array, allow_intervention: bool) -> void:
	for i: int in range(_choice_btns.size()):
		var btn: Button = _choice_btns[i]
		_disconnect_hover(btn)

		if i >= choices.size():
			btn.visible = false
			continue
		var c: Dictionary = choices[i]
		btn.visible = true
		btn.text    = c.get("narrative", "?")
		btn.mouse_entered.connect(func(): game_board.show_preview(c, game_manager.player_units, true))
		btn.mouse_exited.connect(func(): game_board.clear_preview())

func _on_choice_pressed(idx: int) -> void:
	game_board.clear_preview()
	game_manager.select_choice(idx)
	_reveal_lbl.text = "Décision confirmée. En attente de résolution..."

func _on_turn_ended(result: Dictionary) -> void:
	game_board.update_units(game_manager.player_units, game_manager.opponent_units)
	_log_lbl.text = "\n".join(result.get("log", []))

	# Signal qualité de décision
	var quality: String = result.get("quality_signal", "neutral")
	match quality:
		"bad":
			_quality_lbl.text = "⚠ Décision coûteuse — le moral baisse"
			_quality_lbl.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
		"good":
			_quality_lbl.text = "✓ Bonne décision tactique"
			_quality_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5))
		_:
			_quality_lbl.text = ""

func _on_game_over(winner: String) -> void:
	_combat_panel.visible = false
	# Transition vers post_battle gérée par SceneManager

func _on_moral_changed(is_player: bool, new_val: float, delta: float) -> void:
	if is_player:
		_p_moral_lbl.text = "%.0f%%" % new_val
		_p_bar.value      = new_val
	else:
		_o_moral_lbl.text = "%.0f%%" % new_val
		_o_bar.value      = new_val

# ── Construction UI ───────────────────────────────────────────────
func _build_ui() -> void:
	_build_top_bar()
	_build_choice_panel()
	_build_reveal_panel()
	_build_combat_panel()
	_build_back_btn()

func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 72.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.08, 0.92)
	bar.add_theme_stylebox_override("panel", bg)
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(hbox)

	# Joueur
	var p_vb := VBoxContainer.new()
	p_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	p_vb.custom_minimum_size = Vector2(200.0, 0.0)
	hbox.add_child(p_vb)

	_p_moral_lbl = _make_label("JOUEUR", 12, Color(0.13, 0.77, 0.37))
	p_vb.add_child(_p_moral_lbl)
	_p_bar = _make_bar(Color(0.13, 0.77, 0.37))
	p_vb.add_child(_p_bar)

	# Centre
	var c_vb := VBoxContainer.new()
	c_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	c_vb.custom_minimum_size = Vector2(120.0, 0.0)
	hbox.add_child(c_vb)

	_turn_lbl  = _make_label("TOUR 1", 14, Color(0.85, 0.85, 0.85))
	_turn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_vb.add_child(_turn_lbl)

	_timer_lbl = _make_label("20", 28, Color(1.0, 0.85, 0.2))
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_vb.add_child(_timer_lbl)

	_map_lbl = _make_label("", 9, Color(0.5, 0.5, 0.6))
	_map_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_vb.add_child(_map_lbl)

	# Adversaire
	var o_vb := VBoxContainer.new()
	o_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	o_vb.custom_minimum_size = Vector2(200.0, 0.0)
	hbox.add_child(o_vb)

	_o_moral_lbl = _make_label("ADVERSAIRE", 12, Color(0.96, 0.62, 0.04))
	o_vb.add_child(_o_moral_lbl)
	_o_bar = _make_bar(Color(0.96, 0.62, 0.04))
	o_vb.add_child(_o_bar)

func _build_choice_panel() -> void:
	_choice_panel = PanelContainer.new()
	_choice_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_choice_panel.offset_top = -300.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.08, 0.88)
	_choice_panel.add_theme_stylebox_override("panel", bg)
	add_child(_choice_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_choice_panel.add_child(vb)

	_flavor_lbl = _make_label("", 11, Color(0.6, 0.65, 0.8))
	_flavor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_flavor_lbl)

	for i: int in range(3):
		var btn := Button.new()
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0.0, 60.0)
		btn.pressed.connect(func(): _on_choice_pressed(i))
		vb.add_child(btn)
		_choice_btns.append(btn)

func _build_reveal_panel() -> void:
	_reveal_panel = PanelContainer.new()
	_reveal_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_reveal_panel.offset_top = -180.0
	_reveal_panel.visible    = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.08, 0.88)
	_reveal_panel.add_theme_stylebox_override("panel", bg)
	add_child(_reveal_panel)

	_reveal_lbl = _make_label("Révélation en cours...", 14, Color(0.9, 0.9, 0.9))
	_reveal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reveal_panel.add_child(_reveal_lbl)

func _build_combat_panel() -> void:
	_combat_panel = PanelContainer.new()
	_combat_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_combat_panel.offset_top = -260.0
	_combat_panel.visible    = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.08, 0.88)
	_combat_panel.add_theme_stylebox_override("panel", bg)
	add_child(_combat_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_combat_panel.add_child(vb)

	_log_lbl = _make_label("", 12, Color(0.85, 0.85, 0.85))
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_log_lbl)

	_quality_lbl = _make_label("", 12, Color.WHITE)
	_quality_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_quality_lbl)

	_next_btn = Button.new()
	_next_btn.text = "Tour suivant →"
	_next_btn.pressed.connect(func(): game_manager.next_turn())
	vb.add_child(_next_btn)

func _build_back_btn() -> void:
	_back_btn = Button.new()
	_back_btn.text = "← Hub"
	_back_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_back_btn.offset_right  = 80.0
	_back_btn.offset_bottom = 36.0
	_back_btn.offset_top    = 78.0
	_back_btn.pressed.connect(func(): EventBus.scene_requested.emit("hub"))
	add_child(_back_btn)

func set_map_label(map_id: String) -> void:
	_map_lbl.text = GameConstants.MAP_LABELS.get(map_id, "")

# ── Helpers ───────────────────────────────────────────────────────
func _make_label(text: String, size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _make_bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value     = GameConstants.MORAL_START
	bar.custom_minimum_size = Vector2(160.0, 10.0)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.15, 0.15, 0.15)
	bar.add_theme_stylebox_override("background", bg)
	bar.show_percentage = false
	return bar
