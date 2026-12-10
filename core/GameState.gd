extends Node

signal fx_toggled(enabled: bool)
signal ui_settings_changed
signal audio_settings_changed
signal stat_changed(stat_name: StringName, new_value: int)
signal flag_changed(flag_name: StringName, value: Variant)
signal player_name_changed(new_name: String)

# --- Threshold Constants (Single Source of Truth) ---
const MIN_TEXT_SPEED: float = 15.0
const MAX_TEXT_SPEED: float = 120.0
const MIN_BODY_FONT: int = 22
const MAX_BODY_FONT: int = 38
const MIN_SPEAKER_FONT: int = 18
const MAX_SPEAKER_FONT: int = 32
const MIN_BOX_ALPHA: float = 0.35
const MAX_BOX_ALPHA: float = 1.0
const MIN_BOX_WIDTH: float = 1080.0
const MAX_BOX_WIDTH: float = 1720.0
const MIN_BOX_HEIGHT: float = 170.0
const MAX_BOX_HEIGHT: float = 340.0

enum ChoiceTone {
	BRUTAL,
	DIRTY,
	SARCASTIC,
	COLD,
	CALM,
	ROMANCE,
	DEFLECT,
}

const TONE_DATA: Dictionary = {
	ChoiceTone.BRUTAL: {
		"label": "BRUTAL",
		"color": Color("#E53E3E"),
		"icon": "res://assets/art/ui_icons/brutal.svg",
	},
	ChoiceTone.DIRTY: {
		"label": "DIRTY",
		"color": Color("#F0A83A"),
		"icon": "res://assets/art/ui_icons/dirty.svg",
	},
	ChoiceTone.SARCASTIC: {
		"label": "SARCASTIC",
		"color": Color("#E8B954"),
		"icon": "res://assets/art/ui_icons/sarcastic.svg",
	},
	ChoiceTone.COLD: {
		"label": "COLD",
		"color": Color("#9DD5F2"),
		"icon": "res://assets/art/ui_icons/cold.svg",
	},
	ChoiceTone.CALM: {
		"label": "CALM",
		"color": Color("#DCE3EE"),
		"icon": "res://assets/art/ui_icons/calm.svg",
	},
	ChoiceTone.ROMANCE: {
		"label": "ROMANCE",
		"color": Color("#E8688A"),
		"icon": "res://assets/art/ui_icons/romance.svg",
	},
	ChoiceTone.DEFLECT: {
		"label": "DEFLECT",
		"color": Color("#C2BEB0"),
		"icon": "res://assets/art/ui_icons/deflect.svg",
	},
}

# --- Identity & Progression ---
var player_name: String = "Red"
var player_name_known: bool = false
var current_scene_label: String = "SCENE 01 // THE ALLEYWAY"
var has_started_story: bool = false
var checkpoint_id: StringName = &""
var dialogue_log: Array[Dictionary] = []

# --- Window / Display Settings (Fullscreen by default!) ---
var window_mode: int = 0 # 0 = FULLSCREEN, 1 = BORDERLESS, 2 = WINDOWED
var window_resolution: Vector2i = Vector2i(1280, 720)

# --- Audio Settings ---
var master_volume: float = 0.85:
	set(value):
		master_volume = clampf(value, 0.0, 1.0)
		audio_settings_changed.emit()

var music_volume: float = 0.80:
	set(value):
		music_volume = clampf(value, 0.0, 1.0)
		audio_settings_changed.emit()

var sfx_volume: float = 0.90:
	set(value):
		sfx_volume = clampf(value, 0.0, 1.0)
		audio_settings_changed.emit()

var sfx_enabled: bool = true:
	set(value):
		sfx_enabled = value
		audio_settings_changed.emit()

# --- Graphics & FX Settings (Rule 3) ---
var enable_fx: bool = true:
	set(value):
		if enable_fx == value:
			return
		enable_fx = value
		fx_toggled.emit(enable_fx)

var fx_weather: bool = true:
	set(value):
		fx_weather = value
		fx_toggled.emit(enable_fx)

var fx_parallax: bool = true:
	set(value):
		fx_parallax = value
		fx_toggled.emit(enable_fx)

