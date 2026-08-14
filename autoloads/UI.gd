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
const BG        := Color(0.271, 0.216, 0.216)  # #453737 — fond général
const CARD      := Color(0.902, 0.839, 0.686)  # #e6d6af — cartes / boutons
const CARD_LIT  := Color(0.942, 0.882, 0.745)  # hover bouton (parchemin clair)
const TEXT      := Color(1.0,   1.0,   1.0  )  # #FFFFFF — texte sur fond
const TEXT_DIM  := Color(1.0,   1.0,   1.0,  0.60)  # blanc atténué
const TEXT_CARD := Color(0.271, 0.216, 0.216)  # #453737 — texte dans les cartes
const GOLD      := Color(0.902, 0.839, 0.686)  # alias CARD (compatibilité)
const GOLD_DIM  := Color(0.902, 0.839, 0.686, 0.25)
const RED       := Color(0.80,  0.25,  0.20 )  # défaite / malus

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
# Bouton de choix narratif — fond parchemin, texte sombre, Germania One
func make_btn(height: float = 52.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0.0, height)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_stylebox_override("normal",  _card_box(CARD))
	b.add_theme_stylebox_override("hover",   _card_box(CARD_LIT))
	b.add_theme_stylebox_override("pressed", _card_box(CARD.darkened(0.08)))
	b.add_theme_stylebox_override("focus",   _card_box(CARD))
	b.add_theme_color_override("font_color",         TEXT_CARD)
	b.add_theme_color_override("font_hover_color",   TEXT_CARD)
	b.add_theme_color_override("font_pressed_color", TEXT_CARD)
	b.add_theme_font_override("font", _germania)
	b.add_theme_font_size_override("font_size", 14)
	return b

# Bouton appel-à-l'action — même style parchemin, Cinzel, plus grand
func make_cta(height: float = 62.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0.0, height)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_stylebox_override("normal",  _card_box(CARD))
	b.add_theme_stylebox_override("hover",   _card_box(CARD_LIT))
	b.add_theme_stylebox_override("pressed", _card_box(CARD.darkened(0.08)))
	b.add_theme_stylebox_override("focus",   _card_box(CARD))
	b.add_theme_color_override("font_color",         TEXT_CARD)
	b.add_theme_color_override("font_hover_color",   TEXT_CARD)
	b.add_theme_color_override("font_pressed_color", TEXT_CARD)
	b.add_theme_font_override("font", _cinzel)
	b.add_theme_font_size_override("font_size", 17)
	return b

# Bouton teinté (pour les factions) — parchemin + léger tint coloré, Germania One
func make_btn_tinted(tint: Color, height: float = 52.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0.0, height)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var card_tinted := CARD.lerp(tint, 0.12)
	b.add_theme_stylebox_override("normal",  _card_box(card_tinted))
	b.add_theme_stylebox_override("hover",   _card_box(card_tinted.lightened(0.08)))
	b.add_theme_stylebox_override("pressed", _card_box(card_tinted.darkened(0.08)))
	b.add_theme_stylebox_override("focus",   _card_box(card_tinted))
	b.add_theme_color_override("font_color",         TEXT_CARD)
	b.add_theme_color_override("font_hover_color",   TEXT_CARD)
	b.add_theme_color_override("font_pressed_color", TEXT_CARD)
	b.add_theme_font_override("font", _germania)
	b.add_theme_font_size_override("font_size", 14)
	return b

# Bouton sombre (fond BG, texte blanc) — pour "Choisir" dans les cartes faction
func make_btn_dark(height: float = 52.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0.0, height)
	b.add_theme_stylebox_override("normal",  _card_box(BG))
	b.add_theme_stylebox_override("hover",   _card_box(BG.lightened(0.10)))
	b.add_theme_stylebox_override("pressed", _card_box(BG.darkened(0.05)))
	b.add_theme_stylebox_override("focus",   _card_box(BG))
	b.add_theme_color_override("font_color",         TEXT)
	b.add_theme_color_override("font_hover_color",   TEXT)
	b.add_theme_color_override("font_pressed_color", TEXT)
	b.add_theme_font_override("font", _cinzel)
	b.add_theme_font_size_override("font_size", 15)
	return b

# ── Factory — séparateur ──────────────────────────────────────────
func sep() -> HSeparator:
	var s := HSeparator.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.18)
	style.content_margin_top    = 0.5
	style.content_margin_bottom = 0.5
	s.add_theme_stylebox_override("separator", style)
	return s

# ── Factory — carte encadrée (parchemin) ──────────────────────────
func card(padding: float = 14.0) -> PanelContainer:
	var pc := PanelContainer.new()
	var style := _card_box_padded(CARD, padding)
	pc.add_theme_stylebox_override("panel", style)
	return pc

# ── Background plein écran ────────────────────────────────────────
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

# ── Privé ─────────────────────────────────────────────────────────
func _card_box(bg_color: Color) -> StyleBoxFlat:
	return _card_box_padded(bg_color, 12.0)

func _card_box_padded(bg_color: Color, padding: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg_color
	s.corner_radius_top_left     = 5
	s.corner_radius_top_right    = 5
	s.corner_radius_bottom_left  = 5
	s.corner_radius_bottom_right = 5
	s.content_margin_left   = padding
	s.content_margin_right  = padding
	s.content_margin_top    = padding
	s.content_margin_bottom = padding
	return s
