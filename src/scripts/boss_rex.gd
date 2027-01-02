class_name BossRex
extends Enemy

## Trùm Khủng long Bạo Chúa T-Rex: không sợ lửa trại, bước chân rung chuyển mặt đất,
## hạ gục rơi Bùa Cổ Đại (hồi máu & tăng tốc vĩnh viễn) + Răng khủng long + Thịt tươi.

const BOSS_MAX_HP := 150.0
const BOSS_SPEED := 72.0
const BOSS_DAMAGE := 15.0
const BOSS_AGGRO := 680.0

var max_hp := BOSS_MAX_HP
var _stomp_t := 0.0
var _charge_cd := 5.0
var _telegraph_t := 0.0
var _dash_t := 0.0
var _recover_t := 0.0
var _charge_dir := Vector2.ZERO
var _dash_hit_done := false
var _warn_label: Label


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("raptor")   # không tan biến khi trời sáng và không chiếm slot bóng đêm thường
	max_hp = BOSS_MAX_HP * GameState.difficulty_mult()
	hp = max_hp
	collision_mask = 9
	z_index = 4
	if _sprite:
		_apply_enemy_sheet("boss_rex", Vector2(0, -26))
	_warn_label = Label.new()
	_warn_label.text = "! SẮP HÚC !"
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_label.position = Vector2(-56, -72)
	_warn_label.custom_minimum_size = Vector2(112, 0)
	_warn_label.add_theme_font_size_override("font_size", 13)
	_warn_label.add_theme_color_override("font_color", Color("ff6b6b"))
	_warn_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_warn_label.add_theme_constant_override("outline_size", 4)
	_warn_label.visible = false
	add_child(_warn_label)
	EventBus.play_sfx.emit(ProceduralAudio.sfx_boss_roar(), 1.0, -1.0)


func _physics_process(delta: float) -> void:
	if _dead:
		return

	_attack_timer -= delta
	_charge_cd = maxf(0.0, _charge_cd - delta)
	_hit_flash = maxf(0.0, _hit_flash - delta)
	if _sprite:
		if _hit_flash > 0.0:
			_sprite.modulate = Color(2.2, 1.4, 1.4)
		elif _telegraph_t > 0.0:
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.025)
			_sprite.modulate = Color(1.0 + 0.65 * pulse, 0.72, 0.45)
		elif _dash_t > 0.0:
			_sprite.modulate = Color(1.35, 0.88, 0.65)
		else:
			_sprite.modulate = Color.WHITE
	if _sun_shadow and _sprite:
		VFX.sync_sun_shadow(_sun_shadow, _sprite)

	if _is_remote_client():
		var prev_p := global_position
		if _net_target_pos != Vector2.ZERO:
			global_position = global_position.lerp(_net_target_pos, clampf(delta * 14.0, 0.0, 1.0))
		var rvel := (global_position - prev_p) / maxf(0.001, delta)
		if rvel.length() > 10.0:
			_walk_t += delta * 9.5
		_tick_enemy_limbs(delta, rvel, rvel.length() > 120.0)
		return

	var target := _nearest_target()
	var dir := Vector2.ZERO
	var move_spd := BOSS_SPEED

	# 1. Trạng thái báo trước cú húc (Telegraph) -> người chơi thấy tín hiệu né đòn
	if _telegraph_t > 0.0:
		_telegraph_t -= delta
		if _warn_label:
			_warn_label.visible = true
		if _telegraph_t <= 0.0:
			if _warn_label:
				_warn_label.visible = false
			_dash_t = 0.48
			_dash_hit_done = false
			EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_boss_roar(), global_position, 1.15, -2.0)
		velocity = _knockback * 0.2
		_knockback = _knockback.lerp(Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))
		move_and_slide()
		return

	# 2. Trạng thái lao húc tốc độ cao
	if _dash_t > 0.0:
		_dash_t -= delta
		dir = _charge_dir
		move_spd = 230.0
		if not _dash_hit_done and target != null and global_position.distance_to(target.global_position) <= ATTACK_RANGE + 18.0:
			_dash_hit_done = true
			_boss_bite(target, 1.25)
		if _dash_t <= 0.0:
			_recover_t = 0.55
			_charge_cd = 6.8
	# 3. Trạng thái hồi sức sau cú húc (khoảng trống phản công công bằng)
	elif _recover_t > 0.0:
		_recover_t -= delta
		dir = Vector2.ZERO
	# 4. Đuổi đánh bình thường hoặc kích hoạt báo trước cú húc
	elif target != null:
		var to_t := target.global_position - global_position
		var dist := to_t.length()
		if dist < BOSS_AGGRO:
			if _charge_cd <= 0.0 and dist >= 90.0 and dist <= 360.0:
				_charge_dir = to_t.normalized()
				_telegraph_t = 0.72
				if _warn_label:
					_warn_label.visible = true
				if absf(_charge_dir.x) > 0.05 and _sprite:
					_sprite.flip_h = _charge_dir.x > 0
				EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_boss_roar(), global_position, 0.82, -3.0)
				var np := _nearest_player()
				if np != null and global_position.distance_to(np.global_position) < 420.0 and np.has_method("shake_camera"):
					np.shake_camera(2.2, 0.14)
				return
			if dist > ATTACK_RANGE + 14.0:
				dir = to_t.normalized()
			elif _attack_timer <= 0.0:
				_boss_bite(target)

	_knockback = _knockback.lerp(Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))
	velocity = dir * move_spd + _knockback * 0.35
	move_and_slide()

	if dir != Vector2.ZERO:
		_attack_blocking_wall()
	if absf(dir.x) > 0.05 and _sprite:
		_sprite.flip_h = dir.x > 0

	if velocity.length() > 10.0:
		_walk_t += delta * 9.5
		_stomp_t += delta
		if _stomp_t >= 0.52:
			_stomp_t = 0.0
			var p := _nearest_player()
			if p != null and global_position.distance_to(p.global_position) < 340.0 and p.has_method("shake_camera"):
				p.shake_camera(1.6, 0.09)
	_tick_enemy_limbs(delta, velocity, _dash_t > 0.0 or _telegraph_t > 0.0)
	_tick_enemy_voice(delta, target != null, 0.86, 1.02)


