class_name PlayerLimbs
extends Node2D

## Hệ thống tay & chân 2 khớp mượt 60-120 FPS cho nhân vật người chơi:
## - Gồm 2 lớp: Back (vẽ sau thân) và Front (vẽ trước thân & cán vũ khí để nắm đấm ôm trọn cán rìu/kiếm/giáo/súng!)
## - Chuyển động chân 2 khớp (Hông -> Gối -> Giày bốt) gập gối, nhấc gót, xuống tấn khi đấm/chém & kẹp yên khi cưỡi thú.
## - Chuyển động tay 2 khớp (Vai -> Khuỷu -> Bàn tay) vung theo bước chạy, đấm liên hoàn trái-phải kiểu Gatling,
##   vung rìu/cuốc 2 tay, chém kiếm xoay hông, đâm giáo liên hoàn, kéo dây cung & cầm 2 tay chịu độ giật súng!

const C_OUTLINE := Color("181425")
const C_SKIN := Color("e6aa82")
const C_SKIN_HI := Color("f9ceaa")
const C_SKIN_SH := Color("b87852")
const C_BOOT := Color("6e4326")
const C_BOOT_HI := Color("a36c40")
const C_BOOT_SOLE := Color("382113")
const C_FUR := Color("f5f7fa")

var is_back_layer := false
var shirt_color := Color("1c75fd")
var pants_color := Color("4d2689")
var char_id := "explorer"

# Trạng thái khung hình hiện tại (do lớp Front tính 1 lần rồi chia sẻ cho lớp Back)
var facing := "down" # "down" | "side" | "up"
var face_x := 1.0    # +1 phải, -1 trái
var gait_phase := 0.0
var move_blend := 0.0
var sprint_blend := 0.0
var is_riding := false
var is_downed := false
var weapon_kind := "fist"
var aim_dir := Vector2.DOWN
var attack_t := 0.0
var attack_dur := 0.28
var combo_side := 1.0
var bow_draw_t := 0.0
var gun_grip_local := Vector2.ZERO
var gun_forend_local := Vector2.ZERO
var gun_active := false
var gun_reloading := false

# Kết quả xuất ra cho Player (torso bob/lean + neo đặt cán vũ khí)
var torso_bob := 0.0
var torso_lean := Vector2.ZERO
var torso_tilt := 0.0
var tool_grip_pos := Vector2(7, -12)
var tool_grip_rot := 0.45
var tool_flip_x := 1.0

# Toạ độ khớp đã tính cho 2 chân & 2 tay (dùng chung giữa Back & Front)
var _hip_l := Vector2(-3.0, -11.0)
var _knee_l := Vector2(-3.0, -5.5)
var _foot_l := Vector2(-3.0, -0.5)
var _lift_l := 0.0

var _hip_r := Vector2(3.0, -11.0)
var _knee_r := Vector2(3.0, -5.5)
var _foot_r := Vector2(3.0, -0.5)
var _lift_r := 0.0

var _sh_l := Vector2(-6.2, -21.0)
var _el_l := Vector2(-7.0, -16.0)
var _ha_l := Vector2(-6.5, -11.5)

var _sh_r := Vector2(6.2, -21.0)
var _el_r := Vector2(7.0, -16.0)
var _ha_r := Vector2(6.5, -11.5)


func copy_pose_from(other: PlayerLimbs) -> void:
	shirt_color = other.shirt_color
	pants_color = other.pants_color
	char_id = other.char_id
	facing = other.facing
	face_x = other.face_x
	is_riding = other.is_riding
	is_downed = other.is_downed
	weapon_kind = other.weapon_kind
	aim_dir = other.aim_dir
	attack_t = other.attack_t
	_hip_l = other._hip_l
	_knee_l = other._knee_l
	_foot_l = other._foot_l
	_lift_l = other._lift_l
	_hip_r = other._hip_r
	_knee_r = other._knee_r
	_foot_r = other._foot_r
	_lift_r = other._lift_r
	_sh_l = other._sh_l
	_el_l = other._el_l
	_ha_l = other._ha_l
	_sh_r = other._sh_r
	_el_r = other._el_r
	_ha_r = other._ha_r
	queue_redraw()


