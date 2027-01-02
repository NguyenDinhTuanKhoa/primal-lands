extends CharacterBody2D

## Nhân vật người chơi: di chuyển, tương tác khai thác, ăn uống, sưởi ấm.

@export var speed: float = 118.0
@export var sprint_multiplier: float = 1.45
@export var sfx_footstep: AudioStream

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var camera: Camera2D = $Camera2D

const INTERACT_RADIUS := 56.0
const REVIVE_RADIUS := 78.0
const RECOLOR_SHADER := preload("res://shaders/player_recolor.gdshader")
const LIMBS_SCRIPT := preload("res://scripts/player_limbs.gd")
const HIT_COOLDOWN := 0.42
const FIRE_WARM_RADIUS := 165.0
const MOVE_ACCEL := 980.0
const MOVE_FRICTION := 1200.0

var last_direction: Vector2 = Vector2.DOWN
var current_target: Node2D = null
var mounted_dino: Animal = null
var display_name := "Người chơi"
var is_downed := false
var _bleedout_timer := 0.0
var _downed_beacon: Node2D
var _beacon_t := 0.0
var _death_tween: Tween
var _name_label: Label
var _ram_timer := 0.0
var _mount_walk_t := 0.0
var _mount_net_t := 0.0

var _interact_area: Area2D
var _hit_timer := 0.0
var _lunge_tween: Tween
var _torch_light: PointLight2D
var _dust: CPUParticles2D
var _drop_shadow: Sprite2D
var _sun_shadow: Sprite2D
var _breath_t := 0.8
var _idle_breath_t := 0.0
var _step_side := 1.0
var _fire_shadow_t := 0.0
var _shake_strength := 0.0
var _shake_timer := 0.0
var _cam_look_ahead := Vector2.ZERO
var _last_health := 100.0
var _mouse_attack_held := false
var _mouse_place_held := false
var _mouse_break_held := false
var _build_timer := 0.0
var _break_timer := 0.0
var _warmth_scan_t := 0.0
var _phys_step := 0
var _last_build_tile := Vector2i(2147483647, 2147483647)

var _tool_pivot: Node2D
var _tool: Sprite2D
var _limbs_back: PlayerLimbs
var _limbs_front: PlayerLimbs
var _cur_shirt_col := Color("1c75fd")
var _cur_pants_col := Color("4d2689")
var _cur_char_id := "explorer"
var _attack_t := 0.0
var _attack_dur := 0.28
var _attack_aim := Vector2.DOWN
var _combo_side := 1.0
var _bow_draw_t := 0.0
var _remote_last_pos := Vector2.ZERO
var _remote_vel := Vector2.ZERO
var _recolor_mat: ShaderMaterial
var _char_tex: Texture2D
var _audio_listener: AudioListener2D
var _gun_pivot: Node2D
var _gun_sprite: Sprite2D
var _gun_id := ""
var _gun_kick := 0.0
var _reload_t := 0.0
var _reload_total := 1.0
var _reload_gun := ""
var _semi_ready := true
var _cursor_aim_on := false
var _muzzle_light: PointLight2D
var _swinging := false
var _swing_tween: Tween
var _last_hint := ""
var _remote_held := ""
var _remote_aim := 0.0
var _has_remote_aim := false
var _last_held_sent := ""
var _pvp_knockback := Vector2.ZERO
var _aim_net_t := 0.0
var _last_aim_sent := 999.0


func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2   # tầng tương tác không cản đường (vẫn bấm E cứu đồng đội qua _interact_area mask 31)
	_build_name_label()
	_build_shadows()
	_build_downed_beacon()
	_build_limbs()
	_remote_last_pos = global_position

	if not is_multiplayer_authority():
		collision_mask = 0
		if camera:
			camera.enabled = false
		# Dựng sẵn tay cầm để vẽ vũ khí/dụng cụ mà người chơi kia đang cầm
		_build_tool()
		_tool_pivot.visible = false
		_order_limb_layers()
		set_physics_process(false)
		set_process(true)
		return

	if camera:
		camera.enabled = true

	_audio_listener = AudioListener2D.new()
	_audio_listener.name = "AudioListener2D"
	add_child(_audio_listener)
	_audio_listener.make_current()

	var sync := get_node_or_null("MultiplayerSynchronizer") as MultiplayerSynchronizer
	if sync and multiplayer.has_multiplayer_peer() and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) and multiplayer.is_server():
		# Chỉ bật đồng bộ vị trí tới từng Client sau khi Client đã load xong World.tscn
		sync.public_visibility = false

	apply_appearance(GameState.hair_color, GameState.shirt_color, GameState.pants_color, GameState.player_name)
	GameState.appearance_changed.connect(_on_appearance_changed)
	GameState.player_downed_changed.connect(_on_local_downed_changed)
	GameState.player_respawned.connect(on_respawned)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("broadcast_my_appearance"):
		world.broadcast_my_appearance()

	_build_interact_area()
	_build_torch_light()
	_build_tool()
	_order_limb_layers()
	_build_vfx()

	_last_health = GameState.health
	GameState.player_died.connect(_on_died)
	GameState.stats_changed.connect(_on_stats_changed)
	GameState.inventory_changed.connect(_refresh_tool_visibility)
	GameState.hotbar_changed.connect(_on_hotbar_changed)
	_refresh_tool_visibility()


func _build_name_label() -> void:
	_name_label = Label.new()
	_name_label.name = "NameTag"
	_name_label.text = display_name
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-70, -44)
	_name_label.custom_minimum_size = Vector2(140, 0)
	_name_label.add_theme_font_size_override("font_size", 11)
	_name_label.add_theme_color_override("font_color", Color("f7f3e8"))
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_name_label.add_theme_constant_override("outline_size", 4)
	_name_label.z_index = 12
	add_child(_name_label)


func set_display_name(p_name: String) -> void:
	if p_name.strip_edges() != "":
		display_name = p_name.strip_edges().left(16)
	_refresh_name_label()


func _refresh_name_label() -> void:
	if not _name_label:
		return
	if is_downed:
		_name_label.text = "✚ CẦN CỨU! (%s)" % display_name
		_name_label.add_theme_color_override("font_color", Color("ff6b6b"))
	else:
		_name_label.text = display_name
		_name_label.add_theme_color_override("font_color", Color("8ee88e") if not is_multiplayer_authority() else Color("f7f3e8"))


func _on_local_downed_changed(down: bool) -> void:
	set_downed(down)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("broadcast_downed_state"):
		world.broadcast_downed_state(down)


func _build_downed_beacon() -> void:
	_downed_beacon = Node2D.new()
	_downed_beacon.name = "DownedBeacon"
	_downed_beacon.z_index = -1
	_downed_beacon.visible = false
	_downed_beacon.draw.connect(_draw_downed_beacon)
	add_child(_downed_beacon)


func _draw_downed_beacon() -> void:
	if not _downed_beacon or not _downed_beacon.visible:
		return
	var pulse := 0.5 + 0.5 * sin(_beacon_t * 5.2)
	var rad := 23.0 + pulse * 3.5
	_downed_beacon.draw_arc(Vector2(0, -2), rad, 0.0, TAU, 28, Color(1.0, 0.34, 0.34, 0.55 + pulse * 0.35), 2.6, true)
	_downed_beacon.draw_arc(Vector2(0, -2), rad - 4.0, 0.0, TAU, 24, Color(1.0, 0.86, 0.38, 0.45 + pulse * 0.35), 1.6, true)
	# Dấu thập y tế ✚ sáng rõ ở cạnh vòng cầu cứu
	var cx := Vector2(0, -rad - 5.0)
	_downed_beacon.draw_line(cx + Vector2(-4.0, 0), cx + Vector2(4.0, 0), Color("181425"), 4.2)
	_downed_beacon.draw_line(cx + Vector2(0, -4.0), cx + Vector2(0, 4.0), Color("181425"), 4.2)
	_downed_beacon.draw_line(cx + Vector2(-3.5, 0), cx + Vector2(3.5, 0), Color("52e57b"), 2.2)
	_downed_beacon.draw_line(cx + Vector2(0, -3.5), cx + Vector2(0, 3.5), Color("52e57b"), 2.2)


func set_downed(down: bool) -> void:
	is_downed = down
	if down:
		dismount()
		_bleedout_timer = GameState.DOWNED_DURATION
		velocity = Vector2.ZERO
		if _tool_pivot:
			_tool_pivot.visible = false
		if _gun_pivot:
			_gun_pivot.visible = false
		if _downed_beacon:
			_downed_beacon.visible = true
			_downed_beacon.queue_redraw()
		if sprite:
			sprite.rotation_degrees = 78.0
			sprite.modulate = Color(0.95, 0.55, 0.55)
	else:
		_bleedout_timer = 0.0
		if _downed_beacon:
			_downed_beacon.visible = false
		if sprite and not GameState.is_dead:
			sprite.rotation_degrees = 0.0
			sprite.modulate = Color.WHITE
		if not GameState.is_dead:
			_refresh_tool_visibility()
	_refresh_name_label()


## Đứng dậy hoàn toàn sau khi được đồng đội cứu hoặc tự bấm Hồi sinh
func on_respawned() -> void:
	if _death_tween and _death_tween.is_valid():
		_death_tween.kill()
	is_downed = false
	_bleedout_timer = 0.0
	velocity = Vector2.ZERO
	if _downed_beacon:
		_downed_beacon.visible = false
	if sprite:
		sprite.rotation_degrees = 0.0
		sprite.modulate = Color.WHITE
	if is_multiplayer_authority():
		set_physics_process(true)
		_last_health = GameState.health
		update_animation()
		_refresh_tool_visibility()
	_refresh_name_label()


func get_prompt() -> String:
	if is_downed:
		return "✚ E / Chuột phải — Cứu %s dậy! (%ds)" % [display_name, int(ceilf(maxf(0.0, _bleedout_timer)))]
	return ""


func interact(_by_player: Node2D) -> void:
	if not is_downed:
		return
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("request_revive_player"):
		world.request_revive_player(self)


func _on_appearance_changed() -> void:
	apply_appearance(GameState.hair_color, GameState.shirt_color, GameState.pants_color, GameState.player_name, GameState.character_id)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("broadcast_my_appearance"):
		world.broadcast_my_appearance()


func apply_appearance(hair: Color, shirt: Color, pants: Color, p_name: String = "", char_id: String = "") -> void:
	if p_name != "":
		set_display_name(p_name)
	if not sprite:
		return
	var cid := char_id if char_id != "" else (GameState.character_id if is_multiplayer_authority() else "explorer")
	_cur_shirt_col = shirt
	_cur_pants_col = pants
	_cur_char_id = cid
	if _limbs_front:
		_limbs_front.shirt_color = shirt
		_limbs_front.pants_color = pants
		_limbs_front.char_id = cid
	if _limbs_back:
		_limbs_back.shirt_color = shirt
		_limbs_back.pants_color = pants
		_limbs_back.char_id = cid
	_char_tex = GameState.get_character_texture(cid)
	if _char_tex:
		sprite.texture = _char_tex
		sprite.hframes = 6
		sprite.vframes = 6
		sprite.offset = Vector2(0, -14)
	if _recolor_mat == null:
		_recolor_mat = ShaderMaterial.new()
		_recolor_mat.shader = RECOLOR_SHADER
	_recolor_mat.set_shader_parameter("hair_color", hair)
	_recolor_mat.set_shader_parameter("shirt_color", shirt)
	_recolor_mat.set_shader_parameter("pants_color", pants)
	sprite.material = _recolor_mat


