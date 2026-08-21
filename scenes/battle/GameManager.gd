class_name GameManager
extends Node

enum Phase { DECISION, REVEAL, COMBAT }

signal phase_changed(phase: String)
signal turn_ended(result: Dictionary)
signal game_over(winner: String)
signal choices_ready(player_choices: Array, allow_intervention: bool)
signal situation_updated(situation: Dictionary)
signal forfeit_warning(turns_without_decision: int)  # 1, 2 → avertissement ; 3 → forfait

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

var no_decision_turns: int = 0   # tours consécutifs sans décision du joueur

var opp_action_history:    Array  = []   # max 3 entrées {type, dir} — détection patterns adverses
var player_action_history: Array  = []   # max 3 entrées {type, dir} — IA réactive aux patterns joueur
var player_last_choice_id: String = ""   # exclut la tactique du tour précédent du pool joueur
var opp_last_choice_id:    String = ""   # cooldown IA — l'adversaire ne répète pas la même tactique

# Carry-over depuis post-bataille précédente
var carry_over: Dictionary = {}
var game_board: GameBoard   = null   # référence au GameBoard, initialisée dans _post_init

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
			_on_timer_expired()

# ── Post-init (deferred, après que tous les siblings soient prêts) ──
func _post_init() -> void:
	game_board = get_parent().get_node("GameBoard")
	var ui: Node = get_parent().get_node("BattleUI")
	game_board.init_board(map_id, player_units, opponent_units)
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
		# Grille 18×36 — joueur spawn rows 23-27 (cols 0-17)
		# Front joueur (row 23) vs front adverse (row 12) → écart 11 → contact ~tour 4
		{"type": GameConstants.UnitType.LEADER, "col": 8,  "row": 27},
		{"type": GameConstants.UnitType.TANK,   "col": 3,  "row": 26},
		{"type": GameConstants.UnitType.HEALER, "col": 6,  "row": 26},
		{"type": GameConstants.UnitType.TANK,   "col": 8,  "row": 26},
		{"type": GameConstants.UnitType.HEALER, "col": 11, "row": 26},
		{"type": GameConstants.UnitType.TANK,   "col": 13, "row": 26},
		{"type": GameConstants.UnitType.ARCHER, "col": 1,  "row": 25},
		{"type": GameConstants.UnitType.ARCHER, "col": 6,  "row": 25},
		{"type": GameConstants.UnitType.ARCHER, "col": 11, "row": 25},
		{"type": GameConstants.UnitType.ARCHER, "col": 16, "row": 25},
		{"type": GameConstants.UnitType.PAWN,   "col": 2,  "row": 24},
		{"type": GameConstants.UnitType.PAWN,   "col": 5,  "row": 24},
		{"type": GameConstants.UnitType.PAWN,   "col": 8,  "row": 24},
		{"type": GameConstants.UnitType.PAWN,   "col": 11, "row": 24},
		{"type": GameConstants.UnitType.PAWN,   "col": 14, "row": 24},
		{"type": GameConstants.UnitType.PAWN,   "col": 1,  "row": 23},
		{"type": GameConstants.UnitType.PAWN,   "col": 4,  "row": 23},
		{"type": GameConstants.UnitType.PAWN,   "col": 7,  "row": 23},
		{"type": GameConstants.UnitType.PAWN,   "col": 11, "row": 23},
		{"type": GameConstants.UnitType.PAWN,   "col": 15, "row": 23},
	]

	for entry: Dictionary in layout:
		var row_val: int    = int(entry.get("row", 0))
		var final_row: int  = row_val if is_player else (GameConstants.GRID_ROWS - 1 - row_val)
		var utype: int      = int(entry.get("type", GameConstants.UnitType.PAWN))
		var max_hp: int     = int(GameConstants.UNIT_STATS[utype].get("max_hp", 3))
		units.append({
			"id":      "%s%d" % [prefix, idx],
			"type":    utype,
			"faction": faction,
			"col":     int(entry.get("col", 0)),
			"row":     final_row,
			"alive":   true,
			"hp":      max_hp,
			"max_hp":  max_hp,
		})
		idx += 1
	return units

# ── Situation & choix ──────────────────────────────────────────────
func _refresh_situation() -> void:
	situation = MoralSystem.read_situation(
		map_id, player_units, opponent_units,
		player_moral, opponent_moral,
		last_opp_action, turn, p_casualties_total, opp_action_history)
	situation["we_lost_units_this_turn"] = we_lost_units_this_turn
	situation_updated.emit(situation)

