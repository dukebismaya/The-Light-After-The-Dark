extends Control

## Stylized Neo-Noir Combat HUD — Exact match to UI_COMBAT_HUD.png!
## - Top-Left: Hexagonal crimson-rimmed Red Portrait, RED HP 84/100, jagged segmented crimson HP bar,
##   STAMINA 5 glowing diamond pips, amber UNARMED COUNTER fist badge.
## - Top-Right: Skewed dark glass CROWBAR FLANKER // 2v1 WET ALLEY card, orange-crimson segmented bar,
##   x1.5 THREAT, angled Crowbar + Warning Triangle badge.
## - Center Tactical QTE Reticle: Multi-ring crimson reticle with tick marks, sweeping arc arrow,
##   raised metallic [SPACE] or [A/←] keycap, and PARRY / [!] CRITICAL TIMING callout!
## - Bottom-Left: Skewed crimson-framed comic action stamp (SLIP & PARRY // COUNTER OPEN).
## - Bottom-Right: Translucent control legend bar ([LMB] ATTACK  [RMB] DODGE  [SPACE] PARRY...).

signal beat_resolved(outcome: StringName, pos: Vector2, damage_dealt: int, damage_taken: int)

signal clash_tapped(power: float)

enum PromptMode {
	NONE,
	PRECISION_STRIKE,
	DIRECTIONAL_PARRY,
	LETHAL_QTE,
	GRAPPLE_CLASH,
}

const PORTRAIT_RED: Texture2D = preload("res://assets/art/ui_icons/red_portrait.png")
const ICON_CROWBAR: Texture2D = preload("res://assets/art/ui_icons/ui_crowbar.svg")
const ICON_FIST: Texture2D = preload("res://assets/art/ui_icons/brutal.svg")

var player_hp: int = 100
var player_max_hp: int = 100
var stamina_pips: int = 5
var enemy_hp: int = 100
var enemy_max_hp: int = 100
var enemy_name: String = "CROWBAR FLANKER"
var enemy_sub: String = "2v1 WET ALLEY"
var enemy_threat: String = "x1.5 THREAT"
var combo_count: int = 0

var _hud_visible: bool = false
var _mode: PromptMode = PromptMode.NONE
var _focus_pos: Vector2 = Vector2(1420.0, 520.0)
var _elapsed: float = 0.0
var _duration: float = 1.35
var _sweet_spot: float = 0.70
var _perfect_window: float = 0.11
var _good_window: float = 0.22
var _parry_dir: int = -1
var _clash_power: float = 0.34
var _clash_drain: float = 0.22
var _clash_tap_gain: float = 0.14
var _prompt_title: String = "PARRY"
var _prompt_sub: String = "[!] CRITICAL TIMING"
var _keycap_label: String = "[SPACE]"
var _tap_flash: float = 0.0
var _last_tick_step: int = -1

# Bottom-left comic action stamp (matches SLIP & PARRY // COUNTER OPEN in UI_COMBAT_HUD.png)
var _stamp_title: String = ""
var _stamp_sub: String = ""
var _stamp_combo: String = ""
var _stamp_alpha: float = 0.0
var _stamp_tween: Tween

var _canvas: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)
	visible = false
	set_process(false)


func start_encounter(e_title: String, e_subtitle: String, e_max_hp: int = 100, reset_player: bool = true) -> void:
	if reset_player:
		player_hp = 88
		stamina_pips = 5
		combo_count = 0
	enemy_name = e_title.to_upper()
	enemy_sub = e_subtitle.to_upper()
	enemy_max_hp = e_max_hp
	enemy_hp = e_max_hp
	_hud_visible = true
	visible = true
	modulate.a = 0.0
	_canvas.queue_redraw()
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.28)


func set_enemy_info(e_title: String, e_subtitle: String, new_hp: int = -1, new_max_hp: int = -1) -> void:
	enemy_name = e_title.to_upper()
	enemy_sub = e_subtitle.to_upper()
	if new_max_hp > 0:
		enemy_max_hp = new_max_hp
	if new_hp >= 0:
		enemy_hp = clampi(new_hp, 0, enemy_max_hp)
	_canvas.queue_redraw()


