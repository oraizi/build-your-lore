extends Node3D

var _ui_layer:    CanvasLayer
var _camera:      Camera3D
var _active_type: int = -1
var _carousel_idx: int = -1
var _info_panel:  Control = null
var _panel_title: Label   = null
var _panel_desc:  Label   = null
var _panel_dots:  Array[Label]   = []
var _bottom_nav:  Control = null
var _back_btn:    Button  = null

var _touch_start_x: float = -1.0

# { int → Array of MeshInstance3D }
var _meshes_by_type: Dictionary[int, Array] = {}
# { instance_id → Dictionary{albedo, emission, emission_enabled} }
var _mat_store: Dictionary[int, Dictionary] = {}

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

# Navigation order: Fantassins → Archers → Dirigeant (centre) → Guerriers → Guérisseurs
const CAROUSEL_ORDER: Array = [4, 2, 0, 1, 3]

# Overview : légère plongée pour voir tous les rangs (front→back)
# Vue d'ensemble : caméra en plongée modérée, portrait → profondeur sur Z
const CAM_OV_POS: Vector3 = Vector3(0.0, 10.0, -7.0)
const CAM_OV_ROT: Vector3 = Vector3(-36.0, 180.0, 0.0)

# Zoom par groupe — X centré sur le groupe, Z calculé pour que le groupe
# apparaisse au centre de l'écran portrait.
# Avec α=30° et y=5 : look-at z = z_cam + 5/tan(30°) = z_cam + 8.66
# → z_cam = centre_z_du_groupe + 1.5 − 8.66  (+1.5 pousse les unités vers le haut, au-dessus du panneau bas)
const CAM_ZOOM: Dictionary = {
	4: {"pos": Vector3(-2.0, 5.0, -6.0), "rot": Vector3(-30.0, 180.0, 0.0)},  # Fantassins  centre z≈1.4
	3: {"pos": Vector3( 2.0, 5.0, -6.5), "rot": Vector3(-30.0, 180.0, 0.0)},  # Guérisseurs centre z≈0.6
	2: {"pos": Vector3(-2.0, 5.0, -2.0), "rot": Vector3(-30.0, 180.0, 0.0)},  # Archers     centre z≈5.15
	1: {"pos": Vector3( 2.0, 5.0, -2.0), "rot": Vector3(-30.0, 180.0, 0.0)},  # Guerriers   centre z≈5.15
	0: {"pos": Vector3( 0.0, 5.0,  0.5), "rot": Vector3(-30.0, 180.0, 0.0)},  # Dirigeant   z=7.5
}

