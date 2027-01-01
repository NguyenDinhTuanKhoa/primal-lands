extends Node

## Quản lý chu kỳ ngày/đêm và màu ánh sáng môi trường.
## Thời gian: ban ngày 150s, ban đêm 90s -> một chu kỳ 4 phút.

signal phase_changed(is_night: bool)
signal new_day_started(day: int)

const DAY_LENGTH := 150.0
const NIGHT_LENGTH := 90.0
const DUSK_TIME := 26.0   # giây cuối ban ngày: nắng vàng chiều tà -> hoàng hôn -> đêm
const DAWN_TIME := 14.0   # giây đầu ban ngày: ửng hồng bình minh -> nắng trong

const COLOR_DAY := Color(1.0, 0.98, 0.94)
const COLOR_DAWN := Color(0.96, 0.82, 0.74)
const COLOR_GOLDEN := Color(1.0, 0.90, 0.74)
const COLOR_NIGHT := Color(0.27, 0.34, 0.50)
const COLOR_DUSK := Color(0.94, 0.68, 0.54)

var time_in_day := 0.0     # giây đã trôi trong ngày hiện tại
var day := 1
var is_night := false
var active := false

var _canvas_modulate: CanvasModulate


func _process(delta: float) -> void:
	if not active:
		return

	time_in_day += delta

	if not is_night:
		if time_in_day >= DAY_LENGTH:
			is_night = true
			phase_changed.emit(true)
	else:
		if time_in_day >= DAY_LENGTH + NIGHT_LENGTH:
			time_in_day = 0.0
			is_night = false
			day += 1
			phase_changed.emit(false)
			new_day_started.emit(day)

	if _canvas_modulate:
		_canvas_modulate.color = get_ambient_color()


func get_ambient_color() -> Color:
	if is_night:
		# cuối đêm (sắp sáng) ửng sáng dần về sắc bình minh
		var left := (DAY_LENGTH + NIGHT_LENGTH) - time_in_day
		if left < DAWN_TIME:
			var t_dawn := 1.0 - clampf(left / DAWN_TIME, 0.0, 1.0)
			return COLOR_NIGHT.lerp(COLOR_DAWN, t_dawn * 0.45)
		return COLOR_NIGHT

	# đầu ngày: bình minh ấm áp -> nắng ban mai trong trẻo
	if time_in_day < DAWN_TIME:
		var t_morn := clampf(time_in_day / DAWN_TIME, 0.0, 1.0)
		return COLOR_DAWN.lerp(COLOR_DAY, t_morn * t_morn * (3.0 - 2.0 * t_morn))

	# cuối ngày: nắng vàng mật ong kéo dài từ 68% ngày (Golden Afternoon) -> hoàng hôn -> chàm đêm
	var day_p := clampf(time_in_day / DAY_LENGTH, 0.0, 1.0)
	if day_p >= 0.66 and day_p < 0.84:
		var t_g := clampf((day_p - 0.66) / 0.18, 0.0, 1.0)
		return COLOR_DAY.lerp(COLOR_GOLDEN, t_g * t_g * (3.0 - 2.0 * t_g) * 0.78)

	var left_day := DAY_LENGTH - time_in_day
	if left_day < DUSK_TIME:
		var t := 1.0 - clampf(left_day / DUSK_TIME, 0.0, 1.0)
		if t < 0.42:
			return COLOR_DAY.lerp(COLOR_GOLDEN, 0.72 + (t / 0.42) * 0.28)
		elif t < 0.78:
			return COLOR_GOLDEN.lerp(COLOR_DUSK, (t - 0.42) / 0.36)
		else:
			return COLOR_DUSK.lerp(COLOR_NIGHT, (t - 0.78) / 0.22)
	return COLOR_DAY


## Tham số bóng đổ mặt trời biến thiên liên tục theo giờ trong ngày:
## sáng ngả dài về Tây (skew_x < 0), trưa thu gọn, chiều hoàng hôn kéo dài sang Đông (skew_x > 0).
func get_sun_shadow_params() -> Dictionary:
	if is_night:
		return {
			"skew_x": 0.28,
			"scale_y": 0.36,
			"alpha": 0.12,
			"color": Color(0.02, 0.04, 0.11, 0.12),
		}
	var p := clampf(time_in_day / DAY_LENGTH, 0.0, 1.0)
	var skew_x := lerpf(-0.62, 0.78, p)
	var midday_dist := absf(p - 0.46) * 1.85
	var scale_y := clampf(0.32 + midday_dist * midday_dist * 0.22, 0.32, 0.56)
	var alpha := 0.39
	if p < 0.10:
		alpha = lerpf(0.24, 0.39, p / 0.10)
	elif p > 0.84:
		alpha = lerpf(0.39, 0.16, (p - 0.84) / 0.16)
	# Bóng râm nhuộm xanh lam bầu trời mát (~7800K) để đối lập với nắng vàng ấm (~3700K)
	var base_col := Color(0.05, 0.09, 0.20)
	if p > 0.68:
		base_col = base_col.lerp(Color(0.07, 0.08, 0.22), clampf((p - 0.68) / 0.32, 0.0, 1.0))
	return {
		"skew_x": skew_x,
		"scale_y": scale_y,
		"alpha": alpha,
		"color": Color(base_col.r, base_col.g, base_col.b, alpha),
	}


