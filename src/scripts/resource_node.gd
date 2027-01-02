class_name ResourceNode
extends StaticBody2D

## Tài nguyên khai thác được (cây, đá, bụi quả).
## Bị đánh nhiều lần thì vỡ, rơi vật phẩm, và ghi nhớ ô tile đã cạn.

@export var item_id := "wood"
@export var max_hits := 4
@export var drop_amount := 2
@export var display_name := "Cây"
@export var hit_sound := "res://assets/sfx_chop.wav"
@export var stump_texture: Texture2D      # dùng cho cây: đổi sang gốc cây khi bị chặt
@export var leafy := true                  # cây/bụi thì rung mạnh hơn
@export var bonus_item := ""               # vật phẩm rơi thêm (bụi quả -> hạt giống)
@export var bonus_chance := 0.0            # 0..1
@export var bonus_amount := 1
@export var requires_pickaxe := false      # quặng sắt cần Cuốc chim mới khai thác được
@export var harvest_fruit_id := ""         # cây ăn quả: hái quả trước, mọc lại mỗi ngày mới
@export var harvest_fruit_amount := 2
@export var picked_texture: Texture2D

const WIND_SHADER := preload("res://shaders/wind_sway.gdshader")

var hits_left := 0
var depleted := false
var has_fruit := false
var _full_texture: Texture2D
var tile_pos := Vector2i.ZERO

var _sprite: Sprite2D
var _shape: CollisionShape2D
var _tween: Tween
var _drop_shadow: Sprite2D
var _sun_shadow: Sprite2D
var _base_tuft: Sprite2D

# Dùng chung 4 bản ShaderMaterial tĩnh cho toàn bộ rừng -> Godot gom hàng trăm cây vào 4 draw call thay vì 200 draw call!
static var _wind_mats_wood: Array[ShaderMaterial] = []
static var _wind_mats_bush: Array[ShaderMaterial] = []


static func update_shared_wind_lighting(sun_dir: Vector2, sun_warmth: float, wetness: float) -> void:
	for m: ShaderMaterial in _wind_mats_wood:
		m.set_shader_parameter("sun_dir", sun_dir)
		m.set_shader_parameter("sun_warmth", sun_warmth)
		m.set_shader_parameter("wetness", wetness)
	for m: ShaderMaterial in _wind_mats_bush:
		m.set_shader_parameter("sun_dir", sun_dir)
		m.set_shader_parameter("sun_warmth", sun_warmth)
		m.set_shader_parameter("wetness", wetness)


static func _shared_wind_mat(is_tree: bool, idx: int) -> ShaderMaterial:
	var pool := _wind_mats_wood if is_tree else _wind_mats_bush
	if pool.is_empty():
		for i in 4:
			var m := ShaderMaterial.new()
			m.shader = WIND_SHADER
			m.set_shader_parameter("phase", float(i) * (TAU / 4.0))
			m.set_shader_parameter("strength", 2.4 if is_tree else 1.5)
			pool.append(m)
	return pool[posmod(idx, 4)]


func _ready() -> void:
	hits_left = max_hits
	_sprite = get_node_or_null("Sprite2D")
	_shape = get_node_or_null("CollisionShape2D")
	if _sprite:
		_full_texture = _sprite.texture
	if harvest_fruit_id != "":
		has_fruit = true
		TimeManager.new_day_started.connect(_on_new_day_regrow)
	# Tạo độ lệch/lật cố định theo tọa độ ô để 2 máy chơi LAN thấy từng cây/đá giống hệt nhau
	if _sprite:
		var h := absf(sin(tile_pos.x * 19.31 + tile_pos.y * 73.17) * 43758.5453)
		var frac := h - floorf(h)
		_sprite.flip_h = frac < 0.5
		_sprite.position.x += (frac - 0.5) * 6.0
		if leafy and not GameState.low_spec:
			_sprite.material = _shared_wind_mat(item_id == "wood", tile_pos.x * 3 + tile_pos.y)
	if not GameState.low_spec:
		_drop_shadow = VFX.add_drop_shadow(self, Vector2(44, 18) if item_id == "wood" else Vector2(32, 14), Vector2(0, 3))
		# Cụm cỏ/rêu ôm gốc cây & chân đá để xoá đường cắt cứng với mặt nền (trừ Kỷ Băng Hà & Mỏ đá)
		var zid := ZoneDB.zone_at_tile(tile_pos)
		if zid != "ice_age_map" and zid != "mine_map" and (item_id == "wood" or item_id == "stone"):
			_base_tuft = Sprite2D.new()
			_base_tuft.name = "BaseTuft"
			_base_tuft.texture = VFX.get_base_tuft_texture()
			_base_tuft.position = Vector2(0, 1)
			_base_tuft.scale = Vector2(1.05, 1.0) if item_id == "wood" else Vector2(0.88, 0.9)
			_base_tuft.modulate = Color(1, 1, 1, 0.85)
			add_child(_base_tuft)
	if _sprite:
		var sw_idx := (tile_pos.x * 3 + tile_pos.y) if leafy else -1
		var sw_amp := (2.4 if item_id == "wood" else 1.5) if leafy else 0.0
		_sun_shadow = VFX.attach_sun_shadow(self, _sprite, 3.0, sw_idx, sw_amp)
	GameState.low_spec_changed.connect(_on_low_spec_changed)


