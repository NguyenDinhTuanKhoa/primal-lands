class_name ItemDB
extends RefCounted

## Cơ sở dữ liệu vật phẩm + công thức chế tạo.
## Tách riêng để HUD, Player, GameState dùng chung một nguồn sự thật.

const ITEMS := {
	"wood": {
		"name": "Gỗ",
		"icon": "res://assets/item_log.png",
		"color": Color("b98a5c"),
	},
	"stone": {
		"name": "Đá",
		"icon": "res://assets/item_stone.png",
		"color": Color("9a9aa4"),
	},
	"iron_ore": {
		"name": "Quặng sắt",
		"icon": "res://assets/item_iron_ore.png",
		"color": Color("c77b48"),
	},
	"iron_bar": {
		"name": "Phôi sắt",
		"icon": "res://assets/item_iron_bar.png",
		"color": Color("dce2f2"),
	},
	"wool": {
		"name": "Lông cừu",
		"icon": "res://assets/item_wool.png",
		"color": Color("f5f3f7"),
	},
	"apple": {
		"name": "Táo đỏ",
		"icon": "res://assets/item_apple.png",
		"color": Color("e03c4a"),
	},
	"banana": {
		"name": "Chuối rừng",
		"icon": "res://assets/item_banana.png",
		"color": Color("ffd166"),
	},
	"coconut": {
		"name": "Quả dừa",
		"icon": "res://assets/item_coconut.png",
		"color": Color("8f5d38"),
	},
	"mushroom": {
		"name": "Nấm rừng",
		"icon": "res://assets/item_mushroom.png",
		"color": Color("d9363e"),
	},
	"fern_shoot": {
		"name": "Đọt dương xỉ",
		"icon": "res://assets/item_fern_shoot.png",
		"color": Color("56bd66"),
	},
	"dino_egg": {
		"name": "Trứng khủng long",
		"icon": "res://assets/item_dino_egg.png",
		"color": Color("dfd9c3"),
	},
	"dino_tooth": {
		"name": "Răng khủng long",
		"icon": "res://assets/item_dino_tooth.png",
		"color": Color("f5efe0"),
	},
	"dino_spear": {
		"name": "Giáo răng khủng long",
		"icon": "res://assets/item_dino_spear.png",
		"color": Color("f5efe0"),
	},
	"saddle": {
		"name": "Yên cưỡi khủng long",
		"icon": "res://assets/item_saddle.png",
		"color": Color("b86f3b"),
	},
	"boss_horn": {
		"name": "Tù và cổ đại",
		"icon": "res://assets/item_boss_horn.png",
		"color": Color("dfd7c5"),
	},
	"primal_amulet": {
		"name": "Bùa cổ đại",
		"icon": "res://assets/item_primal_amulet.png",
		"color": Color("ff3b5c"),
	},
	"honey": {
		"name": "Mật ong",
		"icon": "res://assets/item_honey.png",
		"color": Color("f5a623"),
	},
	"carrot": {
		"name": "Cà rốt",
		"icon": "res://assets/item_carrot.png",
		"color": Color("f2741f"),
	},
	"carrot_seed": {
		"name": "Hạt cà rốt",
		"icon": "res://assets/item_carrot_seed.png",
		"color": Color("e8833a"),
	},
	"raw_meat": {
		"name": "Thịt tươi",
		"icon": "res://assets/item_raw_meat.png",
		"color": Color("d94c57"),
	},
	"cooked_meat": {
		"name": "Thịt nướng",
		"icon": "res://assets/item_cooked_meat.png",
		"color": Color("b85a2e"),
	},
	"mushroom_soup": {
		"name": "Súp nấm",
		"icon": "res://assets/item_mushroom_soup.png",
		"color": Color("e6b88a"),
	},
	"berry": {
		"name": "Quả mọng",
		"icon": "res://assets/item_berry.png",
		"color": Color("ce3e4a"),
	},
	"seed": {
		"name": "Hạt giống",
		"icon": "res://assets/item_seed.png",
		"color": Color("c9a227"),
	},
	"crop": {
		"name": "Củ mì",
		"icon": "res://assets/item_crop.png",
		"color": Color("d6a86a"),
	},
	"veg": {
		"name": "Rau xanh",
		"icon": "res://assets/item_veg.png",
		"color": Color("67c962"),
	},
	"veg_seed": {
		"name": "Hạt rau",
		"icon": "res://assets/item_veg_seed.png",
		"color": Color("7ed957"),
	},
	"fish": {
		"name": "Cá tươi",
		"icon": "res://assets/item_fish.png",
		"color": Color("58b4e6"),
	},
	"cooked_fish": {
		"name": "Cá nướng",
		"icon": "res://assets/item_cooked_fish.png",
		"color": Color("e88a3e"),
	},
	"warm_meal": {
		"name": "Súp nóng",
		"icon": "res://assets/item_warm_meal.png",
		"color": Color("f2a65a"),
	},
	"bread": {
		"name": "Bánh mì nóng",
		"icon": "res://assets/item_bread.png",
		"color": Color("f5ba51"),
	},
	"banh_mi": {
		"name": "Bánh mì thịt nướng",
		"icon": "res://assets/item_banh_mi.png",
		"color": Color("e8a13f"),
	},
	"pho_bowl": {
		"name": "Phở bò nóng hổi",
		"icon": "res://assets/item_pho_bowl.png",
		"color": Color("ffd166"),
	},
	"honey_cake": {
		"name": "Bánh mật ong vàng",
		"icon": "res://assets/item_honey_cake.png",
		"color": Color("ffc833"),
	},
	"grilled_platter": {
		"name": "Đĩa thịt nướng thảo mộc",
		"icon": "res://assets/item_grilled_platter.png",
		"color": Color("d96b27"),
	},
	"royal_feast": {
		"name": "Tiệc Hoàng Gia Rạng Đông",
		"icon": "res://assets/item_royal_feast.png",
		"color": Color("ffd966"),
	},
	"fishing_rod": {
		"name": "Cần câu",
		"icon": "res://assets/item_fishing_rod.png",
		"color": Color("c48f56"),
	},
	"fish_pond": {
		"name": "Ao nuôi cá",
		"icon": "res://assets/item_fish_pond.png",
		"color": Color("4295c9"),
	},
	"wood_floor": {
		"name": "Sàn gỗ",
		"icon": "res://assets/item_wood_floor.png",
		"color": Color("b58453"),
	},
	"house_wall": {
		"name": "Tường nhà",
		"icon": "res://assets/item_house_wall.png",
		"color": Color("8b5d33"),
	},
	"door": {
		"name": "Cửa gỗ",
		"icon": "res://assets/item_door.png",
		"color": Color("9a6b3e"),
	},
	"bed": {
		"name": "Giường gỗ",
		"icon": "res://assets/item_bed.png",
		"color": Color("c94a4a"),
	},
	"torch_post": {
		"name": "Cột đuốc",
		"icon": "res://assets/item_torch_post.png",
		"color": Color("f59634"),
	},
	"fence_gate": {
		"name": "Cổng rào",
		"icon": "res://assets/item_fence_gate.png",
		"color": Color("a87746"),
	},
	"chest": {
		"name": "Rương gỗ",
		"icon": "res://assets/item_chest.png",
		"color": Color("bd8650"),
	},
	"egg": {
		"name": "Trứng",
		"icon": "res://assets/item_egg.png",
		"color": Color("f5eddc"),
	},
	"milk": {
		"name": "Sữa dê",
		"icon": "res://assets/item_milk.png",
		"color": Color("e8e2d4"),
	},
	"trough": {
		"name": "Máng ăn",
		"icon": "res://assets/item_trough.png",
		"color": Color("c8ae62"),
	},
	"wall": {
		"name": "Hàng rào",
		"icon": "res://assets/item_wall.png",
		"color": Color("a87a52"),
	},
	"farm": {
		"name": "Đất trồng",
		"icon": "res://assets/item_farm.png",
		"color": Color("7a5638"),
	},
	"axe": {
		"name": "Rìu đá",
		"icon": "res://assets/item_axe.png",
		"color": Color("b8b8c2"),
	},
	"pickaxe": {
		"name": "Cuốc chim đá",
		"icon": "res://assets/item_pickaxe.png",
		"color": Color("b0b6c7"),
	},
	"iron_axe": {
		"name": "Rìu sắt",
		"icon": "res://assets/item_iron_axe.png",
		"color": Color("dce2f2"),
	},
	"iron_sword": {
		"name": "Kiếm sắt",
		"icon": "res://assets/item_iron_sword.png",
		"color": Color("e8eefc"),
	},
	"war_hammer": {
		"name": "Búa chiến sắt",
		"icon": "res://assets/item_war_hammer.png",
		"color": Color("cfd8e8"),
	},
	"iron_armor": {
		"name": "Giáp sắt",
		"icon": "res://assets/item_iron_armor.png",
		"color": Color("aeb9c9"),
	},
	"spike_trap": {
		"name": "Bẫy chông",
		"icon": "res://assets/item_spike_trap.png",
		"color": Color("a67442"),
	},
	"bow": {
		"name": "Cung săn",
		"icon": "res://assets/item_bow.png",
		"color": Color("b87b44"),
	},
	"arrow": {
		"name": "Mũi tên",
		"icon": "res://assets/item_arrow.png",
		"color": Color("d9dde8"),
	},
	"wool_coat": {
		"name": "Áo lông cừu",
		"icon": "res://assets/item_wool_coat.png",
		"color": Color("ede9f0"),
	},
	"furnace": {
		"name": "Lò nung đá",
		"icon": "res://assets/item_furnace.png",
		"color": Color("7d808f"),
	},
	"beehive": {
		"name": "Tổ ong gỗ",
		"icon": "res://assets/item_beehive.png",
		"color": Color("e09f3e"),
	},
	"spear": {
		"name": "Giáo đá",
		"icon": "res://assets/item_spear.png",
		"color": Color("d8d8e0"),
	},
	"torch": {
		"name": "Đuốc",
		"icon": "res://assets/item_torch.png",
		"color": Color("f59634"),
	},
	"campfire": {
		"name": "Lửa trại",
		"icon": "res://assets/item_campfire.png",
		"color": Color("f59634"),
	},
	"beacon": {
		"name": "Tín hiệu lửa",
		"icon": "res://assets/item_beacon.png",
		"color": Color("ffd45e"),
	},
	"coin": {
		"name": "Xu",
		"icon": "res://assets/item_coin.png",
		"color": Color("ffd966"),
	},
	"gun": {
		"name": "Súng (V đổi súng)",
		"icon": "res://assets/item_pistol.png",
		"color": Color("9aa5b8"),
	},
	"pistol": {
		"name": "Súng lục M1911",
		"icon": "res://assets/item_pistol.png",
		"color": Color("9aa5b8"),
	},
	"smg": {
		"name": "Tiểu liên Uzi",
		"icon": "res://assets/item_smg.png",
		"color": Color("8b94a6"),
	},
	"shotgun": {
		"name": "Súng săn Pump",
		"icon": "res://assets/item_shotgun.png",
		"color": Color("a07040"),
	},
	"rifle": {
		"name": "Súng trường AK",
		"icon": "res://assets/item_rifle.png",
		"color": Color("8a6a44"),
	},
	"sniper": {
		"name": "Súng bắn tỉa Kar98",
		"icon": "res://assets/item_sniper.png",
		"color": Color("6e7a52"),
	},
	"ammo_pistol": {
		"name": "Đạn súng lục",
		"icon": "res://assets/item_ammo_pistol.png",
		"color": Color("d9a441"),
	},
	"ammo_shell": {
		"name": "Đạn ghém",
		"icon": "res://assets/item_ammo_shell.png",
		"color": Color("d9483b"),
	},
	"ammo_rifle": {
		"name": "Đạn trường",
		"icon": "res://assets/item_ammo_rifle.png",
		"color": Color("c9a85a"),
	},
}

