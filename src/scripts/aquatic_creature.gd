class_name AquaticCreature
extends StaticBody2D

## Sinh vật sống dưới mặt nước (Cá Koi, Rùa Biển, Cua Đỏ, Sứa Phát Sáng, Khủng Long Nước Plesiosaur).
## Chỉ bơi trong ô nước (không bao giờ trồi lên cạn), tự vẽ vòng gợn sóng nước và tương tác được từ bờ.

const CONFIGS := {
	"koi_fish": {
		"name": "Cá Chép Koi",
		"speed": 26.0,
		"ripple": Vector2(12, 6),
		"catch_item": "fish",
	},
	"sea_turtle": {
		"name": "Rùa Biển Xanh",
		"speed": 16.0,
		"ripple": Vector2(16, 8),
		"catch_item": "",
	},
	"crab": {
		"name": "Cua Đá Đỏ",
		"speed": 18.0,
		"ripple": Vector2(11, 5),
		"catch_item": "fish",
	},
	"glow_jelly": {
		"name": "Sứa Phát Sáng",
		"speed": 12.0,
		"ripple": Vector2(11, 6),
		"catch_item": "mushroom",
	},
	"plesiosaur": {
		"name": "Khủng Long Nước Plesiosaur",
		"speed": 20.0,
		"ripple": Vector2(24, 10),
		"catch_item": "",
	},
	"mudskipper": {
		"name": "Cá Thòi Lòi Ngập Mặn",
		"speed": 22.0,
		"ripple": Vector2(11, 5),
		"catch_item": "fish",
	},
	"seal": {
		"name": "Hải Cẩu Bắc Cực",
		"speed": 20.0,
		"ripple": Vector2(16, 8),
		"catch_item": "",
	},
	"narwhal": {
		"name": "Cá Voi Kỳ Lân Narwhal",
		"speed": 18.0,
		"ripple": Vector2(22, 9),
		"catch_item": "",
	},
	"otter": {
		"name": "Rái Cá Sông",
		"speed": 25.0,
		"ripple": Vector2(14, 6),
		"catch_item": "",
	},
	"dolphin": {
		"name": "Cá Heo Xanh",
		"speed": 28.0,
		"ripple": Vector2(18, 8),
		"catch_item": "",
	},
	"swan": {
		"name": "Thiên Nga Trắng",
		"speed": 18.0,
		"ripple": Vector2(16, 7),
		"catch_item": "",
	},
	"manta_ray": {
		"name": "Cá Đuối Đại Dương",
		"speed": 22.0,
		"ripple": Vector2(22, 9),
		"catch_item": "",
	},
	"frog": {
		"name": "Ếch Xanh Đầm Lầy",
		"speed": 19.0,
		"ripple": Vector2(10, 5),
		"catch_item": "fish",
	},
}

var item_id := "aquatic"
var species := "koi_fish"
var display_name := "Cá Chép Koi"
var tile_pos := Vector2i.ZERO
var _home_pos := Vector2.ZERO
var _dir := Vector2.LEFT
var _target_dir := Vector2.LEFT
var _turn_t := 1.5
var _swim_t := 0.0
var _call_timer := 0.0
var _speed := 22.0
var _ripple_sz := Vector2(13, 6)
var _fed_cooldown := 0.0
var _sprite: Sprite2D
var _under_shadow: Sprite2D


func setup(p_species: String, p_tile: Vector2i) -> void:
	species = p_species if CONFIGS.has(p_species) else "koi_fish"
	tile_pos = p_tile
	var cfg: Dictionary = CONFIGS[species]
	display_name = String(cfg["name"])
	_speed = float(cfg["speed"])
	_ripple_sz = cfg["ripple"] as Vector2


