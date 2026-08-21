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

# ── Animation de confrontation visuelle ────────────────────────────
# Appelée pendant la phase COMBAT — attend la fin de l'animation.
# p_units / o_units sont les états POST-apply_choice (positions finales, alive déjà mis à jour).
# p_casualties / o_casualties : ids des unités tombées CE tour.
func animate_combat(p_units: Array, o_units: Array,
		p_casualties: Array, o_casualties: Array) -> void:

	var all_units: Array = p_units + o_units

	# Zone de contact : milieu entre les deux fronts
	var p_front: int   = _get_player_front(p_units)
	var o_front: int   = _get_opp_front(o_units)
	var clash_z: float = ((float(p_front) + float(o_front)) / 2.0) * GameConstants.CELL_SIZE

	# ── Étape 1 — Avancée des unités de front vers la zone de contact (0.45s)
	var adv := create_tween()
	adv.set_parallel(true)
	for u: Dictionary in all_units:
		if not bool(u.get("alive", false)): continue
		var nid: String = str(u.get("id", ""))
		if not unit_nodes.has(nid): continue
		if not _is_front_unit(u, p_units, o_units): continue
		var node: Node3D = unit_nodes[nid]
		var tp := Vector3(node.position.x, node.position.y, clash_z)
		adv.tween_property(node, "position", tp, 0.45) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await adv.finished

	# ── Étape 2 — Pulse d'impact sur les unités de front (0.25s)
	_flash_clash(all_units, p_units, o_units)
	await get_tree().create_timer(0.25).timeout

	# ── Étape 3 — Disparition des pertes (scale → 0, 0.35s)
	var all_cas: Array = p_casualties + o_casualties
	if not all_cas.is_empty():
		var die := create_tween()
		die.set_parallel(true)
		for uid: String in all_cas:
			if unit_nodes.has(uid):
				die.tween_property(unit_nodes[uid], "scale", Vector3.ZERO, 0.35) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await die.finished
		for uid: String in all_cas:
			if unit_nodes.has(uid):
				unit_nodes[uid].visible = false

	# ── Étape 4 — Retour des survivants à leurs positions finales (0.45s)
	update_units(p_units, o_units)
	await get_tree().create_timer(0.45).timeout

# Pulse de scale sur les unités de front au moment du choc
func _flash_clash(all_units: Array, p_units: Array, o_units: Array) -> void:
	for u: Dictionary in all_units:
		if not bool(u.get("alive", false)): continue
		var nid: String = str(u.get("id", ""))
		if not unit_nodes.has(nid): continue
		if not _is_front_unit(u, p_units, o_units): continue
		var node: Node3D = unit_nodes[nid]
		var tw := create_tween()
		tw.tween_property(node, "scale", Vector3(1.45, 1.45, 1.45), 0.08)
		tw.tween_property(node, "scale", Vector3.ONE,               0.12)

# Row le plus bas (le plus avancé) des unités joueur vivantes
func _get_player_front(p_units: Array) -> int:
	var r: int = GameConstants.GRID_ROWS
	for u: Dictionary in p_units:
		if bool(u.get("alive", false)):
			r = mini(r, int(u.get("row", GameConstants.GRID_ROWS)))
	return r

# Row le plus haut (le plus avancé) des unités adverses vivantes
func _get_opp_front(o_units: Array) -> int:
	var r: int = 0
	for u: Dictionary in o_units:
		if bool(u.get("alive", false)):
			r = maxi(r, int(u.get("row", 0)))
	return r

# Vrai si l'unité est dans les 5 premiers rows depuis son front (front-line)
func _is_front_unit(u: Dictionary, p_units: Array, o_units: Array) -> bool:
	if str(u.get("id", "")).begins_with("P"):
		return int(u.get("row", 0)) <= _get_player_front(p_units) + 5
	return int(u.get("row", 0)) >= _get_opp_front(o_units) - 5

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