func show_action_badge(title: String, subtitle: String, combo_tag: String = "") -> void:
	_stamp_title = title.to_upper()
	_stamp_sub = subtitle.to_upper()
	_stamp_combo = combo_tag.to_upper()
	if _stamp_tween != null and _stamp_tween.is_running():
		_stamp_tween.kill()
	_stamp_alpha = 1.0
	_canvas.queue_redraw()
	_stamp_tween = create_tween()
	_stamp_tween.tween_interval(1.35)
	_stamp_tween.tween_method(func(a: float) -> void:
		_stamp_alpha = a
		_canvas.queue_redraw()
	, 1.0, 0.0, 0.35)


func end_encounter() -> void:
	_mode = PromptMode.NONE
	_hud_visible = false
	_stamp_alpha = 0.0
	set_process(false)
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.finished.connect(func() -> void:
		visible = false
		_canvas.queue_redraw()
	)


func reset_immediately() -> void:
	if _stamp_tween != null and _stamp_tween.is_running():
		_stamp_tween.kill()
	_mode = PromptMode.NONE
	_hud_visible = false
	_stamp_alpha = 0.0
	_stamp_title = ""
	_stamp_sub = ""
	_stamp_combo = ""
	modulate.a = 0.0
	visible = false
	set_process(false)
	if _canvas != null:
		_canvas.queue_redraw()


func apply_external_damage(to_enemy: int, to_player: int, is_combo_hit: bool = true) -> void:
	if to_enemy > 0:
		enemy_hp = maxi(0, enemy_hp - to_enemy)
		if is_combo_hit:
			combo_count += 1
			stamina_pips = mini(5, stamina_pips + 1)
	if to_player > 0:
		player_hp = maxi(5, player_hp - to_player)
		combo_count = 0
		stamina_pips = maxi(1, stamina_pips - 1)
	_canvas.queue_redraw()


## 1. Lethal QTE (Beat 1.1 Crowbar Ambush — [A] / [←] / [SPACE] in 1.30s real-time!)
func start_lethal_qte(pos: Vector2, label: String = "DODGE BEHIND YOU!", duration: float = 1.30) -> void:
	visible = true
	modulate.a = 1.0
	_mode = PromptMode.LETHAL_QTE
	_focus_pos = pos
	_prompt_title = label.to_upper()
	_prompt_sub = "[!] LETHAL AMBUSH"
	_keycap_label = "[SPACE]"
	_elapsed = 0.0
	_duration = duration
	_last_tick_step = -1
	set_process(true)
	_canvas.queue_redraw()


## 2. Precision Timing Strike Ring (Beat 1.2 Counter Assault)
func start_precision_strike(pos: Vector2, label: String = "PARRY", duration: float = 1.30) -> void:
	visible = true
	modulate.a = 1.0
	_mode = PromptMode.PRECISION_STRIKE
	_focus_pos = pos
	_prompt_title = label.to_upper()
	_prompt_sub = "[!] CRITICAL TIMING"
	_keycap_label = "[SPACE]"
	_elapsed = 0.0
	_duration = duration
	_sweet_spot = 0.70
	_last_tick_step = -1
	set_process(true)
	_canvas.queue_redraw()


## 3. Directional Parry (-1 = LEFT [A], +1 = RIGHT [D])
func start_directional_parry(direction: int, label: String = "SLIP & PARRY", duration: float = 1.35) -> void:
	visible = true
	modulate.a = 1.0
	_mode = PromptMode.DIRECTIONAL_PARRY
	_parry_dir = -1 if direction < 0 else 1
	_focus_pos = Vector2(560.0 if _parry_dir < 0 else 1360.0, 520.0)
	_prompt_title = label.to_upper()
	_prompt_sub = "[!] DIRECTIONAL DODGE"
	_keycap_label = "[A / ←]" if _parry_dir < 0 else "[D / →]"
	_elapsed = 0.0
	_duration = duration
	_last_tick_step = -1
	set_process(true)
	_canvas.queue_redraw()