## Thứ tự hiển thị trên hotbar (tài nguyên · công cụ/vũ khí · khối xây dựng như Minecraft)
const HOTBAR := ["wood", "stone", "berry", "cooked_fish", "axe", "pickaxe", "spear", "iron_sword", "war_hammer", "bow", "fishing_rod", "gun", "torch", "wood_floor", "house_wall", "door", "wall", "fence_gate", "farm", "campfire"]

## Thứ tự hiển thị trong bảng chế tạo
const RECIPE_ORDER := [
	"axe", "pickaxe", "spear", "dino_spear", "fishing_rod", "bow", "arrow", "wool_coat", "saddle",
	"furnace", "iron_bar", "iron_axe", "iron_sword", "war_hammer",
	"cooked_fish", "cooked_meat", "mushroom_soup", "warm_meal",
	"campfire", "torch", "torch_post",
	"wood_floor", "house_wall", "door", "bed", "chest", "wall", "fence_gate",
	"farm", "trough", "fish_pond", "beehive", "seed", "veg_seed", "carrot_seed", "boss_horn", "beacon"
]

## Công thức: id -> { cost: {item: số lượng}, desc: mô tả, unique: có phải trang bị không }
const RECIPES := {
	"axe": {
		"cost": {"wood": 3, "stone": 2},
		"desc": "Chặt cây nhanh gấp đôi. Cầm sẵn là tự dùng.",
		"unique": true,
	},
	"pickaxe": {
		"cost": {"wood": 3, "stone": 3},
		"desc": "Đập đá cực nhanh và mở khoá khai thác Quặng sắt.",
		"unique": true,
	},
	"bow": {
		"cost": {"wood": 4, "wool": 2},
		"desc": "Cung săn tầm xa (sát thương 5.5). Bắn bằng Chuột trái, tốn Mũi tên.",
		"unique": true,
	},
	"arrow": {
		"cost": {"wood": 1, "stone": 1},
		"desc": "Một lần vót được 6 mũi tên cho Cung săn.",
		"amount": 6,
	},
	"wool_coat": {
		"cost": {"wool": 3},
		"desc": "Áo choàng lông cừu ấm áp: giảm 50% tốc độ mất ấm ban đêm.",
		"unique": true,
	},
	"furnace": {
		"cost": {"stone": 8},
		"desc": "Lò nung đá: nung Phôi sắt, sưởi ấm và nấu thức ăn mọi lúc.",
		"placeable": true,
	},
	"iron_bar": {
		"cost": {"iron_ore": 1, "wood": 1},
		"desc": "Nung từ Quặng sắt bên Lò nung hoặc Lửa trại.",
		"requires_fire": true,
	},
	"iron_axe": {
		"cost": {"iron_bar": 2, "wood": 2},
		"desc": "Rìu sắt sắc bén: chặt cây chỉ 1-2 nhát!",
		"unique": true,
	},
	"war_hammer": {
		"cost": {"iron_bar": 3, "wood": 2},
		"desc": "Búa chiến hạng nặng: đập văng đối thủ & gây sát thương cận chiến cực lớn!",
		"unique": true,
	},
	"iron_sword": {
		"cost": {"iron_bar": 3, "wood": 1},
		"desc": "Kiếm sắt chiến đấu mạnh nhất (7 sát thương lên Bóng đêm).",
		"unique": true,
	},
	"iron_armor": {
		"cost": {"iron_bar": 4, "wool": 2},
		"desc": "Giáp thép chắc chắn: tự động giảm 40% sát thương từ quái & Boss T-Rex.",
		"unique": true,
	},
	"spike_trap": {
		"cost": {"wood": 3, "iron_bar": 1},
		"desc": "Đặt trước hàng rào: tự đâm Bóng đêm & Boss đi qua (8 sát thương/nhịp, 8 lần).",
		"placeable": true,
	},
	"dino_spear": {
		"cost": {"dino_tooth": 1, "wood": 3},
		"desc": "Giáo răng khủng long cổ đại: cận chiến 6 sát thương, phóng lao xuyên mạnh!",
		"unique": true,
	},
	"saddle": {
		"cost": {"wood": 3, "wool": 2},
		"desc": "Bấm phím R cạnh Khủng long đã thuần (Triceratops / Parasaur) để nhảy lên cưỡi!",
		"unique": true,
	},
	"boss_horn": {
		"cost": {"dino_tooth": 1, "wood": 2},
		"desc": "Thổi tù và triệu hồi Chúa Tể Bạo Chúa T-Rex để săn Bùa Cổ Đại!",
	},
	"beehive": {
		"cost": {"wood": 5, "seed": 1},
		"desc": "Tổ ong gỗ: tự tạo Mật ong (nhanh hơn khi gần bụi hoa / ruộng).",
		"placeable": true,
	},
	"cooked_meat": {
		"cost": {"raw_meat": 1},
		"desc": "Nướng bên lửa/lò: +50 đói, +20 máu, +16 ấm.",
		"requires_fire": true,
	},
	"mushroom_soup": {
		"cost": {"mushroom": 2},
		"desc": "Súp nấm rừng nóng hổi: +44 đói, +24 máu, +18 ấm.",
		"requires_fire": true,
	},
	"carrot_seed": {
		"cost": {"berry": 1, "seed": 1},
		"desc": "Gieo trên Đất trồng ra Cà rốt (dụ Thỏ & Heo rất tốt).",
	},
	"campfire": {
		"cost": {"wood": 5, "stone": 4},
		"desc": "Sưởi ấm ban đêm. Đặt ngay dưới chân.",
		"unique": false,
	},
	"torch": {
		"cost": {"wood": 2, "stone": 1},
		"desc": "Nguồn sáng nhỏ, giữ ấm yếu khi đi đêm.",
		"unique": false,
	},
	"spear": {
		"cost": {"wood": 4, "stone": 3},
		"desc": "Vũ khí chống bóng đêm. Sát thương 4 (rìu chỉ 2).",
		"unique": true,
	},
	"wall": {
		"cost": {"wood": 3},
		"desc": "Chắn bóng đêm, mua thời gian. Đặt ở ô ngay trước mặt.",
		"placeable": true,
	},
	"farm": {
		"cost": {"wood": 2},
		"desc": "Gieo hạt vào để có nguồn lương thực tái tạo. Đặt trước mặt.",
		"placeable": true,
	},
	"seed": {
		"cost": {"berry": 2},
		"desc": "Hai quả mọng đổi một hạt. Gieo xuống đất trồng là mọc.",
	},
	"trough": {
		"cost": {"wood": 4},
		"desc": "Chứa thức ăn dự phòng. Vật nuôi tự tới ăn khi đói.",
		"placeable": true,
	},
	"fishing_rod": {
		"cost": {"wood": 3, "stone": 1},
		"desc": "Cầm và bấm chuột trái / E ở bờ nước để câu cá.",
		"unique": true,
	},
	"wood_floor": {
		"cost": {"wood": 2},
		"desc": "Lát nền nhà gỗ liền mạch. Đặt nhiều ô ghép thành sàn.",
		"placeable": true,
	},
	"house_wall": {
		"cost": {"wood": 3},
		"desc": "Tường nhà gỗ kiên cố ghép khít, chắn bóng đêm.",
		"placeable": true,
	},
	"door": {
		"cost": {"wood": 4},
		"desc": "Cửa nhà đóng/mở bằng E. Chặn bóng đêm khi đóng.",
		"placeable": true,
	},
	"bed": {
		"cost": {"wood": 5},
		"desc": "Đặt trong nhà để ngủ qua đêm đến bình minh (+25 máu).",
		"placeable": true,
	},
	"torch_post": {
		"cost": {"wood": 2, "stone": 1},
		"desc": "Cột đuốc chiếu sáng cố định quanh nhà, không tốn củi.",
		"placeable": true,
	},
	"fence_gate": {
		"cost": {"wood": 3},
		"desc": "Cổng rào chuồng thú tự nối với Hàng rào, đóng/mở bằng chuột phải.",
		"placeable": true,
	},
	"chest": {
		"cost": {"wood": 4},
		"desc": "Rương cất đồ dự trữ trong nhà. Bấm chuột phải / E để mở.",
		"placeable": true,
	},
	"cooked_fish": {
		"cost": {"fish": 1},
		"desc": "Nướng trên Lửa trại: +46 đói, +18 máu, sưởi ấm người.",
		"requires_fire": true,
	},
	"warm_meal": {
		"cost": {"egg": 1, "crop": 1},
		"desc": "Nấu bên Lửa trại: +55 đói, +22 máu, giữ ấm rất tốt.",
		"requires_fire": true,
	},
	"fish_pond": {
		"cost": {"wood": 4, "stone": 4},
		"desc": "Thả cá tươi vào ao để tự sinh sôi thêm cá.",
		"placeable": true,
	},
	"veg_seed": {
		"cost": {"berry": 1, "seed": 1},
		"desc": "Hạt rau xanh, lớn nhanh hơn củ mì trên đất trồng.",
	},
	"beacon": {
		"cost": {"wood": 20, "stone": 12},
		"desc": "Đốt lửa hiệu gọi cứu. Cần sống qua 3 đêm.",
		"unique": true,
		"requires_nights": 3,
	},
}


