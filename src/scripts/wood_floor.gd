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
	# Ván sàn gỗ nối liền mạch (không viền đen 4 cạnh) với 4 hàng ván so le, vân gỗ & chấm đinh
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var plank_tones := [Color("a67444"), Color("9e6d3f"), Color("ab7949"), Color("99683b")]
	var c_groove := Color("6b4522")
	var c_hi := Color("c28d59")
	var c_grain := Color("8d5f35")
	var c_nail := Color("4a3018")

	for y in 64:
		var row := y / 16
		var ly := y % 16
		var base_col: Color = plank_tones[row % 4]
		var seam_x := (row * 24 + 12) % 32
		for x in 64:
			var col := base_col
			if ly == 0:
				col = c_groove
			elif ly == 1:
				col = c_hi
			elif (x + seam_x) % 32 == 0:
				col = c_groove
			elif (x + seam_x) % 32 == 1:
				col = c_hi
			elif (ly == 6 or ly == 11) and ((x + row * 7) % 11 < 4):
				col = c_grain
			elif (ly == 4 or ly == 12) and ((x + seam_x) % 32 == 3 or (x + seam_x) % 32 == 29):
				col = c_nail
			img.set_pixel(x, y, col)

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
