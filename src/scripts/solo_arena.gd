class_name SoloArena
extends Node2D

## Căn phòng Đấu Solo 1v1 khép kín (18x12 ô = 1152x768 px) tại toạ độ (0, 600):
## - Tường đá bao kín 4 phía chặn đạn & nhân vật.
## - 14 vật cản núp chiến thuật (Bao cát hình chữ L, Trụ đá chắn đạn, Thùng gỗ phá được 120 HP).
## - 2 Điểm tiếp tế (Hồi +25 máu & nạp đầy băng mỗi 18s), Cổng Bắc về Làng, Đài Đấu giữa phòng.
## - Hỗ trợ cả PvP 2 người qua LAN lẫn Đấu Sĩ Tập Luyện (Bot) khi thử một mình.

const CENTER_TILE := Vector2i(0, 600)
const HALF_W := 544.0
const HALF_H := 352.0
const WALL_THICK := 44.0
const MAX_LIVES := 5

static var _tex_cache := {}

var _covers: Dictionary = {}        # cover_id (int) -> Dictionary {body, sprite, shape, hp, max_hp, kind, pos}
var _pads: Array = []               # [{pos, ring, cd}]
var _bot: CharacterBody2D = null
var _bot_hp := 100.0
var _bot_lives := MAX_LIVES
var _bot_shoot_cd := 0.0
var _bot_strafe_t := 0.0
var _bot_strafe_dir := 1.0
var _bot_shield_t := 0.0
var _bot_sprite: Sprite2D
var _bot_bar_fill: ColorRect
var _bot_lbl: Label

var _exit_gate: StaticBody2D
var _pedestal: StaticBody2D


func _ready() -> void:
	name = "SoloArena"
	y_sort_enabled = true
	add_to_group("solo_arena")
	_build_floor()
	_build_perimeter_walls()
	_build_tactical_covers()
	_build_supply_pads()
	_build_exit_and_pedestal()
	_build_braziers()


func is_pos_in_arena(world_pos: Vector2) -> bool:
	var lp := world_pos - global_position
	return absf(lp.x) <= HALF_W + 24.0 and absf(lp.y) <= HALF_H + 24.0


func get_spawn_point(slot_index: int) -> Vector2:
	# 8 vị trí xuất phát phân bố đều quanh phòng đấu, đều có bao cát / trụ đá che chắn!
	var spawns: Array[Vector2] = [
		Vector2(-445.0, 0.0),      # 0: Tây (Góc Đỏ)
		Vector2(445.0, 0.0),       # 1: Đông (Góc Xanh)
		Vector2(-445.0, -225.0),   # 2: Tây Bắc
		Vector2(445.0, 225.0),     # 3: Đông Nam
		Vector2(-445.0, 225.0),    # 4: Tây Nam
		Vector2(445.0, -225.0),    # 5: Đông Bắc
		Vector2(-190.0, -260.0),   # 6: Bắc Tây
		Vector2(190.0, 260.0),     # 7: Nam Đông
	]
	return global_position + spawns[posmod(slot_index, spawns.size())]


func pick_respawn_corner(away_from: Vector2) -> Vector2:
	var corners: Array[Vector2] = [
		global_position + Vector2(-445.0, -225.0),
		global_position + Vector2(-445.0, 225.0),
		global_position + Vector2(445.0, -225.0),
		global_position + Vector2(445.0, 225.0),
	]
	var best := corners[0]
	var best_d := -1.0
	for c: Vector2 in corners:
		var d := c.distance_squared_to(away_from)
		if d > best_d:
			best_d = d
			best = c
	return best


# --- 1) SÀN ĐẤU TRƯỜNG NHƯ THẬT & ÁNH SÁNG -----------------------------------

func _build_floor() -> void:
	var floor_node := Node2D.new()
	floor_node.name = "ArenaFloor"
	floor_node.z_index = 0
	floor_node.draw.connect(_draw_arena_floor.bind(floor_node))
	add_child(floor_node)
	floor_node.queue_redraw()


