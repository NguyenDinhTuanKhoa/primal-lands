class_name Animal
extends CharacterBody2D

## Vật nuôi: sống hoang trong ngày, cho ăn để thuần hoá, rồi định kỳ sinh sản phẩm.
## Đã thuần hoá thì quanh quẩn quanh "nhà" — nên rào lại để bóng đêm không ăn thịt.

enum State { WILD, TAMED }
const MAX_HP=10.0
const WANDER_SPEED := 26.0
const FLEE_SPEED := 70.0
const FLEE_RANGE := 78.0          # chỉ bỏ chạy khi người chơi tới khá gần -> vẫn bấm E kịp
const LEASH_RADIUS := 92.0
const HUNGER_MAX := 100.0
const HUNGER_DRAIN := 0.42        # mỗi giây
const FEED_VALUE := 46.0          # một suất ăn hồi bao nhiêu đói
const PRODUCE_HUNGER_MIN := 42.0  # phải no hơn mức này mới sinh sản phẩm
const PRODUCE_HUNGER_COST := 12.0
const PRODUCE_DECAY := 0.5        # đang đói thì tiến độ mất dần (mỗi giây)
const TROUGH_RANGE := 132.0
const TAME_COST := 2              # số suất ăn để thuần hoá
const HIT_FLASH_TIME := 0.14
const FEED_ITEMS := ["fern_shoot", "berry", "crop", "veg", "carrot", "apple", "banana"]
const LURE_RANGE := 230.0
const LURE_SPEED := 58.0
const GROW_ADULT_TIME := 90.0
const BREED_COOLDOWN_TIME := 90.0

@export var species := "fowl"
@export var display_name := "Gà rừng"
@export var product_id := "egg"
@export var produce_time := 48.0

var state: State = State.WILD
var hp := MAX_HP
var hunger := HUNGER_MAX
var produce_timer := 0.0
var home := Vector2.ZERO
var is_baby := false
var is_mounted := false
var _net_puppet := false
var _net_target_pos := Vector2.ZERO
var grow_timer := 0.0
var _love_timer := 0.0
var _breed_cooldown := 0.0
var _guard_timer := 0.0

var _dead := false
var _wander_point := Vector2.ZERO
var _wander_timer := 0.0
var _trough_timer := 0.0
var _speed := WANDER_SPEED
var _hit_flash := 0.0
var _walk_t := 0.0
var _idle_t := 0.0
var _peck_timer := 0.0
var _peck_phase := 0.0
var _steer_dir := Vector2.ZERO
var _wander_angle := 0.0
var _call_timer := 0.0
var _was_fleeing := false
var _has_sheet := false

var _sprite: Sprite2D
var _sun_shadow: Sprite2D
var _tex_normal: Texture2D
var _limbs_back: CreatureLimbs
var _limbs_front: CreatureLimbs
var _call_pulse := 0.0
var _mount_prev_pos := Vector2.ZERO
var _shadow_walk_frame := 0


func _ready() -> void:
	add_to_group("animal")
	collision_layer = 16     # tầng riêng cho vật nuôi
	collision_mask = 9       # va vào cây/đá (1) và hàng rào (8) -> không xuyên gốc cây, vẫn nhốt được trong chuồng
	z_index = 0              # dùng Y-sort của EntityContainer để đứng trước/sau cây tự nhiên
	home = global_position
	match species:
		"brachiosaurus": hp = 105.0
		"mammoth": hp = 95.0
		"elephant": hp = 92.0
		"ankylosaurus": hp = 85.0
		"rhino": hp = 82.0
		"hippo": hp = 78.0
		"triceratops": hp = 75.0
		"stegosaurus": hp = 70.0
		"bear": hp = 66.0
		"lion": hp = 62.0
		"tiger": hp = 58.0
		"giraffe": hp = 56.0
		"tortoise": hp = 55.0
		"buffalo": hp = 54.0
		"parasaur": hp = 52.0
		"camel": hp = 52.0
		"snow_leopard": hp = 48.0
		"panda": hp = 45.0
		"cow": hp = 44.0
		"zebra": hp = 44.0
		"horse": hp = 42.0
		"wolf": hp = 42.0
		"kangaroo": hp = 40.0
		"pterosaur": hp = 38.0
		"ostrich": hp = 38.0
		"reindeer": hp = 36.0
		"eagle": hp = 30.0
		"deer": hp = 28.0
		"dog": hp = 26.0
		"owl": hp = 24.0
		"monkey": hp = 22.0
		"peacock": hp = 20.0
		"arctic_fox": hp = 20.0
		"flamingo": hp = 19.0
		"heron": hp = 18.0
		"penguin": hp = 18.0
		"cat": hp = 16.0
	_build_visual()
	_build_collision()
	GameState.low_spec_changed.connect(_on_low_spec_changed)
	_wander_point = home
	_wander_timer = randf_range(0.5, 2.5)
	_wander_angle = randf() * TAU
	_idle_t = randf() * TAU
	_peck_timer = randf_range(1.8, 5.2)
	_call_timer = randf_range(2.5, 10.5)


