class_name GameConstants
extends RefCounted

enum UnitType    { LEADER = 0, TANK = 1, ARCHER = 2, HEALER = 3, PAWN = 4 }
enum TerrainType { PLAIN  = 0, FOREST = 1, MOUNTAIN = 2, RIVER = 3 }

const GRID_COLS: int   = 16
const GRID_ROWS: int   = 14
const CELL_SIZE: float = 2.0

const TERRAIN_BONUS: Dictionary = {
	0: 0.0,   # PLAIN
	1: 0.2,   # FOREST
	2: 0.3,   # MOUNTAIN
	3: -0.1,  # RIVER
}

# [col, row, terrain_type]
const TERRAIN_MAP: Array = [
	# Forests — four corner clusters + center scatter
	[1,2,1],[2,3,1],[3,2,1],
	[12,2,1],[13,3,1],[14,2,1],
	[1,11,1],[2,10,1],[3,11,1],
	[12,11,1],[13,10,1],[14,11,1],
	[7,5,1],[8,6,1],[9,5,1],
	[6,8,1],[9,8,1],
	# Mountains — two diagonal ridges
	[4,4,2],[5,5,2],[6,4,2],
	[10,4,2],[11,5,2],[10,5,2],
	[4,9,2],[5,8,2],[6,9,2],
	[10,9,2],[11,8,2],[10,8,2],
	# River — broken horizontal band across mid-board
	[2,6,3],[3,6,3],[4,6,3],[5,7,3],[6,7,3],[7,7,3],
	[9,6,3],[10,6,3],[11,6,3],[12,7,3],[13,7,3],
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
