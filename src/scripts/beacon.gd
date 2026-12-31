extends Node2D

## Tín hiệu lửa — mục tiêu cuối. Đặt xuống là kích hoạt màn kết.

var tile_pos := Vector2i.ZERO
var _light: PointLight2D
var _sprite: Sprite2D


func _ready() -> void:
	z_index = 3

	VFX.add_drop_shadow(self, Vector2(56, 20), Vector2(0, 4))

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/beacon.png")
	_sprite.offset = Vector2(0, -48)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 2.0)

	_light = PointLight2D.new()
	_light.texture = load("res://assets/light_soft.png")
	_light.color = Color(1.0, 0.78, 0.42)
	_light.energy = 0.0
	_light.texture_scale = 5.0
	_light.position = Vector2(0, -40)
	add_child(_light)

	EventBus.play_sfx_2d.emit(load("res://assets/sfx_craft.wav"), global_position, 0.7, 0.0)

	# lửa bùng lên rồi giữ sáng
	var tw := create_tween()
	tw.tween_property(_light, "energy", 2.2, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_sprite, "scale", Vector2(1.12, 1.12), 1.4)
	tw.tween_property(_sprite, "scale", Vector2(1.0, 1.0), 0.6)

	# rung nhẹ để thấy lửa "sống"
	var pulse := create_tween().set_loops()
	pulse.tween_property(_light, "energy", 2.5, 0.35).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_light, "energy", 2.0, 0.45).set_trans(Tween.TRANS_SINE)

	await get_tree().create_timer(2.6).timeout
	if GameState.active:
		GameState.win()
