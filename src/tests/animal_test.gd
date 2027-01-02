extends Node

## Kiểm tra chăn nuôi: thú hoang bỏ chạy, thuần hoá, cho ăn, sinh sản phẩm,
## máng ăn tự động, hàng rào nhốt được, bóng đêm ăn thịt vật nuôi, lưu/nạp.
##
## Chạy:  godot --headless --path src res://tests/animal_test.tscn

var _fail := 0
var _pass := 0
var _world: Node


func _ready() -> void:
	print("\n=== ANIMAL TEST ===")
	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)
	await get_tree().create_timer(0.6).timeout

	GameState.active = true
	TimeManager.active = true
	TimeManager.is_night = false

	_freeze_world()

	await _test_spawn()
	await _test_wild_flees()
	await _test_taming()
	await _test_feeding()
	await _test_production()
	await _test_hungry_no_produce()
	await _test_trough()
	await _test_wall_pen()
	await _test_enemy_attacks_animal()
	await _test_can_catch_wild()
	await _test_save_load()
	await _test_articulated_limbs_and_new_species()

	print("\n--- ANIMAL: %d PASS / %d FAIL ---" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _player() -> Node2D:
	return _world.local_player


## Dọn cây/đá + ngừng sinh chunk để đường đi trong test không bị chắn.
func _freeze_world() -> void:
	var wg = _world.world_generation
	wg.player_node = null
	for chunk in wg.chunk_entities.values():
		if is_instance_valid(chunk):
			chunk.queue_free()
	wg.chunk_entities.clear()
	wg.loaded_chunks.clear()
	wg.tile_nodes.clear()
	wg.depleted_tiles.clear()
	await get_tree().process_frame


func _spawn(offset: Vector2, species: String = "fowl") -> Animal:
	return _world.call("_spawn_animal", _player().global_position + offset, species)


func _clear_animals() -> void:
	for a in get_tree().get_nodes_in_group("animal"):
		a.queue_free()
	await get_tree().process_frame


func _clear_structures() -> void:
	for c in _world._structures:
		if is_instance_valid(c):
			c.queue_free()
	_world._structures.clear()
	_world._occupied.clear()
	await get_tree().process_frame


# --- 1. Sinh thú rừng --------------------------------------------------------

func _test_spawn() -> void:
	print("\n[1] Sinh thú rừng")
	await _clear_animals()

	var a := _spawn(Vector2(120, 0), "fowl")
	await get_tree().process_frame

	_check(is_instance_valid(a), "Sinh được gà rừng")
	_check(a.state == Animal.State.WILD, "Mới sinh ở trạng thái hoang")
	_check(a.display_name == "Gà rừng", "Tên loài đúng", a.display_name)
	_check(a.product_id == "egg", "Sản phẩm là trứng", a.product_id)
	_check(a.get_node_or_null("CollisionShape2D") != null, "Có hình va chạm để bấm E")
	_check(a.collision_mask & 8 != 0, "Va chạm với hàng rào (nhốt được)",
		"mask=%d" % a.collision_mask)

	var goat := _spawn(Vector2(-160, 0), "goat")
	await get_tree().process_frame
	_check(goat.display_name == "Dê núi", "Sinh được dê núi", goat.display_name)
	_check(goat.product_id == "milk", "Dê cho sữa", goat.product_id)

	# vật hoang phải nằm trong vùng tương tác của người chơi khi lại gần
	_player().global_position = a.global_position + Vector2(30, 0)
	await get_tree().create_timer(0.4).timeout
	var overlaps: Array = _player().get_node("InteractArea").get_overlapping_bodies()
	_check(overlaps.has(a), "Vùng tương tác phát hiện thú",
		"thấy %d vật" % overlaps.size())


# --- 2. Thú hoang bỏ chạy ----------------------------------------------------

func _test_wild_flees() -> void:
	print("\n[2] Thú hoang bỏ chạy khi người chơi lại gần")
	await _clear_animals()

	var a := _spawn(Vector2(60, 0))
	await get_tree().process_frame
	var d0: float = a.global_position.distance_to(_player().global_position)
	await get_tree().create_timer(0.9).timeout
	var d1: float = a.global_position.distance_to(_player().global_position)

	_check(d1 > d0 + 15.0, "Thú hoang chạy ra xa", "%.0f -> %.0f px" % [d0, d1])


# --- 3. Thuần hoá ------------------------------------------------------------

func _test_taming() -> void:
	print("\n[3] Thuần hoá")
	await _clear_animals()

	var a := _spawn(Vector2(40, 0))
	await get_tree().process_frame

	# không có thức ăn thì không thuần hoá được
	GameState.inventory.clear()
	a.interact(_player())
	_check(a.state == Animal.State.WILD, "Không có thức ăn thì vẫn hoang")

	# thiếu 1 suất cũng không được
	GameState.add_item("berry", 1)
	a.interact(_player())
	_check(a.state == Animal.State.WILD, "Thiếu thức ăn thì vẫn hoang")
	_check(GameState.count("berry") == 1, "Không mất thức ăn khi thất bại")

	# đủ 2 suất thì thuần hoá
	GameState.add_item("berry", 2)
	a.interact(_player())
	_check(a.state == Animal.State.TAMED, "Thuần hoá thành công")
	_check(GameState.count("berry") == 1, "Trừ đúng 2 quả mọng",
		"còn %d" % GameState.count("berry"))
	_check(a.is_tamed(), "is_tamed() trả về true")
	_check(GameState.has_animal, "Cờ has_animal được bật")
	_check(GameState.animals_tamed >= 1, "Đếm số vật đã thuần",
		"%d" % GameState.animals_tamed)

	# đã thuần thì không bỏ chạy nữa
	_player().global_position = a.global_position + Vector2(55, 0)
	await get_tree().create_timer(0.9).timeout
	var d_tamed: float = a.global_position.distance_to(_player().global_position)
	_check(d_tamed < 108.0, "Vật đã thuần không bỏ chạy", "cách %.0f px" % d_tamed)


# --- 4. Cho ăn ---------------------------------------------------------------

func _test_feeding() -> void:
	print("\n[4] Cho ăn bằng tay")
	await _clear_animals()

	var a := _spawn(Vector2(40, 0))
	await get_tree().process_frame
	GameState.inventory.clear()
	GameState.add_item("berry", 4)
	a.interact(_player())

	a.hunger = 20.0
	var before := a.hunger
	a.interact(_player())
	_check(a.hunger > before, "Cho ăn làm tăng độ no", "%.0f -> %.0f" % [before, a.hunger])
	_check(GameState.count("berry") == 1, "Mỗi lần cho ăn tốn 1 thức ăn",
		"còn %d" % GameState.count("berry"))

	# hết thức ăn thì báo lỗi chứ không tăng
	var h2 := a.hunger
	GameState.inventory.clear()
	a.interact(_player())
	_check(is_equal_approx(a.hunger, h2), "Hết thức ăn thì không cho ăn được")


# --- 5. Sinh sản phẩm --------------------------------------------------------

func _test_production() -> void:
	print("\n[5] Sinh sản phẩm khi no")
	await _clear_animals()

	var a := _spawn(Vector2(45, 0))
	await get_tree().process_frame
	GameState.inventory.clear()
	GameState.add_item("berry", 2)
	a.interact(_player())
	a.produce_time = 0.4
	a.hunger = 100.0

	for p in get_tree().get_nodes_in_group("pickup"):
		p.queue_free()
	await get_tree().process_frame

	await get_tree().create_timer(1.6).timeout
	_check(GameState.count("egg") >= 1, "Gà đẻ trứng và người chơi nhặt được",
		"có %d trứng" % GameState.count("egg"))
	_check(a.hunger < 100.0, "Đẻ trứng tốn độ no", "%.0f" % a.hunger)

	var prompt := a.get_prompt()
	_check(prompt.find("Trứng") != -1, "Gợi ý có nhắc tới trứng", prompt)


# --- 6. Đói thì không sinh sản phẩm -----------------------------------------

func _test_hungry_no_produce() -> void:
	print("\n[6] Đói thì ngừng sinh sản phẩm")
	await _clear_animals()

	var a := _spawn(Vector2(45, 0))
	await get_tree().process_frame
	GameState.inventory.clear()
	GameState.add_item("berry", 2)
	a.interact(_player())

	for p in get_tree().get_nodes_in_group("pickup"):
		p.queue_free()
	await get_tree().process_frame

	a.produce_time = 0.3
	a.hunger = 5.0
	a.produce_timer = 0.0
	var egg_before := GameState.count("egg")

	await get_tree().create_timer(1.2).timeout
	_check(GameState.count("egg") == egg_before, "Đói thì không đẻ",
		"%d -> %d" % [egg_before, GameState.count("egg")])
	_check(a.get_prompt().find("đói") != -1, "Gợi ý báo con vật đang đói", a.get_prompt())


# --- 7. Máng ăn tự động ------------------------------------------------------

func _test_trough() -> void:
	print("\n[7] Máng ăn tự động")
	await _clear_animals()
	await _clear_structures()
	GameState.add_item("wood", 20)
	GameState.add_item("berry", 6)

	_player().last_direction = Vector2.RIGHT
	_check(GameState.craft("trough"), "Chế tạo máng ăn")

	var trough: Trough = null
	for c in _world._structures:
		if c is Trough:
			trough = c
	_check(trough != null, "Máng ăn được đặt vào thế giới")
	if trough == null:
		return

	_check(trough.feed == 0, "Máng mới rỗng")
	var berry_before := GameState.count("berry")
	trough.interact(_player())
	_check(trough.feed == 1, "Đổ được thức ăn vào máng", "%d" % trough.feed)
	_check(GameState.count("berry") == berry_before - 1, "Tốn 1 quả mọng")

	# nhồi cho đầy rồi thử đổ thêm
	trough.add_feed(Trough.MAX_FEED)
	_check(trough.feed == Trough.MAX_FEED, "Máng đầy ở mức tối đa",
		"%d/%d" % [trough.feed, Trough.MAX_FEED])
	var full := GameState.count("berry")
	trough.interact(_player())
	_check(trough.feed == Trough.MAX_FEED, "Máng đầy thì không nhận thêm")
	_check(GameState.count("berry") == full, "Không mất thức ăn khi máng đầy")

	# vật nuôi đói đứng cạnh máng -> tự ăn
	var a := _spawn(trough.global_position - _player().global_position + Vector2(20, 0))
	await get_tree().process_frame
	GameState.inventory.clear()
	GameState.add_item("berry", 2)
	a.interact(_player())
	a.hunger = 15.0
	a.produce_timer = 0.0

	var feed_before := trough.feed
	await get_tree().create_timer(1.6).timeout
	_check(trough.feed < feed_before, "Vật nuôi tự lấy thức ăn từ máng",
		"%d -> %d" % [feed_before, trough.feed])
	_check(a.hunger > 15.0, "Nhờ máng mà con vật được ăn", "%.0f" % a.hunger)

	await _clear_animals()
	await _clear_structures()


# --- 8. Hàng rào nhốt được vật nuôi -----------------------------------------

func _test_wall_pen() -> void:
	print("\n[8] Hàng rào nhốt được vật nuôi")
	await _clear_animals()
	await _clear_structures()

	var p := _player()
	var start := p.global_position + Vector2(0, 260)

	var free_dist := await _walk_animal(start, 300)
	var blocked_dist := await _walk_animal(start, 300, true)

	_check(free_dist > 60.0, "Không có rào thì đi được", "%.0f px" % free_dist)
	_check(blocked_dist < free_dist - 20.0, "Có rào thì bị chặn",
		"tự do %.0f / có rào %.0f" % [free_dist, blocked_dist])

	await _clear_animals()
	await _clear_structures()


## Cho một con vật đi thẳng sang phải; trả về quãng đường đi được.
func _walk_animal(start: Vector2, frames: int, with_wall: bool = false) -> float:
	var a: Animal = _world.call("_spawn_animal", start, "fowl")
	a.state = Animal.State.TAMED
	a._wander_timer = 9999.0
	a._wander_point = start + Vector2(400, 0)
	await get_tree().physics_frame

	if with_wall:
		var wall = load("res://scripts/wall.gd").new()
		_world.entity_container.add_child(wall)
		wall.global_position = start + Vector2(80, 0)
		await get_tree().physics_frame

	for i in frames:
		await get_tree().physics_frame

	var moved: float = a.global_position.x - start.x
	a.queue_free()
	return moved


# --- 9. Bóng đêm ăn thịt vật nuôi -------------------------------------------

func _test_enemy_attacks_animal() -> void:
	print("\n[9] Bóng đêm ăn thịt vật nuôi")
	await _clear_animals()

	var a := _spawn(Vector2(200, 0))
	await get_tree().process_frame
	GameState.inventory.clear()
	GameState.add_item("berry", 2)
	a.interact(_player())
	a.home = a.global_position

	# đưa người chơi ra thật xa để bóng đêm chọn con vật làm mục tiêu
	_player().global_position = a.global_position + Vector2(1400, 0)
	await get_tree().process_frame

	var e := Enemy.new()
	_world.get_node("Enemies").add_child(e)
	e.global_position = a.global_position + Vector2(80, 0)

	var hp0: float = a.hp
	await get_tree().create_timer(3.0).timeout

	_check((not is_instance_valid(a)) or a.hp < hp0, "Vật nuôi bị bóng đêm tấn công",
		"%.0f -> %.0f" % [hp0, a.hp if is_instance_valid(a) else 0.0])

	if is_instance_valid(e):
		e.queue_free()
	await _clear_animals()


# --- 11. Đuổi kịp thú hoang để thuần hoá ------------------------------------

func _test_can_catch_wild() -> void:
	print("\n[11] Đuổi theo thú hoang thì bắt kịp")
	await _clear_animals()

	var a := _spawn(Vector2(118, 0))
	await get_tree().process_frame
	var reach := 66.0     # bán kính tương tác 56 + bán kính thân con vật ~10

	Input.action_press("move_right")
	var reached := false
	for i in 240:
		await get_tree().physics_frame
		if a.global_position.distance_to(_player().global_position) <= reach:
			reached = true
			break
	Input.action_release("move_right")
	_player().velocity = Vector2.ZERO

	var gap: float = a.global_position.distance_to(_player().global_position)
	_check(reached, "Bắt kịp trong tầm bấm E", "còn cách %.0f px" % gap)

	if reached:
		GameState.inventory.clear()
		GameState.add_item("berry", 2)
		a.interact(_player())
		_check(a.state == Animal.State.TAMED, "Vừa đuổi kịp là thuần hoá được ngay")


# --- 10. Lưu / nạp vật nuôi --------------------------------------------------

func _test_save_load() -> void:
	print("\n[10] Lưu và nạp vật nuôi")
	await _clear_animals()
	await _clear_structures()
	GameState.inventory.clear()

	var a := _spawn(Vector2(60, 0), "goat")
	await get_tree().process_frame
	GameState.add_item("berry", 2)
	a.interact(_player())
	a.hunger = 33.0
	a.produce_timer = 7.5
	var pos := a.global_position

	_check(_world.save_game(), "Ghi file lưu thành công")

	await _clear_animals()
	_world.call("_load_from_disk")
	await get_tree().process_frame

	var restored: Array = []
	for n in get_tree().get_nodes_in_group("animal"):
		if n.is_tamed():
			restored.append(n)

	_check(restored.size() == 1, "Vật nuôi được dựng lại", "có %d" % restored.size())
	if restored.size() == 1:
		var r: Animal = restored[0]
		_check(r.species == "goat", "Đúng loài", r.species)
		_check(r.state == Animal.State.TAMED, "Vẫn ở trạng thái đã thuần")
		_check(r.global_position.distance_to(pos) < 1.0, "Đúng vị trí cũ")
		_check(absf(r.hunger - 33.0) < 2.0, "Độ no được khôi phục", "%.1f" % r.hunger)
		_check(absf(r.produce_timer - 7.5) < 1.0, "Tiến độ sinh sản được khôi phục",
			"%.1f" % r.produce_timer)

	SaveGame.erase()
	await _clear_animals()


# --- 11. Khớp 2 xương (CreatureLimbs), 9 loài mới & âm thanh riêng từng loài ---

func _test_articulated_limbs_and_new_species() -> void:
	print("\n[11] Khớp 2 xương (CreatureLimbs), 9 loài mới & âm thanh riêng từng loài")
	await _clear_animals()
	GameState.low_spec = false

	var new_species := ["lion", "wolf", "giraffe", "zebra", "rhino", "hippo", "camel", "kangaroo", "owl"]
	var all_ok := true
	var audio_ok := true
	for sp: String in new_species:
		var a := _spawn(Vector2(60, 0), sp)
		await get_tree().process_frame
		if not is_instance_valid(a) or a.get_node_or_null("LimbsBack") == null or a.get_node_or_null("LimbsFront") == null or a._sprite == null or a._sprite.texture == null:
			all_ok = false
		var wav := ProceduralAudio.sfx_animal(sp)
		if wav == null or wav.data.size() < 2000:
			audio_ok = false
		a.queue_free()
	await get_tree().process_frame
	_check(all_ok, "Cả 9 loài mới (Sư tử, Sói, Hươu cao cổ, Ngựa vằn, Tê giác, Hà mã, Lạc đà, Kangaroo, Cú mèo) đều sinh đúng texture + LimbsBack/LimbsFront")
	_check(audio_ok, "Cả 9 loài mới đều có âm thanh riêng (ProceduralAudio.sfx_animal) không rỗng")

	var lion := _spawn(Vector2(80, 0), "lion")
	await get_tree().process_frame
	var lf := lion.get_node_or_null("LimbsFront") as CreatureLimbs
	var lb := lion.get_node_or_null("LimbsBack") as CreatureLimbs
	_check(lf != null and lb != null and lf.visible and lb.visible, "Sư tử bật hệ thống khớp 2 xương khi ở chế độ đầy đủ")
	var ft0: Vector2 = lf._f_ft_n
	lf.update_kinematics(0.25, Vector2(-60.0, 0.0), false, true)
	_check(lf._f_ft_n.distance_to(ft0) > 1.0, "Khớp chân 2 xương cử động thật khi thú di chuyển", "d=%.1f" % lf._f_ft_n.distance_to(ft0))

	GameState.set_low_spec(true)
	await get_tree().process_frame
	_check(not lf.visible and not lb.visible, "Chế độ máy yếu (F3) ẩn khớp 2 xương và dùng sheet nhẹ")
	GameState.set_low_spec(false)
	await get_tree().process_frame

	var step_ok := true
	for sk: String in ["hoof", "heavy", "paw", "hop", "wing"]:
		var sw := ProceduralAudio.sfx_creature_step(sk)
		if sw == null or sw.data.size() < 800:
			step_ok = false
	_check(step_ok, "Âm thanh bước chân / vó ngựa / vỗ cánh (sfx_creature_step) hoạt động đủ 5 loại")
	await _clear_animals()


# --- Tiện ích ----------------------------------------------------------------

func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label, ("  [" + detail + "]") if detail != "" else "")