func _draw_arena_floor(canvas: Node2D) -> void:
	var full := Rect2(-HALF_W - WALL_THICK, -HALF_H - WALL_THICK, (HALF_W + WALL_THICK) * 2.0, (HALF_H + WALL_THICK) * 2.0)
	canvas.draw_rect(full, Color("20232b"))
	var inner := Rect2(-HALF_W, -HALF_H, HALF_W * 2.0, HALF_H * 2.0)
	canvas.draw_rect(inner, Color("3c414d"))

	# Gạch đá phiến xen kẽ có biến thiên màu vi mô (nhu-that Prompt 11, 21)
	var ts := 64.0
	var cols := int(ceil((HALF_W * 2.0) / ts))
	var rows := int(ceil((HALF_H * 2.0) / ts))
	for gx: int in range(cols):
		for gy: int in range(rows):
			var rx := -HALF_W + float(gx) * ts
			var ry := -HALF_H + float(gy) * ts
			var rw := minf(ts, HALF_W - rx)
			var rh := minf(ts, HALF_H - ry)
			var h := fmod(absf(sin(float(gx) * 19.7 + float(gy) * 47.3) * 43758.5), 1.0)
			var base := Color("464c59") if ((gx + gy) % 2 == 0) else Color("3e4350")
			var shade := base.lightened((h - 0.5) * 0.08) if h > 0.5 else base.darkened((0.5 - h) * 0.08)
			canvas.draw_rect(Rect2(rx + 1.0, ry + 1.0, rw - 2.0, rh - 2.0), shade)
			# Ron gạch tối mảnh
			canvas.draw_rect(Rect2(rx, ry, rw, rh), Color(0.14, 0.16, 0.20, 0.55), false, 1.5)

	# Vùng Góc Đỏ (Tây) & Góc Xanh (Đông)
	canvas.draw_rect(Rect2(-HALF_W, -HALF_H, 165.0, HALF_H * 2.0), Color(0.85, 0.25, 0.22, 0.14))
	canvas.draw_rect(Rect2(HALF_W - 165.0, -HALF_H, 165.0, HALF_H * 2.0), Color(0.22, 0.52, 0.92, 0.14))
	canvas.draw_line(Vector2(-HALF_W + 165.0, -HALF_H), Vector2(-HALF_W + 165.0, HALF_H), Color(0.95, 0.36, 0.30, 0.45), 3.0)
	canvas.draw_line(Vector2(HALF_W - 165.0, -HALF_H), Vector2(HALF_W - 165.0, HALF_H), Color(0.32, 0.66, 1.0, 0.45), 3.0)

	# Đường chia trung tâm & vòng tròn Đấu Solo
	canvas.draw_line(Vector2(0, -HALF_H), Vector2(0, HALF_H), Color(0.95, 0.85, 0.55, 0.28), 3.0)
	canvas.draw_arc(Vector2.ZERO, 96.0, 0.0, TAU, 48, Color(0.98, 0.78, 0.34, 0.42), 4.0, true)
	canvas.draw_arc(Vector2.ZERO, 76.0, 0.0, TAU, 40, Color(0.98, 0.78, 0.34, 0.20), 2.0, true)

	# Viền AO chân tường tạo chiều sâu phòng kín (nhu-that Prompt 6)
	canvas.draw_rect(Rect2(-HALF_W, -HALF_H, HALF_W * 2.0, 18.0), Color(0.05, 0.06, 0.09, 0.42))
	canvas.draw_rect(Rect2(-HALF_W, HALF_H - 14.0, HALF_W * 2.0, 14.0), Color(0.05, 0.06, 0.09, 0.35))
	canvas.draw_rect(Rect2(-HALF_W, -HALF_H, 16.0, HALF_H * 2.0), Color(0.05, 0.06, 0.09, 0.35))
	canvas.draw_rect(Rect2(HALF_W - 16.0, -HALF_H, 16.0, HALF_H * 2.0), Color(0.05, 0.06, 0.09, 0.35))


