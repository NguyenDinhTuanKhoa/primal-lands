class_name ZoneDB
extends RefCounted

## Định nghĩa hệ thống 7 Map nhỏ kết nối từ trung tâm Làng Bồ Câu (Map Chính).
## Mỗi Map nằm trên một vùng toạ độ tách biệt có bờ nước bao quanh, nên khi chơi LAN
## hai người chơi có thể ở 2 Map khác nhau cùng lúc mà không ảnh hưởng nhau!

const ZONE_ORDER: Array[String] = [
	"pigeon_village",
	"forest_map",
	"mine_map",
	"dino_map",
	"ruins_map",
	"mangrove_map",
	"ice_age_map",
]

const ZONES := {
	"pigeon_village": {
		"name": "Làng Bồ Câu (Map Chính)",
		"short": "Làng Bồ Câu",
		"desc": "Map chính yên bình · Kết nối 6 Cổng Vùng Đất, Bồ Câu trắng, Vịt trời & Hồ Cá Koi.",
		"center": Vector2i(0, 0),
		"radius": 24.0,
		"water_outer": 29.5,
		"spawn": Vector2i(0, 2),
		"color": Color("8ee88e"),
	},
	"forest_map": {
		"name": "Rừng Nguyên Sinh (Map Rừng)",
		"short": "Map Rừng",
		"desc": "Rừng sâu & Suối Koi · Hươu Sao (cưỡi được), Cáo Đỏ, Heo rừng, Dê, Cừu & Gỗ Táo.",
		"center": Vector2i(-300, -300),
		"radius": 18.5,
		"water_outer": 24.5,
		"spawn": Vector2i(-300, -287),
		"color": Color("52b788"),
	},
	"mine_map": {
		"name": "Hầm Mỏ Đá Sắt (Map Mỏ)",
		"short": "Map Mỏ",
		"desc": "Mỏ Quặng Sắt & Hồ Sứa Phát Sáng · Chuột Chũi đào quặng, Dơi Hang Đá & Rương Cổ.",
		"center": Vector2i(0, -300),
		"radius": 16.5,
		"water_outer": 22.5,
		"spawn": Vector2i(0, -288),
		"color": Color("b8c4d0"),
	},
	"dino_map": {
		"name": "Kỷ Khủng Long (Map Khủng Long)",
		"short": "Kỷ Khủng Long",
		"desc": "Đầm Plesiosaur · Triceratops, Parasaur, Stegosaurus, Ankylosaurus, Dực Long, Raptor & T-Rex!",
		"center": Vector2i(300, -300),
		"radius": 21.5,
		"water_outer": 27.5,
		"spawn": Vector2i(300, -285),
		"color": Color("ff9f1c"),
	},
	"ruins_map": {
		"name": "Đảo Tàn Tích Cổ Đại",
		"short": "Đảo Tàn Tích",
		"desc": "Vịnh Rùa Biển & Cua Đỏ · Rùa Cổ Đại Mai Vàng cùng 3 Đền Đài Rương Kho Báu.",
		"center": Vector2i(600, -300),
		"radius": 16.5,
		"water_outer": 22.5,
		"spawn": Vector2i(600, -288),
		"color": Color("3bf2c5"),
	},
	"mangrove_map": {
		"name": "Rừng Ngập Mặn (Map Đầm Lầy)",
		"short": "Rừng Ngập Mặn",
		"desc": "Rạch nước đan xen & Rừng Cây Đước · Cá Sấu đầm lầy, Chim Cò trắng, Khỉ rừng & Cá Thòi Lòi.",
		"center": Vector2i(-300, 300),
		"radius": 19.5,
		"water_outer": 25.5,
		"spawn": Vector2i(-300, 313),
		"color": Color("40916c"),
	},
	"ice_age_map": {
		"name": "Kỷ Băng Hà (Map Bắc Cực)",
		"short": "Kỷ Băng Hà",
		"desc": "Tuyết rơi lạnh buốt & Tinh thể Băng · Voi Ma Mút (cưỡi được!), Gấu Bắc Cực, Chim Cánh Cụt, Cáo Tuyết, Hải Cẩu & Narwhal.",
		"center": Vector2i(300, 300),
		"radius": 19.5,
		"water_outer": 25.5,
		"spawn": Vector2i(300, 313),
		"color": Color("90e0ef"),
	},
}

