extends Control

## Two-Stage Prestige Neo-Noir Boot & Preload Sequence:
##  Stage 1: Animated Blackglass Studio Interactive intro video (LetterboxLayer hidden — video has native 21:9 bars).
##  Stage 2: Crossfades into "The Light After The Break" atmospheric loading screen (LetterboxLayer visible)
##           with gentle Ken Burns backdrop zoom, subtle logo settle, and threaded Main Menu preloading.

const MAIN_MENU_PATH: String = "res://scenes/Main.tscn"
const MIN_BOOT_DISPLAY_TIME: float = 2.4
const CURSOR_ARROW_TEX: Texture2D = preload("res://assets/art/ui_icons/noir_cursor.png")
const CURSOR_HAND_TEX: Texture2D = preload("res://assets/art/ui_icons/noir_cursor_hover.png")

@onready var studio_intro_video: VideoStreamPlayer = $StudioIntroVideo
@onready var game_boot_container: Control = $GameBootContainer
@onready var alley_backdrop: TextureRect = $GameBootContainer/AlleyBackdrop
@onready var atmosphere_overlay: ColorRect = $GameBootContainer/AtmosphereShaderOverlay
@onready var game_logo: TextureRect = $GameBootContainer/CenterBlock/GameLogo
@onready var studio_credit: Label = $GameBootContainer/CenterBlock/StudioCredit
@onready var tagline_lbl: Label = $GameBootContainer/CenterBlock/Tagline
@onready var loading_label: Label = $GameBootContainer/LoadingBlock/LoadingLabel
@onready var loading_bar: ProgressBar = $GameBootContainer/LoadingBlock/LoadingBar
@onready var letterbox_layer: CanvasLayer = $LetterboxLayer
@onready var fade_curtain: ColorRect = $FadeCurtain

var _stage: int = 1 # 1 = StudioIntroVideo, 2 = GameBootContainer loading, 3 = Handoff
var _transitioning: bool = false
var _stage2_elapsed: float = 0.0
var _skip_stage2_requested: bool = false
var _load_progress: Array = [0.0]
var _ken_burns_tween: Tween
var _logo_tween: Tween
var _fade_tween: Tween


func _ready() -> void:
	# Apply global window settings & hide cursor while splash plays (released cleanly in Main Menu!)
	Input.set_custom_mouse_cursor(CURSOR_ARROW_TEX, Input.CURSOR_ARROW, Vector2(2, 2))
	Input.set_custom_mouse_cursor(CURSOR_HAND_TEX, Input.CURSOR_POINTING_HAND, Vector2(2, 2))
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	GameState.apply_window_settings()

	_configure_typography_and_bar()

	# Stage 1 initial visual state: video has native 21:9 bars, so keep LetterboxLayer hidden!
	letterbox_layer.visible = false
	game_boot_container.visible = false
	game_boot_container.modulate.a = 0.0
	loading_bar.value = 0.0
	fade_curtain.color = Color(0.0, 0.0, 0.0, 1.0)
	atmosphere_overlay.visible = GameState.enable_fx

	# 1. Start background threaded load of Main Menu immediately
	ResourceLoader.load_threaded_request(MAIN_MENU_PATH)

	# 2. Start Stage 1: Studio Intro Video + fade FadeCurtain 1.0 -> 0.0 over 0.4s
	studio_intro_video.finished.connect(_on_studio_video_finished)
	if studio_intro_video.stream != null:
		studio_intro_video.visible = true
		studio_intro_video.modulate.a = 1.0
		studio_intro_video.volume_db = _video_target_db()
		studio_intro_video.play()
		_fade_curtain_to(0.0, 0.4)
	else:
		# Safety fallback if video stream is unavailable
		_enter_stage_2_immediately()


func _exit_tree() -> void:
	if studio_intro_video != null:
		studio_intro_video.stop()
	for tw in [_ken_burns_tween, _logo_tween, _fade_tween]:
		if tw != null and tw.is_running():
			tw.kill()
	# Release queued threaded resource cleanly if user quits early during Stage 1/2
	if _stage < 3:
		var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(MAIN_MENU_PATH)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var _discard: Resource = ResourceLoader.load_threaded_get(MAIN_MENU_PATH)


