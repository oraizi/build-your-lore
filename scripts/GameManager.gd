extends Node

signal phase_changed(phase: String)
signal turn_ended(result: Dictionary)
signal game_over(winner: String)
signal opponent_choice_needed

enum Phase { DECISION, REVEAL, COMBAT }

var current_phase: Phase = Phase.DECISION
var turn: int = 1
var timer: float = 20.0
var timer_active: bool = false

var player_faction: String = "lizards"
var opponent_faction: String = "egypt"
var player_moral: float = 75.0
var opponent_moral: float = 80.0

var player_units: Array = []
var opponent_units: Array = []

var player_choices: Array = []
var player_selected: String = ""
var opponent_selected: String = ""

var last_result: Dictionary = {}
var is_game_over: bool = false
var winner: String = ""

func _ready() -> void:
	_init_units()
	_generate_choices()
	timer_active = true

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

func _create_army(faction: String, is_player: bool) -> Array:
	var units: Array = []
	var id_prefix: String = "P" if is_player else "O"
	var idx: int = 0

	var layout: Array = [
		# Back row — Leader flanked by Tanks + Healers
		{"type": GameConstants.UnitType.LEADER, "col": 8,  "row": 13},
		{"type": GameConstants.UnitType.TANK,   "col": 4,  "row": 12},
		{"type": GameConstants.UnitType.TANK,   "col": 8,  "row": 12},
		{"type": GameConstants.UnitType.TANK,   "col": 12, "row": 12},
		{"type": GameConstants.UnitType.HEALER, "col": 6,  "row": 12},
		{"type": GameConstants.UnitType.HEALER, "col": 10, "row": 12},
		# Mid row — Archers
		{"type": GameConstants.UnitType.ARCHER, "col": 2,  "row": 11},
		{"type": GameConstants.UnitType.ARCHER, "col": 6,  "row": 11},
		{"type": GameConstants.UnitType.ARCHER, "col": 10, "row": 11},
		{"type": GameConstants.UnitType.ARCHER, "col": 14, "row": 11},
		# Front rows — Pawns
		{"type": GameConstants.UnitType.PAWN,   "col": 1,  "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 3,  "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 5,  "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 7,  "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 9,  "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 11, "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 13, "row": 10},
		{"type": GameConstants.UnitType.PAWN,   "col": 4,  "row": 9},
		{"type": GameConstants.UnitType.PAWN,   "col": 8,  "row": 9},
		{"type": GameConstants.UnitType.PAWN,   "col": 12, "row": 9},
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
	player_choices = [
		{"id": "A", "type": "offensive", "label": "Avancer au contact"},
		{"id": "B", "type": "tactical",  "label": "Tenir la position"},
		{"id": "C", "type": "defensive", "label": "Consolider les rangs"},
	]

func _auto_select() -> void:
	player_selected = _weighted_choice(PersonalitySystem.get_auto_weights())
	# L'adversaire (Egypt) a ses propres biais fixes
	select_opponent_choice(_weighted_choice({"offensive": 40, "tactical": 35, "defensive": 25}))

func _weighted_choice(weights: Dictionary) -> String:
	var total: int = 0
	for v: Variant in weights.values():
		total += int(v)
	var r: int = randi() % maxi(total, 1)
	var cumulative: int = 0
	for key: String in weights:
		cumulative += int(weights[key])
		if r < cumulative:
			return key
	return "tactical"

# ── Player action ──────────────────────────────────────────────────
func select_choice(choice_type: String) -> void:
	if current_phase != Phase.DECISION: return
	if player_selected != "": return
	player_selected = choice_type
	opponent_choice_needed.emit()

func select_opponent_choice(choice: String) -> void:
	if current_phase != Phase.DECISION: return
	opponent_selected = choice
	_set_phase(Phase.REVEAL)
	get_tree().create_timer(1.2).timeout.connect(resolve_combat, CONNECT_ONE_SHOT)

# ── Resolution ────────────────────────────────────────────────────
func resolve_combat() -> void:
	if current_phase != Phase.REVEAL: return

	player_units   = CombatEngine.apply_choice(player_units,   player_selected,   true)
	opponent_units = CombatEngine.apply_choice(opponent_units, opponent_selected, false)

	var result: Dictionary = CombatEngine.resolve(
		player_units, opponent_units,
		player_moral, opponent_moral,
		player_selected, opponent_selected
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
	player_selected = ""
	opponent_selected = ""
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
	_init_units()
	_generate_choices()
	_set_phase(Phase.DECISION)

func _set_phase(p: Phase) -> void:
	current_phase = p
	var names: Array = ["decision", "reveal", "combat"]
	phase_changed.emit(names[p])
