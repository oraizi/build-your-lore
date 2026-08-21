class_name MoralSystem
extends RefCounted

# ── Évaluation de la situation board ──────────────────────────────
# Retourne un dictionnaire de tags utilisés par ChoiceGenerator
static func read_situation(
		map_id: String,
		p_units: Array, o_units: Array,
		p_morale: float, o_morale: float,
		last_opp_action: Dictionary,
		turn: int,
		p_casualties_total: int,
		opp_action_history: Array = []) -> Dictionary:

	var p_alive := _alive_units(p_units)
	var o_alive := _alive_units(o_units)

	return {
		"morale_state":      GameConstants.get_moral_state_key(p_morale),
		"opp_morale_state":  GameConstants.get_moral_state_key(o_morale),
		"game_phase":        GameConstants.get_game_phase(turn),
		"p_alive_count":     p_alive.size(),
		"o_alive_count":     o_alive.size(),
		"p_alive_types":     _alive_types(p_units),
		"opp_last_type":     str(last_opp_action.get("type", "tactical")),
		"opp_last_dir":      str(last_opp_action.get("dir", "center")),
		"flanked":           _detect_flanked(p_units, o_units),
		"momentum":          _momentum(p_morale, o_morale, p_casualties_total),
		"terrain_near_front": _terrain_near_front(map_id, p_units),
		"we_winning":        p_morale > o_morale + 10.0,
		"we_lost_units_this_turn": false,
		"opp_pattern":       _detect_pattern(opp_action_history),
		# Positions adverses — utilisées pour les gates et les quality deltas
		"opp_left_units":    _count_units_in_cols(o_units, 0, 5),
		"opp_right_units":   _count_units_in_cols(o_units, 12, 17),
		"opp_center_ratio":  _opp_center_ratio(o_units),
		"opp_front_tanks":   _opp_front_tanks(o_units, p_units),
	}

# ── Tag de contexte réactif pour la bibliothèque de phrases ───────
static func reactive_context_key(situation: Dictionary) -> String:
	# Patterns répétés de l'adversaire — priorité maximale pour la narrativité
	var pattern: String = situation.get("opp_pattern", "unknown")
	if pattern == "flanking_right":    return "opp_flanking_right"
	if pattern == "flanking_left":     return "opp_flanking_left"
	if pattern == "always_offensive":  return "opp_always_offensive"
	if pattern == "always_defensive":  return "opp_always_defensive"

	# Checks one-shot existants
	if situation.get("we_lost_units_this_turn", false):
		return "we_lost_units"
	if situation.get("we_winning", false):
		return "we_winning"
	if situation.get("opp_last_type", "tactical") == "offensive":
		return "opp_offensive"
	if situation.get("opp_last_type", "tactical") == "defensive":
		return "opp_defensive"
	var momentum: String = situation.get("momentum", "neutral")
	if momentum == "losing":
		return "opp_gained_ground"
	var phase: int = situation.get("game_phase", GameConstants.GamePhase.EARLY)
	if phase == GameConstants.GamePhase.EARLY:
		return "opening"
	return "opp_defensive"