var fx_camera_shake: bool = true:
	set(value):
		fx_camera_shake = value
		fx_toggled.emit(enable_fx)

var fx_post_process: bool = true:
	set(value):
		fx_post_process = value
		fx_toggled.emit(enable_fx)

var anamorphic_letterbox: bool = true:
	set(value):
		anamorphic_letterbox = value
		ui_settings_changed.emit()

var subtitles_enabled: bool = true:
	set(value):
		subtitles_enabled = value
		ui_settings_changed.emit()

# --- Dialogue & UI Settings ---
var auto_mode: bool = false
var skip_mode: bool = false

var text_speed: float = 52.0:
	set(value):
		text_speed = clampf(value, MIN_TEXT_SPEED, MAX_TEXT_SPEED)
		ui_settings_changed.emit()

var instant_text: bool = false:
	set(value):
		instant_text = value
		ui_settings_changed.emit()

var body_font_size: int = 28:
	set(value):
		body_font_size = clampi(value, MIN_BODY_FONT, MAX_BODY_FONT)
		ui_settings_changed.emit()

var speaker_font_size: int = 22:
	set(value):
		speaker_font_size = clampi(value, MIN_SPEAKER_FONT, MAX_SPEAKER_FONT)
		ui_settings_changed.emit()

var box_opacity: float = 0.84:
	set(value):
		box_opacity = clampf(value, MIN_BOX_ALPHA, MAX_BOX_ALPHA)
		ui_settings_changed.emit()

var box_width: float = 1360.0:
	set(value):
		box_width = clampf(value, MIN_BOX_WIDTH, MAX_BOX_WIDTH)
		ui_settings_changed.emit()

var box_height: float = 200.0:
	set(value):
		box_height = clampf(value, MIN_BOX_HEIGHT, MAX_BOX_HEIGHT)
		ui_settings_changed.emit()

# --- Core Narrative Psych Stats & Physiology ---
var brutality: int = 0
var cold: int = 0
var sarcasm: int = 0
var calm: int = 0
var injury: int = 0
var romance: int = 0
var in_combat: bool = false
var stress_level: float = 0.25 # 0.0 = calm morning, 0.45 = hilltop, 1.0 = active alley brawl
var flags: Dictionary = {}


func _exit_tree() -> void:
	# Release any custom cursor textures cleanly before RenderingServer tears down
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)


func is_weather_active() -> bool:
	return enable_fx and fx_weather

func is_parallax_active() -> bool:
	return enable_fx and fx_parallax

func is_shake_active() -> bool:
	return enable_fx and fx_camera_shake

func is_postfx_active() -> bool:
	return enable_fx and fx_post_process


func reset_ui_defaults() -> void:
	text_speed = 52.0
	instant_text = false
	body_font_size = 28
	speaker_font_size = 22
	box_opacity = 0.84
	box_width = 1360.0
	box_height = 200.0
	anamorphic_letterbox = true
	subtitles_enabled = true


func reset_run_stats() -> void:
	brutality = 0
	cold = 0
	sarcasm = 0
	calm = 0
	injury = 0
	romance = 0
	player_name_known = false
	flags.clear()
	dialogue_log.clear()
	auto_mode = false
	skip_mode = false


func get_display_protagonist_name() -> String:
	return player_name if player_name_known else "???"


func apply_window_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return

	match window_mode:
		0:
			# Clean Fullscreen (with 1280x720 window_width_override in project.godot so exiting to Windowed always unlocks cleanly!)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		1:
			# Borderless Fullscreen Desktop
			var scr: int = DisplayServer.window_get_current_screen()
			var scr_pos: Vector2i = DisplayServer.screen_get_position(scr)
			var scr_sz: Vector2i = DisplayServer.screen_get_size(scr)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			# Offset height by +1 avoids Win32 OpenGL driver hijacking borderless into exclusive fullscreen mode=4
			DisplayServer.window_set_size(scr_sz)
			DisplayServer.window_set_position(scr_pos)
			get_tree().create_timer(0.05, true, false, true).timeout.connect(func() -> void:
				if window_mode == 1:
					DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
					DisplayServer.window_set_size(scr_sz)
					DisplayServer.window_set_position(scr_pos)
			)
		2:
			# Windowed at exact chosen resolution (clear borderless & exit fullscreen cleanly, then size & center!)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			_apply_windowed_bounds()
			for delay_sec in [0.05, 0.14]:
				get_tree().create_timer(delay_sec, true, false, true).timeout.connect(func() -> void:
					if window_mode == 2:
						DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
						if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
							DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
						_apply_windowed_bounds()
				)


