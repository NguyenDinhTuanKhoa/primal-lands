extends Node

## QA: save/load với SÀN GỖ + mái che (shelter).
## Nghi vấn: _restore_structure() đăng ký MỌI công trình vào _occupied,
## kể cả wood_floor (bình thường phải nằm trong _floor_occupied).
## Hệ quả: sau khi nạp lại, nhà đã lưu không còn được tính là "trong nhà"
## -> mất 75% khả năng giữ ấm, và cho phép lát đè sàn cũ.

var _pass := 0
var _fail := 0
var _floor_tile := Vector2i.ZERO


func _ready() -> void:
	print("\n=== QA: SAVE/LOAD SÀN GỖ + SHELTER ===")
	SaveGame.erase()

	var w1: Node = load("res://scenes/World.tscn").instantiate()
	add_child(w1)
	await get_tree().create_timer(0.6).timeout
	GameState.active = true
	TimeManager.active = true

	var tm: TileMapLayer = w1.world_generation.tilemap_layer
	var p: Node2D = w1.local_player
	p.last_direction = Vector2.DOWN

	GameState.add_item("wood_floor", 4)
	GameState.add_item("house_wall", 6)

	# dùng ĐÚNG đường craft thật: _on_crafted -> _place_in_front
	w1.call("_on_crafted", "wood_floor")
	await get_tree().process_frame

	var fo1: Dictionary = w1.get("_floor_occupied")
	_check(fo1.size() == 1, "craft sàn -> _floor_occupied có %d ô" % fo1.size())
	if fo1.is_empty():
		print("  !! không đặt được sàn, dừng test")
		get_tree().quit(1)
		return
	_floor_tile = fo1.keys()[0]

	# đưa người chơi đứng lên đúng ô sàn
	p.global_position = tm.map_to_local(_floor_tile)
	await get_tree().process_frame

	# 3 bức tường quanh ô sàn (mô phỏng đã dựng bằng chuột)
	var wall_script: Script = load("res://scripts/house_wall.gd")
	var occ: Dictionary = w1.get("_occupied")
	var structs: Array = w1.get("_structures")
	for off in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]:
		var wn = wall_script.new()
		w1.entity_container.add_child(wn)
		wn.global_position = tm.map_to_local(_floor_tile + off)
		wn.set("tile_pos", _floor_tile + off)
		ocx_put(occ, _floor_tile + off, wn)
		structs.append(wn)
	await get_tree().process_frame

	w1.call("_update_shelter")
	_check(bool(GameState.in_shelter), "trong nhà (sàn + 3 tường) -> in_shelter = true")

	var ok: bool = w1.call("save_game")
	_check(ok, "save_game() thành công")

	var saved: Dictionary = SaveGame.read()
	var n_floor := 0
	for s in saved.get("structures", []):
		if String(s.get("type", "")) == "wood_floor":
			n_floor += 1
	_check(n_floor == 1, "file lưu có %d sàn gỗ" % n_floor)

	# --- Nạp lại vào world mới ---
	remove_child(w1)
	w1.queue_free()
	await get_tree().process_frame

	var w2: Node = load("res://scenes/World.tscn").instantiate()
	add_child(w2)
	await get_tree().create_timer(0.6).timeout
	GameState.active = true
	TimeManager.active = true
	w2.call("_load_from_disk")
	await get_tree().process_frame

	var fo2: Dictionary = w2.get("_floor_occupied")
	var oc2: Dictionary = w2.get("_occupied")
	_check(fo2.size() == 1, "sau khi NẠP: sàn nằm trong _floor_occupied (thực tế %d)" % fo2.size())
	_check(not oc2.has(_floor_tile), "sau khi NẠP: _occupied KHÔNG chứa ô sàn")

	# đứng lại lên sàn rồi kiểm tra mái che
	var tm2: TileMapLayer = w2.world_generation.tilemap_layer
	w2.local_player.global_position = tm2.map_to_local(_floor_tile)
	await get_tree().process_frame
	w2.call("_update_shelter")
	_check(bool(GameState.in_shelter), "sau khi NẠP: vẫn được tính là trong nhà")

	# lát đè sàn cũ phải bị chặn
	var dup_free: bool = w2.call("is_tile_free", _floor_tile, "wood_floor")
	_check(not dup_free, "sau khi NẠP: is_tile_free(ô sàn, wood_floor) = false")

	print("\n--- QA FLOOR: %d PASS / %d FAIL ---" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func ocx_put(d: Dictionary, k: Vector2i, v) -> void:
	d[k] = v


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label)
