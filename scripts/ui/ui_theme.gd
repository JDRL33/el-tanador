class_name UiTheme
extends RefCounted

## Single source of truth for the game's UI look. Builds a Theme at runtime
## from the bundled OFL fonts so scenes only need to declare type variations.

const FONT_CINZEL_PATH := "res://assets/fonts/Cinzel.ttf"
const FONT_INTER_PATH := "res://assets/fonts/Inter.ttf"

# OpenType axis tags as big-endian 32-bit integers ("wght", "opsz").
const TAG_WGHT := 0x77676874
const TAG_OPSZ := 0x6f70737a

const COLOR_INK := Color("1a1014")
const COLOR_CREAM := Color("fff2dc")
const COLOR_GOLD := Color("f3b65f")
const COLOR_GOLD_HOVER := Color("ffd48d")
const COLOR_GOLD_PRESSED := Color("d99b48")
const COLOR_TEXT := Color("f6ead7")
const COLOR_TEXT_MUTED := Color(0.965, 0.918, 0.843, 0.86)
const COLOR_TEXT_FAINT := Color(0.965, 0.918, 0.843, 0.6)
const COLOR_GOLD_SOFT := Color(0.953, 0.714, 0.373, 0.92)

static var _theme: Theme = null


static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build_theme()
	return _theme


