# NetworkManager.gd
extends Node

## Quản lý kết nối nhiều người chơi (tối đa 17 người: 1 Máy chủ + 16 Khách):
## - Mạng LAN / Wi-Fi / Radmin VPN / Tailscale / ZeroTier (ENet UDP hoặc WebSocket).
## - Online Khác Mạng (Internet): WebSocketMultiplayerPeer (ws:// & wss://, đệm 1MB)
##   kết hợp Đường hầm đám mây tự động (Mã Phòng LHR-xxxx không cần cài thêm phần mềm)
##   và tự động mở cổng router qua UPnP.

const DEFAULT_PORT = 7000
const MAX_CLIENTS = 16

## Cổng UDP cố định dùng để dò phòng trong LAN/VPN (không phải cổng chơi).
const DISCOVERY_PORT = 7013
const DISCOVERY_MAGIC = "PRIMAL_LANDS_DISC"

const SIG_SCRIPTS := ["res://scripts/world.gd", "res://scripts/player.gd"]

signal version_mismatch(local_sig: String, host_sig: String)
signal online_tunnel_ready(room_code: String, public_url: String)
signal online_tunnel_status(status_text: String, is_error: bool)
signal upnp_ready(external_ip: String, port: int)

var last_join_error := ""
var _build_sig := ""

const VPN_HINTS := ["radmin", "tailscale", "zerotier", "hamachi", "vpn", "wireguard", "openvpn"]

var peer: MultiplayerPeer = null
var active_transport := "enet"       # "enet" | "ws"
var active_port: int = DEFAULT_PORT
var online_room_code := ""
var online_public_url := ""
var upnp_external_ip := ""
var pending_ws_fallback_url := ""

var _beacon: PacketPeerUDP = null
var _beacon_game_port: int = DEFAULT_PORT

const KNOWN_HOSTS_PATH := "user://lan_hosts.json"
const KNOWN_HOSTS_MAX := 8
var _known_hosts: Array = []
var _pending_ip := ""
var _pending_port := DEFAULT_PORT
var _pending_transport := "enet"

# Đường hầm đám mây (SSH Reverse WebSocket) & UPnP chạy trên luồng nền (không đơ game)
var _tunnel_pid: int = -1
var _tunnel_thread: Thread = null
var _tunnel_stop := false
var _tunnel_port: int = DEFAULT_PORT
var _upnp_thread: Thread = null


func _ready() -> void:
	set_process(true)
	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)
	_load_known_hosts()


func _exit_tree() -> void:
	close_connection()


func get_connected_player_count() -> int:
	if not multiplayer.has_multiplayer_peer():
		return 1
	var mp := multiplayer.multiplayer_peer
	if mp is OfflineMultiplayerPeer or mp.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return 1
	return 1 + multiplayer.get_peers().size()


# --- Phòng đã từng vào -------------------------------------------------------

func get_known_hosts() -> Array:
	var out: Array = []
	for h in _known_hosts:
		var ip := String(h.get("ip", ""))
		if ip == "":
			continue
		var tr := String(h.get("transport", "enet"))
		out.append({
			"name": String(h.get("name", "")),
			"ip": ip,
			"port": int(h.get("port", DEFAULT_PORT)),
			"transport": tr,
			"kind": "online" if (tr == "ws" and (ip.begins_with("LHR-") or ip.begins_with("SRV-") or ip.begins_with("wss://") or ip.begins_with("ws://"))) else ip_kind(ip),
		})
	return out


func remember_host(ip: String, port: int = DEFAULT_PORT, name: String = "", transport: String = "enet") -> void:
	ip = ip.strip_edges()
	if ip == "" or ip == "127.0.0.1" or ip.begins_with("0.") or ip.begins_with("ws://127.0.0.1"):
		return
	var kept: Array = []
	var old_name := ""
	for h in _known_hosts:
		if String(h.get("ip", "")) == ip and int(h.get("port", DEFAULT_PORT)) == port:
			old_name = String(h.get("name", ""))
			continue
		kept.append(h)
	if name == "":
		name = old_name
	kept.push_front({"ip": ip, "port": port, "name": name, "transport": transport})
	if kept.size() > KNOWN_HOSTS_MAX:
		kept.resize(KNOWN_HOSTS_MAX)
	_known_hosts = kept
	_save_known_hosts()


