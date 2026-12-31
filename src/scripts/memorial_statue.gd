class_name MemorialStatue
extends StaticBody2D

## Tượng Đài Kỷ Niệm tại Quảng Trường Làng Bồ Câu (Map Chính):
## Tái hiện sát mẫu bộ ảnh Tốt nghiệp Đại Học Trà Vinh (TVU) & Đôi Bạn Thân.
##
## ⚠️ ĐẶC TRƯNG NHẬN DIỆN CỦA GAME — KHÔNG THAY ĐỔI.
## Bộ 14 ảnh chụp thật này là điểm riêng của Primal Lands (chủ dự án xác nhận
## 08/12/2026). Không vẽ lại thành pixel-art, không pixel hoá, không cắt/thu nhỏ,
## không dời khỏi quảng trường, không xoá file assets/statue_*.png.
## Test bảo vệ: src/tests/qa_signature_test.tscn

const STATUE_CONFIGS := {
	"tvu_solo": {
		"tex": "res://assets/statue_tvu_solo.png",
		"tag": "🎓 Tân Cử Nhân TVU",
		"prompt": "E — Chiêm ngưỡng Tượng Tân Cử Nhân TVU (nhận chúc phúc)",
		"banner_title": "🎓 TƯỢNG ĐÀI TÂN CỬ NHÂN ĐẠI HỌC TRÀ VINH",
		"banner_body": "\"Áo cử nhân xanh dương dải vàng, nụ cười rạng rỡ giơ ngón cái quyết tâm — Kỷ niệm cột mốc tốt nghiệp đáng tự hào tại Làng Bồ Câu!\"",
		"col_size": Vector2(38, 22),
		"shadow": Vector2(48, 16),
		"offset_y": -50.0,
		"label_y": -122.0,
	},
	"tvu_duo": {
		"tex": "res://assets/statue_tvu_duo.png",
		"tag": "🤝 Đôi Bạn Thân",
		"prompt": "E — Chiêm ngưỡng Tượng Đôi Bạn Thân Khoác Vai",
		"banner_title": "🤝 TƯỢNG ĐÀI ĐÔI BẠN THÂN ĐỒNG HÀNH",
		"banner_body": "\"Khoác vai nhau ngày tốt nghiệp, một tay chữ V, một tay xách mũ bảo hiểm sẵn sàng chinh phục mọi chặng đường phía trước!\"",
		"col_size": Vector2(56, 24),
		"shadow": Vector2(68, 18),
		"offset_y": -52.0,
		"label_y": -126.0,
	},
	"tvu_group7": {
		"tex": "res://assets/statue_tvu_group7.png",
		"tag": "🏛 Đài Kỷ Niệm Lễ Tốt Nghiệp TVU",
		"prompt": "E — Chiêm ngưỡng Đài Kỷ Niệm 7 Anh Em Tốt Nghiệp ĐH Trà Vinh",
		"banner_title": "🏛 ĐÀI KỶ NIỆM LỄ TỐT NGHIỆP ĐẠI HỌC TRÀ VINH",
		"banner_body": "\"Bảy anh em khoác lễ phục xanh-vàng bên hoa hướng dương, hoa hồng đỏ và đài sen — Tình bạn mãi khắc ghi giữa trung tâm Làng Bồ Câu!\"",
		"col_size": Vector2(196, 28),
		"shadow": Vector2(218, 24),
		"offset_y": -54.0,
		"label_y": -132.0,
	},
	"tvu_group8": {
		"tex": "res://assets/statue_tvu_group8.png",
		"tag": "🎓 Đài 8 Anh Em Tốt Nghiệp TVU",
		"prompt": "E — Chiêm ngưỡng Đài Kỷ Niệm 8 Anh Em Tốt Nghiệp ĐH Trà Vinh",
		"banner_title": "🎓 ĐÀI KỶ NIỆM 8 ANH EM TỐT NGHIỆP ĐH TRÀ VINH",
		"banner_body": "\"Đủ mặt 8 anh em ngày lễ tốt nghiệp rực rỡ sắc hoa hướng dương, hoa hồng đỏ và đài sen — Kỷ niệm thanh xuân không bao giờ phai tại Làng Bồ Câu!\"",
		"col_size": Vector2(204, 28),
		"shadow": Vector2(226, 24),
		"offset_y": -58.0,
		"label_y": -138.0,
	},
	"masked_duo": {
		"tex": "res://assets/statue_masked_duo.png",
		"tag": "🤝 Đôi Bạn Áo Xanh Tình Nguyện",
		"prompt": "E — Chiêm ngưỡng Tượng Đôi Bạn Áo Xanh Tình Nguyện",
		"banner_title": "🤝 TƯỢNG ĐÔI BẠN ÁO XANH TÌNH NGUYỆN",
		"banner_body": "\"Khoác vai nhau trong màu áo xanh tình nguyện và chiếc áo khoác xám, cùng đi qua những ngày tháng sinh viên đáng nhớ!\"",
		"col_size": Vector2(54, 24),
		"shadow": Vector2(66, 18),
		"offset_y": -52.0,
		"label_y": -126.0,
	},
	"trio": {
		"tex": "res://assets/statue_trio.png",
		"tag": "✌️ Bộ Ba Bạn Thân",
		"prompt": "E — Chiêm ngưỡng Tượng Bộ Ba Bạn Thân",
		"banner_title": "✌️ TƯỢNG ĐÀI BỘ BA BẠN THÂN",
		"banner_body": "\"Áo hoodie xám giơ chữ V, polo vàng khoác vai và áo NEWYORK giơ ngón cái — Ba anh em kề vai sát cánh, lúc nào cũng hết mình cùng nhau!\"",
		"col_size": Vector2(114, 26),
		"shadow": Vector2(128, 20),
		"offset_y": -53.0,
		"label_y": -128.0,
	},
	"seated": {
		"tex": "res://assets/statue_seated.png",
		"tag": "☕ Tượng Ngồi Thư Giãn",
		"prompt": "E — Chiêm ngưỡng Tượng Ngồi Quán Cà Phê",
		"banner_title": "☕ TƯỢNG KỶ NIỆM NGỒI THƯ GIÃN",
		"banner_body": "\"Một phút lắng đọng trên chiếc ghế quán cà phê sau những giờ chạy deadline và chinh phục đảo hoang!\"",
		"col_size": Vector2(58, 24),
		"shadow": Vector2(70, 18),
		"offset_y": -48.0,
		"label_y": -118.0,
	},
	"portrait": {
		"tex": "res://assets/statue_portrait.png",
		"tag": "✌️ Tượng Bán Thân Chữ V",
		"prompt": "E — Chiêm ngưỡng Tượng Bán Thân Chữ V",
		"banner_title": "✌️ TƯỢNG BÁN THÂN NỤ CƯỜI CHỮ V",
		"banner_body": "\"Áo sơ mi sáng, nụ cười tươi và dấu chữ V lạc quan — Luôn giữ tinh thần vui vẻ trên mọi hành trình!\"",
		"col_size": Vector2(46, 22),
		"shadow": Vector2(58, 16),
		"offset_y": -49.0,
		"label_y": -120.0,
	},
	"classroom_group": {
		"tex": "res://assets/statue_classroom_group.png",
		"tag": "🏫 Nhóm 6 Bạn Lớp Học",
		"prompt": "E — Chiêm ngưỡng Tượng Kỷ Niệm 6 Anh Em Lớp Học",
		"banner_title": "🏫 ĐÀI KỶ NIỆM NHÓM 6 BẠN LỚP HỌC",
		"banner_body": "\"Sáu gương mặt thân quen bên dãy bàn gỗ giảng đường — Mỗi buổi học chung là một ký ức không thể nào quên!\"",
		"col_size": Vector2(146, 26),
		"shadow": Vector2(162, 22),
		"offset_y": -52.0,
		"label_y": -128.0,
	},
	"cool_mask": {
		"tex": "res://assets/statue_cool_mask.png",
		"tag": "😎 Tượng Khẩu Trang Đen Cực Ngầu",
		"prompt": "E — Chiêm ngưỡng Tượng Khẩu Trang Đen Tạo Dáng Ngầu",
		"banner_title": "😎 TƯỢNG BÁN THÂN KHẨU TRANG ĐEN CỰC NGẦU",
		"banner_body": "\"Áo khoác nón tối màu, ánh mắt sắc lạnh cùng dáng tay chữ V che khẩu trang — Phong thái chất lừ giữa lớp học!\"",
		"col_size": Vector2(48, 22),
		"shadow": Vector2(60, 16),
		"offset_y": -50.0,
		"label_y": -122.0,
	},
	"yellow_polo_duo": {
		"tex": "res://assets/statue_yellow_polo_duo.png",
		"tag": "💛 Giờ Ra Chơi Áo Vàng TVU",
		"prompt": "E — Chiêm ngưỡng Tượng Giờ Ra Chơi Áo Vàng TVU & Áo Xanh Đoàn",
		"banner_title": "💛 TƯỢNG GIỜ RA CHƠI ÁO VÀNG TVU & ÁO XANH ĐOÀN",
		"banner_body": "\"Người làm mặt lầy áo xanh Đoàn, người mặc áo vàng TVU giơ chữ V bên chiếc bàn gỗ — Những giờ giải lao vui hết nấc!\"",
		"col_size": Vector2(134, 26),
		"shadow": Vector2(148, 20),
		"offset_y": -51.0,
		"label_y": -126.0,
	},
	"xiangqi_chess": {
		"tex": "res://assets/statue_xiangqi_chess.png",
		"tag": "♟️ Bàn Cờ Tướng 4 Anh Em",
		"prompt": "E — Chiêm ngưỡng Tượng 4 Anh Em Đấu Cờ Tướng",
		"banner_title": "♟️ TƯỢNG ĐÀI BÀN CỜ TƯỚNG 4 ANH EM",
		"banner_body": "\"Bốn cái đầu chụm lại bên bàn cờ tướng vàng rực giờ ra chơi — Mỗi nước đi là cả một trận đấu trí kịch tính!\"",
		"col_size": Vector2(136, 26),
		"shadow": Vector2(150, 20),
		"offset_y": -51.0,
		"label_y": -126.0,
	},
	"moto_trio": {
		"tex": "res://assets/statue_moto_trio.png",
		"tag": "🏍️ Bộ Ba Kẹp 3 Xe Wave Đỏ",
		"prompt": "E — Chiêm ngưỡng Tượng 3 Anh Em Kẹp 3 Xe Wave Đỏ",
		"banner_title": "🏍️ TƯỢNG ĐÀI BỘ BA KẸP 3 XE WAVE ĐỎ",
		"banner_body": "\"Nón bảo hiểm tím cầm lái, áo xanh nheo mắt cười, balo sau lưng trên chiếc Wave đỏ huyền thoại — Chuyến đi thanh xuân khó quên nhất!\"",
		"col_size": Vector2(82, 24),
		"shadow": Vector2(96, 18),
		"offset_y": -54.0,
		"label_y": -132.0,
	},
	"red_chair": {
		"tex": "res://assets/statue_red_chair.png",
		"tag": "🪑 Tượng Ghế Nhựa Đỏ Suy Tư",
		"prompt": "E — Chiêm ngưỡng Tượng Chàng Trai Ngồi Ghế Nhựa Đỏ",
		"banner_title": "🪑 TƯỢNG CHÀNG TRAI NGỒI GHẾ NHỰA ĐỎ",
		"banner_body": "\"Hoodie xám khoác ngoài sơ mi trắng, gác chân thư thái trên chiếc ghế nhựa đỏ quen thuộc — Một khoảnh khắc trầm tư đậm chất sinh viên!\"",
		"col_size": Vector2(82, 24),
		"shadow": Vector2(96, 18),
		"offset_y": -54.0,
		"label_y": -132.0,
	},
}

