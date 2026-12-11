extends Control

## Zero-Flash Seamless Cutscene Video Player with Full Keymap Lock & Two-Press [SPACE] Skip.
## - Places each video's extracted final frame (<name>_end.png) directly beneath VideoStreamPlayer
##   so ending/transitioning has ZERO black frame flash.
## - While playing: pauses/locks the entire game keymap (no pause, click, or accidental advance).
## - 1st [SPACE] tap displays a sleek dark-glass "[SPACE] PRESS AGAIN TO SKIP" hint for 3.2s;
##   2nd [SPACE] tap while armed cleanly skips the cutscene!

signal video_finished
signal cutscene_active_changed(active: bool)

const SKIP_ARM_WINDOW: float = 3.2
const SKIP_DEBOUNCE: float = 0.14

var _end_frame: TextureRect
var _player: VideoStreamPlayer
var _playing: bool = false
var _skip_armed: bool = false
var _skip_arm_timer: float = 0.0

var _hint_layer: CanvasLayer
var _hint_root: Control
var _hint_tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

	_end_frame = TextureRect.new()
	_end_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_end_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_end_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_end_frame)

	_player = VideoStreamPlayer.new()
	_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_player.expand = true
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.finished.connect(_on_video_finished)
	add_child(_player)

	_build_skip_hint()
	visible = false


func _build_skip_hint() -> void:
	# Dedicated CanvasLayer above PostFX & 21:9 Letterbox bars so skip hint stays razor-sharp!
	_hint_layer = CanvasLayer.new()
	_hint_layer.layer = 45
	add_child(_hint_layer)

	_hint_root = Control.new()
	_hint_root.position = Vector2(1468, 886)
	_hint_root.size = Vector2(394, 48)
	_hint_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_root.visible = false
	_hint_root.modulate.a = 0.0
	_hint_layer.add_child(_hint_root)

	var frame: NoirGlassFrame = NoirGlassFrame.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.chamfer_size = 10.0
	frame.fill_color = Color(0.045, 0.055, 0.078, 0.86)
	frame.border_color = Color(0.94, 0.66, 0.24, 0.72)
	frame.accent_color = Color("#E53E3E")
	frame.glow_strength = 0.22
	frame.show_crosshairs = false
	frame.corner_accent_highlight = true
	_hint_root.add_child(frame)

	var lbl: Label = Label.new()
	lbl.text = "[SPACE]  PRESS AGAIN TO SKIP"
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", NoirFonts.MONO)
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color("#F5F7FA"))
	_hint_root.add_child(lbl)


func _exit_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func is_cutscene_playing() -> bool:
	return _playing


func play_video(video_base_name: String, keep_end_frame: bool = true, mute_video_audio: bool = false) -> void:
	var ogv_path: String = "res://assets/video/%s.ogv" % video_base_name
	var end_path: String = "res://assets/video/%s_end.png" % video_base_name

	if not ResourceLoader.exists(ogv_path):
		push_warning("VideoCutscenePlayer: Missing video %s" % ogv_path)
		video_finished.emit()
		return

	if ResourceLoader.exists(end_path):
		_end_frame.texture = load(end_path)
		_end_frame.visible = true
	else:
		_end_frame.visible = false

	_player.stream = load(ogv_path)
	var vol: float = 0.0 if mute_video_audio else clampf(GameState.master_volume * GameState.sfx_volume, 0.0, 1.0)
	_player.volume_db = -80.0 if vol <= 0.01 else linear_to_db(vol)

	visible = true
	modulate.a = 1.0
	_player.visible = true
	_playing = true
	_disarm_skip_hint(true)
	set_process(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	cutscene_active_changed.emit(true)
	_player.play()

	await video_finished

	if not keep_end_frame:
		clear_video(0.25)


func _arm_skip_hint() -> void:
	_skip_armed = true
	_skip_arm_timer = 0.0
	_hint_root.visible = true
	if _hint_tween != null and _hint_tween.is_running():
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint_root, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _disarm_skip_hint(instant: bool = false) -> void:
	_skip_armed = false
	_skip_arm_timer = 0.0
	if _hint_tween != null and _hint_tween.is_running():
		_hint_tween.kill()
	if _hint_root == null:
		return
	if instant or not _hint_root.visible:
		_hint_root.modulate.a = 0.0
		_hint_root.visible = false
		return
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint_root, "modulate:a", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
	_hint_tween.finished.connect(func() -> void:
		if not _skip_armed:
			_hint_root.visible = false
	)


func _skip_cutscene() -> void:
	if not _playing:
		return
	AudioFX.play_ui_confirm()
	if _player.is_playing():
		_player.stop()
	_on_video_finished()


func _on_video_finished() -> void:
	if not _playing:
		return
	_playing = false
	_disarm_skip_hint(true)
	set_process(false)
	_player.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	cutscene_active_changed.emit(false)
	video_finished.emit()


func stop_immediately() -> void:
	var was_playing: bool = _playing
	_playing = false
	_disarm_skip_hint(true)
	set_process(false)
	if _player.is_playing():
		_player.stop()
	_player.visible = false
	_end_frame.visible = false
	visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if was_playing:
		cutscene_active_changed.emit(false)


func clear_video(fade_time: float = 0.25) -> void:
	if not visible:
		return
	if fade_time <= 0.0:
		stop_immediately()
		return
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, fade_time)
	tw.finished.connect(stop_immediately)


func _process(delta: float) -> void:
	if not _playing:
		set_process(false)
		return
	if _skip_armed:
		_skip_arm_timer += delta
		if _skip_arm_timer >= SKIP_ARM_WINDOW:
			_disarm_skip_hint(false)


func _input(event: InputEvent) -> void:
	if not _playing:
		return
	# Pause entire game keymap during cutscenes: swallow ALL keys/mouse/gamepad!
	# Only [SPACE] arms the skip hint on 1st press and skips cleanly on 2nd press.
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo and event.keycode == KEY_SPACE:
			if not _skip_armed:
				_arm_skip_hint()
			elif _skip_arm_timer >= SKIP_DEBOUNCE:
				_skip_cutscene()
	elif event is InputEventMouseButton or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
