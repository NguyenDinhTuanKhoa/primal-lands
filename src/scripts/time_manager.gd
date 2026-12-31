extends Node

## Quản lý chu kỳ ngày/đêm và màu ánh sáng môi trường.
## Thời gian: ban ngày 150s, ban đêm 90s -> một chu kỳ 4 phút.

signal phase_changed(is_night: bool)
signal new_day_started(day: int)

const DAY_LENGTH := 150.0
const NIGHT_LENGTH := 90.0
const DUSK_TIME := 26.0   # giây cuối ban ngày: nắng vàng chiều tà -> hoàng hôn -> đêm
const DAWN_TIME := 14.0   # giây đầu ban ngày: ửng hồng bình minh -> nắng trong

const COLOR_DAY := Color(1.0, 1.0, 1.0)
const COLOR_DAWN := Color(0.96, 0.85, 0.77)
const COLOR_GOLDEN := Color(1.0, 0.90, 0.73)
const COLOR_NIGHT := Color(0.30, 0.33, 0.52)
const COLOR_DUSK := Color(0.84, 0.60, 0.54)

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

	# cuối ngày: nắng vàng mật ong (Golden Hour) -> hoàng hôn cam tím -> chàm đêm
	var left_day := DAY_LENGTH - time_in_day
	if left_day < DUSK_TIME:
		var t := 1.0 - clampf(left_day / DUSK_TIME, 0.0, 1.0)
		if t < 0.45:
			return COLOR_DAY.lerp(COLOR_GOLDEN, t / 0.45)
		elif t < 0.80:
			return COLOR_GOLDEN.lerp(COLOR_DUSK, (t - 0.45) / 0.35)
		else:
			return COLOR_DUSK.lerp(COLOR_NIGHT, (t - 0.80) / 0.20)
	return COLOR_DAY


## Tham số bóng đổ mặt trời biến thiên liên tục theo giờ trong ngày:
## sáng ngả dài về Tây (skew_x < 0), trưa thu gọn, chiều hoàng hôn kéo dài sang Đông (skew_x > 0).
func get_sun_shadow_params() -> Dictionary:
	if is_night:
		return {
			"skew_x": 0.28,
			"scale_y": 0.36,
			"alpha": 0.11,
			"color": Color(0.02, 0.03, 0.08, 0.11),
		}
	var p := clampf(time_in_day / DAY_LENGTH, 0.0, 1.0)
	var skew_x := lerpf(-0.62, 0.78, p)
	var midday_dist := absf(p - 0.46) * 1.85
	var scale_y := clampf(0.32 + midday_dist * midday_dist * 0.22, 0.32, 0.56)
	var alpha := 0.35
	if p < 0.10:
		alpha = lerpf(0.22, 0.35, p / 0.10)
	elif p > 0.82:
		alpha = lerpf(0.35, 0.14, (p - 0.82) / 0.18)
	var base_col := Color(0.04, 0.06, 0.13)
	if p > 0.70:
		base_col = base_col.lerp(Color(0.09, 0.05, 0.14), clampf((p - 0.70) / 0.30, 0.0, 1.0))
	return {
		"skew_x": skew_x,
		"scale_y": scale_y,
		"alpha": alpha,
		"color": Color(base_col.r, base_col.g, base_col.b, alpha),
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