## Thông tin chiếu sáng tổng thể cho toàn bộ shader mặt đất, nước, tán cây & hậu kỳ điện ảnh
func get_sun_lighting_info() -> Dictionary:
	var wind_vec := Vector2(0.86, 0.34)
	if is_night:
		return {
			"sun_dir": Vector2(-0.35, -0.80).normalized(),
			"sun_warmth": 0.05,
			"godray_intensity": 0.0,
			"sky_reflect": Color(0.11, 0.17, 0.30),
			"wind_vec": wind_vec,
		}
	var p := clampf(time_in_day / DAY_LENGTH, 0.0, 1.0)
	# Mặt trời đi từ Đông (x > 0) sang Tây (x < 0) nên bóng đổ ngược lại
	var sx := lerpf(0.82, -0.86, p)
	var sy := lerpf(-0.42, -0.38, p) - sin(p * PI) * 0.45
	var sun_dir := Vector2(sx, sy).normalized()
	# Độ ấm tăng rõ vào bình minh và chiều vàng (Golden Afternoon 0.65..0.90)
	var warmth := 0.38
	if p < 0.16:
		warmth = lerpf(0.82, 0.38, p / 0.16)
	elif p > 0.58:
		warmth = lerpf(0.38, 0.96, clampf((p - 0.58) / 0.28, 0.0, 1.0))
		if p > 0.88:
			warmth = lerpf(0.96, 0.25, (p - 0.88) / 0.12)
	# Tia nắng xuyên tán lá rõ nhất lúc sáng sớm & chiều xiên
	var godray := 0.14
	if p < 0.22:
		godray = lerpf(0.55, 0.16, p / 0.22)
	elif p > 0.56 and p < 0.90:
		godray = lerpf(0.16, 0.64, clampf((p - 0.56) / 0.24, 0.0, 1.0))
		if p > 0.80:
			godray = lerpf(0.64, 0.08, (p - 0.80) / 0.10)
	elif p >= 0.90:
		godray = 0.0
	var sky_col := Color(0.52, 0.78, 0.94)
	if p < 0.14:
		sky_col = Color(0.92, 0.74, 0.66).lerp(sky_col, p / 0.14)
	elif p > 0.66:
		var t_s := clampf((p - 0.66) / 0.26, 0.0, 1.0)
		sky_col = sky_col.lerp(Color(0.96, 0.74, 0.54), t_s * 0.72)
	return {
		"sun_dir": sun_dir,
		"sun_warmth": warmth,
		"godray_intensity": godray,
		"sky_reflect": sky_col,
		"wind_vec": wind_vec,
	}


## 0.0 = giữa trưa, 1.0 = đêm sâu nhất (dùng cho UI / nhạc nền)
func get_night_strength() -> float:
	if not is_night:
		var left_day := DAY_LENGTH - time_in_day
		if left_day < DUSK_TIME:
			return (1.0 - left_day / DUSK_TIME) * 0.5
		return 0.0
	return 1.0


func get_clock_text() -> String:
	var total := DAY_LENGTH + NIGHT_LENGTH
	var p := time_in_day / total
	# 06:00 bat dau ngay, 21:00 bat dau dem (uoc le)
	var hours := 6.0 + p * 24.0
	if hours >= 24.0:
		hours -= 24.0
	var h := int(hours)
	var m := int((hours - h) * 60.0)
	return "%02d:%02d" % [h, m]


func attach_canvas_modulate(node: CanvasModulate) -> void:
	_canvas_modulate = node
	_canvas_modulate.color = get_ambient_color()


func apply_network_time(p_day: int, p_time: float, p_is_night: bool) -> void:
	day = p_day
	time_in_day = p_time
	if is_night != p_is_night:
		is_night = p_is_night
		phase_changed.emit(p_is_night)
	if _canvas_modulate:
		_canvas_modulate.color = get_ambient_color()


func reset() -> void:
	time_in_day = 0.0
	day = 1
	is_night = false
	active = false
	if _canvas_modulate:
		_canvas_modulate.color = COLOR_DAY
