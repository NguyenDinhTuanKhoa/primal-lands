class_name Shipwreck
extends StaticBody2D

## Xác tàu đắm Rạng Đông — địa danh cốt truyện đầu game nằm gần bờ hồ/cát khởi đầu.
## Tương tác lần đầu để lấy gói tiếp tế khẩn cấp & đọc Nhật ký tàu đắm.

var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("landmark")
	add_to_group("shipwreck")
	collision_layer = 1
	collision_mask = 0
	z_index = 0

	if not GameState.low_spec:
		VFX.add_drop_shadow(self, Vector2(82, 22), Vector2(0, 8))

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/shipwreck.png")
	_sprite.offset = Vector2(0, -18)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 4.0)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(72, 26)
	shape.shape = rect
	shape.position = Vector2(0, 2)
	add_child(shape)


func get_prompt() -> String:
	if not GameState.shipwreck_looted:
		return "E — Lục xác tàu Rạng Đông (nhặt đồ tiếp tế & đọc Nhật ký)"
	return "E — Đọc lại Nhật ký Tàu Rạng Đông"


func set_highlight(on: bool) -> void:
	if _sprite:
		_sprite.modulate = Color(1.22, 1.18, 1.04) if on else Color.WHITE


func interact(_player: Node2D) -> void:
	if not GameState.shipwreck_looted:
		GameState.shipwreck_looted = true
		GameState.add_item("wood", 3)
		GameState.add_item("stone", 2)
		GameState.add_item("berry", 2)
		GameState.add_item("coin", 55)
		VFX.spawn_burst(get_parent(), global_position + Vector2(0, -16), Color("ffd166"), 10, 95.0, 0.9, 140.0)
		EventBus.play_sfx_2d.emit(load("res://assets/sfx_craft.wav"), global_position, 1.1, -3.0)
		GameState.message_requested.emit("Nhặt từ xác tàu Rạng Đông: +3 Gỗ, +2 Đá, +2 Quả mọng & +55 Xu (đủ mua Súng ở Làng Bồ Câu)!", Color("8ee88e"))
	GameState.unlock_lore(
		"NHẬT KÝ TÀU RẠNG ĐÔNG #1",
		"\"La bàn quay loạn xạ trước khi tàu va đá ngầm. Hòn đảo này không có trên hải đồ — trên bờ có dấu chân khổng lồ. Hãy dựng lửa trại và trụ qua 3 đêm chờ tàu tuần tra!\""
	)
