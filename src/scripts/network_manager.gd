# NetworkManager.gd
extends Node

## Quản lý kết nối ENet + tự dò phòng trong LAN/VPN qua UDP broadcast.

const DEFAULT_PORT = 7000
const MAX_CLIENTS = 4

## Cổng UDP cố định dùng để dò phòng (không phải cổng chơi).
const DISCOVERY_PORT = 7013
const DISCOVERY_MAGIC = "PRIMAL_LANDS_DISC"

## Các script có đồng bộ mạng: Godot băm danh sách hàm @rpc của node để kiểm tra
## hai máy khớp nhau. Lệch bản -> "The rpc node checksum failed" -> Client đen
## màn hình, nên hai bên đối chiếu dấu vân tay này ngay khi vừa kết nối.
const SIG_SCRIPTS := ["res://scripts/world.gd", "res://scripts/player.gd"]

## Phát ra ở Client khi phát hiện máy chủ chạy bản game khác.
signal version_mismatch(local_sig: String, host_sig: String)

## Thông báo lỗi vào phòng gần nhất (để menu "Chơi chung" hiện lại cho người chơi).
var last_join_error := ""
var _build_sig := ""

## Tên adapter ảo coi như mạng riêng (kết nối được như LAN).
const VPN_HINTS := ["radmin", "tailscale", "zerotier", "hamachi", "vpn", "wireguard", "openvpn"]

var peer: ENetMultiplayerPeer

var _beacon: PacketPeerUDP = null
var _beacon_game_port: int = DEFAULT_PORT

## Phòng đã từng vào (lưu ở user://lan_hosts.json). Radmin VPN không chuyển gói
## broadcast nên "Tìm phòng" sẽ gửi thêm unicast thẳng tới các IP này để lần sau
## vẫn tìm thấy phòng dù không cùng Wi-Fi.
const KNOWN_HOSTS_PATH := "user://lan_hosts.json"
const KNOWN_HOSTS_MAX := 6
var _known_hosts: Array = []
var _pending_ip := ""
var _pending_port := DEFAULT_PORT


func _ready() -> void:
	set_process(true)
	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)
	_load_known_hosts()


# --- Phòng đã từng vào -------------------------------------------------------

## Danh sách phòng đã lưu: [{name, ip, port, kind}] (mới nhất đứng đầu).
func get_known_hosts() -> Array:
	var out: Array = []
	for h in _known_hosts:
		var ip := String(h.get("ip", ""))
		if ip == "":
			continue
		out.append({
			"name": String(h.get("name", "")),
			"ip": ip,
			"port": int(h.get("port", DEFAULT_PORT)),
			"kind": ip_kind(ip),
		})
	return out


## Ghi nhớ phòng vừa vào / vừa dò thấy để lần sau dò được cả qua Radmin VPN.
func remember_host(ip: String, port: int = DEFAULT_PORT, name: String = "") -> void:
	ip = ip.strip_edges()
	if ip == "" or ip == "127.0.0.1" or ip.begins_with("0."):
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
	kept.push_front({"ip": ip, "port": port, "name": name})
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
		})
	if _known_hosts.size() > KNOWN_HOSTS_MAX:
		_known_hosts.resize(KNOWN_HOSTS_MAX)


func _save_known_hosts() -> void:
	var f := FileAccess.open(KNOWN_HOSTS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"hosts": _known_hosts}))
	f.close()


## Mã định danh ngắn (12 ký tự hex) của bản game đang chạy — tự đổi khi thêm/bớt
## hàm trong world.gd hoặc player.gd, không cần nhớ tăng tay.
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
	remember_host(_pending_ip, _pending_port)
	rpc_id(1, "_net_hello", get_build_sig())


## Client gửi dấu bản game của mình ngay khi kết nối xong; Host so với dấu của
## mình rồi trả lời. Lệch bản thì Client báo lỗi rõ ràng và quay lại menu thay
## vì treo màn hình đen chờ snapshot mãi không tới.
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


func host_game(port: int = DEFAULT_PORT) -> Error:
	last_join_error = ""
	peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(port, MAX_CLIENTS)
	if error != OK:
		print("Lỗi tạo Server LAN: ", error)
		return error

	multiplayer.multiplayer_peer = peer
	print("Đã khởi tạo Host LAN tại port: ", port)
	return OK


func join_game(ip: String, port: int = DEFAULT_PORT) -> Error:
	last_join_error = ""
	_pending_ip = ip.strip_edges()
	_pending_port = port
	peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(ip, port)
	if error != OK:
		print("Lỗi kết nối tới Host LAN: ", error)
		return error

	multiplayer.multiplayer_peer = peer
	print("Đang kết nối tới LAN Host: ", ip, ":", port)
	return OK


