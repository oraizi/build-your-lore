class_name CombatResolver
extends RefCounted

const STALEMATE_THRESHOLD:    float = 8.0
const MELEE_CONTACT_RANGE:    int   = 4   # rows gap déclenchant le corps-à-corps
const ARCHER_CONTACT_RANGE:   int   = 8   # rows gap déclenchant le tir d'archers

# Retourne true si au moins une unité joueur est à portée d'une unité adverse.
# Joueur avance vers row 0, adversaire vers row max → front joueur = min row, front adverse = max row.
static func _armies_in_contact(p_units: Array, o_units: Array) -> bool:
	var opp_front: int = _get_front_row(o_units, false)  # max row adversaire
	for u: Dictionary in p_units:
		if not bool(u.get("alive", false)): continue
		var utype: int = int(u.get("type", -1))
		var range_check: int = ARCHER_CONTACT_RANGE if utype == GameConstants.UnitType.ARCHER \
		                     else MELEE_CONTACT_RANGE
		# Gap = player row - opp_front ; contact si gap ≤ range_check
		if int(u.get("row", 0)) - opp_front <= range_check:
			return true
	return false

static func resolve(
		p_units: Array, o_units: Array,
		p_moral: float, o_moral: float,
		p_choice: Dictionary, o_choice: Dictionary,
		map_id: String,
		situation: Dictionary) -> Dictionary:

	# ── Pas de contact → repositionnement pur ────────────────────
	if not _armies_in_contact(p_units, o_units):
		return {
			"contact":        false,
			"player_wins":    false,
			"p_delta":        0.0,
			"o_delta":        0.0,
			"p_casualties":   [],
			"o_casualties":   [],
			"quality_signal": "neutral",
			"log":            ["Les armées manœuvrent — aucun contact ce tour."],
		}

	# ── Qualité de décision → delta moral ─────────────────────────
	var p_quality_delta: float = MoralSystem.compute_decision_quality_delta(p_choice, situation)
	var o_situation: Dictionary = {}  # adversaire IA sans lecture de situation complète
	var o_quality_delta: float  = float(o_choice.get("morale_mod", 0.0))

	var moral_diff: float = p_moral - o_moral
	var abs_diff:   float = absf(moral_diff)

	# ── Vainqueur ─────────────────────────────────────────────────
	var player_wins: bool
	if abs_diff < STALEMATE_THRESHOLD:
		# Égalité → tirage légèrement aléatoire
		player_wins = randf() < 0.5
	else:
		var player_stronger: bool = moral_diff > 0.0
		var win_prob: float = 0.5 + clampf(abs_diff / 100.0, 0.0, 0.45)
		player_wins = randf() < win_prob if player_stronger else randf() >= win_prob

	# ── Dégâts HP (positionnels, basés sur les stats) ─────────────
	# Calcul de l'attaque moyenne de chaque côté (unités vivantes en première ligne)
	var p_atk: float = _front_attack(p_units, true)
	var o_atk: float = _front_attack(o_units, false)
	var p_def: float = _front_defense(p_units, true)
	var o_def: float = _front_defense(o_units, false)

	# Base de dégâts modulée par l'écart de moral
	var base_dmg: float = clampf(1.0 + abs_diff / 25.0, 1.0, 4.0)

	# Bonus de charge tank si en range (≤2 rows de l'ennemi)
	var tank_charge_bonus: float = 1.0
	if _tanks_in_charge_range(p_units, o_units):
		tank_charge_bonus = float(GameConstants.UNIT_STATS[GameConstants.UnitType.TANK].get("charge_bonus", 1.5))
		p_quality_delta += 2.0  # bonus tactique visible

	var dmg_to_opp: float   = base_dmg * (p_atk * tank_charge_bonus) / maxf(o_def, 0.5)
	var dmg_to_player: float = base_dmg * o_atk / maxf(p_def, 0.5)

	# Malus de portée effective : si full_assault mais pas de tank/pawn à portée
	var p_choice_id: String = str(p_choice.get("id", ""))
	if p_choice_id == "full_assault" and not _front_units_in_range(p_units, o_units, 2):
		p_quality_delta -= 4.0
		dmg_to_opp      *= 0.6
	if p_choice_id == "archers_cover" and not _archers_in_range(p_units, o_units, 4):
		p_quality_delta -= 3.0
		dmg_to_opp      *= 0.7

	# Losers subissent plus de dégâts
	if player_wins:
		dmg_to_player *= 0.5
	else:
		dmg_to_opp   *= 0.5

	var p_casualties: Array[String] = _apply_damage(p_units, dmg_to_player, true)
	var o_casualties: Array[String] = _apply_damage(o_units, dmg_to_opp,    false)

	# ── Deltas moraux finaux ───────────────────────────────────────
	var base: int  = randi_range(4, 10)
	var p_delta: float
	var o_delta: float
	if player_wins:
		p_delta =  float(base) + p_quality_delta
		o_delta = -float(base) + o_quality_delta * 0.3
	else:
		p_delta = -float(base) + p_quality_delta * 0.3
		o_delta =  float(base) + o_quality_delta

	p_delta -= float(p_casualties.size()) * 4.0
	o_delta -= float(o_casualties.size()) * 4.0

	# ── Log ───────────────────────────────────────────────────────
	var log_entries: Array = []
	if abs_diff < STALEMATE_THRESHOLD:
		log_entries.append("Les lignes se heurtent sans résultat décisif.")
	else:
		var winner_label: String = "JOUEUR" if player_wins else "ADVERSAIRE"
		log_entries.append("%s l'emporte (écart moral : %d%%)" % [winner_label, int(abs_diff)])
	if p_casualties.size() > 0:
		log_entries.append("Joueur : %d unité(s) hors combat." % p_casualties.size())
	if o_casualties.size() > 0:
		log_entries.append("Adversaire : %d unité(s) hors combat." % o_casualties.size())

	# Signal de qualité de décision (affiché à l'écran)
	var quality_signal: String = ""
	if p_quality_delta < -2.0:
		quality_signal = "bad"    # moral descend + troupes perdues visibles
	elif p_quality_delta > 4.0:
		quality_signal = "good"
	else:
		quality_signal = "neutral"

	return {
		"contact":       true,
		"player_wins":   player_wins,
		"p_delta":       p_delta,
		"o_delta":       o_delta,
		"p_casualties":  p_casualties,
		"o_casualties":  o_casualties,
		"quality_signal": quality_signal,
		"log":           log_entries,
	}

