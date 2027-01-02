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


static func _syllable_env(t: float, start_t: float, attack: float, hold: float, release: float) -> float:
	if t < start_t:
		return 0.0
	var lt := t - start_t
	if lt < attack:
		return clampf(lt / maxf(0.001, attack), 0.0, 1.0)
	if lt < attack + hold:
		return 1.0
	return exp(-(lt - attack - hold) / maxf(0.005, release))


static func sfx_animal(species: String) -> AudioStreamWAV:
	var key := "animal_" + species
	if _cache.has(key):
		return _cache[key]
	if species == "boss_rex":
		return sfx_boss_roar()

	var dur := 0.30
	match species:
		"pigeon", "goat", "sheep", "deer", "heron", "seal", "monkey", "fowl", "duck", "penguin", "panda", "flamingo", "reindeer", "otter":
			dur = 0.36
		"triceratops", "stegosaurus", "ankylosaurus", "parasaur", "pterosaur", "crocodile", "polar_bear", "plesiosaur", "narwhal", "cow", "horse", "peacock", "dolphin":
			dur = 0.44
		"mammoth", "brachiosaurus":
			dur = 0.50
		"glow_jelly", "enemy_shadow":
			dur = 0.40
		"rabbit", "mole", "crab", "koi_fish":
			dur = 0.24

	var n := int(SR * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(species.hash()) + 1337
	var ph := 0.0
	var ph2 := 0.0
	var lp := 0.0

	match species:
		"pigeon":
			# Tiếng bồ câu "gù... gù-u" mềm mại, rung cổ họng ấm
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.025, 0.055, 0.055)
				var e2 := _syllable_env(t, 0.14, 0.025, 0.075, 0.075)
				var trill := 0.78 + 0.22 * sin(TAU * 19.0 * t)
				var f := (350.0 - t * 90.0) if t < 0.14 else (385.0 - (t - 0.14) * 140.0)
				ph += TAU * maxf(180.0, f) / SR
				lp = lp * 0.85 + rng.randf_range(-1.0, 1.0) * 0.15
				var voice := sin(ph) * 0.68 + sin(ph * 2.0) * 0.22 + lp * 0.12
				buf[i] = clampf(voice * (e1 * 0.75 + e2) * trill * 0.56, -0.82, 0.82)

		"fowl":
			# Gà cục tác 3 nhịp tự nhiên "cục-cục-tác"
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.008, 0.022, 0.028)
				var e2 := _syllable_env(t, 0.085, 0.008, 0.022, 0.028)
				var e3 := _syllable_env(t, 0.175, 0.014, 0.055, 0.065)
				var f := 430.0
				if t < 0.085:
					f = 440.0 - t * 650.0
				elif t < 0.175:
					f = 475.0 - (t - 0.085) * 620.0
				else:
					f = 620.0 - (t - 0.175) * 950.0
				ph += TAU * maxf(240.0, f) / SR
				lp = lp * 0.72 + rng.randf_range(-1.0, 1.0) * 0.28
				var cluck := sin(ph) * 0.55 + sin(ph * 2.0) * 0.30 + sin(ph * 3.0) * 0.15 + lp * 0.18
				buf[i] = clampf(cluck * (e1 * 0.75 + e2 * 0.82 + e3) * 0.58, -0.85, 0.85)

		"duck":
			# Vịt kêu "quạc-quạc" khàn mũi tự nhiên
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.012, 0.045, 0.042)
				var e2 := _syllable_env(t, 0.135, 0.012, 0.055, 0.055)
				var f := 255.0 + sin(TAU * 34.0 * t) * 18.0 - (t * 45.0)
				ph += TAU * maxf(160.0, f) / SR
				var reed := sin(ph) * 0.42 + sin(ph * 2.0) * 0.28 + sin(ph * 3.0) * 0.22 + sin(ph * 5.0) * 0.12
				buf[i] = clampf(reed * (e1 + e2 * 0.92) * 0.62, -0.85, 0.85)

		"goat", "sheep":
			# Dê "be-e-e" / Cừu "bê-ê-ê" có rung hàm tự nhiên
			var base_f := 250.0 if species == "sheep" else 315.0
			var vib_hz := 20.0 if species == "sheep" else 26.0
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.024, 0.14, 0.095)
				var f := base_f - t * 65.0 + sin(TAU * vib_hz * t) * 16.0
				ph += TAU * maxf(150.0, f) / SR
				var nasal := sin(ph) * 0.52 + sin(ph * 2.0) * 0.30 + sin(ph * 3.0) * (0.12 if species == "sheep" else 0.20)
				var amp_mod := 0.82 + 0.18 * sin(TAU * vib_hz * t)
				buf[i] = clampf(nasal * env * amp_mod * 0.62, -0.85, 0.85)

		"boar":
			# Heo rừng khịt mũi + ụt ịt trầm
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.015, 0.045, 0.045)
				var e2 := _syllable_env(t, 0.12, 0.015, 0.055, 0.065)
				var f := 118.0 - t * 55.0 + sin(TAU * 32.0 * t) * 14.0
				ph += TAU * maxf(65.0, f) / SR
				lp = lp * 0.62 + rng.randf_range(-1.0, 1.0) * 0.38
				var grunt := sin(ph) * 0.55 + sin(ph * 2.0) * 0.26 + lp * 0.34
				buf[i] = clampf(grunt * (e1 * 0.85 + e2) * 0.68, -0.85, 0.85)

		"rabbit":
			# Thỏ chít nhẹ 2 tiếng + giậm chân sau khẽ
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.008, 0.025, 0.028)
				var e2 := _syllable_env(t, 0.095, 0.008, 0.022, 0.032)
				var f := 920.0 + sin(TAU * 22.0 * t) * 120.0
				ph += TAU * f / SR
				ph2 += TAU * 78.0 / SR
				var thump := sin(ph2) * _syllable_env(t, 0.01, 0.004, 0.01, 0.035) * 0.28
				buf[i] = clampf((sin(ph) * (e1 + e2 * 0.85) * 0.42 + thump), -0.80, 0.80)

		"deer":
			# Hươu sao kêu thanh vang trong rừng
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.028, 0.11, 0.10)
				var f := lerpf(380.0, 265.0, clampf(t / 0.28, 0.0, 1.0)) + sin(TAU * 14.0 * t) * 8.0
				ph += TAU * f / SR
				lp = lp * 0.82 + rng.randf_range(-1.0, 1.0) * 0.18
				var call := sin(ph) * 0.64 + sin(ph * 2.0) * 0.24 + lp * 0.10
				buf[i] = clampf(call * env * 0.58, -0.85, 0.85)

		"fox", "arctic_fox":
			# Cáo đỏ / Cáo tuyết kêu yip linh hoạt 2 nhịp
			var base_fx := 680.0 if species == "arctic_fox" else 520.0
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.010, 0.032, 0.042)
				var e2 := _syllable_env(t, 0.11, 0.010, 0.028, 0.045)
				var lt := t if t < 0.11 else (t - 0.11)
				var f := base_fx + sin(clampf(lt / 0.07, 0.0, 1.0) * PI) * 240.0 - lt * 600.0
				ph += TAU * maxf(260.0, f) / SR
				lp = lp * 0.70 + rng.randf_range(-1.0, 1.0) * 0.30
				var yip := sin(ph) * 0.58 + sin(ph * 2.0) * 0.24 + lp * 0.16
				buf[i] = clampf(yip * (e1 + e2 * 0.85) * 0.55, -0.82, 0.82)

		"mole":
			# Chuột chũi chít + tiếng cào đất cát
			for i in n:
				var t := float(i) / SR
				var ec := _syllable_env(t, 0.0, 0.008, 0.03, 0.035)
				var es := _syllable_env(t, 0.09, 0.006, 0.025, 0.035) + _syllable_env(t, 0.16, 0.006, 0.02, 0.03)
				ph += TAU * maxf(320.0, 790.0 - t * 900.0) / SR
				lp = lp * 0.55 + rng.randf_range(-1.0, 1.0) * 0.45
				buf[i] = clampf((sin(ph) * ec * 0.44 + lp * es * 0.34), -0.80, 0.80)

		"tortoise":
			# Rùa cổ đại thở khò khè trầm ấm
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.035, 0.09, 0.10)
				ph += TAU * lerpf(96.0, 68.0, clampf(t / 0.28, 0.0, 1.0)) / SR
				lp = lp * 0.74 + rng.randf_range(-1.0, 1.0) * 0.26
				buf[i] = clampf((sin(ph) * 0.48 + lp * 0.36) * env * 0.62, -0.85, 0.85)

		"triceratops", "stegosaurus", "ankylosaurus":
			# Khủng long ăn cỏ khổng lồ rống trầm vang rền
			var base_d := 72.0 if species == "ankylosaurus" else (86.0 if species == "stegosaurus" else 98.0)
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.035, 0.18, 0.14)
				var f := lerpf(base_d, base_d * 0.72, clampf(t / 0.38, 0.0, 1.0)) + sin(TAU * 16.0 * t) * 6.0
				ph += TAU * f / SR
				lp = lp * 0.76 + rng.randf_range(-1.0, 1.0) * 0.24
				var bellow := sin(ph) * 0.56 + sin(ph * 2.0) * 0.26 + sin(ph * 3.0) * 0.12 + lp * 0.20
				buf[i] = clampf(bellow * env * 0.74, -0.90, 0.90)

		"parasaur":
			# Khủng long mào dài Parasaurolophus thổi kèn mào vang đặc trưng
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.04, 0.19, 0.14)
				var arc := sin(clampf(t / 0.34, 0.0, 1.0) * PI)
				var f := 210.0 + arc * 125.0 + sin(TAU * 12.0 * t) * 5.0
				ph += TAU * f / SR
				var horn := sin(ph) * 0.54 + sin(ph * 2.0) * 0.30 + sin(ph * 3.0) * 0.14
				buf[i] = clampf(horn * env * 0.68, -0.88, 0.88)

		"pterosaur":
			# Dực long kêu vút cao giữa tầng không
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.02, 0.15, 0.14)
				var f := lerpf(920.0, 480.0, clampf(t / 0.38, 0.0, 1.0)) + sin(TAU * 28.0 * t) * 26.0
				ph += TAU * f / SR
				lp = lp * 0.68 + rng.randf_range(-1.0, 1.0) * 0.32
				var cry := sin(ph) * 0.52 + sin(ph * 2.0) * 0.22 + lp * 0.24
				buf[i] = clampf(cry * env * 0.64, -0.88, 0.88)

		"raptor":
			# Raptor sủa bầy sắc + khè rít săn mồi
			for i in n:
				var t := float(i) / SR
				var e_bark := _syllable_env(t, 0.0, 0.008, 0.055, 0.055)
				var e_hiss := _syllable_env(t, 0.11, 0.015, 0.07, 0.085)
				var f := lerpf(640.0, 310.0, clampf(t / 0.13, 0.0, 1.0)) + sin(TAU * 36.0 * t) * 24.0
				ph += TAU * f / SR
				lp = lp * 0.52 + rng.randf_range(-1.0, 1.0) * 0.48
				var bark := (sin(ph) * 0.56 + sin(ph * 2.0) * 0.26) * e_bark
				var hiss := lp * 0.45 * e_hiss
				buf[i] = clampf((bark + hiss) * 0.68, -0.90, 0.90)

		"crocodile", "polar_bear":
			# Cá sấu rền cổ họng / Gấu bắc cực gầm trầm ngực
			var f_hi := 94.0 if species == "polar_bear" else 82.0
			var f_lo := 58.0 if species == "polar_bear" else 52.0
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.032, 0.18, 0.14)
				var f := lerpf(f_hi, f_lo, clampf(t / 0.36, 0.0, 1.0)) + sin(TAU * 22.0 * t) * 9.0
				ph += TAU * f / SR
				lp = lp * 0.66 + rng.randf_range(-1.0, 1.0) * 0.34
				var roar := sin(ph) * 0.54 + sin(ph * 1.5) * 0.24 + sin(ph * 2.0) * 0.14 + lp * 0.32
				buf[i] = clampf(roar * env * 0.74, -0.90, 0.90)

		"heron":
			# Chim cò kêu khàn thanh miền sông nước
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.016, 0.09, 0.10)
				var f := lerpf(620.0, 390.0, clampf(t / 0.26, 0.0, 1.0)) + sin(TAU * 28.0 * t) * 20.0
				ph += TAU * f / SR
				lp = lp * 0.65 + rng.randf_range(-1.0, 1.0) * 0.35
				var squawk := sin(ph) * 0.50 + sin(ph * 2.0) * 0.24 + lp * 0.22
				buf[i] = clampf(squawk * env * 0.58, -0.84, 0.84)

		"monkey":
			# Khỉ chí choé 3 nhịp tinh nghịch "chít-khẹc-khẹc"
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.008, 0.028, 0.032)
				var e2 := _syllable_env(t, 0.10, 0.008, 0.030, 0.032)
				var e3 := _syllable_env(t, 0.205, 0.008, 0.035, 0.045)
				var base_m := 690.0 if t < 0.10 else (820.0 if t < 0.205 else 920.0)
				var f := base_m + sin(TAU * 36.0 * t) * 75.0
				ph += TAU * f / SR
				var chat := sin(ph) * 0.62 + sin(ph * 2.0) * 0.24
				buf[i] = clampf(chat * (e1 * 0.85 + e2 + e3 * 0.92) * 0.56, -0.85, 0.85)

		"mammoth":
			# Voi ma mút rống kèn vang dội đầy uy lực
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.032, 0.22, 0.15)
				var rise := clampf(t / 0.14, 0.0, 1.0)
				var fall := clampf((t - 0.16) / 0.28, 0.0, 1.0)
				var f := lerpf(165.0, 425.0, rise) - fall * 155.0 + sin(TAU * 24.0 * t) * 14.0
				ph += TAU * maxf(110.0, f) / SR
				var brass := sin(ph) * 0.48 + sin(ph * 2.0) * 0.28 + sin(ph * 3.0) * 0.16 + sin(ph * 4.0) * 0.08
				buf[i] = clampf(brass * env * 0.78, -0.92, 0.92)

		"penguin":
			# Chim cánh cụt kêu "quéc-quéc" rộn ràng
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.012, 0.05, 0.045)
				var e2 := _syllable_env(t, 0.145, 0.012, 0.055, 0.055)
				var f := (465.0 + t * 480.0) if t < 0.145 else (535.0 + (t - 0.145) * 420.0)
				ph += TAU * f / SR
				var bray := sin(ph) * 0.50 + sin(ph * 2.0) * 0.28 + sin(ph * 3.0) * 0.16
				buf[i] = clampf(bray * (e1 + e2) * 0.56, -0.84, 0.84)

		"cave_bat":
			# Dơi hang đá phát sóng chít chít cao + vỗ cánh da
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.005, 0.015, 0.022)
				var e2 := _syllable_env(t, 0.085, 0.005, 0.015, 0.022)
				var e3 := _syllable_env(t, 0.17, 0.005, 0.015, 0.025)
				var lt := fmod(t, 0.085)
				var f := lerpf(1550.0, 960.0, clampf(lt / 0.045, 0.0, 1.0))
				ph += TAU * f / SR
				lp = lp * 0.78 + rng.randf_range(-1.0, 1.0) * 0.22
				var wing := lp * _syllable_env(t, 0.03, 0.015, 0.04, 0.05) * 0.24
				buf[i] = clampf((sin(ph) * (e1 + e2 + e3) * 0.45 + wing), -0.82, 0.82)

		"seal":
			# Hải cẩu sủa vui tai "âu-âu"
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.014, 0.055, 0.055)
				var e2 := _syllable_env(t, 0.15, 0.014, 0.06, 0.065)
				var lt := t if t < 0.15 else (t - 0.15)
				var f := lerpf(355.0, 225.0, clampf(lt / 0.12, 0.0, 1.0)) + sin(TAU * 22.0 * t) * 10.0
				ph += TAU * f / SR
				var bark := sin(ph) * 0.56 + sin(ph * 2.0) * 0.28 + sin(ph * 3.0) * 0.10
				buf[i] = clampf(bark * (e1 + e2 * 0.92) * 0.60, -0.85, 0.85)

		"narwhal":
			# Cá voi kỳ lân ngân tiếng sáo biển Bắc Cực + tiếng click định vị
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.045, 0.18, 0.14)
				var f := 390.0 + sin(clampf(t / 0.36, 0.0, 1.0) * PI) * 230.0
				ph += TAU * f / SR
				var song := (sin(ph) * 0.72 + sin(ph * 2.0) * 0.20) * env
				var click := 0.0
				for ct in [0.04, 0.11, 0.18]:
					if t >= ct and t < ct + 0.008:
						click += sin(TAU * 1350.0 * (t - ct)) * exp(-(t - ct) / 0.003) * 0.30
				buf[i] = clampf((song * 0.55 + click), -0.82, 0.82)

		"plesiosaur":
			# Khủng long nước Plesiosaur ngân vang dưới mặt hồ
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.05, 0.18, 0.15)
				var f := 155.0 + sin(clampf(t / 0.38, 0.0, 1.0) * PI) * 95.0
				ph += TAU * f / SR
				var whale := sin(ph) * 0.65 + sin(ph * 2.0) * 0.25 + sin(ph * 3.0) * 0.08
				buf[i] = clampf(whale * env * 0.66, -0.86, 0.86)

		"koi_fish":
			# Cá Koi đớp mồi tạo bọt nước "bloop"
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.008, 0.03, 0.055)
				var f := lerpf(280.0, 620.0, clampf(t / 0.09, 0.0, 1.0))
				ph += TAU * f / SR
				lp = lp * 0.72 + rng.randf_range(-1.0, 1.0) * 0.28
				buf[i] = clampf((sin(ph) * 0.65 + lp * 0.22) * env * 0.52, -0.80, 0.80)

		"mudskipper":
			# Cá thòi lòi kêu ộp bọt bùn vui nhộn
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.010, 0.035, 0.04)
				var e2 := _syllable_env(t, 0.11, 0.010, 0.04, 0.05)
				var lt := t if t < 0.11 else (t - 0.11)
				var f := lerpf(225.0, 365.0, clampf(lt / 0.08, 0.0, 1.0))
				ph += TAU * f / SR
				buf[i] = clampf((sin(ph) * 0.62 + sin(ph * 2.0) * 0.24) * (e1 + e2) * 0.54, -0.82, 0.82)

		"sea_turtle":
			# Rùa biển trồi lên thở khẽ kèm sóng nước
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.03, 0.08, 0.10)
				ph += TAU * lerpf(160.0, 115.0, clampf(t / 0.24, 0.0, 1.0)) / SR
				lp = lp * 0.78 + rng.randf_range(-1.0, 1.0) * 0.22
				buf[i] = clampf((sin(ph) * 0.35 + lp * 0.42) * env * 0.52, -0.80, 0.80)

		"crab":
			# Cua đá kẹp càng lách cách 2 tiếng + bọt khí
			for i in n:
				var t := float(i) / SR
				var c1 := _syllable_env(t, 0.0, 0.003, 0.006, 0.016)
				var c2 := _syllable_env(t, 0.075, 0.003, 0.006, 0.016)
				var eb := _syllable_env(t, 0.13, 0.008, 0.02, 0.035)
				ph += TAU * 1180.0 / SR
				ph2 += TAU * lerpf(460.0, 740.0, clampf((t - 0.13) / 0.06, 0.0, 1.0)) / SR
				var clack := (sin(ph) * 0.5 + sin(ph * 1.7) * 0.35) * (c1 + c2)
				buf[i] = clampf((clack * 0.58 + sin(ph2) * eb * 0.32), -0.82, 0.82)

		"glow_jelly":
			# Sứa phát sáng ngân chuông pha lê huyền ảo
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.035, 0.09, 0.16)
				ph += TAU * 660.0 / SR
				ph2 += TAU * 990.0 / SR
				var shimmer := 0.82 + 0.18 * sin(TAU * 9.0 * t)
				buf[i] = clampf((sin(ph) * 0.58 + sin(ph2) * 0.28) * env * shimmer * 0.46, -0.80, 0.80)

		"enemy_shadow":
			# Bóng đêm rít gió u ám
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.04, 0.14, 0.14)
				var f := lerpf(165.0, 108.0, clampf(t / 0.36, 0.0, 1.0)) + sin(TAU * 15.0 * t) * 12.0
				ph += TAU * f / SR
				lp = lp * 0.62 + rng.randf_range(-1.0, 1.0) * 0.38
				buf[i] = clampf((sin(ph) * 0.40 + sin(ph * 1.48) * 0.22 + lp * 0.42) * env * 0.60, -0.85, 0.85)

		"cow":
			# Bò sữa rống "mò-ò-ò" trầm ấm vang đồng cỏ
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.045, 0.20, 0.14)
				var f := lerpf(142.0, 112.0, clampf(t / 0.40, 0.0, 1.0)) + sin(TAU * 9.0 * t) * 4.5
				ph += TAU * f / SR
				var moo := sin(ph) * 0.56 + sin(ph * 2.0) * 0.30 + sin(ph * 3.0) * 0.14
				buf[i] = clampf(moo * env * 0.68, -0.88, 0.88)

		"horse":
			# Ngựa hí vang rộn ràng 3 nhịp rung thanh quản
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.02, 0.22, 0.14)
				var vib := sin(TAU * 28.0 * t) * 55.0
				var f := lerpf(640.0, 340.0, clampf(t / 0.38, 0.0, 1.0)) + vib
				ph += TAU * maxf(200.0, f) / SR
				lp = lp * 0.70 + rng.randf_range(-1.0, 1.0) * 0.30
				var neigh := (sin(ph) * 0.56 + sin(ph * 2.0) * 0.26 + lp * 0.18) * (0.78 + 0.22 * sin(TAU * 28.0 * t))
				buf[i] = clampf(neigh * env * 0.64, -0.88, 0.88)

		"panda":
			# Gấu trúc kêu "bê-chít" hiền lành dễ thương
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.018, 0.12, 0.10)
				var f := 390.0 + sin(TAU * 22.0 * t) * 26.0 - t * 180.0
				ph += TAU * maxf(220.0, f) / SR
				var bleat := sin(ph) * 0.62 + sin(ph * 2.0) * 0.25
				buf[i] = clampf(bleat * env * 0.56, -0.84, 0.84)

		"peacock":
			# Chim công ngân tiếng gọi "mi-ao" vang rừng nhiệt đới
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.025, 0.18, 0.14)
				var f := (780.0 + t * 520.0) if t < 0.15 else lerpf(860.0, 460.0, clampf((t - 0.15) / 0.25, 0.0, 1.0))
				ph += TAU * f / SR
				var cry := sin(ph) * 0.54 + sin(ph * 2.0) * 0.28 + sin(ph * 3.0) * 0.14
				buf[i] = clampf(cry * env * 0.58, -0.85, 0.85)

		"brachiosaurus":
			# Khủng long cổ dài ngân tiếng kèn trầm ấm vang dội kỷ Jura
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.055, 0.24, 0.16)
				var f := 130.0 + sin(clampf(t / 0.42, 0.0, 1.0) * PI) * 85.0
				ph += TAU * f / SR
				var call := sin(ph) * 0.58 + sin(ph * 2.0) * 0.26 + sin(ph * 3.0) * 0.12
				buf[i] = clampf(call * env * 0.72, -0.90, 0.90)

		"reindeer":
			# Tuần lộc Bắc Cực khịt ấm + tiếng lục lạc móng nhẹ
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.02, 0.11, 0.10)
				var f := lerpf(240.0, 175.0, clampf(t / 0.25, 0.0, 1.0)) + sin(TAU * 18.0 * t) * 10.0
				ph += TAU * f / SR
				ph2 += TAU * 1850.0 / SR
				var chime := sin(ph2) * _syllable_env(t, 0.04, 0.003, 0.01, 0.045) * 0.22
				buf[i] = clampf((sin(ph) * 0.58 + sin(ph * 2.0) * 0.24) * env * 0.58 + chime, -0.84, 0.84)

		"flamingo":
			# Hồng hạc kêu "quàng-quạc" thanh nhịp đôi vùng đầm lầy
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.012, 0.05, 0.045)
				var e2 := _syllable_env(t, 0.14, 0.012, 0.06, 0.055)
				var f := 395.0 + sin(TAU * 30.0 * t) * 18.0
				ph += TAU * f / SR
				var honk := sin(ph) * 0.48 + sin(ph * 2.0) * 0.30 + sin(ph * 3.0) * 0.18
				buf[i] = clampf(honk * (e1 + e2 * 0.92) * 0.56, -0.84, 0.84)

		"dog":
			# Chó Phú Quốc sủa ấm vang 2 nhịp "gâu-gâu"
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.008, 0.042, 0.048)
				var e2 := _syllable_env(t, 0.14, 0.008, 0.048, 0.055)
				var lt := t if t < 0.14 else (t - 0.14)
				var f := lerpf(360.0, 175.0, clampf(lt / 0.095, 0.0, 1.0)) + sin(TAU * 26.0 * t) * 16.0
				ph += TAU * maxf(110.0, f) / SR
				lp = lp * 0.64 + rng.randf_range(-1.0, 1.0) * 0.36
				var bark := sin(ph) * 0.54 + sin(ph * 2.0) * 0.28 + lp * 0.22
				buf[i] = clampf(bark * (e1 + e2 * 0.92) * 0.66, -0.88, 0.88)

		"cat":
			# Mèo tam thể kêu "meo~" ngân mềm mại
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.025, 0.16, 0.13)
				var arc := sin(clampf(t / 0.32, 0.0, 1.0) * PI)
				var f := 520.0 + arc * 320.0 - t * 220.0
				ph += TAU * maxf(320.0, f) / SR
				var meow := sin(ph) * 0.58 + sin(ph * 2.0) * 0.28 + sin(ph * 3.0) * 0.10
				buf[i] = clampf(meow * env * 0.56, -0.84, 0.84)

		"buffalo":
			# Trâu nước kêu "nghé-ò" trầm ấm đồng quê
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.04, 0.20, 0.15)
				var f := lerpf(118.0, 88.0, clampf(t / 0.40, 0.0, 1.0)) + sin(TAU * 11.0 * t) * 5.0
				ph += TAU * f / SR
				lp = lp * 0.78 + rng.randf_range(-1.0, 1.0) * 0.22
				var low := sin(ph) * 0.54 + sin(ph * 2.0) * 0.28 + lp * 0.18
				buf[i] = clampf(low * env * 0.70, -0.88, 0.88)

		"elephant":
			# Voi rừng rống vòi vang dội uy nghi
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.028, 0.22, 0.15)
				var rise := clampf(t / 0.12, 0.0, 1.0)
				var fall := clampf((t - 0.15) / 0.28, 0.0, 1.0)
				var f := lerpf(210.0, 510.0, rise) - fall * 190.0 + sin(TAU * 28.0 * t) * 18.0
				ph += TAU * maxf(140.0, f) / SR
				var trump := sin(ph) * 0.46 + sin(ph * 2.0) * 0.28 + sin(ph * 3.0) * 0.16 + sin(ph * 4.0) * 0.10
				buf[i] = clampf(trump * env * 0.76, -0.90, 0.90)

		"tiger", "snow_leopard":
			# Hổ Đông Dương / Báo Tuyết gầm trầm uy lực
			var f_top := 125.0 if species == "snow_leopard" else 108.0
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.025, 0.19, 0.15)
				var f := lerpf(f_top, f_top * 0.62, clampf(t / 0.36, 0.0, 1.0)) + sin(TAU * 26.0 * t) * 11.0
				ph += TAU * f / SR
				lp = lp * 0.60 + rng.randf_range(-1.0, 1.0) * 0.40
				var growl := sin(ph) * 0.50 + sin(ph * 1.5) * 0.24 + lp * 0.36
				buf[i] = clampf(growl * env * 0.74, -0.90, 0.90)

		"bear":
			# Gấu nâu rừng già gầm ngực sâu ấm
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.03, 0.18, 0.14)
				var f := lerpf(88.0, 56.0, clampf(t / 0.36, 0.0, 1.0)) + sin(TAU * 18.0 * t) * 8.0
				ph += TAU * f / SR
				lp = lp * 0.66 + rng.randf_range(-1.0, 1.0) * 0.34
				var roar := sin(ph) * 0.54 + sin(ph * 2.0) * 0.22 + lp * 0.32
				buf[i] = clampf(roar * env * 0.74, -0.90, 0.90)

		"ostrich":
			# Đà điểu phát tiếng trống cổ trầm 2 nhịp "bùm-bùm"
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.015, 0.06, 0.06)
				var e2 := _syllable_env(t, 0.16, 0.015, 0.08, 0.08)
				var f := lerpf(135.0, 92.0, clampf(t / 0.32, 0.0, 1.0))
				ph += TAU * f / SR
				buf[i] = clampf((sin(ph) * 0.72 + sin(ph * 2.0) * 0.22) * (e1 + e2 * 0.95) * 0.64, -0.86, 0.86)

		"eagle":
			# Đại bàng đầu trắng rít cao vút bầu trời
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.015, 0.17, 0.14)
				var f := lerpf(1420.0, 780.0, clampf(t / 0.34, 0.0, 1.0)) + sin(TAU * 32.0 * t) * 34.0
				ph += TAU * f / SR
				var screech := sin(ph) * 0.62 + sin(ph * 2.0) * 0.22
				buf[i] = clampf(screech * env * 0.54, -0.84, 0.84)

		"swan":
			# Thiên nga trắng ngân tiếng kèn thanh tao trên mặt hồ
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.03, 0.14, 0.12)
				var f := 490.0 + sin(clampf(t / 0.28, 0.0, 1.0) * PI) * 145.0
				ph += TAU * f / SR
				var honk := sin(ph) * 0.62 + sin(ph * 2.0) * 0.26 + sin(ph * 3.0) * 0.10
				buf[i] = clampf(honk * env * 0.54, -0.84, 0.84)

		"manta_ray":
			# Cá đuối đại dương lướt sóng trầm êm
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.04, 0.14, 0.14)
				ph += TAU * lerpf(185.0, 130.0, clampf(t / 0.32, 0.0, 1.0)) / SR
				lp = lp * 0.82 + rng.randf_range(-1.0, 1.0) * 0.18
				buf[i] = clampf((sin(ph) * 0.48 + lp * 0.38) * env * 0.52, -0.82, 0.82)

		"frog":
			# Ếch xanh đầm lầy kêu "ộp-ộp" sống động 2 nhịp
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.008, 0.045, 0.045)
				var e2 := _syllable_env(t, 0.135, 0.008, 0.055, 0.055)
				var lt := t if t < 0.135 else (t - 0.135)
				var f := lerpf(210.0, 440.0, clampf(lt / 0.09, 0.0, 1.0)) + sin(TAU * 42.0 * t) * 28.0
				ph += TAU * f / SR
				var croak := sin(ph) * 0.56 + sin(ph * 2.0) * 0.30
				buf[i] = clampf(croak * (e1 + e2 * 0.95) * 0.58, -0.84, 0.84)

		"otter":
			# Rái cá sông chít líu lo vui nhộn
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.008, 0.03, 0.035)
				var e2 := _syllable_env(t, 0.09, 0.008, 0.03, 0.035)
				var e3 := _syllable_env(t, 0.18, 0.008, 0.035, 0.04)
				var f := 880.0 + sin(TAU * 32.0 * t) * 140.0
				ph += TAU * f / SR
				buf[i] = clampf((sin(ph) * 0.68 + sin(ph * 2.0) * 0.22) * (e1 + e2 + e3) * 0.50, -0.82, 0.82)

		"dolphin":
			# Cá heo xanh huýt sáo biển vui tươi + tiếng click sóng âm
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.015, 0.08, 0.06)
				var e2 := _syllable_env(t, 0.18, 0.015, 0.10, 0.08)
				var f := 950.0 + sin(TAU * 11.0 * t) * 320.0
				ph += TAU * f / SR
				buf[i] = clampf((sin(ph) * 0.72 + sin(ph * 2.0) * 0.18) * (e1 + e2) * 0.52, -0.84, 0.84)

		"lion":
			# Sư tử bờm vàng gầm vang trầm hùng sâu trong lồng ngực (82->52 Hz + formant gầm 165 Hz)
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.032, 0.22, 0.16)
				var f := lerpf(84.0, 52.0, clampf(t / 0.40, 0.0, 1.0)) + sin(TAU * 19.0 * t) * 7.5
				ph += TAU * f / SR
				ph2 += TAU * (f * 2.02) / SR
				lp = lp * 0.62 + rng.randf_range(-1.0, 1.0) * 0.38
				var roar := sin(ph) * 0.54 + sin(ph2) * 0.28 + sin(ph * 3.0) * 0.14 + lp * 0.32
				buf[i] = clampf(roar * env * 0.78, -0.92, 0.92)

		"wolf":
			# Sói xám hú rừng sâu đặc trưng "a-ú-ú-ú~" lên cao rồi ngân trầm
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.055, 0.24, 0.16)
				var arc := sin(clampf(t / 0.42, 0.0, 1.0) * PI)
				var f := 230.0 + arc * 255.0 + sin(TAU * 6.5 * t) * 9.0
				ph += TAU * f / SR
				var howl := sin(ph) * 0.66 + sin(ph * 2.0) * 0.24 + sin(ph * 3.0) * 0.08
				buf[i] = clampf(howl * env * 0.66, -0.88, 0.88)

		"giraffe":
			# Hươu cao cổ ngân tiếng trầm ấm êm dịu (96->72 Hz)
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.04, 0.16, 0.14)
				var f := lerpf(96.0, 72.0, clampf(t / 0.36, 0.0, 1.0)) + sin(TAU * 10.0 * t) * 3.5
				ph += TAU * f / SR
				lp = lp * 0.82 + rng.randf_range(-1.0, 1.0) * 0.18
				buf[i] = clampf((sin(ph) * 0.62 + sin(ph * 2.0) * 0.22 + lp * 0.16) * env * 0.58, -0.84, 0.84)

		"zebra":
			# Ngựa vằn kêu "kwa-ha-ha!" 3 nhịp sắc vui tai, khác hẳn tiếng hí ngựa thường
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.010, 0.042, 0.038)
				var e2 := _syllable_env(t, 0.11, 0.010, 0.045, 0.040)
				var e3 := _syllable_env(t, 0.225, 0.010, 0.050, 0.055)
				var base_z := 740.0 if t < 0.11 else (610.0 if t < 0.225 else 540.0)
				var f := base_z + sin(TAU * 34.0 * t) * 38.0
				ph += TAU * f / SR
				lp = lp * 0.68 + rng.randf_range(-1.0, 1.0) * 0.32
				var yip := sin(ph) * 0.54 + sin(ph * 2.0) * 0.28 + lp * 0.20
				buf[i] = clampf(yip * (e1 + e2 * 0.95 + e3 * 0.88) * 0.62, -0.86, 0.86)

		"rhino":
			# Tê giác khịt hơi nặng + tiếng gầm thấp dày đặc
			for i in n:
				var t := float(i) / SR
				var e_huff := _syllable_env(t, 0.0, 0.012, 0.06, 0.06)
				var e_bel := _syllable_env(t, 0.11, 0.028, 0.16, 0.12)
				var f := lerpf(112.0, 66.0, clampf((t - 0.11) / 0.28, 0.0, 1.0)) + sin(TAU * 18.0 * t) * 7.0
				ph += TAU * maxf(55.0, f) / SR
				lp = lp * 0.54 + rng.randf_range(-1.0, 1.0) * 0.46
				var huff := lp * 0.58 * e_huff
				var bellow := (sin(ph) * 0.58 + sin(ph * 2.0) * 0.26 + lp * 0.24) * e_bel
				buf[i] = clampf((huff + bellow) * 0.72, -0.90, 0.90)

		"hippo":
			# Hà mã phát 3 nhịp "hộc-hộc-hộc" trầm vang mặt nước đầm lầy
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.015, 0.055, 0.050)
				var e2 := _syllable_env(t, 0.13, 0.015, 0.055, 0.050)
				var e3 := _syllable_env(t, 0.26, 0.015, 0.065, 0.065)
				var f := 94.0 if t < 0.13 else (78.0 if t < 0.26 else 64.0)
				ph += TAU * (f + sin(TAU * 22.0 * t) * 6.0) / SR
				lp = lp * 0.68 + rng.randf_range(-1.0, 1.0) * 0.32
				var honk := sin(ph) * 0.56 + sin(ph * 2.0) * 0.30 + lp * 0.24
				buf[i] = clampf(honk * (e1 + e2 * 0.94 + e3 * 0.88) * 0.74, -0.90, 0.90)

		"camel":
			# Lạc đà gầm cổ họng ọc ọc trầm ấm (148->104 Hz rung 19 Hz)
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.035, 0.20, 0.14)
				var gurgle := 0.74 + 0.26 * sin(TAU * 19.0 * t)
				var f := lerpf(148.0, 104.0, clampf(t / 0.38, 0.0, 1.0)) + sin(TAU * 19.0 * t) * 14.0
				ph += TAU * f / SR
				lp = lp * 0.66 + rng.randf_range(-1.0, 1.0) * 0.34
				var groan := (sin(ph) * 0.52 + sin(ph * 2.0) * 0.28 + lp * 0.26) * gurgle
				buf[i] = clampf(groan * env * 0.68, -0.88, 0.88)

		"kangaroo":
			# Chuột túi Kangaroo khịt 2 tiếng "chất-chất" + tiếng giậm chân mạnh trên đất
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.008, 0.032, 0.035)
				var e2 := _syllable_env(t, 0.12, 0.008, 0.035, 0.040)
				var eth := _syllable_env(t, 0.22, 0.005, 0.015, 0.055)
				ph += TAU * lerpf(320.0, 190.0, clampf(fmod(t, 0.12) / 0.08, 0.0, 1.0)) / SR
				ph2 += TAU * lerpf(92.0, 48.0, clampf((t - 0.22) / 0.08, 0.0, 1.0)) / SR
				lp = lp * 0.58 + rng.randf_range(-1.0, 1.0) * 0.42
				var chuck := (sin(ph) * 0.48 + lp * 0.44) * (e1 + e2 * 0.9)
				var thump := sin(ph2) * eth * 0.55
				buf[i] = clampf((chuck * 0.58 + thump), -0.85, 0.85)

		"owl":
			# Cú mèo kêu đêm thanh vang "cú-cú... cú-ù~" tròn tiếng sáo rừng
			for i in n:
				var t := float(i) / SR
				var e1 := _syllable_env(t, 0.0, 0.018, 0.055, 0.045)
				var e2 := _syllable_env(t, 0.15, 0.025, 0.14, 0.11)
				var f := 388.0 if t < 0.15 else lerpf(382.0, 330.0, clampf((t - 0.15) / 0.26, 0.0, 1.0))
				ph += TAU * f / SR
				var hoot := sin(ph) * 0.82 + sin(ph * 2.0) * 0.14
				buf[i] = clampf(hoot * (e1 * 0.82 + e2) * 0.56, -0.84, 0.84)

		_:
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.012, 0.05, 0.06)
				ph += TAU * maxf(240.0, 520.0 - t * 650.0) / SR
				buf[i] = clampf(sin(ph) * env * 0.50, -0.80, 0.80)

	_cache[key] = _make_wav(buf)
	return _cache[key]