func _build_visual() -> void:
	var sheet_path := "res://assets/%s_sheet.png" % species
	if ResourceLoader.exists(sheet_path):
		_tex_normal = load(sheet_path)
		_has_sheet = true
	else:
		_tex_normal = load("res://assets/%s.png" % species)
		_has_sheet = false
	var frame_w := float(_tex_normal.get_width()) / (4.0 if _has_sheet else 1.0) if _tex_normal else 32.0
	var sh_w := clampf(frame_w * 0.72, 18.0, 58.0)
	var sh_h := clampf(sh_w * 0.36, 8.0, 20.0)
	VFX.add_drop_shadow(self, Vector2(sh_w, sh_h), Vector2(0, 2))

	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	_sprite.texture = _tex_normal
	if _has_sheet:
		_sprite.hframes = 4
		_sprite.frame = 0
	if _tex_normal:
		_sprite.offset = Vector2(0, -_tex_normal.get_height() * 0.5 + 2.0)
	if not GameState.low_spec:
		_sprite.material = VFX.get_entity_lit_material()

	if CreatureLimbs.has_rig(species):
		_limbs_back = CreatureLimbs.new()
		_limbs_back.name = "LimbsBack"
		_limbs_back.setup(species, true)
		add_child(_limbs_back)

	add_child(_sprite)
	_sun_shadow = VFX.attach_sun_shadow(self, _sprite, 2.0)

	if CreatureLimbs.has_rig(species):
		_limbs_front = CreatureLimbs.new()
		_limbs_front.name = "LimbsFront"
		_limbs_front.setup(species, false)
		add_child(_limbs_front)
		_limbs_back.visible = not GameState.low_spec
		_limbs_front.visible = not GameState.low_spec
		_limbs_front.update_kinematics(0.016, Vector2.ZERO, false)
		_limbs_back.copy_pose_from(_limbs_front)
		if not GameState.low_spec and _has_sheet:
			_sprite.frame = 1


func _on_low_spec_changed(enabled: bool) -> void:
	if _sprite:
		_sprite.material = null if enabled else VFX.get_entity_lit_material()
		if enabled and _has_sheet:
			_sprite.frame = 0
	if _limbs_back:
		_limbs_back.visible = not enabled
	if _limbs_front:
		_limbs_front.visible = not enabled


func _update_articulated_limbs(delta: float, move_vel: Vector2, is_fast: bool = false) -> void:
	if _sprite == null:
		return
	_call_pulse = maxf(0.0, _call_pulse - delta * 2.8)
	var use_limbs := (_limbs_front != null and _limbs_back != null and _has_sheet and not GameState.low_spec)
	var spd := move_vel.length()
	var is_flyer := species in ["pterosaur", "eagle", "owl"]
	# Đồng bộ bóng đổ SunShadow theo khung full-body (0/2/3) TRƯỚC khi đổi sprite sang Frame 1 thân sạch!
	if _has_sheet:
		if spd > 6.0 or is_flyer:
			var wf := int(_walk_t * 0.95) % 3
			_shadow_walk_frame = 0 if wf == 0 else (2 if wf == 1 else 3)
		else:
			_shadow_walk_frame = 0
		_sprite.frame = _shadow_walk_frame
	if _sun_shadow:
		VFX.sync_sun_shadow(_sun_shadow, _sprite)
		_sun_shadow.scale = _sprite.scale

	if not use_limbs:
		if _limbs_front:
			_limbs_front.visible = false
		if _limbs_back:
			_limbs_back.visible = false
		return

	_limbs_front.visible = true
	_limbs_back.visible = true
	_sprite.frame = 1
	var dip := sin(_peck_phase * PI) if _peck_phase > 0.0 else 0.0
	_limbs_front.update_kinematics(delta, move_vel, _sprite.flip_h, is_fast, dip, _call_pulse)
	_limbs_back.copy_pose_from(_limbs_front)

	_sprite.position.y = _limbs_front.torso_bob
	_sprite.rotation = _limbs_front.torso_pitch
	_limbs_front.scale = _sprite.scale
	_limbs_back.scale = _sprite.scale
	_limbs_front.modulate = _sprite.modulate
	_limbs_back.modulate = _sprite.modulate

	# Tiếng bước chân / vỗ cánh tinh tế khi người chơi đứng gần (< 210px)
	if _limbs_front.step_triggered and GameState.active:
		var np := _nearest_player()
		if np != null and global_position.distance_squared_to(np.global_position) < 44100.0:
			var sk := _limbs_front.step_sound_kind
			if sk in ["hoof", "heavy", "wing", "hop"]:
				EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_creature_step(sk), global_position, randf_range(0.90, 1.12), -14.5)