## 4. Brutal Grapple Clash (Rapid [SPACE] / Click Mash)
func start_grapple_clash(pos: Vector2, label: String = "WRENCH THE CROWBAR", duration: float = 3.2, drain_rate: float = 0.21) -> void:
	visible = true
	modulate.a = 1.0
	_mode = PromptMode.GRAPPLE_CLASH
	_focus_pos = pos
	_prompt_title = label.to_upper()
	_prompt_sub = "TAP [SPACE] / [CLICK] RAPIDLY!"
	_elapsed = 0.0
	_duration = duration
	_clash_power = 0.34
	_clash_drain = drain_rate
	_tap_flash = 0.0
	_last_tick_step = -1
	set_process(true)
	_canvas.queue_redraw()


func _process(delta: float) -> void:
	if _mode == PromptMode.NONE:
		set_process(false)
		return

	# Use unscaled real delta during time-slow (Beat 1.1 Engine.time_scale = 0.35!)
	var real_dt: float = delta / maxf(0.05, Engine.time_scale) if _mode == PromptMode.LETHAL_QTE else delta
	_elapsed += real_dt
	_tap_flash = maxf(0.0, _tap_flash - real_dt * 5.0)
	var ratio: float = _elapsed / _duration

	var tick_step: int = int(floorf(_elapsed * 3.5))
	if ratio > 0.45 and tick_step != _last_tick_step:
		_last_tick_step = tick_step
		AudioFX.play_qte_tick(ratio > 0.72)

	if _mode == PromptMode.GRAPPLE_CLASH:
		_clash_power = clampf(_clash_power - _clash_drain * real_dt, 0.05, 1.0)
		if _elapsed >= _duration:
			_finish_beat(&"fail", 0, 22)
			return
	else:
		if _elapsed >= _duration:
			_finish_beat(&"fail", 0, 24)
			return

	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _mode == PromptMode.NONE:
		return

	match _mode:
		PromptMode.LETHAL_QTE:
			if event.is_action_pressed("qte_confirm") or event.is_action_pressed("choice_1") or event.is_action_pressed("advance_dialogue"):
				get_viewport().set_input_as_handled()
				_finish_beat(&"perfect", 20, 0)

		PromptMode.PRECISION_STRIKE:
			if event.is_action_pressed("qte_confirm") or event.is_action_pressed("advance_dialogue"):
				get_viewport().set_input_as_handled()
				var ratio: float = _elapsed / _duration
				var diff: float = absf(ratio - _sweet_spot)
				if diff <= _perfect_window:
					_finish_beat(&"perfect", 38, 0)
				elif diff <= _good_window:
					_finish_beat(&"good", 24, 0)
				else:
					_finish_beat(&"fail", 0, 18)

		PromptMode.DIRECTIONAL_PARRY:
			var left: bool = event.is_action_pressed("choice_1")
			var right: bool = event.is_action_pressed("choice_2")
			if left or right:
				get_viewport().set_input_as_handled()
				var picked: int = -1 if left else 1
				if picked == _parry_dir:
					_finish_beat(&"perfect" if (_elapsed / _duration) <= 0.65 else &"good", 26, 0)
				else:
					_finish_beat(&"fail", 0, 24)

		PromptMode.GRAPPLE_CLASH:
			if event.is_action_pressed("qte_confirm") or event.is_action_pressed("advance_dialogue"):
				get_viewport().set_input_as_handled()
				_clash_power = minf(1.0, _clash_power + _clash_tap_gain)
				_tap_flash = 1.0
				AudioFX.play_hit_light()
				clash_tapped.emit(_clash_power)
				_canvas.queue_redraw()
				if _clash_power >= 1.0:
					_finish_beat(&"perfect" if (_elapsed / _duration) <= 0.72 else &"good", 44, 0)


func _finish_beat(outcome: StringName, dmg_enemy: int, dmg_player: int) -> void:
	var pos: Vector2 = _focus_pos
	_mode = PromptMode.NONE
	set_process(false)
	apply_external_damage(dmg_enemy, dmg_player, outcome != &"fail")
	_canvas.queue_redraw()
	beat_resolved.emit(outcome, pos, dmg_enemy, dmg_player)


