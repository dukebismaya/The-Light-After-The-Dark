extends Node2D

## Brutal Neo-Noir Impact VFX & Silky Atmospheric Particles Manager (Rule 2 Compliant).
## Uses smooth radial soft-puff & bokeh GradientTexture2D sprites (ZERO raw square particles!).
## Cigarette smoke is anchored pixel-accurately to the glowing ember tip in CG_04B_MORNING_WINDOW_SMOKE.

var _dust_particles: CPUParticles2D
var _smoke_particles: CPUParticles2D
var _smoke_tex: Texture2D
var _mote_tex: Texture2D
var _drop_tex: Texture2D


func _ready() -> void:
	_smoke_tex = _make_radial_tex(64, PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.55),
		Color(0.96, 0.97, 0.99, 0.24),
		Color(0.90, 0.92, 0.96, 0.05),
		Color(0.88, 0.90, 0.94, 0.0),
	]), PackedFloat32Array([0.0, 0.35, 0.72, 1.0]))

	_mote_tex = _make_radial_tex(32, PackedColorArray([
		Color(1.0, 0.96, 0.84, 1.0),
		Color(1.0, 0.88, 0.60, 0.55),
		Color(1.0, 0.82, 0.45, 0.0),
	]), PackedFloat32Array([0.0, 0.42, 1.0]))

	_drop_tex = _make_radial_tex(24, PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.85),
		Color(1.0, 1.0, 1.0, 0.0),
	]), PackedFloat32Array([0.0, 0.62, 1.0]))

	_setup_dust_motes()
	_setup_smoke_wisps()
	GameState.fx_toggled.connect(_on_fx_toggled)


func _make_radial_tex(sz: int, colors: PackedColorArray, offsets: PackedFloat32Array) -> GradientTexture2D:
	var g: Gradient = Gradient.new()
	g.colors = colors
	g.offsets = offsets
	var gt: GradientTexture2D = GradientTexture2D.new()
	gt.width = sz
	gt.height = sz
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.gradient = g
	return gt


func _on_fx_toggled(_enabled: bool) -> void:
	if not GameState.is_weather_active():
		if _dust_particles != null:
			_dust_particles.emitting = false
			_dust_particles.visible = false
		if _smoke_particles != null:
			_smoke_particles.emitting = false
			_smoke_particles.visible = false


func _setup_dust_motes() -> void:
	_dust_particles = CPUParticles2D.new()
	_dust_particles.name = "MorningDustMotes"
	_dust_particles.texture = _mote_tex
	_dust_particles.position = Vector2(980.0, 460.0)
	_dust_particles.emitting = false
	_dust_particles.visible = false
	_dust_particles.amount = 46
	_dust_particles.lifetime = 6.0
	_dust_particles.preprocess = 2.5
	_dust_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust_particles.emission_rect_extents = Vector2(680.0, 360.0)
	_dust_particles.direction = Vector2(-0.5, 0.45)
	_dust_particles.spread = 38.0
	_dust_particles.gravity = Vector2(-4.0, 2.5)
	_dust_particles.initial_velocity_min = 6.0
	_dust_particles.initial_velocity_max = 18.0
	_dust_particles.scale_amount_min = 0.14
	_dust_particles.scale_amount_max = 0.36

	var dust_ramp: Gradient = Gradient.new()
	dust_ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	dust_ramp.colors = PackedColorArray([
		Color(1.0, 0.90, 0.66, 0.0),
		Color(1.0, 0.90, 0.66, 0.65),
		Color(1.0, 0.86, 0.58, 0.55),
		Color(1.0, 0.86, 0.58, 0.0),
	])
	_dust_particles.color_ramp = dust_ramp
	add_child(_dust_particles)


