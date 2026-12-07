extends Control

signal advance_requested

@onready var box_panel: PanelContainer = $BoxPanel
@onready var margin_box: MarginContainer = $BoxPanel/MarginContainer
@onready var vbox: VBoxContainer = $BoxPanel/MarginContainer/VBoxContainer
@onready var speaker_label: Label = $BoxPanel/MarginContainer/VBoxContainer/SpeakerLabel
@onready var body_text: RichTextLabel = $BoxPanel/MarginContainer/VBoxContainer/BodyText

var _panel_style: StyleBoxFlat
var _typing_tween: Tween
var _is_typing: bool = false


func _ready() -> void:
	# Duplicate the StyleBox so changing opacity at runtime never mutates the saved resource
	var base_style: StyleBoxFlat = box_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if base_style != null:
		_panel_style = base_style.duplicate() as StyleBoxFlat
		box_panel.add_theme_stylebox_override("panel", _panel_style)

	GameState.ui_settings_changed.connect(_apply_ui_settings)
	_apply_ui_settings()
	hide_box()


func _apply_ui_settings() -> void:
	# 1. Auto-center box horizontally & keep safe clearance above 52px cinema bar
	var w: float = GameState.box_width
	var h: float = GameState.box_height
	var half_w: float = w * 0.5
	var bottom_clearance: float = 58.0

	box_panel.anchor_left = 0.5
	box_panel.anchor_right = 0.5
	box_panel.anchor_top = 1.0
	box_panel.anchor_bottom = 1.0
	box_panel.offset_left = -half_w
	box_panel.offset_right = half_w
	box_panel.offset_bottom = -bottom_clearance
	box_panel.offset_top = -(bottom_clearance + h)

	# 2. Proportional auto-padding & element spacing clamped to safe thresholds
	var pad_x: int = clampi(int(w * 0.025), 24, 48)
	var pad_y: int = clampi(int(h * 0.10), 14, 32)
	margin_box.add_theme_constant_override("margin_left", pad_x)
	margin_box.add_theme_constant_override("margin_right", pad_x)
	margin_box.add_theme_constant_override("margin_top", pad_y)
	margin_box.add_theme_constant_override("margin_bottom", pad_y)

	var sep: int = clampi(int(h * 0.045), 6, 16)
	vbox.add_theme_constant_override("separation", sep)

	# 3. Font sizes & dynamic overflow protection
	speaker_label.label_settings = null
	speaker_label.add_theme_font_size_override("font_size", GameState.speaker_font_size)

	var b_size: int = GameState.body_font_size
	body_text.add_theme_font_size_override("normal_font_size", b_size)
	body_text.add_theme_font_size_override("italics_font_size", b_size)
	body_text.add_theme_font_size_override("bold_font_size", b_size)
	body_text.add_theme_font_size_override("bold_italics_font_size", b_size)
	body_text.add_theme_font_size_override("mono_font_size", b_size)

	# Allow scroll only if huge font is combined with compact box height
	body_text.scroll_active = (b_size >= 34 and h <= 200.0)

	# 4. Panel transparency
	if _panel_style != null:
		_panel_style.bg_color.a = GameState.box_opacity


func show_line(speaker: String, text: String, speaker_color: Color = Color(0.85, 0.25, 0.25)) -> void:
	visible = true

	if speaker.is_empty():
		speaker_label.visible = false
	else:
		speaker_label.visible = true
		speaker_label.text = speaker.to_upper()
		speaker_label.add_theme_color_override("font_color", speaker_color)

	body_text.text = text

	if _typing_tween != null and _typing_tween.is_running():
		_typing_tween.kill()

	if GameState.instant_text:
		body_text.visible_ratio = 1.0
		_is_typing = false
		return

	body_text.visible_ratio = 0.0
	var char_count: int = maxi(1, body_text.get_parsed_text().length())
	var duration: float = float(char_count) / GameState.text_speed

	_is_typing = true
	_typing_tween = create_tween()
	_typing_tween.tween_property(body_text, "visible_ratio", 1.0, duration)
	_typing_tween.finished.connect(_on_typing_finished)


func hide_box() -> void:
	if _typing_tween != null and _typing_tween.is_running():
		_typing_tween.kill()
	_is_typing = false
	visible = false


func _on_typing_finished() -> void:
	_is_typing = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("advance_dialogue"):
		get_viewport().set_input_as_handled()
		if _is_typing:
			if _typing_tween != null and _typing_tween.is_running():
				_typing_tween.kill()
			body_text.visible_ratio = 1.0
			_is_typing = false
		else:
			advance_requested.emit()
