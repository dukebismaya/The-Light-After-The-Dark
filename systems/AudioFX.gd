extends Node

## Complete Blackglass Studio Audio Manager (BGM Crossfade + Ambient Loop + Real & Procedural SFX).
## Uses all real audio assets in res://assets/audio/ and keeps lightweight procedural fallbacks
## for crisp UI clicks, QTE ticks, parry clang, and lighter flicks.

const SAMPLE_RATE: int = 22050
const SFX_POOL_SIZE: int = 12

var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _bgm_active: AudioStreamPlayer
var _current_bgm_name: String = ""
var _bgm_tween: Tween

var _amb_player: AudioStreamPlayer
var _current_amb_name: String = ""
var _amb_tween: Tween

var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_bgm_a = AudioStreamPlayer.new()
	_bgm_b = AudioStreamPlayer.new()
	_amb_player = AudioStreamPlayer.new()
	add_child(_bgm_a)
	add_child(_bgm_b)
	add_child(_amb_player)
	_bgm_active = _bgm_a

	for i in range(SFX_POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)

	GameState.audio_settings_changed.connect(_apply_live_volumes)
	_bake_fallbacks()


func _exit_tree() -> void:
	if _bgm_tween != null and _bgm_tween.is_running():
		_bgm_tween.kill()
	if _amb_tween != null and _amb_tween.is_running():
		_amb_tween.kill()
	for p in [_bgm_a, _bgm_b, _amb_player]:
		if p != null:
			p.stop()
			p.stream = null
	for p in _sfx_players:
		if p != null:
			p.stop()
			p.stream = null
	_cache.clear()


func _bgm_target_db() -> float:
	var lin: float = GameState.master_volume * GameState.music_volume
	return -80.0 if lin <= 0.01 else linear_to_db(lin) - 3.0


func _amb_target_db() -> float:
	var lin: float = GameState.master_volume * GameState.sfx_volume * 0.55
	return -80.0 if lin <= 0.01 else linear_to_db(lin)


func _sfx_target_db(extra_db: float = 0.0) -> float:
	if not GameState.sfx_enabled:
		return -80.0
	var lin: float = GameState.master_volume * GameState.sfx_volume
	return -80.0 if lin <= 0.01 else (linear_to_db(lin) + extra_db)


func _apply_live_volumes() -> void:
	if _bgm_active != null and _bgm_active.playing:
		_bgm_active.volume_db = _bgm_target_db()
	if _amb_player != null and _amb_player.playing:
		_amb_player.volume_db = _amb_target_db()


# ====================================================================
# BGM CROSSFADE ENGINE
# ====================================================================
func play_bgm(track_name: String, fade_time: float = 1.0) -> void:
	if track_name == _current_bgm_name and _bgm_active.playing:
		return
	var stream: AudioStream = _load_audio_file(track_name)
	if stream == null:
		return
	_set_loop(stream, true)
	_current_bgm_name = track_name

	var incoming: AudioStreamPlayer = _bgm_b if _bgm_active == _bgm_a else _bgm_a
	var outgoing: AudioStreamPlayer = _bgm_active
	_bgm_active = incoming

	if _bgm_tween != null and _bgm_tween.is_running():
		_bgm_tween.kill()

	incoming.stream = stream
	incoming.volume_db = -60.0 if fade_time > 0.0 else _bgm_target_db()
	incoming.play()

	if fade_time <= 0.0:
		outgoing.stop()
		return

	_bgm_tween = create_tween().set_parallel(true)
	_bgm_tween.tween_property(incoming, "volume_db", _bgm_target_db(), fade_time)
	if outgoing.playing:
		_bgm_tween.tween_property(outgoing, "volume_db", -60.0, fade_time)
		_bgm_tween.chain().tween_callback(outgoing.stop)