const PARADE_FORMATION: Array = [
	# Portrait : X étroit (±3), profondeur sur Z  ─────────────────────
	# Rang avant — Fantassins ×9 (gauche) + Guérisseurs ×2 (droite)
	{"type": 4, "x": -3.0, "z": 0.0},
	{"type": 4, "x": -2.0, "z": 0.0},
	{"type": 4, "x": -1.0, "z": 0.0},
	{"type": 4, "x": -3.0, "z": 1.4},
	{"type": 4, "x": -2.0, "z": 1.4},
	{"type": 4, "x": -1.0, "z": 1.4},
	{"type": 4, "x": -3.0, "z": 2.8},
	{"type": 4, "x": -2.0, "z": 2.8},
	{"type": 4, "x": -1.0, "z": 2.8},
	{"type": 3, "x":  1.5, "z": 0.6},
	{"type": 3, "x":  2.5, "z": 0.6},
	# Rang milieu — Archers ×4 (gauche) + Guerriers ×4 (droite)
	{"type": 2, "x": -3.0, "z": 4.5},
	{"type": 2, "x": -1.5, "z": 4.5},
	{"type": 2, "x": -3.0, "z": 5.8},
	{"type": 2, "x": -1.5, "z": 5.8},
	{"type": 1, "x":  1.5, "z": 4.5},
	{"type": 1, "x":  3.0, "z": 4.5},
	{"type": 1, "x":  1.5, "z": 5.8},
	{"type": 1, "x":  3.0, "z": 5.8},
	# Rang arrière — Dirigeant ×1 (centre)
	{"type": 0, "x":  0.0, "z": 7.5},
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
	_spawn_camp()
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
	pln.size         = Vector2(12.0, 22.0)
	mi.mesh          = pln
	mi.position      = Vector3(0.0, -0.05, 5.5)
	var mat          := StandardMaterial3D.new()
	mat.albedo_color = Color(0.07, 0.07, 0.11)
	mat.roughness    = 0.95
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
			_:
				var m       := CapsuleMesh.new()
				m.radius    = 0.22
				m.height    = 0.74
				mi.mesh     = m
				mi.position      = Vector3(0.0, 0.42, 0.0)
				mat.albedo_color = col

		mi.material_override = mat
		root.add_child(mi)
		_add_hub_weapon(root, unit_type, col)

		var iid: int = mi.get_instance_id()
		_mat_store[iid] = {
			"albedo":           mat.albedo_color,
			"emission":         mat.emission,
			"emission_enabled": mat.emission_enabled,
		}
		_meshes_by_type[unit_type].append(mi)

		var area   := Area3D.new()
		var cshape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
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

# ── Carousel navigation ────────────────────────────────────────────────────
func _on_unit_clicked(unit_type: int) -> void:
	var target_carousel_idx: int = CAROUSEL_ORDER.find(unit_type)
	if target_carousel_idx < 0:
		return
	if _carousel_idx < 0:
		# Enter zoom mode
		_enter_zoom(target_carousel_idx)
	else:
		# Already zoomed — navigate to the clicked type
		_go_to(target_carousel_idx)

func _enter_zoom(idx: int) -> void:
	_carousel_idx = idx
	_active_type  = CAROUSEL_ORDER[idx]
	_tween_camera(CAM_ZOOM[_active_type]["pos"], CAM_ZOOM[_active_type]["rot"])
	_dim_units()
	if _bottom_nav != null:
		_bottom_nav.visible = false
	if _back_btn != null:
		_back_btn.visible = true
	_show_type_panel()

func _navigate(delta: int) -> void:
	var next: int = (_carousel_idx + delta + CAROUSEL_ORDER.size()) % CAROUSEL_ORDER.size()
	_go_to(next)

func _go_to(idx: int) -> void:
	if idx == _carousel_idx:
		return
	_carousel_idx = idx
	_active_type  = CAROUSEL_ORDER[idx]
	_tween_camera(CAM_ZOOM[_active_type]["pos"], CAM_ZOOM[_active_type]["rot"])
	_dim_units()
	_refresh_type_panel()

func _zoom_out() -> void:
	_carousel_idx = -1
	_active_type  = -1
	_touch_start_x = -1.0
	_tween_camera(CAM_OV_POS, CAM_OV_ROT)
	_restore_units()
	_hide_type_panel()
	if _bottom_nav != null:
		_bottom_nav.visible = true
	if _back_btn != null:
		_back_btn.visible = false

func _tween_camera(to_pos: Vector3, to_rot: Vector3) -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_camera, "position",         to_pos, 0.50)
	tw.tween_property(_camera, "rotation_degrees", to_rot, 0.50)

# ── Swipe + keyboard ────────────────────────────────────────────────────────
func _unhandled_input(event: InputEvent) -> void:
	if _carousel_idx < 0:
		return

	if event is InputEventKey:
		var e: InputEventKey = event as InputEventKey
		if e.pressed and not e.echo:
			if   e.keycode == KEY_LEFT:   _navigate(-1)
			elif e.keycode == KEY_RIGHT:  _navigate(1)
			elif e.keycode == KEY_ESCAPE: _zoom_out()
		return

	# Touch / mouse press tracking for swipe
	var is_press:   bool  = false
	var is_release: bool  = false
	var x:          float = 0.0

	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event as InputEventScreenTouch
		is_press   = e.pressed
		is_release = not e.pressed
		x = e.position.x
	elif event is InputEventMouseButton:
		var e: InputEventMouseButton = event as InputEventMouseButton
		if e.button_index == MOUSE_BUTTON_LEFT:
			is_press   = e.pressed
			is_release = not e.pressed
			x = e.position.x

	if is_press:
		_touch_start_x = x
	elif is_release and _touch_start_x >= 0.0:
		var dx: float = x - _touch_start_x
		if dx > 80.0:
			_navigate(-1)
		elif dx < -80.0:
			_navigate(1)
		_touch_start_x = -1.0

# ── Materials ──────────────────────────────────────────────────────────────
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
	if not _mat_store.has(iid): return
	mat.albedo_color     = _mat_store[iid]["albedo"]
	mat.emission_enabled = _mat_store[iid]["emission_enabled"]
	mat.emission         = _mat_store[iid]["emission"]