## Tiếng bước chân / vó ngựa / dậm chân nặng / vỗ cánh tinh tế phát ở cự ly gần (< 210px)
static func sfx_creature_step(step_kind: String) -> AudioStreamWAV:
	var key := "cstep_" + step_kind
	if _cache.has(key):
		return _cache[key]
	var dur := 0.14 if step_kind in ["heavy", "wing"] else 0.09
	var n := int(SR * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(key.hash()) + 77
	var ph := 0.0
	var lp := 0.0
	match step_kind:
		"hoof":
			# Tiếng vó gõ khô gọn trên đất
			for i in n:
				var t := float(i) / SR
				var env := exp(-t / 0.018)
				ph += TAU * lerpf(520.0, 210.0, clampf(t / 0.04, 0.0, 1.0)) / SR
				lp = lp * 0.55 + rng.randf_range(-1.0, 1.0) * 0.45
				buf[i] = clampf((sin(ph) * 0.52 + lp * 0.42) * env * 0.55, -0.8, 0.8)
		"heavy":
			# Bước chân voi / ma mút / tê giác / khủng long đầm trầm
			for i in n:
				var t := float(i) / SR
				var env := exp(-t / 0.045)
				ph += TAU * lerpf(86.0, 38.0, clampf(t / 0.09, 0.0, 1.0)) / SR
				lp = lp * 0.78 + rng.randf_range(-1.0, 1.0) * 0.22
				buf[i] = clampf((sin(ph) * 0.68 + lp * 0.28) * env * 0.68, -0.85, 0.85)
		"wing":
			# Tiếng vỗ cánh mềm cắt gió của đại bàng, cú mèo, dực long
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.025, 0.045, 0.065)
				lp = lp * 0.82 + rng.randf_range(-1.0, 1.0) * 0.18
				buf[i] = clampf(lp * env * 0.52, -0.8, 0.8)
		_:
			# Tiếng bật nhảy / đệm chân êm trên cỏ
			for i in n:
				var t := float(i) / SR
				var env := exp(-t / 0.024)
				ph += TAU * lerpf(165.0, 75.0, clampf(t / 0.05, 0.0, 1.0)) / SR
				lp = lp * 0.65 + rng.randf_range(-1.0, 1.0) * 0.35
				buf[i] = clampf((sin(ph) * 0.45 + lp * 0.35) * env * 0.45, -0.8, 0.8)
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


