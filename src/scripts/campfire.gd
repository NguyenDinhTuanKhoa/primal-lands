extends Node2D

## Lửa trại: nguồn sáng + vùng sưởi ấm. Có nhiên liệu, cháy hết thì tắt.

const FUEL_TIME := 300.0        # 5 phút
const FUEL_PER_WOOD := 90.0     # mỗi củi thêm 90 giây
const WARMTH_RADIUS := 190.0    # bán kính sưởi ấm (ánh sáng khớp theo hằng số này)

var fuel := FUEL_TIME
var tile_pos := Vector2i.ZERO
var _light: PointLight2D
var _sprite: Sprite2D
var _ground_glow: Sprite2D
var _audio: AudioStreamPlayer2D
var _embers: CPUParticles2D
var _smoke: CPUParticles2D
var _flicker_t := 0.0
var _dead := false
var _warned_low := false


func _ready() -> void:
	add_to_group("fire")
	add_to_group("interactable")
	z_index = 2

	VFX.add_drop_shadow(self, Vector2(44, 18), Vector2(0, 3))

	# Quầng sáng ấm hắt trực tiếp xuống nền đất quanh đống lửa
	_ground_glow = Sprite2D.new()
	_ground_glow.name = "GroundGlow"
	_ground_glow.texture = load("res://assets/light_soft.png")
	_ground_glow.scale = Vector2(0.75, 0.42)
	_ground_glow.position = Vector2(0, 4)
	_ground_glow.z_index = -1
	_ground_glow.modulate = Color(1.0, 0.56, 0.18, 0.24)
	add_child(_ground_glow)

	_sprite = Sprite2D.new()
	_sprite.name = "FireSprite"
	_sprite.texture = load("res://assets/campfire.png")
	_sprite.offset = Vector2(0, -18)
	add_child(_sprite)

	_smoke = CPUParticles2D.new()
	_smoke.name = "CampfireSmoke"
	_smoke.texture = VFX.get_pixel_texture()
	_smoke.position = Vector2(0, -26)
	_smoke.z_index = 5
	_smoke.amount = 10
	_smoke.lifetime = 2.2
	_smoke.direction = Vector2(0.28, -1.0).normalized()
	_smoke.spread = 20.0
	_smoke.gravity = Vector2(5, -10)
	_smoke.initial_velocity_min = 12.0
	_smoke.initial_velocity_max = 22.0
	_smoke.scale_amount_min = 1.15
	_smoke.scale_amount_max = 2.3
	_smoke.color = Color(0.82, 0.78, 0.74, 0.26)
	add_child(_smoke)

	_embers = CPUParticles2D.new()
	_embers.name = "Embers"
	_embers.texture = VFX.get_pixel_texture()
	_embers.position = Vector2(0, -14)
	_embers.z_index = 4
	_embers.amount = 10
	_embers.lifetime = 0.9
	_embers.direction = Vector2(0, -1)
	_embers.spread = 35.0
	_embers.gravity = Vector2(0, -28)
	_embers.initial_velocity_min = 12.0
	_embers.initial_velocity_max = 28.0
	_embers.scale_amount_min = 0.55
	_embers.scale_amount_max = 1.05
	_embers.color = Color(1.0, 0.72, 0.25, 0.85)
	add_child(_embers)

	_light = PointLight2D.new()
	_light.name = "FireLight"
	_light.texture = load("res://assets/light_soft.png")
	_light.color = Color(1.0, 0.72, 0.38)
	_light.energy = 1.25
	# khớp chính xác: texture 256px -> đường kính = 2 * WARMTH_RADIUS
	_light.texture_scale = (WARMTH_RADIUS * 2.0) / 256.0
	_light.position = Vector2(0, -22)
	add_child(_light)

	_audio = AudioStreamPlayer2D.new()
	var stream := load("res://assets/sfx_fire_loop.wav") as AudioStreamWAV
	if stream:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = stream.data.size() / 2   # mono 16-bit
	_audio.stream = stream
	_audio.volume_db = -14.0
	_audio.max_distance = 500.0
	_audio.autoplay = true
	add_child(_audio)


