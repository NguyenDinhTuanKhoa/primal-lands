extends CanvasLayer

## Màn hình chơi chung: tạo phòng / tự dò phòng trong LAN-VPN / nhập IP thủ công.
## Toàn bộ giao diện dựng bằng code để dễ canh giữa và thêm bớt nút.
##
## Lưu ý Radmin VPN: máy trong mạng Radmin có địa chỉ dạng 26.x.x.x. Đây là
## địa chỉ hợp lệ để chơi chung, KHÔNG phải "IP Internet" — nên phải hiển thị
## riêng và không được lọc bỏ.

const DEFAULT_PORT := 7000
const CONNECT_TIMEOUT := 8.0

const C_BG := Color(0.06, 0.08, 0.11)
const C_PANEL := Color(0.09, 0.11, 0.14, 0.96)
const C_GOLD := Color("ffd166")
const C_OK := Color("8ee88e")
const C_WARN := Color("ff6b6b")
const C_DIM := Color("9aa5b1")
const C_TEXT := Color("f4f1de")
const C_VPN := Color("8ab4f8")

var _busy := false
var _scanning := false
var _pending_ip := ""
var _pending_port := DEFAULT_PORT
var _pending_public := false
var _connect_timer := 0.0

var _status: Label
var _endpoint_box: VBoxContainer
var _ip_edit: LineEdit
var _join_port: LineEdit
var _host_port: LineEdit
var _host_btn: Button
var _join_btn: Button
var _scan_btn: Button
var _back_btn: Button
var _fw_btn: Button
var _room_list: VBoxContainer
var _known_box: VBoxContainer

## Số phòng đã từng vào hiển thị trong menu (đủ dùng, không làm menu dài quá).
const KNOWN_SHOWN_MAX := 3


func _ready() -> void:
	_build_ui()
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	# Quay lại đây sau khi bị trả về vì lệch phiên bản / mất đồng bộ: hiện lại lỗi.
	if NetworkManager.last_join_error != "":
		_set_status(NetworkManager.last_join_error, C_WARN)
		NetworkManager.last_join_error = ""
	_refresh_known_rooms()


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

	var title := _label("CHƠI CHUNG QUA MẠNG LAN / RADMIN VPN", 30, C_GOLD)
	col.add_child(title)

	var sub := _label("Một người bấm Tạo phòng. Người kia bấm Tìm phòng, hoặc nhập IP máy chủ rồi bấm Vào phòng.", 14, C_DIM)
	sub.custom_minimum_size = Vector2(1040, 0)
	col.add_child(sub)

	col.add_child(_build_character_bar())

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


## Thanh chọn nhân vật: xem trước nhân vật sẽ xuất hiện trên đảo + nút Đổi.
func _build_character_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.name = "CharacterBar"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 10)

	var atlas := AtlasTexture.new()
	atlas.atlas = GameState.get_character_texture()
	atlas.region = Rect2(0, 0, 64, 64)

	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/player_recolor.gdshader")
	mat.set_shader_parameter("enable_rim", 0.0)
	mat.set_shader_parameter("hair_color", GameState.hair_color)
	mat.set_shader_parameter("shirt_color", GameState.shirt_color)
	mat.set_shader_parameter("pants_color", GameState.pants_color)

	var icon := TextureRect.new()
	icon.name = "CharacterIcon"
	icon.texture = atlas
	icon.custom_minimum_size = Vector2(44, 44)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.material = mat
	bar.add_child(icon)

	var info := _label("Nhân vật: %s  ·  %s" % [GameState.get_character_name(), GameState.player_name], 15, C_TEXT)
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_OFF
	info.custom_minimum_size = Vector2(280, 0)
	bar.add_child(info)

	var change := _button("Đổi nhân vật", 150, 36, 15)
	change.name = "ChangeCharacterButton"
	change.pressed.connect(func() -> void:
		EventBus.request_open_character_select.emit("pick", "multi")
	)
	bar.add_child(change)
	return bar


