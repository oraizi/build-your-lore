extends Node3D

var _ui_layer:   CanvasLayer
var _skin_popup: Control = null

# Parade formation : 20 unités centrées en x, face à la caméra
# type : 0=LEADER 1=TANK 2=ARCHER 3=HEALER 4=PAWN
const PARADE_FORMATION: Array = [
	# Première ligne — Pawns
	{"type": 4, "x": -8.0, "z": 0.0},
	{"type": 4, "x": -4.0, "z": 0.0},
	{"type": 4, "x":  0.0, "z": 0.0},
	{"type": 4, "x":  4.0, "z": 0.0},
	{"type": 4, "x":  8.0, "z": 0.0},
	# Deuxième ligne — Pawns
	{"type": 4, "x": -6.0, "z": 2.5},
	{"type": 4, "x": -2.0, "z": 2.5},
	{"type": 4, "x":  2.0, "z": 2.5},
	{"type": 4, "x":  6.0, "z": 2.5},
	# Troisième ligne — Archers
	{"type": 2, "x": -6.0, "z": 5.0},
	{"type": 2, "x": -2.0, "z": 5.0},
	{"type": 2, "x":  2.0, "z": 5.0},
	{"type": 2, "x":  6.0, "z": 5.0},
	# Quatrième ligne — Tanks + Healers
	{"type": 1, "x": -5.0, "z": 7.5},
	{"type": 3, "x": -1.5, "z": 7.5},
	{"type": 3, "x":  1.5, "z": 7.5},
	{"type": 1, "x":  5.0, "z": 7.5},
	# Cinquième ligne — Leader + Tanks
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
	env.background_mode  = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.04, 0.09)
	env.ambient_light_color  = Color(0.22, 0.24, 0.38)
	env.ambient_light_energy = 0.70
	env_node.environment = env
	add_child(env_node)

func _setup_camera() -> void:
	var cam := Camera3D.new()
	# Portrait : parade vue de face légèrement en contre-plongée
	cam.position         = Vector3(0.0, 8.0, -16.0)
	cam.rotation_degrees = Vector3(-20.0, 180.0, 0.0)
	add_child(cam)

func _spawn_floor() -> void:
	var mi  := MeshInstance3D.new()
	var pln := PlaneMesh.new()
	pln.size       = Vector2(32.0, 24.0)
	mi.mesh        = pln
	mi.position    = Vector3(0.0, -0.05, 5.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.07, 0.07, 0.11)
	mat.roughness    = 0.95
	mi.material_override = mat
	add_child(mi)

# ── Armée ──────────────────────────────────────────────────────────────
func _spawn_army() -> void:
	var faction: String = GameData.faction
	var col:  Color = GameConstants.FACTION_COLORS.get(faction, Color.WHITE)
	var dark: Color = GameConstants.FACTION_DARK.get(faction, Color.GRAY)

	for i: int in range(PARADE_FORMATION.size()):
		var entry: Dictionary = PARADE_FORMATION[i]
		var unit_type: int    = int(entry["type"])

		var root := Node3D.new()
		root.name     = "u%d" % i
		root.position = Vector3(float(entry["x"]), 0.0, float(entry["z"]))

		var mi  := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.65

		match unit_type:
			GameConstants.UnitType.LEADER:
				var m       := CapsuleMesh.new()
				m.radius    = 0.42
				m.height    = 1.35
				mi.mesh     = m
				mi.position = Vector3(0.0, 0.72, 0.0)
				mat.albedo_color     = dark
				mat.emission_enabled = true
				mat.emission         = col * 0.55
			GameConstants.UnitType.TANK:
				var m   := BoxMesh.new()
				m.size  = Vector3(0.72, 1.02, 0.72)
				mi.mesh = m
				mi.position = Vector3(0.0, 0.56, 0.0)
				mat.albedo_color = col
			GameConstants.UnitType.ARCHER:
				var m       := CapsuleMesh.new()
				m.radius    = 0.24
				m.height    = 0.84
				mi.mesh     = m
				mi.position = Vector3(0.0, 0.47, 0.0)
				mat.albedo_color = col
			GameConstants.UnitType.HEALER:
				var m       := CapsuleMesh.new()
				m.radius    = 0.22
				m.height    = 0.76
				mi.mesh     = m
				mi.position = Vector3(0.0, 0.43, 0.0)
				mat.albedo_color = Color(0.90, 0.90, 0.96)
			_:  # PAWN
				var m       := CapsuleMesh.new()
				m.radius    = 0.22
				m.height    = 0.74
				mi.mesh     = m
				mi.position = Vector3(0.0, 0.42, 0.0)
				mat.albedo_color = col

		mi.material_override = mat
		root.add_child(mi)

		# Zone cliquable (input_ray_pickable = true par défaut)
		var area       := Area3D.new()
		var col_shape  := CollisionShape3D.new()
		var sphere     := SphereShape3D.new()
		sphere.radius  = 0.75
		col_shape.shape = sphere
		area.add_child(col_shape)
		area.position = mi.position
		area.input_event.connect(
			func(_cam: Camera3D, ev: InputEvent, _pos: Vector3, _norm: Vector3, _idx: int) -> void:
				var pressed: bool = false
				if ev is InputEventMouseButton:
					pressed = (ev as InputEventMouseButton).pressed
				elif ev is InputEventScreenTouch:
					pressed = (ev as InputEventScreenTouch).pressed
				if pressed:
					_show_skin_popup()
		)
		root.add_child(area)
		add_child(root)

