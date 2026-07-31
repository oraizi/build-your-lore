extends Node
class_name GameData

# Grid dimensions
const GRID_COLS := 11
const GRID_ROWS := 10
const CELL_SIZE := 1.5  # world units per cell

# Unit types
enum UnitType { LEADER, TANK, ARCHER, HEALER, PAWN }

# Terrain types
enum TerrainType { PLAIN, FOREST, MOUNTAIN, RIVER }

# Type advantage table: attacker -> defender -> multiplier
const TYPE_ADV := {
	UnitType.TANK:   { UnitType.PAWN: 2.0,  UnitType.ARCHER: 0.5 },
	UnitType.ARCHER: { UnitType.PAWN: 1.5,  UnitType.TANK: 0.3 },
	UnitType.LEADER: { UnitType.PAWN: 1.8 },
	UnitType.HEALER: {},
	UnitType.PAWN:   {},
}

# Terrain bonus when unit is on that terrain
const TERRAIN_BONUS := {
	TerrainType.FOREST:   0.2,
	TerrainType.MOUNTAIN: 0.3,
	TerrainType.RIVER:    -0.1,
	TerrainType.PLAIN:    0.0,
}

# Terrain grid [col, row] -> TerrainType
const TERRAIN_MAP := [
	[1,2,TerrainType.FOREST], [2,2,TerrainType.FOREST],
	[8,7,TerrainType.FOREST], [9,7,TerrainType.FOREST],
	[1,7,TerrainType.FOREST], [2,7,TerrainType.FOREST],
	[8,2,TerrainType.FOREST], [9,2,TerrainType.FOREST],
	[4,3,TerrainType.MOUNTAIN],[6,3,TerrainType.MOUNTAIN],
	[4,6,TerrainType.MOUNTAIN],[6,6,TerrainType.MOUNTAIN],
	[5,4,TerrainType.MOUNTAIN],[5,5,TerrainType.MOUNTAIN],
	[3,4,TerrainType.RIVER],[4,4,TerrainType.RIVER],
	[6,5,TerrainType.RIVER],[7,5,TerrainType.RIVER],
]

# Faction colors
const FACTION_COLORS := {
	"lizards": Color(0.133, 0.773, 0.369),
	"egypt":   Color(0.961, 0.620, 0.043),
}

const FACTION_DARK := {
	"lizards": Color(0.078, 0.325, 0.173),
	"egypt":   Color(0.471, 0.208, 0.059),
}

# Choice move vectors per type [dx, dy]
const MOVE_VECTORS := {
	"offensive": {"dx": 0, "dy": -2},
	"tactical":  {"dx": 0, "dy": -1},
	"defensive": {"dx": 0, "dy":  0},
}

const DECISION_BONUS := {
	"offensive": 1.1,
	"tactical":  1.0,
	"defensive": 0.9,
}

func get_terrain_at(col: int, row: int) -> TerrainType:
	for entry in TERRAIN_MAP:
		if entry[0] == col and entry[1] == row:
			return entry[2]
	return TerrainType.PLAIN