func _build_collision() -> void:
	# bắt buộc: không có shape thì Area2D của người chơi không phát hiện được
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	shape.position = Vector2(0, -8)
	var circle := CircleShape2D.new()
	circle.radius = 10.0
	shape.shape = circle
	add_child(shape)


func _is_remote_client() -> bool:
	if _net_puppet:
		return true
	if not multiplayer.has_multiplayer_peer():
		return false
	var mp := multiplayer.multiplayer_peer
	if mp is OfflineMultiplayerPeer or mp.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	return not multiplayer.is_server()


func apply_net_state(pos: Vector2, st: int, baby: bool, flip: bool, net_mounted: bool = false, net_hp: float = -1.0) -> void:
	_net_puppet = true
	_net_target_pos = pos
	state = st as State
	is_baby = baby
	if not is_mounted:
		is_mounted = net_mounted
	if net_hp >= 0.0:
		hp = net_hp
	if _sprite:
		_sprite.flip_h = flip


func _physics_process(delta: float) -> void:
	if _dead:
		return

	if _is_remote_client() and not is_mounted:
		_hit_flash = maxf(0.0, _hit_flash - delta)
		if _sprite:
			_sprite.modulate = Color(2.0, 1.4, 1.4) if _hit_flash > 0.0 else Color.WHITE
		var prev_pos := global_position
		if _net_target_pos != Vector2.ZERO:
			global_position = global_position.lerp(_net_target_pos, clampf(delta * 14.0, 0.0, 1.0))
		var net_vel := (global_position - prev_pos) / maxf(0.001, delta)
		if _sprite:
			var target_sc_net := 0.62 if is_baby else 1.0
			_sprite.scale = Vector2(target_sc_net, target_sc_net)
			if net_vel.length() > 8.0 or species in ["pterosaur", "eagle", "owl"]:
				_walk_t += delta * 9.5
		_update_articulated_limbs(delta, net_vel, net_vel.length() > 55.0)
		return

	_hit_flash = maxf(0.0, _hit_flash - delta)
	if _sprite:
		_sprite.modulate = Color(2.0, 1.4, 1.4) if _hit_flash > 0.0 else Color.WHITE
		var target_sc := 0.62 if is_baby else 1.0
		if absf(_sprite.scale.x - target_sc) > 0.02 and _hit_flash <= 0.0:
			_sprite.scale = _sprite.scale.lerp(Vector2(target_sc, target_sc), clampf(delta * 6.0, 0.0, 1.0))

	if GameState.active:
		hunger = maxf(0.0, hunger - HUNGER_DRAIN * delta)
		_breed_cooldown = maxf(0.0, _breed_cooldown - delta)
		_guard_timer = maxf(0.0, _guard_timer - delta)
		if state == State.TAMED and not is_baby and species in ["triceratops", "stegosaurus", "ankylosaurus", "mammoth", "brachiosaurus", "elephant", "buffalo", "tiger", "lion", "wolf", "rhino", "hippo", "bear", "snow_leopard", "dog"] and _guard_timer <= 0.0:
			_try_triceratops_guard()
		if _love_timer > 0.0:
			_love_timer = maxf(0.0, _love_timer - delta)
			_update_breeding()
		if is_baby:
			grow_timer += delta
			if grow_timer >= GROW_ADULT_TIME:
				is_baby = false
				grow_timer = 0.0
				EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal(species), global_position, 1.15, -6.0)
				GameState.message_requested.emit("%s non đã trưởng thành!" % display_name, Color("8ee88e"))

	_update_production(delta)
	_update_trough(delta)
	if is_mounted:
		home = global_position
		velocity = Vector2.ZERO
		var m_vel := (global_position - _mount_prev_pos) / maxf(0.001, delta) if _mount_prev_pos != Vector2.ZERO else Vector2.ZERO
		_mount_prev_pos = global_position
		if m_vel.length() > 6.0:
			_walk_t += delta * 10.0
		_update_articulated_limbs(delta, m_vel, m_vel.length() > 90.0)
		return
	_mount_prev_pos = Vector2.ZERO
	# Tối ưu CPU máy yếu: thú hoang ở quá xa ngoài màn hình (>850px) tạm nghỉ vật lý
	var near_p := _nearest_player()
	if state == State.WILD and near_p != null and global_position.distance_squared_to(near_p.global_position) > 722500.0:
		velocity = Vector2.ZERO
		return
	_update_movement(delta)
	_update_vocalizations(delta)
	_update_articulated_limbs(delta, velocity, _was_fleeing or _speed > WANDER_SPEED * 1.3)


