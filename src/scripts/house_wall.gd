class_name HouseWall
extends StaticBody2D

## Tường nhà gỗ tự nối 4 hướng (Bắc-Đông-Nam-Tây), có ô cửa sổ phát sáng ấm ban đêm.

const MAX_HP := 140.0
const TILE := 64.0
const REFUND_WOOD := 2

var hp := MAX_HP
var tile_pos := Vector2i.ZERO

var _sprite: Sprite2D
var _sun_shadow: Sprite2D
var _win_light: PointLight2D
var _shake: Tween
var _broken := false
var _conn_mask := -1

static var _wall_cache := {}


func _ready() -> void:
	add_to_group("structure")
	add_to_group("house_wall")
	collision_layer = 8
	collision_mask = 0
	set_process(false)
	_build_visual()
	_build_collision()
	TimeManager.phase_changed.connect(_on_phase_changed)


func _build_visual() -> void:
	if not GameState.low_spec:
		VFX.add_drop_shadow(self, Vector2(62, 16), Vector2(0, 4))
	_sprite = Sprite2D.new()
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)
	_sun_shadow = VFX.attach_sun_shadow(self, _sprite, 2.0)
	_apply_mask(0)


func _on_phase_changed(_is_night: bool) -> void:
	_refresh_window_light()


func _refresh_window_light() -> void:
	var want_light := (_conn_mask == 10) and TimeManager.is_night and not GameState.low_spec
	if want_light:
		if _win_light == null:
			_win_light = PointLight2D.new()
			_win_light.texture = load("res://assets/light_soft.png")
			_win_light.color = Color(1.0, 0.82, 0.45)
			_win_light.energy = 0.55
			_win_light.texture_scale = 0.65
			_win_light.position = Vector2(0, -8)
			add_child(_win_light)
		_win_light.enabled = true
	elif _win_light != null:
		_win_light.enabled = false


