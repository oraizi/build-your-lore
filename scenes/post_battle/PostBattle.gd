extends Control

var player_won:       bool   = true
var winner_faction:   String = ""
var opponent_faction: String = ""
var opponent_morale:  float  = 0.0
var carry_over_out:   Dictionary = {}

enum Step { LOSER_ACTS, WINNER_RESPONDS, RESULT }
var _step: Step = Step.LOSER_ACTS

var _loser_action_id: String = ""

var _title_lbl:   Label
var _text_lbl:    Label
var _btns_vb:     VBoxContainer
var _result_panel: Control
var _result_lbl:  Label
var _elo_lbl:     Label
var _carry_lbl:   Label
var _continue_btn: Button

func _ready() -> void:
	# Lire le contexte depuis GameData (rempli par GameManager)
	player_won       = GameData.last_battle_winner == "player"
	opponent_faction = GameData.last_battle_opp_faction
	winner_faction   = GameData.faction_id if player_won else opponent_faction
	opponent_morale  = GameData.last_battle_opp_morale
	_build_ui()
	_start()

func _start() -> void:
	if player_won:
		# L'IA (perdant) choisit d'abord
		_loser_action_id = PostBattleEngine.ai_loser_choice(opponent_faction, opponent_morale)
		_show_winner_responds()
	else:
		# Le joueur (perdant) choisit d'abord
		_show_loser_acts()

# ── Étape 1 (joueur perd) : le joueur choisit ─────────────────────
func _show_loser_acts() -> void:
	_step = Step.LOSER_ACTS
	_title_lbl.text = "La bataille est perdue. Que faites-vous ?"
	_text_lbl.text  = ""
	_clear_buttons()
	for action: Dictionary in PostBattleEngine.get_loser_actions():
		var btn := _make_btn(str(action.get("label", "")), str(action.get("desc", "")))
		var aid := str(action.get("id", ""))
		btn.pressed.connect(func(): _on_loser_acted(aid))
		_btns_vb.add_child(btn)

func _on_loser_acted(action_id: String) -> void:
	_loser_action_id = action_id
	# Ici en PVP on enverrait au gagnant — pour l'IA on passe directement
	EventBus.post_battle_loser_acted.emit(action_id)
	_show_winner_ia_response()

func _show_winner_ia_response() -> void:
	# En mode IA : gagnant = IA → choisit automatiquement
	var responses: Array = PostBattleEngine.get_winner_responses(_loser_action_id)
	if responses.is_empty():
		_finalize("", "")
		return
	# L'IA adversaire répond selon sa personnalité
	var dom := ChoiceGenerator._faction_dominant(winner_faction)
	var best_resp: Dictionary = responses[0]
	var best_score: float = -1.0
	for r: Dictionary in responses:
		var pd: Dictionary = r.get("personality_delta", {})
		var score: float = float(pd.get(dom, 0))
		if score > best_score:
			best_score = score
			best_resp  = r
	_finalize(_loser_action_id, str(best_resp.get("id", "")))

# ── Étape 2 (joueur gagne) : l'IA a agi, le joueur répond ─────────
func _show_winner_responds() -> void:
	_step = Step.WINNER_RESPONDS
	var loser_phrase: String = PostBattleEngine._get_loser_phrase(_loser_action_id)
	_title_lbl.text = "L'adversaire dit : \"" + loser_phrase + "\""
	_text_lbl.text  = "Comment répondez-vous ?"
	_clear_buttons()
	for response: Dictionary in PostBattleEngine.get_winner_responses(_loser_action_id):
		var btn := _make_btn(str(response.get("label", "")), str(response.get("desc", "")))
		var rid := str(response.get("id", ""))
		btn.pressed.connect(func(): _on_winner_responded(rid))
		_btns_vb.add_child(btn)

func _on_winner_responded(response_id: String) -> void:
	EventBus.post_battle_winner_responded.emit(response_id)
	_finalize(_loser_action_id, response_id)

# ── Finalisation ──────────────────────────────────────────────────
func _finalize(loser_action_id: String, winner_response_id: String) -> void:
	var outcome: Dictionary = PostBattleEngine.resolve(
		loser_action_id if loser_action_id != "" else _loser_action_id,
		winner_response_id,
		winner_faction if player_won else opponent_faction,
		player_won)

	carry_over_out = outcome.get("carry_over", {})
	EventBus.post_battle_complete.emit(outcome)

	_show_result(outcome)

func _show_result(outcome: Dictionary) -> void:
	_step = Step.RESULT
	_clear_buttons()
	_title_lbl.text  = "Résultat"
	_text_lbl.text   = outcome.get("winner_phrase", "")
	_result_panel.visible = true

	var elo: float = float(outcome.get("elo_delta", 0.0))
	var elo_sign: String = "+" if elo >= 0.0 else ""
	_elo_lbl.text = "ELO %s : %s%.0f" % [GameData.faction_id.to_upper(), elo_sign, elo]

	var co: Dictionary = outcome.get("carry_over", {})
	if co.has("desc"):
		_carry_lbl.text = str(co.get("desc", ""))
		_carry_lbl.visible = true
	else:
		_carry_lbl.visible = false

# ── Construction UI ───────────────────────────────────────────────
func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.04, 0.07)
	add_child(bg)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 14)
	vb.offset_left   = 24.0
	vb.offset_right  = -24.0
	vb.offset_top    = 50.0
	vb.offset_bottom = -24.0
	add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_size_override("font_size", 17)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	vb.add_child(_title_lbl)

	_text_lbl = Label.new()
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lbl.add_theme_font_size_override("font_size", 14)
	_text_lbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	vb.add_child(_text_lbl)

	_btns_vb = VBoxContainer.new()
	_btns_vb.add_theme_constant_override("separation", 10)
	vb.add_child(_btns_vb)

	_result_panel = VBoxContainer.new()
	_result_panel.visible = false
	_result_panel.add_theme_constant_override("separation", 8)
	vb.add_child(_result_panel)

	_result_lbl = Label.new()
	_result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_lbl.add_theme_font_size_override("font_size", 14)
	_result_panel.add_child(_result_lbl)

	_elo_lbl = Label.new()
	_elo_lbl.add_theme_font_size_override("font_size", 14)
	_elo_lbl.add_theme_color_override("font_color", Color(0.4, 0.9, 0.6))
	_result_panel.add_child(_elo_lbl)

	_carry_lbl = Label.new()
	_carry_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_carry_lbl.add_theme_font_size_override("font_size", 14)
	_carry_lbl.add_theme_color_override("font_color", Color(1.0, 0.7, 0.3))
	_carry_lbl.visible = false
	_result_panel.add_child(_carry_lbl)

	_continue_btn = Button.new()
	_continue_btn.text = "Continuer →"
	_continue_btn.pressed.connect(func():
		# Sauvegarder le carry-over pour la prochaine bataille
		GameData.pending_carry_over = carry_over_out
		GameData.save()
		EventBus.scene_requested.emit("hub"))
	_result_panel.add_child(_continue_btn)

func _clear_buttons() -> void:
	for c: Node in _btns_vb.get_children():
		c.queue_free()

func _make_btn(label: String, desc: String) -> Button:
	var btn := Button.new()
	btn.text = label + ("\n" + desc if desc != "" else "")
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.custom_minimum_size = Vector2(0.0, 56.0)
	return btn
