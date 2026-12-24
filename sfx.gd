extends Node

const MIX_RATE := 22050
const POOL_SIZE := 6
const PULSE_NORMAL_DB := -14.0
const PULSE_SLOWMO_DB := -22.0
const PULSE_SLOWMO_PITCH := 0.68

static var _bank: Dictionary = {}
static var _lcg: int = 1234567

var muted := false
var _headless := DisplayServer.get_name() == "headless"
var _players: Array[AudioStreamPlayer] = []
var _pulse_player: AudioStreamPlayer = null
var _pulse_tween: Tween = null
var _pool_cursor := 0
var _pulse_active := false
var _pulse_base_db := PULSE_NORMAL_DB
var _slowmo_active := false


func _ready() -> void:
	_ensure_bank()
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SfxVoice%d" % i
		add_child(player)
		_players.append(player)
	_pulse_player = AudioStreamPlayer.new()
	_pulse_player.name = "PulseLoop"
	_pulse_player.stream = _bank.get("pulse", null)
	_pulse_player.volume_db = _pulse_base_db
	add_child(_pulse_player)


static func bank_keys() -> Array:
	_ensure_bank()
	return _bank.keys()


func play(sound_name: String, pitch: float = 1.0, volume_db: float = -4.0) -> void:
	if _headless or muted:
		return
	_ensure_bank()
	if not _bank.has(sound_name) or _players.is_empty():
		return
	var player := _acquire_player()
	player.stream = _bank[sound_name]
	player.pitch_scale = clampf(pitch, 0.25, 4.0)
	player.volume_db = volume_db
	player.play()


func set_pulse(active: bool, volume_db: float = PULSE_NORMAL_DB) -> void:
	_pulse_active = active
	_pulse_base_db = volume_db
	if _headless or muted:
		return
	if _pulse_player == null:
		return
	if active:
		_ensure_bank()
		if _pulse_player.stream == null:
			_pulse_player.stream = _bank.get("pulse", null)
		var target_db := _pulse_target_db()
		var target_pitch := PULSE_SLOWMO_PITCH if _slowmo_active else 1.0
		_pulse_player.volume_db = target_db
		_pulse_player.pitch_scale = target_pitch
		if not _pulse_player.playing and _pulse_player.stream != null:
			_pulse_player.play()
	else:
		_kill_pulse_tween()
		if _pulse_player.playing:
			_pulse_player.stop()


func set_slowmo(active: bool) -> void:
	_slowmo_active = active
	if _headless or _pulse_player == null:
		return
	var target_db := _pulse_target_db()
	var target_pitch := PULSE_SLOWMO_PITCH if active else 1.0
	if muted or not is_inside_tree():
		_pulse_player.volume_db = target_db
		_pulse_player.pitch_scale = target_pitch
		return
	_kill_pulse_tween()
	_pulse_tween = create_tween()
	_pulse_tween.set_ignore_time_scale(true)
	_pulse_tween.set_parallel(true)
	_pulse_tween.set_trans(Tween.TRANS_SINE)
	_pulse_tween.set_ease(Tween.EASE_OUT)
	_pulse_tween.tween_property(_pulse_player, "volume_db", target_db, 0.16)
	_pulse_tween.tween_property(_pulse_player, "pitch_scale", target_pitch, 0.16)


func duck_pulse(duration: float = 0.09) -> void:
	if _headless or muted or _pulse_player == null or not _pulse_active or not is_inside_tree():
		return
	_kill_pulse_tween()
	var target_db := _pulse_target_db()
	_pulse_player.volume_db = target_db - 18.0
	_pulse_tween = create_tween()
	_pulse_tween.set_ignore_time_scale(true)
	_pulse_tween.tween_interval(maxf(duration, 0.02))
	_pulse_tween.tween_property(_pulse_player, "volume_db", target_db, 0.14)


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		_kill_pulse_tween()
		for player in _players:
			if player.playing:
				player.stop()
		if _pulse_player != null and _pulse_player.playing:
			_pulse_player.stop()
	elif _pulse_active and not _headless and _pulse_player != null:
		set_pulse(true, _pulse_base_db)


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func _acquire_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	var chosen := _players[_pool_cursor % _players.size()]
	_pool_cursor = (_pool_cursor + 1) % _players.size()
	chosen.stop()
	return chosen


