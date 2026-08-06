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
	_trait_lbl.text   = "Trait dominant : %s" % dom.to_upper()
	_profile_lbl.text = PersonalitySystem.get_profile_description()

	var col: Color = GameConstants.FACTION_COLORS.get(faction, UI.TEXT)
	_faction_lbl.add_theme_color_override("font_color", col)
	# ELO reste sombre dans sa carte parchemin
	_elo_lbl.add_theme_color_override("font_color", UI.TEXT_CARD)

func _on_play_pressed() -> void:
	EventBus.scene_requested.emit("battle")

func _build_ui() -> void:
	UI.bg(self)

	# Bouton reset — coin haut droit en overlay
	var reset_btn := UI.make_btn(40)
	reset_btn.text = "↺"
	reset_btn.tooltip_text  = "Réinitialiser"
	reset_btn.anchor_left   = 1.0
	reset_btn.anchor_right  = 1.0
	reset_btn.anchor_top    = 0.0
	reset_btn.anchor_bottom = 0.0
	reset_btn.offset_left   = -54.0
	reset_btn.offset_right  = -10.0
	reset_btn.offset_top    = 10.0
	reset_btn.offset_bottom = 50.0
	reset_btn.pressed.connect(func():
		GameData.reset()
		EventBus.scene_requested.emit("main_menu"))
	add_child(reset_btn)

	# ScrollContainer
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",  28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	margin.add_child(vb)

	vb.add_child(UI.sp(64))

	# Nom du commandant
	_leader_lbl = UI.lbl("", 26, UI.TEXT)
	vb.add_child(_leader_lbl)

	# Faction
	_faction_lbl = UI.lbl("", 14, UI.TEXT)
	vb.add_child(_faction_lbl)

	vb.add_child(UI.sep())

	# ELO + rang dans une carte
	var elo_card := UI.card(14)
	var elo_vb   := VBoxContainer.new()
	elo_vb.add_theme_constant_override("separation", 4)
	elo_card.add_child(elo_vb)
	_elo_lbl  = UI.lbl("", 22, UI.TEXT_CARD)
	_rank_lbl = UI.lbl("", 13, UI.TEXT_CARD)
	elo_vb.add_child(_elo_lbl)
	elo_vb.add_child(_rank_lbl)
	vb.add_child(elo_card)

	vb.add_child(UI.sep())

	# Trait dominant
	_trait_lbl = UI.lbl("", 13, UI.TEXT_DIM)
	vb.add_child(_trait_lbl)

	# Description personnalité
	_profile_lbl = UI.lbl_wrap("", 14, UI.TEXT_DIM)
	vb.add_child(_profile_lbl)

	vb.add_child(UI.sp(24))

	# CTA — Lancer une bataille
	_play_btn = UI.make_cta(64)
	_play_btn.text = "⚔  Lancer une bataille"
	_play_btn.pressed.connect(_on_play_pressed)
	vb.add_child(_play_btn)

	vb.add_child(UI.sp(32))
