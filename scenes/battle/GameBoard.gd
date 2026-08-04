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

# ── Prévisualisation mobile — 3 choix affichés simultanément ────────
# Appelé dès que les choix sont prêts (pas de hover — mobile touch).
# Choix A (offensif) = rouge, B (tactique) = jaune, C (défensif) = bleu.

const _PREVIEW_COLORS: Array = [
	Color(0.95, 0.28, 0.28, 0.65),
	Color(1.00, 0.85, 0.18, 0.65),
	Color(0.28, 0.50, 1.00, 0.65),
]

func show_all_previews(choices: Array, units: Array) -> void:
	clear_preview()
	for i: int in range(choices.size()):
		var color: Color = _PREVIEW_COLORS[i] if i < _PREVIEW_COLORS.size() else Color(1, 1, 1, 0.5)
		_show_choice_preview(choices[i], units, color)

func _show_choice_preview(choice: Dictionary, units: Array, color: Color) -> void:
	var groups: Array = choice.get("groups", [])
	for u: Dictionary in units:
		if not bool(u.get("alive", false)):
			continue
		var utype: int   = int(u.get("type", 0))
		var from_col: int = int(u.get("col", 0))
		var from_row: int = int(u.get("row", 0))
		for group: Dictionary in groups:
			if utype in (group.get("types", []) as Array):
				var dest_col := clampi(from_col + int(group.get("dx", 0)), 0, GameConstants.GRID_COLS - 1)
				var dest_row := clampi(from_row + int(group.get("dy", 0)), 0, GameConstants.GRID_ROWS - 1)
				_place_dest_tile(dest_col, dest_row, color)
				if from_col != dest_col or from_row != dest_row:
					_place_arrow(from_col, from_row, dest_col, dest_row, color)
				break

func clear_preview() -> void:
	for n: Node3D in preview_nodes:
		if is_instance_valid(n):
			n.queue_free()
	preview_nodes.clear()

func _place_dest_tile(col: int, row: int, color: Color) -> void:
	var mi  := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size    = Vector3(GameConstants.CELL_SIZE - 0.1, 0.06, GameConstants.CELL_SIZE - 0.1)
	mi.mesh     = box
	mi.position = Vector3(float(col) * GameConstants.CELL_SIZE, 0.14, float(row) * GameConstants.CELL_SIZE)
	_apply_preview_mat(mi, color)
	add_child(mi)
	preview_nodes.append(mi)

func _place_arrow(from_col: int, from_row: int, to_col: int, to_row: int, color: Color) -> void:
	var cs: float = GameConstants.CELL_SIZE
	var fp := Vector3(float(from_col) * cs, 0.18, float(from_row) * cs)
	var tp := Vector3(float(to_col)   * cs, 0.18, float(to_row)   * cs)
	var diff := tp - fp
	if diff.length_squared() < 0.01:
		return
	var length := diff.length()
	var dir    := diff.normalized()
	# Vecteur perpendiculaire dans le plan XZ
	var right  := Vector3(dir.z, 0.0, -dir.x)

	# Tige de la flèche
	var shaft      := MeshInstance3D.new()
	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(0.10, 0.07, length * 0.72)
	shaft.mesh      = shaft_mesh
	shaft.position  = fp + diff * 0.36
	shaft.basis     = Basis(right, Vector3.UP, dir)
	_apply_preview_mat(shaft, color)
	add_child(shaft)
	preview_nodes.append(shaft)

	# Tête (carré à la destination)
	var head      := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.30, 0.09, 0.30)
	head.mesh      = head_mesh
	head.position  = tp
	_apply_preview_mat(head, color.lightened(0.18))
	add_child(head)
	preview_nodes.append(head)

func _apply_preview_mat(node: MeshInstance3D, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat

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
	# Vue quasi top-down : -78° d'inclinaison, 0° de rotation horizontale
	# Grille 18×36 (CELL_SIZE=2) → centre monde ≈ (17, 0, 35)
	camera.fov              = 65.0
	camera.rotation_degrees = Vector3(-68.0, 0.0, 0.0)
	camera.position         = Vector3(17.0, 45.0, 52.0)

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
