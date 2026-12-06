class_name FenceGate
extends StaticBody2D

## Cổng rào chuồng thú kiểu Minecraft: nối liền với Hàng rào, bấm E / Chuột phải để đóng/mở.

const MAX_HP := 80.0
const TILE := 64.0

var hp := MAX_HP
var is_open := false
var is_vertical := false
var tile_pos := Vector2i.ZERO

var _sprite: Sprite2D
var _broken := false

static var _gate_cache := {}


func _ready() -> void:
	add_to_group("structure")
	add_to_group("fence_gate")
	_build_visual()
	_build_collision()
	_apply_state()


static func _gate_tex(open_st: bool, vert: bool) -> Texture2D:
	var key := "%s_%s" % [str(open_st), str(vert)]
	if _gate_cache.has(key):
		return _gate_cache[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c_dark := Color("4e3219")
	var c_wood := Color("a87746")
	var c_latch := Color("e6c15c")

	var rect := func(x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
		for x in range(maxi(0, x0), mini(64, x1)):
			for y in range(maxi(0, y0), mini(64, y1)):
				img.set_pixel(x, y, col)

	if not vert:
		# 2 trụ hai bên nối khớp với hàng rào Đông-Tây
		rect.call(0, 18, 10, 56, c_dark)
		rect.call(1, 19, 9, 55, c_wood)
		rect.call(54, 18, 64, 56, c_dark)
		rect.call(55, 19, 63, 55, c_wood)
		if not open_st:
			rect.call(10, 25, 54, 33, c_wood)
			rect.call(10, 40, 54, 48, c_wood)
			rect.call(30, 24, 34, 49, c_dark)
			rect.call(29, 34, 35, 39, c_latch)
		else:
			rect.call(6, 6, 14, 28, c_wood)
			rect.call(50, 6, 58, 28, c_wood)
	else:
		# Xoay dọc khớp hàng rào Bắc-Nam
		rect.call(26, 0, 38, 12, c_dark)
		rect.call(27, 1, 37, 11, c_wood)
		rect.call(26, 52, 38, 64, c_dark)
		rect.call(27, 53, 37, 63, c_wood)
		if not open_st:
			rect.call(28, 12, 36, 52, c_wood)
			rect.call(29, 29, 35, 35, c_latch)
		else:
			rect.call(36, 8, 54, 16, c_wood)
			rect.call(36, 48, 54, 56, c_wood)

	var tex := ImageTexture.create_from_image(img)
	_gate_cache[key] = tex
	return tex


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(46, 12), Vector2(0, 3))
	_sprite = Sprite2D.new()
	_sprite.offset = Vector2(0, -10)
	add_child(_sprite)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 6.0, TILE - 6.0)
	shape.shape = rect
	add_child(shape)


func _apply_state() -> void:
	collision_layer = 2 if is_open else 8
	if _sprite:
		_sprite.texture = _gate_tex(is_open, is_vertical)


func update_connections(world: Node) -> void:
	if _broken or world == null or not world.has_method("has_fence_at"):
		return
	var ns: bool = world.has_fence_at(tile_pos + Vector2i(0, -1)) or world.has_fence_at(tile_pos + Vector2i(0, 1))
	var ew: bool = world.has_fence_at(tile_pos + Vector2i(-1, 0)) or world.has_fence_at(tile_pos + Vector2i(1, 0))
	is_vertical = ns and not ew
	_apply_state()


func get_prompt() -> String:
	if _broken:
		return ""
	return "E / Chuột phải — %s cổng chuồng" % ("Đóng" if is_open else "Mở")


func interact(_player: Node2D) -> void:
	if _broken:
		return
	is_open = not is_open
	_apply_state()
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_door(is_open), global_position, 1.15, -5.0)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("sync_door_state"):
		world.sync_door_state(tile_pos, is_open)


func set_open_remote(open_st: bool) -> void:
	if _broken:
		return
	is_open = open_st
	_apply_state()


func damage(amount: float) -> void:
	if _broken or is_open:
		return
	hp = maxf(0.0, hp - amount)
	if hp <= 0.0:
		_broken = true
		collision_layer = 0
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_method("release_tile"):
			world.release_tile(tile_pos)
		queue_free()


func get_save_data() -> Dictionary:
	return {
		"type": "fence_gate",
		"x": global_position.x,
		"y": global_position.y,
		"hp": hp,
		"is_open": is_open,
		"is_vertical": is_vertical,
		"tile": [tile_pos.x, tile_pos.y],
	}


func restore(data: Dictionary) -> void:
	hp = float(data.get("hp", MAX_HP))
	is_open = bool(data.get("is_open", false))
	is_vertical = bool(data.get("is_vertical", false))
	_apply_state()
