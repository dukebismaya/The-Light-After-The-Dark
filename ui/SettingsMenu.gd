extends CanvasLayer

## Glassmorphic Settings & About Menu — Exact match to UI_SETTINGS_MENU.png.
## 5 cleanly centered Icon+Text Tabs: AUDIO | DISPLAY | CONTROLS | ACCESSIBILITY | ABOUT.
## Includes Fullscreen / Borderless / Windowed + Custom Resolution selector in DISPLAY,
## and editable Credits / About section!

signal closed

# --- Editable Credits (swap MUSIC_COMPOSER anytime!) ---
const CREDIT_PRODUCER_DIRECTOR_WRITER: String = "Bismaya Jyoti Dalei"
const CREDIT_MUSIC_COMPOSER: String = "Creative Commons Music from MixKit, Pixabay"
const CREDIT_STUDIO: String = "Black Glass Studio Interactive"

const CREST_TEX: Texture2D = preload("res://assets/art/ui_icons/logo_blackglass_studio.png")

const TAB_ICONS: Array[Texture2D] = [
	preload("res://assets/art/ui_icons/ui_tab_audio.svg"),
	preload("res://assets/art/ui_icons/ui_tab_display.svg"),
	preload("res://assets/art/ui_icons/ui_tab_controls.svg"),
	preload("res://assets/art/ui_icons/ui_tab_access.svg"),
	preload("res://assets/art/ui_icons/ui_tab_about.svg"),
]
const TAB_NAMES: Array[String] = ["AUDIO", "DISPLAY", "CONTROLS", "ACCESSIBILITY", "ABOUT"]

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1920, 1080),
	Vector2i(1600, 900),
	Vector2i(1280, 720),
	Vector2i(960, 540),
]

var _root: Control
var _card: Control
var _tab_buttons: Array[Button] = []
var _tab_labels: Array[Label] = []
var _tab_icon_rects: Array[TextureRect] = []
var _tab_underlines: Array[ColorRect] = []
var _tab_pages: Array[VBoxContainer] = []
var _active_tab: int = 0
var _is_open: bool = false
var _was_paused_before: bool = false

# Display mode & resolution pill buttons
var _mode_btns: Array[Button] = []
var _res_btns: Array[Button] = []

# Sync references
var _s_master: NoirControls.GlowSlider
var _l_master: Label
var _s_music: NoirControls.GlowSlider
var _l_music: Label
var _s_sfx: NoirControls.GlowSlider
var _l_sfx: Label
var _t_letterbox: NoirControls.GlowToggle
var _t_shake: NoirControls.GlowToggle
var _t_subtitles: NoirControls.GlowToggle

var _t_master_fx: NoirControls.GlowToggle
var _t_weather: NoirControls.GlowToggle
var _t_parallax: NoirControls.GlowToggle
var _t_postfx: NoirControls.GlowToggle
var _s_opacity: NoirControls.GlowSlider
var _l_opacity: Label
var _s_width: NoirControls.GlowSlider
var _l_width: Label

