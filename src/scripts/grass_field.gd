class_name GrassField
extends Node2D

## Cánh đồng cỏ nổi MultiMeshInstance2D (1 Draw Call duy nhất) & sinh thái vi mô nền:
## - ~720 cụm lá cỏ & hoa dại nhỏ rải tất định trên các ô cỏ quanh camera
## - Đung đưa đồng bộ theo luồng gió thống nhất & rạp xuống khi người chơi / thú bước qua
## - Chim bay cao lướt ngang bầu trời + bóng dưới đất, sương mỏng mặt nước
## - Tự động tắt sạch khi GameState.low_spec == true (F3)

const GRASS_SHADER := preload("res://shaders/grass_blade.gdshader")
const MAX_BLADES := 720
const SCAN_RADIUS_TILES := 8

var _world: Node2D
var _wg: Node2D
var _mm_node: MultiMeshInstance2D
var _mm: MultiMesh
var _grass_mat: ShaderMaterial
var _last_center_tile := Vector2i(999999, 999999)
var _bird_timer := 6.0
var _birds: Array[Dictionary] = []
var _bird_layer: Node2D
var _bird_tex: Texture2D
var _mist_particles: CPUParticles2D
var _ripple_timer := 1.4


func setup(world_ref: Node2D, wg_ref: Node2D) -> void:
	_world = world_ref
	_wg = wg_ref


func _ready() -> void:
	name = "GrassField"
	z_index = -1
	y_sort_enabled = false

	_build_multimesh()
	_build_ambient_life()
	_apply_low_spec(GameState.low_spec)
	GameState.low_spec_changed.connect(_apply_low_spec)


func _apply_low_spec(enabled: bool) -> void:
	visible = not enabled
	if _mm_node:
		_mm_node.visible = not enabled
	if _bird_layer:
		_bird_layer.visible = not enabled
	if _mist_particles:
		_mist_particles.emitting = false
		_mist_particles.visible = not enabled


func _build_multimesh() -> void:
	var tex := _make_grass_clump_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2(16.0, 12.0)
	# Đưa gốc cỏ về sát đáy (y = 0 -> chân cỏ, y = -12 -> ngọn cỏ)
	quad.center_offset = Vector3(0.0, -5.5, 0.0)

	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_2D
	_mm.use_colors = true
	_mm.mesh = quad
	_mm.instance_count = MAX_BLADES
	_mm.visible_instance_count = 0

	_grass_mat = ShaderMaterial.new()
	_grass_mat.shader = GRASS_SHADER

	_mm_node = MultiMeshInstance2D.new()
	_mm_node.name = "GrassBladesMM"
	_mm_node.multimesh = _mm
	_mm_node.texture = tex
	_mm_node.material = _grass_mat
	_mm_node.z_index = -1
	add_child(_mm_node)


func _make_grass_clump_texture() -> Texture2D:
	# Cụm 5 ngọn cỏ mảnh sắc nét kiểu pixel-art HD (16x12), gốc tối AO -> ngọn xanh non
	var img := Image.create(16, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var blades := [
		[3, 11, 1, 5],
		[6, 11, 5, 2],
		[8, 11, 8, 1],
		[10, 11, 12, 3],
		[13, 11, 14, 6],
	]
	for b: Array in blades:
		var x0: int = b[0]
		var y0: int = b[1]
		var x1: int = b[2]
		var y1: int = b[3]
		var steps := maxi(absi(x1 - x0), absi(y1 - y0))
		for s: int in range(steps + 1):
			var t := float(s) / maxf(1.0, float(steps))
			var px := int(round(lerpf(float(x0), float(x1), t)))
			var py := int(round(lerpf(float(y0), float(y1), t)))
			var col := Color("2e6936").lerp(Color("82cc66"), t)
			if px >= 0 and px < 16 and py >= 0 and py < 12:
				img.set_pixel(px, py, col)
				if t < 0.55 and px + 1 < 16:
					img.set_pixel(px + 1, py, col.darkened(0.16))
	return ImageTexture.create_from_image(img)


func _build_ambient_life() -> void:
	_bird_layer = Node2D.new()
	_bird_layer.name = "HighBirds"
	_bird_layer.z_index = 16
	add_child(_bird_layer)

	# Hình bóng chim nhỏ sải cánh mềm (12x6)
	var bi := Image.create(12, 6, false, Image.FORMAT_RGBA8)
	bi.fill(Color(0, 0, 0, 0))
	var pts := [
		Vector2i(1, 2), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 2),
		Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 2),
		Vector2i(8, 1), Vector2i(9, 1), Vector2i(10, 2),
	]
	for pt: Vector2i in pts:
		bi.set_pixel(pt.x, pt.y, Color(0.14, 0.18, 0.28, 0.58))
	_bird_tex = ImageTexture.create_from_image(bi)

	# Sương mỏng là là mặt nước & đầm lầy lúc bình minh / chiều tà / sau mưa
	var mi := Image.create(24, 10, false, Image.FORMAT_RGBA8)
	mi.fill(Color(0, 0, 0, 0))
	for y: int in range(10):
		for x: int in range(24):
			var dx := (float(x) - 11.5) / 11.5
			var dy := (float(y) - 4.5) / 4.5
			var d := sqrt(dx * dx + dy * dy)
			if d < 1.0:
				var a := pow(1.0 - d, 1.8) * 0.16
				mi.set_pixel(x, y, Color(0.90, 0.95, 1.0, a))
	_mist_particles = CPUParticles2D.new()
	_mist_particles.name = "GroundMist"
	_mist_particles.texture = ImageTexture.create_from_image(mi)
	_mist_particles.z_index = 9
	_mist_particles.emitting = false
	_mist_particles.amount = 14
	_mist_particles.lifetime = 6.5
	_mist_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_mist_particles.emission_rect_extents = Vector2(440, 260)
	_mist_particles.direction = Vector2(0.86, 0.34).normalized()
	_mist_particles.spread = 15.0
	_mist_particles.gravity = Vector2.ZERO
	_mist_particles.initial_velocity_min = 10.0
	_mist_particles.initial_velocity_max = 20.0
	_mist_particles.scale_amount_min = 2.6
	_mist_particles.scale_amount_max = 4.8
	_mist_particles.color = Color(0.95, 0.94, 0.88, 0.45)
	add_child(_mist_particles)


