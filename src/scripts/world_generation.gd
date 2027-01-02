extends Node2D

@export var tilemap_layer: TileMapLayer
@export var entity_container: Node2D
@export var entity_types: Array[StaticEntityData] = [] # Kéo thả các Resource thực thể vào đây từ Inspector

const CHUNK_SIZE := 8 # Kich thước của mỗi Chunk
const RENDER_DIST := 2 # Khoảng cách hiển thị (số Chunk) từ vị trí của người chơi
const MAX_GEN_PER_FRAME := 1 # Tối ưu máy yếu: chỉ sinh/huỷ tối đa 1 chunk mỗi frame để không giật khung hình
const WATER_SHADER := preload("res://shaders/water_shimmer.gdshader")
const GROUND_SHADER := preload("res://shaders/ground_detail.gdshader")
const SHORE_SHADER := preload("res://shaders/shore_foam.gdshader")
const OAK_SCENE := preload("res://scenes/OakTree.tscn")
const APPLE_SCENE := preload("res://scenes/AppleTree.tscn")
const PALM_SCENE := preload("res://scenes/PalmTree.tscn")
const IRON_SCENE := preload("res://scenes/IronOre.tscn")
const MUSHROOM_SCENE := preload("res://scenes/MushroomPatch.tscn")
const FLOWER_SCENE := preload("res://scenes/WildflowerBush.tscn")
const FERN_BUSH_SCENE := preload("res://scenes/FernBush.tscn")
const GIANT_FERN_SCENE := preload("res://scenes/GiantFern.tscn")
const MANGROVE_TREE_SCENE := preload("res://scenes/MangroveTree.tscn")
const MANGROVE_BUSH_SCENE := preload("res://scenes/MangroveBush.tscn")
const SNOW_PINE_SCENE := preload("res://scenes/SnowPine.tscn")
const ICE_CRYSTAL_SCENE := preload("res://scenes/IceCrystal.tscn")
const CHERRY_SCENE := preload("res://scenes/CherryTree.tscn")
const BIRCH_SCENE := preload("res://scenes/BirchTree.tscn")
const BAMBOO_SCENE := preload("res://scenes/BambooClump.tscn")
const BANANA_SCENE := preload("res://scenes/BananaTree.tscn")
const CYCAD_SCENE := preload("res://scenes/CycadTree.tscn")
const LOTUS_SCENE := preload("res://scenes/LotusBush.tscn")
const FROST_BUSH_SCENE := preload("res://scenes/FrostBerryBush.tscn")
const ANCIENT_CHEST_SCENE := preload("res://scenes/AncientChest.tscn")
const SHIPWRECK_SCRIPT := preload("res://scripts/shipwreck.gd")
const PORTAL_SCRIPT := preload("res://scripts/map_portal.gd")
const FOUNTAIN_SCRIPT := preload("res://scripts/village_fountain.gd")
const GUN_SHOP_SCRIPT := preload("res://scripts/gun_shop.gd")
const GUN_SHOP_TILE := Vector2i(-5, 8) # Góc Tây-Nam quảng trường Làng Bồ Câu (hiện ngay trên Minimap, không đụng 14 tượng)
const FOOD_SHOP_SCRIPT := preload("res://scripts/food_shop.gd")
const FOOD_SHOP_TILE := Vector2i(5, 8) # Góc Đông-Nam quảng trường Làng Bồ Câu đối xứng tiệm súng (không đụng 14 tượng)
const SOLO_PORTAL_SCRIPT := preload("res://scripts/solo_portal.gd")
const SOLO_PORTAL_TILE := Vector2i(0, 9) # Chính giữa phía Nam quảng trường (giữa Tiệm Súng & Quán Ăn, không đụng 14 tượng)
const SOLO_ARENA_CENTER := Vector2i(0, 600) # Vùng đặt Phòng Đấu Solo 1v1 biệt lập (0 đụng 7 Map sinh tồn)
const STATUE_SCRIPT := preload("res://scripts/memorial_statue.gd")
const AQUATIC_SCRIPT := preload("res://scripts/aquatic_creature.gd")
const SHIPWRECK_TILE := Vector2i(6, 3) # Xác tàu đắm Rạng Đông nằm sát bờ hồ khởi đầu
const SAFE_SPAWN_TILES := 6.0 # bán kính ô quanh (0,0) luôn là đất liền để test/spawn an toàn

var _water_layer: TileMapLayer
var _shore_layer: TileMapLayer
var _biome_overlay: TileMapLayer
var _decor_layer: TileMapLayer

var loaded_chunks := {} # Lưu trữ các Chunk đã được sinh ra, key là Vector2i(chunk_x, chunk_y), value là true
var chunk_entities := {} # Lưu trữ các Node2D chứa thực thể tĩnh của từng Chunk, key là Vector2i(chunk_x, chunk_y), value là Node2D
var depleted_tiles := {} # Các ô tài nguyên đã bị khai thác cạn (Vector2i -> true)
var picked_fruit_tiles := {} # Các cây táo đã hái quả trong ngày (Vector2i -> true)
var tile_nodes := {} # Ô tile -> node tài nguyên đang tồn tại (để xoá/highlight)

var noise := FastNoiseLite.new() # Sử dụng FastNoiseLite để tạo ra các giá trị noise cho việc sinh địa hình
var entity_noise := FastNoiseLite.new() # Noise phụ dùng riêng cho thực thể
var biome_noise := FastNoiseLite.new() # Noise tần số thấp chia vùng sinh thái (Đồng cỏ / Rừng / Đá)
var last_player_chunk := Vector2i(999999, 999999) # Biến này lưu trữ Chunk cuối cùng mà người chơi đứng, để tránh việc sinh lại các Chunk không cần thiết
var is_updating := false # Biến này giúp tránh việc sinh nhiều Chunk cùng lúc, gây lag hoặc treo game
var _gen_version := 0 # Tăng mỗi lần reset/đổi seed để huỷ coroutine update_chunks cũ đang chạy dở

var player_node: Node2D
var world_seed: int = 0

func _ready() -> void:
	add_to_group("world_generation")
	noise.frequency = 0.05 # Tần số của noise, giá trị này ảnh hưởng đến độ chi tiết của địa hình
	entity_noise.frequency = 0.15 # Tần số cao hơn để tạo mật độ phân bổ ngẫu nhiên dày hơn
	biome_noise.frequency = 0.018 # Chia cụm vùng sinh thái lớn
	_setup_water_layer()
	_setup_shore_layer()
	_setup_biome_overlay()
	_setup_decor_layer()
	_apply_low_spec_visuals(GameState.low_spec)
	GameState.low_spec_changed.connect(_on_low_spec_changed)
	TimeManager.new_day_started.connect(_on_new_day_clear_picked)


func _on_new_day_clear_picked(_day: int) -> void:
	picked_fruit_tiles.clear()


func _on_low_spec_changed(enabled: bool) -> void:
	_apply_low_spec_visuals(enabled)
	# Cho cập nhật lại bán kính chunk ngay (huỷ coroutine cũ nếu đang chạy dở)
	_gen_version += 1
	is_updating = false
	last_player_chunk = Vector2i(999999, 999999)


func _apply_low_spec_visuals(enabled: bool) -> void:
	if tilemap_layer:
		var mat: Material = null
		if not enabled:
			var sm := ShaderMaterial.new()
			sm.shader = GROUND_SHADER
			mat = sm
		if tilemap_layer.has_method("apply_display_material"):
			tilemap_layer.apply_display_material(mat)
		else:
			tilemap_layer.material = mat
	if _water_layer:
		if enabled:
			_water_layer.material = null
		else:
			var wmat := ShaderMaterial.new()
			wmat.shader = WATER_SHADER
			_water_layer.material = wmat
	if _shore_layer:
		_shore_layer.visible = not enabled
		if enabled:
			_shore_layer.material = null
		else:
			var smat := ShaderMaterial.new()
			smat.shader = SHORE_SHADER
			_shore_layer.material = smat
	if _decor_layer:
		_decor_layer.visible = not enabled


