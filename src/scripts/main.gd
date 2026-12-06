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


func _clear_current_scene() -> void:
	if is_instance_valid(current_scene):
		# Giải phóng ngay lập tức: nếu dùng queue_free, _exit_tree của World cũ
		# sẽ chạy SAU khi World mới khởi tạo và xoá mất trạng thái vừa tạo.
		scene_container.remove_child(current_scene)
		current_scene.free()
		current_scene = null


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
	if not multiplayer.has_multiplayer_peer():
		if is_host:
			NetworkManager.host_game(port)
		else:
			NetworkManager.join_game(ip, port)

	current_scene = world_scene.instantiate()
	scene_container.add_child(current_scene)
