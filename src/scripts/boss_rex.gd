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


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("raptor")   # không tan biến khi trời sáng và không chiếm slot bóng đêm thường
	max_hp = BOSS_MAX_HP * GameState.difficulty_mult()
	hp = max_hp
	collision_mask = 9
	z_index = 4
	if _sprite:
		_sprite.texture = load("res://assets/boss_rex.png")
		_sprite.offset = Vector2(0, -26)
	EventBus.play_sfx.emit(ProceduralAudio.sfx_boss_roar(), 1.0, -1.0)


func _physics_process(delta: float) -> void:
	if _dead:
		return

	_attack_timer -= delta
	_hit_flash = maxf(0.0, _hit_flash - delta)
	if _sprite:
		_sprite.modulate = Color(2.2, 1.4, 1.4) if _hit_flash > 0.0 else Color.WHITE

	if _is_remote_client():
		if _net_target_pos != Vector2.ZERO:
			global_position = global_position.lerp(_net_target_pos, clampf(delta * 14.0, 0.0, 1.0))
		return

	var target := _nearest_target()
	var dir := Vector2.ZERO
	if target != null:
		var to_t := target.global_position - global_position
		var dist := to_t.length()
		if dist < BOSS_AGGRO:
			if dist > ATTACK_RANGE + 14.0:
				dir = to_t.normalized()
			elif _attack_timer <= 0.0:
				_boss_bite(target)

	_knockback = _knockback.lerp(Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))
	velocity = dir * BOSS_SPEED + _knockback * 0.35
	move_and_slide()

	if dir != Vector2.ZERO:
		_attack_blocking_wall()
	if absf(dir.x) > 0.05 and _sprite:
		_sprite.flip_h = dir.x > 0

	if velocity.length() > 10.0:
		_walk_t += delta * 9.5
		if _sprite:
			_sprite.position.y = -absf(sin(_walk_t)) * 4.5
		_stomp_t += delta
		if _stomp_t >= 0.52:
			_stomp_t = 0.0
			var p := _nearest_player()
			if p != null and global_position.distance_to(p.global_position) < 340.0 and p.has_method("shake_camera"):
				p.shake_camera(1.6, 0.09)


func _boss_bite(target: Node2D) -> void:
	_attack_timer = 1.15
	var dmg := BOSS_DAMAGE * GameState.difficulty_mult()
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
	GameState.bosses_slain += 1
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