func _build_perimeter_walls() -> void:
	var wall_defs := [
		[Vector2(0, -HALF_H - WALL_THICK * 0.5), Vector2(HALF_W * 2.0 + WALL_THICK * 2.0, WALL_THICK)],
		[Vector2(0, HALF_H + WALL_THICK * 0.5), Vector2(HALF_W * 2.0 + WALL_THICK * 2.0, WALL_THICK)],
		[Vector2(-HALF_W - WALL_THICK * 0.5, 0), Vector2(WALL_THICK, HALF_H * 2.0)],
		[Vector2(HALF_W + WALL_THICK * 0.5, 0), Vector2(WALL_THICK, HALF_H * 2.0)],
	]
	for i: int in range(wall_defs.size()):
		var sb := StaticBody2D.new()
		sb.name = "ArenaWall_%d" % i
		sb.collision_layer = 1 | 8
		sb.collision_mask = 0
		sb.position = wall_defs[i][0]
		var sz: Vector2 = wall_defs[i][1]
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = sz
		cs.shape = rect
		sb.add_child(cs)

		var vis := ColorRect.new()
		vis.position = -sz * 0.5
		vis.size = sz
		vis.color = Color("2b303b")
		sb.add_child(vis)
		var top_rim := ColorRect.new()
		top_rim.position = -sz * 0.5 + Vector2(3, 3)
		top_rim.size = sz - Vector2(6, 10)
		top_rim.color = Color("4f5666")
		sb.add_child(top_rim)
		add_child(sb)


# --- 2) CHỖ ĐỂ NÚP CHIẾN THUẬT (BAO CÁT, TRỤ ĐÁ, THÙNG GỖ PHÁ ĐƯỢC) ----------

