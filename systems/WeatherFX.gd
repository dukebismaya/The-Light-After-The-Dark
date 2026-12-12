extends ColorRect

enum RainDirection {
	LEFT = -1,
	STRAIGHT = 0,
	RIGHT = 1,
}

@export var rain_direction: RainDirection = RainDirection.LEFT:
	set(value):
		rain_direction = value
		_apply_rain_slant()

@export_range(0.0, 0.45, 0.01) var slant_angle: float = 0.22:
	set(value):
		slant_angle = value
		_apply_rain_slant()

var _lightning_tween: Tween
var _rain_tween: Tween


func _ready() -> void:
	GameState.fx_toggled.connect(_on_fx_toggled)
	_on_fx_toggled(GameState.enable_fx)
	_apply_rain_slant()


func _on_fx_toggled(enabled: bool) -> void:
	visible = GameState.is_weather_active()


func set_rain_direction(direction: RainDirection, angle: float = -1.0) -> void:
	rain_direction = direction
	if angle >= 0.0:
		slant_angle = angle


func _apply_rain_slant() -> void:
	var mat: ShaderMaterial = material as ShaderMaterial
	if mat == null:
		return
	# LEFT (-1) * angle = negative slant (/), STRAIGHT (0) = 0.0 (|), RIGHT (1) * angle = positive (\)
	mat.set_shader_parameter("u_slant", float(rain_direction) * slant_angle)


func trigger_lightning() -> void:
	if not visible:
		return
	var mat: ShaderMaterial = material as ShaderMaterial
	if mat == null:
		return

	if _lightning_tween != null and _lightning_tween.is_running():
		_lightning_tween.kill()

	mat.set_shader_parameter("u_lightning", 1.0)
	_lightning_tween = create_tween()
	_lightning_tween.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_lightning_tween.tween_property(mat, "shader_parameter/u_lightning", 0.0, 0.35)


func set_rain_intensity(intensity: float, duration: float = 0.6) -> void:
	var mat: ShaderMaterial = material as ShaderMaterial
	if mat == null:
		return
	var clamped: float = clampf(intensity, 0.0, 1.0)
	if _rain_tween != null and _rain_tween.is_running():
		_rain_tween.kill()
	if duration <= 0.0:
		mat.set_shader_parameter("u_rain_intensity", clamped)
		if clamped <= 0.01:
			visible = false
		elif GameState.is_weather_active():
			visible = true
		return

	if clamped > 0.01 and GameState.is_weather_active():
		visible = true
	_rain_tween = create_tween()
	_rain_tween.tween_property(mat, "shader_parameter/u_rain_intensity", clamped, duration)
	if clamped <= 0.01:
		_rain_tween.finished.connect(func() -> void: visible = false)


func reset_weather() -> void:
	if _lightning_tween != null and _lightning_tween.is_running():
		_lightning_tween.kill()
	if _rain_tween != null and _rain_tween.is_running():
		_rain_tween.kill()
	var mat: ShaderMaterial = material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("u_lightning", 0.0)