func update_shader_environment(sun_dir: Vector2, sun_warmth: float, wetness: float, wind_vec: Vector2, sky_reflect: Color) -> void:
	if GameState.low_spec:
		return
	var sky_v := Vector3(sky_reflect.r, sky_reflect.g, sky_reflect.b)
	if tilemap_layer:
		var gmat: Material = tilemap_layer.get("display_material") if tilemap_layer.has_method("apply_display_material") else tilemap_layer.material
		if gmat is ShaderMaterial:
			var gsm := gmat as ShaderMaterial
			gsm.set_shader_parameter("sun_dir", sun_dir)
			gsm.set_shader_parameter("sun_warmth", sun_warmth)
			gsm.set_shader_parameter("wetness", wetness)
			gsm.set_shader_parameter("wind_vec", wind_vec)
			gsm.set_shader_parameter("sky_reflect_color", sky_v)
	if _water_layer and _water_layer.material is ShaderMaterial:
		var wsm := _water_layer.material as ShaderMaterial
		wsm.set_shader_parameter("wind_vec", wind_vec)
		wsm.set_shader_parameter("sun_dir", sun_dir)
		wsm.set_shader_parameter("sun_warmth", sun_warmth)
		wsm.set_shader_parameter("sky_reflect_color", sky_v)
	if _shore_layer and _shore_layer.material is ShaderMaterial:
		var ssm := _shore_layer.material as ShaderMaterial
		ssm.set_shader_parameter("sun_warmth", sun_warmth)


func _setup_ground_shader() -> void:
	_apply_low_spec_visuals(GameState.low_spec)


func _setup_biome_overlay() -> void:
	# Lớp phủ nền sinh thái riêng cho Kỷ Băng Hà (tuyết trắng + băng trôi), Rừng Ngập Mặn (bùn đước + lá súng)
	# và Đá Lát Quảng Trường Làng Bồ Câu (hàng y=3).
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 202612

	var fill_tile := func(tx: int, ty: int, col: Color) -> void:
		for dx in 64:
			for dy in 64:
				img.set_pixel(tx * 64 + dx, ty * 64 + dy, col)

	var put := func(tx: int, ty: int, px: int, py: int, col: Color, sz: int = 2) -> void:
		var ox := tx * 64 + px
		var oy := ty * 64 + py
		for dx in sz:
			for dy in sz:
				if ox + dx >= tx * 64 and ox + dx < (tx + 1) * 64 and oy + dy >= ty * 64 and oy + dy < (ty + 1) * 64:
					img.set_pixel(ox + dx, oy + dy, col)

	# Hàng 0 (y=0): 4 biến thể nền Tuyết & Băng Kỷ Băng Hà (64x64 pixel-art liền mạch)
	var snow_bases := [Color("e6f4fc"), Color("ddeefb"), Color("e2f1fa"), Color("ebf7fe")]
	for tx in 4:
		fill_tile.call(tx, 0, snow_bases[tx])
		for _i in 22:
			var sx := rng.randi_range(0, 58)
			var sy := rng.randi_range(0, 60)
			put.call(tx, 0, sx, sy, Color("cbe4f6"), 4)
			put.call(tx, 0, sx + 2, sy - 2, Color("f6fbff"), 3)
		for _i in 10:
			put.call(tx, 0, rng.randi_range(2, 60), rng.randi_range(2, 60), Color("ffffff"), 2)
		if tx == 1 or tx == 3:
			# Vệt băng xanh lấp lánh dưới tuyết
			for _i in 7:
				var ix := rng.randi_range(6, 52)
				var iy := rng.randi_range(6, 54)
				put.call(tx, 0, ix, iy, Color("a9dcf5"), 5)
				put.call(tx, 0, ix + 1, iy + 1, Color("d8f3ff"), 2)

	# Hàng 1 (y=1): 4 biến thể nền Bùn Đước & Rêu Ẩm Rừng Ngập Mặn
	var mud_bases := [Color("374a38"), Color("314436"), Color("2f523d"), Color("3e4432")]
	for tx in 4:
		fill_tile.call(tx, 1, mud_bases[tx])
		for _i in 26:
			var mx := rng.randi_range(0, 58)
			var my := rng.randi_range(0, 58)
			var col := Color("283829") if rng.randf() < 0.5 else Color("455e42")
			put.call(tx, 1, mx, my, col, 4)
		if tx == 1:
			# Vũng nước đọng nông óng ánh trên nền bùn
			for _i in 5:
				var px := rng.randi_range(8, 48)
				var py := rng.randi_range(8, 48)
				put.call(tx, 1, px, py, Color("29595c"), 8)
				put.call(tx, 1, px + 2, py + 2, Color("3c7b7e"), 4)
		elif tx == 2:
			# Thảm rêu xanh đước mướt
			for _i in 14:
				put.call(tx, 1, rng.randi_range(4, 56), rng.randi_range(4, 56), Color("3c7d55"), 3)
		else:
			# Nhánh rễ nhỏ & lá đước rụng
			for _i in 10:
				put.call(tx, 1, rng.randi_range(4, 56), rng.randi_range(4, 56), Color("5c3e26"), 3)

	# Hàng 2 (y=2): Điểm xuyết mặt nước (không va chạm) — lá súng đầm lầy & tảng băng trôi Bắc Cực
	# (0,2): Cụm lá súng nổi Rừng Ngập Mặn
	for pad in [Vector2i(18, 22), Vector2i(42, 38), Vector2i(26, 46)]:
		put.call(0, 2, pad.x, pad.y, Color("266e46"), 10)
		put.call(0, 2, pad.x + 2, pad.y + 2, Color("44a366"), 6)
		put.call(0, 2, pad.x + 7, pad.y + 4, Color(0, 0, 0, 0), 3)
	put.call(0, 2, 22, 24, Color("ff9ebb"), 3)  # nụ hoa súng hồng
	# (1,2): Tảng băng trôi nổi trên mặt biển Bắc Cực
	put.call(1, 2, 12, 16, Color("b8e2f8"), 24)
	put.call(1, 2, 15, 18, Color("eaf7ff"), 18)
	put.call(1, 2, 42, 40, Color("c4e8fb"), 12)
	put.call(1, 2, 44, 41, Color("ffffff"), 7)
	# (2,2): Bèo tấm & gợn nước ngập mặn
	for _i in 10:
		put.call(2, 2, rng.randi_range(8, 52), rng.randi_range(8, 52), Color(0.24, 0.56, 0.36, 0.85), 4)
	# (3,2): Mảnh băng nhỏ trôi lấp lánh
	for _i in 5:
		var fx := rng.randi_range(8, 48)
		var fy := rng.randi_range(8, 48)
		put.call(3, 2, fx, fy, Color("ccebf9"), 7)
		put.call(3, 2, fx + 2, fy + 1, Color("ffffff"), 3)

	# Hàng 3 (y=3): 4 biến thể Phiến Đá Lát Quảng Trường Làng Bồ Câu (sa thạch ấm vát cạnh, mạch vữa rêu nhẹ)
	var stone_bases := [Color("c9b99c"), Color("c2b194"), Color("cfc0a4"), Color("bfb095")]
	for tx: int in range(4):
		fill_tile.call(tx, 3, Color("6e6456")) # nền mạch vữa đá sâu
		# 4 phiến đá lớn xếp so le trên mỗi ô 64x64
		var slabs := [
			[2, 2, 28, 28], [33, 2, 29, 28],
			[2, 33, 35, 29], [40, 33, 22, 29],
		] if (tx % 2 == 0) else [
			[2, 2, 36, 27], [41, 2, 21, 27],
			[2, 32, 26, 30], [31, 32, 31, 30],
		]
		for si: int in range(slabs.size()):
			var sb: Array = slabs[si]
			var sx0: int = sb[0]
			var sy0: int = sb[1]
			var sw: int = sb[2]
			var sh: int = sb[3]
			var base_s: Color = stone_bases[(tx + si) % 4]
			for dx: int in range(sw):
				for dy: int in range(sh):
					var col := base_s
					# Vát cạnh sáng phía trên-trái, tối phía dưới-phải tạo khối 3D
					if dy <= 1 or dx <= 1:
						col = base_s.lightened(0.11)
					elif dy >= sh - 2 or dx >= sw - 2:
						col = base_s.darkened(0.16)
					else:
						var grain := fmod(absf(sin(float(tx * 64 + sx0 + dx) * 12.98 + float(sy0 + dy) * 78.23) * 43758.5), 1.0)
						col = base_s.lightened((grain - 0.5) * 0.06)
					img.set_pixel(tx * 64 + sx0 + dx, 3 * 64 + sy0 + dy, col)
		# Rêu xanh lấm tấm dọc khe mạch vữa tạo cảm giác cổ kính tự nhiên
		for _m: int in range(7):
			var mx := rng.randi_range(2, 58)
			var my := 30 if rng.randf() < 0.6 else rng.randi_range(2, 58)
			put.call(tx, 3, mx, my, Color("4d7a46"), 2)

	var tex := ImageTexture.create_from_image(img)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(64, 64)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(64, 64)
	ts.add_source(src, 0)
	for gx in 4:
		for gy in 4:
			src.create_tile(Vector2i(gx, gy))

	_biome_overlay = TileMapLayer.new()
	_biome_overlay.name = "BiomeOverlay"
	_biome_overlay.z_index = -1
	_biome_overlay.tile_set = ts
	add_child(_biome_overlay)