func forget_host(ip: String, port: int = DEFAULT_PORT) -> void:
	var kept: Array = []
	for h in _known_hosts:
		if String(h.get("ip", "")) == ip and int(h.get("port", DEFAULT_PORT)) == port:
			continue
		kept.append(h)
	if kept.size() == _known_hosts.size():
		return
	_known_hosts = kept
	_save_known_hosts()


func _load_known_hosts() -> void:
	_known_hosts = []
	if not FileAccess.file_exists(KNOWN_HOSTS_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(KNOWN_HOSTS_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	var arr = data.get("hosts", [])
	if typeof(arr) != TYPE_ARRAY:
		return
	for h in arr:
		if typeof(h) != TYPE_DICTIONARY:
			continue
		var ip := String(h.get("ip", "")).strip_edges()
		if ip == "":
			continue
		_known_hosts.append({
			"ip": ip,
			"port": int(h.get("port", DEFAULT_PORT)),
			"name": String(h.get("name", "")),
			"transport": String(h.get("transport", "enet")),
		})
	if _known_hosts.size() > KNOWN_HOSTS_MAX:
		_known_hosts.resize(KNOWN_HOSTS_MAX)


func _save_known_hosts() -> void:
	var f := FileAccess.open(KNOWN_HOSTS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"hosts": _known_hosts}))
	f.close()


func get_build_sig() -> String:
	if _build_sig != "":
		return _build_sig
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for path in SIG_SCRIPTS:
		var scr := load(path) as Script
		var names: PackedStringArray = []
		if scr != null:
			for m in scr.get_script_method_list():
				names.append(String(m.get("name", "")))
		names.sort()
		ctx.update((",".join(names) + ";").to_utf8_buffer())
	_build_sig = ctx.finish().hex_encode().substr(0, 12)
	return _build_sig


func _on_connected_to_server() -> void:
	if multiplayer.is_server():
		return
	pending_ws_fallback_url = ""
	remember_host(_pending_ip, _pending_port, "", _pending_transport)
	rpc_id(1, "_net_hello", get_build_sig())


@rpc("any_peer", "call_remote", "reliable")
func _net_hello(client_sig: String) -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	var my_sig := get_build_sig()
	var ok := client_sig == my_sig
	if not ok:
		print("[NET] LỆCH PHIÊN BẢN: máy chủ=%s, client #%d=%s" % [my_sig, sender, client_sig])
		GameState.message_requested.emit(
			"Có người vào phòng dùng bản game khác (%s) — hãy gửi họ bản mới nhất!" % client_sig,
			Color("ff6b6b")
		)
	rpc_id(sender, "_net_hello_result", ok, my_sig)


@rpc("authority", "call_remote", "reliable")
func _net_hello_result(ok: bool, host_sig: String) -> void:
	if ok:
		return
	var my_sig := get_build_sig()
	last_join_error = "Hai máy đang dùng phiên bản game khác nhau (máy bạn: %s · máy chủ: %s). Hãy dùng chung một bản game mới nhất rồi vào lại." % [my_sig, host_sig]
	print("[NET] ", last_join_error)
	version_mismatch.emit.call_deferred(my_sig, host_sig)


# --- Tạo phòng & Vào phòng (ENet LAN + WebSocket Online Khác Mạng) -----------

func host_game(port: int = DEFAULT_PORT) -> Error:
	close_connection()
	last_join_error = ""
	var enet := ENetMultiplayerPeer.new()
	var error := enet.create_server(port, MAX_CLIENTS)
	if error != OK:
		print("Lỗi tạo Server LAN: ", error)
		return error
	peer = enet
	active_transport = "enet"
	active_port = port
	multiplayer.multiplayer_peer = peer
	print("Đã khởi tạo Host LAN (tối đa %d khách) tại port: %d" % [MAX_CLIENTS, port])
	return OK


