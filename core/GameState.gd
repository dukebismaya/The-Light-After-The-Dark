extends Node

signal fx_toggled(enabled: bool)
signal ui_settings_changed
signal stat_changed(stat_name: StringName, new_value: int)
signal flag_changed(flag_name: StringName, value: Variant)
signal player_name_changed(new_name: String)

# --- Threshold Constants (Single Source of Truth) ---
const MIN_TEXT_SPEED: float = 15.0      # chars/sec (slow dramatic)
const MAX_TEXT_SPEED: float = 120.0     # chars/sec (fast)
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
	DEFLECT
}

const TONE_DATA: Dictionary = {
	ChoiceTone.BRUTAL: {
		"color": Color("#E03535"), # Crimson
		"icon": "res://assets/art/ui_icons/brutal.png",
	},
	ChoiceTone.DIRTY: {
		"color": Color("#E08A2E"), # Sodium Amber
		"icon": "res://assets/art/ui_icons/dirty.png",
	},
	ChoiceTone.SARCASTIC: {
		"color": Color("#9D65E8"), # Bruised Violet
		"icon": "res://assets/art/ui_icons/sarcastic.png",
	},
	ChoiceTone.COLD: {
		"color": Color("#4FA8D8"), # Ice Steel
		"icon": "res://assets/art/ui_icons/cold.png",
	},
	ChoiceTone.CALM: {
		"color": Color("#5CB88A"), # Muted Sage
		"icon": "res://assets/art/ui_icons/calm.png",
	},
	ChoiceTone.ROMANCE: {
		"color": Color("#E8688A"), # Warm Rose
		"icon": "res://assets/art/ui_icons/romance.png",
	},
	ChoiceTone.DEFLECT: {
		"color": Color("#8A94A6"), # Smoke Gray
		"icon": "res://assets/art/ui_icons/deflect.png",
	}
}

# --- Identity ---
var player_name: String = "Red"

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

# --- Dialogue & UI Settings (Clamped to Thresholds) ---
var text_speed: float = 48.0:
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

var speaker_font_size: int = 24:
	set(value):
		speaker_font_size = clampi(value, MIN_SPEAKER_FONT, MAX_SPEAKER_FONT)
		ui_settings_changed.emit()

var box_opacity: float = 0.88:
	set(value):
		box_opacity = clampf(value, MIN_BOX_ALPHA, MAX_BOX_ALPHA)
		ui_settings_changed.emit()

var box_width: float = 1440.0:
	set(value):
		box_width = clampf(value, MIN_BOX_WIDTH, MAX_BOX_WIDTH)
		ui_settings_changed.emit()

var box_height: float = 220.0:
	set(value):
		box_height = clampf(value, MIN_BOX_HEIGHT, MAX_BOX_HEIGHT)
		ui_settings_changed.emit()

# --- Core Narrative Stats ---
var brutality: int = 0
var cold: int = 0
var sarcasm: int = 0
var injury: int = 0
var romance: int = 0
var flags: Dictionary = {}


# --- Clean FX Query Helpers ---
func is_weather_active() -> bool:
	return enable_fx and fx_weather

func is_parallax_active() -> bool:
	return enable_fx and fx_parallax

func is_shake_active() -> bool:
	return enable_fx and fx_camera_shake

func is_postfx_active() -> bool:
	return enable_fx and fx_post_process


func reset_ui_defaults() -> void:
	text_speed = 48.0
	instant_text = false
	body_font_size = 28
	speaker_font_size = 24
	box_opacity = 0.88
	box_width = 1440.0
	box_height = 220.0


func set_player_name(raw_name: String) -> void:
	var cleaned: String = raw_name.strip_edges()
	player_name = "Red" if cleaned.is_empty() else cleaned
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
		&"injury":
			injury = maxi(0, injury + delta)
			stat_changed.emit(stat_name, injury)
		&"romance":
			romance = maxi(0, romance + delta)
			stat_changed.emit(stat_name, romance)


func set_flag(flag_name: StringName, value: Variant = true) -> void:
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)
