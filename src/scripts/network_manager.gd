# NetworkManager.gd
extends Node

const DEFAULT_PORT = 7000
const MAX_CLIENTS = 4

var peer: ENetMultiplayerPeer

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
	if peer:
		peer.close()
		peer = null
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


## Lấy danh sách IPv4 mạng LAN thật của máy hiện tại để Host đọc cho bạn bè nhập.
func get_local_lan_ips() -> Array[String]:
	var result: Array[String] = []
	for addr in IP.get_local_addresses():
		if not (addr is String):
			continue
		var s := String(addr)
		if s.find(":") != -1 or s == "127.0.0.1" or s.begins_with("169.254."):
			continue
		if s.begins_with("192.168.") or s.begins_with("10.") or s.begins_with("172."):
			result.append(s)
	return result