extends Control

var _leader_lbl:  Label
var _faction_lbl: Label
var _elo_lbl:     Label
var _rank_lbl:    Label
var _trait_lbl:   Label
var _profile_lbl: Label
var _play_btn:    Button

func _ready() -> void:
	ReputationSystem.elo_changed.connect(func(_f, _v, _d): _refresh())
	PersonalitySystem.traits_changed.connect(func(_t): _refresh())
	_build_ui()
	_refresh()

func _refresh() -> void:
	if _leader_lbl == null:
		return
	var faction: String = GameData.faction_id
	var elo:     float  = ReputationSystem.get_elo(faction)
	var rank:    String = ReputationSystem.get_rank_label(faction)
	var dom:     String = PersonalitySystem.get_dominant()

	_leader_lbl.text  = GameData.leader_name
	_faction_lbl.text = GameConstants.FACTION_LABELS.get(faction, faction.to_upper())
	_elo_lbl.text     = "ELO : %.0f" % elo
	_rank_lbl.text    = rank
	_trait_lbl.text   = "Personnalité dominante : %s" % dom.to_upper()
	_profile_lbl.text = PersonalitySystem.get_profile_description()

	var col: Color = GameConstants.FACTION_COLORS.get(faction, Color.WHITE)
	_faction_lbl.add_theme_color_override("font_color", col)
	_elo_lbl.add_theme_color_override("font_color", col)

func _on_play_pressed() -> void:
	EventBus.scene_requested.emit("battle")

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.05, 0.08)
	add_child(bg)

	# Bouton reset coin haut droit
	var reset_btn := Button.new()
	reset_btn.text = "↺"
	reset_btn.tooltip_text = "Réinitialiser la partie"
	reset_btn.anchor_left   = 1.0
	reset_btn.anchor_right  = 1.0
	reset_btn.anchor_top    = 0.0
	reset_btn.anchor_bottom = 0.0
	reset_btn.offset_left   = -56.0
	reset_btn.offset_right  = -8.0
	reset_btn.offset_top    = 6.0
	reset_btn.offset_bottom = 50.0
	reset_btn.pressed.connect(func():
		GameData.reset()
		EventBus.scene_requested.emit("main_menu"))
	add_child(reset_btn)

	# Tout le contenu dans un ScrollContainer pour gérer les petits écrans
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",  24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	margin.add_child(vb)

	# Marge haute
	var top_spacer := Control.new()
	top_spacer.custom_minimum_size = Vector2(0.0, 50.0)
	vb.add_child(top_spacer)

	_leader_lbl = _lbl("", 22, Color(1.0, 0.95, 0.8))
	vb.add_child(_leader_lbl)

	_faction_lbl = _lbl("", 14, Color.WHITE)
	vb.add_child(_faction_lbl)

	_elo_lbl = _lbl("", 18, Color.WHITE)
	vb.add_child(_elo_lbl)

	_rank_lbl = _lbl("", 14, Color(0.7, 0.7, 0.8))
	vb.add_child(_rank_lbl)

	vb.add_child(HSeparator.new())

	_trait_lbl = _lbl("", 14, Color(0.7, 0.8, 0.7))
	vb.add_child(_trait_lbl)

	_profile_lbl = Label.new()
	_profile_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_profile_lbl.add_theme_font_size_override("font_size", 14)
	_profile_lbl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	vb.add_child(_profile_lbl)

	# Séparateur visuel
	var sep2 := HSeparator.new()
	sep2.custom_minimum_size = Vector2(0.0, 24.0)
	vb.add_child(sep2)

	# Bouton play — dans le VBox, toujours visible
	_play_btn = Button.new()
	_play_btn.text = "⚔  Lancer une bataille"
	_play_btn.custom_minimum_size = Vector2(0.0, 58.0)
	_play_btn.pressed.connect(_on_play_pressed)
	vb.add_child(_play_btn)

func _lbl(text: String, sz: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", color)
	return l
