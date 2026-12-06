extends Control

@onready var ip_line_edit: LineEdit = $VBoxContainer/IPLineEdit
@onready var port_line_edit: LineEdit = $VBoxContainer/PortLineEdit
@onready var host_button: Button = $VBoxContainer/HostButton
@onready var join_button: Button = $VBoxContainer/JoinButton
@onready var back_button: Button = $VBoxContainer/BackButton
@onready var vbox: VBoxContainer = $VBoxContainer

# Giá trị Port và IP mặc định nếu người dùng không nhập
const DEFAULT_PORT: int = 7000
const DEFAULT_IP: String = "127.0.0.1"

var _status_label: Label
var _connecting := false
var _pending_ip := ""
var _pending_port := DEFAULT_PORT
var _connect_timer := 0.0


func _ready() -> void:
	# Nền tối đồng bộ với MainMenu
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.11, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)

	var title := Label.new()
	title.text = "CHƠI CHUNG QUA MẠNG LAN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("ffd166"))
	vbox.add_child(title)
	vbox.move_child(title, 0)

	var ips := NetworkManager.get_local_lan_ips()
	var ip_info := Label.new()
	if ips.is_empty():
		ip_info.text = "IP máy bạn: 127.0.0.1 (chưa thấy Wi-Fi/LAN)"
	else:
		ip_info.text = "IP LAN máy bạn: %s  (đọc cho bạn nhập để Vào phòng)" % ", ".join(ips)
	ip_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip_info.add_theme_font_size_override("font_size", 15)
	ip_info.add_theme_color_override("font_color", Color("8ee88e"))
	vbox.add_child(ip_info)
	vbox.move_child(ip_info, 1)

	ip_line_edit.placeholder_text = "IP máy Host (vd: %s)" % (ips[0] if not ips.is_empty() else "192.168.1.5")
	port_line_edit.text = str(DEFAULT_PORT)

	_status_label = Label.new()
	_status_label.text = "Cùng Wi-Fi/LAN: 1 người bấm Tạo phòng, người kia nhập IP rồi bấm Vào phòng."
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color("d8e2dc"))
	vbox.add_child(_status_label)

	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)


func _exit_tree() -> void:
	if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.disconnect(_on_connected_to_server)
	if multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.disconnect(_on_connection_failed)


func _process(delta: float) -> void:
	if not _connecting:
		return
	_connect_timer -= delta
	if _connect_timer <= 0.0:
		_cancel_connecting("Hết thời gian kết nối tới %s:%d — kiểm tra lại IP, cùng Wi-Fi và Tường lửa Windows." % [_pending_ip, _pending_port])


func _on_back_button_pressed() -> void:
	_connecting = false
	NetworkManager.close_connection()
	EventBus.request_back_to_menu.emit()


# Hàm hỗ trợ ép kiểu và xử lý Port an toàn
func _get_port_input() -> int:
	var port_text: String = port_line_edit.text.strip_edges()
	if port_text.is_valid_int():
		return port_text.to_int()
	return DEFAULT_PORT


func _on_host_button_pressed() -> void:
	if _connecting:
		return
	var port: int = _get_port_input()
	var ip: String = ip_line_edit.text.strip_edges()
	if ip.is_empty():
		ip = DEFAULT_IP
	var err := NetworkManager.host_game(port)
	if err != OK:
		_set_status("Không tạo được phòng tại cổng %d (cổng đang bận hoặc bị chặn)." % port, Color("ff6b6b"))
		return
	EventBus.request_start_multiplayer.emit(true, ip, port)


func _on_join_button_pressed() -> void:
	if _connecting:
		return
	var port: int = _get_port_input()
	var ip: String = ip_line_edit.text.strip_edges()
	if ip.is_empty():
		ip = DEFAULT_IP
	var err := NetworkManager.join_game(ip, port)
	if err != OK:
		_set_status("Địa chỉ IP hoặc cổng không hợp lệ (%s:%d)." % [ip, port], Color("ff6b6b"))
		return
	_connecting = true
	_pending_ip = ip
	_pending_port = port
	_connect_timer = 6.0
	host_button.disabled = true
	join_button.disabled = true
	_set_status("Đang kết nối tới %s:%d..." % [ip, port], Color("ffd166"))


func _on_connected_to_server() -> void:
	if not _connecting:
		return
	_connecting = false
	EventBus.request_start_multiplayer.emit(false, _pending_ip, _pending_port)


func _on_connection_failed() -> void:
	if not _connecting:
		return
	_cancel_connecting("Kết nối thất bại tới %s:%d — kiểm tra Host đã Tạo phòng chưa." % [_pending_ip, _pending_port])


func _cancel_connecting(msg: String) -> void:
	_connecting = false
	NetworkManager.close_connection()
	host_button.disabled = false
	join_button.disabled = false
	_set_status(msg, Color("ff6b6b"))


func _set_status(text: String, col: Color) -> void:
	if _status_label:
		_status_label.text = text
		_status_label.add_theme_color_override("font_color", col)
