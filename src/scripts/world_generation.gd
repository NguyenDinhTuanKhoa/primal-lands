extends Node2D

@export var tilemap_layer: TileMapLayer
@export var entity_container: Node2D
@export var entity_types: Array[StaticEntityData] = [] # Kéo thả các Resource thực thể vào đây từ Inspector

const CHUNK_SIZE := 8 # Kich thước của mỗi Chunk
const RENDER_DIST := 2 # Khoảng cách hiển thị (số Chunk) từ vị trí của người chơi
const MAX_GEN_PER_FRAME := 1 # Tối ưu máy yếu: chỉ sinh/huỷ tối đa 1 chunk mỗi frame để không giật khung hình
const WATER_SHADER := preload("res://shaders/water_shimmer.gdshader")
const GROUND_SHADER := preload("res://shaders/ground_detail.gdshader")
const OAK_SCENE := preload("res://scenes/OakTree.tscn")
const APPLE_SCENE := preload("res://scenes/AppleTree.tscn")
const PALM_SCENE := preload("res://scenes/PalmTree.tscn")
const IRON_SCENE := preload("res://scenes/IronOre.tscn")
const MUSHROOM_SCENE := preload("res://scenes/MushroomPatch.tscn")
const FLOWER_SCENE := preload("res://scenes/WildflowerBush.tscn")
const FERN_BUSH_SCENE := preload("res://scenes/FernBush.tscn")
const GIANT_FERN_SCENE := preload("res://scenes/GiantFern.tscn")
const ANCIENT_CHEST_SCENE := preload("res://scenes/AncientChest.tscn")
const SAFE_SPAWN_TILES := 6.0 # bán kính ô quanh (0,0) luôn là đất liền để test/spawn an toàn

var _water_layer: TileMapLayer
var _decor_layer: TileMapLayer

var loaded_chunks := {} # Lưu trữ các Chunk đã được sinh ra, key là Vector2i(chunk_x, chunk_y), value là true
var chunk_entities := {} # Lưu trữ các Node2D chứa thực thể tĩnh của từng Chunk, key là Vector2i(chunk_x, chunk_y), value là Node2D
var depleted_tiles := {} # Các ô tài nguyên đã bị khai thác cạn (Vector2i -> true)
var tile_nodes := {} # Ô tile -> node tài nguyên đang tồn tại (để xoá/highlight)

var noise := FastNoiseLite.new() # Sử dụng FastNoiseLite để tạo ra các giá trị noise cho việc sinh địa hình
var entity_noise := FastNoiseLite.new() # Noise phụ dùng riêng cho thực thể
var biome_noise := FastNoiseLite.new() # Noise tần số thấp chia vùng sinh thái (Đồng cỏ / Rừng / Đá)
var last_player_chunk := Vector2i(999999, 999999) # Biến này lưu trữ Chunk cuối cùng mà người chơi đứng, để tránh việc sinh lại các Chunk không cần thiết
var is_updating := false # Biến này giúp tránh việc sinh nhiều Chunk cùng lúc, gây lag hoặc treo game

var player_node: Node2D
var world_seed: int = 0

func _ready() -> void:
	add_to_group("world_generation")
	noise.frequency = 0.05 # Tần số của noise, giá trị này ảnh hưởng đến độ chi tiết của địa hình
	entity_noise.frequency = 0.15 # Tần số cao hơn để tạo mật độ phân bổ ngẫu nhiên dày hơn
	biome_noise.frequency = 0.018 # Chia cụm vùng sinh thái lớn
	_setup_ground_shader()
	_setup_water_layer()
	_setup_decor_layer()
	GameState.low_spec_changed.connect(_on_low_spec_changed)


func _on_low_spec_changed(enabled: bool) -> void:
	if tilemap_layer:
		if enabled:
			tilemap_layer.material = null
		else:
			_setup_ground_shader()
	if _water_layer:
		if enabled:
			_water_layer.material = null
		else:
			var mat := ShaderMaterial.new()
			mat.shader = WATER_SHADER
			_water_layer.material = mat
	if _decor_layer:
		_decor_layer.visible = not enabled
	# Cho cập nhật lại bán kính chunk ngay
	last_player_chunk = Vector2i(999999, 999999)