func update_lighting(wind_vec: Vector2, sun_warmth: float, wetness: float) -> void:
	if _grass_mat:
		_grass_mat.set_shader_parameter("wind_vec", wind_vec)
		_grass_mat.set_shader_parameter("sun_warmth", sun_warmth)
		_grass_mat.set_shader_parameter("wetness", wetness)


func _process(delta: float) -> void:
	if GameState.low_spec or _world == null or _wg == null:
		return
	var p_raw = _world.get("local_player")
	if not is_instance_valid(p_raw) or not (p_raw is Node2D):
		return
	var p: Node2D = p_raw

	# Cập nhật vị trí người chơi & tối đa 3 con thú gần nhất để cỏ rạp theo bước chân
	if _grass_mat:
		_grass_mat.set_shader_parameter("player_pos", p.global_position)
		var tr_idx := 0
		var far := Vector2(99999.0, 99999.0)
		var tr_pts := [far, far, far]
		for a in get_tree().get_nodes_in_group("animal"):
			if tr_idx >= 3:
				break
			if is_instance_valid(a) and a is Node2D:
				var ap: Vector2 = (a as Node2D).global_position
				if ap.distance_squared_to(p.global_position) < 260.0 * 260.0:
					tr_pts[tr_idx] = ap
					tr_idx += 1
		_grass_mat.set_shader_parameter("trampler_1", tr_pts[0])
		_grass_mat.set_shader_parameter("trampler_2", tr_pts[1])
		_grass_mat.set_shader_parameter("trampler_3", tr_pts[2])

	# Chỉ rải lại MultiMesh khi camera/người chơi sang ô tile mới
	var tm: TileMapLayer = _wg.get("tilemap_layer")
	if tm:
		var center_pos := p.global_position
		var cam := p.get_node_or_null("Camera2D") as Camera2D
		if cam:
			center_pos = cam.get_screen_center_position()
		var ctile := tm.local_to_map(center_pos)
		if ctile != _last_center_tile:
			_last_center_tile = ctile
			_rebuild_grass_around(ctile, tm)

	# Sương mỏng lúc bình minh / chiều tà / rừng ngập mặn / mưa nhẹ
	if _mist_particles:
		_mist_particles.global_position = p.global_position
		var zid := ZoneDB.zone_at_world_pos(p.global_position)
		var p_day := clampf(TimeManager.time_in_day / TimeManager.DAY_LENGTH, 0.0, 1.0)
		var misty_time := (not TimeManager.is_night and (p_day < 0.16 or p_day > 0.72)) or GameState.is_raining or zid == "mangrove_map"
		_mist_particles.emitting = GameState.active and misty_time and zid != "mine_map"

	# Chim bay cao lướt ngang bầu trời (sinh thái vi mô nền)
	_update_high_birds(delta, p.global_position)

	# Vòng gợn cá quẫy nhẹ trên mặt hồ gần đó
	_ripple_timer -= delta
	if _ripple_timer <= 0.0:
		_ripple_timer = randf_range(1.6, 3.0)
		_spawn_ambient_water_ripple(p.global_position, tm)


