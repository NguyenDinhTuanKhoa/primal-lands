class_name Chest
extends StaticBody2D

## Rương gỗ cất đồ trong nhà kiểu Minecraft: lưu toàn bộ vật phẩm gửi vào qua file save.

const TILE := 64.0

var items := {}          # id -> số lượng
var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("structure")
	add_to_group("chest")
	collision_layer = 8
	collision_mask = 0
	_build_visual()
	_build_collision()


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(48, 15), Vector2(0, 4))

	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c_out := Color("181425")
	var c_wood_d := Color("59381c")
	var c_wood := Color("946234")
	var c_wood_hi := Color("bc8650")
	var c_lid_hi := Color("d19d66")
	var c_iron_d := Color("2e333d")
	var c_iron := Color("4c5463")
	var c_iron_hi := Color("788294")
	var c_gold := Color("ffd166")
	var c_gold_d := Color("b58328")

	# Thân & nắp rương gỗ (x:9..54, y:14..54)
	for x in range(9, 55):
		for y in range(14, 55):
			# Bo nhẹ 2 góc trên của nắp rương
			if y == 14 and (x <= 10 or x >= 53):
				continue
			var outer := (x == 9 or x == 54 or y == 14 or y == 54 or (y == 15 and (x == 10 or x == 53)))
			if outer:
				img.set_pixel(x, y, c_out)
				continue
			if y < 30:
				# Nắp rương vòm sáng phía trên
				var col := c_wood_hi
				if y <= 17:
					col = c_lid_hi
				elif y == 22 or y == 29:
					col = c_wood_d
				elif x <= 11 or x >= 52:
					col = c_wood_d
				img.set_pixel(x, y, col)
			elif y == 30 or y == 31:
				# Khe nắp tối tạo chiều sâu
				img.set_pixel(x, y, c_out if y == 30 else c_wood_d)
			else:
				# Thân rương chia 3 nan ngang
				var col := c_wood
				if y == 32:
					col = c_wood_hi
				elif y == 39 or y == 46 or y >= 52 or x <= 11 or x >= 52:
					col = c_wood_d
				img.set_pixel(x, y, col)

	# 2 đai sắt dọc + đinh tán sáng
	for bx in [16, 44]:
		for x in range(bx, bx + 4):
			for y in range(15, 54):
				var col := c_iron_d if (x == bx or x == bx + 3 or y == 30) else (c_iron_hi if x == bx + 1 else c_iron)
				img.set_pixel(x, y, col)
		for ry in [19, 26, 36, 49]:
			img.set_pixel(bx + 1, ry, Color("b4becf"))

	# Ổ khóa đồng vàng chính giữa
	for x in range(28, 36):
		for y in range(27, 38):
			var b := (x == 28 or x == 35 or y == 27 or y == 37)
			var col := c_out if b else (c_gold_d if (y >= 35 or x == 34) else c_gold)
			img.set_pixel(x, y, col)
	# Lỗ khóa đen
	img.set_pixel(31, 31, c_out)
	img.set_pixel(32, 31, c_out)
	img.set_pixel(31, 32, c_out)
	img.set_pixel(32, 32, c_out)
	img.set_pixel(31, 33, c_out)
	img.set_pixel(32, 33, c_out)

	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.offset = Vector2(0, -8)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 2.0)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 16.0, TILE - 18.0)
	shape.shape = rect
	add_child(shape)


func total_stored() -> int:
	var s := 0
	for k in items.keys():
		s += int(items[k])
	return s


func deposit(id: String, amount: int = 1) -> bool:
	if not GameState.remove_item(id, amount):
		return false
	items[id] = int(items.get(id, 0)) + amount
	_broadcast_items()
	return true


func withdraw(id: String, amount: int = 1) -> bool:
	var have := int(items.get(id, 0))
	if have < amount:
		return false
	if have == amount:
		items.erase(id)
	else:
		items[id] = have - amount
	GameState.add_item(id, amount)
	_broadcast_items()
	return true


func _broadcast_items() -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("sync_chest_items"):
		world.sync_chest_items(tile_pos, items)


func set_items_remote(new_items: Dictionary) -> void:
	items = new_items.duplicate()
	GameState.inventory_changed.emit()


func dump_all_to_player() -> void:
	for id in items.keys():
		var n := int(items[id])
		if n > 0:
			GameState.add_item(String(id), n)
	items.clear()


func get_prompt() -> String:
	return "E / Chuột phải — Mở rương gỗ (%d món)" % total_stored()


func interact(_player: Node2D) -> void:
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_door(true), global_position, 1.15, -5.0)
	EventBus.request_open_chest.emit(self)


func get_save_data() -> Dictionary:
	return {
		"type": "chest",
		"x": global_position.x,
		"y": global_position.y,
		"items": items.duplicate(),
		"tile": [tile_pos.x, tile_pos.y],
	}


func restore(data: Dictionary) -> void:
	var raw: Dictionary = data.get("items", {})
	items = SaveGame.inventory_from_json(raw)
