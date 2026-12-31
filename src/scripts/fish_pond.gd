class_name FishPond
extends StaticBody2D

## Ao nuôi cá: thả 1 con cá tươi vào để tự sinh sôi thêm cá theo thời gian.

const MAX_FISH := 4
const BREED_TIME := 28.0
const TILE := 64.0

var fish_count := 0
var breed_timer := 0.0
var tile_pos := Vector2i.ZERO

var _sprite: Sprite2D
var _fish_dots: Array[Sprite2D] = []
var _t := 0.0


func _ready() -> void:
	add_to_group("structure")
	add_to_group("fish_pond")
	collision_layer = 8
	collision_mask = 0
	_build_visual()
	_build_collision()
	_refresh_visual()


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(58, 16), Vector2(0, 5))

	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c_out := Color("181425")
	var c_wood_d := Color("5a381d")
	var c_wood := Color("8b5a30")
	var c_wood_hi := Color("b07a47")
	var c_stone_d := Color("4f5663")
	var c_stone := Color("7d8694")
	var c_stone_hi := Color("a8b1bf")
	var c_w_deep := Color("1b4f78")
	var c_w_mid := Color("2872a8")
	var c_w_hi := Color("3f95cc")
	var c_w_spec := Color("8ad6ff")

	# Khung hồ gỗ 58x50 (x:3..60, y:7..56)
	for x in range(3, 61):
		for y in range(7, 57):
			var outer := (x == 3 or x == 60 or y == 7 or y == 56)
			if outer:
				img.set_pixel(x, y, c_out)
				continue
			var rim := (x < 9 or x >= 55 or y < 13 or y >= 51)
			if rim:
				var col := c_wood
				if y == 8 or x == 4:
					col = c_wood_hi
				elif y == 12 or y == 55 or x == 8 or x == 59:
					col = c_wood_d
				elif (x % 12 == 0 and (y < 13 or y >= 51)) or (y % 12 == 0 and (x < 9 or x >= 55)):
					col = c_wood_d
				img.set_pixel(x, y, col)
			else:
				# Lòng nước phân tầng chiều sâu từ viền vào giữa
				var dx := mini(x - 9, 54 - x)
				var dy := mini(y - 13, 50 - y)
				var edge := mini(dx, dy)
				var wcol := c_w_deep if edge <= 3 else (c_w_mid if edge <= 8 else c_w_hi)
				if edge == 0:
					wcol = Color("133857")
				img.set_pixel(x, y, wcol)

	# 4 trụ đá góc hồ tạo điểm nhấn kiến trúc
	for corner: Vector2i in [Vector2i(3, 7), Vector2i(54, 7), Vector2i(3, 50), Vector2i(54, 50)]:
		for dx in 7:
			for dy in 7:
				var px: int = corner.x + dx
				var py: int = corner.y + dy
				var b := (dx == 0 or dx == 6 or dy == 0 or dy == 6)
				var col := c_out if b else (c_stone_hi if (dx <= 2 and dy <= 2) else (c_stone_d if (dx == 5 or dy == 5) else c_stone))
				img.set_pixel(px, py, col)

	# 2 lá súng xanh + nụ sen hồng nhỏ ở góc hồ
	for pad in [[16, 20, 4], [47, 44, 4]]:
		var cx: int = pad[0]
		var cy: int = pad[1]
		var r: int = pad[2]
		for x in range(cx - r, cx + r + 1):
			for y in range(cy - r, cy + r + 1):
				var d2 := (x - cx) * (x - cx) + (y - cy) * (y - cy)
				if d2 <= r * r and not (x > cx and absi(y - cy) <= 1):
					img.set_pixel(x, y, Color("2e6e3e") if d2 > (r - 1) * (r - 1) else Color("4fa85a"))
	# Nụ hoa sen hồng trên lá súng góc trên-trái
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			img.set_pixel(15 + dx, 19 + dy, Color("f78fb3") if (dx == 0 and dy == 0) else Color("e05688"))

	# Gợn sáng lấp lánh trên mặt nước
	for seg in [[24, 21, 34], [18, 34, 27], [34, 30, 46], [26, 43, 38]]:
		for x in range(seg[0], seg[2]):
			img.set_pixel(x, seg[1], c_w_spec)

	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	add_child(_sprite)

	var fish_tex := ItemDB.item_icon("fish")
	for i in MAX_FISH:
		var f := Sprite2D.new()
		f.texture = fish_tex
		f.scale = Vector2(0.32, 0.32)
		f.visible = false
		add_child(f)
		_fish_dots.append(f)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 8.0, TILE - 14.0)
	shape.shape = rect
	add_child(shape)