var _s_speed: NoirControls.GlowSlider
var _l_speed: Label
var _t_instant: NoirControls.GlowToggle
var _s_body_font: NoirControls.GlowSlider
var _l_body_font: Label
var _s_speaker_font: NoirControls.GlowSlider
var _l_speaker_font: Label


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	_select_tab(0)


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.018, 0.024, 0.038, 0.70)
	_root.add_child(dim)

	_card = Control.new()
	_card.position = Vector2(298, 128)
	_card.size = Vector2(1324, 824)
	_card.pivot_offset = _card.size * 0.5
	_root.add_child(_card)
	var card: Control = _card

	var frame: NoirGlassFrame = NoirGlassFrame.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.chamfer_size = 22.0
	frame.fill_color = Color(0.055, 0.068, 0.095, 0.86)
	frame.border_color = Color(0.58, 0.65, 0.76, 0.48)
	frame.accent_color = Color("#F0A83A")
	frame.glow_strength = 0.25
	frame.show_crosshairs = false
	frame.corner_accent_highlight = true
	card.add_child(frame)

	# Centered SETTINGS Header
	var header: Label = Label.new()
	header.text = "SETTINGS"
	header.position = Vector2(480, 18)
	header.size = Vector2(364, 42)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_override("font", NoirFonts.DISPLAY)
	header.add_theme_font_size_override("font_size", 32)
	header.add_theme_color_override("font_color", Color("#F2F5FA"))
	card.add_child(header)

	# 5-Tab Bar with Tightly Centered Icon + Label (10px separation — fixes wide icon gap!)
	var tab_bar: HBoxContainer = HBoxContainer.new()
	tab_bar.position = Vector2(56, 80)
	tab_bar.size = Vector2(1212, 64)
	tab_bar.add_theme_constant_override("separation", 0)
	card.add_child(tab_bar)

	for i in range(TAB_NAMES.size()):
		var tb_wrap: Control = Control.new()
		tb_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb_wrap.custom_minimum_size = Vector2(0, 64)
		tab_bar.add_child(tb_wrap)

		var btn: Button = Button.new()
		btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ""
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx: int = i
		btn.pressed.connect(func() -> void:
			AudioFX.play_ui_confirm()
			_select_tab(idx)
		)
		btn.mouse_entered.connect(func() -> void: AudioFX.play_ui_hover())
		tb_wrap.add_child(btn)
		_tab_buttons.append(btn)

		# Centered icon + label pair sitting neatly right next to each other
		var inner_hb: HBoxContainer = HBoxContainer.new()
		inner_hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		inner_hb.add_theme_constant_override("separation", 10)
		inner_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb_wrap.add_child(inner_hb)

		var ic: TextureRect = TextureRect.new()
		ic.texture = TAB_ICONS[i]
		ic.custom_minimum_size = Vector2(22, 22)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner_hb.add_child(ic)
		_tab_icon_rects.append(ic)

		var tlbl: Label = Label.new()
		tlbl.text = TAB_NAMES[i]
		tlbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tlbl.add_theme_font_override("font", NoirFonts.UI)
		tlbl.add_theme_font_size_override("font_size", 19)
		tlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner_hb.add_child(tlbl)
		_tab_labels.append(tlbl)

		var ul: ColorRect = ColorRect.new()
		ul.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		ul.offset_top = -3.0
		ul.color = Color("#E53E3E")
		ul.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb_wrap.add_child(ul)
		_tab_underlines.append(ul)

	# Content Pages Container
	var page_holder: Control = Control.new()
	page_holder.position = Vector2(56, 174)
	page_holder.size = Vector2(1212, 540)
	card.add_child(page_holder)

	for i in range(TAB_NAMES.size()):
		var vb: VBoxContainer = VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.add_theme_constant_override("separation", 12)
		page_holder.add_child(vb)
		_tab_pages.append(vb)

	# ---- TAB 0: AUDIO ----
	var p0: VBoxContainer = _tab_pages[0]
	var r_master: Dictionary = _add_slider_row(p0, "MASTER VOLUME", 0.0, 1.0, 0.05, func(v: float) -> void:
		GameState.master_volume = v
		_l_master.text = "%d%%" % int(roundf(v * 100.0))
	)
	_s_master = r_master["slider"]
	_l_master = r_master["val"]

	var r_music: Dictionary = _add_slider_row(p0, "SCORE / MUSIC", 0.0, 1.0, 0.05, func(v: float) -> void:
		GameState.music_volume = v
		_l_music.text = "%d%%" % int(roundf(v * 100.0))
	)
	_s_music = r_music["slider"]
	_l_music = r_music["val"]

	var r_sfx: Dictionary = _add_slider_row(p0, "DIEGETIC SFX", 0.0, 1.0, 0.05, func(v: float) -> void:
		GameState.sfx_volume = v
		_l_sfx.text = "%d%%" % int(roundf(v * 100.0))
	)
	_s_sfx = r_sfx["slider"]
	_l_sfx = r_sfx["val"]

	var sp0: Control = Control.new()
	sp0.custom_minimum_size = Vector2(0, 8)
	p0.add_child(sp0)

	_t_letterbox = _add_toggle_row(p0, "ANAMORPHIC 21:9 LETTERBOX", func(on: bool) -> void: GameState.anamorphic_letterbox = on)
	_t_shake = _add_toggle_row(p0, "CAMERA SHAKE & TRAUMA", func(on: bool) -> void: GameState.fx_camera_shake = on)
	_t_subtitles = _add_toggle_row(p0, "SUBTITLES", func(on: bool) -> void: GameState.subtitles_enabled = on)

	# ---- TAB 1: DISPLAY (Fullscreen / Borderless / Windowed + Custom Resolution + Visual FX!) ----
	var p1: VBoxContainer = _tab_pages[1]
	_build_display_mode_row(p1)
	_build_resolution_row(p1)
	_t_master_fx = _add_toggle_row(p1, "MASTER VISUAL FX (DISABLE FOR LOW-END iGPU)", func(on: bool) -> void: GameState.enable_fx = on)
	_t_weather = _add_toggle_row(p1, "STORM RAIN, LIGHTNING & DUST SHADERS", func(on: bool) -> void: GameState.fx_weather = on)
	_t_parallax = _add_toggle_row(p1, "2.5D MULTI-PLANE MOUSE PARALLAX", func(on: bool) -> void: GameState.fx_parallax = on)
	_t_postfx = _add_toggle_row(p1, "SINGLE-PASS NOIR & CONCUSSED SHADERS", func(on: bool) -> void: GameState.fx_post_process = on)
	var r_op: Dictionary = _add_slider_row(p1, "DIALOGUE GLASS OPACITY", GameState.MIN_BOX_ALPHA, GameState.MAX_BOX_ALPHA, 0.02, func(v: float) -> void:
		GameState.box_opacity = v
		_l_opacity.text = "%d%%" % int(roundf(v * 100.0))
	)
	_s_opacity = r_op["slider"]
	_l_opacity = r_op["val"]
	var r_w: Dictionary = _add_slider_row(p1, "DIALOGUE BOX WIDTH", GameState.MIN_BOX_WIDTH, GameState.MAX_BOX_WIDTH, 20.0, func(v: float) -> void:
		GameState.box_width = v
		_l_width.text = "%d px" % int(v)
	)
	_s_width = r_w["slider"]
	_l_width = r_w["val"]

	# ---- TAB 2: CONTROLS ----
	var p2: VBoxContainer = _tab_pages[2]
	_add_info_row(p2, "ADVANCE DIALOGUE / PRECISION STRIKE / MASH", "[SPACE]  /  [LEFT CLICK]")
	_add_info_row(p2, "DIRECTIONAL DODGE / PARRY / FIGHT CHOICES", "[A / D]  •  [← / →]  •  [1 - 4]")
	_add_info_row(p2, "HIDE DIALOGUE INTERFACE", "[H]  /  [MIDDLE CLICK]")
	_add_info_row(p2, "PAUSE MENU & PSYCH PROFILE", "[ESC]  /  [RIGHT CLICK]")
	var r_spd: Dictionary = _add_slider_row(p2, "TYPEWRITER TEXT SPEED", GameState.MIN_TEXT_SPEED, GameState.MAX_TEXT_SPEED, 2.0, func(v: float) -> void:
		GameState.text_speed = v
		_l_speed.text = "%d ch/s" % int(v)
	)
	_s_speed = r_spd["slider"]
	_l_speed = r_spd["val"]

	# ---- TAB 3: ACCESSIBILITY ----
	var p3: VBoxContainer = _tab_pages[3]
	_t_instant = _add_toggle_row(p3, "INSTANT TEXT REVEAL (SKIP TYPEWRITER)", func(on: bool) -> void: GameState.instant_text = on)
	var r_bf: Dictionary = _add_slider_row(p3, "DIALOGUE FONT SIZE", float(GameState.MIN_BODY_FONT), float(GameState.MAX_BODY_FONT), 1.0, func(v: float) -> void:
		GameState.body_font_size = int(v)
		_l_body_font.text = "%d px" % int(v)
	)
	_s_body_font = r_bf["slider"]
	_l_body_font = r_bf["val"]
	var r_sf: Dictionary = _add_slider_row(p3, "SPEAKER NAME SIZE", float(GameState.MIN_SPEAKER_FONT), float(GameState.MAX_SPEAKER_FONT), 1.0, func(v: float) -> void:
		GameState.speaker_font_size = int(v)
		_l_speaker_font.text = "%d px" % int(v)
	)
	_s_speaker_font = r_sf["slider"]
	_l_speaker_font = r_sf["val"]

	var reset_btn: NoirGlassButton = NoirGlassButton.new()
	reset_btn.custom_minimum_size = Vector2(320, 54)
	reset_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reset_btn.label_text = "RESET UI DEFAULTS"
	reset_btn.accent_color = Color("#E53E3E")
	reset_btn.center_content = true
	reset_btn.pressed.connect(func() -> void:
		GameState.reset_ui_defaults()
		_sync_from_state()
	)
	p3.add_child(reset_btn)

	# ---- TAB 4: ABOUT / CREDITS (Zero Engine References!) ----
	_build_about_page(_tab_pages[4])

	# Bottom Bar: [ESC] BACK  ...  [ENTER] APPLY CHANGES
	var back_btn: Button = _make_footer_btn("[ESC]   BACK", Vector2(56, 744), 210)
	back_btn.pressed.connect(close_settings)
	card.add_child(back_btn)

	var apply_btn: Button = _make_footer_btn("[ENTER]   APPLY CHANGES", Vector2(976, 744), 292)
	apply_btn.pressed.connect(close_settings)
	card.add_child(apply_btn)


