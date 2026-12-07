extends Button

signal picked(index: int)

@onready var accent_strip: ColorRect = $AccentStrip
@onready var tone_icon: TextureRect = $MarginContainer/HBoxContainer/ToneIcon
@onready var key_hint: Label = $MarginContainer/HBoxContainer/KeyHint
@onready var choice_label: Label = $MarginContainer/HBoxContainer/ChoiceLabel

var _index: int = 0
var _accent_color: Color = Color.WHITE
var _hover_tween: Tween


func setup(index: int, text_content: String, tone: GameState.ChoiceTone) -> void:
	_index = index
	var info: Dictionary = GameState.TONE_DATA.get(tone, GameState.TONE_DATA[GameState.ChoiceTone.COLD])
	_accent_color = info["color"]

	accent_strip.color = _accent_color
	key_hint.text = "[%d]" % (index + 1)
	key_hint.add_theme_color_override("font_color", _accent_color.darkened(0.2))
	choice_label.text = text_content
	choice_label.add_theme_color_override("font_color", _accent_color.lightened(0.35))

	# Load custom 34x34 PNG if present; otherwise generate a crisp colored diamond badge so it never errors
	var icon_path: String = info["icon"]
	if ResourceLoader.exists(icon_path):
		tone_icon.texture = load(icon_path)
	else:
		tone_icon.texture = _create_fallback_badge(_accent_color)

	pressed.connect(func() -> void: picked.emit(_index))
	mouse_entered.connect(_on_hover_enter)
	mouse_exited.connect(_on_hover_exit)


func _on_hover_enter() -> void:
	choice_label.add_theme_color_override("font_color", Color.WHITE)
	accent_strip.color = _accent_color.lightened(0.25)
	_tween_shift(10.0)


func _on_hover_exit() -> void:
	choice_label.add_theme_color_override("font_color", _accent_color.lightened(0.35))
	accent_strip.color = _accent_color
	_tween_shift(0.0)


func _tween_shift(target_offset: float) -> void:
	if _hover_tween != null and _hover_tween.is_running():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_property(choice_label, "position:x", choice_label.position.x, 0.01) # ensures layout ready
	_hover_tween.tween_property(self, "modulate", Color(1.18, 1.18, 1.18) if target_offset > 0.0 else Color.WHITE, 0.14)


func _create_fallback_badge(col: Color) -> ImageTexture:
	var img: Image = Image.create(34, 34, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2(16.5, 16.5)
	for y in range(34):
		for x in range(34):
			var dist: float = absf(x - center.x) + absf(y - center.y)
			if dist <= 11.0:
				img.set_pixel(x, y, col)
			elif dist <= 13.5:
				img.set_pixel(x, y, col.lightened(0.4))
	return ImageTexture.create_from_image(img)
