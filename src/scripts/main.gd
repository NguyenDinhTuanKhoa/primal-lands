# main.gd
extends Node

## Vỏ chứa scene: đổi giữa Menu / World / MultiplayerMenu mà không reset autoload.

@export var main_menu_scene: PackedScene
@export var world_scene: PackedScene
@export var multiplayer_menu_scene: PackedScene

@onready var scene_container: Node = $CurrentSceneNode

var current_scene: Node = null


func _ready() -> void:
	EventBus.request_start_singleplayer.connect(_load_singleplayer_game.bind(false))
	EventBus.request_continue_game.connect(_load_singleplayer_game.bind(true))
	EventBus.request_start_multiplayer_menu.connect(_load_multiplayer_menu)
	EventBus.request_start_multiplayer.connect(_load_multiplayer_game)
	EventBus.request_back_to_menu.connect(_load_main_menu)
	EventBus.request_restart_game.connect(_restart_game)

	_load_main_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_before_quit()


## Đóng cửa sổ bằng X hoặc Alt+F4 trước đây thoát luôn mà không lưu, mất tới
## AUTOSAVE_INTERVAL giây tiến trình. Lưu đồng bộ ngay tại đây rồi mới thoát.
func _save_before_quit() -> void:
	_save_current()
	get_tree().quit()


## Tách riêng để test được mà không cần thoát tiến trình.
func _save_current() -> bool:
	if is_instance_valid(current_scene) and current_scene.has_method("save_game"):
		if bool(current_scene.call("save_game")):
			print("[save] đã lưu trước khi thoát")
			return true
	return false


func _clear_current_scene() -> void:
	if not is_instance_valid(current_scene):
		return

	var old := current_scene
	current_scene = null

	# 1) queue_free: huỷ ở cuối frame, KHÔNG huỷ ngay giữa lúc tín hiệu
	#    "pressed" của nút đang phát. free() tại đây làm Godot báo
	#    "Object was freed while a signal is being emitted" -> crash signal 11.
	old.queue_free()

	# 2) remove_child: chạy _exit_tree NGAY (đồng bộ) để World cũ dọn trạng thái
	#    trước khi World mới khởi tạo, nếu không _exit_tree của World cũ sẽ
	#    reset mất GameState/TimeManager của ván mới.
	scene_container.remove_child(old)


func _load_main_menu() -> void:
	_clear_current_scene()
	NetworkManager.close_connection()
	GameState.reset_to_menu()
	TimeManager.reset()
	get_tree().paused = false
	current_scene = main_menu_scene.instantiate()
	scene_container.add_child(current_scene)


func _load_singleplayer_game(load_save: bool = false) -> void:
	_clear_current_scene()

	# Đảm bảo không dính cấu hình mạng nào khi chơi Offline
	NetworkManager.close_connection()

	GameState.load_on_start = load_save

	current_scene = world_scene.instantiate()
	scene_container.add_child(current_scene)


func _restart_game() -> void:
	SaveGame.erase()
	_load_singleplayer_game(false)


func _load_multiplayer_menu() -> void:
	_clear_current_scene()
	GameState.reset_to_menu()
	TimeManager.reset()
	current_scene = multiplayer_menu_scene.instantiate()
	scene_container.add_child(current_scene)


func _load_multiplayer_game(is_host: bool, ip: String, port: int) -> void:
	_clear_current_scene()

	# Khởi tạo cấu hình mạng ENet thông qua NetworkManager nếu MultiplayerMenu chưa mở sẵn
	if (not multiplayer.has_multiplayer_peer()) or (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		if is_host:
			NetworkManager.host_game(port)
		else:
			NetworkManager.join_game(ip, port)

	current_scene = world_scene.instantiate()
	scene_container.add_child(current_scene)
