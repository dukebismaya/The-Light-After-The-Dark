extends CanvasLayer

enum Mode{
	OFF = 0,
	CINEMA = 52,
	ANAMORPHIC_21_9 = 128
}

@onready var top_bar: ColorRect = $TopBar
@onready var bottom_bar: ColorRect = $BottomBar

var current_mode: Mode = Mode.OFF
var _tween: Tween

func set_mode(mode: Mode, duration: float = 0.45) -> void:
	current_mode = mode
	var target_height: float = float(mode)
	
	if _tween != null and _tween.is_running():
		_tween.kill()
		
	_tween = create_tween().set_parallel(true)
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(top_bar, "offset_bottom", target_height, duration)
	_tween.tween_property(bottom_bar, "offset_top", -target_height, duration)
	
# Temporary test hook: press H / Middle-Click (hide_interface) to cycle bar modes
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hide_interface"):
		match current_mode:
			Mode.OFF:
				set_mode(Mode.CINEMA)
			Mode.CINEMA:
				set_mode(Mode.ANAMORPHIC_21_9)
			Mode.ANAMORPHIC_21_9:
				set_mode(Mode.OFF)
	
	
