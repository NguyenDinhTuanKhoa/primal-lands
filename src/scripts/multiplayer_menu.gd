extends CanvasLayer

## Màn hình chơi chung nhiều người (tối đa 17 người: 1 Máy chủ + 16 Khách):
## - Online Khác Mạng (Internet): tạo phòng cấp Mã Phòng (LHR-xxxx) qua WebSocket
##   + đường hầm đám mây tự động + UPnP, bạn bè khác Wi-Fi / 4G dán mã là vào ngay.
## - Mạng LAN / Wi-Fi / Radmin VPN / Tailscale / ZeroTier: tự dò hoặc nhập IP:Cổng.

const DEFAULT_PORT := 7000
const CONNECT_TIMEOUT := 12.0
const WS_FALLBACK_AFTER := 3.2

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
var _host_online_mode := true
var _pending_ip := ""
var _pending_port := DEFAULT_PORT
var _pending_transport := "enet"
var _connect_timer := 0.0
var _connect_elapsed := 0.0
var _tried_ws_fallback := false

var _status: Label
var _endpoint_box: VBoxContainer
var _mode_online_btn: Button
var _mode_lan_btn: Button
var _mode_hint: Label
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

const KNOWN_SHOWN_MAX := 3


func _ready() -> void:
	_build_ui()
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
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
	_connect_elapsed += delta
	# Nếu kết nối ENet UDP vào IP/tên miền chưa thông sau 3.2s và có đường WebSocket dự phòng,
	# tự chuyển sang WebSocket (phòng Online tạo trên cùng IP/cổng LAN hoặc VPN).
	if not _tried_ws_fallback and _pending_transport == "enet" and _connect_elapsed >= WS_FALLBACK_AFTER \
			and NetworkManager.pending_ws_fallback_url != "":
		_tried_ws_fallback = true
		var ws_url := NetworkManager.pending_ws_fallback_url
		NetworkManager.pending_ws_fallback_url = ""
		_pending_transport = "ws"
		_set_status("Đang thử kết nối qua Online/WebSocket (%s)..." % ws_url, C_VPN)
		var err := NetworkManager.join_ws_game(ws_url, _pending_ip)
		if err != OK:
			_cancel_connecting(_timeout_message())
			return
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


func _panel(title: String, width: float) -> Array:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_PANEL
	sb.border_color = Color(0.22, 0.27, 0.33)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(width, 0)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var t := _label(title, 18, C_GOLD)
	box.add_child(t)
	return [panel, box]


func _button(text: String, width: float, height: float, font_size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, height)
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _line_edit(width: float, placeholder: String, value: String, font_size: int = 18) -> LineEdit:
	var e := LineEdit.new()
	e.custom_minimum_size = Vector2(width, 42)
	e.placeholder_text = placeholder
	e.text = value
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", font_size)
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
	col.add_theme_constant_override("separation", 8)
	center.add_child(col)

	var title := _label("CHƠI CHUNG NHIỀU NGƯỜI — LAN & ONLINE KHÁC MẠNG", 26, C_GOLD)
	col.add_child(title)

	var sub := _label("Tối đa 17 người cùng chơi · Hỗ trợ Online khác mạng (Mã Phòng LHR-...), LAN Wi-Fi, Radmin / Tailscale VPN.", 13, C_DIM)
	sub.custom_minimum_size = Vector2(1080, 0)
	col.add_child(sub)

	col.add_child(_build_character_bar())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)

	row.add_child(_build_host_panel())
	row.add_child(_build_join_panel())

	_status = _label("", 14, C_DIM)
	_status.custom_minimum_size = Vector2(1080, 38)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(_status)

	_back_btn = _button("Quay lại", 210, 42, 18)
	_back_btn.pressed.connect(_on_back_pressed)
	col.add_child(_center(_back_btn))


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
	icon.custom_minimum_size = Vector2(38, 38)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.material = mat
	bar.add_child(icon)

	var info := _label("Nhân vật: %s  ·  %s" % [GameState.get_character_name(), GameState.player_name], 14, C_TEXT)
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_OFF
	info.custom_minimum_size = Vector2(260, 0)
	bar.add_child(info)

	var change := _button("Đổi nhân vật", 140, 32, 14)
	change.name = "ChangeCharacterButton"
	change.pressed.connect(func() -> void:
		EventBus.request_open_character_select.emit("pick", "multi")
	)
	bar.add_child(change)
	return bar