# ====================================================================
# PIXEL-FAITHFUL UI_COMBAT_HUD.png VECTOR RENDERING
# ====================================================================
func _draw_all() -> void:
	var font: Font = NoirFonts.UI

	if _hud_visible:
		_draw_player_hud(font)
		_draw_enemy_hud(font)
		_draw_bottom_controls_strip(font)

	if _stamp_alpha > 0.01:
		_draw_action_stamp(font)

	if _mode != PromptMode.NONE:
		_draw_active_prompt(font)


func _draw_player_hud(font: Font) -> void:
	# 1. Exact Edge-to-Edge Hexagonal Crimson-Rimmed Red Portrait (top-left)
	var hc: Vector2 = Vector2(150, 148)
	var hr: float = 92.0
	var hex: PackedVector2Array = PackedVector2Array()
	for i in range(6):
		var a: float = deg_to_rad(60.0 * float(i))
		hex.append(hc + Vector2(cos(a) * hr, sin(a) * hr))
	_canvas.draw_colored_polygon(hex, Color(0.08, 0.04, 0.06, 0.96))
	# Portrait PNG is pre-masked to the exact matching flat-top hexagon!
	var hex_box: float = hr * 2.04
	_canvas.draw_texture_rect(PORTRAIT_RED, Rect2(hc - Vector2(hex_box * 0.5, hex_box * 0.5), Vector2(hex_box, hex_box)), false, Color.WHITE)
	var hloop: PackedVector2Array = hex.duplicate()
	hloop.append(hex[0])
	_canvas.draw_polyline(hloop, Color("#E53E3E"), 4.6, true)
	# Outer dark hex accent
	var hex_out: PackedVector2Array = PackedVector2Array()
	for i in range(6):
		var a: float = deg_to_rad(60.0 * float(i))
		hex_out.append(hc + Vector2(cos(a) * (hr + 7.0), sin(a) * (hr + 7.0)))
	hex_out.append(hex_out[0])
	_canvas.draw_polyline(hex_out, Color(0.88, 0.24, 0.24, 0.45), 1.8, true)

	# 2. Protagonist Name (stays "???" until named in Scene 3!) + HP readout
	var bx: float = 258.0
	var disp_name: String = GameState.get_display_protagonist_name().to_upper()
	_canvas.draw_string(font, Vector2(bx, 114), disp_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)
	var name_w: float = maxf(96.0, font.get_string_size(disp_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 22.0)
	_canvas.draw_string(font, Vector2(bx + name_w, 112), "HP %d / %d" % [player_hp, player_max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#DCE2EC"))

	# 3. Skewed Segmented Crimson HP Bar (8 jagged blocks matching UI_COMBAT_HUD.png)
	var bar_y: float = 128.0
	var bar_w: float = 490.0
	var bar_h: float = 36.0
	var sk: float = 16.0
	var bg_poly: PackedVector2Array = PackedVector2Array([
		Vector2(bx + sk, bar_y),
		Vector2(bx + bar_w + sk, bar_y),
		Vector2(bx + bar_w, bar_y + bar_h),
		Vector2(bx, bar_y + bar_h),
	])
	_canvas.draw_colored_polygon(bg_poly, Color(0.05, 0.055, 0.07, 0.88))
	var bg_loop: PackedVector2Array = bg_poly.duplicate()
	bg_loop.append(bg_poly[0])
	_canvas.draw_polyline(bg_loop, Color(0.32, 0.36, 0.44, 0.72), 2.4, true)

	var segs: int = 8
	var gap: float = 6.0
	var sw: float = (bar_w - 16.0 - gap * float(segs - 1)) / float(segs)
	var hp_ratio: float = clampf(float(player_hp) / float(player_max_hp), 0.0, 1.0)
	var fill_w: float = (bar_w - 16.0) * hp_ratio
	for i in range(segs):
		var sx0: float = float(i) * (sw + gap)
		var sx1: float = minf(sx0 + sw, fill_w)
		if sx1 <= sx0 + 2.0:
			continue
		var spoly: PackedVector2Array = PackedVector2Array([
			Vector2(bx + 8 + sx0 + sk * 0.8, bar_y + 5),
			Vector2(bx + 8 + sx1 + sk * 0.8, bar_y + 5),
			Vector2(bx + 8 + sx1, bar_y + bar_h - 5),
			Vector2(bx + 8 + sx0, bar_y + bar_h - 5),
		])
		_canvas.draw_colored_polygon(spoly, Color("#E53E3E"))

	# 4. STAMINA + 5 Glowing Diamond Pips
	_canvas.draw_string(font, Vector2(bx - 10, 204), "STAMINA", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#C8D0DF"))
	for i in range(5):
		var dc: Vector2 = Vector2(bx + 96 + float(i) * 26.0, 198)
		var r: float = 8.5
		var dpoly: PackedVector2Array = PackedVector2Array([
			dc + Vector2(0, -r), dc + Vector2(r, 0), dc + Vector2(0, r), dc + Vector2(-r, 0)
		])
		var active: bool = i < stamina_pips
		_canvas.draw_colored_polygon(dpoly, Color("#FFFFFF") if active else Color(0.35, 0.40, 0.48, 0.45))

	# 5. Amber UNARMED COUNTER Fist Badge
	_canvas.draw_texture_rect(ICON_FIST, Rect2(bx + 266, 182, 46, 46), false, Color("#F0A83A"))
	_canvas.draw_string(font, Vector2(bx + 320, 206), "UNARMED", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#F0E6D8"))
	_canvas.draw_string(font, Vector2(bx + 320, 226), "COUNTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#F0A83A"))


func _draw_enemy_hud(font: Font) -> void:
	# Top-right Skewed Chamfered Enemy Card (CROWBAR FLANKER // 2v1 WET ALLEY)
	var x0: float = 1244.0
	var y0: float = 68.0
	var w: float = 592.0
	var h: float = 122.0
	var poly: PackedVector2Array = PackedVector2Array([
		Vector2(x0 + 22, y0),
		Vector2(x0 + w, y0),
		Vector2(x0 + w, y0 + h - 18),
		Vector2(x0 + w - 22, y0 + h),
		Vector2(x0, y0 + h),
		Vector2(x0 + 16, y0 + 28),
	])
	_canvas.draw_colored_polygon(poly, Color(0.05, 0.055, 0.075, 0.86))
	var eloop: PackedVector2Array = poly.duplicate()
	eloop.append(poly[0])
	_canvas.draw_polyline(eloop, Color(0.62, 0.68, 0.78, 0.48), 2.0, true)

	# Title & Subtitle
	_canvas.draw_string(font, Vector2(x0 + 30, y0 + 38), enemy_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#E54848"))
	var name_w: float = font.get_string_size(enemy_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	_canvas.draw_string(font, Vector2(x0 + 40 + name_w, y0 + 38), "//  %s" % enemy_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#EAECEF"))

	# Segmented Orange-Crimson Enemy HP Bar (right-to-left drain feel)
	var bar_x: float = x0 + 28.0
	var bar_y: float = y0 + 54.0
	var bar_w: float = 434.0
	var bar_h: float = 24.0
	_canvas.draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.08, 0.09, 0.12, 0.92), true)
	var eratio: float = clampf(float(enemy_hp) / maxf(1.0, float(enemy_max_hp)), 0.0, 1.0)
	var fill_w: float = bar_w * eratio
	if fill_w > 2.0:
		_canvas.draw_rect(Rect2(bar_x + (bar_w - fill_w), bar_y + 2, fill_w, bar_h - 4), Color("#E54E2A"), true)
	_canvas.draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.75, 0.35, 0.25, 0.65), false, 1.8)

	# x1.5 THREAT
	_canvas.draw_string(font, Vector2(x0 + 340, y0 + 104), enemy_threat, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#E89635"))

	# Right Angled Crowbar + Warning Icon Box
	_canvas.draw_line(Vector2(x0 + 480, y0 + 8), Vector2(x0 + 480, y0 + h - 8), Color(0.55, 0.60, 0.70, 0.35), 1.6, true)
	_canvas.draw_texture_rect(ICON_CROWBAR, Rect2(x0 + 494, y0 + 22, 82, 82), false, Color.WHITE)


func _draw_action_stamp(font: Font) -> void:
	# Bottom-left Skewed Comic Crimson Stamp (SLIP & PARRY // COUNTER OPEN)
	var a: float = _stamp_alpha
	var ox: float = 64.0
	var oy: float = 838.0
	var poly: PackedVector2Array = PackedVector2Array([
		Vector2(ox + 16, oy),
		Vector2(ox + 420, oy - 36),
		Vector2(ox + 404, oy + 62),
		Vector2(ox, oy + 98),
	])
	_canvas.draw_colored_polygon(poly, Color(0.05, 0.055, 0.075, 0.90 * a))
	var loop: PackedVector2Array = poly.duplicate()
	loop.append(poly[0])
	_canvas.draw_polyline(loop, Color(0.90, 0.24, 0.24, a), 3.6, true)

	_canvas.draw_string(NoirFonts.DISPLAY, Vector2(ox + 34, oy + 54), _stamp_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color(1, 1, 1, a))

	# Red sub-ribbon underneath
	var rpoly: PackedVector2Array = PackedVector2Array([
		Vector2(ox + 148, oy + 78),
		Vector2(ox + 436, oy + 52),
		Vector2(ox + 428, oy + 90),
		Vector2(ox + 140, oy + 116),
	])
	_canvas.draw_colored_polygon(rpoly, Color(0.84, 0.20, 0.20, 0.94 * a))
	_canvas.draw_string(font, Vector2(ox + 162, oy + 94), "// " + _stamp_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1, 1, 1, a))

	if not _stamp_combo.is_empty():
		_canvas.draw_string(font, Vector2(ox + 216, oy + 132), _stamp_combo, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.95, 0.85, 0.72, a))


func _draw_bottom_controls_strip(font: Font) -> void:
	var rx: float = 1084.0
	var ry: float = 994.0
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.085, 0.78)
	sb.border_width_top = 1
	sb.border_width_left = 1
	sb.border_color = Color(0.55, 0.62, 0.72, 0.35)
	sb.corner_radius_top_left = 8
	sb.draw(_canvas.get_canvas_item(), Rect2(rx, ry, 836, 56))

	_canvas.draw_string(NoirFonts.MONO, Vector2(rx + 26, ry + 36), "[LMB] ATTACK    [A/D] DODGE    [SPACE] PARRY / STRIKE    [ESC] PAUSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#EAECEF"))


