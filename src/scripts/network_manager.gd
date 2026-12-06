# NetworkManager.gd
extends Node

## Quản lý kết nối ENet + tự dò phòng trong LAN/VPN qua UDP broadcast.

const DEFAULT_PORT = 7000
const MAX_CLIENTS = 4

## Cổng UDP cố định dùng để dò phòng (không phải cổng chơi).
const DISCOVERY_PORT = 7013
const DISCOVERY_MAGIC = "PRIMAL_LANDS_DISC"

## Tên adapter ảo coi như mạng riêng (kết nối được như LAN).
const VPN_HINTS := ["radmin", "tailscale", "zerotier", "hamachi", "vpn", "wireguard", "openvpn"]

var peer: ENetMultiplayerPeer

var _beacon: PacketPeerUDP = null
var _beacon_game_port: int = DEFAULT_PORT


func _ready() -> void:
	set_process(true)


func host_game(port: int = DEFAULT_PORT) -> Error:
	peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(port, MAX_CLIENTS)
	if error != OK:
		print("Lỗi tạo Server LAN: ", error)
		return error

	multiplayer.multiplayer_peer = peer
	print("Đã khởi tạo Host LAN tại port: ", port)
	return OK


func join_game(ip: String, port: int = DEFAULT_PORT) -> Error:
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

	var deadline := Time.get_ticks_msec() + int(duration * 1000.0)
	var next_send := 0
	while Time.get_ticks_msec() < deadline:
		var now := Time.get_ticks_msec()
		if now >= next_send:
			next_send = now + 300
			for t in targets:
				sock.set_dest_address(t, DISCOVERY_PORT)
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