func _setup_decor_layer() -> void:
	var img := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 202604

	# Helper vẽ 1 cụm pixel 2x2 để khớp độ phân giải pixel-art 64x64
	var put := func(tx: int, ty: int, px: int, py: int, col: Color, sz: int = 2) -> void:
		var ox := tx * 64 + px
		var oy := ty * 64 + py
		for dx in sz:
			for dy in sz:
				if ox + dx >= 0 and ox + dx < 256 and oy + dy >= 0 and oy + dy < 128:
					img.set_pixel(ox + dx, oy + dy, col)

	# (0,0) Cụm cỏ xanh
	for _i in 6:
		var bx := rng.randi_range(10, 50)
		var by := rng.randi_range(14, 52)
		put.call(0, 0, bx, by, Color("3c8b4e"))
		put.call(0, 0, bx - 2, by - 4, Color("56b368"))
		put.call(0, 0, bx + 2, by - 4, Color("4da35e"))

	# (1,0) Hoa dại + cỏ
	for _i in 4:
		var fx := rng.randi_range(12, 50)
		var fy := rng.randi_range(12, 50)
		put.call(1, 0, fx, fy + 2, Color("3f8f50"))
		var petal := Color("fff2b2") if rng.randf() < 0.5 else Color("ffd166")
		put.call(1, 0, fx, fy, petal, 3)

	# (2,0) Thảm rêu / cỏ sẫm
	for _i in 7:
		put.call(2, 0, rng.randi_range(8, 52), rng.randi_range(8, 52), Color(0.22, 0.52, 0.30, 0.65), 3)

	# (3,0) Lá thông rụng & cành nhỏ (rừng)
	for _i in 6:
		var lx := rng.randi_range(10, 50)
		var ly := rng.randi_range(10, 50)
		put.call(3, 0, lx, ly, Color("6e4f33"), 2)
		put.call(3, 0, lx + 2, ly + 1, Color("594029"), 2)

	# (0,1) Đá cuội nhỏ (bãi cát / vùng đá)
	for _i in 4:
		var sx := rng.randi_range(12, 48)
		var sy := rng.randi_range(12, 48)
		put.call(0, 1, sx, sy, Color("7e7f88"), 3)
		put.call(0, 1, sx, sy - 1, Color("a3a4ad"), 2)

	# (1,1) Vỏ sò / gỗ trôi gần nước
	for _i in 3:
		var shx := rng.randi_range(14, 48)
		var shy := rng.randi_range(14, 48)
		put.call(1, 1, shx, shy, Color("efe6d5"), 3)

	# (2,1) Cỏ khô vùng cát
	for _i in 5:
		var dx := rng.randi_range(12, 48)
		var dy := rng.randi_range(14, 50)
		put.call(2, 1, dx, dy, Color("a9985b"), 2)
		put.call(2, 1, dx + 2, dy - 3, Color("c4b26f"), 2)

	# (3,1) Sỏi vụn
	for _i in 8:
		put.call(3, 1, rng.randi_range(8, 54), rng.randi_range(8, 54), Color(0.55, 0.48, 0.40, 0.65), 2)

	var tex := ImageTexture.create_from_image(img)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(64, 64)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(64, 64)
	ts.add_source(src, 0)
	for gx in 4:
		for gy in 2:
			src.create_tile(Vector2i(gx, gy))

	_decor_layer = TileMapLayer.new()
	_decor_layer.name = "GroundDecor"
	_decor_layer.z_index = -1
	_decor_layer.tile_set = ts
	add_child(_decor_layer)


func _setup_water_layer() -> void:
	var tex := load("res://assets/water.png") as Texture2D
	if not tex:
		return
	var ts := TileSet.new()
	ts.tile_size = Vector2i(64, 64)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(64, 64)
	ts.add_source(src, 0)
	var poly := PackedVector2Array([Vector2(-32, -32), Vector2(32, -32), Vector2(32, 32), Vector2(-32, 32)])
	for gx in 2:
		for gy in 2:
			var coord := Vector2i(gx, gy)
			src.create_tile(coord)
			var td := src.get_tile_data(coord, 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, poly)

	_water_layer = TileMapLayer.new()
	_water_layer.name = "WaterLayer"
	_water_layer.z_index = -3
	_water_layer.tile_set = ts
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	_water_layer.material = mat
	add_child(_water_layer)


func _setup_shore_layer() -> void:
	# Atlas 16 trạng thái bitmask NESW (bit0=Bắc, bit1=Đông, bit2=Nam, bit3=Tây giáp đất liền)
	# Kênh R = độ gần bờ (1.0 sát bờ -> 0.0 ra nước sâu), Kênh G = bóng bờ đất đổ xuống mép nước
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for mask: int in range(1, 16):
		var tx := mask % 4
		var ty := mask / 4
		var has_n := (mask & 1) != 0
		var has_e := (mask & 2) != 0
		var has_s := (mask & 4) != 0
		var has_w := (mask & 8) != 0
		for py: int in range(64):
			for px: int in range(64):
				var prox := 0.0
				var bank_sh := 0.0
				if has_n:
					var d := float(py) / 52.0
					prox = maxf(prox, clampf(1.0 - d, 0.0, 1.0))
					bank_sh = maxf(bank_sh, clampf(1.0 - float(py) / 16.0, 0.0, 1.0))
				if has_s:
					var d := float(63 - py) / 48.0
					prox = maxf(prox, clampf(1.0 - d, 0.0, 1.0))
				if has_w:
					var d := float(px) / 52.0
					prox = maxf(prox, clampf(1.0 - d, 0.0, 1.0))
					bank_sh = maxf(bank_sh, clampf(1.0 - float(px) / 14.0, 0.0, 1.0) * 0.7)
				if has_e:
					var d := float(63 - px) / 48.0
					prox = maxf(prox, clampf(1.0 - d, 0.0, 1.0))
				if prox > 0.005:
					img.set_pixel(tx * 64 + px, ty * 64 + py, Color(prox, bank_sh, 0.0, 1.0))

	var tex := ImageTexture.create_from_image(img)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(64, 64)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(64, 64)
	ts.add_source(src, 0)
	for gx: int in range(4):
		for gy: int in range(4):
			src.create_tile(Vector2i(gx, gy))

	_shore_layer = TileMapLayer.new()
	_shore_layer.name = "ShoreFoamLayer"
	_shore_layer.position = Vector2(-32, -32)
	_shore_layer.z_index = -2
	_shore_layer.tile_set = ts
	var smat := ShaderMaterial.new()
	smat.shader = SHORE_SHADER
	_shore_layer.material = smat
	add_child(_shore_layer)