static func item_name(id: String) -> String:
	return ITEMS.get(id, {}).get("name", id)


static var _proc_icons := {}


static func item_icon(id: String) -> Texture2D:
	var path: String = ITEMS.get(id, {}).get("icon", "")
	if not path.is_empty() and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return _get_procedural_icon(id)


static func _get_procedural_icon(id: String) -> Texture2D:
	if _proc_icons.has(id):
		return _proc_icons[id]
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var dot := func(x: int, y: int, c: Color, w: int = 2, h: int = 2) -> void:
		for dx in w:
			for dy in h:
				if x + dx >= 0 and x + dx < 32 and y + dy >= 0 and y + dy < 32:
					img.set_pixel(x + dx, y + dy, c)
	match id:
		"veg":
			dot.call(12, 14, Color("3c9d4e"), 8, 10)
			dot.call(10, 10, Color("67c962"), 12, 8)
			dot.call(14, 8, Color("93e683"), 4, 4)
		"veg_seed":
			dot.call(10, 14, Color("57a846"), 4, 4)
			dot.call(16, 12, Color("7ed957"), 4, 4)
			dot.call(13, 18, Color("488f3a"), 4, 4)
		"fish":
			dot.call(8, 13, Color("4aa3d8"), 14, 7)
			dot.call(22, 12, Color("3682b3"), 5, 9)
			dot.call(10, 15, Color("d8f0ff"), 3, 2)
			dot.call(11, 14, Color("111b24"), 2, 2)
		"fishing_rod":
			for i in 12:
				dot.call(6 + i, 24 - i, Color("9e6b3b"), 2, 2)
			for i in 10:
				dot.call(18, 12 + i, Color("d8e6f0"), 1, 1)
			dot.call(17, 22, Color("e65c5c"), 3, 3)
		"fish_pond":
			dot.call(4, 6, Color("8a5e36"), 24, 20)
			dot.call(7, 9, Color("3588bd"), 18, 14)
			dot.call(11, 14, Color("f0a04b"), 5, 3)
			dot.call(17, 17, Color("78c8f5"), 4, 2)
		"wood_floor":
			dot.call(4, 4, Color("a37243"), 24, 24)
			dot.call(4, 11, Color("7d532c"), 24, 2)
			dot.call(4, 19, Color("7d532c"), 24, 2)
			dot.call(14, 4, Color("855a32"), 2, 7)
			dot.call(18, 13, Color("855a32"), 2, 6)
		"house_wall":
			dot.call(4, 4, Color("b58250"), 24, 8)
			dot.call(4, 12, Color("8b5d33"), 24, 16)
			dot.call(11, 12, Color("694524"), 2, 16)
			dot.call(20, 12, Color("694524"), 2, 16)
		"door":
			dot.call(7, 4, Color("7c522c"), 18, 24)
			dot.call(9, 6, Color("a67446"), 14, 20)
			dot.call(19, 15, Color("ffd166"), 3, 3)
		"bed":
			dot.call(5, 8, Color("6e4927"), 22, 18)
			dot.call(7, 10, Color("f0ebe1"), 18, 5)
			dot.call(7, 15, Color("c94a4a"), 18, 9)
		"torch_post":
			dot.call(14, 12, Color("8c5d32"), 4, 16)
			dot.call(12, 6, Color("f59634"), 8, 7)
			dot.call(14, 8, Color("ffe066"), 4, 4)
		"fence_gate":
			dot.call(4, 8, Color("7c522c"), 4, 18)
			dot.call(24, 8, Color("7c522c"), 4, 18)
			dot.call(8, 12, Color("a87746"), 16, 4)
			dot.call(8, 19, Color("a87746"), 16, 4)
			dot.call(14, 15, Color("ffd166"), 4, 4)
		"chest":
			dot.call(5, 8, Color("5c3b1e"), 22, 18)
			dot.call(7, 10, Color("bd8650"), 18, 6)
			dot.call(7, 17, Color("9e6b3b"), 18, 7)
			dot.call(14, 14, Color("ffd166"), 4, 5)
		"cooked_fish":
			dot.call(7, 12, Color("d9722b"), 15, 8)
			dot.call(22, 11, Color("a64d19"), 5, 10)
			dot.call(11, 14, Color("5c280b"), 2, 5)
			dot.call(16, 14, Color("5c280b"), 2, 5)
		"warm_meal":
			dot.call(6, 15, Color("8a5a36"), 20, 9)
			dot.call(8, 12, Color("f5b85c"), 16, 5)
			dot.call(12, 13, Color("fff3d1"), 5, 3)
		_:
			dot.call(10, 10, item_color(id), 12, 12)
	var tex := ImageTexture.create_from_image(img)
	_proc_icons[id] = tex
	return tex