# ── Panneau type — création ────────────────────────────────────────────────
func _show_type_panel() -> void:
	_hide_type_panel()

	var panel := PanelContainer.new()
	panel.anchor_left   = 0.0
	panel.anchor_top    = 0.60
	panel.anchor_right  = 1.0
	panel.anchor_bottom = 1.0
	var bg := StyleBoxFlat.new()
	bg.bg_color                = Color(0.04, 0.04, 0.09, 0.97)
	bg.corner_radius_top_left  = 20
	bg.corner_radius_top_right = 20
	bg.content_margin_left     = 22.0
	bg.content_margin_right    = 22.0
	bg.content_margin_top      = 14.0
	bg.content_margin_bottom   = 20.0
	panel.add_theme_stylebox_override("panel", bg)
	_ui_layer.add_child(panel)
	_info_panel = panel

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	# ── Row 1 : flèche gauche + nom×count + flèche droite ──
	var nav_row := HBoxContainer.new()
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 12)
	vb.add_child(nav_row)

	var btn_prev := _make_arrow_btn("‹")
	btn_prev.pressed.connect(func() -> void: _navigate(-1))
	nav_row.add_child(btn_prev)

	_panel_title = Label.new()
	_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_title.add_theme_font_size_override("font_size", 21)
	_panel_title.add_theme_color_override("font_color", Color(0.90, 0.84, 0.62))
	nav_row.add_child(_panel_title)

	var btn_next := _make_arrow_btn("›")
	btn_next.pressed.connect(func() -> void: _navigate(1))
	nav_row.add_child(btn_next)

	# ── Row 2 : description ──
	_panel_desc = Label.new()
	_panel_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_desc.add_theme_font_size_override("font_size", 13)
	_panel_desc.add_theme_color_override("font_color", Color(0.62, 0.62, 0.74))
	vb.add_child(_panel_desc)

	# ── Row 3 : dot indicators ──
	var dot_row := HBoxContainer.new()
	dot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dot_row.add_theme_constant_override("separation", 10)
	vb.add_child(dot_row)
	_panel_dots.clear()
	for _i: int in range(CAROUSEL_ORDER.size()):
		var dot := Label.new()
		dot.text = "●"
		dot.add_theme_font_size_override("font_size", 10)
		dot_row.add_child(dot)
		_panel_dots.append(dot)

	# ── Séparateur ──
	var sep := HSeparator.new()
	var sep_style := StyleBoxFlat.new()
	sep_style.bg_color = Color(0.18, 0.18, 0.30)
	sep.add_theme_stylebox_override("separator", sep_style)
	vb.add_child(sep)

	# ── Row 4 : skins placeholder ──
	var skins_title := Label.new()
	skins_title.text = "Apparences"
	skins_title.add_theme_font_size_override("font_size", 13)
	skins_title.add_theme_color_override("font_color", Color(0.72, 0.72, 0.84))
	vb.add_child(skins_title)

	var skins_row := HBoxContainer.new()
	skins_row.alignment = BoxContainer.ALIGNMENT_CENTER
	skins_row.add_theme_constant_override("separation", 12)
	vb.add_child(skins_row)

	# Slot 1 = équipé (skin de base)
	_make_skin_slot(skins_row, "Base", true)
	# Slots 2-4 = verrouillés
	for k: int in range(1, 4):
		_make_skin_slot(skins_row, "Skin %d" % k, false)

	# ── Row 5 : retour ──
	var back := Button.new()
	back.text = "← Formation générale"
	back.custom_minimum_size = Vector2(0.0, 44.0)
	back.add_theme_font_size_override("font_size", 14)
	_style_btn(back, Color(0.08, 0.08, 0.14), Color(0.14, 0.14, 0.22))
	back.pressed.connect(_zoom_out)
	vb.add_child(back)

	_refresh_type_panel()

func _refresh_type_panel() -> void:
	if _panel_title == null or _panel_desc == null:
		return
	var count: int = (_meshes_by_type[_active_type] as Array).size()
	_panel_title.text = "%s  ×%d" % [TYPE_NAMES.get(_active_type, "?"), count]
	_panel_desc.text  = TYPE_DESCS.get(_active_type, "")

	for i: int in range(_panel_dots.size()):
		var dot: Label = _panel_dots[i] as Label
		if i == _carousel_idx:
			dot.add_theme_color_override("font_color", Color(0.90, 0.84, 0.62))
		else:
			dot.add_theme_color_override("font_color", Color(0.30, 0.30, 0.42))

