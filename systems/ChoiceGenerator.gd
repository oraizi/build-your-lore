class_name ChoiceGenerator
extends RefCounted

# Génère les 3 choix affichés au joueur ce tour.
# Assemble les 4 couches narratives.

static func generate(
		map_id: String,
		units: Array,
		o_units: Array,
		dom_trait: String,
		morale: float,
		situation: Dictionary,
		faction_data: Dictionary,
		allow_leader_intervention: bool,
		last_choice_id: String = "") -> Array[Dictionary]:

	var morale_key: String   = GameConstants.get_moral_state_key(morale)
	var terrain_avail: Array = situation.get("terrain_near_front", [])
	var alive_types: Array   = situation.get("p_alive_types", [])
	var pattern: String      = situation.get("opp_pattern", "unknown")

	# ── Filtrage de la pool ────────────────────────────────────────
	var off_pool: Array[Dictionary] = []
	var tac_pool: Array[Dictionary] = []
	var def_pool: Array[Dictionary] = []

	for id: String in ChoicesPool.TACTICS:
		var tactic: Dictionary = ChoicesPool.TACTICS[id]

		if tactic.get("is_leader_intervention", false):
			continue

		# Exclure le choix du tour précédent pour éviter les répétitions
		if last_choice_id != "" and id == last_choice_id:
			continue

		# Gate terrain
		var req: int = int(tactic.get("terrain_req", -1))
		if req != -1 and req not in terrain_avail:
			continue

		# Gate moral
		var blocked: Array = tactic.get("blocked_if", [])
		if morale_key in blocked:
			continue

		# Gate archers manquants
		var needs_archers := false
		for g: Dictionary in tactic.get("groups", []):
			if 2 in g.get("types", []):
				needs_archers = true
		if needs_archers and GameConstants.UnitType.ARCHER not in alive_types:
			continue

		# Gate positionnel joueur — au moins une unité du bon type à portée
		var pos_req: Dictionary = tactic.get("position_req", {})
		if not pos_req.is_empty() and not _check_position_req(pos_req, units, o_units, map_id):
			continue

		# Gate positionnel adverse — formation ennemie compatible avec ce choix
		var opp_req: Dictionary = tactic.get("opp_req", {})
		if not opp_req.is_empty() and not _check_opp_req(opp_req, units, o_units, map_id):
			continue

		# Dupliquer pour modifier les poids sans polluer la pool statique
		var entry: Dictionary = _build_entry(id, tactic, map_id, units, morale_key, situation, faction_data)

		# Boost des poids counter-pattern (sur la copie uniquement)
		var w: Dictionary = entry.get("weights", {}).duplicate()

		# — Réactivité immédiate : dès le premier acte adverse (single-turn) —
		var opp_last_dir:  String = situation.get("opp_last_dir",  "center")
		var opp_last_type: String = situation.get("opp_last_type", "tactical")
		if opp_last_dir == "right" and id == "left_flank":                   w[dom_trait] = int(w.get(dom_trait, 0)) + 1
		if opp_last_dir == "left"  and id == "right_flank":                  w[dom_trait] = int(w.get(dom_trait, 0)) + 1
		if opp_last_dir == "right" and id == "harass_flanks":                w[dom_trait] = int(w.get(dom_trait, 0)) + 1
		if opp_last_type == "offensive":
			if str(tactic.get("type", "")) == "defensive":                   w[dom_trait] = int(w.get(dom_trait, 0)) + 1
			if id == "counter_charge":                                        w[dom_trait] = int(w.get(dom_trait, 0)) + 2
		if opp_last_type == "defensive":
			if str(tactic.get("type", "")) == "offensive":                   w[dom_trait] = int(w.get(dom_trait, 0)) + 1

		# — Réactivité pattern : boost cumulatif après 2 actes identiques —
		if pattern == "flanking_right"   and id == "left_flank":             w[dom_trait] = int(w.get(dom_trait, 0)) + 2
		if pattern == "flanking_left"    and id == "right_flank":            w[dom_trait] = int(w.get(dom_trait, 0)) + 2
		if pattern == "always_offensive":
			if str(tactic.get("type","")) == "defensive":                    w[dom_trait] = int(w.get(dom_trait, 0)) + 2
		if pattern == "always_defensive":
			if str(tactic.get("type","")) == "offensive":                    w[dom_trait] = int(w.get(dom_trait, 0)) + 2
		entry["weights"] = w

		match str(tactic.get("type", "tactical")):
			"offensive": off_pool.append(entry)
			"tactical":  tac_pool.append(entry)
			"defensive": def_pool.append(entry)

	# ── Sélection pondérée ────────────────────────────────────────
	var result: Array[Dictionary] = []
	result.append(_pick_weighted(off_pool, dom_trait))
	result.append(_pick_weighted(tac_pool, dom_trait, allow_leader_intervention, map_id, units, morale_key, situation, faction_data))
	result.append(_pick_weighted(def_pool, dom_trait))

	return result

