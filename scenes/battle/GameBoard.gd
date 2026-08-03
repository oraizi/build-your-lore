class_name GameBoard
extends Node3D

@onready var grid_root:  Node3D   = $Grid
@onready var units_root: Node3D   = $Units
@onready var camera:     Camera3D = $Camera3D

var unit_nodes:    Dictionary = {}   # unit_id → Node3D
var preview_nodes: Array      = []   # MeshInstance3D de prévisualisation

var _map_id: String = ""

func _ready() -> void:
	_setup_lighting()
	_setup_camera()

func init_board(map_id: String, p_units: Array, o_units: Array) -> void:
	_map_id = map_id
	_build_grid()
	_spawn_units(p_units, true)
	_spawn_units(o_units, false)

# ── Prévisualisation du mouvement ─────────────────────────────────
# Affiche les cases de destination en surbrillance translucide.
func show_preview(choice: Dictionary, units: Array, is_player: bool) -> void:
	clear_preview()
	var y_dir: int = 1 if is_player else -1
	var groups: Array = choice.get("groups", [])

	for u: Dictionary in units:
		if not bool(u.get("alive", false)):
			continue
		var utype: int = int(u.get("type", 0))
		for group: Dictionary in groups:
			if utype in (group.get("types", []) as Array):
				var dx: int = int(group.get("dx", 0))
				var dy: int = int(group.get("dy", 0))
				var dest_col := clampi(int(u.get("col", 0)) + dx, 0, GameConstants.GRID_COLS - 1)
				var dest_row := clampi(int(u.get("row", 0)) + dy * y_dir, 0, GameConstants.GRID_ROWS - 1)
				_place_preview_tile(dest_col, dest_row)
				break

func clear_preview() -> void:
	for n: Node3D in preview_nodes:
		if is_instance_valid(n):
			n.queue_free()
	preview_nodes.clear()

func _place_preview_tile(col: int, row: int) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(GameConstants.CELL_SIZE - 0.1, 0.06, GameConstants.CELL_SIZE - 0.1)
	mi.mesh  = box
	mi.position = Vector3(
		float(col) * GameConstants.CELL_SIZE,
		0.14,
		float(row) * GameConstants.CELL_SIZE)
	var mat := StandardMaterial3D.new()
	mat.albedo_color    = Color(1.0, 0.9, 0.2, 0.55)
	mat.transparency    = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode    = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	add_child(mi)
	preview_nodes.append(mi)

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
					0.3,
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
	root.position = Vector3(
		float(int(u.get("col", 0))) * GameConstants.CELL_SIZE,
		0.3,
		float(int(u.get("row", 0))) * GameConstants.CELL_SIZE)

	var faction: String = str(u.get("faction", "lizards"))
	var color: Color = GameConstants.FACTION_COLORS.get(faction, Color.WHITE) if is_player \
	                 else GameConstants.FACTION_COLORS_OPP.get(faction, Color.GRAY)

	var utype: int = int(u.get("type", GameConstants.UnitType.PAWN))
	var scale_factor: float
	match utype:
		GameConstants.UnitType.LEADER: scale_factor = 1.4
		GameConstants.UnitType.TANK:   scale_factor = 1.2
		GameConstants.UnitType.HEALER: scale_factor = 0.85
		_:                             scale_factor = 1.0

	var mi  := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.3 * scale_factor
	cap.height = 0.7 * scale_factor
	mi.mesh    = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.35 * scale_factor, 0.0)
	root.add_child(mi)
	return root

# ── Caméra & éclairage ─────────────────────────────────────────────
func _setup_camera() -> void:
	camera.position         = Vector3(9.0, 26.0, 40.0)
	camera.rotation_degrees = Vector3(-44.0, 0.0, 0.0)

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
