class_name GunDB
extends RefCounted

## Cơ sở dữ liệu SÚNG, ĐẠN và bảng giá Cửa Hàng Súng Đạn ở Làng Bồ Câu.
## Tiền tệ là "Xu" (coin): rơi ra khi hạ quái / mở rương, hoặc bán nguyên liệu cho cửa hàng.

## Thông số từng khẩu súng
##  mag: số đạn trong băng · pellets: số viên/phát (shotgun nhiều) · spread: độ tản (rad)
##  cooldown: giây giữa 2 phát · auto: giữ chuột để xả liên thanh · pierce: số mục tiêu xuyên qua
##  grip_x / barrel_y / scale: căn sprite cầm tay (px trong ảnh gốc) · recoil: rung màn hình
const GUNS := {
	"pistol": {
		"name": "Súng lục M1911",
		"desc": "Gọn nhẹ, bắn chắc từng phát. Mua tặng kèm 3 băng đạn dự trữ.",
		"ammo": "ammo_pistol", "mag": 18, "damage": 9.5, "pellets": 1, "spread": 0.022,
		"cooldown": 0.24, "auto": false, "range": 430.0, "reload": 1.3, "pierce": 1,
		"recoil": 1.7, "grip_x": 8, "barrel_y": 4, "scale": 0.95, "kick": 3.0,
	},
	"smg": {
		"name": "Tiểu liên Uzi",
		"desc": "Băng đạn 50 viên xả liên thanh dày đặc, tốc độ bắn cực nhanh.",
		"ammo": "ammo_pistol", "mag": 50, "damage": 5.2, "pellets": 1, "spread": 0.080,
		"cooldown": 0.075, "auto": true, "range": 360.0, "reload": 1.6, "pierce": 1,
		"recoil": 0.9, "grip_x": 11, "barrel_y": 5, "scale": 0.9, "kick": 1.8,
	},
	"shotgun": {
		"name": "Súng săn Pump",
		"desc": "Ống đạn 10 phát, 8 viên ghém mỗi phát. Hủy diệt ở cự ly gần.",
		"ammo": "ammo_shell", "mag": 10, "damage": 4.6, "pellets": 8, "spread": 0.17,
		"cooldown": 0.82, "auto": false, "range": 255.0, "reload": 2.2, "pierce": 1,
		"recoil": 3.8, "grip_x": 18, "barrel_y": 4, "scale": 0.78, "kick": 5.0, "pump": true,
	},
	"rifle": {
		"name": "Súng trường AK",
		"desc": "Băng đạn lớn 45 viên + tặng 135 đạn dự trữ, xả liên thanh tầm xa cực đã.",
		"ammo": "ammo_rifle", "mag": 45, "damage": 11.5, "pellets": 1, "spread": 0.036,
		"cooldown": 0.105, "auto": true, "range": 560.0, "reload": 1.8, "pierce": 1,
		"recoil": 1.5, "grip_x": 19, "barrel_y": 5, "scale": 0.74, "kick": 2.4,
	},
	"sniper": {
		"name": "Súng bắn tỉa Kar98",
		"desc": "Băng 10 viên chí mạng từ xa, đạn xuyên táo qua 3 mục tiêu.",
		"ammo": "ammo_rifle", "mag": 10, "damage": 44.0, "pellets": 1, "spread": 0.003,
		"cooldown": 1.0, "auto": false, "range": 900.0, "reload": 2.4, "pierce": 3,
		"recoil": 3.4, "grip_x": 21, "barrel_y": 5, "scale": 0.7, "kick": 6.0, "pump": true,
	},
}

## Đạn: một gói mua được bao nhiêu viên (dồi dào để bắn thoải mái)
const AMMO := {
	"ammo_pistol": {"name": "Đạn súng lục", "amount": 80},
	"ammo_shell": {"name": "Đạn ghém", "amount": 36},
	"ammo_rifle": {"name": "Đạn trường", "amount": 90},
}

## Hàng bán trong cửa hàng (thứ tự hiển thị) + giá bằng Xu
const SHOP_STOCK: Array[String] = [
	"pistol", "smg", "shotgun", "rifle", "sniper",
	"ammo_pistol", "ammo_shell", "ammo_rifle",
]

const SHOP_PRICE := {
	"pistol": 50, "smg": 130, "shotgun": 115, "rifle": 240, "sniper": 360,
	"ammo_pistol": 8, "ammo_shell": 10, "ammo_rifle": 12,
}

## Giá cửa hàng thu mua (Xu / 1 món)
const SELL_PRICE := {
	"wood": 3, "stone": 3, "iron_ore": 8, "iron_bar": 18, "wool": 6,
	"raw_meat": 5, "cooked_meat": 7, "fish": 4, "cooked_fish": 6,
	"egg": 4, "milk": 4, "honey": 12, "carrot": 3, "crop": 3, "veg": 3,
	"berry": 2, "mushroom": 3, "apple": 3, "banana": 4, "coconut": 3, "fern_shoot": 2,
	"dino_tooth": 22, "dino_egg": 28, "boss_horn": 45, "primal_amulet": 180,
}


static func is_gun(id: String) -> bool:
	return GUNS.has(id)


static func is_ammo(id: String) -> bool:
	return AMMO.has(id)


static func shots_per_sec(g: Dictionary) -> float:
	return 1.0 / maxf(0.01, float(g.get("cooldown", 0.3)))


## Dòng thông số rút gọn cho bảng cửa hàng
static func stats_line(id: String) -> String:
	var g: Dictionary = GUNS.get(id, {})
	if g.is_empty():
		return ""
	var dmg := float(g["damage"])
	var pellets := int(g["pellets"])
	var dmg_txt := ("%d×%.1f" % [pellets, dmg]) if pellets > 1 else ("%.0f" % dmg)
	return "Sát thương %s · Băng %d · %.1f phát/giây · Tầm %d%s" % [
		dmg_txt, int(g["mag"]), shots_per_sec(g), int(g["range"]),
		" · Liên thanh" if bool(g["auto"]) else "",
	]


## Xu rơi ra khi hạ một sinh vật (theo nhóm quái)
static func coin_reward(kind: String) -> int:
	match kind:
		"boss_rex": return randi_range(80, 110)
		"polar_bear": return randi_range(12, 18)
		"crocodile": return randi_range(8, 13)
		"raptor": return randi_range(6, 10)
		"cave_bat": return randi_range(3, 5)
		_: return randi_range(2, 4)