# ── Calcul du delta de moral selon qualité de la décision ─────────
static func compute_decision_quality_delta(
		choice: Dictionary,
		situation: Dictionary) -> float:

	var base_mod: float  = float(choice.get("morale_mod", 0.0))
	var penalty: float   = float(choice.get("morale_penalty_if_wrong", 0.0))
	var choice_type: String = str(choice.get("type", "tactical"))
	var morale_state: String = situation.get("morale_state", "stable")
	var opp_last: String = situation.get("opp_last_type", "tactical")
	var flanked: String  = situation.get("flanked", "none")

	var quality_mod: float = 0.0

	# Mauvaise décision : assaut total alors que moral désespéré
	if choice.get("id", "") == "full_assault" and morale_state == "desperate":
		quality_mod += penalty

	# Mauvaise décision : même flanc que l'adversaire
	var opp_dir: String = situation.get("opp_last_dir", "center")
	if choice_type == "offensive":
		if choice.get("id", "") == "left_flank"  and opp_dir == "left":
			quality_mod += penalty * 0.7
		if choice.get("id", "") == "right_flank" and opp_dir == "right":
			quality_mod += penalty * 0.7

	# Bonne décision : contre-flanc quand l'adversaire flanque
	if flanked == "left"  and choice.get("id", "") == "right_flank":
		quality_mod += 4.0
	if flanked == "right" and choice.get("id", "") == "left_flank":
		quality_mod += 4.0

	# Bonne décision : défensif quand moral bas ET adversaire offensif
	if morale_state in ["shaken", "desperate"] and choice_type == "defensive" and opp_last == "offensive":
		quality_mod += 3.0

	# Mauvaise décision : défensif quand on gagne et moral haut
	if situation.get("we_winning", false) and morale_state == "confident" and choice_type == "defensive":
		quality_mod -= 3.0

	# Bonus de counter si le joueur exploite un pattern adverse détecté
	var pattern: String = situation.get("opp_pattern", "unknown")
	if pattern == "flanking_right"   and choice.get("id", "") == "left_flank":   quality_mod += 6.0
	if pattern == "flanking_left"    and choice.get("id", "") == "right_flank":  quality_mod += 6.0
	if pattern == "always_offensive" and choice_type == "defensive":             quality_mod += 4.0
	if pattern == "always_defensive" and choice_type == "offensive":             quality_mod += 4.0

	# Bonus/malus selon lecture correcte de la formation adverse
	var opp_left:   int   = int(situation.get("opp_left_units",   99))
	var opp_right:  int   = int(situation.get("opp_right_units",  99))
	var opp_center: float = float(situation.get("opp_center_ratio", 0.0))
	var opp_tanks:  int   = int(situation.get("opp_front_tanks",   0))

	# Bonne lecture → bonus
	if choice.get("id", "") == "left_flank"   and opp_left  <= 1: quality_mod += 5.0
	if choice.get("id", "") == "right_flank"  and opp_right <= 1: quality_mod += 5.0
	if choice.get("id", "") == "pincer"       and opp_center >= 0.5: quality_mod += 6.0
	if choice.get("id", "") == "full_assault" and opp_tanks <= 1:  quality_mod += 4.0
	if choice.get("id", "") == "hold_line"    and opp_tanks >= 2:  quality_mod += 4.0

	# Mauvaise lecture → malus (au-delà du gate — si le choix passe quand même)
	if choice.get("id", "") == "left_flank"   and opp_left  >= 3: quality_mod -= 5.0
	if choice.get("id", "") == "right_flank"  and opp_right >= 3: quality_mod -= 5.0
	if choice.get("id", "") == "full_assault" and opp_tanks >= 3: quality_mod -= 6.0

	# Nouvelles tactiques — qualité contextuelle
	if choice.get("id", "") == "charge_center":
		if opp_tanks <= 1: quality_mod += 5.0
		if opp_tanks >= 2: quality_mod -= 5.0
	if choice.get("id", "") == "feigned_retreat" and pattern == "always_offensive": quality_mod += 5.0
	if choice.get("id", "") == "counter_charge"  and pattern == "always_offensive": quality_mod += 5.0
	if choice.get("id", "") == "harass_flanks":
		if opp_right <= 1: quality_mod += 4.0
		if opp_right >= 3: quality_mod -= 4.0
	if choice.get("id", "") == "shield_wall" and opp_tanks >= 2: quality_mod += 4.0

	return base_mod + quality_mod

# ── Terrain destination pour l'assemblage de phrase ───────────────
static func terrain_destination_key(
		map_id: String,
		units: Array,
		choice: Dictionary) -> String:

	var groups: Array = choice.get("groups", [])
	var dest_terrain := GameConstants.TerrainType.PLAIN
	var is_enemy_mountain := false

	for u: Dictionary in units:
		if not bool(u.get("alive", false)):
			continue
		var utype: int = int(u.get("type", 0))
		var col: int   = int(u.get("col", 0))
		var row: int   = int(u.get("row", 0))

		for group: Dictionary in groups:
			var gtypes: Array = group.get("types", [])
			if utype in gtypes:
				var dx: int = int(group.get("dx", 0))
				var dy: int = int(group.get("dy", 0))
				var dest_col := clampi(col + dx, 0, GameConstants.GRID_COLS - 1)
				var dest_row := clampi(row + dy, 0, GameConstants.GRID_ROWS - 1)
				var t: int = GameConstants.get_terrain_at(map_id, dest_col, dest_row)
				if t != GameConstants.TerrainType.PLAIN:
					dest_terrain = t
				break

	match dest_terrain:
		GameConstants.TerrainType.FOREST:   return "forest"
		GameConstants.TerrainType.MOUNTAIN: return "mountain" if not is_enemy_mountain else "enemy_mountain"
		GameConstants.TerrainType.RIVER:    return "river"
	return "plain"