static func _build_theme() -> Theme:
	var theme := Theme.new()

	var inter_regular := _font(FONT_INTER_PATH, 430)
	var inter_medium := _font(FONT_INTER_PATH, 550)
	var inter_semibold := _font(FONT_INTER_PATH, 640)
	var inter_bold := _font(FONT_INTER_PATH, 760)
	var inter_eyebrow := _font(FONT_INTER_PATH, 660, 3)
	var inter_subtitle := _font(FONT_INTER_PATH, 760, 5)
	var cinzel_title := _font(FONT_CINZEL_PATH, 820)
	var cinzel_hud := _font(FONT_CINZEL_PATH, 700)

	theme.default_font = inter_regular
	theme.default_font_size = 18

	theme.set_font("font", &"Label", inter_regular)
	theme.set_font_size("font_size", &"Label", 18)
	theme.set_color("font_color", &"Label", COLOR_TEXT)
	theme.set_color("font_shadow_color", &"Label", Color(0.04, 0.02, 0.03, 0.55))
	theme.set_constant("shadow_offset_x", &"Label", 0)
	theme.set_constant("shadow_offset_y", &"Label", 2)
	theme.set_constant("line_spacing", &"Label", 4)

	_define_label(theme, &"TitleLabel", cinzel_title, 84, COLOR_CREAM, 5)
	_define_label(theme, &"SubtitleLabel", inter_subtitle, 21, COLOR_GOLD, 3)
	_define_label(theme, &"EyebrowLabel", inter_eyebrow, 13, COLOR_GOLD_SOFT, 2)
	_define_label(theme, &"BodyLabel", inter_regular, 18, COLOR_TEXT_MUTED, 2)
	_define_label(theme, &"CaptionLabel", inter_regular, 14, COLOR_TEXT_FAINT, 2)
	_define_label(theme, &"FooterLabel", inter_medium, 13, _with_alpha(COLOR_TEXT, 0.46), 1)
	_define_label(theme, &"HudTitleLabel", cinzel_hud, 48, COLOR_CREAM, 4)
	_define_label(theme, &"HudBodyLabel", inter_regular, 17, COLOR_TEXT_MUTED, 2)
	_define_label(theme, &"BossNameLabel", _font(FONT_CINZEL_PATH, 700), 24, COLOR_CREAM, 3)
	_define_label(theme, &"OverlayTitleLabel", _font(FONT_CINZEL_PATH, 820), 58, COLOR_CREAM, 5)
	_define_label(theme, &"OverlayBodyLabel", inter_regular, 19, COLOR_TEXT_MUTED, 2)
	_define_label(theme, &"ToastLabel", inter_semibold, 19, COLOR_CREAM, 3)
	_define_label(theme, &"HudSmallLabel", inter_medium, 14, COLOR_TEXT_FAINT, 1)
	_define_label(theme, &"ObjectiveLabel", inter_semibold, 17, COLOR_CREAM, 2)
	_define_label(theme, &"CinematicSubtitleLabel", inter_medium, 22, COLOR_CREAM, 3)
	_define_label(theme, &"TitleCardLabel", _font(FONT_CINZEL_PATH, 860), 92, COLOR_CREAM, 6)
	_define_label(theme, &"TitleCardSubtitleLabel", _font(FONT_INTER_PATH, 600, 4), 17, COLOR_GOLD, 3)
	_define_label(theme, &"CinematicKickerLabel", _font(FONT_INTER_PATH, 650, 4), 14, COLOR_GOLD_SOFT, 2)
	_define_label(theme, &"PromptLabel", inter_semibold, 18, COLOR_CREAM, 2)
	theme.set_constant("outline_size", &"PromptLabel", 6)
	theme.set_color("font_outline_color", &"PromptLabel", Color(0.05, 0.03, 0.045, 0.9))

	# Primary call-to-action.
	_define_button(
		theme,
		&"PrimaryButton",
		inter_bold,
		20,
		_box(COLOR_GOLD, Color(1.0, 0.92, 0.76, 0.5), 1, 12, 28, 17, Color(0.95, 0.58, 0.23, 0.22), 16, Vector2(0, 6)),
		_box(COLOR_GOLD_HOVER, Color(1.0, 0.95, 0.82, 0.8), 1, 12, 28, 17, Color(0.98, 0.66, 0.3, 0.32), 20, Vector2(0, 8)),
		_box(COLOR_GOLD_PRESSED, Color(0.95, 0.85, 0.66, 0.5), 1, 12, 28, 17, Color(0.8, 0.45, 0.15, 0.18), 8, Vector2(0, 3)),
		_box(Color(0.96, 0.72, 0.4, 0.16), Color(1.0, 0.9, 0.75, 0.14), 1, 12, 28, 17),
		_focus_box(Color("fff7e6"), 13, 4, 2),
		{
			&"font_color": COLOR_INK,
			&"font_hover_color": COLOR_INK,
			&"font_pressed_color": COLOR_INK,
			&"font_focus_color": COLOR_INK,
			&"font_hover_pressed_color": COLOR_INK,
			&"font_disabled_color": _with_alpha(COLOR_INK, 0.45),
		}
	)

	# Secondary outlined action.
	_define_button(
		theme,
		&"SecondaryButton",
		inter_semibold,
		18,
		_box(Color(0.075, 0.043, 0.06, 0.82), Color(1.0, 0.82, 0.6, 0.28), 1, 12, 26, 16),
		_box(Color(0.14, 0.08, 0.095, 0.92), Color(1.0, 0.82, 0.6, 0.62), 1, 12, 26, 16),
		_box(Color(0.05, 0.03, 0.04, 0.94), Color(1.0, 0.82, 0.6, 0.5), 1, 12, 26, 16),
		_box(Color(0.06, 0.036, 0.05, 0.52), Color(1.0, 0.82, 0.6, 0.1), 1, 12, 26, 16),
		_focus_box(COLOR_GOLD_HOVER, 13, 4, 2),
		{
			&"font_color": COLOR_CREAM,
			&"font_hover_color": COLOR_GOLD_HOVER,
			&"font_pressed_color": COLOR_GOLD,
			&"font_focus_color": COLOR_CREAM,
			&"font_hover_pressed_color": COLOR_GOLD_HOVER,
			&"font_disabled_color": _with_alpha(COLOR_TEXT, 0.38),
		}
	)

	# Low-emphasis text action.
	_define_button(
		theme,
		&"GhostButton",
		inter_medium,
		14,
		_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 8, 12, 7),
		_box(Color(1, 1, 1, 0.07), Color(0, 0, 0, 0), 0, 8, 12, 7),
		_box(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 8, 12, 7),
		_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 8, 12, 7),
		_focus_box(_with_alpha(COLOR_GOLD, 0.65), 9, 0, 1),
		{
			&"font_color": COLOR_TEXT_FAINT,
			&"font_hover_color": COLOR_TEXT,
			&"font_pressed_color": COLOR_GOLD,
			&"font_focus_color": COLOR_CREAM,
			&"font_hover_pressed_color": COLOR_GOLD_HOVER,
			&"font_disabled_color": _with_alpha(COLOR_TEXT, 0.25),
		}
	)

	# Round primary action for the sling (touch controls).
	_define_button(
		theme,
		&"TouchSlingButton",
		inter_bold,
		22,
		_box(COLOR_GOLD, Color(1.0, 0.95, 0.82, 0.8), 2, 999, 14, 14, Color(0.95, 0.58, 0.23, 0.35), 22, Vector2(0, 8)),
		_box(COLOR_GOLD_HOVER, Color(1.0, 0.98, 0.9, 0.95), 2, 999, 14, 14, Color(0.98, 0.66, 0.3, 0.45), 26, Vector2(0, 10)),
		_box(COLOR_GOLD_PRESSED, Color(0.95, 0.85, 0.66, 0.7), 2, 999, 14, 14, Color(0.8, 0.45, 0.15, 0.25), 10, Vector2(0, 4)),
		_box(Color(0.12, 0.07, 0.09, 0.72), Color(1.0, 0.84, 0.64, 0.22), 2, 999, 14, 14),
		_focus_box(Color("fff7e6"), 999, 4, 2),
		{
			&"font_color": COLOR_INK,
			&"font_hover_color": COLOR_INK,
			&"font_pressed_color": COLOR_INK,
			&"font_focus_color": COLOR_INK,
			&"font_hover_pressed_color": COLOR_INK,
			&"font_disabled_color": _with_alpha(COLOR_TEXT, 0.35),
		}
	)

	# Round dodge action (touch controls).
	_define_button(
		theme,
		&"TouchDashButton",
		_font(FONT_INTER_PATH, 720),
		15,
		_box(Color(0.075, 0.043, 0.06, 0.8), Color(1.0, 0.82, 0.6, 0.42), 2, 999, 12, 12),
		_box(Color(0.14, 0.08, 0.095, 0.92), Color(1.0, 0.82, 0.6, 0.75), 2, 999, 12, 12),
		_box(Color(0.05, 0.03, 0.04, 0.94), Color(1.0, 0.82, 0.6, 0.55), 2, 999, 12, 12),
		_box(Color(0.06, 0.036, 0.05, 0.45), Color(1.0, 0.82, 0.6, 0.1), 2, 999, 12, 12),
		_focus_box(COLOR_GOLD_HOVER, 999, 3, 2),
		{
			&"font_color": COLOR_CREAM,
			&"font_hover_color": COLOR_GOLD_HOVER,
			&"font_pressed_color": COLOR_GOLD,
			&"font_focus_color": COLOR_CREAM,
			&"font_hover_pressed_color": COLOR_GOLD_HOVER,
			&"font_disabled_color": _with_alpha(COLOR_TEXT, 0.3),
		}
	)

	# Round contextual interaction button (call sheep, interact, talk).
	_define_button(
		theme,
		&"TouchInteractButton",
		_font(FONT_INTER_PATH, 700),
		14,
		_box(Color(0.06, 0.15, 0.17, 0.86), Color(0.62, 0.9, 0.86, 0.6), 2, 999, 12, 12),
		_box(Color(0.1, 0.24, 0.26, 0.95), Color(0.75, 0.98, 0.94, 0.9), 2, 999, 12, 12),
		_box(Color(0.04, 0.1, 0.12, 0.95), Color(0.6, 0.86, 0.82, 0.7), 2, 999, 12, 12),
		_box(Color(0.06, 0.1, 0.11, 0.45), Color(0.6, 0.86, 0.82, 0.15), 2, 999, 12, 12),
		_focus_box(Color("c8fff4"), 999, 3, 2),
		{
			&"font_color": COLOR_CREAM,
			&"font_hover_color": Color("d9fff7"),
			&"font_pressed_color": COLOR_GOLD_HOVER,
			&"font_focus_color": COLOR_CREAM,
			&"font_hover_pressed_color": COLOR_GOLD_HOVER,
			&"font_disabled_color": _with_alpha(COLOR_TEXT, 0.3),
		}
	)

	# Compact pause/menu button for the battle HUD.
	_define_button(
		theme,
		&"HudPauseButton",
		_font(FONT_INTER_PATH, 660),
		14,
		_box(Color(0.075, 0.043, 0.06, 0.78), Color(1.0, 0.82, 0.6, 0.28), 1, 12, 18, 12),
		_box(Color(0.14, 0.08, 0.095, 0.92), Color(1.0, 0.82, 0.6, 0.62), 1, 12, 18, 12),
		_box(Color(0.05, 0.03, 0.04, 0.94), Color(1.0, 0.82, 0.6, 0.5), 1, 12, 18, 12),
		_box(Color(0.06, 0.036, 0.05, 0.5), Color(1.0, 0.82, 0.6, 0.1), 1, 12, 18, 12),
		_focus_box(COLOR_GOLD_HOVER, 13, 3, 2),
		{
			&"font_color": COLOR_CREAM,
			&"font_hover_color": COLOR_GOLD_HOVER,
			&"font_pressed_color": COLOR_GOLD,
			&"font_focus_color": COLOR_CREAM,
			&"font_hover_pressed_color": COLOR_GOLD_HOVER,
			&"font_disabled_color": _with_alpha(COLOR_TEXT, 0.35),
		}
	)

	# Frosted dark panel used by HUD cards.
	var panel_box := _box(
		Color(0.066, 0.04, 0.053, 0.72),
		Color(1.0, 0.84, 0.64, 0.16),
		1,
		16,
		24,
		16,
		Color(0, 0, 0, 0.22),
		16,
		Vector2(0, 6)
	)
	theme.set_type_variation(&"GlassPanel", &"PanelContainer")
	theme.set_stylebox("panel", &"GlassPanel", panel_box)

	return theme


