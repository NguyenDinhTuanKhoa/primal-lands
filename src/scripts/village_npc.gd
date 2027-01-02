class_name VillageNPC
extends StaticBody2D

## Nhân vật NPC sống động tại Làng Bồ Câu & các vùng đất:
## - Mỗi NPC có sprite sheet RIÊNG (npc_elder/gunsmith/ranger/miner/arctic) — không
##   dùng chung sprite 5 nhân vật người chơi chọn lúc vào đảo
## - Shader viền nắng 3D & bóng đổ mặt trời cho đồng bộ ánh sáng
## - Nhịp thở tự nhiên, tự quay mặt nhìn người chơi khi lại gần, trò chuyện & tặng quà hỗ trợ
## - Dùng collision_layer = 2 (không cản đường đi, vẫn bấm E tương tác mượt mà)

const RECOLOR_SHADER := preload("res://shaders/player_recolor.gdshader")

const NPC_CONFIGS := {
	"gunsmith": {
		"name": "Ông Ba Thiện Xạ",
		"role": "Chủ tiệm súng",
		"texture": "res://assets/npc_gunsmith.png",
		"hair": "d8e2ec",
		"shirt": "2b2f38",
		"pants": "69462b",
		"opens_shop": true,
		"lines": [
			"Chào cháu! Súng AK, Shotgun hay Kar98 đều có sẵn, nạp đầy đạn trước khi đi săn T-Rex nhé!",
			"Đem gỗ, đá, quặng sắt tới bán lấy Xu rồi sắm khẩu súng ưng ý nhất nào!",
		],
	},
	"elder": {
		"name": "Cụ Hải Rạng Đông",
		"role": "Trưởng Làng",
		"texture": "res://assets/npc_elder.png",
		"hair": "d8e2ec",
		"shirt": "8042c7",
		"pants": "2a2d34",
		"gift_item": "berry",
		"gift_qty": 3,
		"lines": [
			"Chào mừng về Làng Bồ Câu! Hãy dựng Lửa trại trước khi đêm xuống và thuần hóa Chó Phú Quốc hay Trâu Nước phụ giúp nhé.",
			"Ngoài 7 vùng đất rộng lớn còn có Voi Rừng, Hổ Đông Dương, Báo Tuyết và cả Khủng Long cổ đại đấy!",
		],
	},
	"ranger_npc": {
		"name": "Kiểm Lâm Thảo Linh",
		"role": "Thuần thú",
		"texture": "res://assets/npc_ranger.png",
		"hair": "6b3e26",
		"shirt": "2ea852",
		"pants": "365c3a",
		"gift_item": "fern_shoot",
		"gift_qty": 2,
		"lines": [
			"Cầm quả mọng hoặc mầm dương xỉ rồi bấm E để thuần thú! Chế Yên cưỡi (C) là cưỡi được cả Ngựa, Trâu, Voi, Hổ lẫn Đà Điểu!",
			"Thử ra bờ hồ ngắm Thiên Nga Trắng, Rái Cá và Ếch Xanh xem, sinh động như thật luôn!",
		],
	},
	"miner": {
		"name": "Chú Năm Thợ Mỏ",
		"role": "Khai khoáng",
		"texture": "res://assets/npc_miner.png",
		"hair": "22242c",
		"shirt": "f09b28",
		"pants": "2b508a",
		"gift_item": "torch",
		"gift_qty": 1,
		"lines": [
			"Muốn đập Quặng Sắt ở Hầm Mỏ nhớ chế Cuốc chim (C) nhé, nung trong Lò nung ra Phôi sắt làm giáp cực cứng!",
			"Cẩn thận Dơi hang đá trong góc tối, cầm Đuốc theo cho sáng và ấm!",
		],
	},
	"arctic_guide": {
		"name": "Bắc Phong",
		"role": "Thợ săn tuyết",
		"texture": "res://assets/npc_arctic.png",
		"hair": "e8c24a",
		"shirt": "1c75fd",
		"pants": "2b508a",
		"gift_item": "warm_meal",
		"gift_qty": 1,
		"lines": [
			"Kỷ Băng Hà lạnh buốt cả ban ngày! Nhớ mặc Áo lông cừu và mang theo Súp nóng hoặc Lửa trại!",
			"Báo Tuyết và Tuần Lộc ở đây chạy trên tuyết nhanh như gió — thuần hóa để cưỡi cực đã!",
		],
	},
}

var npc_id := "elder"
var tile_pos := Vector2i.ZERO
var display_name := "Cụ Hải Rạng Đông"

var _sprite: Sprite2D
var _sun_shadow: Sprite2D
var _recolor_mat: ShaderMaterial
var _name_label: Label
var _idle_t := 0.0
var _line_idx := 0
var _last_gift_day := -1
var _light_sync_t := 0.0


func setup(p_id: String, p_tile: Vector2i) -> void:
	npc_id = p_id if NPC_CONFIGS.has(p_id) else "elder"
	tile_pos = p_tile


