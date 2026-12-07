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


# Temporary test hooks (1 = Lightning, 2 = Toggle FX)
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("choice_1"):
		trigger_lightning()
	elif event.is_action_pressed("choice_2"):
		GameState.enable_fx = not GameState.enable_fx
		print("FX Enabled: ", GameState.enable_fx)
