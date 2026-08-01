class_name GameConstants
extends RefCounted

enum UnitType    { LEADER = 0, TANK = 1, ARCHER = 2, HEALER = 3, PAWN = 4 }
enum TerrainType { PLAIN  = 0, FOREST = 1, MOUNTAIN = 2, RIVER = 3 }

const GRID_COLS: int   = 10
const GRID_ROWS: int   = 14
const CELL_SIZE: float = 2.0

const TERRAIN_BONUS: Dictionary = {
	0: 0.0,   # PLAIN
	1: 0.2,   # FOREST
	2: 0.3,   # MOUNTAIN
	3: -0.1,  # RIVER
}

# [col, row, terrain_type]  — board is 10 cols (0-9) × 14 rows (0-13)
const TERRAIN_MAP: Array = [
	# Forests — four corners
	[0,1,1],[1,2,1],
	[8,1,1],[9,2,1],
	[0,11,1],[1,10,1],
	[8,11,1],[9,10,1],
	# Forests — center cluster
	[4,5,1],[5,6,1],[6,5,1],
	# Mountains — two ridge pairs (upper + lower neutral zone)
	[2,4,2],[3,4,2],[2,5,2],
	[6,4,2],[7,4,2],[7,5,2],
	[2,8,2],[3,9,2],[3,8,2],
	[6,8,2],[7,9,2],[7,8,2],
	# River — mid-board band with gap at col 5
	[1,6,3],[2,7,3],[3,7,3],[4,6,3],
	[6,7,3],[7,6,3],[8,7,3],
]

const FACTION_COLORS: Dictionary = {
	"lizards": Color(0.133, 0.773, 0.369),
	"egypt":   Color(0.961, 0.620, 0.043),
}

const FACTION_DARK: Dictionary = {
	"lizards": Color(0.078, 0.325, 0.173),
	"egypt":   Color(0.471, 0.208, 0.059),
}

const MOVE_VECTORS: Dictionary = {
	"offensive": {"dx": 0, "dy": -2},
	"tactical":  {"dx": 0, "dy": -1},
	"defensive": {"dx": 0, "dy":  0},
}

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

static func get_terrain_at(col: int, row: int) -> int:
	for entry: Array in TERRAIN_MAP:
		if entry[0] == col and entry[1] == row:
			return entry[2]
	return TerrainType.PLAIN
