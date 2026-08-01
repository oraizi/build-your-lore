extends Node3D

var _ui_layer:    CanvasLayer
var _camera:      Camera3D
var _active_type: int = -1
var _info_panel:  Control = null

# { int → Array of MeshInstance3D }
var _meshes_by_type: Dictionary = {}
# { instance_id → Dictionary{albedo, emission, emission_enabled} }
var _mat_store: Dictionary = {}

const TYPE_NAMES: Dictionary = {
	0: "Dirigeant",
	1: "Guerriers",
	2: "Archers",
	3: "Guérisseurs",
	4: "Fantassins",
}
const TYPE_DESCS: Dictionary = {
	0: "Le cœur de votre armée. S'il tombe, tout s'effondre.",
	1: "Forteresses humaines. Ils absorbent les coups et tiennent la ligne.",
	2: "Les yeux de l'armée. Frappent de loin, restent en retrait.",
	3: "Indispensables. Ils maintiennent le moral des troupes au combat.",
	4: "La masse de votre force. Nombreux, disciplinés, en première ligne.",
}

const CAM_OV_POS: Vector3 = Vector3(0.0, 8.0, -16.0)
const CAM_OV_ROT: Vector3 = Vector3(-20.0, 180.0, 0.0)

# Camera zoom target per unit type
const CAM_ZOOM: Dictionary = {
	0: {"pos": Vector3(0.0, 3.5,  4.5), "rot": Vector3(-12.0, 180.0, 0.0)},  # LEADER  z≈10
	1: {"pos": Vector3(0.0, 3.5,  1.5), "rot": Vector3(-12.0, 180.0, 0.0)},  # TANK    z≈7.5–10
	2: {"pos": Vector3(0.0, 3.5, -4.0), "rot": Vector3(-12.0, 180.0, 0.0)},  # ARCHER  z≈5
	3: {"pos": Vector3(0.0, 3.5,  1.5), "rot": Vector3(-12.0, 180.0, 0.0)},  # HEALER  z≈7.5
	4: {"pos": Vector3(0.0, 3.5,-10.5), "rot": Vector3(-12.0, 180.0, 0.0)},  # PAWN    z≈0–2.5
}

# Formation ordered by type: Pawns front → Archers → Tanks/Healers → Leader back
const PARADE_FORMATION: Array = [
	# FANTASSINS — 2 lignes avant
	{"type": 4, "x": -8.0, "z": 0.0},
	{"type": 4, "x": -4.0, "z": 0.0},
	{"type": 4, "x":  0.0, "z": 0.0},
	{"type": 4, "x":  4.0, "z": 0.0},
	{"type": 4, "x":  8.0, "z": 0.0},
	{"type": 4, "x": -6.0, "z": 2.5},
	{"type": 4, "x": -2.0, "z": 2.5},
	{"type": 4, "x":  2.0, "z": 2.5},
	{"type": 4, "x":  6.0, "z": 2.5},
	# ARCHERS — ligne centrale
	{"type": 2, "x": -6.0, "z": 5.0},
	{"type": 2, "x": -2.0, "z": 5.0},
	{"type": 2, "x":  2.0, "z": 5.0},
	{"type": 2, "x":  6.0, "z": 5.0},
	# GUERRIERS + GUÉRISSEURS — ligne arrière
	{"type": 1, "x": -5.0, "z": 7.5},
	{"type": 3, "x": -1.5, "z": 7.5},
	{"type": 3, "x":  1.5, "z": 7.5},
	{"type": 1, "x":  5.0, "z": 7.5},
	# DIRIGEANT + GARDE — fond
	{"type": 1, "x": -3.5, "z": 10.0},
	{"type": 0, "x":  0.0, "z": 10.0},
	{"type": 1, "x":  3.5, "z": 10.0},
]

func _ready() -> void:
	if not GameData.has_save():
		get_tree().change_scene_to_file.call_deferred("res://scenes/Onboarding.tscn")
		return
	GameData.load_save()
	_setup_environment()
	_setup_camera()
	_spawn_floor()
	_spawn_army()
	_build_ui()

func _setup_environment() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50.0, 25.0, 0.0)
	light.light_energy = 1.25
	light.light_color  = Color(1.0, 0.95, 0.85)
	add_child(light)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode      = Environment.BG_COLOR
	env.background_color     = Color(0.04, 0.04, 0.09)
	env.ambient_light_color  = Color(0.22, 0.24, 0.38)
	env.ambient_light_energy = 0.70
	env_node.environment = env
	add_child(env_node)

