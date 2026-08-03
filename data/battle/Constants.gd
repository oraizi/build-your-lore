class_name GameConstants
extends RefCounted

enum UnitType    { LEADER = 0, TANK = 1, ARCHER = 2, HEALER = 3, PAWN = 4 }
enum TerrainType { PLAIN = 0, FOREST = 1, MOUNTAIN = 2, RIVER = 3 }
enum MoralState  { CONFIDENT = 0, STABLE = 1, SHAKEN = 2, DESPERATE = 3 }
enum GamePhase   { EARLY = 0, MID = 1, LATE = 2 }

const GRID_COLS:  int   = 10
const GRID_ROWS:  int   = 14
const CELL_SIZE:  float = 2.0

const MORAL_START:    float = 50.0
const MORAL_MAX:      float = 100.0
const MORAL_MIN:      float = 0.0
const LEADER_BOOST:   float = 10.0   # intervention du leader

const DECISION_BONUS: Dictionary = {
	"offensive": 1.1,
	"tactical":  1.0,
	"defensive": 0.9,
}

const TYPE_ADV: Dictionary = {
	UnitType.TANK:   {UnitType.PAWN: 2.0, UnitType.ARCHER: 0.5},
	UnitType.ARCHER: {UnitType.PAWN: 1.5, UnitType.TANK:   0.3},
	UnitType.LEADER: {UnitType.PAWN: 1.8},
}

const TERRAIN_BONUS: Dictionary = {
	TerrainType.PLAIN:    0.0,
	TerrainType.FOREST:   0.2,
	TerrainType.MOUNTAIN: 0.3,
	TerrainType.RIVER:   -0.1,
}

# ── 5 cartes symétriques ───────────────────────────────────────────
# Format : [col, row, terrain_type]
# Symétrie verticale : terrain à row r ↔ row (GRID_ROWS-1-r)

const MAPS: Dictionary = {

	# ── Plaine Ouverte ─────────────────────────────────────────────
	# Combat frontal direct, peu de couvert. Favorise la tactique pure.
	"plaine": [
		# Forêts de coin
		[0,1,1],[1,2,1],[8,1,1],[9,2,1],
		[0,11,1],[1,11,1],[8,11,1],[9,11,1],
		# Petit cluster central
		[4,5,1],[5,6,1],[4,8,1],[5,7,1],
		# Rivière centrale avec brèche (cols 4-5)
		[0,6,3],[1,6,3],[2,6,3],[3,6,3],
		[6,7,3],[7,7,3],[8,7,3],[9,7,3],
		# Rochers de flanc
		[0,6,2],[9,6,2],[0,7,2],[9,7,2],
	],

	# ── Les Gorges ─────────────────────────────────────────────────
	# Couloir central étroit. Rivière de traversée obligatoire.
	# Favorise les tanks et la défense de ligne.
	"gorges": [
		# Murs de montagne sur les flancs
		[0,3,2],[0,4,2],[0,5,2],[0,6,2],[0,7,2],[0,8,2],[0,9,2],[0,10,2],
		[9,3,2],[9,4,2],[9,5,2],[9,6,2],[9,7,2],[9,8,2],[9,9,2],[9,10,2],
		[1,4,2],[1,5,2],[1,6,2],[1,7,2],[1,8,2],[1,9,2],
		[8,4,2],[8,5,2],[8,6,2],[8,7,2],[8,8,2],[8,9,2],
		# Rivière de traversée centrale
		[2,6,3],[3,6,3],[4,6,3],[5,6,3],[6,6,3],[7,6,3],
		[2,7,3],[3,7,3],[4,7,3],[5,7,3],[6,7,3],[7,7,3],
		# Couvert dans le corridor
		[2,5,1],[7,5,1],[2,8,1],[7,8,1],
		[3,4,1],[6,4,1],[3,9,1],[6,9,1],
	],

	# ── La Forêt Profonde ──────────────────────────────────────────
	# Centre très couvert. Réduit l'efficacité des archers.
	# Favorise les embuscades et les flancs.
	"foret": [
		# Dense forêt centrale
		[2,4,1],[3,4,1],[4,4,1],[5,4,1],[6,4,1],[7,4,1],
		[2,5,1],[3,5,1],[4,5,1],[5,5,1],[6,5,1],[7,5,1],
		[3,6,1],[4,6,1],[5,6,1],[6,6,1],
		[3,7,1],[4,7,1],[5,7,1],[6,7,1],
		[2,8,1],[3,8,1],[4,8,1],[5,8,1],[6,8,1],[7,8,1],
		[2,9,1],[3,9,1],[4,9,1],[5,9,1],[6,9,1],[7,9,1],
		# Forêts de coin
		[0,1,1],[1,1,1],[8,1,1],[9,1,1],
		[0,12,1],[1,12,1],[8,12,1],[9,12,1],
		# Rochers de flanc (seuls passages ouverts)
		[0,6,2],[9,6,2],[0,7,2],[9,7,2],
	],

	# ── Le Delta Fluvial ──────────────────────────────────────────
	# Deux bras de rivière créent des îlots centraux.
	# Multiples points de traversée — navigation complexe.
	"delta": [
		# Bras de rivière gauche
		[1,5,3],[2,5,3],[1,6,3],[2,6,3],
		[1,7,3],[2,7,3],[1,8,3],[2,8,3],
		# Bras de rivière droit
		[7,5,3],[8,5,3],[7,6,3],[8,6,3],
		[7,7,3],[8,7,3],[7,8,3],[8,8,3],
		# Îlots centraux (forêt sur terrain surélevé)
		[3,6,1],[4,6,1],[5,6,1],[6,6,1],
		[3,7,1],[4,7,1],[5,7,1],[6,7,1],
		# Hauteurs sur les îlots
		[4,5,2],[5,5,2],[4,8,2],[5,8,2],
		# Couvert de coin
		[0,3,1],[0,4,1],[9,3,1],[9,4,1],
		[0,9,1],[0,10,1],[9,9,1],[9,10,1],
	],

	# ── Les Hauteurs Brisées ───────────────────────────────────────
	# Montagnes dispersées partout. Paradis des archers.
	# Rivière centrale limitée. Contrôle des hauteurs = victoire.
	"hauteurs": [
		# Montagnes dispersées (symétrie verticale)
		[2,3,2],[3,3,2],[6,3,2],[7,3,2],
		[1,4,2],[4,4,2],[5,4,2],[8,4,2],
		[0,5,2],[3,5,2],[6,5,2],[9,5,2],
		[0,8,2],[3,8,2],[6,8,2],[9,8,2],
		[1,9,2],[4,9,2],[5,9,2],[8,9,2],
		[2,10,2],[3,10,2],[6,10,2],[7,10,2],
		# Petite rivière centrale
		[4,6,3],[5,6,3],[4,7,3],[5,7,3],
		# Couvert de coin
		[0,2,1],[9,2,1],[0,11,1],[9,11,1],
		[1,3,1],[8,3,1],[1,10,1],[8,10,1],
	],
}

