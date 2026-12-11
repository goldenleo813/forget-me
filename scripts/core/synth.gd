class_name Synth
extends RefCounted
## Tiny sound effects generated in code, so the prototype needs no audio files.

const RATE := 22050


static func tone(freq: float, seconds: float, decay: float, volume := 0.4, noise := 0.0, slide := 0.0) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := freq + slide * t
		phase += TAU * f / RATE
		var s := sin(phase) * (1.0 - noise) + (randf() * 2.0 - 1.0) * noise
		s *= exp(-decay * t) * volume
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
