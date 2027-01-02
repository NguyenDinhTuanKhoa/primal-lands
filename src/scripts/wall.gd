class_name Wall
extends StaticBody2D

## Hàng rào gỗ: chặn đường bóng đêm nhưng không chặn tài nguyên.
## Bóng đêm đập vào rào sẽ bào mòn nó — rào là thứ mua thời gian, không phải bất tử.

const MAX_HP := 90.0
const TILE := 64.0
const REFUND_WOOD := 1

var hp := MAX_HP
var tile_pos := Vector2i.ZERO

var _sprite: Sprite2D
var _sun_shadow: Sprite2D
var _shake: Tween
var _broken := false
var _conn_mask := -1

static var _fence_cache := {}


func _ready() -> void:
	add_to_group("structure")
	add_to_group("wall")
	collision_layer = 8        # tầng riêng: chỉ bóng đêm và người chơi va vào
	collision_mask = 0
	_build_visual()
	_build_collision()


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(46, 12), Vector2(0, 3))
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	_sprite.offset = Vector2(0, -10)
	add_child(_sprite)
	_sun_shadow = VFX.attach_sun_shadow(self, _sprite, 2.0)
	_apply_mask(0)


static func _fence_texture(mask: int) -> Texture2D:
	if _fence_cache.has(mask):
		return _fence_cache[mask]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c_dark := Color("4e3219")
	var c_wood := Color("9a6b3e")
	var c_top := Color("bd8958")
	var c_rail := Color("875b33")

	var rect := func(x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
		for x in range(maxi(0, x0), mini(64, x1)):
			for y in range(maxi(0, y0), mini(64, y1)):
				img.set_pixel(x, y, col)

	var m := mask
	if m == 0:
		# Mặc định đứng lẻ: thanh rào ngang 2 trụ để đẹp ngay từ khối đầu tiên
		rect.call(4, 26, 60, 33, c_rail)
		rect.call(4, 41, 60, 48, c_rail)
		for px in [8, 48]:
			rect.call(px, 14, px + 10, 62, c_dark)
			rect.call(px + 1, 15, px + 9, 61, c_wood)
			rect.call(px + 1, 15, px + 9, 20, c_top)
	else:
		if (m & 8) != 0: # Tây
			rect.call(0, 26, 32, 33, c_rail)
			rect.call(0, 41, 32, 48, c_rail)
		if (m & 2) != 0: # Đông
			rect.call(32, 26, 64, 33, c_rail)
			rect.call(32, 41, 64, 48, c_rail)
		if (m & 1) != 0: # Bắc
			rect.call(28, 0, 36, 28, c_dark)
			rect.call(29, 0, 35, 28, c_rail)
		# Trụ tâm chạm đáy lưới 64x64 để nối Bắc-Nam không hở khe dọc
		rect.call(25, 14, 39, 62, c_dark)
		rect.call(26, 15, 38, 61, c_wood)
		rect.call(26, 15, 38, 21, c_top)
		if (m & 4) != 0: # Nam
			rect.call(28, 36, 36, 64, c_dark)
			rect.call(29, 36, 35, 64, c_rail)

	var tex := ImageTexture.create_from_image(img)
	_fence_cache[mask] = tex
	return tex


func _apply_mask(mask: int) -> void:
	if _conn_mask == mask:
		return
	_conn_mask = mask
	if _sprite:
		_sprite.texture = _fence_texture(mask)
		VFX.sync_sun_shadow(_sun_shadow, _sprite)


func update_connections(world: Node) -> void:
	if _broken or world == null or not world.has_method("has_fence_at"):
		return
	var m := 0
	if world.has_fence_at(tile_pos + Vector2i(0, -1)): m |= 1
	if world.has_fence_at(tile_pos + Vector2i(1, 0)): m |= 2
	if world.has_fence_at(tile_pos + Vector2i(0, 1)): m |= 4
	if world.has_fence_at(tile_pos + Vector2i(-1, 0)): m |= 8
	_apply_mask(m)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 4.0, TILE - 4.0)
	shape.shape = rect
	add_child(shape)


# --- Bị bóng đêm đập ---------------------------------------------------------

func damage(amount: float) -> void:
	if _broken:
		return
	hp = maxf(0.0, hp - amount)
	_flash()
	var _w := get_tree().get_first_node_in_group("world")
	if _w and _w.has_method("sync_structure_state") and hp > 0.0:
		_w.sync_structure_state(tile_pos, {"hp": hp})
	if hp <= 0.0:
		_break()


func _flash() -> void:
	if not _sprite:
		return
	if _shake and _shake.is_valid():
		_shake.kill()
	_sprite.position = Vector2.ZERO
	_sprite.modulate = Color(1.6, 1.2, 1.1)
	_shake = create_tween()
	_shake.tween_property(_sprite, "position", Vector2(3, 0), 0.05)
	_shake.tween_property(_sprite, "position", Vector2(-3, 0), 0.05)
	_shake.tween_property(_sprite, "position", Vector2.ZERO, 0.06)
	_shake.parallel().tween_property(_sprite, "modulate", Color.WHITE, 0.18)


func _break() -> void:
	_broken = true
	remove_from_group("wall")
	remove_from_group("structure")
	collision_layer = 0
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_chop.wav"), global_position, 0.7, -4.0)

	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("release_tile"):
		world.release_tile(tile_pos)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_property(_sprite, "scale", Vector2(1.0, 0.3), 0.4)
	tw.chain().tween_callback(queue_free)


func is_broken() -> bool:
	return _broken


# --- Giao diện tương tác chung ----------------------------------------------

func get_prompt() -> String:
	if _broken:
		return ""
	return "E — Tháo hàng rào (+%d gỗ)   ·   %d%% bền" % [REFUND_WOOD, int(round(hp / MAX_HP * 100.0))]


func interact(_player: Node2D) -> void:
	if _broken:
		return
	_broken = true
	remove_from_group("wall")
	remove_from_group("structure")
	collision_layer = 0

	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("release_tile"):
		world.release_tile(tile_pos)
	if world and world.has_method("spawn_pickup"):
		world.spawn_pickup("wood", REFUND_WOOD, global_position + Vector2(0, -8))

	GameState.message_requested.emit("Đã tháo hàng rào.", Color("b9b2a6"))
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(queue_free)


func set_highlight(on: bool) -> void:
	if _broken or not _sprite:
		return
	_sprite.modulate = Color(1.25, 1.2, 1.05) if on else Color.WHITE
