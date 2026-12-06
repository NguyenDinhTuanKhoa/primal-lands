extends Node

## Kiểm thử chuyển scene bằng cách BẤM NÚT THẬT (emit_signal("pressed")).
## Đây chính là đường gây crash: free() scene ngay giữa lúc tín hiệu đang phát.

var _pass := 0
var _fail := 0
var _main: Node


func _ready() -> void:
	await get_tree().process_frame

	_main = load("res://scenes/Main.tscn").instantiate()
	add_child(_main)
	await get_tree().process_frame

	# 1. Menu -> World bằng nút "CHƠI ĐƠN"
	var menu: Node = _main.current_scene
	_check(menu != null and menu.name == "MainMenu", "Bắt đầu ở MainMenu", str(menu.name if menu else "null"))

	var start_btn: Button = _find_button(menu, "CHƠI ĐƠN")
	_check(start_btn != null, "Tìm thấy nút CHƠI ĐƠN")
	start_btn.emit_signal("pressed")
	await get_tree().process_frame
	await get_tree().process_frame

	_check(_main.current_scene != null and _main.current_scene.is_in_group("world"),
		"Bấm CHƠI ĐƠN -> vào World")
	_check(not is_instance_valid(menu), "Menu cũ đã được giải phóng (không leak)")

	# 2. World -> Menu qua EventBus
	EventBus.request_back_to_menu.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_main.current_scene != null and _main.current_scene.name == "MainMenu",
		"World -> quay lại MainMenu")

	# 3. Menu -> MultiplayerMenu bằng nút thật
	var menu2: Node = _main.current_scene
	var mp_btn: Button = _find_button(menu2, "NHIỀU NGƯỜI CHƠI")
	_check(mp_btn != null, "Tìm thấy nút NHIỀU NGƯỜI CHƠI")
	mp_btn.emit_signal("pressed")
	await get_tree().process_frame
	await get_tree().process_frame

	_check(_main.current_scene != null and _main.current_scene.name == "MultiplayerMenu",
		"Bấm NHIỀU NGƯỜI CHƠI -> MultiplayerMenu")
	_check(not is_instance_valid(menu2), "Menu cũ thứ hai đã giải phóng")

	# 4. MultiplayerMenu -> Menu qua nút "Quay lại" (nút dựng bằng code)
	var mp: Node = _main.current_scene
	var back: Button = _find_button(mp, "Quay lại")
	_check(back != null, "Tìm thấy nút Quay lại trong MultiplayerMenu")
	if back:
		back.emit_signal("pressed")
		await get_tree().process_frame
		await get_tree().process_frame
	_check(_main.current_scene != null and _main.current_scene.name == "MainMenu",
		"MultiplayerMenu -> MainMenu")

	# 5. Vào lại World lần nữa (kiểm tra state không bị dính)
	var start2: Button = _find_button(_main.current_scene, "CHƠI ĐƠN")
	if start2:
		start2.emit_signal("pressed")
		await get_tree().process_frame
		await get_tree().process_frame
	_check(_main.current_scene != null and _main.current_scene.is_in_group("world"),
		"Vào World lần hai vẫn được")
	_check(GameState.inventory.is_empty(), "Túi đồ được reset khi vào ván mới",
		str(GameState.inventory))

	print("--- menu_switch: %d pass, %d fail ---" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _find_button(node: Node, text: String) -> Button:
	for b in _all_buttons(node):
		if String(b.text).strip_edges() == text:
			return b
	return null


func _all_buttons(node: Node) -> Array:
	var out: Array = []
	if node is Button:
		out.append(node)
	for c in node.get_children():
		out.append_array(_all_buttons(c))
	return out


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label, ("  [" + detail + "]") if detail != "" else "")
