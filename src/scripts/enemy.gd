class_name Enemy
extends CharacterBody2D

## Bóng đêm: chỉ xuất hiện ban đêm, đuổi theo người chơi, sợ lửa trại.

const MAX_HP := 22.0
const SPEED := 66.0
const DAMAGE := 9.0
const ATTACK_RANGE := 42.0
const ATTACK_COOLDOWN := 1.25
const AGGRO_RANGE := 460.0
const FIRE_PANIC_RANGE := 205.0   # vào gần lửa là bị thiêu
const FIRE_BURN_DPS := 9.0
const KNOCKBACK := 170.0
const WALL_DAMAGE := 22.0         # mỗi cú đập (rào 90 máu -> ~5 giây)

var hp := MAX_HP
var _dead := false
var _net_puppet := false
var _net_target_pos := Vector2.ZERO
var _attack_timer := 0.0
var _knockback := Vector2.ZERO
var _hit_flash := 0.0
var _walk_t := 0.0
var _call_timer := 0.0
var _was_aggro := false
var _voice_species := "enemy_shadow"

var _sprite: Sprite2D
var _sun_shadow: Sprite2D
var _bar_bg: ColorRect
var _bar_fill: ColorRect
var _limbs_back: CreatureLimbs
var _limbs_front: CreatureLimbs
var _net_prev_pos := Vector2.ZERO


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4      # tầng riêng, không đụng người chơi
	collision_mask = 8       # xuyên cây đá, nhưng bị hàng rào chặn lại
	z_index = 3
	_build_visual()
	_build_collision()
	_call_timer = randf_range(3.5, 9.5)


## Phải có hình va chạm thì Area2D của người chơi mới "thấy" được bóng đêm
## (nếu không sẽ không bao giờ chọn được mục tiêu để đánh).
func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	shape.position = Vector2(0, -10)
	var circle := CircleShape2D.new()
	circle.radius = 13.0
	shape.shape = circle
	add_child(shape)


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(24, 11), Vector2(0, 2))

	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	if not GameState.low_spec:
		_sprite.material = VFX.get_entity_lit_material()
	add_child(_sprite)
	_sun_shadow = VFX.attach_sun_shadow(self, _sprite, 2.0)
	_apply_enemy_sheet("enemy_shadow", Vector2(0, -22))
	GameState.low_spec_changed.connect(_on_low_spec_changed)

	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(0, 0, 0, 0.7)
	_bar_bg.position = Vector2(-17, -50)
	_bar_bg.size = Vector2(34, 5)
	_bar_bg.visible = false
	add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color("d84a4a")
	_bar_fill.position = Vector2(-16, -49)
	_bar_fill.size = Vector2(32, 3)
	_bar_fill.visible = false
	add_child(_bar_fill)


func _on_low_spec_changed(enabled: bool) -> void:
	if _sprite:
		_sprite.material = null if enabled else VFX.get_entity_lit_material()
		if enabled and _sprite.hframes > 1:
			_sprite.frame = 0
	if _limbs_back:
		_limbs_back.visible = not enabled
	if _limbs_front:
		_limbs_front.visible = not enabled


func _apply_enemy_sheet(species_key: String, spr_offset: Vector2) -> void:
	_voice_species = species_key
	if not _sprite:
		return
	var sheet_path := "res://assets/%s_sheet.png" % species_key
	if ResourceLoader.exists(sheet_path):
		_sprite.texture = load(sheet_path)
		_sprite.hframes = 4
		_sprite.frame = 0
	else:
		_sprite.texture = load("res://assets/%s.png" % species_key)
		_sprite.hframes = 1
		_sprite.frame = 0
	_sprite.offset = spr_offset
	if _sun_shadow:
		VFX.sync_sun_shadow(_sun_shadow, _sprite)
	if CreatureLimbs.has_rig(species_key):
		_setup_enemy_limbs(species_key)


func _setup_enemy_limbs(species_key: String) -> void:
	if _limbs_back != null:
		_limbs_back.queue_free()
	if _limbs_front != null:
		_limbs_front.queue_free()
	_limbs_back = CreatureLimbs.new()
	_limbs_back.name = "LimbsBack"
	_limbs_back.setup(species_key, true)
	add_child(_limbs_back)
	if _sprite:
		move_child(_limbs_back, _sprite.get_index())
	_limbs_front = CreatureLimbs.new()
	_limbs_front.name = "LimbsFront"
	_limbs_front.setup(species_key, false)
	add_child(_limbs_front)
	if _sprite:
		move_child(_limbs_front, _sprite.get_index() + 1)
	_limbs_back.visible = not GameState.low_spec
	_limbs_front.visible = not GameState.low_spec
	_limbs_front.update_kinematics(0.016, Vector2.ZERO, false)
	_limbs_back.copy_pose_from(_limbs_front)
	if not GameState.low_spec and _sprite and _sprite.hframes > 1:
		_sprite.frame = 1


