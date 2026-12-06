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
	var c_frame := Color("5c3b1e")
	var c_leaf := Color("a37042")
	var c_knob := Color("ffd166")

	if not vert:
		if not open_st:
			for x in range(4, 60):
				for y in range(10, 64):
					var b := (x < 9 or x >= 55 or y < 15 or y >= 60 or x == 31 or x == 32)
					img.set_pixel(x, y, c_frame if b else c_leaf)
			for x in range(43, 48):
				for y in range(35, 40):
					img.set_pixel(x, y, c_knob)
		else:
			for x in range(4, 15):
				for y in range(10, 64):
					img.set_pixel(x, y, c_leaf if x > 7 else c_frame)
			for x in range(54, 60):
				for y in range(10, 64):
					img.set_pixel(x, y, c_frame)
	else:
		# Cửa xoay dọc khớp vách Bắc-Nam
		if not open_st:
			for x in range(22, 42):
				for y in range(0, 68):
					var b := (x < 25 or x >= 39 or y < 4 or y >= 64)
					img.set_pixel(x, y, c_frame if b else c_leaf)
			for x in range(30, 35):
				for y in range(32, 37):
					img.set_pixel(x, y, c_knob)
		else:
			for x in range(22, 42):
				for y in range(0, 12):
					img.set_pixel(x, y, c_frame)
				for y in range(56, 68):
					img.set_pixel(x, y, c_frame)
			for x in range(38, 56):
				for y in range(8, 20):
					img.set_pixel(x, y, c_leaf)

	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(50, 14), Vector2(0, 4))
	_sprite = Sprite2D.new()
	_sprite.offset = Vector2(0, -10)
	add_child(_sprite)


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
