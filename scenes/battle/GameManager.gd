class_name GameManager
extends Node

enum Phase { DECISION, REVEAL, COMBAT }

signal phase_changed(phase: String)
signal turn_ended(result: Dictionary)
signal game_over(winner: String)
signal choices_ready(player_choices: Array, allow_intervention: bool)
signal situation_updated(situation: Dictionary)

var current_phase:  Phase  = Phase.DECISION
var turn:           int    = 1
var timer:          float  = 20.0
var timer_active:   bool   = false

var map_id:         String = ""

var player_moral:   float  = GameConstants.MORAL_START
var opponent_moral: float  = GameConstants.MORAL_START

var player_units:   Array  = []
var opponent_units: Array  = []

var player_choices:   Array  = []
var opponent_choices: Array  = []
var player_sel:       int    = -1
var opponent_sel:     int    = -1

var last_result:      Dictionary = {}
var last_opp_action:  Dictionary = {}
var situation:        Dictionary = {}
var p_casualties_total: int      = 0
var we_lost_units_this_turn: bool = false

var is_over:  bool   = false
var winner:   String = ""

# Carry-over depuis post-bataille précédente
var carry_over: Dictionary = {}

func _ready() -> void:
	# Charger et consommer le carry-over
	carry_over = GameData.pending_carry_over.duplicate()
	GameData.pending_carry_over = {}
	map_id = GameConstants.random_map()
	_apply_carry_over()
	_init_units()
	_refresh_situation()
	timer_active = true
	call_deferred("_post_init")

func _process(delta: float) -> void:
	if current_phase == Phase.DECISION and timer_active:
		timer -= delta
		if timer <= 0.0:
			timer = 0.0
			timer_active = false
			_auto_select()

# ── Post-init (deferred, après que tous les siblings soient prêts) ──
func _post_init() -> void:
	var board: Node = get_parent().get_node("GameBoard")
	var ui:    Node = get_parent().get_node("BattleUI")
	board.init_board(map_id, player_units, opponent_units)
	ui.set_map_label(map_id)
	EventBus.battle_started.emit(map_id)
	_generate_choices()

# ── Initialisation ─────────────────────────────────────────────────
func _init_units() -> void:
	player_units   = _create_army(GameData.faction_id, true)
	opponent_units = _create_army(_opponent_faction(), false)

	# Appliquer le malus de carry-over (unité indisponible)
	if carry_over.has("unit_penalty_next"):
		var count: int = int(carry_over["unit_penalty_next"])
		var alive_non_leaders: Array = []
		for u: Dictionary in player_units:
			if bool(u.get("alive", false)) and int(u.get("type", 0)) != GameConstants.UnitType.LEADER:
				alive_non_leaders.append(u)
		alive_non_leaders.shuffle()
		for i: int in range(mini(count, alive_non_leaders.size())):
			alive_non_leaders[i]["alive"] = false

