class_name FoodShop
extends StaticBody2D

## Quán Ăn Làng Bồ Câu: bán 6 món đặc sản giúp kích hoạt hiệu ứng "No lâu"
## (giảm 68% tốc độ tụt đói — ăn xong lâu đói hơn gấp 3 lần!) & thu mua nguyên liệu lấy Xu.

var item_id := "food_shop"
var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D
var _lantern: PointLight2D
var _smoke: CPUParticles2D


func _ready() -> void:
	add_to_group("landmark")
	add_to_group("food_shop")
	collision_layer = 1
	collision_mask = 0
	z_index = 0

	if not GameState.low_spec:
		VFX.add_drop_shadow(self, Vector2(104, 22), Vector2(0, 4))

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/food_shop.png")
	_sprite.offset = Vector2(0, -44)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 3.0)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(92, 40)
	shape.shape = rect
	shape.position = Vector2(0, -16)
	add_child(shape)

	var lbl := Label.new()
	lbl.text = "🍜 Quán Ăn Làng Bồ Câu"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-96, -112)
	lbl.custom_minimum_size = Vector2(192, 0)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color("ffd166"))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.z_index = 10
	add_child(lbl)

	if ResourceLoader.exists("res://assets/light_soft.png"):
		_lantern = PointLight2D.new()
		_lantern.texture = load("res://assets/light_soft.png")
		_lantern.color = Color(1.0, 0.82, 0.48)
		_lantern.texture_scale = 1.50
		_lantern.position = Vector2(-30, -34)
		_lantern.energy = 0.35
		add_child(_lantern)

	# Khói bếp ấm áp bay từ ống khói trên mái quán
	_smoke = CPUParticles2D.new()
	_smoke.texture = VFX.get_pixel_texture()
	_smoke.position = Vector2(28, -82)
	_smoke.z_index = 8
	_smoke.amount = 10
	_smoke.lifetime = 2.4
	_smoke.direction = Vector2(0.4, -1.0).normalized()
	_smoke.spread = 22.0
	_smoke.gravity = Vector2(5, -6)
	_smoke.initial_velocity_min = 12.0
	_smoke.initial_velocity_max = 22.0
	_smoke.scale_amount_min = 1.2
	_smoke.scale_amount_max = 2.4
	_smoke.color = Color(0.95, 0.92, 0.86, 0.38)
	_smoke.emitting = not GameState.low_spec
	add_child(_smoke)


func _process(_delta: float) -> void:
	if _lantern:
		_lantern.enabled = not GameState.low_spec
		_lantern.energy = 0.95 if TimeManager.is_night else 0.28
	if _smoke:
		_smoke.emitting = not GameState.low_spec


func get_prompt() -> String:
	return "E — Vào Quán Ăn Làng Bồ Câu  ·  Mua đồ ăn 'No lâu' (giảm 68% đói)"


func set_highlight(on: bool) -> void:
	if _sprite:
		_sprite.modulate = Color(1.15, 1.12, 1.02) if on else Color.WHITE


func interact(_player: Node2D) -> void:
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_shop_bell(), global_position, 1.08, -4.0)
	EventBus.request_open_food_shop.emit(self)
