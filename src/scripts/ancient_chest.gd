class_name AncientChest
extends StaticBody2D

## Rương Kho Báu Cổ Đại nằm ở các tàn tích xa khu trại. Mở 1 lần nhận chiến lợi phẩm quý.

var item_id := "treasure"
var opened := false
var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("treasure")
	collision_layer = 1
	collision_mask = 0
	_sprite = get_node_or_null("Sprite2D")
	if not _sprite:
		_sprite = Sprite2D.new()
		_sprite.texture = load("res://assets/ancient_chest.png")
		_sprite.offset = Vector2(0, -14)
		add_child(_sprite)
	if not GameState.low_spec:
		VFX.add_drop_shadow(self, Vector2(44, 14), Vector2(0, 3))


func get_prompt() -> String:
	if opened:
		return ""
	return "E / Chuột trái — Mở Rương Kho Báu Cổ Đại!"


func set_highlight(on: bool) -> void:
	if opened or not _sprite:
		return
	_sprite.modulate = Color(1.3, 1.25, 1.05) if on else Color.WHITE


func interact(_player: Node2D) -> void:
	if opened:
		return
	opened = true
	remove_from_group("treasure")
	collision_layer = 0

	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("notify_depleted"):
		world.notify_depleted(tile_pos)

	var loot := [
		["iron_bar", 2],
		["arrow", 8],
		["honey", 1],
		["apple", 2],
	]
	for entry in loot:
		var off := Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, -4.0))
		if world and world.has_method("spawn_pickup"):
			world.spawn_pickup(String(entry[0]), int(entry[1]), global_position + off)
		else:
			GameState.add_item(String(entry[0]), int(entry[1]))

	VFX.spawn_burst(get_parent(), global_position + Vector2(0, -14), Color("3bf2c5"), 12, 110.0, 1.0, 150.0)
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_craft.wav"), global_position, 1.25, -2.0)
	GameState.message_requested.emit("Đã mở Rương Kho Báu Cổ Đại! (+Phôi sắt, Mũi tên, Mật ong)", Color("ffd166"))

	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)