func _draw_active_prompt(font: Font) -> void:
	var ratio: float = clampf(_elapsed / maxf(0.01, _duration), 0.0, 1.0)
	var c: Vector2 = _focus_pos

	if _mode == PromptMode.GRAPPLE_CLASH:
		var bw: float = 560.0
		var bh: float = 34.0
		var jx: float = randf_range(-5.0, 5.0) * (0.3 + _tap_flash)
		var jy: float = randf_range(-4.0, 4.0) * (0.3 + _tap_flash)
		var org: Vector2 = c - Vector2(bw * 0.5, bh * 0.5) + Vector2(jx, jy)
		_canvas.draw_rect(Rect2(org - Vector2(22, 58), Vector2(bw + 44, bh + 118)), Color(0.04, 0.045, 0.07, 0.88), true)
		_canvas.draw_rect(Rect2(org - Vector2(22, 58), Vector2(bw + 44, bh + 118)), Color("#E53E3E"), false, 2.8)
		_canvas.draw_rect(Rect2(org, Vector2(bw, bh)), Color(0.10, 0.12, 0.18, 1.0), true)
		_canvas.draw_rect(Rect2(org, Vector2(bw * _clash_power, bh)), Color.WHITE if _tap_flash > 0.35 else Color("#E53E3E"), true)
		_canvas.draw_rect(Rect2(org + Vector2(0, bh + 8), Vector2(bw * (1.0 - ratio), 8)), Color("#F0A83A"), true)
		_canvas.draw_string(font, org + Vector2(0, -18), "%s  (%d%%)" % [_prompt_title, int(_clash_power * 100.0)], HORIZONTAL_ALIGNMENT_CENTER, bw, 24, Color.WHITE)
		_canvas.draw_string(font, org + Vector2(0, bh + 44), _prompt_sub, HORIZONTAL_ALIGNMENT_CENTER, bw, 20, Color("#FF6666"))
		return

	# Tactical Multi-Ring Crimson Reticle (EXACT MATCH to UI_COMBAT_HUD.png!)
	var outer_r: float = 132.0
	var inner_r: float = 96.0
	var shrink_r: float = lerpf(192.0, 62.0, ratio) if _mode == PromptMode.PRECISION_STRIKE else outer_r

	# Soft crimson outer aura
	_canvas.draw_circle(c, outer_r + 18.0, Color(0.88, 0.18, 0.18, 0.14))
	_canvas.draw_circle(c, inner_r, Color(0.04, 0.04, 0.06, 0.56))

	# Outer tick ring + 4 cardinal crosshair notches
	_canvas.draw_arc(c, outer_r, 0.0, TAU, 64, Color(0.92, 0.25, 0.25, 0.88), 4.0, true)
	for i in range(36):
		var ang: float = float(i) * (TAU / 36.0)
		var d: Vector2 = Vector2(cos(ang), sin(ang))
		var tlen: float = 18.0 if (i % 9 == 0) else 7.0
		_canvas.draw_line(c + d * (outer_r - tlen), c + d * (outer_r + (10.0 if i % 9 == 0 else 2.0)), Color(1.0, 0.45, 0.45, 0.85), 2.5 if i % 9 == 0 else 1.4, true)

	# Sweeping countdown arc inside ring
	var remain: float = 1.0 - ratio
	var sweep_col: Color = Color("#FF4D4D") if remain < 0.35 else Color("#FF6B6B")
	_canvas.draw_arc(c, inner_r, -PI * 0.5, -PI * 0.5 + TAU * remain, 56, sweep_col, 7.5, true)

	# Shrinking timing ring for PRECISION_STRIKE
	if _mode == PromptMode.PRECISION_STRIKE:
		var in_perf: bool = absf(ratio - _sweet_spot) <= _perfect_window
		_canvas.draw_arc(c, shrink_r, 0.0, TAU, 56, Color.WHITE if in_perf else Color("#F0A83A"), 6.0 if in_perf else 4.0, true)

	# Raised Metallic Keycap Button in Center ([SPACE] / [A / ←])
	var kw: float = 132.0
	var kh: float = 52.0
	var kr: Rect2 = Rect2(c.x - kw * 0.5, c.y - kh * 0.5, kw, kh)
	var ksb: StyleBoxFlat = StyleBoxFlat.new()
	ksb.bg_color = Color("#E6E8EC")
	ksb.border_width_left = 2
	ksb.border_width_top = 2
	ksb.border_width_right = 2
	ksb.border_width_bottom = 6
	ksb.border_color = Color("#7A8290")
	ksb.corner_radius_top_left = 8
	ksb.corner_radius_top_right = 8
	ksb.corner_radius_bottom_right = 8
	ksb.corner_radius_bottom_left = 8
	ksb.draw(_canvas.get_canvas_item(), kr)
	_canvas.draw_string(NoirFonts.MONO, Vector2(kr.position.x, c.y + 8), _keycap_label, HORIZONTAL_ALIGNMENT_CENTER, kw, 24, Color("#111318"))

	# Bottom callout ("PARRY" / "[!] CRITICAL TIMING")
	_canvas.draw_string(NoirFonts.DISPLAY, Vector2(c.x - 180, c.y + outer_r + 40), _prompt_title, HORIZONTAL_ALIGNMENT_CENTER, 360, 32, Color.WHITE)
	_canvas.draw_string(NoirFonts.MONO, Vector2(c.x - 180, c.y + outer_r + 66), _prompt_sub, HORIZONTAL_ALIGNMENT_CENTER, 360, 17, Color("#FF7070"))