func _player_holding_feed(p: Node = null) -> bool:
	if p != null and is_instance_valid(p) and not p.is_multiplayer_authority():
		var w := get_tree().get_first_node_in_group("world")
		if w:
			var held: Dictionary = w.get("_peer_held")
			var key := String(held.get(p.name.to_int(), ""))
			for f in FEED_ITEMS:
				if key.contains(String(f)):
					return true
			return false
	var sel := GameState.selected_item()
	return sel in FEED_ITEMS and GameState.count(sel) > 0


func _find_love_mate() -> Animal:
	if _love_timer <= 0.0 or is_baby or state != State.TAMED:
		return null
	for a in get_tree().get_nodes_in_group("animal"):
		if a == self or not is_instance_valid(a) or not (a is Animal):
			continue
		var other := a as Animal
		if other.is_dead() or other.is_baby or other.species != species or other._love_timer <= 0.0:
			continue
		if global_position.distance_to(other.global_position) < 130.0:
			return other
	return null


func _update_breeding() -> void:
	var mate := _find_love_mate()
	if mate == null:
		return
	if global_position.distance_to(mate.global_position) <= 46.0:
		_love_timer = 0.0
		mate._love_timer = 0.0
		_breed_cooldown = BREED_COOLDOWN_TIME
		mate._breed_cooldown = BREED_COOLDOWN_TIME
		if get_tree().get_nodes_in_group("animal").size() >= 14:
			return
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_method("_spawn_animal"):
			var mid := (global_position + mate.global_position) * 0.5
			var baby: Animal = world._spawn_animal(mid, species)
			baby.state = State.TAMED
			baby.is_baby = true
			baby.home = home
			if baby._sprite:
				baby._sprite.scale = Vector2(0.62, 0.62)
			GameState.tamed_animal.emit(species)
			VFX.spawn_floating_text(get_parent(), mid, "♥ %s non!" % display_name, Color("ff85a2"))
			EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal(species), mid, 1.35, -4.0)


func _try_triceratops_guard() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Enemy):
			continue
		var foe := e as Enemy
		if foe.is_dead():
			continue
		if global_position.distance_to(foe.global_position) < 145.0:
			_guard_timer = 1.6
			var gdmg := 16.0 if species == "mammoth" else (14.0 if species == "stegosaurus" else (12.0 if species == "ankylosaurus" else 10.0))
			foe.hurt(gdmg, global_position)
			EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal(species), global_position, 1.0, -4.0)
			if _sprite:
				var tw := create_tween()
				tw.tween_property(_sprite, "scale", Vector2(1.18, 0.88), 0.08)
				tw.tween_property(_sprite, "scale", Vector2.ONE, 0.14)
			return


