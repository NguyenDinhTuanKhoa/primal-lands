extends Control

## Bản đồ nhỏ (Minimap) thời gian thực ở góc trên phải. Bấm M để bật/tắt.

const MAP_SIZE := 136.0
const VIEW_RADIUS := 680.0   # bán kính thế giới (px) hiển thị trên minimap
const REFRESH_INTERVAL := 0.25

var _accum := 0.0
var _frame_tex: Texture2D


func _ready() -> void:
	custom_minimum_size = Vector2(MAP_SIZE, MAP_SIZE)
	size = Vector2(MAP_SIZE, MAP_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/ui_minimap_frame.png"):
		_frame_tex = load("res://assets/ui_minimap_frame.png") as Texture2D


func _process(delta: float) -> void:
	if not visible or not GameState.active:
		return
	_accum += delta
	if _accum >= REFRESH_INTERVAL:
		_accum = 0.0
		queue_redraw()


func _draw() -> void:
	var half := MAP_SIZE * 0.5
	var center := Vector2(half, half)

	# Nền tối (viền trang trí vẽ sau cùng bằng ui_minimap_frame.png)
	draw_rect(Rect2(Vector2(2, 2), Vector2(MAP_SIZE - 4.0, MAP_SIZE - 4.0)), Color(0.06, 0.08, 0.10, 0.84), true)

	var world := get_tree().get_first_node_in_group("world")
	if world == null:
		return
	var raw_p: Variant = world.get("local_player")
	if not is_instance_valid(raw_p):
		return
	var player: Node2D = raw_p

	var p_pos := player.global_position
	var scale_f := half / VIEW_RADIUS

	# Vẽ mặt nước quanh người chơi
	var wg := get_tree().get_first_node_in_group("world_generation")
	if wg and wg.has_method("is_water_tile") and wg.tilemap_layer:
		var pt: Vector2i = wg.tilemap_layer.local_to_map(p_pos)
		var tile_px := 64.0 * scale_f
		for dx in range(-9, 10):
			for dy in range(-9, 10):
				var t := pt + Vector2i(dx, dy)
				if wg.is_water_tile(t):
					var wp: Vector2 = wg.tilemap_layer.map_to_local(t)
					var mp := center + (wp - p_pos) * scale_f
					if mp.x >= 2 and mp.x <= MAP_SIZE - 2 and mp.y >= 2 and mp.y <= MAP_SIZE - 2:
						draw_rect(Rect2(mp - Vector2(tile_px * 0.5, tile_px * 0.5), Vector2(tile_px + 0.8, tile_px + 0.8)), Color(0.20, 0.52, 0.82, 0.85), true)

	# Vẽ công trình (nhà, đất trồng, ao cá, lửa trại)
	for s in get_tree().get_nodes_in_group("structure"):
		if not is_instance_valid(s) or not (s is Node2D):
			continue
		var mp: Vector2 = center + ((s as Node2D).global_position - p_pos) * scale_f
		if mp.x < 3 or mp.x > MAP_SIZE - 3 or mp.y < 3 or mp.y > MAP_SIZE - 3:
			continue
		var col := Color("b88858")
		if s.is_in_group("farm"):
			col = Color("5ec962")
		elif s.is_in_group("fish_pond"):
			col = Color("58b4e6")
		elif s.is_in_group("bed"):
			col = Color("e06666")
		elif s.is_in_group("torch_post"):
			col = Color("ffd166")
		draw_rect(Rect2(mp - Vector2(2, 2), Vector2(4, 4)), col, true)

	for f in get_tree().get_nodes_in_group("fire"):
		if not is_instance_valid(f) or not (f is Node2D):
			continue
		var mp: Vector2 = center + ((f as Node2D).global_position - p_pos) * scale_f
		if mp.x >= 3 and mp.x <= MAP_SIZE - 3 and mp.y >= 3 and mp.y <= MAP_SIZE - 3:
			draw_circle(mp, 3.5, Color("ff9f38"))

	# Cổng Dịch Chuyển (vòng tròn xanh ngọc sáng thuộc cùng Map hiện tại)
	for pt in get_tree().get_nodes_in_group("portal"):
		if not is_instance_valid(pt) or not (pt is Node2D):
			continue
		var d_pt := p_pos.distance_to((pt as Node2D).global_position)
		if d_pt > 2200.0:
			continue
		var mp: Vector2 = center + ((pt as Node2D).global_position - p_pos) * scale_f
		mp = mp.clamp(Vector2(6, 6), Vector2(MAP_SIZE - 6, MAP_SIZE - 6))
		draw_circle(mp, 4.4, Color("80ffdb"))
		draw_circle(mp, 2.2, Color("1d3557"))

	# Địa danh (Xác tàu đắm / Đài phun nước)
	for lm in get_tree().get_nodes_in_group("landmark"):
		if not is_instance_valid(lm) or not (lm is Node2D) or lm.is_in_group("portal"):
			continue
		if p_pos.distance_to((lm as Node2D).global_position) > 2200.0:
			continue
		var mp: Vector2 = center + ((lm as Node2D).global_position - p_pos) * scale_f
		if mp.x >= 4 and mp.x <= MAP_SIZE - 4 and mp.y >= 4 and mp.y <= MAP_SIZE - 4:
			var inner_col := Color("ff7b29") if lm.is_in_group("gun_shop") else (Color("ffb703") if lm.is_in_group("food_shop") else (Color("ffd166") if lm.is_in_group("statue") else Color("4ea8ff")))
			draw_rect(Rect2(mp - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color("f2ece1"), true)
			draw_rect(Rect2(mp - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), inner_col, true)

	# Rương Kho Báu Cổ Đại thuộc Map hiện tại (xanh ngọc viền vàng)
	for tr in get_tree().get_nodes_in_group("treasure"):
		if not is_instance_valid(tr) or not (tr is Node2D):
			continue
		if p_pos.distance_to((tr as Node2D).global_position) > 2200.0:
			continue
		var mp: Vector2 = center + ((tr as Node2D).global_position - p_pos) * scale_f
		mp = mp.clamp(Vector2(5, 5), Vector2(MAP_SIZE - 5, MAP_SIZE - 5))
		draw_rect(Rect2(mp - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color("3bf2c5"), true)
		draw_rect(Rect2(mp - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color("ffd166"), true)

	# Vật nuôi (vàng nhạt)
	for a in get_tree().get_nodes_in_group("animal"):
		if not is_instance_valid(a) or not (a is Node2D):
			continue
		var mp: Vector2 = center + ((a as Node2D).global_position - p_pos) * scale_f
		if mp.x >= 3 and mp.x <= MAP_SIZE - 3 and mp.y >= 3 and mp.y <= MAP_SIZE - 3:
			draw_circle(mp, 2.2, Color("ffe89c"))

	# Bóng đêm (đỏ) & Trùm T-Rex (đỏ viền vàng lớn)
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var mp: Vector2 = center + ((e as Node2D).global_position - p_pos) * scale_f
		if e.is_in_group("boss"):
			mp = mp.clamp(Vector2(6, 6), Vector2(MAP_SIZE - 6, MAP_SIZE - 6))
			draw_circle(mp, 4.8, Color("ffd166"))
			draw_circle(mp, 3.4, Color("e63946"))
		elif mp.x >= 3 and mp.x <= MAP_SIZE - 3 and mp.y >= 3 and mp.y <= MAP_SIZE - 3:
			draw_circle(mp, 2.8, Color("ff4d4d"))

	# Chấm chỉ đường về Trại / Giường ngủ (kẹp lên rìa minimap khi đi xa)
	var home_node: Node2D = null
	var beds := get_tree().get_nodes_in_group("bed")
	if not beds.is_empty() and is_instance_valid(beds[0]) and beds[0] is Node2D:
		home_node = beds[0] as Node2D
	else:
		var fires := get_tree().get_nodes_in_group("fire")
		if not fires.is_empty() and is_instance_valid(fires[0]) and fires[0] is Node2D:
			home_node = fires[0] as Node2D
	if home_node != null:
		var hmp: Vector2 = center + (home_node.global_position - p_pos) * scale_f
		if hmp.x < 4 or hmp.x > MAP_SIZE - 4 or hmp.y < 4 or hmp.y > MAP_SIZE - 4:
			hmp = hmp.clamp(Vector2(6, 6), Vector2(MAP_SIZE - 6, MAP_SIZE - 6))
			draw_circle(hmp, 4.5, Color("ffd166"))
			draw_circle(hmp, 2.5, Color("ff7b29"))

	# Đồng đội LAN (xanh lá sáng viền trắng — tự kẹp lên rìa nếu đồng đội ở xa!)
	for other in get_tree().get_nodes_in_group("player"):
		if other == player or not is_instance_valid(other) or not (other is Node2D):
			continue
		var omp: Vector2 = center + ((other as Node2D).global_position - p_pos) * scale_f
		omp = omp.clamp(Vector2(6, 6), Vector2(MAP_SIZE - 6, MAP_SIZE - 6))
		var is_down := bool(other.get("is_downed"))
		draw_circle(omp, 4.6, Color("ff4d4d") if is_down else Color.WHITE)
		draw_circle(omp, 3.0, Color("ffd166") if is_down else Color("52e57b"))

	# Người chơi ở tâm
	draw_circle(center, 3.5, Color.WHITE)
	draw_circle(center, 2.0, Color("4ea8ff"))

	# Khung trang trí gỗ-đồng pixel-art 136x136 (B7)
	if _frame_tex:
		draw_texture(_frame_tex, Vector2.ZERO)
	else:
		draw_rect(Rect2(Vector2.ZERO, Vector2(MAP_SIZE, MAP_SIZE)), Color(0.75, 0.72, 0.65, 0.45), false, 1.5)