func _build_host_panel() -> PanelContainer:
	var parts := _panel("TẠO PHÒNG (MÁY CHỦ)", 500)
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var head_lbl := _label("Địa chỉ đưa cho bạn bè nhập", 13, C_DIM)
	head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(head_lbl)
	var refresh := _button("↻", 40, 28, 15)
	refresh.tooltip_text = "Quét lại địa chỉ (bật Radmin VPN xong thì bấm)"
	refresh.pressed.connect(_refresh_endpoints)
	head.add_child(refresh)
	box.add_child(head)

	_endpoint_box = VBoxContainer.new()
	_endpoint_box.add_theme_constant_override("separation", 6)
	box.add_child(_endpoint_box)

	box.add_child(_label("Cổng", 13, C_DIM))
	_host_port = _line_edit(300, "7000", str(DEFAULT_PORT))
	box.add_child(_center(_host_port))

	_host_btn = _button("Tạo phòng", 340, 56, 24)
	_host_btn.pressed.connect(_on_host_pressed)
	box.add_child(_host_btn)

	_fw_btn = _button("Mở tường lửa Windows", 340, 38, 16)
	_fw_btn.pressed.connect(_on_firewall_pressed)
	box.add_child(_center(_fw_btn))

	var note := _label("Máy kia không vào được hoặc không tìm thấy phòng thì bấm nút trên (UAC → Yes), hoặc tắt tạm tường lửa.", 12, C_DIM)
	note.custom_minimum_size = Vector2(440, 0)
	box.add_child(note)

	_refresh_endpoints()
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

	# Phòng đã từng vào: bấm là vào ngay. Quan trọng với Radmin VPN vì gói dò
	# broadcast không đi qua mạng ảo, còn các phòng này được dò thẳng bằng unicast.
	_known_box = VBoxContainer.new()
	_known_box.add_theme_constant_override("separation", 6)
	box.add_child(_known_box)

	box.add_child(_label("hoặc nhập IP máy chủ", 13, C_DIM))
	_ip_edit = _line_edit(420, "192.168.1.10 hoặc 26.x.x.x (Radmin)", "")
	box.add_child(_center(_ip_edit))

	_join_port = _line_edit(300, "7000", str(DEFAULT_PORT))
	box.add_child(_center(_join_port))

	_join_btn = _button("Vào phòng", 340, 56, 24)
	_join_btn.pressed.connect(_on_join_pressed)
	box.add_child(_join_btn)

	return panel


func _set_status(text: String, color: Color) -> void:
	if _status:
		_status.text = text
		_status.add_theme_color_override("font_color", color)


## Vẽ lại danh sách phòng đã từng vào (lưu trong NetworkManager).
func _refresh_known_rooms() -> void:
	if _known_box == null:
		return
	for c in _known_box.get_children():
		_known_box.remove_child(c)
		c.queue_free()
	var known := NetworkManager.get_known_hosts()
	if known.is_empty():
		return
	_known_box.add_child(_label("hoặc phòng đã từng vào", 13, C_DIM))
	var shown := 0
	for h in known:
		if shown >= KNOWN_SHOWN_MAX:
			break
		shown += 1
		var ip := String(h["ip"])
		var port := int(h["port"])
		var nm := String(h["name"])
		if nm == "":
			nm = "Phòng LAN"
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var btn := _button("%s  ·  %s  —  %s:%d" % [nm, NetworkManager.kind_label(String(h["kind"])), ip, port], 380, 36, 14)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: _join_room(ip, port))
		row.add_child(btn)
		var del := _button("✕", 36, 36, 14)
		del.tooltip_text = "Xoá phòng này khỏi danh sách"
		del.pressed.connect(func() -> void:
			NetworkManager.forget_host(ip, port)
			_refresh_known_rooms()
		)
		row.add_child(del)
		_known_box.add_child(row)


func _set_controls_enabled(on: bool) -> void:
	_host_btn.disabled = not on
	_join_btn.disabled = not on
	_scan_btn.disabled = not on
	_back_btn.disabled = not on


