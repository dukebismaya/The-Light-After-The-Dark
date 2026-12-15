extends Control

## Dual-Mode Glassmorphic Choice Menu:
##  - FIGHT MODE: Exact match to UI_FIGHT_CHOICE_MENU.png (centered skewed header,
##    fiery burning fuse bar + 3.5s readout, side-by-side skewed crimson/amber cards + context bar).
##  - NORMAL MODE: Exact match to UI_NORMAL_CHOICE_DIALOGUE.png (left-aligned stacked
##    warm frosted glass cards keeping right-side character sprites 100% unobstructed!).

signal choice_selected(index: int, choice_data: Dictionary)
signal choice_timed_out

var _fight_root: Control
var _fight_canvas: Control
var _fight_cards_row: HBoxContainer
var _fight_context_panel: PanelContainer
var _fight_context_lbl: Label

var _normal_root: VBoxContainer

var _active_choices: Array[Dictionary] = []
var _is_open: bool = false
var _is_fight_mode: bool = false
var _prompt_header: String = "END THE FIGHT // DECIDE NOW"
var _time_remaining: float = 0.0
var _time_total: float = 0.0
var _last_tick_step: int = -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	_build_containers()
	close_menu()


func _build_containers() -> void:
	# --- FIGHT MODE CONTAINER (UI_FIGHT_CHOICE_MENU.png) ---
	_fight_root = Control.new()
	_fight_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fight_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fight_root)

	_fight_canvas = Control.new()
	_fight_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fight_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fight_canvas.draw.connect(_draw_fight_header_and_fuse)
	_fight_root.add_child(_fight_canvas)

	_fight_cards_row = HBoxContainer.new()
	_fight_cards_row.position = Vector2(394, 754)
	_fight_cards_row.size = Vector2(1132, 166)
	_fight_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_fight_cards_row.add_theme_constant_override("separation", 34)
	_fight_cards_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fight_root.add_child(_fight_cards_row)

	_fight_context_panel = PanelContainer.new()
	_fight_context_panel.position = Vector2(340, 956)
	_fight_context_panel.size = Vector2(1240, 56)
	var csb: StyleBoxFlat = StyleBoxFlat.new()
	csb.bg_color = Color(0.04, 0.048, 0.068, 0.84)
	csb.border_width_left = 1
	csb.border_width_top = 1
	csb.border_width_right = 1
	csb.border_width_bottom = 1
	csb.border_color = Color(0.55, 0.60, 0.68, 0.42)
	csb.corner_radius_top_left = 4
	csb.corner_radius_top_right = 4
	csb.corner_radius_bottom_right = 4
	csb.corner_radius_bottom_left = 4
	_fight_context_panel.add_theme_stylebox_override("panel", csb)
	_fight_root.add_child(_fight_context_panel)

	_fight_context_lbl = Label.new()
	_fight_context_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fight_context_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fight_context_lbl.add_theme_font_override("font", NoirFonts.BODY)
	_fight_context_lbl.add_theme_font_size_override("font_size", 21)
	_fight_context_lbl.add_theme_color_override("font_color", Color("#EAECEF"))
	_fight_context_panel.add_child(_fight_context_lbl)

	# --- NORMAL DIALOGUE CHOICE CONTAINER (UI_NORMAL_CHOICE_DIALOGUE.png) ---
	_normal_root = VBoxContainer.new()
	_normal_root.position = Vector2(294, 270)
	_normal_root.size = Vector2(820, 420)
	_normal_root.add_theme_constant_override("separation", 16)
	_normal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_normal_root)


func show_choices(choices: Array[Dictionary], time_limit: float = 0.0, prompt_header: String = "MAKE YOUR MOVE", is_fight_mode: bool = false, context_line: String = "") -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_clear_cards()
	_active_choices = choices
	_is_open = true
	_is_fight_mode = is_fight_mode
	_prompt_header = prompt_header.to_upper()
	visible = true

	_fight_root.visible = is_fight_mode
	_normal_root.visible = not is_fight_mode

	if is_fight_mode:
		_fight_context_panel.visible = not context_line.is_empty()
		_fight_context_lbl.text = context_line
		for i in range(choices.size()):
			var card: _FightChoiceCard = _FightChoiceCard.new()
			card.setup(i, choices[i])
			var idx: int = i
			card.pressed.connect(func() -> void: _on_picked(idx))
			_fight_cards_row.add_child(card)
	else:
		# Vertically anchor above the dialogue box cleanly on the left side
		var card_h: float = 116.0
		var total_h: float = float(choices.size()) * card_h + float(maxi(0, choices.size() - 1)) * 16.0
		_normal_root.position = Vector2(294, clampf(686.0 - total_h, 210.0, 460.0))
		for i in range(choices.size()):
			var card: _NormalChoiceCard = _NormalChoiceCard.new()
			card.setup(i, choices[i])
			var idx: int = i
			card.pressed.connect(func() -> void: _on_picked(idx))
			_normal_root.add_child(card)

			card.modulate.a = 0.0
			var tw: Tween = create_tween()
			tw.tween_property(card, "modulate:a", 1.0, 0.16).set_delay(float(i) * 0.05)

	if time_limit > 0.0:
		_time_total = time_limit
		_time_remaining = time_limit
		_last_tick_step = -1
		set_process(true)
	else:
		_time_total = 0.0
		_time_remaining = 0.0
		set_process(false)

	if is_fight_mode:
		_fight_canvas.queue_redraw()