func _update_movement(delta: float) -> void:
	var dir := Vector2.ZERO
	var player := _nearest_player()
	var mate := _find_love_mate()

	var fleeing_now := false
	if state == State.WILD and species not in ["triceratops", "ankylosaurus", "stegosaurus", "tortoise", "mammoth", "brachiosaurus", "panda", "cow", "elephant", "buffalo", "tiger", "lion", "wolf", "rhino", "hippo", "giraffe", "camel", "bear", "snow_leopard"] and player != null \
			and global_position.distance_to(player.global_position) < FLEE_RANGE:
		dir = (global_position - player.global_position).normalized()
		_speed = FLEE_SPEED
		fleeing_now = true
	elif mate != null:
		dir = (mate.global_position - global_position).normalized()
		_speed = WANDER_SPEED * 1.6
	elif state == State.TAMED and player != null and _player_holding_feed(player) \
			and global_position.distance_to(player.global_position) < LURE_RANGE:
		var dp := global_position.distance_to(player.global_position)
		if dp > 28.0:
			dir = (player.global_position - global_position).normalized()
			_speed = LURE_SPEED
		# Dẫn vào chuồng thì tự cập nhật nhà mới theo vị trí đứng
		home = global_position
	else:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_pick_wander_point()
			_wander_timer = randf_range(2.6, 5.4)
		if _wander_point.distance_to(global_position) > 10.0:
			dir = (_wander_point - global_position).normalized()
			_speed = WANDER_SPEED

	if fleeing_now and not _was_fleeing and GameState.active:
		AudioManager.play_creature_call(species, global_position, randf_range(1.06, 1.18), -3.5)
		_call_timer = randf_range(5.0, 9.0)
	_was_fleeing = fleeing_now

	# Rẽ hướng mượt mà thay vì quay ngoắt đột ngột
	_steer_dir = _steer_dir.lerp(dir, clampf(delta * (9.0 if fleeing_now else 6.5), 0.0, 1.0))
	var target_vel := _steer_dir * _speed if dir != Vector2.ZERO else Vector2.ZERO
	velocity = velocity.lerp(target_vel, clampf(delta * (8.5 if dir != Vector2.ZERO else 6.5), 0.0, 1.0))
	move_and_slide()

	if absf(velocity.x) > 8.5 and _sprite:
		# Tất cả sprite thú quay đầu sang trái -> đi sang phải thì lật ngang (có hysteresis chống nháy)
		_sprite.flip_h = velocity.x > 0.0

	if _sprite:
		var base_s := 0.62 if is_baby else 1.0
		var is_heavy := species in ["mammoth", "triceratops", "ankylosaurus", "stegosaurus", "tortoise", "brachiosaurus", "cow", "panda", "elephant", "buffalo", "bear", "rhino", "hippo"]
		var is_bird := species in ["fowl", "pigeon", "duck", "heron", "penguin", "peacock", "flamingo", "ostrich"]
		var is_hopper := species in ["rabbit", "kangaroo", "monkey", "fox", "arctic_fox", "cat", "dog", "tiger", "lion", "wolf", "snow_leopard"]
		var is_flyer := species in ["pterosaur", "eagle", "owl"]
		if velocity.length() > 5.5:
			var cad := 5.8 if is_heavy else (11.5 if is_hopper else (10.5 if is_bird else 8.4))
			if _speed > WANDER_SPEED:
				cad *= 1.32
			_walk_t += delta * cad
			var amp := 1.4 if is_heavy else (3.4 if is_hopper else 2.2)
			var hop := absf(sin(_walk_t))
			_sprite.position.y = (-4.5 - sin(_walk_t * 0.7) * 2.4) if is_flyer else (-hop * amp)
			_sprite.rotation = sin(_walk_t) * (0.032 if is_heavy else 0.06)
			if _sprite.hframes > 1:
				_sprite.frame = int(_walk_t * 0.95) % _sprite.hframes
			if not GameState.low_spec:
				var sq := (0.5 - hop) * (0.024 if is_heavy else 0.032)
				_sprite.scale = Vector2(base_s * (1.0 + sq), base_s * (1.0 - sq))
		else:
			_idle_t += delta
			if is_flyer:
				_sprite.position.y = -5.0 + sin(_idle_t * 3.0) * 2.5
				_sprite.rotation = sin(_idle_t * 2.2) * 0.06
				_sprite.scale = Vector2(base_s, base_s)
				if _sprite.hframes > 1:
					_sprite.frame = int(_idle_t * 5.5) % _sprite.hframes
			else:
				_sprite.position.y = lerpf(_sprite.position.y, 0.0, clampf(delta * 12.0, 0.0, 1.0))
				var b := sin(_idle_t * (1.8 if is_heavy else 2.6))
				if not GameState.low_spec:
					_sprite.scale = Vector2(base_s * (1.0 - b * 0.014), base_s * (1.0 + b * 0.022))
				# Cử động mổ thóc (gia cầm) / cúi gặm cỏ (thú ăn cỏ) tự nhiên khi đứng yên
				if _peck_phase > 0.0:
					_peck_phase = maxf(0.0, _peck_phase - delta * 4.2)
					var dip := sin(_peck_phase * PI)
					var face := 1.0 if _sprite.flip_h else -1.0
					_sprite.rotation = face * dip * (0.22 if is_bird else 0.13)
					if _sprite.hframes > 1:
						_sprite.frame = 1 if dip > 0.55 else 0
				else:
					if _sprite.hframes > 1:
						_sprite.frame = 0
					_sprite.rotation = lerpf(_sprite.rotation, 0.0, clampf(delta * 10.0, 0.0, 1.0))
					if is_bird or species in ["goat", "sheep", "deer", "parasaur", "triceratops", "mammoth", "elephant", "cow", "horse", "zebra", "giraffe", "camel", "rhino", "hippo", "panda", "reindeer", "brachiosaurus"]:
						_peck_timer -= delta
						if _peck_timer <= 0.0:
							_peck_phase = 1.0
							_peck_timer = randf_range(3.2, 7.5)