func _pulse_target_db() -> float:
	if _slowmo_active:
		return minf(_pulse_base_db - 8.0, PULSE_SLOWMO_DB)
	return _pulse_base_db


func _kill_pulse_tween() -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null


static func _ensure_bank() -> void:
	if not _bank.is_empty():
		return
	_lcg = 1234567
	_bank["whoosh_high"] = _synth_whoosh(0.14, 1800.0, 420.0, 2.2, 0.0)
	_bank["whoosh_low"] = _synth_whoosh(0.18, 680.0, 150.0, 1.8, 0.35)
	_bank["clean_hit"] = _synth_clean_hit()
	_bank["hit_light"] = _synth_hit_light()
	_bank["hit_heavy"] = _synth_hit_heavy()
	_bank["hit_bone_crack"] = _synth_hit_bone_crack()
	_bank["hit_wall_splat"] = _synth_hit_wall_splat()
	_bank["guard_break"] = _synth_guard_break()
	_bank["parry"] = _synth_parry()
	_bank["graze"] = _synth_graze()
	_bank["slowmo_dive"] = _synth_slowmo_dive()
	_bank["dice_tick"] = _synth_dice_tick()
	_bank["ko_gong"] = _synth_ko_gong()
	_bank["ui_click"] = _synth_ui_click()
	_bank["pulse"] = _synth_pulse()


static func _next_noise() -> float:
	_lcg = (_lcg * 1664525 + 1013904223) & 0xFFFFFFFF
	return (float(_lcg) / 2147483647.5) - 1.0


static func _svf_step(state: PackedFloat32Array, input_sample: float, cutoff_hz: float, q: float) -> void:
	# 2x oversampled Chamberlin SVF: state = [low, band, high]
	var f := 2.0 * sin(PI * clampf(cutoff_hz, 20.0, 9000.0) / float(MIX_RATE * 2))
	var q_damp := 1.0 / maxf(q, 0.5)
	for _os in range(2):
		var low := state[0] + f * state[1]
		var high := input_sample - low - q_damp * state[1]
		var band := state[1] + f * high
		state[0] = low
		state[1] = band
		state[2] = high


static func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var clamped := clampf(samples[i], -1.0, 1.0)
		var pcm := int(roundf(clamped * 32767.0))
		bytes.encode_s16(i * 2, pcm)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


static func _apply_edge_fade(samples: PackedFloat32Array, fade_in_sec: float, fade_out_sec: float) -> void:
	var n := samples.size()
	var fade_in := mini(int(fade_in_sec * MIX_RATE), n / 2)
	var fade_out := mini(int(fade_out_sec * MIX_RATE), n / 2)
	for i in range(fade_in):
		samples[i] *= float(i) / float(max(fade_in, 1))
	for i in range(fade_out):
		var idx := n - 1 - i
		samples[idx] *= float(i) / float(max(fade_out, 1))


static func _synth_whoosh(duration: float, f_start: float, f_end: float, q: float, whip_weight: float) -> AudioStreamWAV:
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var whip_phase := 0.0
	for i in range(n):
		var u := float(i) / float(n)
		var t := float(i) / float(MIX_RATE)
		var freq := f_start * pow(f_end / f_start, u)
		var noise := _next_noise()
		_svf_step(svf, noise, freq, q)
		var env := sin(PI * u) * exp(-1.6 * u)
		var sample := svf[1] * 1.9 * env
		if whip_weight > 0.0:
			var whip_freq := lerpf(145.0, 52.0, minf(u * 1.8, 1.0))
			whip_phase += TAU * whip_freq / float(MIX_RATE)
			sample += sin(whip_phase) * exp(-t / 0.032) * whip_weight
		out[i] = tanh(sample * 1.35) * 0.85
	_apply_edge_fade(out, 0.003, 0.008)
	return _make_wav(out)


