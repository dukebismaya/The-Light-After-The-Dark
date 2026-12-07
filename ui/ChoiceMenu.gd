extends Control

signal choice_selected(index: int, choice_data: Dictionary)
signal choice_timed_out

const CHOICE_BUTTON_SCENE: PackedScene = preload("res://ui/ChoiceButton.tscn")

@onready var timer_bar: ProgressBar = $CenterStack/TimerBar
@onready var button_list: VBoxContainer = $CenterStack/ButtonList

var _active_choices: Array[Dictionary] = []
var _timer_tween: Tween
var _is_open: bool = false


func _ready() -> void:
	close_menu()


func show_choices(choices: Array[Dictionary], time_limit: float = 0.0) -> void:
	_clear_buttons()
	_active_choices = choices
	_is_open = true
	visible = true

	for i in range(choices.size()):
		var data: Dictionary = choices[i]
		var btn: Button = CHOICE_BUTTON_SCENE.instantiate() as Button
		button_list.add_child(btn)
		btn.setup(i, data.get("text", "..."), data.get("tone", GameState.ChoiceTone.COLD))
		btn.picked.connect(_on_button_picked)

	if _timer_tween != null and _timer_tween.is_running():
		_timer_tween.kill()

	if time_limit > 0.0:
		timer_bar.visible = true
		timer_bar.min_value = 0.0
		timer_bar.max_value = 100.0
		timer_bar.value = 100.0

		_timer_tween = create_tween()
		_timer_tween.tween_property(timer_bar, "value", 0.0, time_limit)
		_timer_tween.finished.connect(_on_timeout)
	else:
		timer_bar.visible = false


func close_menu() -> void:
	if _timer_tween != null and _timer_tween.is_running():
		_timer_tween.kill()
	_is_open = false
	visible = false
	_clear_buttons()


func _clear_buttons() -> void:
	for child in button_list.get_children():
		child.queue_free()


func _on_button_picked(index: int) -> void:
	if not _is_open or index < 0 or index >= _active_choices.size():
		return
	var chosen: Dictionary = _active_choices[index]
	close_menu()
	choice_selected.emit(index, chosen)


func _on_timeout() -> void:
	if not _is_open:
		return
	close_menu()
	choice_timed_out.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return

	if event.is_action_pressed("choice_1") and _active_choices.size() >= 1:
		get_viewport().set_input_as_handled()
		_on_button_picked(0)
	elif event.is_action_pressed("choice_2") and _active_choices.size() >= 2:
		get_viewport().set_input_as_handled()
		_on_button_picked(1)