func _process(delta: float) -> void:
	if fish_count > 0 and not GameState.low_spec:
		_t += delta
		for i in fish_count:
			var f := _fish_dots[i]
			var ang := _t * (1.2 + i * 0.25) + i * 1.5
			f.position = Vector2(cos(ang) * 12.0, sin(ang * 1.3) * 8.0)
			f.flip_h = sin(ang) > 0.0

	if not GameState.active or fish_count <= 0 or fish_count >= MAX_FISH:
		return
	breed_timer += delta
	if breed_timer >= BREED_TIME:
		breed_timer = 0.0
		fish_count += 1
		_refresh_visual()
		_sync_state()
		GameState.message_requested.emit("Ao cá đã sinh thêm 1 con cá (%d/%d)." % [fish_count, MAX_FISH], Color("78c8f5"))


func _refresh_visual() -> void:
	for i in _fish_dots.size():
		_fish_dots[i].visible = i < fish_count


func get_prompt() -> String:
	if fish_count == 0:
		if GameState.count("fish") > 0:
			return "E — Thả 1 cá tươi vào ao nuôi"
		return "Ao cá trống (câu cá bằng Cần câu rồi thả vào)"
	if fish_count > 1:
		return "E — Thu hoạch 1 cá (%d/%d)" % [fish_count, MAX_FISH]
	return "Ao cá đang nuôi (1/%d · sắp sinh thêm)" % MAX_FISH


func interact(_player: Node2D) -> void:
	if fish_count == 0:
		if GameState.remove_item("fish", 1):
			fish_count = 1
			breed_timer = 0.0
			_refresh_visual()
			_sync_state()
			EventBus.play_sfx_2d.emit(load("res://assets/sfx_pickup.wav"), global_position, 0.9, -4.0)
			GameState.message_requested.emit("Đã thả cá giống vào ao.", Color("78c8f5"))
		else:
			GameState.message_requested.emit("Cần 1 Cá tươi để thả giống.", Color("ffb84d"))
		return

	if fish_count > 1:
		fish_count -= 1
		_refresh_visual()
		_sync_state()
		GameState.add_item("fish", 1)
		VFX.spawn_floating_text(get_parent(), global_position, "+1 Cá tươi", Color("78c8f5"))
		EventBus.play_sfx_2d.emit(load("res://assets/sfx_pickup.wav"), global_position, 1.1, -4.0)
	else:
		GameState.message_requested.emit("Cần giữ lại ít nhất 1 con cá để tiếp tục sinh sản.", Color("ffb84d"))


func get_save_data() -> Dictionary:
	return {
		"type": "fish_pond",
		"x": global_position.x,
		"y": global_position.y,
		"fish_count": fish_count,
		"breed_timer": breed_timer,
		"tile": [tile_pos.x, tile_pos.y],
	}


func _sync_state() -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("sync_structure_state"):
		world.sync_structure_state(tile_pos, get_net_state())


func get_net_state() -> Dictionary:
	return {"fish_count": fish_count, "breed_timer": breed_timer}


func apply_net_state(data: Dictionary) -> void:
	restore(data)


func restore(data: Dictionary) -> void:
	fish_count = clampi(int(data.get("fish_count", 0)), 0, MAX_FISH)
	breed_timer = float(data.get("breed_timer", 0.0))
	_refresh_visual()