static func _synth_clean_hit() -> AudioStreamWAV:
	var duration := 0.16
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var sub_phase := 0.0
	var crack_phase := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		var u := float(i) / float(n)
		# 135 -> 46 Hz sub punch
		var sub_freq := 46.0 + (135.0 - 46.0) * exp(-t / 0.022)
		sub_phase += TAU * sub_freq / float(MIX_RATE)
		var sub := sin(sub_phase) * exp(-t / 0.048) * 0.85
		# 20ms clipped slap
		var slap := 0.0
		if t < 0.020:
			var slap_u := t / 0.020
			_svf_step(svf, _next_noise(), 1600.0 - 700.0 * slap_u, 1.1)
			var slap_env := (1.0 - slap_u) * (1.0 - slap_u)
			slap = clampf(svf[1] * 3.8, -1.0, 1.0) * slap_env * 0.65
		# 920 Hz crack transient
		crack_phase += TAU * 920.0 / float(MIX_RATE)
		var crack := (sin(crack_phase) + 0.45 * sin(crack_phase * 2.02)) * exp(-t / 0.009) * 0.55
		var raw := sub + slap + crack
		out[i] = tanh(raw * 1.45) * 0.92 * (1.0 - 0.15 * u)
	_apply_edge_fade(out, 0.001, 0.012)
	return _make_wav(out)


static func _synth_hit_light() -> AudioStreamWAV:
	var duration := 0.12
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var sub_p := 0.0
	var snap_p := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		var sub_f := 62.0 + (155.0 - 62.0) * exp(-t / 0.016)
		sub_p += TAU * sub_f / float(MIX_RATE)
		var sub := sin(sub_p) * exp(-t / 0.032) * 0.72
		_svf_step(svf, _next_noise(), 2400.0 - 1100.0 * minf(t / 0.018, 1.0), 1.4)
		var slap := clampf(svf[1] * 4.2, -1.0, 1.0) * exp(-t / 0.010) * 0.78
		snap_p += TAU * 1380.0 / float(MIX_RATE)
		var snap := sin(snap_p) * exp(-t / 0.006) * 0.55
		out[i] = tanh((sub + slap + snap) * 1.55) * 0.90
	_apply_edge_fade(out, 0.001, 0.010)
	return _make_wav(out)


static func _synth_hit_heavy() -> AudioStreamWAV:
	var duration := 0.26
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var sub_p := 0.0
	var body_p := 0.0
	var crack_p := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		# Deep chest-thump 140 -> 38 Hz sub drop
		var sub_f := 38.0 + (140.0 - 38.0) * exp(-t / 0.030)
		sub_p += TAU * sub_f / float(MIX_RATE)
		var sub := sin(sub_p) * exp(-t / 0.088) * 1.05
		# Saturated mid-bass body crunch
		body_p += TAU * 92.0 / float(MIX_RATE)
		var body := tanh(sin(body_p) * 2.4) * exp(-t / 0.055) * 0.55
		# High-impact meaty slap + 1.4kHz snap
		_svf_step(svf, _next_noise(), 1900.0 - 1100.0 * minf(t / 0.035, 1.0), 1.0)
		var meat := clampf(svf[1] * 4.8, -1.0, 1.0) * exp(-t / 0.022) * 0.85
		crack_p += TAU * 1420.0 / float(MIX_RATE)
		var crack := (sin(crack_p) + 0.5 * sin(crack_p * 2.13)) * exp(-t / 0.009) * 0.62
		out[i] = tanh((sub + body + meat + crack) * 1.50) * 0.95
	_apply_edge_fade(out, 0.001, 0.018)
	return _make_wav(out)


static func _synth_hit_bone_crack() -> AudioStreamWAV:
	var duration := 0.30
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var sub_p := 0.0
	var c1 := 0.0
	var c2 := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		var sub_f := 30.0 + (115.0 - 30.0) * exp(-t / 0.048)
		sub_p += TAU * sub_f / float(MIX_RATE)
		var sub := sin(sub_p) * exp(-t / 0.11) * 0.95
		# Double-snap woody/bone crack at t=0 and t=0.018s
		c1 += TAU * 1720.0 / float(MIX_RATE)
		c2 += TAU * 2380.0 / float(MIX_RATE)
		var snap1 := (sin(c1) * 0.6 + sin(c2) * 0.4) * exp(-t / 0.007) * 0.85
		var snap2 := 0.0
		if t >= 0.018:
			var dt2 := t - 0.018
			snap2 = (sin(c1 * 1.12) * 0.5 + sin(c2 * 0.94) * 0.5) * exp(-dt2 / 0.009) * 0.72
		_svf_step(svf, _next_noise(), 2600.0 - 1500.0 * minf(t / 0.07, 1.0), 1.6)
		var grit := clampf(svf[2] * 3.5, -1.0, 1.0) * exp(-t / 0.030) * 0.65
		out[i] = tanh((sub + snap1 + snap2 + grit) * 1.45) * 0.95
	_apply_edge_fade(out, 0.001, 0.020)
	return _make_wav(out)