func _ready() -> void:
	add_to_group("aquatic")
	collision_layer = 2     # cho phép người chơi đứng trên bờ bấm E tương tác mà không cản đường
	collision_mask = 0
	z_index = -2            # nằm ngay trên mặt nước (-3) và dưới thực thể bờ (0)

	var cfg: Dictionary = CONFIGS.get(species, CONFIGS["koi_fish"])
	display_name = String(cfg["name"])
	_speed = float(cfg["speed"])
	_ripple_sz = cfg["ripple"] as Vector2

	# Bóng đáy nước mềm giúp cá, thiên nga, cá đuối, ếch nổi lơ lửng 3D trong làn nước trong
	_under_shadow = Sprite2D.new()
	_under_shadow.name = "WaterDepthShadow"
	_under_shadow.texture = VFX.get_shadow_texture()
	_under_shadow.position = Vector2(3, 6)
	_under_shadow.scale = Vector2(_ripple_sz.x * 1.4 / 64.0, _ripple_sz.y * 1.5 / 32.0)
	_under_shadow.modulate = Color(0.02, 0.10, 0.18, 0.42)
	_under_shadow.z_index = -1
	_under_shadow.show_behind_parent = true
	_under_shadow.visible = not GameState.low_spec
	add_child(_under_shadow)

	_sprite = Sprite2D.new()
	var sheet_path := "res://assets/%s_sheet.png" % species
	if ResourceLoader.exists(sheet_path):
		_sprite.texture = load(sheet_path)
		_sprite.hframes = 4
		_sprite.frame = 0
	else:
		_sprite.texture = load("res://assets/%s.png" % species)
	if species == "plesiosaur":
		_sprite.offset = Vector2(0, -10)
	elif species in ["narwhal", "swan"]:
		_sprite.offset = Vector2(0, -4)
	if not GameState.low_spec:
		_sprite.material = VFX.get_entity_lit_material()
	add_child(_sprite)
	GameState.low_spec_changed.connect(_on_low_spec_changed)

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0 if species in ["plesiosaur", "narwhal"] else 15.0
	shape.shape = circle
	add_child(shape)

	_home_pos = global_position
	var ang := fmod(abs(sin(tile_pos.x * 17.3 + tile_pos.y * 53.1) * 437.5), TAU)
	_dir = Vector2(cos(ang), sin(ang))
	_target_dir = _dir
	_swim_t = ang
	_call_timer = randf_range(4.0, 12.0)


func _orbit_pos(t: float) -> Vector2:
	var hx := fmod(absf(sin(tile_pos.x * 12.9898 + tile_pos.y * 78.233) * 43758.5453), 1.0)
	var hy := fmod(absf(sin(tile_pos.x * 39.346 + tile_pos.y * 11.135) * 24634.6345), 1.0)
	var o := Vector2(95.0 + hx * 55.0, 80.0 + hy * 55.0)
	var w := Vector2(0.30 + hx * 0.16, 0.24 + hy * 0.16)
	var off := Vector2(o.x * sin(w.x * t + hx * TAU), o.y * sin(w.y * t + hy * TAU))
	var wg := get_tree().get_first_node_in_group("world_generation")
	if wg == null or not wg.has_method("is_water_tile") or wg.tilemap_layer == null:
		return _home_pos + off
	for k: float in [1.0, 0.7, 0.45, 0.2]:
		var cand := _home_pos + off * k
		if wg.is_water_tile(wg.tilemap_layer.local_to_map(cand)):
			return cand
	return _home_pos


func _on_low_spec_changed(enabled: bool) -> void:
	if _sprite:
		_sprite.material = null if enabled else VFX.get_entity_lit_material()
	if _under_shadow:
		_under_shadow.visible = not enabled


