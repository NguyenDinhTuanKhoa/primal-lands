extends Node

## Kiểm thử toàn bộ gói nâng cấp kiểu Minecraft:
## Auto-connect tường/rào, cổng chuồng, cửa xoay, trú ẩn trong nhà, rương gỗ, nấu ăn, dẫn thú & nhân giống, âm thanh.

const WORLD_SCENE := preload("res://scenes/World.tscn")

var _world: Node2D
var _passed := 0
var _failed := 0


func _ready() -> void:
	print("\n=== MINECRAFT UPGRADE TEST ===")
	_world = WORLD_SCENE.instantiate()
	add_child(_world)
	GameState.active = true
	TimeManager.active = true
	await get_tree().process_frame
	await get_tree().process_frame

	await _test_procedural_audio()
	await _test_auto_connect_and_shelter()
	await _test_chest_and_cooking()
	await _test_lure_and_breeding()
	await _test_flora_ores_iron_and_wildlife()
	await _test_mounts_boss_and_ruins()

	print("\n--- UPGRADE: %d PASS / %d FAIL ---" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


var _sync_seq := 0
func _sync_mobs_rpc(enemies: Array, animals: Array) -> void:
	# API mới: ma/quái đi riêng _rpc_sync_mobs, thú rừng chia lô qua _rpc_sync_animals.
	_world._rpc_sync_mobs(enemies)
	_sync_seq += 1
	_world._rpc_sync_animals(_sync_seq, 0, 1, animals)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  PASS  %s" % label)
	else:
		_failed += 1
		print("  FAIL  %s%s" % [label, ("  [" + detail + "]") if detail != "" else ""])


func _place_direct(item_id: String, tile: Vector2i) -> Node2D:
	var script_res: Script = _world._script_for_item(item_id)
	var node: Node2D = script_res.new()
	_world.entity_container.add_child(node)
	_world._structures.append(node)
	node.global_position = _world.world_generation.tilemap_layer.map_to_local(tile)
	node.set("tile_pos", tile)
	if item_id == "wood_floor":
		_world._floor_occupied[tile] = node
	else:
		_world._occupied[tile] = node
		_world.refresh_neighbors(tile)
	return node


func _test_procedural_audio() -> void:
	print("\n[1] Âm thanh & Nhạc nền tự sinh")
	_check(ProceduralAudio.sfx_place_wood().data.size() > 500, "SFX đặt khối gỗ hợp lệ")
	_check(ProceduralAudio.sfx_break_wood().data.size() > 500, "SFX phá khối gỗ hợp lệ")
	_check(ProceduralAudio.sfx_door(true).data.size() > 500, "SFX mở cửa hợp lệ")
	_check(ProceduralAudio.sfx_splash().data.size() > 500, "SFX câu cá bắn nước hợp lệ")
	_check(ProceduralAudio.music_day().data.size() > 10000, "Nhạc nền ban ngày hợp lệ")
	_check(ProceduralAudio.music_night().data.size() > 10000, "Nhạc nền ban đêm hợp lệ")


func _test_auto_connect_and_shelter() -> void:
	print("\n[2] Tự nối Tường nhà / Hàng rào, Cửa tự xoay & Trú ẩn trong nhà")
	# Dựng chuồng rào dọc Bắc-Nam có Cổng rào ở giữa: (-3,-1), (-3,0)=cổng, (-3,1)
	var f_top := _place_direct("wall", Vector2i(-3, -1))
	var gate := _place_direct("fence_gate", Vector2i(-3, 0))
	var f_bot := _place_direct("wall", Vector2i(-3, 1))

	_check(int(f_top.get("_conn_mask")) == 4, "Rào trên nối xuống Nam (mask=4)", str(f_top.get("_conn_mask")))
	_check(int(f_bot.get("_conn_mask")) == 1, "Rào dưới nối lên Bắc (mask=1)", str(f_bot.get("_conn_mask")))
	_check(bool(gate.get("is_vertical")) == true, "Cổng chuồng tự xoay dọc giữa 2 rào Bắc-Nam")

	gate.interact(_world.local_player)
	_check(bool(gate.get("is_open")) == true and gate.collision_layer == 2, "Mở cổng chuồng cho đi qua")
	gate.interact(_world.local_player)
	_check(bool(gate.get("is_open")) == false and gate.collision_layer == 8, "Đóng cổng chuồng chặn lại")

	# Dựng căn nhà nhỏ quanh ô (2, 2): sàn ở (2,2), tường ở Bắc (2,1), Nam (2,3), Tây (1,2), cửa ở Đông (3,2)
	_place_direct("wood_floor", Vector2i(2, 2))
	var w_n := _place_direct("house_wall", Vector2i(2, 1))
	var w_s := _place_direct("house_wall", Vector2i(2, 3))
	_place_direct("house_wall", Vector2i(1, 2))
	_place_direct("house_wall", Vector2i(3, 1))
	_place_direct("house_wall", Vector2i(3, 3))
	var door := _place_direct("door", Vector2i(3, 2))

	_check(int(w_n.get("_conn_mask")) != 0, "Tường nhà tự nối góc với láng giềng")
	_check(bool(door.get("is_vertical")) == true, "Cửa gỗ tự xoay dọc theo vách Đông")

	_world.local_player.global_position = _world.world_generation.tilemap_layer.map_to_local(Vector2i(2, 2))
	_world._update_shelter()
	_check(GameState.in_shelter == true, "Nhận diện đang đứng TRONG NHÀ ấm áp")


func _test_chest_and_cooking() -> void:
	print("\n[3] Rương cất đồ & Nấu ăn bên Lửa trại")
	var chest := _place_direct("chest", Vector2i(2, 4))
	GameState.inventory.clear()
	GameState.add_item("wood", 5)
	_check(chest.deposit("wood", 3), "Gửi 3 gỗ vào rương")
	_check(GameState.count("wood") == 2 and int(chest.items.get("wood", 0)) == 3, "Số lượng túi và rương khớp")
	_check(chest.withdraw("wood", 1) and GameState.count("wood") == 3, "Lấy 1 gỗ từ rương ra túi")

	# Nấu cá nướng
	GameState.add_item("fish", 1)
	GameState.near_fire = false
	_check(not GameState.craft("cooked_fish"), "Xa lửa trại thì không nướng được cá")
	GameState.near_fire = true
	_check(GameState.craft("cooked_fish"), "Đứng gần lửa trại nướng được Cá nướng")
	GameState.warmth = 50.0
	GameState.hunger = 40.0
	GameState.eat_food()
	_check(GameState.warmth > 50.0 and GameState.hunger > 80.0, "Ăn Cá nướng hồi cả đói lẫn độ ấm")


func _test_lure_and_breeding() -> void:
	print("\n[4] Dẫn thú bằng thức ăn & Nhân giống thú non")
	for a in get_tree().get_nodes_in_group("animal"):
		a.queue_free()
	await get_tree().process_frame

	var p: Node2D = _world.local_player
	p.global_position = Vector2(0, 0)
	var a1: Animal = _world._spawn_animal(Vector2(90, 0), "fowl")
	a1.state = Animal.State.TAMED
	a1.home = Vector2(90, 0)

	# Cầm quả mọng trên hotbar -> gà đi theo về phía người chơi và cập nhật home
	GameState.inventory.clear()
	GameState.add_item("berry", 6)
	var berry_slot := ItemDB.HOTBAR.find("berry")
	GameState.select_slot(berry_slot)

	await get_tree().create_timer(0.6).timeout
	_check(a1.global_position.x < 82.0, "Gà đi theo khi người chơi cầm thức ăn trên tay", "x=%.1f" % a1.global_position.x)
	_check(absf(a1.home.x - a1.global_position.x) < 5.0, "Home của thú tự cập nhật theo vị trí dẫn tới")

	# Nhân giống 2 cá thể trưởng thành đã no
	var a2: Animal = _world._spawn_animal(a1.global_position + Vector2(20, 0), "fowl")
	a2.state = Animal.State.TAMED
	a1.hunger = 95.0
	a2.hunger = 95.0
	a1.interact(p)
	a2.interact(p)
	await get_tree().create_timer(0.35).timeout

	var found_baby := false
	for node in get_tree().get_nodes_in_group("animal"):
		if node is Animal and (node as Animal).is_baby:
			found_baby = true
			break
	_check(found_baby, "Hai con vật no ghép đôi sinh ra thú non")


func _test_flora_ores_iron_and_wildlife() -> void:
	print("\n[5] Quặng sắt, Lò nung, Cây táo, Tổ ong, Cung tên & 5 loài thú")
	# 1. Mỏ quặng sắt cần Cuốc chim
	var ore_sc := load("res://scenes/IronOre.tscn") as PackedScene
	var ore := ore_sc.instantiate()
	_world.entity_container.add_child(ore)
	ore.global_position = Vector2(-180, -180)
	GameState.inventory.clear()
	ore.interact(_world.local_player)
	_check(int(ore.hits_left) == int(ore.max_hits), "Không có Cuốc chim thì không đập được Quặng sắt")
	GameState.add_item("pickaxe", 1)
	ore.interact(_world.local_player)
	_check(int(ore.hits_left) < int(ore.max_hits), "Có Cuốc chim khai thác được Quặng sắt")

	# 2. Lò nung nung Phôi sắt & chế Kiếm sắt
	var furnace := _place_direct("furnace", Vector2i(-4, 2))
	GameState.add_item("iron_ore", 3)
	GameState.add_item("wood", 5)
	furnace.interact(_world.local_player)
	furnace.interact(_world.local_player)
	furnace.interact(_world.local_player)
	_check(GameState.count("iron_bar") == 3, "Lò nung đá nung ra 3 Phôi sắt")
	_check(GameState.craft("iron_sword"), "Chế tạo được Kiếm sắt từ Phôi sắt")

	# 3. Cây táo hái quả không đổ cây + mọc lại ngày mới
	var ap_sc := load("res://scenes/AppleTree.tscn") as PackedScene
	var ap_tree := ap_sc.instantiate()
	_world.entity_container.add_child(ap_tree)
	ap_tree.global_position = Vector2(-240, -120)
	await get_tree().process_frame
	ap_tree.interact(_world.local_player)
	_check(bool(ap_tree.has_fruit) == false and not bool(ap_tree.depleted), "Hái táo trên Cây táo mà cây không bị chặt đổ")
	TimeManager.new_day_started.emit(TimeManager.day + 1)
	_check(bool(ap_tree.has_fruit) == true, "Sang ngày mới Cây táo tự ra quả lại")

	# 4. Tổ ong làm mật & thu hoạch
	var hive := _place_direct("beehive", Vector2i(-4, 3))
	hive.set("honey", 2)
	hive.interact(_world.local_player)
	_check(GameState.count("honey") == 2, "Thu hoạch được Mật ong từ Tổ ong gỗ")

	# 5. Đủ các loài mới: Cừu (lông), Heo rừng (nấm), Thỏ + Áo lông cừu + Cung tên
	for sp in ["sheep", "boar", "rabbit"]:
		var an: Animal = _world._spawn_animal(Vector2(140, 140), sp)
		_check(an != null and an.species == sp, "Sinh được loài thú mới: %s" % sp)
		an.queue_free()

	GameState.add_item("wool", 5)
	GameState.add_item("wood", 6)
	GameState.add_item("stone", 2)
	_check(GameState.craft("wool_coat"), "May được Áo choàng lông cừu")
	_check(GameState.craft("bow"), "Chế tạo được Cung săn")
	_check(GameState.craft("arrow") and GameState.count("arrow") == 6, "Vót 1 lần được 6 Mũi tên")

	# 6. Thế giới tiền sử: Dương xỉ cổ đại + Triceratops hộ vệ + Parasaur + Raptor + Giáo răng khủng long
	var fern_sc := load("res://scenes/FernBush.tscn") as PackedScene
	var fern := fern_sc.instantiate()
	_world.entity_container.add_child(fern)
	fern.global_position = Vector2(-200, 60)
	var gf_sc := load("res://scenes/GiantFern.tscn") as PackedScene
	var gfern := gf_sc.instantiate()
	_world.entity_container.add_child(gfern)
	gfern.global_position = Vector2(-260, 60)
	_check(fern != null and gfern != null, "Khởi tạo được Bụi dương xỉ & Cây dương xỉ cổ đại")

	for dsp in ["triceratops", "parasaur"]:
		var dino: Animal = _world._spawn_animal(Vector2(180, 180), dsp)
		_check(dino != null and dino.product_id == "dino_egg", "Sinh được khủng long ăn cỏ: %s" % dsp)
		dino.queue_free()

	# Triceratops đã thuần tự húc bảo vệ chuồng khi Raptor / Bóng đêm lại gần
	var guard_tri: Animal = _world._spawn_animal(Vector2(300, 300), "triceratops")
	guard_tri.state = Animal.State.TAMED
	var raptor := Raptor.new()
	_world._enemies.add_child(raptor)
	raptor.global_position = Vector2(340, 300)
	var r_hp_before := raptor.hp
	await get_tree().create_timer(0.25).timeout
	_check(raptor.hp < r_hp_before, "Khủng long Ba Sừng tự động húc kẻ địch bảo vệ chuồng", "%.1f -> %.1f" % [r_hp_before, raptor.hp])

	# Hạ Raptor rơi Răng khủng long -> chế Giáo răng khủng long
	raptor.hurt(999.0, guard_tri.global_position)
	await get_tree().process_frame
	GameState.add_item("dino_tooth", 1)
	GameState.add_item("wood", 3)
	_check(GameState.craft("dino_spear"), "Chế tạo được Giáo răng khủng long cổ đại")
	guard_tri.queue_free()

	# 7. Tối ưu máy yếu: gom chung ShaderMaterial và bật/tắt Chế độ Máy yếu (F3)
	_check(ResourceNode._shared_wind_mat(true, 0) == ResourceNode._shared_wind_mat(true, 4), "Cây cối dùng chung pool ShaderMaterial (giảm draw call)")
	GameState.toggle_low_spec()
	var tm_dual = _world.world_generation.tilemap_layer
	var disp_node = tm_dual.get("_display")
	var disp_ok: bool = (tm_dual.get("display_material") == null and disp_node != null and disp_node.get_child_count() > 0 and disp_node.get_child(0).material == null and disp_node.get_child(0).get_used_cells().size() > 0)
	_check(GameState.low_spec == true and disp_ok, "Bật Chế độ Máy yếu tự gỡ shader nền mà vẫn giữ nguyên mặt đất hiển thị")
	GameState.toggle_low_spec()
	_check(GameState.low_spec == false and tm_dual.get("display_material") != null, "Tắt Chế độ Máy yếu khôi phục đồ họa đầy đủ")


func _test_mounts_boss_and_ruins() -> void:
	print("\n[6] Cưỡi Khủng Long, Trùm T-Rex, Bùa Cổ Đại, Rương Kho Báu & LAN Sync")
	_check(ProceduralAudio.sfx_boss_roar().data.size() > 1000, "SFX tiếng gầm Trùm T-Rex hợp lệ")

	# 1. Chế Yên cưỡi & cưỡi Triceratops
	GameState.add_item("wool", 4)
	GameState.add_item("iron_bar", 2)
	GameState.add_item("wood", 4)
	_check(GameState.craft("saddle"), "Chế tạo được Yên cưỡi khủng long")

	var p: Node2D = _world.local_player
	var mount_tri: Animal = _world._spawn_animal(p.global_position + Vector2(24, 0), "triceratops")
	mount_tri.state = Animal.State.TAMED
	mount_tri.is_baby = false
	_check(p.toggle_mount() and p.is_riding() and mount_tri.is_mounted, "Bấm R cưỡi được Khủng long Ba Sừng đã thuần hoá")
	_check(p.toggle_mount() and not p.is_riding() and not mount_tri.is_mounted, "Bấm R lần nữa xuống khỏi lưng khủng long")
	mount_tri.queue_free()

	# 2. Tù và Khiêu Chiến gọi Trùm T-Rex + Thanh máu Boss trên HUD + rơi Bùa Cổ Đại
	GameState.add_item("dino_tooth", 2)
	GameState.add_item("iron_bar", 2)
	GameState.add_item("wood", 3)
	_check(GameState.craft("boss_horn"), "Chế tạo Tù và Khiêu Chiến triệu hồi Trùm")
	await get_tree().process_frame
	var boss := get_tree().get_first_node_in_group("boss") as Enemy
	_check(boss != null and not boss.is_dead(), "Trùm Chúa Tể T-Rex đã xuất hiện trên bản đồ")
	await get_tree().create_timer(0.25).timeout
	_check(_world._hud._boss_panel.visible == true, "HUD tự động hiển thị Thanh máu Trùm T-Rex")

	boss.hurt(9999.0, p.global_position)
	await get_tree().process_frame
	_check(GameState.bosses_slain >= 1, "Hạ gục Trùm T-Rex ghi nhận chiến công bosses_slain")

	# Nhặt Bùa Cổ Đại & kiểm tra hồi máu tự động
	GameState.add_item("primal_amulet", 1)
	GameState.health = 70.0
	var hp_before := GameState.health
	await get_tree().create_timer(0.35).timeout
	_check(GameState.health > hp_before, "Bùa Cổ Đại tự động hồi máu theo thời gian", "%.2f -> %.2f" % [hp_before, GameState.health])

	# 3. Rương Kho Báu Cổ Đại mở rơi chiến lợi phẩm & đánh dấu ô cạn
	var chest_sc := load("res://scenes/AncientChest.tscn") as PackedScene
	var achest := chest_sc.instantiate()
	var chest_tile := Vector2i(22, 22)
	achest.set("tile_pos", chest_tile)
	_world.entity_container.add_child(achest)
	achest.global_position = Vector2(-320, -320)
	achest.interact(p)
	_check(_world.world_generation.depleted_tiles.has(chest_tile), "Mở Rương Kho Báu Cổ Đại lưu trạng thái ô đã mở")

	# 4. LAN RPC đặt & phá khối đồng bộ + đóng mở cửa + rương chung + đồng bộ quái/thú + xoá cây tức thì
	var net_tile := Vector2i(-6, -6)
	var net_pos: Vector2 = _world.world_generation.tilemap_layer.map_to_local(net_tile)
	_world._rpc_place_structure("door", net_tile.x, net_tile.y, net_pos.x, net_pos.y)
	_world._rpc_set_door_state(net_tile.x, net_tile.y, true)
	var net_door: Node = _world._occupied.get(net_tile)
	_check(net_door != null and bool(net_door.get("is_open")) == true, "LAN RPC đồng bộ đặt & mở Cửa gỗ thành công")
	_world._rpc_break_structure(net_tile.x, net_tile.y)
	_check(not _world.has_house_at(net_tile), "LAN RPC đồng bộ phá Cửa gỗ thành công")

	var chest_net_tile := Vector2i(-7, -6)
	var chest_net_pos: Vector2 = _world.world_generation.tilemap_layer.map_to_local(chest_net_tile)
	_world._rpc_place_structure("chest", chest_net_tile.x, chest_net_tile.y, chest_net_pos.x, chest_net_pos.y)
	_world._rpc_set_chest_items(chest_net_tile.x, chest_net_tile.y, {"iron_bar": 5})
	var net_chest: Node = _world._occupied.get(chest_net_tile)
	_check(net_chest != null and int(net_chest.get("items").get("iron_bar", 0)) == 5, "LAN RPC đồng bộ vật phẩm trong Rương chung thành công")
	_world._rpc_break_structure(chest_net_tile.x, chest_net_tile.y)

	_sync_mobs_rpc([["NetRexTest", "boss", 140.0, -140.0, 120.0, true]], [["NetDinoTest", "parasaur", 160.0, -140.0, 1, false, false]])
	var synced_rex: Node = _world._enemies.get_node_or_null("NetRexTest")
	var synced_dino: Node = _world.entity_container.get_node_or_null("NetDinoTest")
	_check(synced_rex != null and synced_dino != null, "LAN RPC đồng bộ Boss T-Rex & Khủng long từ Host sang Client")
	_sync_mobs_rpc([], [])

	var mp_menu := (load("res://scenes/MultiplayerMenu.tscn") as PackedScene).instantiate()
	add_child(mp_menu)
	await get_tree().process_frame
	_check(mp_menu != null, "Menu Nhiều người chơi (hiện IP LAN & trạng thái) khởi tạo không lỗi")
	mp_menu.queue_free()

	# 5. Đổi màu nhân vật (tóc, áo, quần) & đồng bộ ngoại hình qua LAN
	GameState.set_appearance(Color("e8c24a"), Color("d63838"), Color("2b508a"))
	var mat := p.sprite.material as ShaderMaterial
	_check(mat != null and Color(mat.get_shader_parameter("shirt_color")).is_equal_approx(Color("d63838")), "Shader đổi màu tóc/áo/quần áp dụng ngay lên nhân vật")
	_world._rpc_set_player_appearance(1, "c83b3b", "2ea852", "2a2d34")
	_check(Color(mat.get_shader_parameter("hair_color")).is_equal_approx(Color("c83b3b")), "LAN RPC đồng bộ màu nhân vật của người chơi khác thành công")
	GameState.set_appearance(Color("0047aa"), Color("1c75fd"), Color("4d2689"))

	# 6. Đồng bộ môi trường LAN (Ngày/Đêm, màu trời, Mưa, Độ khó)
	_world._sync_environment(2, 165.0, true, true, 2)
	_check(TimeManager.day == 2 and TimeManager.is_night == true and GameState.is_raining == true and GameState.difficulty == 2, "LAN RPC đồng bộ Ngày/Đêm, Mưa & Độ khó từ Host sang Client")
	_check(_world._canvas_modulate.color.is_equal_approx(TimeManager.get_ambient_color()), "Màu ánh sáng trời (CanvasModulate) khớp tức thì với giờ của Host")
	_world._sync_environment(1, 0.0, false, false, 1)

	# 7. Tên nhân vật, Chat nhanh LAN, Cứu đồng đội (Revive) & 5 Tab Bảng Chế Tạo
	GameState.set_player_name("KhoaPro")
	_check(p.display_name == "KhoaPro" and p._name_label.text == "KhoaPro", "Đặt tên nhân vật hiển thị ngay trên đầu nhân vật")
	_world._rpc_set_player_appearance(1, "0047aa", "1c75fd", "4d2689", "BanThan")
	_check(p.display_name == "BanThan", "LAN RPC đồng bộ tên nhân vật của đồng đội")
	GameState.set_player_name("Người chơi")

	_world.send_chat_message("Tập hợp ở trại nhé!")
	_check(_world._hud._chat_log.get_child_count() >= 1, "Chat nhanh LAN hiển thị tin nhắn lên khung chat HUD")

	GameState._enter_downed()
	_check(GameState.is_downed and p.is_downed, "Trạng thái bị gục (Downed) hoạt động khi chờ đồng đội cứu")
	_world.request_revive_player(p)
	_check(not GameState.is_downed and not p.is_downed and GameState.health >= 45.0, "Đồng đội cứu dậy (Revive) hồi 45 máu thành công")

	_world._hud.set_craft_tab("all")
	var cnt_all: int = _world._hud._craft_list.get_child_count()
	_world._hud.set_craft_tab("cook")
	var cnt_cook: int = _world._hud._craft_list.get_child_count()
	_world._hud.set_craft_tab("build")
	var cnt_build: int = _world._hud._craft_list.get_child_count()
	_check(cnt_all > cnt_build and cnt_build > 0 and cnt_cook > 0, "5 Tab Bảng Chế Tạo lọc đúng từng nhóm công thức", "all=%d build=%d cook=%d" % [cnt_all, cnt_build, cnt_cook])
	_world._hud.set_craft_tab("all")

	# 8. Giáp Sắt (-40% sát thương), Bẫy Chông phòng thủ & Lưu/Nạp Độ khó + Bosses Slain
	GameState.add_item("iron_bar", 5)
	GameState.add_item("wool", 2)
	GameState.add_item("wood", 3)
	_check(GameState.craft("iron_armor"), "Chế tạo được Giáp Sắt")
	GameState.spawn_protect_timer = 0.0
	GameState.health = 100.0
	GameState.hurt(20.0, "test_armor")
	_check(absf(GameState.health - 88.0) < 0.2, "Giáp Sắt giảm đúng 40% sát thương (20 -> 12)", "hp=%.1f" % GameState.health)

	_check(GameState.craft("spike_trap", false), "Chế tạo được Bẫy Chông")
	var trap_tile := Vector2i(-8, -8)
	var trap := _place_direct("spike_trap", trap_tile)
	var foe := Enemy.new()
	_world._enemies.add_child(foe)
	foe.global_position = trap.global_position
	var foe_hp0 := foe.hp
	await get_tree().create_timer(0.18).timeout
	_check(foe.hp < foe_hp0 and int(trap.get("uses_left")) < 8, "Bẫy Chông tự động đâm Bóng đêm đi qua & trừ độ bền", "%.1f -> %.1f" % [foe_hp0, foe.hp])
	foe.queue_free()

	GameState.difficulty = 2
	GameState.bosses_slain = 2
	_check(_world.save_game(), "Lưu game chứa Độ khó, Bosses Slain & Bẫy Chông")
	var saved := SaveGame.read()
	_check(int(saved.get("difficulty", -1)) == 2 and int(saved.get("bosses_slain", -1)) == 2, "File lưu ghi đúng difficulty & bosses_slain")
	SaveGame.erase()
	GameState.difficulty = 1

	# 9. Địa danh Xác tàu Rạng Đông, Thẻ Nhật ký cốt truyện & 2 Kết thúc (Ending)
	var ship := get_tree().get_first_node_in_group("shipwreck")
	_check(ship != null, "Xác tàu đắm Rạng Đông tự sinh ở vùng khởi đầu")
	if ship and ship.has_method("interact"):
		var w0 := GameState.count("wood")
		ship.interact(p)
		_check(GameState.shipwreck_looted and GameState.count("wood") == w0 + 3, "Lục Xác tàu Rạng Đông nhận đồ tiếp tế đầu game")
		_check(_world._hud._story_panel.visible and GameState.lore_unlocked.size() >= 1, "Thẻ Nhật ký cốt truyện hiển thị mượt trên HUD")
	_check(GameState.ruins_opened >= 1, "Mở Rương Kho Báu Cổ Đại ghi nhận ruins_opened")
	GameState.bosses_slain = 1
	_world._hud._show_win()
	_check(_world._hud._win_title_label.text.find("HUYỀN THOẠI") != -1, "Hạ T-Rex mở khoá Kết thúc Huyền Thoại")
	get_tree().paused = false
	_world._hud._win_panel.visible = false

	# 10. Hệ thống 5 Map nhỏ (Làng Bồ Câu · Map Rừng · Map Mỏ · Kỷ Khủng Long · Đảo Tàn Tích) & Cổng dịch chuyển
	_check(ZoneDB.zone_at_tile(Vector2i.ZERO) == "pigeon_village", "Ô (0,0) thuộc Làng Bồ Câu (Map Chính)")
	_check(ZoneDB.zone_at_tile(Vector2i(-300, -300)) == "forest_map", "Nhận diện đúng Map Rừng")
	_check(ZoneDB.zone_at_tile(Vector2i(0, -300)) == "mine_map", "Nhận diện đúng Map Mỏ")
	_check(ZoneDB.zone_at_tile(Vector2i(300, -300)) == "dino_map", "Nhận diện đúng Map Kỷ Khủng Long")
	_check(ZoneDB.zone_at_tile(Vector2i(600, -300)) == "ruins_map", "Nhận diện đúng Map Đảo Tàn Tích")

	var pg_animal: Animal = _world._spawn_animal(p.global_position + Vector2(18, 12), "pigeon")
	_check(pg_animal != null and pg_animal.product_id == "seed" and ProceduralAudio.sfx_animal("pigeon").data.size() > 500, "Sinh được Bồ câu trắng đặc trưng Làng Bồ Câu")
	pg_animal.queue_free()

	# Cưỡi khủng long dịch chuyển từ Làng Bồ Câu sang Map Mỏ rồi sang Kỷ Khủng Long & quay về Làng Bồ Câu
	var ride_para: Animal = _world._spawn_animal(p.global_position + Vector2(20, 0), "parasaur")
	ride_para.state = Animal.State.TAMED
	ride_para.is_baby = false
	p.toggle_mount()
	_world.teleport_player_to_zone(p, "mine_map")
	_check(ZoneDB.zone_at_world_pos(p.global_position) == "mine_map" and ZoneDB.zone_at_world_pos(ride_para.global_position) == "mine_map", "Dịch chuyển sang Map Mỏ mang theo cả khủng long đang cưỡi")
	_world.teleport_player_to_zone(p, "dino_map")
	_check(ZoneDB.zone_at_world_pos(p.global_position) == "dino_map", "Dịch chuyển sang Map Kỷ Khủng Long thành công")
	_world.teleport_player_to_zone(p, "pigeon_village")
	_check(ZoneDB.zone_at_world_pos(p.global_position) == "pigeon_village", "Quay về Làng Bồ Câu (Map Chính) thành công")
	p.toggle_mount()
	ride_para.remove_from_group("animal")
	ride_para.queue_free()
	await get_tree().process_frame

	# 11. Động vật dưới nước (Koi, Plesiosaur, Sứa phát sáng...), Khủng long mới & Thú đặc trưng 5 Map
	for nsp in ["duck", "deer", "fox", "mole", "tortoise", "stegosaurus", "ankylosaurus", "pterosaur"]:
		var na: Animal = _world._spawn_animal(Vector2(220, 220), nsp)
		_check(na != null and na.display_name != "", "Sinh thành công loài mới: %s (%s)" % [nsp, na.display_name])
		na.queue_free()

	# Cưỡi Ankylosaurus & Hươu Sao
	var anky: Animal = _world._spawn_animal(p.global_position + Vector2(18, 0), "ankylosaurus")
	anky.state = Animal.State.TAMED
	anky.is_baby = false
	_check(anky.is_mountable() and p.toggle_mount() and p.mounted_dino == anky, "Cưỡi được Khủng long Bọc Giáp Ankylosaurus")
	p.toggle_mount()
	anky.remove_from_group("animal")
	anky.queue_free()
	await get_tree().process_frame

	# Sinh vật dưới nước: Cá Koi & Khủng long cổ dài Plesiosaur
	var plesio := AquaticCreature.new()
	plesio.setup("plesiosaur", Vector2i(10, 3))
	_world.entity_container.add_child(plesio)
	plesio.global_position = Vector2(640, 192)
	GameState.add_item("fish", 1)
	var degg0 := GameState.count("dino_egg")
	plesio.interact(p)
	_check(GameState.count("dino_egg") == degg0 + 1, "Cho Khủng long nước Plesiosaur ăn Cá nhận Trứng khủng long")
	plesio.queue_free()

	var koi := AquaticCreature.new()
	koi.setup("koi_fish", Vector2i(10, 4))
	_world.entity_container.add_child(koi)
	var fish0 := GameState.count("fish")
	koi.interact(p)
	_check(GameState.count("fish") == fish0 + 1, "Bắt Cá Chép Koi dưới hồ nhận +1 Cá tươi")

	# Dơi Hang Đá Map Mỏ & đồng bộ LAN
	_sync_mobs_rpc([["NetBatTest", "cave_bat", 100.0, -100.0, 14.0, false]], [])
	var synced_bat: Node = _world._enemies.get_node_or_null("NetBatTest")
	_check(synced_bat != null and synced_bat.is_in_group("cave_bat"), "Sinh & đồng bộ LAN quái Dơi Hang Đá (CaveBat) thành công")
	_sync_mobs_rpc([], [])

	# 12. Đủ 14 bức tượng kỷ niệm tại Làng Bồ Câu (gồm 2 tượng mới: Bộ Ba Xe Wave Đỏ & Ngồi Ghế Nhựa Đỏ)
	var statues := get_tree().get_nodes_in_group("statue")
	_check(statues.size() == 14, "Quảng trường Làng Bồ Câu sinh đủ 14 bức tượng kỷ niệm", "count=%d" % statues.size())
	var has_moto := false
	var has_chair := false
	for st in statues:
		if st.statue_kind == "moto_trio" and st._sprite and st._sprite.texture != null:
			has_moto = true
		elif st.statue_kind == "red_chair" and st._sprite and st._sprite.texture != null:
			has_chair = true
	_check(has_moto and has_chair, "Hiển thị đầy đủ 2 tượng mới (Xe Wave Đỏ & Ghế Nhựa Đỏ) cùng texture hợp lệ")

	# 13. Hệ sinh thái 2 Map mới: Rừng Ngập Mặn & Kỷ Băng Hà (Tuyết rơi, Cây Đước, Voi Ma Mút, Cá Sấu, Gấu Bắc Cực...)
	_check(ZoneDB.ZONE_ORDER.size() == 7, "Hệ thống bản đồ mở rộng đủ 7 Vùng đất", "zones=%d" % ZoneDB.ZONE_ORDER.size())
	_check(ZoneDB.zone_at_tile(Vector2i(-300, 300)) == "mangrove_map", "Nhận diện đúng Map Rừng Ngập Mặn")
	_check(ZoneDB.zone_at_tile(Vector2i(300, 300)) == "ice_age_map", "Nhận diện đúng Map Kỷ Băng Hà")
	_check(ZoneDB.PORTALS.has(Vector2i(-11, 10)) and ZoneDB.PORTALS.has(Vector2i(11, 10)), "Có đủ 2 Cổng mới tại Làng Bồ Câu tới Rừng Ngập Mặn & Kỷ Băng Hà")

	for sc_path in ["res://scenes/MangroveTree.tscn", "res://scenes/MangroveBush.tscn", "res://scenes/SnowPine.tscn", "res://scenes/IceCrystal.tscn"]:
		var ps := load(sc_path) as PackedScene
		var inst := ps.instantiate() if ps else null
		_check(inst != null, "Tải & khởi tạo tài nguyên sinh thái mới: %s" % sc_path.get_file())
		if inst:
			inst.free()

	for bsp in ["heron", "monkey", "mammoth", "penguin", "arctic_fox"]:
		var ba: Animal = _world._spawn_animal(Vector2(240, 240), bsp)
		_check(ba != null and ba._tex_normal != null and ProceduralAudio.sfx_animal(bsp).data.size() > 500, "Sinh loài & âm thanh mới thành công: %s (%s)" % [bsp, ba.display_name if ba else "?"])
		ba.remove_from_group("animal")
		ba.queue_free()

	# Cưỡi Voi Ma Mút (R + Yên cưỡi)
	var mam: Animal = _world._spawn_animal(p.global_position + Vector2(18, 0), "mammoth")
	mam.state = Animal.State.TAMED
	mam.is_baby = false
	_check(mam.is_mountable() and p.toggle_mount() and p.mounted_dino == mam, "Cưỡi được Voi Ma Mút khổng lồ (R + Yên cưỡi)")
	p.toggle_mount()
	mam.remove_from_group("animal")
	mam.queue_free()

	# Quái thú 2 Map mới (Cá Sấu & Gấu Bắc Cực) + đồng bộ LAN
	_sync_mobs_rpc([
		["NetCrocTest", "crocodile", -19200.0, 19200.0, 40.0, false],
		["NetBearTest", "polar_bear", 19200.0, 19200.0, 54.0, true],
	], [])
	var synced_croc: Node = _world._enemies.get_node_or_null("NetCrocTest")
	var synced_bear: Node = _world._enemies.get_node_or_null("NetBearTest")
	_check(synced_croc != null and synced_croc.is_in_group("crocodile") and ProceduralAudio.sfx_animal("crocodile").data.size() > 500, "Sinh & đồng bộ LAN Cá Sấu Đầm Lầy (Crocodile) thành công")
	_check(synced_bear != null and synced_bear.is_in_group("polar_bear") and ProceduralAudio.sfx_animal("polar_bear").data.size() > 500, "Sinh & đồng bộ LAN Gấu Bắc Cực (PolarBear) thành công")
	_sync_mobs_rpc([], [])

	# Sinh vật nước mới: Cá Thòi Lòi, Hải Cẩu & Cá Voi Kỳ Lân Narwhal
	var mskip := AquaticCreature.new()
	mskip.setup("mudskipper", Vector2i(-300, 300))
	_world.entity_container.add_child(mskip)
	var mf0 := GameState.count("fish")
	mskip.interact(p)
	_check(GameState.count("fish") == mf0 + 1, "Bắt Cá Thòi Lòi Rừng Ngập Mặn nhận +1 Cá tươi")

	var nar := AquaticCreature.new()
	nar.setup("narwhal", Vector2i(294, 299))
	_world.entity_container.add_child(nar)
	GameState.add_item("fish", 1)
	var iore0 := GameState.count("iron_ore")
	nar.interact(p)
	_check(GameState.count("iron_ore") == iore0 + 2, "Cho Cá Voi Kỳ Lân Narwhal ăn nhận +2 Quặng sắt băng")
	nar.queue_free()

	var sl := AquaticCreature.new()
	sl.setup("seal", Vector2i(295, 299))
	_world.entity_container.add_child(sl)
	GameState.health = 70.0
	sl.interact(p)
	_check(GameState.health >= 79.0, "Vuốt ve Hải Cẩu Bắc Cực hồi máu & ấm áp")
	sl.queue_free()

	# Dịch chuyển sang Rừng Ngập Mặn & Kỷ Băng Hà (kiểm tra lớp phủ nền + tuyết rơi + lạnh ban ngày)
	_world.teleport_player_to_zone(p, "mangrove_map")
	for _f in range(3):
		await get_tree().process_frame
	var g_mg := 0
	while _world.world_generation.is_updating and g_mg < 120:
		g_mg += 1
		await get_tree().process_frame
	_check(ZoneDB.zone_at_world_pos(p.global_position) == "mangrove_map" and not GameState.in_cold_biome and not _world._snow.emitting, "Dịch chuyển sang Rừng Ngập Mặn thành công (không tuyết rơi)")
	var mg_tile := ZoneDB.spawn_tile_for("mangrove_map")
	_check(_world.world_generation._biome_overlay.get_cell_source_id(mg_tile) != -1, "Rừng Ngập Mặn vẽ đúng lớp nền Bùn Đước ngập mặn")

	_world.teleport_player_to_zone(p, "ice_age_map")
	for _f in range(3):
		await get_tree().process_frame
	var g_ice := 0
	while _world.world_generation.is_updating and g_ice < 120:
		g_ice += 1
		await get_tree().process_frame
	_check(ZoneDB.zone_at_world_pos(p.global_position) == "ice_age_map" and GameState.in_cold_biome and _world._snow.emitting, "Dịch chuyển sang Kỷ Băng Hà kích hoạt hiệu ứng Tuyết rơi & vùng lạnh")
	var ice_tile := ZoneDB.spawn_tile_for("ice_age_map")
	_check(_world.world_generation._biome_overlay.get_cell_source_id(ice_tile) != -1, "Kỷ Băng Hà vẽ đúng lớp nền Tuyết trắng & Băng")

	# Quay lại Làng Bồ Câu thì tuyết rơi tự tắt
	_world.teleport_player_to_zone(p, "pigeon_village")
	for _f in range(4):
		await get_tree().process_frame
	_check(ZoneDB.zone_at_world_pos(p.global_position) == "pigeon_village" and not GameState.in_cold_biome and not _world._snow.emitting, "Quay về Làng Bồ Câu tắt hiệu ứng Tuyết rơi sạch sẽ")