func stop_bgm(fade_time: float = 0.6) -> void:
	_current_bgm_name = ""
	if _bgm_tween != null and _bgm_tween.is_running():
		_bgm_tween.kill()
	if fade_time <= 0.0:
		_bgm_a.stop()
		_bgm_b.stop()
		return
	_bgm_tween = create_tween().set_parallel(true)
	if _bgm_a.playing:
		_bgm_tween.tween_property(_bgm_a, "volume_db", -60.0, fade_time)
	if _bgm_b.playing:
		_bgm_tween.tween_property(_bgm_b, "volume_db", -60.0, fade_time)
	_bgm_tween.chain().tween_callback(func() -> void:
		_bgm_a.stop()
		_bgm_b.stop()
	)


# ====================================================================
# AMBIENT LOOP ENGINE (Rain / Driving / Morning Birds)
# ====================================================================
func play_ambient(track_name: String, fade_time: float = 0.8) -> void:
	if track_name == _current_amb_name and _amb_player.playing:
		return
	var stream: AudioStream = _load_audio_file(track_name)
	if stream == null:
		return
	_set_loop(stream, true)
	_current_amb_name = track_name

	if _amb_tween != null and _amb_tween.is_running():
		_amb_tween.kill()

	_amb_player.stream = stream
	_amb_player.volume_db = -55.0 if fade_time > 0.0 else _amb_target_db()
	_amb_player.play()
	if fade_time > 0.0:
		_amb_tween = create_tween()
		_amb_tween.tween_property(_amb_player, "volume_db", _amb_target_db(), fade_time)


func stop_ambient(fade_time: float = 0.5) -> void:
	_current_amb_name = ""
	if _amb_tween != null and _amb_tween.is_running():
		_amb_tween.kill()
	if not _amb_player.playing:
		return
	if fade_time <= 0.0:
		_amb_player.stop()
		return
	_amb_tween = create_tween()
	_amb_tween.tween_property(_amb_player, "volume_db", -60.0, fade_time)
	_amb_tween.finished.connect(_amb_player.stop)


func stop_all_sfx() -> void:
	for p in _sfx_players:
		if p != null and p.playing:
			p.stop()


func _set_loop(stream: AudioStream, enable: bool) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = enable
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = enable
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if enable else AudioStreamWAV.LOOP_DISABLED


# ====================================================================
# ONE-SHOT DIEGETIC & UI SFX POOL
# ====================================================================
func play(sfx_name: StringName, volume_db: float = -1.0, pitch_scale: float = 1.0) -> void:
	if not GameState.sfx_enabled:
		return
	var stream: AudioStream = _get_sfx_stream(sfx_name)
	if stream == null:
		return
	var p: AudioStreamPlayer = _sfx_players[_next_sfx]
	_next_sfx = (_next_sfx + 1) % SFX_POOL_SIZE
	p.stop()
	p.stream = stream
	p.volume_db = _sfx_target_db(volume_db)
	p.pitch_scale = pitch_scale
	p.play()


func play_hit_heavy() -> void:
	play(&"hit_heavy", 0.0, randf_range(0.94, 1.06))

func play_hit_crit() -> void:
	play(&"hit_crit", 1.5, randf_range(0.96, 1.04))

func play_hit_light() -> void:
	play(&"hit_light", -3.0, randf_range(0.95, 1.12))

func play_parry() -> void:
	play(&"parry", 0.0, randf_range(0.96, 1.06))

func play_player_hurt() -> void:
	play(&"player_hurt", 1.0, randf_range(0.95, 1.03))

func play_lightning() -> void:
	play(&"thunder-strike-in-storm", -1.5, randf_range(0.92, 1.06))

func play_tinnitus() -> void:
	play(&"sfx_tinnitus_spike", -2.0, 1.0)

func play_metal_scrape() -> void:
	play(&"metal_scrapes_gravel_hit", 0.5, 1.0)

func play_heartbeat() -> void:
	play(&"sfx_heartbeat_fast", 0.5, 1.0)

func play_red_shout() -> void:
	play(&"sfx_red_shout_echo", 1.5, 1.0)

func play_car_door() -> void:
	play(&"car-door-slam", 0.0, 1.0)

func play_car_ignition() -> void:
	play(&"car-ignition", -1.5, 1.0)

func play_keys() -> void:
	play(&"keys-moving", -2.0, 1.0)

func play_ui_hover() -> void:
	play(&"ui_hover", -11.0, randf_range(0.98, 1.04))

