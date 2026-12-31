class_name Door
extends StaticBody2D

## Cửa gỗ tự xoay ngang/dọc theo vách tường hai bên. Đóng thì chặn quái, mở để đi qua.

const MAX_HP := 90.0
const TILE := 64.0

var hp := MAX_HP
var is_open := false
var is_vertical := false
var tile_pos := Vector2i.ZERO

var _sprite: Sprite2D
var _sun_shadow: Sprite2D
var _broken := false

static var _tex_cache := {}


func _ready() -> void:
	add_to_group("structure")
	add_to_group("door")
	_build_visual()
	_build_collision()
	_apply_state()


static func _door_tex(open_st: bool, vert: bool) -> Texture2D:
	var key := "%s_%s" % [str(open_st), str(vert)]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img := Image.create(64, 68, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c_out := Color("181425")
	var c_frame := Color("5c3b1e")
	var c_leaf := Color("a37042")
	var c_leaf_hi := Color("be8a58")
	var c_seam := Color("754b27")
	var c_iron := Color("3b414d")
	var c_knob := Color("ffd166")

	if not vert:
		if not open_st:
			for x in range(4, 60):
				for y in range(10, 64):
					if x == 4 or x == 59 or y == 10 or y == 63:
						img.set_pixel(x, y, c_out)
					elif x < 9 or x >= 55 or y < 15 or y >= 59:
						img.set_pixel(x, y, c_frame)
					elif x == 31 or x == 32 or x == 20 or x == 43 or y == 24 or y == 50:
						img.set_pixel(x, y, c_seam)
					elif y == 15 or x == 9 or x == 33:
						img.set_pixel(x, y, c_leaf_hi)
					else:
						img.set_pixel(x, y, c_leaf)
			# Bản lề sắt hai bên
			for hy in [20, 48]:
				for dx in 5:
					for dy in 4:
						img.set_pixel(8 + dx, hy + dy, c_iron)
						img.set_pixel(51 + dx, hy + dy, c_iron)
			# Tay nắm đồng vàng có viền
			for x in range(42, 48):
				for y in range(34, 40):
					var b := (x == 42 or x == 47 or y == 34 or y == 39)
					img.set_pixel(x, y, c_out if b else c_knob)
		else:
			for x in range(4, 15):
				for y in range(10, 64):
					var out := (x == 4 or x == 14 or y == 10 or y == 63)
					img.set_pixel(x, y, c_out if out else (c_leaf if x > 8 else c_frame))
			for x in range(54, 60):
				for y in range(10, 64):
					var out := (x == 54 or x == 59 or y == 10 or y == 63)
					img.set_pixel(x, y, c_out if out else c_frame)
	else:
		# Cửa xoay dọc khớp vách Bắc-Nam
		if not open_st:
			for x in range(22, 42):
				for y in range(0, 68):
					if x == 22 or x == 41 or y == 0 or y == 67:
						img.set_pixel(x, y, c_out)
					elif x < 25 or x >= 39 or y < 4 or y >= 64:
						img.set_pixel(x, y, c_frame)
					elif y == 20 or y == 46 or x == 31:
						img.set_pixel(x, y, c_seam)
					elif x == 25:
						img.set_pixel(x, y, c_leaf_hi)
					else:
						img.set_pixel(x, y, c_leaf)
			for x in range(29, 35):
				for y in range(31, 37):
					var b := (x == 29 or x == 34 or y == 31 or y == 36)
					img.set_pixel(x, y, c_out if b else c_knob)
		else:
			for x in range(22, 42):
				for y in range(0, 12):
					var out := (x == 22 or x == 41 or y == 0 or y == 11)
					img.set_pixel(x, y, c_out if out else c_frame)
				for y in range(56, 68):
					var out := (x == 22 or x == 41 or y == 56 or y == 67)
					img.set_pixel(x, y, c_out if out else c_frame)
			for x in range(38, 56):
				for y in range(8, 20):
					var out := (x == 38 or x == 55 or y == 8 or y == 19)
					img.set_pixel(x, y, c_out if out else c_leaf)

	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(50, 14), Vector2(0, 4))
	_sprite = Sprite2D.new()
	_sprite.offset = Vector2(0, -10)
	add_child(_sprite)
	_sun_shadow = VFX.attach_sun_shadow(self, _sprite, 2.0)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 8.0, TILE - 10.0)
	shape.shape = rect
	add_child(shape)


func _apply_state() -> void:
	collision_layer = 2 if is_open else 8
	if _sprite:
		_sprite.texture = _door_tex(is_open, is_vertical)
		VFX.sync_sun_shadow(_sun_shadow, _sprite)


func update_connections(world: Node) -> void:
	if _broken or world == null or not world.has_method("has_house_at"):
		return
	var ns: bool = world.has_house_at(tile_pos + Vector2i(0, -1)) or world.has_house_at(tile_pos + Vector2i(0, 1))
	var ew: bool = world.has_house_at(tile_pos + Vector2i(-1, 0)) or world.has_house_at(tile_pos + Vector2i(1, 0))
	is_vertical = ns and not ew
	_apply_state()


func get_prompt() -> String:
	if _broken:
		return ""
	return "E / Chuột phải — %s cửa gỗ" % ("Đóng" if is_open else "Mở")


func interact(_player: Node2D) -> void:
	if _broken:
		return
	is_open = not is_open
	_apply_state()
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_door(is_open), global_position, 1.0, -5.0)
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
		"type": "door",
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