func _setup_ground_shader() -> void:
	if tilemap_layer and tilemap_layer.material == null:
		var mat := ShaderMaterial.new()
		mat.shader = GROUND_SHADER
		tilemap_layer.material = mat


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
	var op_count := 0
	var r_dist := 1 if GameState.low_spec else RENDER_DIST

	# Unload các Chunk ở quá xa (Rút gọn logic lọc bằng phép trừ Vector)
	for chunk in loaded_chunks.keys():
		if abs(chunk.x - center.x) > r_dist or abs(chunk.y - center.y) > r_dist:
			process_chunk_tiles(chunk, -1) # Xóa tile
			clear_chunk_entities(chunk) # xóa thực thể tĩnh của chunk
			loaded_chunks.erase(chunk)
			
			op_count += 1
			if op_count >= MAX_GEN_PER_FRAME:
				op_count = 0
				await get_tree().process_frame

	# Sinh các Chunk mới trong tầm r_dist
	for x in range(center.x - r_dist, center.x + r_dist + 1):
		for y in range(center.y - r_dist, center.y + r_dist + 1):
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
					await get_tree().process_frame

	is_updating = false

# Hàm này xử lý việc sinh hoặc xóa các tile trong một Chunk cụ thể dựa trên source_id
func process_chunk_tiles(chunk_pos: Vector2i, source_id: int) -> void:
	for x in CHUNK_SIZE:
		for y in CHUNK_SIZE:
			var global_tile := chunk_pos * CHUNK_SIZE + Vector2i(x, y)

			# Nếu source_id là -1, xóa tile tại vị trí global_tile, ngược lại, sinh tile dựa trên giá trị noise
			if source_id == -1:
				tilemap_layer.set_cell(global_tile, -1)
				if _water_layer:
					_water_layer.set_cell(global_tile, -1)
				if _decor_layer:
					_decor_layer.set_cell(global_tile, -1)
			else:
				var val := noise.get_noise_2d(global_tile.x, global_tile.y)
				# Nhiễu tần số cao ở rìa để đường ranh cỏ/đất không bị thẳng băng
				var edge := entity_noise.get_noise_2d(global_tile.x * 2.7 + 41.0, global_tile.y * 2.7 - 17.0) * 0.09
				var v := val + edge
				# Hồ cá tự nhiên cố định cạnh khu trại chính (cách spawn 7..12 ô về phía đông)
				var starter_lake := Vector2(global_tile).distance_to(Vector2(10.0, 3.0)) <= 2.6
				var is_water := starter_lake or (v <= -0.32 and Vector2(global_tile).length() > SAFE_SPAWN_TILES)
				if _water_layer and is_water:
					_water_layer.set_cell(global_tile, 0, Vector2i(posmod(global_tile.x, 2), posmod(global_tile.y, 2)))
					tilemap_layer.set_cell(global_tile, -1)
					if _decor_layer:
						_decor_layer.set_cell(global_tile, -1)
				else:
					if _water_layer:
						_water_layer.set_cell(global_tile, -1)
					var near_home := Vector2(global_tile).length() <= SAFE_SPAWN_TILES
					var is_grass := near_home or (v > -0.2 and v <= 0.42)
					var tile := Vector2i(2, 1) if is_grass else Vector2i(0, 3)
					tilemap_layer.set_cell(global_tile, 0, tile)
					_place_decor(global_tile, v, is_grass)