func _build_display_mode_row(parent: VBoxContainer) -> void:
	var hb: HBoxContainer = _make_row_panel(parent, 54)
	var lbl: Label = Label.new()
	lbl.text = "DISPLAY MODE"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", NoirFonts.UI)
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", Color("#EDF1F7"))
	hb.add_child(lbl)

	var modes: Array[String] = ["FULLSCREEN", "BORDERLESS", "WINDOWED"]
	for i in range(modes.size()):
		var b: Button = _make_pill_option(modes[i], 144)
		var m_idx: int = i
		b.pressed.connect(func() -> void:
			AudioFX.play_ui_confirm()
			GameState.window_mode = m_idx
			GameState.apply_window_settings()
			_refresh_display_pills()
		)
		hb.add_child(b)
		_mode_btns.append(b)


func _build_resolution_row(parent: VBoxContainer) -> void:
	var hb: HBoxContainer = _make_row_panel(parent, 54)
	var lbl: Label = Label.new()
	lbl.text = "WINDOW RESOLUTION"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", NoirFonts.UI)
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", Color("#EDF1F7"))
	hb.add_child(lbl)

	for i in range(RESOLUTIONS.size()):
		var res: Vector2i = RESOLUTIONS[i]
		var b: Button = _make_pill_option("%dx%d" % [res.x, res.y], 124)
		b.pressed.connect(func() -> void:
			AudioFX.play_ui_confirm()
			GameState.window_resolution = res
			if GameState.window_mode != 2:
				GameState.window_mode = 2
			GameState.apply_window_settings()
			_refresh_display_pills()
		)
		hb.add_child(b)
		_res_btns.append(b)


