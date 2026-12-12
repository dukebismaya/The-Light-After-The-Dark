extends Node2D

# Dept offsets for 2.5D plane
const BG_OFFSET: Vector2 = Vector2(-16.0, -8.0)
const CG_OFFSET: Vector2 = Vector2(-14.0, -7.0)
const CHAR_OFFSET: Vector2 = Vector2(12.0, 5.0)
const FG_OFFSET: Vector2 = Vector2(26.0, 12.0)

# Damping speed (~0.16 lerp factor per frame @ 60fps)
const SMOOTH_SPEED: float = 10.5

@onready var bg_plane: Node2D = $BackgroundPlane
@onready var cg_plane: Node2D = $CGPlane
@onready var char_plane: Node2D = $CharacterPlane
@onready var fg_plane: Node2D = $ForegroundFXPlane

var _current_ratio: Vector2 = Vector2.ZERO;

func _ready() -> void:
	GameState.fx_toggled.connect(_on_fx_toggled)
	set_parallax_enabled(GameState.is_parallax_active())


func _on_fx_toggled(_enabled: bool) -> void:
	set_parallax_enabled(GameState.is_parallax_active())

func _process(delta: float) -> void:
	var viewport_size : Vector2 = get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var target_ratio: Vector2 = (mouse_pos/viewport_size) * 2.0 - Vector2.ONE
	
	var weight: float = 1.0 - exp(-SMOOTH_SPEED*delta)
	_current_ratio = _current_ratio.lerp(target_ratio, weight)
	
	bg_plane.position = _current_ratio*BG_OFFSET
	cg_plane.position = _current_ratio*CG_OFFSET
	char_plane.position = _current_ratio*CHAR_OFFSET
	fg_plane.position = _current_ratio*FG_OFFSET
	
	
func set_parallax_enabled(enabled: bool)->void:
	set_process(enabled)
	if not enabled:
		_current_ratio = Vector2.ZERO
		bg_plane.position = Vector2.ZERO
		cg_plane.position = Vector2.ZERO
		char_plane.position = Vector2.ZERO
		fg_plane.position = Vector2.ZERO