static func _cover_texture(kind: String) -> Texture2D:
	if _tex_cache.has(kind):
		return _tex_cache[kind]
	var c_out := Color("181425")
	var img: Image
	if kind == "sandbag_v":
		img = Image.create(38, 86, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		# Chồng 4 bao cát dọc kín chắn đạn
		for row: int in range(4):
			var y0 := 4 + row * 19
			for x: int in range(3, 35):
				for y: int in range(y0, y0 + 21):
					var edge := (x == 3 or x == 34 or y == y0 or y == y0 + 20)
					var col := c_out if edge else (Color("d4b886") if y < y0 + 7 else (Color("b59663") if y < y0 + 15 else Color("876b41")))
					img.set_pixel(x, y, col)
			# Dây thắt miệng bao
			for y: int in range(y0 + 3, y0 + 18):
				img.set_pixel(9, y, Color("6e5430"))
				img.set_pixel(28, y, Color("6e5430"))
	elif kind == "sandbag_h":
		img = Image.create(88, 38, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for col_i: int in range(3):
			var x0 := 4 + col_i * 27
			for x: int in range(x0, x0 + 28):
				for y: int in range(4, 34):
					var edge := (x == x0 or x == x0 + 27 or y == 4 or y == 33)
					var col := c_out if edge else (Color("d9be8c") if y < 13 else (Color("b89865") if y < 24 else Color("876b41")))
					img.set_pixel(x, y, col)
	elif kind == "stone_pillar":
		img = Image.create(52, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for x: int in range(4, 48):
			for y: int in range(4, 60):
				var edge := (x == 4 or x == 47 or y == 4 or y == 59)
				var col := c_out if edge else (Color("9ca5b5") if y < 16 else (Color("737b8c") if y < 44 else Color("515766")))
				if not edge and (x < 9 or y == 16 or y == 44):
					col = col.lightened(0.10) if x < 9 else col.darkened(0.18)
				img.set_pixel(x, y, col)
		# Biểu tượng khiên đồng khắc trên trụ đá
		for x: int in range(19, 33):
			for y: int in range(23, 39):
				var rim := (x == 19 or x == 32 or y == 23 or y == 38)
				img.set_pixel(x, y, Color("3c414d") if rim else Color("d4a84a"))
	else:
		# Thùng gỗ chiến trường bọc đai sắt (wooden_crate 50x52)
		img = Image.create(50, 52, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for x: int in range(3, 47):
			for y: int in range(3, 49):
				var edge := (x == 3 or x == 46 or y == 3 or y == 48)
				var border := (x < 9 or x > 40 or y < 9 or y > 42)
				var diag := absi((x - 3) - (y - 3)) <= 2
				var col := c_out if edge else (Color("6e4726") if border else (Color("8c5d34") if diag else Color("b37e49")))
				if not edge and y < 14 and not border:
					col = col.lightened(0.12)
				img.set_pixel(x, y, col)
		# 4 góc bọc sắt & đinh tán
		for cx: int in [5, 39]:
			for cy: int in [5, 41]:
				for dx: int in range(6):
					for dy: int in range(6):
						img.set_pixel(cx + dx, cy + dy, Color("48505e"))
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[kind] = tex
	return tex


func _build_tactical_covers() -> void:
	# Bố trí đối xứng 2 bên để trận Solo 1v1 công bằng tuyệt đối và có nhiều góc núp-lấp-bắn!
	var layout := [
		# 4 lô cốt Bao Cát gần 2 cánh Tây/Đông (núp hồi máu, peek bắn súng!)
		{"id": 1, "kind": "sandbag_v", "pos": Vector2(-335, -145), "size": Vector2(34, 80), "hp": 0.0},
		{"id": 2, "kind": "sandbag_v", "pos": Vector2(-335, 145), "size": Vector2(34, 80), "hp": 0.0},
		{"id": 3, "kind": "sandbag_v", "pos": Vector2(335, -145), "size": Vector2(34, 80), "hp": 0.0},
		{"id": 4, "kind": "sandbag_v", "pos": Vector2(335, 145), "size": Vector2(34, 80), "hp": 0.0},
		# 2 Bao Cát ngang che đường bắn trên/dưới
		{"id": 5, "kind": "sandbag_h", "pos": Vector2(-235, -245), "size": Vector2(82, 32), "hp": 0.0},
		{"id": 6, "kind": "sandbag_h", "pos": Vector2(235, 245), "size": Vector2(82, 32), "hp": 0.0},
		# 4 Trụ Đá kiên cố cắt tầm bắn tỉa xuyên sân
		{"id": 7, "kind": "stone_pillar", "pos": Vector2(-155, -115), "size": Vector2(46, 46), "hp": 0.0},
		{"id": 8, "kind": "stone_pillar", "pos": Vector2(-155, 115), "size": Vector2(46, 46), "hp": 0.0},
		{"id": 9, "kind": "stone_pillar", "pos": Vector2(155, -115), "size": Vector2(46, 46), "hp": 0.0},
		{"id": 10, "kind": "stone_pillar", "pos": Vector2(155, 115), "size": Vector2(46, 46), "hp": 0.0},
		# 6 Thùng Gỗ Chiến Trường (120 HP - bắn hoặc đập Búa Chiến sẽ vỡ, hồi lại khi Đấu lại!)
		{"id": 11, "kind": "wooden_crate", "pos": Vector2(0, -150), "size": Vector2(44, 44), "hp": 120.0},
		{"id": 12, "kind": "wooden_crate", "pos": Vector2(0, 150), "size": Vector2(44, 44), "hp": 120.0},
		{"id": 13, "kind": "wooden_crate", "pos": Vector2(-255, 0), "size": Vector2(44, 44), "hp": 120.0},
		{"id": 14, "kind": "wooden_crate", "pos": Vector2(255, 0), "size": Vector2(44, 44), "hp": 120.0},
		{"id": 15, "kind": "wooden_crate", "pos": Vector2(-88, 0), "size": Vector2(44, 44), "hp": 120.0},
		{"id": 16, "kind": "wooden_crate", "pos": Vector2(88, 0), "size": Vector2(44, 44), "hp": 120.0},
	]
	for item: Dictionary in layout:
		var cid := int(item["id"])
		var kind := String(item["kind"])
		var sz: Vector2 = item["size"]
		var max_hp := float(item["hp"])

		var body := StaticBody2D.new()
		body.name = "SoloCover_%d" % cid
		body.position = item["pos"]
		body.collision_layer = 1 | 8
		body.collision_mask = 0
		body.add_to_group("solo_cover")
		body.set_meta("cover_id", cid)
		body.set_meta("destructible", max_hp > 0.0)

		if not GameState.low_spec:
			VFX.add_drop_shadow(body, Vector2(sz.x + 10.0, sz.y * 0.45), Vector2(0, sz.y * 0.35))

		var spr := Sprite2D.new()
		spr.texture = _cover_texture(kind)
		spr.offset = Vector2(0, -6) if kind == "stone_pillar" else Vector2(0, -2)
		body.add_child(spr)

		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = sz
		cs.shape = rect
		body.add_child(cs)
		add_child(body)

		_covers[cid] = {
			"body": body,
			"sprite": spr,
			"shape": cs,
			"hp": max_hp,
			"max_hp": max_hp,
			"kind": kind,
			"pos": item["pos"],
		}


func damage_cover(cover_id: int, dmg: float, broadcast: bool = true) -> void:
	if not _covers.has(cover_id):
		return
	var entry: Dictionary = _covers[cover_id]
	var max_hp := float(entry["max_hp"])
	if max_hp <= 0.0:
		# Bao cát / trụ đá kiên cố -> chỉ bắn tia bụi/lửa
		var b_pos: Vector2 = (entry["body"] as Node2D).global_position
		VFX.spawn_sparks(self, b_pos + Vector2(0, -10), Color("ffd9a0"), 5)
		return
	var cur_hp := float(entry["hp"])
	if cur_hp <= 0.0:
		return
	cur_hp = maxf(0.0, cur_hp - dmg)
	entry["hp"] = cur_hp
	var body: StaticBody2D = entry["body"]
	var spr: Sprite2D = entry["sprite"]
	var cs: CollisionShape2D = entry["shape"]
	VFX.spawn_burst(self, body.global_position + Vector2(0, -8), Color("b37e49"), 7, 90.0, 0.8, 130.0)
	if cur_hp <= 0.0:
		spr.visible = false
		body.collision_layer = 0
		cs.set_deferred("disabled", true)
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_bullet_impact(), body.global_position, 0.72, -2.0)
	else:
		var ratio := cur_hp / max_hp
		spr.modulate = Color(1.5, 1.15, 0.95)
		var tw := body.create_tween()
		tw.tween_property(spr, "modulate", Color(1.0, 0.72 + 0.28 * ratio, 0.72 + 0.28 * ratio), 0.14)
	if broadcast:
		var w := get_tree().get_first_node_in_group("world")
		if w and w.has_method("broadcast_solo_cover_damage"):
			w.broadcast_solo_cover_damage(cover_id, dmg)


func reset_covers() -> void:
	for cid in _covers.keys():
		var entry: Dictionary = _covers[cid]
		var max_hp := float(entry["max_hp"])
		entry["hp"] = max_hp
		var body: StaticBody2D = entry["body"]
		var spr: Sprite2D = entry["sprite"]
		var cs: CollisionShape2D = entry["shape"]
		spr.visible = true
		spr.modulate = Color.WHITE
		body.collision_layer = 1 | 8
		cs.set_deferred("disabled", false)


# --- 3) ĐIỂM TIẾP TẾ, CỔNG THOÁT & ĐÀI ĐẤU TRUNG TÂM ------------------------

func _build_supply_pads() -> void:
	for py: float in [-240.0, 240.0]:
		var pnode := Node2D.new()
		pnode.position = Vector2(0.0, py)
		pnode.z_index = 0
		var lbl := Label.new()
		lbl.text = "✚ +25 HP & Đạn"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.position = Vector2(-56, -30)
		lbl.custom_minimum_size = Vector2(112, 0)
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", Color("72efdd"))
		lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		lbl.add_theme_constant_override("outline_size", 3)
		pnode.add_child(lbl)
		pnode.draw.connect(func() -> void:
			var ready: bool = float(pnode.get_meta("cd", 0.0)) <= 0.0
			var col := Color(0.28, 0.92, 0.72, 0.65) if ready else Color(0.45, 0.48, 0.54, 0.35)
			pnode.draw_circle(Vector2.ZERO, 20.0, Color(col.r, col.g, col.b, 0.18))
			pnode.draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 28, col, 2.5, true)
		)
		pnode.set_meta("cd", 0.0)
		add_child(pnode)
		_pads.append({"node": pnode, "lbl": lbl, "cd": 0.0})


func _build_exit_and_pedestal() -> void:
	# Cổng thoát phía Bắc (về Làng Bồ Câu, khôi phục túi đồ sinh tồn!)
	_exit_gate = StaticBody2D.new()
	_exit_gate.name = "SoloExitGate"
	_exit_gate.position = Vector2(0, -HALF_H + 34.0)
	_exit_gate.collision_layer = 2
	_exit_gate.collision_mask = 0
	_exit_gate.add_to_group("landmark")
	_exit_gate.set_script(preload("res://scripts/solo_arena_interact.gd"))
	_exit_gate.set("action_kind", "exit")
	var espr := Sprite2D.new()
	espr.texture = load("res://assets/map_portal.png")
	espr.scale = Vector2(0.82, 0.82)
	espr.offset = Vector2(0, -18)
	_exit_gate.add_child(espr)
	var ecs := CollisionShape2D.new()
	var er := RectangleShape2D.new()
	er.size = Vector2(46, 26)
	ecs.shape = er
	_exit_gate.add_child(ecs)
	var elbl := Label.new()
	elbl.text = "⛩ Về Làng Bồ Câu [E]"
	elbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elbl.position = Vector2(-90, -58)
	elbl.custom_minimum_size = Vector2(180, 0)
	elbl.add_theme_font_size_override("font_size", 11)
	elbl.add_theme_color_override("font_color", Color("8ee88e"))
	elbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	elbl.add_theme_constant_override("outline_size", 4)
	_exit_gate.add_child(elbl)
	add_child(_exit_gate)

	# Đài điều khiển ở chính giữa (Đấu lại 5 Mạng / Gọi Đấu sĩ tập luyện khi đi một mình)
	_pedestal = StaticBody2D.new()
	_pedestal.name = "SoloCenterPedestal"
	_pedestal.position = Vector2(0, 0)
	_pedestal.collision_layer = 2
	_pedestal.collision_mask = 0
	_pedestal.add_to_group("landmark")
	_pedestal.set_script(preload("res://scripts/solo_arena_interact.gd"))
	_pedestal.set("action_kind", "pedestal")
	var pcs := CollisionShape2D.new()
	var pc := CircleShape2D.new()
	pc.radius = 20.0
	pcs.shape = pc
	_pedestal.add_child(pcs)
	var plbl := Label.new()
	plbl.text = "⚔ Đài Solo 5 Mạng [E]"
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plbl.position = Vector2(-90, -34)
	plbl.custom_minimum_size = Vector2(180, 0)
	plbl.add_theme_font_size_override("font_size", 10)
	plbl.add_theme_color_override("font_color", Color("ffd166"))
	plbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	plbl.add_theme_constant_override("outline_size", 3)
	_pedestal.add_child(plbl)
	add_child(_pedestal)


func _build_braziers() -> void:
	if not ResourceLoader.exists("res://assets/light_soft.png"):
		return
	var ltex := load("res://assets/light_soft.png") as Texture2D
	for bp: Vector2 in [
		Vector2(-490, -300), Vector2(0, -300), Vector2(490, -300),
		Vector2(-490, 300), Vector2(0, 300), Vector2(490, 300),
	]:
		var pl := PointLight2D.new()
		pl.texture = ltex
		pl.position = bp
		pl.color = Color(1.0, 0.78, 0.48)
		pl.texture_scale = 2.8
		pl.energy = 0.65
		add_child(pl)


func _physics_process(delta: float) -> void:
	if not GameState.in_solo_arena:
		return
	# Cập nhật 2 điểm tiếp tế
	var w := get_tree().get_first_node_in_group("world")
	var lp: Node2D = w.local_player if (w and is_instance_valid(w.local_player)) else null
	for p: Dictionary in _pads:
		var cd := float(p["cd"])
		var pnode: Node2D = p["node"]
		var lbl: Label = p["lbl"]
		if cd > 0.0:
			cd = maxf(0.0, cd - delta)
			p["cd"] = cd
			pnode.set_meta("cd", cd)
			lbl.text = "⏳ %ds" % int(ceilf(cd))
			pnode.queue_redraw()
		else:
			lbl.text = "✚ +25 HP & Đạn"
			if lp != null and lp.global_position.distance_to(pnode.global_position) < 28.0:
				p["cd"] = 18.0
				pnode.set_meta("cd", 18.0)
				pnode.queue_redraw()
				GameState.heal(25.0)
				for gid: String in GunDB.GUNS.keys():
					if GameState.count(gid) > 0:
						GameState.gun_mags[gid] = int(GunDB.GUNS[gid]["mag"])
				GameState.gun_changed.emit()
				VFX.spawn_floating_text(self, lp.global_position + Vector2(0, -24), "✚ +25 HP & Đầy băng!", Color("72efdd"))
				EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_revive(), lp.global_position, 1.1, -6.0)

	# Cập nhật Đấu Sĩ Tập Luyện (Bot) nếu đang bật (chỉ chạy khi chơi 1 mình)
	if is_instance_valid(_bot):
		_tick_practice_bot(delta, lp)


# --- 4) ĐẤU SĨ TẬP LUYỆN (SINGLEPLAYER PRACTICE DUELIST — 5 MẠNG) -----------

func has_practice_bot() -> bool:
	return is_instance_valid(_bot)


func get_bot_lives() -> int:
	return _bot_lives


func toggle_practice_bot() -> void:
	if is_instance_valid(_bot):
		dismiss_practice_bot()
		GameState.message_requested.emit("Đã tắt Đấu sĩ tập luyện.", Color("d8e2dc"))
		return
	spawn_practice_bot()


func dismiss_practice_bot() -> void:
	if is_instance_valid(_bot):
		_bot.queue_free()
	_bot = null


func spawn_practice_bot() -> void:
	dismiss_practice_bot()
	_bot_hp = 100.0
	_bot_lives = MAX_LIVES
	_bot_shoot_cd = 1.2
	_bot_shield_t = 1.5

	_bot = CharacterBody2D.new()
	_bot.name = "SoloPracticeBot"
	_bot.position = Vector2(445.0, 0.0)
	_bot.collision_layer = 2
	_bot.collision_mask = 1 | 8
	_bot.add_to_group("solo_bot")
	_bot.set_meta("is_solo_bot", true)

	_bot_sprite = Sprite2D.new()
	_bot_sprite.texture = GameState.get_character_texture("gunsmith")
	_bot_sprite.hframes = 6
	_bot_sprite.vframes = 6
	_bot_sprite.frame = 0
	_bot_sprite.offset = Vector2(0, -14)
	_bot.add_child(_bot_sprite)

	var cs := CollisionShape2D.new()
	var cap := CircleShape2D.new()
	cap.radius = 12.0
	cs.shape = cap
	cs.position = Vector2(0, -6)
	_bot.add_child(cs)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0, 0, 0, 0.78)
	bar_bg.position = Vector2(-20, -40)
	bar_bg.size = Vector2(40, 5)
	_bot.add_child(bar_bg)
	_bot_bar_fill = ColorRect.new()
	_bot_bar_fill.color = Color("ff5c5c")
	_bot_bar_fill.position = Vector2(-19, -39)
	_bot_bar_fill.size = Vector2(38, 3)
	_bot.add_child(_bot_bar_fill)

	_bot_lbl = Label.new()
	_bot_lbl.text = "🤖 Đấu Sĩ Tập (%d ♥)" % _bot_lives
	_bot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bot_lbl.position = Vector2(-72, -58)
	_bot_lbl.custom_minimum_size = Vector2(144, 0)
	_bot_lbl.add_theme_font_size_override("font_size", 10)
	_bot_lbl.add_theme_color_override("font_color", Color("ff8c42"))
	_bot_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_bot_lbl.add_theme_constant_override("outline_size", 3)
	_bot.add_child(_bot_lbl)
	add_child(_bot)

	GameState.message_requested.emit("🤖 Đấu Sĩ Tập Luyện đã vào sân (5 Mạng)! Dùng Súng, Búa Chiến & chỗ núp để so tài!", Color("ffd166"))
	EventBus.play_sfx.emit(ProceduralAudio.sfx_arena_horn(), 1.0, -4.0)


