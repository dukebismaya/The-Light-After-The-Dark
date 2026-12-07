extends CanvasLayer

@onready var instant_check: CheckButton = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Text & Box/InstantCheck"
@onready var speed_slider: HSlider = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Text & Box/SpeedSlider"
@onready var body_size_slider: HSlider = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Text & Box/BodySizeSlider"
@onready var speaker_size_slider: HSlider = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Text & Box/SpeakerSizeSlider"
@onready var opacity_slider: HSlider = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Text & Box/OpacitySlider"
@onready var width_slider: HSlider = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Text & Box/WidthSlider"
@onready var height_slider: HSlider = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Text & Box/HeightSlider"

@onready var master_fx_check: CheckButton = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Visual FX/MasterFXCheck"
@onready var weather_fx_check: CheckButton = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Visual FX/WeatherFXCheck"
@onready var parallax_fx_check: CheckButton = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Visual FX/ParallaxFXCheck"
@onready var shake_fx_check: CheckButton = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Visual FX/ShakeFXCheck"
@onready var post_fx_check: CheckButton = $"DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/SettingsTabs/Visual FX/PostFXCheck"

@onready var reset_button: Button = $DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/ButtonRow/ResetButton
@onready var resume_button: Button = $DimBackdrop/CenterPanel/MarginContainer/VBoxContainer/ButtonRow/ResumeButton


func _ready() -> void:
	visible = false
	_configure_slider_ranges()
	_sync_controls_from_state()
	_connect_signals()


func _configure_slider_ranges() -> void:
	speed_slider.min_value = GameState.MIN_TEXT_SPEED
	speed_slider.max_value = GameState.MAX_TEXT_SPEED
	speed_slider.step = 2.0

	body_size_slider.min_value = GameState.MIN_BODY_FONT
	body_size_slider.max_value = GameState.MAX_BODY_FONT
	body_size_slider.step = 1.0

	speaker_size_slider.min_value = GameState.MIN_SPEAKER_FONT
	speaker_size_slider.max_value = GameState.MAX_SPEAKER_FONT
	speaker_size_slider.step = 1.0

	opacity_slider.min_value = GameState.MIN_BOX_ALPHA
	opacity_slider.max_value = GameState.MAX_BOX_ALPHA
	opacity_slider.step = 0.02

	width_slider.min_value = GameState.MIN_BOX_WIDTH
	width_slider.max_value = GameState.MAX_BOX_WIDTH
	width_slider.step = 20.0

	height_slider.min_value = GameState.MIN_BOX_HEIGHT
	height_slider.max_value = GameState.MAX_BOX_HEIGHT
	height_slider.step = 10.0


func _sync_controls_from_state() -> void:
	instant_check.button_pressed = GameState.instant_text
	speed_slider.value = GameState.text_speed
	body_size_slider.value = GameState.body_font_size
	speaker_size_slider.value = GameState.speaker_font_size
	opacity_slider.value = GameState.box_opacity
	width_slider.value = GameState.box_width
	height_slider.value = GameState.box_height

	master_fx_check.button_pressed = GameState.enable_fx
	weather_fx_check.button_pressed = GameState.fx_weather
	parallax_fx_check.button_pressed = GameState.fx_parallax
	shake_fx_check.button_pressed = GameState.fx_camera_shake
	post_fx_check.button_pressed = GameState.fx_post_process


func _connect_signals() -> void:
	instant_check.toggled.connect(func(on: bool) -> void: GameState.instant_text = on)
	speed_slider.value_changed.connect(func(v: float) -> void: GameState.text_speed = v)
	body_size_slider.value_changed.connect(func(v: float) -> void: GameState.body_font_size = int(v))
	speaker_size_slider.value_changed.connect(func(v: float) -> void: GameState.speaker_font_size = int(v))
	opacity_slider.value_changed.connect(func(v: float) -> void: GameState.box_opacity = v)
	width_slider.value_changed.connect(func(v: float) -> void: GameState.box_width = v)
	height_slider.value_changed.connect(func(v: float) -> void: GameState.box_height = v)

	master_fx_check.toggled.connect(func(on: bool) -> void: GameState.enable_fx = on)
	weather_fx_check.toggled.connect(func(on: bool) -> void: GameState.fx_weather = on)
	parallax_fx_check.toggled.connect(func(on: bool) -> void: GameState.fx_parallax = on)
	shake_fx_check.toggled.connect(func(on: bool) -> void: GameState.fx_camera_shake = on)
	post_fx_check.toggled.connect(func(on: bool) -> void: GameState.fx_post_process = on)

	reset_button.pressed.connect(_on_reset_pressed)
	resume_button.pressed.connect(close_pause)


func _on_reset_pressed() -> void:
	GameState.reset_ui_defaults()
	_sync_controls_from_state()


func toggle_pause() -> void:
	if visible:
		close_pause()
	else:
		open_pause()


func open_pause() -> void:
	_sync_controls_from_state()
	visible = true
	get_tree().paused = true


func close_pause() -> void:
	visible = false
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	# _input catches pause_menu whether the game is running or paused
	if event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		toggle_pause()