var item_id := "statue"
var statue_kind := "tvu_solo"
var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D
var _bless_cd := 0.0


func setup(p_kind: String, p_tile: Vector2i) -> void:
	statue_kind = p_kind if STATUE_CONFIGS.has(p_kind) else "tvu_solo"
	tile_pos = p_tile


func _ready() -> void:
	add_to_group("landmark")
	add_to_group("statue")
	collision_layer = 1
	collision_mask = 0
	z_index = 0

	var cfg: Dictionary = STATUE_CONFIGS.get(statue_kind, STATUE_CONFIGS["tvu_solo"])
	if not GameState.low_spec:
		VFX.add_drop_shadow(self, cfg["shadow"] as Vector2, Vector2(0, 6))

	_sprite = Sprite2D.new()
	var path := String(cfg["tex"])
	if ResourceLoader.exists(path):
		_sprite.texture = load(path)
	_sprite.offset = Vector2(0, float(cfg["offset_y"]))
	add_child(_sprite)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = cfg["col_size"] as Vector2
	shape.shape = rect
	add_child(shape)

	var lbl := Label.new()
	lbl.text = String(cfg["tag"])
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-110, float(cfg["label_y"]))
	lbl.custom_minimum_size = Vector2(220, 0)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("ffd166"))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.94))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.z_index = 10
	add_child(lbl)