static func _synth_hit_wall_splat() -> AudioStreamWAV:
	var duration := 0.32
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var sub_p := 0.0
	var wood_p := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		var sub_f := 34.0 + (86.0 - 34.0) * exp(-t / 0.065)
		sub_p += TAU * sub_f / float(MIX_RATE)
		var rumble := sin(sub_p) * exp(-t / 0.125) * 0.92
		wood_p += TAU * 188.0 / float(MIX_RATE)
		var timber := (sin(wood_p) + 0.42 * sin(wood_p * 2.71)) * exp(-t / 0.042) * 0.68
		_svf_step(svf, _next_noise(), 950.0 - 520.0 * minf(t / 0.10, 1.0), 1.2)
		var thud := clampf(svf[0] * 3.2, -1.0, 1.0) * exp(-t / 0.048) * 0.72
		out[i] = tanh((rumble + timber + thud) * 1.45) * 0.94
	_apply_edge_fade(out, 0.001, 0.024)
	return _make_wav(out)


static func _synth_guard_break() -> AudioStreamWAV:
	var duration := 0.28
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var sub_phase := 0.0
	var p1 := 0.0
	var p2 := 0.0
	var p3 := 0.0
	var mod_p := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		# 96 -> 28 Hz bass drop
		var sub_freq := 28.0 + (96.0 - 28.0) * exp(-t / 0.055)
		sub_phase += TAU * sub_freq / float(MIX_RATE)
		var bass := sin(sub_phase) * exp(-t / 0.095) * 0.78
		# Metallic FM shimmer (340 / 517 / 880 Hz)
		p1 += TAU * 340.0 / float(MIX_RATE)
		p2 += TAU * 517.0 / float(MIX_RATE)
		p3 += TAU * 880.0 / float(MIX_RATE)
		mod_p += TAU * 193.0 / float(MIX_RATE)
		var mod_idx := 2.4 * exp(-t / 0.085)
		var mod_sig := mod_idx * sin(mod_p)
		var shimmer := (
			0.45 * sin(p1 + mod_sig)
			+ 0.35 * sin(p2 + mod_sig * 1.2)
			+ 0.25 * sin(p3 + mod_sig * 0.8)
		) * exp(-t / 0.115) * 0.55
		# Crunch burst
		_svf_step(svf, _next_noise(), 2100.0 - 1100.0 * minf(t / 0.12, 1.0), 1.3)
		var crunch_gate := 0.65 + 0.35 * signf(sin(t * 240.0))
		var crunch := svf[2] * exp(-t / 0.036) * crunch_gate * 0.55
		out[i] = tanh((bass + shimmer + crunch) * 1.3) * 0.90
	_apply_edge_fade(out, 0.001, 0.018)
	return _make_wav(out)


static func _synth_parry() -> AudioStreamWAV:
	var duration := 0.22
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var c1 := 0.0
	var c2 := 0.0
	var m1 := 0.0
	var m2 := 0.0
	var wood_p := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		# Steel-bell FM (1120 / 1685 Hz)
		c1 += TAU * 1120.0 / float(MIX_RATE)
		c2 += TAU * 1685.0 / float(MIX_RATE)
		m1 += TAU * 560.0 / float(MIX_RATE)
		m2 += TAU * 842.5 / float(MIX_RATE)
		var fm_idx := 1.85 * exp(-t / 0.035)
		var bell := (
			0.62 * sin(c1 + fm_idx * sin(m1)) * exp(-t / 0.095)
			+ 0.44 * sin(c2 + fm_idx * sin(m2)) * exp(-t / 0.075)
		)
		# Crisp woody clack
		wood_p += TAU * 1450.0 / float(MIX_RATE)
		_svf_step(svf, _next_noise(), 2400.0, 1.8)
		var clack := (sin(wood_p) * 0.55 + svf[1] * 0.9) * exp(-t / 0.0065)
		out[i] = tanh((bell + clack) * 1.15) * 0.88
	_apply_edge_fade(out, 0.001, 0.015)
	return _make_wav(out)


