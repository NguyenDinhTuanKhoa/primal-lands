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
		"pigeon", "goat", "sheep", "deer", "heron", "seal", "monkey", "fowl", "duck", "penguin":
			dur = 0.36
		"triceratops", "stegosaurus", "ankylosaurus", "parasaur", "pterosaur", "crocodile", "polar_bear", "plesiosaur", "narwhal":
			dur = 0.44
		"mammoth":
			dur = 0.48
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

		_:
			for i in n:
				var t := float(i) / SR
				var env := _syllable_env(t, 0.0, 0.012, 0.05, 0.06)
				ph += TAU * maxf(240.0, 520.0 - t * 650.0) / SR
				buf[i] = clampf(sin(ph) * env * 0.50, -0.80, 0.80)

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