func _process(delta: float) -> void:
	if _bless_cd > 0.0:
		_bless_cd = maxf(0.0, _bless_cd - delta)


func get_prompt() -> String:
	var cfg: Dictionary = STATUE_CONFIGS.get(statue_kind, STATUE_CONFIGS["tvu_solo"])
	return String(cfg["prompt"])


func set_highlight(on: bool) -> void:
	if _sprite:
		_sprite.modulate = Color(1.16, 1.15, 1.04) if on else Color.WHITE


func interact(_player: Node2D) -> void:
	var cfg: Dictionary = STATUE_CONFIGS.get(statue_kind, STATUE_CONFIGS["tvu_solo"])
	VFX.spawn_burst(get_parent(), global_position + Vector2(0, -36), Color("ffd166"), 14, 115.0, 1.0, 140.0)
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_craft.wav"), global_position, 1.22, -2.0)
	if _bless_cd <= 0.0:
		_bless_cd = 25.0
		GameState.health = minf(GameState.MAX_HEALTH, GameState.health + 15.0)
		GameState.warmth = minf(GameState.MAX_WARMTH, GameState.warmth + 15.0)
		GameState.stats_changed.emit()
		GameState.message_requested.emit("Nhận chúc phúc từ Tượng Đài Làng Bồ Câu! (+15 máu, +15 ấm)", Color("ffd166"))
	GameState.unlock_lore(String(cfg["banner_title"]), String(cfg["banner_body"]))
