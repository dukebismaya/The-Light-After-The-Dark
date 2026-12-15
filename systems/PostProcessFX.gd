extends ColorRect

## Unified Single-Pass Post-Processing Controller (Hardware Rule 1 Compliant).
## Includes CONCUSSED_DRUNK (DRUNKEN_BLUR + EYELID TUNNEL_MASK + BLOOD_OVERLAY + HEARTBEAT_PULSE)
## alongside CINEMATIC_ALLEY/RIDGE/MORNING, ADRENALINE_NOIR, GLITCH_IMPACT, ROMANCE_BLOOM, FLASHLIGHT_BEAM.

enum Mode {
	NONE,
	CINEMATIC_ALLEY,
	CINEMATIC_RIDGE,
	CINEMATIC_MORNING,
	ADRENALINE_NOIR,
	CONCUSSED_DRUNK,
	SOFT_BLUR,
	GLITCH_IMPACT,
	ROMANCE_BLOOM,
	FLASHLIGHT_BEAM,
}

const SHADER_CINEMATIC: Shader = preload("res://shaders/cinematic_grade.gdshader")
const SHADER_ADRENALINE: Shader = preload("res://shaders/adrenaline_noir.gdshader")
const SHADER_CONCUSSED: Shader = preload("res://shaders/concussed_drunk.gdshader")
const SHADER_SOFT_BLUR: Shader = preload("res://shaders/soft_focus_blur.gdshader")
const SHADER_GLITCH: Shader = preload("res://shaders/glitch_impact.gdshader")
const SHADER_ROMANCE: Shader = preload("res://shaders/romance_bloom.gdshader")
const SHADER_FLASHLIGHT: Shader = preload("res://shaders/flashlight_beam.gdshader")

var current_mode: Mode = Mode.NONE
var _base_mode: Mode = Mode.CINEMATIC_ALLEY
var _glitch_tween: Tween
var _pulse_tween: Tween
var _concuss_tween: Tween
var _soft_tween: Tween
var _mat: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	material = _mat
	GameState.fx_toggled.connect(_on_fx_toggled)
	set_mode(Mode.CINEMATIC_ALLEY)
	_on_fx_toggled(GameState.enable_fx)


func _on_fx_toggled(_enabled: bool) -> void:
	visible = GameState.is_postfx_active() and current_mode != Mode.NONE


func set_mode(mode: Mode) -> void:
	current_mode = mode
	if mode != Mode.GLITCH_IMPACT:
		_base_mode = mode

	if not GameState.is_postfx_active() or mode == Mode.NONE:
		visible = false
		return

	visible = true
	match mode:
		Mode.CINEMATIC_ALLEY:
			_mat.shader = SHADER_CINEMATIC
			_mat.set_shader_parameter("u_shadow_tint", Color(0.06, 0.11, 0.24, 1.0))
			_mat.set_shader_parameter("u_highlight_tint", Color(1.0, 0.72, 0.36, 1.0))
			_mat.set_shader_parameter("u_tint_strength", 0.20)
			_mat.set_shader_parameter("u_vignette", 0.48)
			_mat.set_shader_parameter("u_bloom_lift", 0.22)
			_mat.set_shader_parameter("u_contrast", 1.10)
			_mat.set_shader_parameter("u_grain", 0.024)

		Mode.CINEMATIC_RIDGE:
			_mat.shader = SHADER_CINEMATIC
			_mat.set_shader_parameter("u_shadow_tint", Color(0.05, 0.09, 0.22, 1.0))
			_mat.set_shader_parameter("u_highlight_tint", Color(0.76, 0.88, 1.0, 1.0))
			_mat.set_shader_parameter("u_tint_strength", 0.22)
			_mat.set_shader_parameter("u_vignette", 0.54)
			_mat.set_shader_parameter("u_bloom_lift", 0.26)
			_mat.set_shader_parameter("u_contrast", 1.07)
			_mat.set_shader_parameter("u_grain", 0.018)

		Mode.CINEMATIC_MORNING:
			_mat.shader = SHADER_CINEMATIC
			_mat.set_shader_parameter("u_shadow_tint", Color(0.16, 0.14, 0.10, 1.0))
			_mat.set_shader_parameter("u_highlight_tint", Color(1.0, 0.86, 0.56, 1.0))
			_mat.set_shader_parameter("u_tint_strength", 0.20)
			_mat.set_shader_parameter("u_vignette", 0.32)
			_mat.set_shader_parameter("u_bloom_lift", 0.26)
			_mat.set_shader_parameter("u_contrast", 1.04)
			_mat.set_shader_parameter("u_grain", 0.014)

		Mode.ADRENALINE_NOIR:
			_mat.shader = SHADER_ADRENALINE
			_mat.set_shader_parameter("u_bleach", 0.36)
			_mat.set_shader_parameter("u_contrast", 1.22)
			_mat.set_shader_parameter("u_pulse_intensity", 0.48)
			_mat.set_shader_parameter("u_pulse_speed", 4.8)
			_mat.set_shader_parameter("u_aberration", 0.0036)
			_mat.set_shader_parameter("u_damage_flash", 0.0)

		Mode.CONCUSSED_DRUNK:
			_mat.shader = SHADER_CONCUSSED
			_mat.set_shader_parameter("u_drunk_blur", 0.88)
			_mat.set_shader_parameter("u_tunnel_mask", 0.88)
			_mat.set_shader_parameter("u_blood_overlay", 0.45)
			_mat.set_shader_parameter("u_heartbeat_pulse", 0.0)

		Mode.SOFT_BLUR:
			_mat.shader = SHADER_SOFT_BLUR
			_mat.set_shader_parameter("u_blur_amount", 0.85)
			_mat.set_shader_parameter("u_dim", 0.20)

		Mode.GLITCH_IMPACT:
			_mat.shader = SHADER_GLITCH
			_mat.set_shader_parameter("u_intensity", 0.88)
			_mat.set_shader_parameter("u_slice_count", 24.0)

		Mode.ROMANCE_BLOOM:
			_mat.shader = SHADER_ROMANCE
			_mat.set_shader_parameter("u_mood_blend", 0.15)
			_mat.set_shader_parameter("u_bloom_strength", 0.34)
			_mat.set_shader_parameter("u_vignette", 0.38)

		Mode.FLASHLIGHT_BEAM:
			_mat.shader = SHADER_FLASHLIGHT
			_mat.set_shader_parameter("u_beam_center", Vector2(0.5, 0.5))
			_mat.set_shader_parameter("u_beam_radius", 0.28)
			_mat.set_shader_parameter("u_darkness", 0.84)