func _process(delta: float) -> void:
	if _home_pos == Vector2.ZERO:
		_home_pos = global_position
	_fed_cooldown = maxf(0.0, _fed_cooldown - delta)

	# Tối ưu máy yếu: chỉ bơi khi người chơi ở trong tầm nhìn (< 720px)
	var world := get_tree().get_first_node_in_group("world")
	if world:
		var raw_lp: Variant = world.get("local_player")
		if is_instance_valid(raw_lp):
			var lp: Node2D = raw_lp
			if global_position.distance_squared_to(lp.global_position) > 518400.0:
				return

	_swim_t += delta * 4.0
	# Bơi theo quỹ đạo tất định (hàm của đồng hồ chung + ô gốc) -> mọi máy LAN thấy cùng vị trí & hướng
	var now_t := Time.get_unix_time_from_system()
	var p_now := _orbit_pos(now_t)
	var p_next := _orbit_pos(now_t + 0.2)
	global_position = p_now
	var mv := p_next - p_now
	if mv.length_squared() > 0.0001:
		_dir = mv.normalized()

	if _sprite:
		if absf(_dir.x) > 0.12:
			_sprite.flip_h = _dir.x > 0
		_sprite.position.y = sin(_swim_t) * 1.6
		_sprite.rotation = sin(_swim_t * 1.2) * 0.055
		if _sprite.hframes > 1:
			_sprite.frame = int(_swim_t * 1.45) % _sprite.hframes
		if species == "glow_jelly":
			var g := 1.05 + 0.18 * sin(_swim_t * 1.5)
			_sprite.modulate = Color(0.85, g, 1.15, 0.92)

	if GameState.active:
		_call_timer -= delta
		if _call_timer <= 0.0:
			_call_timer = randf_range(6.5, 14.5)
			AudioManager.play_creature_call(species, global_position, randf_range(0.92, 1.08), -5.5)

	if not GameState.low_spec:
		queue_redraw()


func _draw() -> void:
	if GameState.low_spec:
		return
	var pulse := 1.0 + 0.14 * sin(_swim_t * 1.6)
	var col := Color(0.55, 0.95, 1.0, 0.42) if species == "glow_jelly" else Color(0.88, 0.97, 1.0, 0.34)
	draw_arc(Vector2(0, 4), _ripple_sz.x * pulse, 0.0, TAU, 16, col, 1.3)


func get_prompt() -> String:
	match species:
		"plesiosaur":
			if _fed_cooldown > 0.0:
				return "%s đang bơi bình yên" % display_name
			return "E — Cho %s ăn Cá tươi / Quả mọng (nhận Trứng khủng long)" % display_name
		"narwhal":
			if _fed_cooldown > 0.0:
				return "%s đang lượn dưới làn băng" % display_name
			return "E — Cho %s ăn Cá tươi / Quả mọng (nhận Quặng sắt & Ấm áp)" % display_name
		"sea_turtle":
			return "E — Chạm nhẹ %s (chúc phúc biển khơi)" % display_name
		"seal":
			return "E — Vuốt ve %s (hồi máu & ấm áp)" % display_name
		"otter":
			if _fed_cooldown > 0.0:
				return "%s đang bơi lộn nhào vui vẻ" % display_name
			return "E — Chơi đùa với %s (được tặng Cá tươi!)" % display_name
		"dolphin":
			if _fed_cooldown > 0.0:
				return "%s đang rẽ sóng bình yên" % display_name
			return "E — Chạm nhẹ %s (chúc phúc đại dương +12 máu, +10 đói)" % display_name
		"glow_jelly":
			return "E — Thu thập tinh thể %s (+1 Nấm rừng & ấm áp)" % display_name
		_:
			return "E / Cần câu — Bắt %s (+1 Cá tươi)" % display_name


func set_highlight(on: bool) -> void:
	if _sprite:
		_sprite.scale = Vector2(1.12, 1.12) if on else Vector2.ONE