func _ready() -> void:
	add_to_group("village_npc")
	collision_layer = 2   # không cản bước chân nhân vật & thú, nhưng InteractArea (mask 31) bắt được
	collision_mask = 0
	z_index = 0

	var cfg: Dictionary = NPC_CONFIGS.get(npc_id, NPC_CONFIGS["elder"])
	display_name = String(cfg["name"])

	VFX.add_drop_shadow(self, Vector2(24, 11), Vector2(0, 2))

	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	var tex_path := String(cfg.get("texture", "res://assets/npc_elder.png"))
	if ResourceLoader.exists(tex_path):
		_sprite.texture = load(tex_path) as Texture2D
	_sprite.hframes = 6
	_sprite.vframes = 6
	_sprite.frame = 0
	_sprite.offset = Vector2(0, -14)
	_recolor_mat = ShaderMaterial.new()
	_recolor_mat.shader = RECOLOR_SHADER
	_recolor_mat.set_shader_parameter("hair_color", Color(String(cfg["hair"])))
	_recolor_mat.set_shader_parameter("shirt_color", Color(String(cfg["shirt"])))
	_recolor_mat.set_shader_parameter("pants_color", Color(String(cfg["pants"])))
	_sprite.material = _recolor_mat
	add_child(_sprite)

	_sun_shadow = VFX.attach_sun_shadow(self, _sprite, 2.0)

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14.0
	shape.shape = circle
	shape.position = Vector2(0, -6)
	add_child(shape)

	_name_label = Label.new()
	_name_label.text = "%s" % display_name
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-68, -46)
	_name_label.size = Vector2(136, 18)
	_name_label.add_theme_font_size_override("font_size", 10)
	_name_label.add_theme_color_override("font_color", Color("ffe8a3"))
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.90))
	_name_label.add_theme_constant_override("outline_size", 3)
	add_child(_name_label)

	_idle_t = randf() * TAU


func _process(delta: float) -> void:
	_idle_t += delta
	if _sprite:
		# Nhịp thở tự nhiên nhẹ nhàng
		if not GameState.low_spec:
			var b := sin(_idle_t * 2.1)
			_sprite.scale = Vector2(1.0 - b * 0.012, 1.0 + b * 0.018)
		# Tự quay mặt nhìn người chơi khi tới gần
		var world := get_tree().get_first_node_in_group("world")
		if world:
			var lp: Node2D = world.get("local_player")
			if is_instance_valid(lp) and lp.global_position.distance_squared_to(global_position) < 125.0 * 125.0:
				var diff := lp.global_position - global_position
				if absf(diff.x) > absf(diff.y) * 1.15:
					_sprite.frame = 6
					_sprite.flip_h = diff.x < 0.0
				elif diff.y < -12.0:
					_sprite.frame = 12
					_sprite.flip_h = false
				else:
					_sprite.frame = 0
					_sprite.flip_h = false
		if _sun_shadow:
			VFX.sync_sun_shadow(_sun_shadow, _sprite)

	_light_sync_t -= delta
	if _light_sync_t <= 0.0 and _recolor_mat:
		_light_sync_t = 0.16
		var linfo := TimeManager.get_sun_lighting_info()
		_recolor_mat.set_shader_parameter("sun_dir", linfo["sun_dir"])
		_recolor_mat.set_shader_parameter("sun_warmth", float(linfo["sun_warmth"]))
		_recolor_mat.set_shader_parameter("night_strength", TimeManager.get_night_strength())
		_recolor_mat.set_shader_parameter("wetness", 1.0 if (GameState.is_raining and not GameState.in_cold_biome) else 0.0)
		_recolor_mat.set_shader_parameter("enable_rim", 0.0 if GameState.low_spec else 1.0)


func get_prompt() -> String:
	var cfg: Dictionary = NPC_CONFIGS.get(npc_id, NPC_CONFIGS["elder"])
	if bool(cfg.get("opens_shop", false)):
		return "E — Nói chuyện & Mua Súng (%s)" % display_name
	return "E — Trò chuyện với %s" % display_name


func interact(_by_player: Node2D) -> void:
	var cfg: Dictionary = NPC_CONFIGS.get(npc_id, NPC_CONFIGS["elder"])
	var lines: Array = cfg.get("lines", [])
	if not lines.is_empty():
		var msg := "%s: \"%s\"" % [display_name, String(lines[_line_idx % lines.size()])]
		_line_idx += 1
		GameState.message_requested.emit(msg, Color("ffe8a3"))

	if bool(cfg.get("opens_shop", false)):
		var shop := get_tree().get_first_node_in_group("gun_shop")
		EventBus.request_open_shop.emit(shop if shop else self)
		return

	var g_item := String(cfg.get("gift_item", ""))
	var g_qty := int(cfg.get("gift_qty", 0))
	if g_item != "" and g_qty > 0 and _last_gift_day != TimeManager.day:
		_last_gift_day = TimeManager.day
		GameState.add_item(g_item, g_qty)
		VFX.spawn_floating_text(get_parent(), global_position + Vector2(0, -30), "+%d %s" % [g_qty, ItemDB.item_name(g_item)], Color("8ee88e"))
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_coin(), global_position, 1.05, -6.0)
