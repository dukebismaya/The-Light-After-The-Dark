extends Button

signal picked(index: int)

@onready var accent_strip: ColorRect = $AccentStrip
@onready var tone_icon: TextureRect = $MarginContainer/HBoxContainer/ToneIcon
@onready var key_hint: Label = $MarginContainer/HBoxContainer/KeyHint
@onready var tone_tag: Label = $MarginContainer/HBoxContainer/ToneTag
@onready var choice_label: Label = $MarginContainer/HBoxContainer/ChoiceLabel

var _index: int = 0
var _accent_color: Color = Color.WHITE
var _hover_tween: Tween
var _style_normal: StyleBoxFlat
var _style_hover: StyleBoxFlat
var _style_pressed: StyleBoxFlat


func setup(index: int, text_content: String, tone: GameState.ChoiceTone) -> void:
	_index = index
	var info: Dictionary = GameState.TONE_DATA.get(tone, GameState.TONE_DATA[GameState.ChoiceTone.COLD])
	_accent_color = info["color"]
	var tag_name: String = info.get("label", "CHOICE")

	# Build per-tone noir button StyleBoxes so hover illuminates with the exact tone glow
	_style_normal = NoirTheme.make_button(
		Color(0.042, 0.052, 0.082, 0.92),
		Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.35),
		1, 0, 0
	)
	_style_hover = NoirTheme.make_button(
		Color(_accent_color.r * 0.22 + 0.05, _accent_color.g * 0.18 + 0.05, _accent_color.b * 0.22 + 0.07, 0.98),
		_accent_color.lightened(0.25),
		2, 0, 0
	)
	_style_pressed = NoirTheme.make_button(
		Color(_accent_color.r * 0.35, _accent_color.g * 0.25, _accent_color.b * 0.28, 1.0),
		Color.WHITE,
		2, 0, 0
	)

	add_theme_stylebox_override("normal", _style_normal)
	add_theme_stylebox_override("hover", _style_hover)
	add_theme_stylebox_override("pressed", _style_pressed)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	accent_strip.color = _accent_color
	key_hint.text = "[%d]" % (index + 1)
	key_hint.add_theme_color_override("font_color", _accent_color.lightened(0.15))

	tone_tag.text = tag_name
	tone_tag.add_theme_color_override("font_color", _accent_color)

	choice_label.text = text_content
	choice_label.add_theme_color_override("font_color", Color("#EAECEF"))

	# Prefer custom .png if dropped in, otherwise load our crisp vector .svg icon!
	var icon_path: String = info["icon"]
	var png_alt: String = icon_path.replace(".svg", ".png")
	if ResourceLoader.exists(png_alt):
		tone_icon.texture = load(png_alt)
	elif ResourceLoader.exists(icon_path):
		tone_icon.texture = load(icon_path)

	pressed.connect(func() -> void:
		AudioFX.play_ui_confirm()
		picked.emit(_index)
	)
	mouse_entered.connect(_on_hover_enter)
	mouse_exited.connect(_on_hover_exit)


func _on_hover_enter() -> void:
	AudioFX.play_ui_hover()
	choice_label.add_theme_color_override("font_color", Color.WHITE)
	accent_strip.color = _accent_color.lightened(0.32)
	_tween_hover(true)


func _on_hover_exit() -> void:
	choice_label.add_theme_color_override("font_color", Color("#EAECEF"))
	accent_strip.color = _accent_color
	_tween_hover(false)


func _tween_hover(hovered: bool) -> void:
	if _hover_tween != null and _hover_tween.is_running():
		_hover_tween.kill()
	_hover_tween = create_tween().set_parallel(true)
	_hover_tween.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(accent_strip, "offset_right", 14.0 if hovered else 6.0, 0.14)
	_hover_tween.tween_property(self, "modulate", Color(1.12, 1.12, 1.12) if hovered else Color.WHITE, 0.14)