func _build_limbs() -> void:
	_limbs_back = LIMBS_SCRIPT.new()
	_limbs_back.name = "LimbsBack"
	_limbs_back.is_back_layer = true
	add_child(_limbs_back)

	_limbs_front = LIMBS_SCRIPT.new()
	_limbs_front.name = "LimbsFront"
	_limbs_front.is_back_layer = false
	add_child(_limbs_front)


func _order_limb_layers() -> void:
	if sprite and _limbs_back:
		move_child(_limbs_back, maxi(0, sprite.get_index()))
	if _limbs_front:
		move_child(_limbs_front, get_child_count() - 1)


func _build_interact_area() -> void:
	_interact_area = Area2D.new()
	_interact_area.name = "InteractArea"
	_interact_area.collision_layer = 0
	_interact_area.collision_mask = 31   # 1 cây/đá · 2 bụi quả + đất trồng + máng · 4 kẻ địch · 8 rào · 16 vật nuôi
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = INTERACT_RADIUS
	shape.shape = circle
	_interact_area.add_child(shape)
	add_child(_interact_area)


func _build_torch_light() -> void:
	_torch_light = PointLight2D.new()
	_torch_light.texture = load("res://assets/light_soft.png")
	_torch_light.color = Color(1.0, 0.82, 0.55)
	_torch_light.energy = 0.0
	_torch_light.texture_scale = 1.1
	_torch_light.position = Vector2(0, -10)
	add_child(_torch_light)


func _build_tool() -> void:
	# Cán rìu: pivot đặt ở bàn tay, xoay quanh pivot để tạo động tác chém
	_tool_pivot = Node2D.new()
	_tool_pivot.name = "ToolPivot"
	add_child(_tool_pivot)

	_tool = Sprite2D.new()
	_tool.name = "ToolSprite"
	var tex := load("res://assets/item_axe.png") as Texture2D
	_apply_tool_texture(tex)
	_tool_pivot.add_child(_tool)
	_build_gun_nodes()


var _tool_base_scale := 0.6


func _apply_tool_texture(tex: Texture2D) -> void:
	if not _tool:
		return
	_tool.texture = tex
	if tex:
		_tool_base_scale = 25.0 / float(maxi(25, tex.get_height()))
		_tool.offset = Vector2(0, -tex.get_height() * 0.48)
		_tool.scale = Vector2(_tool_base_scale, _tool_base_scale)


func _build_shadows() -> void:
	_drop_shadow = VFX.add_drop_shadow(self, Vector2(22, 10), Vector2(0, 1))
	if sprite:
		_sun_shadow = VFX.attach_sun_shadow(self, sprite, 2.0, -1, 0.0, true)


func _build_vfx() -> void:
	_dust = CPUParticles2D.new()
	_dust.name = "RunDust"
	_dust.texture = VFX.get_pixel_texture()
	_dust.position = Vector2(0, -1)
	_dust.z_index = -1
	_dust.emitting = false
	_dust.amount = 10
	_dust.lifetime = 0.32
	_dust.direction = Vector2(0, -1)
	_dust.spread = 70.0
	_dust.gravity = Vector2(0, -12)
	_dust.initial_velocity_min = 10.0
	_dust.initial_velocity_max = 26.0
	_dust.scale_amount_min = 0.65
	_dust.scale_amount_max = 1.15
	_dust.color = Color(0.85, 0.80, 0.70, 0.45)
	add_child(_dust)


func _on_stats_changed() -> void:
	_refresh_torch_light()
	if GameState.health < _last_health - 0.5:
		shake_camera(3.5, 0.16)
	_last_health = GameState.health


func shake_camera(strength: float = 2.5, duration: float = 0.12) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)


func _on_hotbar_changed(_idx: int) -> void:
	_refresh_tool_visibility()


func _refresh_tool_visibility() -> void:
	if not _tool_pivot or not is_inside_tree():
		return

	var key := _held_visual_key()
	_apply_held_key(key)
	# Báo máy khác vẽ đúng vũ khí/dụng cụ đang cầm trên nhân vật của mình
	if key != _last_held_sent:
		_last_held_sent = key
		if is_inside_tree():
			var w := get_tree().get_first_node_in_group("world")
			if w and w.has_method("broadcast_held_item"):
				w.broadcast_held_item(key)


## Khoá hiển thị món đang cầm: "gun:<id>" | "tool:<res path>" | ""
func _held_visual_key() -> String:
	var sel := GameState.selected_item()
	if GunDB.is_gun(sel) and GameState.count(sel) > 0:
		return "gun:" + sel
	if sel == "torch" and GameState.count("torch") > 0:
		return "tool:res://assets/item_torch.png"
	if sel == "fishing_rod" and GameState.count("fishing_rod") > 0:
		return "tool:res://assets/item_fishing_rod.png"
	if sel == "bow" and GameState.count("bow") > 0:
		return "tool:res://assets/item_bow.png"
	if sel == "iron_sword" and GameState.count("iron_sword") > 0:
		return "tool:res://assets/item_iron_sword.png"
	if sel == "war_hammer" and GameState.count("war_hammer") > 0:
		return "tool:res://assets/item_war_hammer.png"
	if sel == "pickaxe" and GameState.count("pickaxe") > 0:
		return "tool:res://assets/item_pickaxe.png"
	if sel == "axe":
		if GameState.count("iron_axe") > 0:
			return "tool:res://assets/item_iron_axe.png"
		if GameState.count("axe") > 0:
			return "tool:res://assets/item_axe.png"
	if sel == "spear":
		if GameState.count("dino_spear") > 0:
			return "tool:res://assets/item_dino_spear.png"
		if GameState.count("spear") > 0:
			return "tool:res://assets/item_spear.png"
	# Ô 1..4 (tài nguyên/đồ ăn) hoặc ô vũ khí chưa sở hữu -> Tay không (Đấm liên hoàn!)
	return ""


func active_weapon_kind() -> String:
	var key := _held_visual_key() if is_multiplayer_authority() else _remote_held
	if key.begins_with("gun:"):
		return "gun"
	if key.ends_with("item_iron_axe.png"):
		return "iron_axe"
	if key.ends_with("item_axe.png"):
		return "axe"
	if key.ends_with("item_pickaxe.png"):
		return "pickaxe"
	if key.ends_with("item_dino_spear.png"):
		return "dino_spear"
	if key.ends_with("item_spear.png"):
		return "spear"
	if key.ends_with("item_iron_sword.png"):
		return "iron_sword"
	if key.ends_with("item_war_hammer.png"):
		return "war_hammer"
	if key.ends_with("item_bow.png"):
		return "bow"
	if key.ends_with("item_torch.png"):
		return "torch"
	if key.ends_with("item_fishing_rod.png"):
		return "fishing_rod"
	return "fist"


## Vẽ vũ khí/dụng cụ theo khoá hiển thị (dùng chung cho cả nhân vật của mình
## lẫn nhân vật của người khác).
func _apply_held_key(key: String) -> void:
	if not _tool_pivot:
		return
	var alive_local := (not GameState.is_dead) if is_multiplayer_authority() else true
	if key.begins_with("gun:"):
		if _equip_gun_visual(key.substr(4)):
			_gun_pivot.visible = alive_local
			_tool_pivot.visible = false
		else:
			_unequip_gun_visual()
			_tool_pivot.visible = false
		return
	_unequip_gun_visual()
	var path := key.substr(5) if key.begins_with("tool:") else ""
	if path != "" and ResourceLoader.exists(path):
		_apply_tool_texture(load(path) as Texture2D)
		_tool_pivot.visible = alive_local
	else:
		_tool_pivot.visible = false


## Máy khác báo món đang cầm -> vẽ đúng vũ khí/dụng cụ trên nhân vật từ xa.
func set_remote_held(key: String) -> void:
	if key == _remote_held:
		return
	_remote_held = key
	if _tool_pivot == null:
		_build_tool()
	_apply_held_key(key)


## Góc ngắm súng của người chơi kia (radian) do máy họ gửi sang.
func set_remote_aim(ang: float) -> void:
	_remote_aim = ang
	_has_remote_aim = true


func _remote_facing() -> Vector2:
	var anim := ""
	if anim_player:
		anim = String(anim_player.current_animation)
	if anim.contains("side"):
		return Vector2(-1.0 if (sprite and sprite.flip_h) else 1.0, 0.0)
	if anim.contains("up"):
		return Vector2.UP
	return Vector2.DOWN


## Mỗi khung hình: xoay súng / đặt dụng cụ trên nhân vật từ xa theo góc ngắm
## được đồng bộ, hoặc theo hướng nhìn hiện tại nếu chưa có góc ngắm.
func _update_remote_held_pose(delta: float) -> void:
	if _gun_pivot and _gun_pivot.visible and _gun_id != "":
		var aim := _remote_aim if _has_remote_aim else _remote_facing().angle()
		_gun_pivot.rotation = aim
		_gun_sprite.flip_v = cos(aim) < 0.0
		_gun_pivot.z_index = -1 if sin(aim) < -absf(cos(aim)) * 1.3 else 1
		_gun_kick = lerpf(_gun_kick, 0.0, clampf(delta * 15.0, 0.0, 1.0))
		_gun_sprite.position = Vector2(-_gun_kick, 0.0)
	elif _tool_pivot and _tool_pivot.visible:
		last_direction = _remote_facing()
		_update_tool_pose()


## Đặt rìu / vũ khí vào đúng bàn tay 2 khớp của PlayerLimbs
func _update_tool_pose() -> void:
	if not _tool_pivot or not _tool_pivot.visible:
		return
	if _limbs_front:
		_tool_pivot.position = _limbs_front.tool_grip_pos
		_tool_pivot.rotation = _limbs_front.tool_grip_rot
		_tool_pivot.z_index = -1 if _limbs_front.facing == "up" else 0
		_tool.scale = Vector2(_tool_base_scale * _limbs_front.tool_flip_x, _tool_base_scale)
		return
	var flip := -1.0 if last_direction.x < 0 else 1.0
	_tool_pivot.position = Vector2(7.0 * flip, -12.0)
	_tool_pivot.rotation = 0.45 * flip
	_tool.scale = Vector2(_tool_base_scale * flip, _tool_base_scale)


func _play_swing(aim_override: Vector2 = Vector2.ZERO) -> void:
	var wkind := active_weapon_kind()
	var strike_dir := aim_override.normalized() if aim_override.length() > 0.05 else last_direction
	if strike_dir.length() < 0.05:
		strike_dir = Vector2.DOWN

	_attack_dur = 0.28 if wkind == "fist" else (0.36 if wkind == "war_hammer" else (0.26 if wkind in ["spear", "dino_spear", "iron_sword"] else 0.30))
	_attack_t = _attack_dur
	_attack_aim = strike_dir
	_combo_side = -_combo_side
	_swinging = true
	_net_fx("swing", [wkind, strike_dir.x, strike_dir.y, _combo_side])

	var tex: Texture2D = _tool.texture if (_tool_pivot and _tool_pivot.visible and _tool) else null
	VFX.spawn_weapon_strike_fx(get_parent(), global_position + Vector2(0, -14), strike_dir, wkind, tex, _combo_side)
	if wkind == "fist":
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_punch_barrage(), global_position, randf_range(0.95, 1.07), -4.0)
	elif wkind != "gun" and wkind != "bow":
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_weapon_swing(wkind), global_position, randf_range(0.94, 1.08), -6.0)