func _video_target_db() -> float:
	var lin: float = GameState.master_volume * GameState.sfx_volume
	return -80.0 if lin <= 0.01 else linear_to_db(lin)


func _configure_typography_and_bar() -> void:
	# Wide-tracked clean sans/mono variation for StudioCredit (letter_spacing = 4)
	var credit_var: FontVariation = FontVariation.new()
	credit_var.base_font = NoirFonts.UI
	credit_var.spacing_glyph = 4
	studio_credit.add_theme_font_override("font", credit_var)
	studio_credit.add_theme_font_size_override("font_size", 13)
	studio_credit.add_theme_color_override("font_color", Color("#CBD5E1"))
	studio_credit.uppercase = true

	# Editorial Italic Serif for Tagline
	tagline_lbl.add_theme_font_override("font", NoirFonts.SERIF_ITALIC)
	tagline_lbl.add_theme_font_size_override("font_size", 18)
	tagline_lbl.add_theme_color_override("font_color", Color("#E2E8F0"))
	tagline_lbl.modulate.a = 0.85

	# Wide-tracked LOADING label (letter_spacing = 6)
	var load_var: FontVariation = FontVariation.new()
	load_var.base_font = NoirFonts.MONO
	load_var.spacing_glyph = 6
	loading_label.add_theme_font_override("font", load_var)
	loading_label.add_theme_font_size_override("font_size", 11)
	loading_label.add_theme_color_override("font_color", Color("#94A3B8"))

	# Flat StyleBoxFlat background (#1E2430) & crimson-to-amber gradient fill (#E62E3D -> #F59E0B)
	var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
	bg_sb.bg_color = Color("#1E2430")
	loading_bar.add_theme_stylebox_override("background", bg_sb)

	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color("#E62E3D"), Color("#F59E0B")])
	var grad_tex: GradientTexture2D = GradientTexture2D.new()
	grad_tex.width = 256
	grad_tex.height = 4
	grad_tex.fill_from = Vector2(0.0, 0.5)
	grad_tex.fill_to = Vector2(1.0, 0.5)
	grad_tex.gradient = grad

	var fill_sb: StyleBoxTexture = StyleBoxTexture.new()
	fill_sb.texture = grad_tex
	loading_bar.add_theme_stylebox_override("fill", fill_sb)


func _fade_curtain_to(target_alpha: float, duration: float) -> void:
	if _fade_tween != null and _fade_tween.is_running():
		_fade_tween.kill()
	if duration <= 0.0:
		fade_curtain.color.a = target_alpha
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(fade_curtain, "color:a", target_alpha, duration).set_trans(Tween.TRANS_SINE)


func _on_studio_video_finished() -> void:
	if _stage != 1 or _transitioning:
		return
	_transition_stage_1_to_2(false)