func _place_decor(global_tile: Vector2i, v: float, is_grass: bool) -> void:
	if not _decor_layer:
		return
	var h := fmod(abs(sin(global_tile.x * 37.13 + global_tile.y * 91.7) * 43758.5453), 1.0)
	if h > 0.28:
		_decor_layer.set_cell(global_tile, -1)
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

	# Điểm thám hiểm (Rương Kho Báu Cổ Đại) ở các chunk xa khu trại khởi đầu
	var chest_tile := Vector2i(2147483647, 2147483647)
	var chunk_hash := fmod(abs(sin(chunk_pos.x * 41.73 + chunk_pos.y * 83.19 + float(world_seed % 9973) * 0.13) * 43758.5453), 1.0)
	if Vector2(chunk_pos).length() >= 2.1 and chunk_hash < 0.28:
		var center_cand := chunk_pos * CHUNK_SIZE + Vector2i(4, 4)
		if not is_water_tile(center_cand) and not depleted_tiles.has(center_cand):
			chest_tile = center_cand
			_spawn_entity(ANCIENT_CHEST_SCENE, chest_tile, container)

	for x in CHUNK_SIZE:
		for y in CHUNK_SIZE:
			var global_tile := chunk_pos * CHUNK_SIZE + Vector2i(x, y)
			if global_tile == chest_tile or is_water_tile(global_tile) or depleted_tiles.has(global_tile):
				continue
			# Chừa trống đúng ô khởi đầu (0,0) để người chơi không spawn kẹt trong gốc cây
			if global_tile == Vector2i.ZERO:
				continue

			var terrain_val := noise.get_noise_2d(global_tile.x, global_tile.y)
			var pseudo_rand := fmod(abs(sin(global_tile.x * 12.9898 + global_tile.y * 78.233) * 43758.5453), 1.0)
			var sub_rand := fmod(abs(sin(global_tile.x * 53.71 + global_tile.y * 29.17) * 29431.71), 1.0)

			# Bãi cát ven hồ / bờ biển: mọc Cây dừa nhiệt đới
			if terrain_val <= -0.2:
				if pseudo_rand < 0.11 and Vector2(global_tile).length() > SAFE_SPAWN_TILES:
					_spawn_entity(PALM_SCENE, global_tile, container)
				continue

			var ent_val := entity_noise.get_noise_2d(global_tile.x, global_tile.y)
			var b_val := biome_noise.get_noise_2d(global_tile.x, global_tile.y)

			# Vùng đồi đá cao: sinh thêm Mỏ Quặng Sắt
			if terrain_val > 0.42 and pseudo_rand < 0.14:
				_spawn_entity(IRON_SCENE, global_tile, container)
				continue

			var spawned := false
			for entity_data in entity_types:
				var chance := entity_data.spawn_chance
				if terrain_val > 0.42:
					chance *= (0.45 if entity_data.min_noise < 0.0 else 1.45)
				elif b_val < -0.10:
					chance *= 1.25

				if ent_val >= entity_data.min_noise and ent_val <= entity_data.max_noise and pseudo_rand < chance:
					var chosen: PackedScene = entity_data.scene
					# Đa dạng hoá cây cối theo vùng sinh thái (Thông · Sồi · Cây Táo · Dương xỉ cổ đại)
					if entity_data.name == "Tree":
						if b_val > 0.06:
							chosen = APPLE_SCENE if sub_rand < 0.25 else (GIANT_FERN_SCENE if sub_rand > 0.84 else OAK_SCENE)
						elif b_val < -0.06:
							chosen = GIANT_FERN_SCENE if sub_rand < 0.30 else (OAK_SCENE if sub_rand < 0.55 else chosen)
						elif sub_rand < 0.22:
							chosen = GIANT_FERN_SCENE
					elif entity_data.name == "BerryBush" and sub_rand < 0.42:
						chosen = FERN_BUSH_SCENE
					_spawn_entity(chosen, global_tile, container)
					spawned = true
					break

			if not spawned:
				# Sinh thêm Dương xỉ, Nấm rừng và Bụi hoa hướng dương
				if b_val < -0.06 and sub_rand < 0.09:
					_spawn_entity(FERN_BUSH_SCENE if sub_rand < 0.045 else MUSHROOM_SCENE, global_tile, container)
				elif b_val > 0.08 and sub_rand < 0.085:
					_spawn_entity(FERN_BUSH_SCENE if sub_rand < 0.03 else FLOWER_SCENE, global_tile, container)

func _spawn_entity(scene: PackedScene, tile_pos: Vector2i, parent: Node2D) -> void:
	if not scene: return
	var instance := scene.instantiate() as Node2D

	# Ghi nhớ ô tile để hệ thống lưu trạng thái biết đường xoá
	if "tile_pos" in instance:
		instance.set("tile_pos", tile_pos)

	parent.add_child(instance)
	# Chuyển đổi tọa độ Tile sang vị trí Global Pixel (sau khi vào cây để global_position đúng)
	instance.global_position = tilemap_layer.map_to_local(tile_pos)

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
			n.queue_free()
	tile_nodes.erase(tile)

func setup_world_data(p_seed: int, target_player: Node2D) -> void:
	world_seed = p_seed
	noise.seed = world_seed
	entity_noise.seed = world_seed + 1000
	biome_noise.seed = world_seed + 2500
	
	player_node = target_player
	
	# Reset lại trạng thái để ép ép game load ngay Chunk xung quanh Player
	last_player_chunk = Vector2i(999999, 999999)