func _refresh_shore_for_chunk(chunk_pos: Vector2i) -> void:
	if _shore_layer == null or _water_layer == null:
		return
	var x0 := chunk_pos.x * CHUNK_SIZE - 1
	var y0 := chunk_pos.y * CHUNK_SIZE - 1
	var x1 := (chunk_pos.x + 1) * CHUNK_SIZE + 1
	var y1 := (chunk_pos.y + 1) * CHUNK_SIZE + 1
	for tx: int in range(x0, x1):
		for ty: int in range(y0, y1):
			var t := Vector2i(tx, ty)
			if _water_layer.get_cell_source_id(t) == -1:
				_shore_layer.set_cell(t, -1)
				continue
			var mask := 0
			if tilemap_layer.get_cell_source_id(t + Vector2i(0, -1)) != -1:
				mask |= 1
			if tilemap_layer.get_cell_source_id(t + Vector2i(1, 0)) != -1:
				mask |= 2
			if tilemap_layer.get_cell_source_id(t + Vector2i(0, 1)) != -1:
				mask |= 4
			if tilemap_layer.get_cell_source_id(t + Vector2i(-1, 0)) != -1:
				mask |= 8
			if mask > 0:
				_shore_layer.set_cell(t, 0, Vector2i(mask % 4, mask / 4))
			else:
				_shore_layer.set_cell(t, -1)

func _process(_delta: float) -> void:
	if not player_node or is_updating: return # Nếu không có người chơi hoặc đang trong quá trình cập nhật Chunk, không làm gì cả
	
	# Lấy vị trí tile hiện tại của người chơi trong TileMap
	var player_tile := tilemap_layer.local_to_map(player_node.global_position)

	# Tính toán Chunk hiện tại mà người chơi đang đứng dựa trên vị trí tile của họ
	var current_chunk := Vector2i(floori(float(player_tile.x) / CHUNK_SIZE), floori(float(player_tile.y) / CHUNK_SIZE))
	
	# Kiểm tra xem người chơi có di chuyển sang Chunk mới hay không, nếu có thì cập nhật các Chunk xung quanh
	if current_chunk != last_player_chunk:
		last_player_chunk = current_chunk
		update_chunks(current_chunk)

func update_chunks(center: Vector2i) -> void:
	is_updating = true
	var my_ver := _gen_version
	var op_count := 0
	var r_dist := 1 if (GameState.low_spec and not GameState.is_lan_session()) else RENDER_DIST

	# Unload các Chunk ở quá xa (Rút gọn logic lọc bằng phép trừ Vector)
	for chunk in loaded_chunks.keys():
		if my_ver != _gen_version:
			return
		if abs(chunk.x - center.x) > r_dist or abs(chunk.y - center.y) > r_dist:
			process_chunk_tiles(chunk, -1) # Xóa tile
			clear_chunk_entities(chunk) # xóa thực thể tĩnh của chunk
			loaded_chunks.erase(chunk)
			
			op_count += 1
			if op_count >= MAX_GEN_PER_FRAME:
				op_count = 0
				if not await _pause_frame() or my_ver != _gen_version:
					if my_ver == _gen_version:
						is_updating = false
					return

	# Sinh các Chunk mới trong tầm r_dist
	for x in range(center.x - r_dist, center.x + r_dist + 1):
		for y in range(center.y - r_dist, center.y + r_dist + 1):
			if my_ver != _gen_version:
				return
			var chunk := Vector2i(x, y)

			# Nếu Chunk chưa được sinh ra, tiến hành sinh tile cho Chunk đó
			if not loaded_chunks.has(chunk):
				process_chunk_tiles(chunk, 0) # Sinh tile cho chunk
				generate_chunk_entities(chunk) # Sinh thực thể tĩnh cho chunk
				loaded_chunks[chunk] = true
				
				op_count += 1

				# Nếu số lượng thao tác sinh tile vượt quá MAX_GEN_PER_FRAME, tạm dừng để tránh lag
				if op_count >= MAX_GEN_PER_FRAME:
					op_count = 0
					if not await _pause_frame() or my_ver != _gen_version:
						if my_ver == _gen_version:
							is_updating = false
						return

	if my_ver == _gen_version:
		is_updating = false

## Nhường 1 frame nhưng KHÔNG chết nếu node đã bị gỡ khỏi cây scene
## (đổi scene / quay về menu giữa lúc chunk đang stream).
func _pause_frame() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	await tree.process_frame
	return is_inside_tree()


