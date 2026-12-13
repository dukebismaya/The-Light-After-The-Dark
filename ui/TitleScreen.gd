extends Control

## Living Glassmorphic Main Menu — Exact match to UI_MAIN_MENU.png.
## Left chamfered dark-glass panel, glowing crimson active button + pulsing left dot,
## W/S & Up/Down + Enter navigation, inline Chapters drawer, and live Red sprite behind!

signal continue_requested
signal new_story_requested
signal chapter_selected(chapter_id: StringName)
signal settings_requested
signal about_requested
signal quit_requested
signal ambient_lightning_requested

const ICON_PLAY: Texture2D = preload("res://assets/art/ui_icons/ui_play.svg")
const ICON_FLAME: Texture2D = preload("res://assets/art/ui_icons/ui_flame.svg")
const ICON_BOOKMARK: Texture2D = preload("res://assets/art/ui_icons/ui_bookmark.svg")
const ICON_GEAR: Texture2D = preload("res://assets/art/ui_icons/ui_gear.svg")
const ICON_EXIT: Texture2D = preload("res://assets/art/ui_icons/ui_exit.svg")
const BRICK_SHADER: Shader = preload("res://shaders/brick_text.gdshader")
const BRICK_GRAIN: Texture2D = preload("res://assets/art/vfx/brick_text_grain.png")

var _glass_panel: NoirGlassFrame
var _menu_group: Control
var _chapters_drawer: NoirGlassFrame
var _title_box: Control
var _brick_mat: ShaderMaterial
var _buttons: Array[NoirGlassButton] = []
var _selected_idx: int = 0
var _is_open: bool = false
var _chapters_open: bool = false
var _lightning_timer: float = 5.5
var _glint_time: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_select_index(0)


