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
	VFX.add_drop_shadow(self, Vector2(46, 14), Vector2(0, 3))

	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in range(10, 54):
		for y in range(16, 54):
			var b := (x < 13 or x >= 51 or y < 19 or y >= 51 or y == 30 or y == 31)
			img.set_pixel(x, y, Color("4e3219") if b else Color("a8723e"))
	# Nắp sáng hơn
	for x in range(13, 51):
		for y in range(19, 30):
			img.set_pixel(x, y, Color("bd8650"))
	# Khóa vàng chính giữa
	for x in range(29, 35):
		for y in range(28, 36):
			img.set_pixel(x, y, Color("ffd166"))

	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.offset = Vector2(0, -8)
	add_child(_sprite)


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
