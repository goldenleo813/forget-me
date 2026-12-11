class_name Music
extends Node
## Two loops made in code: a quiet music box for the town, and a beat for fights (120 BPM, so the
## rhythm prompts land on the music). Plus the one-shot sounds.

const RATE := 22050
const BAR := Rhythm.BEAT * 4.0

var town: AudioStreamPlayer
var fight: AudioStreamPlayer
var sfx: Array[AudioStreamPlayer] = []
var sounds := {}


func _ready() -> void:
	town = _player(-10.0)
	fight = _player(-9.0)
	for i in 4:
		sfx.append(_player(-6.0))
	sounds = {
		"blip": Synth.tone(990.0, 0.05, 50.0, 0.3),
		"meet": _arp([392.0, 466.2, 587.3, 740.0], 0.07, 0.4),
		"hit": Synth.tone(160.0, 0.18, 18.0, 0.6, 0.6, -300.0),
		"big_hit": Synth.tone(120.0, 0.3, 10.0, 0.7, 0.55, -200.0),
		"faint": Synth.tone(520.0, 0.6, 4.0, 0.35, 0.1, -500.0),
		"remember": _arp([523.3, 659.3, 784.0, 1046.5, 1318.5], 0.09, 0.32),
		"keep": _arp([311.1, 293.7, 233.1], 0.14, 0.35),
		"gate": Synth.tone(200.0, 1.4, 1.6, 0.35, 0.7, 120.0),
		"door": Synth.tone(170.0, 0.2, 14.0, 0.35, 0.3, -90.0),
	}


func play(name: String, pitch := 1.0) -> void:
	for p in sfx:
		if not p.playing:
			p.stream = sounds[name]
			p.pitch_scale = pitch
			p.play()
			return


func play_town() -> void:
	if town.stream == null:
		town.stream = _town_loop()
	fight.stop()
	if not town.playing:
		town.play()
	town.volume_db = -10.0


func play_fight(type: StringName) -> void:
	fight.stream = _fight_loop(type)
	town.stop()
	fight.play()


## Where the fight loop is, in seconds, corrected for audio latency: used to start rhythm prompts on the beat.
func fight_time() -> float:
	if not fight.playing:
		return -1.0
	return fight.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


# --- loops ---------------------------------------------------------------------

## A slow, slightly out-of-tune music box over a soft drone: a lullaby you half remember.
func _town_loop() -> AudioStreamWAV:
	var notes := [0, 4, 7, 11, 9, 7, 4, 2, 0, 4, 7, 12, 11, 7, 9, -1]   # semitones above C5; -1 = rest
	var step := 0.75
	var length := notes.size() * step
	var buf := PackedFloat32Array()
	buf.resize(int(length * RATE))
	for i in buf.size():
		var t := float(i) / RATE
		var drone := sin(TAU * 130.8 * t) * 0.05 + sin(TAU * 196.0 * t + sin(t * 0.7)) * 0.035
		drone *= 0.7 + 0.3 * sin(TAU * t / length)
		buf[i] = drone
	for k in notes.size():
		if notes[k] < 0:
			continue
		var f := 523.25 * pow(2.0, notes[k] / 12.0) * 1.004
		_add_note(buf, k * step, f, 1.4, 3.2, 0.16, [1.0, 0.0, 0.3, 0.0, 0.12])
		_add_note(buf, k * step + 0.012, f * 0.5, 1.0, 4.0, 0.05, [1.0])
	return _wav(buf, true)


## Kick on every beat, a hat on the off-beat, a bass line in the memory's key.
func _fight_loop(type: StringName) -> AudioStreamWAV:
	var roots := { &"joy": 0, &"sorrow": -3, &"anger": -5, &"fear": -6, &"shame": -2, &"love": 2, &"self": 0 }
	var root := 110.0 * pow(2.0, roots.get(type, 0) / 12.0)
	var bars := 2
	var buf := PackedFloat32Array()
	buf.resize(int(BAR * bars * RATE))
	var bass := [0, 0, 7, 0, 3, 3, 10, 7]
	for b in bars * 4:
		var t0 := b * Rhythm.BEAT
		_add_kick(buf, t0)
		_add_noise(buf, t0 + Rhythm.BEAT * 0.5, 0.05, 0.12)
		if b % 2 == 1:
			_add_noise(buf, t0, 0.12, 0.08)                       # snare-ish
		var f: float = root * pow(2.0, bass[b % 8] / 12.0)
		_add_note(buf, t0, f, Rhythm.BEAT * 0.9, 5.0, 0.16, [1.0, 0.5, 0.25])
		_add_note(buf, t0 + Rhythm.BEAT * 0.5, f * 2.0, Rhythm.BEAT * 0.4, 9.0, 0.06, [1.0, 0.3])
	return _wav(buf, true)


func _add_note(buf: PackedFloat32Array, at: float, f: float, dur: float, decay: float, vol: float, harmonics: Array) -> void:
	var i0 := int(at * RATE)
	var n := int(dur * RATE)
	for i in n:
		var j := (i0 + i) % buf.size()
		var t := float(i) / RATE
		var s := 0.0
		for h in harmonics.size():
			s += sin(TAU * f * (h + 1) * t) * harmonics[h]
		var env := minf(1.0, t * 200.0) * exp(-decay * t)
		buf[j] += s * env * vol


func _add_kick(buf: PackedFloat32Array, at: float) -> void:
	var i0 := int(at * RATE)
	var phase := 0.0
	for i in int(0.18 * RATE):
		var t := float(i) / RATE
		phase += TAU * (50.0 + 120.0 * exp(-30.0 * t)) / RATE
		buf[(i0 + i) % buf.size()] += sin(phase) * exp(-14.0 * t) * 0.45


func _add_noise(buf: PackedFloat32Array, at: float, dur: float, vol: float) -> void:
	var i0 := int(at * RATE)
	var last := 0.0
	for i in int(dur * RATE):
		var t := float(i) / RATE
		var w := randf() * 2.0 - 1.0
		var hp := w - last                                         # crude high-pass: hiss, not rumble
		last = w
		buf[(i0 + i) % buf.size()] += hp * exp(-40.0 * t) * vol


func _arp(freqs: Array, gap: float, vol: float) -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int((freqs.size() * gap + 0.6) * RATE))
	for k in freqs.size():
		_add_note(buf, k * gap, freqs[k], 0.6, 6.0, vol, [1.0, 0.0, 0.2])
	return _wav(buf, false)


func _wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = buf.size()
	return w


func _player(db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = db
	add_child(p)
	return p