func _process(delta: float) -> void:
	if _dead:
		return

	fuel -= delta
	if fuel <= 0.0:
		_extinguish()
		return

	if _embers:
		_embers.emitting = not GameState.low_spec
	if _smoke:
		_smoke.emitting = not GameState.low_spec
	_flicker_t += delta
	var f := 1.0 + sin(_flicker_t * 11.0) * 0.07 + sin(_flicker_t * 23.7) * 0.04
	_light.energy = 1.25 * f
	if _ground_glow:
		_ground_glow.visible = not GameState.low_spec
		var base_a := 0.34 if TimeManager.is_night else 0.16
		_ground_glow.modulate.a = base_a * f
	if _sprite:
		_sprite.scale = Vector2(1.0 + sin(_flicker_t * 9.5) * 0.025, 1.0 + cos(_flicker_t * 12.0) * 0.035)

	# cảnh báo khi sắp hết nhiên liệu
	if fuel <= 60.0 and not _warned_low:
		_warned_low = true
		GameState.message_requested.emit("Lửa trại sắp tắt — bấm E để thêm củi.", Color("ffb84d"))

	# lửa yếu dần khi sắp hết nhiên liệu (nhưng vẫn đủ sáng trong bán kính sưởi)
	if fuel < 30.0:
		var weak := clampf(fuel / 30.0, 0.25, 1.0)
		_light.energy *= weak


func _extinguish() -> void:
	_dead = true
	remove_from_group("fire")
	remove_from_group("interactable")
	if _embers:
		_embers.emitting = false
	if _smoke:
		_smoke.emitting = false
	if _ground_glow:
		_ground_glow.visible = false
	if _light:
		var tw := create_tween()
		tw.tween_property(_light, "energy", 0.0, 1.2)
		tw.tween_callback(func() -> void:
			if _light:
				_light.enabled = false
		)
	if _audio:
		var tw2 := create_tween()
		tw2.tween_property(_audio, "volume_db", -60.0, 1.2)
		tw2.tween_callback(_audio.stop)
	if _sprite:
		_sprite.modulate = Color(0.45, 0.42, 0.40)
	if is_inside_tree():
		GameState.message_requested.emit("Một lửa trại đã tắt.", Color("ffb84d"))
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_method("sync_structure_state"):
			world.sync_structure_state(tile_pos, get_net_state())


func get_net_state() -> Dictionary:
	return {"fuel": fuel, "dead": _dead}


func apply_net_state(data: Dictionary) -> void:
	if data.has("fuel"):
		fuel = clampf(float(data["fuel"]), 0.0, FUEL_TIME)
	if bool(data.get("dead", false)) and not _dead:
		_extinguish()
	elif fuel > 60.0:
		_warned_low = false


func add_fuel(seconds: float) -> void:
	if _dead:
		return
	fuel = minf(FUEL_TIME, fuel + seconds)
	if fuel > 60.0:
		_warned_low = false


func is_alive() -> bool:
	return not _dead


func get_warmth_radius() -> float:
	return WARMTH_RADIUS if not _dead else 0.0


# --- Giao diện tương tác chung (giống ResourceNode) --------------------------

func get_prompt() -> String:
	if _dead:
		return "Lửa trại đã tắt hẳn"
	if GameState.count("wood") <= 0:
		return "E — Thêm củi   ·   cần 1 gỗ (đang có 0)"
	return "E — Thêm củi (+%ds)   ·   còn %ds   ·   gỗ: %d" % [
		int(FUEL_PER_WOOD), int(fuel), GameState.count("wood")]


func interact(_player: Node2D) -> void:
	if _dead:
		GameState.message_requested.emit("Lửa trại này đã tắt hẳn, không nhóm lại được.", Color("ff6b6b"))
		return
	if GameState.count("wood") <= 0:
		GameState.message_requested.emit("Cần 1 gỗ để thêm củi.", Color("ffb84d"))
		return

	GameState.remove_item("wood", 1)
	add_fuel(FUEL_PER_WOOD)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("sync_structure_state"):
		world.sync_structure_state(tile_pos, get_net_state())
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_chop.wav"), global_position, 1.3, -4.0)
	GameState.message_requested.emit("+%ds nhiên liệu" % int(FUEL_PER_WOOD), Color("8ee88e"))


func set_highlight(on: bool) -> void:
	if _dead:
		return
	if _sprite:
		_sprite.modulate = Color(1.3, 1.3, 1.15) if on else Color.WHITE