func _build_host_panel() -> PanelContainer:
	var parts := _panel("TẠO PHÒNG (MÁY CHỦ · TỐI ĐA 17 NGƯỜI)", 520)
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]

	# Chọn chế độ tạo phòng: Online Khác Mạng + LAN (mặc định) hoặc LAN/VPN nhanh (UDP)
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	_mode_online_btn = _button("🌐 Online Khác Mạng + LAN", 232, 36, 14)
	_mode_online_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_online_btn.pressed.connect(func() -> void: _set_host_mode(true))
	mode_row.add_child(_mode_online_btn)

	_mode_lan_btn = _button("🏠 LAN / VPN Nhanh (UDP)", 220, 36, 14)
	_mode_lan_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_lan_btn.pressed.connect(func() -> void: _set_host_mode(false))
	mode_row.add_child(_mode_lan_btn)
	box.add_child(mode_row)

	_mode_hint = _label("", 12, C_OK)
	_mode_hint.custom_minimum_size = Vector2(470, 34)
	box.add_child(_mode_hint)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	var head_lbl := _label("Địa chỉ LAN / VPN của máy này (nếu chơi cùng mạng)", 12, C_DIM)
	head_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(head_lbl)
	var refresh := _button("↻", 36, 26, 14)
	refresh.tooltip_text = "Quét lại địa chỉ mạng LAN / Radmin / Tailscale"
	refresh.pressed.connect(_refresh_endpoints)
	head.add_child(refresh)
	box.add_child(head)

	_endpoint_box = VBoxContainer.new()
	_endpoint_box.add_theme_constant_override("separation", 4)
	box.add_child(_endpoint_box)

	var port_row := HBoxContainer.new()
	port_row.alignment = BoxContainer.ALIGNMENT_CENTER
	port_row.add_theme_constant_override("separation", 10)
	var plbl := _label("Cổng:", 14, C_DIM)
	plbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	port_row.add_child(plbl)
	_host_port = _line_edit(140, "7000", str(DEFAULT_PORT), 18)
	_host_port.custom_minimum_size = Vector2(140, 36)
	port_row.add_child(_host_port)
	box.add_child(port_row)

	_host_btn = _button("🌐 Tạo phòng Online + LAN", 380, 48, 20)
	_host_btn.pressed.connect(_on_host_pressed)
	box.add_child(_center(_host_btn))

	_fw_btn = _button("Mở tường lửa Windows (TCP + UDP)", 340, 34, 14)
	_fw_btn.pressed.connect(_on_firewall_pressed)
	box.add_child(_center(_fw_btn))

	_set_host_mode(true)
	_refresh_endpoints()
	return panel


func _set_host_mode(online_mode: bool) -> void:
	_host_online_mode = online_mode
	if _mode_online_btn and _mode_lan_btn:
		_mode_online_btn.add_theme_color_override("font_color", C_GOLD if online_mode else C_DIM)
		_mode_lan_btn.add_theme_color_override("font_color", C_GOLD if not online_mode else C_DIM)
	if _mode_hint:
		if online_mode:
			_mode_hint.text = "Tạo phòng xong game sẽ TỰ CẤP Mã Phòng (LHR-xxxx) & chép sẵn để gửi bạn khác mạng (4G / Wi-Fi khác). Bạn cùng Wi-Fi vẫn tìm phòng bình thường!"
			_mode_hint.add_theme_color_override("font_color", C_OK)
		else:
			_mode_hint.text = "Chế độ UDP siêu nhẹ cho người chơi cùng Wi-Fi, mạng LAN hoặc cùng nhóm Radmin VPN / Tailscale."
			_mode_hint.add_theme_color_override("font_color", C_VPN)
	if _host_btn:
		_host_btn.text = "🌐 Tạo phòng Online + LAN" if online_mode else "🏠 Tạo phòng LAN / VPN"