func _setup_smoke_wisps() -> void:
	_smoke_particles = CPUParticles2D.new()
	_smoke_particles.name = "CigaretteSmoke"
	_smoke_particles.texture = _smoke_tex
	# Pixel-locked directly to the glowing cigarette ember in CG_04B_MORNING_WINDOW_SMOKE!
	_smoke_particles.position = Vector2(908.0, 368.0)
	_smoke_particles.emitting = false
	_smoke_particles.visible = false
	_smoke_particles.amount = 42
	_smoke_particles.lifetime = 3.8
	_smoke_particles.preprocess = 1.5
	_smoke_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_smoke_particles.emission_sphere_radius = 4.0
	_smoke_particles.direction = Vector2(0.08, -1.0)
	_smoke_particles.spread = 14.0
	_smoke_particles.gravity = Vector2(14.0, -24.0)
	_smoke_particles.initial_velocity_min = 26.0
	_smoke_particles.initial_velocity_max = 52.0
	_smoke_particles.angular_velocity_min = -28.0
	_smoke_particles.angular_velocity_max = 28.0
	_smoke_particles.damping_min = 4.0
	_smoke_particles.damping_max = 10.0
	_smoke_particles.scale_amount_min = 0.85
	_smoke_particles.scale_amount_max = 1.35

	var sc_curve: Curve = Curve.new()
	sc_curve.add_point(Vector2(0.0, 0.16))
	sc_curve.add_point(Vector2(0.35, 0.52))
	sc_curve.add_point(Vector2(1.0, 1.45))
	_smoke_particles.scale_amount_curve = sc_curve

	var sm_ramp: Gradient = Gradient.new()
	sm_ramp.offsets = PackedFloat32Array([0.0, 0.14, 0.55, 1.0])
	sm_ramp.colors = PackedColorArray([
		Color(0.95, 0.90, 0.86, 0.0),
		Color(0.92, 0.93, 0.96, 0.42),
		Color(0.84, 0.86, 0.90, 0.22),
		Color(0.78, 0.80, 0.86, 0.0),
	])
	_smoke_particles.color_ramp = sm_ramp
	add_child(_smoke_particles)


func set_morning_dust(active: bool) -> void:
	if _dust_particles == null:
		return
	var show_dust: bool = active and GameState.is_weather_active()
	_dust_particles.visible = show_dust
	_dust_particles.emitting = show_dust


func set_cigarette_smoke(active: bool, ember_pos: Vector2 = Vector2(908.0, 368.0)) -> void:
	if _smoke_particles == null:
		return
	_smoke_particles.position = ember_pos
	var show_smoke: bool = active and GameState.is_weather_active()
	_smoke_particles.visible = show_smoke
	_smoke_particles.emitting = show_smoke


func clear_all_vfx() -> void:
	set_morning_dust(false)
	set_cigarette_smoke(false)
	for child in get_children():
		if child != _dust_particles and child != _smoke_particles:
			child.queue_free()


func spawn_brutal_impact(pos: Vector2, accent_color: Color = Color("#E53E3E"), heavy: bool = true) -> void:
	if not GameState.enable_fx:
		return

	# 1. Double Jagged Comic-Noir Slash + Radial Impact Speed-Lines
	var slash: _NoirSlashBurst = _NoirSlashBurst.new()
	slash.position = pos
	slash.accent_color = accent_color
	slash.is_heavy = heavy
	add_child(slash)

	if heavy:
		var cross: _NoirSlashBurst = _NoirSlashBurst.new()
		cross.position = pos
		cross.accent_color = Color("#FF8A4A")
		cross.is_heavy = false
		cross.base_angle = -0.58
		add_child(cross)

	# 2. High-Velocity Arterial Blood Spray Burst (soft circular droplets!)
	var blood: CPUParticles2D = CPUParticles2D.new()
	blood.texture = _drop_tex
	blood.position = pos
	blood.one_shot = true
	blood.explosiveness = 0.95
	blood.amount = 44 if heavy else 22
	blood.lifetime = 0.58 if heavy else 0.38
	blood.spread = 165.0
	blood.initial_velocity_min = 280.0 if heavy else 160.0
	blood.initial_velocity_max = 980.0 if heavy else 560.0
	blood.gravity = Vector2(0.0, 1280.0)
	blood.damping_min = 90.0
	blood.damping_max = 200.0
	blood.scale_amount_min = 0.25
	blood.scale_amount_max = 0.65 if heavy else 0.42
	blood.color = Color("#B8121B")
	blood.emitting = true
	add_child(blood)

	# 3. White-Hot Bone/Rain Spray Sparks
	var sparks: CPUParticles2D = CPUParticles2D.new()
	sparks.texture = _mote_tex
	sparks.position = pos
	sparks.one_shot = true
	sparks.explosiveness = 0.96
	sparks.amount = 30 if heavy else 16
	sparks.lifetime = 0.36
	sparks.spread = 180.0
	sparks.initial_velocity_min = 340.0
	sparks.initial_velocity_max = 920.0
	sparks.gravity = Vector2(0.0, 680.0)
	sparks.scale_amount_min = 0.16
	sparks.scale_amount_max = 0.40
	sparks.color = accent_color.lightened(0.45)
	sparks.emitting = true
	add_child(sparks)

	var t: SceneTreeTimer = get_tree().create_timer(0.75)
	t.timeout.connect(func() -> void:
		if is_instance_valid(blood):
			blood.queue_free()
		if is_instance_valid(sparks):
			sparks.queue_free()
	)


