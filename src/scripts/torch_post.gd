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
	VFX.add_drop_shadow(self, Vector2(18, 9), Vector2(0, 2))

	var img := Image.create(32, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in range(13, 19):
		for y in range(16, 46):
			img.set_pixel(x, y, Color("6e4927") if (x == 13 or x == 18) else Color("8c5d32"))
	# Ngọn lửa trên đầu cột
	for x in range(12, 20):
		for y in range(7, 17):
			img.set_pixel(x, y, Color("f59634"))
	for x in range(14, 18):
		for y in range(9, 15):
			img.set_pixel(x, y, Color("ffe066"))

	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.offset = Vector2(0, -18)
	add_child(_sprite)

	_light = PointLight2D.new()
	_light.texture = load("res://assets/light_soft.png")
	_light.color = Color(1.0, 0.80, 0.45)
	_light.energy = 0.95
	_light.texture_scale = 1.25
	_light.position = Vector2(0, -28)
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