static func _synth_graze() -> AudioStreamWAV:
	var duration := 0.10
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var thud_p := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		var u := float(i) / float(n)
		# Dry scraping noise
		_svf_step(svf, _next_noise(), 2400.0 - 950.0 * u, 1.5)
		var scrape := svf[1] * 1.55 * exp(-t / 0.036)
		# Muted 220 Hz thud
		var thud_f := lerpf(220.0, 140.0, minf(u * 2.0, 1.0))
		thud_p += TAU * thud_f / float(MIX_RATE)
		var thud := sin(thud_p) * exp(-t / 0.022) * 0.36
		out[i] = tanh((scrape + thud) * 1.2) * 0.82
	_apply_edge_fade(out, 0.002, 0.010)
	return _make_wav(out)


static func _synth_slowmo_dive() -> AudioStreamWAV:
	var duration := 0.26
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var dive_p := 0.0
	var hb1_p := 0.0
	var hb2_p := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		var u := float(i) / float(n)
		# 240 -> 65 Hz resonant dive
		var dive_f := 240.0 * pow(65.0 / 240.0, u)
		dive_p += TAU * dive_f / float(MIX_RATE)
		_svf_step(svf, _next_noise() * 0.45 + sin(dive_p) * 0.75, dive_f * 1.4, 2.8)
		var dive_env := sin(PI * minf(u * 1.05, 1.0)) * exp(-1.1 * u)
		var dive := (svf[0] * 0.7 + sin(dive_p) * 0.5) * dive_env
		# Soft double heartbeat pulse (at t=0.03s and t=0.13s)
		var hb := 0.0
		if t >= 0.03:
			var dt1 := t - 0.03
			hb1_p += TAU * lerpf(62.0, 44.0, minf(dt1 / 0.06, 1.0)) / float(MIX_RATE)
			hb += sin(hb1_p) * sin(minf(dt1 / 0.012, 1.0) * PI * 0.5) * exp(-dt1 / 0.032) * 0.48
		if t >= 0.13:
			var dt2 := t - 0.13
			hb2_p += TAU * lerpf(56.0, 40.0, minf(dt2 / 0.06, 1.0)) / float(MIX_RATE)
			hb += sin(hb2_p) * sin(minf(dt2 / 0.012, 1.0) * PI * 0.5) * exp(-dt2 / 0.036) * 0.36
		out[i] = tanh((dive + hb) * 1.25) * 0.88
	_apply_edge_fade(out, 0.004, 0.018)
	return _make_wav(out)


static func _synth_dice_tick() -> AudioStreamWAV:
	var duration := 0.11
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var starts := [0.0, 0.036, 0.072]
	var freqs := [2400.0, 2540.0, 2320.0]
	var gains := [0.85, 0.72, 0.90]
	for tick_idx in range(3):
		var start_t: float = starts[tick_idx]
		var tick_f: float = freqs[tick_idx]
		var tick_g: float = gains[tick_idx]
		var start_i := int(roundf(start_t * MIX_RATE))
		var len_i := int(roundf(0.026 * MIX_RATE))
		var p1 := 0.0
		var p2 := 0.0
		for j in range(len_i):
			var idx := start_i + j
			if idx >= n:
				break
			var dt := float(j) / float(MIX_RATE)
			p1 += TAU * tick_f / float(MIX_RATE)
			p2 += TAU * (tick_f * 1.62) / float(MIX_RATE)
			var env := exp(-dt / 0.0055)
			var snap := _next_noise() * exp(-dt / 0.0014) * 0.35
			var tone := (sin(p1) * 0.75 + sin(p2) * 0.25) * env
			out[idx] += (tone + snap) * tick_g
	for i in range(n):
		out[i] = tanh(out[i] * 1.2) * 0.85
	_apply_edge_fade(out, 0.001, 0.006)
	return _make_wav(out)


