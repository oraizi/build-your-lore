extends Node

# Unit type constants (mirrors GameConstants.UnitType)
# LEADER=0  TANK=1  ARCHER=2  HEALER=3  PAWN=4
# Terrain constants (mirrors GameConstants.TerrainType)
# PLAIN=0  FOREST=1  MOUNTAIN=2  RIVER=3

const POOL: Array = [
	# ── OFFENSIVE ──────────────────────────────────────────────────────
	{
		"id": "full_assault", "type": "offensive",
		"label": "⚔ Assaut total",
		"narrative": "Toutes les lignes avancent. La victoire ou le chaos — il n'y a pas de milieu.",
		"groups": [
			{"types": [4],    "dx":  0, "dy": -2},
			{"types": [1, 2], "dx":  0, "dy": -1},
			{"types": [3, 0], "dx":  0, "dy":  0},
		],
		"terrain_req": -1,
		"weights": {"impitoyable": 3, "arrogant": 2, "honorable": 1, "humble": 0},
		"morale_mod": 8.0,
	},
	{
		"id": "left_flank", "type": "offensive",
		"label": "⚔ Débordement gauche",
		"narrative": "Les Fantassins percent le flanc gauche. Les Archers couvrent le centre. Les Chars suivent.",
		"groups": [
			{"types": [4], "dx": -3, "dy": -2},
			{"types": [1], "dx": -2, "dy": -1},
			{"types": [2], "dx":  0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"terrain_req": -1,
		"weights": {"arrogant": 3, "impitoyable": 2, "honorable": 1, "humble": 1},
		"morale_mod": 6.0,
	},
	{
		"id": "right_flank", "type": "offensive",
		"label": "⚔ Débordement droit",
		"narrative": "Les Chars fracturent le flanc droit. Les Fantassins ouvrent la voie dans la brèche.",
		"groups": [
			{"types": [4], "dx": 3, "dy": -2},
			{"types": [1], "dx": 2, "dy": -1},
			{"types": [2], "dx": 0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"terrain_req": -1,
		"weights": {"arrogant": 3, "impitoyable": 2, "honorable": 1, "humble": 1},
		"morale_mod": 6.0,
	},
	# ── TACTICAL ───────────────────────────────────────────────────────
	{
		"id": "pincer", "type": "tactical",
		"label": "⚡ Tenaille",
		"narrative": "Fantassins à gauche, Chars à droite. Les Archers au centre font la jonction.",
		"groups": [
			{"types": [4], "dx": -3, "dy": -1},
			{"types": [1], "dx":  3, "dy": -1},
			{"types": [2], "dx":  0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"terrain_req": -1,
		"weights": {"humble": 3, "honorable": 2, "arrogant": 2, "impitoyable": 1},
		"morale_mod": 7.0,
	},
	{
		"id": "hold_line", "type": "tactical",
		"label": "⚡ Tenir la ligne",
		"narrative": "Fantassins et Chars tiennent. Les Archers avancent pour presser l'ennemi à distance.",
		"groups": [
			{"types": [4, 1], "dx": 0, "dy":  0},
			{"types": [2],    "dx": 0, "dy": -1},
			{"types": [3],    "dx": 0, "dy": -1},
			{"types": [0],    "dx": 0, "dy":  0},
		],
		"terrain_req": -1,
		"weights": {"honorable": 3, "humble": 2, "arrogant": 1, "impitoyable": 0},
		"morale_mod": 3.0,
	},
	{
		"id": "archers_cover", "type": "tactical",
		"label": "⚡ Couverture de tir",
		"narrative": "Les Fantassins avancent sous couverture de tir. Les Archers et Chars progressent en soutien.",
		"groups": [
			{"types": [4], "dx":  0, "dy": -2},
			{"types": [2], "dx":  1, "dy": -1},
			{"types": [1], "dx": -1, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"terrain_req": -1,
		"weights": {"humble": 3, "honorable": 2, "arrogant": 1, "impitoyable": 1},
		"morale_mod": 5.0,
	},
	# ── DEFENSIVE ──────────────────────────────────────────────────────
	{
		"id": "retreat_heal", "type": "defensive",
		"label": "🛡 Repli et soins",
		"narrative": "Les Fantassins reculent. Les Guérisseurs avancent pour soigner les blessés. Regroupement.",
		"groups": [
			{"types": [4], "dx": 0, "dy":  1},
			{"types": [1], "dx": 0, "dy":  0},
			{"types": [2], "dx": 0, "dy":  0},
			{"types": [3], "dx": 0, "dy": -1},
			{"types": [0], "dx": 0, "dy":  0},
		],
		"terrain_req": -1,
		"weights": {"humble": 3, "honorable": 1, "arrogant": 0, "impitoyable": 0},
		"morale_mod": -2.0,
	},
	{
		"id": "consolidate", "type": "defensive",
		"label": "🛡 Consolider les rangs",
		"narrative": "Tout le monde resserré. Les Guérisseurs au front. Attendez le bon moment.",
		"groups": [
			{"types": [4, 1], "dx": 0, "dy":  0},
			{"types": [2],    "dx": 0, "dy":  0},
			{"types": [3],    "dx": 0, "dy": -1},
			{"types": [0],    "dx": 0, "dy":  0},
		],
		"terrain_req": -1,
		"weights": {"humble": 3, "honorable": 2, "arrogant": 0, "impitoyable": 0},
		"morale_mod": 2.0,
	},
	# ── TERRAIN-GATED ──────────────────────────────────────────────────
	{
		"id": "forest_ambush", "type": "tactical",
		"label": "⚡ Embuscade en forêt",
		"narrative": "Dissimulons les Fantassins dans le couvert. Que l'ennemi s'avance — frappons au bon moment.",
		"groups": [
			{"types": [4], "dx": -2, "dy": -2},
			{"types": [2], "dx": -1, "dy": -1},
			{"types": [1, 3, 0], "dx": 0, "dy": 0},
		],
		"terrain_req": 1,
		"weights": {"humble": 3, "honorable": 2, "impitoyable": 1, "arrogant": 0},
		"morale_mod": 12.0,
	},
	{
		"id": "river_hold", "type": "defensive",
		"label": "🛡 Défense de la rivière",
		"narrative": "Les Chars occupent la ligne de rivière. Aucun passage. Les Archers couvrent les flancs.",
		"groups": [
			{"types": [1], "dx": 0, "dy": -2},
			{"types": [2], "dx": 0, "dy": -1},
			{"types": [4, 3, 0], "dx": 0, "dy": 0},
		],
		"terrain_req": 3,
		"weights": {"honorable": 3, "humble": 2, "impitoyable": 1, "arrogant": 0},
		"morale_mod": 9.0,
	},
	{
		"id": "mountain_position", "type": "offensive",
		"label": "⚔ Prise des hauteurs",
		"narrative": "Occuper les collines en premier. L'avantage du terrain vaut mieux qu'une charge frontale.",
		"groups": [
			{"types": [4], "dx":  2, "dy": -1},
			{"types": [1], "dx": -2, "dy": -1},
			{"types": [2], "dx":  0, "dy": -1},
			{"types": [3, 0], "dx": 0, "dy": 0},
		],
		"terrain_req": 2,
		"weights": {"humble": 3, "honorable": 2, "arrogant": 1, "impitoyable": 0},
		"morale_mod": 10.0,
	},
]

func generate(units: Array[Dictionary], dom_trait: String, _morale: float) -> Array[Dictionary]:
	var available_terrain: Array[int] = _terrain_near_front(units)

	var off_pool: Array[Dictionary] = []
	var tac_pool: Array[Dictionary] = []
	var def_pool: Array[Dictionary] = []

	for choice: Dictionary in POOL:
		var req: int = int(choice.get("terrain_req", -1))
		if req != -1 and req not in available_terrain:
			continue
		match str(choice.get("type", "")):
			"offensive": off_pool.append(choice)
			"tactical":  tac_pool.append(choice)
			"defensive": def_pool.append(choice)

	var result: Array[Dictionary] = []
	result.append(_pick_weighted(off_pool, dom_trait))
	result.append(_pick_weighted(tac_pool, dom_trait))
	result.append(_pick_weighted(def_pool, dom_trait))
	return result

func _pick_weighted(pool: Array[Dictionary], dom: String) -> Dictionary:
	if pool.is_empty():
		return {
			"id": "hold", "type": "tactical",
			"label": "⚡ Tenir la position",
			"narrative": "Maintenez vos positions. Attendez l'opportunité.",
			"groups": [{"types": [0, 1, 2, 3, 4], "dx": 0, "dy": 0}],
			"terrain_req": -1, "weights": {}, "morale_mod": 0.0,
		}

	var total: float = 0.0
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

func _terrain_near_front(units: Array[Dictionary]) -> Array[int]:
	var min_row: int = GameConstants.GRID_ROWS
	for u: Dictionary in units:
		if bool(u.get("alive", false)):
			min_row = mini(min_row, int(u.get("row", GameConstants.GRID_ROWS)))
	if min_row == GameConstants.GRID_ROWS:
		min_row = 7

	var types: Array[int] = []
	var row_start: int = maxi(0, min_row - 3)
	var row_end: int   = mini(GameConstants.GRID_ROWS, min_row + 2)
	for row: int in range(row_start, row_end):
		for col: int in range(GameConstants.GRID_COLS):
			var t: int = GameConstants.get_terrain_at(col, row)
			if t != GameConstants.TerrainType.PLAIN and t not in types:
				types.append(t)
	return types