## Tạo phòng Online Khác Mạng + LAN dùng WebSocketMultiplayerPeer (ws:// & wss://).
## Cùng một phòng nhận đồng thời bạn trong LAN/Wi-Fi lẫn bạn khác mạng qua Mã Phòng Online!
func host_online_game(port: int = DEFAULT_PORT, enable_tunnel: bool = true, enable_upnp: bool = true) -> Error:
	close_connection()
	last_join_error = ""
	var ws := WebSocketMultiplayerPeer.new()
	ws.inbound_buffer_size = 1048576
	ws.outbound_buffer_size = 1048576
	ws.max_queued_packets = 4096
	var error := ws.create_server(port)
	if error != OK:
		print("Lỗi tạo Server Online (WebSocket): ", error)
		return error
	peer = ws
	active_transport = "ws"
	active_port = port
	multiplayer.multiplayer_peer = peer
	print("Đã khởi tạo Host Online + LAN (WebSocket, tối đa %d khách) tại port: %d" % [MAX_CLIENTS, port])
	if enable_tunnel and DisplayServer.get_name() != "headless":
		start_cloud_tunnel(port)
	if enable_upnp and DisplayServer.get_name() != "headless":
		start_upnp_mapping_async(port, "TCP")
	return OK


func join_game(ip: String, port: int = DEFAULT_PORT) -> Error:
	close_connection()
	last_join_error = ""
	_pending_ip = ip.strip_edges()
	_pending_port = port
	_pending_transport = "enet"
	var enet := ENetMultiplayerPeer.new()
	var error := enet.create_client(_pending_ip, port)
	if error != OK:
		print("Lỗi kết nối tới Host LAN: ", error)
		return error
	peer = enet
	active_transport = "enet"
	active_port = port
	multiplayer.multiplayer_peer = peer
	print("Đang kết nối tới Host (ENet): ", _pending_ip, ":", port)
	return OK


func join_ws_game(ws_url: String, display_label: String = "") -> Error:
	close_connection()
	last_join_error = ""
	var clean_url := ws_url.strip_edges()
	_pending_ip = display_label if display_label != "" else clean_url
	_pending_port = DEFAULT_PORT
	_pending_transport = "ws"
	var ws := WebSocketMultiplayerPeer.new()
	ws.inbound_buffer_size = 1048576
	ws.outbound_buffer_size = 1048576
	ws.max_queued_packets = 4096
	var error := ws.create_client(clean_url)
	if error != OK:
		print("Lỗi kết nối tới Host Online (WebSocket): ", clean_url, " -> ", error)
		return error
	peer = ws
	active_transport = "ws"
	multiplayer.multiplayer_peer = peer
	print("Đang kết nối tới Host Online (WebSocket): ", clean_url)
	return OK