func _update_vocalizations(delta: float) -> void:
	if not GameState.active or is_mounted:
		return
	_call_timer -= delta
	if _call_timer > 0.0:
		return
	var is_diurnal := species in ["fowl", "pigeon", "duck", "heron", "goat", "sheep", "penguin", "cow", "horse", "zebra", "giraffe", "camel", "peacock", "flamingo", "panda"]
	var is_nocturnal := species in ["owl", "wolf"]
	var excited := _love_timer > 0.0 or (state == State.TAMED and _player_holding_feed())
	if excited:
		_call_timer = randf_range(3.8, 7.5)
	elif TimeManager.is_night and is_nocturnal:
		_call_timer = randf_range(4.2, 8.5)
	elif TimeManager.is_night and is_diurnal:
		_call_timer = randf_range(12.0, 19.0)
	else:
		_call_timer = randf_range(5.5, 13.5)
	var pitch := randf_range(1.22, 1.34) if is_baby else randf_range(0.91, 1.09)
	var vol_db := -7.5 if (TimeManager.is_night and is_diurnal) else (-3.5 if (TimeManager.is_night and is_nocturnal) else -4.5)
	if AudioManager.play_creature_call(species, global_position, pitch, vol_db):
		_call_pulse = 1.0
		if _sprite and _peck_phase <= 0.0 and velocity.length() < 6.0 and not GameState.low_spec:
			var bs := 0.62 if is_baby else 1.0
			var tw := create_tween()
			tw.tween_property(_sprite, "scale", Vector2(bs * 1.05, bs * 1.06), 0.08)
			tw.tween_property(_sprite, "scale", Vector2(bs, bs), 0.14)


func _pick_wander_point() -> void:
	var to_home := home - global_position
	if to_home.length() > LEASH_RADIUS * 0.72:
		_wander_angle = to_home.angle() + randf_range(-0.7, 0.7)
	else:
		_wander_angle += randf_range(-1.6, 1.6)
	_wander_point = home + Vector2(cos(_wander_angle), sin(_wander_angle)) * randf_range(18.0, LEASH_RADIUS)


func _update_production(delta: float) -> void:
	if is_baby or state != State.TAMED:
		return
	if hunger < PRODUCE_HUNGER_MIN:
		# Đói thì tiến độ mất dần. Trước đây timer đứng yên vĩnh viễn nên có
		# thể "tích" gần xong rồi cho ăn một quả là có sản phẩm ngay, còn
		# thanh tiến độ vẫn hiển thị phần đã tích trong lúc thú đang đói.
		produce_timer = maxf(0.0, produce_timer - delta * PRODUCE_DECAY)
		return
	produce_timer += delta
	if produce_timer < produce_time:
		return

	produce_timer = 0.0
	hunger = maxf(0.0, hunger - PRODUCE_HUNGER_COST)
	_drop_product()


func _drop_product() -> void:
	var world := get_tree().get_first_node_in_group("world")
	var pos := global_position + Vector2(0, -8)
	if world and world.has_method("spawn_pickup"):
		world.spawn_pickup(product_id, 1, pos)
	else:
		GameState.add_item(product_id, 1)
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_pickup.wav"), pos, 1.2, -8.0)
	if _sprite:
		var tw := create_tween()
		tw.tween_property(_sprite, "scale", Vector2(1.12, 0.9), 0.1)
		tw.tween_property(_sprite, "scale", Vector2.ONE, 0.16)