# Hàm này xử lý việc sinh hoặc xóa các tile trong một Chunk cụ thể dựa trên source_id
func process_chunk_tiles(chunk_pos: Vector2i, source_id: int) -> void:
	var changed_cells: Array[Vector2i] = []
	changed_cells.resize(CHUNK_SIZE * CHUNK_SIZE)
	var ci := 0
	for x in CHUNK_SIZE:
		for y in CHUNK_SIZE:
			var global_tile := chunk_pos * CHUNK_SIZE + Vector2i(x, y)
			changed_cells[ci] = global_tile
			ci += 1

			# Nếu source_id là -1, xóa tile tại vị trí global_tile, ngược lại, sinh tile dựa trên giá trị noise
			if source_id == -1:
				tilemap_layer.set_cell(global_tile, -1)
				if _water_layer:
					_water_layer.set_cell(global_tile, -1)
				if _shore_layer:
					_shore_layer.set_cell(global_tile, -1)
				if _biome_overlay:
					_biome_overlay.set_cell(global_tile, -1)
				if _decor_layer:
					_decor_layer.set_cell(global_tile, -1)
			else:
				var val := noise.get_noise_2d(global_tile.x, global_tile.y)
				var edge := entity_noise.get_noise_2d(global_tile.x * 2.7 + 41.0, global_tile.y * 2.7 - 17.0) * 0.09
				var v := val + edge
				var zid := ZoneDB.zone_at_tile(global_tile)
				var is_water := false
				var is_grass := true

				if absi(global_tile.x - SOLO_ARENA_CENTER.x) <= 13 and absi(global_tile.y - SOLO_ARENA_CENTER.y) <= 10:
					is_water = false
					is_grass = false
				elif zid != "":
					var zcfg: Dictionary = ZoneDB.ZONES[zid]
					var zcenter: Vector2i = zcfg["center"]
					var zrad := float(zcfg["radius"])
					var zspawn: Vector2i = zcfg["spawn"]
					var wobble := entity_noise.get_noise_2d(global_tile.x * 1.7, global_tile.y * 1.7) * 1.25
					var dist_c := Vector2(global_tile).distance_to(Vector2(zcenter)) + wobble
					var near_portal := _is_near_portal_or_spawn(global_tile, zspawn)

					var starter_lake := (zid == "pigeon_village" and Vector2(global_tile).distance_to(Vector2(10.0, 3.0)) <= 2.6)
					var forest_spring := (zid == "forest_map" and Vector2(global_tile).distance_to(Vector2(-305.0, -303.0)) <= 2.7)
					var mine_pool := (zid == "mine_map" and Vector2(global_tile).distance_to(Vector2(-5.0, -302.0)) <= 2.5)
					var dino_oasis := (zid == "dino_map" and Vector2(global_tile).distance_to(Vector2(306.0, -304.0)) <= 3.6)
					var ruins_lagoon := (zid == "ruins_map" and Vector2(global_tile).distance_to(Vector2(600.0, -302.0)) <= 2.6)
					var mangrove_creek := (zid == "mangrove_map" and dist_c < zrad - 1.8 and (absf(val) < 0.085 or Vector2(global_tile).distance_to(Vector2(-300.0, 300.0)) <= 2.8))
					var ice_lagoon := (zid == "ice_age_map" and (Vector2(global_tile).distance_to(Vector2(294.0, 299.0)) <= 3.1 or Vector2(global_tile).distance_to(Vector2(307.0, 303.0)) <= 2.4))
					is_water = (not near_portal) and (starter_lake or forest_spring or mine_pool or dino_oasis or ruins_lagoon or mangrove_creek or ice_lagoon or dist_c > zrad)

					if not is_water:
						match zid:
							"pigeon_village":
								var on_portal_road := _is_village_road_tile(global_tile)
								is_grass = (not on_portal_road) and dist_c <= zrad - 1.3
							"forest_map":
								is_grass = dist_c <= zrad - 0.9
							"mine_map":
								is_grass = false   # toàn bộ Map Mỏ là nền đá sỏi quặng
							"dino_map":
								is_grass = dist_c <= zrad - 1.5 and v > -0.28
							"ruins_map":
								is_grass = dist_c <= 6.2   # ốc đảo xanh quanh vịnh san hô, ngoài là bãi cát vàng
							"mangrove_map":
								is_grass = v > -0.10
							"ice_age_map":
								is_grass = false
				else:
					# Vùng hoang dã xa ngoài 7 Map nhỏ (giữ tương thích cho các bài test tọa độ lớn)
					is_water = (v <= -0.32 and Vector2(global_tile).length() > SAFE_SPAWN_TILES)
					var near_home := Vector2(global_tile).length() <= SAFE_SPAWN_TILES
					is_grass = near_home or (v > -0.2 and v <= 0.42)

				if _water_layer and is_water:
					_water_layer.set_cell(global_tile, 0, Vector2i(posmod(global_tile.x, 2), posmod(global_tile.y, 2)))
					tilemap_layer.set_cell(global_tile, -1)
					if _decor_layer:
						_decor_layer.set_cell(global_tile, -1)
					_place_biome_overlay(global_tile, zid, true)
				else:
					if _water_layer:
						_water_layer.set_cell(global_tile, -1)
					var tile := Vector2i(2, 1) if is_grass else Vector2i(0, 3)
					tilemap_layer.set_cell(global_tile, 0, tile)
					_place_biome_overlay(global_tile, zid, false)
					_place_decor(global_tile, v, is_grass, zid)

	# Đồng bộ tức thì TileMapDual DisplayLayer (tránh lỗi nền xám trống trên mọi máy & mọi phiên bản Godot 4.x)
	if tilemap_layer and tilemap_layer.has_method("force_sync_cells"):
		tilemap_layer.force_sync_cells(changed_cells)
	if source_id != -1:
		_refresh_shore_for_chunk(chunk_pos)


func _is_near_portal_or_spawn(tile: Vector2i, zspawn: Vector2i) -> bool:
	if Vector2(tile - zspawn).length() <= 2.4:
		return true
	for pt in ZoneDB.PORTALS.keys():
		if Vector2(tile - (pt as Vector2i)).length() <= 2.5:
			return true
	for ct in ZoneDB.FIXED_CHEST_TILES:
		if Vector2(tile - ct).length() <= 1.8:
			return true
	return false


func _place_biome_overlay(global_tile: Vector2i, zid: String, is_water: bool) -> void:
	if not _biome_overlay:
		return
	var h := fmod(abs(sin(global_tile.x * 19.73 + global_tile.y * 67.31) * 43758.5453), 1.0)
	if zid == "ice_age_map":
		if is_water:
			if h < 0.11:
				_biome_overlay.set_cell(global_tile, 0, Vector2i(1 if h < 0.045 else 3, 2))
			else:
				_biome_overlay.set_cell(global_tile, -1)
		else:
			var variant := posmod(global_tile.x * 3 + global_tile.y * 5 + int(h * 4.0), 4)
			_biome_overlay.set_cell(global_tile, 0, Vector2i(variant, 0))
	elif zid == "mangrove_map":
		if is_water:
			if h < 0.16:
				_biome_overlay.set_cell(global_tile, 0, Vector2i(0 if h < 0.08 else 2, 2))
			else:
				_biome_overlay.set_cell(global_tile, -1)
		else:
			var variant := posmod(global_tile.x * 7 + global_tile.y * 3 + int(h * 4.0), 4)
			_biome_overlay.set_cell(global_tile, 0, Vector2i(variant, 1))
	elif zid == "pigeon_village" and not is_water and _is_village_road_tile(global_tile):
		var variant := posmod(global_tile.x * 5 + global_tile.y * 3 + int(h * 4.0), 4)
		_biome_overlay.set_cell(global_tile, 0, Vector2i(variant, 3))
	else:
		_biome_overlay.set_cell(global_tile, -1)


func _is_village_road_tile(tile: Vector2i) -> bool:
	# Sân thềm đá tôn nghiêm dưới chân Quần thể 14 Tượng Đài Kỷ Niệm Làng Bồ Câu
	if tile.y == -2 and absi(tile.x) <= 2:
		return true
	if tile.y == -2 and ((tile.x >= -8 and tile.x <= -4) or (tile.x >= 5 and tile.x <= 7)):
		return true
	if tile.y == -5 and ((tile.x >= -8 and tile.x <= -6) or (tile.x >= -4 and tile.x <= -2) or (tile.x >= 6 and tile.x <= 8)):
		return true
	if tile.y == 5 and tile.x >= -4 and tile.x <= -2:
		return true
	if tile.y == 6 and tile.x >= 2 and tile.x <= 4:
		return true
	if tile in [Vector2i(-3, -1), Vector2i(3, -1), Vector2i(-6, 2), Vector2i(5, 2), Vector2i(3, 3), Vector2i(3, -5)]:
		return true
	# Con đường lát sạch sẽ dẫn từ trung tâm Làng Bồ Câu ra các Cổng Dịch Chuyển
	if tile.y == 0 and absi(tile.x) >= 5 and absi(tile.x) <= 14:
		return true
	if tile.x == 0 and absi(tile.y) >= 5 and absi(tile.y) <= 14:
		return true
	if Vector2(tile - Vector2i(-11, 10)).length() <= 1.3 or Vector2(tile - Vector2i(11, 10)).length() <= 1.3:
		return true
	# Lối lát đá nối trục đường chính Nam vào sân trước Cửa Hàng Súng Đạn (-5, 8) & Quán Ăn (5, 8)
	if tile.y == 9 and tile.x >= -6 and tile.x <= 6:
		return true
	if tile.y == 8 and ((tile.x >= -6 and tile.x <= -4) or (tile.x >= 4 and tile.x <= 6)):
		return true
	return false


