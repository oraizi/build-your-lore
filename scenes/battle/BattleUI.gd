extends CanvasLayer

@onready var game_manager: GameManager = $"../GameManager"
@onready var game_board:   GameBoard    = $"../GameBoard"

var _ui_root: Control

var _turn_lbl:    Label
var _timer_lbl:   Label
var _p_bar:       ProgressBar
var _o_bar:       ProgressBar
var _p_moral_lbl: Label
var _o_moral_lbl: Label
var _map_lbl:     Label

var _forfeit_lbl: Label

var _choice_panel: Control
var _choice_btns:  Array = []
var _flavor_lbl:   Label

var _reveal_panel: Control
var _reveal_lbl:   Label

var _combat_panel: Control
var _log_lbl:      Label
var _quality_lbl:  Label
var _next_btn:     Button

var _back_btn: Button

# 400px : place confortable pour barres moral + 3 boutons avec texte long
const PANEL_H := 400.0

func _ready() -> void:
	_build_ui()
	game_manager.phase_changed.connect(_on_phase)
	game_manager.turn_ended.connect(_on_turn_ended)
	game_manager.game_over.connect(_on_game_over)
	game_manager.choices_ready.connect(_on_choices_ready)
	game_manager.forfeit_warning.connect(_on_forfeit_warning)
	EventBus.moral_changed.connect(_on_moral_changed)
	# Après que Godot a finalisé le layout, on positionne les panels avec la
	# vraie taille du viewport (les anchors BOTTOM ne sont fiables qu'à ce moment).
	call_deferred("_reposition_panels")

func _process(_delta: float) -> void:
	_turn_lbl.text = "TOUR %d" % game_manager.turn
	if game_manager.current_phase == GameManager.Phase.DECISION:
		_timer_lbl.text = "%d" % ceili(game_manager.timer)
	_p_bar.value = game_manager.player_moral
	_o_bar.value = game_manager.opponent_moral

# ── Phases ────────────────────────────────────────────────────────
func _on_phase(phase: String) -> void:
	_choice_panel.visible = phase == "decision"
	_reveal_panel.visible = phase == "reveal"
	_combat_panel.visible = phase == "combat"

func _on_choices_ready(choices: Array, _allow_intervention: bool) -> void:
	for i: int in range(_choice_btns.size()):
		var btn: Button = _choice_btns[i]
		if i >= choices.size():
			btn.visible = false
			continue
		btn.visible = true
		btn.text    = choices[i].get("narrative", "?")

func _on_choice_pressed(idx: int) -> void:
	game_manager.select_choice(idx)
	_reveal_lbl.text = "Décision confirmée. En attente de résolution..."

func _on_turn_ended(result: Dictionary) -> void:
	game_board.update_units(game_manager.player_units, game_manager.opponent_units)
	_log_lbl.text = "\n".join(result.get("log", []))
	var quality: String = result.get("quality_signal", "neutral")
	match quality:
		"bad":
			_quality_lbl.text = "⚠ Décision coûteuse"
			_quality_lbl.add_theme_color_override("font_color", UI.RED)
		"good":
			_quality_lbl.text = "✓ Bonne décision tactique"
			_quality_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5))
		_:
			_quality_lbl.text = ""

func _on_forfeit_warning(turns: int) -> void:
	if turns >= 3:
		_forfeit_lbl.text = "FORFAIT — commandement abandonné."
		_forfeit_lbl.add_theme_color_override("font_color", UI.RED)
	else:
		var rem: int = 3 - turns
		_forfeit_lbl.text = "⚠ %d tour(s) sans décision = forfait" % rem
		_forfeit_lbl.add_theme_color_override("font_color", UI.GOLD)
	_forfeit_lbl.visible = true

func _on_game_over(_winner: String) -> void:
	_combat_panel.visible = false
	_forfeit_lbl.visible  = false

func _on_moral_changed(is_player: bool, new_val: float, _delta: float) -> void:
	if is_player:
		_p_moral_lbl.text = "%.0f" % new_val
		_p_bar.value      = new_val
	else:
		_o_moral_lbl.text = "%.0f" % new_val
		_o_bar.value      = new_val

