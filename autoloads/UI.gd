extends Node

# ── Polices ────────────────────────────────────────────────────────
const FONT_CINZEL    := "res://assets/fonts/Cinzel-Regular.ttf"
const FONT_GERMANIA  := "res://assets/fonts/GermaniaOne-Regular.ttf"

var _cinzel:   FontFile
var _germania: FontFile

func _ready() -> void:
	_cinzel   = load(FONT_CINZEL)
	_germania = load(FONT_GERMANIA)

# ── Palette "Parchemin & encre" ────────────────────────────────────
const BG       := Color(0.054, 0.043, 0.031)
const CARD     := Color(0.108, 0.086, 0.062)
const CARD_LIT := Color(0.148, 0.118, 0.086)
const TEXT     := Color(0.910, 0.870, 0.748)
const TEXT_DIM := Color(0.615, 0.568, 0.440)
const GOLD     := Color(0.784, 0.588, 0.165)
const GOLD_DIM := Color(0.784, 0.588, 0.165, 0.30)
const RED      := Color(0.545, 0.227, 0.122)

# ── Factory — labels ───────────────────────────────────────────────
func lbl(text: String, sz: int, col: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func lbl_wrap(text: String, sz: int, col: Color = TEXT) -> Label:
	var l := lbl(text, sz, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

# Titre en Cinzel (noms de scène, "La bataille est perdue", etc.)
func lbl_title(text: String, sz: int, col: Color = GOLD) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _cinzel)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func lbl_title_wrap(text: String, sz: int, col: Color = GOLD) -> Label:
	var l := lbl_title(text, sz, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

# ── Factory — boutons ──────────────────────────────────────────────
# Bouton de choix narratif — police Germania One
func make_btn(height: float = 52.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0.0, height)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_stylebox_override("normal",  _box(CARD,     GOLD_DIM))
	b.add_theme_stylebox_override("hover",   _box(CARD_LIT, GOLD))
	b.add_theme_stylebox_override("pressed", _box(CARD.darkened(0.15), GOLD))
	b.add_theme_stylebox_override("focus",   _box(CARD,     GOLD_DIM))
	b.add_theme_color_override("font_color",         TEXT)
	b.add_theme_color_override("font_hover_color",   TEXT)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_font_override("font", _germania)
	b.add_theme_font_size_override("font_size", 14)
	return b

# Bouton appel-à-l'action — police Cinzel, doré proéminent
func make_cta(height: float = 62.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0.0, height)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bg_n := Color(0.18, 0.13, 0.06)
	var bg_h := Color(0.24, 0.18, 0.08)
	b.add_theme_stylebox_override("normal",  _box(bg_n, GOLD))
	b.add_theme_stylebox_override("hover",   _box(bg_h, GOLD))
	b.add_theme_stylebox_override("pressed", _box(bg_n.darkened(0.2), GOLD))
	b.add_theme_stylebox_override("focus",   _box(bg_n, GOLD))
	b.add_theme_color_override("font_color",         GOLD)
	b.add_theme_color_override("font_hover_color",   Color(0.92, 0.75, 0.30))
	b.add_theme_color_override("font_pressed_color", GOLD.darkened(0.15))
	b.add_theme_font_override("font", _cinzel)
	b.add_theme_font_size_override("font_size", 17)
	return b

# Bouton teinté (pour les factions) — police Germania One
func make_btn_tinted(tint: Color, height: float = 52.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0.0, height)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var dim := Color(tint.r, tint.g, tint.b, 0.30)
	b.add_theme_stylebox_override("normal",  _box(CARD,     dim))
	b.add_theme_stylebox_override("hover",   _box(CARD_LIT, tint))
	b.add_theme_stylebox_override("pressed", _box(CARD.darkened(0.15), tint))
	b.add_theme_stylebox_override("focus",   _box(CARD,     dim))
	b.add_theme_color_override("font_color",         TEXT)
	b.add_theme_color_override("font_hover_color",   tint.lightened(0.25))
	b.add_theme_color_override("font_pressed_color", tint)
	b.add_theme_font_override("font", _germania)
	b.add_theme_font_size_override("font_size", 14)
	return b

# ── Factory — séparateur doré ──────────────────────────────────────
func sep() -> HSeparator:
	var s := HSeparator.new()
	var style := StyleBoxFlat.new()
	style.bg_color = GOLD_DIM
	style.content_margin_top    = 0.5
	style.content_margin_bottom = 0.5
	s.add_theme_stylebox_override("separator", style)
	return s

# ── Factory — carte encadrée ───────────────────────────────────────
func card(padding: float = 14.0) -> PanelContainer:
	var pc := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = CARD
	style.border_width_top    = 1
	style.border_width_bottom = 1
	style.border_width_left   = 1
	style.border_width_right  = 1
	style.border_color = GOLD_DIM
	style.corner_radius_top_left     = 6
	style.corner_radius_top_right    = 6
	style.corner_radius_bottom_left  = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left   = padding
	style.content_margin_right  = padding
	style.content_margin_top    = padding
	style.content_margin_bottom = padding
	pc.add_theme_stylebox_override("panel", style)
	return pc

# ── Background plein écran ─────────────────────────────────────────
func bg(node: Control) -> void:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.color = BG
	node.add_child(r)

# ── Spacer ─────────────────────────────────────────────────────────
func sp(h: float) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0.0, h)
	return s

func sp_flex() -> Control:
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return s

# ── Privé ──────────────────────────────────────────────────────────
func _box(bg_color: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg_color
	s.border_width_top    = 1
	s.border_width_bottom = 1
	s.border_width_left   = 1
	s.border_width_right  = 1
	s.border_color = border
	s.corner_radius_top_left     = 5
	s.corner_radius_top_right    = 5
	s.corner_radius_bottom_left  = 5
	s.corner_radius_bottom_right = 5
	s.content_margin_left   = 16
	s.content_margin_right  = 16
	s.content_margin_top    = 10
	s.content_margin_bottom = 10
	return s
