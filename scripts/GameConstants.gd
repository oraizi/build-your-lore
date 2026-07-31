class_name GameConstants
extends RefCounted

enum UnitType    { LEADER = 0, TANK = 1, ARCHER = 2, HEALER = 3, PAWN = 4 }
enum TerrainType { PLAIN  = 0, FOREST = 1, MOUNTAIN = 2, RIVER = 3 }

const GRID_COLS: int   = 11
const GRID_ROWS: int   = 10
const CELL_SIZE: float = 1.5

const TERRAIN_BONUS: Dictionary = {
	0: 0.0,   # PLAIN
	1: 0.2,   # FOREST
	2: 0.3,   # MOUNTAIN
	3: -0.1,  # RIVER
}

const TERRAIN_MAP: Array = [
	[1,2,1],[2,2,1],[8,7,1],[9,7,1],[1,7,1],[2,7,1],[8,2,1],[9,2,1],
	[4,3,2],[6,3,2],[4,6,2],[6,6,2],[5,4,2],[5,5,2],
	[3,4,3],[4,4,3],[6,5,3],[7,5,3],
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

# [attacker_type][defender_type] = multiplier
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