func spawn_micro_clash_spark(pos: Vector2) -> void:
	if not GameState.enable_fx:
		return
	var p: CPUParticles2D = CPUParticles2D.new()
	p.texture = _mote_tex
	p.position = pos + Vector2(randf_range(-140, 140), randf_range(-40, 40))
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 14
	p.lifetime = 0.25
	p.spread = 180.0
	p.initial_velocity_min = 240.0
	p.initial_velocity_max = 620.0
	p.gravity = Vector2(0.0, 820.0)
	p.scale_amount_min = 0.18
	p.scale_amount_max = 0.38
	p.color = Color("#FFAE42")
	p.emitting = true
	add_child(p)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)


func spawn_parry_flash(pos: Vector2) -> void:
	spawn_brutal_impact(pos, Color("#FFB84D"), true)
	var cross: _NoirSlashBurst = _NoirSlashBurst.new()
	cross.position = pos
	cross.accent_color = Color("#9BE2FF")
	cross.is_heavy = true
	cross.base_angle = -0.68
	add_child(cross)


func spawn_damage_splatter(pos: Vector2) -> void:
	spawn_brutal_impact(pos, Color("#C91822"), true)


## Internal self-cleaning procedural comic-noir slash, shockwave ring & radial speed-lines
class _NoirSlashBurst extends Node2D:
	var accent_color: Color = Color("#E53E3E")
	var is_heavy: bool = true
	var base_angle: float = 0.42
	var _progress: float = 0.0

	func _ready() -> void:
		rotation = base_angle + randf_range(-0.24, 0.24)
		var tw: Tween = create_tween()
		tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_method(_set_progress, 0.0, 1.0, 0.38 if is_heavy else 0.26)
		tw.finished.connect(queue_free)

	func _set_progress(v: float) -> void:
		_progress = v
		queue_redraw()

	func _draw() -> void:
		var alpha: float = 1.0 - _progress
		if alpha <= 0.01:
			return

		var reach: float = lerpf(90.0, 560.0 if is_heavy else 300.0, _progress)
		var thick: float = lerpf(32.0 if is_heavy else 16.0, 1.5, _progress)

		var pts: PackedVector2Array = PackedVector2Array([
			Vector2(-reach, 0.0),
			Vector2(0.0, -thick),
			Vector2(reach, 0.0),
			Vector2(0.0, thick),
		])
		draw_colored_polygon(pts, Color(accent_color.r, accent_color.g, accent_color.b, alpha * 0.95))

		var core_pts: PackedVector2Array = PackedVector2Array([
			Vector2(-reach * 0.76, 0.0),
			Vector2(0.0, -thick * 0.45),
			Vector2(reach * 0.76, 0.0),
			Vector2(0.0, thick * 0.45),
		])
		draw_colored_polygon(core_pts, Color(1.0, 0.96, 0.94, alpha))

		var radius: float = lerpf(26.0, 260.0 if is_heavy else 145.0, _progress)
		var ring_w: float = lerpf(10.0, 1.0, _progress)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(accent_color.r, accent_color.g, accent_color.b, alpha * 0.80), ring_w, true)

		if is_heavy:
			for i in range(12):
				var ang: float = float(i) * (TAU / 12.0) + 0.18
				var d: Vector2 = Vector2(cos(ang), sin(ang))
				var p1: Vector2 = d * (radius * 0.48)
				var p2: Vector2 = d * (radius * 1.65)
				draw_line(p1, p2, Color(1.0, 0.92, 0.86, alpha * 0.82), 3.6 if (i % 2 == 0) else 2.0, true)
