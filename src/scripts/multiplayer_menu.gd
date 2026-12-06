extends CanvasLayer

## Màn hình chơi chung: tạo phòng / tự dò phòng trong LAN / nhập IP thủ công.
## Toàn bộ giao diện dựng bằng code để dễ canh giữa và thêm bớt nút.

const DEFAULT_PORT := 7000
const CONNECT_TIMEOUT := 8.0

const C_BG := Color(0.06, 0.08, 0.11)
const C_PANEL := Color(0.09, 0.11, 0.14, 0.96)
const C_GOLD := Color("ffd166")
const C_OK := Color("8ee88e")
const C_WARN := Color("ff6b6b")
const C_DIM := Color("9aa5b1")
const C_TEXT := Color("f4f1de")

var _busy := false
var _scanning := false
var _pending_ip := ""
var _pending_port := DEFAULT_PORT
var _pending_public := false
var _connect_timer := 0.0

var _status: Label
var _ip_display: Label
var _ip_edit: LineEdit
var _join_port: LineEdit
var _host_port: LineEdit
var _host_btn: Button
var _join_btn: Button
var _scan_btn: Button
var _back_btn: Button
var _fw_btn: Button
var _room_list: VBoxContainer


func _ready() -> void:
	_build_ui()
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)


func _exit_tree() -> void:
	if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.disconnect(_on_connected_to_server)
	if multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.disconnect(_on_connection_failed)


func _process(delta: float) -> void:
	if not _busy or _pending_ip == "":
		return
	_connect_timer -= delta
	if _connect_timer <= 0.0:
		_cancel_connecting(_timeout_message())


# --- Giao diện ---------------------------------------------------------------

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Trả về [PanelContainer, VBoxContainer] để nơi gọi vừa thêm con vừa trả về panel.
func _panel(title: String, width: float) -> Array:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_PANEL
	sb.border_color = Color(0.22, 0.27, 0.33)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(width, 0)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var t := _label(title, 19, C_GOLD)
	box.add_child(t)
	return [panel, box]


func _button(text: String, width: float, height: float, font_size: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, height)
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _line_edit(width: float, placeholder: String, value: String) -> LineEdit:
	var e := LineEdit.new()
	e.custom_minimum_size = Vector2(width, 50)
	e.placeholder_text = placeholder
	e.text = value
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", 22)
	return e


func _center(node: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.add_child(node)
	return c


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	center.add_child(col)

	var title := _label("CHƠI CHUNG QUA MẠNG LAN", 32, C_GOLD)
	col.add_child(title)

	var sub := _label("Một người bấm Tạo phòng. Người kia bấm Tìm phòng trong LAN (cùng Wi-Fi) hoặc nhập IP máy chủ.", 14, C_DIM)
	sub.custom_minimum_size = Vector2(1040, 0)
	col.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)

	row.add_child(_build_host_panel())
	row.add_child(_build_join_panel())

	_status = _label("", 15, C_DIM)
	_status.custom_minimum_size = Vector2(1040, 44)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(_status)

	_back_btn = _button("Quay lại", 220, 46, 20)
	_back_btn.pressed.connect(_on_back_pressed)
	col.add_child(_center(_back_btn))


func _build_host_panel() -> PanelContainer:
	var parts := _panel("TẠO PHÒNG (MÁY CHỦ)", 500)
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]

	box.add_child(_label("IP LAN của máy này", 13, C_DIM))
	_ip_display = _label(NetworkManager.get_primary_lan_ip(), 30, C_OK)
	box.add_child(_ip_display)

	var copy := _button("Sao chép IP", 200, 40, 17)
	copy.pressed.connect(_on_copy_ip_pressed)
	box.add_child(_center(copy))

	box.add_child(_label("Cổng", 13, C_DIM))
	_host_port = _line_edit(300, "7000", str(DEFAULT_PORT))
	box.add_child(_center(_host_port))

	_host_btn = _button("Tạo phòng", 340, 58, 24)
	_host_btn.pressed.connect(_on_host_pressed)
	box.add_child(_host_btn)

	_fw_btn = _button("Mở tường lửa Windows", 340, 40, 16)
	_fw_btn.pressed.connect(_on_firewall_pressed)
	box.add_child(_center(_fw_btn))

	var note := _label("Nếu máy kia không vào được: bấm nút trên (hiện hộp thoại UAC → Yes).", 12, C_DIM)
	note.custom_minimum_size = Vector2(440, 0)
	box.add_child(note)

	return panel