func _build_ui() -> void:
	_menu_group = Control.new()
	_menu_group.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_group)

	# Left Chamfered Dark Glass Frame (matches UI_MAIN_MENU.png proportions)
	_glass_panel = NoirGlassFrame.new()
	_glass_panel.position = Vector2(96, 112)
	_glass_panel.size = Vector2(516, 868)
	_glass_panel.chamfer_size = 24.0
	_glass_panel.fill_color = Color(0.048, 0.058, 0.082, 0.78)
	_glass_panel.border_color = Color(0.62, 0.68, 0.78, 0.44)
	_glass_panel.show_crosshairs = false
	_menu_group.add_child(_glass_panel)

	# Title Header Block — Gritty Brick-Textured Display Lettering (no studio subtitle or divider line!)
	_brick_mat = ShaderMaterial.new()
	_brick_mat.shader = BRICK_SHADER
	_brick_mat.set_shader_parameter("u_brick_tex", BRICK_GRAIN)
	_brick_mat.set_shader_parameter("u_brick_scale", 3.2)
	_brick_mat.set_shader_parameter("u_glint_pos", -0.3)
	_brick_mat.set_shader_parameter("u_tint", Color(0.96, 0.94, 0.90, 1.0))

	_title_box = Control.new()
	_title_box.position = Vector2(138, 198)
	_title_box.size = Vector2(440, 168)
	_title_box.rotation_degrees = -4.2
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_group.add_child(_title_box)

	# Crisp dark shadow backing behind brick-textured letters for high contrast on dark glass
	var t1_sh: Label = Label.new()
	t1_sh.text = "THE LIGHT AFTER"
	t1_sh.position = Vector2(4, 5)
	t1_sh.size = Vector2(440, 62)
	t1_sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1_sh.add_theme_font_override("font", NoirFonts.DISPLAY)
	t1_sh.add_theme_font_size_override("font_size", 52)
	t1_sh.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 0.88))
	_title_box.add_child(t1_sh)

	var t1: Label = Label.new()
	t1.text = "THE LIGHT AFTER"
	t1.position = Vector2(0, 0)
	t1.size = Vector2(440, 62)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.material = _brick_mat
	t1.add_theme_font_override("font", NoirFonts.DISPLAY)
	t1.add_theme_font_size_override("font_size", 52)
	t1.add_theme_color_override("font_color", Color.WHITE)
	_title_box.add_child(t1)

	var t2_sh: Label = Label.new()
	t2_sh.text = "THE BREAK"
	t2_sh.position = Vector2(5, 62)
	t2_sh.size = Vector2(440, 96)
	t2_sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2_sh.add_theme_font_override("font", NoirFonts.DISPLAY)
	t2_sh.add_theme_font_size_override("font_size", 86)
	t2_sh.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 0.92))
	_title_box.add_child(t2_sh)

	var t2: Label = Label.new()
	t2.text = "THE BREAK"
	t2.position = Vector2(0, 56)
	t2.size = Vector2(440, 96)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.material = _brick_mat
	t2.add_theme_font_override("font", NoirFonts.DISPLAY)
	t2.add_theme_font_size_override("font_size", 86)
	t2.add_theme_color_override("font_color", Color.WHITE)
	_title_box.add_child(t2)

	# Menu Button Stack (5 exact buttons matching UI_MAIN_MENU.png)
	var specs: Array[Dictionary] = [
		{"label": "CONTINUE", "icon": ICON_PLAY, "cb": func() -> void: continue_requested.emit()},
		{"label": "NEW STORY", "icon": ICON_FLAME, "cb": func() -> void: new_story_requested.emit()},
		{"label": "CHAPTERS", "icon": ICON_BOOKMARK, "cb": _toggle_chapters_drawer},
		{"label": "SETTINGS", "icon": ICON_GEAR, "cb": func() -> void: settings_requested.emit()},
		{"label": "QUIT", "icon": ICON_EXIT, "cb": func() -> void: quit_requested.emit()},
	]

	var stack: VBoxContainer = VBoxContainer.new()
	stack.position = Vector2(146, 444)
	stack.size = Vector2(416, 410)
	stack.add_theme_constant_override("separation", 18)
	_menu_group.add_child(stack)

	for i in range(specs.size()):
		var sp: Dictionary = specs[i]
		var btn: NoirGlassButton = NoirGlassButton.new()
		btn.custom_minimum_size = Vector2(416, 62)
		btn.label_text = sp["label"]
		btn.icon_texture = sp["icon"]
		btn.accent_color = Color("#E53E3E")
		btn.chamfer_size = 12.0
		btn.label_font_size = 22
		btn.show_active_dot = false
		btn.pressed.connect(sp["cb"])
		btn.mouse_entered.connect(func() -> void: _select_index(i))
		stack.add_child(btn)
		_buttons.append(btn)

	# Bottom Navigation Hint + Build Tag
	var nav_hint: Label = Label.new()
	nav_hint.text = "[W/S] NAVIGATE     [ENTER] SELECT"
	nav_hint.position = Vector2(126, 912)
	nav_hint.size = Vector2(456, 26)
	nav_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_hint.add_theme_font_override("font", NoirFonts.MONO)
	nav_hint.add_theme_font_size_override("font_size", 14)
	nav_hint.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 0.85))
	_menu_group.add_child(nav_hint)

	var build_lbl: Label = Label.new()
	build_lbl.text = "BUILD v1.0.4 // BLACKGLASS INTERACTIVE"
	build_lbl.position = Vector2(126, 954)
	build_lbl.size = Vector2(456, 22)
	build_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	build_lbl.add_theme_font_override("font", NoirFonts.MONO)
	build_lbl.add_theme_font_size_override("font_size", 12)
	build_lbl.add_theme_color_override("font_color", Color(0.62, 0.68, 0.78, 0.72))
	_menu_group.add_child(build_lbl)

	# Sleek bottom-right ABOUT / CREDITS chamfered quick button
	var about_btn: NoirGlassButton = NoirGlassButton.new()
	about_btn.position = Vector2(1624, 988)
	about_btn.size = Vector2(232, 50)
	about_btn.label_text = "ABOUT / CREDITS"
	about_btn.accent_color = Color("#F0A83A")
	about_btn.chamfer_size = 10.0
	about_btn.label_font_size = 16
	about_btn.center_content = true
	about_btn.pressed.connect(func() -> void: about_requested.emit())
	_menu_group.add_child(about_btn)

	# Inline Chapters Drawer (slides out cleanly to the right of main panel)
	_build_chapters_drawer()