## Liệt kê mọi địa chỉ máy này dùng được: Wi-Fi/LAN và Radmin VPN.
func _refresh_endpoints() -> void:
	if _endpoint_box == null:
		return
	for c in _endpoint_box.get_children():
		c.queue_free()

	var shown := 0
	for e in NetworkManager.get_local_endpoints():
		var kind := String(e["kind"])
		if kind == "other":
			continue
		var ip := String(e["ip"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var kind_lbl := _label(NetworkManager.kind_label(kind), 12, C_VPN if kind != "lan" else C_DIM)
		kind_lbl.custom_minimum_size = Vector2(96, 0)
		kind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(kind_lbl)

		var ip_lbl := _label(ip, 18, C_OK)
		ip_lbl.custom_minimum_size = Vector2(196, 0)
		ip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ip_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
		ip_lbl.tooltip_text = ip
		row.add_child(ip_lbl)

		var copy := _button("Chép", 64, 30, 13)
		copy.pressed.connect(func() -> void: _copy_endpoint(ip))
		row.add_child(copy)

		_endpoint_box.add_child(row)
		shown += 1

	if shown == 0:
		_endpoint_box.add_child(_label("Không thấy mạng LAN/Radmin — kiểm tra Wi-Fi hoặc Radmin VPN.", 12, C_WARN))


func _copy_endpoint(ip: String) -> void:
	var port := _read_port(_host_port)
	DisplayServer.clipboard_set("%s:%d" % [ip, port])
	_set_status("Đã chép %s:%d — gửi cho bạn cùng phòng." % [ip, port], C_OK)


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

func _on_host_pressed() -> void:
	if _busy:
		return
	var port := _read_port(_host_port)
	var err := NetworkManager.host_game(port)
	if err != OK:
		_set_status("Không mở được cổng %d. Cổng có thể đang bận — thử 7001 hoặc 7100." % port, C_WARN)
		return

	var beacon_ok := NetworkManager.start_lan_beacon(port)
	_busy = true
	_set_controls_enabled(false)
	if beacon_ok:
		_set_status("Đã mở phòng ở cổng %d. Đang vào thế giới..." % port, C_OK)
	else:
		# Cổng dò phòng 7013 bận (thường do đang mở 2 bản game): bạn bè vẫn vào được nếu nhập IP.
		_set_status("Đã mở phòng ở cổng %d nhưng không dò tự động được — bạn bè hãy nhập IP %s để vào." % [port, NetworkManager.get_primary_lan_ip()], C_WARN)
	EventBus.request_start_multiplayer.emit(true, NetworkManager.get_primary_lan_ip(), port)


# --- Vào phòng ---------------------------------------------------------------

func _on_scan_pressed() -> void:
	if _scanning or _busy:
		return
	_scanning = true
	_scan_btn.disabled = true
	_set_status("Đang dò phòng trong LAN...", C_GOLD)
	# Trước đây nút chỉ xám im lặng gần 2 giây, người chơi tưởng bấm hụt.
	_spin_scan_button()

	var hosts: Array = await NetworkManager.scan_lan_hosts(1.8)

	_scanning = false
	if not is_inside_tree():
		return
	_scan_btn.disabled = false
	_scan_btn.text = "Tìm phòng trong LAN"

	for c in _room_list.get_children():
		c.queue_free()
	_refresh_known_rooms()

	if hosts.is_empty():
		if NetworkManager.has_vpn_adapter():
			_set_status("Không thấy phòng. Radmin VPN không chuyển gói dò broadcast — hãy nhập IP Radmin (26.x.x.x) của máy chủ vào ô bên dưới. Chỉ cần nhập 1 lần, lần sau phòng sẽ nằm trong 'Phòng đã từng vào'.", C_WARN)
		else:
			_set_status("Không thấy phòng nào. Kiểm tra: cùng Wi-Fi, máy chủ đã bấm Tạo phòng, tường lửa máy chủ đã mở (nút Mở tường lửa Windows).", C_WARN)
		return

	for h in hosts:
		var kind := String(h["kind"])
		var txt := "%s  ·  %s  —  %s:%d" % [String(h["name"]), NetworkManager.kind_label(kind), String(h["ip"]), int(h["port"])]
		var btn := _button(txt, 440, 42, 15)
		var hip := String(h["ip"])
		var hport := int(h["port"])
		btn.pressed.connect(func() -> void: _join_room(hip, hport))
		_room_list.add_child(btn)

	_set_status("Thấy %d địa chỉ — bấm dòng nào vào được thì dùng." % hosts.size(), C_OK)


## Nhấp nháy chữ trên nút quét để có phản hồi thị giác trong lúc chờ UDP.
func _spin_scan_button() -> void:
	var frames := ["Đang quét", "Đang quét.", "Đang quét..", "Đang quét..."]
	var i := 0
	while _scanning and is_inside_tree() and is_instance_valid(_scan_btn):
		_scan_btn.text = frames[i % frames.size()]
		i += 1
		await get_tree().create_timer(0.25).timeout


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
		_set_status("'%s' không phải địa chỉ IP hợp lệ (ví dụ: 192.168.1.10 hoặc 26.83.44.221)." % ip, C_WARN)
		return

	var port := _read_port(_join_port)
	var err := NetworkManager.join_game(ip, port)
	if err != OK:
		_set_status("Không gửi được yêu cầu kết nối tới %s:%d." % [ip, port], C_WARN)
		return

	_pending_ip = ip
	_pending_port = port
	_pending_public = not NetworkManager.is_reachable_ip(ip)
	_connect_timer = CONNECT_TIMEOUT
	_busy = true
	_set_controls_enabled(false)
	_set_status("Đang kết nối tới %s:%d..." % [ip, port], C_GOLD)


func _timeout_message() -> String:
	var kind := NetworkManager.ip_kind(_pending_ip)
	if kind == "radmin":
		return "Không tới được %s:%d. Kiểm tra: (1) hai máy đã vào CÙNG một mạng Radmin, (2) máy chủ đã bấm Tạo phòng, (3) tường lửa máy chủ đã mở cổng %d UDP." % [_pending_ip, _pending_port, _pending_port]
	if kind == "lan":
		return "Không tới được %s:%d. Kiểm tra: (1) máy chủ đã bấm Tạo phòng, (2) hai máy cùng Wi-Fi, (3) tường lửa máy chủ đã mở cổng %d." % [_pending_ip, _pending_port, _pending_port]
	return "Không tới được %s:%d. Đây là IP Internet — nếu chơi qua Radmin VPN hãy dùng IP 26.x.x.x của máy chủ; nếu chơi qua Internet thật thì phải mở cổng %d UDP trên router." % [_pending_ip, _pending_port, _pending_port]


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

	# Mở cả cổng chơi (ENet) lẫn cổng dò phòng UDP 7013 — thiếu 7013 thì máy khách
	# không "Tìm phòng" thấy được (lúc thấy lúc không tuỳ tường lửa từng máy).
	var ports := "%d" % port
	if port != NetworkManager.DISCOVERY_PORT:
		ports += ",%d" % NetworkManager.DISCOVERY_PORT
	var rule := "PrimalLands%d" % port
	var ps := "Start-Process -FilePath netsh -Verb RunAs -ArgumentList 'advfirewall','firewall','add','rule','name=%s','dir=in','action=allow','protocol=UDP','localport=%s'" % [rule, ports]
	var pid := OS.create_process("powershell", ["-NoProfile", "-WindowStyle", "Hidden", "-Command", ps])
	if pid <= 0:
		DisplayServer.clipboard_set("netsh advfirewall firewall add rule name=%s dir=in action=allow protocol=UDP localport=%s" % [rule, ports])
		_set_status("Không mở được hộp thoại UAC. Lệnh đã được chép — dán vào PowerShell (Admin).", C_WARN)
		return
	_set_status("Đã yêu cầu mở cổng chơi %d + cổng dò phòng %d (UDP) — bấm Yes ở hộp thoại UAC của Windows." % [port, NetworkManager.DISCOVERY_PORT], C_OK)


func _on_back_pressed() -> void:
	_busy = false
	_pending_ip = ""
	NetworkManager.close_connection()
	EventBus.request_back_to_menu.emit()
