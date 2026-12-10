# Copyright 2026 - The Light After the Break
# Project by Bismaya Jyoti Dalei | Blackglass Studio Interactive
# Complete Prologue v2.0 Implementation (NEW_SCRIPT.txt)

extends Node

@onready var camera_rig: Camera2D = $StageRoot/Camera2D
@onready var bg_art: TextureRect = $StageRoot/BackgroundPlane/TestArt
@onready var cg_art: TextureRect = $StageRoot/CGPlane/CGArt
@onready var char_stage: Node2D = $StageRoot/CharacterPlane
@onready var weather_fx: ColorRect = $StageRoot/ForegroundFXPlane/WeatherRect
@onready var impact_vfx: Node2D = $StageRoot/ForegroundFXPlane/ImpactVFX
@onready var video_player: Control = $VideoLayer/VideoCutscenePlayer
@onready var post_fx: ColorRect = $PostFXLayer/PostFXRect
@onready var letterbox: CanvasLayer = $LetterboxLayer

@onready var combat_hud: Control = $UILayer/CombatHUD
@onready var dialogue_box: Control = $UILayer/DialogueBox
@onready var choice_menu: Control = $UILayer/ChoiceMenu
@onready var name_modal: Control = $UILayer/NamePromptModal
@onready var title_screen: Control = $UILayer/TitleScreen

@onready var black_curtain: ColorRect = $CaptionLayer/BlackCurtain
@onready var blood_overlay: Control = $CaptionLayer/BloodOverlay
@onready var center_quote: Label = $CaptionLayer/CenterQuoteLabel
@onready var caption: Control = $CaptionLayer/KineticCaption
@onready var game_over: Control = $CaptionLayer/GameOverScreen
@onready var prologue_end: Control = $CaptionLayer/PrologueEndScreen
@onready var flash_rect: ColorRect = $CaptionLayer/FlashRect

@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var settings_menu: CanvasLayer = $SettingsMenu
@onready var confirm_modal: CanvasLayer = $ConfirmModal

const COL_RED: Color = Color("#E53E3E")
const COL_KABIR: Color = Color("#94A270")
const COL_NARRATOR: Color = Color("#E89635")
const CURSOR_ARROW_TEX: Texture2D = preload("res://assets/art/ui_icons/noir_cursor.png")
const CURSOR_HAND_TEX: Texture2D = preload("res://assets/art/ui_icons/noir_cursor_hover.png")

var _run_token: int = 0
var _brawl_perfects: int = 0
var _brawl_hits_taken: int = 0
var _pending_choice_result: Dictionary = {}
var _pending_choice_timed_out: bool = false
var _pending_combat_outcome: StringName = &""
var _pending_combat_pos: Vector2 = Vector2(960, 540)
var _living_mode: int = 1
var _curtain_tween: Tween
var _quote_tween: Tween
var _flash_tween: Tween
var _transient_labels: Array[Label] = []
var _pending_confirm_action: StringName = &""
var _confirm_prev_paused: bool = false


func _ready() -> void:
	# Apply Custom Blackglass Neo-Noir Cursors globally
	Input.set_custom_mouse_cursor(CURSOR_ARROW_TEX, Input.CURSOR_ARROW, Vector2(2, 2))
	Input.set_custom_mouse_cursor(CURSOR_HAND_TEX, Input.CURSOR_POINTING_HAND, Vector2(2, 2))
	# Launch Fullscreen by default (player can switch to Borderless/Windowed in Display Settings!)
	GameState.apply_window_settings()

	# Intercept OS window close button so we can prompt "Are you sure?" ONLY during in-game!
	get_tree().set_auto_accept_quit(false)

	# Editorial Film Serif for blackout quotes
	center_quote.add_theme_font_override("font", NoirFonts.SERIF_ITALIC)
	center_quote.add_theme_font_size_override("font_size", 46)

	title_screen.continue_requested.connect(_on_continue)
	title_screen.new_story_requested.connect(func() -> void: _start_story_at(&"scene_0"))
	title_screen.chapter_selected.connect(_on_chapter_selected)
	title_screen.settings_requested.connect(func() -> void: settings_menu.open_settings(0))
	title_screen.about_requested.connect(func() -> void: settings_menu.open_settings(4))
	title_screen.quit_requested.connect(func() -> void: get_tree().quit())
	title_screen.ambient_lightning_requested.connect(func() -> void:
		weather_fx.trigger_lightning()
		AudioFX.play(&"thunder-strike-in-storm", -10.0, randf_range(0.86, 1.0))
	)

	pause_menu.open_settings_requested.connect(func() -> void:
		pause_menu.set_submodal_open(true)
		settings_menu.open_settings()
	)
	settings_menu.closed.connect(func() -> void: pause_menu.set_submodal_open(false))
	pause_menu.reload_checkpoint_requested.connect(_reload_checkpoint)
	pause_menu.return_to_title_requested.connect(_prompt_quit_to_title)

	confirm_modal.confirmed.connect(_on_confirm_modal_accepted)
	confirm_modal.cancelled.connect(_on_confirm_modal_cancelled)

	# Lock PauseMenu & keymap cleanly whenever a video cutscene is playing!
	video_player.cutscene_active_changed.connect(pause_menu.set_cutscene_locked)

	game_over.reload_checkpoint_requested.connect(_reload_checkpoint)
	game_over.quit_to_title_requested.connect(_enter_title_screen)

	prologue_end.exit_to_main_menu_requested.connect(_enter_title_screen)
	prologue_end.replay_prologue_requested.connect(func() -> void: _start_story_at(&"scene_0"))

	# Brutal tactile feedback on every mash tap in Grapple Clashes!
	combat_hud.clash_tapped.connect(func(power: float) -> void:
		impact_vfx.spawn_micro_clash_spark(Vector2(960.0, 510.0))
		camera_rig.add_trauma(0.24)
		camera_rig.punch_recoil(Vector2(randf_range(-1.0, 1.0), -0.6), 16.0)
		if power > 0.65:
			blood_overlay.splash_blood(Vector2(960.0, 520.0), 4, false)
	)

	GameState.fx_toggled.connect(func(_e: bool) -> void: _apply_living_shader())
	# Smooth fade-in from SplashSequence.tscn directly into the living neo-noir Main Menu!
	_enter_title_screen(true)


func _exit_tree() -> void:
	# Release custom cursor textures cleanly before RenderingServer tears down (Zero exit RID leaks!)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)


func _is_actively_in_game() -> bool:
	return not title_screen.visible and not prologue_end.visible


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# Only prompt "Are you sure?" while actively in-game; Main Menu / End Screen exits directly!
		if _is_actively_in_game():
			if not confirm_modal.visible:
				_prompt_quit_game_ingame()
		else:
			get_tree().quit()


func _prompt_quit_to_title() -> void:
	_pending_confirm_action = &"quit_to_title"
	_confirm_prev_paused = get_tree().paused
	pause_menu.set_submodal_open(true)
	confirm_modal.open_confirm(
		"RETURN TO MAIN MENU?",
		"Are you sure you want to quit to the Main Menu?\nAny unsaved progress in the current scene will be lost.",
		"YES, QUIT",
		"CANCEL"
	)


func _prompt_quit_game_ingame() -> void:
	_pending_confirm_action = &"quit_game"
	_confirm_prev_paused = get_tree().paused
	get_tree().paused = true
	pause_menu.set_submodal_open(true)
	confirm_modal.open_confirm(
		"QUIT GAME?",
		"Are you sure you want to exit The Light After the Break?\nAny unsaved progress in the current scene will be lost.",
		"YES, EXIT",
		"CANCEL"
	)


