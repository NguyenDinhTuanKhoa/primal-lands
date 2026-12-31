extends Node

## QA: input & vòng đời ván chơi
##  1) ESC mở được bảng Tạm dừng VÀ đóng lại được (trước đây chỉ mở được).
##  2) ESC đóng túi đồ / bảng chế tạo trước khi mở pause.
##  3) Mất focus cửa sổ -> tự tạm dừng.
##  4) Đóng cửa sổ -> có lưu ván (main._save_current()).

var _pass := 0
var _fail := 0
var _main: Node
var _world: Node
var _hud: CanvasLayer


func _ready() -> void:
	print("\n=== QA: INPUT / PAUSE / SAVE ON QUIT ===")
	SaveGame.erase()

	_main = load("res://scenes/Main.tscn").instantiate()
	add_child(_main)
	await get_tree().create_timer(0.4).timeout

	_main.call("_load_singleplayer_game", false)
	await get_tree().create_timer(0.9).timeout

	_world = _main.get("current_scene")
	_check(is_instance_valid(_world), "Main nạp được World")
	if not is_instance_valid(_world):
		_finish()
		return

	_hud = _world.get("_hud")
	_check(is_instance_valid(_hud), "World có HUD")
	_hud.call("skip_intro")
	await get_tree().process_frame
	GameState.active = true

	# --- 1) ESC mở rồi đóng ---
	_press_esc()
	await get_tree().process_frame
	_check(get_tree().paused, "ESC lần 1 -> game tạm dừng")
	_check(bool(_hud.get("_paused")), "ESC lần 1 -> HUD ở trạng thái paused")
	_check(_hud.get("_pause_panel").visible, "ESC lần 1 -> bảng Tạm dừng hiện ra")

	_press_esc()
	await get_tree().process_frame
	_check(not get_tree().paused, "ESC lần 2 -> game chạy lại")
	_check(not bool(_hud.get("_paused")), "ESC lần 2 -> HUD thoát paused")
	_check(not _hud.get("_pause_panel").visible, "ESC lần 2 -> bảng Tạm dừng ẩn đi")

	# --- 2) ESC đóng bảng chế tạo trước ---
	EventBus.request_toggle_craft.emit()
	await get_tree().process_frame
	_check(bool(_hud.get("_craft_open")), "mở bảng chế tạo")
	_press_esc()
	await get_tree().process_frame
	_check(not bool(_hud.get("_craft_open")), "ESC đóng bảng chế tạo")
	_check(not get_tree().paused, "ESC đóng bảng chế tạo KHÔNG mở pause")

	# --- 3) Mất focus -> tự pause ---
	_hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await get_tree().process_frame
	_check(get_tree().paused, "mất focus -> tự tạm dừng")
	_press_esc()
	await get_tree().process_frame
	_check(not get_tree().paused, "ESC sau khi mất focus -> chơi tiếp được")

	# --- 4) Lưu khi thoát ---
	GameState.add_item("wood", 7)
	var saved: bool = _main.call("_save_current")
	_check(saved, "_save_current() trả về true")
	var data: Dictionary = SaveGame.read()
	_check(int(data.get("inventory", {}).get("wood", 0)) >= 7,
		"file lưu có 7 gỗ vừa thêm (thực tế %d)" % int(data.get("inventory", {}).get("wood", 0)))

	_finish()


func _press_esc() -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ESCAPE
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	get_viewport().push_input(ev)


func _finish() -> void:
	SaveGame.erase()
	print("\n--- QA INPUT: %d PASS / %d FAIL ---" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label)