func _build_join_panel() -> PanelContainer:
	var parts := _panel("VÀO PHÒNG (CÙNG MẠNG HOẶC KHÁC MẠNG)", 520)
	var panel: PanelContainer = parts[0]
	var box: VBoxContainer = parts[1]

	_scan_btn = _button("🔍 Tìm phòng quanh đây (LAN / VPN)", 380, 42, 17)
	_scan_btn.pressed.connect(_on_scan_pressed)
	box.add_child(_center(_scan_btn))

	_room_list = VBoxContainer.new()
	_room_list.add_theme_constant_override("separation", 5)
	box.add_child(_room_list)

	_known_box = VBoxContainer.new()
	_known_box.add_theme_constant_override("separation", 5)
	box.add_child(_known_box)

	box.add_child(_label("Nhập Mã Phòng Online (LHR-...), link wss:// hoặc IP:Cổng", 12, C_DIM))

	var ip_row := HBoxContainer.new()
	ip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ip_row.add_theme_constant_override("separation", 6)
	_ip_edit = _line_edit(390, "LHR-xxxx · wss://... · 192.168.1.10 · 26.x.x.x", "", 16)
	ip_row.add_child(_ip_edit)
	var paste_btn := _button("📋 Dán", 74, 42, 14)
	paste_btn.tooltip_text = "Dán Mã Phòng hoặc IP từ bộ nhớ tạm"
	paste_btn.pressed.connect(_on_paste_pressed)
	ip_row.add_child(paste_btn)
	box.add_child(ip_row)

	var jport_row := HBoxContainer.new()
	jport_row.alignment = BoxContainer.ALIGNMENT_CENTER
	jport_row.add_theme_constant_override("separation", 10)
	var jlbl := _label("Cổng (nếu chỉ nhập IP):", 12, C_DIM)
	jlbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	jport_row.add_child(jlbl)
	_join_port = _line_edit(130, "7000", str(DEFAULT_PORT), 17)
	_join_port.custom_minimum_size = Vector2(130, 36)
	jport_row.add_child(_join_port)
	box.add_child(jport_row)

	_join_btn = _button("Vào phòng", 360, 48, 20)
	_join_btn.pressed.connect(_on_join_pressed)
	box.add_child(_center(_join_btn))

	return panel


func _on_paste_pressed() -> void:
	var clip := DisplayServer.clipboard_get().strip_edges()
	if clip == "":
		_set_status("Bộ nhớ tạm đang trống.", C_DIM)
		return
	_ip_edit.text = clip
	_set_status("Đã dán: %s — bấm Vào phòng để kết nối." % clip, C_OK)


func _set_status(text: String, color: Color) -> void:
	if _status:
		_status.text = text
		_status.add_theme_color_override("font_color", color)


