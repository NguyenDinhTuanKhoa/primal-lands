extends Node

## Kiểm thử mạng thật: chạy 2 tiến trình Godot riêng biệt.
##   godot --headless --path src res://tests/net_test.tscn -- role=host port=7011
##   godot --headless --path src res://tests/net_test.tscn -- role=client port=7011 ip=127.0.0.1
## Mục tiêu: xác nhận client nhận được seed + player của chính nó (local_player != null).

var role := "host"
var port := 7011
var ip := "127.0.0.1"

var _world: Node = null
var _t := 0.0
var _loaded := false
var _next_report := 1.0
var _connected := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=")
		if parts.size() != 2:
			continue
		match parts[0]:
			"role":
				role = parts[1]
			"port":
				port = parts[1].to_int()
			"ip":
				ip = parts[1]

	print("[NET] role=%s port=%d ip=%s" % [role, port, ip])
	print("[NET] endpoints=", NetworkManager.get_local_endpoints())

	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: print("[NET] CONNECTION_FAILED"))
	multiplayer.server_disconnected.connect(func() -> void: print("[NET] SERVER_DISCONNECTED"))
	multiplayer.peer_connected.connect(func(id: int) -> void: print("[NET] peer_connected ", id))
	multiplayer.peer_disconnected.connect(func(id: int) -> void: print("[NET] peer_disconnected ", id))

	if role == "host":
		var err: int = NetworkManager.host_game(port)
		print("[NET] host_game -> ", err)
		print("[NET] beacon -> ", NetworkManager.start_lan_beacon(port))
		_load_world()
	else:
		var hosts: Array = await NetworkManager.scan_lan_hosts(2.0)
		print("[NET] discovered=", hosts)
		if hosts.is_empty():
			print("[NET] NO_HOST_FOUND — join trực tiếp ", ip, ":", port)
		else:
			ip = String(hosts[0]["ip"])
			port = int(hosts[0]["port"])
			print("[NET] dùng phòng tìm được: ", ip, ":", port)
		var err: int = NetworkManager.join_game(ip, port)
		print("[NET] join_game -> ", err)


func _on_connected() -> void:
	_connected = true
	print("[NET] CONNECTED id=", multiplayer.get_unique_id())
	# giống hệt luồng thật: vào phòng xong mới nạp World
	_load_world()


func _load_world() -> void:
	if _loaded:
		return
	_loaded = true
	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)
	print("[NET] world loaded")


func _process(delta: float) -> void:
	_t += delta
	if _t < _next_report:
		return
	_next_report += 1.0

	var peers: Array = multiplayer.get_peers()
	var local_ok := false
	var players := 0
	if is_instance_valid(_world):
		local_ok = is_instance_valid(_world.get("local_player"))
		var ec: Node = _world.get("entity_container")
		if ec:
			for c in ec.get_children():
				if c.is_in_group("player"):
					players += 1
	print("[NET] t=%.1f peers=%s local_player=%s players=%d seed=%s active=%s" % [
		_t, str(peers), str(local_ok), players,
		str(_world.get("current_world_seed")) if is_instance_valid(_world) else "-",
		str(GameState.active),
	])
