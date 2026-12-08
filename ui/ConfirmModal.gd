extends CanvasLayer

## Glassmorphic "Are You Sure?" Confirmation Modal — Matches NamePromptModal.gd's exact
## chamfered frosted glass design, corner highlights, crosshair accents & micro metadata tags!
## Runs pause-safely (PROCESS_MODE_ALWAYS) over PauseMenu or in-game gameplay.

signal confirmed
signal cancelled

const ICON_EXIT: Texture2D = preload("res://assets/art/ui_icons/ui_exit.svg")
const ICON_PLAY: Texture2D = preload("res://assets/art/ui_icons/ui_play.svg")

var _root: Control
var _card_root: Control
var _title_lbl: Label
var _body_lbl: Label
var _confirm_btn: NoirGlassButton
var _cancel_btn: NoirGlassButton
var _is_open: bool = false
var _selected_idx: int = 0 # 0 = CANCEL (safe default), 1 = CONFIRM
var _buttons: Array[NoirGlassButton] = []


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.014, 0.018, 0.028, 0.72)
	_root.add_child(dim)

	_card_root = Control.new()
	_card_root.position = Vector2(560, 290)
	_card_root.size = Vector2(800, 500)
	_card_root.pivot_offset = _card_root.size * 0.5
	_root.add_child(_card_root)

	var frame: NoirGlassFrame = NoirGlassFrame.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.chamfer_size = 24.0
	frame.fill_color = Color(0.068, 0.064, 0.078, 0.90)
	frame.border_color = Color(0.82, 0.36, 0.36, 0.56)
	frame.accent_color = Color("#E53E3E")
	frame.glow_strength = 0.30
	frame.show_crosshairs = true
	frame.corner_accent_highlight = true
	_card_root.add_child(frame)

	# Micro Corner Metadata Tags (exact matching language to NamePromptModal!)
	_add_micro_tag("MODAL // CONFIRM_EXIT", Vector2(520, 24), 230, HORIZONTAL_ALIGNMENT_RIGHT)
	_add_micro_tag("UNSAVED PROGRESS", Vector2(54, 462), 230, HORIZONTAL_ALIGNMENT_LEFT)
	_add_micro_tag("[ESC] CANCEL", Vector2(520, 462), 230, HORIZONTAL_ALIGNMENT_RIGHT)

	# Crimson Exit Icon
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.texture = ICON_EXIT
	icon_rect.position = Vector2(364, 58)
	icon_rect.size = Vector2(72, 72)
	icon_rect.modulate = Color("#E53E3E")
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_root.add_child(icon_rect)

	# Title
	_title_lbl = Label.new()
	_title_lbl.text = "ARE YOU SURE?"
	_title_lbl.position = Vector2(54, 146)
	_title_lbl.size = Vector2(692, 60)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", NoirFonts.DISPLAY)
	_title_lbl.add_theme_font_size_override("font_size", 50)
	_title_lbl.add_theme_color_override("font_color", Color("#F8F8FA"))
	_card_root.add_child(_title_lbl)

	# Crimson Underline Rule
	var rule: ColorRect = ColorRect.new()
	rule.position = Vector2(180, 212)
	rule.size = Vector2(440, 3)
	rule.color = Color("#E53E3E")
	_card_root.add_child(rule)

	# Body Prompt
	_body_lbl = Label.new()
	_body_lbl.text = "Are you sure you want to quit to the Main Menu?\nAny unsaved progress in this scene will be lost."
	_body_lbl.position = Vector2(64, 240)
	_body_lbl.size = Vector2(672, 92)
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_override("font", NoirFonts.BODY)
	_body_lbl.add_theme_font_size_override("font_size", 22)
	_body_lbl.add_theme_color_override("font_color", Color("#DCE2EC"))
	_card_root.add_child(_body_lbl)

	# Side-by-Side Chamfered Glass Action Buttons
	_cancel_btn = NoirGlassButton.new()
	_cancel_btn.position = Vector2(76, 360)
	_cancel_btn.size = Vector2(304, 68)
	_cancel_btn.label_text = "CANCEL"
	_cancel_btn.icon_texture = ICON_PLAY
	_cancel_btn.accent_color = Color("#94A3B8")
	_cancel_btn.chamfer_size = 12.0
	_cancel_btn.center_content = true
	_cancel_btn.label_font_size = 21
	_cancel_btn.pressed.connect(_on_cancel)
	_cancel_btn.mouse_entered.connect(func() -> void: _select_index(0))
	_card_root.add_child(_cancel_btn)

	_confirm_btn = NoirGlassButton.new()
	_confirm_btn.position = Vector2(420, 360)
	_confirm_btn.size = Vector2(304, 68)
	_confirm_btn.label_text = "YES, QUIT"
	_confirm_btn.icon_texture = ICON_EXIT
	_confirm_btn.accent_color = Color("#E53E3E")
	_confirm_btn.chamfer_size = 12.0
	_confirm_btn.solid_accent_fill = true
	_confirm_btn.center_content = true
	_confirm_btn.label_font_size = 21
	_confirm_btn.pressed.connect(_on_confirm)
	_confirm_btn.mouse_entered.connect(func() -> void: _select_index(1))
	_card_root.add_child(_confirm_btn)

	_buttons = [_cancel_btn, _confirm_btn]


func _add_micro_tag(txt: String, pos: Vector2, w: float, align: HorizontalAlignment) -> void:
	var l: Label = Label.new()
	l.text = txt
	l.position = pos
	l.size = Vector2(w, 20)
	l.horizontal_alignment = align
	l.add_theme_font_override("font", NoirFonts.MONO)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68, 0.68))
	_card_root.add_child(l)


func _select_index(idx: int) -> void:
	_selected_idx = wrapi(idx, 0, _buttons.size())
	for i in range(_buttons.size()):
		_buttons[i].set_highlighted(i == _selected_idx)


func open_confirm(title_txt: String, body_txt: String, confirm_label: String = "YES, QUIT", cancel_label: String = "CANCEL") -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_title_lbl.text = title_txt.to_upper()
	_body_lbl.text = body_txt
	_confirm_btn.label_text = confirm_label.to_upper()
	_cancel_btn.label_text = cancel_label.to_upper()

	_is_open = true
	visible = true
	_select_index(0)

	_root.modulate.a = 0.0
	_card_root.scale = Vector2(0.94, 0.94)
	var tw: Tween = create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_root, "modulate:a", 1.0, 0.22)
	tw.tween_property(_card_root, "scale", Vector2.ONE, 0.24)


func close_silent() -> void:
	_is_open = false
	visible = false


func _on_confirm() -> void:
	if not _is_open:
		return
	AudioFX.play_ui_confirm()
	_is_open = false
	visible = false
	confirmed.emit()


func _on_cancel() -> void:
	if not _is_open:
		return
	AudioFX.play_ui_hover()
	_is_open = false
	visible = false
	cancelled.emit()


func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	# Right-click or Escape cancels safely without leaking to PauseMenu!
	if event.is_action_pressed("pause_menu") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		_on_cancel()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_A, KEY_LEFT, KEY_W, KEY_UP]:
			AudioFX.play_ui_hover()
			_select_index(_selected_idx - 1)
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_D, KEY_RIGHT, KEY_S, KEY_DOWN]:
			AudioFX.play_ui_hover()
			_select_index(_selected_idx + 1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_buttons[_selected_idx].pressed.emit()
		elif event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_on_cancel()
