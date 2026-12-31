class_name Raptor
extends Enemy

## Khủng long săn mồi Velociraptor: sống ở rừng xa khu trại cả ngày lẫn đêm,
## rình mồi trong tầm gần, sợ lửa, khi hạ gục rơi Thịt tươi & Răng khủng long.

const RAPTOR_HP := 30.0
const RAPTOR_SPEED := 78.0
const RAPTOR_AGGRO := 215.0

var _wander_dir := Vector2.ZERO
var _wander_t := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("raptor")
	hp = RAPTOR_HP
	collision_mask = 9   # không đi xuyên gốc cây/đá (1) và hàng rào (8)
	if _sprite:
		_apply_enemy_sheet("raptor", Vector2(0, -18))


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
	var spd := RAPTOR_SPEED
	var aggro_now := false
	if fleeing:
		dir = (global_position - fire.global_position).normalized()
	elif target != null and global_position.distance_to(target.global_position) < RAPTOR_AGGRO:
		aggro_now = true
		var to_t := target.global_position - global_position
		if to_t.length() > ATTACK_RANGE * 0.88:
			dir = to_t.normalized()
		elif _attack_timer <= 0.0:
			_attack(target)
	else:
		# Đi tuần quanh khu rừng
		_wander_t -= delta
		if _wander_t <= 0.0:
			_wander_t = randf_range(1.8, 3.8)
			var ang := randf() * TAU
			_wander_dir = Vector2(cos(ang), sin(ang)) if randf() < 0.65 else Vector2.ZERO
		dir = _wander_dir
		spd = 32.0

	_knockback = _knockback.lerp(Vector2.ZERO, clampf(delta * 7.0, 0.0, 1.0))
	velocity = velocity.lerp(dir * spd + _knockback, clampf(delta * 10.0, 0.0, 1.0))
	move_and_slide()

	if dir != Vector2.ZERO:
		_attack_blocking_wall()
	if absf(velocity.x) > 8.0 and _sprite:
		# Sprite gốc raptor quay mặt sang trái -> đi sang phải thì flip_h = true
		_sprite.flip_h = velocity.x > 0.0

	if _sprite:
		if velocity.length() > 8.0:
			_walk_t += delta * 12.0
			_sprite.position.y = -absf(sin(_walk_t)) * 2.6
			_sprite.rotation = sin(_walk_t) * 0.065
			if _sprite.hframes > 1:
				_sprite.frame = int(_walk_t * 0.95) % _sprite.hframes
		else:
			_sprite.position.y = lerpf(_sprite.position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			_sprite.rotation = lerpf(_sprite.rotation, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			if _sprite.hframes > 1:
				_sprite.frame = 0
	_tick_enemy_voice(delta, aggro_now, 0.92, 1.12)


func _update_bar() -> void:
	if not _bar_fill:
		return
	var ratio := clampf(hp / RAPTOR_HP, 0.0, 1.0)
	_bar_fill.size.x = 32.0 * ratio
	var show := hp < RAPTOR_HP
	_bar_bg.visible = show
	_bar_fill.visible = show


func get_prompt() -> String:
	if _dead:
		return ""
	return "E / Chuột trái — Đánh Khủng long Raptor   ·   %d/%d máu" % [int(ceil(hp)), int(RAPTOR_HP)]


func despawn_at_dawn() -> void:
	# Raptor là khủng long sống ban ngày nên không tan biến lúc bình minh
	pass


func _die() -> void:
	if _dead:
		return
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal("raptor"), global_position, 0.85, -3.0)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("spawn_pickup"):
		world.spawn_pickup("raw_meat", 2, global_position + Vector2(-8, -6))
		world.spawn_pickup("dino_tooth", 1, global_position + Vector2(10, -8))
	super._die()
