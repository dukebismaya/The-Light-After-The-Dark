extends Control

## Identity Check Modal — Exact match to UI_NAME_PROMPT_MODAL.png.
## Warm amber-cornered chamfered frosted glass card, ID badge icon,
## centered dark inset input with amber caret, and solid amber CONFIRM button!

signal name_confirmed(chosen_name: String)

const ICON_ID: Texture2D = preload("res://assets/art/ui_icons/ui_id_card.svg")
const ICON_CHECK: Texture2D = preload("res://assets/art/ui_icons/ui_check.svg")

var _card_root: Control
var _name_input: LineEdit
var _confirm_btn: NoirGlassButton
var _is_open: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.025, 0.038, 0.56)
	add_child(dim)

	_card_root = Control.new()
	_card_root.position = Vector2(546, 212)
	_card_root.size = Vector2(828, 656)
	_card_root.pivot_offset = _card_root.size * 0.5
	add_child(_card_root)

	var frame: NoirGlassFrame = NoirGlassFrame.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.chamfer_size = 24.0
	frame.fill_color = Color(0.085, 0.082, 0.075, 0.84)
	frame.border_color = Color(0.68, 0.64, 0.56, 0.48)
	frame.accent_color = Color("#F0A83A")
	frame.glow_strength = 0.25
	frame.show_crosshairs = true
	frame.corner_accent_highlight = true
	_card_root.add_child(frame)

	# Micro Corner Metadata Tags (matching UI_NAME_PROMPT_MODAL.png)
	_add_micro_tag("MODAL // ID_VERIFY_01", Vector2(560, 26), 210, HORIZONTAL_ALIGNMENT_RIGHT)
	_add_micro_tag("MODAL // ID_VERIFY_01", Vector2(58, 616), 220, HORIZONTAL_ALIGNMENT_LEFT)
	_add_micro_tag("SESSION: RECON", Vector2(560, 616), 210, HORIZONTAL_ALIGNMENT_RIGHT)

	# Glowing Amber ID Badge Icon
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.texture = ICON_ID
	icon_rect.position = Vector2(368, 66)
	icon_rect.size = Vector2(92, 92)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_root.add_child(icon_rect)

	# IDENTITY CHECK Title
	var title: Label = Label.new()
	title.text = "IDENTITY CHECK"
	title.position = Vector2(64, 170)
	title.size = Vector2(700, 66)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", NoirFonts.DISPLAY)
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("#F8F8FA"))
	_card_root.add_child(title)

	# Amber Underline Accent Rule
	var rule: ColorRect = ColorRect.new()
	rule.position = Vector2(184, 240)
	rule.size = Vector2(460, 3)
	rule.color = Color("#F0A83A")
	_card_root.add_child(rule)

	# Subtitle Prompt
	var sub: Label = Label.new()
	sub.text = "YOU STILL REMEMBER YOUR OWN NAME, RIGHT?"
	sub.position = Vector2(64, 266)
	sub.size = Vector2(700, 34)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", NoirFonts.UI)
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color("#E6E2D8"))
	_card_root.add_child(sub)

	# Dark Inset Chamfered Input Frame
	var input_frame: NoirGlassFrame = NoirGlassFrame.new()
	input_frame.position = Vector2(68, 326)
	input_frame.size = Vector2(692, 102)
	input_frame.chamfer_size = 14.0
	input_frame.fill_color = Color(0.055, 0.062, 0.075, 0.92)
	input_frame.border_color = Color(0.55, 0.58, 0.64, 0.55)
	input_frame.show_crosshairs = false
	input_frame.show_sheen = false
	_card_root.add_child(input_frame)

	_name_input = LineEdit.new()
	_name_input.position = Vector2(88, 336)
	_name_input.size = Vector2(652, 82)
	_name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_input.max_length = 16
	_name_input.placeholder_text = "RED"
	_name_input.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_name_input.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_name_input.add_theme_font_override("font", NoirFonts.DISPLAY)
	_name_input.add_theme_font_size_override("font_size", 48)
	_name_input.add_theme_color_override("font_color", Color("#FFFFFF"))
	_name_input.add_theme_color_override("caret_color", Color("#F0A83A"))
	_name_input.add_theme_color_override("selection_color", Color(0.94, 0.66, 0.23, 0.42))
	_name_input.text_submitted.connect(func(_t: String) -> void: _submit())
	_card_root.add_child(_name_input)

	# Helper Caption
	var hint: Label = Label.new()
	hint.text = "DEFAULT: RED // MAX 16 CHARS"
	hint.position = Vector2(64, 444)
	hint.size = Vector2(700, 26)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72, 0.82))
	_card_root.add_child(hint)

	# Glowing Solid Amber Confirm Button
	_confirm_btn = NoirGlassButton.new()
	_confirm_btn.position = Vector2(180, 504)
	_confirm_btn.size = Vector2(468, 72)
	_confirm_btn.label_text = "[ENTER] CONFIRM IDENTITY"
	_confirm_btn.icon_texture = ICON_CHECK
	_confirm_btn.accent_color = Color("#F0A83A")
	_confirm_btn.chamfer_size = 12.0
	_confirm_btn.solid_accent_fill = true
	_confirm_btn.center_content = true
	_confirm_btn.label_font_size = 22
	_confirm_btn.pressed.connect(_submit)
	_card_root.add_child(_confirm_btn)


func _add_micro_tag(txt: String, pos: Vector2, w: float, align: HorizontalAlignment) -> void:
	var l: Label = Label.new()
	l.text = txt
	l.position = pos
	l.size = Vector2(w, 20)
	l.horizontal_alignment = align
	l.add_theme_font_override("font", NoirFonts.MONO)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65, 0.65))
	_card_root.add_child(l)


func open_prompt(default_name: String = "Red") -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_is_open = true
	visible = true
	_name_input.text = default_name.to_upper()
	_name_input.select_all()
	_name_input.grab_focus()

	_card_root.modulate.a = 0.0
	_card_root.scale = Vector2(0.94, 0.94)
	var tw: Tween = create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card_root, "modulate:a", 1.0, 0.24)
	tw.tween_property(_card_root, "scale", Vector2.ONE, 0.24)


func _submit() -> void:
	if not _is_open:
		return
	AudioFX.play_ui_confirm()
	_is_open = false
	var raw: String = _name_input.text.strip_edges()
	if raw.is_empty():
		raw = "Red"
	else:
		# Keep nice Title Case if player left uppercase default "RED"
		if raw == "RED":
			raw = "Red"
	GameState.set_player_name(raw)
	visible = false
	name_confirmed.emit(GameState.player_name)
