class_name TorchPost
extends StaticBody2D

## Cột đuốc: nguồn sáng cố định cho nhà và sân vào ban đêm (không tốn củi).

const TILE := 64.0

var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D
var _light: PointLight2D
var _t := 0.0


func _ready() -> void:
	add_to_group("structure")
	add_to_group("torch_post")
	collision_layer = 2   # không cản đường đi, vẫn tương tác/phá được
	collision_mask = 0
	_build_visual()
	_build_collision()


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(22, 10), Vector2(0, 3))

	var img := Image.create(40, 56, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c_out := Color("181425")
	var c_wood_d := Color("59381c")
	var c_wood := Color("8c5d32")
	var c_wood_hi := Color("b07a47")
	var c_stone_d := Color("4f5663")
	var c_stone := Color("7d8694")
	var c_iron := Color("333842")

	# Chân đế đá nhỏ bám mặt đất
	for x in range(13, 27):
		for y in range(47, 54):
			var b := (x == 13 or x == 26 or y == 47 or y == 53)
			img.set_pixel(x, y, c_out if b else (c_stone if y < 51 else c_stone_d))

	# Thân cột gỗ có viền 1px & highlight cạnh trái
	for x in range(16, 24):
		for y in range(20, 49):
			var col := c_out if (x == 16 or x == 23) else (c_wood_hi if x <= 18 else (c_wood_d if x == 22 else c_wood))
			img.set_pixel(x, y, col)

	# Rọ sắt đen đỡ than hồng trên đầu cột
	for x in range(13, 27):
		for y in range(16, 22):
			var b := (x == 13 or x == 26 or y == 16 or y == 21)
			img.set_pixel(x, y, c_out if b else (Color("b8441e") if (y == 17 and x >= 15 and x <= 24) else c_iron))

	# Ngọn lửa 3 tầng sắc nét
	for y in range(4, 17):
		var t := float(17 - y) / 13.0
		var hw := (1.0 - pow(t, 1.25)) * 6.0
		for x in range(int(floor(20.0 - hw)), int(ceil(20.0 + hw)) + 1):
			img.set_pixel(x, y, Color("e84a27"))
	for y in range(7, 17):
		var t := float(17 - y) / 10.0
		var hw := (1.0 - t) * 4.2
		for x in range(int(floor(20.0 - hw)), int(ceil(20.0 + hw)) + 1):
			img.set_pixel(x, y, Color("ff9e2c"))
	for y in range(10, 17):
		var t := float(17 - y) / 7.0
		var hw := (1.0 - t) * 2.4
		for x in range(int(floor(20.0 - hw)), int(ceil(20.0 + hw)) + 1):
			img.set_pixel(x, y, Color("fff2a6"))

	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.offset = Vector2(0, -18)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 2.0)

	_light = PointLight2D.new()
	_light.texture = load("res://assets/light_soft.png")
	_light.color = Color(1.0, 0.80, 0.45)
	_light.energy = 0.95
	_light.texture_scale = 1.25
	_light.position = Vector2(0, -30)
	add_child(_light)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	shape.shape = circle
	add_child(shape)


func _process(delta: float) -> void:
	if not TimeManager.is_night:
		if _light and _light.enabled:
			_light.enabled = false
		return
	_t += delta
	if _light:
		_light.enabled = true
		_light.energy = 1.05 * (1.0 + sin(_t * 8.0) * 0.05)
	if _sprite and not GameState.low_spec:
		_sprite.scale = Vector2(1.0 + sin(_t * 9.0) * 0.02, 1.0 + cos(_t * 11.0) * 0.03)


func get_prompt() -> String:
	return "Cột đuốc (chiếu sáng ban đêm · Chuột trái để tháo)"


func interact(_player: Node2D) -> void:
	pass


func get_save_data() -> Dictionary:
	return {
		"type": "torch_post",
		"x": global_position.x,
		"y": global_position.y,
		"tile": [tile_pos.x, tile_pos.y],
	}


func restore(_data: Dictionary) -> void:
	pass