## Phân tích mọi kiểu nhập của người chơi:
## - Mã phòng Online: "LHR-abcd1234" -> wss://abcd1234.lhr.life
## - Mã phòng dự phòng: "SRV-abcd1234" -> wss://abcd1234.serveousercontent.com
## - Đường dẫn đầy đủ: wss://..., ws://..., https://..., http://...
## - Tên miền / Tunnel: 0.tcp.ap.ngrok.io:14321, myroom.lhr.life, play.example.com:7000
## - IP:Cổng hoặc IP thuần: 192.168.1.10:7000, 26.83.44.221, 100.75.10.2
static func parse_join_target(raw: String, fallback_port: int = DEFAULT_PORT) -> Dictionary:
	var s := raw.strip_edges()
	if s.is_empty():
		return {"valid": false}
	var up := s.to_upper()
	if up.begins_with("LHR-") and s.length() > 4:
		var sub := s.substr(4).strip_edges().to_lower()
		return {"valid": true, "mode": "ws", "url": "wss://%s.lhr.life" % sub, "host": "%s.lhr.life" % sub, "port": 443, "display": "LHR-" + sub}
	if up.begins_with("SRV-") and s.length() > 4:
		var sub := s.substr(4).strip_edges().to_lower()
		return {"valid": true, "mode": "ws", "url": "wss://%s.serveousercontent.com" % sub, "host": "%s.serveousercontent.com" % sub, "port": 443, "display": "SRV-" + sub}
	if s.begins_with("wss://") or s.begins_with("ws://"):
		return {"valid": true, "mode": "ws", "url": s, "host": s, "port": fallback_port, "display": s}
	if s.begins_with("https://"):
		var u := "wss://" + s.substr(8)
		return {"valid": true, "mode": "ws", "url": u, "host": s.substr(8), "port": 443, "display": u}
	if s.begins_with("http://"):
		var u := "ws://" + s.substr(7)
		return {"valid": true, "mode": "ws", "url": u, "host": s.substr(7), "port": 80, "display": u}

	var low := s.to_lower()
	if s.rfind(":") == -1 and (low.ends_with(".lhr.life") or low.ends_with(".serveousercontent.com") or low.ends_with(".trycloudflare.com") or low.contains(".ngrok")):
		var clean_h := s.trim_suffix("/")
		return {"valid": true, "mode": "ws", "url": "wss://" + clean_h, "host": clean_h, "port": 443, "display": clean_h}

	# Tách host:port nếu người chơi dán liền "192.168.1.10:7000" hoặc "domain:port"
	var host := s
	var port := fallback_port
	var colon := s.rfind(":")
	if colon > 0 and colon < s.length() - 1:
		var pstr := s.substr(colon + 1)
		if pstr.is_valid_int():
			var pval := pstr.to_int()
			if pval >= 1 and pval <= 65535:
				host = s.substr(0, colon)
				port = pval

	if host.is_empty() or host.contains(" "):
		return {"valid": false}

	# Chấp nhận cả IPv4 hợp lệ lẫn tên miền hợp lệ (có ít nhất 1 dấu chấm hoặc localhost)
	var is_valid_host := _is_ipv4(host) or host == "localhost" or (host.contains(".") and host.length() >= 4)
	if not is_valid_host:
		return {"valid": false}

	return {
		"valid": true,
		"mode": "auto",
		"url": "ws://%s:%d" % [host, port],
		"host": host,
		"port": port,
		"display": "%s:%d" % [host, port],
	}


static func _is_ipv4(ip: String) -> bool:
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


## Tự động chọn đúng giao thức (WebSocket Online hoặc ENet LAN) từ Mã phòng / Link / IP.
func join_smart(raw: String, fallback_port: int = DEFAULT_PORT, transport_hint: String = "") -> Error:
	var parsed := parse_join_target(raw, fallback_port)
	if not bool(parsed.get("valid", false)):
		return ERR_INVALID_PARAMETER
	pending_ws_fallback_url = ""
	var mode := String(parsed["mode"])
	if mode == "ws" or transport_hint == "ws":
		return join_ws_game(String(parsed["url"]), String(parsed["display"]))
	if transport_hint == "enet":
		return join_game(String(parsed["host"]), int(parsed["port"]))
	# mode == "auto": thử ENet trước, lưu sẵn URL WebSocket để tự chuyển sau 3.2s nếu Host mở phòng Online!
	var err := join_game(String(parsed["host"]), int(parsed["port"]))
	if err == OK:
		pending_ws_fallback_url = String(parsed["url"])
	return err


func close_connection() -> void:
	stop_lan_beacon()
	stop_cloud_tunnel()
	pending_ws_fallback_url = ""
	online_room_code = ""
	online_public_url = ""
	if peer:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


# --- Đường hầm đám mây không cần cài đặt (Windows OpenSSH -> localhost.run) --