func _on_confirm_modal_accepted() -> void:
	var action: StringName = _pending_confirm_action
	_pending_confirm_action = &""
	pause_menu.set_submodal_open(false)
	if action == &"quit_game":
		get_tree().quit()
	elif action == &"quit_to_title":
		_enter_title_screen(false)


func _on_confirm_modal_cancelled() -> void:
	var action: StringName = _pending_confirm_action
	_pending_confirm_action = &""
	pause_menu.set_submodal_open(false)
	if action == &"quit_game":
		get_tree().paused = _confirm_prev_paused


func _prepare_title_backdrop() -> void:
	_set_bg("BG_01_ALLEYWAY_EMPTY")
	_set_living_mode(1)
	char_stage.show_character(&"title_right", "SPR_RED_JACKET", 0.0, 0.94)
	impact_vfx.clear_all_vfx()
	weather_fx.reset_weather()
	weather_fx.set_rain_intensity(0.85, 0.0)
	post_fx.reset_all_effects()
	post_fx.set_mode(post_fx.Mode.CINEMATIC_ALLEY)
	letterbox.set_mode(letterbox.Mode.OFF, 0.0)
	camera_rig.reset_immediately()
	camera_rig.set_profile(camera_rig.Profile.HANDHELD_ALERT)
	black_curtain.color.a = 0.0


# ====================================================================
# STAGE ART, LIVING CG SHADER & TRANSITION HELPERS
# ====================================================================
func _set_living_mode(mode: int) -> void:
	_living_mode = mode
	_apply_living_shader()


func _apply_living_shader() -> void:
	var mat: ShaderMaterial = bg_art.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("u_mode", _living_mode)
		mat.set_shader_parameter("u_intensity", 0.88 if GameState.enable_fx else 0.0)


func _set_bg(file_stem: String) -> void:
	cg_art.visible = false
	var p: String = "res://assets/art/bg/%s.png" % file_stem
	if ResourceLoader.exists(p):
		bg_art.texture = load(p)


func _set_cg(file_stem: String, fade_time: float = 0.0) -> void:
	var p: String = "res://assets/art/cg/%s.png" % file_stem
	if not ResourceLoader.exists(p):
		return
	cg_art.texture = load(p)
	cg_art.visible = true
	if fade_time <= 0.0:
		cg_art.modulate.a = 1.0
	else:
		cg_art.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(cg_art, "modulate:a", 1.0, fade_time)


func _hide_cg() -> void:
	cg_art.visible = false


func _set_letterbox(mode: int, duration: float = 0.45) -> void:
	if not GameState.anamorphic_letterbox and mode == letterbox.Mode.ANAMORPHIC_21_9:
		letterbox.set_mode(letterbox.Mode.CINEMA, duration)
	else:
		letterbox.set_mode(mode, duration)


func _fade_curtain(target_alpha: float, duration: float = 0.45) -> void:
	if _curtain_tween != null and _curtain_tween.is_running():
		_curtain_tween.kill()
	if duration <= 0.0:
		black_curtain.color.a = target_alpha
		return
	_curtain_tween = create_tween()
	_curtain_tween.tween_property(black_curtain, "color:a", target_alpha, duration).set_trans(Tween.TRANS_SINE)
	await _curtain_tween.finished


func _show_center_quote(text: String, fade_in: float = 1.2, hold: float = 3.6, fade_out: float = 0.9) -> void:
	if _quote_tween != null and _quote_tween.is_running():
		_quote_tween.kill()
	center_quote.text = text
	center_quote.visible = true
	center_quote.modulate.a = 0.0
	_quote_tween = create_tween()
	_quote_tween.tween_property(center_quote, "modulate:a", 1.0, fade_in).set_trans(Tween.TRANS_SINE)
	_quote_tween.tween_interval(hold)
	_quote_tween.tween_property(center_quote, "modulate:a", 0.0, fade_out).set_trans(Tween.TRANS_SINE)
	await _quote_tween.finished
	center_quote.visible = false


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _is_valid(token: int) -> bool:
	return token == _run_token


