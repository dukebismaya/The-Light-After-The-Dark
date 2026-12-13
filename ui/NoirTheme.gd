class_name NoirTheme
extends RefCounted

## Blackglass Studio — "The Light After the Break" Neo-Noir UI Theme Factory.
## Grounded wet-asphalt obsidian glass, crimson break accents, sodium amber highlights.

const COL_ASPHALT: Color = Color("#07090F")
const COL_OBSIDIAN: Color = Color(0.047, 0.059, 0.090, 0.92)
const COL_OBSIDIAN_HOVER: Color = Color(0.086, 0.106, 0.157, 0.96)
const COL_CRIMSON: Color = Color("#E03535")
const COL_CRIMSON_BRIGHT: Color = Color("#FF5252")
const COL_CRIMSON_DARK: Color = Color("#7A161D")
const COL_AMBER: Color = Color("#E89635")
const COL_STEEL: Color = Color("#4FA8D8")
const COL_ASH_WHITE: Color = Color("#ECEFF4")
const COL_SLATE: Color = Color("#8994A8")
const COL_BORDER_DIM: Color = Color(0.24, 0.29, 0.39, 0.55)


static func make_panel(bg: Color = COL_OBSIDIAN, border: Color = COL_BORDER_DIM, left_accent: int = 4, accent_col: Color = COL_CRIMSON, radius: int = 3) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = left_accent
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = accent_col if left_accent > 1 else border
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 6)
	return sb


