extends Node

## Chụp màn hình chơi chung để kiểm tra bố cục.
## Chạy:  godot --path src --resolution 1280x720 res://tests/menu_shot.tscn

const OUT_DIR := "D:/primal-lands/docs/screenshots/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	var main: Node = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.4).timeout

	var menu: Node = main.current_scene
	var mp_btn: Button = _find(menu, "NHIỀU NGƯỜI CHƠI")
	if mp_btn:
		mp_btn.emit_signal("pressed")
	await get_tree().create_timer(0.8).timeout
	await _shot("11_multiplayer_menu")

	# bấm "Tìm phòng" để thấy trạng thái dò
	var mp: Node = main.current_scene
	var scan: Button = _find(mp, "Tìm phòng trong LAN")
	if scan:
		scan.emit_signal("pressed")
	await get_tree().create_timer(2.4).timeout
	await _shot("12_multiplayer_scan")

	get_tree().quit()


func _find(node: Node, text: String) -> Button:
	if node is Button and String(node.text).strip_edges() == text:
		return node
	for c in node.get_children():
		var r: Button = _find(c, text)
		if r:
			return r
	return null


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := OUT_DIR + name + ".png"
	var err := img.save_png(path)
	print("shot: ", path, " -> ", "OK" if err == OK else "ERR %d" % err)
