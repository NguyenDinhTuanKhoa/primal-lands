extends Node

## Kiểm tra chiến đấu: bóng đêm đuổi, đánh, nhận đòn, sợ lửa, chết lúc bình minh.

var _fail := 0
var _pass := 0
var _world: Node
var _enemies: Node


func _ready() -> void:
	print("\n=== COMBAT TEST ===")
	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)
	await get_tree().create_timer(0.5).timeout

	_enemies = _world.get_node("Enemies")
	GameState.active = true
	TimeManager.active = true
	GameState.health = 100.0

	await _test_chase()
	await _test_enemy_attacks()
	await _test_player_damage()
	await _test_fire_burns()
	await _test_dawn_despawn()
	await _test_auto_target()
	await _test_wall_blocks_enemy()

	print("\n--- COMBAT: %d PASS / %d FAIL ---" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _player() -> Node2D:
	return _world.local_player


func _spawn_enemy(offset: Vector2) -> Enemy:
	var e := Enemy.new()
	_enemies.add_child(e)
	e.global_position = _player().global_position + offset
	return e


func _test_chase() -> void:
	print("\n[1] Bóng đêm đuổi theo người chơi")
	var e := _spawn_enemy(Vector2(320, 0))
	await get_tree().process_frame

	var d0: float = e.global_position.distance_to(_player().global_position)
	await get_tree().create_timer(1.0).timeout
	var d1: float = e.global_position.distance_to(_player().global_position)

	_check(d1 < d0 - 20.0, "Khoảng cách giảm khi bị đuổi", "%.0f -> %.0f" % [d0, d1])
	e.queue_free()
	await get_tree().process_frame


func _test_enemy_attacks() -> void:
	print("\n[2] Bóng đêm gây sát thương")
	GameState.health = 100.0
	var e := _spawn_enemy(Vector2(30, 0))
	await get_tree().create_timer(2.0).timeout

	_check(GameState.health < 100.0, "Người chơi mất máu khi bị cắn",
		"máu=%.0f" % GameState.health)
	e.queue_free()
	await get_tree().process_frame


func _test_player_damage() -> void:
	print("\n[3] Người chơi đánh trả")
	var e := _spawn_enemy(Vector2(30, 0))
	await get_tree().process_frame

	# tay không
	var hp0: float = e.hp
	e.interact(_player())
	_check(is_equal_approx(hp0 - e.hp, 1.0), "Tay không: 1 sát thương", "%.1f" % (hp0 - e.hp))

	# có rìu
	GameState.add_item("axe", 1)
	var hp1: float = e.hp
	e.interact(_player())
	_check(is_equal_approx(hp1 - e.hp, 2.0), "Có rìu: 2 sát thương", "%.1f" % (hp1 - e.hp))

	# có giáo
	GameState.add_item("spear", 1)
	var hp2: float = e.hp
	e.interact(_player())
	_check(is_equal_approx(hp2 - e.hp, 4.0), "Có giáo: 4 sát thương", "%.1f" % (hp2 - e.hp))

	# đánh cho chết
	var guard := 0
	while not e.is_dead() and guard < 20:
		e.interact(_player())
		guard += 1
	_check(e.is_dead(), "Bóng đêm chết khi hết máu")

	await get_tree().create_timer(0.8).timeout
	_check(not is_instance_valid(e), "Xác bóng đêm được dọn khỏi scene")


func _test_fire_burns() -> void:
	print("\n[4] Lửa trại thiêu bóng đêm")
	var fire := Node2D.new()
	fire.set_script(load("res://scripts/campfire.gd"))
	_world.entity_container.add_child(fire)
	fire.global_position = _player().global_position + Vector2(600, 0)
	await get_tree().process_frame

	var e := _spawn_enemy(Vector2(600, 60))   # cạnh lửa
	var hp0: float = e.hp
	await get_tree().create_timer(1.0).timeout

	_check(e.hp < hp0, "Đứng gần lửa bị thiêu", "%.1f -> %.1f" % [hp0, e.hp])

	var dist_before: float = e.global_position.distance_to(fire.global_position)
	await get_tree().create_timer(0.8).timeout
	var dist_after: float = e.global_position.distance_to(fire.global_position)
	_check(dist_after > dist_before, "Bóng đêm bỏ chạy khỏi lửa",
		"%.0f -> %.0f" % [dist_before, dist_after])

	e.queue_free()
	fire.queue_free()
	await get_tree().process_frame


func _test_dawn_despawn() -> void:
	print("\n[5] Bình minh thì tan biến")
	var e := _spawn_enemy(Vector2(200, 0))
	await get_tree().process_frame

	_world.call("_on_phase_changed", false)
	await get_tree().create_timer(0.9).timeout
	_check(not is_instance_valid(e), "Bóng đêm biến mất khi trời sáng")


func _test_auto_target() -> void:
	print("\n[6] Người chơi tự nhắm được bóng đêm")
	var e := _spawn_enemy(Vector2(34, 0))
	await get_tree().create_timer(0.4).timeout

	# phải có hình va chạm thì Area2D mới phát hiện ra
	_check(e.get_node_or_null("CollisionShape2D") != null, "Bóng đêm có hình va chạm")

	var overlaps: Array = _player().get_node("InteractArea").get_overlapping_bodies()
	_check(overlaps.has(e), "Vùng tương tác phát hiện bóng đêm",
		"thấy %d vật" % overlaps.size())

	_check(_player().current_target == e, "Bóng đêm trở thành mục tiêu hiện tại",
		"mục tiêu: %s" % str(_player().current_target))

	# bấm E thật (đi qua đúng đường người chơi dùng) phải trừ máu nó
	var hp0: float = e.hp
	_player().call("_try_hit")
	_check(e.hp < hp0, "Bấm E đánh trúng bóng đêm", "%.1f -> %.1f" % [hp0, e.hp])

	e.queue_free()
	await get_tree().process_frame


func _test_wall_blocks_enemy() -> void:
	print("\n[7] Hàng rào chặn bóng đêm")
	var p := _player()
	var wall = load("res://scripts/wall.gd").new()
	_world.entity_container.add_child(wall)
	wall.global_position = p.global_position + Vector2(96, 0)
	await get_tree().process_frame

	var e := _spawn_enemy(Vector2(220, 0))
	var hp0: float = wall.hp
	await get_tree().create_timer(2.2).timeout

	var gap: float = e.global_position.distance_to(wall.global_position)
	_check(gap > 24.0, "Bóng đêm không xuyên qua rào", "còn cách %.0f px" % gap)
	_check(wall.hp < hp0, "Bóng đêm đập vào rào", "%.0f -> %.0f" % [hp0, wall.hp])

	e.queue_free()
	wall.queue_free()
	await get_tree().process_frame


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label, ("  [" + detail + "]") if detail != "" else "")