func _make_pill_option(txt: String, min_w: float) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(min_w, 36)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", NoirFonts.MONO)
	b.add_theme_font_size_override("font_size", 14)
	b.mouse_entered.connect(func() -> void: AudioFX.play_ui_hover())
	return b


func _refresh_display_pills() -> void:
	for i in range(_mode_btns.size()):
		_style_pill(_mode_btns[i], GameState.window_mode == i)
	for i in range(_res_btns.size()):
		var active: bool = (GameState.window_mode == 2 and GameState.window_resolution == RESOLUTIONS[i])
		_style_pill(_res_btns[i], active)


func _style_pill(b: Button, active: bool) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.32, 0.14, 0.08, 0.94) if active else Color(0.06, 0.08, 0.12, 0.72)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color("#F0A83A") if active else Color(0.42, 0.48, 0.58, 0.42)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_right = 6
	sb.corner_radius_bottom_left = 6
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", Color("#FFE0B2") if active else Color("#B8C2D4"))


func _build_about_page(parent: VBoxContainer) -> void:
	var top_box: HBoxContainer = HBoxContainer.new()
	top_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top_box.add_theme_constant_override("separation", 20)
	parent.add_child(top_box)

	var crest: TextureRect = TextureRect.new()
	crest.texture = CREST_TEX
	crest.custom_minimum_size = Vector2(74, 74)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_box.add_child(crest)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_box.add_child(title_vb)

	var gtitle: Label = Label.new()
	gtitle.text = "THE LIGHT AFTER THE BREAK"
	gtitle.add_theme_font_override("font", NoirFonts.DISPLAY)
	gtitle.add_theme_font_size_override("font_size", 36)
	gtitle.add_theme_color_override("font_color", Color("#FFFFFF"))
	title_vb.add_child(gtitle)

	var studio_l: Label = Label.new()
	studio_l.text = CREDIT_STUDIO.to_upper() + "  //  INTERACTIVE NEO-NOIR"
	studio_l.add_theme_font_override("font", NoirFonts.MONO)
	studio_l.add_theme_font_size_override("font_size", 14)
	studio_l.add_theme_color_override("font_color", Color("#F0A83A"))
	title_vb.add_child(studio_l)

	var sp: Control = Control.new()
	sp.custom_minimum_size = Vector2(0, 12)
	parent.add_child(sp)

	_add_credit_row(parent, "PRODUCER, DIRECTOR & WRITER", CREDIT_PRODUCER_DIRECTOR_WRITER, Color("#FFFFFF"))
	_add_credit_row(parent, "ORIGINAL SCORE & MUSIC", CREDIT_MUSIC_COMPOSER, Color("#F0C088"))
	_add_credit_row(parent, "STUDIO & PRODUCTION", CREDIT_STUDIO, Color("#E56B6B"))
	_add_credit_row(parent, "EDITION & BUILD", "PROLOGUE VERTICAL SLICE  //  BUILD v1.0.4", Color("#9DD5F2"))

	var quote: Label = Label.new()
	quote.text = "\"Every scar carries a name. Every silence has a price.\""
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote.add_theme_font_override("font", NoirFonts.SERIF_ITALIC)
	quote.add_theme_font_size_override("font_size", 21)
	quote.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72, 0.85))
	var sp2: Control = Control.new()
	sp2.custom_minimum_size = Vector2(0, 16)
	parent.add_child(sp2)
	parent.add_child(quote)


