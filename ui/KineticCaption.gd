extends Control

## Handcrafted Unique Film Title Cards, Brick-Textured Minimal Credits & Top Glassmorphic Scene Intros.
##  - show_brick_credit(): Minimal bold gritty brick-textured lettering over pitch black
##    ("A BLACKGLASS STUDIO PRESENTATION", "CREATED & DIRECTED BY BISMAYA") — crisp snappy exit!
##  - show_top_scene_intro(): Sleek chamfered frosted glassmorphic scene banner floating cleanly
##    at the TOP of the screen while the incoming CG racks smoothly from soft blur into focus!
##  - show_film_card(): Brutal / Tactical / Finale cards.

signal card_finished

enum Style {
	BRUTAL,
	TACTICAL,
	CINEMATIC,
	MORNING,
	DIRECTOR,
	STUDIO,
}

const BRICK_SHADER: Shader = preload("res://shaders/brick_text.gdshader")
const BRICK_GRAIN: Texture2D = preload("res://assets/art/vfx/brick_text_grain.png")

var _canvas: Control
var _brick_label: Label
var _brick_mat: ShaderMaterial
var _top_banner_root: Control
var _top_frame: NoirGlassFrame
var _top_tag_lbl: Label
var _top_title_lbl: Label
var _top_sub_lbl: Label
var _top_bar_accent: ColorRect

var _active: bool = false
var _alpha: float = 0.0
var _line_progress: float = 0.0
var _slide_y: float = 0.0
var _anim_t: float = 0.0
var _style: Style = Style.CINEMATIC
var _tag: String = ""
var _title: String = ""
var _subtitle: String = ""
var _tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_card)
	add_child(_canvas)

	_build_brick_credit_node()
	_build_top_glass_banner()

	visible = false
	set_process(false)


func _build_brick_credit_node() -> void:
	_brick_mat = ShaderMaterial.new()
	_brick_mat.shader = BRICK_SHADER
	_brick_mat.set_shader_parameter("u_brick_tex", BRICK_GRAIN)
	_brick_mat.set_shader_parameter("u_brick_scale", 3.2)
	_brick_mat.set_shader_parameter("u_glint_pos", -0.3)
	_brick_mat.set_shader_parameter("u_tint", Color(0.95, 0.92, 0.88, 1.0))

	_brick_label = Label.new()
	_brick_label.position = Vector2(120, 440)
	_brick_label.size = Vector2(1680, 200)
	_brick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_brick_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_brick_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_brick_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brick_label.material = _brick_mat
	_brick_label.add_theme_font_override("font", NoirFonts.DISPLAY)
	_brick_label.add_theme_font_size_override("font_size", 68)
	_brick_label.add_theme_color_override("font_color", Color.WHITE)
	_brick_label.visible = false
	add_child(_brick_label)


func _build_top_glass_banner() -> void:
	_top_banner_root = Control.new()
	_top_banner_root.position = Vector2(520, 74)
	_top_banner_root.size = Vector2(880, 124)
	_top_banner_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_banner_root.visible = false
	add_child(_top_banner_root)

	_top_frame = NoirGlassFrame.new()
	_top_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top_frame.chamfer_size = 16.0
	_top_frame.fill_color = Color(0.055, 0.058, 0.072, 0.78)
	_top_frame.border_color = Color(0.94, 0.72, 0.36, 0.62)
	_top_frame.accent_color = Color("#F0A83A")
	_top_frame.glow_strength = 0.28
	_top_frame.show_crosshairs = true
	_top_frame.corner_accent_highlight = true
	_top_banner_root.add_child(_top_frame)

	_top_tag_lbl = Label.new()
	_top_tag_lbl.position = Vector2(40, 16)
	_top_tag_lbl.size = Vector2(800, 24)
	_top_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_tag_lbl.add_theme_font_override("font", NoirFonts.MONO)
	_top_tag_lbl.add_theme_font_size_override("font_size", 15)
	_top_tag_lbl.add_theme_color_override("font_color", Color("#F0A83A"))
	_top_banner_root.add_child(_top_tag_lbl)

	_top_title_lbl = Label.new()
	_top_title_lbl.position = Vector2(40, 40)
	_top_title_lbl.size = Vector2(800, 48)
	_top_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_title_lbl.add_theme_font_override("font", NoirFonts.DISPLAY)
	_top_title_lbl.add_theme_font_size_override("font_size", 42)
	_top_title_lbl.add_theme_color_override("font_color", Color("#FAF7F0"))
	_top_banner_root.add_child(_top_title_lbl)

	_top_bar_accent = ColorRect.new()
	_top_bar_accent.position = Vector2(260, 90)
	_top_bar_accent.size = Vector2(360, 2)
	_top_bar_accent.color = Color("#F0A83A")
	_top_bar_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_banner_root.add_child(_top_bar_accent)

	_top_sub_lbl = Label.new()
	_top_sub_lbl.position = Vector2(40, 95)
	_top_sub_lbl.size = Vector2(800, 22)
	_top_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_sub_lbl.add_theme_font_override("font", NoirFonts.MONO)
	_top_sub_lbl.add_theme_font_size_override("font_size", 14)
	_top_sub_lbl.add_theme_color_override("font_color", Color(0.86, 0.84, 0.78, 0.86))
	_top_banner_root.add_child(_top_sub_lbl)


