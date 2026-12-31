class_name PolarBear
extends Enemy

## Gấu Bắc Cực Kỷ Băng Hà: thú săn mồi hùng mạnh trên đồng tuyết,
## máu dày, đánh mạnh, sợ lửa trại, hạ gục rơi Thịt tươi & Lông dày giữ ấm.

const BEAR_HP := 54.0
const BEAR_SPEED := 74.0
const BEAR_AGGRO := 235.0

var _wander_dir := Vector2.ZERO
var _wander_t := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("raptor")
	add_to_group("polar_bear")
	hp = BEAR_HP
	collision_mask = 9
	if _sprite:
		_apply_enemy_sheet("polar_bear", Vector2(0, -18))


func _physics_process(delta: float) -> void:
	if _dead:
		return

	_attack_timer -= delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	if _sprite:
		_sprite.modulate = Color(2.2, 1.5, 1.5) if _hit_flash > 0.0 else Color.WHITE
	if _sun_shadow and _sprite:
		VFX.sync_sun_shadow(_sun_shadow, _sprite)

	if _is_remote_client():
		if _net_target_pos != Vector2.ZERO:
			global_position = global_position.lerp(_net_target_pos, clampf(delta * 14.0, 0.0, 1.0))
		return

	var target := _nearest_target()
	var fire := _nearest_fire()
	var fleeing := fire != null and global_position.distance_to(fire.global_position) < FIRE_PANIC_RANGE
	if fleeing:
		_burn(FIRE_BURN_DPS * delta)

	var dir := Vector2.ZERO
	var spd := BEAR_SPEED
	var aggro_now := false
	if fleeing:
		dir = (global_position - fire.global_position).normalized()
	elif target != null and global_position.distance_to(target.global_position) < BEAR_AGGRO:
		aggro_now = true
		var to_t := target.global_position - global_position
		if to_t.length() > ATTACK_RANGE * 0.92:
			dir = to_t.normalized()
		elif _attack_timer <= 0.0:
			_attack(target)
	else:
		_wander_t -= delta
		if _wander_t <= 0.0:
			_wander_t = randf_range(2.0, 4.0)
			var ang := randf() * TAU
			_wander_dir = Vector2(cos(ang), sin(ang)) if randf() < 0.65 else Vector2.ZERO
		dir = _wander_dir
		spd = 30.0

	_knockback = _knockback.lerp(Vector2.ZERO, clampf(delta * 7.0, 0.0, 1.0))
	velocity = velocity.lerp(dir * spd + _knockback, clampf(delta * 9.5, 0.0, 1.0))
	move_and_slide()

	if dir != Vector2.ZERO:
		_attack_blocking_wall()
	if absf(velocity.x) > 8.0 and _sprite:
		_sprite.flip_h = velocity.x > 0.0

	if _sprite:
		if velocity.length() > 7.0:
			_walk_t += delta * 10.5
			_sprite.position.y = -absf(sin(_walk_t)) * 2.2
			_sprite.rotation = sin(_walk_t) * 0.055
			if _sprite.hframes > 1:
				_sprite.frame = int(_walk_t * 0.95) % _sprite.hframes
		else:
			_sprite.position.y = lerpf(_sprite.position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			_sprite.rotation = lerpf(_sprite.rotation, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			if _sprite.hframes > 1:
				_sprite.frame = 0
	_tick_enemy_voice(delta, aggro_now, 0.88, 1.04)


func _update_bar() -> void:
	if not _bar_fill:
		return
	var ratio := clampf(hp / BEAR_HP, 0.0, 1.0)
	_bar_fill.size.x = 32.0 * ratio
	var show := hp < BEAR_HP
	_bar_bg.visible = show
	_bar_fill.visible = show


func get_prompt() -> String:
	if _dead:
		return ""
	return "E / Chuột trái — Đánh Gấu Bắc Cực   ·   %d/%d máu" % [int(ceil(hp)), int(BEAR_HP)]


func despawn_at_dawn() -> void:
	pass


func _die() -> void:
	if _dead:
		return
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal("polar_bear"), global_position, 0.85, -3.0)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("spawn_pickup"):
		world.spawn_pickup("raw_meat", 2, global_position + Vector2(-8, -6))
		world.spawn_pickup("wool", 2, global_position + Vector2(10, -8))
	super._die()
