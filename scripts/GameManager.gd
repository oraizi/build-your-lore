extends Node

signal phase_changed(phase: String)
signal turn_ended(result: Dictionary)
signal game_over(winner: String)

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
	var GD := get_node("/root/GameData")
	var py := func(y: int) -> int: return y if is_player else (GD.GRID_ROWS - 1 - y)
	var units := []
	var id_prefix := "P" if is_player else "O"
	var idx := 0

	var layout := [
		{"type": GD.UnitType.LEADER, "col": 5, "row": 9},
		{"type": GD.UnitType.TANK,   "col": 3, "row": 8},
		{"type": GD.UnitType.TANK,   "col": 7, "row": 8},
		{"type": GD.UnitType.HEALER, "col": 4, "row": 8},
		{"type": GD.UnitType.HEALER, "col": 6, "row": 8},
		{"type": GD.UnitType.ARCHER, "col": 1, "row": 7},
		{"type": GD.UnitType.ARCHER, "col": 9, "row": 7},
		{"type": GD.UnitType.PAWN,   "col": 2, "row": 6},
		{"type": GD.UnitType.PAWN,   "col": 3, "row": 6},
		{"type": GD.UnitType.PAWN,   "col": 4, "row": 6},
		{"type": GD.UnitType.PAWN,   "col": 5, "row": 6},
		{"type": GD.UnitType.PAWN,   "col": 6, "row": 6},
		{"type": GD.UnitType.PAWN,   "col": 7, "row": 6},
		{"type": GD.UnitType.PAWN,   "col": 8, "row": 6},
	]

	for entry in layout:
		units.append({
			"id":      "%s%d" % [id_prefix, idx],
			"type":    entry.type,
			"faction": faction,
			"col":     entry.col,
			"row":     py.call(entry.row),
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
	var idx := randi() % player_choices.size()
	select_choice(player_choices[idx].type)

# ── Player action ──────────────────────────────────────────────────
func select_choice(choice_type: String) -> void:
	if current_phase != Phase.DECISION: return
	player_selected   = choice_type
	opponent_selected = _pick_opponent_choice()
	_set_phase(Phase.REVEAL)

func _pick_opponent_choice() -> String:
	var opts := ["offensive", "tactical", "defensive"]
	return opts[randi() % opts.size()]

# ── Resolution ────────────────────────────────────────────────────
func resolve_combat() -> void:
	if current_phase != Phase.REVEAL: return

	var engine := get_node("/root/CombatEngine")

	player_units   = engine.apply_choice(player_units,   player_selected,   true)
	opponent_units = engine.apply_choice(opponent_units, opponent_selected, false)

	var result := engine.resolve(
		player_units, opponent_units,
		player_moral, opponent_moral,
		player_selected, opponent_selected
	)

	# Apply casualties
	for uid in result.p_casualties:
		for u in player_units:
			if u.id == uid: u.alive = false
	for uid in result.o_casualties:
		for u in opponent_units:
			if u.id == uid: u.alive = false

	# Update moral
	player_moral   = clampf(player_moral   + result.p_delta, 0.0, 100.0)
	opponent_moral = clampf(opponent_moral + result.o_delta, 0.0, 100.0)

	last_result = result

	# Check game over (leader death)
	var p_leader_dead := player_units.any(func(u): return u.type == 0 and not u.alive)
	var o_leader_dead := opponent_units.any(func(u): return u.type == 0 and not u.alive)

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
	var names := ["decision", "reveal", "combat"]
	phase_changed.emit(names[p])