func set_concussed_params(drunk_blur: float, tunnel_mask: float, blood_overlay: float, heartbeat_pulse: float = 0.0, duration: float = 0.0) -> void:
	if not GameState.is_postfx_active():
		return
	if current_mode != Mode.CONCUSSED_DRUNK:
		set_mode(Mode.CONCUSSED_DRUNK)
	if _concuss_tween != null and _concuss_tween.is_running():
		_concuss_tween.kill()

	if duration <= 0.0:
		_mat.set_shader_parameter("u_drunk_blur", drunk_blur)
		_mat.set_shader_parameter("u_tunnel_mask", tunnel_mask)
		_mat.set_shader_parameter("u_blood_overlay", blood_overlay)
		_mat.set_shader_parameter("u_heartbeat_pulse", heartbeat_pulse)
		return

	_concuss_tween = create_tween().set_parallel(true)
	_concuss_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_concuss_tween.tween_property(_mat, "shader_parameter/u_drunk_blur", drunk_blur, duration)
	_concuss_tween.tween_property(_mat, "shader_parameter/u_tunnel_mask", tunnel_mask, duration)
	_concuss_tween.tween_property(_mat, "shader_parameter/u_blood_overlay", blood_overlay, duration)
	_concuss_tween.tween_property(_mat, "shader_parameter/u_heartbeat_pulse", heartbeat_pulse, duration)


func animate_soft_focus(from_blur: float, to_blur: float, duration: float, finish_mode: Mode = Mode.NONE) -> void:
	if not GameState.is_postfx_active():
		return
	if _soft_tween != null and _soft_tween.is_running():
		_soft_tween.kill()
	set_mode(Mode.SOFT_BLUR)
	_mat.set_shader_parameter("u_blur_amount", from_blur)
	_soft_tween = create_tween()
	_soft_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_soft_tween.tween_property(_mat, "shader_parameter/u_blur_amount", to_blur, duration)
	if finish_mode != Mode.NONE:
		_soft_tween.finished.connect(func() -> void:
			if current_mode == Mode.SOFT_BLUR:
				set_mode(finish_mode)
		)


func reset_all_effects() -> void:
	for tw in [_glitch_tween, _pulse_tween, _concuss_tween, _soft_tween]:
		if tw != null and tw.is_running():
			tw.kill()
	set_mode(Mode.NONE)


func trigger_glitch_burst(peak: float = 0.88, duration: float = 0.34, tint: Color = Color(1.0, 0.25, 0.25, 1.0)) -> void:
	if not GameState.is_postfx_active():
		return
	var return_mode: Mode = _base_mode
	if _glitch_tween != null and _glitch_tween.is_running():
		_glitch_tween.kill()

	visible = true
	current_mode = Mode.GLITCH_IMPACT
	_mat.shader = SHADER_GLITCH
	_mat.set_shader_parameter("u_intensity", peak)
	_mat.set_shader_parameter("u_tint", tint)

	_glitch_tween = create_tween()
	_glitch_tween.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_glitch_tween.tween_property(_mat, "shader_parameter/u_intensity", 0.0, duration)
	_glitch_tween.finished.connect(func() -> void:
		if current_mode == Mode.GLITCH_IMPACT:
			set_mode(return_mode)
	)


func pulse_adrenaline_damage(strength: float = 0.85, duration: float = 0.45) -> void:
	if not GameState.is_postfx_active():
		return
	if current_mode != Mode.ADRENALINE_NOIR:
		set_mode(Mode.ADRENALINE_NOIR)
	if _pulse_tween != null and _pulse_tween.is_running():
		_pulse_tween.kill()

	_mat.set_shader_parameter("u_damage_flash", strength)
	_pulse_tween = create_tween()
	_pulse_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(_mat, "shader_parameter/u_damage_flash", 0.0, duration)
