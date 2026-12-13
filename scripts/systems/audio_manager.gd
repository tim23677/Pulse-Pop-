extends Node
## Autoload "Sfx". All sounds are synthesised in code at start-up (no external audio files,
## so there are no licence questions). Volumes and mute come from the Save autoload.

const RATE := 22050

var _bank: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _ready_done := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_build_bank()
	if Engine.has_singleton("Save") or get_tree().root.has_node("Save"):
		get_tree().root.get_node("Save").changed.connect(_apply_volumes)
	_apply_volumes()
	_ready_done = true
	call_deferred("start_music")


func _settings() -> Dictionary:
	var save := get_tree().root.get_node_or_null("Save")
	if save == null:
		return {"music": 0.5, "sfx": 0.8, "mute": false}
	return save.data["settings"]


func _apply_volumes() -> void:
	var s := _settings()
	var mute: bool = s["mute"]
	_music.volume_db = -80.0 if mute or float(s["music"]) <= 0.001 else linear_to_db(float(s["music"]) * 0.35)


func play(name: String, pitch: float = 1.0, volume: float = 1.0) -> void:
	if not _ready_done or not _bank.has(name):
		return
	var s := _settings()
	if bool(s["mute"]) or float(s["sfx"]) <= 0.001:
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _bank[name]
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(float(s["sfx"]) * volume)
	p.play()


func start_music() -> void:
	if _music.playing:
		return
	_music.stream = _make_music()
	_apply_volumes()
	_music.play()


func vibrate(ms: int) -> void:
	var save := get_tree().root.get_node_or_null("Save")
	if save != null and bool(save.data["settings"]["vibration"]) and not bool(save.data["settings"]["mute"] and false):
		Input.vibrate_handheld(ms)


# ---- synthesis -----------------------------------------------------------------------

func _build_bank() -> void:
	_bank["click"] = _tone([[900.0, 700.0]], 0.07, 0.5, 30.0)
	_bank["tap"] = _tone([[520.0, 420.0]], 0.09, 0.6, 22.0)
	_bank["pulse"] = _tone([[180.0, 760.0]], 0.35, 0.6, 7.0)
	_bank["charge"] = _tone([[220.0, 440.0]], 0.2, 0.3, 3.0)
	_bank["move"] = _tone([[330.0, 300.0]], 0.07, 0.25, 25.0)
	_bank["merge"] = _tone([[440.0, 660.0]], 0.14, 0.5, 14.0)
	_bank["pop"] = _tone([[620.0, 1240.0]], 0.16, 0.6, 16.0)
	_bank["combo"] = _arp([523.25, 659.25, 783.99, 1046.5], 0.07, 0.5)
	_bank["highscore"] = _arp([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0], 0.09, 0.55)
	_bank["gameover"] = _arp([392.0, 329.63, 261.63, 196.0], 0.16, 0.5)
	_bank["unlock"] = _arp([659.25, 880.0, 1318.5], 0.08, 0.5)


func _wav(samples: PackedFloat32Array, rate: int = RATE) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


## One sweep per segment: [[f_start, f_end]]. Exponential decay envelope, soft attack.
func _tone(segments: Array, dur: float, vol: float, decay: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var seg: Array = segments[0]
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(seg[0], seg[1], float(i) / n)
		phase += TAU * f / RATE
		var env := exp(-decay * t) * minf(1.0, t * 400.0)
		out[i] = (sin(phase) + 0.25 * sin(phase * 2.0)) * env * vol
	return _wav(out)


func _arp(notes: Array, step: float, vol: float) -> AudioStreamWAV:
	var per := int(step * RATE)
	var n := per * notes.size() + int(0.25 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in notes.size():
		var f: float = notes[k]
		for i in int(0.5 * RATE):
			var idx := k * per + i
			if idx >= n:
				break
			var t := float(i) / RATE
			var env := exp(-9.0 * t) * minf(1.0, t * 300.0)
			out[idx] += (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * env * vol * 0.6
	return _wav(out)


## 8 second ambient loop at 11 kHz: slow chord pad (Am F C G) with a soft pluck on top.
func _make_music() -> AudioStreamWAV:
	var rate := 11025
	var chords := [[220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [196.0, 261.63, 329.63], [196.0, 246.94, 293.66]]
	var seg := rate * 2
	var out := PackedFloat32Array()
	out.resize(seg * 4)
	for c in 4:
		var notes: Array = chords[c]
		for i in seg:
			var t := float(i) / rate
			var swell := sin(PI * t / 2.0)
			var v := 0.0
			for f in notes:
				v += sin(TAU * f * (t + c * 2.0)) * 0.12
			var pluck_f: float = notes[(int(t * 4.0)) % 3] * 2.0
			var pt := fmod(t, 0.5)
			v += sin(TAU * pluck_f * pt) * exp(-6.0 * pt) * 0.07
			out[c * seg + i] = v * swell
	var w := _wav(out, rate)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = out.size()
	return w
