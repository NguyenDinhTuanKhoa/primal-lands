class_name MapPortal
extends StaticBody2D

## Cổng Đá Dịch Chuyển nối Làng Bồ Câu với các Map nhỏ (Map Rừng, Map Mỏ, Kỷ Khủng Long, Đảo Tàn Tích).

var item_id := "portal"
var target_zone := "pigeon_village"
var portal_label := "⛩ Cổng Dịch Chuyển"
var tile_pos := Vector2i.ZERO

var _sprite: Sprite2D
var _title_lbl: Label
var _pulse_t := 0.0


func _ready() -> void:
	add_to_group("portal")
	add_to_group("landmark")
	collision_layer = 1
	collision_mask = 0
	z_index = 1

	if not GameState.low_spec:
		VFX.add_drop_shadow(self, Vector2(54, 16), Vector2(0, 6))

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/map_portal.png")
	_sprite.offset = Vector2(0, -24)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 3.0)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(46, 26)
	shape.shape = rect
	add_child(shape)

	_title_lbl = Label.new()
	_title_lbl.text = portal_label
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.position = Vector2(-95, -72)
	_title_lbl.custom_minimum_size = Vector2(190, 0)
	_title_lbl.add_theme_font_size_override("font_size", 12)
	_title_lbl.add_theme_color_override("font_color", ZoneDB.zone_color(target_zone))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_title_lbl.add_theme_constant_override("outline_size", 4)
	_title_lbl.z_index = 10
	add_child(_title_lbl)


func setup(p_tile: Vector2i, p_target: String, p_label: String) -> void:
	tile_pos = p_tile
	target_zone = p_target
	portal_label = p_label
	if _title_lbl:
		_title_lbl.text = portal_label
		_title_lbl.add_theme_color_override("font_color", ZoneDB.zone_color(target_zone))


func _process(delta: float) -> void:
	if GameState.low_spec or not _sprite:
		return
	_pulse_t += delta * 2.6
	var glow := 1.0 + 0.08 * sin(_pulse_t)
	_sprite.modulate = Color(glow, glow, 1.0 + 0.12 * sin(_pulse_t))


func get_prompt() -> String:
	return "E / Chuột phải — Qua %s  (hoặc bấm G mở Bản đồ Thế giới)" % ZoneDB.zone_name(target_zone)


func set_highlight(on: bool) -> void:
	if _sprite:
		_sprite.scale = Vector2(1.06, 1.06) if on else Vector2.ONE


func interact(player: Node2D) -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("teleport_player_to_zone"):
		world.teleport_player_to_zone(player, target_zone)