func start_cloud_tunnel(port: int) -> void:
	stop_cloud_tunnel()
	_tunnel_stop = false
	_tunnel_port = port
	online_room_code = ""
	online_public_url = ""
	online_tunnel_status.emit("Đang tạo Mã Phòng Online Khác Mạng...", false)

	var pipe: Dictionary = OS.execute_with_pipe(
		"ssh",
		[
			"-o", "StrictHostKeyChecking=no",
			"-o", "UserKnownHostsFile=NUL",
			"-o", "BatchMode=yes",
			"-o", "ServerAliveInterval=25",
			"-o", "ConnectTimeout=10",
			"-R", "80:127.0.0.1:%d" % port,
			"nokey@localhost.run",
		],
		false
	)
	if pipe.is_empty() or int(pipe.get("pid", -1)) <= 0:
		online_tunnel_status.emit("Không chạy được đường hầm tự động (thiếu OpenSSH) — vẫn dùng được LAN / Radmin / Tailscale / UPnP.", true)
		return

	_tunnel_pid = int(pipe["pid"])
	var stdio: FileAccess = pipe.get("stdio")
	if stdio == null:
		return
	_tunnel_thread = Thread.new()
	_tunnel_thread.start(_tunnel_reader_worker.bind(stdio))


func _tunnel_reader_worker(stdio: FileAccess) -> void:
	var rx_lhr := RegEx.new()
	rx_lhr.compile("https://([a-zA-Z0-9-]+)\\.lhr\\.life")
	var rx_srv := RegEx.new()
	rx_srv.compile("https://([a-zA-Z0-9-]+)\\.serveousercontent\\.com")

	var found := false
	while not _tunnel_stop and stdio != null and stdio.is_open():
		var line := stdio.get_line()
		if line.is_empty():
			if stdio.eof_reached():
				break
			OS.delay_msec(40)
			continue
		if not found:
			var m1 := rx_lhr.search(line)
			if m1 != null:
				found = true
				var sub := m1.get_string(1).to_lower()
				call_deferred("_on_tunnel_url_detected", "LHR-" + sub, "wss://%s.lhr.life" % sub)
				continue
			var m2 := rx_srv.search(line)
			if m2 != null:
				found = true
				var sub := m2.get_string(1).to_lower()
				call_deferred("_on_tunnel_url_detected", "SRV-" + sub, "wss://%s.serveousercontent.com" % sub)


func _on_tunnel_url_detected(code: String, wss_url: String) -> void:
	if _tunnel_stop:
		return
	online_room_code = code
	online_public_url = wss_url
	print("[ONLINE] Mã Phòng Khác Mạng sẵn sàng: %s (%s)" % [code, wss_url])
	online_tunnel_ready.emit(code, wss_url)
	online_tunnel_status.emit("Mã Phòng Online sẵn sàng: %s" % code, false)


func stop_cloud_tunnel() -> void:
	_tunnel_stop = true
	if _tunnel_pid > 0:
		OS.kill(_tunnel_pid)
		_tunnel_pid = -1
	if _tunnel_thread != null:
		if _tunnel_thread.is_started():
			_tunnel_thread.wait_to_finish()
		_tunnel_thread = null


# --- Tự động mở cổng router UPnP (chạy nền) ---------------------------------

func start_upnp_mapping_async(port: int, proto: String = "TCP") -> void:
	if _upnp_thread != null and _upnp_thread.is_started():
		return
	_upnp_thread = Thread.new()
	_upnp_thread.start(_upnp_worker.bind(port, proto))


func _upnp_worker(port: int, proto: String) -> void:
	var upnp := UPNP.new()
	var d_err := upnp.discover(2000, 2, "InternetGatewayDevice")
	if d_err != UPNP.UPNP_RESULT_SUCCESS:
		return
	var gw := upnp.get_gateway()
	if gw == null or not gw.is_valid_gateway():
		return
	var m_err := upnp.add_port_mapping(port, port, "PrimalLands", proto)
	if m_err == UPNP.UPNP_RESULT_SUCCESS:
		var ext := upnp.query_external_address()
		if ext != "":
			call_deferred("_on_upnp_done", ext, port)


func _on_upnp_done(ext_ip: String, port: int) -> void:
	upnp_external_ip = ext_ip
	print("[UPnP] Đã tự mở cổng router %d -> IP công khai: %s" % [port, ext_ip])
	upnp_ready.emit(ext_ip, port)