# =============================================================================
# SÚNG ĐẠN — tổng hợp nhiều lớp (crack gãy giòn + thân trầm + thân giữa + vang dội)
# Mẫu 32 kHz cho tiếng nổ sắc hơn bộ SFX thường.
# =============================================================================

const GUN_SR := 32000

const GUN_PROFILES := {
	"pistol": {
		"dur": 0.55, "crack_tau": 0.0045, "crack_amp": 0.95, "mid_tau": 0.016, "mid_amp": 0.55,
		"boom_f0": 300.0, "boom_f1": 62.0, "boom_k": 42.0, "boom_tau": 0.050, "boom_amp": 0.78,
		"tail_tau": 0.15, "tail_amp": 0.20, "ping_amp": 0.10,
		"echoes": [[0.060, 0.16], [0.118, 0.08]],
	},
	"smg": {
		"dur": 0.30, "crack_tau": 0.0035, "crack_amp": 0.85, "mid_tau": 0.011, "mid_amp": 0.50,
		"boom_f0": 340.0, "boom_f1": 90.0, "boom_k": 55.0, "boom_tau": 0.030, "boom_amp": 0.55,
		"tail_tau": 0.08, "tail_amp": 0.12, "ping_amp": 0.08,
		"echoes": [[0.045, 0.10]],
	},
	"shotgun": {
		"dur": 0.95, "crack_tau": 0.010, "crack_amp": 1.0, "mid_tau": 0.040, "mid_amp": 0.85,
		"boom_f0": 210.0, "boom_f1": 38.0, "boom_k": 24.0, "boom_tau": 0.110, "boom_amp": 1.05,
		"tail_tau": 0.30, "tail_amp": 0.30, "ping_amp": 0.0,
		"echoes": [[0.085, 0.22], [0.170, 0.12], [0.260, 0.06]],
	},
	"rifle": {
		"dur": 0.75, "crack_tau": 0.0065, "crack_amp": 1.0, "mid_tau": 0.024, "mid_amp": 0.62,
		"boom_f0": 250.0, "boom_f1": 48.0, "boom_k": 30.0, "boom_tau": 0.080, "boom_amp": 0.92,
		"tail_tau": 0.22, "tail_amp": 0.26, "ping_amp": 0.22,
		"echoes": [[0.075, 0.20], [0.150, 0.11], [0.240, 0.05]],
	},
	"sniper": {
		"dur": 1.35, "crack_tau": 0.0085, "crack_amp": 1.0, "mid_tau": 0.034, "mid_amp": 0.72,
		"boom_f0": 230.0, "boom_f1": 34.0, "boom_k": 20.0, "boom_tau": 0.140, "boom_amp": 1.05,
		"tail_tau": 0.42, "tail_amp": 0.34, "ping_amp": 0.30,
		"echoes": [[0.110, 0.26], [0.230, 0.16], [0.380, 0.09], [0.560, 0.04]],
	},
}


