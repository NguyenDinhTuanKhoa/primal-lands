extends Node

## Soak test: chạy game một thời gian dài, di chuyển liên tục để ép sinh/huỷ chunk,
## đo số node để phát hiện rò rỉ bộ nhớ và lỗi khi unload.

const FRAMES := 12000
const MOVE_EVERY := 20
const STEP := 260.0

var _world: Node
var _gen: Node
var _player: Node2D
var _t := 0.0
var _angle := 0.0
var _node_samples: Array[int] = []
var _max_chunks := 0


func _ready() -> void:
	print("\n=== SOAK TEST ===")
	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)
	await get_tree().create_timer(0.4).timeout

	_gen = _world.world_generation
	_player = _world.local_player
	GameState.active = true
	TimeManager.active = true

	for frame in FRAMES:
		# đi vòng tròn để liên tục đổi chunk
		if frame % MOVE_EVERY == 0:
			_angle += 0.35
			var radius := 900.0
			_player.global_position = Vector2(cos(_angle) * radius, sin(_angle) * radius)

		# giữ sống để test không dừng vì chết
		GameState.health = GameState.MAX_HEALTH
		GameState.hunger = GameState.MAX_HUNGER
		GameState.warmth = GameState.MAX_WARMTH

		if frame % 600 == 0:
			var objs := Performance.get_monitor(Performance.OBJECT_COUNT)
			var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
			var chunks: int = _gen.loaded_chunks.size()
			var ents: int = _gen.tile_nodes.size()
			_node_samples.append(int(objs))
			_max_chunks = maxi(_max_chunks, chunks)
			print("  frame %5d | node=%5d orphan=%3d chunk=%2d entity=%3d ngày=%d %s"
				% [frame, objs, orphans, chunks, ents, TimeManager.day,
				   "ĐÊM" if TimeManager.is_night else "ngày"])

		await get_tree().process_frame

	_report()
	get_tree().quit(0)


func _report() -> void:
	print("\n--- KẾT QUẢ SOAK ---")
	print("  frame chạy: ", FRAMES)
	print("  chunk tối đa cùng lúc: ", _max_chunks)
	print("  ngày đã trôi: ", TimeManager.day)

	if _node_samples.size() >= 4:
		var first := _node_samples[2]
		var last := _node_samples[-1]
		var growth := last - first
		print("  node: %d -> %d (tăng %d)" % [first, last, growth])
		if growth > 400:
			print("  FAIL  Nghi rò rỉ node (tăng quá nhiều)")
		else:
			print("  PASS  Số node ổn định")

	if _max_chunks > 40:
		print("  FAIL  Load quá nhiều chunk cùng lúc: ", _max_chunks)
	else:
		print("  PASS  Số chunk trong giới hạn")
