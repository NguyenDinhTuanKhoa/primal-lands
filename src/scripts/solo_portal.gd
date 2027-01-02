class_name SoloPortal
extends StaticBody2D

## Cổng Vào Phòng Đấu Solo 1v1 (5 Mạng) đặt tại quảng trường phía Nam Làng Bồ Câu.

var item_id := "solo_portal"
var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D
var _lantern: PointLight2D
var _pulse_t := 0.0


func _ready() -> void:
	add_to_group("landmark")
	add_to_group("solo_portal")
	collision_layer = 1
	collision_mask = 0
	z_index = 1

	if not GameState.low_spec:
		VFX.add_drop_shadow(self, Vector2(68, 18), Vector2(0, 5))

	_sprite = Sprite2D.new()
	if ResourceLoader.exists("res://assets/solo_portal.png"):
		_sprite.texture = load("res://assets/solo_portal.png")
	else:
		_sprite.texture = load("res://assets/map_portal.png")
	_sprite.offset = Vector2(0, -30)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 3.0)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56, 26)
	shape.shape = rect
	shape.position = Vector2(0, -8)
	add_child(shape)

	var lbl := Label.new()
	lbl.text = "⚔ Phòng Đấu Solo 1v1 (5 Mạng)"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-115, -82)
	lbl.custom_minimum_size = Vector2(230, 0)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("ff8c42"))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.z_index = 10
	add_child(lbl)

	if ResourceLoader.exists("res://assets/light_soft.png"):
		_lantern = PointLight2D.new()
		_lantern.texture = load("res://assets/light_soft.png")
		_lantern.color = Color(1.0, 0.62, 0.30)
		_lantern.texture_scale = 1.6
		_lantern.position = Vector2(0, -30)
		_lantern.energy = 0.45
		add_child(_lantern)


func _process(delta: float) -> void:
	if _lantern:
		_lantern.enabled = not GameState.low_spec
		_lantern.energy = 0.95 if TimeManager.is_night else 0.35
	if GameState.low_spec or not _sprite:
		return
	_pulse_t += delta * 3.0
	var g := 1.0 + 0.06 * sin(_pulse_t)
	_sprite.modulate = Color(g, 1.0, 1.0)


func get_prompt() -> String:
	return "E / Chuột phải — Vào Phòng Đấu Solo 1v1  ·  Đủ Súng & Búa Chiến · 5 Mạng · Có chỗ núp"


func set_highlight(on: bool) -> void:
	if _sprite:
		_sprite.scale = Vector2(1.06, 1.06) if on else Vector2.ONE


func interact(_player: Node2D) -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("enter_solo_arena"):
		world.enter_solo_arena()