static func _font(path: String, weight: int, glyph_spacing: int = 0) -> FontVariation:
	var base_font := load(path) as FontFile
	assert(base_font != null, "No se pudo cargar la fuente: %s" % path)
	var variation := FontVariation.new()
	variation.base_font = base_font
	variation.variation_opentype = { TAG_WGHT: weight }
	if glyph_spacing != 0:
		variation.spacing_glyph = glyph_spacing
	return variation


static func _define_label(theme: Theme, type_name: StringName, font: Font, font_size: int, color: Color, shadow_offset: int) -> void:
	theme.set_type_variation(type_name, &"Label")
	theme.set_font("font", type_name, font)
	theme.set_font_size("font_size", type_name, font_size)
	theme.set_color("font_color", type_name, color)
	theme.set_color("font_shadow_color", type_name, Color(0.04, 0.02, 0.03, 0.55 if shadow_offset > 0 else 0.0))
	theme.set_constant("shadow_offset_x", type_name, 0)
	theme.set_constant("shadow_offset_y", type_name, shadow_offset)


static func _define_button(theme: Theme, type_name: StringName, font: Font, font_size: int, normal: StyleBox, hover: StyleBox, pressed: StyleBox, disabled: StyleBox, focus: StyleBox, colors: Dictionary) -> void:
	theme.set_type_variation(type_name, &"Button")
	theme.set_font("font", type_name, font)
	theme.set_font_size("font_size", type_name, font_size)
	theme.set_stylebox("normal", type_name, normal)
	theme.set_stylebox("hover", type_name, hover)
	theme.set_stylebox("pressed", type_name, pressed)
	theme.set_stylebox("disabled", type_name, disabled)
	theme.set_stylebox("focus", type_name, focus)
	theme.set_constant("outline_size", type_name, 0)
	for color_name in colors.keys():
		theme.set_color(StringName(color_name), type_name, colors[color_name])


static func _box(bg: Color, border: Color, border_width: int, corner_radius: int, pad_h: int, pad_v: int, shadow_color: Color = Color(0, 0, 0, 0), shadow_size: int = 0, shadow_offset: Vector2 = Vector2.ZERO) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(corner_radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	box.shadow_color = shadow_color
	box.shadow_size = shadow_size
	box.shadow_offset = shadow_offset
	box.anti_aliasing = true
	return box


static func _focus_box(color: Color, corner_radius: int, expand_margin: int, border_width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = color
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(corner_radius)
	box.set_expand_margin_all(float(expand_margin))
	box.anti_aliasing = true
	return box


static func _with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)
