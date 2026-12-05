# MainMenu.gd
extends Control

@onready var btn_continue: Button = $VBoxContainer/ContinueButton
@onready var btn_start: Button = $VBoxContainer/StartButton
@onready var btn_quit: Button = $VBoxContainer/QuitButton


func _ready() -> void:
	btn_continue.pressed.connect(_on_continue_pressed)
	btn_start.pressed.connect(_on_start_pressed)
	btn_quit.pressed.connect(_on_quit_pressed)

	# chỉ hiện "Chơi tiếp" khi thật sự có file lưu
	btn_continue.visible = SaveGame.has_save()


func _on_continue_pressed() -> void:
	EventBus.request_continue_game.emit()


func _on_start_pressed() -> void:
	# chơi mới thì xoá lượt cũ
	SaveGame.erase()
	EventBus.request_start_singleplayer.emit()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_multiplayer_button_pressed() -> void:
	EventBus.request_start_multiplayer_menu.emit()
