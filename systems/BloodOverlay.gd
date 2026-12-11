extends Control

## Realistic Organic Comic-Noir Screen Blood Splatter Overlay (Rule 2 Compliant).
## Uses 4 high-detail organic arterial splatter PNGs (ragged splash silhouettes, spray specks,
## thin gravity rivulets — ZERO fake round bubbles!). Sleeps completely when screen is clear.

const SPLAT_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/vfx/blood_splat_1.png"),
	preload("res://assets/art/vfx/blood_splat_2.png"),
	preload("res://assets/art/vfx/blood_splat_3.png"),
	preload("res://assets/art/vfx/blood_splat_4.png"),
]

var _splats: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func splash_blood(origin: Vector2, count: int = 4, heavy: bool = true) -> void:
	if not GameState.enable_fx:
		return
	var num: int = clampi(count / 4 if count > 6 else count, 2, 7)
	for i in range(num):
		var spread: float = 340.0 if heavy else 210.0
		var pos: Vector2 = origin + Vector2(randf_range(-spread, spread), randf_range(-spread * 0.65, spread * 0.65))
		pos.x = clampf(pos.x, 80.0, 1840.0)
		pos.y = clampf(pos.y, 80.0, 1000.0)
		var sc: float = randf_range(0.65, 1.35) if heavy else randf_range(0.42, 0.88)
		_splats.append({
			"tex": SPLAT_TEXTURES[randi() % SPLAT_TEXTURES.size()],
			"pos": pos,
			"scale": sc,
			"rot": randf_range(-0.35, 0.35),
			"slide_speed": randf_range(4.0, 14.0),
			"life": 0.0,
			"max_life": randf_range(3.0, 5.2),
			"alpha": randf_range(0.68, 0.90),
		})

	while _splats.size() > 18:
		_splats.pop_front()
	set_process(true)
	queue_redraw()


func splash_edge_damage(heavy: bool = true) -> void:
	for pt in [
		Vector2(180, 220), Vector2(1740, 240),
		Vector2(210, 860), Vector2(1700, 840),
	]:
		splash_blood(pt, 2 if heavy else 1, heavy)


func clear_blood() -> void:
	_splats.clear()
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	if _splats.is_empty():
		set_process(false)
		return

	var i: int = _splats.size() - 1
	while i >= 0:
		var s: Dictionary = _splats[i]
		s["life"] = float(s["life"]) + delta
		if float(s["life"]) >= float(s["max_life"]):
			_splats.remove_at(i)
		else:
			var p: Vector2 = s["pos"]
			p.y += float(s["slide_speed"]) * delta
			s["pos"] = p
		i -= 1

	queue_redraw()


func _draw() -> void:
	for s in _splats:
		var life: float = float(s["life"])
		var max_life: float = float(s["max_life"])
		var fade_in: float = smoothstep(0.0, 0.06, life)
		var fade_out: float = 1.0 - smoothstep(max_life * 0.55, max_life, life)
		var a: float = float(s["alpha"]) * fade_in * fade_out
		if a <= 0.01:
			continue

		var tex: Texture2D = s["tex"]
		var pos: Vector2 = s["pos"]
		var sc: float = float(s["scale"])
		var rot: float = float(s["rot"])
		var sz: Vector2 = tex.get_size() * sc

		draw_set_transform(pos, rot, Vector2.ONE)
		draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(1.0, 1.0, 1.0, a))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