func _process(delta: float) -> void:
	if not is_multiplayer_authority():
		if delta > 0.0001:
			_remote_vel = (global_position - _remote_last_pos) / delta
			_remote_last_pos = global_position
		_update_remote_held_pose(delta)
	_update_gun(delta)
	# Đồng bộ bóng đổ SunShadow theo frame đủ tay chân của AnimationPlayer TRƯỚC khi đổi sprite sang khung thân+đầu
	_update_player_shadow(delta)
	_update_articulated_limbs(delta)
	if is_downed:
		_beacon_t += delta
		if not is_multiplayer_authority():
			_bleedout_timer = maxf(0.0, _bleedout_timer - delta)
		if _downed_beacon and _downed_beacon.visible:
			_downed_beacon.queue_redraw()
		if _name_label:
			var sec_left := int(ceilf(maxf(0.0, _bleedout_timer)))
			_name_label.text = ("✚ ĐANG GỤC (%ds)" % sec_left) if is_multiplayer_authority() else ("✚ CỨU %s! (%ds) [E]" % [display_name, sec_left])
	elif is_multiplayer_authority() and sprite and not GameState.is_dead:
		if GameState.spawn_protect_timer > 0.0:
			var pulse := 0.72 + 0.28 * sin(float(Time.get_ticks_msec()) * 0.022)
			sprite.modulate = Color(1.0, 1.0, 0.85, pulse)
		elif sprite.modulate != Color.WHITE:
			sprite.modulate = Color.WHITE
	if sprite and not GameState.is_dead and not is_downed and not GameState.low_spec:
		if velocity.length() < 5.0 and _attack_t <= 0.0:
			var rate := 3.4 if GameState.health < 35.0 else 2.2
			_idle_breath_t += delta * rate
			var b := sin(_idle_breath_t)
			sprite.scale = Vector2(1.0 - b * 0.012, 1.0 + b * 0.020)
		else:
			sprite.scale = sprite.scale.lerp(Vector2.ONE, clampf(delta * 12.0, 0.0, 1.0))


func _update_articulated_limbs(delta: float) -> void:
	if not _limbs_front or not _limbs_back or not sprite:
		return
	if _attack_t > 0.0:
		_attack_t = maxf(0.0, _attack_t - delta)
		if _attack_t <= 0.0:
			_swinging = false
	if _bow_draw_t > 0.0:
		_bow_draw_t = maxf(0.0, _bow_draw_t - delta)

	var facing_str := "down"
	var cur_dir := last_direction if is_multiplayer_authority() else _remote_facing()
	if absf(cur_dir.x) > 0.05:
		facing_str = "side"
	elif cur_dir.y < -0.05:
		facing_str = "up"
	else:
		facing_str = "down"

	# Chuyển Sprite2D sang khung thân+đầu (Col 1: frame 1/7/13) để không bao giờ bị trùng 4 tay 4 chân
	if sprite.hframes == 6 and sprite.vframes == 6:
		sprite.frame = 7 if facing_str == "side" else (13 if facing_str == "up" else 1)

	var face_x := -1.0 if sprite.flip_h else 1.0
	var vel_now := velocity if is_multiplayer_authority() else _remote_vel
	var wkind := active_weapon_kind()
	var gun_on := (_gun_pivot != null and _gun_pivot.visible and _gun_id != "")

	_limbs_front.shirt_color = _cur_shirt_col
	_limbs_front.pants_color = _cur_pants_col
	_limbs_front.char_id = _cur_char_id
	_limbs_front.facing = facing_str
	_limbs_front.face_x = face_x
	_limbs_front.is_riding = is_riding()
	_limbs_front.is_downed = is_downed or GameState.is_dead
	_limbs_front.weapon_kind = wkind
	_limbs_front.attack_t = _attack_t
	_limbs_front.attack_dur = _attack_dur
	_limbs_front.combo_side = _combo_side
	_limbs_front.bow_draw_t = _bow_draw_t
	_limbs_front.gun_active = gun_on
	_limbs_front.gun_reloading = (_reload_t > 0.0)

	if gun_on:
		var aim_v := Vector2.from_angle(_gun_pivot.rotation)
		var g_off := Vector2(-_gun_kick, 0.0).rotated(_gun_pivot.rotation)
		var fore_d := 3.2 if _gun_id == "pistol" else (11.5 if _gun_id in ["rifle", "sniper"] else 9.0)
		_limbs_front.aim_dir = aim_v
		_limbs_front.gun_grip_local = _gun_pivot.position + g_off
		_limbs_front.gun_forend_local = _gun_pivot.position + g_off + aim_v * fore_d
	elif _attack_t > 0.0:
		_limbs_front.aim_dir = _attack_aim
	else:
		_limbs_front.aim_dir = cur_dir if cur_dir.length() > 0.05 else Vector2(face_x, 0.0)

	_limbs_front.update_kinematics(delta, vel_now, GameState.sprinting if is_multiplayer_authority() else (vel_now.length() > 135.0))
	_limbs_back.copy_pose_from(_limbs_front)

	# Đồng bộ nhịp nhún & nghiêng thân của Sprite2D khớp khít với khớp hông & vai
	var base_spr_pos := Vector2(0, -13.0) if is_riding() else Vector2.ZERO
	if not is_downed and not GameState.is_dead:
		if not (_lunge_tween and _lunge_tween.is_valid()):
			sprite.position = base_spr_pos + Vector2(_limbs_front.torso_lean.x, _limbs_front.torso_bob + _limbs_front.torso_lean.y)
		sprite.rotation = _limbs_front.torso_tilt
		_limbs_front.position = Vector2(0, base_spr_pos.y)
		_limbs_back.position = Vector2(0, base_spr_pos.y)
		_limbs_front.rotation = 0.0
		_limbs_back.rotation = 0.0
		_limbs_front.modulate = sprite.modulate
		_limbs_back.modulate = sprite.modulate
	else:
		_limbs_front.position = sprite.position
		_limbs_back.position = sprite.position
		_limbs_front.rotation = sprite.rotation
		_limbs_back.rotation = sprite.rotation
		_limbs_front.modulate = sprite.modulate
		_limbs_back.modulate = sprite.modulate

	_update_tool_pose()


func _update_player_shadow(delta: float) -> void:
	if _drop_shadow:
		_drop_shadow.visible = not is_riding()
	if not _sun_shadow or not sprite:
		return
	VFX.sync_sun_shadow(_sun_shadow, sprite, is_riding() or is_downed)
	if not _sun_shadow.visible:
		return
	_fire_shadow_t -= delta
	if _fire_shadow_t > 0.0:
		return
	_fire_shadow_t = 0.08
	var mat := _sun_shadow.material as ShaderMaterial
	if mat == null:
		return
	var params := TimeManager.get_sun_shadow_params()
	var skew_x := float(params["skew_x"])
	var scale_y := float(params["scale_y"])
	var col: Color = params["color"]
	# Ban đêm đứng gần Lửa trại / Cột đuốc -> bóng đổ động ngược hướng ngọn lửa!
	if TimeManager.is_night:
		var best_d := 195.0
		var best_fire: Node2D = null
		for grp in ["fire", "torch_post"]:
			for fn in get_tree().get_nodes_in_group(grp):
				if not is_instance_valid(fn) or not (fn is Node2D):
					continue
				var d := global_position.distance_to((fn as Node2D).global_position)
				if d < best_d:
					best_d = d
					best_fire = fn as Node2D
		if best_fire != null:
			var away := global_position - best_fire.global_position
			var strength := clampf(1.0 - best_d / 195.0, 0.0, 1.0)
			var fire_skew := clampf(away.x / maxf(24.0, best_d) * 1.15, -0.95, 0.95)
			skew_x = lerpf(skew_x, fire_skew, strength)
			scale_y = lerpf(scale_y, 0.44 + strength * 0.16, strength)
			col = Color(0.03, 0.02, 0.07, lerpf(col.a, 0.40, strength))
	mat.set_shader_parameter("sun_skew_x", skew_x)
	mat.set_shader_parameter("sun_scale_y", scale_y)
	mat.set_shader_parameter("shadow_color", col)


func _physics_process(delta: float) -> void:
	if GameState.is_dead or GameState.has_won:
		velocity = Vector2.ZERO
		if _dust:
			_dust.emitting = false
		return

	if is_downed:
		velocity = Vector2.ZERO
		if _dust:
			_dust.emitting = false
		_bleedout_timer -= delta
		if _bleedout_timer <= 0.0:
			GameState.force_die_from_bleedout()
		return

	_hit_timer -= delta
	_build_timer -= delta
	_break_timer -= delta
	_warmth_scan_t -= delta
	_phys_step += 1
	handle_movement(delta)
	update_animation()
	_update_camera_shake(delta)
	if (_phys_step & 1) == 0 or not is_instance_valid(current_target):
		_update_target()
	_update_tool_pose()
	if _warmth_scan_t <= 0.0:
		_warmth_scan_t = 0.15
		_update_warmth()
		var cur_hk := _held_visual_key()
		if cur_hk != _last_held_sent:
			_refresh_tool_visibility()
		if _recolor_mat:
			var linfo := TimeManager.get_sun_lighting_info()
			_recolor_mat.set_shader_parameter("sun_dir", linfo["sun_dir"])
			_recolor_mat.set_shader_parameter("sun_warmth", float(linfo["sun_warmth"]))
			_recolor_mat.set_shader_parameter("night_strength", TimeManager.get_night_strength())
			_recolor_mat.set_shader_parameter("wetness", 1.0 if (GameState.is_raining and not GameState.in_cold_biome) else 0.0)
			_recolor_mat.set_shader_parameter("enable_rim", 0.0 if GameState.low_spec else 1.0)
	if not GameState.low_spec and (GameState.in_cold_biome or (TimeManager.is_night and GameState.warmth < 60.0)):
		_breath_t -= delta
		if _breath_t <= 0.0:
			_breath_t = randf_range(2.0, 2.8)
			var fx := -1.0 if (sprite and sprite.flip_h) else 1.0
			VFX.spawn_cold_breath(get_parent(), global_position + Vector2(fx * 5.0, -18.0), fx)
	_handle_actions()
	_refresh_torch_light()


func _update_camera_shake(delta: float) -> void:
	if not camera:
		return
	# Độ đằm camera nhìn trước nhẹ khi chạy thực tế (tắt tự động khi chụp ảnh khóa góc máy)
	var target_la := Vector2.ZERO
	if camera.position_smoothing_enabled and velocity.length() > 24.0:
		target_la = velocity.normalized() * minf(12.0, velocity.length() * 0.08)
	_cam_look_ahead = _cam_look_ahead.lerp(target_la, 1.0 - exp(-delta * 4.5))
	if not camera.position_smoothing_enabled:
		_cam_look_ahead = Vector2.ZERO

	var shake_off := Vector2.ZERO
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		shake_off = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
		if _shake_timer <= 0.0:
			_shake_strength = 0.0
	camera.offset = _cam_look_ahead + shake_off