func _add_credit_row(parent: VBoxContainer, role: String, person: String, val_col: Color) -> void:
	var hb: HBoxContainer = _make_row_panel(parent, 64)
	var l1: Label = Label.new()
	l1.text = role
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l1.add_theme_font_override("font", NoirFonts.MONO)
	l1.add_theme_font_size_override("font_size", 16)
	l1.add_theme_color_override("font_color", Color(0.70, 0.75, 0.84, 0.90))
	hb.add_child(l1)

	var l2: Label = Label.new()
	l2.text = person
	l2.add_theme_font_override("font", NoirFonts.UI)
	l2.add_theme_font_size_override("font_size", 22)
	l2.add_theme_color_override("font_color", val_col)
	hb.add_child(l2)


func _make_row_panel(parent: VBoxContainer, row_h: float = 56.0) -> HBoxContainer:
	var pc: PanelContainer = PanelContainer.new()
	pc.custom_minimum_size = Vector2(0, row_h)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.11, 0.15, 0.56)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.50, 0.56, 0.66, 0.34)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_right = 8
	sb.corner_radius_bottom_left = 8
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	pc.add_theme_stylebox_override("panel", sb)
	parent.add_child(pc)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	pc.add_child(hb)
	return hb


func _add_slider_row(parent: VBoxContainer, title: String, mn: float, mx: float, st: float, cb: Callable) -> Dictionary:
	var hb: HBoxContainer = _make_row_panel(parent, 54)
	var lbl: Label = Label.new()
	lbl.text = title
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", NoirFonts.UI)
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", Color("#EDF1F7"))
	hb.add_child(lbl)

	var sl: NoirControls.GlowSlider = NoirControls.GlowSlider.new()
	sl.min_val = mn
	sl.max_val = mx
	sl.step_val = st
	sl.custom_minimum_size = Vector2(460, 30)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.value_changed.connect(cb)
	hb.add_child(sl)

	var val: Label = Label.new()
	val.custom_minimum_size = Vector2(88, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_override("font", NoirFonts.MONO)
	val.add_theme_font_size_override("font_size", 18)
	val.add_theme_color_override("font_color", Color("#F0C088"))
	hb.add_child(val)
	return {"slider": sl, "val": val}


func _add_toggle_row(parent: VBoxContainer, title: String, cb: Callable) -> NoirControls.GlowToggle:
	var hb: HBoxContainer = _make_row_panel(parent, 54)
	var lbl: Label = Label.new()
	lbl.text = title
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", NoirFonts.UI)
	lbl.add_theme_font_size_override("font_size", 19)
	lbl.add_theme_color_override("font_color", Color("#EDF1F7"))
	hb.add_child(lbl)

	var tg: NoirControls.GlowToggle = NoirControls.GlowToggle.new()
	tg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tg.toggled.connect(cb)
	hb.add_child(tg)
	return tg


func _add_info_row(parent: VBoxContainer, left_txt: String, right_txt: String) -> void:
	var hb: HBoxContainer = _make_row_panel(parent, 58)
	var l1: Label = Label.new()
	l1.text = left_txt
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l1.add_theme_font_override("font", NoirFonts.UI)
	l1.add_theme_font_size_override("font_size", 18)
	l1.add_theme_color_override("font_color", Color("#DCE3EE"))
	hb.add_child(l1)

	var l2: Label = Label.new()
	l2.text = right_txt
	l2.add_theme_font_override("font", NoirFonts.MONO)
	l2.add_theme_font_size_override("font_size", 17)
	l2.add_theme_color_override("font_color", Color("#F0B870"))
	hb.add_child(l2)


func _make_footer_btn(txt: String, pos: Vector2, w: float) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.position = pos
	b.size = Vector2(w, 46)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.14, 0.72)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.52, 0.58, 0.68, 0.42)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_right = 6
	sb.corner_radius_bottom_left = 6
	var sbh: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	sbh.border_color = Color("#F0A83A")
	sbh.bg_color = Color(0.16, 0.12, 0.08, 0.88)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	b.add_theme_font_override("font", NoirFonts.MONO)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", Color("#E8EDF5"))
	b.mouse_entered.connect(func() -> void: AudioFX.play_ui_hover())
	return b