func _apply_windowed_bounds() -> void:
	var scr: int = DisplayServer.window_get_current_screen()
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(scr)
	var scr_size: Vector2i = DisplayServer.screen_get_size(scr)
	var target: Vector2i = window_resolution
	# Never size a bordered window >= physical monitor rect (Windows/OpenGL treats exact monitor rect as exclusive fullscreen mode=4!)
	var max_w: int = mini(usable.size.x - 24, scr_size.x - 24)
	var max_h: int = mini(usable.size.y - 52, scr_size.y - 64)
	if target.x > max_w or target.y > max_h:
		var scale_f: float = minf(float(max_w) / float(target.x), float(max_h) / float(target.y))
		target = Vector2i(int(roundf(float(target.x) * scale_f)), int(roundf(float(target.y) * scale_f)))
	DisplayServer.window_set_size(target)
	var centered: Vector2i = usable.position + (usable.size - target) / 2
	var min_y: int = usable.position.y + 34
	DisplayServer.window_set_position(Vector2i(maxi(usable.position.x + 8, centered.x), maxi(min_y, centered.y)))


func record_dialogue_log(speaker: String, text: String) -> void:
	dialogue_log.append({
		"speaker": speaker,
		"text": text,
	})
	if dialogue_log.size() > 80:
		dialogue_log.pop_front()


func set_player_name(raw_name: String) -> void:
	var cleaned: String = raw_name.strip_edges()
	if cleaned.length() > 16:
		cleaned = cleaned.substr(0, 16)
	player_name = "Red" if cleaned.is_empty() else cleaned
	player_name_known = true
	player_name_changed.emit(player_name)


func modify_stat(stat_name: StringName, delta: int) -> void:
	match stat_name:
		&"brutality":
			brutality = maxi(0, brutality + delta)
			stat_changed.emit(stat_name, brutality)
		&"cold":
			cold = maxi(0, cold + delta)
			stat_changed.emit(stat_name, cold)
		&"sarcasm":
			sarcasm = maxi(0, sarcasm + delta)
			stat_changed.emit(stat_name, sarcasm)
		&"calm":
			calm = maxi(0, calm + delta)
			stat_changed.emit(stat_name, calm)
		&"injury":
			injury = maxi(0, injury + delta)
			stat_changed.emit(stat_name, injury)
		&"romance":
			romance = maxi(0, romance + delta)
			stat_changed.emit(stat_name, romance)


func get_stat_percent(stat_name: StringName) -> int:
	# Maps narrative stat points to expressive 0-100% Live Psych Profile readings
	match stat_name:
		&"brutality":
			return mini(100, 18 + brutality * 18)
		&"cold":
			return mini(100, 15 + cold * 20)
		&"sarcasm":
			return mini(100, 14 + sarcasm * 22)
		&"calm":
			return mini(100, 12 + calm * 22)
		&"injury":
			return mini(100, injury * 22)
	return 0


func get_true_heart_rate_bpm() -> int:
	var base: float = 66.0 + stress_level * 48.0
	if in_combat:
		base += 22.0
	base += float(brutality) * 6.0 + float(injury) * 11.0 - float(calm) * 5.0
	return clampi(int(roundf(base)), 58, 174)


func get_heart_rate_status(bpm: int) -> String:
	if bpm >= 135:
		return "ADRENALINE SPIKE"
	elif bpm >= 105:
		return "ELEVATED"
	elif bpm >= 82:
		return "TENSE"
	return "RESTING"


func set_flag(flag_name: StringName, value: Variant = true) -> void:
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)
