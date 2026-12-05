extends Node

## Kiểm tra luồng chuyển scene: Menu -> World -> Menu -> World.
## Bắt lỗi rò rỉ / mất trạng thái khi giải phóng scene cũ.

var _fail := 0
var _pass := 0
var _main: Node


func _ready() -> void:
	print("\n=== FLOW TEST ===")
	_main = load("res://scenes/Main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(0.4).timeout

	_check(_main.current_scene != null, "Mở được menu chính")
	_check(_main.current_scene.name == "MainMenu", "Scene đầu là MainMenu",
		str(_main.current_scene.name))

	EventBus.request_start_singleplayer.emit()
	await get_tree().create_timer(0.8).timeout
	_check(_main.current_scene != null and _main.current_scene.name == "World",
		"Vào được màn chơi", str(_main.current_scene.name if _main.current_scene else "null"))
	_check(TimeManager.active == false, "Thời gian chờ ở màn mở đầu")

	GameState.active = true
	TimeManager.active = true
	GameState.add_item("wood", 5)
	await get_tree().create_timer(0.3).timeout

	EventBus.request_back_to_menu.emit()
	await get_tree().create_timer(0.5).timeout
	_check(_main.current_scene.name == "MainMenu", "Về được menu")
	_check(GameState.count("wood") == 0, "Túi đồ được reset khi về menu")
	_check(TimeManager.active == false, "Thời gian dừng khi về menu")

	# chơi lại: kiểm tra scene cũ bị giải phóng đúng, trạng thái mới không bị ghi đè
	EventBus.request_start_singleplayer.emit()
	await get_tree().create_timer(0.8).timeout
	_check(_main.current_scene.name == "World", "Vào lại màn chơi lần 2")
	_check(GameState.health == GameState.MAX_HEALTH, "Máu reset cho lượt mới")
	_check(GameState.is_dead == false, "Không dính trạng thái chết của lượt trước")

	# restart giữa chừng
	GameState.hurt(50.0, "test")
	EventBus.request_restart_game.emit()
	await get_tree().create_timer(0.8).timeout
	_check(_main.current_scene.name == "World", "Restart tạo lại màn chơi")
	_check(GameState.health == GameState.MAX_HEALTH, "Restart hồi đầy máu")

	print("\n--- FLOW: %d PASS / %d FAIL ---" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label, ("  [" + detail + "]") if detail != "" else "")