func damage_practice_bot(dmg: float, from_pos: Vector2, weapon_label: String) -> void:
	if not is_instance_valid(_bot) or _bot_shield_t > 0.0:
		return
	_bot_hp = maxf(0.0, _bot_hp - dmg)
	var away := (_bot.global_position - from_pos).normalized()
	_bot.velocity += away * 150.0
	if _bot_sprite:
		_bot_sprite.modulate = Color(2.0, 1.3, 1.3)
		var tw := _bot.create_tween()
		tw.tween_property(_bot_sprite, "modulate", Color.WHITE, 0.14)
	if _bot_bar_fill:
		_bot_bar_fill.size.x = 38.0 * (_bot_hp / 100.0)
	if _bot_hp <= 0.0:
		_bot_lives = maxi(0, _bot_lives - 1)
		VFX.spawn_burst(self, _bot.global_position + Vector2(0, -12), Color("ff6b6b"), 14, 120.0, 0.9, 140.0)
		EventBus.play_sfx.emit(ProceduralAudio.sfx_arena_horn(), 1.15, -4.0)
		if _bot_lives <= 0:
			GameState.message_requested.emit("🏆 CHIẾN THẮNG SOLO! Bạn đã hạ gục Đấu Sĩ Tập Luyện bằng %s!" % weapon_label, Color("8ee88e"))
			dismiss_practice_bot()
			var w := get_tree().get_first_node_in_group("world")
			if w and w.has_method("_set_solo_winner"):
				w.call("_set_solo_winner", GameState.player_name)
		else:
			_bot_hp = 100.0
			_bot_shield_t = 2.0
			_bot.global_position = pick_respawn_corner(from_pos)
			if _bot_bar_fill:
				_bot_bar_fill.size.x = 38.0
			if _bot_lbl:
				_bot_lbl.text = "🤖 Đấu Sĩ Tập (%d ♥)" % _bot_lives
			GameState.message_requested.emit("⚔ Hạ gục Đấu Sĩ Tập bằng %s! (Bot còn %d ♥)" % [weapon_label, _bot_lives], Color("ffd166"))