static func apply_choice(units: Array, choice: Dictionary, is_player: bool) -> Array:
	var y_dir: int  = 1 if is_player else -1
	var groups: Array = choice.get("groups", [])
	var result: Array = []

	for u: Dictionary in units:
		var nu: Dictionary = u.duplicate()
		if bool(u.get("alive", false)):
			var utype: int = int(u.get("type", 0))
			for group: Dictionary in groups:
				if utype in (group.get("types", []) as Array):
					nu["col"] = clampi(int(nu.get("col", 0)) + int(group.get("dx", 0)), 0, GameConstants.GRID_COLS - 1)
					nu["row"] = clampi(int(nu.get("row", 0)) + int(group.get("dy", 0)) * y_dir, 0, GameConstants.GRID_ROWS - 1)
					break
		result.append(nu)
	return result

static func apply_casualties(units: Array, ids: Array) -> Array:
	for u: Dictionary in units:
		if str(u.get("id", "")) in ids:
			u["alive"] = false
	return units

static func is_leader_dead(units: Array) -> bool:
	for u: Dictionary in units:
		if int(u.get("type", -1)) == GameConstants.UnitType.LEADER:
			return not bool(u.get("alive", true))
	return false

# Applique des dégâts en commençant par les unités les plus avancées.
# Le leader n'est jamais ciblé directement.
# Retourne les ids des unités tombées à zéro HP ce tour.
static func _apply_damage(units: Array, total_damage: float, is_player: bool) -> Array[String]:
	if total_damage <= 0.0:
		return []

	# Trier par position : le plus avancé absorbe en premier
	var candidates: Array = []
	for u: Dictionary in units:
		if bool(u.get("alive", false)) and int(u.get("type", -1)) != GameConstants.UnitType.LEADER:
			candidates.append(u)

	if candidates.is_empty():
		# Plus d'unités bouclier → le leader est exposé
		for u: Dictionary in units:
			if bool(u.get("alive", false)) and int(u.get("type", -1)) == GameConstants.UnitType.LEADER:
				candidates.append(u)
				break
		if candidates.is_empty():
			return []

	# Pour le joueur : row le plus bas (proche de l'ennemi) = le plus avancé
	# Pour l'adversaire : row le plus haut = le plus avancé
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(a.get("row", 0))
		var rb: int = int(b.get("row", 0))
		return ra < rb if is_player else ra > rb)

	var dead_ids: Array[String] = []
	var remaining: float = total_damage

	for u: Dictionary in candidates:
		if remaining <= 0.0:
			break
		var utype: int   = int(u.get("type", GameConstants.UnitType.PAWN))
		var defense: float = float(GameConstants.UNIT_STATS[utype].get("defense", 1.0))
		var dmg_taken: float = maxf(remaining / defense, 0.5)
		var new_hp: int  = int(u.get("hp", 0)) - int(ceili(dmg_taken))
		u["hp"] = maxi(new_hp, 0)
		if u["hp"] <= 0:
			dead_ids.append(str(u.get("id", "")))
		remaining -= 1.0  # chaque unité absorbe ~1 "slot" de dégâts

	return dead_ids