func _on_low_spec_changed(enabled: bool) -> void:
	if _sun_shadow:
		_sun_shadow.visible = not enabled and (_sprite != null and _sprite.visible)
	if _drop_shadow:
		_drop_shadow.visible = not enabled
	if _base_tuft:
		_base_tuft.visible = (not enabled) and (not depleted)


func hit(damage: int, from_position: Vector2) -> void:
	if depleted:
		return

	hits_left -= damage
	_play_hit_feedback(from_position)

	if hits_left <= 0:
		_deplete()
	else:
		var w := get_tree().get_first_node_in_group("world")
		if w and w.has_method("notify_resource_hit"):
			w.notify_resource_hit(tile_pos, hits_left, from_position)


## Máy khác vừa đánh nhưng chưa cạn -> rung, rơi lá, đồng bộ số nhát còn lại
func apply_hit_remote(new_hits: int, from_position: Vector2) -> void:
	if depleted:
		return
	hits_left = mini(hits_left, new_hits)
	_play_hit_feedback(from_position)


## Máy khác đã chặt/đập cạn: cây thành gốc cây y hệt, đá/bụi mờ dần
func apply_depleted_remote() -> void:
	if depleted:
		return
	depleted = true
	hits_left = 0
	remove_from_group("interactable")
	if stump_texture and _sprite:
		_sprite.texture = stump_texture
		_sprite.material = null
		_sprite.flip_h = false
		_sprite.position = Vector2.ZERO
		_sprite.offset = Vector2(0, -14)
		if _sun_shadow:
			VFX.set_sun_shadow_static(_sun_shadow)
			VFX.sync_sun_shadow(_sun_shadow, _sprite)
		if _base_tuft:
			_base_tuft.visible = false
		VFX.spawn_burst(get_parent(), global_position + Vector2(0, -4), Color(0.62, 0.50, 0.36, 0.65), 8, 55.0, 0.9, 90.0)
		if _shape:
			_shape.set_deferred("disabled", true)
		return
	if _shape:
		_shape.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)


func _play_hit_feedback(from_position: Vector2) -> void:
	if hit_sound != "" and ResourceLoader.exists(hit_sound):
		EventBus.play_sfx_2d.emit(load(hit_sound), global_position, randf_range(0.9, 1.15), -2.0)

	if not _sprite:
		return

	var dir := (global_position - from_position).normalized()
	var strength := 4.0 if leafy else 2.0

	var chip_color := Color("8d633b")
	if item_id == "stone" or item_id == "iron_ore":
		chip_color = Color("c77b48") if item_id == "iron_ore" else Color("9a9aa4")
	elif item_id == "berry" or item_id == "mushroom" or item_id == "seed":
		chip_color = Color("4a9b4e")
	VFX.spawn_burst(get_parent(), global_position + Vector2(0, -16), chip_color, 6, 75.0, 0.75, 190.0)
	if leafy:
		var lcol := Color("ff9ebb") if display_name.find("anh đào") != -1 else (Color("f5c542") if display_name.find("bạch dương") != -1 else (Color("9be3f5") if display_name.find("Tuyết") != -1 or display_name.find("tuyết") != -1 else (Color("3e8554") if display_name.find("Đước") != -1 else Color("52b788"))))
		VFX.spawn_falling_leaves(get_parent(), global_position + Vector2(0, -34 if item_id == "wood" else -16), lcol, 5 if item_id == "wood" else 3)
	elif item_id in ["stone", "iron_ore", "ice_crystal"]:
		var scol := Color("a8ecff") if item_id == "ice_crystal" else Color("ffd166")
		VFX.spawn_sparks(get_parent(), global_position + Vector2(0, -14), scol, 7)

	if _tween and _tween.is_valid():
		_tween.kill()
	_sprite.position = Vector2.ZERO
	_tween = create_tween()
	_tween.tween_property(_sprite, "position", dir * strength, 0.05)
	_tween.tween_property(_sprite, "position", Vector2.ZERO, 0.14) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _deplete() -> void:
	depleted = true
	remove_from_group("interactable")
	if item_id == "wood":
		GameState.trees_chopped += 1
	elif item_id in ["stone", "iron_ore", "ice_crystal"]:
		GameState.stones_mined += 1

	# báo cho hệ thống sinh thế giới biết ô này đã cạn (để không sinh lại)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("notify_depleted"):
		world.notify_depleted(tile_pos)
	else:
		get_tree().call_group("world_generation", "mark_depleted", tile_pos)

	# rơi vật phẩm
	get_tree().call_group("world", "spawn_pickup", item_id, drop_amount, global_position + Vector2(0, -6))

	# rơi thêm (hạt giống từ bụi quả) — để người chơi có đường vào nghề trồng trọt
	if bonus_item != "" and randf() < bonus_chance:
		get_tree().call_group("world", "spawn_pickup", bonus_item, bonus_amount,
			global_position + Vector2(14, -10))

	if stump_texture and _sprite:
		_sprite.texture = stump_texture
		_sprite.material = null
		_sprite.flip_h = false
		_sprite.position = Vector2.ZERO
		_sprite.offset = Vector2(0, -14)
		if _sun_shadow:
			VFX.set_sun_shadow_static(_sun_shadow)
			VFX.sync_sun_shadow(_sun_shadow, _sprite)
		VFX.spawn_burst(get_parent(), global_position + Vector2(0, -4), Color(0.62, 0.50, 0.36, 0.65), 8, 55.0, 0.9, 90.0)
		if _shape:
			_shape.set_deferred("disabled", true)
		return

	# đá / bụi: mờ dần rồi biến mất
	if _shape:
		_shape.set_deferred("disabled", true)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)