func _tick_practice_bot(delta: float, lp: Node2D) -> void:
	if lp == null or not is_pos_in_arena(lp.global_position):
		return
	_bot_shield_t = maxf(0.0, _bot_shield_t - delta)
	_bot_shoot_cd = maxf(0.0, _bot_shoot_cd - delta)
	_bot_strafe_t -= delta
	if _bot_strafe_t <= 0.0:
		_bot_strafe_t = randf_range(1.1, 2.2)
		_bot_strafe_dir = -_bot_strafe_dir

	var to_p := lp.global_position - _bot.global_position
	var dist := to_p.length()
	var dir := to_p.normalized() if dist > 1.0 else Vector2.LEFT
	var perp := Vector2(-dir.y, dir.x) * _bot_strafe_dir
	var move_dir := (dir * 0.55 + perp * 0.85).normalized() if dist > 175.0 else ((-dir * 0.35 + perp * 0.92).normalized() if dist < 110.0 else perp)
	_bot.velocity = _bot.velocity.lerp(move_dir * 112.0, clampf(delta * 7.0, 0.0, 1.0))
	_bot.move_and_slide()
	if _bot_sprite:
		_bot_sprite.flip_h = dir.x < 0.0

	if _bot_shoot_cd <= 0.0 and dist < 460.0:
		_bot_shoot_cd = randf_range(0.75, 1.25)
		var origin := _bot.global_position + Vector2(0, -12)
		var target_p := lp.global_position + Vector2(0, -10)
		var space := get_world_2d().direct_space_state
		var q := PhysicsRayQueryParameters2D.create(origin, target_p, 1 | 2 | 8, [_bot.get_rid()])
		var hit := space.intersect_ray(q)
		var end_p := target_p
		if not hit.is_empty():
			end_p = hit["position"]
			var col: Object = hit["collider"]
			if col == lp:
				GameState.hurt(11.0, "Trúng đạn của Đấu Sĩ Tập Luyện!")
				VFX.spawn_hit_ring(self, end_p)
			elif col is StaticBody2D and col.has_meta("cover_id"):
				damage_cover(int(col.get_meta("cover_id")), 12.0, false)
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_gun("pistol"), origin, 1.0, -4.0)
		var line := Line2D.new()
		line.top_level = true
		line.z_index = 12
		line.width = 1.6
		line.default_color = Color(1.0, 0.72, 0.45, 0.9)
		line.points = PackedVector2Array([origin, end_p])
		add_child(line)
		var tw := line.create_tween()
		tw.tween_property(line, "modulate:a", 0.0, 0.09)
		tw.tween_callback(line.queue_free)