func _create_army(faction: String, is_player: bool) -> Array:
	var units: Array = []
	var prefix: String = "P" if is_player else "O"
	var idx: int = 0

	var layout: Array = [
		{"type": GameConstants.UnitType.LEADER, "col": 4, "row": 13},
		{"type": GameConstants.UnitType.TANK,   "col": 1, "row": 12},
		{"type": GameConstants.UnitType.TANK,   "col": 5, "row": 12},
		{"type": GameConstants.UnitType.TANK,   "col": 8, "row": 12},
		{"type": GameConstants.UnitType.HEALER, "col": 3, "row": 12},
		{"type": GameConstants.UnitType.HEALER, "col": 7, "row": 12},
		{"type": GameConstants.UnitType.ARCHER, "col": 0, "row": 11},
		{"type": GameConstants.UnitType.ARCHER, "col": 3, "row": 11},
		{"type": GameConstants.UnitType.ARCHER, "col": 6, "row": 11},
		{"type": GameConstants.UnitType.ARCHER, "col": 9, "row": 11},
		{"type": GameConstants.UnitType.PAWN,   "col": 1, "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 3, "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 5, "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 7, "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 9, "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 0, "row": 9},
		{"type": GameConstants.UnitType.PAWN,   "col": 2, "row": 9},
		{"type": GameConstants.UnitType.PAWN,   "col": 4, "row": 9},
		{"type": GameConstants.UnitType.PAWN,   "col": 6, "row": 9},
		{"type": GameConstants.UnitType.PAWN,   "col": 8, "row": 9},
	]

	for entry: Dictionary in layout:
		var row_val: int    = int(entry.get("row", 0))
		var final_row: int  = row_val if is_player else (GameConstants.GRID_ROWS - 1 - row_val)
		units.append({
			"id":      "%s%d" % [prefix, idx],
			"type":    int(entry.get("type", GameConstants.UnitType.PAWN)),
			"faction": faction,
			"col":     int(entry.get("col", 0)),
			"row":     final_row,
			"alive":   true,
		})
		idx += 1
	return units

# ── Situation & choix ──────────────────────────────────────────────
func _refresh_situation() -> void:
	situation = MoralSystem.read_situation(
		map_id, player_units, opponent_units,
		player_moral, opponent_moral,
		last_opp_action, turn, p_casualties_total)
	situation["we_lost_units_this_turn"] = we_lost_units_this_turn
	situation_updated.emit(situation)

func _generate_choices() -> void:
	var faction_data := ChoiceGenerator._get_faction_data(GameData.faction_id)
	var dom:          String = PersonalitySystem.get_dominant()
	var allow_interv: bool   = PersonalitySystem.can_intervene(player_moral, p_casualties_total, turn)

	player_choices   = ChoiceGenerator.generate(
		map_id, player_units, dom, player_moral, situation, faction_data, allow_interv)
	opponent_choices = ChoiceGenerator.generate_opponent(
		map_id, opponent_units, _opponent_faction(), opponent_moral, situation)

	choices_ready.emit(player_choices, allow_interv)

# ── Actions joueur ─────────────────────────────────────────────────
func select_choice(idx: int) -> void:
	if current_phase != Phase.DECISION or player_sel >= 0:
		return
	player_sel = idx
	# IA répond immédiatement
	_resolve_opponent()

func _auto_select() -> void:
	var dom: String = PersonalitySystem.get_dominant()
	var best := 0
	var best_w := -1.0
	for i: int in range(player_choices.size()):
		var w: float = float(player_choices[i].get("weights", {}).get(dom, 0))
		if w > best_w:
			best_w = w
			best   = i
	select_choice(best)

func _resolve_opponent() -> void:
	var dom: String = ChoiceGenerator._faction_dominant(_opponent_faction())
	var best := 0
	var best_w := -1.0
	for i: int in range(opponent_choices.size()):
		var w: float = float(opponent_choices[i].get("weights", {}).get(dom, 0))
		if w > best_w:
			best_w = w
			best   = i
	opponent_sel = best
	_set_phase(Phase.REVEAL)
	get_tree().create_timer(1.0).timeout.connect(_execute_combat, CONNECT_ONE_SHOT)

# ── Résolution ────────────────────────────────────────────────────
func _execute_combat() -> void:
	if current_phase != Phase.REVEAL:
		return

	var p_choice: Dictionary = player_choices[player_sel]
	var o_choice: Dictionary = opponent_choices[opponent_sel]

	# Appliquer les mouvements
	player_units   = CombatResolver.apply_choice(player_units,   p_choice, true)
	opponent_units = CombatResolver.apply_choice(opponent_units, o_choice, false)

	# Résoudre le combat
	var result: Dictionary = CombatResolver.resolve(
		player_units, opponent_units,
		player_moral, opponent_moral,
		p_choice, o_choice,
		map_id, situation)

	# Appliquer les pertes
	we_lost_units_this_turn = result.get("p_casualties", []).size() > 0
	player_units   = CombatResolver.apply_casualties(player_units,   result.get("p_casualties", []))
	opponent_units = CombatResolver.apply_casualties(opponent_units, result.get("o_casualties", []))
	p_casualties_total += result.get("p_casualties", []).size()

	# Mettre à jour le moral
	var old_p := player_moral
	var old_o := opponent_moral
	player_moral   = clampf(player_moral   + float(result.get("p_delta", 0)), GameConstants.MORAL_MIN, GameConstants.MORAL_MAX)
	opponent_moral = clampf(opponent_moral + float(result.get("o_delta", 0)), GameConstants.MORAL_MIN, GameConstants.MORAL_MAX)

	EventBus.moral_changed.emit(true,  player_moral,   player_moral - old_p)
	EventBus.moral_changed.emit(false, opponent_moral, opponent_moral - old_o)
	EventBus.casualties_occurred.emit(true,  result.get("p_casualties", []))
	EventBus.casualties_occurred.emit(false, result.get("o_casualties", []))

	last_result = result
	last_opp_action = {
		"type": str(o_choice.get("type", "tactical")),
		"dir":  _detect_direction(o_choice),
	}

	# Vérifier fin de partie
	var p_dead: bool = CombatResolver.is_leader_dead(player_units)
	var o_dead: bool = CombatResolver.is_leader_dead(opponent_units)
	if p_dead or o_dead:
		is_over = true
		winner  = "opponent" if p_dead else "player"
		_set_phase(Phase.COMBAT)
		turn_ended.emit(result)
		await get_tree().create_timer(1.5).timeout
		ReputationSystem.apply_battle_result(GameData.faction_id, winner == "player")
		# Sauvegarder l'état pour PostBattle.gd
		GameData.last_battle_winner      = winner
		GameData.last_battle_opp_faction = _opponent_faction()
		GameData.last_battle_opp_morale  = opponent_moral
		game_over.emit(winner)
		EventBus.game_over.emit(winner)
		return

	_set_phase(Phase.COMBAT)
	turn_ended.emit(result)

func next_turn() -> void:
	if is_over:
		return
	turn += 1
	timer = 20.0
	timer_active = true
	player_sel   = -1
	opponent_sel = -1
	we_lost_units_this_turn = false
	_refresh_situation()
	_generate_choices()
	_set_phase(Phase.DECISION)

func apply_carry_over_for_next_game(co: Dictionary) -> void:
	carry_over = co

# ── Utilitaires ────────────────────────────────────────────────────
func _set_phase(p: Phase) -> void:
	current_phase = p
	var names := ["decision", "reveal", "combat"]
	phase_changed.emit(names[p])
	EventBus.phase_changed.emit(names[p])

func _opponent_faction() -> String:
	var all := ["lizards", "egypt", "angels", "robots"]
	all.shuffle()
	for f: String in all:
		if f != GameData.faction_id:
			return f
	return "egypt"

func _detect_direction(choice: Dictionary) -> String:
	var groups: Array = choice.get("groups", [])
	for g: Dictionary in groups:
		var dx: int = int(g.get("dx", 0))
		if dx < 0: return "left"
		if dx > 0: return "right"
	return "center"

func _apply_carry_over() -> void:
	if carry_over.has("morale_bonus_next"):
		player_moral = clampf(player_moral + float(carry_over["morale_bonus_next"]), GameConstants.MORAL_MIN, GameConstants.MORAL_MAX)
	if carry_over.has("morale_penalty_next"):
		player_moral = clampf(player_moral + float(carry_over["morale_penalty_next"]), GameConstants.MORAL_MIN, GameConstants.MORAL_MAX)