const MAP_IDS: Array = ["plaine", "gorges", "foret", "delta", "hauteurs"]

const FACTION_COLORS: Dictionary = {
	"lizards": Color(0.133, 0.773, 0.369),
	"egypt":   Color(0.961, 0.620, 0.043),
	"angels":  Color(0.95,  0.95,  1.0),
	"robots":  Color(0.6,   0.6,   0.8),
}

const FACTION_COLORS_OPP: Dictionary = {
	"lizards": Color(0.078, 0.325, 0.173),
	"egypt":   Color(0.471, 0.208, 0.059),
	"angels":  Color(0.4,   0.4,   0.7),
	"robots":  Color(0.2,   0.2,   0.35),
}

const FACTION_LABELS: Dictionary = {
	"lizards": "Armée des Lézards",
	"egypt":   "Armée d'Égypte",
	"angels":  "Armée des Anges",
	"robots":  "Armée des Samouraïs Mécaniques",
}

const MAP_LABELS: Dictionary = {
	"plaine":   "La Plaine Ouverte",
	"gorges":   "Les Gorges",
	"foret":    "La Forêt Profonde",
	"delta":    "Le Delta Fluvial",
	"hauteurs": "Les Hauteurs Brisées",
}

# ── Utilitaires ────────────────────────────────────────────────────
static func get_terrain_at(map_id: String, col: int, row: int) -> int:
	var terrain_map: Array = MAPS.get(map_id, [])
	for entry: Array in terrain_map:
		if entry[0] == col and entry[1] == row:
			return entry[2]
	return TerrainType.PLAIN

static func random_map() -> String:
	return MAP_IDS[randi() % MAP_IDS.size()]

static func get_moral_state(morale: float) -> int:
	if morale >= 75.0: return MoralState.CONFIDENT
	if morale >= 50.0: return MoralState.STABLE
	if morale >= 25.0: return MoralState.SHAKEN
	return MoralState.DESPERATE

static func get_moral_state_key(morale: float) -> String:
	match get_moral_state(morale):
		MoralState.CONFIDENT: return "confident"
		MoralState.STABLE:    return "stable"
		MoralState.SHAKEN:    return "shaken"
	return "desperate"

static func get_game_phase(turn: int) -> int:
	if turn <= 4:  return GamePhase.EARLY
	if turn <= 10: return GamePhase.MID
	return GamePhase.LATE