func _is_reserved_landmark_tile(tile: Vector2i) -> bool:
	if tile.x >= -4 and tile.x <= 4 and tile.y >= -4 and tile.y <= 2:
		return true
	for st_t in ZoneDB.STATUE_TILES.keys():
		var st_pos: Vector2i = st_t
		var kind := String(ZoneDB.STATUE_TILES[st_t])
		if kind in ["tvu_group7", "tvu_group8", "trio", "classroom_group", "yellow_polo_duo", "xiangqi_chess", "moto_trio", "red_chair"] and absi(tile.x - st_pos.x) <= 2 and absi(tile.y - st_pos.y) <= 1:
			return true
		if Vector2(tile - st_pos).length() <= 1.8:
			return true
	if _is_village_road_tile(tile):
		return true
	if Vector2(tile - ZoneDB.FOUNTAIN_TILE).length() <= 1.6:
		return true
	if Vector2(tile - GUN_SHOP_TILE).length() <= 2.2:
		return true
	if Vector2(tile - FOOD_SHOP_TILE).length() <= 2.2:
		return true
	if Vector2(tile - SOLO_PORTAL_TILE).length() <= 1.8:
		return true
	if absi(tile.x - SOLO_ARENA_CENTER.x) <= 13 and absi(tile.y - SOLO_ARENA_CENTER.y) <= 10:
		return true
	if tile == SHIPWRECK_TILE or tile == SHIPWRECK_TILE + Vector2i(-1, 0):
		return true
	for zid in ZoneDB.ZONE_ORDER:
		var sp: Vector2i = ZoneDB.ZONES[zid]["spawn"]
		if Vector2(tile - sp).length() <= 1.8:
			return true
	for pt in ZoneDB.PORTALS.keys():
		if Vector2(tile - (pt as Vector2i)).length() <= 1.8:
			return true
	for ct in ZoneDB.FIXED_CHEST_TILES:
		if Vector2(tile - ct).length() <= 1.5:
			return true
	return false


func _place_decor(global_tile: Vector2i, v: float, is_grass: bool, zid: String = "") -> void:
	if not _decor_layer:
		return
	if zid == "ice_age_map":
		_decor_layer.set_cell(global_tile, -1)
		return
	var h := fmod(abs(sin(global_tile.x * 37.13 + global_tile.y * 91.7) * 43758.5453), 1.0)
	if h > 0.28:
		_decor_layer.set_cell(global_tile, -1)
		return
	if zid == "mangrove_map":
		_decor_layer.set_cell(global_tile, 0, Vector2i(2, 0) if h < 0.16 else Vector2i(3, 0))
		return
	var b := biome_noise.get_noise_2d(global_tile.x, global_tile.y)
	var coord := Vector2i(0, 0)
	if is_grass:
		if b < -0.10:
			coord = Vector2i(3, 0) if h < 0.16 else Vector2i(2, 0)   # rừng: lá thông & rêu
		elif b > 0.10:
			coord = Vector2i(1, 0) if h < 0.14 else Vector2i(0, 0)   # đồng cỏ: hoa dại & cỏ
		else:
			coord = Vector2i(0, 0) if h < 0.18 else Vector2i(2, 0)
	else:
		if v <= -0.2:
			coord = Vector2i(1, 1) if h < 0.10 else Vector2i(2, 1)   # bãi cát: vỏ sò & cỏ khô
		else:
			coord = Vector2i(0, 1) if h < 0.15 else Vector2i(3, 1)   # vùng sỏi đá: đá cuội & sỏi
	_decor_layer.set_cell(global_tile, 0, coord)


func is_water_tile(tile: Vector2i) -> bool:
	return _water_layer != null and _water_layer.get_cell_source_id(tile) != -1

# LOGIC XỬ LÝ SPAWN VÀ UNLOAD THỰC THỂ TĨNH

func generate_chunk_entities(chunk_pos: Vector2i) -> void:
	# Tạo 1 Node2D cha gom nhóm các Cây/Thực thể thuộc Chunk này
	var container := Node2D.new()
	container.name = "Entities_Chunk_%d_%d" % [chunk_pos.x, chunk_pos.y]
	container.y_sort_enabled = true
	entity_container.add_child(container)
	chunk_entities[chunk_pos] = container

	# 1. Sinh Cổng Dịch Chuyển, Đài Phun Nước Làng Bồ Câu, Xác Tàu & Rương Cố Định thuộc Chunk này
	var cmin := chunk_pos * CHUNK_SIZE
	var cmax := cmin + Vector2i(CHUNK_SIZE, CHUNK_SIZE)

	for pt_var in ZoneDB.PORTALS.keys():
		var pt: Vector2i = pt_var
		if pt.x >= cmin.x and pt.x < cmax.x and pt.y >= cmin.y and pt.y < cmax.y:
			var pinfo: Dictionary = ZoneDB.PORTALS[pt]
			var portal := PORTAL_SCRIPT.new()
			portal.name = "Portal_%d_%d" % [pt.x, pt.y]
			portal.setup(pt, String(pinfo["target"]), String(pinfo["label"]))
			container.add_child(portal)
			portal.global_position = tilemap_layer.map_to_local(pt)
			tile_nodes[pt] = portal

	if ZoneDB.FOUNTAIN_TILE.x >= cmin.x and ZoneDB.FOUNTAIN_TILE.x < cmax.x and ZoneDB.FOUNTAIN_TILE.y >= cmin.y and ZoneDB.FOUNTAIN_TILE.y < cmax.y:
		var fountain := FOUNTAIN_SCRIPT.new()
		fountain.name = "VillageFountain"
		fountain.tile_pos = ZoneDB.FOUNTAIN_TILE
		container.add_child(fountain)
		fountain.global_position = tilemap_layer.map_to_local(ZoneDB.FOUNTAIN_TILE)
		tile_nodes[ZoneDB.FOUNTAIN_TILE] = fountain

	if GUN_SHOP_TILE.x >= cmin.x and GUN_SHOP_TILE.x < cmax.x and GUN_SHOP_TILE.y >= cmin.y and GUN_SHOP_TILE.y < cmax.y:
		var shop := GUN_SHOP_SCRIPT.new()
		shop.name = "GunShop"
		shop.tile_pos = GUN_SHOP_TILE
		container.add_child(shop)
		shop.global_position = tilemap_layer.map_to_local(GUN_SHOP_TILE)
		tile_nodes[GUN_SHOP_TILE] = shop

	if FOOD_SHOP_TILE.x >= cmin.x and FOOD_SHOP_TILE.x < cmax.x and FOOD_SHOP_TILE.y >= cmin.y and FOOD_SHOP_TILE.y < cmax.y:
		var fshop := FOOD_SHOP_SCRIPT.new()
		fshop.name = "FoodShop"
		fshop.tile_pos = FOOD_SHOP_TILE
		container.add_child(fshop)
		fshop.global_position = tilemap_layer.map_to_local(FOOD_SHOP_TILE)
		tile_nodes[FOOD_SHOP_TILE] = fshop

	if SOLO_PORTAL_TILE.x >= cmin.x and SOLO_PORTAL_TILE.x < cmax.x and SOLO_PORTAL_TILE.y >= cmin.y and SOLO_PORTAL_TILE.y < cmax.y:
		var sportal := SOLO_PORTAL_SCRIPT.new()
		sportal.name = "SoloPortal"
		sportal.tile_pos = SOLO_PORTAL_TILE
		container.add_child(sportal)
		sportal.global_position = tilemap_layer.map_to_local(SOLO_PORTAL_TILE)
		tile_nodes[SOLO_PORTAL_TILE] = sportal

	for st_var in ZoneDB.STATUE_TILES.keys():
		var st_tile: Vector2i = st_var
		if st_tile.x >= cmin.x and st_tile.x < cmax.x and st_tile.y >= cmin.y and st_tile.y < cmax.y:
			var skind := String(ZoneDB.STATUE_TILES[st_tile])
			var statue := STATUE_SCRIPT.new()
			statue.name = "Statue_%s" % skind
			statue.setup(skind, st_tile)
			container.add_child(statue)
			statue.global_position = tilemap_layer.map_to_local(st_tile)
			tile_nodes[st_tile] = statue

	if chunk_pos == Vector2i.ZERO and not is_water_tile(SHIPWRECK_TILE):
		var ship := SHIPWRECK_SCRIPT.new()
		ship.name = "ShipwreckRangDong"
		ship.tile_pos = SHIPWRECK_TILE
		container.add_child(ship)
		ship.global_position = tilemap_layer.map_to_local(SHIPWRECK_TILE)

	for fct in ZoneDB.FIXED_CHEST_TILES:
		if fct.x >= cmin.x and fct.x < cmax.x and fct.y >= cmin.y and fct.y < cmax.y:
			if not is_water_tile(fct) and not depleted_tiles.has(fct):
				_spawn_entity(ANCIENT_CHEST_SCENE, fct, container)

	# 2. Sinh thực vật, khoáng sản & Động vật dưới nước đặc trưng theo từng Map nhỏ
	for x in CHUNK_SIZE:
		for y in CHUNK_SIZE:
			var global_tile := chunk_pos * CHUNK_SIZE + Vector2i(x, y)
			var zid := ZoneDB.zone_at_tile(global_tile)
			var pseudo_rand := fmod(abs(sin(global_tile.x * 12.9898 + global_tile.y * 78.233) * 43758.5453), 1.0)
			var sub_rand := fmod(abs(sin(global_tile.x * 53.71 + global_tile.y * 29.17) * 29431.71), 1.0)

			if is_water_tile(global_tile):
				if zid != "":
					_try_spawn_aquatic(zid, global_tile, pseudo_rand, sub_rand, container)
				continue

			if depleted_tiles.has(global_tile) or _is_reserved_landmark_tile(global_tile):
				continue

			if zid != "":
				_spawn_zone_resource(zid, global_tile, pseudo_rand, sub_rand, container)
				continue

			# Vùng hoang dã ngoài 5 Map nhỏ (fallback cho test tọa độ xa)
			var terrain_val := noise.get_noise_2d(global_tile.x, global_tile.y)
			if terrain_val <= -0.2:
				if pseudo_rand < 0.11:
					_spawn_entity(PALM_SCENE, global_tile, container)
				continue
			var ent_val := entity_noise.get_noise_2d(global_tile.x, global_tile.y)
			var b_val := biome_noise.get_noise_2d(global_tile.x, global_tile.y)
			for entity_data in entity_types:
				if ent_val >= entity_data.min_noise and ent_val <= entity_data.max_noise and pseudo_rand < entity_data.spawn_chance:
					_spawn_entity(entity_data.scene, global_tile, container)
					break