func interact(_player: Node2D) -> void:
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_splash(), global_position, 1.15, -4.0)
	VFX.spawn_burst(get_parent(), global_position, Color(0.60, 0.88, 1.0, 0.9), 7, 80.0, 0.8, 130.0)

	if species == "plesiosaur":
		if _fed_cooldown > 0.0:
			return
		if GameState.remove_item("fish", 1) or GameState.remove_item("berry", 1):
			_fed_cooldown = 35.0
			GameState.add_item("dino_egg", 1)
			VFX.spawn_floating_text(get_parent(), global_position, "+1 Trứng khủng long!", Color("ffd166"))
			GameState.message_requested.emit("Plesiosaur vui vẻ lặn xuống và tặng bạn 1 Trứng khủng long!", Color("8ee88e"))
		else:
			GameState.message_requested.emit("Cần 1 Cá tươi hoặc Quả mọng để cho Plesiosaur ăn.", Color("ffb84d"))
		return

	if species == "narwhal":
		if _fed_cooldown > 0.0:
			return
		if GameState.remove_item("fish", 1) or GameState.remove_item("berry", 1):
			_fed_cooldown = 35.0
			GameState.add_item("iron_ore", 2)
			GameState.warmth = minf(GameState.MAX_WARMTH, GameState.warmth + 15.0)
			GameState.stats_changed.emit()
			VFX.spawn_floating_text(get_parent(), global_position, "+2 Quặng sắt băng!", Color("90e0ef"))
			GameState.message_requested.emit("Cá Voi Kỳ Lân lặn xuống đáy băng và tặng bạn 2 Quặng sắt!", Color("90e0ef"))
		else:
			GameState.message_requested.emit("Cần 1 Cá tươi hoặc Quả mọng để cho Narwhal ăn.", Color("ffb84d"))
		return

	if species == "seal":
		if _fed_cooldown <= 0.0:
			_fed_cooldown = 28.0
			GameState.health = minf(GameState.MAX_HEALTH, GameState.health + 10.0)
			GameState.warmth = minf(GameState.MAX_WARMTH, GameState.warmth + 12.0)
			GameState.stats_changed.emit()
			VFX.spawn_floating_text(get_parent(), global_position, "+10 Máu · +12 Ấm", Color("90e0ef"))
			GameState.message_requested.emit("Hải Cẩu Bắc Cực vỗ vây thích thú! (+10 máu, +12 ấm)", Color("90e0ef"))
		return

	if species == "sea_turtle":
		if _fed_cooldown <= 0.0:
			_fed_cooldown = 30.0
			GameState.health = minf(GameState.MAX_HEALTH, GameState.health + 10.0)
			GameState.stats_changed.emit()
			GameState.message_requested.emit("Rùa Biển Xanh vẫy chân chào bạn! (+10 máu)", Color("8ee88e"))
		return

	if species == "otter":
		if _fed_cooldown <= 0.0:
			_fed_cooldown = 32.0
			GameState.add_item("fish", 1)
			EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal("otter"), global_position, 1.05, -4.0)
			VFX.spawn_floating_text(get_parent(), global_position, "+1 Cá tươi!", Color("78c8f5"))
			GameState.message_requested.emit("Rái Cá Sông lặn xuống bắt tặng bạn 1 con Cá tươi!", Color("8ee88e"))
		return

	if species == "dolphin":
		if _fed_cooldown <= 0.0:
			_fed_cooldown = 30.0
			GameState.health = minf(GameState.MAX_HEALTH, GameState.health + 12.0)
			GameState.hunger = minf(GameState.MAX_HUNGER, GameState.hunger + 10.0)
			GameState.stats_changed.emit()
			EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_animal("dolphin"), global_position, 1.0, -4.0)
			VFX.spawn_floating_text(get_parent(), global_position, "+12 Máu · +10 Đói", Color("78c8f5"))
			GameState.message_requested.emit("Cá Heo Xanh tung mình rẽ sóng chúc phúc cho bạn! (+12 máu, +10 đói)", Color("78c8f5"))
		return

	if species == "glow_jelly":
		GameState.add_item("mushroom", 1)
		GameState.warmth = minf(GameState.MAX_WARMTH, GameState.warmth + 12.0)
		GameState.stats_changed.emit()
		VFX.spawn_floating_text(get_parent(), global_position, "+1 Nấm phát sáng", Color("80ffdb"))
		var wj := get_tree().get_first_node_in_group("world")
		if wj and wj.has_method("notify_depleted"):
			wj.notify_depleted(tile_pos)
		queue_free()
		return

	GameState.add_item("fish", 1)
	VFX.spawn_floating_text(get_parent(), global_position, "+1 Cá tươi", Color("78c8f5"))
	var wf := get_tree().get_first_node_in_group("world")
	if wf and wf.has_method("notify_depleted"):
		wf.notify_depleted(tile_pos)
	queue_free()