static func _make_wav_sr(samples: PackedFloat32Array, sr: int) -> AudioStreamWAV:
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = bytes
	return wav


static func sfx_gun(kind: String) -> AudioStreamWAV:
	var key := "gun_" + kind
	if _cache.has(key):
		return _cache[key]
	var p: Dictionary = GUN_PROFILES.get(kind, GUN_PROFILES["pistol"])
	var n := int(GUN_SR * float(p["dur"]))
	var dry := PackedFloat32Array()
	dry.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(kind.hash()) + 9001
	var lp_hp := 0.0
	var lp_mid := 0.0
	var lp_tail := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / GUN_SR
		var w := rng.randf_range(-1.0, 1.0)
		# Crack: nhiễu thông cao, tắt cực nhanh (tiếng "tách" của đầu nòng)
		lp_hp = lp_hp * 0.50 + w * 0.50
		var crack := (w - lp_hp) * exp(-t / float(p["crack_tau"])) * float(p["crack_amp"])
		# Thân giữa: nhiễu thông thấp (khí nổ giãn nở)
		lp_mid = lp_mid * 0.80 + w * 0.20
		var mid := lp_mid * exp(-t / float(p["mid_tau"])) * float(p["mid_amp"])
		# Thân trầm: sóng sin tụt tần nhanh (áp suất dội vào ngực)
		var f := float(p["boom_f1"]) + (float(p["boom_f0"]) - float(p["boom_f1"])) * exp(-t * float(p["boom_k"]))
		ph += TAU * f / GUN_SR
		var boom := sin(ph) * exp(-t / float(p["boom_tau"])) * float(p["boom_amp"]) * clampf(t / 0.0007, 0.0, 1.0)
		# Đuôi vang: nhiễu rất trầm, tắt chậm
		lp_tail = lp_tail * 0.955 + w * 0.045
		var tail := lp_tail * exp(-t / float(p["tail_tau"])) * float(p["tail_amp"]) * 3.0 * clampf(t / 0.004, 0.0, 1.0)
		# Tiếng ping siêu thanh của đạn (rifle / sniper)
		var ping := sin(TAU * 2700.0 * t) * exp(-t / 0.0028) * float(p["ping_amp"])
		dry[i] = crack + mid + boom + tail + ping
	# Vọng địa hình: vài tiếng dội mờ dần, hơi tối đi
	var out := dry.duplicate()
	for e in p["echoes"]:
		var d := int(GUN_SR * float(e[0]))
		var a := float(e[1])
		var smooth := 0.0
		for i in range(d, n):
			smooth = smooth * 0.55 + dry[i - d] * 0.45
			out[i] += smooth * a
	# Bão hoà mềm cho tiếng nổ "đã tai", rồi tắt dần tránh click
	var fade := int(GUN_SR * 0.012)
	for i in n:
		var v := tanh(out[i] * 1.55) * 0.92
		if i > n - fade:
			v *= float(n - i) / float(fade)
		out[i] = v
	_cache[key] = _make_wav_sr(out, GUN_SR)
	return _cache[key]


