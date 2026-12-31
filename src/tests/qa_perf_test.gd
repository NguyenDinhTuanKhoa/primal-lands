extends Node

## QA: đo hiệu năng thực tế trong lúc chơi (di chuyển liên tục để ép stream chunk).

const FRAMES := 900
const STEP := 220.0

var _world: Node
var _player: Node2D
var _fps_samples: Array[float] = []
var _node_samples: Array[int] = []
var _draw_samples: Array[int] = []


func _ready() -> void:
	print("\n=== QA PERF ===")
	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)
	await get_tree().create_timer(0.5).timeout

	_player = _world.local_player
	GameState.active = true
	TimeManager.active = true
	await get_tree().create_timer(1.0).timeout

	var angle := 0.0
	for f in FRAMES:
		angle += 0.013
		_player.global_position += Vector2(cos(angle), sin(angle)) * STEP * (1.0 / 60.0)
		if f % 30 == 0:
			await get_tree().process_frame
			_fps_samples.append(Engine.get_frames_per_second())
			_node_samples.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			_draw_samples.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		await get_tree().process_frame

	var fps_min := 9999.0
	var fps_sum := 0.0
	for v in _fps_samples:
		fps_min = minf(fps_min, v)
		fps_sum += v
	var node_max := 0
	for v in _node_samples:
		node_max = maxi(node_max, v)
	var draw_max := 0
	for v in _draw_samples:
		draw_max = maxi(draw_max, v)

	print("FPS trung bình: %.1f | thấp nhất: %.1f" % [fps_sum / maxf(1.0, float(_fps_samples.size())), fps_min])
	print("Node tối đa: %d | Draw call tối đa: %d" % [node_max, draw_max])
	print("RAM tĩnh: %.1f MB" % (float(OS.get_static_memory_usage()) / 1048576.0))
	print("=== QA PERF END ===")
	get_tree().quit()
