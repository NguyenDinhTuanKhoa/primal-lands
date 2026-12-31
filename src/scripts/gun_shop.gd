class_name GunShop
extends StaticBody2D

## Cửa Hàng Súng Đạn ở quảng trường Làng Bồ Câu: mua súng, đạn bằng Xu và bán lại nguyên liệu.

var item_id := "gun_shop"
var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D
var _lantern: PointLight2D


func _ready() -> void:
	add_to_group("landmark")
	add_to_group("gun_shop")
	collision_layer = 1
	collision_mask = 0
	z_index = 0

	if not GameState.low_spec:
		VFX.add_drop_shadow(self, Vector2(104, 22), Vector2(0, 4))

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/gun_shop.png")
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
	lbl.text = "🔫 Cửa Hàng Súng Đạn"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-90, -112)
	lbl.custom_minimum_size = Vector2(180, 0)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color("ffb347"))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.z_index = 10
	add_child(lbl)

	if ResourceLoader.exists("res://assets/light_soft.png"):
		_lantern = PointLight2D.new()
		_lantern.texture = load("res://assets/light_soft.png")
		_lantern.color = Color(1.0, 0.80, 0.45)
		_lantern.texture_scale = 1.45
		_lantern.position = Vector2(-20, -32)
		_lantern.energy = 0.35
		add_child(_lantern)


func _process(_delta: float) -> void:
	if _lantern:
		_lantern.enabled = not GameState.low_spec
		_lantern.energy = 0.92 if TimeManager.is_night else 0.25


func get_prompt() -> String:
	return "E — Vào Cửa Hàng Súng Đạn  ·  Mua súng, đạn bằng Xu & bán nguyên liệu"


func set_highlight(on: bool) -> void:
	if _sprite:
		_sprite.modulate = Color(1.15, 1.12, 1.02) if on else Color.WHITE


func interact(_player: Node2D) -> void:
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_shop_bell(), global_position, 1.0, -4.0)
	EventBus.request_open_shop.emit(self)
