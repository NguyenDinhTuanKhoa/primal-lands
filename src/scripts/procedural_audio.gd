class_name ProceduralAudio
extends RefCounted

## Bộ tổng hợp SFX & Nhạc nền trực tiếp trong bộ nhớ (16-bit PCM WAV).
## Không phụ thuộc file ngoài, không bản quyền, khởi tạo một lần rồi dùng lại.

const SR := 22050
static var _cache := {}


static func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


static func sfx_place_wood() -> AudioStreamWAV:
	if _cache.has("place_wood"):
		return _cache["place_wood"]
	var n := int(SR * 0.14)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var lp := 0.0
	for i in n:
		var t := float(i) / SR
		var env := exp(-t / 0.032)
		var thud := sin(TAU * (135.0 - t * 280.0) * t) * env * 0.75
		lp = lp * 0.72 + rng.randf_range(-1.0, 1.0) * 0.28
		var knock := lp * exp(-t / 0.014) * 0.65
		buf[i] = clampf(thud + knock, -0.95, 0.95)
	_cache["place_wood"] = _make_wav(buf)
	return _cache["place_wood"]


static func sfx_break_wood() -> AudioStreamWAV:
	if _cache.has("break_wood"):
		return _cache["break_wood"]
	var n := int(SR * 0.22)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	var lp := 0.0
	for i in n:
		var t := float(i) / SR
		lp = lp * 0.60 + rng.randf_range(-1.0, 1.0) * 0.40
		var env := exp(-t / 0.045)
		var crack2 := exp(-absf(t - 0.065) / 0.012) * rng.randf_range(-0.7, 0.7)
		var body := sin(TAU * 96.0 * t) * exp(-t / 0.05) * 0.55
		buf[i] = clampf(lp * env * 0.8 + crack2 + body, -0.95, 0.95)
	_cache["break_wood"] = _make_wav(buf)
	return _cache["break_wood"]


static func sfx_door(opening: bool) -> AudioStreamWAV:
	var key := "door_open" if opening else "door_close"
	if _cache.has(key):
		return _cache[key]
	var n := int(SR * 0.18)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var f0 := 240.0 if opening else 340.0
	var f1 := 360.0 if opening else 190.0
	for i in n:
		var t := float(i) / SR
		var f := lerpf(f0, f1, clampf(t / 0.14, 0.0, 1.0))
		var creak := sin(TAU * f * t + sin(TAU * 28.0 * t) * 1.4) * exp(-t / 0.065) * 0.45
		var latch := sin(TAU * 150.0 * maxf(0.0, t - 0.09)) * exp(-absf(t - 0.10) / 0.012) * 0.55
		buf[i] = clampf(creak + latch, -0.9, 0.9)
	_cache[key] = _make_wav(buf)
	return _cache[key]


static func sfx_splash() -> AudioStreamWAV:
	if _cache.has("splash"):
		return _cache["splash"]
	var n := int(SR * 0.28)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	var lp := 0.0
	for i in n:
		var t := float(i) / SR
		lp = lp * 0.55 + rng.randf_range(-1.0, 1.0) * 0.45
		var bloop := sin(TAU * (320.0 + t * 900.0) * t) * exp(-t / 0.045) * 0.5
		var spray := lp * exp(-t / 0.09) * 0.65
		buf[i] = clampf(bloop + spray, -0.9, 0.9)
	_cache["splash"] = _make_wav(buf)
	return _cache["splash"]


static func sfx_sizzle() -> AudioStreamWAV:
	if _cache.has("sizzle"):
		return _cache["sizzle"]
	var n := int(SR * 0.32)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var prev := 0.0
	for i in n:
		var t := float(i) / SR
		var r := rng.randf_range(-1.0, 1.0)
		var hp := r - prev * 0.85
		prev = r
		buf[i] = clampf(hp * exp(-t / 0.14) * 0.45, -0.85, 0.85)
	_cache["sizzle"] = _make_wav(buf)
	return _cache["sizzle"]