# Attaque moyenne des unités de première ligne
static func _front_attack(units: Array, is_player: bool) -> float:
	var front_row: int = _get_front_row(units, is_player)
	var total: float   = 0.0
	var count: int     = 0
	for u: Dictionary in units:
		if not bool(u.get("alive", false)): continue
		if absi(int(u.get("row", 0)) - front_row) > 2: continue
		var utype: int = int(u.get("type", GameConstants.UnitType.PAWN))
		total += float(GameConstants.UNIT_STATS[utype].get("attack", 1.0))
		count += 1
	return total / maxf(float(count), 1.0)

# Défense moyenne des unités de première ligne
static func _front_defense(units: Array, is_player: bool) -> float:
	var front_row: int = _get_front_row(units, is_player)
	var total: float   = 0.0
	var count: int     = 0
	for u: Dictionary in units:
		if not bool(u.get("alive", false)): continue
		if absi(int(u.get("row", 0)) - front_row) > 2: continue
		var utype: int = int(u.get("type", GameConstants.UnitType.PAWN))
		total += float(GameConstants.UNIT_STATS[utype].get("defense", 1.0))
		count += 1
	return total / maxf(float(count), 1.0)

static func _get_front_row(units: Array, is_player: bool) -> int:
	var result: int = GameConstants.GRID_ROWS if is_player else 0
	for u: Dictionary in units:
		if bool(u.get("alive", false)):
			var r: int = int(u.get("row", 0))
			result = mini(result, r) if is_player else maxi(result, r)
	return result

# Vérifie si des tanks joueur sont à ≤2 rows de l'ennemi
static func _tanks_in_charge_range(p_units: Array, o_units: Array) -> bool:
	var nearest_opp: int = GameConstants.GRID_ROWS
	for u: Dictionary in o_units:
		if bool(u.get("alive", false)):
			nearest_opp = mini(nearest_opp, int(u.get("row", GameConstants.GRID_ROWS)))
	for u: Dictionary in p_units:
		if bool(u.get("alive", false)) and int(u.get("type", -1)) == GameConstants.UnitType.TANK:
			if absi(int(u.get("row", 0)) - nearest_opp) <= 2:
				return true
	return false

# Vérifie si au moins une unité avancée est à ≤max_dist rows de l'ennemi
static func _front_units_in_range(p_units: Array, o_units: Array, max_dist: int) -> bool:
	var nearest_opp: int = GameConstants.GRID_ROWS
	for u: Dictionary in o_units:
		if bool(u.get("alive", false)):
			nearest_opp = mini(nearest_opp, int(u.get("row", GameConstants.GRID_ROWS)))
	for u: Dictionary in p_units:
		if bool(u.get("alive", false)):
			var utype: int = int(u.get("type", -1))
			if utype == GameConstants.UnitType.LEADER: continue
			if absi(int(u.get("row", 0)) - nearest_opp) <= max_dist:
				return true
	return false

# Vérifie si au moins un archer est à ≤max_dist rows de l'ennemi
static func _archers_in_range(p_units: Array, o_units: Array, max_dist: int) -> bool:
	var nearest_opp: int = GameConstants.GRID_ROWS
	for u: Dictionary in o_units:
		if bool(u.get("alive", false)):
			nearest_opp = mini(nearest_opp, int(u.get("row", GameConstants.GRID_ROWS)))
	for u: Dictionary in p_units:
		if bool(u.get("alive", false)) and int(u.get("type", -1)) == GameConstants.UnitType.ARCHER:
			if absi(int(u.get("row", 0)) - nearest_opp) <= max_dist:
				return true
	return false