static func _synth_ko_gong() -> AudioStreamWAV:
	var duration := 1.35
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var p1 := 0.0
	var p2 := 0.0
	var p3 := 0.0
	var p4 := 0.0
	var p5 := 0.0
	var shimmer_lfo := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		p1 += TAU * 110.0 / float(MIX_RATE)
		p2 += TAU * 172.0 / float(MIX_RATE)
		p3 += TAU * 261.0 / float(MIX_RATE)
		p4 += TAU * 398.0 / float(MIX_RATE)
		p5 += TAU * 524.0 / float(MIX_RATE)
		shimmer_lfo += TAU * 4.2 / float(MIX_RATE)
		var attack := 1.0 - exp(-t / 0.010)
		var fm := 0.55 * exp(-t / 0.32) * sin(shimmer_lfo)
		var body := (
			0.55 * sin(p1 + fm * 0.3) * exp(-t / 0.56)
			+ 0.38 * sin(p2 + fm * 0.6) * exp(-t / 0.44)
			+ 0.28 * sin(p3 + fm * 0.9) * exp(-t / 0.34)
			+ 0.20 * sin(p4 + fm * 1.1) * exp(-t / 0.24)
			+ 0.12 * sin(p5) * exp(-t / 0.14)
		)
		var mallet := _next_noise() * exp(-t / 0.012) * 0.18
		out[i] = tanh((body * attack + mallet) * 1.25) * 0.90
	_apply_edge_fade(out, 0.002, 0.060)
	return _make_wav(out)


static func _synth_ui_click() -> AudioStreamWAV:
	var duration := 0.04
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var p1 := 0.0
	var p2 := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		p1 += TAU * 1360.0 / float(MIX_RATE)
		p2 += TAU * 790.0 / float(MIX_RATE)
		var tone := (sin(p1) * 0.65 + sin(p2) * 0.35) * exp(-t / 0.0068)
		var transient := _next_noise() * exp(-t / 0.0015) * 0.30
		out[i] = tanh((tone + transient) * 1.25) * 0.80
	_apply_edge_fade(out, 0.001, 0.005)
	return _make_wav(out)


static func _synth_pulse() -> AudioStreamWAV:
	var duration := 0.80
	var n := int(roundf(duration * MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var svf := PackedFloat32Array([0.0, 0.0, 0.0])
	var taiko1_p := 0.0
	var taiko2_p := 0.0
	var clap_p := 0.0
	var drone_p := 0.0
	for i in range(n):
		var t := float(i) / float(MIX_RATE)
		# Beat 1 at t = 0.02s: deep low-pass taiko thump
		var beat1 := 0.0
		if t >= 0.02 and t < 0.38:
			var dt1 := t - 0.02
			var f1 := 48.0 + (78.0 - 48.0) * exp(-dt1 / 0.032)
			taiko1_p += TAU * f1 / float(MIX_RATE)
			var env1 := sin(minf(dt1 / 0.010, 1.0) * PI * 0.5) * exp(-dt1 / 0.068)
			beat1 = sin(taiko1_p) * env1 * 0.82
		# Beat 2 at t = 0.42s: softer taiko + muted wooden clapper
		var beat2 := 0.0
		if t >= 0.42 and t < 0.78:
			var dt2 := t - 0.42
			var f2 := 45.0 + (68.0 - 45.0) * exp(-dt2 / 0.028)
			taiko2_p += TAU * f2 / float(MIX_RATE)
			clap_p += TAU * 320.0 / float(MIX_RATE)
			var env2 := sin(minf(dt2 / 0.008, 1.0) * PI * 0.5) * exp(-dt2 / 0.058)
			var clap_env := sin(minf(dt2 / 0.003, 1.0) * PI * 0.5) * exp(-dt2 / 0.016)
			beat2 = sin(taiko2_p) * env2 * 0.56 + sin(clap_p) * clap_env * 0.24
		# Seamless subtle sub bed (55.0 Hz = 44 cycles per 0.80s -> exact phase match at loop boundary)
		drone_p += TAU * 55.0 / float(MIX_RATE)
		var bed := sin(drone_p) * 0.06
		_svf_step(svf, beat1 + beat2 + bed, 420.0, 0.75)
		out[i] = tanh(svf[0] * 1.15) * 0.85
	_apply_edge_fade(out, 0.004, 0.004)
	return _make_wav(out, true)