# ── Vérification du gate positionnel adverse ──────────────────────
static func _check_opp_req(req: Dictionary, p_units: Array, o_units: Array, map_id: String) -> bool:
	# Compter les unités adverses vivantes par zone de colonne
	var opp_left:   int = 0
	var opp_right:  int = 0
	var opp_center: int = 0
	var opp_total:  int = 0
	for u: Dictionary in o_units:
		if not bool(u.get("alive", false)): continue
		opp_total += 1
		var c: int = int(u.get("col", 0))
		if c <= 5:              opp_left   += 1
		if c >= 12:             opp_right  += 1
		if c >= 5 and c <= 12:  opp_center += 1

	# Front joueur (row min des unités joueur vivantes)
	var p_front: int = GameConstants.GRID_ROWS
	for u: Dictionary in p_units:
		if bool(u.get("alive", false)):
			p_front = mini(p_front, int(u.get("row", GameConstants.GRID_ROWS)))

	# max_front_tanks : bloqué si l'adversaire a trop de tanks en première ligne
	if req.has("max_front_tanks"):
		var max_t: int  = int(req["max_front_tanks"])
		var count: int  = 0
		for u: Dictionary in o_units:
			if not bool(u.get("alive", false)): continue
			if int(u.get("type", -1)) != GameConstants.UnitType.TANK: continue
			if absi(int(u.get("row", 0)) - p_front) <= 4:
				count += 1
		if count > max_t:
			return false

	# left_max_units : bloqué si flanc gauche adverse couvert
	if req.has("left_max_units") and opp_left > int(req["left_max_units"]):
		return false

	# right_max_units : bloqué si flanc droit adverse couvert
	if req.has("right_max_units") and opp_right > int(req["right_max_units"]):
		return false

	# center_min_ratio : disponible seulement si adversaire concentré au centre
	if req.has("center_min_ratio"):
		var ratio: float = float(opp_center) / float(maxi(opp_total, 1))
		if ratio < float(req["center_min_ratio"]):
			return false

	# tanks_min_dist : bloqué si un tank adverse est trop proche
	if req.has("tanks_min_dist"):
		var min_d: int = int(req["tanks_min_dist"])
		for u: Dictionary in o_units:
			if not bool(u.get("alive", false)): continue
			if int(u.get("type", -1)) != GameConstants.UnitType.TANK: continue
			if absi(int(u.get("row", 0)) - p_front) < min_d:
				return false

	# opp_not_in_terrain : bloqué si l'adversaire occupe ce type de terrain
	if req.has("opp_not_in_terrain"):
		var terrain_type: int = int(req["opp_not_in_terrain"])
		for u: Dictionary in o_units:
			if not bool(u.get("alive", false)): continue
			if GameConstants.get_terrain_at(map_id, int(u.get("col", 0)), int(u.get("row", 0))) == terrain_type:
				return false

	# opp_few_alive : disponible seulement si ≤ N unités adverses vivantes (leader exposé)
	if req.has("opp_few_alive"):
		var max_alive: int = int(req["opp_few_alive"])
		var alive_count: int = 0
		for u: Dictionary in o_units:
			if bool(u.get("alive", false)):
				alive_count += 1
		if alive_count > max_alive:
			return false

	return true