## Một tiếng "tách" cơ khí: nhiễu thông dải + âm kim loại tắt nhanh
static func _mech_click(buf: PackedFloat32Array, sr: int, start: float, freq: float, tau: float, amp: float, noise_mix: float, rng: RandomNumberGenerator) -> void:
	var s0 := int(start * float(sr))
	var span := int(tau * 9.0 * float(sr))
	var lp := 0.0
	var ph := 0.0
	for j in span:
		var i := s0 + j
		if i >= buf.size():
			break
		var t := float(j) / float(sr)
		var env := exp(-t / tau) * clampf(t / 0.0006, 0.0, 1.0)
		var w := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.45 + w * 0.55
		ph += TAU * freq / float(sr)
		var metal := sin(ph) * 0.6 + sin(ph * 2.31) * 0.3
		buf[i] += ((w - lp) * noise_mix + metal * (1.0 - noise_mix)) * env * amp


static func sfx_gun_dry() -> AudioStreamWAV:
	if _cache.has("gun_dry"):
		return _cache["gun_dry"]
	var sr := GUN_SR
	var buf := PackedFloat32Array()
	buf.resize(int(sr * 0.14))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	_mech_click(buf, sr, 0.0, 1650.0, 0.006, 0.7, 0.55, rng)
	_mech_click(buf, sr, 0.012, 900.0, 0.010, 0.35, 0.35, rng)
	_cache["gun_dry"] = _make_wav_sr(buf, sr)
	return _cache["gun_dry"]


