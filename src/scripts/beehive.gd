class_name Beehive
extends StaticBody2D

## Tổ ong gỗ: đàn ong mật bay lượn ban ngày, tạo Mật ong nhanh hơn nếu gần bụi hoa / ruộng.

const MAX_HONEY := 3
const PRODUCE_TIME := 52.0
const TILE := 64.0

var honey := 0
var timer := 0.0
var tile_pos := Vector2i.ZERO

var _sprite: Sprite2D
var _bees: CPUParticles2D
var _flower_scan_t := 0.0
var _cached_near_flowers := false


func _ready() -> void:
	add_to_group("structure")
	add_to_group("beehive")
	collision_layer = 8
	collision_mask = 0
	_build_visual()
	_build_collision()


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(42, 14), Vector2(0, 3))
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/beehive.png")
	_sprite.offset = Vector2(0, -14)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 2.0)

	# Đàn ong vàng bay lượn quanh tổ vào ban ngày
	_bees = CPUParticles2D.new()
	_bees.name = "Bees"
	_bees.texture = VFX.get_pixel_texture()
	_bees.position = Vector2(0, -18)
	_bees.z_index = 6
	_bees.amount = 5
	_bees.lifetime = 1.8
	_bees.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_bees.emission_sphere_radius = 22.0
	_bees.gravity = Vector2.ZERO
	_bees.initial_velocity_min = 12.0
	_bees.initial_velocity_max = 24.0
	_bees.spread = 180.0
	_bees.scale_amount_min = 0.65
	_bees.scale_amount_max = 0.85
	_bees.color = Color("ffd13b")
	add_child(_bees)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 18.0, TILE - 18.0)
	shape.shape = rect
	add_child(shape)


func _has_nearby_flowers() -> bool:
	for grp in ["flower", "farm"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n) and n is Node2D:
				if global_position.distance_to((n as Node2D).global_position) < 220.0:
					return true
	return false


func _process(delta: float) -> void:
	var active_bees := GameState.active and not TimeManager.is_night and not GameState.is_raining
	if _bees:
		_bees.emitting = active_bees and not GameState.low_spec
	if not active_bees or honey >= MAX_HONEY:
		return

	_flower_scan_t -= delta
	if _flower_scan_t <= 0.0:
		_flower_scan_t = 3.0
		_cached_near_flowers = _has_nearby_flowers()

	var mult := 1.55 if _cached_near_flowers else 1.0
	timer += delta * mult
	if timer >= PRODUCE_TIME:
		timer = 0.0
		honey += 1
		_sync_state()
		GameState.message_requested.emit("Tổ ong vừa cho thêm Mật ong (%d/%d)!" % [honey, MAX_HONEY], Color("ffd166"))


func get_prompt() -> String:
	if honey > 0:
		return "E / Chuột phải — Thu hoạch Mật ong (%d/%d)" % [honey, MAX_HONEY]
	return "Tổ ong đang làm mật (%d%%)" % int(clampf(timer / PRODUCE_TIME, 0.0, 1.0) * 100.0)


func interact(_player: Node2D) -> void:
	if honey <= 0:
		GameState.message_requested.emit("Ong đang đi lấy phấn hoa — hãy trồng hoa hoặc ruộng gần tổ để nhanh có mật.", Color("ffb84d"))
		return
	var got := honey
	honey = 0
	_sync_state()
	GameState.add_item("honey", got)
	VFX.spawn_floating_text(get_parent(), global_position, "+%d Mật ong" % got, Color("ffd166"))
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_pickup.wav"), global_position, 1.15, -4.0)


func get_save_data() -> Dictionary:
	return {
		"type": "beehive",
		"x": global_position.x,
		"y": global_position.y,
		"honey": honey,
		"timer": timer,
		"tile": [tile_pos.x, tile_pos.y],
	}


func _sync_state() -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("sync_structure_state"):
		world.sync_structure_state(tile_pos, get_net_state())


func get_net_state() -> Dictionary:
	return {"honey": honey, "timer": timer}


func apply_net_state(data: Dictionary) -> void:
	restore(data)


func restore(data: Dictionary) -> void:
	honey = clampi(int(data.get("honey", 0)), 0, MAX_HONEY)
	timer = float(data.get("timer", 0.0))
