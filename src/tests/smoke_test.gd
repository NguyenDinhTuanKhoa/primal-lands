extends Node

## Smoke test: chạy World scene, mô phỏng chặt cây / chế tạo / ban đêm,
## rồi in PASS/FAIL. Dùng để kiểm tra hồi quy sau mỗi lần sửa.
##
## Chạy:  godot --headless --path src res://tests/smoke_test.tscn

var _fail := 0
var _pass := 0
var _world: Node


func _ready() -> void:
	print("\n=== PRIMAL LANDS SMOKE TEST ===")
	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)

	await get_tree().create_timer(0.6).timeout

	GameState.active = true
	TimeManager.active = true

	await _test_world_loaded()
	await _test_chop_tree()
	await _test_craft_campfire()
	await _test_night_cold()
	await _test_eat()
	await _test_depletion_persists()
	await _test_beacon()

	print("\n--- KẾT QUẢ: %d PASS / %d FAIL ---" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label, ("  [" + detail + "]") if detail != "" else "")


func _player() -> Node2D:
	return _world.local_player


func _gen() -> Node:
	return _world.world_generation


func _test_world_loaded() -> void:
	print("\n[1] World khởi tạo")
	_check(_player() != null, "Player đã spawn")
	_check(GameState.health == GameState.MAX_HEALTH, "Máu đầy khi bắt đầu")

	var tiles: Dictionary = _gen().tile_nodes
	_check(tiles.size() > 0, "Có tài nguyên được sinh", "tile_nodes=%d" % tiles.size())

	var chunks: int = _gen().loaded_chunks.size()
	_check(chunks > 0, "Chunk đã load", "chunks=%d" % chunks)


func _test_chop_tree() -> void:
	print("\n[2] Chặt cây và nhặt gỗ")

	var tree: ResourceNode = null
	for node in _gen().tile_nodes.values():
		if is_instance_valid(node) and node.item_id == "wood" and not node.depleted:
			tree = node
			break

	if tree == null:
		_check(false, "Tìm được cây để chặt")
		return
	_check(true, "Tìm được cây để chặt")

	# đứng sát cây để nhặt được vật phẩm rơi
	_player().global_position = tree.global_position + Vector2(10, 0)
	var wood_before := GameState.count("wood")

	for i in tree.max_hits:
		tree.hit(1, _player().global_position)
		await get_tree().process_frame

	_check(tree.depleted, "Cây bị hạ sau %d nhát" % tree.max_hits)

	await get_tree().create_timer(1.6).timeout
	var gained := GameState.count("wood") - wood_before
	_check(gained > 0, "Gỗ vào túi", "nhận được %d" % gained)


func _test_craft_campfire() -> void:
	print("\n[3] Chế tạo lửa trại")
	GameState.add_item("wood", 10)
	GameState.add_item("stone", 10)

	var ok := GameState.craft("campfire")
	_check(ok, "Craft lửa trại thành công")
	await get_tree().process_frame
	_check(GameState.has_built_fire, "Lửa trại được đặt vào thế giới")

	var fires := get_tree().get_nodes_in_group("fire")
	_check(fires.size() > 0, "Lửa trại phát sáng / sưởi ấm", "fires=%d" % fires.size())

	if fires.is_empty():
		return
	var fire = fires[0]

	# --- bán kính ánh sáng phải khớp bán kính sưởi ấm ---
	var light: PointLight2D = fire.get_node("FireLight")
	var light_radius := light.texture_scale * 256.0 / 2.0
	var warm_radius: float = fire.get_warmth_radius()
	_check(absf(light_radius - warm_radius) < 3.0, "Bán kính sáng khớp bán kính sưởi",
		"sáng=%.0f sưởi=%.0f" % [light_radius, warm_radius])

	# --- tiếp nhiên liệu bằng gỗ ---
	fire.fuel = 100.0
	GameState.add_item("wood", 3)
	var wood_before := GameState.count("wood")
	var prompt: String = fire.get_prompt()
	_check(prompt.contains("Thêm củi"), "Có gợi ý thêm củi khi đứng gần", prompt)

	fire.interact(_player())
	_check(fire.fuel > 100.0, "Thêm củi làm tăng nhiên liệu", "fuel=%.0f" % fire.fuel)
	_check(GameState.count("wood") == wood_before - 1, "Trừ đúng 1 gỗ")

	# hết gỗ thì không thêm được
	while GameState.count("wood") > 0:
		GameState.remove_item("wood", 1)
	var fuel_before: float = fire.fuel
	fire.interact(_player())
	_check(is_equal_approx(fire.fuel, fuel_before), "Không có gỗ thì không thêm được củi")


