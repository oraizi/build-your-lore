extends Node3D

@onready var grid_container  : Node3D     = $Grid
@onready var units_container : Node3D     = $Units
@onready var camera          : Camera3D   = $Camera3D

var unit_nodes : Dictionary = {}

func _ready() -> void:
	_setup_camera()
	_build_grid()
	_spawn_units()
	GameManager.phase_changed.connect(_on_phase_changed)

func _setup_camera() -> void:
	camera.position        = Vector3(8.25, 16.0, 16.0)
	camera.rotation_degrees = Vector3(-45.0, 0.0, 0.0)

# ── Grid ───────────────────────────────────────────────────────────
func _build_grid() -> void:
	for row in range(GameData.GRID_ROWS):
		for col in range(GameData.GRID_COLS):
			grid_container.add_child(_make_tile(col, row))

func _make_tile(col: int, row: int) -> MeshInstance3D:
	var mi  := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size  = Vector3(GameData.CELL_SIZE - 0.06, 0.12, GameData.CELL_SIZE - 0.06)
	mi.mesh   = box
	mi.position = Vector3(col * GameData.CELL_SIZE, 0.0, row * GameData.CELL_SIZE)

	var mat := StandardMaterial3D.new()
	match GameData.get_terrain_at(col, row):
		GameData.TerrainType.FOREST:
			mat.albedo_color = Color(0.10, 0.38, 0.14)
		GameData.TerrainType.MOUNTAIN:
			mat.albedo_color = Color(0.48, 0.40, 0.30)
		GameData.TerrainType.RIVER:
			mat.albedo_color = Color(0.14, 0.28, 0.72)
		_:
			var even := (col + row) % 2 == 0
			mat.albedo_color = Color(0.17, 0.17, 0.22) if even else Color(0.21, 0.21, 0.27)
	mat.roughness = 0.85
	mi.material_override = mat
	return mi

# ── Units ──────────────────────────────────────────────────────────
func _spawn_units() -> void:
	for u in GameManager.player_units:
		_add_unit_node(u)
	for u in GameManager.opponent_units:
		_add_unit_node(u)

func _add_unit_node(u: Dictionary) -> void:
	var root := Node3D.new()
	root.name = u.id

	var mi  := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GameData.FACTION_COLORS.get(u.faction, Color.WHITE)
	mat.roughness    = 0.7

	match u.type:
		GameData.UnitType.LEADER:
			var m       := CapsuleMesh.new()
			m.radius    = 0.38
			m.height    = 1.2
			mi.mesh     = m
			mi.position = Vector3(0, 0.65, 0)
			mat.albedo_color = GameData.FACTION_DARK.get(u.faction, Color.WHITE)
			mat.emission_enabled = true
			mat.emission = GameData.FACTION_COLORS.get(u.faction, Color.WHITE) * 0.4
		GameData.UnitType.TANK:
			var m   := BoxMesh.new()
			m.size  = Vector3(0.65, 0.95, 0.65)
			mi.mesh = m
			mi.position = Vector3(0, 0.52, 0)
		GameData.UnitType.ARCHER:
			var m       := CapsuleMesh.new()
			m.radius    = 0.22
			m.height    = 0.78
			mi.mesh     = m
			mi.position = Vector3(0, 0.44, 0)
		GameData.UnitType.HEALER:
			var m       := CapsuleMesh.new()
			m.radius    = 0.20
			m.height    = 0.72
			mi.mesh     = m
			mi.position = Vector3(0, 0.41, 0)
			mat.albedo_color = Color(0.9, 0.9, 0.95)
		_:  # PAWN
			var m       := CapsuleMesh.new()
			m.radius    = 0.20
			m.height    = 0.70
			mi.mesh     = m
			mi.position = Vector3(0, 0.40, 0)

	mi.material_override = mat
	root.add_child(mi)
	root.position = _to_world(u.col, u.row)
	units_container.add_child(root)
	unit_nodes[u.id] = root

func _refresh_units() -> void:
	for u in GameManager.player_units:
		_update_unit(u)
	for u in GameManager.opponent_units:
		_update_unit(u)

func _update_unit(u: Dictionary) -> void:
	if not unit_nodes.has(u.id): return
	var node : Node3D = unit_nodes[u.id]
	if not u.alive:
		node.visible = false
		return
	var tw := create_tween()
	tw.tween_property(node, "position", _to_world(u.col, u.row), 0.35)\
	  .set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

func _to_world(col: int, row: int) -> Vector3:
	return Vector3(col * GameData.CELL_SIZE, 0.06, row * GameData.CELL_SIZE)

# ── Signals ────────────────────────────────────────────────────────
func _on_phase_changed(phase: String) -> void:
	if phase == "combat":
		_refresh_units()