## Các Cổng Đá Dịch Chuyển cố định trên từng Map (toạ độ ô tile -> đích đến).
const PORTALS := {
	Vector2i(-14, 0): {"target": "forest_map", "label": "⛩ Cổng Map Rừng"},
	Vector2i(0, -14): {"target": "mine_map", "label": "⛩ Cổng Map Mỏ"},
	Vector2i(14, 0): {"target": "dino_map", "label": "⛩ Cổng Kỷ Khủng Long"},
	Vector2i(0, 14): {"target": "ruins_map", "label": "⛩ Cổng Đảo Tàn Tích"},
	Vector2i(-11, 10): {"target": "mangrove_map", "label": "⛩ Cổng Rừng Ngập Mặn"},
	Vector2i(11, 10): {"target": "ice_age_map", "label": "⛩ Cổng Kỷ Băng Hà"},
	Vector2i(-300, -285): {"target": "pigeon_village", "label": "⛩ Về Làng Bồ Câu"},
	Vector2i(0, -286): {"target": "pigeon_village", "label": "⛩ Về Làng Bồ Câu"},
	Vector2i(300, -283): {"target": "pigeon_village", "label": "⛩ Về Làng Bồ Câu"},
	Vector2i(600, -286): {"target": "pigeon_village", "label": "⛩ Về Làng Bồ Câu"},
	Vector2i(-300, 315): {"target": "pigeon_village", "label": "⛩ Về Làng Bồ Câu"},
	Vector2i(300, 315): {"target": "pigeon_village", "label": "⛩ Về Làng Bồ Câu"},
}

const FOUNTAIN_TILE := Vector2i(-4, 2)

## Quần thể 14 Tượng Đài Kỷ Niệm Tốt Nghiệp ĐH Trà Vinh & Bạn Bè ngay quảng trường trung tâm Làng Bồ Câu
const STATUE_TILES := {
	Vector2i(0, -2): "tvu_group7",
	Vector2i(-3, -1): "tvu_solo",
	Vector2i(3, -1): "tvu_duo",
	Vector2i(-6, -2): "tvu_group8",
	Vector2i(6, -2): "trio",
	Vector2i(-6, 2): "masked_duo",
	Vector2i(5, 2): "seated",
	Vector2i(3, 3): "portrait",
	Vector2i(-3, -5): "yellow_polo_duo",
	Vector2i(3, -5): "cool_mask",
	Vector2i(-3, 5): "classroom_group",
	Vector2i(3, 6): "xiangqi_chess",
	Vector2i(-7, -5): "moto_trio",
	Vector2i(7, -5): "red_chair",
}

## Rương Kho Báu cố định trong Map Mỏ, Đảo Tàn Tích, Rừng Ngập Mặn & Kỷ Băng Hà
const FIXED_CHEST_TILES: Array[Vector2i] = [
	Vector2i(0, -311),
	Vector2i(-9, -306),
	Vector2i(600, -311),
	Vector2i(590, -302),
	Vector2i(610, -302),
	Vector2i(-308, 294),
	Vector2i(-292, 294),
	Vector2i(300, 289),
	Vector2i(310, 297),
]


## Trả về mã Map chứa ô `tile` (kể cả vành đai biển bao quanh Map đó), hoặc "" nếu vùng hoang dã ngoài.
static func zone_at_tile(tile: Vector2i) -> String:
	var tv := Vector2(tile)
	for zid in ZONE_ORDER:
		var cfg: Dictionary = ZONES[zid]
		var center: Vector2i = cfg["center"]
		var outer := float(cfg["water_outer"])
		if tv.distance_to(Vector2(center)) <= outer:
			return zid
	return ""


static func zone_at_world_pos(pos: Vector2) -> String:
	var tx := floori(pos.x / 64.0)
	var ty := floori(pos.y / 64.0)
	var zid := zone_at_tile(Vector2i(tx, ty))
	return zid if zid != "" else "pigeon_village"


static func zone_name(zid: String) -> String:
	var cfg: Dictionary = ZONES.get(zid, ZONES["pigeon_village"])
	return String(cfg["name"])


static func zone_color(zid: String) -> Color:
	var cfg: Dictionary = ZONES.get(zid, ZONES["pigeon_village"])
	return cfg["color"] as Color


static func spawn_tile_for(zid: String) -> Vector2i:
	var cfg: Dictionary = ZONES.get(zid, ZONES["pigeon_village"])
	return cfg["spawn"] as Vector2i
