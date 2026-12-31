class_name Bed
extends StaticBody2D

## Giường gỗ: đặt trong nhà để ngủ qua đêm (khi không có bóng đêm ở sát bên) và hồi máu.

const TILE := 64.0
const SAFE_ENEMY_DIST := 180.0
const HEAL_AMOUNT := 25.0

var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("structure")
	add_to_group("bed")
	collision_layer = 8
	collision_mask = 0
	_build_visual()
	_build_collision()


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(54, 16), Vector2(0, 5))

	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c_out := Color("181425")
	var c_wood_d := Color("52341a")
	var c_wood := Color("82542b")
	var c_wood_hi := Color("aa7442")
	var c_pil_hi := Color("f7f3eb")
	var c_pil := Color("e6dfd2")
	var c_pil_sh := Color("bfb6a8")
	var c_red_hi := Color("e86f6f")
	var c_red := Color("c94444")
	var c_red_d := Color("962c2c")

	# Thành đầu giường & khung giường gỗ (x:8..55, y:10..56)
	for x in range(8, 56):
		for y in range(10, 57):
			var outer := (x == 8 or x == 55 or y == 10 or y == 56)
			if outer:
				img.set_pixel(x, y, c_out)
				continue
			if y < 17:
				# Đầu giường gỗ chạm khắc có gờ sáng
				var col := c_wood_hi if y <= 12 else (c_wood_d if (y == 16 or x <= 11 or x >= 52) else c_wood)
				img.set_pixel(x, y, col)
			elif y >= 51:
				# Thành cuối giường
				var col := c_wood_hi if y == 51 else (c_wood_d if (y == 55 or x <= 11 or x >= 52) else c_wood)
				img.set_pixel(x, y, col)
			elif x < 12 or x >= 52:
				img.set_pixel(x, y, c_wood_d if (x == 11 or x == 52) else c_wood)
			elif y < 30:
				# Vùng ga & gối đầu giường
				if x >= 15 and x <= 48 and y >= 18 and y <= 28:
					var pb := (x == 15 or x == 48 or y == 18 or y == 28)
					var col := c_pil_sh if pb else (c_pil_hi if y <= 21 else c_pil)
					img.set_pixel(x, y, col)
				else:
					img.set_pixel(x, y, Color("dcd4c6"))
			else:
				# Chăn bông đỏ có nếp gấp sáng ở mép trên & đường chỉ khâu
				var col := c_red
				if y <= 33:
					col = c_red_hi
				elif y == 34:
					col = c_red_d
				elif y >= 48:
					col = c_red_d
				elif (x % 8 == 0 and y % 4 == 0) or (y == 41 and (x % 2 == 0)):
					col = c_red_d
				img.set_pixel(x, y, col)

	# 4 trụ góc giường nhô rõ khối
	for post: Vector2i in [Vector2i(8, 9), Vector2i(51, 9), Vector2i(8, 52), Vector2i(51, 52)]:
		for dx in 5:
			for dy in 5:
				var px: int = clampi(post.x + dx, 0, 63)
				var py: int = clampi(post.y + dy, 0, 63)
				var b := (dx == 0 or dx == 4 or dy == 0 or dy == 4)
				img.set_pixel(px, py, c_out if b else (c_wood_hi if (dx == 1 and dy == 1) else c_wood))

	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.offset = Vector2(0, -6)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 2.0)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 12.0, TILE - 16.0)
	shape.shape = rect
	add_child(shape)


func _enemy_too_close() -> bool:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not e.is_dead():
			if global_position.distance_to(e.global_position) < SAFE_ENEMY_DIST:
				return true
	return false


func get_prompt() -> String:
	if not TimeManager.is_night:
		return "Giường gỗ (chỉ ngủ được khi trời tối)"
	if _enemy_too_close():
		return "Không thể ngủ — có Bóng đêm ở gần!"
	return "E — Ngủ qua đêm đến bình minh (+%d máu)" % int(HEAL_AMOUNT)


func interact(_player: Node2D) -> void:
	if not TimeManager.is_night:
		GameState.message_requested.emit("Trời còn sáng, hãy để dành đêm mới ngủ.", Color("ffb84d"))
		return
	if _enemy_too_close():
		GameState.message_requested.emit("Có Bóng đêm quanh đây, không thể ngủ!", Color("ff6b6b"))
		return

	# Qua đêm an toàn -> bình minh ngày mới
	TimeManager.time_in_day = 0.0
	TimeManager.is_night = false
	TimeManager.day += 1
	TimeManager.phase_changed.emit(false)
	TimeManager.new_day_started.emit(TimeManager.day)

	GameState.health = minf(GameState.MAX_HEALTH, GameState.health + HEAL_AMOUNT)
	GameState.warmth = GameState.MAX_WARMTH
	GameState.stats_changed.emit()
	EventBus.play_sfx.emit(load("res://assets/sfx_ui.wav"), 0.85, -4.0)
	GameState.message_requested.emit("Bình minh ngày %d! Bạn đã ngủ ngon và hồi +%d máu." % [TimeManager.day, int(HEAL_AMOUNT)], Color("8ee88e"))


func get_save_data() -> Dictionary:
	return {
		"type": "bed",
		"x": global_position.x,
		"y": global_position.y,
		"tile": [tile_pos.x, tile_pos.y],
	}


func restore(_data: Dictionary) -> void:
	pass