static func item_color(id: String) -> Color:
	return ITEMS.get(id, {}).get("color", Color.WHITE)


## Hàng bán trong Quán Ăn Làng Bồ Câu (tất cả đều kích hoạt hiệu ứng "No lâu" giảm 68% tốc độ tụt đói)
const FOOD_SHOP_STOCK: Array[String] = [
	"bread", "banh_mi", "pho_bowl", "honey_cake", "grilled_platter", "royal_feast",
]

const FOOD_SHOP_PRICE := {
	"bread": 12,
	"banh_mi": 20,
	"pho_bowl": 24,
	"honey_cake": 28,
	"grilled_platter": 32,
	"royal_feast": 55,
}

## Các món ăn được, xếp từ no nhất tới ít nhất. Dùng cho phím Q.
const FOODS := [
	{"id": "royal_feast", "hunger": 100.0, "health": 60.0, "warmth": 50.0, "satiety_sec": 360.0, "name": "Tiệc Hoàng Gia Rạng Đông"},
	{"id": "grilled_platter", "hunger": 80.0, "health": 35.0, "warmth": 20.0, "satiety_sec": 240.0, "name": "Đĩa thịt nướng thảo mộc"},
	{"id": "pho_bowl", "hunger": 60.0, "health": 25.0, "warmth": 30.0, "satiety_sec": 180.0, "name": "Phở bò nóng hổi"},
	{"id": "banh_mi", "hunger": 55.0, "health": 20.0, "warmth": 8.0, "satiety_sec": 150.0, "name": "Bánh mì thịt nướng"},
	{"id": "honey_cake", "hunger": 50.0, "health": 40.0, "warmth": 12.0, "satiety_sec": 210.0, "name": "Bánh mật ong vàng"},
	{"id": "bread", "hunger": 35.0, "health": 10.0, "warmth": 5.0, "satiety_sec": 90.0, "name": "Bánh mì nóng"},
	{"id": "warm_meal", "hunger": 55.0, "health": 22.0, "warmth": 22.0, "name": "Súp nóng"},
	{"id": "cooked_meat", "hunger": 50.0, "health": 20.0, "warmth": 16.0, "name": "Thịt nướng"},
	{"id": "cooked_fish", "hunger": 46.0, "health": 18.0, "warmth": 15.0, "name": "Cá nướng"},
	{"id": "mushroom_soup", "hunger": 44.0, "health": 24.0, "warmth": 18.0, "name": "Súp nấm"},
	{"id": "dino_egg", "hunger": 42.0, "health": 16.0, "warmth": 6.0, "name": "Trứng khủng long"},
	{"id": "honey", "hunger": 38.0, "health": 25.0, "warmth": 10.0, "name": "Mật ong"},
	{"id": "crop", "hunger": 34.0, "health": 7.0, "warmth": 0.0, "name": "Củ mì"},
	{"id": "fish", "hunger": 30.0, "health": 12.0, "warmth": 0.0, "name": "Cá tươi"},
	{"id": "carrot", "hunger": 28.0, "health": 10.0, "warmth": 0.0, "name": "Cà rốt"},
	{"id": "veg", "hunger": 26.0, "health": 14.0, "warmth": 0.0, "name": "Rau xanh"},
	{"id": "banana", "hunger": 26.0, "health": 10.0, "warmth": 0.0, "name": "Chuối rừng"},
	{"id": "coconut", "hunger": 24.0, "health": 10.0, "warmth": 0.0, "name": "Quả dừa"},
	{"id": "milk", "hunger": 22.0, "health": 9.0, "warmth": 4.0, "name": "Sữa dê"},
	{"id": "apple", "hunger": 22.0, "health": 8.0, "warmth": 0.0, "name": "Táo đỏ"},
	{"id": "egg", "hunger": 20.0, "health": 5.0, "warmth": 0.0, "name": "Trứng"},
	{"id": "berry", "hunger": 18.0, "health": 4.0, "warmth": 0.0, "name": "Quả mọng"},
	{"id": "mushroom", "hunger": 14.0, "health": 4.0, "warmth": 0.0, "name": "Nấm rừng"},
	{"id": "fern_shoot", "hunger": 15.0, "health": 5.0, "warmth": 0.0, "name": "Đọt dương xỉ"},
]


## Trả về {hunger, health, name} của món ăn sắp dùng, hoặc {} nếu túi rỗng.
static func best_food(inventory: Dictionary) -> Dictionary:
	for food in FOODS:
		if int(inventory.get(food["id"], 0)) > 0:
			return food
	return {}


## Danh sách công thức theo đúng thứ tự hiển thị.
static func recipe_ids() -> Array:
	var ids: Array = []
	for id in RECIPE_ORDER:
		if RECIPES.has(id):
			ids.append(id)
	for id in RECIPES.keys():
		if not ids.has(id):
			ids.append(id)
	return ids
