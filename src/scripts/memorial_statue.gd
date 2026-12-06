class_name MemorialStatue
extends StaticBody2D

## Tượng Đài Kỷ Niệm tại Quảng Trường Làng Bồ Câu (Map Chính):
## Tái hiện sát mẫu bộ ảnh Tốt nghiệp Đại Học Trà Vinh (TVU) & Đôi Bạn Thân.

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
