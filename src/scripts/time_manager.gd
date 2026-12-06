extends Node

## Quản lý chu kỳ ngày/đêm và màu ánh sáng môi trường.
## Thời gian: ban ngày 150s, ban đêm 90s -> một chu kỳ 4 phút.

signal phase_changed(is_night: bool)
signal new_day_started(day: int)

const DAY_LENGTH := 150.0
const NIGHT_LENGTH := 90.0
const DUSK_TIME := 18.0   # giây cuối ban ngày để trời tối dần
const DAWN_TIME := 12.0   # giây đầu ban ngày để trời sáng dần

const COLOR_DAY := Color(1.0, 1.0, 1.0)
const COLOR_NIGHT := Color(0.30, 0.33, 0.52)
const COLOR_DUSK := Color(0.86, 0.66, 0.58)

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
		# cuoi dem (sap sang) hoi sang len mot chut
		var left := (DAY_LENGTH + NIGHT_LENGTH) - time_in_day
		if left < DAWN_TIME:
			return COLOR_NIGHT.lerp(COLOR_DAY, 1.0 - clampf(left / DAWN_TIME, 0.0, 1.0) * 0.35)
		return COLOR_NIGHT

	# ban ngay: toi dan khi hoang hon
	var left_day := DAY_LENGTH - time_in_day
	if left_day < DUSK_TIME:
		var t := 1.0 - clampf(left_day / DUSK_TIME, 0.0, 1.0)
		return COLOR_DAY.lerp(COLOR_DUSK, t * 0.5).lerp(COLOR_NIGHT, t * 0.35)
	return COLOR_DAY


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
