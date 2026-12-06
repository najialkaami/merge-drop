extends Node
## Tiny synthesized sound effects (no audio files needed).

const RATE := 22050
var players: Array = []
var tones: Array = []
var drop_s: AudioStreamWAV
var boom_s: AudioStreamWAV
var win_s: AudioStreamWAV
var lose_s: AudioStreamWAV
var idx := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	var notes: Array = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.5, 1567.98]
	for f in notes:
		tones.append(make_tone([f, f * 2.0, f * 3.0], 0.4, 9.0, 0.3))
	drop_s = make_tone([260.0, 390.0], 0.1, 30.0, 0.25)
	boom_s = make_noise(0.6)
	win_s = make_seq([523.25, 659.25, 783.99, 1046.5], 0.13)
	lose_s = make_seq([392.0, 329.63, 261.63], 0.2)


func make_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	return w


func tone_buf(freqs: Array, dur: float, decay: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * decay) * minf(1.0, t * 300.0)
		var s := 0.0
		for j in freqs.size():
			s += sin(TAU * float(freqs[j]) * t) / float(j + 1)
		buf[i] = s * env * vol
	return buf


func make_tone(freqs: Array, dur: float, decay: float, vol: float) -> AudioStreamWAV:
	return make_wav(tone_buf(freqs, dur, decay, vol))


func make_seq(notes: Array, step: float) -> AudioStreamWAV:
	var all := PackedFloat32Array()
	for f in notes:
		all.append_array(tone_buf([f, f * 2.0], step * 1.6, 6.0, 0.3))
	return make_wav(all)


func make_noise(dur: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var s := 0.0
	for i in n:
		var t := float(i) / RATE
		s = s * 0.9 + randf_range(-1.0, 1.0) * 0.1
		buf[i] = s * exp(-t * 6.0) * 2.5
	return make_wav(buf)


func play(st: AudioStream, pitch: float = 1.0, vol: float = 0.0) -> void:
	var p: AudioStreamPlayer = players[idx]
	idx = (idx + 1) % players.size()
	p.stream = st
	p.pitch_scale = pitch
	p.volume_db = vol
	p.play()


func merge(tier: int) -> void:
	play(tones[clampi(tier, 0, tones.size() - 1)])


func drop() -> void:
	play(drop_s, randf_range(0.9, 1.1), -4.0)


func boom() -> void:
	play(boom_s)


func win() -> void:
	play(win_s)


func lose() -> void:
	play(lose_s)