func _test_night_cold() -> void:
	print("\n[4] Ban đêm mất ấm khi xa lửa")
	TimeManager.is_night = true
	TimeManager.time_in_day = TimeManager.DAY_LENGTH + 5.0

	# dời người chơi ra xa lửa
	_player().global_position = Vector2(4000, 4000)
	GameState.warmth = 60.0
	GameState.health = 100.0

	var warmth_before := GameState.warmth
	await get_tree().create_timer(1.2).timeout
	_check(GameState.warmth < warmth_before, "Ấm giảm khi đêm và không có lửa",
		"%.1f -> %.1f" % [warmth_before, GameState.warmth])

	var hunger_before := GameState.hunger
	await get_tree().create_timer(0.8).timeout
	_check(GameState.hunger < hunger_before, "Đói tăng dần theo thời gian")


func _test_eat() -> void:
	print("\n[5] Ăn quả hồi đói")
	GameState.add_item("berry", 3)
	GameState.hunger = 40.0
	var before := GameState.hunger
	GameState.eat_berry()
	_check(GameState.hunger > before, "Ăn quả làm tăng đói", "%.1f -> %.1f" % [before, GameState.hunger])
	_check(GameState.count("berry") == 2, "Trừ đúng 1 quả")


func _test_depletion_persists() -> void:
	print("\n[6] Cây đã chặt không mọc lại sau khi load lại chunk")

	var tree: ResourceNode = null
	for node in _gen().tile_nodes.values():
		if is_instance_valid(node) and node.item_id == "wood" and not node.depleted:
			tree = node
			break
	if tree == null:
		_check(false, "Tìm được cây để test")
		return

	var tile: Vector2i = tree.tile_pos
	var chunk := Vector2i(floori(float(tile.x) / 8.0), floori(float(tile.y) / 8.0))

	for i in tree.max_hits:
		tree.hit(4, _player().global_position)
	await get_tree().process_frame
	_check(tree.depleted, "Cây bị hạ")
	_check(_gen().depleted_tiles.has(tile), "Ô được đánh dấu đã cạn")

	# đi thật xa để chunk bị huỷ
	_player().global_position = Vector2(20000, 20000)
	await get_tree().create_timer(2.0).timeout
	_check(not _gen().chunk_entities.has(chunk), "Chunk cũ đã bị huỷ khi đi xa",
		"chunk=%s" % str(chunk))

	# quay lại
	_player().global_position = Vector2(tile.x * 64 + 32, tile.y * 64 + 32)
	await get_tree().create_timer(1.5).timeout
	_check(_gen().chunk_entities.has(chunk), "Chunk được sinh lại khi quay về")

	var respawned = _gen().tile_nodes.get(tile)
	_check(respawned == null, "Cây KHÔNG mọc lại ở ô đã chặt",
		"vẫn còn node: %s" % str(respawned))


func _test_beacon() -> void:
	print("\n[7] Điều kiện thắng")
	GameState.nights_survived = 0
	GameState.add_item("wood", 40)
	GameState.add_item("stone", 30)

	var blocked := GameState.craft("beacon")
	_check(not blocked, "Chưa đủ 3 đêm thì không craft được tín hiệu")

	GameState.nights_survived = 3
	var ok := GameState.craft("beacon")
	_check(ok, "Đủ điều kiện thì craft được tín hiệu lửa")

	await get_tree().create_timer(3.2).timeout
	_check(GameState.has_won, "Đặt tín hiệu -> thắng game")