func handle_movement(delta: float) -> void:
	if mounted_dino != null and (not is_instance_valid(mounted_dino) or mounted_dino.is_dead()):
		dismount()

	var input_direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var amulet_mult := 1.15 if GameState.count("primal_amulet") > 0 else 1.0

	_pvp_knockback = _pvp_knockback.lerp(Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))
	if is_riding():
		GameState.sprinting = false
		var raw_spd := 158.0
		match mounted_dino.species:
			"horse": raw_spd = 232.0
			"zebra": raw_spd = 228.0
			"ostrich": raw_spd = 228.0
			"kangaroo": raw_spd = 226.0
			"tiger": raw_spd = 224.0
			"lion": raw_spd = 222.0
			"snow_leopard": raw_spd = 222.0
			"wolf": raw_spd = 220.0
			"parasaur": raw_spd = 215.0
			"reindeer": raw_spd = 214.0
			"giraffe": raw_spd = 210.0
			"deer": raw_spd = 208.0
			"camel": raw_spd = 204.0
			"bear": raw_spd = 176.0
			"buffalo": raw_spd = 172.0
			"stegosaurus": raw_spd = 168.0
			"rhino": raw_spd = 166.0
			"triceratops": raw_spd = 158.0
			"elephant": raw_spd = 156.0
			"hippo": raw_spd = 154.0
			"mammoth": raw_spd = 152.0
			"brachiosaurus": raw_spd = 148.0
			"ankylosaurus": raw_spd = 146.0
		var mount_spd := raw_spd * (1.10 if amulet_mult > 1.0 else 1.0)
		var target_vel := input_direction * mount_spd
		var rate := MOVE_ACCEL * 1.25 if input_direction != Vector2.ZERO else MOVE_FRICTION
		velocity = velocity.move_toward(target_vel, rate * delta)
		if _pvp_knockback.length_squared() > 4.0:
			velocity += _pvp_knockback * delta * 8.0
		move_and_slide()
		GameState.distance_traveled += velocity.length() * delta
		_sync_mounted_dino(delta)
		if _dust:
			_dust.emitting = (not GameState.low_spec) and velocity.length() > 55.0
		return

	var want_sprint := Input.is_action_pressed("sprint") and input_direction != Vector2.ZERO
	GameState.sprinting = want_sprint

	var current_speed := speed * amulet_mult * (sprint_multiplier if want_sprint else 1.0)
	var target_vel := input_direction * current_speed
	var rate := MOVE_ACCEL if input_direction != Vector2.ZERO else MOVE_FRICTION
	velocity = velocity.move_toward(target_vel, rate * delta)
	if _pvp_knockback.length_squared() > 4.0:
		velocity += _pvp_knockback * delta * 8.0
	move_and_slide()
	GameState.distance_traveled += velocity.length() * delta

	if _dust:
		_dust.emitting = (not GameState.low_spec) and want_sprint and velocity.length() > 40.0


var remote_riding := false
var _remote_wkind := "fist"


func is_riding() -> bool:
	if remote_riding and not is_multiplayer_authority():
		return true
	return is_instance_valid(mounted_dino) and not mounted_dino.is_dead()


func _net_fx(kind: String, data: Array) -> void:
	if not is_multiplayer_authority():
		return
	var w := get_tree().get_first_node_in_group("world")
	if w and w.has_method("broadcast_player_fx"):
		w.broadcast_player_fx(kind, data)


## Nhận hiệu ứng từ máy của người chơi kia: vung đòn, bắn tên/phóng giáo, cưỡi thú
func play_remote_fx(kind: String, data: Array) -> void:
	match kind:
		"ride":
			remote_riding = bool(data[0])
			if sprite:
				sprite.position = Vector2(0, -13) if remote_riding else Vector2.ZERO
		"swing":
			_remote_wkind = String(data[0])
			var sdir := Vector2(float(data[1]), float(data[2]))
			_attack_dur = 0.28 if _remote_wkind == "fist" else 0.30
			_attack_t = _attack_dur
			_attack_aim = sdir
			_combo_side = float(data[3])
			_swinging = true
			var tex: Texture2D = _tool.texture if (_tool_pivot and _tool_pivot.visible and _tool) else null
			VFX.spawn_weapon_strike_fx(get_parent(), global_position + Vector2(0, -14), sdir, _remote_wkind, tex, _combo_side)
			if _remote_wkind == "fist":
				EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_punch_barrage(), global_position, randf_range(0.95, 1.07), -4.0)
			elif _remote_wkind != "gun" and _remote_wkind != "bow":
				EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_weapon_swing(_remote_wkind), global_position, randf_range(0.94, 1.08), -6.0)
		"proj":
			_bow_draw_t = 0.22
			var pdir := Vector2(float(data[3]), float(data[4]))
			if String(data[0]).contains("arrow"):
				VFX.spawn_weapon_strike_fx(get_parent(), global_position + Vector2(0, -14), pdir, "bow")
			_spawn_projectile(String(data[0]), pdir, float(data[5]), float(data[6]), 0.0, float(data[7]), true)


func toggle_mount() -> bool:
	if is_riding():
		var old_name := mounted_dino.display_name
		dismount()
		GameState.message_requested.emit("Đã xuống khỏi %s." % old_name, Color("d8e2dc"))
		return true

	var best_dino: Animal = null
	var best_d := 84.0 * 84.0
	for node in get_tree().get_nodes_in_group("animal"):
		if not is_instance_valid(node) or not (node is Animal):
			continue
		var a := node as Animal
		if not a.is_mountable() or a.is_mounted:
			continue
		var d2 := global_position.distance_squared_to(a.global_position)
		if d2 <= best_d:
			best_d = d2
			best_dino = a

	if best_dino == null:
		GameState.message_requested.emit("Đứng gần Khủng long, Voi Ma Mút hoặc Hươu Sao đã thuần hoá để cưỡi (R).", Color("ffb84d"))
		return false

	if GameState.count("saddle") <= 0:
		GameState.message_requested.emit("Cần chế Yên cưỡi khủng long (C) trước khi cưỡi!", Color("ffb84d"))
		return false

	mounted_dino = best_dino
	_net_fx("ride", [true])
	mounted_dino.is_mounted = true
	_mount_walk_t = 0.0
	_mount_net_t = 0.0
	if sprite:
		sprite.position = Vector2(0, -13)
	_sync_mounted_dino(0.0)
	var wm := get_tree().get_first_node_in_group("world")
	if wm and wm.has_method("sync_mounted_animal"):
		wm.sync_mounted_animal(String(mounted_dino.name), true, mounted_dino.global_position, bool(mounted_dino._sprite.flip_h) if mounted_dino._sprite else false)
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal(mounted_dino.species), global_position, 0.95, -2.0)
	var perk := "Chạy siêu tốc không tốn sức!"
	match mounted_dino.species:
		"triceratops": perk = "Húc đổ cây, đá & quái khi chạy!"
		"ankylosaurus": perk = "Chùy đá ủi vỡ CẢ Mỏ Quặng Sắt lẫn Đá tảng!"
		"stegosaurus": perk = "Đuôi gai quật ngã mọi kẻ địch áp sát!"
		"mammoth": perk = "Ngà voi khổng lồ húc đổ cây, băng tinh thể & quái!"
		"elephant": perk = "Voi rừng dũng mãnh húc đổ cây, đá & quái vật!"
		"buffalo": perk = "Trâu nước húc xuyên bụi rậm & quái vật!"
		"brachiosaurus": perk = "Bước chân khổng lồ húc đổ cây, đá & quái vật!"
		"tiger": perk = "Chúa Sơn Lâm lao xé gió & hạ gục kẻ địch!"
		"lion": perk = "Sư tử bờm vàng oai vệ lao vào húc gục kẻ địch!"
		"wolf": perk = "Sói xám rừng sâu phi nhanh như gió & hộ vệ chủ!"
		"zebra": perk = "Ngựa vằn thảo nguyên phi nước đại siêu tốc!"
		"giraffe": perk = "Hươu cao cổ sải bước dài vượt mọi địa hình!"
		"camel": perk = "Lạc đà hai bướu bền bỉ băng qua vùng đá & sa mạc!"
		"kangaroo": perk = "Kangaroo bật nhảy xa thần tốc qua cánh đồng!"
		"rhino": perk = "Tê giác một sừng húc vỡ cây, đá & quái vật!"
		"hippo": perk = "Hà mã đầm lầy dũng mãnh ủi bay mọi kẻ địch!"
		"bear": perk = "Gấu nâu hộ vệ dũng mãnh húc văng quái vật!"
		"snow_leopard": perk = "Báo tuyết lướt băng nhanh như chớp!"
		"ostrich": perk = "Đà điểu chạy nước rút siêu tốc!"
		"horse": perk = "Phi nước đại thần tốc nhanh nhất vùng đất!"
		"reindeer": perk = "Lướt băng tuyết siêu tốc!"
		"deer": perk = "Phi nước đại xuyên rừng!"
	GameState.message_requested.emit("Đang cưỡi %s — %s (R để xuống)" % [mounted_dino.display_name, perk], Color("8ee88e"))
	return true


func dismount() -> void:
	if mounted_dino != null:
		_net_fx("ride", [false])
	if is_instance_valid(mounted_dino):
		var dname := String(mounted_dino.name)
		var dflip := bool(mounted_dino._sprite.flip_h) if mounted_dino._sprite else false
		mounted_dino.is_mounted = false
		mounted_dino.home = global_position
		mounted_dino.velocity = Vector2.ZERO
		if mounted_dino._sprite:
			mounted_dino._sprite.position.y = 0.0
			mounted_dino._sprite.rotation = 0.0
			mounted_dino._sprite.frame = 0
		var wm := get_tree().get_first_node_in_group("world")
		if wm and wm.has_method("sync_mounted_animal"):
			wm.sync_mounted_animal(dname, false, mounted_dino.global_position, dflip)
	mounted_dino = null
	if sprite:
		sprite.position = Vector2.ZERO


func _sync_mounted_dino(delta: float) -> void:
	if not is_riding():
		return
	mounted_dino.global_position = global_position + Vector2(0, -1)
	mounted_dino.home = global_position
	if sprite and not (_lunge_tween and _lunge_tween.is_valid()):
		sprite.position = Vector2(0, -13)
	if mounted_dino._sprite:
		if absf(last_direction.x) > 0.05:
			mounted_dino._sprite.flip_h = last_direction.x > 0
		var has_articulated := (mounted_dino._limbs_front != null and not GameState.low_spec)
		if velocity.length() > 8.0:
			_mount_walk_t += delta * 15.0
			var bob := mounted_dino._limbs_front.torso_bob if has_articulated else (-absf(sin(_mount_walk_t)) * 3.0)
			if not has_articulated:
				mounted_dino._sprite.position.y = bob
				mounted_dino._sprite.rotation = sin(_mount_walk_t) * 0.045
				if mounted_dino._sprite.hframes > 1:
					mounted_dino._sprite.frame = int(_mount_walk_t * 0.9) % mounted_dino._sprite.hframes
			if sprite and not (_lunge_tween and _lunge_tween.is_valid()):
				sprite.position = Vector2(0, -13.0 + bob)
		elif not has_articulated:
			mounted_dino._sprite.position.y = 0.0
			mounted_dino._sprite.rotation = 0.0
			if mounted_dino._sprite.hframes > 1:
				mounted_dino._sprite.frame = 0
		if mounted_dino._sun_shadow:
			VFX.sync_sun_shadow(mounted_dino._sun_shadow, mounted_dino._sprite)

	if mounted_dino.species in ["triceratops", "ankylosaurus", "stegosaurus", "mammoth", "brachiosaurus", "elephant", "buffalo", "tiger", "lion", "wolf", "rhino", "hippo", "bear", "snow_leopard"] and velocity.length() > 50.0:
		_ram_timer -= delta
		if _ram_timer <= 0.0:
			_try_triceratops_ram()

	_mount_net_t += delta
	if _mount_net_t >= 0.10:
		_mount_net_t = 0.0
		var wm := get_tree().get_first_node_in_group("world")
		if wm and wm.has_method("sync_mounted_animal"):
			wm.sync_mounted_animal(String(mounted_dino.name), true, mounted_dino.global_position, bool(mounted_dino._sprite.flip_h) if mounted_dino._sprite else false)