func _hide_type_panel() -> void:
	if _info_panel != null:
		_info_panel.queue_free()
		_info_panel = null
	_panel_title = null
	_panel_desc  = null
	_panel_dots.clear()

func _make_skin_slot(parent: HBoxContainer, label: String, equipped: bool) -> void:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(74.0, 88.0)
	var slot_bg := StyleBoxFlat.new()
	if equipped:
		slot_bg.bg_color = Color(0.10, 0.18, 0.10)
		slot_bg.border_color = Color(0.22, 0.72, 0.36)
	else:
		slot_bg.bg_color = Color(0.07, 0.07, 0.12)
		slot_bg.border_color = Color(0.18, 0.18, 0.28)
	slot_bg.border_width_left   = 1
	slot_bg.border_width_right  = 1
	slot_bg.border_width_top    = 1
	slot_bg.border_width_bottom = 1
	slot_bg.corner_radius_top_left     = 8
	slot_bg.corner_radius_top_right    = 8
	slot_bg.corner_radius_bottom_left  = 8
	slot_bg.corner_radius_bottom_right = 8
	slot.add_theme_stylebox_override("panel", slot_bg)
	parent.add_child(slot)

	var sv := VBoxContainer.new()
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 4)
	slot.add_child(sv)

	var icon_lbl := Label.new()
	icon_lbl.text = "★" if equipped else "🔒"
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_lbl.add_theme_font_size_override("font_size", 24)
	icon_lbl.add_theme_color_override("font_color",
		Color(0.90, 0.84, 0.62) if equipped else Color(0.32, 0.32, 0.44))
	sv.add_child(icon_lbl)

	var name_lbl := Label.new()
	name_lbl.text = label
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.add_theme_color_override("font_color",
		Color(0.70, 0.80, 0.70) if equipped else Color(0.36, 0.36, 0.50))
	sv.add_child(name_lbl)

	if equipped:
		var eq_lbl := Label.new()
		eq_lbl.text = "ÉQUIPÉ"
		eq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		eq_lbl.add_theme_font_size_override("font_size", 8)
		eq_lbl.add_theme_color_override("font_color", Color(0.22, 0.72, 0.36))
		sv.add_child(eq_lbl)

func _make_arrow_btn(txt: String) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(44.0, 44.0)
	btn.add_theme_font_size_override("font_size", 28)
	_style_btn(btn, Color(0.10, 0.10, 0.18), Color(0.18, 0.18, 0.28))
	return btn

# ── UI principale ──────────────────────────────────────────────────────────
func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)
	_build_header()
	_build_bottom_nav()
	_build_back_btn()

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
	_bottom_nav = panel

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 18)
	panel.add_child(hb)

	_nav_btn(hb, "Profil",    false, _on_profil)
	_nav_btn(hb, "Codex",     true,  func(): pass)
	_nav_btn(hb, "Combattre", false, _on_combat)

func _build_back_btn() -> void:
	var btn := Button.new()
	btn.text = "‹ Retour"
	btn.custom_minimum_size = Vector2(80.0, 48.0)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(0.90, 0.87, 0.80))

	# Ancrage en haut-à-gauche, marges de 16 px
	btn.anchor_left   = 0.0
	btn.anchor_top    = 0.0
	btn.anchor_right  = 0.0
	btn.anchor_bottom = 0.0
	btn.offset_left   = 16.0
	btn.offset_top    = 16.0
	btn.offset_right  = 116.0   # 16 + 100
	btn.offset_bottom = 64.0    # 16 + 48

	# Z élevé pour passer au-dessus de tous les autres Controls du CanvasLayer
	btn.z_index = 10

	# Style sobre : fond semi-transparent sombre
	var s_normal := StyleBoxFlat.new()
	s_normal.bg_color                    = Color(0.04, 0.04, 0.09, 0.82)
	s_normal.corner_radius_top_left      = 8
	s_normal.corner_radius_top_right     = 8
	s_normal.corner_radius_bottom_left   = 8
	s_normal.corner_radius_bottom_right  = 8
	btn.add_theme_stylebox_override("normal", s_normal)

	var s_hover := StyleBoxFlat.new()
	s_hover.bg_color                   = Color(0.10, 0.10, 0.20, 0.92)
	s_hover.corner_radius_top_left     = 8
	s_hover.corner_radius_top_right    = 8
	s_hover.corner_radius_bottom_left  = 8
	s_hover.corner_radius_bottom_right = 8
	btn.add_theme_stylebox_override("hover", s_hover)

	btn.visible = false
	btn.pressed.connect(_zoom_out)
	_ui_layer.add_child(btn)
	_back_btn = btn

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