func _transition_stage_1_to_2(from_skip: bool) -> void:
	if _stage != 1 or _transitioning:
		return
	_transitioning = true

	if from_skip:
		# Pressing skip during Stage 1 fades StudioIntroVideo out over 0.35s and jumps cleanly to Stage 2
		var skip_tw: Tween = create_tween().set_parallel(true)
		skip_tw.tween_property(studio_intro_video, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		skip_tw.tween_property(studio_intro_video, "volume_db", -50.0, 0.35).set_trans(Tween.TRANS_SINE)
		skip_tw.tween_property(fade_curtain, "color:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
		await skip_tw.finished
	else:
		# Natural finish: fade FadeCurtain to 1.0 over 0.4s
		_fade_curtain_to(1.0, 0.4)
		await _fade_tween.finished

	if not is_inside_tree():
		return
	_enter_stage_2_immediately()


func _enter_stage_2_immediately() -> void:
	_stage = 2
	_transitioning = false
	_stage2_elapsed = 0.0

	studio_intro_video.stop()
	studio_intro_video.visible = false

	# Activate Stage 2: GameBootContainer + 21:9 LetterboxLayer
	game_boot_container.visible = true
	game_boot_container.modulate.a = 1.0
	letterbox_layer.visible = true
	loading_bar.value = 0.0

	# Center pivots for Ken Burns & logo settle animations
	alley_backdrop.pivot_offset = alley_backdrop.size * 0.5
	alley_backdrop.scale = Vector2.ONE
	game_logo.pivot_offset = game_logo.size * 0.5
	game_logo.scale = Vector2(0.97, 0.97)
	game_logo.modulate.a = 0.0

	# Soft atmospheric rain fades in gently over the wet alley boot backdrop
	AudioFX.play_ambient("light-rain-loop", 1.4)

	# Fade FadeCurtain back to 0.0 over 0.6s
	_fade_curtain_to(0.0, 0.6)

	# Gentle Ken Burns zoom on AlleyBackdrop (1.0 -> 1.04 over 5.0s)
	if _ken_burns_tween != null and _ken_burns_tween.is_running():
		_ken_burns_tween.kill()
	_ken_burns_tween = create_tween()
	_ken_burns_tween.tween_property(alley_backdrop, "scale", Vector2(1.04, 1.04), 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Subtle alpha/scale settle on GameLogo (0.97 -> 1.0 over 0.8s, TRANS_CUBIC, EASE_OUT)
	if _logo_tween != null and _logo_tween.is_running():
		_logo_tween.kill()
	_logo_tween = create_tween().set_parallel(true)
	_logo_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_logo_tween.tween_property(game_logo, "scale", Vector2.ONE, 0.8)
	_logo_tween.tween_property(game_logo, "modulate:a", 1.0, 0.8)


func _process(delta: float) -> void:
	if _stage != 2 or _transitioning:
		return

	_stage2_elapsed += delta
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(MAIN_MENU_PATH, _load_progress)
	var raw_progress: float = 0.0
	if _load_progress.size() > 0:
		raw_progress = float(_load_progress[0]) * 100.0
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		raw_progress = 100.0

	var min_display_progress: float = clampf(_stage2_elapsed / MIN_BOOT_DISPLAY_TIME, 0.0, 1.0) * 100.0
	var target_val: float = maxf(raw_progress, min_display_progress)
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		target_val = minf(target_val, 96.0)
	elif not _skip_stage2_requested and _stage2_elapsed < MIN_BOOT_DISPLAY_TIME:
		# Keep the progress bar gliding gracefully across the 2.4s minimum display window
		target_val = min_display_progress

	loading_bar.value = lerpf(loading_bar.value, target_val, minf(1.0, delta * 6.5))

	var min_time_met: bool = _stage2_elapsed >= MIN_BOOT_DISPLAY_TIME
	if status == ResourceLoader.THREAD_LOAD_LOADED and (min_time_met or _skip_stage2_requested):
		if _skip_stage2_requested or loading_bar.value >= 98.5:
			_handoff_to_main_menu()
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		# Fallback safety so boot can never hang
		_handoff_to_main_menu_fallback()


func _handoff_to_main_menu() -> void:
	if _stage == 3 or _transitioning:
		return
	_stage = 3
	_transitioning = true
	loading_bar.value = 100.0

	_fade_curtain_to(1.0, 0.6)
	await _fade_tween.finished
	if not is_inside_tree():
		return

	var packed: PackedScene = ResourceLoader.load_threaded_get(MAIN_MENU_PATH) as PackedScene
	if packed != null:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(MAIN_MENU_PATH)


func _handoff_to_main_menu_fallback() -> void:
	if _stage == 3 or _transitioning:
		return
	_stage = 3
	_transitioning = true
	_fade_curtain_to(1.0, 0.5)
	await _fade_tween.finished
	if is_inside_tree():
		get_tree().change_scene_to_file(MAIN_MENU_PATH)


func _input(event: InputEvent) -> void:
	# Strictly disable ALL keyboard, mouse, and gamepad input during the entire splash sequence!
	# Controls & cursor are released cleanly once Main Menu loads.
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
