extends Node

## Kiểm tra lưu / nạp: ghi trạng thái, huỷ World, tạo World mới và so sánh.

var _fail := 0
var _pass := 0


func _ready() -> void:
	print("\n=== SAVE / LOAD TEST ===")
	SaveGame.erase()

	# --- phiên 1: chơi và lưu ---
	var w1 = await _new_world(false)
	GameState.active = true
	TimeManager.active = true

	GameState.add_item("wood", 17)
	GameState.add_item("stone", 9)
	GameState.add_item("berry", 4)
	GameState.health = 63.0
	GameState.hunger = 41.0
	GameState.warmth = 88.0
	GameState.nights_survived = 2
	GameState.has_built_fire = true
	TimeManager.day = 3
	TimeManager.time_in_day = 55.0

	var seed1: int = w1.current_world_seed
	var pos1 := Vector2(1234, -567)
	w1.local_player.global_position = pos1

	# chặt một cây để có ô đã cạn
	var tree: ResourceNode = null
	for node in w1.world_generation.tile_nodes.values():
		if is_instance_valid(node) and node.item_id == "wood":
			tree = node
			break
	var tile: Vector2i = Vector2i.ZERO
	if tree:
		tile = tree.tile_pos
		for i in tree.max_hits:
			tree.hit(4, pos1)

	await get_tree().process_frame
	w1.call("_spawn_campfire", Vector2(1400, -600), 210.0)

	var ok: bool = w1.save_game()
	_check(ok, "Ghi được file lưu")
	_check(SaveGame.has_save(), "File lưu tồn tại và đọc được")

	# --- huỷ phiên 1 ---
	remove_child(w1)
	w1.free()
	await get_tree().process_frame

	# --- phiên 2: nạp ---
	GameState.load_on_start = true
	var w2 = await _new_world(true)

	_check(w2.current_world_seed == seed1, "Seed được khôi phục",
		"%d vs %d" % [w2.current_world_seed, seed1])
	_check(TimeManager.day == 3, "Ngày được khôi phục", str(TimeManager.day))
	_check(absf(TimeManager.time_in_day - 55.0) < 0.6, "Giờ trong ngày được khôi phục",
		"%.1f" % TimeManager.time_in_day)
	_check(GameState.nights_survived == 2, "Số đêm đã sống khôi phục")
	_check(GameState.has_built_fire, "Cờ đã dựng lửa khôi phục")
	_check(absf(GameState.health - 63.0) < 0.1, "Máu khôi phục", "%.1f" % GameState.health)
	_check(GameState.count("wood") == 17, "Gỗ khôi phục", str(GameState.count("wood")))
	_check(GameState.count("stone") == 9, "Đá khôi phục", str(GameState.count("stone")))
	_check(GameState.count("berry") == 4, "Quả khôi phục", str(GameState.count("berry")))

	var pos2: Vector2 = w2.local_player.global_position
	_check(pos2.distance_to(pos1) < 2.0, "Vị trí người chơi khôi phục",
		"%s vs %s" % [str(pos2), str(pos1)])

	if tile != Vector2i.ZERO:
		_check(w2.world_generation.depleted_tiles.has(tile),
			"Ô đã khai thác cạn được khôi phục", str(tile))

	var fires := get_tree().get_nodes_in_group("fire")
	_check(fires.size() >= 1, "Lửa trại được dựng lại", "fires=%d" % fires.size())
	if fires.size() >= 1:
		var fuel: float = fires[0].fuel
		_check(fuel > 100.0, "Nhiên liệu lửa trại được khôi phục", "fuel=%.0f" % fuel)

	_check(GameState.active, "Vào thẳng game, không hiện lại màn mở đầu")

	# --- chết thì xoá file lưu ---
	GameState.hurt(999.0, "test")
	await get_tree().process_frame
	_check(not SaveGame.has_save(), "Chết thì xoá file lưu")

	remove_child(w2)
	w2.free()

	print("\n--- SAVE: %d PASS / %d FAIL ---" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _new_world(load_save: bool) -> Node:
	var w = load("res://scenes/World.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(0.5).timeout
	return w


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label, ("  [" + detail + "]") if detail != "" else "")
