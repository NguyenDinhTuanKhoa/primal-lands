extends Node

## Kịch bản chụp 4 góc máy cố định (Trước / Vòng 1-3 / Sau) và đo FPS đồng bộ GPU 200 frame.
## Chạy: D:\Godot_v4.7-stable_win64_console.exe --path d:\primal-lands\src --resolution 1280x720 res://tests/nhu_that_capture.tscn -- --mode=before

const OUT_DIR := "D:/primal-lands/nhu-that/"
const FIXED_SEED := 20260812

var _world: Node
var _hud: Node
var _mode := "before"
var _prefix := "truoc"
var _run_bench := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_parse_args()

	GameState.low_spec = false
	GameState.load_on_start = false

	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)
	_hud = _world.get_node("HUD")

	await _wait_frames(8)
	if _hud and _hud.has_method("_on_intro_dismissed"):
		_hud.call("_on_intro_dismissed")
	await _wait_frames(4)

	# Khóa seed cố định để 100% cây cối & địa hình khớp tuyệt đối giữa Trước và Sau
	if _world.world_generation and _world.world_generation.has_method("reset_with_seed"):
		_world.world_generation.reset_with_seed(FIXED_SEED)
		_world.current_world_seed = FIXED_SEED
	elif _world.world_generation:
		_world.world_generation.world_seed = FIXED_SEED

	# Tắt tự động đổi thời tiết & sinh thú/quái ngẫu nhiên trong lúc chụp ảnh đối chứng
	_world.set("_weather_timer", 99999.0)
	_world.set("_animal_timer", 99999.0)
	_world.set("_enemy_timer", 99999.0)
	_world.set("_raptor_timer", 99999.0)
	GameState.is_raining = false
	TimeManager.active = false

	# Dọn bớt thú sinh ngẫu nhiên nếu có để 4 góc chụp hoàn toàn tất định
	for a in get_tree().get_nodes_in_group("animal"):
		if is_instance_valid(a):
			a.queue_free()
	await _wait_frames(2)

	var p: Node2D = _world.local_player
	if p and p.has_node("Camera2D"):
		var cam := p.get_node("Camera2D") as Camera2D
		cam.position_smoothing_enabled = false

	# Chuẩn bị đạo cụ cố định tại các góc chụp
	await _prepare_scene_props()

	if _mode == "creatures":
		await _capture_creatures_showcase()
		print("[NHU_THAT_DONE] mode=%s prefix=%s" % [_mode, _prefix])
		get_tree().quit(0)
		return

	# Góc 1: Toàn cảnh Quảng Trường Làng Bồ Câu & Nắng Chiều Vàng
	await _setup_shot(
		Vector2(-64, 156),
		Vector2(1.55, 1.55),
		false,
		TimeManager.DAY_LENGTH * 0.72,
		false,
		Vector2(-64, 178)
	)
	_dismiss_pause_if_open()
	if _run_bench:
		await _run_gpu_benchmark()
	_dismiss_pause_if_open()
	await _capture_and_analyze("%s-1" % _prefix)

	# === GÓC 2: Cận cảnh Nhân Vật, Nông Trại, Công Trình Gỗ & Chân Cây ===
	await _setup_shot(
		Vector2(130, 140),
		Vector2(2.35, 2.35),
		false,
		TimeManager.DAY_LENGTH * 0.68,
		false,
		Vector2(114, 148)
	)
	await _capture_and_analyze("%s-2" % _prefix)

	# === GÓC 3: Bờ Hồ, Mặt Nước, Bọt Sóng, Xác Tàu & Rừng Cây ===
	await _setup_shot(
		Vector2(455, 185),
		Vector2(1.75, 1.75),
		false,
		TimeManager.DAY_LENGTH * 0.74,
		false,
		Vector2(412, 198)
	)
	await _capture_and_analyze("%s-3" % _prefix)

	# === GÓC 4: Đêm Lửa Trại, Đèn Lồng & Rừng Đêm Điện Ảnh ===
	await _setup_shot(
		Vector2(-150, 320),
		Vector2(1.85, 1.85),
		true,
		TimeManager.DAY_LENGTH + 18.0,
		false,
		Vector2(-170, 336)
	)
	await _capture_and_analyze("%s-4" % _prefix)

	if _mode == "rain":
		# Chụp kiểm tra trạng thái mưa ướt & vũng nước phản chiếu
		await _setup_shot(
			Vector2(-64, 156),
			Vector2(1.65, 1.65),
			false,
			TimeManager.DAY_LENGTH * 0.55,
			true,
			Vector2(-64, 178)
		)
		await get_tree().create_timer(1.6).timeout
		await _capture_and_analyze("kiemtra-mua")

	print("[NHU_THAT_DONE] mode=%s prefix=%s" % [_mode, _prefix])
	get_tree().quit(0)


