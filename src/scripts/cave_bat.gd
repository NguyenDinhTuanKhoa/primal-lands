class_name CaveBat
extends Enemy

## Dơi Hang Đá sống trong Map Mỏ: bay vượt qua đá tảng, mắt đỏ rực, hạ gục rơi Đá & Nấm hang.

const BAT_HP := 16.0
const BAT_SPEED := 86.0
const BAT_AGGRO := 240.0
const BAT_DAMAGE := 6.0

var _wander_dir := Vector2.ZERO
var _wander_t := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("raptor")     # không tan biến khi trời sáng vì sống trong Hầm Mỏ
	add_to_group("cave_bat")
	hp = BAT_HP
	collision_mask = 8         # bay qua mỏ đá/quặng (1), chỉ bị tường/rào (8) chặn
	z_index = 4
	if _sprite:
		_apply_enemy_sheet("cave_bat", Vector2(0, -18))


func _physics_process(delta: float) -> void:
	if _dead:
		return

	_attack_timer -= delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	if _sprite:
		_sprite.modulate = Color(2.2, 1.4, 1.4) if _hit_flash > 0.0 else Color.WHITE
	if _sun_shadow and _sprite:
		VFX.sync_sun_shadow(_sun_shadow, _sprite)

	if _is_remote_client():
		var prev_p := global_position
		if _net_target_pos != Vector2.ZERO:
			global_position = global_position.lerp(_net_target_pos, clampf(delta * 14.0, 0.0, 1.0))
		var rvel := (global_position - prev_p) / maxf(0.001, delta)
		_walk_t += delta * 18.0
		_tick_enemy_limbs(delta, rvel, true)
		return

	var target := _nearest_target()
	var dir := Vector2.ZERO
	var spd := BAT_SPEED
	var aggro_now := false
	if target != null and global_position.distance_to(target.global_position) < BAT_AGGRO:
		aggro_now = true
		var to_t := target.global_position - global_position
		if to_t.length() > ATTACK_RANGE * 0.85:
			dir = to_t.normalized()
		elif _attack_timer <= 0.0:
			_bat_bite(target)
	else:
		_wander_t -= delta
		if _wander_t <= 0.0:
			_wander_t = randf_range(1.2, 2.6)
			var ang := randf() * TAU
			_wander_dir = Vector2(cos(ang), sin(ang))
		dir = _wander_dir
		spd = 42.0

	_knockback = _knockback.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	velocity = velocity.lerp(dir * spd + _knockback, clampf(delta * 9.0, 0.0, 1.0))
	move_and_slide()

	if absf(velocity.x) > 8.0 and _sprite:
		_sprite.flip_h = velocity.x > 0.0

	_walk_t += delta * 18.0
	_tick_enemy_limbs(delta, velocity, aggro_now)
	_tick_enemy_voice(delta, aggro_now, 0.95, 1.15)


func _bat_bite(target: Node2D) -> void:
	_attack_timer = 1.15
	if target is Animal:
		target.hurt(BAT_DAMAGE * 0.75, global_position)
	else:
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_method("hurt_player_node"):
			world.hurt_player_node(target, BAT_DAMAGE, "Dơi hang đá lao xuống cắn bạn!")
		else:
			GameState.hurt(BAT_DAMAGE, "Dơi hang đá lao xuống cắn bạn!")


func _update_bar() -> void:
	if not _bar_fill:
		return
	var ratio := clampf(hp / BAT_HP, 0.0, 1.0)
	_bar_fill.size.x = 32.0 * ratio
	var show := hp < BAT_HP
	_bar_bg.visible = show
	_bar_fill.visible = show


func get_prompt() -> String:
	if _dead:
		return ""
	return "E / Chuột trái — Đánh Dơi Hang Đá   ·   %d/%d máu" % [int(ceil(hp)), int(BAT_HP)]


func despawn_at_dawn() -> void:
	pass


func _die() -> void:
	if _dead:
		return
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("spawn_pickup"):
		world.spawn_pickup("stone", 1, global_position + Vector2(-6, -4))
		if randf() < 0.55:
			world.spawn_pickup("mushroom", 1, global_position + Vector2(6, -4))
	super._die()
