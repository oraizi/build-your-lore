class_name ChoiceGenerator
extends RefCounted

# Génère les 3 choix affichés au joueur ce tour.
# Assemble les 4 couches narratives.

static func generate(
		map_id: String,
		units: Array,
		dom_trait: String,
		morale: float,
		situation: Dictionary,
		faction_data: Dictionary,
		allow_leader_intervention: bool) -> Array[Dictionary]:

	var morale_key: String  = GameConstants.get_moral_state_key(morale)
	var terrain_avail: Array = situation.get("terrain_near_front", [])
	var alive_types: Array   = situation.get("p_alive_types", [])

	# ── Filtrage de la pool ────────────────────────────────────────
	var off_pool: Array[Dictionary] = []
	var tac_pool: Array[Dictionary] = []
	var def_pool: Array[Dictionary] = []

	for id: String in ChoicesPool.TACTICS:
		var tactic: Dictionary = ChoicesPool.TACTICS[id]

		# Skip si intervention leader (gérée séparément)
		if tactic.get("is_leader_intervention", false):
			continue

		# Gate terrain
		var req: int = int(tactic.get("terrain_req", -1))
		if req != -1 and req not in terrain_avail:
			continue

		# Gate moral (full_assault bloqué si désespéré)
		var blocked: Array = tactic.get("blocked_if", [])
		if morale_key in blocked:
			continue

		# Gate unités manquantes :
		# Si le choix nécessite des archers (type 2) et qu'il n'en reste plus
		var needs_archers := false
		for g: Dictionary in tactic.get("groups", []):
			if 2 in g.get("types", []):
				needs_archers = true
		if needs_archers and GameConstants.UnitType.ARCHER not in alive_types:
			continue

		var entry := _build_entry(id, tactic, map_id, units, morale_key, situation, faction_data)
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
		faction_id: String,
		morale: float,
		situation: Dictionary) -> Array[Dictionary]:

	var faction_data: Dictionary = _get_faction_data(faction_id)
	var dom: String = _faction_dominant(faction_id)
	return generate(map_id, units, dom, morale, situation, faction_data, false)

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