# ── Navigation scènes ──────────────────────────────────────────────────────
func _on_profil() -> void:
	pass

func _on_combat() -> void:
	GameManager.player_faction   = GameData.faction
	GameManager.opponent_faction = "egypt" if GameData.faction == "lizards" else "lizards"
	GameManager.restart()
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")

# ── Campement ─────────────────────────────────────────────────────────────────
func _spawn_camp() -> void:
	var faction: String = GameData.faction
	var col: Color = GameConstants.FACTION_COLORS.get(faction, Color.WHITE)

	# Tentes — z=9 à 11.5, X contenu dans ±4 (portrait)
	for pos: Vector3 in [
		Vector3(-3.5, 0.0,  9.5), Vector3( 0.0, 0.0,  9.2),
		Vector3( 3.0, 0.0,  9.5), Vector3(-2.0, 0.0, 11.0),
		Vector3( 2.0, 0.0, 11.2), Vector3(-4.0, 0.0, 11.5),
		Vector3( 3.8, 0.0, 11.0),
	]:
		_make_tent(pos, col)

	# Feux de camp — entre les tentes
	for pos: Vector3 in [
		Vector3(-1.0, 0.0, 10.2), Vector3( 1.5, 0.0, 10.5),
	]:
		_make_campfire(pos)

	# Bannières — encadrent l'entrée du camp (z≈9)
	for pos: Vector3 in [
		Vector3(-4.5, 0.0, 9.0), Vector3( 4.5, 0.0, 9.0),
		Vector3( 0.0, 0.0, 11.8),
	]:
		_make_banner(pos, col)

func _make_tent(pos: Vector3, faction_col: Color) -> void:
	var root := Node3D.new()
	root.position = pos

	var tent := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(2.4, 1.9, 2.8)
	tent.mesh = prism
	tent.position = Vector3(0.0, 0.95, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = faction_col.lerp(Color(0.07, 0.06, 0.04), 0.72)
	mat.roughness = 0.92
	tent.material_override = mat
	root.add_child(tent)

	# Bande décorative sur la tente
	var band := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.42, 0.12, 0.06)
	band.mesh = bm
	band.position = Vector3(0.0, 0.85, 1.41)
	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = faction_col.lerp(Color(0.0, 0.0, 0.0), 0.3)
	band.material_override = band_mat
	root.add_child(band)

	add_child(root)

func _make_campfire(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos

	# Cercle de pierres
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.22, 0.20, 0.18)
	stone_mat.roughness = 0.96
	for i: int in range(6):
		var angle: float = float(i) / 6.0 * TAU
		var stone := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.10; sm.bottom_radius = 0.13; sm.height = 0.10
		stone.mesh = sm
		stone.position = Vector3(cos(angle) * 0.42, 0.05, sin(angle) * 0.42)
		stone.material_override = stone_mat
		root.add_child(stone)

	# Braises
	var ember := MeshInstance3D.new()
	var em := CylinderMesh.new()
	em.top_radius = 0.22; em.bottom_radius = 0.28; em.height = 0.05
	ember.mesh = em; ember.position = Vector3(0.0, 0.025, 0.0)
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(0.35, 0.08, 0.0)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(0.9, 0.22, 0.0) * 0.55
	ember.material_override = ember_mat
	root.add_child(ember)

	# Flammes
	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.20; fm.height = 0.52
	flame.mesh = fm; flame.position = Vector3(0.0, 0.42, 0.0)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.42, 0.0)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.32, 0.0) * 1.1
	flame.material_override = flame_mat
	root.add_child(flame)

	# Lueur
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.85, 0.0)
	light.light_color = Color(1.0, 0.48, 0.10)
	light.light_energy = 1.8
	light.omni_range = 4.0
	root.add_child(light)

	add_child(root)

