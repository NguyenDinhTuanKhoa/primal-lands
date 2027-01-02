class_name SpikeTrap
extends Area2D

## Bẫy chông gỗ/sắt phòng thủ căn cứ: không cản người chơi hay thú nuôi,
## tự đâm Bóng đêm / Raptor / T-Rex bước qua gây 8 sát thương mỗi nhịp (8 lần dùng).

const DAMAGE := 8.0
const COOLDOWN := 0.65
const MAX_USES := 8

var uses_left := MAX_USES
var tile_pos := Vector2i.ZERO
var _cd := 0.0
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("structure")
	add_to_group("spike_trap")
	collision_layer = 0
	collision_mask = 4    # chỉ phát hiện kẻ địch (tầng 4)
	z_index = -1

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/spike_trap.png")
	_sprite.offset = Vector2(0, -4)
	add_child(_sprite)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(52, 42)
	shape.shape = rect
	add_child(shape)


func _physics_process(delta: float) -> void:
	if uses_left <= 0:
		return
	if multiplayer.has_multiplayer_peer():
		var mp := multiplayer.multiplayer_peer
		if not (mp is OfflineMultiplayerPeer) and mp.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and not multiplayer.is_server():
			return
	if _cd > 0.0:
		_cd -= delta
		return

	var triggered := false
	for body in get_overlapping_bodies():
		if not is_instance_valid(body) or not (body is Enemy):
			continue
		var foe := body as Enemy
		if foe.is_dead():
			continue
		foe.hurt(DAMAGE, global_position)
		triggered = true

	if triggered:
		_cd = COOLDOWN
		uses_left -= 1
		var _w := get_tree().get_first_node_in_group("world")
		if _w and _w.has_method("sync_structure_state") and uses_left > 0:
			_w.sync_structure_state(tile_pos, {"uses": uses_left})
		if _sprite:
			var tw := create_tween()
			tw.tween_property(_sprite, "scale", Vector2(1.12, 0.85), 0.06)
			tw.tween_property(_sprite, "scale", Vector2.ONE, 0.12)
		if uses_left <= 0:
			_break_trap()


func _break_trap() -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("release_tile"):
		world.release_tile(tile_pos)
	VFX.spawn_burst(get_parent(), global_position, Color("8f5c30"), 8, 85.0, 0.8, 160.0)
	queue_free()


func get_save_data() -> Dictionary:
	return {
		"type": "spike_trap",
		"x": global_position.x,
		"y": global_position.y,
		"uses": uses_left,
		"tile": [tile_pos.x, tile_pos.y],
	}


func restore(data: Dictionary) -> void:
	uses_left = int(data.get("uses", MAX_USES))
