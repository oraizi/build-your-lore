extends Node3D

@onready var grid_container  : Node3D   = $Grid
@onready var units_container : Node3D   = $Units
@onready var camera          : Camera3D = $Camera3D

var unit_nodes : Dictionary = {}

func _ready() -> void:
	_setup_camera()
	_setup_lighting()
	_build_grid()
	_spawn_units()
	GameManager.phase_changed.connect(_on_phase_changed)

func _setup_lighting() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	light.light_energy = 1.15
	light.light_color = Color(1.0, 0.95, 0.88)
	light.shadow_enabled = true
	add_child(light)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.055, 0.10)
	env.ambient_light_color = Color(0.25, 0.26, 0.36)
	env.ambient_light_energy = 0.65
	env_node.environment = env
	add_child(env_node)

func _setup_camera() -> void:
	# Portrait 10×14 — caméra basse + angle aplati + FOV serré pour remplir l'écran
	camera.position         = Vector3(9.0, 14.0, 36.0)
	camera.rotation_degrees = Vector3(-30.0, 0.0, 0.0)
	camera.fov              = 58.0

# ── Grid ───────────────────────────────────────────────────────────
func _build_grid() -> void:
	for row: int in range(GameConstants.GRID_ROWS):
		for col: int in range(GameConstants.GRID_COLS):
			grid_container.add_child(_make_tile(col, row))

func _make_tile(col: int, row: int) -> MeshInstance3D:
	var mi  := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size    = Vector3(GameConstants.CELL_SIZE - 0.06, 0.12, GameConstants.CELL_SIZE - 0.06)
	mi.mesh     = box
	mi.position = Vector3(col * GameConstants.CELL_SIZE, 0.0, row * GameConstants.CELL_SIZE)

	var mat := StandardMaterial3D.new()
	var terrain: int = GameConstants.get_terrain_at(col, row)
	match terrain:
		GameConstants.TerrainType.FOREST:
			mat.albedo_color = Color(0.10, 0.38, 0.14)
		GameConstants.TerrainType.MOUNTAIN:
			mat.albedo_color = Color(0.48, 0.40, 0.30)
		GameConstants.TerrainType.RIVER:
			mat.albedo_color = Color(0.14, 0.28, 0.72)
		_:
			var even: bool = (col + row) % 2 == 0
			mat.albedo_color = Color(0.17, 0.17, 0.22) if even else Color(0.21, 0.21, 0.27)
	mat.roughness = 0.85
	mi.material_override = mat
	return mi

# ── Units ──────────────────────────────────────────────────────────
func _spawn_units() -> void:
	for u: Dictionary in GameManager.player_units:
		_add_unit_node(u)
	for u: Dictionary in GameManager.opponent_units:
		_add_unit_node(u)

func _add_unit_node(u: Dictionary) -> void:
	var root := Node3D.new()
	root.name = str(u.get("id", ""))

	var mi  := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	var faction: String = str(u.get("faction", ""))
	mat.albedo_color = GameConstants.FACTION_COLORS.get(faction, Color.WHITE)
	mat.roughness    = 0.7

	var unit_type: int = int(u.get("type", GameConstants.UnitType.PAWN))
	match unit_type:
		GameConstants.UnitType.LEADER:
			var m       := CapsuleMesh.new()
			m.radius    = 0.38
			m.height    = 1.2
			mi.mesh     = m
			mi.position = Vector3(0, 0.65, 0)
			mat.albedo_color     = GameConstants.FACTION_DARK.get(faction, Color.WHITE)
			mat.emission_enabled = true
			mat.emission         = GameConstants.FACTION_COLORS.get(faction, Color.WHITE) * 0.4
		GameConstants.UnitType.TANK:
			var m   := BoxMesh.new()
			m.size  = Vector3(0.65, 0.95, 0.65)
			mi.mesh = m
			mi.position = Vector3(0, 0.52, 0)
		GameConstants.UnitType.ARCHER:
			var m       := CapsuleMesh.new()
			m.radius    = 0.22
			m.height    = 0.78
			mi.mesh     = m
			mi.position = Vector3(0, 0.44, 0)
		GameConstants.UnitType.HEALER:
			var m       := CapsuleMesh.new()
			m.radius    = 0.20
			m.height    = 0.72
			mi.mesh     = m
			mi.position = Vector3(0, 0.41, 0)
			mat.albedo_color = Color(0.9, 0.9, 0.95)
		_:
			var m       := CapsuleMesh.new()
			m.radius    = 0.20
			m.height    = 0.70
			mi.mesh     = m
			mi.position = Vector3(0, 0.40, 0)

	mi.material_override = mat
	root.add_child(mi)
	root.position = _to_world(int(u.get("col", 0)), int(u.get("row", 0)))
	units_container.add_child(root)
	unit_nodes[str(u.get("id", ""))] = root

func _refresh_units() -> void:
	for u: Dictionary in GameManager.player_units:
		_update_unit(u)
	for u: Dictionary in GameManager.opponent_units:
		_update_unit(u)

func _update_unit(u: Dictionary) -> void:
	var uid: String = str(u.get("id", ""))
	if not unit_nodes.has(uid): return
	var node: Node3D = unit_nodes[uid]
	if not bool(u.get("alive", false)):
		node.visible = false
		return
	var tw := create_tween()
	tw.tween_property(node, "position",
		_to_world(int(u.get("col", 0)), int(u.get("row", 0))), 0.35)\
	  .set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

func _to_world(col: int, row: int) -> Vector3:
	return Vector3(col * GameConstants.CELL_SIZE, 0.06, row * GameConstants.CELL_SIZE)

# ── Signals ────────────────────────────────────────────────────────
func _on_phase_changed(phase: String) -> void:
	if phase == "combat":
		_refresh_units()
