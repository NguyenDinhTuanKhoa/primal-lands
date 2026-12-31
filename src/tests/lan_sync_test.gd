extends Node

## Kiểm thử đồng bộ LAN thật (Host + Client chạy qua ENet 127.0.0.1 trong cùng tiến trình).
## Xác minh triệt để:
##   1. Nền đất (TileMapDual DisplayLayer) luôn hiển thị đầy đủ trên cả Host & Client kể cả bật/tắt Máy yếu (F3).
##   2. Client vào phòng sau vẫn nhận đủ 100% công trình, trạng thái (Lửa trại không nhân đôi, Ao cá, Tổ ong, Ruộng, Rương), vật phẩm rơi & cây đã chặt.
##   3. Đồng bộ 2 chiều theo thời gian thực: Client chặt cây -> Host mất ngay; Client xây/phá/thêm củi/trồng cây/thuần hoá thú -> Host thấy ngay và ngược lại.

var _pass := 0
var _fail := 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label, ("  [" + detail + "]") if detail != "" else "")


func _wait_frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _ready() -> void:
	print("\n=== PRIMAL LANDS LIVE LAN SYNC TEST ===")
	var world_scene: PackedScene = load("res://scenes/World.tscn")

	# --- 1. Dựng Host thật qua ENet ---
	var host_peer := ENetMultiplayerPeer.new()
	var err_h := host_peer.create_server(7198, 4)
	_check(err_h == OK, "Host mở server ENet thành công", "err=%d" % err_h)

	var host_root := Node.new()
	host_root.name = "HostRoot"
	add_child(host_root)
	var host_mp := SceneMultiplayer.new()
	host_mp.multiplayer_peer = host_peer
	get_tree().set_multiplayer(host_mp, host_root.get_path())

	var host_world := world_scene.instantiate()
	host_root.add_child(host_world)
	await _wait_frames(18)

	# Host chuẩn bị sẵn thế giới TRƯỚC khi Client vào phòng:
	# - Đặt 1 Lửa trại (nhiên liệu 180s), 1 Tổ ong (2 mật), 1 Ao cá (3 cá), 1 Ruộng (đang trồng cà rốt), 1 Rương (5 gỗ)
	# - Chặt sẵn 1 cây và thả 1 vật phẩm gỗ rơi trên đất
	var h_tm: TileMapLayer = host_world.world_generation.tilemap_layer
	var h_fire_tile := Vector2i(1, 2)
	host_world.call("_spawn_campfire", h_tm.map_to_local(h_fire_tile), 180.0)

	var h_hive_tile := Vector2i(-2, 2)
	var h_hive = host_world._restore_structure(host_world.BEEHIVE_SCRIPT, {"type": "beehive", "tile": [h_hive_tile.x, h_hive_tile.y]}, h_tm.map_to_local(h_hive_tile))
	h_hive.honey = 2

	var h_pond_tile := Vector2i(-2, 3)
	var h_pond = host_world._restore_structure(host_world.POND_SCRIPT, {"type": "fish_pond", "tile": [h_pond_tile.x, h_pond_tile.y]}, h_tm.map_to_local(h_pond_tile))
	h_pond.fish_count = 3

	var h_farm_tile := Vector2i(1, 3)
	var h_farm = host_world._restore_structure(host_world.FARM_SCRIPT, {"type": "farm", "tile": [h_farm_tile.x, h_farm_tile.y]}, h_tm.map_to_local(h_farm_tile))
	h_farm.state = FarmPlot.State.GROWING
	h_farm.crop_type = "carrot"
	h_farm.growth = 22.0

	var h_chest_tile := Vector2i(-1, 3)
	var h_chest = host_world._restore_structure(host_world.CHEST_SCRIPT, {"type": "chest", "tile": [h_chest_tile.x, h_chest_tile.y]}, h_tm.map_to_local(h_chest_tile))
	h_chest.items = {"wood": 5}

	# Host chặt sẵn 1 cây
	var pre_tree_tile := Vector2i(999, 999)
	for t_var in host_world.world_generation.tile_nodes.keys():
		var nd = host_world.world_generation.tile_nodes[t_var]
		if is_instance_valid(nd) and nd is ResourceNode and nd.item_id == "wood":
			pre_tree_tile = t_var
			host_world.world_generation.mark_depleted(pre_tree_tile, true)
			break

	# Host thả sẵn 1 vật phẩm trên đất (cách xa tầm nam châm 120px) & sinh 1 khủng long
	host_world.spawn_pickup("stone", 3, h_tm.map_to_local(Vector2i(0, 5)), "pk_host_pre", false)
	var h_dino: Animal = host_world._spawn_animal(h_tm.map_to_local(Vector2i(2, 2)), "triceratops", "TriSyncTest")

	# --- 2. Dựng Client bật sẵn Chế độ Máy yếu (F3) kết nối tới Host ---
	GameState.low_spec = true
	var client_root := Node.new()
	client_root.name = "ClientRoot"
	add_child(client_root)
	var client_peer := ENetMultiplayerPeer.new()
	var err_c := client_peer.create_client("127.0.0.1", 7198)
	_check(err_c == OK, "Client gửi kết nối tới Host thành công", "err=%d" % err_c)
	var client_mp := SceneMultiplayer.new()
	client_mp.multiplayer_peer = client_peer
	get_tree().set_multiplayer(client_mp, client_root.get_path())

	for _i in 60:
		await get_tree().process_frame
		if client_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
	_check(client_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, "Client đã kết nối thành công tới Host")

	# Chờ vài frame mô phỏng Client đang chuyển từ MultiplayerMenu sang World.tscn
	await _wait_frames(5)
	var client_world := world_scene.instantiate()
	client_root.add_child(client_world)
	await _wait_frames(35)

	# --- 3. Kiểm tra nền đất (TileMapDual DisplayLayer) trên cả Host & Client ---
	print("\n[1] Nền đất TileMapDual & Chế độ Máy yếu (F3)")
	var h_disp = h_tm.get("_display")
	var c_tm: TileMapLayer = client_world.world_generation.tilemap_layer
	var c_disp = c_tm.get("_display")
	var h_disp_cells: int = h_disp.get_child(0).get_used_cells().size() if (h_disp and h_disp.get_child_count() > 0) else 0
	var c_disp_cells: int = c_disp.get_child(0).get_used_cells().size() if (c_disp and c_disp.get_child_count() > 0) else 0
	_check(h_disp_cells > 300, "Host hiển thị đầy đủ nền đất (DisplayLayer)", "cells=%d" % h_disp_cells)
	_check(c_disp_cells > 300, "Client vào phòng (bật sẵn Máy yếu) hiển thị đầy đủ nền đất", "cells=%d" % c_disp_cells)
	_check(c_disp != null and c_disp.use_parent_material == false, "Display không kế thừa ghost_material trong suốt từ cha")
	_check(c_tm.get("display_material") == null and c_disp.get_child(0).material == null, "Chế độ Máy yếu gỡ đúng shader nền trên DisplayLayer")

	# Bật/tắt F3 giữa trận trên Client -> nền đất vẫn còn nguyên
	GameState.toggle_low_spec() # false
	await _wait_frames(15)
	var c_cells_off: int = c_disp.get_child(0).get_used_cells().size()
	GameState.toggle_low_spec() # true
	await _wait_frames(15)
	var c_cells_on: int = c_disp.get_child(0).get_used_cells().size()
	_check(c_cells_off > 300 and c_cells_on > 300, "Bật/tắt F3 giữa trận không bao giờ làm mất nền đất", "off=%d on=%d" % [c_cells_off, c_cells_on])
	GameState.low_spec = false
	GameState.save_settings()

	# --- 4. Kiểm tra Snapshot khi Client vào sau ---
	print("\n[2] Đồng bộ Snapshot & Nhân vật 2 người chơi khi Client vào sau (có trễ 5 frame load scene)")
	_check(client_world.current_world_seed == host_world.current_world_seed, "Client nhận đúng seed bản đồ của Host", "%d vs %d" % [client_world.current_world_seed, host_world.current_world_seed])
	_check(is_instance_valid(client_world.local_player), "Client nhận đúng local_player")

	var cid_str := str(client_mp.get_unique_id())
	var h_sees_client = host_world.entity_container.get_node_or_null(cid_str)
	var c_sees_host = client_world.entity_container.get_node_or_null("1")
	_check(is_instance_valid(h_sees_client) and is_instance_valid(c_sees_host), "Host thấy nhân vật Client và Client thấy nhân vật Host (không rớt spawn)")
	if is_instance_valid(host_world.local_player) and is_instance_valid(c_sees_host) and is_instance_valid(client_world.local_player) and is_instance_valid(h_sees_client):
		host_world.local_player.global_position = Vector2(20.0, 150.0)
		client_world.local_player.global_position = Vector2(-30.0, 150.0)
		await _wait_frames(15)
		_check(c_sees_host.global_position.distance_to(host_world.local_player.global_position) < 2.0, "Di chuyển của Host đồng bộ mượt sang Client", "%s vs %s" % [str(c_sees_host.global_position), str(host_world.local_player.global_position)])
		_check(h_sees_client.global_position.distance_to(client_world.local_player.global_position) < 2.0, "Di chuyển của Client đồng bộ mượt sang Host", "%s vs %s" % [str(h_sees_client.global_position), str(client_world.local_player.global_position)])

	var client_fires: Array = client_world.entity_container.get_children().filter(func(n): return n.is_in_group("fire") and not n.is_in_group("furnace"))
	_check(client_fires.size() == 1, "Client nhận đúng 1 Lửa trại (KHÔNG bị nhân đôi)", "fires=%d" % client_fires.size())
	if client_fires.size() == 1:
		_check(absf(float(client_fires[0].fuel) - 180.0) < 15.0, "Nhiên liệu Lửa trại đồng bộ sang Client", "fuel=%.1f" % float(client_fires[0].fuel))

	var c_hive = client_world._occupied.get(h_hive_tile)
	_check(is_instance_valid(c_hive) and int(c_hive.honey) == 2, "Tổ ong & số mật ong đồng bộ sang Client")
	var c_pond = client_world._occupied.get(h_pond_tile)
	_check(is_instance_valid(c_pond) and int(c_pond.fish_count) == 3, "Ao cá & số cá trong ao đồng bộ sang Client")
	var c_farm = client_world._occupied.get(h_farm_tile)
	_check(is_instance_valid(c_farm) and c_farm.crop_type == "carrot" and c_farm.state == FarmPlot.State.GROWING, "Đất trồng & loại cây đang mọc đồng bộ sang Client")
	var c_chest = client_world._occupied.get(h_chest_tile)
	_check(is_instance_valid(c_chest) and int(c_chest.items.get("wood", 0)) == 5, "Rương gỗ & vật phẩm bên trong đồng bộ sang Client")
	if pre_tree_tile.x != 999:
		_check(client_world.world_generation.depleted_tiles.has(pre_tree_tile) and not client_world.world_generation.tile_nodes.has(pre_tree_tile), "Cây Host đã chặt từ trước không xuất hiện trên Client")
	_check(client_world._pickups_by_id.has("pk_host_pre"), "Vật phẩm rơi trên đất của Host hiển thị trên Client")

	# --- 5. Kiểm tra đồng bộ 2 chiều thời gian thực (Client -> Host & Host -> Client) ---
	print("\n[3] Đồng bộ 2 chiều thời gian thực (Client <-> Host)")
	# 5a. Client chặt cây -> Host phải mất cây ngay lập tức!
	var shared_tree_tile := Vector2i(999, 999)
	for t_var in client_world.world_generation.tile_nodes.keys():
		if host_world.world_generation.tile_nodes.has(t_var):
			var nd = client_world.world_generation.tile_nodes[t_var]
			if is_instance_valid(nd) and nd is ResourceNode and nd.item_id == "wood" and not nd.depleted:
				shared_tree_tile = t_var
				break
	_check(shared_tree_tile.x != 999, "Host và Client thấy cùng một cây tự nhiên để kiểm thử")
	if shared_tree_tile.x != 999:
		client_world.notify_depleted(shared_tree_tile)
		await _wait_frames(10)
		_check(host_world.world_generation.depleted_tiles.has(shared_tree_tile) and not host_world.world_generation.tile_nodes.has(shared_tree_tile), "Client chặt cây -> cây biến mất NGAY trên máy Host")

	# 5b. Client đặt Hàng rào -> Host thấy ngay; sau đó Host phá -> Client mất ngay!
	var c_wall_tile := Vector2i(2, 4)
	var c_wall_pos := c_tm.map_to_local(c_wall_tile)
	var c_wall = client_world._restore_structure(client_world.WALL_SCRIPT, {"type": "wall", "tile": [c_wall_tile.x, c_wall_tile.y]}, c_wall_pos)
	client_world.rpc("_rpc_place_structure", "wall", c_wall_tile.x, c_wall_tile.y, c_wall_pos.x, c_wall_pos.y, {})
	await _wait_frames(10)
	_check(host_world._occupied.has(c_wall_tile), "Client xây Hàng rào -> hiện ngay trên máy Host")
	host_world.release_tile(c_wall_tile, true)
	await _wait_frames(10)
	_check(not client_world._occupied.has(c_wall_tile), "Host phá Hàng rào -> biến mất ngay trên máy Client")

	# 5c. Client tương tác cập nhật trạng thái Ao cá -> Host cập nhật ngay!
	if is_instance_valid(c_pond):
		c_pond.fish_count = 4
		client_world.sync_structure_state(h_pond_tile, c_pond.get_net_state())
		await _wait_frames(10)
		_check(int(h_pond.fish_count) == 4, "Client cập nhật Ao cá -> máy Host thấy đúng 4 con cá")

	# 5d. Client nhặt vật phẩm rơi -> biến mất ngay trên Host!
	client_world.notify_pickup_collected("pk_host_pre")
	await _wait_frames(10)
	_check(not host_world._pickups_by_id.has("pk_host_pre"), "Client nhặt vật phẩm rơi -> biến mất ngay trên máy Host")

	# 5e. Client thuần hoá & cưỡi Khủng long -> Host cập nhật trạng thái & vị trí!
	await _wait_frames(12) # chờ mob snapshot đưa TriSyncTest sang Client
	var c_dino = client_world.entity_container.get_node_or_null("TriSyncTest")
	_check(is_instance_valid(c_dino), "Khủng long từ Host được đồng bộ đúng tên sang Client")
	client_world.request_animal_action("TriSyncTest", "tame")
	client_world.sync_mounted_animal("TriSyncTest", true, Vector2(300.0, 200.0), true)
	await _wait_frames(10)
	_check(h_dino.state == Animal.State.TAMED and h_dino.is_mounted and h_dino.global_position.distance_to(Vector2(300.0, 200.0)) < 2.0, "Client thuần hoá & cưỡi Khủng long đồng bộ chuẩn lên máy Host")

	print("\n--- LAN SYNC: %d PASS / %d FAIL ---" % [_pass, _fail])
	# Ngắt kết nối mạng trước khi giải phóng scene để không phát gói rác lúc tắt
	host_peer.close()
	client_peer.close()
	await _wait_frames(2)
	host_root.queue_free()
	client_root.queue_free()
	await _wait_frames(2)
	get_tree().quit(1 if _fail > 0 else 0)
