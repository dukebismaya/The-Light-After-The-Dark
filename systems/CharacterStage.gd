extends Node2D

## Rock-Steady Character Sprite Stage (Chroma-Keyed PNGs + Smooth Crossfaded Natural Blinking + Breathing + Speaker Focus).
## Uses a layered eye-locked blink Sprite2D with realistic asymmetrical human eyelid velocity
## (fast 45ms close, 65ms hold, gentle 75ms open) so blinking looks 100% organic!

const ANCHORS: Dictionary = {
	&"left": Vector2(465.0, 635.0),
	&"center": Vector2(960.0, 635.0),
	&"right": Vector2(1435.0, 635.0),
	&"title_right": Vector2(1420.0, 605.0),
}

var _slots: Dictionary = {}


func show_character(slot: StringName, sprite_base: String, fade_time: float = 0.30, base_scale: float = 0.94, flip_h: bool = false) -> void:
	var actor: _CharacterActor = _get_or_create_actor(slot)
	var pos: Vector2 = ANCHORS.get(slot, ANCHORS[&"center"])
	actor.setup(pos, sprite_base, base_scale, flip_h, fade_time)


func set_expression(slot: StringName, sprite_base: String) -> void:
	if not _slots.has(slot):
		show_character(slot, sprite_base, 0.2)
		return
	var actor: _CharacterActor = _slots[slot]
	actor.swap_expression(sprite_base)


func focus_speaker(active_slot: StringName) -> void:
	for s_key in _slots.keys():
		var actor: _CharacterActor = _slots[s_key]
		if not actor.visible:
			continue
		if active_slot == &"" or s_key == active_slot:
			actor.set_focus_state(true)
		else:
			actor.set_focus_state(false)


func hide_character(slot: StringName, fade_time: float = 0.28) -> void:
	if _slots.has(slot):
		var actor: _CharacterActor = _slots[slot]
		actor.fade_out(fade_time)


func clear_all(fade_time: float = 0.25) -> void:
	for actor in _slots.values():
		actor.fade_out(fade_time)


func _get_or_create_actor(slot: StringName) -> _CharacterActor:
	if _slots.has(slot):
		return _slots[slot]
	var actor: _CharacterActor = _CharacterActor.new()
	actor.name = "Actor_" + String(slot)
	add_child(actor)
	_slots[slot] = actor
	return actor