func _select_tab(idx: int) -> void:
	_active_tab = idx
	for i in range(TAB_NAMES.size()):
		var sel: bool = (i == idx)
		_tab_pages[i].visible = sel
		_tab_underlines[i].visible = sel

		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(0.32, 0.08, 0.08, 0.72) if sel else Color(0.06, 0.08, 0.12, 0.62)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.88, 0.28, 0.28, 0.75) if sel else Color(0.45, 0.52, 0.64, 0.35)
		_tab_buttons[i].add_theme_stylebox_override("normal", sb)
		_tab_buttons[i].add_theme_stylebox_override("hover", sb)
		_tab_buttons[i].add_theme_stylebox_override("pressed", sb)
		_tab_labels[i].add_theme_color_override("font_color", Color("#FF8888") if sel else Color("#C8D0DF"))
		_tab_icon_rects[i].modulate = Color("#FF8888") if sel else Color("#C8D0DF")


func _sync_from_state() -> void:
	_s_master.value = GameState.master_volume
	_l_master.text = "%d%%" % int(roundf(GameState.master_volume * 100.0))
	_s_music.value = GameState.music_volume
	_l_music.text = "%d%%" % int(roundf(GameState.music_volume * 100.0))
	_s_sfx.value = GameState.sfx_volume
	_l_sfx.text = "%d%%" % int(roundf(GameState.sfx_volume * 100.0))
	_t_letterbox.set_silent(GameState.anamorphic_letterbox)
	_t_shake.set_silent(GameState.fx_camera_shake)
	_t_subtitles.set_silent(GameState.subtitles_enabled)

	_refresh_display_pills()
	_t_master_fx.set_silent(GameState.enable_fx)
	_t_weather.set_silent(GameState.fx_weather)
	_t_parallax.set_silent(GameState.fx_parallax)
	_t_postfx.set_silent(GameState.fx_post_process)
	_s_opacity.value = GameState.box_opacity
	_l_opacity.text = "%d%%" % int(roundf(GameState.box_opacity * 100.0))
	_s_width.value = GameState.box_width
	_l_width.text = "%d px" % int(GameState.box_width)

	_s_speed.value = GameState.text_speed
	_l_speed.text = "%d ch/s" % int(GameState.text_speed)
	_t_instant.set_silent(GameState.instant_text)
	_s_body_font.value = float(GameState.body_font_size)
	_l_body_font.text = "%d px" % GameState.body_font_size
	_s_speaker_font.value = float(GameState.speaker_font_size)
	_l_speaker_font.text = "%d px" % GameState.speaker_font_size


func open_settings(initial_tab: int = 0) -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_was_paused_before = get_tree().paused
	_sync_from_state()
	_select_tab(clampi(initial_tab, 0, TAB_NAMES.size() - 1))
	_is_open = true
	visible = true
	get_tree().paused = true
	_root.modulate.a = 0.0
	_card.scale = Vector2(0.95, 0.95)
	var tw: Tween = create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_root, "modulate:a", 1.0, 0.22)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.24)


func close_settings() -> void:
	if not _is_open:
		return
	AudioFX.play_ui_confirm()
	_is_open = false
	visible = false
	get_tree().paused = _was_paused_before
	closed.emit()


func close_settings_silent() -> void:
	if not _is_open and not visible:
		return
	_is_open = false
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	# Handle BOTH Escape and Right-Click (pause_menu action) so Settings closes cleanly instead of leaking to PauseMenu!
	if event.is_action_pressed("pause_menu") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		close_settings()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			close_settings()
			return
		# Swallow nav keys so PauseMenu / TitleScreen underneath never moves while Settings is open
		if event.keycode in [KEY_W, KEY_S, KEY_A, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SPACE]:
			get_viewport().set_input_as_handled()