func _parse_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--mode="):
			_mode = arg.substr(7).strip_edges().to_lower()
	match _mode:
		"before":
			_prefix = "truoc"
			_run_bench = true
		"round1":
			_prefix = "vong1"
			_run_bench = false
		"round2":
			_prefix = "vong2"
			_run_bench = false
		"round3":
			_prefix = "vong3"
			_run_bench = false
		"rain":
			_prefix = "vong3"
			_run_bench = false
		"after":
			_prefix = "sau"
			_run_bench = true
		_:
			_prefix = _mode
			_run_bench = false


func _prepare_scene_props() -> void:
	var tilemap: TileMapLayer = _world.world_generation.tilemap_layer
	var structures: Node2D = _world.entity_container
	var p: Node2D = _world.local_player
	if p:
		p.global_position = Vector2(128, 128)
	await _wait_chunks_ready()

	# Góc 2 (quanh tile (2, 2) -> px (128, 128)): hàng rào gỗ, đất trồng, lửa trại, lò nung & 2 thú
	var base_tile := Vector2i(2, 2)
	for tx: int in range(base_tile.x - 1, base_tile.x + 3):
		for ty: int in range(base_tile.y - 1, base_tile.y + 3):
			var t := Vector2i(tx, ty)
			if _world.world_generation.tile_nodes.has(t):
				var existing: Node = _world.world_generation.tile_nodes[t]
				if is_instance_valid(existing) and existing.get("item_id") != null:
					existing.queue_free()
					_world.world_generation.tile_nodes.erase(t)
	await _wait_frames(2)

	var wall_script := load("res://scripts/wall.gd")
	for wx: int in range(base_tile.x - 1, base_tile.x + 2):
		var w: Node2D = wall_script.new()
		structures.add_child(w)
		w.global_position = tilemap.map_to_local(Vector2i(wx, base_tile.y - 1))

	var farm_script := load("res://scripts/farm_plot.gd")
	var f1: Node2D = farm_script.new()
	structures.add_child(f1)
	f1.global_position = tilemap.map_to_local(base_tile + Vector2i(0, 1))
	if f1.has_method("plant"):
		f1.call("plant")
		if f1.get("stage") != null:
			f1.set("stage", 2)
			if f1.has_method("_refresh"):
				f1.call("_refresh")

	var f2: Node2D = farm_script.new()
	structures.add_child(f2)
	f2.global_position = tilemap.map_to_local(base_tile + Vector2i(1, 1))
	if f2.has_method("plant"):
		f2.call("plant")

	var furnace_script := load("res://scripts/furnace.gd")
	var fn: Node2D = furnace_script.new()
	structures.add_child(fn)
	fn.global_position = tilemap.map_to_local(base_tile + Vector2i(2, 0))

	# Lửa trại + cột đuốc ở Góc 4 (gần Cửa Hàng Súng Đạn (-5, 8) -> px (-288, 544), và sân phía Bắc (-2, 5) -> px (-128, 320))
	var camp_script := load("res://scripts/campfire.gd")
	var cf_day: Node2D = camp_script.new()
	structures.add_child(cf_day)
	cf_day.global_position = Vector2(180, 168)

	var cf_night: Node2D = camp_script.new()
	structures.add_child(cf_night)
	cf_night.global_position = Vector2(-130, 316)

	var torch_script := load("res://scripts/torch_post.gd")
	var tp1: Node2D = torch_script.new()
	structures.add_child(tp1)
	tp1.global_position = Vector2(-224, 340)

	var tp2: Node2D = torch_script.new()
	structures.add_child(tp2)
	tp2.global_position = Vector2(-60, 290)

	# Sinh vài con thú cố định đứng yên (tắt AI lang thang để ảnh Trước/Sau khớp nhau)
	var fixed_animals := [
		["sheep", Vector2(76, 158)],
		["fowl", Vector2(158, 186)],
		["pigeon", Vector2(-24, 132)],
		["horse", Vector2(-150, 180)],
		["deer", Vector2(360, 160)],
	]
	for item: Array in fixed_animals:
		if _world.has_method("_spawn_animal"):
			_world.call("_spawn_animal", item[1], String(item[0]))
	await _wait_frames(3)
	for a in get_tree().get_nodes_in_group("animal"):
		if is_instance_valid(a):
			a.set_physics_process(false)