# ── Construction UI ───────────────────────────────────────────────
func _build_ui() -> void:
	# Racine Control plein écran : les enfants peuvent ancrer à bottom/right correctement
	_ui_root = Control.new()
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui_root)

	_build_top_bar()
	_build_forfeit_label()
	_build_choice_panel()
	_build_reveal_panel()
	_build_combat_panel()
	_build_back_btn()

# ── Barre supérieure ──────────────────────────────────────────────
func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 52.0
	bar.add_theme_stylebox_override("panel", _panel_style(UI.BG, 0.94))
	_ui_root.add_child(bar)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(hb)

	_turn_lbl = UI.lbl_title("TOUR 1", 12, UI.TEXT_DIM)
	_turn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_turn_lbl)

	_timer_lbl = UI.lbl_title("20", 26, UI.GOLD)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.custom_minimum_size = Vector2(56.0, 0.0)
	hb.add_child(_timer_lbl)

	_map_lbl = UI.lbl("", 11, UI.TEXT_DIM)
	_map_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_map_lbl)

	_p_moral_lbl = UI.lbl("", 1, Color.TRANSPARENT)
	_o_moral_lbl = UI.lbl("", 1, Color.TRANSPARENT)

# ── Avertissement forfait ─────────────────────────────────────────
func _build_forfeit_label() -> void:
	_forfeit_lbl = UI.lbl_wrap("", 12, UI.GOLD)
	_forfeit_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_forfeit_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_forfeit_lbl.offset_top    = 56.0
	_forfeit_lbl.offset_bottom = 90.0
	_forfeit_lbl.visible = false
	_ui_root.add_child(_forfeit_lbl)

# ── Panneau de choix ──────────────────────────────────────────────
func _build_choice_panel() -> void:
	_choice_panel = PanelContainer.new()
	_choice_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_choice_panel.offset_top    = -PANEL_H
	_choice_panel.offset_bottom = 0.0
	_choice_panel.offset_left   = 0.0
	_choice_panel.offset_right  = 0.0
	_choice_panel.add_theme_stylebox_override("panel", _panel_style(UI.BG, 1.0, true))
	_ui_root.add_child(_choice_panel)

	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	_choice_panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)

	# Barres de moral
	var hb_moral := HBoxContainer.new()
	hb_moral.add_theme_constant_override("separation", 6)
	vb.add_child(hb_moral)

	var p_col := VBoxContainer.new()
	p_col.add_theme_constant_override("separation", 2)
	p_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb_moral.add_child(p_col)
	var p_lbl := UI.lbl("JOUEUR", 10, UI.TEXT_DIM)
	p_col.add_child(p_lbl)
	_p_bar = _make_bar(Color(0.13, 0.77, 0.37))
	p_col.add_child(_p_bar)

	var surrender_btn := UI.make_btn_dark(32)
	surrender_btn.text = "↩"
	surrender_btn.tooltip_text = "Reddition"
	surrender_btn.custom_minimum_size = Vector2(36.0, 32.0)
	surrender_btn.pressed.connect(func(): game_manager.surrender())
	hb_moral.add_child(surrender_btn)

	var o_col := VBoxContainer.new()
	o_col.add_theme_constant_override("separation", 2)
	o_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb_moral.add_child(o_col)
	var o_lbl := UI.lbl("ADVERSE", 10, UI.TEXT_DIM)
	o_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	o_col.add_child(o_lbl)
	_o_bar = _make_bar(Color(0.96, 0.62, 0.04))
	o_col.add_child(_o_bar)

	vb.add_child(UI.sep())

	# Texte contextuel (1 ligne)
	_flavor_lbl = UI.lbl("", 12, UI.TEXT_DIM)
	_flavor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_flavor_lbl)

	# 3 boutons de choix — bind() capture la valeur de i à chaque itération
	for i: int in range(3):
		var btn := UI.make_btn(56.0)
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_choice_pressed.bind(i))
		vb.add_child(btn)
		_choice_btns.append(btn)

