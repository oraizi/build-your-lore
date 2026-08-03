extends Node

signal phase_changed(phase: String)
signal turn_ended(result: Dictionary[String, Variant])
signal game_over(winner: String)
signal opponent_choice_needed()

enum Phase { DECISION, REVEAL, COMBAT }

var current_phase: Phase = Phase.DECISION
var turn: int = 1
var timer: float = 20.0
var timer_active: bool = false

var player_faction: String = "lizards"
var opponent_faction: String = "egypt"
var player_moral: float = 75.0
var opponent_moral: float = 80.0

var player_units: Array[Dictionary] = []
var opponent_units: Array[Dictionary] = []

var player_choices: Array[Dictionary] = []
var opponent_choices: Array[Dictionary] = []
var player_selected_idx: int = -1
var opponent_selected_idx: int = -1

var last_result: Dictionary[String, Variant] = {}
var is_game_over: bool = false
var winner: String = ""

func _ready() -> void:
	_init_units()
	_generate_choices()
	timer_active = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		Engine.max_fps = 1
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		Engine.max_fps = 60

func _process(delta: float) -> void:
	if current_phase == Phase.DECISION and timer_active:
		timer -= delta
		if timer <= 0.0:
			timer = 0.0
			timer_active = false
			_auto_select()

# ── Unit initialisation ────────────────────────────────────────────
func _init_units() -> void:
	player_units   = _create_army(player_faction, true)
	opponent_units = _create_army(opponent_faction, false)

func _create_army(faction: String, is_player: bool) -> Array[Dictionary]:
	var units: Array[Dictionary] = []
	var id_prefix: String = "P" if is_player else "O"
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
		var row_val: int = int(entry.get("row", 0))
		var flipped_row: int = row_val if is_player else (GameConstants.GRID_ROWS - 1 - row_val)
		units.append({
			"id":      "%s%d" % [id_prefix, idx],
			"type":    int(entry.get("type", GameConstants.UnitType.PAWN)),
			"faction": faction,
			"col":     int(entry.get("col", 0)),
			"row":     flipped_row,
			"alive":   true,
		})
		idx += 1

	return units

# ── Choices ────────────────────────────────────────────────────────
func _generate_choices() -> void:
	var dom: String = PersonalitySystem.get_dominant()
	player_choices   = DecisionGenerator.generate(player_units,   dom,          player_moral)
	opponent_choices = DecisionGenerator.generate(opponent_units, _opp_trait(), opponent_moral)

func _opp_trait() -> String:
	if opponent_faction == "egypt":
		return "arrogant"
	return "humble"

func _auto_select() -> void:
	var dom: String = PersonalitySystem.get_dominant()
	player_selected_idx = _best_idx(player_choices, dom)
	select_opponent_choice(_best_idx(opponent_choices, _opp_trait()))

func _best_idx(choices: Array, dom: String) -> int:
	var best: int = 0
	var best_w: float = -1.0
	for i: int in range(choices.size()):
		var w: float = float(choices[i].get("weights", {}).get(dom, 0))
		if w > best_w:
			best_w = w
			best = i
	return best

# ── Player action ──────────────────────────────────────────────────
func select_choice(idx: int) -> void:
	if current_phase != Phase.DECISION: return
	if player_selected_idx >= 0: return
	player_selected_idx = idx
	opponent_choice_needed.emit()

func select_opponent_choice(idx: int) -> void:
	if current_phase != Phase.DECISION: return
	opponent_selected_idx = idx
	_set_phase(Phase.REVEAL)
	get_tree().create_timer(1.2).timeout.connect(resolve_combat, CONNECT_ONE_SHOT)

# ── Resolution ────────────────────────────────────────────────────
func resolve_combat() -> void:
	if current_phase != Phase.REVEAL: return
	if player_selected_idx < 0 or opponent_selected_idx < 0: return

	var p_choice: Dictionary = player_choices[player_selected_idx]
	var o_choice: Dictionary = opponent_choices[opponent_selected_idx]

	player_units   = CombatEngine.apply_choice(player_units,   p_choice, true)
	opponent_units = CombatEngine.apply_choice(opponent_units, o_choice, false)

	var result: Dictionary = CombatEngine.resolve(
		player_units, opponent_units,
		player_moral, opponent_moral,
		p_choice, o_choice
	)

	for uid: String in result.get("p_casualties", []):
		for u: Dictionary in player_units:
			if str(u.get("id", "")) == uid: u["alive"] = false
	for uid: String in result.get("o_casualties", []):
		for u: Dictionary in opponent_units:
			if str(u.get("id", "")) == uid: u["alive"] = false

	player_moral   = clampf(player_moral   + float(result.get("p_delta", 0)), 0.0, 100.0)
	opponent_moral = clampf(opponent_moral + float(result.get("o_delta", 0)), 0.0, 100.0)

	last_result = result

	var p_leader_dead: bool = false
	for u: Dictionary in player_units:
		if int(u.get("type", -1)) == GameConstants.UnitType.LEADER and not bool(u.get("alive", true)):
			p_leader_dead = true
	var o_leader_dead: bool = false
	for u: Dictionary in opponent_units:
		if int(u.get("type", -1)) == GameConstants.UnitType.LEADER and not bool(u.get("alive", true)):
			o_leader_dead = true

	if p_leader_dead or o_leader_dead:
		is_game_over = true
		winner = "opponent" if p_leader_dead else "player"
		game_over.emit(winner)

	_set_phase(Phase.COMBAT)
	turn_ended.emit(result)

func next_turn() -> void:
	if is_game_over: return
	turn += 1
	timer = 20.0
	timer_active = true
	player_selected_idx   = -1
	opponent_selected_idx = -1
	_generate_choices()
	_set_phase(Phase.DECISION)

func restart() -> void:
	turn = 1
	player_moral = 75.0
	opponent_moral = 80.0
	is_game_over = false
	winner = ""
	last_result = {}
	timer = 20.0
	timer_active = true
	player_selected_idx   = -1
	opponent_selected_idx = -1
	_init_units()
	_generate_choices()
	_set_phase(Phase.DECISION)

func _set_phase(p: Phase) -> void:
	current_phase = p
	var names: Array = ["decision", "reveal", "combat"]
	phase_changed.emit(names[p])
