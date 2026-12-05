extends Node
## Procedural SFX player for StoneShot 2D (throw, bounce, boost, splash, target hit, win, fail).

var _sfx_cache: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer = null
var _muted: bool = false

const SAMPLE_RATE := 22050

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_sfx_cache["throw"] = _sweep(280.0, 130.0, 0.12, 0.35)
	_sfx_cache["bounce"] = _sweep(360.0, 190.0, 0.08, 0.38)
	_sfx_cache["boost"] = _sweep(340.0, 920.0, 0.2, 0.38)
	_sfx_cache["splash"] = _noise(0.24, 0.32)
	_sfx_cache["target_hit"] = _chord([523.25, 659.25, 783.99], 0.32, 0.42)
	_sfx_cache["ui_click"] = _sweep(620.0, 500.0, 0.04, 0.2)
	_sfx_cache["win"] = _chord([523.25, 659.25, 783.99, 1046.5], 0.5, 0.38)
	_sfx_cache["fail"] = _sweep(240.0, 100.0, 0.34, 0.32)

	_music_player = AudioStreamPlayer.new()
	_music_player.stream = _ambient_loop()
	add_child(_music_player)
	call_deferred("_sync_music_state")

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_muted = true
		if _music_player:
			_music_player.stream_paused = true
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		_muted = false
		_sync_music_state()

func _sync_music_state() -> void:
	if _music_player == null:
		return
	var save_mgr := get_node_or_null("/root/SaveManager")
	var enabled := true if save_mgr == null else bool(save_mgr.get_setting("music_enabled", true))
	var vol := 0.7 if save_mgr == null else float(save_mgr.get_setting("music_volume", 0.7))
	_music_player.volume_db = linear_to_db(maxf(0.001, vol * 0.28))
	if enabled and not _muted and vol > 0.01:
		_music_player.stream_paused = false
		if not _music_player.playing:
			_music_player.play()
	else:
		_music_player.stream_paused = true

func set_music_volume(vol: float) -> void:
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr:
		save_mgr.set_setting("music_volume", clampf(vol, 0.0, 1.0))
	_sync_music_state()

func set_sfx_volume(vol: float) -> void:
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr:
		save_mgr.set_setting("sfx_volume", clampf(vol, 0.0, 1.0))

func toggle_music() -> bool:
	var save_mgr := get_node_or_null("/root/SaveManager")
	var cur := true if save_mgr == null else bool(save_mgr.get_setting("music_enabled", true))
	var next := not cur
	if save_mgr:
		save_mgr.set_setting("music_enabled", next)
	_sync_music_state()
	return next

func play_sfx(name_key: String, pitch_var: float = 0.05) -> void:
	if _muted or not _sfx_cache.has(name_key):
		return
	var save_mgr := get_node_or_null("/root/SaveManager")
	if save_mgr and not bool(save_mgr.get_setting("sfx_enabled", true)):
		return
	var vol := 1.0 if save_mgr == null else float(save_mgr.get_setting("sfx_volume", 1.0))
	if vol <= 0.01:
		return
	var player := _players[0]
	for p in _players:
		if not p.playing:
			player = p
			break
	player.stream = _sfx_cache[name_key]
	player.volume_db = linear_to_db(vol)
	player.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	player.play()

func _sweep(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		phase += TAU * lerpf(f0, f1, t) / float(SAMPLE_RATE)
		var env := (1.0 - t) * minf(1.0, float(i) / 100.0)
		data.encode_s16(i * 2, int(clampf(sin(phase) * env * amp, -1.0, 1.0) * 32767.0))
	return _wav(data)

func _chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var inv := 1.0 / float(maxi(1, freqs.size()))
	for i in range(n):
		var t := float(i) / float(n)
		var env := pow(1.0 - t, 1.3) * minf(1.0, float(i) / 120.0)
		var s := 0.0
		var ts := float(i) / float(SAMPLE_RATE)
		for f in freqs:
			s += sin(TAU * float(f) * ts) * inv
		data.encode_s16(i * 2, int(clampf(s * env * amp, -1.0, 1.0) * 32767.0))
	return _wav(data)

func _noise(dur: float, amp: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var env := (1.0 - float(i) / float(n))
		data.encode_s16(i * 2, int(clampf(randf_range(-1.0, 1.0) * env * amp, -1.0, 1.0) * 32767.0))
	return _wav(data)

func _wav(pcm: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SAMPLE_RATE
	w.data = pcm
	return w

func _ambient_loop() -> AudioStreamWAV:
	# 8-second slow ambient pentatonic progression, seamless loop
	var dur := 8.0
	var n := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var notes := [261.63, 329.63, 392.00, 329.63, 220.00, 261.63, 329.63, 293.66]
	var note_dur := dur / float(notes.size())
	var pads := [130.81, 130.81, 110.00, 110.00, 87.31, 87.31, 98.00, 98.00]
	for i in range(n):
		var ts := float(i) / float(SAMPLE_RATE)
		var slot := mini(notes.size() - 1, int(ts / note_dur))
		var local_t := (ts - float(slot) * note_dur) / note_dur
		var bell_env := sin(PI * clampf(local_t, 0.0, 1.0)) * pow(1.0 - local_t, 0.8)
		var melody := sin(TAU * notes[slot] * ts) * 0.16 * bell_env
		var pad := (sin(TAU * pads[slot] * ts) + 0.4 * sin(TAU * pads[slot] * 1.5 * ts)) * 0.09
		var s := clampf(melody + pad, -0.8, 0.8)
		data.encode_s16(i * 2, int(s * 32767.0))
	var w := _wav(data)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w