## Lên đạn kiểu pump: "chách-chách"
static func sfx_gun_pump() -> AudioStreamWAV:
	if _cache.has("gun_pump"):
		return _cache["gun_pump"]
	var sr := GUN_SR
	var buf := PackedFloat32Array()
	buf.resize(int(sr * 0.52))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	# Kéo ống trượt về (trượt kim loại: nhiễu dải ngắn) rồi đẩy tới + khoá nòng
	_mech_click(buf, sr, 0.00, 1100.0, 0.012, 0.55, 0.65, rng)
	_mech_click(buf, sr, 0.03, 620.0, 0.020, 0.45, 0.50, rng)
	_mech_click(buf, sr, 0.22, 1500.0, 0.010, 0.60, 0.55, rng)
	_mech_click(buf, sr, 0.245, 780.0, 0.028, 0.65, 0.40, rng)
	for i in buf.size():
		buf[i] = clampf(buf[i], -0.9, 0.9)
	_cache["gun_pump"] = _make_wav_sr(buf, sr)
	return _cache["gun_pump"]


## Nạp đạn: lịch tiếng cơ khí riêng cho từng loại súng
static func sfx_gun_reload(kind: String) -> AudioStreamWAV:
	var key := "gun_reload_" + kind
	if _cache.has(key):
		return _cache[key]
	var sr := GUN_SR
	var dur := 1.4
	match kind:
		"smg": dur = 1.7
		"shotgun": dur = 2.4
		"rifle": dur = 2.0
		"sniper": dur = 2.7
	var buf := PackedFloat32Array()
	buf.resize(int(sr * dur))
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(kind.hash()) + 41
	match kind:
		"shotgun":
			# Nhét từng quả đạn ghém: "tạch" cho từng vỏ nhựa + đồng, rồi lên đạn
			for k in 4:
				var st := 0.18 + 0.36 * float(k)
				_mech_click(buf, sr, st, 2300.0, 0.007, 0.45, 0.55, rng)
				_mech_click(buf, sr, st + 0.05, 560.0, 0.022, 0.40, 0.35, rng)
			_mech_click(buf, sr, dur - 0.34, 1100.0, 0.012, 0.55, 0.65, rng)
			_mech_click(buf, sr, dur - 0.31, 620.0, 0.020, 0.45, 0.50, rng)
			_mech_click(buf, sr, dur - 0.13, 1500.0, 0.010, 0.60, 0.55, rng)
			_mech_click(buf, sr, dur - 0.105, 780.0, 0.028, 0.65, 0.40, rng)
		"sniper":
			# Mở khoá nòng, nhét đạn, đóng khoá nòng
			_mech_click(buf, sr, 0.20, 1250.0, 0.010, 0.55, 0.55, rng)
			_mech_click(buf, sr, 0.26, 700.0, 0.030, 0.50, 0.40, rng)
			for k in 3:
				_mech_click(buf, sr, 0.80 + 0.28 * float(k), 2100.0, 0.006, 0.40, 0.50, rng)
				_mech_click(buf, sr, 0.84 + 0.28 * float(k), 640.0, 0.020, 0.35, 0.35, rng)
			_mech_click(buf, sr, dur - 0.44, 900.0, 0.020, 0.55, 0.45, rng)
			_mech_click(buf, sr, dur - 0.30, 1450.0, 0.010, 0.60, 0.55, rng)
			_mech_click(buf, sr, dur - 0.27, 760.0, 0.030, 0.62, 0.40, rng)
		_:
			# Súng hộp tiếp đạn: tháo băng → rút băng mới → cắm băng → lên đạn
			_mech_click(buf, sr, 0.14, 1450.0, 0.008, 0.55, 0.55, rng)
			_mech_click(buf, sr, 0.18, 520.0, 0.030, 0.40, 0.35, rng)
			_mech_click(buf, sr, dur * 0.50, 2000.0, 0.006, 0.40, 0.55, rng)
			_mech_click(buf, sr, dur * 0.62, 1050.0, 0.014, 0.62, 0.45, rng)
			_mech_click(buf, sr, dur * 0.62 + 0.02, 360.0, 0.040, 0.60, 0.25, rng)
			_mech_click(buf, sr, dur - 0.22, 1300.0, 0.010, 0.60, 0.60, rng)
			_mech_click(buf, sr, dur - 0.17, 820.0, 0.026, 0.58, 0.40, rng)
	for i in buf.size():
		buf[i] = clampf(buf[i] * 0.85, -0.9, 0.9)
	_cache[key] = _make_wav_sr(buf, sr)
	return _cache[key]