func set_highlight(on: bool) -> void:
	if depleted:
		return
	modulate = Color(1.35, 1.35, 1.1) if on else Color.WHITE


func apply_fruit_picked_remote() -> void:
	if harvest_fruit_id == "":
		return
	has_fruit = false
	if _sprite and picked_texture:
		_sprite.texture = picked_texture


func _on_new_day_regrow(_day: int) -> void:
	if depleted or harvest_fruit_id == "" or has_fruit:
		return
	has_fruit = true
	if _sprite and _full_texture:
		_sprite.texture = _full_texture


## Câu gợi ý hiện trên HUD khi đứng gần tài nguyên.
func get_prompt() -> String:
	if depleted:
		return ""
	if requires_pickaxe and GameState.count("pickaxe") <= 0:
		return "%s   ·   cần Cuốc chim đá (C)" % display_name
	if harvest_fruit_id != "" and has_fruit:
		return "E — Hái %s từ %s" % [ItemDB.item_name(harvest_fruit_id), display_name]
	var verb := "Khai thác"
	match item_id:
		"wood":
			verb = "Chặt"
		"stone", "iron_ore":
			verb = "Đập"
		"berry", "mushroom", "seed":
			verb = "Hái"
	var swings := int(ceil(float(hits_left) / float(_damage())))
	return "E — %s %s   ·   %d nhát nữa" % [verb, display_name, swings]


## Giao diện chung cho mọi thứ bấm E được.
func interact(player: Node2D) -> void:
	if depleted:
		return
	if requires_pickaxe and GameState.count("pickaxe") <= 0:
		EventBus.play_sfx_2d.emit(load("res://assets/sfx_hit.wav"), global_position, 0.75, -4.0)
		GameState.message_requested.emit("Đá quá cứng — cần chế Cuốc chim đá (C)!", Color("ffb84d"))
		return
	if harvest_fruit_id != "" and has_fruit:
		has_fruit = false
		if _sprite and picked_texture:
			_sprite.texture = picked_texture
		_play_hit_feedback(player.global_position)
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_method("notify_fruit_picked"):
			world.notify_fruit_picked(tile_pos)
		get_tree().call_group("world", "spawn_pickup", harvest_fruit_id, harvest_fruit_amount, global_position + Vector2(0, -10))
		EventBus.play_sfx_2d.emit(load("res://assets/sfx_pickup.wav"), global_position, 1.1, -5.0)
		return
	hit(_damage(), player.global_position)


func _damage() -> int:
	if item_id == "stone" or item_id == "iron_ore":
		return 3 if GameState.count("pickaxe") > 0 else 1
	if item_id == "wood":
		if GameState.count("iron_axe") > 0:
			return 4
		return 2 if GameState.has_axe() else 1
	return 2 if GameState.has_axe() else 1