func play_ui_confirm() -> void:
	play(&"ui_confirm", -6.0, 1.0)

func play_qte_tick(urgent: bool = false) -> void:
	play(&"qte_tick", -5.0 if urgent else -8.0, 1.25 if urgent else 1.0)

func play_lighter() -> void:
	play(&"lighter", -3.0, 1.0)


func _load_audio_file(base_name: String) -> AudioStream:
	if _cache.has(base_name):
		return _cache[base_name] as AudioStream
	for ext in [".mp3", ".wav", ".ogg"]:
		var p: String = "res://assets/audio/%s%s" % [base_name, ext]
		if ResourceLoader.exists(p):
			var s: AudioStream = load(p) as AudioStream
			_cache[base_name] = s
			return s
	return null


func _get_sfx_stream(sfx_name: StringName) -> AudioStream:
	var key: String = String(sfx_name)
	var loaded: AudioStream = _load_audio_file(key)
	if loaded != null:
		return loaded
	if _cache.has(sfx_name):
		return _cache[sfx_name] as AudioStream
	return null


func _bake_fallbacks() -> void:
	_cache[&"hit_light"] = _gen_hit_light()
	_cache[&"parry"] = _gen_parry()
	_cache[&"ui_hover"] = _gen_ui_hover()
	_cache[&"ui_confirm"] = _gen_ui_confirm()
	_cache[&"qte_tick"] = _gen_qte_tick()
	_cache[&"lighter"] = _gen_lighter()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		bytes.encode_s16(i * 2, clampi(int(samples[i] * 32767.0), -32768, 32767))
	wav.data = bytes
	return wav


func _gen_hit_light() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.15)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		ph += TAU * lerpf(210.0, 65.0, minf(1.0, t * 14.0)) / float(SAMPLE_RATE)
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.4)
		buf[i] = tanh((sin(ph) * exp(-t * 24.0) * 0.75 + lp * exp(-t * 36.0) * 0.7) * 1.4) * 0.85
	return _make_wav(buf)


func _gen_parry() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.42)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var clang: float = (sin(TAU * 1180.0 * t) + sin(TAU * 1790.0 * t) * 0.65 + sin(TAU * 2840.0 * t) * 0.35) * exp(-t * 9.5) * 0.55
		var trans: float = randf_range(-1.0, 1.0) * exp(-t * 65.0) * 0.8
		buf[i] = tanh((clang + trans) * 1.35) * 0.9
	return _make_wav(buf)


func _gen_ui_hover() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.04)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		buf[i] = (sin(TAU * 920.0 * t) * 0.55 + sin(TAU * 1640.0 * t) * 0.3) * exp(-t * 95.0) * 0.7
	return _make_wav(buf)


func _gen_ui_confirm() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.12)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		ph += TAU * lerpf(320.0, 95.0, minf(1.0, t * 16.0)) / float(SAMPLE_RATE)
		buf[i] = tanh((sin(ph) * exp(-t * 24.0) * 0.7 + sin(TAU * 1480.0 * t) * exp(-t * 75.0) * 0.45) * 1.3) * 0.85
	return _make_wav(buf)


func _gen_qte_tick() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.07)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		buf[i] = (sin(TAU * 420.0 * t) * 0.6 + sin(TAU * 840.0 * t) * 0.3) * exp(-t * 52.0) * 0.8
	return _make_wav(buf)


func _gen_lighter() -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * 0.28)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var ping: float = (sin(TAU * 2380.0 * t) + sin(TAU * 3920.0 * t) * 0.5) * exp(-t * 32.0) * 0.45
		var dt: float = t - 0.07
		var spark: float = randf_range(-1.0, 1.0) * exp(-dt * 42.0) * 0.75 if (dt >= 0.0 and dt < 0.06) else 0.0
		var ft: float = maxf(0.0, t - 0.11)
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.12)
		var flame: float = lp * exp(-ft * 12.0) * 0.55 if t >= 0.11 else 0.0
		buf[i] = tanh((ping + spark + flame) * 1.2) * 0.85
	return _make_wav(buf)
