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

	GameState.character_id = "ranger"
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
	GameState.character_id = "glacier"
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
	if is_instance_valid(h_sees_client) and is_instance_valid(c_sees_host):
		# Trong test 1 tiến trình, GameState dùng chung nên gọi broadcast_my_appearance
		# thủ công trên từng World để mô phỏng mỗi máy có lựa chọn nhân vật riêng.
		GameState.character_id = "ranger"
		host_world.broadcast_my_appearance()
		await _wait_frames(4)
		GameState.character_id = "glacier"
		client_world.broadcast_my_appearance()
		var hspr := h_sees_client.get_node_or_null("Sprite2D") as Sprite2D
		var cspr := c_sees_host.get_node_or_null("Sprite2D") as Sprite2D
		var hpath := ""
		var cpath := ""
		for _try in 60:
			await get_tree().process_frame
			hpath = String(hspr.texture.resource_path) if hspr and hspr.texture else ""
			cpath = String(cspr.texture.resource_path) if cspr and cspr.texture else ""
			if hpath.ends_with("player_glacier.png") and cpath.ends_with("player_ranger.png"):
				break
		_check(hpath.ends_with("player_glacier.png"), "Host thấy đúng nhân vật Client đã chọn (glacier)", hpath)
		_check(cpath.ends_with("player_ranger.png"), "Client thấy đúng nhân vật Host đã chọn (ranger)", cpath)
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

	# --- 6. Kiểm tra Cứu đồng đội qua LAN & Tự Hồi sinh khi không ai cứu ---
	print("\n[4] Cứu đồng đội qua LAN (Revive) & Hồi sinh khi không ai cứu (Respawn)")
	if is_instance_valid(h_sees_client) and is_instance_valid(client_world.local_player):
		# Client gục -> Host phải thấy trạng thái bị gục
		client_world.local_player.set_downed(true)
		client_world.broadcast_downed_state(true)
		await _wait_frames(15)
		_check(bool(h_sees_client.get("is_downed")), "Client bị gục -> Host thấy ngay trạng thái cần cứu (is_downed=true)")
		var h_hud := host_world.get_node_or_null("HUD")
		if h_hud and h_hud.has_method("_update_downed_and_rescue_hud"):
			h_hud.call("_update_downed_and_rescue_hud", 0.25)
		var h_banner := h_hud.get("_teammate_down_banner") as Control if h_hud else null
		_check(h_banner != null and h_banner.visible, "HUD của Host hiện banner chỉ hướng đồng đội đang gục cần cứu")

		# Host chạy lại bấm E cứu Client -> gói RPC qua ENet dựng Client dậy!
		host_world.request_revive_player(h_sees_client)
		await _wait_frames(15)
		_check(not bool(h_sees_client.get("is_downed")) and not bool(client_world.local_player.get("is_downed")),
			"Host cứu đồng đội qua LAN -> cả Host lẫn Client đều đứng dậy thành công")

	# Host bị gục & không ai cứu -> bấm nút Hồi sinh về Làng / Giường
	if is_instance_valid(host_world.local_player) and is_instance_valid(c_sees_host):
		host_world.local_player.set_downed(true)
		host_world.broadcast_downed_state(true)
		await _wait_frames(12)
		_check(bool(c_sees_host.get("is_downed")), "Host bị gục -> Client thấy ngay trạng thái cần cứu")
		host_world.respawn_local_player()
		await _wait_frames(15)
		_check(not GameState.is_dead and not GameState.is_downed and GameState.health >= 70.0 and not bool(c_sees_host.get("is_downed")),
			"Khi không ai cứu, nút Hồi sinh dựng nhân vật dậy an toàn (+75 máu) và đồng bộ sang đồng đội")

	# --- 7. Đồng nhất hình ảnh: đòn đánh, cưỡi thú, gốc cây, vị trí vật rơi ---
	print("\n[5] Đồng nhất hình ảnh Host <-> Client")
	if is_instance_valid(h_sees_client) and is_instance_valid(client_world.local_player):
		client_world.broadcast_player_fx("swing", ["iron_sword", 1.0, 0.0, 1.0])
		await _wait_frames(10)
		_check(String(h_sees_client.get("_remote_wkind")) == "iron_sword", "Client vung đòn -> Host thấy animation vung đòn của Client")
		client_world.broadcast_player_fx("ride", [true])
		await _wait_frames(10)
		_check(bool(h_sees_client.call("is_riding")), "Client lên thú cưỡi -> Host thấy Client ngồi trên lưng thú")
		client_world.broadcast_player_fx("ride", [false])
		await _wait_frames(10)
		_check(not bool(h_sees_client.call("is_riding")), "Client xuống thú -> Host thấy Client xuống theo")
	var h_shadow := Enemy.new()
	h_shadow.name = "ShadowSyncTest"
	host_world._enemies.add_child(h_shadow)
	h_shadow.global_position = Vector2(400.0, 300.0)
	await _wait_frames(15)
	var c_shadow = client_world._enemies.get_node_or_null("ShadowSyncTest")
	_check(is_instance_valid(c_shadow) and c_shadow.is_inside_tree(), "Bóng đêm do Host sinh ra -> Client cũng nhìn thấy")
	if is_instance_valid(c_shadow):
		_check(c_shadow.global_position.distance_to(h_shadow.global_position) < 40.0 and c_shadow.visible, "Bóng đêm hiện đúng chỗ trên Client")
	var s_tile := Vector2i(9000, 9000)
	var rn := ResourceNode.new()
	var s_spr := Sprite2D.new()
	s_spr.name = "Sprite2D"
	s_spr.texture = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	rn.add_child(s_spr)
	rn.stump_texture = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	rn.tile_pos = s_tile
	host_world.add_child(rn)
	host_world.world_generation.tile_nodes[s_tile] = rn
	host_world.world_generation.mark_depleted(s_tile, true)
	await _wait_frames(3)
	_check(is_instance_valid(rn) and not rn.is_queued_for_deletion() and rn.depleted and rn.stump_texture == s_spr.texture, "Cây bị máy kia chặt -> còn GỐC CÂY y hệt (không biến mất)")
	var pk_h: Pickup = host_world.spawn_pickup("wood", 1, Vector2(5000, 5000), "pk_det_test", false)
	var pk_c: Pickup = client_world.spawn_pickup("wood", 1, Vector2(5000, 5000), "pk_det_test", false)
	_check(pk_h != null and pk_c != null and pk_h.get("_spawn_offset") == pk_c.get("_spawn_offset"), "Vật rơi nảy ra ĐÚNG cùng một chỗ trên cả 2 máy")

	# --- 8. Phòng Đấu Solo 1v1 (5 Mạng, Súng, Búa Chiến & Chỗ Núp) ---
	print("\n[6] Phòng Đấu Solo 1v1 (5 Mạng · Súng & Búa Chiến · Chỗ Núp)")
	GameState.inventory.clear()
	GameState.inventory["wood"] = 17
	host_world.enter_solo_arena()
	await _wait_frames(8)
	_check(GameState.in_solo_arena and GameState.count("war_hammer") >= 1 and GameState.count("rifle") >= 1,
		"Vào Phòng Solo -> tự động trang bị Búa Chiến Sắt & toàn bộ Súng đạn")
	_check(int(host_world._solo_lives.get(1, 0)) == 5, "Mỗi người bắt đầu với đúng 5 Mạng (♥♥♥♥♥)")
	_check(host_world._solo_arena != null and host_world._solo_arena._covers.size() >= 14,
		"Phòng Solo có đủ chỗ để núp (Bao cát, Trụ đá & Thùng gỗ chắn đạn)")

	var crate_entry: Dictionary = host_world._solo_arena._covers[11]
	var crate_hp0 := float(crate_entry["hp"])
	host_world._solo_arena.damage_cover(11, 50.0, false)
	_check(float(host_world._solo_arena._covers[11]["hp"]) < crate_hp0, "Thùng gỗ núp chắn đạn nhận sát thương khi trúng đạn/Búa Chiến")

	GameState.spawn_protect_timer = 0.0
	GameState.hurt(200.0, "Trúng Búa Chiến!")
	await _wait_frames(4)
	_check(not GameState.is_dead and not GameState.is_downed and int(host_world._solo_lives.get(1, 0)) == 4,
		"Hết máu trong Phòng Solo trừ 1 mạng (5 -> 4), KHÔNG chết sinh tồn mà hồi sinh tiếp")

	host_world.request_solo_rematch()
	await _wait_frames(4)
	_check(int(host_world._solo_lives.get(1, 0)) == 5 and float(host_world._solo_arena._covers[11]["hp"]) == crate_hp0,
		"Đấu lại (Rematch) khôi phục đủ 5 Mạng & dựng lại toàn bộ Thùng gỗ núp")

	host_world.exit_solo_arena()
	await _wait_frames(4)
	_check(not GameState.in_solo_arena and GameState.count("wood") == 17 and GameState.count("war_hammer") == 0,
		"Rời Phòng Solo -> khôi phục nguyên vẹn 100% túi đồ sinh tồn cũ")

	# --- 9. Hỗ trợ Nhiều Người (17 người) + Parse Mã Phòng / Link Online ---
	print("\n[7] NetworkManager: Tối đa 17 người & Nhận diện Mã Phòng / Link Online / VPN / LAN")
	_check(NetworkManager.MAX_CLIENTS >= 16, "MAX_CLIENTS >= 16 (hỗ trợ tối đa 17 người cùng phòng)", "max=%d" % NetworkManager.MAX_CLIENTS)
	var p_lhr := NetworkManager.parse_join_target("LHR-test99", 7000)
	_check(bool(p_lhr.get("valid", false)) and String(p_lhr.get("mode", "")) == "ws" and String(p_lhr.get("url", "")) == "wss://test99.lhr.life",
		"parse_join_target hiểu Mã Phòng LHR-test99 -> wss://test99.lhr.life", str(p_lhr))
	var p_https := NetworkManager.parse_join_target("https://abc.lhr.life", 7000)
	_check(bool(p_https.get("valid", false)) and String(p_https.get("mode", "")) == "ws" and String(p_https.get("url", "")) == "wss://abc.lhr.life",
		"parse_join_target hiểu link https://abc.lhr.life -> wss://abc.lhr.life", str(p_https))
	var p_ngrok := NetworkManager.parse_join_target("0.tcp.ap.ngrok.io:14321", 7000)
	_check(bool(p_ngrok.get("valid", false)) and int(p_ngrok.get("port", 0)) == 14321,
		"parse_join_target hiểu domain:port (0.tcp.ap.ngrok.io:14321)", str(p_ngrok))
	var p_radmin := NetworkManager.parse_join_target("26.83.44.221:7000", 7000)
	_check(bool(p_radmin.get("valid", false)) and String(p_radmin.get("host", "")) == "26.83.44.221" and NetworkManager.ip_kind("26.83.44.221") == "radmin",
		"parse_join_target hiểu Radmin VPN 26.83.44.221:7000", str(p_radmin))
	var p_ts := NetworkManager.parse_join_target("100.75.10.2", 7000)
	_check(bool(p_ts.get("valid", false)) and NetworkManager.ip_kind("100.75.10.2") == "tailscale",
		"parse_join_target & ip_kind hiểu Tailscale VPN 100.75.10.2", str(p_ts))
	var p_lan := NetworkManager.parse_join_target("192.168.1.10", 7000)
	_check(bool(p_lan.get("valid", false)) and String(p_lan.get("mode", "")) == "auto" and NetworkManager.ip_kind("192.168.1.10") == "lan",
		"parse_join_target hiểu IP LAN 192.168.1.10", str(p_lan))

	# --- 10. Phòng 3 người chơi cùng lúc (Host + Client 1 + Client 2) ---
	print("\n[8] Phòng 3 người chơi cùng lúc (Host + Client 1 + Client 2) & Solo 3 người")
	var client2_root := Node.new()
	client2_root.name = "Client2Root"
	add_child(client2_root)
	var client2_peer := ENetMultiplayerPeer.new()
	var err_c2 := client2_peer.create_client("127.0.0.1", 7198)
	_check(err_c2 == OK, "Client 2 gửi kết nối tới Host thành công", "err=%d" % err_c2)
	var client2_mp := SceneMultiplayer.new()
	client2_mp.multiplayer_peer = client2_peer
	get_tree().set_multiplayer(client2_mp, client2_root.get_path())
	for _i in 60:
		await get_tree().process_frame
		if client2_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
	_check(client2_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, "Client 2 kết nối thành công vào phòng đang có 2 người")
	var client2_world := world_scene.instantiate()
	client2_root.add_child(client2_world)
	await _wait_frames(35)

	var c2_id_str := str(client2_mp.get_unique_id())
	var h_sees_c2 = host_world.entity_container.get_node_or_null(c2_id_str)
	var c1_sees_c2 = client_world.entity_container.get_node_or_null(c2_id_str)
	var c2_sees_h = client2_world.entity_container.get_node_or_null("1")
	var c2_sees_c1 = client2_world.entity_container.get_node_or_null(cid_str)
	_check(is_instance_valid(h_sees_c2) and is_instance_valid(c1_sees_c2) and is_instance_valid(c2_sees_h) and is_instance_valid(c2_sees_c1),
		"Cả 3 người chơi (Host, Client 1, Client 2) đều nhìn thấy nhau đầy đủ")

	# Thử bảng điểm Solo 3 người (Free-For-All)
	host_world._solo_lives = {1: 5, 2: 4, 3: 3}
	host_world._solo_names = {1: "Host", 2: "BanA", 3: "BanB"}
	host_world._solo_winner = ""
	GameState.in_solo_arena = true
	var h_hud_s := host_world.get_node_or_null("HUD")
	if h_hud_s and h_hud_s.has_method("_refresh_solo_bar"):
		h_hud_s.call("_refresh_solo_bar")
	var slbl: Label = h_hud_s.get("_solo_score_lbl") if h_hud_s else null
	_check(slbl != null and slbl.text.find("3 người") != -1 and slbl.text.find("BanB") != -1,
		"Bảng điểm Solo hiển thị gọn đầy đủ khi 3+ người cùng đấu", slbl.text if slbl else "")
	GameState.in_solo_arena = false
	host_world._solo_lives.clear()
	host_world._solo_names.clear()

	# Đóng phiên ENet trước khi chạy phiên WebSocket Online
	host_peer.close()
	client_peer.close()
	client2_peer.close()
	await _wait_frames(3)
	host_root.queue_free()
	client_root.queue_free()
	client2_root.queue_free()
	await _wait_frames(4)

	# --- 11. Kiểm thử WebSocketMultiplayerPeer (Online Khác Mạng) ---
	print("\n[9] Online Khác Mạng qua WebSocketMultiplayerPeer (ws://127.0.0.1)")
	var ws_host_peer := WebSocketMultiplayerPeer.new()
	ws_host_peer.inbound_buffer_size = 1048576
	ws_host_peer.outbound_buffer_size = 1048576
	ws_host_peer.max_queued_packets = 4096
	var err_wsh := ws_host_peer.create_server(7199)
	_check(err_wsh == OK, "Host mở server WebSocket Online (1MB buffer) thành công", "err=%d" % err_wsh)

	var ws_hroot := Node.new()
	ws_hroot.name = "WsHostRoot"
	add_child(ws_hroot)
	var ws_hmp := SceneMultiplayer.new()
	ws_hmp.multiplayer_peer = ws_host_peer
	get_tree().set_multiplayer(ws_hmp, ws_hroot.get_path())
	var ws_hworld := world_scene.instantiate()
	ws_hroot.add_child(ws_hworld)
	await _wait_frames(15)

	var ws_croot := Node.new()
	ws_croot.name = "WsClientRoot"
	add_child(ws_croot)
	var ws_client_peer := WebSocketMultiplayerPeer.new()
	ws_client_peer.inbound_buffer_size = 1048576
	ws_client_peer.outbound_buffer_size = 1048576
	ws_client_peer.max_queued_packets = 4096
	var err_wsc := ws_client_peer.create_client("ws://127.0.0.1:7199")
	_check(err_wsc == OK, "Client kết nối WebSocket Online (ws://127.0.0.1:7199) thành công", "err=%d" % err_wsc)
	var ws_cmp := SceneMultiplayer.new()
	ws_cmp.multiplayer_peer = ws_client_peer
	get_tree().set_multiplayer(ws_cmp, ws_croot.get_path())
	for _i in 90:
		await get_tree().process_frame
		if ws_client_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
	_check(ws_client_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, "Client WebSocket bắt tay CONNECTED thành công với Host")
	var ws_cworld := world_scene.instantiate()
	ws_croot.add_child(ws_cworld)
	await _wait_frames(35)
	_check(ws_cworld.current_world_seed == ws_hworld.current_world_seed and is_instance_valid(ws_cworld.local_player),
		"Thế giới & nhân vật đồng bộ hoàn hảo qua WebSocket Online", "%d vs %d" % [ws_cworld.current_world_seed, ws_hworld.current_world_seed])
	var ws_cid := str(ws_cmp.get_unique_id())
	_check(is_instance_valid(ws_hworld.entity_container.get_node_or_null(ws_cid)) and is_instance_valid(ws_cworld.entity_container.get_node_or_null("1")),
		"Host & Client nhìn thấy nhau đầy đủ qua WebSocket Online")

	print("\n--- LAN & ONLINE SYNC: %d PASS / %d FAIL ---" % [_pass, _fail])
	ws_host_peer.close()
	ws_client_peer.close()
	await _wait_frames(2)
	ws_hroot.queue_free()
	ws_croot.queue_free()
	await _wait_frames(2)
	get_tree().quit(1 if _fail > 0 else 0)
