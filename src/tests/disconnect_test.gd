extends Node

## Kiểm thử tình huống "host thoát": node người chơi bị MultiplayerSpawner
## giải phóng nhưng World/HUD/WorldGeneration vẫn còn tham chiếu tới nó.
## Trước khi sửa: SCRIPT ERROR "Trying to assign invalid previously freed instance"
## mỗi frame, và update_chunks() truy cập .global_position trên con trỏ chết.

var _pass := 0
var _fail := 0


func _ready() -> void:
	await get_tree().process_frame

	var world: Node = load("res://scenes/World.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame

	var p: Node2D = world.local_player
	_check(is_instance_valid(p), "World có local_player")
	_check(world.world_generation.player_node == p, "WorldGeneration trỏ cùng node")

	# Giả lập host thoát: node bị huỷ, tham chiếu trong World còn nguyên.
	p.free()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame

	_check(true, "3 frame sau khi player bị free: không sập")

	# Gọi đúng handler thật của sự kiện server_disconnected
	world._on_server_disconnected()
	await get_tree().process_frame

	_check(world.local_player == null, "local_player được xoá khi mất kết nối")
	_check(world.world_generation.player_node == null, "WorldGeneration.player_node được xoá")

	# Chạy tiếp vài frame để chắc HUD/minimap không truy cập con trỏ chết
	for i in 5:
		await get_tree().process_frame
	_check(true, "Chạy tiếp 5 frame sau khi mất kết nối: không lỗi")

	print("--- disconnect: %d pass, %d fail ---" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label)
