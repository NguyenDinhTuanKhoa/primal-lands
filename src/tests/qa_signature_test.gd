extends Node

## CHỐT BẢO VỆ ĐẶC TRƯNG GAME
## Bộ 14 tượng ảnh chụp thật ở Quảng Trường Làng Bồ Câu là điểm nhận diện riêng
## của Primal Lands (chủ dự án xác nhận 08/12/2026). Test này fail ngay nếu ai đó
## xoá file, đổi ảnh, dời toạ độ hoặc vô tình làm mất tượng khi sinh chunk.

const EXPECTED := 14

var _pass := 0
var _fail := 0


func _ready() -> void:
	print("\n=== QA: BẢO VỆ BỘ TƯỢNG ẢNH THẬT (đặc trưng game) ===")

	var script_res: Script = load("res://scripts/memorial_statue.gd")
	var configs: Dictionary = script_res.get("STATUE_CONFIGS")
	var tiles: Dictionary = ZoneDB.STATUE_TILES

	_check(configs.size() == EXPECTED, "STATUE_CONFIGS có đủ %d tượng (thực tế %d)" % [EXPECTED, configs.size()])
	_check(tiles.size() == EXPECTED, "STATUE_TILES đặt đủ %d tượng (thực tế %d)" % [EXPECTED, tiles.size()])

	# 1) file ảnh phải tồn tại và là texture nạp được
	var missing: Array[String] = []
	var broken: Array[String] = []
	for key in configs.keys():
		var tex_path := String(configs[key].get("tex", ""))
		if tex_path.is_empty() or not FileAccess.file_exists(tex_path):
			missing.append(String(key))
			continue
		var tex := load(tex_path) as Texture2D
		if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0:
			broken.append(String(key))
	_check(missing.is_empty(), "14 file ảnh tượng đều tồn tại%s" % ("" if missing.is_empty() else " — thiếu: %s" % str(missing)))
	_check(broken.is_empty(), "14 ảnh tượng đều nạp được%s" % ("" if broken.is_empty() else " — hỏng: %s" % str(broken)))

	# 2) mỗi ô trong STATUE_TILES phải trỏ tới 1 cấu hình có thật
	var orphan: Array[String] = []
	for t in tiles.keys():
		if not configs.has(String(tiles[t])):
			orphan.append(String(tiles[t]))
	_check(orphan.is_empty(), "mọi toạ độ tượng đều trỏ tới cấu hình hợp lệ%s" % ("" if orphan.is_empty() else " — lạc: %s" % str(orphan)))

	# 3) ảnh phải giữ đúng chiều cao gốc (112–132px) — không bị thu nhỏ/pixel hoá
	var wrong_size: Array[String] = []
	for key in configs.keys():
		var tex := load(String(configs[key].get("tex", ""))) as Texture2D
		if tex == null:
			continue
		var h := tex.get_height()
		if h < 112 or h > 132:
			wrong_size.append("%s=%dpx" % [String(key), h])
	_check(wrong_size.is_empty(),
		"chiều cao ảnh gốc giữ trong 112–132px%s" % ("" if wrong_size.is_empty() else " — lệch: %s" % str(wrong_size)))

	# 4) vào game thật: đủ 14 tượng phải được dựng ở quảng trường
	var world: Node = load("res://scenes/World.tscn").instantiate()
	add_child(world)
	await get_tree().create_timer(1.0).timeout

	var found := 0
	var heights: Array[int] = []
	for n in get_tree().get_nodes_in_group("landmark"):
		if n is MemorialStatue:
			found += 1
			heights.append(int(n.global_position.y))
	_check(found == EXPECTED, "trong game có đủ %d tượng ở quảng trường (thực tế %d)" % [EXPECTED, found])

	# 5) ảnh chụp thật phải có chi tiết ảnh (nhiều màu), không bị thay bằng sprite phẳng
	var flat: Array[String] = []
	for key in configs.keys():
		var tex := load(String(configs[key].get("tex", ""))) as Texture2D
		if tex == null:
			continue
		var img := tex.get_image()
		if img == null:
			continue
		var colors := {}
		for y in range(0, img.get_height(), 6):
			for x in range(0, img.get_width(), 6):
				colors[img.get_pixel(x, y).to_rgba32()] = true
		if colors.size() < 20:
			flat.append("%s(%d màu)" % [String(key), colors.size()])
	_check(flat.is_empty(),
		"ảnh tượng vẫn là ảnh chụp nhiều chi tiết, không bị thay bằng hình phẳng%s" % ("" if flat.is_empty() else " — nghi bị thay: %s" % str(flat)))

	print("=== TƯỢNG: %d PASS / %d FAIL ===" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label)