## Vỏ đạn đồng rơi xuống đất: "tinh... tinh"
static func sfx_shell_drop() -> AudioStreamWAV:
	if _cache.has("shell_drop"):
		return _cache["shell_drop"]
	var sr := GUN_SR
	var buf := PackedFloat32Array()
	buf.resize(int(sr * 0.32))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2468
	for b in [[0.0, 1.0], [0.085, 0.55], [0.15, 0.28]]:
		var s0 := int(float(b[0]) * float(sr))
		for j in int(sr * 0.1):
			var i := s0 + j
			if i >= buf.size():
				break
			var t := float(j) / float(sr)
			var env := exp(-t / 0.018)
			var v := sin(TAU * 4300.0 * t) * 0.5 + sin(TAU * 6150.0 * t) * 0.3 + sin(TAU * 2400.0 * t) * 0.25
			buf[i] += v * env * float(b[1]) * 0.45
	_cache["shell_drop"] = _make_wav_sr(buf, sr)
	return _cache["shell_drop"]


## Đạn găm vào gỗ / đá: "tạch" + tiếng réo dội
static func sfx_bullet_impact() -> AudioStreamWAV:
	if _cache.has("bullet_impact"):
		return _cache["bullet_impact"]
	var sr := GUN_SR
	var buf := PackedFloat32Array()
	buf.resize(int(sr * 0.24))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1357
	var lp := 0.0
	var ph := 0.0
	for i in buf.size():
		var t := float(i) / float(sr)
		var w := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.6 + w * 0.4
		var thock := lp * exp(-t / 0.006) * 0.8
		ph += TAU * (3300.0 - t * 9000.0) / float(sr)
		var whine := sin(ph) * exp(-t / 0.05) * 0.16 * clampf(t / 0.004, 0.0, 1.0) if t < 0.22 else 0.0
		buf[i] = clampf(thock + whine, -0.85, 0.85)
	_cache["bullet_impact"] = _make_wav_sr(buf, sr)
	return _cache["bullet_impact"]


## Cửa hàng: chuông cửa 2 nốt
static func sfx_shop_bell() -> AudioStreamWAV:
	if _cache.has("shop_bell"):
		return _cache["shop_bell"]
	var n := int(SR * 0.7)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SR
		var e1 := exp(-t / 0.18)
		var t2 := maxf(0.0, t - 0.16)
		var e2 := exp(-t2 / 0.26) if t >= 0.16 else 0.0
		var a := (sin(TAU * 1568.0 * t) * 0.6 + sin(TAU * 3136.0 * t) * 0.18) * e1
		var b := (sin(TAU * 1175.0 * t2) * 0.6 + sin(TAU * 2350.0 * t2) * 0.18) * e2
		buf[i] = clampf((a + b) * 0.5, -0.8, 0.8)
	_cache["shop_bell"] = _make_wav(buf)
	return _cache["shop_bell"]