# ── Vérification du gate positionnel joueur ───────────────────────
static func _check_position_req(req: Dictionary, p_units: Array, o_units: Array, map_id: String) -> bool:
	# Trouver la ligne de front adverse (la plus proche du joueur)
	# Frontline adverse = rangée la PLUS HAUTE (la plus proche du joueur qui avance vers row 0)
	var nearest_enemy_row: int = -1
	for u: Dictionary in o_units:
		if bool(u.get("alive", false)):
			nearest_enemy_row = maxi(nearest_enemy_row, int(u.get("row", 0)))
	if nearest_enemy_row < 0:
		return true  # pas d'ennemi vivant → tous les choix disponibles

	# requires_both : tanks ET pawns vivants
	if req.get("requires_both", false):
		var has_tank := false
		var has_pawn := false
		for u: Dictionary in p_units:
			if not bool(u.get("alive", false)): continue
			var t: int = int(u.get("type", -1))
			if t == GameConstants.UnitType.TANK: has_tank = true
			if t == GameConstants.UnitType.PAWN: has_pawn = true
		return has_tank and has_pawn

	# terrain_proximity : au moins une case de ce terrain dans N moves depuis les unités joueur
	if req.has("terrain_proximity"):
		var terrain_type: int   = int(req.get("terrain", -1))
		var proximity: int      = int(req.get("terrain_proximity", 2))
		for u: Dictionary in p_units:
			if not bool(u.get("alive", false)): continue
			var u_col: int = int(u.get("col", 0))
			var u_row: int = int(u.get("row", 0))
			for row: int in range(maxi(0, u_row - proximity), mini(GameConstants.GRID_ROWS, u_row + proximity + 1)):
				for col: int in range(GameConstants.GRID_COLS):
					if GameConstants.get_terrain_at(map_id, col, row) == terrain_type:
						return true
		return false

	# max_dist : au moins une unité du bon type à ≤ max_dist rows de l'ennemi
	var max_dist: int    = int(req.get("max_dist", 99))
	var types: Array     = req.get("types", [])
	var col_min: int     = int(req.get("col_min", 0))
	var col_max: int     = int(req.get("col_max", GameConstants.GRID_COLS - 1))

	for u: Dictionary in p_units:
		if not bool(u.get("alive", false)): continue
		var utype: int = int(u.get("type", -1))
		if not types.is_empty() and utype not in types: continue
		var u_col: int = int(u.get("col", 0))
		if u_col < col_min or u_col > col_max: continue
		var dist: int = int(u.get("row", 0)) - nearest_enemy_row
		if absi(dist) <= max_dist:
			return true
	return false