func _tick_enemy_limbs(delta: float, move_vel: Vector2, is_fast: bool = false) -> void:
	if _sprite == null:
		return
	var use_limbs := (_limbs_front != null and _limbs_back != null and _sprite.hframes > 1 and not GameState.low_spec)
	if _sprite.hframes > 1:
		var wf := int(_walk_t * 0.95) % 3
		_sprite.frame = 0 if (move_vel.length() <= 6.0 and _voice_species != "cave_bat") else (0 if wf == 0 else (2 if wf == 1 else 3))
	if _sun_shadow:
		VFX.sync_sun_shadow(_sun_shadow, _sprite)
	if not use_limbs:
		if _limbs_front:
			_limbs_front.visible = false
		if _limbs_back:
			_limbs_back.visible = false
		return
	_limbs_front.visible = true
	_limbs_back.visible = true
	_sprite.frame = 1
	_limbs_front.update_kinematics(delta, move_vel, _sprite.flip_h, is_fast)
	_limbs_back.copy_pose_from(_limbs_front)
	_sprite.position.y = _limbs_front.torso_bob
	_sprite.rotation = _limbs_front.torso_pitch
	_limbs_front.modulate = _sprite.modulate
	_limbs_back.modulate = _sprite.modulate


func _tick_enemy_voice(delta: float, is_aggro: bool, pitch_min: float = 0.92, pitch_max: float = 1.08) -> void:
	if not GameState.active:
		return
	if is_aggro and not _was_aggro:
		AudioManager.play_creature_call(_voice_species, global_position, randf_range(pitch_min, pitch_max), -2.5)
		_call_timer = randf_range(5.5, 10.5)
	_was_aggro = is_aggro
	_call_timer -= delta
	if _call_timer <= 0.0:
		_call_timer = randf_range(5.0, 9.5) if is_aggro else randf_range(7.0, 14.0)
		AudioManager.play_creature_call(_voice_species, global_position, randf_range(pitch_min, pitch_max), -3.5 if is_aggro else -5.0)


func _is_remote_client() -> bool:
	if _net_puppet:
		return true
	if not multiplayer.has_multiplayer_peer():
		return false
	var mp := multiplayer.multiplayer_peer
	if mp is OfflineMultiplayerPeer or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	return not multiplayer.is_server()


func apply_net_state(pos: Vector2, new_hp: float, flip: bool) -> void:
	_net_puppet = true
	_net_target_pos = pos
	if new_hp < hp - 0.1:
		_hit_flash = 0.13
	hp = new_hp
	if _sprite:
		_sprite.flip_h = flip
	_update_bar()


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

	var player := _nearest_target()
	if player == null:
		return

	var to_player := player.global_position - global_position
	var dist := to_player.length()

	# sợ và bị thiêu khi lại gần lửa trại
	var fire := _nearest_fire()
	var fleeing := false
	if fire != null and global_position.distance_to(fire.global_position) < FIRE_PANIC_RANGE:
		fleeing = true
		_burn(FIRE_BURN_DPS * delta)

	var dir := Vector2.ZERO
	var aggro_now := false
	if fleeing:
		dir = (global_position - fire.global_position).normalized()
	elif dist < AGGRO_RANGE:
		aggro_now = true
		if dist > ATTACK_RANGE * 0.85:
			dir = to_player.normalized()
		elif _attack_timer <= 0.0:
			_attack(player)

	_knockback = _knockback.lerp(Vector2.ZERO, clampf(delta * 7.0, 0.0, 1.0))
	velocity = velocity.lerp(dir * SPEED + _knockback, clampf(delta * 9.0, 0.0, 1.0))
	move_and_slide()

	# bị hàng rào chặn thì đập rào thay vì đứng nhìn
	if dir != Vector2.ZERO:
		_attack_blocking_wall()

	if absf(velocity.x) > 8.0:
		_sprite.flip_h = velocity.x < 0.0

	# Hiệu ứng bồng bềnh, 4-frame khói hắc ám và nghiêng theo hướng lướt
	_walk_t += delta * (7.5 if dir != Vector2.ZERO else 3.8)
	_sprite.position.y = sin(_walk_t) * 2.5
	_sprite.rotation = lerpf(_sprite.rotation, dir.x * 0.14, clampf(delta * 10.0, 0.0, 1.0))
	if _sprite.hframes > 1:
		_sprite.frame = int(_walk_t * 0.85) % _sprite.hframes
	_tick_enemy_voice(delta, aggro_now, 0.90, 1.12)


## Đập rào theo nhịp (không phải mỗi khung hình) để hiệu ứng rung còn thấy được.
func _attack_blocking_wall() -> void:
	if _attack_timer > 0.0:
		return
	for i in get_slide_collision_count():
		var other = get_slide_collision(i).get_collider()
		if other and other.has_method("damage"):
			_attack_timer = ATTACK_COOLDOWN
			other.damage(WALL_DAMAGE)
			return


