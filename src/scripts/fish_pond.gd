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
	VFX.add_drop_shadow(self, Vector2(56, 16), Vector2(0, 4))

	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in range(4, 60):
		for y in range(8, 56):
			var rim := (x < 9 or x >= 55 or y < 13 or y >= 51)
			img.set_pixel(x, y, Color("7d5530") if rim else Color("2b78ad"))
	# Gợn sáng mặt nước
	for x in range(14, 30):
		img.set_pixel(x, 20, Color("5bb2e6"))
	for x in range(34, 48):
		img.set_pixel(x, 38, Color("5bb2e6"))

	_sprite = Sprite2D.new()
	_sprite.texture = ImageTexture.create_from_image(img)
	add_child(_sprite)

	var fish_tex := ItemDB.item_icon("fish")
	for i in MAX_FISH:
		var f := Sprite2D.new()
		f.texture = fish_tex
		f.scale = Vector2(0.45, 0.45)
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