## Thu ngân: "ka-ching" (ngăn kéo + chuông)
static func sfx_buy() -> AudioStreamWAV:
	if _cache.has("shop_buy"):
		return _cache["shop_buy"]
	var n := int(SR * 0.62)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8642
	var lp := 0.0
	for i in n:
		var t := float(i) / SR
		var w := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.7 + w * 0.3
		var drawer := lp * exp(-t / 0.03) * 0.55
		var thump := sin(TAU * 110.0 * t) * exp(-t / 0.05) * 0.4
		var t2 := maxf(0.0, t - 0.09)
		var ring := (sin(TAU * 2093.0 * t2) * 0.5 + sin(TAU * 3136.0 * t2) * 0.3 + sin(TAU * 4186.0 * t2) * 0.14) * exp(-t2 / 0.20) if t >= 0.09 else 0.0
		buf[i] = clampf(drawer + thump + ring * 0.55, -0.85, 0.85)
	_cache["shop_buy"] = _make_wav(buf)
	return _cache["shop_buy"]


## Nhặt / nhận xu: "keng" kim loại
static func sfx_coin() -> AudioStreamWAV:
	if _cache.has("coin_pick"):
		return _cache["coin_pick"]
	var n := int(SR * 0.32)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := float(i) / SR
		var e1 := exp(-t / 0.07)
		var t2 := maxf(0.0, t - 0.05)
		var e2 := exp(-t2 / 0.12) if t >= 0.05 else 0.0
		var v := (sin(TAU * 1318.0 * t) * 0.6 + sin(TAU * 2637.0 * t) * 0.25) * e1
		v += (sin(TAU * 1760.0 * t2) * 0.6 + sin(TAU * 3520.0 * t2) * 0.22) * e2
		buf[i] = clampf(v * 0.45, -0.75, 0.75)
	_cache["coin_pick"] = _make_wav(buf)
	return _cache["coin_pick"]


## Tiếng đấm liên hoàn 3 nhịp (gió rít + đấm chắc nịch kiểu Gatling)
static func sfx_punch_barrage() -> AudioStreamWAV:
	if _cache.has("punch_barrage"):
		return _cache["punch_barrage"]
	var n := int(SR * 0.28)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var beats := [0.0, 0.062, 0.128]
	for b_idx: int in range(beats.size()):
		var start_s: float = beats[b_idx]
		var s0 := int(start_s * SR)
		var dur_i := int(0.11 * SR)
		var lp := 0.0
		var ph := 0.0
		var pitch_m := 1.0 + float(b_idx) * 0.09
		for k: int in range(dur_i):
			var idx := s0 + k
			if idx >= n:
				break
			var t := float(k) / SR
			var w := rng.randf_range(-1.0, 1.0)
			lp = lp * 0.72 + w * 0.28
			var whoosh := (w - lp * 0.5) * exp(-t / 0.022) * 0.45
			var f := (175.0 - 115.0 * clampf(t / 0.055, 0.0, 1.0)) * pitch_m
			ph += TAU * f / SR
			var thud := sin(ph) * exp(-t / 0.032) * 0.75 * clampf(t / 0.002, 0.0, 1.0)
			buf[idx] = clampf(buf[idx] + (whoosh + thud) * 0.75, -0.92, 0.92)
	_cache["punch_barrage"] = _make_wav(buf)
	return _cache["punch_barrage"]


## Tiếng vung vũ khí đặc trưng (rìu bổ nặng, kiếm vút bén, giáo đâm xé gió)
static func sfx_weapon_swing(kind: String) -> AudioStreamWAV:
	var key := "swing_" + kind
	if _cache.has(key):
		return _cache[key]
	var dur := 0.26 if kind == "war_hammer" else (0.20 if kind in ["axe", "iron_axe", "pickaxe"] else 0.16)
	var n := int(SR * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(kind.hash()) + 3133
	var lp := 0.0
	for i: int in range(n):
		var t := float(i) / SR
		var w := rng.randf_range(-1.0, 1.0)
		var env := sin(clampf(t / dur, 0.0, 1.0) * PI)
		if kind == "war_hammer":
			# Búa chiến hạng nặng: gió rít trầm + tiếng va thép rền vang
			lp = lp * 0.88 + w * 0.12
			var thud := sin(TAU * lerpf(135.0, 46.0, t / dur) * t) * exp(-t / 0.095) * 0.72
			var clang := sin(TAU * 780.0 * t) * exp(-maxf(0.0, t - 0.04) / 0.06) * (0.22 if t > 0.04 else 0.0)
			buf[i] = clampf(lp * env * 1.4 + thud + clang, -0.92, 0.92)
		elif kind in ["axe", "iron_axe", "pickaxe"]:
			lp = lp * 0.86 + w * 0.14
			var heavy := lp * env * 1.45 + sin(TAU * lerpf(160.0, 68.0, t / dur) * t) * env * 0.35
			buf[i] = clampf(heavy, -0.88, 0.88)
		elif kind == "iron_sword":
			lp = lp * 0.55 + w * 0.45
			var slice := (w - lp * 0.4) * env * 0.65 + sin(TAU * lerpf(2400.0, 1150.0, t / dur) * t) * exp(-t / 0.06) * 0.22
			buf[i] = clampf(slice, -0.85, 0.85)
		else:
			lp = lp * 0.68 + w * 0.32
			var whip := (w - lp * 0.3) * env * 0.72 + sin(TAU * lerpf(620.0, 260.0, t / dur) * t) * env * 0.25
			buf[i] = clampf(whip, -0.85, 0.85)
	_cache[key] = _make_wav(buf)
	return _cache[key]


## Tiếng cứu sống / hồi sinh (hợp âm C trưởng ngân lên ấm áp)
static func sfx_revive() -> AudioStreamWAV:
	if _cache.has("revive"):
		return _cache["revive"]
	var n := int(SR * 0.48)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes := [[0.0, 523.25], [0.075, 659.25], [0.15, 783.99], [0.225, 1046.5]]
	for nt in notes:
		var s0 := int(float(nt[0]) * SR)
		var freq := float(nt[1])
		for k: int in range(n - s0):
			var t := float(k) / SR
			var env := exp(-t / 0.14) * clampf(t / 0.008, 0.0, 1.0)
			var s := (sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 2.0 * t) * 0.20) * env
			buf[s0 + k] = clampf(buf[s0 + k] + s * 0.36, -0.88, 0.88)
	_cache["revive"] = _make_wav(buf)
	return _cache["revive"]


## Tiếng còi đấu trường Solo (bắt đầu trận / hạ gục / chiến thắng)
static func sfx_arena_horn() -> AudioStreamWAV:
	if _cache.has("arena_horn"):
		return _cache["arena_horn"]
	var n := int(SR * 0.52)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var notes := [[0.0, 293.66], [0.11, 369.99], [0.22, 440.0], [0.32, 587.33]]
	for nt in notes:
		var s0 := int(float(nt[0]) * SR)
		var freq := float(nt[1])
		for k: int in range(n - s0):
			var t := float(k) / SR
			var env := exp(-t / 0.18) * clampf(t / 0.01, 0.0, 1.0)
			var brass := (sin(TAU * freq * t) * 0.55 + sin(TAU * freq * 2.0 * t) * 0.28 + sin(TAU * freq * 3.0 * t) * 0.12) * env
			buf[s0 + k] = clampf(buf[s0 + k] + brass * 0.40, -0.90, 0.90)
	_cache["arena_horn"] = _make_wav(buf)
	return _cache["arena_horn"]


## Tiếng còi gọi cứu trợ SOS (2 nhịp sáng rõ)
static func sfx_sos_ping() -> AudioStreamWAV:
	if _cache.has("sos_ping"):
		return _cache["sos_ping"]
	var n := int(SR * 0.34)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for p: int in range(2):
		var s0 := int(float(p) * 0.14 * SR)
		var freq := 880.0 if p == 0 else 1318.5
		var span := mini(int(0.13 * SR), n - s0)
		for k: int in range(span):
			var t := float(k) / SR
			var env := sin(clampf(t / 0.13, 0.0, 1.0) * PI)
			buf[s0 + k] = clampf(buf[s0 + k] + sin(TAU * freq * t) * env * 0.45, -0.85, 0.85)
	_cache["sos_ping"] = _make_wav(buf)
	return _cache["sos_ping"]