func _refresh_known_rooms() -> void:
	if _known_box == null:
		return
	for c in _known_box.get_children():
		_known_box.remove_child(c)
		c.queue_free()
	var known := NetworkManager.get_known_hosts()
	if known.is_empty():
		return
	_known_box.add_child(_label("Phòng đã từng vào", 12, C_DIM))
	var shown := 0
	for h in known:
		if shown >= KNOWN_SHOWN_MAX:
			break
		shown += 1
		var ip := String(h["ip"])
		var port := int(h["port"])
		var tr := String(h.get("transport", "enet"))
		var nm := String(h["name"])
		if nm == "":
			nm = "Phòng Online" if tr == "ws" else "Phòng LAN"
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var tag := "Online" if String(h["kind"]) == "online" else NetworkManager.kind_label(String(h["kind"]))
		var addr_txt := ip if (ip.begins_with("LHR-") or ip.begins_with("SRV-") or ip.begins_with("ws")) else ("%s:%d" % [ip, port])
		var btn := _button("%s  ·  %s  —  %s" % [nm, tag, addr_txt], 390, 32, 13)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: _join_room(ip, port, tr))
		row.add_child(btn)
		var del := _button("✕", 32, 32, 13)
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
	if _mode_online_btn:
		_mode_online_btn.disabled = not on
	if _mode_lan_btn:
		_mode_lan_btn.disabled = not on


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
		if shown >= 3:
			break
		var ip := String(e["ip"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var kind_lbl := _label(NetworkManager.kind_label(kind), 12, C_VPN if kind != "lan" else C_DIM)
		kind_lbl.custom_minimum_size = Vector2(92, 0)
		kind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(kind_lbl)

		var ip_lbl := _label(ip, 16, C_OK)
		ip_lbl.custom_minimum_size = Vector2(220, 0)
		ip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ip_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
		ip_lbl.tooltip_text = ip
		row.add_child(ip_lbl)

		var copy := _button("Chép", 60, 26, 12)
		copy.pressed.connect(func() -> void: _copy_endpoint(ip))
		row.add_child(copy)

		_endpoint_box.add_child(row)
		shown += 1

	if shown == 0:
		_endpoint_box.add_child(_label("Không thấy LAN/VPN — vẫn có thể tạo phòng Online bằng Mã Phòng.", 12, C_WARN))


func _copy_endpoint(ip: String) -> void:
	var port := _read_port(_host_port)
	DisplayServer.clipboard_set("%s:%d" % [ip, port])
	_set_status("Đã chép %s:%d — gửi cho bạn cùng mạng / VPN." % [ip, port], C_OK)


# --- Nhập liệu ---------------------------------------------------------------

func _read_port(edit: LineEdit) -> int:
	var txt := edit.text.strip_edges()
	if not txt.is_valid_int():
		return DEFAULT_PORT
	var p := txt.to_int()
	if p < 1024 or p > 65535:
		return DEFAULT_PORT
	return p


# --- Tạo phòng ---------------------------------------------------------------

func _on_host_pressed() -> void:
	if _busy:
		return
	var port := _read_port(_host_port)
	var err: Error
	if _host_online_mode:
		err = NetworkManager.host_online_game(port, true, true)
	else:
		err = NetworkManager.host_game(port)
	if err != OK:
		_set_status("Không mở được cổng %d. Cổng có thể đang bận — thử 7001 hoặc 7100." % port, C_WARN)
		return

	var beacon_ok := NetworkManager.start_lan_beacon(port)
	_busy = true
	_set_controls_enabled(false)
	if _host_online_mode:
		_set_status("Đã mở phòng Online + LAN (cổng %d, tối đa 17 người). Đang lấy Mã Phòng khác mạng..." % port, C_OK)
	elif beacon_ok:
		_set_status("Đã mở phòng LAN ở cổng %d (tối đa 17 người). Đang vào thế giới..." % port, C_OK)
	else:
		_set_status("Đã mở phòng LAN cổng %d — bạn bè hãy nhập IP %s:%d để vào." % [port, NetworkManager.get_primary_lan_ip(), port], C_WARN)
	EventBus.request_start_multiplayer.emit(true, NetworkManager.get_primary_lan_ip(), port)


# --- Vào phòng ---------------------------------------------------------------

func _on_scan_pressed() -> void:
	if _scanning or _busy:
		return
	_scanning = true
	_scan_btn.disabled = true
	_set_status("Đang dò phòng quanh đây (LAN / VPN)...", C_GOLD)
	_spin_scan_button()

	var hosts: Array = await NetworkManager.scan_lan_hosts(1.8)

	_scanning = false
	if not is_inside_tree():
		return
	_scan_btn.disabled = false
	_scan_btn.text = "🔍 Tìm phòng quanh đây (LAN / VPN)"

	for c in _room_list.get_children():
		c.queue_free()
	_refresh_known_rooms()

	if hosts.is_empty():
		if NetworkManager.has_vpn_adapter():
			_set_status("Không thấy phòng LAN. Nếu chơi khác mạng hãy dán Mã Phòng (LHR-...) hoặc nhập IP Radmin/Tailscale vào ô bên dưới.", C_WARN)
		else:
			_set_status("Không thấy phòng cùng mạng. Nếu bạn ở khác mạng hãy xin Mã Phòng (LHR-...) từ chủ phòng rồi dán vào ô bên dưới!", C_WARN)
		return

	for h in hosts:
		var kind := String(h["kind"])
		var tr := String(h.get("transport", "enet"))
		var pcount := int(h.get("players", 1))
		var tr_badge := "Online/LAN" if tr == "ws" else NetworkManager.kind_label(kind)
		var txt := "%s · %s (%d/17) — %s:%d" % [String(h["name"]), tr_badge, pcount, String(h["ip"]), int(h["port"])]
		var btn := _button(txt, 460, 36, 14)
		var hip := String(h["ip"])
		var hport := int(h["port"])
		btn.pressed.connect(func() -> void: _join_room(hip, hport, tr))
		_room_list.add_child(btn)

	_set_status("Thấy %d phòng — bấm vào phòng để tham gia ngay." % hosts.size(), C_OK)


func _spin_scan_button() -> void:
	var frames := ["Đang quét", "Đang quét.", "Đang quét..", "Đang quét..."]
	var i := 0
	while _scanning and is_inside_tree() and is_instance_valid(_scan_btn):
		_scan_btn.text = frames[i % frames.size()]
		i += 1
		await get_tree().create_timer(0.25).timeout


func _join_room(ip: String, port: int, transport_hint: String = "") -> void:
	_ip_edit.text = ip
	_join_port.text = str(port)
	_start_join(transport_hint)


func _on_join_pressed() -> void:
	_start_join("")


func _start_join(transport_hint: String = "") -> void:
	if _busy:
		return

	var raw := _ip_edit.text.strip_edges()
	if raw.is_empty():
		_set_status("Nhập Mã Phòng (LHR-...), link wss:// hoặc IP máy chủ, hoặc bấm Tìm phòng.", C_WARN)
		return

	var port := _read_port(_join_port)
	var parsed := NetworkManager.parse_join_target(raw, port)
	if not bool(parsed.get("valid", false)):
		_set_status("'%s' không hợp lệ — hãy nhập Mã Phòng (LHR-xxxx), link wss:// hoặc IP:Cổng." % raw, C_WARN)
		return

	var err := NetworkManager.join_smart(raw, port, transport_hint)
	if err != OK:
		_set_status("Không gửi được yêu cầu kết nối tới '%s'." % raw, C_WARN)
		return

	_pending_ip = String(parsed.get("display", raw))
	_pending_port = int(parsed.get("port", port))
	_pending_transport = NetworkManager.active_transport
	_connect_timer = CONNECT_TIMEOUT
	_connect_elapsed = 0.0
	_tried_ws_fallback = false
	_busy = true
	_set_controls_enabled(false)
	var mode_txt := "Online Khác Mạng" if _pending_transport == "ws" else "LAN / VPN"
	_set_status("Đang kết nối (%s) tới %s..." % [mode_txt, _pending_ip], C_GOLD)


func _timeout_message() -> String:
	if _pending_transport == "ws":
		return "Không vào được phòng Online '%s'. Kiểm tra: (1) chủ phòng vẫn đang mở phòng, (2) gõ đúng Mã Phòng (LHR-...), (3) kết nối mạng ổn định." % _pending_ip
	var kind := NetworkManager.ip_kind(_pending_ip)
	if kind == "radmin" or kind == "vpn":
		return "Không tới được %s:%d. Kiểm tra: (1) hai máy vào cùng mạng VPN, (2) chủ phòng đã bấm Tạo phòng, (3) mở tường lửa Windows." % [_pending_ip, _pending_port]
	if kind == "lan":
		return "Không tới được %s:%d. Kiểm tra: (1) chủ phòng đã bấm Tạo phòng, (2) hai máy cùng Wi-Fi, (3) bấm 'Mở tường lửa Windows' ở máy chủ." % [_pending_ip, _pending_port]
	return "Không tới được %s:%d. Nếu chơi khác mạng, hãy nhờ chủ phòng chọn 'Online Khác Mạng + LAN' rồi gửi Mã Phòng (LHR-xxxx)!" % [_pending_ip, _pending_port]


func _on_connected_to_server() -> void:
	if not _busy:
		return
	_busy = false
	NetworkManager.pending_ws_fallback_url = ""
	_set_status("Đã kết nối! Đang tải thế giới...", C_OK)
	EventBus.request_start_multiplayer.emit(false, _pending_ip, _pending_port)


func _on_connection_failed() -> void:
	if not _busy:
		return
	# Nếu đang thử ENet và có URL WebSocket dự phòng -> thử ngay thay vì báo lỗi sớm
	if not _tried_ws_fallback and _pending_transport == "enet" and NetworkManager.pending_ws_fallback_url != "":
		_tried_ws_fallback = true
		var ws_url := NetworkManager.pending_ws_fallback_url
		NetworkManager.pending_ws_fallback_url = ""
		_pending_transport = "ws"
		_set_status("Chuyển sang kết nối Online/WebSocket (%s)..." % ws_url, C_VPN)
		if NetworkManager.join_ws_game(ws_url, _pending_ip) == OK:
			return
	_cancel_connecting(_timeout_message())


func _cancel_connecting(msg: String) -> void:
	_busy = false
	_pending_ip = ""
	NetworkManager.pending_ws_fallback_url = ""
	NetworkManager.close_connection()
	if not is_inside_tree():
		return
	_set_controls_enabled(true)
	_set_status(msg, C_WARN)


# --- Tường lửa ---------------------------------------------------------------

func _on_firewall_pressed() -> void:
	var port := _read_port(_host_port)
	if OS.get_name() != "Windows":
		_set_status("Chỉ áp dụng cho Windows. Hãy mở cổng %d (TCP + UDP) trong firewall." % port, C_DIM)
		return

	var udp_ports := "%d" % port
	if port != NetworkManager.DISCOVERY_PORT:
		udp_ports += ",%d" % NetworkManager.DISCOVERY_PORT
	var rule_udp := "PrimalLandsUDP%d" % port
	var rule_tcp := "PrimalLandsTCP%d" % port
	var cmd := "netsh advfirewall firewall add rule name=%s dir=in action=allow protocol=UDP localport=%s; netsh advfirewall firewall add rule name=%s dir=in action=allow protocol=TCP localport=%d" % [rule_udp, udp_ports, rule_tcp, port]
	var ps := "Start-Process -FilePath powershell -Verb RunAs -ArgumentList '-NoProfile','-Command','%s'" % cmd
	var pid := OS.create_process("powershell", ["-NoProfile", "-WindowStyle", "Hidden", "-Command", ps])
	if pid <= 0:
		DisplayServer.clipboard_set(cmd)
		_set_status("Không mở được UAC. Lệnh đã được chép — dán vào PowerShell (Admin).", C_WARN)
		return
	_set_status("Đã yêu cầu mở cổng %d (TCP + UDP) & dò phòng %d — bấm Yes ở hộp thoại UAC." % [port, NetworkManager.DISCOVERY_PORT], C_OK)


func _on_back_pressed() -> void:
	_busy = false
	_pending_ip = ""
	NetworkManager.close_connection()
	EventBus.request_back_to_menu.emit()
