extends Node

## Kiểm tra hệ thống xây dựng (hàng rào) và nuôi trồng (đất trồng):
## đặt đúng ô, chặn đường, gieo hạt, lớn theo thời gian, thu hoạch, lưu/nạp.
##
## Chạy:  godot --headless --path src res://tests/farm_build_test.tscn

var _fail := 0
var _pass := 0
var _world: Node
var _structures: Array
var _tilemap: TileMapLayer


func _ready() -> void:
	print("\n=== FARM & BUILD TEST ===")
	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)
	await get_tree().create_timer(0.6).timeout

	_structures = _world._structures
	_tilemap = _world.world_generation.tilemap_layer
	GameState.active = true
	TimeManager.active = true
	TimeManager.is_night = false

	_freeze_world()

	await _test_craft_wall()
	await _test_wall_blocks_player()
	await _test_wall_damage()
	await _test_craft_farm()
	await _test_plant_and_grow()
	await _test_harvest()
	await _test_place_when_blocked()
	await _test_eat_prefers_crop()
	await _test_bush_drops_seed()
	await _test_save_load()

	print("\n--- FARM & BUILD: %d PASS / %d FAIL ---" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


## Đóng băng sinh thế giới + dọn hết cây đá để kết quả kiểm thử tất định.
func _freeze_world() -> void:
	var wg = _world.world_generation
	wg.player_node = null
	# chỉ xoá các container chunk — TUYỆT ĐỐI không xoá cả EntityContainer (chứa người chơi)
	for chunk in wg.chunk_entities.values():
		if is_instance_valid(chunk):
			chunk.queue_free()
	wg.chunk_entities.clear()
	wg.loaded_chunks.clear()
	wg.tile_nodes.clear()
	wg.depleted_tiles.clear()
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	await get_tree().process_frame


func _player() -> Node2D:
	return _world.local_player


func _give(items: Dictionary) -> void:
	for id in items.keys():
		GameState.add_item(String(id), int(items[id]))


func _walls() -> Array:
	var out: Array = []
	for c in _structures:
		if is_instance_valid(c) and c is Wall and not c.is_broken():
			out.append(c)
	return out


func _farms() -> Array:
	var out: Array = []
	for c in _structures:
		if is_instance_valid(c) and c is FarmPlot:
			out.append(c)
	return out


# --- 1. Chế tạo hàng rào -----------------------------------------------------

func _test_craft_wall() -> void:
	print("\n[1] Chế tạo và đặt hàng rào")
	await _clear_structures()
	_give({"wood": 30, "stone": 30})

	_player().last_direction = Vector2.DOWN
	var ok := GameState.craft("wall")
	await get_tree().process_frame

	_check(ok, "Chế tạo hàng rào thành công")
	_check(_walls().size() == 1, "Hàng rào xuất hiện trong thế giới",
		"có %d" % _walls().size())
	_check(GameState.count("wall") == 0, "Vật phẩm được tiêu sau khi đặt")

	if _walls().is_empty():
		return

	var w: Wall = _walls()[0]
	_check(w.collision_layer == 8, "Hàng rào nằm ở tầng va chạm riêng (8)",
		"layer=%d" % w.collision_layer)

	var player_tile: Vector2i = _tilemap.local_to_map(_player().global_position)
	_check(w.tile_pos == player_tile + Vector2i(0, 1), "Đặt đúng ô ngay trước mặt",
		"%s vs %s" % [w.tile_pos, player_tile + Vector2i(0, 1)])
	_check(_world._occupied.has(w.tile_pos), "Ô đã được ghi nhận là có công trình")
	_check(_player().collision_mask & 8 != 0, "Người chơi va chạm với hàng rào",
		"mask=%d" % _player().collision_mask)


# --- 2. Hàng rào chặn đường --------------------------------------------------

func _test_wall_blocks_player() -> void:
	print("\n[2] Hàng rào chặn đường người chơi")
	await _clear_structures()
	var p := _player()
	var start := p.global_position

	# A: không có rào — đo quãng đường đi được
	var free_dist := await _walk_right(90)

	# B: dựng rào chắn giữa đường
	p.global_position = start
	p.velocity = Vector2.ZERO
	await get_tree().physics_frame

	var wall = load("res://scripts/wall.gd").new()
	_world.entity_container.add_child(wall)
	wall.global_position = start + Vector2(free_dist * 0.4 + 24.0, 0)
	await get_tree().physics_frame

	var blocked_dist := await _walk_right(90)

	_check(free_dist > 60.0, "Không có rào thì đi được", "%.0f px" % free_dist)
	_check(blocked_dist < free_dist - 20.0, "Có rào thì bị chặn lại",
		"tự do %.0f px / có rào %.0f px" % [free_dist, blocked_dist])

	p.global_position = start
	p.velocity = Vector2.ZERO
	await _clear_structures()


## Giữ phím phải trong N khung hình vật lý rồi trả về quãng đường đã đi.
func _walk_right(frames: int) -> float:
	var p := _player()
	var start := p.global_position
	Input.action_press("move_right")
	for i in frames:
		await get_tree().physics_frame
	Input.action_release("move_right")
	p.velocity = Vector2.ZERO
	return p.global_position.x - start.x


# --- 3. Hàng rào bị bóng đêm bào mòn ----------------------------------------

func _test_wall_damage() -> void:
	print("\n[3] Hàng rào bị đập vỡ")
	await _clear_structures()
	var wall = load("res://scripts/wall.gd").new()
	_world.entity_container.add_child(wall)
	wall.global_position = _player().global_position + Vector2(200, 0)
	wall.tile_pos = Vector2i(7, 7)
	_world._occupied[Vector2i(7, 7)] = wall
	await get_tree().process_frame

	var hp0: float = wall.hp
	wall.damage(30.0)
	_check(is_equal_approx(wall.hp, hp0 - 30.0), "Sát thương trừ đúng máu rào",
		"%.0f -> %.0f" % [hp0, wall.hp])

	wall.damage(999.0)
	_check(wall.is_broken(), "Rào gãy khi hết máu")
	_check(not _world._occupied.has(Vector2i(7, 7)), "Ô được giải phóng sau khi rào gãy")

	await get_tree().create_timer(0.7).timeout
	_check(not is_instance_valid(wall), "Rào gãy được dọn khỏi scene")
	await _clear_structures()


# --- 4. Chế tạo đất trồng ----------------------------------------------------

func _test_craft_farm() -> void:
	print("\n[4] Chế tạo đất trồng")
	await _clear_structures()
	_give({"wood": 20})
	GameState.has_farm = false

	_player().last_direction = Vector2.RIGHT
	var ok := GameState.craft("farm")
	await get_tree().process_frame

	_check(ok, "Chế tạo đất trồng thành công")
	_check(_farms().size() == 1, "Đất trồng xuất hiện trong thế giới",
		"có %d" % _farms().size())
	_check(GameState.has_farm, "Cờ has_farm được bật")


# --- 5. Gieo hạt và lớn lên --------------------------------------------------

func _test_plant_and_grow() -> void:
	print("\n[5] Gieo hạt và cây lớn dần")
	if _farms().is_empty():
		_check(false, "Không có đất trồng để gieo")
		return

	var farm: FarmPlot = _farms()[0]
	_check(farm.state == FarmPlot.State.EMPTY, "Đất mới ở trạng thái trống")

	GameState.inventory.erase("seed")
	_check(not farm.plant(), "Không có hạt thì không gieo được")

	_give({"seed": 2})
	_check(farm.plant(), "Gieo hạt thành công")
	_check(farm.state == FarmPlot.State.GROWING, "Chuyển sang trạng thái đang mọc")
	_check(GameState.count("seed") == 1, "Trừ đúng 1 hạt giống",
		"còn %d" % GameState.count("seed"))

	var crop: Sprite2D = farm.get_node_or_null("Crop")
	_check(crop != null and crop.visible, "Mầm cây hiện ra trên đất")

	TimeManager.is_night = false
	farm.growth = 0.0
	await get_tree().create_timer(0.5).timeout
	var day_growth: float = farm.growth

	TimeManager.is_night = true
	farm.growth = 0.0
	await get_tree().create_timer(0.5).timeout
	var night_growth: float = farm.growth

	_check(day_growth > night_growth * 2.0, "Ban ngày cây lớn nhanh hơn ban đêm",
		"ngày %.1f / đêm %.1f" % [day_growth, night_growth])

	TimeManager.is_night = false
	farm.growth = FarmPlot.GROW_TIME - 0.02
	await get_tree().create_timer(0.35).timeout
	_check(farm.state == FarmPlot.State.RIPE, "Cây chín khi đủ thời gian",
		"state=%d growth=%.2f" % [farm.state, farm.growth])


# --- 6. Thu hoạch ------------------------------------------------------------

func _test_harvest() -> void:
	print("\n[6] Thu hoạch")
	if _farms().is_empty():
		_check(false, "Không có đất trồng để thu hoạch")
		return

	var farm: FarmPlot = _farms()[0]
	for p in get_tree().get_nodes_in_group("pickup"):
		p.queue_free()
	await get_tree().process_frame

	var crop_before := GameState.count("crop")
	var seed_before := GameState.count("seed")

	_check(farm.harvest(), "Thu hoạch thành công")
	_check(farm.state == FarmPlot.State.EMPTY, "Đất trở về trạng thái trống để trồng tiếp")

	await get_tree().create_timer(1.4).timeout
	_check(GameState.count("crop") == crop_before + FarmPlot.HARVEST_CROP,
		"Nhận đúng số củ mì", "có %d" % GameState.count("crop"))
	_check(GameState.count("seed") >= seed_before,
		"Thu hoạch trả lại hạt giống", "có %d" % GameState.count("seed"))


# --- 7. Không đặt được khi bị chặn ------------------------------------------

func _test_place_when_blocked() -> void:
	print("\n[7] Không đặt được khi hết chỗ")
	await _clear_structures()
	_give({"wood": 10})

	var p := _player()
	p.last_direction = Vector2.DOWN
	var player_tile: Vector2i = _tilemap.local_to_map(p.global_position)
	var front: Vector2i = player_tile + Vector2i(0, 1)

	var blocked_tiles := [
		front,
		front + Vector2i(-1, 0),
		front + Vector2i(1, 0),
		front + Vector2i(0, 1),
	]
	for t in blocked_tiles:
		_world._occupied[t] = true

	var wood_before := GameState.count("wood")
	GameState.craft("wall")
	await get_tree().process_frame

	_check(_walls().is_empty(), "Không dựng được rào khi hết chỗ",
		"có %d" % _walls().size())
	_check(GameState.count("wood") == wood_before, "Nguyên liệu được trả lại",
		"%d -> %d" % [wood_before, GameState.count("wood")])

	for t in blocked_tiles:
		_world._occupied.erase(t)
	await _clear_structures()


# --- 8. Ăn: ưu tiên món no hơn ----------------------------------------------

func _test_eat_prefers_crop() -> void:
	print("\n[8] Q ăn món no nhất")
	GameState.inventory.clear()
	GameState.hunger = 10.0
	_give({"berry": 3, "crop": 1})

	GameState.eat_food()
	_check(is_equal_approx(GameState.hunger, 44.0), "Ăn củ mì trước (+34)",
		"đói=%.0f" % GameState.hunger)
	_check(GameState.count("crop") == 0, "Đã dùng củ mì")
	_check(GameState.count("berry") == 3, "Quả mọng còn nguyên")

	GameState.hunger = 10.0
	GameState.eat_food()
	_check(is_equal_approx(GameState.hunger, 28.0), "Hết củ thì ăn quả (+18)",
		"đói=%.0f" % GameState.hunger)


# --- 9. Bụi quả rơi hạt giống ------------------------------------------------

func _test_bush_drops_seed() -> void:
	print("\n[9] Bụi quả có hạt giống")
	var bush: Node = load("res://scenes/BerryBush.tscn").instantiate()
	_check(bush.bonus_item == "seed", "Bụi quả cấu hình rơi hạt giống",
		"bonus=%s" % bush.bonus_item)
	_check(bush.bonus_chance > 0.0, "Tỉ lệ rơi hạt lớn hơn 0",
		"%.2f" % bush.bonus_chance)
	bush.free()

	_check(ItemDB.RECIPES.has("seed"), "Có công thức chế hạt giống")
	GameState.inventory.clear()
	_give({"berry": 4})
	_check(GameState.craft("seed"), "Đổi quả mọng thành hạt được")
	_check(GameState.count("seed") == 1, "Nhận 1 hạt giống")
	_check(GameState.count("berry") == 2, "Mất 2 quả mọng",
		"còn %d" % GameState.count("berry"))


# --- 10. Lưu / nạp công trình ------------------------------------------------

func _test_save_load() -> void:
	print("\n[10] Lưu và nạp lại công trình")
	await _clear_structures()
	_give({"wood": 40})

	_player().last_direction = Vector2.LEFT
	GameState.craft("wall")
	await get_tree().process_frame

	_player().last_direction = Vector2.RIGHT
	GameState.craft("farm")
	await get_tree().process_frame

	if _farms().is_empty():
		_check(false, "Không tạo được đất trồng để kiểm tra lưu")
		return

	var farm: FarmPlot = _farms()[0]
	_give({"seed": 1})
	farm.plant()
	farm.growth = 12.5
	var farm_pos := farm.global_position

	var wall_count := _walls().size()
	_check(wall_count == 1, "Có 1 hàng rào trước khi lưu", "có %d" % wall_count)
	_check(_world.save_game(), "Ghi file lưu thành công")

	await _clear_structures()
	_world.call("_load_from_disk")
	await get_tree().process_frame

	_check(_walls().size() == wall_count, "Hàng rào được dựng lại",
		"mong đợi %d, có %d" % [wall_count, _walls().size()])

	var farms := _farms()
	_check(farms.size() == 1, "Đất trồng được dựng lại", "có %d" % farms.size())
	if farms.size() == 1:
		var f: FarmPlot = farms[0]
		_check(f.global_position.distance_to(farm_pos) < 1.0, "Đúng vị trí cũ")
		_check(f.state == FarmPlot.State.GROWING, "Trạng thái đang mọc được khôi phục",
			"state=%d" % f.state)
		# nạp xong cây tiếp tục lớn nên chỉ so xấp xỉ
		_check(absf(f.growth - 12.5) < 1.5, "Tiến độ lớn được khôi phục",
			"%.2f" % f.growth)
		_check(_world._occupied.has(f.tile_pos), "Ô đất trồng được đăng ký lại")

	SaveGame.erase()
	await _clear_structures()


# --- Tiện ích ----------------------------------------------------------------

func _clear_structures() -> void:
	for c in _structures:
		if is_instance_valid(c):
			c.queue_free()
	_structures.clear()
	_world._occupied.clear()
	await get_tree().process_frame


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label, ("  [" + detail + "]") if detail != "" else "")