func _rebuild_grass_around(center_tile: Vector2i, tm: TileMapLayer) -> void:
	var count := 0
	for ty: int in range(center_tile.y - SCAN_RADIUS_TILES, center_tile.y + SCAN_RADIUS_TILES + 1):
		for tx: int in range(center_tile.x - SCAN_RADIUS_TILES, center_tile.x + SCAN_RADIUS_TILES + 1):
			if count >= MAX_BLADES:
				break
			var tile := Vector2i(tx, ty)
			# Chỉ mọc trên ô cỏ thực thụ (atlas coord (2, 1)), bỏ qua nước, cát, đường đá, băng & mỏ
			if tm.get_cell_source_id(tile) == -1:
				continue
			if tm.get_cell_atlas_coords(tile) != Vector2i(2, 1):
				continue
			var zid := ZoneDB.zone_at_tile(tile)
			if zid == "ice_age_map" or zid == "mine_map":
				continue
			if _wg.has_method("_is_village_road_tile") and _wg.call("_is_village_road_tile", tile):
				continue
			if _wg.has_method("_is_reserved_landmark_tile") and _wg.call("_is_reserved_landmark_tile", tile):
				continue
			var occ: Dictionary = _world.get("_occupied")
			if occ and occ.has(tile):
				continue
			var focc: Dictionary = _world.get("_floor_occupied")
			if focc and focc.has(tile):
				continue

			var tile_world := tm.map_to_local(tile)
			# 2-3 cụm cỏ tất định mỗi ô cỏ (hash theo tọa độ để không bao giờ nhảy vị trí khi di chuyển)
			var h0 := _hash(tx * 17 + ty * 31, 1)
			var clumps := 2 if h0 < 0.62 else 3
			for c: int in range(clumps):
				if count >= MAX_BLADES:
					break
				var ox := (_hash(tx * 53 + c * 13, ty * 29 + 7) - 0.5) * 52.0
				var oy := (_hash(tx * 19 + 3, ty * 61 + c * 17) - 0.5) * 48.0
				var sc := lerpf(0.72, 1.18, _hash(tx + c * 7, ty * 11 + 5))
				var flip := -1.0 if _hash(tx * 7 + c, ty * 3) < 0.5 else 1.0
				var pos := tile_world + Vector2(ox, oy)
				var xform := Transform2D(0.0, Vector2(sc * flip, sc), 0.0, pos)
				_mm.set_instance_transform_2d(count, xform)

				# Biến thiên sắc độ tự nhiên (xanh non ấm, xanh rừng mát, đôi khi ửng hoa vàng nhẹ)
				var ch := _hash(tx * 41 + c * 5, ty * 37 + 19)
				var tint := Color(0.92, 1.00, 0.86, 0.92)
				if ch < 0.25:
					tint = Color(0.78, 0.94, 0.80, 0.90)
				elif ch > 0.84:
					tint = Color(1.04, 1.02, 0.78, 0.94)
				_mm.set_instance_color(count, tint)
				count += 1
	_mm.visible_instance_count = count


func _hash(a: int, b: int) -> float:
	var v := sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453
	return v - floorf(v)


func _update_high_birds(delta: float, anchor: Vector2) -> void:
	if not TimeManager.is_night and not GameState.is_raining:
		_bird_timer -= delta
		if _bird_timer <= 0.0 and _birds.size() < 2:
			_bird_timer = randf_range(16.0, 26.0)
			var start_p := anchor + Vector2(-460.0, randf_range(-200.0, 120.0))
			var vel := Vector2(randf_range(42.0, 58.0), randf_range(10.0, 22.0))
			for idx: int in range(2):
				var sp := Sprite2D.new()
				sp.texture = _bird_tex
				sp.scale = Vector2(1.35, 1.35)
				sp.position = start_p + Vector2(-idx * 26.0, idx * 14.0)
				_bird_layer.add_child(sp)
				_birds.append({"node": sp, "vel": vel, "life": 18.0, "phase": float(idx) * 1.4})

	for i: int in range(_birds.size() - 1, -1, -1):
		var b: Dictionary = _birds[i]
		var sp: Sprite2D = b["node"]
		b["life"] = float(b["life"]) - delta
		if not is_instance_valid(sp) or float(b["life"]) <= 0.0:
			if is_instance_valid(sp):
				sp.queue_free()
			_birds.remove_at(i)
			continue
		sp.position += (b["vel"] as Vector2) * delta
		sp.scale.y = 1.05 + sin(Time.get_ticks_msec() * 0.008 + float(b["phase"])) * 0.35


func _spawn_ambient_water_ripple(anchor: Vector2, tm: TileMapLayer) -> void:
	if tm == null or not _wg.has_method("is_water_tile"):
		return
	var base_t := tm.local_to_map(anchor)
	for _try: int in range(4):
		var t := base_t + Vector2i(randi_range(-6, 6), randi_range(-5, 5))
		if _wg.call("is_water_tile", t):
			var pos := tm.map_to_local(t) + Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0))
			VFX.spawn_water_ripple(_world, pos)
			return