func _update_trough(delta: float) -> void:
	if state != State.TAMED or hunger > 72.0:
		return
	_trough_timer -= delta
	if _trough_timer > 0.0:
		return
	_trough_timer = 0.6

	for t in get_tree().get_nodes_in_group("trough"):
		if not is_instance_valid(t):
			continue
		if global_position.distance_to(t.global_position) > TROUGH_RANGE:
			continue
		if t.take_feed(1):
			hunger = minf(HUNGER_MAX, hunger + FEED_VALUE)
			EventBus.play_sfx_2d.emit(load("res://assets/sfx_eat.wav"), global_position, 1.25, -10.0)
			return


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


# --- Ăn / thuần hoá ----------------------------------------------------------

func _feed_count() -> int:
	var n := 0
	for id in FEED_ITEMS:
		n += GameState.count(id)
	return n


func _take_feed(amount: int) -> bool:
	if _feed_count() < amount:
		return false
	var left := amount
	for id in FEED_ITEMS:
		while left > 0 and GameState.count(id) > 0:
			GameState.remove_item(id, 1)
			left -= 1
	return true


func is_tamed() -> bool:
	return state == State.TAMED and not _dead


func is_mountable() -> bool:
	return is_tamed() and not is_baby and species in ["triceratops", "parasaur", "stegosaurus", "ankylosaurus", "deer", "mammoth", "horse", "zebra", "giraffe", "camel", "kangaroo", "lion", "wolf", "rhino", "hippo", "reindeer", "brachiosaurus", "buffalo", "elephant", "tiger", "bear", "ostrich", "snow_leopard"]


func is_dead() -> bool:
	return _dead


func progress_ratio() -> float:
	return clampf(produce_timer / produce_time, 0.0, 1.0)


# --- Giao diện tương tác chung ----------------------------------------------

func get_prompt() -> String:
	if _dead:
		return ""
	if state == State.WILD:
		return "E — Thuần hoá %s (%d thức ăn)" % [display_name, TAME_COST]
	if is_baby:
		return "%s non (đang lớn %d%%)" % [display_name, int(clampf(grow_timer / GROW_ADULT_TIME, 0.0, 1.0) * 100.0)]
	if hunger < PRODUCE_HUNGER_MIN:
		var base_hungry := "%s đang đói   ·   E cho ăn để có %s" % [display_name, ItemDB.item_name(product_id)]
		if is_mountable() and GameState.count("saddle") > 0:
			return base_hungry + "   ·   R cưỡi"
		return base_hungry
	var prompt := "E — Cho ăn   ·   %s %d%%" % [ItemDB.item_name(product_id), int(progress_ratio() * 100.0)]
	if is_mountable() and GameState.count("saddle") > 0:
		prompt += "   ·   R cưỡi"
	return prompt


func interact(_player: Node2D) -> void:
	if _dead:
		return

	if state == State.WILD:
		if not _take_feed(TAME_COST):
			GameState.message_requested.emit(
				"Cần %d thức ăn (quả mọng hoặc củ mì) để thuần hoá." % TAME_COST, Color("ffb84d"))
			return
		state = State.TAMED
		home = global_position
		hunger = HUNGER_MAX
		produce_timer = 0.0
		_tame_pop()
		var world_t := get_tree().get_first_node_in_group("world")
		if _is_remote_client() and world_t and world_t.has_method("request_animal_action"):
			world_t.request_animal_action(String(name), "tame")
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal(species), global_position, 1.05, -4.0)
		GameState.message_requested.emit("Đã thuần hoá %s (cầm quả/củ trên tay để dẫn vào chuồng)." % display_name, Color("8ee88e"))
		GameState.tamed_animal.emit(species)
		return

	var was_well_fed := hunger >= 75.0
	if not _take_feed(1):
		GameState.message_requested.emit("Không có thức ăn cho %s." % display_name, Color("ffb84d"))
		return
	hunger = minf(HUNGER_MAX, hunger + FEED_VALUE)
	var world_f := get_tree().get_first_node_in_group("world")
	if _is_remote_client() and world_f and world_f.has_method("request_animal_action"):
		world_f.request_animal_action(String(name), "feed")
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal(species), global_position, 1.15, -5.0)
	if not is_baby and was_well_fed and _breed_cooldown <= 0.0 and _love_timer <= 0.0:
		_love_timer = 24.0
		VFX.spawn_floating_text(get_parent(), global_position, "♥", Color("ff6b9d"))
		GameState.message_requested.emit("%s sẵn sàng ghép đôi! Cho thêm 1 con cùng loài ăn nhé." % display_name, Color("ff9ebb"))
	else:
		GameState.message_requested.emit("%s đã ăn." % display_name, Color("8ee88e"))


