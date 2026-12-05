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
	VFX.add_drop_shadow(self, Vector2(54, 16), Vector2(0, 4))

	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Khung giường gỗ
	for x in range(8, 56):
		for y in range(14, 56):
			var frame := (x < 12 or x >= 52 or y < 18 or y >= 52)
			img.set_pixel(x, y, Color("6e4927") if frame else Color("c94a4a"))
	# Gối trắng phía đầu giường
	for x in range(14, 50):
		for y in range(19, 29):
			img.set_pixel(x, y, Color("f0ebe1"))
	# Nếp chăn
	for x in range(12, 52):
		img.set_pixel(x, 30, Color("e67373"))
		img.set_pixel(x, 31, Color("e67373"))

	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	_sprite.offset = Vector2(0, -6)
	add_child(_sprite)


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