# --- Địa chỉ IP & Phân loại Mạng (LAN / Radmin / Tailscale / ZeroTier) -------

func get_local_endpoints() -> Array:
	var out: Array = []
	for itf in IP.get_local_interfaces():
		if typeof(itf) != TYPE_DICTIONARY:
			continue
		var friendly := String(itf.get("friendly", ""))
		if friendly == "":
			friendly = String(itf.get("name", ""))
		for raw in itf.get("addresses", []):
			var ip := String(raw)
			if ip.find(":") != -1 or ip == "127.0.0.1" or ip.begins_with("169.254."):
				continue
			out.append({
				"ip": ip,
				"adapter": friendly,
				"kind": _kind_from_adapter(friendly, ip),
			})
	return out


func get_reachable_ips() -> Array[String]:
	var out: Array[String] = []
	for e in get_local_endpoints():
		if e["kind"] != "other":
			out.append(String(e["ip"]))
	return out


func get_local_lan_ips() -> Array[String]:
	var out: Array[String] = []
	for e in get_local_endpoints():
		if e["kind"] == "lan":
			out.append(String(e["ip"]))
	return out


func get_primary_lan_ip() -> String:
	var eps := get_local_endpoints()
	for e in eps:
		if e["kind"] == "lan":
			return String(e["ip"])
	for e in eps:
		if e["kind"] != "other":
			return String(e["ip"])
	return "127.0.0.1"


func has_vpn_adapter() -> bool:
	for e in get_local_endpoints():
		if e["kind"] in ["radmin", "tailscale", "zerotier", "vpn"]:
			return true
	return false


func _is_tailscale_ip(ip: String) -> bool:
	var parts := ip.split(".")
	if parts.size() != 4 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return false
	return int(parts[0]) == 100 and int(parts[1]) >= 64 and int(parts[1]) <= 127


func _kind_from_adapter(friendly: String, ip: String) -> String:
	var low := friendly.to_lower()
	if low.find("tailscale") != -1 or _is_tailscale_ip(ip):
		return "tailscale"
	if low.find("zerotier") != -1:
		return "zerotier"
	for hint in VPN_HINTS:
		if low.find(hint) != -1:
			return "radmin" if hint == "radmin" else "vpn"
	if ip.begins_with("26."):
		return "radmin"
	if ip.begins_with("25."):
		return "vpn"
	if is_lan_ip(ip):
		return "lan"
	return "other"


func is_lan_ip(ip: String) -> bool:
	var parts := ip.strip_edges().split(".")
	if parts.size() != 4:
		return false
	for p in parts:
		if not p.is_valid_int():
			return false
	var a := int(parts[0])
	var b := int(parts[1])
	if a == 10:
		return true
	if a == 192 and b == 168:
		return true
	if a == 172 and b >= 16 and b <= 31:
		return true
	return false


func ip_kind(ip: String) -> String:
	if is_lan_ip(ip):
		return "lan"
	if ip.begins_with("26."):
		return "radmin"
	if _is_tailscale_ip(ip):
		return "tailscale"
	if ip.begins_with("25."):
		return "vpn"
	if ip == "127.0.0.1":
		return "local"
	return "other"


func kind_label(kind: String) -> String:
	match kind:
		"online":
			return "Online Khác Mạng"
		"lan":
			return "LAN / Wi-Fi"
		"radmin":
			return "Radmin VPN"
		"tailscale":
			return "Tailscale VPN"
		"zerotier":
			return "ZeroTier VPN"
		"vpn":
			return "VPN"
		"local":
			return "Cùng máy"
		_:
			return "Internet"


func is_reachable_ip(ip: String) -> bool:
	var k := ip_kind(ip)
	if k in ["lan", "radmin", "tailscale", "vpn", "local"]:
		return true
	return has_vpn_adapter()


# --- Dò phòng trong LAN / VPN (UDP broadcast + unicast) ----------------------

