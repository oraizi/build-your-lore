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
	player_won       = GameData.last_battle_winner == "player"
	opponent_faction = GameData.last_battle_opp_faction
	winner_faction   = GameData.faction_id if player_won else opponent_faction
	opponent_morale  = GameData.last_battle_opp_morale
	_build_ui()
	_start()

func _start() -> void:
	if player_won:
		_loser_action_id = PostBattleEngine.ai_loser_choice(opponent_faction, opponent_morale)
		_show_winner_responds()
	else:
		_show_loser_acts()

# ── Étape 1 (joueur perd) ─────────────────────────────────────────
func _show_loser_acts() -> void:
	_step = Step.LOSER_ACTS
	_title_lbl.text = "La bataille est perdue."
	_text_lbl.text  = "Que faites-vous ?"
	_clear_buttons()
	for action: Dictionary in PostBattleEngine.get_loser_actions():
		var btn := _make_btn(str(action.get("label", "")), str(action.get("desc", "")))
		var aid := str(action.get("id", ""))
		btn.pressed.connect(func(): _on_loser_acted(aid))
		_btns_vb.add_child(btn)

func _on_loser_acted(action_id: String) -> void:
	_loser_action_id = action_id
	EventBus.post_battle_loser_acted.emit(action_id)
	_show_winner_ia_response()

func _show_winner_ia_response() -> void:
	var responses: Array = PostBattleEngine.get_winner_responses(_loser_action_id)
	if responses.is_empty():
		_finalize("", "")
		return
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

# ── Étape 2 (joueur gagne) ────────────────────────────────────────
func _show_winner_responds() -> void:
	_step = Step.WINNER_RESPONDS
	var loser_phrase: String = PostBattleEngine._get_loser_phrase(_loser_action_id)
	_title_lbl.text = "L'adversaire :"
	_text_lbl.text  = "\"" + loser_phrase + "\"\n\nComment répondez-vous ?"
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

	var won_lbl := "— Victoire —" if player_won else "— Défaite —"
	_title_lbl.text = won_lbl
	_text_lbl.text  = outcome.get("winner_phrase", "")
	_result_panel.visible = true

	var elo: float = float(outcome.get("elo_delta", 0.0))
	var sign: String = "+" if elo >= 0.0 else ""
	_elo_lbl.text = "ELO %s %s%.0f" % [GameData.faction_id.to_upper(), sign, elo]
	_elo_lbl.add_theme_color_override("font_color", UI.GOLD if elo >= 0.0 else UI.RED)

	var co: Dictionary = outcome.get("carry_over", {})
	if co.has("desc"):
		_carry_lbl.text    = str(co.get("desc", ""))
		_carry_lbl.visible = true
	else:
		_carry_lbl.visible = false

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
	vb.add_theme_constant_override("separation", 16)
	margin.add_child(vb)

	vb.add_child(UI.sp(52))

	# Titre (victoire / défaite)
	_title_lbl = UI.lbl("", 20, UI.GOLD)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_title_lbl)

	vb.add_child(UI.sep())

	# Texte narratif
	_text_lbl = UI.lbl_wrap("", 15, UI.TEXT)
	vb.add_child(_text_lbl)

	# Boutons de choix
	_btns_vb = VBoxContainer.new()
	_btns_vb.add_theme_constant_override("separation", 10)
	vb.add_child(_btns_vb)

	# Panneau résultat (caché au départ)
	_result_panel = VBoxContainer.new()
	_result_panel.visible = false
	_result_panel.add_theme_constant_override("separation", 12)
	vb.add_child(_result_panel)

	var res_card := UI.card(14)
	var res_inner := VBoxContainer.new()
	res_inner.add_theme_constant_override("separation", 8)
	res_card.add_child(res_inner)
	_result_panel.add_child(res_card)

	_result_lbl = UI.lbl_wrap("", 14, UI.TEXT)
	res_inner.add_child(_result_lbl)

	_elo_lbl = UI.lbl("", 18, UI.GOLD)
	res_inner.add_child(_elo_lbl)

	_carry_lbl = UI.lbl_wrap("", 14, Color(1.0, 0.7, 0.3))
	_carry_lbl.visible = false
	res_inner.add_child(_carry_lbl)

	_continue_btn = UI.make_cta(56)
	_continue_btn.text = "Continuer →"
	_continue_btn.pressed.connect(func():
		GameData.pending_carry_over = carry_over_out
		GameData.save()
		EventBus.scene_requested.emit("hub"))
	_result_panel.add_child(_continue_btn)

	vb.add_child(UI.sp(24))

func _clear_buttons() -> void:
	for c: Node in _btns_vb.get_children():
		c.queue_free()

func _make_btn(label: String, desc: String) -> Button:
	var btn := UI.make_btn(56)
	btn.text = label + ("\n" + desc if desc != "" else "")
	return btn