func _make_banner(pos: Vector3, faction_col: Color) -> void:
	var root := Node3D.new()
	root.position = pos

	# Poteau
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.04; pm.bottom_radius = 0.055; pm.height = 3.8
	pole.mesh = pm; pole.position = Vector3(0.0, 1.9, 0.0)
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.24, 0.18, 0.12); pole_mat.roughness = 0.88
	pole.material_override = pole_mat
	root.add_child(pole)

	# Bannière
	var flag := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.85, 1.25, 0.04)
	flag.mesh = fm; flag.position = Vector3(0.44, 3.15, 0.0)
	var flag_mat := StandardMaterial3D.new()
	flag_mat.albedo_color = faction_col
	flag_mat.emission_enabled = true
	flag_mat.emission = faction_col * 0.18
	flag_mat.roughness = 0.78
	flag.material_override = flag_mat
	root.add_child(flag)

	# Pointe dorée
	var tip := MeshInstance3D.new()
	var tm := SphereMesh.new()
	tm.radius = 0.09; tm.height = 0.18
	tip.mesh = tm; tip.position = Vector3(0.0, 3.85, 0.0)
	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_color = Color(0.82, 0.72, 0.20)
	tip_mat.emission_enabled = true; tip_mat.emission = Color(0.8, 0.7, 0.2) * 0.35
	tip_mat.metallic = 0.6
	tip.material_override = tip_mat
	root.add_child(tip)

	add_child(root)

# ── Armes Hub ─────────────────────────────────────────────────────────────────
func _add_hub_weapon(root: Node3D, unit_type: int, faction_col: Color) -> void:
	var w := MeshInstance3D.new()
	var w_mat := StandardMaterial3D.new()

	match unit_type:
		GameConstants.UnitType.PAWN:
			var m := CylinderMesh.new()
			m.top_radius = 0.025; m.bottom_radius = 0.035; m.height = 1.1
			w.mesh = m; w.position = Vector3(0.28, 0.60, 0.0)
			w.rotation_degrees = Vector3(12.0, 0.0, 8.0)
			w_mat.albedo_color = Color(0.52, 0.40, 0.20); w_mat.roughness = 0.85

		GameConstants.UnitType.ARCHER:
			var m := CylinderMesh.new()
			m.top_radius = 0.018; m.bottom_radius = 0.018; m.height = 0.68
			w.mesh = m; w.position = Vector3(0.20, 0.47, 0.10)
			w.rotation_degrees = Vector3(82.0, 0.0, 0.0)
			w_mat.albedo_color = Color(0.40, 0.26, 0.10); w_mat.roughness = 0.88

		GameConstants.UnitType.TANK:
			var m := BoxMesh.new()
			m.size = Vector3(0.07, 0.56, 0.46)
			w.mesh = m; w.position = Vector3(-0.42, 0.52, 0.0)
			w_mat.albedo_color = faction_col.darkened(0.35)
			w_mat.metallic = 0.55; w_mat.roughness = 0.4

		GameConstants.UnitType.HEALER:
			var m := CylinderMesh.new()
			m.top_radius = 0.028; m.bottom_radius = 0.038; m.height = 0.95
			w.mesh = m; w.position = Vector3(0.26, 0.52, 0.0)
			w.rotation_degrees = Vector3(5.0, 0.0, 6.0)
			w_mat.albedo_color = Color(0.82, 0.82, 0.92); w_mat.roughness = 0.75

			# Orbe en haut du bâton
			var orb := MeshInstance3D.new()
			var om := SphereMesh.new(); om.radius = 0.09; om.height = 0.18
			orb.mesh = om; orb.position = Vector3(0.26, 1.02, 0.0)
			var orb_mat := StandardMaterial3D.new()
			orb_mat.albedo_color = Color(0.38, 0.82, 0.90)
			orb_mat.emission_enabled = true; orb_mat.emission = Color(0.28, 0.72, 0.88) * 0.65
			orb.material_override = orb_mat
			root.add_child(orb)

		GameConstants.UnitType.LEADER:
			var m := BoxMesh.new()
			m.size = Vector3(0.055, 1.15, 0.13)
			w.mesh = m; w.position = Vector3(0.38, 0.72, 0.0)
			w.rotation_degrees = Vector3(0.0, 0.0, 14.0)
			w_mat.albedo_color = Color(0.80, 0.78, 0.74)
			w_mat.metallic = 0.82; w_mat.roughness = 0.18

		_:
			return

	w_mat.roughness = maxf(w_mat.roughness, 0.15)
	w.material_override = w_mat
	root.add_child(w)

func _style_btn(btn: Button, normal_col: Color, hover_col: Color) -> void:
	for pair: Array in [[normal_col, "normal"], [hover_col, "hover"]]:
		var s := StyleBoxFlat.new()
		s.bg_color = pair[0] as Color
		s.corner_radius_top_left     = 8
		s.corner_radius_top_right    = 8
		s.corner_radius_bottom_left  = 8
		s.corner_radius_bottom_right = 8
		btn.add_theme_stylebox_override(pair[1] as String, s)