func _boss_bite(target: Node2D, dmg_mult: float = 1.0) -> void:
	_attack_timer = 1.15
	var dmg := BOSS_DAMAGE * dmg_mult * GameState.difficulty_mult()
	if target is Animal:
		target.hurt(dmg, global_position)
	else:
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_method("hurt_player_node"):
			world.hurt_player_node(target, dmg, "Chúa Tể T-Rex ngoạm trúng bạn!")
		else:
			GameState.hurt(dmg, "Chúa Tể T-Rex ngoạm trúng bạn!")
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_boss_roar(), global_position, 1.25, -4.0)
	if _sprite:
		var tw := create_tween()
		tw.tween_property(_sprite, "scale", Vector2(1.16, 0.90), 0.08)
		tw.tween_property(_sprite, "scale", Vector2.ONE, 0.14)


func _update_bar() -> void:
	if not _bar_fill:
		return
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	_bar_fill.size.x = 32.0 * ratio
	_bar_bg.visible = hp < max_hp
	_bar_fill.visible = hp < max_hp


func get_prompt() -> String:
	if _dead:
		return ""
	return "CHÚA TỂ T-REX   ·   %d/%d máu" % [int(ceil(hp)), int(max_hp)]


func despawn_at_dawn() -> void:
	pass


func _die() -> void:
	if _dead:
		return
	if _warn_label:
		_warn_label.visible = false
	GameState.bosses_slain += 1
	GameState.enemies_slain += 1
	EventBus.play_sfx.emit(ProceduralAudio.sfx_boss_roar(), 0.72, 0.0)
	GameState.message_requested.emit("ĐÃ HẠ GỤC CHÚA TỂ T-REX! Rơi Bùa Cổ Đại huyền thoại!", Color("ffd166"))
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("spawn_pickup"):
		if GameState.count("primal_amulet") == 0:
			world.spawn_pickup("primal_amulet", 1, global_position + Vector2(0, -14))
		world.spawn_pickup("dino_tooth", 3, global_position + Vector2(-14, -6))
		world.spawn_pickup("raw_meat", 4, global_position + Vector2(14, -6))
	else:
		GameState.add_item("primal_amulet", 1)
	VFX.spawn_burst(get_parent(), global_position + Vector2(0, -18), Color("ffd166"), 16, 130.0, 1.2, 140.0)
	super._die()