static func make_button(bg: Color, border: Color, left_w: int = 3, pad_x: int = 20, pad_y: int = 12) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = left_w
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = border
	sb.corner_radius_top_left = 2
	sb.corner_radius_top_right = 2
	sb.corner_radius_bottom_right = 2
	sb.corner_radius_bottom_left = 2
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func build_theme() -> Theme:
	var t: Theme = Theme.new()

	# Base PanelContainer
	t.set_stylebox("panel", "PanelContainer", make_panel(Color(0.043, 0.055, 0.086, 0.95), COL_BORDER_DIM, 4, COL_CRIMSON, 4))

	# Buttons
	t.set_stylebox("normal", "Button", make_button(Color(0.075, 0.092, 0.135, 0.92), COL_BORDER_DIM, 3))
	t.set_stylebox("hover", "Button", make_button(Color(0.14, 0.08, 0.11, 0.98), COL_CRIMSON, 5))
	t.set_stylebox("pressed", "Button", make_button(Color(0.24, 0.07, 0.09, 1.0), COL_CRIMSON_BRIGHT, 5))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", COL_ASH_WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color("#FFD6D6"))
	t.set_font_size("font_size", "Button", 19)

	# CheckButton
	t.set_stylebox("normal", "CheckButton", make_button(Color(0.06, 0.075, 0.11, 0.72), Color(0.20, 0.24, 0.33, 0.45), 2, 16, 10))
	t.set_stylebox("hover", "CheckButton", make_button(Color(0.09, 0.11, 0.16, 0.92), COL_CRIMSON, 3, 16, 10))
	t.set_stylebox("pressed", "CheckButton", make_button(Color(0.08, 0.10, 0.14, 0.92), COL_AMBER, 3, 16, 10))
	t.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	t.set_color("font_color", "CheckButton", COL_ASH_WHITE)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)
	t.set_color("font_pressed_color", "CheckButton", Color("#FFE0B2"))
	t.set_font_size("font_size", "CheckButton", 18)

	# Labels
	t.set_color("font_color", "Label", COL_ASH_WHITE)
	t.set_font_size("font_size", "Label", 18)

	# TabContainer
	var tab_panel: StyleBoxFlat = StyleBoxFlat.new()
	tab_panel.bg_color = Color(0.032, 0.042, 0.068, 0.92)
	tab_panel.border_width_left = 1
	tab_panel.border_width_right = 1
	tab_panel.border_width_bottom = 1
	tab_panel.border_width_top = 2
	tab_panel.border_color = Color(0.24, 0.28, 0.38, 0.65)
	tab_panel.content_margin_left = 24
	tab_panel.content_margin_right = 24
	tab_panel.content_margin_top = 20
	tab_panel.content_margin_bottom = 20
	t.set_stylebox("panel", "TabContainer", tab_panel)

	var tab_sel: StyleBoxFlat = StyleBoxFlat.new()
	tab_sel.bg_color = Color(0.11, 0.06, 0.08, 0.98)
	tab_sel.border_width_top = 3
	tab_sel.border_width_left = 1
	tab_sel.border_width_right = 1
	tab_sel.border_color = COL_CRIMSON
	tab_sel.content_margin_left = 22
	tab_sel.content_margin_right = 22
	tab_sel.content_margin_top = 10
	tab_sel.content_margin_bottom = 10
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)

	var tab_unsel: StyleBoxFlat = StyleBoxFlat.new()
	tab_unsel.bg_color = Color(0.055, 0.068, 0.10, 0.85)
	tab_unsel.border_width_top = 1
	tab_unsel.border_color = Color(0.20, 0.24, 0.33, 0.5)
	tab_unsel.content_margin_left = 20
	tab_unsel.content_margin_right = 20
	tab_unsel.content_margin_top = 10
	tab_unsel.content_margin_bottom = 10
	t.set_stylebox("tab_unselected", "TabContainer", tab_unsel)

	var tab_hov: StyleBoxFlat = tab_unsel.duplicate() as StyleBoxFlat
	tab_hov.bg_color = Color(0.085, 0.095, 0.135, 0.95)
	tab_hov.border_color = COL_AMBER
	t.set_stylebox("tab_hovered", "TabContainer", tab_hov)

	t.set_color("font_selected_color", "TabContainer", Color.WHITE)
	t.set_color("font_unselected_color", "TabContainer", COL_SLATE)
	t.set_color("font_hovered_color", "TabContainer", Color("#FFE0B2"))
	t.set_font_size("font_size", "TabContainer", 18)

	# HSlider
	var slider_bg: StyleBoxFlat = StyleBoxFlat.new()
	slider_bg.bg_color = Color(0.11, 0.14, 0.21, 0.95)
	slider_bg.corner_radius_top_left = 3
	slider_bg.corner_radius_top_right = 3
	slider_bg.corner_radius_bottom_right = 3
	slider_bg.corner_radius_bottom_left = 3
	slider_bg.content_margin_top = 5
	slider_bg.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", slider_bg)

	var slider_fill: StyleBoxFlat = StyleBoxFlat.new()
	slider_fill.bg_color = COL_CRIMSON
	slider_fill.corner_radius_top_left = 3
	slider_fill.corner_radius_top_right = 3
	slider_fill.corner_radius_bottom_right = 3
	slider_fill.corner_radius_bottom_left = 3
	t.set_stylebox("grabber_area", "HSlider", slider_fill)

	var slider_fill_hi: StyleBoxFlat = slider_fill.duplicate() as StyleBoxFlat
	slider_fill_hi.bg_color = COL_AMBER
	t.set_stylebox("grabber_area_highlight", "HSlider", slider_fill_hi)

	# LineEdit
	var le_norm: StyleBoxFlat = make_button(Color(0.04, 0.052, 0.082, 0.96), COL_BORDER_DIM, 3, 18, 12)
	var le_focus: StyleBoxFlat = make_button(Color(0.055, 0.070, 0.11, 1.0), COL_CRIMSON, 4, 18, 12)
	t.set_stylebox("normal", "LineEdit", le_norm)
	t.set_stylebox("focus", "LineEdit", le_focus)
	t.set_color("font_color", "LineEdit", Color.WHITE)
	t.set_color("font_placeholder_color", "LineEdit", COL_SLATE)
	t.set_color("caret_color", "LineEdit", COL_CRIMSON_BRIGHT)
	t.set_color("selection_color", "LineEdit", Color(0.88, 0.21, 0.21, 0.45))
	t.set_font_size("font_size", "LineEdit", 26)

	return t