func _try_triceratops_ram() -> void:
	if not _interact_area or not is_riding():
		return
	var sp := mounted_dino.species
	var hit_any := false
	for body in _interact_area.get_overlapping_bodies():
		if not is_instance_valid(body) or body == mounted_dino:
			continue
		if body is Enemy and not body.is_dead():
			var edmg := 17.0 if sp in ["mammoth", "elephant"] else (15.0 if sp in ["ankylosaurus", "tiger", "bear"] else (14.0 if sp in ["stegosaurus", "snow_leopard"] else 12.0))
			body.hurt(edmg, global_position)
			hit_any = true
		elif body is ResourceNode and not body.depleted:
			if sp in ["ankylosaurus", "mammoth", "elephant"] and body.item_id in ["stone", "iron_ore"]:
				body.hit(3, global_position)
				hit_any = true
			elif sp in ["triceratops", "mammoth", "elephant", "buffalo", "brachiosaurus"] and not body.requires_pickaxe and body.item_id in ["wood", "stone"]:
				body.hit(2, global_position)
				hit_any = true
	if hit_any:
		_ram_timer = 0.28
		shake_camera(2.4, 0.09)
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal(sp), global_position, 1.08, -5.0)


func update_animation() -> void:
	if velocity.length() > 8.0:
		anim_player.speed_scale = 1.35 if GameState.sprinting else 1.0
		if absf(velocity.x) > 0.1:
			last_direction = Vector2(signf(velocity.x), 0)
		else:
			last_direction = Vector2(0, signf(velocity.y))

		if last_direction.x != 0:
			sprite.flip_h = last_direction.x < 0
			anim_player.play("move_side")
		elif last_direction.y < 0:
			anim_player.play("move_up")
		else:
			anim_player.play("move_down")
	else:
		anim_player.speed_scale = 1.0
		if last_direction.x != 0:
			sprite.flip_h = last_direction.x < 0
			anim_player.play("idle_side")
		elif last_direction.y < 0:
			anim_player.play("idle_up")
		else:
			anim_player.play("idle_down")
	if _char_tex and sprite and sprite.texture != _char_tex:
		sprite.texture = _char_tex
	if _sun_shadow and sprite:
		VFX.sync_sun_shadow(_sun_shadow, sprite)


func _update_target() -> void:
	var best: Node2D = null
	var best_pri := 99
	var best_dist := INF

	# Ưu tiên CAO NHẤT (-1): quét trực tiếp đồng đội đang gục trong bán kính REVIVE_RADIUS (78px)
	# để không bao giờ bị hụt do hitbox chân nhỏ hoặc bị cây/quái che mất!
	for p_node in get_tree().get_nodes_in_group("player"):
		if p_node == self or not is_instance_valid(p_node) or not (p_node is Node2D):
			continue
		if not bool(p_node.get("is_downed")):
			continue
		var dp := global_position.distance_to((p_node as Node2D).global_position)
		if dp <= REVIVE_RADIUS:
			var d2 := dp * dp
			if -1 < best_pri or (-1 == best_pri and d2 < best_dist):
				best_pri = -1
				best_dist = d2
				best = p_node as Node2D

	# Ưu tiên theo hạng, cùng hạng thì lấy gần nhất:
	# -1 đồng đội đang gục · 0 kẻ địch · 1 tài nguyên + đất trồng · 2 lửa trại · 3 hàng rào
	if best_pri >= 0:
		for body in _interact_area.get_overlapping_bodies():
			if not body.has_method("interact"):
				continue
			var pri := _target_priority(body)
			if pri >= 99:
				continue
			var d := global_position.distance_squared_to(body.global_position)
			if pri < best_pri or (pri == best_pri and d < best_dist):
				best_pri = pri
				best_dist = d
				best = body

	# lửa trại không có va chạm nên phải quét theo nhóm
	# (>= 2 để lửa trại còn so được khoảng cách với cửa/rương cùng hạng 2;
	#  trước đây điều kiện > 2 làm nhánh so sánh bên trong thành code chết)
	if best_pri >= 2:
		for fire in get_tree().get_nodes_in_group("fire"):
			if not is_instance_valid(fire):
				continue
			var df := global_position.distance_to(fire.global_position)
			if df > INTERACT_RADIUS + 26.0:
				continue
			var d2 := df * df
			if 2 < best_pri or (2 == best_pri and d2 < best_dist):
				best_pri = 2
				best_dist = d2
				best = fire

	if best == current_target:
		_refresh_hint()
		return

	if is_instance_valid(current_target) and current_target.has_method("set_highlight"):
		current_target.set_highlight(false)
	current_target = best
	if is_instance_valid(current_target) and current_target.has_method("set_highlight"):
		current_target.set_highlight(true)
	_refresh_hint()


## Hạng ưu tiên khi bấm E; 99 nghĩa là bỏ qua.
func _target_priority(body: Node) -> int:
	if body == mounted_dino or body == self:
		return 99
	if body.is_in_group("player") and bool(body.get("is_downed")):
		return 0
	if body is Enemy:
		return 0 if not body.is_dead() else 99
	if body.is_in_group("treasure") or body.is_in_group("landmark"):
		return 1
	if body is Animal:
		return 1 if not body.is_dead() else 99
	if body is ResourceNode:
		return 1 if not body.depleted else 99
	if body is FarmPlot:
		return 1
	if body.is_in_group("fish_pond") or body.is_in_group("beehive") or body.is_in_group("furnace"):
		return 1
	if body.is_in_group("aquatic"):
		return 2
	if body.is_in_group("door") or body.is_in_group("fence_gate") or body.is_in_group("chest") or body.is_in_group("bed"):
		return 2
	if body is Trough:
		return 2
	if body is Wall or body.is_in_group("house_wall"):
		return 3
	if body.is_in_group("wood_floor"):
		return 4
	return 99


func _refresh_hint() -> void:
	var text := ""
	if is_instance_valid(current_target) and current_target.has_method("get_prompt"):
		text = current_target.get_prompt()
	elif GameState.count("fishing_rod") > 0 and _is_near_water():
		text = "E / Chuột trái — Thả câu bắt cá"
	if text != _last_hint:
		_last_hint = text
		EventBus.interact_hint_changed.emit(text)


func _is_near_water() -> bool:
	var wg := get_tree().get_first_node_in_group("world_generation")
	if wg == null or not wg.has_method("is_water_tile") or wg.tilemap_layer == null:
		return false
	var pt: Vector2i = wg.tilemap_layer.local_to_map(global_position)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if wg.is_water_tile(pt + Vector2i(dx, dy)):
				return true
	return false


func _try_fish() -> bool:
	if GameState.count("fishing_rod") <= 0 or not _is_near_water():
		return false
	_hit_timer = 1.15
	_play_lunge()
	_play_swing()
	var wg := get_tree().get_first_node_in_group("world_generation")
	var splash_pos := global_position + last_direction * 34.0
	VFX.spawn_burst(get_parent(), splash_pos, Color(0.55, 0.85, 1.0, 0.9), 8, 95.0, 0.85, 160.0)
	GameState.add_item("fish", 1)
	VFX.spawn_floating_text(get_parent(), global_position, "+1 Cá tươi", Color("78c8f5"))
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_splash(), global_position, randf_range(0.92, 1.08), -3.0)
	return true


func _update_warmth() -> void:
	var warm := false
	for fire in get_tree().get_nodes_in_group("fire"):
		if not is_instance_valid(fire):
			continue
		var radius: float = fire.get_warmth_radius() if fire.has_method("get_warmth_radius") else FIRE_WARM_RADIUS
		if radius > 0.0 and global_position.distance_to(fire.global_position) < radius:
			warm = true
			break
	GameState.near_fire = warm


func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or not GameState.active or GameState.is_dead or GameState.has_won:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			GameState.cycle_slot(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			GameState.cycle_slot(1)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			# Minecraft: bấm phải vào cửa/cổng/rương/giường/máng/ao -> tương tác ngay, còn ô trống -> đặt khối
			if event.pressed:
				var w := get_tree().get_first_node_in_group("world")
				if w and w.has_method("try_interact_at_mouse") and w.try_interact_at_mouse(self):
					_mouse_place_held = false
					return
			_mouse_place_held = event.pressed and GameState.in_build_mode()
			if _mouse_place_held:
				_try_drag_place(true)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if not event.pressed:
				_semi_ready = true
			# Minecraft: chuột trái = PHÁ khối khi đang cầm khối, ngược lại là đánh/chặt
			if GameState.in_build_mode():
				_mouse_break_held = event.pressed
				_mouse_attack_held = false
				if event.pressed:
					_try_break(true)
			else:
				_mouse_break_held = false
				_mouse_attack_held = event.pressed
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_B:
			GameState.cycle_build_item()
		elif event.keycode == KEY_R:
			toggle_mount()
		elif event.keycode == KEY_V:
			GameState.cycle_gun()
		elif event.keycode == KEY_T:
			start_reload()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
			GameState.select_slot(event.keycode - KEY_1)
		elif event.keycode == KEY_0:
			GameState.select_slot(9)


func _try_break(force: bool = false) -> void:
	if not force and _break_timer > 0.0:
		return
	var w := get_tree().get_first_node_in_group("world")
	if w and w.has_method("try_break_at_mouse") and w.try_break_at_mouse():
		_break_timer = 0.22
		_play_swing()


func _try_drag_place(force: bool = false) -> void:
	if not GameState.in_build_mode():
		return
	var w := get_tree().get_first_node_in_group("world")
	if not w or not w.has_method("try_place_build_at_mouse"):
		return
	var tile: Vector2i = w.world_generation.tilemap_layer.local_to_map(get_global_mouse_position())
	if not force and tile == _last_build_tile and _build_timer > 0.0:
		return
	if w.try_place_build_at_mouse():
		_last_build_tile = tile
		_build_timer = 0.14


func _handle_actions() -> void:
	var building := GameState.in_build_mode()
	if building and _mouse_place_held:
		_try_drag_place(false)
	if building and _mouse_break_held:
		_try_break(false)
	if building and (_mouse_place_held or _mouse_break_held):
		pass
	elif Input.is_action_pressed("interact") and _hit_timer <= 0.0:
		_try_hit()
	elif _mouse_attack_held and _hit_timer <= 0.0:
		_try_mouse_attack()

	if Input.is_action_just_pressed("eat"):
		GameState.eat_food()

	if Input.is_action_just_pressed("craft"):
		EventBus.request_toggle_craft.emit()

	# Phím Tạm dừng (ESC) do HUD xử lý: HUD chạy cả khi tree.paused nên mới
	# đóng được bảng pause. Xử lý ở đây nữa sẽ toggle 2 lần mỗi lần bấm.


func _try_hit() -> void:
	if not is_instance_valid(current_target):
		_try_fish()
		return
	if not current_target.has_method("interact"):
		return

	var to_t := current_target.global_position - global_position
	if to_t.length() > 2.0:
		var tn := to_t.normalized()
		if absf(tn.x) >= absf(tn.y):
			last_direction = Vector2(signf(tn.x), 0)
		else:
			last_direction = Vector2(0, signf(tn.y))
		if sprite:
			sprite.flip_h = last_direction.x < 0

	_hit_timer = HIT_COOLDOWN
	current_target.interact(self)
	_play_lunge()
	_play_swing(to_t)
	shake_camera(2.1 if active_weapon_kind() == "fist" else 1.8, 0.09)
	_refresh_hint()


func _try_mouse_attack() -> void:
	# Nếu đang đứng cạnh đồng đội bị gục -> bấm chuột trái cứu ngay (kể cả khi đang cầm súng/cung!)
	if is_instance_valid(current_target) and current_target.is_in_group("player") and bool(current_target.get("is_downed")):
		_try_hit()
		return

	var aim := (get_global_mouse_position() - global_position)
	if aim.length() > 2.0:
		var n := aim.normalized()
		if absf(n.x) >= absf(n.y):
			last_direction = Vector2(signf(n.x), 0)
		else:
			last_direction = Vector2(0, signf(n.y))
		sprite.flip_h = last_direction.x < 0

	var gun_sel := GameState.selected_item()
	if GunDB.is_gun(gun_sel) and GameState.count(gun_sel) > 0:
		_fire_gun(gun_sel)
		return

	if GameState.selected_item() == "bow" and GameState.count("bow") > 0 and aim.length() > 4.0:
		_hit_timer = 0.34
		_shoot_arrow(aim.normalized())
		return

	if is_instance_valid(current_target) and current_target.has_method("interact"):
		_try_hit()
		return
	if _try_fish():
		return

	_hit_timer = HIT_COOLDOWN
	var has_any_spear := GameState.count("dino_spear") > 0 or GameState.count("spear") > 0
	if GameState.selected_item() == "spear" and has_any_spear and aim.length() > 4.0:
		_shoot_spear(aim.normalized())
	else:
		if active_weapon_kind() == "war_hammer":
			_hit_timer = 0.40
		_play_lunge()
		_play_swing(aim)
		if GameState.in_solo_arena:
			_try_solo_melee_hit(aim.normalized() if aim.length() > 1.0 else last_direction, active_weapon_kind())


func apply_pvp_knockback(impulse: Vector2) -> void:
	_pvp_knockback += impulse
	if sprite:
		sprite.modulate = Color(2.0, 1.25, 1.25)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.16)
	shake_camera(3.6, 0.14)


