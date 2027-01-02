class_name Pickup
extends Node2D

## Vật phẩm rơi ra từ tài nguyên. Tự bay về phía người chơi khi lại gần.

const MAGNET_RANGE := 120.0
const COLLECT_RANGE := 16.0
const MAGNET_SPEED := 260.0
const LIFETIME := 45.0

var item_id := "wood"
var amount := 1
var pickup_id := ""

var _sprite: Sprite2D
var _delay := 0.25
var _life := 0.0
var _collected := false
var _spawn_offset := Vector2.ZERO
var _custom_toss := Vector2.ZERO
var _has_custom_toss := false


func setup(id: String, qty: int) -> void:
	item_id = id
	amount = qty


func set_drop_grace(delay_sec: float, toss_offset: Vector2) -> void:
	_delay = maxf(0.25, delay_sec)
	_custom_toss = toss_offset
	_has_custom_toss = true


func _ready() -> void:
	add_to_group("pickup")
	z_index = 5

	VFX.add_drop_shadow(self, Vector2(14, 7), Vector2(0, 1))

	_sprite = Sprite2D.new()
	_sprite.texture = ItemDB.item_icon(item_id)
	var max_d := 32.0
	if _sprite.texture:
		max_d = float(maxi(24, maxi(_sprite.texture.get_width(), _sprite.texture.get_height())))
	var target_s := 24.0 / max_d
	var start_s := target_s * 0.72
	_sprite.scale = Vector2(start_s, start_s)
	_sprite.position = Vector2(0, -10)
	add_child(_sprite)

	# hiệu ứng bật ra khỏi nguồn (hoặc ném thẳng ra trước mặt khi người chơi vứt đồ)
	if _has_custom_toss:
		_spawn_offset = _custom_toss
	else:
		var ph := float(pickup_id.hash() % 100000) / 100000.0
		var ph2 := fmod(ph * 7.31, 1.0)
		var ph3 := fmod(ph * 13.77, 1.0)
		var dir := Vector2(lerpf(-1.0, 1.0, ph2), lerpf(-1.0, -0.4, ph3)).normalized()
		_spawn_offset = dir * lerpf(14.0, 26.0, ph)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position", position + _spawn_offset, 0.28) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite, "scale", Vector2(target_s, target_s), 0.28)

	# nhấp nhô nhẹ để dễ thấy
	var bob := create_tween().set_loops()
	bob.tween_property(_sprite, "position:y", -14.0, 0.7).set_trans(Tween.TRANS_SINE)
	bob.tween_property(_sprite, "position:y", -8.0, 0.7).set_trans(Tween.TRANS_SINE)


func _physics_process(delta: float) -> void:
	if _collected:
		return

	_life += delta
	if _life > LIFETIME:
		queue_free()
		return

	if _delay > 0.0:
		_delay -= delta
		return

	var target := _nearest_player()
	if target == null:
		return

	var to_target := target.global_position - global_position
	var dist := to_target.length()

	if dist < COLLECT_RANGE:
		if target.is_multiplayer_authority():
			_collect()
		return

	if dist < MAGNET_RANGE:
		var pull := 1.0 - (dist / MAGNET_RANGE)          # càng gần càng hút mạnh
		global_position += to_target.normalized() * MAGNET_SPEED * (0.35 + pull) * delta


func _nearest_player() -> Node2D:
	var best: Node2D = null
	var best_dist := INF
	for p in get_tree().get_nodes_in_group("player"):
		if not is_instance_valid(p):
			continue
		var d := global_position.distance_squared_to(p.global_position)
		if d < best_dist:
			best_dist = d
			best = p
	return best


func _collect() -> void:
	_collected = true
	GameState.add_item(item_id, amount)
	VFX.spawn_floating_text(get_parent(), global_position, "+%d %s" % [amount, ItemDB.item_name(item_id)], Color("ffe8a3"))
	if item_id == "coin":
		EventBus.play_sfx.emit(ProceduralAudio.sfx_coin(), randf_range(0.95, 1.1), -6.0)
	else:
		EventBus.play_sfx.emit(load("res://assets/sfx_pickup.wav"), randf_range(0.95, 1.1), -8.0)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("notify_pickup_collected") and pickup_id != "":
		world.notify_pickup_collected(pickup_id)
	queue_free()