func _build_chapters_drawer() -> void:
	_chapters_drawer = NoirGlassFrame.new()
	_chapters_drawer.position = Vector2(636, 420)
	_chapters_drawer.size = Vector2(430, 444)
	_chapters_drawer.chamfer_size = 18.0
	_chapters_drawer.fill_color = Color(0.048, 0.058, 0.084, 0.86)
	_chapters_drawer.border_color = Color(0.94, 0.66, 0.23, 0.65)
	_chapters_drawer.accent_color = Color("#F0A83A")
	_chapters_drawer.glow_strength = 0.35
	_chapters_drawer.corner_accent_highlight = true
	_chapters_drawer.visible = false
	_chapters_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_chapters_drawer)

	var title: Label = Label.new()
	title.text = "SELECT CHAPTER // PROLOGUE"
	title.position = Vector2(28, 22)
	title.size = Vector2(374, 28)
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", Color("#F0A83A"))
	_chapters_drawer.add_child(title)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.position = Vector2(28, 66)
	vb.size = Vector2(374, 356)
	vb.add_theme_constant_override("separation", 12)
	_chapters_drawer.add_child(vb)

	var chapters: Array[Dictionary] = [
		{"id": &"scene_0", "label": "SCENE 0 // BLACKOUT & ALLEY"},
		{"id": &"scene_1_crowbar", "label": "BEAT 1.1 // CROWBAR AMBUSH"},
		{"id": &"scene_2", "label": "SCENE 2 // THE HILLTOP"},
		{"id": &"scene_3", "label": "SCENE 3 // MORNING AFTER"},
		{"id": &"brawl_mode", "label": "ACTION // ALLEY BRAWL"},
	]
	for ch in chapters:
		var b: NoirGlassButton = NoirGlassButton.new()
		b.custom_minimum_size = Vector2(374, 56)
		b.label_text = ch["label"]
		b.icon_texture = ICON_PLAY
		b.accent_color = Color("#F0A83A") if ch["id"] == &"brawl_mode" else Color("#E53E3E")
		b.label_font_size = 17
		b.show_active_dot = false
		var cid: StringName = ch["id"]
		b.pressed.connect(func() -> void:
			_chapters_open = false
			_chapters_drawer.visible = false
			chapter_selected.emit(cid)
		)
		vb.add_child(b)


func _toggle_chapters_drawer() -> void:
	_chapters_open = not _chapters_open
	_chapters_drawer.visible = _chapters_open
	if _chapters_open:
		_chapters_drawer.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(_chapters_drawer, "modulate:a", 1.0, 0.18)


func _select_index(idx: int) -> void:
	if _buttons.is_empty():
		return
	_selected_idx = wrapi(idx, 0, _buttons.size())
	for i in range(_buttons.size()):
		_buttons[i].set_highlighted(i == _selected_idx)


func open_title() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_is_open = true
	_chapters_open = false
	_chapters_drawer.visible = false
	visible = true
	modulate.a = 1.0
	_glint_time = 0.0
	set_process(true)
	_select_index(0)

	# Cinematic left-to-right glass slide + staggered button entrance!
	_menu_group.position.x = -76.0
	_menu_group.modulate.a = 0.0
	var tw: Tween = create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_menu_group, "position:x", 0.0, 0.58)
	tw.tween_property(_menu_group, "modulate:a", 1.0, 0.45)

	for i in range(_buttons.size()):
		var b: NoirGlassButton = _buttons[i]
		b.modulate.a = 0.0
		var btw: Tween = create_tween()
		btw.tween_property(b, "modulate:a", 1.0, 0.24).set_delay(0.12 + float(i) * 0.055)


func close_title(duration: float = 0.45) -> void:
	_is_open = false
	_chapters_open = false
	_chapters_drawer.visible = false
	set_process(false)
	var tw: Tween = create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(_menu_group, "position:x", -90.0, duration)
	tw.tween_property(self, "modulate:a", 0.0, duration)
	tw.chain().tween_callback(func() -> void:
		visible = false
		_menu_group.position.x = 0.0
	)


func _process(delta: float) -> void:
	if not _is_open or not visible:
		set_process(false)
		return
	_glint_time += delta
	if _brick_mat != null:
		# Subtle slow wet-stone light sweep across the brick-textured Main Menu title
		var glint_u: float = fposmod(_glint_time * 0.28, 1.8) - 0.4
		_brick_mat.set_shader_parameter("u_glint_pos", glint_u)
	_lightning_timer -= delta
	if _lightning_timer <= 0.0:
		_lightning_timer = randf_range(6.0, 10.5)
		_pulse_title_flicker()
		ambient_lightning_requested.emit()


func _pulse_title_flicker() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(_title_box, "modulate", Color(1.4, 0.9, 0.9), 0.06)
	tw.tween_property(_title_box, "modulate", Color(0.65, 0.65, 0.72), 0.05)
	tw.tween_property(_title_box, "modulate", Color.WHITE, 0.14)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or not visible or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_W or event.keycode == KEY_UP:
			AudioFX.play_ui_hover()
			_select_index(_selected_idx - 1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_S or event.keycode == KEY_DOWN:
			AudioFX.play_ui_hover()
			_select_index(_selected_idx + 1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			AudioFX.play_ui_confirm()
			_buttons[_selected_idx].pressed.emit()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and _chapters_open:
			_chapters_open = false
			_chapters_drawer.visible = false
			get_viewport().set_input_as_handled()