func _try_solo_melee_hit(dir: Vector2, wkind: String) -> void:
	var w := get_tree().get_first_node_in_group("world")
	if w == null:
		return
	var reach := 74.0 if wkind == "war_hammer" else (64.0 if wkind in ["iron_sword", "spear", "dino_spear"] else 56.0)
	var dmg := 28.0 if wkind == "war_hammer" else (20.0 if wkind == "iron_sword" else (18.0 if wkind in ["iron_axe", "spear", "dino_spear"] else (14.0 if wkind in ["axe", "pickaxe"] else 10.0)))
	var knock := 260.0 if wkind == "war_hammer" else 140.0
	var wlabel := "Búa Chiến Sắt" if wkind == "war_hammer" else ("Kiếm Sắt" if wkind == "iron_sword" else ("Rìu" if wkind in ["axe", "iron_axe"] else "Cận chiến"))
	var space := get_world_2d().direct_space_state
	var origin := global_position + Vector2(0, -10)

	# 1) Đập thùng gỗ chắn đạn trong Phòng Solo (Búa Chiến phá thùng cực nhanh!)
	var arena := get_tree().get_first_node_in_group("solo_arena")
	if arena and arena.has_method("damage_cover"):
		var q_cov := PhysicsRayQueryParameters2D.create(origin, origin + dir * reach, 1 | 8, [get_rid()])
		var h_cov := space.intersect_ray(q_cov)
		if not h_cov.is_empty():
			var c_obj: Object = h_cov["collider"]
			if c_obj is StaticBody2D and c_obj.has_meta("cover_id"):
				arena.damage_cover(int(c_obj.get_meta("cover_id")), dmg * 1.4, true)

	# 2) Đánh trúng đối thủ (người chơi kia trong LAN hoặc Đấu Sĩ Tập Luyện) nếu không bị tường/bao cát chắn
	var candidates: Array = []
	for p in get_tree().get_nodes_in_group("player"):
		if p != self and is_instance_valid(p):
			candidates.append(p)
	for b in get_tree().get_nodes_in_group("solo_bot"):
		if is_instance_valid(b):
			candidates.append(b)
	for tgt in candidates:
		var tnode := tgt as Node2D
		if tnode == null:
			continue
		var to_t := tnode.global_position - global_position
		var dist := to_t.length()
		if dist > reach or dist < 0.01:
			continue
		if dir.dot(to_t / dist) < 0.25 and dist > 26.0:
			continue
		# Kiểm tra vật cản (tường/bao cát/trụ đá) ở giữa -> núp sau tường sẽ không bị đập xuyên tường!
		var q_los := PhysicsRayQueryParameters2D.create(origin, tnode.global_position + Vector2(0, -10), 1 | 8, [get_rid()])
		if not space.intersect_ray(q_los).is_empty():
			continue
		if tnode.has_meta("is_solo_bot") and arena and arena.has_method("damage_practice_bot"):
			arena.damage_practice_bot(dmg, global_position, wlabel)
			VFX.spawn_hit_ring(get_parent(), tnode.global_position + Vector2(0, -12))
			VFX.spawn_floating_text(get_parent(), tnode.global_position + Vector2(0, -24), "-%d" % int(dmg), Color("ffd166"))
		elif w.has_method("pvp_damage_player"):
			w.pvp_damage_player(tnode, dmg, wlabel, global_position, knock)
			VFX.spawn_hit_ring(get_parent(), tnode.global_position + Vector2(0, -12))
			VFX.spawn_floating_text(get_parent(), tnode.global_position + Vector2(0, -24), "-%d" % int(dmg), Color("ffd166"))


func _shoot_arrow(dir: Vector2) -> void:
	if not GameState.remove_item("arrow", 1):
		GameState.message_requested.emit("Đã hết Mũi tên — mở C vót thêm tên (1 Gỗ + 1 Đá = 6 tên)!", Color("ffb84d"))
		return
	_bow_draw_t = 0.22
	_play_lunge()
	VFX.spawn_weapon_strike_fx(get_parent(), global_position + Vector2(0, -14), dir, "bow")
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_hit.wav"), global_position, 1.65, -7.0)
	_spawn_projectile("res://assets/item_arrow.png", dir, 360.0, 0.28, 5.5, dir.angle() + PI * 0.25)


func _shoot_spear(dir: Vector2) -> void:
	_play_lunge()
	_play_swing(dir)
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_hit.wav"), global_position, 1.35, -6.0)
	var use_dino := GameState.count("dino_spear") > 0
	var sp_tex := "res://assets/item_dino_spear.png" if use_dino else "res://assets/item_spear.png"
	var sp_dmg := 5.5 if use_dino else 3.5
	_spawn_projectile(sp_tex, dir, 250.0, 0.32, sp_dmg, dir.angle() + PI * 0.5)


func _spawn_projectile(tex_path: String, dir: Vector2, dist: float, dur: float, dmg: float, rot: float, visual_only: bool = false) -> void:
	if not visual_only:
		_net_fx("proj", [tex_path, 0.0, 0.0, dir.x, dir.y, dist, dur, rot])
	var proj := Area2D.new()
	proj.name = "PlayerProjectile"
	proj.collision_layer = 0
	proj.collision_mask = 0 if visual_only else ((1 | 2 | 4 | 8 | 16) if GameState.in_solo_arena else (4 | 16 | 1))
	proj.z_index = 8
	proj.global_position = global_position + Vector2(0, -10) + dir * 14.0

	var spr := Sprite2D.new()
	spr.texture = load(tex_path)
	var ps := 28.0 / float(maxi(28, spr.texture.get_height())) if spr.texture else 0.8
	spr.scale = Vector2(ps, ps)
	spr.rotation = rot
	proj.add_child(spr)

	# Vệt gió mảnh kéo sau mũi tên / ngọn giáo đang bay
	if not GameState.low_spec:
		var wake := Line2D.new()
		wake.width = 2.6
		wake.default_color = Color(0.92, 0.98, 1.0, 0.72)
		var wgrad := Gradient.new()
		wgrad.set_color(0, Color(0.92, 0.98, 1.0, 0.0))
		wgrad.set_color(1, Color(1.0, 1.0, 1.0, 0.82))
		wake.gradient = wgrad
		wake.points = PackedVector2Array([-dir * 22.0, Vector2.ZERO])
		proj.add_child(wake)

	var col := CollisionShape2D.new()
	var cs := CircleShape2D.new()
	cs.radius = 7.0
	col.shape = cs
	proj.add_child(col)

	get_parent().add_child(proj)

	var tw := proj.create_tween()
	tw.tween_property(proj, "global_position", proj.global_position + dir * dist, dur)
	tw.tween_callback(proj.queue_free)

	proj.body_entered.connect(func(body: Node) -> void:
		if not is_instance_valid(proj):
			return
		if body is Enemy and not body.is_dead():
			body.hurt(dmg, global_position)
			VFX.spawn_burst(get_parent(), proj.global_position, Color(0.85, 0.92, 1.0, 0.9), 6, 85.0, 0.75, 80.0)
			proj.queue_free()
		elif body is Animal and not body.is_dead() and not body.is_tamed():
			body.hurt(dmg * 3.2, global_position)
			VFX.spawn_burst(get_parent(), proj.global_position, Color(0.95, 0.55, 0.55, 0.9), 6, 80.0, 0.75, 100.0)
			proj.queue_free()
		elif GameState.in_solo_arena and body != self and (body.is_in_group("player") or body.has_meta("is_solo_bot")):
			var pvp_d := 22.0
			var arena_p := get_tree().get_first_node_in_group("solo_arena")
			var w_p := get_tree().get_first_node_in_group("world")
			if body.has_meta("is_solo_bot") and arena_p and arena_p.has_method("damage_practice_bot"):
				arena_p.damage_practice_bot(pvp_d, global_position, "Cung / Giáo")
			elif w_p and w_p.has_method("pvp_damage_player"):
				w_p.pvp_damage_player(body, pvp_d, "Cung / Giáo", global_position, 130.0)
			VFX.spawn_hit_ring(get_parent(), proj.global_position)
			VFX.spawn_floating_text(get_parent(), proj.global_position + Vector2(0, -10), "-%d" % int(pvp_d), Color("ffd166"))
			proj.queue_free()
		elif body is StaticBody2D:
			if GameState.in_solo_arena and body.has_meta("cover_id"):
				var arena_c := get_tree().get_first_node_in_group("solo_arena")
				if arena_c and arena_c.has_method("damage_cover"):
					arena_c.damage_cover(int(body.get_meta("cover_id")), 18.0, true)
			VFX.spawn_burst(get_parent(), proj.global_position, Color(0.85, 0.80, 0.70, 0.8), 4, 60.0, 0.65, 120.0)
			proj.queue_free()
	)


func _play_lunge() -> void:
	if _lunge_tween and _lunge_tween.is_valid():
		_lunge_tween.kill()
	var dir := Vector2(last_direction.x, last_direction.y * 0.6).normalized()
	var base_spr_pos := Vector2(0, -13) if is_riding() else Vector2.ZERO
	_lunge_tween = create_tween()
	_lunge_tween.tween_property(sprite, "position", base_spr_pos + dir * 6.0, 0.06)
	_lunge_tween.tween_property(sprite, "position", base_spr_pos, 0.12) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _refresh_torch_light() -> void:
	if not _torch_light:
		return
	var has_torch := GameState.count("torch") > 0
	var target_energy := 0.0
	if has_torch:
		target_energy = 0.85 if TimeManager.is_night else 0.35
	_torch_light.energy = lerpf(_torch_light.energy, target_energy, 0.12)
	_torch_light.enabled = _torch_light.energy > 0.02


func _exit_tree() -> void:
	if is_instance_valid(mounted_dino):
		mounted_dino.is_mounted = false