# ── Panneau révélation ────────────────────────────────────────────
func _build_reveal_panel() -> void:
	_reveal_panel = PanelContainer.new()
	_reveal_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_reveal_panel.offset_top    = -PANEL_H
	_reveal_panel.offset_bottom = 0.0
	_reveal_panel.offset_left   = 0.0
	_reveal_panel.offset_right  = 0.0
	_reveal_panel.visible    = false
	_reveal_panel.add_theme_stylebox_override("panel", _panel_style(UI.BG, 1.0, true))
	_ui_root.add_child(_reveal_panel)

	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	_reveal_panel.add_child(margin)

	_reveal_lbl = UI.lbl_title_wrap("Révélation en cours...", 14, UI.TEXT)
	_reveal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	margin.add_child(_reveal_lbl)

# ── Panneau résultat de combat ────────────────────────────────────
func _build_combat_panel() -> void:
	_combat_panel = PanelContainer.new()
	_combat_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_combat_panel.offset_top    = -PANEL_H
	_combat_panel.offset_bottom = 0.0
	_combat_panel.offset_left   = 0.0
	_combat_panel.offset_right  = 0.0
	_combat_panel.visible    = false
	_combat_panel.add_theme_stylebox_override("panel", _panel_style(UI.BG, 1.0, true))
	_ui_root.add_child(_combat_panel)

	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	_combat_panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)

	_log_lbl = UI.lbl_wrap("", 13, UI.TEXT)
	vb.add_child(_log_lbl)

	_quality_lbl = UI.lbl("", 13, UI.TEXT)
	vb.add_child(_quality_lbl)

	_next_btn = UI.make_cta(52.0)
	_next_btn.text = "Tour suivant →"
	_next_btn.pressed.connect(func(): game_manager.next_turn())
	vb.add_child(_next_btn)

# ── Bouton retour Hub ─────────────────────────────────────────────
func _build_back_btn() -> void:
	_back_btn = UI.make_btn_dark(36.0)
	_back_btn.text = "← Hub"
	_back_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_back_btn.offset_right  = 90.0
	_back_btn.offset_top    = 58.0
	_back_btn.offset_bottom = 94.0
	_back_btn.pressed.connect(func(): EventBus.scene_requested.emit("hub"))
	_ui_root.add_child(_back_btn)

func set_map_label(map_id: String) -> void:
	_map_lbl.text = GameConstants.MAP_LABELS.get(map_id, "")

# ── Positionnement garanti post-layout ───────────────────────────
# Appelé en différé : viewport a sa taille définitive, on place les panels
# en coordonnées absolues pour éviter tout problème d'anchor CanvasLayer.
func _reposition_panels() -> void:
	var vp := get_viewport().get_visible_rect().size
	var y0  := vp.y - PANEL_H
	for panel: Control in [_choice_panel, _reveal_panel, _combat_panel]:
		panel.anchor_left   = 0.0
		panel.anchor_top    = 0.0
		panel.anchor_right  = 0.0
		panel.anchor_bottom = 0.0
		panel.offset_left   = 0.0
		panel.offset_top    = 0.0
		panel.offset_right  = 0.0
		panel.offset_bottom = 0.0
		panel.position      = Vector2(0.0, y0)
		panel.size          = Vector2(vp.x, PANEL_H)

# ── Helpers ───────────────────────────────────────────────────────
func _make_bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value     = GameConstants.MORAL_START
	bar.custom_minimum_size = Vector2(0.0, 8.0)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(UI.BG.r + 0.08, UI.BG.g + 0.06, UI.BG.b + 0.06)
	bar.add_theme_stylebox_override("background", bg)
	bar.show_percentage = false
	return bar

func _panel_style(col: Color, alpha: float = 1.0, top_border: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(col.r, col.g, col.b, alpha)
	if top_border:
		s.border_width_top = 2
		s.border_color = Color(UI.CARD.r, UI.CARD.g, UI.CARD.b, 0.4)
	return s