func _dismiss_pause_if_open() -> void:
	if _hud:
		if _hud.get("_paused"):
			_hud.call("_toggle_pause")
		var pp: Control = _hud.get("_pause_panel")
		if pp:
			pp.visible = false
	get_tree().paused = false


func _setup_shot(cam_pos: Vector2, zoom_val: Vector2, night: bool, t_day: float, raining: bool, player_pos: Vector2) -> void:
	_dismiss_pause_if_open()
	var p: Node2D = _world.local_player
	TimeManager.apply_network_time(1, t_day, night)
	GameState.is_raining = raining
	if p:
		p.global_position = player_pos
		if p.has_node("Camera2D"):
			var cam := p.get_node("Camera2D") as Camera2D
			cam.position_smoothing_enabled = false
			cam.offset = Vector2.ZERO
			cam.zoom = zoom_val
			cam.global_position = cam_pos
			cam.reset_smoothing()
	await _wait_chunks_ready()
	_dismiss_pause_if_open()
	TimeManager.apply_network_time(1, t_day, night)
	VFX.update_environment_shadows()
	await _wait_frames(18)
	_dismiss_pause_if_open()
	await _wait_frames(2)


func _wait_chunks_ready() -> void:
	if _world and _world.world_generation:
		_world.world_generation.last_player_chunk = Vector2i(999999, 999999)
	await _wait_frames(3)
	var guard := 0
	while _world and _world.world_generation and _world.world_generation.is_updating and guard < 180:
		await get_tree().process_frame
		guard += 1
	await _wait_frames(6)


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await get_tree().process_frame


func _run_gpu_benchmark() -> void:
	var prev_vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0

	# 15 frame làm nóng
	for _w: int in range(15):
		await RenderingServer.frame_post_draw

	var deltas_ms: Array[float] = []
	deltas_ms.resize(200)
	var prev_us := Time.get_ticks_usec()
	for i: int in range(200):
		await RenderingServer.frame_post_draw
		# Đọc 1 pixel từ framebuffer để ép GPU hoàn tất render thật (chống ảo giác FPS CPU-only)
		var _px := get_viewport().get_texture().get_image().get_pixel(0, 0)
		var now_us := Time.get_ticks_usec()
		deltas_ms[i] = float(now_us - prev_us) / 1000.0
		prev_us = now_us

	DisplayServer.window_set_vsync_mode(prev_vsync)
	deltas_ms.sort()
	var median_ms: float = (deltas_ms[99] + deltas_ms[100]) * 0.5
	var p95_ms: float = deltas_ms[190]
	var median_fps: float = 1000.0 / maxf(0.001, median_ms)
	print("[NHU_THAT_BENCH] mode=%s median_fps=%.1f median_ms=%.2f p95_ms=%.2f" % [_mode, median_fps, median_ms, p95_ms])