func _on_died() -> void:
	dismount()
	velocity = Vector2.ZERO
	anim_player.stop()
	if _tool_pivot:
		_tool_pivot.visible = false
	if _gun_pivot:
		_gun_pivot.visible = false
	_set_aim_cursor(false)
	EventBus.interact_hint_changed.emit("")
	if _downed_beacon:
		_downed_beacon.visible = GameState.is_lan_session()
	if sprite:
		if _death_tween and _death_tween.is_valid():
			_death_tween.kill()
		_death_tween = create_tween()
		_death_tween.tween_property(sprite, "modulate", Color(0.6, 0.35, 0.35), 0.4)
		_death_tween.parallel().tween_property(sprite, "rotation_degrees", 90.0, 0.5)
	set_physics_process(false)


func play_footstep_sfx() -> void:
	if velocity != Vector2.ZERO and sfx_footstep:
		var random_pitch := randf_range(0.9, 1.1)
		EventBus.play_sfx_2d.emit(sfx_footstep, global_position, random_pitch, -10.0)
	if velocity.length() > 15.0 and not GameState.low_spec and not is_riding():
		_step_side = -_step_side
		var zid := ZoneDB.zone_at_world_pos(global_position)
		var fp_col := Color(0.10, 0.12, 0.16, 0.18)
		var dust_col := Color(0.85, 0.80, 0.70, 0.45)
		match zid:
			"ice_age_map":
				fp_col = Color(0.32, 0.46, 0.62, 0.34)
				dust_col = Color(0.92, 0.96, 1.0, 0.65)
			"mangrove_map":
				fp_col = Color(0.12, 0.18, 0.14, 0.30)
				dust_col = Color(0.45, 0.56, 0.42, 0.50)
				if randf() < 0.35:
					VFX.spawn_water_ripple(get_parent(), global_position + Vector2(0, 2))
			"ruins_map":
				fp_col = Color(0.45, 0.35, 0.20, 0.28)
				dust_col = Color(0.92, 0.82, 0.58, 0.50)
			"mine_map":
				fp_col = Color(0.14, 0.16, 0.20, 0.22)
				dust_col = Color(0.68, 0.72, 0.78, 0.45)
		if _dust:
			_dust.color = dust_col
		VFX.spawn_footprint(get_parent(), global_position, last_direction, _step_side, fp_col)


# =============================================================================
# SÚNG: cầm tay, bắn tia (hitscan), giật, nạp đạn, vỏ đạn, hiệu ứng & âm thanh
# =============================================================================

func _build_gun_nodes() -> void:
	_gun_pivot = Node2D.new()
	_gun_pivot.name = "GunPivot"
	_gun_pivot.position = Vector2(0, -12)
	_gun_pivot.visible = false
	add_child(_gun_pivot)
	_gun_sprite = Sprite2D.new()
	_gun_sprite.name = "GunSprite"
	_gun_pivot.add_child(_gun_sprite)


func _equip_gun_visual(gid: String) -> bool:
	if not _gun_pivot:
		return false
	var path := "res://assets/gun_%s.png" % gid
	if not ResourceLoader.exists(path) or not GunDB.GUNS.has(gid):
		return false
	var tex := load(path) as Texture2D
	var g: Dictionary = GunDB.GUNS[gid]
	_gun_sprite.texture = tex
	_gun_sprite.scale = Vector2.ONE * float(g["scale"])
	_gun_sprite.offset = Vector2(tex.get_width() * 0.5 - float(g["grip_x"]), 0.0)
	_gun_id = gid
	_gun_pivot.visible = (not GameState.is_dead) if is_multiplayer_authority() else true
	GameState.gun_changed.emit()
	return true


func _unequip_gun_visual() -> void:
	if _gun_pivot:
		_gun_pivot.visible = false
	_gun_id = ""
	_set_aim_cursor(false)


func _set_aim_cursor(on: bool) -> void:
	if on == _cursor_aim_on:
		return
	if DisplayServer.get_name() == "headless" or not is_multiplayer_authority():
		_cursor_aim_on = on
		return
	_cursor_aim_on = on
	if on and ResourceLoader.exists("res://assets/ui_crosshair.png"):
		Input.set_custom_mouse_cursor(load("res://assets/ui_crosshair.png"), Input.CURSOR_ARROW, Vector2(16, 16))
	else:
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)


func _ui_modal_open() -> bool:
	if get_tree().paused:
		return true
	var w := get_tree().get_first_node_in_group("world")
	var hud := w.get_node_or_null("HUD") if w else null
	return hud != null and hud.has_method("is_modal_open") and bool(hud.call("is_modal_open"))


func _muzzle_local(g: Dictionary) -> Vector2:
	var tex := _gun_sprite.texture
	if tex == null:
		return Vector2(14, 0)
	var sc := float(g["scale"])
	var mx := (float(tex.get_width()) - 2.0 - float(g["grip_x"])) * sc
	var my := (float(g["barrel_y"]) - float(tex.get_height()) * 0.5) * sc
	if _gun_sprite.flip_v:
		my = -my
	return Vector2(mx, my)


func _muzzle_world(g: Dictionary) -> Vector2:
	return _gun_pivot.global_position + _muzzle_local(g).rotated(_gun_pivot.rotation)


func _update_gun(delta: float) -> void:
	if not is_physics_processing():
		return
	if multiplayer.has_multiplayer_peer() and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer) \
			and multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if not is_multiplayer_authority():
		return
	if _reload_t > 0.0:
		if GameState.selected_item() != _reload_gun or GameState.is_dead:
			_cancel_reload()
		else:
			_reload_t -= delta
			if _reload_t <= 0.0:
				_finish_reload()
	if not _gun_pivot or not _gun_pivot.visible or _gun_id == "":
		return
	var g: Dictionary = GunDB.GUNS.get(_gun_id, {})
	if g.is_empty():
		return
	# Hết đạn trong băng mà còn dự trữ -> tự nạp sau khi hết nhịp bắn
	if _reload_t <= 0.0 and _hit_timer <= 0.0 and GameState.gun_mag(_gun_id) <= 0 \
			and GameState.count(String(g["ammo"])) > 0:
		start_reload()
	var origin := _gun_pivot.global_position
	var aim := get_global_mouse_position() - origin
	if aim.length() < 1.0:
		aim = Vector2.LEFT if (sprite and sprite.flip_h) else Vector2.RIGHT
	var left := aim.x < 0.0
	_gun_pivot.rotation = aim.angle()
	# Gửi góc ngắm sang máy khác (~12 lần/giây, chỉ khi đổi hướng đáng kể)
	_aim_net_t -= delta
	if _aim_net_t <= 0.0 and absf(angle_difference(_last_aim_sent, _gun_pivot.rotation)) > 0.03:
		_aim_net_t = 0.08
		_last_aim_sent = _gun_pivot.rotation
		var w_aim := get_tree().get_first_node_in_group("world")
		if w_aim and w_aim.has_method("broadcast_aim"):
			w_aim.broadcast_aim(_last_aim_sent)
	_gun_sprite.flip_v = left
	_gun_pivot.z_index = -1 if aim.y < -absf(aim.x) * 1.3 else 1
	if sprite and not GameState.is_dead and not is_downed:
		sprite.flip_h = left
	_gun_kick = lerpf(_gun_kick, 0.0, clampf(delta * 15.0, 0.0, 1.0))
	_gun_sprite.position = Vector2(-_gun_kick, 0.0)
	var tilt := 0.0
	if _reload_t > 0.0:
		var frac := 1.0 - _reload_t / maxf(0.01, _reload_total)
		tilt = sin(frac * PI) * 0.62 * (1.0 if left else -1.0)
		_gun_sprite.position.y += sin(frac * PI * 6.0) * 0.5
	_gun_sprite.rotation = lerpf(_gun_sprite.rotation, tilt, clampf(delta * 14.0, 0.0, 1.0))
	_set_aim_cursor(not _ui_modal_open() and not GameState.is_dead)


func start_reload() -> void:
	var gid := GameState.selected_item()
	if not GunDB.is_gun(gid) or _reload_t > 0.0 or GameState.is_dead:
		return
	var g: Dictionary = GunDB.GUNS[gid]
	if GameState.gun_mag(gid) >= int(g["mag"]):
		return
	var ammo_id := String(g["ammo"])
	if GameState.count(ammo_id) <= 0:
		GameState.message_requested.emit("Hết %s — mua thêm ở Cửa Hàng Súng Đạn (Làng Bồ Câu)!" % ItemDB.item_name(ammo_id), Color("ff6b6b"))
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_gun_dry(), global_position, 1.0, -4.0)
		return
	_reload_gun = gid
	_reload_total = float(g["reload"])
	_reload_t = _reload_total
	GameState.gun_reloading = true
	GameState.gun_changed.emit()
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_gun_reload(gid), global_position, 1.0, -5.0)


func _finish_reload() -> void:
	var gid := _reload_gun
	_reload_t = 0.0
	_reload_gun = ""
	GameState.gun_reloading = false
	if GunDB.is_gun(gid) and GameState.count(gid) > 0:
		var g: Dictionary = GunDB.GUNS[gid]
		var ammo_id := String(g["ammo"])
		var need := int(g["mag"]) - GameState.gun_mag(gid)
		var take := mini(need, GameState.count(ammo_id))
		if take > 0:
			GameState.remove_item(ammo_id, take)
			GameState.gun_mags[gid] = GameState.gun_mag(gid) + take
	GameState.gun_changed.emit()


func _cancel_reload() -> void:
	_reload_t = 0.0
	_reload_gun = ""
	GameState.gun_reloading = false
	GameState.gun_changed.emit()


func _fire_gun(gid: String) -> void:
	if _ui_modal_open() or not _gun_pivot or not _gun_pivot.visible or _gun_id != gid:
		return
	var g: Dictionary = GunDB.GUNS[gid]
	if _reload_t > 0.0:
		return
	if not bool(g["auto"]) and not _semi_ready:
		return
	_semi_ready = false
	var mag := GameState.gun_mag(gid)
	if mag <= 0:
		_hit_timer = 0.28
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_gun_dry(), global_position, 1.0, -3.0)
		if GameState.count(String(g["ammo"])) > 0:
			start_reload()
		else:
			GameState.message_requested.emit("Hết %s — mua thêm ở Cửa Hàng Súng Đạn (Làng Bồ Câu)!" % ItemDB.item_name(String(g["ammo"])), Color("ff6b6b"))
		return

	GameState.gun_mags[gid] = mag - 1
	GameState.gun_changed.emit()
	_hit_timer = float(g["cooldown"])
	_gun_kick = float(g["kick"])

	var aim := get_global_mouse_position() - _gun_pivot.global_position
	if aim.length() < 1.0:
		aim = Vector2.LEFT if sprite.flip_h else Vector2.RIGHT
	var base_ang := aim.angle()
	var muzzle := _muzzle_world(g)
	var pellets := int(g["pellets"])
	var solid_hit_pos := Vector2.ZERO
	var any_solid := false
	var first_end := muzzle + Vector2.from_angle(base_ang) * float(g["range"])
	for i in pellets:
		var ang := base_ang + randf_range(-1.0, 1.0) * float(g["spread"])
		var res := _gun_trace(muzzle, Vector2.from_angle(ang), g, pellets == 1)
		if i == 0:
			first_end = res["end"]
		if String(res["kind"]) == "solid" and not any_solid:
			any_solid = true
			solid_hit_pos = res["end"]

	var w_net := get_tree().get_first_node_in_group("world")
	if w_net and w_net.has_method("broadcast_gun_shot"):
		w_net.broadcast_gun_shot(gid, muzzle, first_end)

	# Âm thanh nổ (to, thay đổi cao độ nhẹ), tiếng đạn găm, lên đạn pump
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_gun(gid), muzzle, randf_range(0.97, 1.04), -1.0)
	if any_solid:
		var tmr := get_tree().create_timer(clampf(muzzle.distance_to(solid_hit_pos) / 2600.0, 0.02, 0.3))
		tmr.timeout.connect(func() -> void:
			EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_bullet_impact(), solid_hit_pos, randf_range(0.9, 1.1), -9.0)
		)
	if bool(g.get("pump", false)) and mag - 1 > 0:
		var pump_t := get_tree().create_timer(minf(0.42, float(g["cooldown"]) * 0.45))
		pump_t.timeout.connect(func() -> void:
			if is_instance_valid(self):
				EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_gun_pump(), global_position, 1.0, -4.0)
				_eject_shell(Color("d9483b") if pellets > 1 else Color("e0b24a"), true)
		)
	elif not bool(g.get("pump", false)):
		_eject_shell(Color("e0b24a"), false)

	_spawn_muzzle_flash(g)
	shake_camera(float(g["recoil"]), 0.09)