func close_menu() -> void:
	set_process(false)
	_is_open = false
	_time_total = 0.0
	visible = false
	_clear_cards()


func _clear_cards() -> void:
	for c in _fight_cards_row.get_children():
		c.queue_free()
	for c in _normal_root.get_children():
		c.queue_free()


func _on_picked(index: int) -> void:
	if not _is_open or index < 0 or index >= _active_choices.size():
		return
	var chosen: Dictionary = _active_choices[index]
	close_menu()
	choice_selected.emit(index, chosen)


func _process(delta: float) -> void:
	if not _is_open or _time_total <= 0.0:
		set_process(false)
		return

	_time_remaining -= delta
	var step: int = int(ceilf(_time_remaining * 2.0))
	if _time_remaining <= 1.5 and step != _last_tick_step and _time_remaining > 0.0:
		_last_tick_step = step
		AudioFX.play_qte_tick(_time_remaining <= 0.8)

	if _is_fight_mode:
		_fight_canvas.queue_redraw()

	if _time_remaining <= 0.0:
		close_menu()
		choice_timed_out.emit()


func _draw_fight_header_and_fuse() -> void:
	if not _is_fight_mode:
		return
	var disp_font: Font = NoirFonts.DISPLAY
	var mono_font: Font = NoirFonts.MONO
	var cx: float = 960.0

	# Skewed Dark Header Box: "END THE FIGHT // DECIDE NOW"
	var hw: float = 540.0
	var hh: float = 64.0
	var hy: float = 640.0
	var sk: float = 18.0
	var hpoly: PackedVector2Array = PackedVector2Array([
		Vector2(cx - hw * 0.5 + sk, hy),
		Vector2(cx + hw * 0.5 + sk, hy),
		Vector2(cx + hw * 0.5 - sk, hy + hh),
		Vector2(cx - hw * 0.5 - sk, hy + hh),
	])
	_fight_canvas.draw_colored_polygon(hpoly, Color(0.05, 0.055, 0.072, 0.90))
	var hloop: PackedVector2Array = hpoly.duplicate()
	hloop.append(hpoly[0])
	_fight_canvas.draw_polyline(hloop, Color("#E53E3E"), 2.4, true)

	# Flanking crimson accent chevrons
	for side in [-1.0, 1.0]:
		var bx: float = cx + side * (hw * 0.5 + 24.0)
		for k in range(3):
			var ox: float = bx + side * float(k) * 14.0
			_fight_canvas.draw_line(Vector2(ox + 6, hy + 20), Vector2(ox - 4, hy + 38), Color("#E53E3E"), 4.0, true)

	_fight_canvas.draw_string(disp_font, Vector2(cx - hw * 0.5, hy + 46), _prompt_header, HORIZONTAL_ALIGNMENT_CENTER, hw, 36, Color("#FFFFFF"))

	# Fiery Crimson-to-Amber Burning Fuse Timer Bar + 3.5s readout
	if _time_total > 0.0:
		var ratio: float = clampf(_time_remaining / _time_total, 0.0, 1.0)
		var bw: float = 550.0
		var bh: float = 16.0
		var bx0: float = cx - bw * 0.5 - 32.0
		var by0: float = 716.0
		var track: PackedVector2Array = PackedVector2Array([
			Vector2(bx0 + 8, by0),
			Vector2(bx0 + bw + 8, by0),
			Vector2(bx0 + bw, by0 + bh),
			Vector2(bx0, by0 + bh),
		])
		_fight_canvas.draw_colored_polygon(track, Color(0.05, 0.055, 0.075, 0.88))
		var tloop: PackedVector2Array = track.duplicate()
		tloop.append(track[0])
		_fight_canvas.draw_polyline(tloop, Color(0.88, 0.25, 0.22, 0.72), 1.6, true)

		var fw: float = bw * ratio
		if fw > 4.0:
			var fpoly: PackedVector2Array = PackedVector2Array([
				Vector2(bx0 + 9, by0 + 2),
				Vector2(bx0 + fw + 7, by0 + 2),
				Vector2(bx0 + fw, by0 + bh - 2),
				Vector2(bx0 + 2, by0 + bh - 2),
			])
			_fight_canvas.draw_colored_polygon(fpoly, Color("#E54434").lerp(Color("#F0A83A"), 1.0 - ratio))
			# Bright burning spark tip
			var tip: Vector2 = Vector2(bx0 + fw + 3, by0 + bh * 0.5)
			_fight_canvas.draw_circle(tip, 14.0, Color(1.0, 0.72, 0.28, 0.42))
			_fight_canvas.draw_circle(tip, 6.0, Color(1.0, 0.96, 0.85, 0.98))

		_fight_canvas.draw_string(mono_font, Vector2(bx0 + bw + 20, by0 + 18), "%.1fs" % maxf(0.0, _time_remaining), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#F5C478"))


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("choice_1") and _active_choices.size() >= 1:
		get_viewport().set_input_as_handled()
		AudioFX.play_ui_confirm()
		_on_picked(0)
	elif event.is_action_pressed("choice_2") and _active_choices.size() >= 2:
		get_viewport().set_input_as_handled()
		AudioFX.play_ui_confirm()
		_on_picked(1)
	elif event.is_action_pressed("choice_3") and _active_choices.size() >= 3:
		get_viewport().set_input_as_handled()
		AudioFX.play_ui_confirm()
		_on_picked(2)
	elif event.is_action_pressed("choice_4") and _active_choices.size() >= 4:
		get_viewport().set_input_as_handled()
		AudioFX.play_ui_confirm()
		_on_picked(3)


## Internal: Side-by-side skewed fight card (UI_FIGHT_CHOICE_MENU.png)
class _FightChoiceCard extends Button:
	var _idx: int = 0
	var _tone_label: String = "BRUTAL"
	var _body_text: String = ""
	var _accent: Color = Color("#E53E3E")
	var _icon: Texture2D
	var _hover_t: float = 0.0
	var _tw: Tween

	func setup(index: int, data: Dictionary) -> void:
		_idx = index
		var tone: GameState.ChoiceTone = data.get("tone", GameState.ChoiceTone.BRUTAL)
		var info: Dictionary = GameState.TONE_DATA.get(tone, GameState.TONE_DATA[GameState.ChoiceTone.BRUTAL])
		_accent = info["color"]
		_tone_label = info["label"]
		_body_text = data.get("text", "")
		if ResourceLoader.exists(info["icon"]):
			_icon = load(info["icon"])

		custom_minimum_size = Vector2(536, 160)
		focus_mode = Control.FOCUS_NONE
		flat = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		mouse_entered.connect(func() -> void:
			AudioFX.play_ui_hover()
			_anim(1.0)
		)
		mouse_exited.connect(func() -> void: _anim(0.0))
		pressed.connect(func() -> void: AudioFX.play_ui_confirm())

	func _anim(target: float) -> void:
		if _tw != null and _tw.is_running():
			_tw.kill()
		_tw = create_tween()
		_tw.tween_method(func(v: float) -> void:
			_hover_t = v
			queue_redraw()
		, _hover_t, target, 0.14)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var sk: float = 16.0
		var poly: PackedVector2Array = PackedVector2Array([
			Vector2(sk, 0),
			Vector2(w, 0),
			Vector2(w - sk, h),
			Vector2(0, h),
		])

		# Outer neon glow
		for i in range(4, 0, -1):
			var g: float = float(i) * 3.0
			var gp: PackedVector2Array = PackedVector2Array([
				Vector2(sk - g, -g),
				Vector2(w + g, -g),
				Vector2(w - sk + g, h + g),
				Vector2(-g, h + g),
			])
			draw_colored_polygon(gp, Color(_accent.r, _accent.g, _accent.b, (0.10 + _hover_t * 0.14) / float(i)))

		# Dark glass body
		var bg: Color = Color(0.06, 0.065, 0.085, 0.88).lerp(Color(_accent.r * 0.28 + 0.06, _accent.g * 0.16 + 0.05, _accent.b * 0.14 + 0.05, 0.96), _hover_t)
		draw_colored_polygon(poly, bg)

		# Border
		var loop: PackedVector2Array = poly.duplicate()
		loop.append(poly[0])
		draw_polyline(loop, _accent.lightened(_hover_t * 0.25), 2.8 + _hover_t * 1.0, true)

		var font_ui: Font = NoirFonts.UI
		var font_body: Font = NoirFonts.BODY_BOLD
		var font_mono: Font = NoirFonts.MONO
		# Top-left Keycap Badge [1] / [2]
		var kb: Rect2 = Rect2(6, -12, 62, 46)
		draw_rect(kb, Color(0.07, 0.075, 0.10, 0.96), true)
		draw_rect(kb, _accent, false, 2.2)
		draw_string(font_mono, Vector2(6, 22), "[%d]" % (_idx + 1), HORIZONTAL_ALIGNMENT_CENTER, 62, 24, _accent.lightened(0.2))

		# Large Icon (Fist / Boot)
		if _icon != null:
			draw_texture_rect(_icon, Rect2(54, 34, 96, 96), false, Color.WHITE)

		# Skewed Tone Pill Badge (BRUTAL / DIRTY)
		var pill: PackedVector2Array = PackedVector2Array([
			Vector2(178, 22), Vector2(304, 22), Vector2(292, 54), Vector2(166, 54)
		])
		draw_colored_polygon(pill, _accent)
		draw_string(font_ui, Vector2(170, 46), _tone_label, HORIZONTAL_ALIGNMENT_CENTER, 128, 20, Color("#140E08"))

		# Choice Text (wrapped cleanly across 2 lines)
		draw_multiline_string(font_body, Vector2(170, 88), _body_text, HORIZONTAL_ALIGNMENT_LEFT, 336, 24, 2, Color.WHITE)


## Internal: Left-aligned warm frosted normal choice card (UI_NORMAL_CHOICE_DIALOGUE.png)
class _NormalChoiceCard extends Button:
	var _idx: int = 0
	var _tone_label: String = "SARCASTIC"
	var _body_text: String = ""
	var _accent: Color = Color("#E8B954")
	var _icon: Texture2D
	var _hover_t: float = 0.0
	var _tw: Tween

	func setup(index: int, data: Dictionary) -> void:
		_idx = index
		var tone: GameState.ChoiceTone = data.get("tone", GameState.ChoiceTone.COLD)
		var info: Dictionary = GameState.TONE_DATA.get(tone, GameState.TONE_DATA[GameState.ChoiceTone.COLD])
		_accent = info["color"]
		_tone_label = info["label"]
		_body_text = data.get("text", "")
		if ResourceLoader.exists(info["icon"]):
			_icon = load(info["icon"])

		custom_minimum_size = Vector2(820, 114)
		focus_mode = Control.FOCUS_NONE
		flat = true
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		mouse_entered.connect(func() -> void:
			AudioFX.play_ui_hover()
			_anim(1.0)
		)
		mouse_exited.connect(func() -> void: _anim(0.0))
		pressed.connect(func() -> void: AudioFX.play_ui_confirm())

	func _anim(target: float) -> void:
		if _tw != null and _tw.is_running():
			_tw.kill()
		_tw = create_tween()
		_tw.tween_method(func(v: float) -> void:
			_hover_t = v
			queue_redraw()
		, _hover_t, target, 0.14)

	func _draw() -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, size)
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(0.11, 0.105, 0.095, 0.78).lerp(Color(0.24, 0.19, 0.11, 0.88), _hover_t)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.58, 0.56, 0.50, 0.55).lerp(_accent.lightened(0.15), _hover_t)
		sb.corner_radius_top_left = 10
		sb.corner_radius_top_right = 10
		sb.corner_radius_bottom_right = 10
		sb.corner_radius_bottom_left = 10
		if _hover_t > 0.05:
			sb.shadow_color = Color(_accent.r, _accent.g, _accent.b, _hover_t * 0.45)
			sb.shadow_size = 16
		sb.draw(get_canvas_item(), r)

		var font_ui: Font = NoirFonts.UI
		var font_body: Font = NoirFonts.BODY_BOLD
		var font_mono: Font = NoirFonts.MONO
		# Keycap [1]
		draw_string(font_mono, Vector2(24, 65), "[%d]" % (_idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, _accent.lightened(0.15))

		# Icon
		if _icon != null:
			draw_texture_rect(_icon, Rect2(84, 14, 28, 28), false, Color.WHITE)

		# Pill Badge (SARCASTIC / COLD / DEFLECT)
		var badge_w: float = font_ui.get_string_size(_tone_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 26.0
		var badge_sb: StyleBoxFlat = StyleBoxFlat.new()
		badge_sb.bg_color = _accent
		badge_sb.corner_radius_top_left = 11
		badge_sb.corner_radius_top_right = 11
		badge_sb.corner_radius_bottom_right = 11
		badge_sb.corner_radius_bottom_left = 11
		badge_sb.draw(get_canvas_item(), Rect2(122, 16, badge_w, 24))
		draw_string(font_ui, Vector2(122, 34), _tone_label, HORIZONTAL_ALIGNMENT_CENTER, badge_w, 15, Color("#14120D"))

		# Choice Text (extra breathing room so 2-line wraps NEVER clip!)
		draw_multiline_string(font_body, Vector2(84, 70), _body_text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 110.0, 23, 2, Color.WHITE)