static func sfx_boss_roar() -> AudioStreamWAV:
	if _cache.has("boss_roar"):
		return _cache["boss_roar"]
	var n := int(SR * 0.58)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var lp := 0.0
	for i in n:
		var t := float(i) / SR
		var f := lerpf(128.0, 58.0, clampf(t / 0.52, 0.0, 1.0)) + sin(TAU * 22.0 * t) * 10.0
		lp = lp * 0.68 + rng.randf_range(-1.0, 1.0) * 0.32
		var growl := sin(TAU * f * t) * 0.55 + sin(TAU * f * 1.5 * t) * 0.30 + lp * 0.45
		var env := clampf(t / 0.04, 0.0, 1.0) * exp(-maxf(0.0, t - 0.12) / 0.24)
		buf[i] = clampf(growl * env * 0.88, -0.95, 0.95)
	_cache["boss_roar"] = _make_wav(buf)
	return _cache["boss_roar"]


static func sfx_animal(species: String) -> AudioStreamWAV:
	var key := "animal_" + species
	if _cache.has(key):
		return _cache[key]
	var n := int(SR * 0.24)
	var buf := PackedFloat32Array()
	buf.resize(n)
	if species == "pigeon":
		for i in n:
			var t := float(i) / SR
			var f := 490.0 + sin(TAU * 18.0 * t) * 32.0 - t * 90.0
			var env := clampf(t / 0.03, 0.0, 1.0) * exp(-t / 0.16)
			buf[i] = clampf(sin(TAU * f * t) * env * 0.45, -0.75, 0.75)
	elif species == "goat" or species == "sheep":
		var base_f := 340.0 if species == "sheep" else 300.0
		for i in n:
			var t := float(i) / SR
			var vib := sin(TAU * 26.0 * t) * 18.0
			var f := base_f + vib - t * 60.0
			var v := (sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.3) * exp(-t / 0.14)
			buf[i] = clampf(v * 0.65, -0.85, 0.85)
	elif species == "boar":
		for i in n:
			var t := float(i) / SR
			var f := 135.0 + sin(TAU * 38.0 * t) * 22.0
			var v := (sin(TAU * f * t) * 0.65 + sin(TAU * f * 1.5 * t) * 0.35) * exp(-t / 0.12)
			buf[i] = clampf(v * 0.7, -0.85, 0.85)
	elif species == "rabbit":
		for i in n:
			var t := float(i) / SR
			var v := sin(TAU * (880.0 + t * 320.0) * t) * exp(-t / 0.045)
			buf[i] = clampf(v * 0.45, -0.8, 0.8)
	elif species in ["triceratops", "stegosaurus", "ankylosaurus", "tortoise"]:
		# Tiếng rống trầm vang tiền sử của khủng long bọc giáp / sừng
		var base_low := 78.0 if species == "ankylosaurus" else (105.0 if species == "stegosaurus" else 92.0)
		for i in n:
			var t := float(i) / SR
			var f := base_low - t * 26.0 + sin(TAU * 18.0 * t) * 8.0
			var v := (sin(TAU * f * t) * 0.7 + sin(TAU * f * 2.0 * t) * 0.3) * exp(-t / 0.18)
			buf[i] = clampf(v * 0.75, -0.9, 0.9)
	elif species in ["parasaur", "deer"]:
		# Tiếng ngân vang thanh thoát của Parasaur / Hươu Sao
		var f0 := 310.0 if species == "deer" else 240.0
		for i in n:
			var t := float(i) / SR
			var f := lerpf(f0, f0 + 140.0, clampf(t / 0.16, 0.0, 1.0))
			var v := (sin(TAU * f * t) * 0.65 + sin(TAU * f * 1.5 * t) * 0.3) * exp(-t / 0.16)
			buf[i] = clampf(v * 0.65, -0.85, 0.85)
	elif species in ["raptor", "pterosaur", "fox"]:
		# Tiếng kêu sắc cao của Raptor / Dực Long / Cáo Đỏ
		var rng := RandomNumberGenerator.new()
		rng.seed = 909
		var top_f := 780.0 if species == "pterosaur" else (540.0 if species == "fox" else 620.0)
		for i in n:
			var t := float(i) / SR
			var f := top_f - t * 1050.0
			var screech := sin(TAU * maxf(120.0, f) * t) * 0.55 + rng.randf_range(-0.3, 0.3)
			buf[i] = clampf(screech * exp(-t / 0.11) * 0.70, -0.9, 0.9)
	elif species == "duck":
		# Vịt kêu cạp cạp trầm ấm
		for i in n:
			var t := float(i) / SR
			var f := 255.0 + sin(TAU * 42.0 * t) * 28.0
			var env := exp(-t / 0.07) + (exp(-maxf(0.0, t - 0.10) / 0.06) if t >= 0.10 else 0.0)
			buf[i] = clampf((sin(TAU * f * t) * 0.55 + sin(TAU * f * 3.0 * t) * 0.25) * env * 0.65, -0.85, 0.85)
	elif species == "mole":
		# Chuột chũi chít nhẹ kèm tiếng cào đất
		for i in n:
			var t := float(i) / SR
			var v := sin(TAU * (720.0 - t * 400.0) * t) * exp(-t / 0.06)
			buf[i] = clampf(v * 0.5, -0.8, 0.8)
	elif species == "mammoth":
		# Tiếng rống kèn voi ma mút vang rền hùng vĩ
		for i in n:
			var t := float(i) / SR
			var f := lerpf(165.0, 390.0, clampf(t / 0.11, 0.0, 1.0)) - maxf(0.0, t - 0.11) * 520.0
			var vib := sin(TAU * 28.0 * t) * 14.0
			var v := (sin(TAU * (f + vib) * t) * 0.65 + sin(TAU * (f + vib) * 2.0 * t) * 0.30) * exp(-t / 0.19)
			buf[i] = clampf(v * 0.80, -0.9, 0.9)
	elif species in ["crocodile", "polar_bear"]:
		# Tiếng gầm trầm hung dữ của Cá Sấu / Gấu Bắc Cực
		var rng := RandomNumberGenerator.new()
		rng.seed = 717 if species == "crocodile" else 818
		var base_g := 88.0 if species == "polar_bear" else 110.0
		for i in n:
			var t := float(i) / SR
			var f := base_g - t * 45.0 + sin(TAU * 24.0 * t) * 12.0
			var grit := rng.randf_range(-0.28, 0.28)
			var v := (sin(TAU * f * t) * 0.62 + sin(TAU * f * 1.5 * t) * 0.25 + grit) * exp(-t / 0.16)
			buf[i] = clampf(v * 0.78, -0.9, 0.9)
	elif species == "penguin":
		# Chim cánh cụt kêu "quéc quéc" vui tai
		for i in n:
			var t := float(i) / SR
			var e1 := exp(-t / 0.045)
			var e2 := exp(-maxf(0.0, t - 0.10) / 0.05) if t >= 0.10 else 0.0
			var s1 := sin(TAU * (460.0 + t * 240.0) * t) * e1
			var s2 := sin(TAU * (520.0 + maxf(0.0, t - 0.10) * 180.0) * maxf(0.0, t - 0.10)) * e2
			buf[i] = clampf((s1 + s2) * 0.55, -0.85, 0.85)
	elif species == "heron":
		# Tiếng chim cò kêu thanh trong miền sông nước
		for i in n:
			var t := float(i) / SR
			var f := 640.0 - t * 620.0 + sin(TAU * 30.0 * t) * 20.0
			buf[i] = clampf(sin(TAU * maxf(240.0, f) * t) * exp(-t / 0.12) * 0.55, -0.8, 0.8)
	elif species == "monkey":
		# Tiếng khỉ chí choé 2 nhịp nhanh tinh nghịch
		for i in n:
			var t := float(i) / SR
			var e1 := exp(-t / 0.038)
			var e2 := exp(-maxf(0.0, t - 0.095) / 0.045) if t >= 0.095 else 0.0
			var s1 := sin(TAU * (760.0 + sin(TAU * 35.0 * t) * 90.0) * t) * e1
			var s2 := sin(TAU * (880.0 + sin(TAU * 42.0 * t) * 110.0) * maxf(0.0, t - 0.095)) * e2
			buf[i] = clampf((s1 + s2) * 0.58, -0.85, 0.85)
	elif species == "arctic_fox":
		# Cáo tuyết kêu yip cao thanh mảnh
		for i in n:
			var t := float(i) / SR
			var f := 820.0 - t * 900.0
			buf[i] = clampf(sin(TAU * maxf(260.0, f) * t) * exp(-t / 0.085) * 0.52, -0.8, 0.8)
	else:
		# Gà cục tác 2 nhịp ngắn
		for i in n:
			var t := float(i) / SR
			var e1 := exp(-t / 0.030)
			var e2 := exp(-maxf(0.0, t - 0.09) / 0.038) if t >= 0.09 else 0.0
			var c1 := sin(TAU * (580.0 - t * 900.0) * t) * e1
			var c2 := sin(TAU * (660.0 - (t - 0.09) * 700.0) * maxf(0.0, t - 0.09)) * e2
			buf[i] = clampf((c1 + c2) * 0.55, -0.85, 0.85)
	_cache[key] = _make_wav(buf)
	return _cache[key]