# ── Assemblage de la phrase complète ──────────────────────────────
static func _build_entry(
		id: String,
		tactic: Dictionary,
		map_id: String,
		units: Array,
		morale_key: String,
		situation: Dictionary,
		faction_data: Dictionary) -> Dictionary:

	var entry: Dictionary = tactic.duplicate()
	entry["id"] = id

	# Couche 1 — contexte réactif
	var ctx_key: String  = MoralSystem.reactive_context_key(situation)
	var ctx_pool: Array  = faction_data.get("reactive_contexts", {}).get(ctx_key, [])
	if ctx_pool.is_empty():
		ctx_pool = ChoicesPool.REACTIVE.get(ctx_key, [""])
	var ctx_phrase: String = ctx_pool[randi() % ctx_pool.size()] if not ctx_pool.is_empty() else ""

	# Couche 2 — modificateur terrain destination
	var terrain_key: String = MoralSystem.terrain_destination_key(map_id, units, tactic)
	var terrain_pool: Array = ChoicesPool.TERRAIN_MOD.get(terrain_key, [""])
	var terrain_phrase: String = ""
	if not terrain_pool.is_empty():
		terrain_phrase = terrain_pool[randi() % terrain_pool.size()]

	# Couche 3 — noyau tactique × état moral
	var core_pool: Array = ChoicesPool.CORES.get(id, {}).get(morale_key, [])
	var core_phrase: String = ""
	if not core_pool.is_empty():
		core_phrase = core_pool[randi() % core_pool.size()]

	# Assemblage
	var parts: Array = []
	if ctx_phrase != "":    parts.append(ctx_phrase)
	if terrain_phrase != "": parts.append(terrain_phrase)
	if core_phrase != "":   parts.append(core_phrase)

	entry["narrative"] = " ".join(parts)
	return entry

# ── Sélection pondérée (avec fallback leader intervention) ─────────
static func _pick_weighted(
		pool: Array,
		dom: String,
		allow_leader: bool = false,
		map_id: String = "",
		units: Array = [],
		morale_key: String = "stable",
		situation: Dictionary = {},
		faction_data: Dictionary = {}) -> Dictionary:

	# Si pool vide et on peut proposer une intervention leader
	if pool.is_empty() and allow_leader:
		var tactic: Dictionary = ChoicesPool.TACTICS.get("leader_intervention", {})
		return _build_entry("leader_intervention", tactic, map_id, units, morale_key, situation, faction_data)

	if pool.is_empty():
		# Quand on domine, "attendre" est tactiquement aberrant — avancer prudemment
		if morale_key == "confident":
			return {
				"id": "press_advantage", "type": "tactical",
				"narrative": "L'avantage est nôtre. Avancez prudemment, consolidez chaque pas.",
				"groups": [{"types": [0,1,2,3,4], "dx": 0, "dy": -1}],
				"morale_mod": 2.0, "morale_penalty_if_wrong": -2.0,
			}
		return {
			"id": "hold", "type": "tactical",
			"narrative": "Maintenez vos positions. Attendez l'opportunité.",
			"groups": [{"types": [0,1,2,3,4], "dx": 0, "dy": 0}],
			"morale_mod": 0.0, "morale_penalty_if_wrong": 0.0,
		}

	var total := 0.0
	for c: Dictionary in pool:
		total += float(c.get("weights", {}).get(dom, 1))
	if total <= 0.0:
		return pool[randi() % pool.size()]

	var r: float = randf() * total
	var cum: float = 0.0
	for c: Dictionary in pool:
		cum += float(c.get("weights", {}).get(dom, 1))
		if r <= cum:
			return c
	return pool[pool.size() - 1]

# ── Choix adversaire (IA) ─────────────────────────────────────────
static func generate_opponent(
		map_id: String,
		units: Array,
		p_units: Array,
		faction_id: String,
		morale: float,
		situation: Dictionary,
		last_choice_id: String = "") -> Array[Dictionary]:

	var faction_data: Dictionary = _get_faction_data(faction_id)
	var dom: String = _faction_dominant(faction_id)
	# Pour l'adversaire : p_units et o_units sont inversés (l'adversaire est le "joueur" ici)
	return generate(map_id, units, p_units, dom, morale, situation, faction_data, false, last_choice_id)

static func _faction_dominant(faction_id: String) -> String:
	match faction_id:
		"egypt":  return "arrogant"
		"angels": return "honorable"
		"robots": return "impitoyable"
	return "humble"

static func _get_faction_data(faction_id: String) -> Dictionary:
	match faction_id:
		"lizards": return FactionLizards.get_data()
		"egypt":   return FactionEgypt.get_data()
		"angels":  return FactionAngels.get_data()
		"robots":  return FactionRobots.get_data()
	return {}
