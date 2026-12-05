class_name WoodFloor
extends StaticBody2D

## Sàn gỗ lát nền nhà: nằm dưới chân người chơi, không chặn đường đi.

const TILE := 64.0
const REFUND_WOOD := 1

var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("structure")
	add_to_group("wood_floor")
	collision_layer = 2   # để bấm E tháo sàn khi cần, không chặn người chơi
	collision_mask = 0
	z_index = -1
	_build_visual()
	_build_collision()


func _build_visual() -> void:
	# Ván sàn gỗ nối liền mạch (không viền đen 4 cạnh) để ghép nhiều ô thành nền nhà phẳng
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color("a37243"))
	for x in 64:
		for y in 64:
			if y % 16 == 0:
				img.set_pixel(x, y, Color("7d532c"))
			elif y % 16 == 1:
				img.set_pixel(x, y, Color("b88452"))
			elif (x + (y / 16) * 24) % 32 == 0:
				img.set_pixel(x, y, Color("855a32"))
			elif (x * 7 + y * 13) % 37 == 0:
				img.set_pixel(x, y, Color("96673b"))
	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	add_child(_sprite)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 10.0, TILE - 10.0)
	shape.shape = rect
	add_child(shape)


func get_prompt() -> String:
	return "E — Tháo sàn gỗ (+%d gỗ)" % REFUND_WOOD


func interact(_player: Node2D) -> void:
	GameState.add_item("wood", REFUND_WOOD)
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_chop.wav"), global_position, 1.0, -6.0)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("release_floor_tile"):
		world.release_floor_tile(tile_pos)
	elif world and world.has_method("release_tile"):
		world.release_tile(tile_pos)
	queue_free()


func get_save_data() -> Dictionary:
	return {
		"type": "wood_floor",
		"x": global_position.x,
		"y": global_position.y,
		"tile": [tile_pos.x, tile_pos.y],
	}


func restore(_data: Dictionary) -> void:
	pass
