class_name GameBoard
extends Node3D

@onready var grid_root:  Node3D   = $Grid
@onready var units_root: Node3D   = $Units
@onready var camera:     Camera3D = $Camera3D

var unit_nodes: Dictionary = {}   # unit_id → Node3D

var _map_id: String = ""

func _ready() -> void:
	_setup_lighting()
	_setup_camera()

func init_board(map_id: String, p_units: Array, o_units: Array) -> void:
	_map_id = map_id
	_build_grid()
	_spawn_units(p_units, true)
	_spawn_units(o_units, false)


# ── Mise à jour des positions d'unités ────────────────────────────
func update_units(p_units: Array, o_units: Array) -> void:
	for u: Dictionary in p_units + o_units:
		var nid: String = str(u.get("id", ""))
		if unit_nodes.has(nid):
			var node: Node3D = unit_nodes[nid]
			if bool(u.get("alive", false)):
				node.visible = true
				var target := Vector3(
					float(int(u.get("col", 0))) * GameConstants.CELL_SIZE,
					0.07,
					float(int(u.get("row", 0))) * GameConstants.CELL_SIZE)
				var tw := create_tween()
				tw.tween_property(node, "position", target, 0.4).set_trans(Tween.TRANS_QUAD)
			else:
				node.visible = false

# ── Construction de la grille ─────────────────────────────────────
func _build_grid() -> void:
	for row: int in range(GameConstants.GRID_ROWS):
		for col: int in range(GameConstants.GRID_COLS):
			grid_root.add_child(_make_tile(col, row))

func _make_tile(col: int, row: int) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(float(col) * GameConstants.CELL_SIZE, 0.0, float(row) * GameConstants.CELL_SIZE)

	var terrain: int    = GameConstants.get_terrain_at(_map_id, col, row)
	var mat := StandardMaterial3D.new()
	var tile_h: float = 0.12
	var tile_y: float = 0.0

	match terrain:
		GameConstants.TerrainType.FOREST:
			mat.albedo_color = Color(0.08, 0.28, 0.10)
			mat.roughness    = 0.92
		GameConstants.TerrainType.MOUNTAIN:
			mat.albedo_color = Color(0.42, 0.36, 0.28)
			mat.roughness    = 0.96
			tile_h = 0.38
			tile_y = 0.13
		GameConstants.TerrainType.RIVER:
			mat.albedo_color        = Color(0.10, 0.22, 0.68)
			mat.roughness           = 0.10
			mat.metallic            = 0.45
			mat.emission_enabled    = true
			mat.emission            = Color(0.05, 0.14, 0.58) * 0.28
		_:
			var even: bool = (col + row) % 2 == 0
			mat.albedo_color = Color(0.17, 0.17, 0.22) if even else Color(0.21, 0.21, 0.27)
			mat.roughness    = 0.85

	var mi  := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size     = Vector3(GameConstants.CELL_SIZE - 0.06, tile_h, GameConstants.CELL_SIZE - 0.06)
	mi.mesh      = box
	mi.position  = Vector3(0.0, tile_y, 0.0)
	mi.material_override = mat
	root.add_child(mi)
	return root

# ── Spawn des unités ───────────────────────────────────────────────
func _spawn_units(units: Array, is_player: bool) -> void:
	for u: Dictionary in units:
		if not bool(u.get("alive", false)):
			continue
		var node := _make_unit_node(u, is_player)
		units_root.add_child(node)
		unit_nodes[str(u.get("id", ""))] = node

func _make_unit_node(u: Dictionary, is_player: bool) -> Node3D:
	var root := Node3D.new()
	# Positionné juste au-dessus de la surface de la tuile (top tuile = +0.06)
	root.position = Vector3(
		float(int(u.get("col", 0))) * GameConstants.CELL_SIZE,
		0.07,
		float(int(u.get("row", 0))) * GameConstants.CELL_SIZE)

	var faction: String = str(u.get("faction", "lizards"))
	var color: Color = GameConstants.FACTION_COLORS.get(faction, Color.WHITE) if is_player \
	                 else GameConstants.FACTION_COLORS_OPP.get(faction, Color.GRAY)

	var utype: int = int(u.get("type", GameConstants.UnitType.PAWN))
	var sf: float  # scale factor
	match utype:
		GameConstants.UnitType.LEADER: sf = 1.4
		GameConstants.UnitType.TANK:   sf = 1.2
		GameConstants.UnitType.HEALER: sf = 0.85
		_:                             sf = 1.0

	# Disque de base — marqueur au sol, toujours visible depuis le dessus
	var base_mi  := MeshInstance3D.new()
	var base_cyl := CylinderMesh.new()
	base_cyl.top_radius    = 0.62 * sf
	base_cyl.bottom_radius = 0.62 * sf
	base_cyl.height        = 0.04
	base_mi.mesh = base_cyl
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color    = color
	base_mat.emission_enabled = true
	base_mat.emission        = color * 0.55
	base_mi.material_override = base_mat
	base_mi.position = Vector3(0.0, 0.02, 0.0)
	root.add_child(base_mi)

	# Corps capsule — visible en perspective
	var mi  := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.55 * sf
	cap.height = 1.6  * sf
	mi.mesh    = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color     = color
	mat.emission_enabled = true
	mat.emission         = color * 0.30
	mat.roughness        = 0.65
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.80 * sf, 0.0)
	root.add_child(mi)

	return root

# ── Caméra & éclairage ─────────────────────────────────────────────
func _setup_camera() -> void:
	# Vue tactique d'ensemble : le panel HUD couvre 400/1280 px en bas.
	# Caméra centrée sur Z=52 (milieu de la plage Z visible [2, 103]) :
	# à y=880 (bord panel) on voit exactement Z≈72 (bord joueur).
	camera.fov              = 73.0
	camera.rotation_degrees = Vector3(-78.0, 0.0, 0.0)
	camera.position         = Vector3(17.0, 67.0, 67.0)

func _setup_lighting() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	light.light_energy     = 1.15
	light.light_color      = Color(1.0, 0.95, 0.88)
	light.shadow_enabled   = true
	add_child(light)

	var env_node := WorldEnvironment.new()
	var env      := Environment.new()
	env.background_mode  = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.055, 0.10)
	env.ambient_light_color  = Color(0.25, 0.26, 0.36)
	env.ambient_light_energy = 0.65
	env_node.environment = env
	add_child(env_node)