## Minimal Gritty Brick-Textured Credit Card ("A BLACKGLASS STUDIO PRESENTATION" / "CREATED & DIRECTED BY BISMAYA")
func show_brick_credit(text: String, font_size: int = 68, hold_time: float = 2.0, tint: Color = Color(0.95, 0.92, 0.88, 1.0)) -> void:
	clear_stamp()
	visible = true
	_brick_label.visible = true
	_brick_label.text = text.to_upper()
	_brick_label.add_theme_font_size_override("font_size", font_size)
	_brick_label.modulate.a = 0.0
	_brick_label.position.y = 454.0
	_brick_mat.set_shader_parameter("u_tint", tint)
	_brick_mat.set_shader_parameter("u_glint_pos", -0.25)

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_brick_label, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_brick_label, "position:y", 440.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_brick_mat, "shader_parameter/u_glint_pos", 1.25, hold_time + 0.5).set_trans(Tween.TRANS_SINE)

	_tween.chain().tween_interval(hold_time * 0.45)
	_tween.chain().set_parallel(true)
	_tween.tween_property(_brick_label, "modulate:a", 0.0, 0.36).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_tween.tween_property(_brick_label, "position:y", 430.0, 0.36).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void:
		_brick_label.visible = false
		visible = false
		card_finished.emit()
	)
	await card_finished


## Top Glassmorphic Scene Intro Banner (glides in at top over blurred incoming CG, then glides out cleanly!)
func show_top_scene_intro(scene_tag: String, title: String, subtitle: String, accent: Color = Color("#F0A83A"), hold_time: float = 2.2) -> void:
	clear_stamp()
	visible = true
	_top_banner_root.visible = true
	_top_frame.accent_color = accent
	_top_frame.border_color = Color(accent.r, accent.g, accent.b, 0.65)
	_top_tag_lbl.text = scene_tag.to_upper()
	_top_tag_lbl.add_theme_color_override("font_color", accent)
	_top_title_lbl.text = title.to_upper()
	_top_sub_lbl.text = subtitle.to_upper()
	_top_bar_accent.color = accent

	_top_banner_root.position.y = 32.0
	_top_banner_root.modulate.a = 0.0

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_top_banner_root, "position:y", 74.0, 0.48).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_top_banner_root, "modulate:a", 1.0, 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_interval(hold_time)
	_tween.chain().set_parallel(true)
	_tween.tween_property(_top_banner_root, "position:y", 42.0, 0.36).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_tween.tween_property(_top_banner_root, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void:
		_top_banner_root.visible = false
		visible = false
		card_finished.emit()
	)
	await card_finished


func show_stamp(title: String, subtitle: String = "", style: Style = Style.CINEMATIC, hold_time: float = 2.0, tag: String = "") -> void:
	_start_card(title, subtitle, style, hold_time, tag)


func show_film_card(title: String, subtitle: String = "", style: Style = Style.CINEMATIC, hold_time: float = 2.2, tag: String = "") -> void:
	_start_card(title, subtitle, style, hold_time, tag)
	await card_finished