func _capture_and_analyze(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out_path := OUT_DIR + filename + ".png"
	img.save_png(out_path)

	# Tự kiểm định độ cháy sáng (<1% pixel trắng 255) & sàn tối (Prompt 74 & 77)
	var w := img.get_width()
	var h := img.get_height()
	var step := 4
	var total := 0
	var pure_white := 0
	var lumas: Array[int] = []
	for y: int in range(0, h, step):
		for x: int in range(0, w, step):
			var c := img.get_pixel(x, y)
			var l := int(round((c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722) * 255.0))
			lumas.append(l)
			if c.r >= 0.996 and c.g >= 0.996 and c.b >= 0.996:
				pure_white += 1
			total += 1
	lumas.sort()
	var p01: int = lumas[maxi(0, int(float(total) * 0.01))]
	var p50: int = lumas[total / 2]
	var p99: int = lumas[mini(total - 1, int(float(total) * 0.99))]
	var white_pct := float(pure_white) * 100.0 / maxf(1.0, float(total))
	print("[NHU_THAT_SHOT] %s -> white255=%.2f%% luma(p01=%d, p50=%d, p99=%d)" % [filename, white_pct, p01, p50, p99])


func _capture_creatures_showcase() -> void:
	# Dọn thú cũ và bày sân khấu cận cảnh 5 nhân vật mới + 12 loài động vật mới dưới nắng chiều vàng
	for a in get_tree().get_nodes_in_group("animal"):
		if is_instance_valid(a):
			a.queue_free()
	await _wait_frames(2)

	var entities: Node2D = _world.entity_container
	# 1) Bày 5 nhân vật chơi mới + Chó Phú Quốc, Mèo Tam Thể, Trâu Nước quanh quảng trường (x=-120..120, y=120..210)
	var char_show := [
		["explorer", "Nhà Thám Hiểm", Color("0047aa"), Color("1c75fd"), Color("4d2689"), Vector2(-115, 130)],
		["ranger", "Nữ Kiểm Lâm", Color("6b3e26"), Color("2ea852"), Color("365c3a"), Vector2(-60, 130)],
		["hunter", "Thợ Săn", Color("22242c"), Color("f09b28"), Color("69462b"), Vector2(-5, 130)],
		["scholar", "Học Giả", Color("d8e2ec"), Color("8042c7"), Color("2a2d34"), Vector2(50, 130)],
		["glacier", "Chiến Binh Băng", Color("e8c24a"), Color("1c75fd"), Color("2b508a"), Vector2(105, 130)],
	]
	var recolor_sh := preload("res://shaders/player_recolor.gdshader")
	for row: Array in char_show:
		var holder := Node2D.new()
		holder.position = row[5] as Vector2
		entities.add_child(holder)
		VFX.add_drop_shadow(holder, Vector2(24, 11), Vector2(0, 2))
		var sp := Sprite2D.new()
		sp.texture = GameState.get_character_texture(String(row[0]))
		sp.hframes = 6
		sp.vframes = 6
		sp.frame = 0
		sp.offset = Vector2(0, -14)
		var mat := ShaderMaterial.new()
		mat.shader = recolor_sh
		mat.set_shader_parameter("hair_color", row[2])
		mat.set_shader_parameter("shirt_color", row[3])
		mat.set_shader_parameter("pants_color", row[4])
		sp.material = mat
		holder.add_child(sp)
		VFX.attach_sun_shadow(holder, sp, 2.0)

	var wave1 := [
		["dog", Vector2(-95, 190)],
		["cat", Vector2(-40, 192)],
		["buffalo", Vector2(25, 192)],
		["ostrich", Vector2(95, 192)],
	]
	for item: Array in wave1:
		_world.call("_spawn_animal", item[1], String(item[0]))
	await _wait_frames(3)
	for a in get_tree().get_nodes_in_group("animal"):
		if is_instance_valid(a):
			a.set_physics_process(false)

	await _setup_shot(Vector2(0, 160), Vector2(2.35, 2.35), false, TimeManager.DAY_LENGTH * 0.72, false, Vector2(-180, 160))
	await _capture_and_analyze("nhan-vat-moi")

	# 2) Bày 5 loài thú rừng/bắc cực lớn + Thiên Nga, Cá Đuối, Ếch Xanh bên bờ hồ
	for a in get_tree().get_nodes_in_group("animal"):
		if is_instance_valid(a):
			a.queue_free()
	await _wait_frames(2)

	var wave2 := [
		["elephant", Vector2(445, 118)],
		["tiger", Vector2(525, 128)],
		["bear", Vector2(520, 198)],
		["snow_leopard", Vector2(445, 224)],
		["eagle", Vector2(465, 172)],
	]
	for item: Array in wave2:
		_world.call("_spawn_animal", item[1], String(item[0]))
	var aq_script := preload("res://scripts/aquatic_creature.gd")
	for aq_item: Array in [["swan", Vector2(600, 155)], ["manta_ray", Vector2(645, 215)], ["frog", Vector2(580, 225)]]:
		var aq: Node2D = aq_script.new()
		aq.call("setup", String(aq_item[0]), Vector2i(10, 3))
		entities.add_child(aq)
		aq.global_position = aq_item[1] as Vector2
	await _wait_frames(3)
	for a in get_tree().get_nodes_in_group("animal"):
		if is_instance_valid(a):
			a.set_physics_process(false)

	await _setup_shot(Vector2(500, 180), Vector2(2.05, 2.05), false, TimeManager.DAY_LENGTH * 0.72, false, Vector2(320, 180))
	await _capture_and_analyze("dong-vat-moi")