func _tame_pop() -> void:
	if not _sprite:
		return
	var tw := create_tween()
	tw.tween_property(_sprite, "scale", Vector2(1.3, 1.3), 0.12)
	tw.tween_property(_sprite, "scale", Vector2.ONE, 0.22) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func set_highlight(on: bool) -> void:
	if _dead or not _sprite:
		return
	_sprite.modulate = Color(1.25, 1.2, 1.05) if on else Color.WHITE


# --- Bị bóng đêm cắn ---------------------------------------------------------

func hurt(amount: float, from_position: Vector2) -> void:
	if _dead:
		return
	# Máy khách KHÔNG tự trừ máu: Host là bên quyết định sống/chết. Trước đây
	# Client tự giết cục bộ còn Host vẫn thấy sống -> snapshot sau gửi lại con vật
	# còn nguyên máu nên nó "hồi sinh". Giờ Client chỉ báo sát thương lên Host.
	if _is_remote_client():
		_hit_flash = HIT_FLASH_TIME
		EventBus.play_sfx_2d.emit(load("res://assets/sfx_hit.wav"), global_position, 1.1, -5.0)
		var world_n := get_tree().get_first_node_in_group("world")
		if world_n and multiplayer.has_multiplayer_peer():
			world_n.rpc_id(1, "_rpc_damage_animal", String(name), amount, from_position.x, from_position.y)
		return
	hp -= amount
	_hit_flash = HIT_FLASH_TIME
	var away := (global_position - from_position).normalized()
	velocity = away * 120.0
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_hit.wav"), global_position, 1.1, -5.0)
	if hp <= 0.0:
		_die()


## Client: Host báo con vật không còn trong snapshot (đã chết / bị dời đi) ->
## mờ dần rồi xoá. Không tự thả thịt ở đây vì Host đã thả vật phẩm rơi và đồng bộ sang.
func despawn_net() -> void:
	if _dead:
		return
	_dead = true
	is_mounted = false
	remove_from_group("animal")
	collision_layer = 0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	if _sprite:
		tw.tween_property(_sprite, "rotation_degrees", 70.0, 0.35)
	tw.chain().tween_callback(queue_free)


func _die() -> void:
	if _dead:
		return
	_dead = true
	is_mounted = false
	remove_from_group("animal")
	collision_layer = 0
	if state == State.TAMED:
		GameState.message_requested.emit("%s đã bị bóng đêm giết." % display_name, Color("ff6b6b"))
	else:
		var meat_qty := 3 if species in ["triceratops", "parasaur", "stegosaurus", "ankylosaurus", "pterosaur", "mammoth", "elephant", "rhino", "hippo", "giraffe", "brachiosaurus"] else (2 if species in ["boar", "goat", "sheep", "deer", "monkey", "lion", "wolf", "zebra", "camel", "kangaroo", "tiger", "bear"] else 1)
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_method("spawn_pickup"):
			world.spawn_pickup("raw_meat", meat_qty, global_position + Vector2(0, -6))

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_property(_sprite, "rotation_degrees", 70.0, 0.5)
	tw.chain().tween_callback(queue_free)


# --- Lưu / nạp ---------------------------------------------------------------

func get_save_data() -> Dictionary:
	return {
		"species": species,
		"x": global_position.x,
		"y": global_position.y,
		"state": int(state),
		"hp": hp,
		"hunger": hunger,
		"produce": produce_timer,
		"is_baby": is_baby,
		"grow": grow_timer,
		"home": [home.x, home.y],
	}


func restore(data: Dictionary) -> void:
	state = int(data.get("state", State.WILD)) as State
	hp = float(data.get("hp", MAX_HP))
	hunger = float(data.get("hunger", HUNGER_MAX))
	produce_timer = float(data.get("produce", 0.0))
	is_baby = bool(data.get("is_baby", false))
	grow_timer = float(data.get("grow", 0.0))
	if is_baby and _sprite:
		_sprite.scale = Vector2(0.62, 0.62)
	var h: Array = data.get("home", [global_position.x, global_position.y])
	if h.size() >= 2:
		home = Vector2(float(h[0]), float(h[1]))
