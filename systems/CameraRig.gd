extends Camera2D

enum Profile {
	NEUTRAL,
	PUSH_IN,
	HANDHELD_ALERT,
	DUTCH_TENSION,
	SHOCKWAVE_IMPACT,
	ROMANCE_DRIFT
}

const MAX_SHAKE_OFFSET: Vector2 = Vector2(28.0, 22.0)
const MAX_SHAKE_ROTATION: float = 0.045 # ~2.5 DEGREES
const TRAUMA_DECAY: float = 2.4

var _trauma: float = 0.0
var _base_rotation: float = 0.0
var _sway_time: float = 0.0
var _current_profile: Profile = Profile.NEUTRAL
var _profile_tween: Tween
var _in_hit_stop: bool = false

func _ready() -> void:
	ignore_rotation = false
	# Rule 2: Stay asleep until trauma or handheld sway actually needs _process()
	set_process(false)

func _process(delta: float) -> void:
	var final_offset: Vector2 = Vector2.ZERO;
	var final_rot: float = _base_rotation
	
	# 1. Organic handheld / romance sway (only when active and FX enabled)
	if GameState.is_shake_active() and (_current_profile == Profile.HANDHELD_ALERT or _current_profile == Profile.ROMANCE_DRIFT):
		_sway_time += delta
		var speed: float = 1.8 if _current_profile == Profile.HANDHELD_ALERT else 0.7
		var amp: float = 5.0 if _current_profile == Profile.HANDHELD_ALERT else 3.5
		final_offset.x += sin(_sway_time * speed) * amp
		final_offset.y += cos(_sway_time * speed * 1.3) * (amp * 0.6)
		
	# 2. Trauma-squared shake (violent peak, smooth settle)
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - TRAUMA_DECAY * delta)
		var shake: float = _trauma * _trauma
		final_offset.x += randf_range(-1.0, 1.0) * MAX_SHAKE_OFFSET.x * shake
		final_offset.y += randf_range(-1.0, 1.0) * MAX_SHAKE_OFFSET.y * shake
		final_rot += randf_range(-1.0, 1.0) * MAX_SHAKE_ROTATION * shake
	
	offset = final_offset
	rotation = final_rot
	
	# Shut _process() back off as soon as camera is calm
	var needs_sway: bool = _current_profile == Profile.HANDHELD_ALERT or _current_profile == Profile.ROMANCE_DRIFT
	if _trauma <= 0.0 and not needs_sway:
		offset = Vector2.ZERO
		rotation = _base_rotation
		set_process(false)
		
func set_profile(profile: Profile) -> void:
	_current_profile = profile
	if _profile_tween != null and _profile_tween.is_running():
		_profile_tween.kill()
	_profile_tween = create_tween().set_parallel(true)
	_profile_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	match profile:
		Profile.NEUTRAL:
			_base_rotation = 0.0
			_profile_tween.tween_property(self, "zoom", Vector2.ONE, 0.5)
			_profile_tween.tween_property(self, "rotation", 0.0, 0.5)
		Profile.PUSH_IN:
			_base_rotation = 0.0
			_profile_tween.tween_property(self, "zoom", Vector2(1.09, 1.09), 2.5)
			_profile_tween.tween_property(self, "rotation", 0.0, 0.6)
		Profile.DUTCH_TENSION:
			_base_rotation = deg_to_rad(1.3)
			_profile_tween.tween_property(self, "zoom", Vector2(1.06, 1.06), 0.7)
			_profile_tween.tween_property(self, "rotation", _base_rotation, 0.7)
		Profile.HANDHELD_ALERT:
			_base_rotation = 0.0
			_profile_tween.tween_property(self, "zoom", Vector2(1.04, 1.04), 0.5)
			set_process(true)
		Profile.ROMANCE_DRIFT:
			_base_rotation = 0.0
			_profile_tween.tween_property(self, "zoom", Vector2(1.05, 1.05), 1.2)
			set_process(true)
		Profile.SHOCKWAVE_IMPACT:
			# Snap to 1.16 immediately, then recoil smoothly to 1.05
			zoom = Vector2(1.16, 1.16)
			_profile_tween.tween_property(self, "zoom", Vector2(1.05, 1.05), 0.35).set_trans(Tween.TRANS_EXPO)


func add_trauma(amount: float) -> void:
	if not GameState.is_shake_active():
		return
	_trauma = minf(1.0, _trauma + amount)
	set_process(true)
	
func shake_light() -> void:
	add_trauma(0.45)
	
func shake_heavy() -> void:
	add_trauma(0.95)


func shake_violent(peak_trauma: float = 1.42, zoom_kick: float = 0.045) -> void:
	if not GameState.is_shake_active():
		return
	_trauma = maxf(_trauma, minf(1.5, peak_trauma))
	set_process(true)
	var base_zoom: Vector2 = zoom
	zoom = base_zoom + Vector2(zoom_kick, zoom_kick)
	var ztw: Tween = create_tween()
	ztw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ztw.tween_property(self, "zoom", base_zoom, 0.18)


func reset_immediately() -> void:
	if _profile_tween != null and _profile_tween.is_running():
		_profile_tween.kill()
	_trauma = 0.0
	_base_rotation = 0.0
	_sway_time = 0.0
	_current_profile = Profile.NEUTRAL
	_in_hit_stop = false
	Engine.time_scale = 1.0
	offset = Vector2.ZERO
	rotation = 0.0
	zoom = Vector2.ONE
	set_process(false)


func punch_recoil(dir: Vector2, strength: float = 28.0) -> void:
	if not GameState.is_shake_active():
		return
	var impulse: Vector2 = dir.normalized() * strength
	offset += impulse
	var tw: Tween = create_tween()
	tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "offset", Vector2.ZERO, 0.20)

func trigger_hit_stop(duration: float = 0.08, flash_rect: ColorRect = null, flash_color: Color = Color(1.0, 0.92, 0.92, 0.7)) -> void:
	if _in_hit_stop:
		return
	_in_hit_stop = true

	if flash_rect != null:
		flash_rect.color = flash_color
		var f_tween: Tween = create_tween()
		f_tween.tween_property(flash_rect, "color:a", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Freeze the world briefly — 4th parameter (ignore_time_scale = true) prevents the timer from freezing too!
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_in_hit_stop = false
	