func close_connection() -> void:
	stop_lan_beacon()
	if peer:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


# --- Địa chỉ IP --------------------------------------------------------------

## Danh sách địa chỉ máy này có thể dùng để người khác kết nối tới.
## Trả về [{ip, adapter, kind}] với kind = "lan" | "radmin" | "vpn" | "other".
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


## Chỉ các địa chỉ dùng để chơi chung được (LAN + mạng ảo như Radmin).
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
		if e["kind"] == "radmin" or e["kind"] == "vpn":
			return true
	return false


func _kind_from_adapter(friendly: String, ip: String) -> String:
	var low := friendly.to_lower()
	for hint in VPN_HINTS:
		if low.find(hint) != -1:
			return "radmin" if hint == "radmin" else "vpn"
	if ip.begins_with("26."):
		return "radmin"
	if is_lan_ip(ip):
		return "lan"
	return "other"


## 10.x.x.x / 172.16-31.x.x / 192.168.x.x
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


## Phân loại một IP chỉ từ dải địa chỉ (dùng cho phòng tìm được, không biết adapter).
func ip_kind(ip: String) -> String:
	if is_lan_ip(ip):
		return "lan"
	if ip.begins_with("26."):
		return "radmin"
	if ip == "127.0.0.1":
		return "local"
	return "other"


func kind_label(kind: String) -> String:
	match kind:
		"lan":
			return "LAN / Wi-Fi"
		"radmin":
			return "Radmin VPN"
		"vpn":
			return "VPN"
		"local":
			return "Cùng máy"
		_:
			return "Internet"


## Địa chỉ có khả năng kết nối được không (LAN, Radmin, VPN, localhost).
func is_reachable_ip(ip: String) -> bool:
	var k := ip_kind(ip)
	if k == "lan" or k == "radmin" or k == "local":
		return true
	# Máy đang có adapter VPN: dải địa chỉ riêng của VPN đó cũng đi được
	return has_vpn_adapter()


# --- Dò phòng trong LAN (UDP broadcast) --------------------------------------

## Host gọi hàm này sau khi tạo phòng: lắng nghe gói dò và trả lời.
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
		var reply := "%s|%s|%d" % [DISCOVERY_MAGIC, GameState.player_name, _beacon_game_port]
		_beacon.put_packet(reply.to_utf8_buffer())


## Client gọi hàm này để tìm phòng. Trả về [{name, ip, port, kind}].
## Một máy có thể trả lời từ nhiều địa chỉ (Wi-Fi và Radmin) nên mỗi địa chỉ
## là một dòng riêng — người chơi chọn cái nào thông được.
func scan_lan_hosts(duration: float = 1.8) -> Array:
	var by_addr := {}
	var sock := PacketPeerUDP.new()
	var err := sock.bind(0, "0.0.0.0")
	if err != OK:
		print("[LAN] không mở được socket dò phòng -> ", err)
		return []

	sock.set_broadcast_enabled(true)
	var targets := _broadcast_targets()
	# Radmin VPN / VPN ảo thường không chuyển gói broadcast: dò thêm unicast tới
	# các phòng đã từng vào (Wi-Fi vẫn dò broadcast như cũ).
	var unicast: Array[String] = []
	for kh in get_known_hosts():
		var kip := String(kh["ip"])
		if not unicast.has(kip):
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
			var key := "%s|%s" % [ip, parts[2]]
			if not by_addr.has(key):
				by_addr[key] = {
					"name": String(parts[1]),
					"ip": ip,
					"port": int(parts[2]),
					"kind": ip_kind(ip),
				}
				remember_host(ip, int(parts[2]), String(parts[1]))
		await get_tree().process_frame

	sock.close()

	var found: Array = by_addr.values()
	# Nếu máy này đang dùng Radmin/VPN thì ưu tiên địa chỉ Radmin lên đầu,
	# vì bạn chơi chung nhiều khả năng cũng ở trong mạng ảo đó.
	var prefer_radmin := has_vpn_adapter()
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _kind_rank(String(a["kind"]), prefer_radmin) < _kind_rank(String(b["kind"]), prefer_radmin))
	return found


func _kind_rank(kind: String, prefer_radmin: bool) -> int:
	if prefer_radmin:
		match kind:
			"radmin":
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
		"radmin":
			return 1
		"vpn":
			return 2
		_:
			return 3


## 255.255.255.255 + broadcast của từng subnet (một số router chặn gói global).
func _broadcast_targets() -> Array[String]:
	var out: Array[String] = ["255.255.255.255"]
	for ip in get_local_lan_ips():
		var parts := ip.split(".")
		if parts.size() == 4:
			var bcast := "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not out.has(bcast):
				out.append(bcast)
	return out