func _generate_choices() -> void:
	var faction_data := ChoiceGenerator._get_faction_data(GameData.faction_id)
	var dom:          String = PersonalitySystem.get_dominant()
	var allow_interv: bool   = PersonalitySystem.can_intervene(player_moral, p_casualties_total, turn)

	player_choices   = ChoiceGenerator.generate(
		map_id, player_units, opponent_units, dom, player_moral, situation, faction_data, allow_interv,
		player_last_choice_id)
	opponent_choices = ChoiceGenerator.generate_opponent(
		map_id, opponent_units, player_units, _opponent_faction(), opponent_moral, situation,
		opp_last_choice_id)

	choices_ready.emit(player_choices, allow_interv)

# ── Actions joueur ─────────────────────────────────────────────────
func select_choice(idx: int) -> void:
	if current_phase != Phase.DECISION or player_sel >= 0:
		return
	no_decision_turns = 0   # décision manuelle → reset compteur
	player_sel = idx
	_resolve_opponent()

func _on_timer_expired() -> void:
	no_decision_turns += 1
	forfeit_warning.emit(no_decision_turns)

	if no_decision_turns >= 3:
		_declare_forfeit()
		return

	# Pas encore forfait → auto-joue le pire choix (pénalité)
	_auto_select_worst()

func _auto_select_worst() -> void:
	# Choisit le choix avec le poids le plus faible = le moins adapté à la personnalité
	var dom: String = PersonalitySystem.get_dominant()
	var worst := 0
	var worst_w := 999.0
	for i: int in range(player_choices.size()):
		var w: float = float(player_choices[i].get("weights", {}).get(dom, 0))
		if w < worst_w:
			worst_w = w
			worst   = i
	player_sel = worst
	_resolve_opponent()

func _declare_forfeit() -> void:
	if is_over:
		return
	is_over = true
	winner  = "opponent"
	timer_active = false
	GameData.last_battle_winner      = "opponent"
	GameData.last_battle_opp_faction = _opponent_faction()
	GameData.last_battle_opp_morale  = opponent_moral
	ReputationSystem.apply_battle_result(GameData.faction_id, false)
	game_over.emit("opponent")
	EventBus.game_over.emit("opponent")