func start_lan_beacon(game_port: int) -> bool:
	stop_lan_beacon()
	var sock := PacketPeerUDP.new()
	var err := sock.bind(DISCOVERY_PORT, "0.0.0.0")
	if err != OK:
		print("[LAN] không mở được cổng dò phòng ", DISCOVERY_PORT, " -> ", err)
		return false
	sock.set_broadcast_enabled(true)
	_beacon = sock
	_beacon_game_port = game_port
	return true


func stop_lan_beacon() -> void:
	if _beacon:
		_beacon.close()
		_beacon = null


func _process(_delta: float) -> void:
	if _beacon == null:
		return
	while _beacon.get_available_packet_count() > 0:
		var raw := _beacon.get_packet().get_string_from_utf8()
		var from_ip := _beacon.get_packet_ip()
		var from_port := _beacon.get_packet_port()
		if raw != DISCOVERY_MAGIC or from_ip == "":
			continue
		_beacon.set_dest_address(from_ip, from_port)
		var reply := "%s|%s|%d|%s|%d" % [DISCOVERY_MAGIC, GameState.player_name, _beacon_game_port, active_transport, get_connected_player_count()]
		_beacon.put_packet(reply.to_utf8_buffer())


func scan_lan_hosts(duration: float = 1.8) -> Array:
	var by_addr := {}
	var sock := PacketPeerUDP.new()
	var err := sock.bind(0, "0.0.0.0")
	if err != OK:
		print("[LAN] không mở được socket dò phòng -> ", err)
		return []

	sock.set_broadcast_enabled(true)
	var targets := _broadcast_targets()
	var unicast: Array[String] = []
	for kh in get_known_hosts():
		var kip := String(kh["ip"])
		if _is_ipv4(kip) and not unicast.has(kip):
			unicast.append(kip)

	var deadline := Time.get_ticks_msec() + int(duration * 1000.0)
	var next_send := 0
	while Time.get_ticks_msec() < deadline:
		var now := Time.get_ticks_msec()
		if now >= next_send:
			next_send = now + 300
			for t in targets:
				sock.set_dest_address(t, DISCOVERY_PORT)
				sock.put_packet(DISCOVERY_MAGIC.to_utf8_buffer())
			for uip in unicast:
				sock.set_dest_address(uip, DISCOVERY_PORT)
				sock.put_packet(DISCOVERY_MAGIC.to_utf8_buffer())
		while sock.get_available_packet_count() > 0:
			var raw := sock.get_packet().get_string_from_utf8()
			var ip := sock.get_packet_ip()
			var parts := raw.split("|")
			if parts.size() < 3 or parts[0] != DISCOVERY_MAGIC:
				continue
			var tr := String(parts[3]) if parts.size() >= 4 else "enet"
			var pcount := int(parts[4]) if parts.size() >= 5 else 1
			var key := "%s|%s|%s" % [ip, parts[2], tr]
			if not by_addr.has(key):
				by_addr[key] = {
					"name": String(parts[1]),
					"ip": ip,
					"port": int(parts[2]),
					"transport": tr,
					"players": pcount,
					"kind": ip_kind(ip),
				}
				remember_host(ip, int(parts[2]), String(parts[1]), tr)
		await get_tree().process_frame

	sock.close()

	var found: Array = by_addr.values()
	var prefer_radmin := has_vpn_adapter()
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _kind_rank(String(a["kind"]), prefer_radmin) < _kind_rank(String(b["kind"]), prefer_radmin))
	return found


func _kind_rank(kind: String, prefer_radmin: bool) -> int:
	if prefer_radmin:
		match kind:
			"radmin", "tailscale", "zerotier":
				return 0
			"vpn":
				return 1
			"lan":
				return 2
			_:
				return 3
	match kind:
		"lan":
			return 0
		"radmin", "tailscale", "zerotier":
			return 1
		"vpn":
			return 2
		_:
			return 3


func _broadcast_targets() -> Array[String]:
	var out: Array[String] = ["255.255.255.255"]
	for ip in get_local_lan_ips():
		var parts := ip.split(".")
		if parts.size() == 4:
			var bcast := "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not out.has(bcast):
				out.append(bcast)
	return out