func _spawn_zone_resource(zid: String, tile: Vector2i, pr: float, sr: float, parent: Node2D) -> void:
	var tree_sc: PackedScene = OAK_SCENE
	var rock_sc: PackedScene = null
	var bush_sc: PackedScene = null
	for ed in entity_types:
		if ed.name == "Tree":
			tree_sc = ed.scene
		elif ed.name == "Rock":
			rock_sc = ed.scene
		elif ed.name == "BerryBush":
			bush_sc = ed.scene

	match zid:
		"pigeon_village":
			# Làng Bồ Câu thoáng đãng dễ xây nhà: Sồi, Hoa Anh Đào, Táo, Hoa dại, Sen hồng & Đá
			if pr < 0.095:
				var far_ring := Vector2(tile).length() > 9.0
				if far_ring and sr < 0.28:
					_spawn_entity(CHERRY_SCENE, tile, parent)
				elif far_ring and sr < 0.54:
					_spawn_entity(APPLE_SCENE, tile, parent)
				else:
					_spawn_entity(OAK_SCENE if sr < 0.80 else tree_sc, tile, parent)
			elif pr < 0.12 and rock_sc:
				_spawn_entity(rock_sc, tile, parent)
			elif pr < 0.17:
				_spawn_entity(LOTUS_SCENE if sr < 0.25 else (FLOWER_SCENE if sr < 0.65 else bush_sc), tile, parent)
		"forest_map":
			# Map Rừng Nguyên Sinh dày đặc: Sồi, Bạch Dương vàng, Tre Trúc, Táo, Hoa Anh Đào & Nấm
			if pr < 0.24:
				var tsc: PackedScene = tree_sc
				if sr < 0.20:
					tsc = BIRCH_SCENE
				elif sr < 0.36:
					tsc = BAMBOO_SCENE
				elif sr < 0.50:
					tsc = APPLE_SCENE
				elif sr < 0.60:
					tsc = CHERRY_SCENE
				elif sr < 0.84:
					tsc = OAK_SCENE
				_spawn_entity(tsc, tile, parent)
			elif pr < 0.31:
				_spawn_entity(MUSHROOM_SCENE if sr < 0.48 else bush_sc, tile, parent)
			elif pr < 0.35:
				_spawn_entity(FLOWER_SCENE, tile, parent)
			elif pr < 0.37 and rock_sc:
				_spawn_entity(rock_sc, tile, parent)
		"mine_map":
			# Map Hầm Mỏ cực giàu Quặng Sắt & Đá tảng + Nấm hang động
			if pr < 0.15:
				_spawn_entity(IRON_SCENE, tile, parent)
			elif pr < 0.32 and rock_sc:
				_spawn_entity(rock_sc, tile, parent)
			elif pr < 0.355:
				_spawn_entity(MUSHROOM_SCENE, tile, parent)
		"dino_map":
			# Map Kỷ Khủng Long: Dương Xỉ Khổng Lồ, Cây Tuế Cổ Đại, Cây Chuối Rừng & Cây Dừa
			if pr < 0.19:
				var dsc: PackedScene = GIANT_FERN_SCENE
				if sr < 0.26:
					dsc = CYCAD_SCENE
				elif sr < 0.44:
					dsc = BANANA_SCENE
				elif sr < 0.60:
					dsc = PALM_SCENE
				_spawn_entity(dsc, tile, parent)
			elif pr < 0.295:
				_spawn_entity(FERN_BUSH_SCENE, tile, parent)
			elif pr < 0.325 and rock_sc:
				_spawn_entity(rock_sc, tile, parent)
		"ruins_map":
			# Đảo Tàn Tích Cổ Đại: Dừa, Chuối rừng, Hoa Anh Đào, Cây Tuế, Sen hồng & Hoa dại
			if pr < 0.14:
				var rsc: PackedScene = PALM_SCENE
				if sr < 0.28:
					rsc = BANANA_SCENE
				elif sr < 0.52:
					rsc = CHERRY_SCENE
				elif sr < 0.72:
					rsc = CYCAD_SCENE
				_spawn_entity(rsc, tile, parent)
			elif pr < 0.19:
				_spawn_entity(LOTUS_SCENE if sr < 0.45 else FLOWER_SCENE, tile, parent)
			elif pr < 0.23 and rock_sc:
				_spawn_entity(rock_sc, tile, parent)
		"mangrove_map":
			# Map Rừng Ngập Mặn: Cây Đước, Khóm Tre Trúc, Cây Chuối Rừng, Bụi Lác & Khóm Sen Hồng
			if pr < 0.23:
				var msc: PackedScene = MANGROVE_TREE_SCENE
				if sr < 0.18:
					msc = BAMBOO_SCENE
				elif sr < 0.32:
					msc = BANANA_SCENE
				_spawn_entity(msc, tile, parent)
			elif pr < 0.325:
				_spawn_entity(LOTUS_SCENE if sr < 0.30 else (MANGROVE_BUSH_SCENE if sr < 0.75 else FERN_BUSH_SCENE), tile, parent)
			elif pr < 0.355:
				_spawn_entity(MUSHROOM_SCENE, tile, parent)
			elif pr < 0.375 and rock_sc:
				_spawn_entity(rock_sc, tile, parent)
		"ice_age_map":
			# Map Kỷ Băng Hà: Thông Tuyết, Bạch Dương vàng vùng ven, Tinh Thể Băng & Bụi Quả Tuyết
			if pr < 0.18:
				_spawn_entity(BIRCH_SCENE if sr < 0.16 else SNOW_PINE_SCENE, tile, parent)
			elif pr < 0.275:
				_spawn_entity(ICE_CRYSTAL_SCENE, tile, parent)
			elif pr < 0.31:
				_spawn_entity(IRON_SCENE, tile, parent)
			elif pr < 0.35:
				_spawn_entity(FROST_BUSH_SCENE, tile, parent)
			elif pr < 0.375 and rock_sc:
				_spawn_entity(rock_sc, tile, parent)