func _attack(player: Node2D) -> void:
	_attack_timer = ATTACK_COOLDOWN
	# vật nuôi cũng là mồi — nên mới cần rào chuồng
	if player is Animal:
		player.hurt(DAMAGE * 0.75, global_position)
	else:
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_method("hurt_player_node"):
			world.hurt_player_node(player, DAMAGE, "Bóng đêm cào trúng bạn!")
		else:
			GameState.hurt(DAMAGE, "Bóng đêm cào trúng bạn!")

	var tw := create_tween()
	tw.tween_property(_sprite, "position", Vector2(0, -14), 0.07)
	tw.tween_property(_sprite, "position", Vector2.ZERO, 0.14)


func _burn(amount: float) -> void:
	# thiêu không gây choáng, chỉ trừ máu
	hp -= amount
	_update_bar()
	if hp <= 0.0:
		_die()


func hurt(amount: float, from_position: Vector2) -> void:
	if _dead:
		return
	if _is_remote_client():
		_hit_flash = 0.13
		EventBus.play_sfx_2d.emit(load("res://assets/sfx_hit.wav"), global_position, 1.25, -3.0)
		var world := get_tree().get_first_node_in_group("world")
		if world and multiplayer.has_multiplayer_peer():
			world.rpc_id(1, "_rpc_damage_enemy", String(name), amount, from_position.x, from_position.y)
		return
	hp -= amount
	_hit_flash = 0.13
	_knockback = (global_position - from_position).normalized() * KNOCKBACK
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_hit.wav"), global_position, 1.25, -3.0)
	VFX.spawn_burst(get_parent(), global_position + Vector2(0, -14), Color(0.55, 0.35, 0.80, 0.9), 7, 90.0, 0.8, 120.0)
	VFX.spawn_hit_ring(get_parent(), global_position + Vector2(0, -14))
	_update_bar()
	if hp <= 0.0:
		_die()


func _update_bar() -> void:
	if not _bar_fill:
		return
	var ratio := clampf(hp / MAX_HP, 0.0, 1.0)
	_bar_fill.size.x = 32.0 * ratio
	var show := hp < MAX_HP
	_bar_bg.visible = show
	_bar_fill.visible = show


func _die() -> void:
	if _dead:
		return
	_dead = true
	GameState.enemies_slain += 1
	remove_from_group("enemy")
	collision_layer = 0
	var coin_world := get_tree().get_first_node_in_group("world")
	if coin_world and coin_world.has_method("spawn_pickup"):
		coin_world.spawn_pickup("coin", GunDB.coin_reward(_voice_species), global_position + Vector2(0, -6))
		if GameState.has_any_gun() and randf() < 0.45:
			GameState.ensure_equipped_gun()
			var eq := GameState.equipped_gun
			if GunDB.GUNS.has(eq):
				var drop_ammo := String(GunDB.GUNS[eq]["ammo"])
				var drop_qty := 6 if drop_ammo == "ammo_shell" else 16
				coin_world.spawn_pickup(drop_ammo, drop_qty, global_position + Vector2(8, -4))
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_hurt.wav"), global_position, 0.7, -6.0)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_property(_sprite, "scale", Vector2(1.4, 0.5), 0.45)
	tw.tween_property(_sprite, "position", Vector2(0, -6), 0.45)
	tw.chain().tween_callback(queue_free)


func is_dead() -> bool:
	return _dead


func despawn_at_dawn() -> void:
	if _dead:
		return
	_dead = true
	remove_from_group("enemy")
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_property(_sprite, "position", Vector2(0, 18), 0.5)
	tw.chain().tween_callback(queue_free)


func _nearest_player() -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for p in get_tree().get_nodes_in_group("player"):
		if not is_instance_valid(p):
			continue
		var d := global_position.distance_squared_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


## Mục tiêu gần nhất: người chơi hoặc vật nuôi đã thuần hoá.
func _nearest_target() -> Node2D:
	var best := _nearest_player()
	var best_d := INF if best == null else global_position.distance_squared_to(best.global_position)

	for a in get_tree().get_nodes_in_group("animal"):
		if not is_instance_valid(a) or not a.is_tamed():
			continue
		var d := global_position.distance_squared_to(a.global_position)
		if d < best_d:
			best_d = d
			best = a
	return best


func _nearest_fire() -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for f in get_tree().get_nodes_in_group("fire"):
		if not is_instance_valid(f):
			continue
		var d := global_position.distance_squared_to(f.global_position)
		if d < best_d:
			best_d = d
			best = f
	return best


# --- Giao diện tương tác chung ----------------------------------------------

func get_prompt() -> String:
	if _dead:
		return ""
	return "E — Đánh Bóng Đêm   ·   %d/%d máu" % [int(ceil(hp)), int(MAX_HP)]


func interact(player: Node2D) -> void:
	if _dead:
		return
	var dmg := 1.0
	if GameState.count("iron_sword") > 0:
		dmg = 7.0
	elif GameState.count("dino_spear") > 0:
		dmg = 6.0
	elif GameState.count("spear") > 0 or GameState.count("iron_axe") > 0:
		dmg = 4.0
	elif GameState.has_axe():
		dmg = 2.0
	hurt(dmg, player.global_position)


func set_highlight(on: bool) -> void:
	if _dead or not _sprite:
		return
	_sprite.scale = Vector2(1.14, 1.14) if on else Vector2(1.0, 1.0)