func _start_card(title: String, subtitle: String, style: Style, hold_time: float, tag: String) -> void:
	clear_stamp()
	_title = title
	_subtitle = subtitle
	_tag = tag.to_upper()
	_style = style
	_active = true
	_anim_t = 0.0
	visible = true
	set_process(true)

	_alpha = 0.0
	_line_progress = 0.0
	_slide_y = 16.0

	var fade_in: float = 0.22 if style == Style.BRUTAL else 0.50
	var fade_out: float = 0.28 if style == Style.BRUTAL else 0.38

	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_method(func(v: float) -> void: _alpha = v, 0.0, 1.0, fade_in).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(v: float) -> void: _line_progress = v, 0.0, 1.0, fade_in * 1.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(v: float) -> void: _slide_y = v, 16.0, 0.0, fade_in).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_tween.chain().tween_interval(hold_time)
	_tween.chain().set_parallel(true)
	_tween.tween_method(func(v: float) -> void: _alpha = v, 1.0, 0.0, fade_out).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_tween.tween_method(func(v: float) -> void: _slide_y = v, 0.0, -12.0, fade_out).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void:
		_active = false
		visible = false
		set_process(false)
		card_finished.emit()
	)


func clear_stamp() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	_active = false
	_alpha = 0.0
	if _brick_label != null:
		_brick_label.visible = false
	if _top_banner_root != null:
		_top_banner_root.visible = false
	visible = false
	set_process(false)
	if _canvas != null:
		_canvas.queue_redraw()


func _process(delta: float) -> void:
	if not _active:
		set_process(false)
		return
	_anim_t += delta
	_canvas.queue_redraw()


func _draw_card() -> void:
	if not _active or _alpha <= 0.005:
		return

	var a: float = _alpha
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.5 + _slide_y
	var accent: Color = Color("#9DD5F2") if _style == Style.TACTICAL else Color("#E53E3E")

	if not _tag.is_empty():
		var tw: float = NoirFonts.MONO.get_string_size(_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 44.0
		var tr: Rect2 = Rect2(cx - tw * 0.5, cy - 114.0, tw, 36.0)
		_canvas.draw_rect(tr, Color(accent.r * 0.18, accent.g * 0.06, accent.b * 0.06, 0.68 * a), true)
		_canvas.draw_rect(tr, Color(accent.r, accent.g, accent.b, 0.88 * a), false, 1.6)
		var cw: float = 300.0 * _line_progress
		_canvas.draw_line(Vector2(tr.position.x - cw, tr.position.y + 18), Vector2(tr.position.x - 10, tr.position.y + 18), Color(accent.r, accent.g, accent.b, 0.35 * a), 1.4, true)
		_canvas.draw_line(Vector2(tr.position.x + tr.size.x + 10, tr.position.y + 18), Vector2(tr.position.x + tr.size.x + cw, tr.position.y + 18), Color(accent.r, accent.g, accent.b, 0.35 * a), 1.4, true)
		_canvas.draw_string(NoirFonts.MONO, Vector2(tr.position.x, tr.position.y + 24), _tag, HORIZONTAL_ALIGNMENT_CENTER, tw, 17, Color(accent.r, accent.g, accent.b, a).lightened(0.2))

	var tfont: Font = NoirFonts.DISPLAY if _style == Style.BRUTAL else NoirFonts.SERIF_BOLD
	var tsz: int = 84 if _style == Style.BRUTAL else 74
	_canvas.draw_string(tfont, Vector2(123, cy + 22), _title.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x - 240, tsz, Color(0, 0, 0, 0.85 * a))
	_canvas.draw_string(tfont, Vector2(120, cy + 18), _title.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, size.x - 240, tsz, Color(0.96, 0.94, 0.90, a))

	var hw: float = 280.0 * _line_progress
	_canvas.draw_line(Vector2(cx - hw, cy + 48), Vector2(cx + hw, cy + 48), Color(accent.r, accent.g, accent.b, 0.9 * a), 2.2, true)

	if not _subtitle.is_empty():
		_canvas.draw_string(NoirFonts.MONO, Vector2(140, cy + 86), _subtitle, HORIZONTAL_ALIGNMENT_CENTER, size.x - 280, 18, Color(0.88, 0.84, 0.76, 0.90 * a))
