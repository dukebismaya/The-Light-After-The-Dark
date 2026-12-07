# Copyright 2026 - The Light After the Break
# Project by Bismaya Jyoti Dalei | @dukebismaya

extends Node

@onready var camera_rig: Camera2D = $StageRoot/Camera2D
@onready var weather_fx: ColorRect = $StageRoot/ForegroundFXPlane/WeatherRect
@onready var letterbox: CanvasLayer = $LetterboxLayer
@onready var dialogue_box: Control = $UILayer/DialogueBox
@onready var choice_menu: Control = $UILayer/ChoiceMenu
@onready var flash_rect: ColorRect = $CaptionLayer/FlashRect

enum Step { INTRO, FIGHT_PROMPT, FIGHT_RESULT, END }
var _step: Step = Step.INTRO


func _ready() -> void:
	dialogue_box.advance_requested.connect(_on_advance)
	choice_menu.choice_selected.connect(_on_fight_choice)
	choice_menu.choice_timed_out.connect(_on_fight_timeout)

	letterbox.set_mode(letterbox.Mode.CINEMA, 0.5)
	weather_fx.trigger_lightning()
	dialogue_box.show_line("", "Rain hammers the alley. A shadow lunges out of the dark with a rusted pipe.")


func _on_advance() -> void:
	match _step:
		Step.INTRO:
			_step = Step.FIGHT_PROMPT
			dialogue_box.hide_box()
			camera_rig.set_profile(camera_rig.Profile.DUTCH_TENSION)

			var fight_options: Array[Dictionary] = [
				{
					"text": "Slam his face into the steel dumpster",
					"tone": GameState.ChoiceTone.BRUTAL,
					"stat": &"brutality",
					"result": "Steel rings out like a gunshot. He drops dead-weight into the puddle.",
				},
				{
					"text": "Sweep his legs and stomp his knee",
					"tone": GameState.ChoiceTone.DIRTY,
					"stat": &"cold",
					"result": "A sickening crack echoes off the wet brick. He won't be chasing anyone.",
				},
			]
			choice_menu.show_choices(fight_options, 3.5)

		Step.FIGHT_RESULT:
			_step = Step.END
			camera_rig.set_profile(camera_rig.Profile.NEUTRAL)
			dialogue_box.show_line("???", "Yeah... I didn't think so.")

		Step.END:
			dialogue_box.hide_box()
			letterbox.set_mode(letterbox.Mode.OFF, 0.5)


func _on_fight_choice(_index: int, choice_data: Dictionary) -> void:
	_step = Step.FIGHT_RESULT
	GameState.modify_stat(choice_data["stat"], 1)

	camera_rig.set_profile(camera_rig.Profile.SHOCKWAVE_IMPACT)
	camera_rig.shake_heavy()
	camera_rig.trigger_hit_stop(0.08, flash_rect)
	dialogue_box.show_line("", choice_data["result"])


func _on_fight_timeout() -> void:
	_step = Step.FIGHT_RESULT
	GameState.modify_stat(&"injury", 1)
	GameState.set_flag(&"alley_pipe_hit", true)

	# Red damage flash instead of white impact flash!
	camera_rig.set_profile(camera_rig.Profile.SHOCKWAVE_IMPACT)
	camera_rig.shake_heavy()
	camera_rig.trigger_hit_stop(0.08, flash_rect, Color(0.85, 0.08, 0.08, 0.75))
	dialogue_box.show_line("", "Too slow — the pipe catches Red across the temple, splitting skin.")