func _setup_camera() -> void:
	_camera = Camera3D.new()
	_camera.position         = CAM_OV_POS
	_camera.rotation_degrees = CAM_OV_ROT
	add_child(_camera)

func _spawn_floor() -> void:
	var mi  := MeshInstance3D.new()
	var pln := PlaneMesh.new()
	pln.size          = Vector2(32.0, 24.0)
	mi.mesh           = pln
	mi.position       = Vector3(0.0, -0.05, 5.0)
	var mat           := StandardMaterial3D.new()
	mat.albedo_color  = Color(0.07, 0.07, 0.11)
	mat.roughness     = 0.95
	mi.material_override = mat
	add_child(mi)

# ── Armée ──────────────────────────────────────────────────────────────────
func _spawn_army() -> void:
	for t: int in [0, 1, 2, 3, 4]:
		_meshes_by_type[t] = []

	var faction: String = GameData.faction
	var col:  Color = GameConstants.FACTION_COLORS.get(faction, Color.WHITE)
	var dark: Color = GameConstants.FACTION_DARK.get(faction,   Color.GRAY)

	for i: int in range(PARADE_FORMATION.size()):
		var entry:     Dictionary = PARADE_FORMATION[i]
		var unit_type: int        = int(entry["type"])

		var root := Node3D.new()
		root.name     = "u%d" % i
		root.position = Vector3(float(entry["x"]), 0.0, float(entry["z"]))

		var mi  := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.65

		match unit_type:
			GameConstants.UnitType.LEADER:
				var m    := CapsuleMesh.new()
				m.radius = 0.42
				m.height = 1.35
				mi.mesh  = m
				mi.position          = Vector3(0.0, 0.72, 0.0)
				mat.albedo_color     = dark
				mat.emission_enabled = true
				mat.emission         = col * 0.55
			GameConstants.UnitType.TANK:
				var m   := BoxMesh.new()
				m.size  = Vector3(0.72, 1.02, 0.72)
				mi.mesh = m
				mi.position      = Vector3(0.0, 0.56, 0.0)
				mat.albedo_color = col
			GameConstants.UnitType.ARCHER:
				var m       := CapsuleMesh.new()
				m.radius    = 0.24
				m.height    = 0.84
				mi.mesh     = m
				mi.position      = Vector3(0.0, 0.47, 0.0)
				mat.albedo_color = col
			GameConstants.UnitType.HEALER:
				var m       := CapsuleMesh.new()
				m.radius    = 0.22
				m.height    = 0.76
				mi.mesh     = m
				mi.position      = Vector3(0.0, 0.43, 0.0)
				mat.albedo_color = Color(0.90, 0.90, 0.96)
			_:  # PAWN
				var m       := CapsuleMesh.new()
				m.radius    = 0.22
				m.height    = 0.74
				mi.mesh     = m
				mi.position      = Vector3(0.0, 0.42, 0.0)
				mat.albedo_color = col

		mi.material_override = mat
		root.add_child(mi)

		# Snapshot material for dimming/restore
		var iid: int = mi.get_instance_id()
		_mat_store[iid] = {
			"albedo":           mat.albedo_color,
			"emission":         mat.emission,
			"emission_enabled": mat.emission_enabled,
		}
		_meshes_by_type[unit_type].append(mi)

		# Clickable area — .bind(unit_type) avoids closure capture bug in loops
		var area      := Area3D.new()
		var cshape    := CollisionShape3D.new()
		var sphere    := SphereShape3D.new()
		sphere.radius = 0.75
		cshape.shape  = sphere
		area.add_child(cshape)
		area.position = mi.position
		var on_ev := func(_c: Camera3D, ev: InputEvent, _p: Vector3, _n: Vector3, _i: int, t: int) -> void:
			var pressed: bool = false
			if ev is InputEventMouseButton:
				pressed = (ev as InputEventMouseButton).pressed
			elif ev is InputEventScreenTouch:
				pressed = (ev as InputEventScreenTouch).pressed
			if pressed:
				_on_unit_clicked(t)
		area.input_event.connect(on_ev.bind(unit_type))
		root.add_child(area)
		add_child(root)