# ── Popup skin ─────────────────────────────────────────────────────────
func _show_skin_popup() -> void:
	if _skin_popup != null: return

	_skin_popup = PanelContainer.new()
	_skin_popup.anchor_left   = 0.08
	_skin_popup.anchor_top    = 0.28
	_skin_popup.anchor_right  = 0.92
	_skin_popup.anchor_bottom = 0.72
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.06, 0.12, 0.97)
	bg.corner_radius_top_left     = 16
	bg.corner_radius_top_right    = 16
	bg.corner_radius_bottom_left  = 16
	bg.corner_radius_bottom_right = 16
	_skin_popup.add_theme_stylebox_override("panel", bg)
	_ui_layer.add_child(_skin_popup)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	_skin_popup.add_child(vb)

	var title: Label = Label.new()
	title.text = "Apparences"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.90, 0.84, 0.62))
	vb.add_child(title)

	var sub: Label = Label.new()
	sub.text = "Skins bientôt disponibles.\nGagnez des combats pour en débloquer."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.52, 0.52, 0.64))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)

	var close: Button = Button.new()
	close.text = "Fermer"
	close.custom_minimum_size = Vector2(200.0, 50.0)
	close.add_theme_font_size_override("font_size", 15)
	_style_btn(close, Color(0.14, 0.14, 0.22), Color(0.22, 0.22, 0.36))
	close.pressed.connect(func():
		_skin_popup.queue_free()
		_skin_popup = null
	)
	vb.add_child(close)

# ── UI ─────────────────────────────────────────────────────────────────
func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)
	_build_header()
	_build_bottom_nav()

func _build_header() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.anchor_left   = 0.0
	panel.anchor_top    = 0.0
	panel.anchor_right  = 1.0
	panel.anchor_bottom = 0.0
	panel.offset_bottom = 96.0
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.03, 0.08, 0.93)
	panel.add_theme_stylebox_override("panel", bg)
	_ui_layer.add_child(panel)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	panel.add_child(hb)

	# Badge faction
	var is_lizards: bool = GameData.faction == "lizards"
	var faction_lbl: Label = Label.new()
	faction_lbl.text = "⚔ LÉZARDS" if is_lizards else "☥ EGYPT"
	faction_lbl.add_theme_font_size_override("font_size", 13)
	faction_lbl.add_theme_color_override("font_color",
		Color(0.13, 0.77, 0.37) if is_lizards else Color(0.96, 0.62, 0.04))
	hb.add_child(faction_lbl)

	var sep1: Label = Label.new()
	sep1.text = "│"
	sep1.add_theme_color_override("font_color", Color(0.28, 0.28, 0.40))
	hb.add_child(sep1)

	# Dirigeant + trait
	var name_vb: VBoxContainer = VBoxContainer.new()
	hb.add_child(name_vb)

	var name_lbl: Label = Label.new()
	name_lbl.text = GameData.dirigeant_name
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", Color(0.90, 0.87, 0.80))
	name_vb.add_child(name_lbl)

	var trait_lbl: Label = Label.new()
	trait_lbl.text = PersonalitySystem.get_dominant().capitalize()
	trait_lbl.add_theme_font_size_override("font_size", 11)
	trait_lbl.add_theme_color_override("font_color", Color(0.50, 0.50, 0.64))
	name_vb.add_child(trait_lbl)

	var sep2: Label = Label.new()
	sep2.text = "│"
	sep2.add_theme_color_override("font_color", Color(0.28, 0.28, 0.40))
	hb.add_child(sep2)

	# Coins + Réputation
	var stats_vb: VBoxContainer = VBoxContainer.new()
	hb.add_child(stats_vb)

	var coins_lbl: Label = Label.new()
	coins_lbl.text = "💰 %d" % GameData.coins
	coins_lbl.add_theme_font_size_override("font_size", 13)
	coins_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.22))
	stats_vb.add_child(coins_lbl)

	var rep_lbl: Label = Label.new()
	rep_lbl.text = "⭐ %d rép." % GameData.reputation
	rep_lbl.add_theme_font_size_override("font_size", 13)
	rep_lbl.add_theme_color_override("font_color", Color(0.62, 0.72, 0.96))
	stats_vb.add_child(rep_lbl)

func _build_bottom_nav() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.anchor_left   = 0.0
	panel.anchor_top    = 0.84
	panel.anchor_right  = 1.0
	panel.anchor_bottom = 1.0
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.03, 0.08, 0.94)
	bg.corner_radius_top_left  = 18
	bg.corner_radius_top_right = 18
	panel.add_theme_stylebox_override("panel", bg)
	_ui_layer.add_child(panel)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 18)
	panel.add_child(hb)

	_nav_btn(hb, "Profil",     false, _on_profil)
	_nav_btn(hb, "Codex",      true,  func(): pass)
	_nav_btn(hb, "Combattre",  false, _on_combat)

func _nav_btn(parent: HBoxContainer, lbl: String, grayed: bool, cb: Callable) -> void:
	var btn: Button = Button.new()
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

# ── Navigation ─────────────────────────────────────────────────────────
func _on_profil() -> void:
	# TODO: scène Profil
	pass

func _on_combat() -> void:
	GameManager.player_faction   = GameData.faction
	GameManager.opponent_faction = "egypt" if GameData.faction == "lizards" else "lizards"
	GameManager.restart()
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")

func _style_btn(btn: Button, normal_col: Color, hover_col: Color) -> void:
	for pair: Array in [[normal_col, "normal"], [hover_col, "hover"]]:
		var s: StyleBoxFlat = StyleBoxFlat.new()
		s.bg_color = pair[0] as Color
		s.corner_radius_top_left     = 8
		s.corner_radius_top_right    = 8
		s.corner_radius_bottom_left  = 8
		s.corner_radius_bottom_right = 8
		btn.add_theme_stylebox_override(pair[1] as String, s)
