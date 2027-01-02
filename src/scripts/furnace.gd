class_name Furnace
extends StaticBody2D

## Lò nung đá: nung Quặng sắt thành Phôi sắt, đồng thời toả nhiệt ấm & mở khoá nấu ăn quanh lò.

const TILE := 64.0
const WARMTH_RADIUS := 155.0

var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D
var _sun_shadow: Sprite2D
var _light: PointLight2D
var _embers: CPUParticles2D
var _smoke: CPUParticles2D
var _tex_idle: Texture2D
var _tex_lit: Texture2D
var _lit_timer := 0.0
var _t := 0.0


func _ready() -> void:
	add_to_group("structure")
	add_to_group("furnace")
	add_to_group("fire")
	collision_layer = 8
	collision_mask = 0
	_tex_idle = load("res://assets/furnace.png")
	_tex_lit = load("res://assets/furnace_lit.png")
	_build_visual()
	_build_collision()


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(50, 16), Vector2(0, 4))
	_sprite = Sprite2D.new()
	_sprite.texture = _tex_lit
	_sprite.offset = Vector2(0, -14)
	add_child(_sprite)
	_sun_shadow = VFX.attach_sun_shadow(self, _sprite, 2.0)

	_smoke = CPUParticles2D.new()
	_smoke.name = "FurnaceSmoke"
	_smoke.texture = VFX.get_pixel_texture()
	_smoke.position = Vector2(0, -38)
	_smoke.z_index = 6
	_smoke.amount = 8
	_smoke.lifetime = 2.0
	_smoke.direction = Vector2(0.32, -1.0).normalized()
	_smoke.spread = 18.0
	_smoke.gravity = Vector2(6, -12)
	_smoke.initial_velocity_min = 12.0
	_smoke.initial_velocity_max = 22.0
	_smoke.scale_amount_min = 1.1
	_smoke.scale_amount_max = 2.1
	_smoke.color = Color(0.76, 0.74, 0.72, 0.28)
	add_child(_smoke)

	_light = PointLight2D.new()
	_light.texture = load("res://assets/light_soft.png")
	_light.color = Color(1.0, 0.68, 0.35)
	_light.energy = 0.95
	_light.texture_scale = (WARMTH_RADIUS * 2.0) / 256.0
	_light.position = Vector2(0, -12)
	add_child(_light)

	_embers = CPUParticles2D.new()
	_embers.texture = VFX.get_pixel_texture()
	_embers.position = Vector2(0, -34)
	_embers.z_index = 5
	_embers.amount = 6
	_embers.lifetime = 0.85
	_embers.direction = Vector2(0, -1)
	_embers.spread = 25.0
	_embers.gravity = Vector2(0, -22)
	_embers.initial_velocity_min = 10.0
	_embers.initial_velocity_max = 22.0
	_embers.scale_amount_min = 0.55
	_embers.scale_amount_max = 0.95
	_embers.color = Color(0.85, 0.82, 0.78, 0.55)
	add_child(_embers)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 14.0, TILE - 16.0)
	shape.shape = rect
	add_child(shape)


func _process(delta: float) -> void:
	_lit_timer = maxf(0.0, _lit_timer - delta)
	var active_glow := _lit_timer > 0.0 or TimeManager.is_night
	if _sprite:
		var want_tex := _tex_lit if active_glow else _tex_idle
		if _sprite.texture != want_tex:
			_sprite.texture = want_tex
			VFX.sync_sun_shadow(_sun_shadow, _sprite)
	if _embers:
		_embers.emitting = active_glow and not GameState.low_spec
	if _smoke:
		_smoke.emitting = active_glow and not GameState.low_spec
	if _light:
		_light.enabled = active_glow
		if active_glow:
			_t += delta
			var base := 1.15 if _lit_timer > 0.0 else 0.85
			_light.energy = base * (1.0 + sin(_t * 8.0) * 0.05)


func get_net_state() -> Dictionary:
	return {"lit": _lit_timer}


func apply_net_state(state: Dictionary) -> void:
	if state.has("lit"):
		_lit_timer = float(state["lit"])
		if _lit_timer > 0.0:
			VFX.spawn_burst(get_parent(), global_position + Vector2(0, -18), Color("ff9f38"), 8, 80.0, 0.85, 120.0)


func get_warmth_radius() -> float:
	return WARMTH_RADIUS


func get_prompt() -> String:
	if GameState.count("iron_ore") > 0 and GameState.count("wood") > 0:
		return "E / Chuột phải — Nung 1 Phôi sắt (1 Quặng sắt + 1 Gỗ)"
	return "Lò nung đá (cần 1 Quặng sắt + 1 Gỗ để nung · mở C để nấu ăn)"


func interact(_player: Node2D) -> void:
	if GameState.count("iron_ore") > 0 and GameState.count("wood") > 0:
		GameState.remove_item("iron_ore", 1)
		GameState.remove_item("wood", 1)
		GameState.add_item("iron_bar", 1)
		_lit_timer = 15.0
		var _w := get_tree().get_first_node_in_group("world")
		if _w and _w.has_method("sync_structure_state"):
			_w.sync_structure_state(tile_pos, get_net_state())
		VFX.spawn_burst(get_parent(), global_position + Vector2(0, -18), Color("ff9f38"), 8, 80.0, 0.85, 120.0)
		VFX.spawn_floating_text(get_parent(), global_position, "+1 Phôi sắt", Color("dce2f2"))
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_sizzle(), global_position, 0.9, -2.0)
	else:
		GameState.message_requested.emit("Cần 1 Quặng sắt + 1 Gỗ để nung Phôi sắt (hoặc bấm C để nấu ăn).", Color("ffb84d"))


func get_save_data() -> Dictionary:
	return {
		"type": "furnace",
		"x": global_position.x,
		"y": global_position.y,
		"tile": [tile_pos.x, tile_pos.y],
	}


func restore(_data: Dictionary) -> void:
	pass