# ── Zoom par type ──────────────────────────────────────────────────────────
func _on_unit_clicked(unit_type: int) -> void:
	if _active_type == unit_type:
		_zoom_out()
		return
	if not CAM_ZOOM.has(unit_type):
		return
	_active_type = unit_type
	var z: Dictionary = CAM_ZOOM[unit_type]
	_tween_camera(z["pos"], z["rot"])
	_dim_units()
	_show_type_panel(unit_type)

func _zoom_out() -> void:
	_active_type = -1
	_tween_camera(CAM_OV_POS, CAM_OV_ROT)
	_restore_units()
	_hide_type_panel()

func _tween_camera(to_pos: Vector3, to_rot: Vector3) -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_camera, "position",         to_pos, 0.55)
	tw.tween_property(_camera, "rotation_degrees", to_rot, 0.55)

func _dim_units() -> void:
	for t_key in _meshes_by_type:
		var is_active: bool = (int(t_key) == _active_type)
		for mesh_node in _meshes_by_type[t_key]:
			var mi := mesh_node as MeshInstance3D
			if mi == null: continue
			var mat := mi.material_override as StandardMaterial3D
			if mat == null: continue
			if is_active:
				_restore_mat(mi, mat)
			else:
				mat.albedo_color     = Color(0.08, 0.08, 0.10)
				mat.emission_enabled = false

func _restore_units() -> void:
	for t_key in _meshes_by_type:
		for mesh_node in _meshes_by_type[t_key]:
			var mi := mesh_node as MeshInstance3D
			if mi == null: continue
			var mat := mi.material_override as StandardMaterial3D
			if mat == null: continue
			_restore_mat(mi, mat)

func _restore_mat(mi: MeshInstance3D, mat: StandardMaterial3D) -> void:
	var iid: int = mi.get_instance_id()
	if not _mat_store.has(iid):
		return
	mat.albedo_color     = _mat_store[iid]["albedo"]
	mat.emission_enabled = _mat_store[iid]["emission_enabled"]
	mat.emission         = _mat_store[iid]["emission"]

# ── Panneau info type ──────────────────────────────────────────────────────
func _show_type_panel(unit_type: int) -> void:
	_hide_type_panel()

	var panel := PanelContainer.new()
	panel.anchor_left   = 0.0
	panel.anchor_top    = 0.62
	panel.anchor_right  = 1.0
	panel.anchor_bottom = 0.84
	var bg := StyleBoxFlat.new()
	bg.bg_color                  = Color(0.04, 0.04, 0.09, 0.97)
	bg.corner_radius_top_left    = 20
	bg.corner_radius_top_right   = 20
	bg.content_margin_left       = 22.0
	bg.content_margin_right      = 22.0
	bg.content_margin_top        = 16.0
	bg.content_margin_bottom     = 16.0
	panel.add_theme_stylebox_override("panel", bg)
	_ui_layer.add_child(panel)
	_info_panel = panel

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	# Nom + effectif
	var count: int = (_meshes_by_type[unit_type] as Array).size()
	var h := Label.new()
	h.text = "%s  ×%d" % [TYPE_NAMES.get(unit_type, "?"), count]
	h.add_theme_font_size_override("font_size", 21)
	h.add_theme_color_override("font_color", Color(0.90, 0.84, 0.62))
	vb.add_child(h)

	# Description narrative
	var d := Label.new()
	d.text             = TYPE_DESCS.get(unit_type, "")
	d.autowrap_mode    = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 13)
	d.add_theme_color_override("font_color", Color(0.62, 0.62, 0.74))
	vb.add_child(d)

	# Skins verrouillés
	var s := Label.new()
	s.text          = "🔒  Apparences — débloquez-en en remportant des batailles."
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.add_theme_font_size_override("font_size", 12)
	s.add_theme_color_override("font_color", Color(0.42, 0.42, 0.55))
	vb.add_child(s)

	# Retour formation
	var back := Button.new()
	back.text = "← Formation générale"
	back.custom_minimum_size = Vector2(0.0, 44.0)
	back.add_theme_font_size_override("font_size", 14)
	_style_btn(back, Color(0.08, 0.08, 0.14), Color(0.14, 0.14, 0.22))
	back.pressed.connect(_zoom_out)
	vb.add_child(back)

func _hide_type_panel() -> void:
	if _info_panel != null:
		_info_panel.queue_free()
		_info_panel = null

# ── UI principale ──────────────────────────────────────────────────────────
func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)
	_build_header()
	_build_bottom_nav()

