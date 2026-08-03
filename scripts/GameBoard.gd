extends Node3D

@onready var grid_container  : Node3D   = $Grid
@onready var units_container : Node3D   = $Units
@onready var camera          : Camera3D = $Camera3D

var unit_nodes : Dictionary[String, Node3D] = {}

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
	# Portrait: 10×14 board (cols 0-9, rows 0-13) center at x=9, z=13
	camera.position         = Vector3(9.0, 26.0, 40.0)
	camera.rotation_degrees = Vector3(-44.0, 0.0, 0.0)

# ── Grid ───────────────────────────────────────────────────────────
func _build_grid() -> void:
	for row: int in range(GameConstants.GRID_ROWS):
		for col: int in range(GameConstants.GRID_COLS):
			grid_container.add_child(_make_tile(col, row))

func _make_tile(col: int, row: int) -> Node3D:
	var root    := Node3D.new()
	root.position = Vector3(col * GameConstants.CELL_SIZE, 0.0, row * GameConstants.CELL_SIZE)

	var terrain: int = GameConstants.get_terrain_at(col, row)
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
			mat.albedo_color = Color(0.10, 0.22, 0.68)
			mat.roughness    = 0.10
			mat.metallic     = 0.45
			mat.emission_enabled = true
			mat.emission         = Color(0.05, 0.14, 0.58) * 0.28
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

	match terrain:
		GameConstants.TerrainType.FOREST:   _add_tree(root)
		GameConstants.TerrainType.MOUNTAIN: _add_rock(root)

	return root

func _add_tree(parent: Node3D) -> void:
	# Tronc
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.055; tm.bottom_radius = 0.08; tm.height = 0.50
	trunk.mesh = tm; trunk.position = Vector3(0.0, 0.37, 0.0)
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.26, 0.16, 0.08); trunk_mat.roughness = 0.96
	trunk.material_override = trunk_mat
	parent.add_child(trunk)

	# Feuillage
	var canopy := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.36; cm.height = 0.58
	canopy.mesh = cm; canopy.position = Vector3(0.0, 0.85, 0.0)
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.albedo_color = Color(0.08, 0.42, 0.12); canopy_mat.roughness = 0.88
	canopy.material_override = canopy_mat
	parent.add_child(canopy)

func _add_rock(parent: Node3D) -> void:
	var rock := MeshInstance3D.new()
	var rm := SphereMesh.new()
	rm.radius = 0.26; rm.height = 0.32
	rock.mesh = rm; rock.position = Vector3(0.0, 0.58, 0.0)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.36, 0.31, 0.24); rock_mat.roughness = 0.96
	rock.material_override = rock_mat
	parent.add_child(rock)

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
	_add_unit_weapon(root, unit_type, GameConstants.FACTION_COLORS.get(str(u.get("faction","")), Color.WHITE))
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

func _add_unit_weapon(root: Node3D, unit_type: int, faction_col: Color) -> void:
	var w     := MeshInstance3D.new()
	var w_mat := StandardMaterial3D.new()

	match unit_type:
		GameConstants.UnitType.PAWN:
			var m := CylinderMesh.new()
			m.top_radius = 0.02; m.bottom_radius = 0.03; m.height = 0.88
			w.mesh = m; w.position = Vector3(0.22, 0.50, 0.0)
			w.rotation_degrees = Vector3(10.0, 0.0, 7.0)
			w_mat.albedo_color = Color(0.50, 0.38, 0.18); w_mat.roughness = 0.85

		GameConstants.UnitType.ARCHER:
			var m := CylinderMesh.new()
			m.top_radius = 0.015; m.bottom_radius = 0.015; m.height = 0.60
			w.mesh = m; w.position = Vector3(0.18, 0.44, 0.08)
			w.rotation_degrees = Vector3(80.0, 0.0, 0.0)
			w_mat.albedo_color = Color(0.38, 0.24, 0.08); w_mat.roughness = 0.88

		GameConstants.UnitType.TANK:
			var m := BoxMesh.new()
			m.size = Vector3(0.06, 0.48, 0.38)
			w.mesh = m; w.position = Vector3(-0.38, 0.52, 0.0)
			w_mat.albedo_color = faction_col.darkened(0.40)
			w_mat.metallic = 0.58; w_mat.roughness = 0.35

		GameConstants.UnitType.HEALER:
			var m := CylinderMesh.new()
			m.top_radius = 0.024; m.bottom_radius = 0.032; m.height = 0.82
			w.mesh = m; w.position = Vector3(0.22, 0.48, 0.0)
			w.rotation_degrees = Vector3(5.0, 0.0, 5.0)
			w_mat.albedo_color = Color(0.80, 0.80, 0.90); w_mat.roughness = 0.78

			var orb := MeshInstance3D.new()
			var om := SphereMesh.new(); om.radius = 0.07; om.height = 0.14
			orb.mesh = om; orb.position = Vector3(0.22, 0.91, 0.0)
			var orb_mat := StandardMaterial3D.new()
			orb_mat.albedo_color = Color(0.36, 0.80, 0.88)
			orb_mat.emission_enabled = true; orb_mat.emission = Color(0.26, 0.70, 0.86) * 0.70
			orb.material_override = orb_mat
			root.add_child(orb)

		GameConstants.UnitType.LEADER:
			var m := BoxMesh.new()
			m.size = Vector3(0.048, 0.95, 0.11)
			w.mesh = m; w.position = Vector3(0.32, 0.68, 0.0)
			w.rotation_degrees = Vector3(0.0, 0.0, 12.0)
			w_mat.albedo_color = Color(0.78, 0.76, 0.72)
			w_mat.metallic = 0.85; w_mat.roughness = 0.15

		_:
			return

	w.material_override = w_mat
	root.add_child(w)

func _to_world(col: int, row: int) -> Vector3:
	return Vector3(col * GameConstants.CELL_SIZE, 0.06, row * GameConstants.CELL_SIZE)

# ── Signals ────────────────────────────────────────────────────────
func _on_phase_changed(phase: String) -> void:
	if phase == "combat":
		_refresh_units()