func _build_join_panel() -> PanelContainer:
	var parts := _panel("VÀO PHÒNG (MÁY KHÁCH)", 500)
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]

	_scan_btn = _button("Tìm phòng trong LAN", 340, 50, 20)
	_scan_btn.pressed.connect(_on_scan_pressed)
	box.add_child(_center(_scan_btn))

	_room_list = VBoxContainer.new()
	_room_list.add_theme_constant_override("separation", 6)
	box.add_child(_room_list)

	box.add_child(_label("hoặc nhập IP máy chủ", 13, C_DIM))
	_ip_edit = _line_edit(420, "192.168.1.10", "")
	box.add_child(_center(_ip_edit))

	_join_port = _line_edit(300, "7000", str(DEFAULT_PORT))
	box.add_child(_center(_join_port))

	_join_btn = _button("Vào phòng", 340, 58, 24)
	_join_btn.pressed.connect(_on_join_pressed)
	box.add_child(_join_btn)

	return panel


func _set_status(text: String, color: Color) -> void:
	if _status:
		_status.text = text
		_status.add_theme_color_override("font_color", color)


func _set_controls_enabled(on: bool) -> void:
	_host_btn.disabled = not on
	_join_btn.disabled = not on
	_scan_btn.disabled = not on
	_back_btn.disabled = not on


# --- Nhập liệu ---------------------------------------------------------------

func _read_port(edit: LineEdit) -> int:
	var txt := edit.text.strip_edges()
	if not txt.is_valid_int():
		return DEFAULT_PORT
	var p := txt.to_int()
	if p < 1024 or p > 65535:
		return DEFAULT_PORT
	return p


func _looks_like_ip(ip: String) -> bool:
	var parts := ip.split(".")
	if parts.size() != 4:
		return false
	for p in parts:
		if not p.is_valid_int():
			return false
		var v := int(p)
		if v < 0 or v > 255:
			return false
	return true


# --- Tạo phòng ---------------------------------------------------------------

func _on_copy_ip_pressed() -> void:
	var port := _read_port(_host_port)
	var txt := "%s:%d" % [NetworkManager.get_primary_lan_ip(), port]
	DisplayServer.clipboard_set(txt)
	_set_status("Đã sao chép %s — gửi cho bạn cùng Wi-Fi." % txt, C_OK)


func _on_host_pressed() -> void:
	if _busy:
		return
	var port := _read_port(_host_port)
	var err := NetworkManager.host_game(port)
	if err != OK:
		_set_status("Không mở được cổng %d. Cổng có thể đang bận — thử 7001 hoặc 7100." % port, C_WARN)
		return

	NetworkManager.start_lan_beacon(port)
	_busy = true
	_set_controls_enabled(false)
	_set_status("Đã mở phòng ở cổng %d. Đang vào thế giới..." % port, C_OK)
	EventBus.request_start_multiplayer.emit(true, NetworkManager.get_primary_lan_ip(), port)


# --- Vào phòng ---------------------------------------------------------------

func _on_scan_pressed() -> void:
	if _scanning or _busy:
		return
	_scanning = true
	_scan_btn.disabled = true
	_set_status("Đang dò phòng trong LAN...", C_GOLD)

	var hosts: Array = await NetworkManager.scan_lan_hosts(1.8)

	_scanning = false
	if not is_inside_tree():
		return
	_scan_btn.disabled = false

	for c in _room_list.get_children():
		c.queue_free()

	if hosts.is_empty():
		_set_status("Không thấy phòng nào. Kiểm tra: cùng Wi-Fi, máy chủ đã bấm Tạo phòng, tường lửa máy chủ đã mở.", C_WARN)
		return

	for h in hosts:
		var btn := _button("%s  —  %s:%d" % [String(h["name"]), String(h["ip"]), int(h["port"])], 420, 44, 17)
		var hip := String(h["ip"])
		var hport := int(h["port"])
		btn.pressed.connect(func() -> void: _join_room(hip, hport))
		_room_list.add_child(btn)

	_set_status("Thấy %d phòng — bấm vào tên phòng để vào ngay." % hosts.size(), C_OK)