func _build_header() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left   = 0.0
	panel.anchor_top    = 0.0
	panel.anchor_right  = 1.0
	panel.anchor_bottom = 0.0
	panel.offset_bottom = 96.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.03, 0.08, 0.93)
	panel.add_theme_stylebox_override("panel", bg)
	_ui_layer.add_child(panel)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	panel.add_child(hb)

	var is_lizards: bool = GameData.faction == "lizards"
	var faction_lbl := Label.new()
	faction_lbl.text = "⚔ LÉZARDS" if is_lizards else "☥ EGYPT"
	faction_lbl.add_theme_font_size_override("font_size", 13)
	faction_lbl.add_theme_color_override("font_color",
		Color(0.13, 0.77, 0.37) if is_lizards else Color(0.96, 0.62, 0.04))
	hb.add_child(faction_lbl)

	var sep1 := Label.new()
	sep1.text = "│"
	sep1.add_theme_color_override("font_color", Color(0.28, 0.28, 0.40))
	hb.add_child(sep1)

	var name_vb := VBoxContainer.new()
	hb.add_child(name_vb)

	var name_lbl := Label.new()
	name_lbl.text = GameData.dirigeant_name
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", Color(0.90, 0.87, 0.80))
	name_vb.add_child(name_lbl)

	var trait_lbl := Label.new()
	trait_lbl.text = PersonalitySystem.get_dominant().capitalize()
	trait_lbl.add_theme_font_size_override("font_size", 11)
	trait_lbl.add_theme_color_override("font_color", Color(0.50, 0.50, 0.64))
	name_vb.add_child(trait_lbl)

	var sep2 := Label.new()
	sep2.text = "│"
	sep2.add_theme_color_override("font_color", Color(0.28, 0.28, 0.40))
	hb.add_child(sep2)

	var stats_vb := VBoxContainer.new()
	hb.add_child(stats_vb)

	var coins_lbl := Label.new()
	coins_lbl.text = "💰 %d" % GameData.coins
	coins_lbl.add_theme_font_size_override("font_size", 13)
	coins_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.22))
	stats_vb.add_child(coins_lbl)

	var rep_lbl := Label.new()
	rep_lbl.text = "⭐ %d rép." % GameData.reputation
	rep_lbl.add_theme_font_size_override("font_size", 13)
	rep_lbl.add_theme_color_override("font_color", Color(0.62, 0.72, 0.96))
	stats_vb.add_child(rep_lbl)

func _build_bottom_nav() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left   = 0.0
	panel.anchor_top    = 0.84
	panel.anchor_right  = 1.0
	panel.anchor_bottom = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color              = Color(0.03, 0.03, 0.08, 0.94)
	bg.corner_radius_top_left  = 18
	bg.corner_radius_top_right = 18
	panel.add_theme_stylebox_override("panel", bg)
	_ui_layer.add_child(panel)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 18)
	panel.add_child(hb)

	_nav_btn(hb, "Profil",    false, _on_profil)
	_nav_btn(hb, "Codex",     true,  func(): pass)
	_nav_btn(hb, "Combattre", false, _on_combat)

func _nav_btn(parent: HBoxContainer, lbl: String, grayed: bool, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = lbl
	btn.custom_minimum_size = Vector2(188.0, 62.0)
	btn.add_theme_font_size_override("font_size", 16)
	if grayed:
		_style_btn(btn, Color(0.09, 0.09, 0.13), Color(0.14, 0.14, 0.20))
		btn.add_theme_color_override("font_color", Color(0.38, 0.38, 0.50))
		btn.disabled = true
	else:
		_style_btn(btn, Color(0.12, 0.28, 0.58), Color(0.18, 0.40, 0.82))
	btn.pressed.connect(cb)
	parent.add_child(btn)

# ── Navigation ─────────────────────────────────────────────────────────────
func _on_profil() -> void:
	pass

func _on_combat() -> void:
	GameManager.player_faction   = GameData.faction
	GameManager.opponent_faction = "egypt" if GameData.faction == "lizards" else "lizards"
	GameManager.restart()
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")

func _style_btn(btn: Button, normal_col: Color, hover_col: Color) -> void:
	for pair: Array in [[normal_col, "normal"], [hover_col, "hover"]]:
		var s := StyleBoxFlat.new()
		s.bg_color = pair[0] as Color
		s.corner_radius_top_left     = 8
		s.corner_radius_top_right    = 8
		s.corner_radius_bottom_left  = 8
		s.corner_radius_bottom_right = 8
		btn.add_theme_stylebox_override(pair[1] as String, s)
