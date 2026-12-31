extends Node

## Chụp ảnh màn hình game để kiểm tra giao diện bằng mắt.
## Chạy:  godot --path src --resolution 1280x720 res://tests/screenshot.tscn

const OUT_DIR := "D:/primal-lands/docs/screenshots/"

var _world: Node
var _hud: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)
	_hud = _world.get_node("HUD")

	await get_tree().create_timer(1.2).timeout
	await _shot("01_intro")

	_hud.call("_on_intro_dismissed")
	await get_tree().create_timer(1.6).timeout
	await _shot("02_world_day")

	# mở bảng chế tạo
	_hud.call("_toggle_craft")
	await get_tree().create_timer(0.5).timeout
	await _shot("03_craft")
	_hud.call("_toggle_craft")

	# ban đêm
	TimeManager.is_night = true
	TimeManager.time_in_day = TimeManager.DAY_LENGTH + 10.0
	GameState.warmth = 45.0
	await get_tree().create_timer(1.2).timeout
	await _shot("04_night")

	# thêm đồ vào túi để xem hotbar
	GameState.add_item("wood", 12)
	GameState.add_item("stone", 7)
	GameState.add_item("berry", 3)
	GameState.add_item("axe", 1)
	GameState.add_item("torch", 1)
	await get_tree().create_timer(0.5).timeout
	await _shot("05_hotbar")

	# đứng cạnh cây, cầm rìu -> kiểm tra rìu hiện trong tay + gợi ý tương tác
	TimeManager.is_night = false
	TimeManager.time_in_day = 20.0
	var tree: Node = null
	for node in _world.world_generation.tile_nodes.values():
		if is_instance_valid(node) and node.item_id == "wood" and not node.depleted:
			tree = node
			break
	if tree:
		var p: Node2D = _world.local_player
		p.global_position = tree.global_position + Vector2(38, 6)
		p.last_direction = Vector2(-1, 0)
		p.call("_update_tool_pose")
		p.call("_refresh_hint")
		await get_tree().create_timer(0.6).timeout
		await _shot("06_axe_equipped")

		# chụp giữa động tác chém để kiểm tra animation
		p.call("_play_swing")
		await get_tree().create_timer(0.09).timeout
		await _shot("07_axe_swing")

	# ban đêm có bóng đêm + giáo
	GameState.add_item("spear", 1)
	var p2: Node2D = _world.local_player
	var enemies: Node = _world.get_node("Enemies")
	for offset in [Vector2(150, 40), Vector2(-160, 70), Vector2(60, -140)]:
		var e := Enemy.new()
		enemies.add_child(e)
		e.global_position = p2.global_position + offset
	TimeManager.is_night = true
	TimeManager.time_in_day = TimeManager.DAY_LENGTH + 20.0
	await get_tree().create_timer(0.9).timeout
	await _shot("08_night_enemies")

	# công trình: hàng rào + đất trồng (trời sáng, có cây chín)
	TimeManager.is_night = false
	TimeManager.time_in_day = 22.0
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()

	GameState.add_item("wood", 40)
	GameState.add_item("crop", 4)
	GameState.add_item("seed", 3)

	var p3: Node2D = _world.local_player
	var tilemap: TileMapLayer = _world.world_generation.tilemap_layer
	var structures: Node = _world.entity_container
	var pt: Vector2i = tilemap.local_to_map(p3.global_position)

	# dọn cây/đá quanh khu vực chụp để công trình không bị che mất
	for node in _world.world_generation.tile_nodes.values():
		if is_instance_valid(node) and node.global_position.distance_to(p3.global_position) < 200.0:
			node.queue_free()
	await get_tree().process_frame

	# hàng rào phía trên
	for i in range(-1, 3):
		var w = load("res://scripts/wall.gd").new()
		structures.add_child(w)
		w.global_position = tilemap.map_to_local(pt + Vector2i(i, -1))

	# hai đất trồng phía dưới: một đã chín, một đang mọc
	var f1 = load("res://scripts/farm_plot.gd").new()
	structures.add_child(f1)
	f1.global_position = tilemap.map_to_local(pt + Vector2i(0, 1))

	var f2 = load("res://scripts/farm_plot.gd").new()
	structures.add_child(f2)
	f2.global_position = tilemap.map_to_local(pt + Vector2i(1, 1))
	await get_tree().process_frame

	GameState.add_item("seed", 2)
	f1.plant()
	f1.growth = FarmPlot.GROW_TIME
	f2.plant()
	f2.growth = FarmPlot.GROW_TIME * 0.45

	p3.last_direction = Vector2.DOWN
	p3.call("_refresh_hint")
	await get_tree().create_timer(1.0).timeout
	await _shot("09_farm_wall")

	# chăn nuôi: máng ăn + một con đã thuần + một con còn hoang
	GameState.add_item("wood", 20)
	GameState.add_item("berry", 8)
	GameState.add_item("egg", 2)
	GameState.add_item("milk", 1)

	# đặt máng ngay cạnh luống trồng cho gọn cảnh
	var trough = load("res://scripts/trough.gd").new()
	structures.add_child(trough)
	trough.global_position = tilemap.map_to_local(pt + Vector2i(-1, 1))
	trough.set("tile_pos", pt + Vector2i(-1, 1))
	await get_tree().process_frame
	trough.add_feed(5)

	var fowl: Animal = _world.call("_spawn_animal", tilemap.map_to_local(pt + Vector2i(-2, 1)), "fowl")
	var goat: Animal = _world.call("_spawn_animal", tilemap.map_to_local(pt + Vector2i(2, 1)), "goat")
	await get_tree().process_frame

	# thuần hoá con gà để thấy trạng thái đã nuôi
	GameState.add_item("berry", 2)
	fowl.interact(p3)
	fowl.hunger = 90.0
	fowl.produce_timer = fowl.produce_time * 0.6
	fowl.home = fowl.global_position
	goat.state = Animal.State.TAMED
	goat.hunger = 30.0
	goat.home = goat.global_position

	p3.global_position = tilemap.map_to_local(pt + Vector2i(0, 0))
	await get_tree().create_timer(1.2).timeout
	await _shot("10_animals")

	# bảng Tạm dừng (có cài đặt âm lượng & danh sách phím) và màn chết (cảnh báo mất file lưu + thống kê)
	if not bool(_hud.get("_paused")):
		_hud.call("_toggle_pause")
	await get_tree().create_timer(0.35).timeout
	await _shot("13_pause")
	if bool(_hud.get("_paused")):
		_hud.call("_toggle_pause")
	await get_tree().process_frame

	_hud.call("_show_death")
	await get_tree().create_timer(0.35).timeout
	await _shot("14_death")
	get_tree().paused = false

	get_tree().quit()


func _shot(name: String) -> void:
	if name != "13_pause" and name != "14_death" and is_instance_valid(_hud) and bool(_hud.get("_paused")):
		_hud.call("_toggle_pause")
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := OUT_DIR + name + ".png"
	var err := img.save_png(path)
	print("shot: ", path, " -> ", "OK" if err == OK else "ERR %d" % err)