func _pulse_cardiac_jolt(intensity: float = 1.0, crimson_flash: float = 0.24) -> void:
	camera_rig.shake_violent(1.25 + 0.22 * intensity, 0.042 * intensity)
	camera_rig.punch_recoil(Vector2(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6)), 32.0 * intensity)
	if crimson_flash > 0.01:
		if _flash_tween != null and _flash_tween.is_running():
			_flash_tween.kill()
		flash_rect.color = Color(0.75, 0.04, 0.06, crimson_flash)
		_flash_tween = create_tween()
		_flash_tween.tween_property(flash_rect, "color:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _run_violent_heartbeat_beats(token: int, beat_times: Array[float], crimson_flash: float = 0.26) -> void:
	# Synced directly to sfx_heartbeat_fast.wav lub-dub peaks so every beat slams the camera violently!
	var prev_t: float = 0.0
	for i in range(beat_times.size()):
		var dt: float = maxf(0.01, beat_times[i] - prev_t)
		await _wait(dt)
		if not _is_valid(token):
			return
		prev_t = beat_times[i]
		# Odd indices are the heavier DUB impact (peak amplitude 1.0 in sfx_heartbeat_fast.wav)
		var is_dub: bool = (i % 2 == 1)
		_pulse_cardiac_jolt(1.15 if is_dub else 0.88, crimson_flash if is_dub else crimson_flash * 0.65)


# ====================================================================
# ASYNC DIALOGUE, CHOICE & COMBAT RUNNERS
# ====================================================================
func _say(speaker: String, text: String, color: Color = COL_NARRATOR, is_inner_thought: bool = false) -> void:
	dialogue_box.show_line(speaker, text, color, is_inner_thought)
	await dialogue_box.advance_requested


func _ask_choice(options: Array[Dictionary], time_limit: float = 0.0, header: String = "MAKE YOUR MOVE", is_fight_mode: bool = false, context_line: String = "", keep_dialogue: bool = false) -> Dictionary:
	if not keep_dialogue:
		dialogue_box.hide_box()
	else:
		dialogue_box.set_input_locked(true)

	_pending_choice_result = {}
	_pending_choice_timed_out = false
	var done: Array[bool] = [false]
	var on_sel: Callable = func(_idx: int, data: Dictionary) -> void:
		_pending_choice_result = data
		done[0] = true
	var on_to: Callable = func() -> void:
		_pending_choice_timed_out = true
		done[0] = true

	choice_menu.choice_selected.connect(on_sel, CONNECT_ONE_SHOT)
	choice_menu.choice_timed_out.connect(on_to, CONNECT_ONE_SHOT)
	choice_menu.show_choices(options, time_limit, header, is_fight_mode, context_line)

	var start_token: int = _run_token
	while not done[0] and _run_token == start_token:
		await get_tree().process_frame

	if choice_menu.choice_selected.is_connected(on_sel):
		choice_menu.choice_selected.disconnect(on_sel)
	if choice_menu.choice_timed_out.is_connected(on_to):
		choice_menu.choice_timed_out.disconnect(on_to)
	if keep_dialogue:
		dialogue_box.set_input_locked(false)

	return {"timed_out": _pending_choice_timed_out, "data": _pending_choice_result}


func _await_combat_beat(trigger_call: Callable) -> Dictionary:
	dialogue_box.hide_box()
	_pending_combat_outcome = &""
	var done: Array[bool] = [false]
	var on_res: Callable = func(outcome: StringName, pos: Vector2, _d: int, _t: int) -> void:
		_pending_combat_outcome = outcome
		_pending_combat_pos = pos
		done[0] = true

	combat_hud.beat_resolved.connect(on_res, CONNECT_ONE_SHOT)
	trigger_call.call()

	var start_token: int = _run_token
	while not done[0] and _run_token == start_token:
		await get_tree().process_frame

	if combat_hud.beat_resolved.is_connected(on_res):
		combat_hud.beat_resolved.disconnect(on_res)

	return {"outcome": _pending_combat_outcome, "pos": _pending_combat_pos}


func _play_impact_fx(outcome: StringName, pos: Vector2, perf_title: String, good_title: String, fail_title: String) -> void:
	match outcome:
		&"perfect":
			_brawl_perfects += 1
			GameState.modify_stat(&"brutality", 1)
			AudioFX.play_hit_crit()
			impact_vfx.spawn_brutal_impact(pos, COL_RED, true)
			blood_overlay.splash_blood(pos, 24, true)
			camera_rig.set_profile(camera_rig.Profile.SHOCKWAVE_IMPACT)
			camera_rig.punch_recoil(Vector2(1.0, -0.35), 34.0)
			camera_rig.shake_heavy()
			post_fx.trigger_glitch_burst(0.92, 0.34, Color(1.0, 0.16, 0.16, 1.0))
			combat_hud.show_action_badge(perf_title, "PERFECT COUNTER", "COMBO x%d // BRUTAL" % maxi(1, combat_hud.combo_count))
			camera_rig.trigger_hit_stop(0.09, flash_rect, Color(1.0, 0.92, 0.90, 0.82))

		&"good":
			AudioFX.play_hit_heavy()
			impact_vfx.spawn_brutal_impact(pos, Color("#F0A83A"), false)
			blood_overlay.splash_blood(pos, 12, false)
			camera_rig.set_profile(camera_rig.Profile.SHOCKWAVE_IMPACT)
			camera_rig.punch_recoil(Vector2(0.8, -0.2), 20.0)
			camera_rig.shake_light()
			combat_hud.show_action_badge(good_title, "SOLID HIT", "COMBO x%d" % maxi(1, combat_hud.combo_count))
			camera_rig.trigger_hit_stop(0.065, flash_rect, Color(1.0, 0.85, 0.65, 0.54))

		_:
			_brawl_hits_taken += 1
			GameState.modify_stat(&"injury", 1)
			AudioFX.play_player_hurt()
			impact_vfx.spawn_damage_splatter(Vector2(960, 540))
			blood_overlay.splash_edge_damage(true)
			camera_rig.set_profile(camera_rig.Profile.SHOCKWAVE_IMPACT)
			camera_rig.punch_recoil(Vector2(-1.0, 0.4), 38.0)
			camera_rig.shake_heavy()
			post_fx.pulse_adrenaline_damage(0.96, 0.62)
			combat_hud.show_action_badge(fail_title, "HEAVY DAMAGE", "+1 INJURY")
			camera_rig.trigger_hit_stop(0.085, flash_rect, Color(0.88, 0.05, 0.07, 0.82))


# ====================================================================
# TITLE SCREEN & FULL CLEAN IN-GAME RESET (Zero Leaked FX / Audio / State!)
# ====================================================================
func _clear_all_ingame_activity() -> void:
	# Increment run token first so every awaiting cutscene/beat coroutine exits cleanly!
	_run_token += 1
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	GameState.in_combat = false
	GameState.stress_level = 0.25
	GameState.auto_mode = false
	GameState.skip_mode = false

	# 1. Stop ALL in-game one-shot SFX (tinnitus, heartbeat, shout, thunder, impacts)
	AudioFX.stop_all_sfx()

	# 2. Kill every in-flight curtain / quote / flash tween and free transient *thud* labels
	for tw in [_curtain_tween, _quote_tween, _flash_tween]:
		if tw != null and tw.is_running():
			tw.kill()
	for lbl in _transient_labels:
		if is_instance_valid(lbl):
			lbl.queue_free()
	_transient_labels.clear()

	# 3. Reset all visual overlays, shaders, particles, camera shake/zoom, video, and modals
	flash_rect.color.a = 0.0
	center_quote.visible = false
	center_quote.modulate.a = 0.0
	black_curtain.color.a = 0.0

	pause_menu.set_submodal_open(false)
	pause_menu.set_cutscene_locked(false)
	pause_menu.set_pause_allowed(false)
	pause_menu.close_pause()
	settings_menu.close_settings_silent()
	confirm_modal.close_silent()
	_pending_confirm_action = &""

	video_player.stop_immediately()
	dialogue_box.hide_box()
	choice_menu.close_menu()
	combat_hud.reset_immediately()
	caption.clear_stamp()
	game_over.close_game_over()
	prologue_end.close_screen()
	blood_overlay.clear_blood()
	name_modal.visible = false

	impact_vfx.clear_all_vfx()
	weather_fx.reset_weather()
	post_fx.reset_all_effects()
	camera_rig.reset_immediately()
	char_stage.clear_all(0.0)
	_hide_cg()


func _enter_title_screen(from_boot: bool = false) -> void:
	_clear_all_ingame_activity()
	_prepare_title_backdrop()
	AudioFX.play_bgm("Iron_and_Asphalt", 1.1)
	AudioFX.play_ambient("light-rain-loop", 0.9)

	if from_boot:
		# Seamless dark crossfade from SplashSequence.tscn into living Main Menu
		black_curtain.color.a = 1.0
		title_screen.open_title()
		_fade_curtain(0.0, 0.55)
	else:
		title_screen.open_title()


func _on_continue() -> void:
	if GameState.checkpoint_id != &"":
		_start_story_at(GameState.checkpoint_id)
	else:
		_start_story_at(&"scene_0")


func _on_chapter_selected(chapter_id: StringName) -> void:
	if chapter_id == &"brawl_mode":
		_start_brawl_mode()
	else:
		_start_story_at(chapter_id)


func _reload_checkpoint() -> void:
	var target: StringName = GameState.checkpoint_id if GameState.checkpoint_id != &"" else &"scene_1_crowbar"
	_start_story_at(target)


# ====================================================================
# PROLOGUE v2.0 MASTER RUNNER (NEW_SCRIPT.txt)
# ====================================================================
func _start_story_at(entry_point: StringName) -> void:
	_run_token += 1
	var token: int = _run_token
	Engine.time_scale = 1.0
	GameState.has_started_story = true
	if entry_point == &"scene_0":
		GameState.reset_run_stats()

	var from_title: bool = title_screen.visible
	pause_menu.set_pause_allowed(true)
	pause_menu.set_cutscene_locked(false)
	pause_menu.set_submodal_open(false)
	confirm_modal.close_silent()
	game_over.close_game_over()
	prologue_end.close_screen()
	blood_overlay.clear_blood()
	video_player.stop_immediately()
	dialogue_box.hide_box()
	choice_menu.close_menu()
	combat_hud.end_encounter()

	if from_title:
		# Dramatic cinematic Main Menu -> Game Enter transition (push-in + crimson flash + glitch wipe + curtain!)
		title_screen.close_title(0.45)
		char_stage.clear_all(0.40)
		camera_rig.set_profile(camera_rig.Profile.PUSH_IN)
		weather_fx.trigger_lightning()
		AudioFX.play(&"hit_heavy", -4.0, 0.78)
		post_fx.trigger_glitch_burst(0.55, 0.35, Color(0.92, 0.22, 0.22, 1.0))
		_set_letterbox(letterbox.Mode.ANAMORPHIC_21_9, 0.55)
		AudioFX.stop_bgm(0.65)
		await _wait(0.28)
		await _fade_curtain(1.0, 0.60)
	else:
		char_stage.clear_all(0.22)
		await _fade_curtain(1.0, 0.35)
	if not _is_valid(token):
		return

	match entry_point:
		&"scene_0":
			await _run_scene_0_and_1(token, false)
		&"scene_1_crowbar":
			await _run_scene_0_and_1(token, true)
		&"scene_2":
			await _run_scene_2(token)
		&"scene_3":
			await _run_scene_3(token)


func _spawn_thud_callout(txt: String, pos: Vector2, font_sz: int, col: Color, hold: float = 0.85, rot_deg: float = 0.0) -> void:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.position = pos
	lbl.rotation_degrees = rot_deg
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", NoirFonts.SERIF_ITALIC if txt.begins_with("*") and txt.to_lower() == txt else NoirFonts.DISPLAY)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.65, 0.06, 0.08, 0.55))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 3)
	lbl.modulate.a = 0.0
	$CaptionLayer.add_child(lbl)
	_transient_labels.append(lbl)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "modulate:a", 1.0, 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position", pos + Vector2(randf_range(-10, 10), randf_range(-12, -4)), hold + 0.55)
	tw.chain().tween_interval(hold * 0.65)
	tw.chain().tween_property(lbl, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(func() -> void:
		_transient_labels.erase(lbl)
		if is_instance_valid(lbl):
			lbl.queue_free()
	)


# ---------------- SCENE 0 & SCENE 1: COLD OPEN + CONCUSSED ALLEY BRAWL ----------------
func _run_scene_0_and_1(token: int, jump_to_crowbar: bool) -> void:
	GameState.current_scene_label = "SCENE 01 // THE ALLEYWAY"
	GameState.in_combat = true
	GameState.stress_level = 1.0
	impact_vfx.set_morning_dust(false)
	impact_vfx.set_cigarette_smoke(false)
	_set_bg("BG_01_ALLEYWAY_EMPTY")
	_set_living_mode(1)
	_set_letterbox(letterbox.Mode.ANAMORPHIC_21_9, 0.3)

	if not jump_to_crowbar:
		# === SCENE 0 — COLD OPEN: PROLONGED SCATTERED *THUD* SEQUENCE OVER PITCH BLACK ===
		AudioFX.stop_bgm(0.4)
		AudioFX.play_ambient("light-rain-loop", 0.8)
		weather_fx.set_rain_intensity(0.0, 0.0)
		post_fx.set_mode(post_fx.Mode.NONE)

		await _wait(0.8)
		if not _is_valid(token):
			return

		var thud_beats: Array[Dictionary] = [
			{"txt": "*thud...*", "pos": Vector2(280, 270), "sz": 38, "col": Color(0.76, 0.76, 0.80, 0.86), "sfx": &"hit_heavy", "vol": -9.0, "pitch": 0.66, "rot": -2.5, "wait": 1.25},
			{"txt": "*THUD.*", "pos": Vector2(1220, 680), "sz": 48, "col": Color(0.88, 0.84, 0.82, 0.92), "sfx": &"hit_heavy", "vol": -6.0, "pitch": 0.72, "rot": 2.0, "wait": 1.15},
			{"txt": "*thump...*", "pos": Vector2(440, 640), "sz": 42, "col": Color(0.78, 0.74, 0.74, 0.88), "sfx": &"player_hurt", "vol": -6.5, "pitch": 0.76, "rot": -1.8, "wait": 1.05},
			{"txt": "*THUD — CRUNCH*", "pos": Vector2(1040, 260), "sz": 54, "col": Color("#E54848"), "sfx": &"hit_heavy", "vol": -2.5, "pitch": 0.84, "rot": 3.0, "wait": 1.00},
			{"txt": "*CRACK.*", "pos": Vector2(780, 480), "sz": 68, "col": Color("#FF5252"), "sfx": &"hit_crit", "vol": -1.5, "pitch": 0.90, "rot": -2.2, "wait": 1.15},
		]
		for tb in thud_beats:
			AudioFX.play(tb["sfx"], tb["vol"], tb["pitch"])
			_spawn_thud_callout(tb["txt"], tb["pos"], tb["sz"], tb["col"], 0.90, tb["rot"])
			await _wait(tb["wait"])
			if not _is_valid(token):
				return

		await _wait(0.45)
		if not _is_valid(token):
			return

		# Unhurried A24 editorial blackout quote (4.8s readable film pacing)
		await _show_center_quote("\"Some nights don't break you.\nThey just show you what was already shattered.\"", 1.2, 3.6, 0.9)
		if not _is_valid(token):
			return

		# Hard audio drop -> Tinnitus Spike -> Violent smash-cut!
		AudioFX.stop_ambient(0.05)
		AudioFX.play_tinnitus()
		await _wait(0.42)
		if not _is_valid(token):
			return

		# === BEAT 1.0 — THE BLINK-CUT BRAWL (VISCERAL SOUND-SYNCED STROBE SEQUENCE) ===
		AudioFX.play_bgm("bgm_alley_fight_1", 0.3)
		AudioFX.play_ambient("light-rain-loop", 0.3)
		weather_fx.set_rain_intensity(1.0, 0.0)
		black_curtain.color.a = 0.0
		camera_rig.set_profile(camera_rig.Profile.HANDHELD_ALERT)

		var blink_cgs: Array[Dictionary] = [
			{"cg": "CG_01A_BLINK_ELBOW", "sfx": &"hit_heavy", "pos": Vector2(1180, 480)},
			{"cg": "cg_alley_fight", "sfx": &"hit_crit", "pos": Vector2(1420, 390)},
			{"cg": "cg_alley_fight_2", "sfx": &"player_hurt", "pos": Vector2(960, 520)},
		]
		for b in blink_cgs:
			post_fx.set_concussed_params(0.92, 1.0, 0.54, 0.0, 0.0)
			_set_cg(b["cg"], 0.0)
			AudioFX.play(b["sfx"], 1.0, randf_range(0.92, 1.05))
			camera_rig.shake_heavy()
			impact_vfx.spawn_brutal_impact(b["pos"], COL_RED, true)
			blood_overlay.splash_blood(b["pos"], 14, true)
			# Eyelid forces open for 0.68s
			post_fx.set_concussed_params(0.88, 0.56, 0.50, 0.0, 0.14)
			await _wait(0.68)
			if not _is_valid(token):
				return
			# Eyelid slams shut to black for 0.25s
			post_fx.set_concussed_params(0.92, 1.0, 0.54, 0.0, 0.10)
			await _wait(0.25)
			if not _is_valid(token):
				return

		# Vision partially clears — catch movement behind Red's left shoulder
		_set_cg("cg_alley_fight", 0.0)
		post_fx.set_concussed_params(0.35, 0.36, 0.26, 0.0, 0.45)
		await _wait(0.55)
		if not _is_valid(token):
			return

	# === BEAT 1.1 — LETHAL QTE: THE CROWBAR AMBUSH ===
	GameState.checkpoint_id = &"scene_1_crowbar"
	GameState.in_combat = true
	GameState.stress_level = 1.0
	AudioFX.play_bgm("bgm_alley_fight_1", 0.4)
	AudioFX.play_ambient("light-rain-loop", 0.4)
	weather_fx.set_rain_intensity(1.0, 0.0)
	_set_cg("cg_alley_fight", 0.0)
	black_curtain.color.a = 0.0
	post_fx.set_concussed_params(0.32, 0.34, 0.24, 0.0, 0.0)

	# Rapid rack-zoom past Red's shoulder + metallic scrape + time-slow (0.35)
	camera_rig.set_profile(camera_rig.Profile.PUSH_IN)
	AudioFX.play_metal_scrape()
	await _wait(0.35)
	if not _is_valid(token):
		return

	Engine.time_scale = 0.35
	var lethal_res: Dictionary = await _await_combat_beat(func() -> void:
		combat_hud.start_lethal_qte(Vector2(660.0, 520.0), "DODGE BEHIND YOU!", 1.35)
	)
	Engine.time_scale = 1.0
	if not _is_valid(token):
		return

	if lethal_res["outcome"] == &"fail":
		# DRASTIC GAME OVER (Exact match to UI_GAME_OVER.png)
		GameState.in_combat = false
		AudioFX.stop_bgm(0.02)
		AudioFX.play_hit_crit()
		AudioFX.play_player_hurt()
		AudioFX.play_tinnitus()
		blood_overlay.splash_edge_damage(true)
		flash_rect.color = Color(0.95, 0.14, 0.14, 0.90)
		var ftw: Tween = create_tween()
		ftw.tween_property(flash_rect, "color:a", 0.0, 0.22)
		black_curtain.color.a = 1.0
		post_fx.set_mode(post_fx.Mode.NONE)
		weather_fx.set_rain_intensity(0.0, 0.0)
		AudioFX.play_ambient("light-rain-loop", 0.2)
		await _wait(1.5)
		if not _is_valid(token):
			return
		blood_overlay.clear_blood()
		pause_menu.set_pause_allowed(false)
		game_over.show_game_over("SIGNAL LOST // BEAT 1.1", "You never hear the blow that finishes you.\nOnly the rain after.")
		return

	# SUCCESS — DRUNKEN_BLUR snaps to 0.0 (Pure Adrenaline Clarity) + Crowbar Parry Video!
	AudioFX.play_parry()
	post_fx.set_mode(post_fx.Mode.ADRENALINE_NOIR)
	impact_vfx.spawn_parry_flash(Vector2(960.0, 480.0))
	camera_rig.set_profile(camera_rig.Profile.SHOCKWAVE_IMPACT)
	camera_rig.punch_recoil(Vector2(-0.8, -0.4), 26.0)
	camera_rig.shake_heavy()
	camera_rig.trigger_hit_stop(0.085, flash_rect, Color(1.0, 0.90, 0.65, 0.72))
	combat_hud.show_action_badge("SLIP & PARRY", "COUNTER OPEN", "COMBO x1 // OPENING")

	await video_player.play_video("vid_01b_crowbar_parry_done", true, false)
	if not _is_valid(token):
		return

	# === BEAT 1.2 — INTERACTIVE ACTION: COUNTER ASSAULT ===
	AudioFX.play_bgm("bgm_alley_fight_2", 0.45)
	_set_letterbox(letterbox.Mode.CINEMA, 0.35)
	combat_hud.start_encounter("CROWBAR FLANKER", "2v1 WET ALLEY", 100, true)
	camera_rig.set_profile(camera_rig.Profile.DUTCH_TENSION)

	await _say("", "Iron whistles past his temple. He doesn't step back — he steps inside the swing.")
	if not _is_valid(token):
		return

	var b2: Dictionary = await _await_combat_beat(func() -> void:
		combat_hud.start_precision_strike(Vector2(1380.0, 490.0), "PARRY & COUNTER", 1.30)
	)
	if not _is_valid(token):
		return

	_play_impact_fx(b2["outcome"], b2["pos"], "BONE CRACKED", "HEAVY CROSS", "CLIPPED")
	if b2["outcome"] == &"perfect":
		_set_letterbox(letterbox.Mode.ANAMORPHIC_21_9, 0.25)
		await video_player.play_video("vid_01a_jaw_counter_21_9", true, false)
		_set_letterbox(letterbox.Mode.CINEMA, 0.3)
	else:
		await _wait(0.75)
	if not _is_valid(token):
		return

	# === BEAT 1.3 — INTERACTIVE TIMED FIGHT CHOICE (3.5s Side-by-Side Skewed Cards) ===
	video_player.clear_video(0.2)
	_set_cg("cg_alley_fight_2", 0.2)
	camera_rig.set_profile(camera_rig.Profile.DUTCH_TENSION)

	var fight_choices: Array[Dictionary] = [
		{
			"text": "Slam his head into the steel dumpster",
			"tone": GameState.ChoiceTone.BRUTAL,
			"stat": &"brutality",
			"finisher": "dumpster",
			"video": "vid_01c_dumpster_slam_21_9",
			"cg": "CG_01E_FINISHER_DUMPSTER",
			"stamp": "STEEL IMPACT",
			"line": "Steel rings out like a gunshot. He folds dead-weight into the gutter.",
		},
		{
			"text": "Sweep his legs and stomp his knee",
			"tone": GameState.ChoiceTone.DIRTY,
			"stat": &"cold",
			"finisher": "knee",
			"video": "vid_01d_knee_stomp_21_9",
			"cg": "CG_01F_FINISHER_KNEE",
			"stamp": "KNEE SNAPPED",
			"line": "A wet snap echoes off the brick. He isn't chasing anyone tonight.",
		},
	]
	var c_res: Dictionary = await _ask_choice(
		fight_choices,
		3.5,
		"END THE FIGHT // DECIDE NOW",
		true,
		"He's leaning on the dumpster, gasping for breath. The second thug is closing in fast. No time to think."
	)
	if not _is_valid(token):
		return

	if c_res["timed_out"]:
		GameState.set_flag(&"alley_finisher", "failed")
		combat_hud.apply_external_damage(0, 24, false)
		_play_impact_fx(&"fail", Vector2(960, 520), "", "", "TOO SLOW")
		await _wait(0.75)
		await _say("", "Half a second too slow — the iron clips his brow, splitting skin.")
	else:
		var pick: Dictionary = c_res["data"]
		GameState.modify_stat(pick["stat"], 1)
		GameState.set_flag(&"alley_finisher", pick["finisher"])
		combat_hud.apply_external_damage(38, 0, true)
		_play_impact_fx(&"perfect", Vector2(1240, 520), pick["stamp"], "", "")
		_set_letterbox(letterbox.Mode.ANAMORPHIC_21_9, 0.25)
		await video_player.play_video(pick["video"], false, false)
		_set_cg(pick["cg"], 0.0)
		blood_overlay.splash_blood(Vector2(1180, 500), 18, true)
		_set_letterbox(letterbox.Mode.CINEMA, 0.3)
		await _say("", pick["line"])
	if not _is_valid(token):
		return

	# === BEAT 1.4 — FINAL GRAPPLE CLASH ===
	var b4: Dictionary = await _await_combat_beat(func() -> void:
		combat_hud.start_grapple_clash(Vector2(960.0, 510.0), "WRENCH THE CROWBAR LOOSE", 3.2, 0.21)
	)
	if not _is_valid(token):
		return

	if b4["outcome"] != &"fail":
		combat_hud.apply_external_damage(100, 0, true)
		_play_impact_fx(&"perfect", Vector2(960.0, 510.0), "UNBROKEN", "", "")
	else:
		_play_impact_fx(&"fail", Vector2(960.0, 510.0), "", "", "THROWN BACK")

	await _wait(0.95)
	combat_hud.end_encounter()
	GameState.in_combat = false
	GameState.stress_level = 0.85
	if not _is_valid(token):
		return

	# Red Close-up CG
	_set_cg("CG_02_RED_CLOSEUP", 0.35)
	camera_rig.set_profile(camera_rig.Profile.PUSH_IN)
	await _say("", "He doesn't speak. He doesn't look like a man surviving an ambush.")
	if not _is_valid(token):
		return
	await _say("", "He looks like a man trying to break something. Or himself.")
	if not _is_valid(token):
		return

	# === BEAT 1.5 — THE STAGGER & VIOLENT HEARTBEAT WALK ===
	dialogue_box.hide_box()
	AudioFX.stop_bgm(1.2)
	_set_cg("CG_02B_ALLEY_WALK_CAR", 0.5)
	post_fx.set_concussed_params(0.18, 0.28, 0.26, 1.0, 0.35)
	camera_rig.set_profile(camera_rig.Profile.HANDHELD_ALERT)

	AudioFX.play_heartbeat()
	# Exact lub-dub timestamps of sfx_heartbeat_fast.wav — screen shakes violently on every thump!
	await _run_violent_heartbeat_beats(token, [0.20, 0.40, 1.05, 1.22, 1.85, 2.05], 0.26)
	if not _is_valid(token):
		return
	AudioFX.play_keys()
	await _wait(0.80)
	if not _is_valid(token):
		return
	AudioFX.play_car_door()
	AudioFX.stop_ambient(0.15)
	await _wait(0.45)
	AudioFX.play_car_ignition()
	await _fade_curtain(1.0, 0.35)
	if not _is_valid(token):
		return

	# === BEAT 1.6 — VIDEO CUTSCENE: RIGHT-HAND DRIVE & BEER ===
	blood_overlay.clear_blood()
	_hide_cg()
	post_fx.set_mode(post_fx.Mode.CINEMATIC_ALLEY)
	weather_fx.set_rain_intensity(0.0, 0.0)
	_set_letterbox(letterbox.Mode.ANAMORPHIC_21_9, 0.35)
	black_curtain.color.a = 0.0
	AudioFX.play_ambient("driving-in-the-rain", 0.4)

	await video_player.play_video("vid_02_rhd_driving_beer", true, false)
	if not _is_valid(token):
		return

	# Smooth dissolve into Scene 2
	await _fade_curtain(1.0, 0.65)
	video_player.stop_immediately()
	AudioFX.stop_ambient(0.6)
	if not _is_valid(token):
		return

	await _run_scene_2(token)


# ---------------- SCENE 2: THE HILLTOP (THE QUIET AFTER THE BREAK) ----------------
func _run_scene_2(token: int) -> void:
	GameState.current_scene_label = "SCENE 02 // THE HILLTOP"
	GameState.checkpoint_id = &"scene_2"
	GameState.in_combat = false
	GameState.stress_level = 0.42
	impact_vfx.set_morning_dust(false)
	impact_vfx.set_cigarette_smoke(false)
	blood_overlay.clear_blood()
	_set_bg("BG_02_HILLTOP_RIDGE")
	_set_living_mode(2)
	_set_letterbox(letterbox.Mode.ANAMORPHIC_21_9, 0.4)
	post_fx.set_mode(post_fx.Mode.CINEMATIC_RIDGE)
	weather_fx.set_rain_intensity(0.0, 0.0)

	# === BEAT 2.0 — VIDEO CUTSCENE: DRIVING ONTO THE RIDGE (No rain sound!) ===
	AudioFX.stop_ambient(0.15)
	AudioFX.play_bgm("bgm_ridge_quiet", 1.2)
	black_curtain.color.a = 0.0
	await video_player.play_video("vid_03_ridge_arrival", true, false)
	if not _is_valid(token):
		return

	# === BEAT 2.1 — DAMP & BEAT UP UNDER THE MOON ===
	_set_cg("CG_03A_RED_CAR_HOOD_MOON_HOLD_BEER", 0.0)
	video_player.clear_video(0.45)
	weather_fx.set_rain_intensity(0.0, 0.0)
	camera_rig.set_profile(camera_rig.Profile.ROMANCE_DRIFT)
	_set_letterbox(letterbox.Mode.CINEMA, 0.55)

	await _say("", "Damp wool clings to his ribs. Grit and watered-down blood dry across his knuckles.")
	if not _is_valid(token):
		return
	await _say("", "Above the ridge, the clouds finally tear open.")
	if not _is_valid(token):
		return

	_set_cg("CG_03A_RED_CAR_HOOD_MOON_DRINK_BEER", 0.45)
	# No speaker name revealed before Scene 3 Identity Check — raw italicized inner voice!
	await _say("", "Every damn time I think I hit rock bottom... the floor caves in another ten feet.", COL_RED, true)
	if not _is_valid(token):
		return
	await _say("", "Keep swinging. Keep bleeding like a stray dog. And the shit in my skull still won't shut the hell up.", COL_RED, true)
	if not _is_valid(token):
		return

	# Un-timed Quiet Micro-Choice
	var quiet_opts: Array[Dictionary] = [
		{"text": "Should've let that bastard crack my skull open.", "tone": GameState.ChoiceTone.COLD, "stat": &"cold"},
		{"text": "Just give me five fucking quiet minutes.", "tone": GameState.ChoiceTone.CALM, "stat": &"calm"},
	]
	var q_res: Dictionary = await _ask_choice(quiet_opts, 0.0, "", false, "", true)
	if not _is_valid(token):
		return
	GameState.modify_stat(q_res["data"]["stat"], 1)

	# === BEAT 2.2 — THE BREAK (CATHARTIC SHOUT) ===
	dialogue_box.hide_box()
	AudioFX.stop_bgm(0.35)
	await _wait(0.4)
	if not _is_valid(token):
		return

	_set_cg("CG_03C_RED_SHOUT", 0.14)
	AudioFX.play_red_shout()
	camera_rig.set_profile(camera_rig.Profile.SHOCKWAVE_IMPACT)
	camera_rig.add_trauma(0.55)
	await _wait(1.4)
	if not _is_valid(token):
		return

	await _say("", "His voice tears out across the ridge — swallowed whole by the dark valley below.")
	if not _is_valid(token):
		return
	await _say("", "Then his lungs empty. The stars smear into white streaks.")
	if not _is_valid(token):
		return

	dialogue_box.hide_box()
	AudioFX.play_heartbeat()
	post_fx.set_concussed_params(0.32, 0.45, 0.34, 1.0, 0.3)
	camera_rig.set_profile(camera_rig.Profile.PUSH_IN)
	# Fade to black concurrently while violent heartbeat shakes pound the camera!
	var b_tw: Tween = create_tween()
	b_tw.tween_property(black_curtain, "color:a", 1.0, 2.25).set_trans(Tween.TRANS_SINE)
	await _run_violent_heartbeat_beats(token, [0.20, 0.40, 1.05, 1.22, 1.85, 2.05], 0.30)
	if not _is_valid(token):
		return
	black_curtain.color.a = 1.0

	# === INTERLUDE — MINIMAL BRICK-TEXTURED CREDITS (A Blackglass Studio Presentation -> Created, Directed by Bismaya) ===
	_hide_cg()
	post_fx.set_mode(post_fx.Mode.NONE)
	camera_rig.set_profile(camera_rig.Profile.NEUTRAL)
	await _wait(0.45)
	if not _is_valid(token):
		return
	await caption.show_brick_credit("A BLACKGLASS STUDIO PRESENTATION", 64, 2.2, Color(0.95, 0.92, 0.88, 1.0))
	if not _is_valid(token):
		return
	await _wait(0.45)
	if not _is_valid(token):
		return
	AudioFX.play_ambient("morning-birds", 2.0)
	await caption.show_brick_credit("CREATED, DIRECTED BY BISMAYA", 64, 2.2, Color(0.96, 0.90, 0.82, 1.0))
	if not _is_valid(token):
		return
	await _wait(0.25)
	if not _is_valid(token):
		return

	await _run_scene_3(token)


# ---------------- SCENE 3: THE MORNING AFTER (STUDENT APARTMENT) ----------------
func _run_scene_3(token: int) -> void:
	GameState.current_scene_label = "SCENE 03 // THE MORNING AFTER"
	GameState.checkpoint_id = &"scene_3"
	GameState.in_combat = false
	GameState.stress_level = 0.08
	blood_overlay.clear_blood()
	_set_bg("BG_03_APARTMENT_BEDROOM")
	_set_cg("CG_04A_MORNING_SLEEPING", 0.0)
	_set_living_mode(3)
	weather_fx.set_rain_intensity(0.0, 0.0)
	impact_vfx.set_morning_dust(true)
	impact_vfx.set_cigarette_smoke(false)
	# Start softly out-of-focus so the top glassmorphic Scene Intro floats over the blurred CG before racking into sharp focus!
	post_fx.set_mode(post_fx.Mode.SOFT_BLUR)
	camera_rig.set_profile(camera_rig.Profile.NEUTRAL)
	_set_letterbox(letterbox.Mode.CINEMA, 0.5)

	AudioFX.play_bgm("bgm_morning_banter", 1.6)
	AudioFX.play_ambient("morning-birds", 1.0)

	# Reveal softly blurred Morning Bedroom CG beneath top glassmorphic intro banner
	await _fade_curtain(0.0, 0.85)
	if not _is_valid(token):
		return
	await caption.show_top_scene_intro("SCENE 03  //  08:14 AM", "THE MORNING AFTER", "STUDENT APARTMENT", Color("#F0A83A"), 2.1)
	if not _is_valid(token):
		return
	# Smooth cinematic rack-focus from blurred dream-haze into crisp golden morning light!
	post_fx.animate_soft_focus(0.85, 0.0, 0.95, post_fx.Mode.CINEMATIC_MORNING)
	await _wait(0.65)
	if not _is_valid(token):
		return

	await _say("", "He gasps awake — not a jolt, just a dull, aching drag back to consciousness. Dried cuts pull tight across his cheek.")
	if not _is_valid(token):
		return

	# Transition to Bedroom BG + Kabir Enters Right with Smooth Natural Blinking & Breathing!
	_hide_cg()
	AudioFX.play_ui_confirm()
	char_stage.show_character(&"right", "SPR_KABIR_AMUSED", 0.40, 0.92)
	char_stage.focus_speaker(&"right")

	await _say("KABIR", "Bad night, huh?", COL_KABIR)
	if not _is_valid(token):
		return
	await _say("???", "...What the actual fuck? How'd I end up back in this dump?", COL_RED)
	if not _is_valid(token):
		return
	await _say("KABIR", "You didn't answer your phone. Asked a few guys near the old ridge road — one pointed me up the hill.", COL_KABIR)
	if not _is_valid(token):
		return

	char_stage.set_expression(&"right", "SPR_KABIR_SERIOUS")
	# Keep dialogue visible beneath normal choices (EXACT match to UI_NORMAL_CHOICE_DIALOGUE.png!)
	dialogue_box.show_line("KABIR", "You were half-slumped off the hood of your car. Had to drag your dead weight back myself.", COL_KABIR)
	await _wait(0.75)
	if not _is_valid(token):
		return

	# === BEAT 3.1 — NORMAL 3-WAY BANTER CHOICE (Raw, Abrasive, Street Slang!) ===
	var banter_opts: Array[Dictionary] = [
		{
			"text": "Chill out, mother hen. Gravity would've finished the job cleaner than those alley rats.",
			"tone": GameState.ChoiceTone.SARCASTIC,
			"stat": &"sarcasm",
			"red_expr": "SPR_RED_BARE_SARCASTIC",
			"reply": "Yeah, hilarious. Next time go bleed all over somebody else's upholstery.",
		},
		{
			"text": "Nobody asked you to play hero. Should've left my ass on that cliff.",
			"tone": GameState.ChoiceTone.COLD,
			"stat": &"cold",
			"red_expr": "SPR_RED_BARE_COLD",
			"reply": "Keep talking shit, man. Somebody has to keep you breathing.",
		},
		{
			"text": "Shut up and pass the damn tea. Feels like someone took a brick to my skull.",
			"tone": GameState.ChoiceTone.DEFLECT,
			"stat": &"cold",
			"red_expr": "SPR_RED_BARE_TIRED",
			"reply": "Drink it hot. You look like you walked out of a car wreck.",
		},
	]
	var b_res: Dictionary = await _ask_choice(banter_opts, 0.0, "", false, "", true)
	if not _is_valid(token):
		return
	var b_pick: Dictionary = b_res["data"]
	GameState.modify_stat(b_pick["stat"], 1)
	var red_opening_expr: String = b_pick.get("red_expr", "SPR_RED_BARE_TIRED")
	await _say("KABIR", b_pick["reply"], COL_KABIR)
	if not _is_valid(token):
		return

	# === BEAT 3.2 — IDENTITY CHECK (UI_NAME_PROMPT_MODAL.png) ===
	char_stage.set_expression(&"right", "SPR_KABIR_CONCERNED")
	await _say("KABIR", "You took a nasty hit. Tell me you didn't scramble your brains completely — you still remember your own name, right?", COL_KABIR)
	if not _is_valid(token):
		return

	dialogue_box.hide_box()
	name_modal.open_prompt(GameState.player_name)
	await name_modal.name_confirmed
	if not _is_valid(token):
		return

	var pname: String = GameState.player_name
	char_stage.show_character(&"left", red_opening_expr, 0.35, 0.92)
	char_stage.focus_speaker(&"left")
	await _say(pname, "Ha-ha, real fucking comedian. It's %s, asshole." % pname, COL_RED)
	if not _is_valid(token):
		return

	char_stage.set_expression(&"right", "SPR_KABIR_AMUSED")
	char_stage.focus_speaker(&"right")
	await _say("KABIR", "Good. Because looking at you right now, I wasn't sure who I dragged off that hill.", COL_KABIR)
	if not _is_valid(token):
		return

	# === BEAT 3.3 — THE CALL (INCITING HOOK) ===
	char_stage.set_expression(&"right", "SPR_KABIR_HESITANT")
	await _say("KABIR", "Look... I didn't want to drop this on you while you look like a train wreck, but they called me twice this morning. Your parents want to meet you. Especially your father.", COL_KABIR)
	if not _is_valid(token):
		return

	# Zippo Lighter Flick -> Red lights cigarette -> Morning Window Smoke CG + silky smoke on exact ember tip!
	AudioFX.play_lighter()
	char_stage.set_expression(&"left", "SPR_RED_BARE_CIGAR")
	char_stage.focus_speaker(&"left")
	await _wait(0.45)
	char_stage.clear_all(0.4)
	_set_cg("CG_04B_MORNING_WINDOW_SMOKE", 0.5)
	impact_vfx.set_cigarette_smoke(true, Vector2(908.0, 368.0))
	camera_rig.set_profile(camera_rig.Profile.PUSH_IN)
	await _say(pname, "\"Want to meet me\"? Fuck off. Tell that bastard there's nothing left to say.", COL_RED)
	if not _is_valid(token):
		return

	# === BEAT 3.4 — CLOSING CHOICE ===
	var close_opts: Array[Dictionary] = [
		{
			"text": "Tell 'em I'll show up after uni. Got bullshit classes to sit through anyway.",
			"tone": GameState.ChoiceTone.COLD,
			"stat": &"cold",
			"line": "Tell 'em I'll drag myself over after uni. Got bullshit classes to sit through anyway.",
		},
		{
			"text": "Tell the old prick to crawl down here and look at the wreck he made.",
			"tone": GameState.ChoiceTone.BRUTAL,
			"stat": &"brutality",
			"line": "Tell the old prick if he wants a meeting, he can crawl down here and look at the fucking mess he made.",
		},
	]
	var cl_res: Dictionary = await _ask_choice(close_opts, 0.0, "", false, "", true)
	if not _is_valid(token):
		return
	var cl_pick: Dictionary = cl_res["data"]
	GameState.modify_stat(cl_pick["stat"], 1)
	await _say(pname, cl_pick["line"], COL_RED)
	if not _is_valid(token):
		return

	# === BEAT 3.5 — TITLE CARD FINALE & LAST CREDIT THEME ===
	dialogue_box.hide_box()
	impact_vfx.set_cigarette_smoke(false)
	AudioFX.stop_ambient(1.0)
	AudioFX.play_bgm("Main-Menu-Theme", 2.2)
	await _fade_curtain(1.0, 1.0)
	if not _is_valid(token):
		return

	AudioFX.play_lightning()
	var summary: String = "BRUTALITY %d%%  •  COLD %d%%  •  SARCASM %d%%  •  CALM %d%%  •  INJURY %d%%" % [
		GameState.get_stat_percent(&"brutality"),
		GameState.get_stat_percent(&"cold"),
		GameState.get_stat_percent(&"sarcasm"),
		GameState.get_stat_percent(&"calm"),
		GameState.get_stat_percent(&"injury"),
	]
	await caption.show_film_card("THE LIGHT AFTER THE BREAK", summary, caption.Style.CINEMATIC, 3.4, "PROLOGUE COMPLETE")
	if not _is_valid(token):
		return

	# === PROLOGUE END / CREDIT SCREEN: Blackglass Studio Logo + In Development + Support Links ===
	pause_menu.set_pause_allowed(false)
	prologue_end.open_screen(summary)


# ====================================================================
# BONUS ACTION MODE: REPLAYABLE 5-BEAT ALLEY BRAWL (FROM CHAPTERS)
# ====================================================================
func _start_brawl_mode() -> void:
	_run_token += 1
	var token: int = _run_token
	Engine.time_scale = 1.0
	GameState.current_scene_label = "ACTION // ALLEY BRAWL"
	GameState.in_combat = true
	GameState.stress_level = 1.0
	GameState.reset_run_stats()
	_brawl_perfects = 0
	_brawl_hits_taken = 0

	pause_menu.set_pause_allowed(true)
	title_screen.close_title(0.42)
	char_stage.clear_all(0.35)
	camera_rig.set_profile(camera_rig.Profile.PUSH_IN)
	weather_fx.trigger_lightning()
	post_fx.trigger_glitch_burst(0.65, 0.35, Color(0.92, 0.20, 0.20, 1.0))
	await _fade_curtain(1.0, 0.45)
	if not _is_valid(token):
		return
	blood_overlay.clear_blood()
	_set_cg("cg_alley_fight", 0.0)
	_set_living_mode(1)
	impact_vfx.set_morning_dust(false)
	impact_vfx.set_cigarette_smoke(false)
	weather_fx.set_rain_intensity(1.0, 0.25)
	post_fx.set_mode(post_fx.Mode.ADRENALINE_NOIR)
	_set_letterbox(letterbox.Mode.CINEMA, 0.3)
	camera_rig.set_profile(camera_rig.Profile.HANDHELD_ALERT)
	AudioFX.play_bgm("bgm_alley_fight_2", 0.4)
	AudioFX.play_ambient("light-rain-loop", 0.3)
	AudioFX.play_lightning()
	weather_fx.trigger_lightning()
	await _fade_curtain(0.0, 0.25)

	await caption.show_film_card("ALLEY BRAWL", "NO MERCY  •  5-BEAT GAUNTLET", caption.Style.BRUTAL, 1.4, "ACTION MODE")
	if not _is_valid(token):
		return

	combat_hud.start_encounter("CROWBAR FLANKER", "2v1 WET ALLEY", 140, true)
	await _wait(0.3)

	var r1: Dictionary = await _await_combat_beat(func() -> void:
		combat_hud.start_precision_strike(Vector2(1420.0, 460.0), "PARRY & HOOK", 1.25)
	)
	if not _is_valid(token):
		return
	_play_impact_fx(r1["outcome"], r1["pos"], "JAW SHATTERED", "CLEAN HOOK", "COUNTERED")
	await _wait(0.75)

	var r2: Dictionary = await _await_combat_beat(func() -> void:
		combat_hud.start_directional_parry(-1, "CROWBAR LEFT", 1.25)
	)
	if not _is_valid(token):
		return
	if r2["outcome"] != &"fail":
		AudioFX.play_parry()
		impact_vfx.spawn_parry_flash(Vector2(620.0, 520.0))
		combat_hud.show_action_badge("SLIP & PARRY", "COUNTER OPEN", "COMBO x%d" % maxi(1, combat_hud.combo_count))
		_brawl_perfects += 1
	else:
		_play_impact_fx(&"fail", Vector2(620.0, 520.0), "", "", "BLINDSIDED")
	await _wait(0.7)

	var opts: Array[Dictionary] = [
		{"text": "Slam his head into the steel dumpster", "tone": GameState.ChoiceTone.BRUTAL, "stat": &"brutality", "video": "vid_01c_dumpster_slam_21_9"},
		{"text": "Sweep his legs and stomp his knee", "tone": GameState.ChoiceTone.DIRTY, "stat": &"cold", "video": "vid_01d_knee_stomp_21_9"},
	]
	var c3: Dictionary = await _ask_choice(opts, 3.5, "END THE FIGHT // DECIDE NOW", true, "Both thugs are closing in — pick your finisher fast.")
	if not _is_valid(token):
		return
	if c3["timed_out"]:
		combat_hud.apply_external_damage(0, 22, false)
		_play_impact_fx(&"fail", Vector2(960, 520), "", "", "HESITATED")
	else:
		var pd: Dictionary = c3["data"]
		GameState.modify_stat(pd["stat"], 1)
		combat_hud.apply_external_damage(50, 0, true)
		_play_impact_fx(&"perfect", Vector2(1260, 480), "BRUTAL FINISHER", "", "")
		await video_player.play_video(pd["video"], false, false)
	await _wait(0.6)

	var r4: Dictionary = await _await_combat_beat(func() -> void:
		combat_hud.start_grapple_clash(Vector2(960.0, 510.0), "BREAK THE LEADER", 3.1, 0.24)
	)
	if not _is_valid(token):
		return
	if r4["outcome"] != &"fail":
		combat_hud.apply_external_damage(140, 0, true)
		_play_impact_fx(&"perfect", Vector2(960.0, 510.0), "BRAWL CLEARED", "", "")
	else:
		_play_impact_fx(&"fail", Vector2(960.0, 510.0), "", "", "KNOCKED DOWN")

	await _wait(0.9)
	combat_hud.end_encounter()
	GameState.in_combat = false

	var rank: String = "S // UNBROKEN" if _brawl_hits_taken == 0 else ("A // BRUTAL" if _brawl_hits_taken == 1 else "B // STILL STANDING")
	await caption.show_film_card(rank, "PERFECTS: %d  •  HITS TAKEN: %d" % [_brawl_perfects, _brawl_hits_taken], caption.Style.CINEMATIC, 2.6, "ALLEY BRAWL RESULT")
	if not _is_valid(token):
		return
	_enter_title_screen()