func _join_room(ip: String, port: int) -> void:
	_ip_edit.text = ip
	_join_port.text = str(port)
	_start_join()


func _on_join_pressed() -> void:
	_start_join()


func _start_join() -> void:
	if _busy:
		return

	var ip := _ip_edit.text.strip_edges()
	if ip.is_empty():
		_set_status("Nhập IP máy chủ, hoặc bấm Tìm phòng trong LAN.", C_WARN)
		return
	if not _looks_like_ip(ip):
		_set_status("'%s' không phải địa chỉ IP hợp lệ (ví dụ đúng: 192.168.1.10)." % ip, C_WARN)
		return

	var port := _read_port(_join_port)
	var err := NetworkManager.join_game(ip, port)
	if err != OK:
		_set_status("Không gửi được yêu cầu kết nối tới %s:%d." % [ip, port], C_WARN)
		return

	_pending_ip = ip
	_pending_port = port
	_pending_public = not NetworkManager.is_lan_ip(ip) and ip != "127.0.0.1"
	_connect_timer = CONNECT_TIMEOUT
	_busy = true
	_set_controls_enabled(false)
	_set_status("Đang kết nối tới %s:%d..." % [ip, port], C_GOLD)


func _timeout_message() -> String:
	if _pending_public:
		return "Không tới được %s:%d. Đây là IP Internet — máy cùng Wi-Fi phải dùng IP LAN (192.168.x.x). Chơi qua Internet thì máy chủ phải mở cổng %d UDP trên router." % [_pending_ip, _pending_port, _pending_port]
	return "Không tới được %s:%d. Kiểm tra: (1) máy chủ đã bấm Tạo phòng, (2) hai máy cùng Wi-Fi, (3) tường lửa máy chủ đã mở cổng %d." % [_pending_ip, _pending_port, _pending_port]


func _on_connected_to_server() -> void:
	if not _busy:
		return
	_busy = false
	_set_status("Đã kết nối. Đang tải thế giới...", C_OK)
	EventBus.request_start_multiplayer.emit(false, _pending_ip, _pending_port)


func _on_connection_failed() -> void:
	if not _busy:
		return
	_cancel_connecting(_timeout_message())


func _cancel_connecting(msg: String) -> void:
	_busy = false
	_pending_ip = ""
	NetworkManager.close_connection()
	if not is_inside_tree():
		return
	_set_controls_enabled(true)
	_set_status(msg, C_WARN)


# --- Tường lửa ---------------------------------------------------------------

func _on_firewall_pressed() -> void:
	var port := _read_port(_host_port)
	if OS.get_name() != "Windows":
		_set_status("Chỉ áp dụng cho Windows. Trên hệ khác hãy mở cổng %d/UDP trong firewall." % port, C_DIM)
		return

	var rule := "PrimalLands%d" % port
	var ps := "Start-Process -FilePath netsh -Verb RunAs -ArgumentList 'advfirewall','firewall','add','rule','name=%s','dir=in','action=allow','protocol=UDP','localport=%d'" % [rule, port]
	var pid := OS.create_process("powershell", ["-NoProfile", "-WindowStyle", "Hidden", "-Command", ps])
	if pid <= 0:
		DisplayServer.clipboard_set("netsh advfirewall firewall add rule name=%s dir=in action=allow protocol=UDP localport=%d" % [rule, port])
		_set_status("Không mở được hộp thoại UAC. Lệnh đã được sao chép — dán vào PowerShell (Admin).", C_WARN)
		return
	_set_status("Đã yêu cầu mở cổng %d/UDP — bấm Yes ở hộp thoại UAC của Windows." % port, C_OK)


func _on_back_pressed() -> void:
	_busy = false
	_pending_ip = ""
	NetworkManager.close_connection()
	EventBus.request_back_to_menu.emit()