## Internal Character Actor with smooth crossfaded eyelid blink + breathing + rock-steady focus
class _CharacterActor extends Node2D:
	var _sprite: Sprite2D
	var _blink_overlay: Sprite2D
	var _open_tex: Texture2D
	var _blink_tex: Texture2D
	var _base_pos: Vector2 = Vector2.ZERO
	var _base_scale: float = 0.94
	var _focus_mult: float = 1.0
	var _breath_t: float = 0.0
	var _blink_cooldown: float = 3.8
	var _blink_phase: int = 0 # 0=idle, 1=closing, 2=held, 3=opening, 4=double-gap
	var _blink_elapsed: float = 0.0
	var _pending_double: bool = false
	var _fade_tween: Tween
	var _focus_tween: Tween

	func _init() -> void:
		_sprite = Sprite2D.new()
		_sprite.centered = true
		add_child(_sprite)

		_blink_overlay = Sprite2D.new()
		_blink_overlay.centered = true
		_blink_overlay.modulate = Color(1, 1, 1, 0)
		add_child(_blink_overlay)

		visible = false
		set_process(false)

	func setup(anchor_pos: Vector2, sprite_base: String, sc: float, flip: bool, fade_time: float) -> void:
		_base_pos = anchor_pos
		_base_scale = sc
		position = _base_pos
		_sprite.flip_h = flip
		_blink_overlay.flip_h = flip
		_load_pair(sprite_base)

		var was_hidden: bool = not visible
		visible = true
		set_process(true)
		_sprite.modulate = Color.WHITE
		_blink_overlay.modulate = Color(1, 1, 1, 0)
		_focus_mult = 1.0
		_blink_cooldown = randf_range(3.2, 5.8)

		if _fade_tween != null and _fade_tween.is_running():
			_fade_tween.kill()
		if was_hidden and fade_time > 0.0:
			modulate = Color(1, 1, 1, 0)
			_fade_tween = create_tween()
			_fade_tween.tween_property(self, "modulate:a", 1.0, fade_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			modulate = Color.WHITE

	func swap_expression(sprite_base: String) -> void:
		_load_pair(sprite_base)

	func _load_pair(sprite_base: String) -> void:
		var open_path: String = "res://assets/art/sprites/%s.png" % sprite_base
		var blink_path: String = "res://assets/art/sprites/%s_BLINK.png" % sprite_base
		if ResourceLoader.exists(open_path):
			_open_tex = load(open_path)
		if ResourceLoader.exists(blink_path):
			_blink_tex = load(blink_path)
		else:
			_blink_tex = null
		_sprite.texture = _open_tex
		_blink_overlay.texture = _blink_tex
		_blink_overlay.modulate.a = 0.0
		_blink_phase = 0
		_blink_elapsed = 0.0
		_pending_double = false

	func set_focus_state(focused: bool) -> void:
		if _focus_tween != null and _focus_tween.is_running():
			_focus_tween.kill()
		var target_scale: float = 1.02 if focused else 0.985
		var target_rgb: Color = Color(1.04, 1.04, 1.04, 1.0) if focused else Color(0.64, 0.66, 0.72, 1.0)
		_focus_tween = create_tween().set_parallel(true)
		_focus_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_focus_tween.tween_property(self, "_focus_mult", target_scale, 0.22)
		_focus_tween.tween_property(_sprite, "modulate", target_rgb, 0.22)
		_focus_tween.tween_property(_blink_overlay, "modulate:r", target_rgb.r, 0.22)
		_focus_tween.tween_property(_blink_overlay, "modulate:g", target_rgb.g, 0.22)
		_focus_tween.tween_property(_blink_overlay, "modulate:b", target_rgb.b, 0.22)

	func fade_out(fade_time: float) -> void:
		if not visible:
			return
		if _fade_tween != null and _fade_tween.is_running():
			_fade_tween.kill()
		if fade_time <= 0.0:
			visible = false
			set_process(false)
			return
		_fade_tween = create_tween()
		_fade_tween.tween_property(self, "modulate:a", 0.0, fade_time)
		_fade_tween.finished.connect(func() -> void:
			visible = false
			set_process(false)
		)

	func _process(delta: float) -> void:
		if not visible:
			set_process(false)
			return

		# Subtle organic breathing loop (~2.4s calm human cycle)
		_breath_t += delta * 2.5
		var wave: float = (sin(_breath_t) + 1.0) * 0.5
		position.y = _base_pos.y - wave * 2.8
		var sx: float = _base_scale * _focus_mult
		var sy: float = _base_scale * _focus_mult * (1.0 + wave * 0.0035)
		scale = Vector2(sx, sy)

		# Smooth asymmetrical natural human blink (fast close 45ms -> hold 65ms -> gentle open 75ms)
		if _open_tex == null or _blink_tex == null:
			return

		match _blink_phase:
			0:
				_blink_cooldown -= delta
				if _blink_cooldown <= 0.0:
					_blink_phase = 1
					_blink_elapsed = 0.0
					_pending_double = (randf() < 0.08)
			1:
				_blink_elapsed += delta
				var t: float = clampf(_blink_elapsed / 0.045, 0.0, 1.0)
				_blink_overlay.modulate.a = t * t
				if t >= 1.0:
					_blink_phase = 2
					_blink_elapsed = 0.0
			2:
				_blink_elapsed += delta
				_blink_overlay.modulate.a = 1.0
				if _blink_elapsed >= 0.065:
					_blink_phase = 3
					_blink_elapsed = 0.0
			3:
				_blink_elapsed += delta
				var t: float = clampf(_blink_elapsed / 0.075, 0.0, 1.0)
				_blink_overlay.modulate.a = 1.0 - (t * (2.0 - t))
				if t >= 1.0:
					_blink_overlay.modulate.a = 0.0
					if _pending_double:
						_pending_double = false
						_blink_phase = 4
						_blink_elapsed = 0.0
					else:
						_blink_phase = 0
						_blink_cooldown = randf_range(3.8, 7.2)
			4:
				_blink_elapsed += delta
				if _blink_elapsed >= 0.14:
					_blink_phase = 1
					_blink_elapsed = 0.0