## Bắn tia: trả về điểm kết thúc + loại va chạm. Tự bỏ qua nước, thú đã thuần, vật chết.
func _gun_trace(from_pos: Vector2, dir: Vector2, g: Dictionary, show_numbers: bool) -> Dictionary:
	var space := get_world_2d().direct_space_state
	var max_range := float(g["range"])
	var to_pos := from_pos + dir * max_range
	var dmg := float(g["damage"])
	var pierce_left := int(g["pierce"])
	var excl: Array[RID] = [get_rid()]
	var cursor := from_pos
	var end_pos := to_pos
	var kind := "none"
	var ray_mask := (1 | 2 | 4 | 8 | 16) if GameState.in_solo_arena else (1 | 4 | 8 | 16)
	for _i in 10:
		var q := PhysicsRayQueryParameters2D.create(cursor, to_pos, ray_mask, excl)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			end_pos = to_pos
			break
		var col: Object = hit["collider"]
		var pos: Vector2 = hit["position"]
		var rid: RID = hit["rid"]
		if col is TileMapLayer:
			excl.append(rid)          # mặt nước: đạn bay qua
			cursor = pos
			continue
		if GameState.in_solo_arena and col != self and col is Node and (col.is_in_group("player") or col.has_meta("is_solo_bot")):
			var pvp_dmg := dmg * 1.15
			var gun_name := String(g.get("name", "Súng"))
			var arena_g := get_tree().get_first_node_in_group("solo_arena")
			var w_g := get_tree().get_first_node_in_group("world")
			if col.has_meta("is_solo_bot") and arena_g and arena_g.has_method("damage_practice_bot"):
				arena_g.damage_practice_bot(pvp_dmg, global_position, gun_name)
			elif w_g and w_g.has_method("pvp_damage_player"):
				w_g.pvp_damage_player(col as Node2D, pvp_dmg, gun_name, global_position, 95.0)
			_gun_hit_fx(pos, true, pvp_dmg, show_numbers)
			kind = "flesh"
			end_pos = pos
			break
		if col is Enemy:
			var en := col as Enemy
			if en.is_dead():
				excl.append(rid)
				cursor = pos
				continue
			en.hurt(dmg, global_position)
			_gun_hit_fx(pos, true, dmg, show_numbers)
			kind = "flesh"
			pierce_left -= 1
			if pierce_left <= 0:
				end_pos = pos
				break
			excl.append(rid)
			cursor = pos
			continue
		if col is Animal:
			var an := col as Animal
			if an.is_dead() or an.is_tamed():
				excl.append(rid)
				cursor = pos
				continue
			an.hurt(dmg * 1.5, global_position)
			_gun_hit_fx(pos, true, dmg * 1.5, show_numbers)
			kind = "flesh"
			pierce_left -= 1
			if pierce_left <= 0:
				end_pos = pos
				break
			excl.append(rid)
			cursor = pos
			continue
		# Cây / đá / công trình / chỗ núp trong Phòng Solo
		if GameState.in_solo_arena and col is StaticBody2D and col.has_meta("cover_id"):
			var arena_sc := get_tree().get_first_node_in_group("solo_arena")
			if arena_sc and arena_sc.has_method("damage_cover"):
				arena_sc.damage_cover(int(col.get_meta("cover_id")), dmg, true)
		end_pos = pos
		kind = "solid"
		_gun_hit_fx(pos, false, 0.0, false)
		break
	_spawn_tracer(from_pos, end_pos, g)
	return {"end": end_pos, "kind": kind}


func _gun_hit_fx(pos: Vector2, flesh: bool, dmg: float, show_number: bool) -> void:
	var parent := get_parent()
	if parent == null or GameState.low_spec:
		return
	if flesh:
		VFX.spawn_burst(parent, pos, Color(0.85, 0.22, 0.22, 0.95), 6, 85.0, 0.8, 120.0)
		VFX.spawn_hit_ring(parent, pos)
		if show_number:
			VFX.spawn_floating_text(parent, pos + Vector2(0, -10), "-%d" % int(round(dmg)), Color("ffd166"))
	else:
		VFX.spawn_sparks(parent, pos, Color("ffd9a0"), 5)
		VFX.spawn_burst(parent, pos, Color(0.72, 0.64, 0.52, 0.8), 3, 45.0, 0.7, 90.0)


func _spawn_tracer(a: Vector2, b: Vector2, g: Dictionary) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var heavy := float(g["damage"]) >= 20.0
	var line := Line2D.new()
	line.top_level = true
	line.z_index = 12
	line.width = 2.4 if heavy else (1.0 if int(g["pellets"]) > 1 else 1.6)
	line.default_color = Color(1.0, 0.94, 0.7, 0.9)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.92, 0.6, 0.0))
	grad.set_color(1, Color(1.0, 0.97, 0.82, 0.95))
	line.gradient = grad
	line.points = PackedVector2Array([a, b])
	parent.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.14 if heavy else 0.07)
	tw.tween_callback(line.queue_free)


func _spawn_muzzle_flash(g: Dictionary) -> void:
	if GameState.low_spec or not _gun_pivot:
		return
	var mp := _muzzle_local(g)
	var big := 1.55 if int(g["pellets"]) > 1 else (1.25 if float(g["damage"]) >= 20.0 else 1.0)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var outer := Polygon2D.new()
	outer.polygon = PackedVector2Array([
		Vector2(-1, -3.2), Vector2(3, -1.8), Vector2(9, -2.6), Vector2(12, -0.6), Vector2(18, 0.0),
		Vector2(12, 0.6), Vector2(9, 2.6), Vector2(3, 1.8), Vector2(-1, 3.2), Vector2(1, 0)])
	outer.color = Color(1.0, 0.72, 0.28, 0.95)
	outer.material = mat
	outer.position = mp
	outer.scale = Vector2(big, big) * randf_range(0.85, 1.15)
	outer.z_index = 3
	_gun_pivot.add_child(outer)
	var inner := Polygon2D.new()
	inner.polygon = PackedVector2Array([
		Vector2(-1, -1.6), Vector2(4, -1.0), Vector2(10, 0.0), Vector2(4, 1.0), Vector2(-1, 1.6)])
	inner.color = Color(1.0, 0.97, 0.80, 1.0)
	inner.material = mat
	inner.position = mp
	inner.scale = Vector2(big, big)
	inner.z_index = 4
	_gun_pivot.add_child(inner)
	for f in [outer, inner]:
		var tw: Tween = f.create_tween()
		tw.tween_property(f, "modulate:a", 0.0, 0.065)
		tw.tween_callback(f.queue_free)
	# Ánh chớp đầu nòng chiếu sáng cảnh xung quanh (rõ nhất ban đêm)
	if _muzzle_light == null and ResourceLoader.exists("res://assets/light_soft.png"):
		_muzzle_light = PointLight2D.new()
		_muzzle_light.texture = load("res://assets/light_soft.png")
		_muzzle_light.color = Color(1.0, 0.78, 0.45)
		_muzzle_light.texture_scale = 1.35
		_muzzle_light.energy = 0.0
		add_child(_muzzle_light)
	if _muzzle_light:
		_muzzle_light.global_position = _muzzle_world(g)
		_muzzle_light.energy = 1.25 * big
		var lt := _muzzle_light.create_tween()
		lt.tween_property(_muzzle_light, "energy", 0.0, 0.09)
	# Khói thuốc súng mảnh tản lên từ đầu nòng
	var parent := get_parent()
	if parent != null:
		VFX.spawn_weapon_strike_fx(parent, _muzzle_world(g), Vector2.from_angle(_gun_pivot.rotation), "gun_blast")
		var smoke := CPUParticles2D.new()
		smoke.texture = VFX.get_pixel_texture()
		smoke.global_position = _muzzle_world(g)
		smoke.z_index = 12
		smoke.emitting = true
		smoke.one_shot = true
		smoke.explosiveness = 0.82
		smoke.amount = 6 if int(g["pellets"]) > 1 else 4
		smoke.lifetime = 0.46
		var fdir := Vector2.from_angle(_gun_pivot.rotation)
		smoke.direction = (fdir * 0.75 + Vector2(0, -0.55)).normalized()
		smoke.spread = 32.0
		smoke.gravity = Vector2(0, -24)
		smoke.initial_velocity_min = 14.0
		smoke.initial_velocity_max = 34.0
		smoke.scale_amount_min = 0.9
		smoke.scale_amount_max = 1.8 * big
		smoke.color = Color(0.86, 0.88, 0.92, 0.36)
		parent.add_child(smoke)
		smoke.finished.connect(smoke.queue_free)


## Vỏ đạn văng ra, rơi xuống đất kêu "tinh" nhẹ
func _eject_shell(shell_color: Color, big: bool) -> void:
	var parent := get_parent()
	if parent == null or GameState.low_spec or not _gun_pivot:
		return
	var spr := Sprite2D.new()
	spr.texture = VFX.get_pixel_texture()
	spr.top_level = true
	spr.z_index = 11
	spr.scale = Vector2(2.6, 1.5) if big else Vector2(1.8, 1.1)
	spr.modulate = shell_color
	var aim_v := Vector2.from_angle(_gun_pivot.rotation)
	var side := Vector2(-aim_v.y, aim_v.x)
	if side.y > 0.0:
		side = -side        # ưu tiên văng lên phía trên
	var start := _gun_pivot.global_position + aim_v * 5.0
	spr.global_position = start
	parent.add_child(spr)
	var apex := start + side * randf_range(7.0, 12.0) + Vector2(0, -9)
	var land := start + side * randf_range(12.0, 24.0) + Vector2(0, randf_range(10.0, 17.0))
	var rot_tw := spr.create_tween()
	rot_tw.tween_property(spr, "rotation", randf_range(-9.0, 9.0), 0.34)
	var tw := spr.create_tween()
	tw.tween_property(spr, "global_position", apex, 0.11).set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "global_position", land, 0.17).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		var now := Time.get_ticks_msec()
		if now - _last_tink_msec > 110 and randf() < 0.75:
			_last_tink_msec = now
			EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_shell_drop(), land, randf_range(0.9, 1.15), -13.0)
	)
	tw.tween_interval(0.5)
	tw.tween_property(spr, "modulate:a", 0.0, 0.7)
	tw.tween_callback(spr.queue_free)


var _last_tink_msec := 0