func _try_spawn_aquatic(zid: String, tile: Vector2i, pr: float, sr: float, parent: Node2D) -> void:
	if depleted_tiles.has(tile):
		return
	var zcfg: Dictionary = ZoneDB.ZONES[zid]
	var zcenter: Vector2i = zcfg["center"]
	var zrad := float(zcfg["radius"])
	var dist_c := Vector2(tile).distance_to(Vector2(zcenter))
	# Hồ nội địa (nằm trong bán kính đất liền) có mật độ cá/sinh vật dày hơn ngoài biển khơi
	var is_inland_pond := dist_c < zrad - 1.5
	var chance := 0.24 if is_inland_pond else (0.045 if dist_c <= zrad + 3.2 else 0.0)
	if pr >= chance:
		return

	var sp := "koi_fish"
	match zid:
		"pigeon_village":
			sp = ("swan" if sr < 0.24 else ("frog" if sr < 0.44 else ("otter" if sr < 0.68 else "koi_fish"))) if is_inland_pond else ("manta_ray" if sr < 0.22 else ("dolphin" if sr < 0.46 else ("sea_turtle" if sr < 0.72 else ("crab" if sr < 0.88 else "koi_fish"))))
		"forest_map":
			sp = "swan" if sr < 0.28 else ("otter" if sr < 0.56 else ("koi_fish" if sr < 0.84 else "frog"))
		"mine_map":
			sp = "glow_jelly"
		"dino_map":
			sp = "plesiosaur" if (is_inland_pond and sr < 0.46) or sr < 0.26 else ("manta_ray" if sr < 0.50 else ("dolphin" if sr < 0.70 else ("crab" if sr < 0.86 else "koi_fish")))
		"ruins_map":
			sp = "manta_ray" if sr < 0.28 else ("dolphin" if sr < 0.52 else ("sea_turtle" if sr < 0.76 else ("crab" if sr < 0.90 else "koi_fish")))
		"mangrove_map":
			sp = "frog" if sr < 0.30 else ("mudskipper" if sr < 0.56 else ("otter" if sr < 0.78 else ("crab" if sr < 0.90 else "koi_fish")))
		"ice_age_map":
			sp = "narwhal" if (is_inland_pond and sr < 0.42) or sr < 0.28 else "seal"

	var aq := AQUATIC_SCRIPT.new()
	aq.name = "Aquatic_%s_%d_%d" % [sp, tile.x, tile.y]
	aq.setup(sp, tile)
	parent.add_child(aq)
	aq.global_position = tilemap_layer.map_to_local(tile)
	tile_nodes[tile] = aq

func _spawn_entity(scene: PackedScene, tile_pos: Vector2i, parent: Node2D) -> void:
	if not scene: return
	var instance := scene.instantiate() as Node2D

	# Ghi nhớ ô tile để hệ thống lưu trạng thái biết đường xoá
	if "tile_pos" in instance:
		instance.set("tile_pos", tile_pos)

	parent.add_child(instance)
	# Chuyển đổi tọa độ Tile sang vị trí Global Pixel (sau khi vào cây để global_position đúng)
	instance.global_position = tilemap_layer.map_to_local(tile_pos)

	if picked_fruit_tiles.has(tile_pos) and instance.has_method("apply_fruit_picked_remote"):
		instance.apply_fruit_picked_remote()

	if "tile_pos" in instance:
		tile_nodes[tile_pos] = instance

func clear_chunk_entities(chunk_pos: Vector2i) -> void:
	if chunk_entities.has(chunk_pos):
		var container: Node2D = chunk_entities[chunk_pos]
		if is_instance_valid(container):
			# dọn con trỏ tile -> node trước khi giải phóng
			for x in CHUNK_SIZE:
				for y in CHUNK_SIZE:
					var t := chunk_pos * CHUNK_SIZE + Vector2i(x, y)
					if tile_nodes.has(t):
						tile_nodes.erase(t)
			container.queue_free() # Dọn sạch toàn bộ Node Cây/Đá thuộc Chunk này khỏi RAM
		chunk_entities.erase(chunk_pos)


## Đánh dấu một ô tài nguyên đã cạn — không sinh lại khi quay về chunk này.
## Khi đồng bộ từ máy khác (remove_node = true), xoá ngay node đang đứng trên màn hình.
func mark_depleted(tile: Vector2i, remove_node: bool = false) -> void:
	depleted_tiles[tile] = true
	if remove_node and tile_nodes.has(tile):
		var n = tile_nodes[tile]
		if is_instance_valid(n):
			if n.has_method("apply_depleted_remote"):
				n.apply_depleted_remote()
			else:
				n.queue_free()
	tile_nodes.erase(tile)


func mark_fruit_picked(tile: Vector2i, apply_to_node: bool = false) -> void:
	picked_fruit_tiles[tile] = true
	if apply_to_node and tile_nodes.has(tile):
		var n = tile_nodes[tile]
		if is_instance_valid(n) and n.has_method("apply_fruit_picked_remote"):
			n.apply_fruit_picked_remote()

func force_refresh_chunks() -> void:
	_gen_version += 1
	is_updating = false
	last_player_chunk = Vector2i(999999, 999999)


func setup_world_data(p_seed: int, target_player: Node2D) -> void:
	var clean_seed := absi(p_seed) % 2000000000
	if clean_seed == 0:
		clean_seed = 1
	# Nếu đã khởi tạo đúng seed & player rồi (vd nhận RPC 2 lần) thì không sinh đè lại
	if world_seed == clean_seed and player_node == target_player and not loaded_chunks.is_empty():
		return
	# Huỷ mọi coroutine update_chunks cũ đang chạy dở trước khi xoá/tải lại chunk!
	_gen_version += 1
	is_updating = false
	# Nếu đổi sang seed mới (vd Client vừa nhận seed chuẩn từ Host) -> dọn sạch chunk cũ trước
	if not loaded_chunks.is_empty():
		for c in loaded_chunks.keys():
			process_chunk_tiles(c, -1)
			clear_chunk_entities(c)
		loaded_chunks.clear()

	world_seed = clean_seed
	noise.seed = world_seed
	entity_noise.seed = world_seed + 1000
	biome_noise.seed = world_seed + 2500

	player_node = target_player
	_apply_low_spec_visuals(GameState.low_spec)

	# Reset lại trạng thái để ép game load ngay Chunk xung quanh Player
	last_player_chunk = Vector2i(999999, 999999)