static func _wall_texture(mask: int) -> Texture2D:
	if _wall_cache.has(mask):
		return _wall_cache[mask]
	var img := Image.create(64, 76, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var n_conn := (mask & 1) != 0
	var e_conn := (mask & 2) != 0
	var s_conn := (mask & 4) != 0
	var w_conn := (mask & 8) != 0

	var c_out := Color("1e1410")
	var c_border := Color("4e3219")
	var c_roof := Color("b88552")
	var c_roof_hi := Color("d1a573")
	var c_roof_sh := Color("9c6d3e")
	var c_front := Color("8b5d33")
	var c_front_hi := Color("a16f40")
	var c_seam := Color("5c3b1e")

	for x in 64:
		for y in 76:
			if y < 24:
				var out_top := (y == 0 and not n_conn)
				var out_bot := (y == 23 and not s_conn)
				var out_left := (x == 0 and not w_conn)
				var out_right := (x == 63 and not e_conn)
				var b_top := (y == 1 and not n_conn)
				var b_bot := (y == 22 and not s_conn)
				var b_left := (x == 1 and not w_conn)
				var b_right := (x == 62 and not e_conn)
				if out_top or out_bot or out_left or out_right:
					img.set_pixel(x, y, c_out)
				elif b_top or b_bot or b_left or b_right:
					img.set_pixel(x, y, c_border)
				elif y <= 4 and not n_conn:
					img.set_pixel(x, y, c_roof_hi)
				elif y % 8 == 0 or (x + (y / 8) * 16) % 32 == 0:
					img.set_pixel(x, y, c_roof_sh)
				else:
					img.set_pixel(x, y, c_roof)
			else:
				if s_conn:
					# Nối thẳng xuống tường phía Nam -> kéo dài nóc liền mạch
					var out_left := (x == 0 and not w_conn)
					var out_right := (x == 63 and not e_conn)
					var b_left := (x == 1 and not w_conn)
					var b_right := (x == 62 and not e_conn)
					if out_left or out_right:
						img.set_pixel(x, y, c_out)
					elif b_left or b_right:
						img.set_pixel(x, y, c_border)
					elif y % 8 == 0:
						img.set_pixel(x, y, c_roof_sh)
					else:
						img.set_pixel(x, y, c_roof)
				else:
					var out_left := (x == 0 and not w_conn)
					var out_right := (x == 63 and not e_conn)
					var out_bot := (y == 75)
					if out_left or out_right or out_bot:
						img.set_pixel(x, y, c_out)
						continue
					var plank := (x % 16 == 0 or y == 74)
					var hi_edge := (x % 16 == 1 and y > 25 and y < 70)
					var col := c_seam if plank else (c_front_hi if hi_edge else c_front)
					if y == 24 or y == 25:
						col = col.darkened(0.24) # bóng đổ ngay dưới mái
					elif y > 69:
						col = col.darkened(0.22) # chân tường đậm nền
					img.set_pixel(x, y, col)

	# Vẽ ô cửa sổ gỗ ấm áp có bệ cửa cho vách ngang (Đông + Tây, không nối Nam)
	if e_conn and w_conn and not s_conn:
		for x in range(18, 46):
			for y in range(34, 58):
				var outer := (x == 18 or x == 45 or y == 34 or y == 57)
				if outer:
					img.set_pixel(x, y, c_out)
				elif y >= 54:
					img.set_pixel(x, y, c_roof_hi if y == 54 else c_border)
				elif x < 22 or x >= 42 or y < 38 or x == 31 or x == 32 or y == 45:
					img.set_pixel(x, y, c_border)
				else:
					img.set_pixel(x, y, Color("fff2bd") if (y < 43 and x < 31) else Color("ffd97d"))

	var tex := ImageTexture.create_from_image(img)
	_wall_cache[mask] = tex
	return tex


func _apply_mask(mask: int) -> void:
	if _conn_mask == mask:
		return
	_conn_mask = mask
	if _sprite:
		_sprite.texture = _wall_texture(mask)
		VFX.sync_sun_shadow(_sun_shadow, _sprite)
	_refresh_window_light()


func update_connections(world: Node) -> void:
	if _broken or world == null or not world.has_method("has_house_at"):
		return
	var m := 0
	if world.has_house_at(tile_pos + Vector2i(0, -1)): m |= 1
	if world.has_house_at(tile_pos + Vector2i(1, 0)): m |= 2
	if world.has_house_at(tile_pos + Vector2i(0, 1)): m |= 4
	if world.has_house_at(tile_pos + Vector2i(-1, 0)): m |= 8
	_apply_mask(m)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE, TILE - 4.0)
	shape.shape = rect
	add_child(shape)


func damage(amount: float) -> void:
	if _broken:
		return
	hp = maxf(0.0, hp - amount)
	var _w := get_tree().get_first_node_in_group("world")
	if _w and _w.has_method("sync_structure_state") and hp > 0.0:
		_w.sync_structure_state(tile_pos, {"hp": hp})
	if _sprite:
		if _shake and _shake.is_valid():
			_shake.kill()
		_sprite.modulate = Color(1.5, 1.15, 1.05)
		_shake = create_tween()
		_shake.tween_property(_sprite, "modulate", Color.WHITE, 0.16)
	if hp <= 0.0:
		_break()


func _break() -> void:
	_broken = true
	remove_from_group("house_wall")
	remove_from_group("structure")
	collision_layer = 0
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("release_tile"):
		world.release_tile(tile_pos)
	queue_free()


func get_prompt() -> String:
	if _broken:
		return ""
	return "E — Tháo tường nhà (+%d gỗ)  ·  %d%% bền" % [REFUND_WOOD, int(round(hp / MAX_HP * 100.0))]


func interact(_player: Node2D) -> void:
	if _broken:
		return
	GameState.add_item("wood", REFUND_WOOD)
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_break_wood(), global_position, 1.0, -4.0)
	_break()


func get_save_data() -> Dictionary:
	return {
		"type": "house_wall",
		"x": global_position.x,
		"y": global_position.y,
		"hp": hp,
		"tile": [tile_pos.x, tile_pos.y],
	}


func restore(data: Dictionary) -> void:
	hp = float(data.get("hp", MAX_HP))