## Giải bài toán IK 2 đoạn trong mặt phẳng 2D (giữ khớp khuỷu / gối luôn gập đúng chiều tự nhiên)
static func _solve_2bone(root: Vector2, target: Vector2, len1: float, len2: float, bend_sign: float) -> Vector2:
	var diff := target - root
	var dist := diff.length()
	var max_reach := (len1 + len2) * 0.995
	var min_reach := absf(len1 - len2) + 0.4
	if dist < 0.001:
		return root + Vector2(bend_sign * len1 * 0.5, len1 * 0.7)
	var d := clampf(dist, min_reach, max_reach)
	var dir := diff / dist
	var cos_a := clampf((len1 * len1 + d * d - len2 * len2) / (2.0 * len1 * d), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var perp := Vector2(-dir.y, dir.x) * bend_sign
	return root + (dir * cos_a + perp * sin_a) * len1


func update_kinematics(delta: float, vel: Vector2, sprinting: bool) -> void:
	var spd := vel.length()
	var target_move := clampf(spd / 95.0, 0.0, 1.38)
	move_blend = lerpf(move_blend, target_move, clampf(delta * 14.0, 0.0, 1.0))
	sprint_blend = lerpf(sprint_blend, 1.0 if (sprinting and spd > 30.0) else 0.0, clampf(delta * 10.0, 0.0, 1.0))

	if spd > 6.0 and not is_riding and not is_downed:
		gait_phase = fmod(gait_phase + delta * (7.2 + spd * 0.056), TAU)
	else:
		# Êm ái trả bước chân về thế đứng nghỉ
		var sin_g := sin(gait_phase)
		if absf(sin_g) > 0.04:
			gait_phase += delta * 6.0 * (-1.0 if sin_g > 0.0 else 1.0)

	var atk_p := 0.0
	var atk_blend := 0.0
	if attack_t > 0.0 and attack_dur > 0.001:
		atk_p = clampf(1.0 - attack_t / attack_dur, 0.0, 1.0)
		atk_blend = sin(atk_p * PI)

	# Nhịp nhún thân người khi bước đi + xuống tấn khi ra đòn
	torso_bob = -absf(sin(gait_phase)) * 1.65 * minf(1.0, move_blend)
	if is_riding or is_downed:
		torso_bob = 0.0

	torso_lean = Vector2.ZERO
	torso_tilt = 0.0
	if atk_blend > 0.01 and not is_downed:
		var lean_amt := 3.0 if weapon_kind == "fist" else 2.2
		torso_lean = Vector2(aim_dir.x * lean_amt, aim_dir.y * lean_amt * 0.45) * atk_blend
		torso_tilt = clampf(aim_dir.x * 0.10, -0.11, 0.11) * atk_blend
		if not is_riding:
			torso_bob += 1.2 * atk_blend
	elif sprint_blend > 0.05 and not is_riding and not is_downed:
		torso_tilt = face_x * 0.065 * sprint_blend if facing == "side" else 0.0

	var body_off := Vector2(torso_lean.x, torso_bob + torso_lean.y)

	# --- 1) TÍNH 2 KHỚP CHÂN (Hông -> Gối -> Giày bốt) ---
	var s_sin := sin(gait_phase)
	var s_cos := cos(gait_phase)
	var mb := minf(1.25, move_blend)

	if facing == "side":
		_hip_l = Vector2(-0.8 * face_x, -11.0) + body_off
		_hip_r = Vector2(0.8 * face_x, -11.0) + body_off
	else:
		_hip_l = Vector2(-3.0, -11.0) + body_off
		_hip_r = Vector2(3.0, -11.0) + body_off

	if is_riding:
		# Kẹp gối lên yên thú cưỡi
		if facing == "side":
			_foot_l = _hip_l + Vector2(3.5 * face_x, 8.2)
			_foot_r = _hip_r + Vector2(4.2 * face_x, 8.5)
			_knee_l = _solve_2bone(_hip_l, _foot_l, 5.5, 5.5, -face_x)
			_knee_r = _solve_2bone(_hip_r, _foot_r, 5.5, 5.5, -face_x)
		else:
			_foot_l = _hip_l + Vector2(-3.2, 8.2)
			_foot_r = _hip_r + Vector2(3.2, 8.2)
			_knee_l = _hip_l + Vector2(-3.6, 3.6)
			_knee_r = _hip_r + Vector2(3.6, 3.6)
		_lift_l = 0.0
		_lift_r = 0.0
	else:
		# Bước đi / chạy 2 khớp tự nhiên
		var stride_x := (5.8 + 2.2 * sprint_blend) * mb
		var lift_h := (3.2 + 1.4 * sprint_blend) * mb
		if facing == "side":
			var fl_x := -s_sin * stride_x * face_x
			var fr_x := s_sin * stride_x * face_x
			_lift_l = maxf(0.0, -s_cos) * minf(1.0, mb)
			_lift_r = maxf(0.0, s_cos) * minf(1.0, mb)
			_foot_l = Vector2(-0.8 * face_x + fl_x, -0.4 - _lift_l * lift_h)
			_foot_r = Vector2(0.8 * face_x + fr_x, -0.4 - _lift_r * lift_h)
			# Xuống tấn rộng khi đang đấm/vung vũ khí!
			if atk_blend > 0.01:
				var stance_f := Vector2(4.6 * face_x, -0.2)
				var stance_b := Vector2(-5.2 * face_x, -0.2)
				_foot_r = _foot_r.lerp(stance_f, atk_blend * 0.85)
				_foot_l = _foot_l.lerp(stance_b, atk_blend * 0.85)
				_lift_l *= (1.0 - atk_blend)
				_lift_r *= (1.0 - atk_blend)
			# Đầu gối luôn gập về phía trước mặt (bend_sign = -face_x với hệ toạ độ Y hướng xuống)
			_knee_l = _solve_2bone(_hip_l, _foot_l, 5.8, 5.8, -face_x)
			_knee_r = _solve_2bone(_hip_r, _foot_r, 5.8, 5.8, -face_x)
		else:
			var step_y := (3.6 + 1.2 * sprint_blend) * mb
			var step_lat := 1.1 * mb
			_lift_l = maxf(0.0, s_sin) * minf(1.0, mb)
			_lift_r = maxf(0.0, -s_sin) * minf(1.0, mb)
			_foot_l = Vector2(-3.1 - step_lat * _lift_l, -0.4 - s_sin * step_y)
			_foot_r = Vector2(3.1 + step_lat * _lift_r, -0.4 + s_sin * step_y)
			if atk_blend > 0.01:
				_foot_l = _foot_l.lerp(Vector2(-4.8, -0.2 - aim_dir.y * 1.8), atk_blend * 0.8)
				_foot_r = _foot_r.lerp(Vector2(4.8, -0.2 + aim_dir.y * 1.8), atk_blend * 0.8)
			_knee_l = (_hip_l + _foot_l) * 0.5 + Vector2(-1.0 * (0.4 + _lift_l), -0.6 * _lift_l)
			_knee_r = (_hip_r + _foot_r) * 0.5 + Vector2(1.0 * (0.4 + _lift_r), -0.6 * _lift_r)

	# --- 2) TÍNH 2 KHỚP TAY (Vai -> Khuỷu -> Bàn tay) ---
	if facing == "side":
		_sh_l = Vector2(-2.0 * face_x, -21.0) + body_off
		_sh_r = Vector2(1.2 * face_x, -20.5) + body_off
	else:
		_sh_l = Vector2(-6.2, -21.0) + body_off
		_sh_r = Vector2(6.2, -21.0) + body_off

	if gun_active:
		# Cầm súng 2 tay thật: tay sau ôm báng cò, tay trước đỡ ốp lót nòng (hạ xuống khi nạp đạn)
		var g_rear := gun_grip_local
		var g_front := gun_forend_local
		if gun_reloading:
			g_front += Vector2(0.0, 4.5)
		if facing == "side":
			_ha_r = g_rear
			_ha_l = g_front
		else:
			_ha_r = g_rear if aim_dir.x >= 0.0 else g_front
			_ha_l = g_front if aim_dir.x >= 0.0 else g_rear
		_el_l = _solve_2bone(_sh_l, _ha_l, 5.6, 5.6, 1.0 if aim_dir.x >= 0.0 else -1.0)
		_el_r = _solve_2bone(_sh_r, _ha_r, 5.6, 5.6, 1.0 if aim_dir.x >= 0.0 else -1.0)
	elif weapon_kind == "bow":
		var a_dir := aim_dir.normalized() if aim_dir.length() > 0.01 else Vector2(face_x, 0.0)
		var draw_amt := clampf(bow_draw_t / 0.22, 0.0, 1.0)
		var bow_hand := _sh_r + a_dir * 10.5
		var str_hand := _sh_l + a_dir * lerpf(6.5, -2.5, draw_amt) + Vector2(0.0, -1.5 * draw_amt)
		_ha_r = bow_hand
		_ha_l = str_hand
		tool_grip_pos = bow_hand
		tool_grip_rot = a_dir.angle() + PI * 0.25
		tool_flip_x = 1.0
		_el_r = _solve_2bone(_sh_r, _ha_r, 5.8, 5.8, 1.0 if a_dir.x >= 0.0 else -1.0)
		_el_l = _solve_2bone(_sh_l, _ha_l, 5.8, 5.8, -1.0 if a_dir.x >= 0.0 else 1.0)
	elif weapon_kind == "fist":
		if atk_blend > 0.01:
			# ĐẤM LIÊN HOÀN TRÁI-PHẢI KIỂU GATLING! Một tay co cùi chỏ về hông, tay kia tung cú đấm vươn dài!
			var a_dir := aim_dir.normalized() if aim_dir.length() > 0.01 else Vector2(face_x, 0.0)
			var perp := Vector2(-a_dir.y, a_dir.x)
			var flurry := sin(atk_p * TAU * 2.2) * combo_side
			var punch_r := clampf(flurry, 0.0, 1.0)
			var punch_l := clampf(-flurry, 0.0, 1.0)
			var ext_r := lerpf(-4.2, 14.8, punch_r)
			var ext_l := lerpf(-4.2, 14.8, punch_l)
			_ha_r = _sh_r + a_dir * ext_r + perp * (2.4 * (0.4 + 0.6 * punch_r))
			_ha_l = _sh_l + a_dir * ext_l - perp * (2.4 * (0.4 + 0.6 * punch_l))
			_el_r = _solve_2bone(_sh_r, _ha_r, 6.4, 6.4, 1.0 if a_dir.x >= 0.0 else -1.0)
			_el_l = _solve_2bone(_sh_l, _ha_l, 6.4, 6.4, -1.0 if a_dir.x >= 0.0 else 1.0)
		else:
			# Vung tay tự nhiên ngược pha bước chân (gập khuỷu khi chạy nhanh)
			var arm_sw := (5.4 + 2.8 * sprint_blend) * mb
			var arm_lift := (1.8 + 2.4 * sprint_blend) * mb
			if facing == "side":
				_ha_l = _sh_l + Vector2(s_sin * arm_sw * face_x, 8.8 - absf(s_sin) * arm_lift)
				_ha_r = _sh_r + Vector2(-s_sin * arm_sw * face_x, 8.8 - absf(s_sin) * arm_lift)
				_el_l = _solve_2bone(_sh_l, _ha_l, 5.2, 5.2, face_x)
				_el_r = _solve_2bone(_sh_r, _ha_r, 5.2, 5.2, face_x)
			else:
				_ha_l = _sh_l + Vector2(-0.8, 9.0 + s_sin * arm_sw * 0.55)
				_ha_r = _sh_r + Vector2(0.8, 9.0 - s_sin * arm_sw * 0.55)
				_el_l = (_sh_l + _ha_l) * 0.5 + Vector2(-1.2 - 0.8 * sprint_blend, 0.2)
				_el_r = (_sh_r + _ha_r) * 0.5 + Vector2(1.2 + 0.8 * sprint_blend, 0.2)
	else:
		# Cầm vũ khí cận chiến / dụng cụ (axe, iron_axe, pickaxe, spear, dino_spear, iron_sword, torch, fishing_rod)
		var a_dir := aim_dir.normalized() if aim_dir.length() > 0.01 else Vector2(face_x, 0.0)
		var a_ang := a_dir.angle()
		var sw_flip := -1.0 if a_dir.x < -0.05 else 1.0
		var center_sh := (_sh_l + _sh_r) * 0.5
		if atk_blend > 0.01:
			if weapon_kind in ["spear", "dino_spear"]:
				# Đâm giáo liên hoàn: kéo lùi rồi chọc thẳng cực mạnh dọc hướng ngắm!
				var jab := 0.0
				if atk_p < 0.18:
					jab = -lerpf(0.0, 5.5, atk_p / 0.18)
				else:
					var jt := (atk_p - 0.18) / 0.82
					jab = sin(jt * PI) * 14.5 + sin(jt * TAU * 2.0) * 3.2
				_ha_r = _sh_r + a_dir * (5.0 + jab)
				_ha_l = _sh_l + a_dir * (1.5 + jab * 0.55)
				tool_grip_pos = _ha_r
				tool_grip_rot = a_ang + PI * 0.5
				tool_flip_x = 1.0
			else:
				# Vung rìu / cuốc / kiếm / đuốc / cần câu theo cung lực mạnh
				var dir_sign := sw_flip * (combo_side if weapon_kind == "iron_sword" else 1.0)
				var arc_off := 0.0
				if atk_p < 0.22:
					arc_off = lerpf(0.0, -1.45, atk_p / 0.22) * dir_sign
				elif atk_p < 0.64:
					var ct := (atk_p - 0.22) / 0.42
					arc_off = lerpf(-1.45, 1.25, 1.0 - pow(1.0 - ct, 2.2)) * dir_sign
				else:
					var rt := (atk_p - 0.64) / 0.36
					arc_off = lerpf(1.25, 0.35, rt) * dir_sign
				var cur_ang := a_ang + arc_off
				var reach := 13.4 if weapon_kind == "war_hammer" else (12.2 if weapon_kind == "iron_sword" else 11.2)
				_ha_r = center_sh + Vector2.from_angle(cur_ang) * reach
				if weapon_kind in ["axe", "iron_axe", "pickaxe", "war_hammer"]:
					# Hai tay cùng nắm cán rìu / cuốc / búa chiến!
					_ha_l = center_sh + Vector2.from_angle(cur_ang - 0.22 * dir_sign) * (reach - 3.6)
				else:
					# Tay phụ giữ thăng bằng khi vung kiếm 1 tay / đuốc
					_ha_l = _sh_l - a_dir * 4.5 + Vector2(0.0, 4.5)
				tool_grip_pos = _ha_r
				tool_grip_rot = cur_ang + PI * 0.5
				tool_flip_x = sw_flip
		else:
			# Tư thế mang vũ khí tự nhiên khi đi/đứng (tay ôm đúng cán, đung đưa nhẹ theo bước chân)
			var idle_bob := sin(gait_phase) * 1.6 * minf(1.0, mb)
			if weapon_kind == "torch":
				_ha_r = _sh_r + Vector2(5.2 * face_x, -2.5 + idle_bob)
				_ha_l = _sh_l + Vector2(-1.5 * face_x, 8.2 - idle_bob)
				tool_grip_pos = _ha_r
				tool_grip_rot = 0.22 * face_x
				tool_flip_x = face_x
			elif weapon_kind in ["spear", "dino_spear"]:
				_ha_r = _sh_r + Vector2(4.8 * face_x, 4.5 + idle_bob)
				_ha_l = _sh_l + Vector2(1.0 * face_x, 6.2 + idle_bob * 0.7)
				tool_grip_pos = _ha_r
				tool_grip_rot = (0.42 if facing == "down" else (-0.45 * face_x))
				tool_flip_x = face_x
			else:
				if facing == "side":
					_ha_r = _sh_r + Vector2(5.2 * face_x, 5.2 + idle_bob)
					_ha_l = _sh_l + Vector2(2.4 * face_x, 6.4 - idle_bob * 0.5) if weapon_kind in ["axe", "iron_axe", "pickaxe", "war_hammer"] else (_sh_l + Vector2(-3.2 * face_x, 7.2 - idle_bob))
					tool_grip_pos = _ha_r
					tool_grip_rot = -0.42 * face_x
					tool_flip_x = face_x
				elif facing == "up":
					_ha_r = _sh_r + Vector2(1.5, 4.0 + idle_bob)
					_ha_l = _sh_l + Vector2(-0.8, 7.8 - idle_bob)
					tool_grip_pos = _ha_r
					tool_grip_rot = -0.62
					tool_flip_x = 1.0
				else:
					_ha_r = _sh_r + Vector2(1.2, 6.2 + idle_bob)
					_ha_l = _sh_l + Vector2(-0.8, 7.8 - idle_bob)
					tool_grip_pos = _ha_r
					tool_grip_rot = 0.48
					tool_flip_x = 1.0
		_el_r = _solve_2bone(_sh_r, _ha_r, 5.8, 5.8, 1.0 if facing != "side" else face_x)
		_el_l = _solve_2bone(_sh_l, _ha_l, 5.8, 5.8, -1.0 if facing != "side" else face_x)

	queue_redraw()


func _draw() -> void:
	var p_base := pants_color
	var p_hi := pants_color.lerp(Color.WHITE, 0.20)
	var p_sh := pants_color * 0.62
	var s_base := shirt_color
	var s_hi := shirt_color.lerp(Color.WHITE, 0.20)
	var s_sh := shirt_color * 0.62

	if is_back_layer:
		if facing == "side":
			# Chân xa & tay xa nằm sau thân
			_draw_leg(_hip_l, _knee_l, _foot_l, _lift_l, p_sh, p_base, true)
			_draw_arm(_sh_l, _el_l, _ha_l, s_sh, s_base, C_SKIN_SH, C_SKIN, false)
		elif facing == "up":
			# Quay lưng: 2 tay đưa ra trước ngực nên nằm sau lưng
			_draw_arm(_sh_l, _el_l, _ha_l, s_sh, s_base, C_SKIN_SH, C_SKIN, false)
			_draw_arm(_sh_r, _el_r, _ha_r, s_base, s_hi, C_SKIN_SH, C_SKIN, true)
			# Chân bước lên trước vẽ ở lớp sau
			if _foot_l.y < _foot_r.y:
				_draw_leg(_hip_l, _knee_l, _foot_l, _lift_l, p_sh, p_base, true)
			else:
				_draw_leg(_hip_r, _knee_r, _foot_r, _lift_r, p_sh, p_base, true)
		else:
			# Nhìn thẳng: chân lùi phía sau vẽ lớp sau
			if _foot_l.y < _foot_r.y:
				_draw_leg(_hip_l, _knee_l, _foot_l, _lift_l, p_sh, p_base, true)
			else:
				_draw_leg(_hip_r, _knee_r, _foot_r, _lift_r, p_sh, p_base, true)
	else:
		if facing == "side":
			# Chân gần & tay gần nắm đè lên cán vũ khí
			_draw_leg(_hip_r, _knee_r, _foot_r, _lift_r, p_base, p_hi, false)
			_draw_arm(_sh_r, _el_r, _ha_r, s_base, s_hi, C_SKIN, C_SKIN_HI, true)
		elif facing == "up":
			if _foot_l.y >= _foot_r.y:
				_draw_leg(_hip_l, _knee_l, _foot_l, _lift_l, p_base, p_hi, false)
			else:
				_draw_leg(_hip_r, _knee_r, _foot_r, _lift_r, p_base, p_hi, false)
		else:
			if _foot_l.y >= _foot_r.y:
				_draw_leg(_hip_l, _knee_l, _foot_l, _lift_l, p_base, p_hi, false)
			else:
				_draw_leg(_hip_r, _knee_r, _foot_r, _lift_r, p_base, p_hi, false)
			_draw_arm(_sh_l, _el_l, _ha_l, s_base, s_hi, C_SKIN, C_SKIN_HI, false)
			_draw_arm(_sh_r, _el_r, _ha_r, s_base, s_hi, C_SKIN, C_SKIN_HI, true)


func _draw_seg(a: Vector2, b: Vector2, r: float, fill: Color, hi: Color) -> void:
	var orad := r + 1.05
	draw_line(a, b, C_OUTLINE, orad * 2.0, true)
	draw_circle(a, orad, C_OUTLINE)
	draw_circle(b, orad, C_OUTLINE)
	draw_line(a, b, fill, r * 2.0, true)
	draw_circle(a, r, fill)
	draw_circle(b, r, fill)
	var off := Vector2(-0.4, -0.35)
	draw_line(a + off, b + off, hi, maxf(0.9, r * 0.85), true)


func _draw_leg(hip: Vector2, knee: Vector2, foot: Vector2, lift: float, col: Color, hi: Color, is_far: bool) -> void:
	var r_thigh := 2.05 if not is_far else 1.85
	var r_shin := 1.85 if not is_far else 1.70
	_draw_seg(hip, knee, r_thigh, col, hi)
	_draw_seg(knee, foot, r_shin, col, hi)

	# Giày bốt da 3D (xoay mũi giày theo hướng bước & hiện đế sẫm khi nhấc gót)
	var toe_v := Vector2(2.6 * face_x, 0.35) if facing == "side" else Vector2(0.0, 1.35)
	var b_start := foot + Vector2(0.0, -0.4)
	var b_end := foot + toe_v
	var boot_col := C_BOOT.darkened(0.18) if is_far else C_BOOT
	var boot_hi := C_BOOT if is_far else C_BOOT_HI
	_draw_seg(b_start, b_end, 1.85, boot_col, boot_hi)
	if lift > 0.32:
		draw_line(b_start + Vector2(0, 1.2), b_end + Vector2(0, 1.2), C_BOOT_SOLE, 1.6, true)
	if char_id == "glacier":
		draw_line(foot + Vector2(-2.0, -1.8), foot + Vector2(2.0, -1.8), C_FUR, 2.0, true)


func _draw_arm(sh: Vector2, el: Vector2, hand: Vector2, sleeve_col: Color, sleeve_hi: Color, skin_col: Color, skin_hi: Color, is_main: bool) -> void:
	# Tay áo trên (Vai -> Khuỷu)
	_draw_seg(sh, el, 1.75, sleeve_col, sleeve_hi)
	# Cẳng tay da (Khuỷu -> Cổ tay)
	_draw_seg(el, hand, 1.50, skin_col, skin_hi)
	# Băng cổ tay da cho Thợ Săn
	if char_id == "hunter":
		var wrist := el.lerp(hand, 0.65)
		draw_circle(wrist, 1.9, C_BOOT)
	# Nắm đấm / Bàn tay có viền mực sắc nét
	var fist_r := 2.25 if (weapon_kind == "fist" and attack_t > 0.0) else 1.85
	draw_circle(hand, fist_r + 1.0, C_OUTLINE)
	draw_circle(hand, fist_r, skin_col)
	draw_circle(hand + Vector2(-0.4, -0.4), fist_r * 0.55, skin_hi)
	# Gậy trúc của Trưởng Làng khi đi tay không
	if is_main and char_id == "elder" and weapon_kind == "fist" and attack_t <= 0.0 and not is_riding:
		var top_s := hand + Vector2(2.2 * face_x, -16.0)
		var bot_s := hand + Vector2(2.2 * face_x, 12.0)
		draw_line(top_s, bot_s, C_OUTLINE, 3.8, true)
		draw_line(top_s, bot_s, C_BOOT, 2.0, true)
		draw_line(top_s + Vector2(-0.4, 0), bot_s + Vector2(-0.4, 0), C_BOOT_HI, 0.8, true)