static func sfx_rain_loop() -> AudioStreamWAV:
	if _cache.has("rain_loop"):
		return _cache["rain_loop"]
	var n := int(SR * 2.0)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var lp := 0.0
	for i in n:
		var r := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.76 + r * 0.24
		var drop := 0.0
		if rng.randf() < 0.0025:
			drop = rng.randf_range(-0.35, 0.35)
		buf[i] = clampf((r * 0.16 + lp * 0.35 + drop) * 0.55, -0.8, 0.8)
	# Crossfade nhẹ 2 đầu để loop mượt không bị click
	var fade := 512
	for i in fade:
		var a := float(i) / float(fade)
		buf[i] = buf[i] * a + buf[n - fade + i] * (1.0 - a)
	_cache["rain_loop"] = _make_wav(buf, true)
	return _cache["rain_loop"]


static func music_day() -> AudioStreamWAV:
	if _cache.has("music_day"):
		return _cache["music_day"]
	# Giai điệu đàn gảy ngũ cung êm dịu 12 giây (C4, D4, E4, G4, A4, C5)
	var dur := 12.0
	var n := int(SR * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes := [
		[0.2, 261.63], [1.0, 329.63], [1.8, 392.00], [2.6, 440.00],
		[3.8, 392.00], [4.6, 329.63], [5.4, 293.66],
		[6.8, 261.63], [7.6, 392.00], [8.4, 523.25], [9.4, 440.00], [10.3, 392.00]
	]
	for item in notes:
		var start_i := int(float(item[0]) * SR)
		var freq := float(item[1])
		var len_i := mini(int(SR * 1.45), n - start_i)
		for k in len_i:
			var t := float(k) / SR
			var env := (1.0 - exp(-t / 0.008)) * exp(-t / 0.48)
			var s := (sin(TAU * freq * t) * 0.68 + sin(TAU * freq * 2.0 * t) * 0.22 * exp(-t / 0.18)) * env
			buf[start_i + k] = clampf(buf[start_i + k] + s * 0.26, -0.85, 0.85)
	_cache["music_day"] = _make_wav(buf, true)
	return _cache["music_day"]


static func music_night() -> AudioStreamWAV:
	if _cache.has("music_night"):
		return _cache["music_night"]
	var dur := 12.0
	var n := int(SR * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var chords := [
		[0.0, 220.00], [2.2, 261.63], [4.5, 196.00], [7.2, 174.61], [9.6, 220.00]
	]
	for item in chords:
		var start_i := int(float(item[0]) * SR)
		var freq := float(item[1])
		var len_i := mini(int(SR * 2.8), n - start_i)
		for k in len_i:
			var t := float(k) / SR
			var att := clampf(t / 0.45, 0.0, 1.0)
			var dec := exp(-maxf(0.0, t - 0.45) / 1.1)
			var s := (sin(TAU * freq * t) * 0.6 + sin(TAU * freq * 1.5 * t) * 0.25) * att * dec
			buf[start_i + k] = clampf(buf[start_i + k] + s * 0.20, -0.85, 0.85)
	_cache["music_night"] = _make_wav(buf, true)
	return _cache["music_night"]