# ── Privé ──────────────────────────────────────────────────────────
static func _alive_units(units: Array) -> Array:
	var result: Array = []
	for u: Dictionary in units:
		if bool(u.get("alive", false)):
			result.append(u)
	return result

static func _alive_types(units: Array) -> Array:
	var types: Array = []
	for u: Dictionary in units:
		if bool(u.get("alive", false)):
			var t: int = int(u.get("type", 0))
			if t not in types:
				types.append(t)
	return types

static func _detect_flanked(p_units: Array, o_units: Array) -> String:
	var p_cols: Array = []
	for u: Dictionary in p_units:
		if bool(u.get("alive", false)):
			p_cols.append(int(u.get("col", 0)))
	var o_cols: Array = []
	for u: Dictionary in o_units:
		if bool(u.get("alive", false)):
			o_cols.append(int(u.get("col", 0)))
	if p_cols.is_empty() or o_cols.is_empty():
		return "none"
	var p_min: int = p_cols.min()
	var p_max: int = p_cols.max()
	var o_min: int = o_cols.min()
	var o_max: int = o_cols.max()
	var flanked_left:  bool = o_min < p_min - 1
	var flanked_right: bool = o_max > p_max + 1
	if flanked_left and flanked_right: return "both"
	if flanked_left:  return "left"
	if flanked_right: return "right"
	return "none"

static func _momentum(p_morale: float, o_morale: float, casualties: int) -> String:
	var diff: float = p_morale - o_morale
	if diff > 10.0 and casualties < 3: return "winning"
	if diff < -10.0 or casualties >= 5: return "losing"
	return "neutral"

static func _detect_pattern(history: Array) -> String:
	if history.size() < 2:
		return "unknown"
	var off_count: int   = 0
	var def_count: int   = 0
	var right_count: int = 0
	var left_count: int  = 0
	for h: Dictionary in history:
		var t: String = str(h.get("type", "tactical"))
		var d: String = str(h.get("dir",  "center"))
		if t == "offensive": off_count   += 1
		if t == "defensive": def_count   += 1
		if d == "right":     right_count += 1
		if d == "left":      left_count  += 1
	if off_count   >= 2: return "always_offensive"
	if def_count   >= 2: return "always_defensive"
	if right_count >= 2: return "flanking_right"
	if left_count  >= 2: return "flanking_left"
	return "mixed"

static func _count_units_in_cols(units: Array, col_min: int, col_max: int) -> int:
	var count: int = 0
	for u: Dictionary in units:
		if bool(u.get("alive", false)):
			var c: int = int(u.get("col", 0))
			if c >= col_min and c <= col_max:
				count += 1
	return count

static func _opp_center_ratio(o_units: Array) -> float:
	var total: int  = 0
	var center: int = 0
	for u: Dictionary in o_units:
		if bool(u.get("alive", false)):
			total += 1
			var c: int = int(u.get("col", 0))
			if c >= 5 and c <= 12:
				center += 1
	return float(center) / float(maxi(total, 1))

static func _opp_front_tanks(o_units: Array, p_units: Array) -> int:
	var p_front: int = GameConstants.GRID_ROWS
	for u: Dictionary in p_units:
		if bool(u.get("alive", false)):
			p_front = mini(p_front, int(u.get("row", GameConstants.GRID_ROWS)))
	var count: int = 0
	for u: Dictionary in o_units:
		if bool(u.get("alive", false)) and int(u.get("type", -1)) == GameConstants.UnitType.TANK:
			if absi(int(u.get("row", 0)) - p_front) <= 4:
				count += 1
	return count

static func _terrain_near_front(map_id: String, units: Array) -> Array:
	var min_row := GameConstants.GRID_ROWS
	for u: Dictionary in units:
		if bool(u.get("alive", false)):
			min_row = mini(min_row, int(u.get("row", GameConstants.GRID_ROWS)))
	if min_row == GameConstants.GRID_ROWS:
		min_row = 7
	var types: Array = []
	for row: int in range(maxi(0, min_row - 3), mini(GameConstants.GRID_ROWS, min_row + 2)):
		for col: int in range(GameConstants.GRID_COLS):
			var t: int = GameConstants.get_terrain_at(map_id, col, row)
			if t != GameConstants.TerrainType.PLAIN and t not in types:
				types.append(t)
	return types