func _resolve_opponent() -> void:
	var dom: String = ChoiceGenerator._faction_dominant(_opponent_faction())

	# Détecter le pattern du joueur pour que l'IA réagisse
	var p_pattern: String = MoralSystem._detect_pattern(player_action_history)

	var best := -1
	var best_w := -1.0
	for i: int in range(opponent_choices.size()):
		var c: Dictionary = opponent_choices[i]
		var id: String = c.get("id", "")

		# Cooldown : l'IA ne rejoue pas la même tactique deux tours de suite
		if id == opp_last_choice_id:
			continue

		var w: float = float(c.get("weights", {}).get(dom, 0))

		# IA réactive : boost si le joueur est lisible
		if p_pattern == "always_offensive" and str(c.get("type", "")) == "defensive":
			w += 2.0
		if p_pattern == "always_defensive" and str(c.get("type", "")) == "offensive":
			w += 2.0
		if p_pattern == "flanking_right" and id == "left_flank":
			w += 2.0
		if p_pattern == "flanking_left" and id == "right_flank":
			w += 2.0

		if w > best_w:
			best_w = w
			best   = i

	# Fallback si le cooldown bloque tous les choix (ex: pool de 1 seule option)
	if best < 0:
		best = 0

	opponent_sel = best

	# Enregistrer le choix adverse pour le cooldown du prochain tour
	opp_last_choice_id = opponent_choices[opponent_sel].get("id", "")

	# Enregistrer l'action du joueur dans l'historique (pour IA réactive tours suivants)
	if player_sel >= 0 and player_sel < player_choices.size():
		var p_choice: Dictionary = player_choices[player_sel]
		player_last_choice_id = p_choice.get("id", "")
		player_action_history.append({
			"type": str(p_choice.get("type", "tactical")),
			"dir":  _detect_direction(p_choice),
		})
		if player_action_history.size() > 3:
			player_action_history.pop_front()

	# Enregistrer l'action adversaire dans l'historique (max 3 tours)
	var o_choice: Dictionary = opponent_choices[opponent_sel]
	opp_action_history.append({
		"type": str(o_choice.get("type", "tactical")),
		"dir":  _detect_direction(o_choice),
	})
	if opp_action_history.size() > 3:
		opp_action_history.pop_front()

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

	var contact: bool  = bool(result.get("contact", true))
	var p_cas:   Array = result.get("p_casualties", [])
	var o_cas:   Array = result.get("o_casualties", [])

	if contact:
		# Appliquer les pertes
		we_lost_units_this_turn = p_cas.size() > 0
		player_units   = CombatResolver.apply_casualties(player_units,   p_cas)
		opponent_units = CombatResolver.apply_casualties(opponent_units, o_cas)
		p_casualties_total += p_cas.size()

		# Healer passif : soin HP + aura morale
		var p_moral_aura: float = _apply_healer_passives(player_units, true)
		var o_moral_aura: float = _apply_healer_passives(opponent_units, false)
		player_moral   = clampf(player_moral   + p_moral_aura, GameConstants.MORAL_MIN, GameConstants.MORAL_MAX)
		opponent_moral = clampf(opponent_moral + o_moral_aura, GameConstants.MORAL_MIN, GameConstants.MORAL_MAX)

		# Mettre à jour le moral
		var old_p := player_moral
		var old_o := opponent_moral
		player_moral   = clampf(player_moral   + float(result.get("p_delta", 0)), GameConstants.MORAL_MIN, GameConstants.MORAL_MAX)
		opponent_moral = clampf(opponent_moral + float(result.get("o_delta", 0)), GameConstants.MORAL_MIN, GameConstants.MORAL_MAX)

		EventBus.moral_changed.emit(true,  player_moral,   player_moral - old_p)
		EventBus.moral_changed.emit(false, opponent_moral, opponent_moral - old_o)
		EventBus.casualties_occurred.emit(true,  p_cas)
		EventBus.casualties_occurred.emit(false, o_cas)

	last_result = result
	last_opp_action = {
		"type": str(o_choice.get("type", "tactical")),
		"dir":  _detect_direction(o_choice),
	}

	# ── Visuel ────────────────────────────────────────────────────
	if game_board:
		if contact:
			# Confrontation : avancée → choc → pertes → retour positions
			await game_board.animate_combat(player_units, opponent_units, p_cas, o_cas)
		else:
			# Repositionnement pur : déplacer sans confrontation
			game_board.update_units(player_units, opponent_units)
			await get_tree().create_timer(0.4).timeout

	# ── Afficher les résultats après l'animation ──────────────────
	_set_phase(Phase.COMBAT)
	turn_ended.emit(result)

	# ── Vérification fin de partie (uniquement si contact ce tour) ──
	if not contact:
		return
	var p_collapsed: bool = player_moral   <= GameConstants.MORAL_MIN
	var o_collapsed: bool = opponent_moral <= GameConstants.MORAL_MIN
	if p_collapsed or o_collapsed:
		is_over = true
		winner  = "opponent" if p_collapsed else "player"
		await get_tree().create_timer(1.5).timeout
		ReputationSystem.apply_battle_result(GameData.faction_id, winner == "player")
		GameData.last_battle_winner      = winner
		GameData.last_battle_opp_faction = _opponent_faction()
		GameData.last_battle_opp_morale  = opponent_moral
		game_over.emit(winner)
		EventBus.game_over.emit(winner)
		return

	var p_dead: bool = CombatResolver.is_leader_dead(player_units)
	var o_dead: bool = CombatResolver.is_leader_dead(opponent_units)
	if p_dead or o_dead:
		is_over = true
		winner  = "opponent" if p_dead else "player"
		await get_tree().create_timer(1.5).timeout
		ReputationSystem.apply_battle_result(GameData.faction_id, winner == "player")
		GameData.last_battle_winner      = winner
		GameData.last_battle_opp_faction = _opponent_faction()
		GameData.last_battle_opp_morale  = opponent_moral
		game_over.emit(winner)
		EventBus.game_over.emit(winner)
		return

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

func surrender() -> void:
	_declare_forfeit()

# Retourne le bonus de moral total apporté par les healers ce tour
func _apply_healer_passives(units: Array, _is_player: bool) -> float:
	var moral_gain: float = 0.0
	var stats: Dictionary = GameConstants.UNIT_STATS
	for healer: Dictionary in units:
		if not bool(healer.get("alive", false)):
			continue
		if int(healer.get("type", -1)) != GameConstants.UnitType.HEALER:
			continue
		var h_col: int    = int(healer.get("col", 0))
		var h_row: int    = int(healer.get("row", 0))
		var radius: int   = int(stats[GameConstants.UnitType.HEALER].get("heal_radius", 2))
		var heal: int     = int(stats[GameConstants.UnitType.HEALER].get("heal_per_turn", 1))
		var aura: float   = float(stats[GameConstants.UnitType.HEALER].get("morale_aura", 1.5))
		for ally: Dictionary in units:
			if not bool(ally.get("alive", false)) or ally.get("id", "") == healer.get("id", ""):
				continue
			var dist: int = maxi(absi(int(ally.get("col",0)) - h_col), absi(int(ally.get("row",0)) - h_row))
			if dist <= radius:
				var ally_type: int  = int(ally.get("type", 0))
				var max_hp: int     = int(stats[ally_type].get("max_hp", 3))
				ally["hp"] = mini(int(ally.get("hp", 0)) + heal, max_hp)
		moral_gain += aura
	return moral_gain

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
