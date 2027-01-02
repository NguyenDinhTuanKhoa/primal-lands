# world.gd
extends Node2D

## Điều phối màn chơi: sinh người chơi, thời gian, HUD, vật phẩm rơi,
## công trình (lửa trại / tín hiệu lửa) và đồng bộ trạng thái tài nguyên.

const HUD_SCRIPT := preload("res://scripts/hud.gd")
const CAMPFIRE_SCRIPT := preload("res://scripts/campfire.gd")
const BEACON_SCRIPT := preload("res://scripts/beacon.gd")
const WALL_SCRIPT := preload("res://scripts/wall.gd")
const FARM_SCRIPT := preload("res://scripts/farm_plot.gd")
const TROUGH_SCRIPT := preload("res://scripts/trough.gd")
const FLOOR_SCRIPT := preload("res://scripts/wood_floor.gd")
const HOUSE_WALL_SCRIPT := preload("res://scripts/house_wall.gd")
const DOOR_SCRIPT := preload("res://scripts/door.gd")
const GATE_SCRIPT := preload("res://scripts/fence_gate.gd")
const CHEST_SCRIPT := preload("res://scripts/chest.gd")
const FURNACE_SCRIPT := preload("res://scripts/furnace.gd")
const BEEHIVE_SCRIPT := preload("res://scripts/beehive.gd")
const BED_SCRIPT := preload("res://scripts/bed.gd")
const TORCH_POST_SCRIPT := preload("res://scripts/torch_post.gd")
const POND_SCRIPT := preload("res://scripts/fish_pond.gd")
const SPIKE_TRAP_SCRIPT := preload("res://scripts/spike_trap.gd")
const RAPTOR_SCRIPT := preload("res://scripts/raptor.gd")
const CAVE_BAT_SCRIPT := preload("res://scripts/cave_bat.gd")
const CROCODILE_SCRIPT := preload("res://scripts/crocodile.gd")
const POLAR_BEAR_SCRIPT := preload("res://scripts/polar_bear.gd")
const BOSS_REX_SCRIPT := preload("res://scripts/boss_rex.gd")
const GRASS_FIELD_SCRIPT := preload("res://scripts/grass_field.gd")
const SOLO_ARENA_SCRIPT := preload("res://scripts/solo_arena.gd")
const CINEMATIC_POST_SHADER := preload("res://shaders/cinematic_post.gdshader")

## Năm loài thú hoang dã sinh sống theo vùng (kết hợp Ong mật ở Tổ ong -> 6 loài):
const ANIMAL_SPECIES := {
	"pigeon": {
		"name": "Bồ câu trắng",
		"product": "seed",
		"produce_time": 42.0,
	},
	"duck": {
		"name": "Vịt trời",
		"product": "egg",
		"produce_time": 44.0,
	},
	"fowl": {
		"name": "Gà rừng",
		"product": "egg",
		"produce_time": 46.0,
	},
	"goat": {
		"name": "Dê núi",
		"product": "milk",
		"produce_time": 62.0,
	},
	"sheep": {
		"name": "Cừu trắng",
		"product": "wool",
		"produce_time": 54.0,
	},
	"boar": {
		"name": "Heo rừng",
		"product": "mushroom",
		"produce_time": 58.0,
	},
	"rabbit": {
		"name": "Thỏ trắng",
		"product": "carrot_seed",
		"produce_time": 48.0,
	},
	"deer": {
		"name": "Hươu sao",
		"product": "mushroom",
		"produce_time": 54.0,
	},
	"fox": {
		"name": "Cáo đỏ",
		"product": "berry",
		"produce_time": 46.0,
	},
	"mole": {
		"name": "Chuột chũi mỏ",
		"product": "iron_ore",
		"produce_time": 68.0,
	},
	"tortoise": {
		"name": "Rùa cổ đại",
		"product": "iron_ore",
		"produce_time": 70.0,
	},
	"triceratops": {
		"name": "Khủng long ba sừng",
		"product": "dino_egg",
		"produce_time": 72.0,
	},
	"parasaur": {
		"name": "Khủng long mào dài",
		"product": "dino_egg",
		"produce_time": 66.0,
	},
	"stegosaurus": {
		"name": "Khủng long gai lưng",
		"product": "dino_egg",
		"produce_time": 68.0,
	},
	"ankylosaurus": {
		"name": "Khủng long bọc giáp",
		"product": "iron_ore",
		"produce_time": 74.0,
	},
	"pterosaur": {
		"name": "Dực long sải cánh",
		"product": "dino_egg",
		"produce_time": 60.0,
	},
	"heron": {
		"name": "Chim cò trắng",
		"product": "fish",
		"produce_time": 44.0,
	},
	"monkey": {
		"name": "Khỉ rừng",
		"product": "coconut",
		"produce_time": 48.0,
	},
	"mammoth": {
		"name": "Voi Ma Mút",
		"product": "wool",
		"produce_time": 58.0,
	},
	"penguin": {
		"name": "Chim cánh cụt",
		"product": "fish",
		"produce_time": 42.0,
	},
	"arctic_fox": {
		"name": "Cáo tuyết Bắc Cực",
		"product": "wool",
		"produce_time": 50.0,
	},
	"cow": {
		"name": "Bò sữa đốm",
		"product": "milk",
		"produce_time": 52.0,
	},
	"horse": {
		"name": "Ngựa thảo nguyên",
		"product": "carrot_seed",
		"produce_time": 56.0,
	},
	"panda": {
		"name": "Gấu trúc lớn",
		"product": "veg",
		"produce_time": 50.0,
	},
	"peacock": {
		"name": "Chim công ngũ sắc",
		"product": "egg",
		"produce_time": 46.0,
	},
	"brachiosaurus": {
		"name": "Khủng long cổ dài",
		"product": "dino_egg",
		"produce_time": 74.0,
	},
	"reindeer": {
		"name": "Tuần lộc Bắc Cực",
		"product": "wool",
		"produce_time": 52.0,
	},
	"flamingo": {
		"name": "Hồng hạc đầm lầy",
		"product": "fish",
		"produce_time": 45.0,
	},
	"dog": {
		"name": "Chó Phú Quốc",
		"product": "coin",
		"produce_time": 56.0,
	},
	"cat": {
		"name": "Mèo tam thể",
		"product": "fish",
		"produce_time": 46.0,
	},
	"buffalo": {
		"name": "Trâu nước",
		"product": "milk",
		"produce_time": 54.0,
	},
	"elephant": {
		"name": "Voi rừng ngà trắng",
		"product": "banana",
		"produce_time": 60.0,
	},
	"tiger": {
		"name": "Hổ vằn Đông Dương",
		"product": "raw_meat",
		"produce_time": 58.0,
	},
	"bear": {
		"name": "Gấu nâu rừng già",
		"product": "honey",
		"produce_time": 56.0,
	},
	"ostrich": {
		"name": "Đà điểu thảo nguyên",
		"product": "egg",
		"produce_time": 44.0,
	},
	"eagle": {
		"name": "Đại bàng đầu trắng",
		"product": "fish",
		"produce_time": 48.0,
	},
	"snow_leopard": {
		"name": "Báo tuyết Bắc Cực",
		"product": "raw_meat",
		"produce_time": 56.0,
	},
	"lion": {
		"name": "Sư tử bờm vàng",
		"product": "raw_meat",
		"produce_time": 56.0,
	},
	"wolf": {
		"name": "Sói xám rừng sâu",
		"product": "wool",
		"produce_time": 50.0,
	},
	"giraffe": {
		"name": "Hươu cao cổ",
		"product": "apple",
		"produce_time": 50.0,
	},
	"zebra": {
		"name": "Ngựa vằn thảo nguyên",
		"product": "carrot_seed",
		"produce_time": 52.0,
	},
	"rhino": {
		"name": "Tê giác một sừng",
		"product": "iron_ore",
		"produce_time": 64.0,
	},
	"hippo": {
		"name": "Hà mã đầm lầy",
		"product": "veg",
		"produce_time": 56.0,
	},
	"camel": {
		"name": "Lạc đà hai bướu",
		"product": "wool",
		"produce_time": 52.0,
	},
	"kangaroo": {
		"name": "Chuột túi Kangaroo",
		"product": "berry",
		"produce_time": 48.0,
	},
	"owl": {
		"name": "Cú mèo mắt vàng",
		"product": "seed",
		"produce_time": 46.0,
	},
}

@export var player_scene: PackedScene

@onready var entity_container: Node2D = $EntityContainer
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner
@onready var world_generation: Node2D = $WorldGeneration

var current_world_seed: int = 0
var local_player: Node2D = null

var _structures: Array = []   # công trình đã đặt (lửa trại, rào, đất trồng)
var _enemies: Node2D
var _canvas_modulate: CanvasModulate
var _hud: CanvasLayer
var _wind: AudioStreamPlayer
var _rain_audio: AudioStreamPlayer
var _rain: CPUParticles2D
var _rain_splashes: CPUParticles2D
var _snow: CPUParticles2D
var _fireflies: CPUParticles2D
var _sun_motes: CPUParticles2D
var _grass_field: Node2D
var _post_layer: CanvasLayer
var _post_mat: ShaderMaterial
var _wetness := 0.0
var _shadow_sync_t := 0.0
var _save_timer := 0.0
var _time_sync_timer := 0.0
var _net_mob_timer := 0.0
var _weather_timer := 90.0
var _shelter_timer := 0.0
var _music_started := false
var _enemy_timer := 0.0
var _animal_timer := 0.0
var _raptor_timer := 26.0
var _boss_spawned := false
var _occupied := {}          # Vector2i (ô tile) -> công trình đang chiếm chỗ
var _floor_occupied := {}    # Vector2i (ô tile) -> sàn gỗ (cho phép đặt tường/cửa lên trên)
var _peer_appearances := {}  # peer_id (int) -> [hair_hex, shirt_hex, pants_hex, name, character_id]
var _peer_held := {}         # peer_id (int) -> khoá hiển thị vũ khí/dụng cụ ("gun:pistol", "tool:res://...")
var _peer_aim := {}          # peer_id (int) -> góc ngắm (radian)
var _peer_downed := {}       # peer_id (int) -> bool (trạng thái bị gục chờ đồng đội cứu)
var _pickups_by_id := {}     # pickup_id (String) -> Pickup node
var _pickup_seq := 0
var _client_world_synced := false
var _ready_peers := {}       # peer_id (int) -> true (các Client đã load xong World.tscn)
var _build_ghost: Node2D
var _ghost_rect: ColorRect
var _ghost_icon: Sprite2D

# --- Phòng Đấu Solo 1v1 (5 Mạng, Súng, Búa Chiến & Chỗ Núp) ---
var _solo_arena: SoloArena = null
var _pre_solo_backup: Dictionary = {}
var _solo_lives: Dictionary = {}        # peer_id (int) -> số mạng còn lại (0..5)
var _solo_names: Dictionary = {}        # peer_id (int) -> tên hiển thị
var _solo_winner := ""
var _solo_last_attacker := ""
var _solo_last_weapon := "Súng"

const AUTOSAVE_INTERVAL := 30.0
const ENEMY_MAX := 4
const ENEMY_SPAWN_INTERVAL := 5.5
const ANIMAL_MAX := 22
const ANIMAL_SPAWN_INTERVAL := 4.2
const RAPTOR_MAX := 2
const RAPTOR_SPAWN_INTERVAL := 32.0
const BUILD_RANGE := 5.5           # tầm xây/phá khối tính theo ô


func _ready() -> void:
	add_to_group("world")

	# cho người chơi vài giây làm quen trước khi thú rừng bắt đầu xuất hiện
	_animal_timer = 8.0

	_setup_environment()
	_setup_structures()
	_setup_ambience()
	_setup_solo_arena()

	GameState.crafted.connect(_on_crafted)
	TimeManager.new_day_started.connect(_on_new_day)
	TimeManager.phase_changed.connect(_on_phase_changed)
	GameState.player_died.connect(_on_run_ended)
	GameState.game_won.connect(_on_run_ended)
	GameState.solo_ko_triggered.connect(_on_local_solo_ko)
	if not NetworkManager.online_tunnel_ready.is_connected(_on_online_tunnel_ready):
		NetworkManager.online_tunnel_ready.connect(_on_online_tunnel_ready)
	if not NetworkManager.upnp_ready.is_connected(_on_upnp_ready):
		NetworkManager.upnp_ready.connect(_on_upnp_ready)

	_spawn_initial_players()

	# nạp file lưu nếu người chơi chọn "Chơi tiếp"
	if GameState.load_on_start:
		GameState.load_on_start = false
		_load_from_disk()


func _exit_tree() -> void:
	if NetworkManager.online_tunnel_ready.is_connected(_on_online_tunnel_ready):
		NetworkManager.online_tunnel_ready.disconnect(_on_online_tunnel_ready)
	if NetworkManager.upnp_ready.is_connected(_on_upnp_ready):
		NetworkManager.upnp_ready.disconnect(_on_upnp_ready)
	EventBus.stop_music.emit()
	TimeManager.reset()
	GameState.reset_to_menu()


func _on_online_tunnel_ready(room_code: String, _public_url: String) -> void:
	if room_code == "" or not _is_online() or not multiplayer.is_server():
		return
	if DisplayServer.get_name() != "headless":
		DisplayServer.clipboard_set(room_code)
	GameState.message_requested.emit("🌐 Mã Phòng Online Khác Mạng: %s (Đã tự chép! Bấm ESC để xem lại)" % room_code, Color("ffd166"))


func _on_upnp_ready(ext_ip: String, port: int) -> void:
	if ext_ip == "" or not _is_online() or not multiplayer.is_server():
		return
	GameState.message_requested.emit("🌐 Router đã mở cổng UPnP: %s:%d" % [ext_ip, port], Color("8ee88e"))


func _setup_environment() -> void:
	_canvas_modulate = CanvasModulate.new()
	_canvas_modulate.name = "DayNightTint"
	add_child(_canvas_modulate)
	TimeManager.attach_canvas_modulate(_canvas_modulate)
	TimeManager.reset()

	_hud = HUD_SCRIPT.new()
	_hud.name = "HUD"
	add_child(_hud)

	# Lớp ống kính & hậu kỳ điện ảnh đặt ở layer=5 (DƯỚI HUD layer=10 để chữ & UI giữ 100% sắc nét)
	_post_layer = CanvasLayer.new()
	_post_layer.name = "CinematicPostLayer"
	_post_layer.layer = 5
	var post_rect := ColorRect.new()
	post_rect.name = "CinematicPostRect"
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = CINEMATIC_POST_SHADER
	post_rect.material = _post_mat
	_post_layer.add_child(post_rect)
	_post_layer.visible = not GameState.low_spec
	add_child(_post_layer)
	GameState.low_spec_changed.connect(_on_post_low_spec_changed)

	# Cánh đồng cỏ nổi MultiMeshInstance2D (1 Draw Call) & sinh thái vi mô nền
	_grass_field = GRASS_FIELD_SCRIPT.new()
	_grass_field.call("setup", self, world_generation)
	add_child(_grass_field)

	_build_ghost = Node2D.new()
	_build_ghost.name = "BuildGhost"
	_build_ghost.z_index = 20
	_build_ghost.visible = false
	_ghost_rect = ColorRect.new()
	_ghost_rect.size = Vector2(60, 60)
	_ghost_rect.position = Vector2(-30, -30)
	_ghost_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ghost.add_child(_ghost_rect)
	_ghost_icon = Sprite2D.new()
	_ghost_icon.modulate = Color(1, 1, 1, 0.78)
	_build_ghost.add_child(_ghost_icon)
	add_child(_build_ghost)

	_fireflies = CPUParticles2D.new()
	_fireflies.name = "NightFireflies"
	_fireflies.texture = VFX.get_pixel_texture()
	_fireflies.z_index = 15
	_fireflies.emitting = false
	_fireflies.amount = 22
	_fireflies.lifetime = 3.2
	_fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fireflies.emission_rect_extents = Vector2(380, 240)
	_fireflies.gravity = Vector2(0, -4)
	_fireflies.initial_velocity_min = 6.0
	_fireflies.initial_velocity_max = 16.0
	_fireflies.spread = 180.0
	_fireflies.scale_amount_min = 0.55
	_fireflies.scale_amount_max = 1.0
	_fireflies.color = Color(0.85, 1.0, 0.45, 0.72)
	add_child(_fireflies)

	_rain = CPUParticles2D.new()
	_rain.name = "RainParticles"
	_rain.texture = VFX.get_pixel_texture()
	_rain.z_index = 18
	_rain.emitting = false
	_rain.amount = 75
	_rain.lifetime = 0.85
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.emission_rect_extents = Vector2(460, 280)
	_rain.direction = Vector2(-0.22, 1.0).normalized()
	_rain.spread = 4.0
	_rain.gravity = Vector2.ZERO
	_rain.initial_velocity_min = 340.0
	_rain.initial_velocity_max = 420.0
	_rain.scale_amount_min = 0.45
	_rain.scale_amount_max = 0.75
	_rain.color = Color(0.68, 0.84, 1.0, 0.48)
	add_child(_rain)

	# Giọt mưa bắn toé nhẹ khi chạm xuống mặt đất
	_rain_splashes = CPUParticles2D.new()
	_rain_splashes.name = "RainSplashes"
	_rain_splashes.texture = VFX.get_pixel_texture()
	_rain_splashes.z_index = 1
	_rain_splashes.emitting = false
	_rain_splashes.amount = 30
	_rain_splashes.lifetime = 0.24
	_rain_splashes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain_splashes.emission_rect_extents = Vector2(360, 210)
	_rain_splashes.direction = Vector2(0, -1)
	_rain_splashes.spread = 80.0
	_rain_splashes.gravity = Vector2(0, 90)
	_rain_splashes.initial_velocity_min = 12.0
	_rain_splashes.initial_velocity_max = 26.0
	_rain_splashes.scale_amount_min = 0.40
	_rain_splashes.scale_amount_max = 0.72
	_rain_splashes.color = Color(0.78, 0.90, 1.0, 0.48)
	add_child(_rain_splashes)

	# Hạt phấn hoa / bụi nắng ban ngày bay dịu trong rừng và đồng cỏ
	_sun_motes = CPUParticles2D.new()
	_sun_motes.name = "SunMotes"
	_sun_motes.texture = VFX.get_pixel_texture()
	_sun_motes.z_index = 14
	_sun_motes.emitting = false
	_sun_motes.amount = 18
	_sun_motes.lifetime = 4.5
	_sun_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sun_motes.emission_rect_extents = Vector2(380, 230)
	_sun_motes.direction = Vector2(0.8, 0.2).normalized()
	_sun_motes.spread = 35.0
	_sun_motes.gravity = Vector2(2, -1)
	_sun_motes.initial_velocity_min = 6.0
	_sun_motes.initial_velocity_max = 15.0
	_sun_motes.scale_amount_min = 0.45
	_sun_motes.scale_amount_max = 0.85
	_sun_motes.color = Color(1.0, 0.94, 0.72, 0.36)
	add_child(_sun_motes)

	# Hiệu ứng tuyết rơi mềm mại dành riêng cho Map Kỷ Băng Hà
	var snow_img := Image.create(5, 5, false, Image.FORMAT_RGBA8)
	snow_img.fill(Color(0, 0, 0, 0))
	for sx in 5:
		for sy in 5:
			var d := Vector2(sx - 2, sy - 2).length()
			if d <= 1.2:
				snow_img.set_pixel(sx, sy, Color(1.0, 1.0, 1.0, 1.0))
			elif d <= 2.1:
				snow_img.set_pixel(sx, sy, Color(0.86, 0.95, 1.0, 0.72))
	_snow = CPUParticles2D.new()
	_snow.name = "SnowParticles"
	_snow.texture = ImageTexture.create_from_image(snow_img)
	_snow.z_index = 19
	_snow.emitting = false
	_snow.amount = 90
	_snow.lifetime = 3.8
	_snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_snow.emission_rect_extents = Vector2(520, 300)
	_snow.direction = Vector2(-0.28, 1.0).normalized()
	_snow.spread = 24.0
	_snow.gravity = Vector2(-6, 12)
	_snow.initial_velocity_min = 38.0
	_snow.initial_velocity_max = 78.0
	_snow.scale_amount_min = 0.65
	_snow.scale_amount_max = 1.25
	_snow.color = Color(0.95, 0.99, 1.0, 0.90)
	add_child(_snow)

	_rain_audio = AudioStreamPlayer.new()
	_rain_audio.bus = "Music"
	_rain_audio.stream = ProceduralAudio.sfx_rain_loop()
	_rain_audio.volume_db = -50.0
	add_child(_rain_audio)


func _setup_structures() -> void:
	# Công trình được gắn thẳng vào EntityContainer (đang y-sort) để khi đứng
	# sau hàng rào hay lửa trại, nhân vật vẫn được vẽ đè/xuống đúng lớp.
	_enemies = Node2D.new()
	_enemies.name = "Enemies"
	_enemies.y_sort_enabled = true
	add_child(_enemies)


func _setup_ambience() -> void:
	# Tiếng gió nền: nhỏ ban ngày, rõ dần khi trời tối
	_wind = AudioStreamPlayer.new()
	_wind.bus = "Music"
	var stream := load("res://assets/sfx_wind_loop.wav") as AudioStreamWAV
	if stream:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = stream.data.size() / 2
	_wind.stream = stream
	_wind.volume_db = -40.0
	add_child(_wind)
	if stream:
		_wind.play()


func _has_net_peer() -> bool:
	if not multiplayer.has_multiplayer_peer():
		return false
	var mp := multiplayer.multiplayer_peer
	if mp is OfflineMultiplayerPeer:
		return false
	return mp.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED


func _is_online() -> bool:
	if not multiplayer.has_multiplayer_peer():
		return false
	var mp := multiplayer.multiplayer_peer
	if mp is OfflineMultiplayerPeer:
		return false
	return mp.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _relay_to_other_peers(method: String, args: Array) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	for pid in _ready_peers.keys():
		if int(pid) != sender:
			callv("rpc_id", [int(pid), method] + args)


func _rpc_to_ready_peers(method: String, args: Array) -> void:
	if not _is_online():
		return
	if multiplayer.is_server():
		for pid in _ready_peers.keys():
			callv("rpc_id", [int(pid), method] + args)
	else:
		callv("rpc_id", [1, method] + args)


func _on_post_low_spec_changed(enabled: bool) -> void:
	if _post_layer:
		_post_layer.visible = not enabled


func _process(delta: float) -> void:
	_update_build_ghost()
	# Độ ẩm mặt đất tăng mượt khi mưa và khô dần sau mưa
	var target_wet := 1.0 if (GameState.is_raining and not GameState.in_cold_biome) else 0.0
	_wetness = move_toward(_wetness, target_wet, delta * (0.45 if target_wet > _wetness else 0.14))

	_shadow_sync_t -= delta
	if _shadow_sync_t <= 0.0:
		_shadow_sync_t = 0.08
		VFX.update_environment_shadows(_wetness)
		var linfo := TimeManager.get_sun_lighting_info()
		var sun_dir: Vector2 = linfo["sun_dir"]
		var sun_warmth: float = float(linfo["sun_warmth"])
		var godray: float = float(linfo["godray_intensity"])
		var sky_col: Color = linfo["sky_reflect"]
		var wind_vec: Vector2 = linfo["wind_vec"]
		var local_zid_fx := ZoneDB.zone_at_world_pos(local_player.global_position) if is_instance_valid(local_player) else ""
		if local_zid_fx == "mine_map":
			godray = 0.0
		if world_generation and world_generation.has_method("update_shader_environment"):
			world_generation.update_shader_environment(sun_dir, sun_warmth, _wetness, wind_vec, sky_col)
		ResourceNode.update_shared_wind_lighting(sun_dir, sun_warmth, _wetness)
		if _grass_field and _grass_field.has_method("update_lighting"):
			_grass_field.call("update_lighting", wind_vec, sun_warmth, _wetness)
		if _post_mat and not GameState.low_spec:
			_post_mat.set_shader_parameter("sun_dir", sun_dir)
			_post_mat.set_shader_parameter("sun_warmth", sun_warmth)
			_post_mat.set_shader_parameter("godray_intensity", godray)
			_post_mat.set_shader_parameter("night_strength", TimeManager.get_night_strength())
			_post_mat.set_shader_parameter("wetness", _wetness)
	var is_sim_authority := (not _is_online()) or multiplayer.is_server()

	if is_instance_valid(local_player):
		var local_zid := ZoneDB.zone_at_world_pos(local_player.global_position)
		GameState.in_cold_biome = (local_zid == "ice_age_map")
	else:
		GameState.in_cold_biome = false

	if _fireflies and is_instance_valid(local_player):
		_fireflies.global_position = local_player.global_position
		_fireflies.emitting = (not GameState.low_spec) and TimeManager.is_night and GameState.active and not GameState.is_raining and not GameState.in_cold_biome

	if _rain and is_instance_valid(local_player):
		_rain.global_position = local_player.global_position + Vector2(60, -120)
		var want_rain_amt := 24 if GameState.low_spec else 75
		if _rain.amount != want_rain_amt:
			_rain.amount = want_rain_amt
		_rain.emitting = GameState.is_raining and GameState.active and not GameState.in_cold_biome
	if _rain_splashes and is_instance_valid(local_player):
		_rain_splashes.global_position = local_player.global_position
		_rain_splashes.emitting = GameState.is_raining and GameState.active and not GameState.in_cold_biome and not GameState.low_spec
	if _sun_motes and is_instance_valid(local_player):
		_sun_motes.global_position = local_player.global_position
		_sun_motes.emitting = GameState.active and not TimeManager.is_night and not GameState.is_raining and not GameState.in_cold_biome and not GameState.low_spec

	if _snow and is_instance_valid(local_player):
		_snow.global_position = local_player.global_position + Vector2(60, -140)
		var want_snow_amt := 32 if GameState.low_spec else 90
		if _snow.amount != want_snow_amt:
			_snow.amount = want_snow_amt
		_snow.emitting = GameState.in_cold_biome and GameState.active

	if GameState.active and not _music_started:
		_music_started = true
		EventBus.play_music.emit(ProceduralAudio.music_night() if TimeManager.is_night else ProceduralAudio.music_day(), 1.2)

	if GameState.active and not GameState.is_dead and not GameState.has_won:
		_shelter_timer -= delta
		if _shelter_timer <= 0.0:
			_shelter_timer = 0.35
			_update_shelter()
		# Chỉ Host (hoặc Offline) điều khiển thời tiết mưa/nắng rồi đồng bộ cho Client
		if is_sim_authority:
			_weather_timer -= delta
			if _weather_timer <= 0.0:
				GameState.is_raining = not GameState.is_raining
				if GameState.is_raining:
					_weather_timer = randf_range(34.0, 50.0)
					if not _rain_audio.playing:
						_rain_audio.play()
					GameState.message_requested.emit("Trời đổ cơn mưa rào — cây trồng lớn nhanh hơn!", Color("78c8f5"))
				else:
					_weather_timer = randf_range(85.0, 130.0)
					GameState.message_requested.emit("Cơn mưa đã tạnh.", Color("ffd166"))
				if _is_online():
					_rpc_to_ready_peers("_rpc_sync_weather", [GameState.is_raining])

	if _rain_audio:
		var target_rain_db := -50.0
		if GameState.is_raining and GameState.active:
			target_rain_db = -24.0 if GameState.in_shelter else -15.0
		_rain_audio.volume_db = lerpf(_rain_audio.volume_db, target_rain_db, clampf(delta * 2.5, 0.0, 1.0))
		if not GameState.is_raining and _rain_audio.playing and _rain_audio.volume_db < -46.0:
			_rain_audio.stop()

	if _wind and _wind.stream:
		var strength := maxf(TimeManager.get_night_strength(), 0.52 if GameState.in_cold_biome else 0.0)
		_wind.volume_db = lerpf(-38.0, -15.0, strength)

	# đồng bộ thời gian ngày/đêm, thời tiết & danh sách quái/thú từ Host sang các Client đã vào World
	if _is_online() and multiplayer.is_server() and not _ready_peers.is_empty():
		if TimeManager.active:
			_time_sync_timer += delta
			if _time_sync_timer >= 1.0:
				_time_sync_timer = 0.0
				_rpc_to_ready_peers("_sync_environment", [TimeManager.day, TimeManager.time_in_day, TimeManager.is_night, GameState.is_raining, GameState.difficulty])
		_net_mob_timer += delta
		if _net_mob_timer >= 0.10:
			_net_mob_timer = 0.0
			_broadcast_mob_snapshot()

	# tự động lưu định kỳ
	if GameState.active and not GameState.is_dead and not GameState.has_won:
		_save_timer += delta
		if _save_timer >= AUTOSAVE_INTERVAL:
			_save_timer = 0.0
			save_game()

	# ban đêm: bóng đêm xuất hiện dần (chỉ Host hoặc Offline tự sinh)
	if is_sim_authority and TimeManager.is_night and GameState.active and not GameState.has_won:
		_enemy_timer -= delta
		if _enemy_timer <= 0.0:
			_enemy_timer = ENEMY_SPAWN_INTERVAL
			_try_spawn_enemy()

	# ban ngày: thú rừng & khủng long ăn cỏ đi kiếm ăn, lác đác có Raptor rình ở xa
	if is_sim_authority and not TimeManager.is_night and GameState.active and not GameState.has_won:
		_animal_timer -= delta
		if _animal_timer <= 0.0:
			_animal_timer = ANIMAL_SPAWN_INTERVAL
			_try_spawn_animal()
		_raptor_timer -= delta
		if _raptor_timer <= 0.0:
			_raptor_timer = RAPTOR_SPAWN_INTERVAL
			_try_spawn_raptor()


func _pick_random_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	var valid: Array[Node2D] = []
	for p in players:
		if is_instance_valid(p) and p is Node2D:
			valid.append(p as Node2D)
	if valid.is_empty():
		return local_player
	return valid.pick_random()


func _species_pool_for_zone(zid: String) -> Array[String]:
	match zid:
		"pigeon_village":
			return ["pigeon", "pigeon", "dog", "cat", "buffalo", "duck", "fowl", "rabbit", "sheep", "cow", "horse", "zebra", "kangaroo", "peacock"]
		"forest_map":
			return ["deer", "elephant", "tiger", "lion", "wolf", "giraffe", "kangaroo", "owl", "bear", "eagle", "fox", "panda", "horse", "cow", "boar", "goat", "sheep", "rabbit", "fowl"]
		"mine_map":
			return ["mole", "mole", "camel", "owl", "bear", "eagle"]
		"dino_map":
			return ["triceratops", "parasaur", "stegosaurus", "ankylosaurus", "pterosaur", "brachiosaurus", "rhino", "ostrich"]
		"ruins_map":
			return ["lion", "giraffe", "zebra", "rhino", "camel", "tortoise", "elephant", "ostrich", "eagle", "peacock", "panda", "flamingo", "boar", "fowl"]
		"mangrove_map":
			return ["hippo", "heron", "buffalo", "tiger", "flamingo", "monkey", "duck", "boar"]
		"ice_age_map":
			return ["mammoth", "snow_leopard", "wolf", "reindeer", "penguin", "arctic_fox"]
		_:
			return ["fowl", "dog", "cat", "buffalo", "goat", "sheep", "cow", "horse", "zebra", "kangaroo", "boar", "rabbit", "deer"]


func _try_spawn_animal() -> void:
	var anchor := _pick_random_player()
	if not is_instance_valid(anchor):
		return
	if is_pos_in_solo_arena(anchor.global_position):
		return
	if get_tree().get_nodes_in_group("animal").size() >= ANIMAL_MAX:
		return

	var zid := ZoneDB.zone_at_world_pos(anchor.global_position)
	var pool := _species_pool_for_zone(zid)
	if pool.is_empty():
		return

	var tilemap: TileMapLayer = world_generation.tilemap_layer
	for _attempt in range(6):
		var angle := randf() * TAU
		var dist := randf_range(220.0, 420.0)
		var pos := anchor.global_position + Vector2(cos(angle), sin(angle)) * dist
		if tilemap and not is_tile_free(tilemap.local_to_map(pos)):
			continue
		_spawn_animal(pos, pool.pick_random())
		return


func _spawn_animal(pos: Vector2, species: String, forced_name: String = "") -> Animal:
	var cfg: Dictionary = ANIMAL_SPECIES.get(species, ANIMAL_SPECIES["fowl"])
	var a := Animal.new()
	a.species = species
	a.display_name = String(cfg["name"])
	a.product_id = String(cfg["product"])
	a.produce_time = float(cfg["produce_time"])
	a.name = forced_name if forced_name != "" else ("%s_%d" % [species.capitalize(), randi() % 100000])
	entity_container.add_child(a)
	a.global_position = pos
	# _ready() chạy lúc add_child khi node còn ở (0,0) nên phải đặt lại "nhà"
	a.home = pos
	return a


func _try_spawn_raptor() -> void:
	if GameState.difficulty == 0:
		return
	var anchor := _pick_random_player()
	if not is_instance_valid(anchor):
		return
	if is_pos_in_solo_arena(anchor.global_position):
		return
	var zid := ZoneDB.zone_at_world_pos(anchor.global_position)
	# Làng Bồ Câu (Map Chính) an toàn vào ban ngày, không sinh Raptor
	if zid == "pigeon_village":
		return
	if zid == "mine_map":
		# Trong Map Mỏ: sinh Dơi Hang Đá canh giữ mỏ sắt
		if get_tree().get_nodes_in_group("cave_bat").size() < 4:
			var bat := CAVE_BAT_SCRIPT.new()
			bat.name = "CaveBat_%d" % (randi() % 100000)
			_enemies.add_child(bat)
			var ang := randf() * TAU
			bat.global_position = anchor.global_position + Vector2(cos(ang), sin(ang)) * 310.0
		return
	if zid == "mangrove_map":
		# Trong Rừng Ngập Mặn: sinh Cá Sấu rình mồi dọc các con rạch bùn
		if get_tree().get_nodes_in_group("crocodile").size() < 3:
			var tilemap_m: TileMapLayer = world_generation.tilemap_layer
			for _attempt in range(6):
				var angle := randf() * TAU
				var pos := anchor.global_position + Vector2(cos(angle), sin(angle)) * randf_range(260.0, 440.0)
				if tilemap_m and not is_tile_free(tilemap_m.local_to_map(pos)):
					continue
				var croc := CROCODILE_SCRIPT.new()
				croc.name = "Crocodile_%d" % (randi() % 100000)
				_enemies.add_child(croc)
				croc.global_position = pos
				return
		return
	if zid == "ice_age_map":
		# Trong Kỷ Băng Hà: sinh Gấu Bắc Cực tuần tra trên đồng tuyết
		if get_tree().get_nodes_in_group("polar_bear").size() < 3:
			var tilemap_i: TileMapLayer = world_generation.tilemap_layer
			for _attempt in range(6):
				var angle := randf() * TAU
				var pos := anchor.global_position + Vector2(cos(angle), sin(angle)) * randf_range(260.0, 440.0)
				if tilemap_i and not is_tile_free(tilemap_i.local_to_map(pos)):
					continue
				var bear := POLAR_BEAR_SCRIPT.new()
				bear.name = "PolarBear_%d" % (randi() % 100000)
				_enemies.add_child(bear)
				bear.global_position = pos
				return
		return

	var cap := 4 if zid == "dino_map" else RAPTOR_MAX
	var raptors_only := get_tree().get_nodes_in_group("raptor").size() - get_tree().get_nodes_in_group("boss").size() - get_tree().get_nodes_in_group("crocodile").size() - get_tree().get_nodes_in_group("polar_bear").size() - get_tree().get_nodes_in_group("cave_bat").size()
	if raptors_only >= cap:
		return
	var tilemap: TileMapLayer = world_generation.tilemap_layer
	for _attempt in range(5):
		var angle := randf() * TAU
		var dist := randf_range(300.0, 520.0)
		var pos := anchor.global_position + Vector2(cos(angle), sin(angle)) * dist
		if tilemap and not is_tile_free(tilemap.local_to_map(pos)):
			continue
		var r := RAPTOR_SCRIPT.new()
		r.name = "Raptor_%d" % (randi() % 100000)
		_enemies.add_child(r)
		r.global_position = pos
		return


func _try_spawn_enemy() -> void:
	if GameState.difficulty == 0:
		return
	var anchor := _pick_random_player()
	if not is_instance_valid(anchor):
		return
	if is_pos_in_solo_arena(anchor.global_position):
		return

	var alive := get_tree().get_nodes_in_group("enemy").size() - get_tree().get_nodes_in_group("raptor").size()
	var cap := ENEMY_MAX + (TimeManager.day - 1)
	if alive >= cap:
		return

	var angle := randf() * TAU
	var dist := randf_range(360.0, 520.0)
	var pos := anchor.global_position + Vector2(cos(angle), sin(angle)) * dist

	var e := Enemy.new()
	e.name = "Shadow_%d" % (randi() % 100000)
	_enemies.add_child(e)
	e.global_position = pos


func teleport_player_to_zone(player: Node2D, target_zone: String) -> void:
	if not is_instance_valid(player) or not ZoneDB.ZONES.has(target_zone):
		return
	var tilemap: TileMapLayer = world_generation.tilemap_layer
	var sp_tile := ZoneDB.spawn_tile_for(target_zone)
	var dest := Vector2(sp_tile.x * 64.0 + 32.0, sp_tile.y * 64.0 + 32.0)
	if tilemap:
		dest = tilemap.map_to_local(sp_tile)

	var old_pos := player.global_position
	player.global_position = dest

	# Nếu đang cưỡi khủng long -> mang khủng long sang Map mới luôn!
	if player.has_method("is_riding") and player.is_riding():
		var dino: Animal = player.get("mounted_dino")
		if is_instance_valid(dino):
			dino.global_position = dest + Vector2(0, -1)
			dino.home = dest
			if _is_online() and not multiplayer.is_server():
				sync_mounted_animal(String(dino.name), true, dino.global_position, bool(dino._sprite.flip_h) if dino._sprite else false)

	# Nếu đang cầm thức ăn dẫn thú đã thuần -> mang thú đi theo qua Cổng về Làng Bồ Câu!
	var carried := 0
	for node in get_tree().get_nodes_in_group("animal"):
		if carried >= 2 or not is_instance_valid(node) or not (node is Animal):
			continue
		var a := node as Animal
		if a.is_mounted or not a.is_tamed() or a.is_dead():
			continue
		if a.global_position.distance_to(old_pos) <= 185.0:
			carried += 1
			var off := Vector2(28.0 * float(carried), 14.0)
			a.global_position = dest + off
			a.home = dest + off

	if player == local_player:
		GameState.in_cold_biome = (target_zone == "ice_age_map")
		if _snow:
			_snow.global_position = dest + Vector2(60, -140)
			_snow.emitting = GameState.in_cold_biome and GameState.active
		if target_zone in ["dino_map", "mangrove_map", "ice_age_map", "mine_map"]:
			_raptor_timer = minf(_raptor_timer, 6.0)
			_animal_timer = minf(_animal_timer, 1.8)
		if world_generation.has_method("force_refresh_chunks"):
			world_generation.force_refresh_chunks()
		else:
			world_generation.last_player_chunk = Vector2i(999999, 999999)
		VFX.spawn_burst(entity_container, dest + Vector2(0, -12), ZoneDB.zone_color(target_zone), 14, 120.0, 1.0, 120.0)
		EventBus.play_sfx.emit(load("res://assets/sfx_craft.wav"), 1.35, -3.0)
		var zcfg: Dictionary = ZoneDB.ZONES[target_zone]
		GameState.message_requested.emit("Đã tới %s — %s" % [String(zcfg["name"]), String(zcfg["desc"])], ZoneDB.zone_color(target_zone))


func spawn_boss_rex() -> Node2D:
	if not is_instance_valid(local_player):
		return null
	for b in get_tree().get_nodes_in_group("boss"):
		if is_instance_valid(b) and not b.is_dead():
			return b as Node2D
	var tilemap: TileMapLayer = world_generation.tilemap_layer
	var spawn_pos := local_player.global_position + Vector2(360.0, 0.0)
	for _attempt in range(8):
		var angle := randf() * TAU
		var cand := local_player.global_position + Vector2(cos(angle), sin(angle)) * randf_range(330.0, 430.0)
		if tilemap == null or is_tile_free(tilemap.local_to_map(cand)):
			spawn_pos = cand
			break
	var boss: Node2D = BOSS_REX_SCRIPT.new()
	boss.name = "BossRex_%d" % (randi() % 10000)
	_enemies.add_child(boss)
	boss.global_position = spawn_pos
	_boss_spawned = true
	if local_player.has_method("shake_camera"):
		local_player.shake_camera(5.0, 0.35)
	GameState.message_requested.emit("MẶT ĐẤT RUNG CHUYỂN — CHÚA TỂ T-REX ĐÃ XUẤT HIỆN!", Color("ff4d4d"))
	if _is_online() and multiplayer.is_server():
		_rpc_to_ready_peers("_rpc_boss_spawned_fx", [])
	GameState.unlock_lore(
		"CHƯƠNG CUỐI — CHÚA TỂ T-REX",
		"\"Ánh lửa trại đã đánh thức kẻ săn mồi tối cao của hòn đảo! Hạ gục Bạo Chúa T-Rex để đoạt Bùa Cổ Đại và mở khoá Kết thúc Huyền Thoại!\""
	)
	return boss


@rpc("authority", "call_remote", "reliable")
func _rpc_boss_spawned_fx() -> void:
	if is_instance_valid(local_player) and local_player.has_method("shake_camera"):
		local_player.shake_camera(5.0, 0.35)
	GameState.message_requested.emit("MẶT ĐẤT RUNG CHUYỂN — CHÚA TỂ T-REX ĐÃ XUẤT HIỆN!", Color("ff4d4d"))


# --- PHÒNG ĐẤU SOLO 1v1 (5 MẠNG, SÚNG, BÚA CHIẾN & CHỖ NÚP) -----------------

func _setup_solo_arena() -> void:
	if _solo_arena != null and is_instance_valid(_solo_arena):
		return
	_solo_arena = SOLO_ARENA_SCRIPT.new()
	add_child(_solo_arena)
	if entity_container:
		move_child(_solo_arena, entity_container.get_index())
	if world_generation and world_generation.tilemap_layer:
		_solo_arena.global_position = world_generation.tilemap_layer.map_to_local(SoloArena.CENTER_TILE)
	else:
		_solo_arena.global_position = Vector2(32.0, 38432.0)


func is_pos_in_solo_arena(world_pos: Vector2) -> bool:
	return is_instance_valid(_solo_arena) and _solo_arena.is_pos_in_arena(world_pos)


func get_solo_scoreboard() -> Dictionary:
	var bot_on := is_instance_valid(_solo_arena) and _solo_arena.has_practice_bot()
	return {
		"lives": _solo_lives.duplicate(),
		"names": _solo_names.duplicate(),
		"winner": _solo_winner,
		"bot_active": bot_on,
		"bot_lives": _solo_arena.get_bot_lives() if bot_on else 0,
	}


func _set_solo_winner(wname: String) -> void:
	_solo_winner = wname
	GameState.solo_state_changed.emit()


func _grant_solo_loadout() -> void:
	# Lưu bản sao sạch toàn bộ túi đồ & chỉ số sinh tồn trước khi phát kho vũ khí Solo!
	if _pre_solo_backup.is_empty():
		_pre_solo_backup = {
			"inventory": GameState.inventory.duplicate(true),
			"equipped_gun": GameState.equipped_gun,
			"gun_mags": GameState.gun_mags.duplicate(true),
			"selected_slot": GameState.selected_slot,
			"health": GameState.health,
			"hunger": GameState.hunger,
			"warmth": GameState.warmth,
		}
	GameState.inventory.clear()
	GameState.gun_mags.clear()
	# Trang bị đầy đủ Súng + Đạn + Búa Chiến + Kiếm + Giáo + Cung cho cả 2 đấu thủ!
	for gid: String in ["pistol", "smg", "shotgun", "rifle", "sniper"]:
		GameState.inventory[gid] = 1
		GameState.gun_mags[gid] = int(GunDB.GUNS[gid]["mag"])
	GameState.inventory["ammo_pistol"] = 240
	GameState.inventory["ammo_shell"] = 96
	GameState.inventory["ammo_rifle"] = 270
	GameState.inventory["war_hammer"] = 1
	GameState.inventory["iron_sword"] = 1
	GameState.inventory["dino_spear"] = 1
	GameState.inventory["spear"] = 1
	GameState.inventory["bow"] = 1
	GameState.inventory["arrow"] = 60
	GameState.equipped_gun = "rifle"
	var wh_slot := ItemDB.HOTBAR.find("war_hammer")
	if wh_slot >= 0:
		GameState.selected_slot = wh_slot
	GameState.health = GameState.MAX_HEALTH
	GameState.hunger = GameState.MAX_HUNGER
	GameState.warmth = GameState.MAX_WARMTH
	GameState.is_downed = false
	GameState.is_dead = false
	GameState.spawn_protect_timer = 2.0
	GameState.inventory_changed.emit()
	GameState.gun_changed.emit()
	GameState.hotbar_changed.emit(GameState.selected_slot)
	GameState.stats_changed.emit()


func _restore_survival_loadout() -> void:
	if _pre_solo_backup.is_empty():
		return
	GameState.inventory = (_pre_solo_backup["inventory"] as Dictionary).duplicate(true)
	GameState.equipped_gun = String(_pre_solo_backup["equipped_gun"])
	GameState.gun_mags = (_pre_solo_backup["gun_mags"] as Dictionary).duplicate(true)
	GameState.selected_slot = int(_pre_solo_backup["selected_slot"])
	GameState.health = maxf(25.0, float(_pre_solo_backup["health"]))
	GameState.hunger = float(_pre_solo_backup["hunger"])
	GameState.warmth = float(_pre_solo_backup["warmth"])
	_pre_solo_backup.clear()
	GameState.inventory_changed.emit()
	GameState.gun_changed.emit()
	GameState.hotbar_changed.emit(GameState.selected_slot)
	GameState.stats_changed.emit()


func enter_solo_arena() -> void:
	if not is_instance_valid(local_player) or not is_instance_valid(_solo_arena):
		return
	if local_player.has_method("dismount"):
		local_player.dismount()
	_grant_solo_loadout()
	GameState.in_solo_arena = true

	var my_id := multiplayer.get_unique_id() if _is_online() else 1
	var slot_idx := 0 if my_id == 1 else (1 + posmod(_solo_lives.size(), 7))
	local_player.global_position = _solo_arena.get_spawn_point(slot_idx)
	if "velocity" in local_player:
		local_player.velocity = Vector2.ZERO
	if world_generation and world_generation.has_method("force_refresh_chunks"):
		world_generation.force_refresh_chunks()

	_solo_lives[my_id] = SoloArena.MAX_LIVES
	_solo_names[my_id] = GameState.player_name
	_solo_winner = ""
	_solo_last_attacker = ""
	_solo_arena.reset_covers()

	if _is_online():
		if _solo_arena.has_practice_bot():
			_solo_arena.dismiss_practice_bot()
		_rpc_to_ready_peers("_rpc_solo_join", [my_id, GameState.player_name])

	EventBus.play_sfx.emit(ProceduralAudio.sfx_arena_horn(), 1.0, -4.0)
	GameState.message_requested.emit("⚔ Đã vào Phòng Đấu Solo 1v1 (5 Mạng)! Dùng Súng (phím V đổi súng), Búa Chiến & núp sau Bao Cát / Trụ Đá!", Color("ffd166"))
	GameState.solo_state_changed.emit()


func exit_solo_arena() -> void:
	if not GameState.in_solo_arena:
		return
	var my_id := multiplayer.get_unique_id() if _is_online() else 1
	GameState.in_solo_arena = false
	_solo_lives.erase(my_id)
	_solo_names.erase(my_id)
	_solo_winner = ""
	if is_instance_valid(_solo_arena):
		_solo_arena.dismiss_practice_bot()
	_restore_survival_loadout()

	if is_instance_valid(local_player) and world_generation and world_generation.tilemap_layer:
		local_player.global_position = world_generation.tilemap_layer.map_to_local(Vector2i(0, 7))
		if "velocity" in local_player:
			local_player.velocity = Vector2.ZERO
		if world_generation.has_method("force_refresh_chunks"):
			world_generation.force_refresh_chunks()
	if _is_online():
		_rpc_to_ready_peers("_rpc_solo_leave", [my_id])
	GameState.message_requested.emit("⛩ Đã rời Phòng Đấu Solo về Làng Bồ Câu (túi đồ sinh tồn đã được giữ nguyên!).", Color("8ee88e"))
	GameState.solo_state_changed.emit()


func interact_solo_pedestal() -> void:
	if not is_instance_valid(_solo_arena):
		return
	if _solo_lives.size() >= 2:
		request_solo_rematch()
	else:
		_solo_arena.toggle_practice_bot()
		if _solo_arena.has_practice_bot():
			var my_id := multiplayer.get_unique_id() if _is_online() else 1
			_solo_lives[my_id] = SoloArena.MAX_LIVES
			_solo_winner = ""
			_solo_arena.reset_covers()
		GameState.solo_state_changed.emit()


func request_solo_rematch() -> void:
	if not is_instance_valid(_solo_arena):
		return
	_apply_solo_rematch()
	if _is_online():
		_rpc_to_ready_peers("_rpc_solo_rematch", [])


func _apply_solo_rematch() -> void:
	_solo_winner = ""
	_solo_last_attacker = ""
	for pid in _solo_lives.keys():
		_solo_lives[pid] = SoloArena.MAX_LIVES
	if is_instance_valid(_solo_arena):
		_solo_arena.reset_covers()
		if _solo_arena.has_practice_bot():
			_solo_arena.spawn_practice_bot()
	if GameState.in_solo_arena and is_instance_valid(local_player):
		var my_id := multiplayer.get_unique_id() if _is_online() else 1
		_solo_lives[my_id] = SoloArena.MAX_LIVES
		_solo_names[my_id] = GameState.player_name
		var pids_r: Array = _solo_lives.keys()
		pids_r.sort()
		var r_slot := maxi(0, pids_r.find(my_id))
		local_player.global_position = _solo_arena.get_spawn_point(r_slot)
		GameState.health = GameState.MAX_HEALTH
		GameState.spawn_protect_timer = 2.0
		for gid: String in GunDB.GUNS.keys():
			if GameState.count(gid) > 0:
				GameState.gun_mags[gid] = int(GunDB.GUNS[gid]["mag"])
		GameState.gun_changed.emit()
		GameState.stats_changed.emit()
		EventBus.play_sfx.emit(ProceduralAudio.sfx_arena_horn(), 1.0, -4.0)
		GameState.message_requested.emit("⚔ BẮT ĐẦU VÁN SOLO MỚI — MỖI NGƯỜI 5 MẠNG (♥♥♥♥♥)!", Color("ffd166"))
	GameState.solo_state_changed.emit()


func pvp_damage_player(target: Node2D, dmg: float, weapon_label: String, from_pos: Vector2, knock_force: float = 120.0) -> void:
	if not is_instance_valid(target) or not is_pos_in_solo_arena(target.global_position):
		return
	var away := (target.global_position - from_pos).normalized() if target.global_position.distance_to(from_pos) > 1.0 else Vector2.RIGHT
	var impulse := away * knock_force
	if not _is_online() or target.is_multiplayer_authority():
		_apply_local_pvp_hit(dmg, GameState.player_name, weapon_label, impulse)
		return
	var peer_id := target.name.to_int()
	if peer_id > 0:
		if multiplayer.is_server():
			rpc_id(peer_id, "_rpc_pvp_hit_player", dmg, GameState.player_name, weapon_label, impulse.x, impulse.y)
		else:
			rpc_id(1, "_rpc_relay_pvp_hit", peer_id, dmg, GameState.player_name, weapon_label, impulse.x, impulse.y)


func _apply_local_pvp_hit(dmg: float, attacker_name: String, weapon_label: String, impulse: Vector2) -> void:
	if not GameState.in_solo_arena or GameState.spawn_protect_timer > 0.0:
		return
	_solo_last_attacker = attacker_name
	_solo_last_weapon = weapon_label
	if is_instance_valid(local_player) and local_player.has_method("apply_pvp_knockback"):
		local_player.apply_pvp_knockback(impulse)
	GameState.hurt(dmg, "Trúng %s của %s!" % [weapon_label, attacker_name])


func _on_local_solo_ko() -> void:
	if not GameState.in_solo_arena or not is_instance_valid(_solo_arena):
		return
	if not is_instance_valid(local_player) or not is_pos_in_solo_arena(local_player.global_position):
		return
	var my_id := multiplayer.get_unique_id() if _is_online() else 1
	var left := maxi(0, int(_solo_lives.get(my_id, SoloArena.MAX_LIVES)) - 1)
	_solo_lives[my_id] = left
	var killer := _solo_last_attacker if _solo_last_attacker != "" else "Đối thủ"
	var wlbl := _solo_last_weapon if _solo_last_weapon != "" else "Vũ khí"

	# Hồi sinh ở góc xa đối thủ nhất (sau bao cát an toàn!)
	var enemy_pos := _solo_arena.global_position
	for p in get_tree().get_nodes_in_group("player"):
		if p != local_player and is_instance_valid(p) and is_pos_in_solo_arena(p.global_position):
			enemy_pos = p.global_position
			break
	if is_instance_valid(local_player):
		local_player.global_position = _solo_arena.pick_respawn_corner(enemy_pos)
		if "velocity" in local_player:
			local_player.velocity = Vector2.ZERO
	for gid: String in GunDB.GUNS.keys():
		if GameState.count(gid) > 0:
			GameState.gun_mags[gid] = int(GunDB.GUNS[gid]["mag"])
	GameState.gun_changed.emit()

	if _is_online():
		_rpc_to_ready_peers("_rpc_solo_ko", [my_id, left, killer, wlbl])
	_handle_solo_ko_ui(my_id, left, killer, wlbl)


func _handle_solo_ko_ui(victim_id: int, lives_left: int, killer_name: String, weapon_label: String) -> void:
	_solo_lives[victim_id] = lives_left
	var vname := String(_solo_names.get(victim_id, "Đấu thủ"))
	EventBus.play_sfx.emit(ProceduralAudio.sfx_arena_horn(), 1.12 if lives_left > 0 else 0.92, -3.5)
	if lives_left <= 0:
		if _solo_lives.size() >= 3:
			var alive_ids: Array[int] = []
			for pid in _solo_lives.keys():
				if int(_solo_lives[pid]) > 0:
					alive_ids.append(int(pid))
			if alive_ids.size() == 1:
				var win_name := String(_solo_names.get(alive_ids[0], killer_name))
				_solo_winner = win_name
				GameState.message_requested.emit("🏆 %s CHIẾN THẮNG ĐẤU TRƯỜNG SOLO! — Bấm F5 hoặc Đấu lại!" % win_name, Color("ffd166"))
			else:
				GameState.message_requested.emit("💀 %s đã hết 5 mạng và bị loại! (Còn %d đấu thủ)" % [vname, alive_ids.size()], Color("ff8c42"))
		else:
			_solo_winner = killer_name
			GameState.message_requested.emit("🏆 %s CHIẾN THẮNG SOLO! (%s đã hết 5 mạng) — Bấm F5 hoặc Đấu lại!" % [killer_name, vname], Color("ffd166"))
	else:
		GameState.message_requested.emit("⚔ %s hạ gục %s bằng %s! (%s còn %d ♥)" % [killer_name, vname, weapon_label, vname, lives_left], Color("ff8c42"))
	GameState.solo_state_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _rpc_solo_sync_full(lives: Dictionary, names: Dictionary, winner: String) -> void:
	_solo_lives = lives.duplicate()
	_solo_names = names.duplicate()
	_solo_winner = winner
	GameState.solo_state_changed.emit()


func broadcast_solo_cover_damage(cover_id: int, dmg: float) -> void:
	if _is_online():
		_rpc_to_ready_peers("_rpc_solo_cover_damage", [cover_id, dmg])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_solo_join(peer_id: int, p_name: String) -> void:
	_solo_lives[peer_id] = SoloArena.MAX_LIVES
	_solo_names[peer_id] = p_name
	_solo_winner = ""
	if is_instance_valid(_solo_arena) and _solo_arena.has_practice_bot():
		_solo_arena.dismiss_practice_bot()
	if not GameState.in_solo_arena:
		GameState.message_requested.emit("⚔ %s đang chờ bạn ở Phòng Đấu Solo 1v1 (5 Mạng)! Bấm G hoặc tới Cổng Solo ở Làng Bồ Câu!" % p_name, Color("ffd166"))
	else:
		var my_id := multiplayer.get_unique_id() if _is_online() else 1
		_solo_lives[my_id] = SoloArena.MAX_LIVES
		_solo_names[my_id] = GameState.player_name
		GameState.message_requested.emit("⚔ %s đã vào Phòng Solo! Trận 1v1 (5 Mạng ♥♥♥♥♥) bắt đầu!" % p_name, Color("ffd166"))
		EventBus.play_sfx.emit(ProceduralAudio.sfx_arena_horn(), 1.0, -4.0)
	_relay_to_other_peers("_rpc_solo_join", [peer_id, p_name])
	GameState.solo_state_changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_solo_leave(peer_id: int) -> void:
	_solo_lives.erase(peer_id)
	_solo_names.erase(peer_id)
	_relay_to_other_peers("_rpc_solo_leave", [peer_id])
	GameState.solo_state_changed.emit()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_relay_pvp_hit(target_peer: int, dmg: float, attacker_name: String, weapon_label: String, ix: float, iy: float) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	if target_peer == 1:
		_apply_local_pvp_hit(dmg, attacker_name, weapon_label, Vector2(ix, iy))
	elif target_peer > 1:
		rpc_id(target_peer, "_rpc_pvp_hit_player", dmg, attacker_name, weapon_label, ix, iy)


@rpc("authority", "call_remote", "reliable")
func _rpc_pvp_hit_player(dmg: float, attacker_name: String, weapon_label: String, ix: float, iy: float) -> void:
	_apply_local_pvp_hit(dmg, attacker_name, weapon_label, Vector2(ix, iy))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_solo_ko(victim_id: int, lives_left: int, killer_name: String, weapon_label: String) -> void:
	_handle_solo_ko_ui(victim_id, lives_left, killer_name, weapon_label)
	_relay_to_other_peers("_rpc_solo_ko", [victim_id, lives_left, killer_name, weapon_label])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_solo_rematch() -> void:
	_apply_solo_rematch()
	_relay_to_other_peers("_rpc_solo_rematch", [])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_solo_cover_damage(cover_id: int, dmg: float) -> void:
	if is_instance_valid(_solo_arena):
		_solo_arena.damage_cover(cover_id, dmg, false)
	_relay_to_other_peers("_rpc_solo_cover_damage", [cover_id, dmg])


func _on_phase_changed(is_night: bool) -> void:
	if is_night:
		_enemy_timer = 3.0
		EventBus.play_music.emit(ProceduralAudio.music_night(), 1.8)
		GameState.message_requested.emit("Mặt trời lặn. Bóng đêm xuất hiện.", Color("ff6b6b"))
		if TimeManager.day >= 3 and not _boss_spawned and GameState.difficulty > 0:
			if (not _is_online()) or multiplayer.is_server():
				spawn_boss_rex()
	else:
		EventBus.play_music.emit(ProceduralAudio.music_day(), 1.8)
		# LAN: chỉ Host quyết định lúc quái tan; Client theo snapshot của Host (tránh đồng hồ lệch làm quái biến mất sớm)
		if (not _is_online()) or multiplayer.is_server():
			for e in get_tree().get_nodes_in_group("enemy"):
				if is_instance_valid(e):
					e.despawn_at_dawn()
		GameState.message_requested.emit("Bình minh ngày %d. Bóng đêm tan biến." % TimeManager.day, Color("ffd166"))


# --- Lưu / nạp ---------------------------------------------------------------

func save_game() -> bool:
	if not GameState.active or GameState.is_dead or GameState.has_won or GameState.in_solo_arena:
		return false
	if not is_instance_valid(local_player):
		return false

	var depleted: Array = []
	for t in world_generation.depleted_tiles.keys():
		depleted.append([t.x, t.y])

	var structures: Array = []
	for node in _structures:
		if not is_instance_valid(node):
			continue
		if node.has_method("add_fuel"):
			structures.append({
				"type": "campfire",
				"x": node.global_position.x,
				"y": node.global_position.y,
				"fuel": node.fuel,
			})
		elif node is Wall:
			structures.append({
				"type": "wall",
				"x": node.global_position.x,
				"y": node.global_position.y,
				"hp": node.hp,
				"tile": [node.tile_pos.x, node.tile_pos.y],
			})
		elif node is FarmPlot:
			structures.append(node.get_save_data())
		elif node is Trough:
			structures.append(node.get_save_data())
		elif node.is_in_group("wood_floor"):
			structures.append(node.get_save_data())
		elif node.is_in_group("house_wall"):
			structures.append(node.get_save_data())
		elif node.is_in_group("door"):
			structures.append(node.get_save_data())
		elif node.is_in_group("fence_gate"):
			structures.append(node.get_save_data())
		elif node.is_in_group("chest"):
			structures.append(node.get_save_data())
		elif node.is_in_group("furnace"):
			structures.append(node.get_save_data())
		elif node.is_in_group("beehive"):
			structures.append(node.get_save_data())
		elif node.is_in_group("bed"):
			structures.append(node.get_save_data())
		elif node.is_in_group("torch_post"):
			structures.append(node.get_save_data())
		elif node.is_in_group("fish_pond"):
			structures.append(node.get_save_data())
		elif node.is_in_group("spike_trap"):
			structures.append(node.get_save_data())

	# vật nuôi: chỉ lưu con đã thuần hoá (thú hoang thì để thế giới tự sinh lại)
	var animals: Array = []
	for a in get_tree().get_nodes_in_group("animal"):
		if not is_instance_valid(a) or not a.is_tamed():
			continue
		var entry: Dictionary = a.get_save_data()
		animals.append(entry)

	var data := {
		"seed": current_world_seed,
		"day": TimeManager.day,
		"time_in_day": TimeManager.time_in_day,
		"nights_survived": GameState.nights_survived,
		"bosses_slain": GameState.bosses_slain,
		"ruins_opened": GameState.ruins_opened,
		"shipwreck_looted": GameState.shipwreck_looted,
		"difficulty": GameState.difficulty,
		"has_built_fire": GameState.has_built_fire,
		"has_farm": GameState.has_farm,
		"has_animal": GameState.has_animal,
		"animals_tamed": GameState.animals_tamed,
		"trees_chopped": GameState.trees_chopped,
		"stones_mined": GameState.stones_mined,
		"items_crafted": GameState.items_crafted,
		"enemies_slain": GameState.enemies_slain,
		"distance_traveled": GameState.distance_traveled,
		"freeplay_after_win": GameState.freeplay_after_win,
		"health": GameState.health,
		"hunger": GameState.hunger,
		"warmth": GameState.warmth,
		"well_fed_timer": GameState.well_fed_timer,
		"inventory": GameState.inventory,
		"equipped_gun": GameState.equipped_gun,
		"gun_mags": GameState.gun_mags,
		"player": [local_player.global_position.x, local_player.global_position.y],
		"depleted": depleted,
		"structures": structures,
		"animals": animals,
	}

	var ok := SaveGame.write(data)
	if ok:
		print("[save] đã lưu: ngày %d, %d ô đã khai thác, %d công trình"
			% [TimeManager.day, depleted.size(), structures.size()])
	return ok


func _load_from_disk() -> void:
	var data := SaveGame.read()
	if data.is_empty():
		print("[save] không có file lưu hợp lệ")
		return

	current_world_seed = int(data.get("seed", randi()))

	# đặt seed TRƯỚC khi chunk đầu tiên được sinh
	world_generation.depleted_tiles.clear()
	for pair in data.get("depleted", []):
		if pair is Array and pair.size() >= 2:
			world_generation.mark_depleted(Vector2i(int(pair[0]), int(pair[1])))

	if is_instance_valid(local_player):
		world_generation.setup_world_data(current_world_seed, local_player)
		var p: Array = data.get("player", [0, 0])
		if p.size() >= 2:
			local_player.global_position = Vector2(float(p[0]), float(p[1]))

	GameState.inventory = SaveGame.inventory_from_json(data.get("inventory", {}))
	GameState.equipped_gun = String(data.get("equipped_gun", ""))
	GameState.gun_mags = SaveGame.inventory_from_json(data.get("gun_mags", {}))
	GameState.health = float(data.get("health", GameState.MAX_HEALTH))
	GameState.hunger = float(data.get("hunger", 80.0))
	GameState.warmth = float(data.get("warmth", GameState.MAX_WARMTH))
	GameState.well_fed_timer = float(data.get("well_fed_timer", 0.0))
	GameState.nights_survived = int(data.get("nights_survived", 0))
	GameState.bosses_slain = int(data.get("bosses_slain", 0))
	GameState.ruins_opened = int(data.get("ruins_opened", 0))
	GameState.shipwreck_looted = bool(data.get("shipwreck_looted", false))
	GameState.difficulty = int(data.get("difficulty", 1))
	GameState.has_built_fire = bool(data.get("has_built_fire", false))
	GameState.has_farm = bool(data.get("has_farm", false))
	GameState.has_animal = bool(data.get("has_animal", false))
	GameState.animals_tamed = int(data.get("animals_tamed", 0))
	GameState.trees_chopped = int(data.get("trees_chopped", 0))
	GameState.stones_mined = int(data.get("stones_mined", 0))
	GameState.items_crafted = int(data.get("items_crafted", 0))
	GameState.enemies_slain = int(data.get("enemies_slain", 0))
	GameState.distance_traveled = float(data.get("distance_traveled", 0.0))
	GameState.freeplay_after_win = bool(data.get("freeplay_after_win", false))

	TimeManager.day = int(data.get("day", 1))
	TimeManager.time_in_day = float(data.get("time_in_day", 0.0))
	TimeManager.is_night = TimeManager.time_in_day >= TimeManager.DAY_LENGTH

	# dựng lại công trình đã đặt
	for s in data.get("structures", []):
		if typeof(s) != TYPE_DICTIONARY:
			continue
		var pos := Vector2(float(s.get("x", 0)), float(s.get("y", 0)))
		match String(s.get("type", "")):
			"campfire":
				_spawn_campfire(pos, float(s.get("fuel", 120.0)))
			"wall":
				var w := _restore_structure(WALL_SCRIPT, s, pos)
				if w and s.has("hp"):
					w.set("hp", float(s.get("hp", 90.0)))
			"farm":
				var f := _restore_structure(FARM_SCRIPT, s, pos)
				if f:
					f.restore(s)
			"trough":
				var t := _restore_structure(TROUGH_SCRIPT, s, pos)
				if t:
					t.set("feed", int(s.get("feed", 0)))
			"wood_floor":
				_restore_structure(FLOOR_SCRIPT, s, pos)
			"house_wall":
				var hw := _restore_structure(HOUSE_WALL_SCRIPT, s, pos)
				if hw:
					hw.restore(s)
			"door":
				var d := _restore_structure(DOOR_SCRIPT, s, pos)
				if d:
					d.restore(s)
			"fence_gate":
				var fg := _restore_structure(GATE_SCRIPT, s, pos)
				if fg:
					fg.restore(s)
			"chest":
				var ch := _restore_structure(CHEST_SCRIPT, s, pos)
				if ch:
					ch.restore(s)
			"furnace":
				_restore_structure(FURNACE_SCRIPT, s, pos)
			"beehive":
				var bh := _restore_structure(BEEHIVE_SCRIPT, s, pos)
				if bh:
					bh.restore(s)
			"bed":
				_restore_structure(BED_SCRIPT, s, pos)
			"torch_post":
				_restore_structure(TORCH_POST_SCRIPT, s, pos)
			"fish_pond":
				var fp := _restore_structure(POND_SCRIPT, s, pos)
				if fp:
					fp.restore(s)
			"spike_trap":
				var st := _restore_structure(SPIKE_TRAP_SCRIPT, s, pos)
				if st:
					st.restore(s)

	# dựng lại vật nuôi đã thuần hoá
	for a in data.get("animals", []):
		if typeof(a) != TYPE_DICTIONARY:
			continue
		var animal := _spawn_animal(
			Vector2(float(a.get("x", 0)), float(a.get("y", 0))),
			String(a.get("species", "fowl")))
		animal.restore(a)
		# đánh dấu đã thuần hoá để không bị coi là thú hoang
		animal.state = Animal.State.TAMED

	GameState.active = true
	TimeManager.active = true
	_refresh_all_connections()
	GameState.stats_changed.emit()
	GameState.inventory_changed.emit()

	if _hud and _hud.has_method("skip_intro"):
		_hud.call("skip_intro")

	GameState.message_requested.emit("Tiếp tục từ ngày %d." % TimeManager.day, Color("ffd166"))
	print("[save] đã nạp: ngày %d, seed %d" % [TimeManager.day, current_world_seed])


func _spawn_campfire(pos: Vector2, fuel: float) -> void:
	var tile: Vector2i = world_generation.tilemap_layer.local_to_map(pos)
	var node = CAMPFIRE_SCRIPT.new()
	node.name = "Campfire_%d_%d" % [tile.x, tile.y]
	entity_container.add_child(node)
	_structures.append(node)
	node.global_position = pos
	node.set("tile_pos", tile)
	_occupied[tile] = node
	node.fuel = clampf(fuel, 1.0, 300.0)


## Dựng lại hàng rào / đất trồng từ file lưu và đăng ký ô đã chiếm.
func _restore_structure(script_res: Script, data: Dictionary, pos: Vector2) -> Node:
	var node = script_res.new()
	node.name = "%s_%d_%d" % [String(data.get("type", "structure")), int(pos.x), int(pos.y)]
	entity_container.add_child(node)
	_structures.append(node)
	node.global_position = pos

	var tile: Vector2i = world_generation.tilemap_layer.local_to_map(pos)
	if data.has("tile") and data["tile"] is Array and data["tile"].size() >= 2:
		tile = Vector2i(int(data["tile"][0]), int(data["tile"][1]))

	node.set("tile_pos", tile)
	# Sàn gỗ nằm ở lớp riêng: nếu ghi nhầm vào _occupied thì sau khi nạp lại
	# sẽ không còn được tính là "trong nhà" (mất buff chắn lạnh) và chặn việc
	# đặt tường/cửa lên trên sàn.
	if script_res == FLOOR_SCRIPT:
		_floor_occupied[tile] = node
	else:
		_occupied[tile] = node
	return node


func _on_run_ended() -> void:
	# chết -> lượt chơi kết thúc, xoá file lưu (thắng thì giữ để còn chọn Chơi tiếp tự do)
	if GameState.is_dead:
		SaveGame.erase()


func _spawn_initial_players() -> void:
	_client_world_synced = false
	_ready_peers.clear()
	if _has_net_peer():
		multiplayer.peer_disconnected.connect(_despawn_player)
		multiplayer.server_disconnected.connect(_on_server_disconnected)
		if not multiplayer.is_server() and not NetworkManager.version_mismatch.is_connected(_on_net_version_mismatch):
			NetworkManager.version_mismatch.connect(_on_net_version_mismatch)

		if multiplayer.is_server():
			current_world_seed = randi_range(1, 9999999)
			_spawn_player(1)
		else:
			# Lệch bản game với Host (đã phát hiện lúc bắt tay): báo rõ ràng rồi
			# quay lại menu thay vì treo màn hình đen. Hoãn 1 nhịp để World _ready xong.
			if NetworkManager.last_join_error != "":
				_on_net_version_mismatch.call_deferred(NetworkManager.get_build_sig(), "")
				return
			# Chống trượt RPC: khi World của Client load xong mới báo Host spawn nhân vật & gửi toàn bộ snapshot
			if _is_online():
				rpc_id(1, "_rpc_client_world_ready")
			_client_sync_watchdog()
	else:
		current_world_seed = randi_range(1, 9999999)
		_spawn_player(1)

	GameState.start_new_run()
	GameState.active = false          # chờ người chơi bấm "Bắt đầu" ở màn mở đầu
	TimeManager.active = false
	# LAN: Host không chờ màn mở đầu nữa -> 2 máy cùng chạy đồng hồ/ngày đêm ngay từ khung hình đầu
	if _has_net_peer() and multiplayer.is_server():
		if _hud and _hud.has_method("skip_intro"):
			_hud.call("skip_intro")
		GameState.active = true
		TimeManager.active = true


## Host đóng phòng: MultiplayerSpawner giải phóng luôn node người chơi của client,
## nên phải bỏ tham chiếu ngay — nếu không HUD/minimap sẽ chạy tiếp với con trỏ chết.
func _on_server_disconnected() -> void:
	local_player = null
	_client_world_synced = false
	# WorldGeneration cũng giữ tham chiếu tới node vừa bị giải phóng -> phải xoá,
	# nếu không update_chunks() sẽ truy cập .global_position trên con trỏ chết.
	world_generation.player_node = null
	GameState.message_requested.emit("Máy chủ đã đóng phòng.", Color("ff6b6b"))
	EventBus.request_back_to_menu.emit()


## Client kết nối được nhưng chưa nhận snapshot -> tự động gửi lại yêu cầu mỗi giây,
## nếu quá 12 giây vẫn mất kết nối thì báo lỗi và quay về menu.
func _client_sync_watchdog() -> void:
	for i in 12:
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree():
			return
		if _client_world_synced and is_instance_valid(local_player):
			return
		if _is_online() and not multiplayer.is_server():
			rpc_id(1, "_rpc_client_world_ready")
	# Quá 12 giây không có snapshot: nhiều khả năng hai máy lệch bản game (checksum
	# RPC của node World khác nhau nên Godot loại mọi RPC tới World). Báo rõ ràng
	# và trả người chơi về menu "Chơi chung" để thấy thông báo, thay vì treo đen.
	NetworkManager.last_join_error = "Không nhận được dữ liệu thế giới từ máy chủ. Hai máy có thể đang dùng phiên bản game khác nhau — hãy dùng chung một bản mới nhất; nếu vẫn lỗi hãy kiểm tra tường lửa / kết nối mạng."
	_on_net_version_mismatch()


## Client lệch phiên bản so với Host (hoặc không nhận được snapshot): báo rõ,
## đóng kết nối và quay lại menu "Chơi chung" — menu sẽ hiện lại last_join_error.
func _on_net_version_mismatch(_local_sig: String = "", _host_sig: String = "") -> void:
	if _client_world_synced:
		return
	_client_world_synced = true
	var msg := NetworkManager.last_join_error
	if msg == "":
		msg = "Hai máy đang dùng phiên bản game khác nhau. Hãy dùng chung một bản game mới nhất rồi vào lại."
		NetworkManager.last_join_error = msg
	GameState.message_requested.emit(msg, Color("ff6b6b"))
	print("[NET] ", msg)
	NetworkManager.close_connection()
	EventBus.request_start_multiplayer_menu.emit()


func _spawn_player(peer_id: int) -> void:
	if _is_online() and not multiplayer.is_server():
		return
	if entity_container.get_node_or_null(str(peer_id)) != null:
		return

	var player_instance = player_scene.instantiate()
	player_instance.name = str(peer_id)
	entity_container.add_child(player_instance)

	# Đặt vị trí khởi đầu sạch sẽ giữa quảng trường Làng Bồ Câu, tránh chồng vào tượng hoặc chồng lên nhau
	var sp_tile := ZoneDB.spawn_tile_for("pigeon_village")
	var base_pos := Vector2(sp_tile.x * 64.0 + 32.0, sp_tile.y * 64.0 + 32.0)
	if world_generation and world_generation.tilemap_layer:
		base_pos = world_generation.tilemap_layer.map_to_local(sp_tile)
	var peer_offset := Vector2.ZERO
	if peer_id != 1:
		var ang := float(peer_id % 16) * (TAU / 12.0)
		peer_offset = Vector2(cos(ang), sin(ang)) * 44.0
	player_instance.global_position = base_pos + peer_offset

	if (not _is_online()) or peer_id == multiplayer.get_unique_id():
		local_player = player_instance
		world_generation.setup_world_data(current_world_seed, player_instance)
		_peer_appearances[peer_id] = [
			GameState.hair_color.to_html(false),
			GameState.shirt_color.to_html(false),
			GameState.pants_color.to_html(false),
			GameState.player_name,
			GameState.character_id,
		]
	# Lưu ý: không bắn snapshot ngay tại peer_connected vì Client lúc đó thường chưa load xong World.tscn;
	# snapshot sẽ được gửi ngay khi Client báo _rpc_client_world_ready().


func _get_structure_net_state(node: Node) -> Dictionary:
	if not is_instance_valid(node):
		return {}
	if node.has_method("get_net_state"):
		return node.get_net_state()
	if node.is_in_group("door") or node.is_in_group("fence_gate"):
		return {"is_open": bool(node.get("is_open"))}
	if node.is_in_group("chest"):
		return {"items": (node.get("items") as Dictionary).duplicate()}
	if node.is_in_group("wall") or node.is_in_group("house_wall"):
		return {"hp": float(node.get("hp"))}
	if node.is_in_group("spike_trap"):
		return {"uses": int(node.get("uses_left"))}
	return {}


func _apply_structure_net_state(node: Node, state: Dictionary) -> void:
	if not is_instance_valid(node) or state.is_empty():
		return
	if node.has_method("apply_net_state"):
		node.apply_net_state(state)
	elif (node.is_in_group("door") or node.is_in_group("fence_gate")) and state.has("is_open"):
		if node.has_method("set_open_remote"):
			node.set_open_remote(bool(state["is_open"]))
	elif node.is_in_group("chest") and state.has("items"):
		if node.has_method("set_items_remote"):
			node.set_items_remote(state["items"])
	elif (node.is_in_group("wall") or node.is_in_group("house_wall")) and state.has("hp"):
		node.set("hp", float(state["hp"]))
	elif node.is_in_group("spike_trap") and state.has("uses"):
		node.set("uses_left", int(state["uses"]))


func _send_world_snapshot_to_peer(peer_id: int) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	rpc_id(peer_id, "sync_world_to_client", current_world_seed)
	rpc_id(peer_id, "_sync_environment", TimeManager.day, TimeManager.time_in_day, TimeManager.is_night, GameState.is_raining, GameState.difficulty)
	rpc_id(peer_id, "_sync_depleted_tiles", world_generation.depleted_tiles.keys())
	if not world_generation.picked_fruit_tiles.is_empty():
		rpc_id(peer_id, "_sync_picked_fruits", world_generation.picked_fruit_tiles.keys())
	for pid in _peer_appearances.keys():
		var arr: Array = _peer_appearances[pid]
		if arr.size() >= 3:
			var pname := String(arr[3]) if arr.size() >= 4 else "Người chơi"
			var pcid := String(arr[4]) if arr.size() >= 5 else ""
			rpc_id(peer_id, "_rpc_set_player_appearance", int(pid), String(arr[0]), String(arr[1]), String(arr[2]), pname, pcid)
	for pid in _peer_held.keys():
		rpc_id(peer_id, "_rpc_set_player_held", int(pid), String(_peer_held[pid]))
	for pid in _peer_aim.keys():
		rpc_id(peer_id, "_rpc_set_player_aim", int(pid), float(_peer_aim[pid]))
	for pid in _peer_riding.keys():
		if bool(_peer_riding[pid]):
			rpc_id(peer_id, "_rpc_player_fx", int(pid), "ride", [true])
	for pid in _peer_downed.keys():
		if bool(_peer_downed[pid]):
			rpc_id(peer_id, "_rpc_set_player_downed", int(pid), true)
	for node in _structures:
		if not is_instance_valid(node):
			continue
		var sid := _item_id_for_structure(node)
		if sid == "":
			continue
		var st: Vector2i = world_generation.tilemap_layer.local_to_map(node.global_position)
		if "tile_pos" in node:
			st = node.get("tile_pos")
		var net_state := _get_structure_net_state(node)
		rpc_id(peer_id, "_rpc_place_structure", sid, st.x, st.y, node.global_position.x, node.global_position.y, net_state)
	for pk_id in _pickups_by_id.keys():
		var pk = _pickups_by_id[pk_id]
		if is_instance_valid(pk):
			rpc_id(peer_id, "_rpc_spawn_pickup", String(pk_id), String(pk.item_id), int(pk.amount), pk.global_position.x, pk.global_position.y)
	if not _solo_lives.is_empty():
		rpc_id(peer_id, "_rpc_solo_sync_full", _solo_lives, _solo_names, _solo_winner)
	_broadcast_mob_snapshot(peer_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_world_ready() -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if peer_id <= 1:
		return
	_ready_peers[peer_id] = true
	if entity_container.get_node_or_null(str(peer_id)) == null:
		_spawn_player(peer_id)

	# 1. Đảm bảo Client mới nhận đầy đủ node nhân vật của mọi người chơi (Host + các Client khác + chính nó)
	for child in entity_container.get_children():
		if not is_instance_valid(child) or not child.is_in_group("player"):
			continue
		var cpid := child.name.to_int()
		if cpid > 0:
			rpc_id(peer_id, "_rpc_ensure_player", cpid, child.global_position.x, child.global_position.y)

	# 2. Báo các Client khác (đã vào World) tạo node nhân vật cho người mới vào
	var new_p := entity_container.get_node_or_null(str(peer_id)) as Node2D
	if is_instance_valid(new_p):
		for opid in _ready_peers.keys():
			if int(opid) != peer_id:
				rpc_id(int(opid), "_rpc_ensure_player", peer_id, new_p.global_position.x, new_p.global_position.y)

	# 3. Bật đồng bộ vị trí MultiplayerSynchronizer của Host tới Client vừa sẵn sàng
	if is_instance_valid(local_player):
		var hsync := local_player.get_node_or_null("MultiplayerSynchronizer") as MultiplayerSynchronizer
		if hsync:
			hsync.set_visibility_for(peer_id, true)

	# 4. Gửi toàn bộ snapshot thế giới (seed, môi trường, cây đã chặt, công trình, vật phẩm rơi, quái/thú)
	_send_world_snapshot_to_peer(peer_id)
	GameState.message_requested.emit("🌐 Có người vừa vào phòng (%d người đang chơi)" % NetworkManager.get_connected_player_count(), Color("8ee88e"))


@rpc("authority", "call_remote", "reliable")
func _rpc_ensure_player(peer_id: int, wx: float, wy: float) -> void:
	var existing := entity_container.get_node_or_null(str(peer_id))
	if existing == null:
		var p_inst = player_scene.instantiate()
		p_inst.name = str(peer_id)
		entity_container.add_child(p_inst)
		p_inst.global_position = Vector2(wx, wy)
		existing = p_inst
	if _peer_appearances.has(peer_id) and existing.has_method("apply_appearance"):
		var arr: Array = _peer_appearances[peer_id]
		if arr.size() >= 3:
			var pname := String(arr[3]) if arr.size() >= 4 else ""
			var pcid := String(arr[4]) if arr.size() >= 5 else ""
			existing.apply_appearance(Color(String(arr[0])), Color(String(arr[1])), Color(String(arr[2])), pname, pcid)
	if _peer_held.has(peer_id) and existing.has_method("set_remote_held"):
		existing.set_remote_held(String(_peer_held[peer_id]))
	if _peer_aim.has(peer_id) and existing.has_method("set_remote_aim"):
		existing.set_remote_aim(float(_peer_aim[peer_id]))
	if _peer_downed.has(peer_id) and bool(_peer_downed[peer_id]) and existing.has_method("set_downed"):
		existing.set_downed(true)


func _despawn_player(peer_id: int) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	_ready_peers.erase(peer_id)
	_peer_appearances.erase(peer_id)
	_peer_held.erase(peer_id)
	_peer_aim.erase(peer_id)
	_peer_riding.erase(peer_id)
	_peer_downed.erase(peer_id)
	var was_in_solo := _solo_lives.has(peer_id)
	_solo_lives.erase(peer_id)
	_solo_names.erase(peer_id)
	if is_instance_valid(local_player):
		var hsync := local_player.get_node_or_null("MultiplayerSynchronizer") as MultiplayerSynchronizer
		if hsync:
			hsync.set_visibility_for(peer_id, false)
	var p_node = entity_container.get_node_or_null(str(peer_id))
	if p_node:
		p_node.queue_free()
	_rpc_to_ready_peers("_rpc_despawn_player", [peer_id])
	if was_in_solo:
		_rpc_to_ready_peers("_rpc_solo_leave", [peer_id])
		GameState.solo_state_changed.emit()
	GameState.message_requested.emit("🌐 Một người chơi vừa rời phòng (%d người còn lại)" % NetworkManager.get_connected_player_count(), Color("ffd166"))


@rpc("authority", "call_remote", "reliable")
func _rpc_despawn_player(peer_id: int) -> void:
	var p_node = entity_container.get_node_or_null(str(peer_id))
	if p_node:
		p_node.queue_free()


# --- Vật phẩm rơi ------------------------------------------------------------

func spawn_pickup(item_id: String, amount: int, world_pos: Vector2, net_id: String = "", broadcast: bool = true, drop_delay: float = 0.0, toss_vec: Vector2 = Vector2.ZERO) -> Pickup:
	var pid := net_id
	if pid == "":
		_pickup_seq += 1
		var uid := multiplayer.get_unique_id() if _is_online() else 1
		pid = "pk_%d_%d" % [uid, _pickup_seq]
	if _pickups_by_id.has(pid) and is_instance_valid(_pickups_by_id[pid]):
		return _pickups_by_id[pid] as Pickup
	var p := Pickup.new()
	p.pickup_id = pid
	p.setup(item_id, amount)
	if drop_delay > 0.0:
		p.set_drop_grace(drop_delay, toss_vec)
	p.global_position = world_pos
	add_child(p)
	_pickups_by_id[pid] = p
	p.tree_exiting.connect(func() -> void:
		if _pickups_by_id.get(pid) == p:
			_pickups_by_id.erase(pid)
	)
	if broadcast and _is_online():
		_rpc_to_ready_peers("_rpc_spawn_pickup", [pid, item_id, amount, world_pos.x, world_pos.y, drop_delay, toss_vec.x, toss_vec.y])
	return p


func drop_player_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0 or not is_instance_valid(local_player):
		return false
	var have := GameState.count(item_id)
	var drop_qty := mini(qty, have)
	if drop_qty <= 0 or not GameState.remove_item(item_id, drop_qty):
		return false
	var dir := Vector2.DOWN
	if "last_direction" in local_player:
		var ld: Vector2 = local_player.get("last_direction")
		if ld.length() > 0.1:
			dir = ld.normalized()
	var origin := local_player.global_position + dir * 36.0
	spawn_pickup(item_id, drop_qty, origin, "", true, 2.4, dir * 22.0)
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_pickup.wav"), origin, 0.85, -8.0)
	GameState.message_requested.emit("Đã vứt %dx %s ra đất." % [drop_qty, ItemDB.item_name(item_id)], Color("d8d2c5"))
	return true


@rpc("any_peer", "call_remote", "reliable")
func _rpc_spawn_pickup(pid: String, item_id: String, amount: int, wx: float, wy: float, drop_delay: float = 0.0, tvx: float = 0.0, tvy: float = 0.0) -> void:
	if _pickups_by_id.has(pid) and is_instance_valid(_pickups_by_id[pid]):
		return
	spawn_pickup(item_id, amount, Vector2(wx, wy), pid, false, drop_delay, Vector2(tvx, tvy))
	_relay_to_other_peers("_rpc_spawn_pickup", [pid, item_id, amount, wx, wy, drop_delay, tvx, tvy])


func notify_pickup_collected(pid: String) -> void:
	_pickups_by_id.erase(pid)
	if _is_online():
		_rpc_to_ready_peers("_rpc_collect_pickup", [pid])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_collect_pickup(pid: String) -> void:
	var pk = _pickups_by_id.get(pid)
	_pickups_by_id.erase(pid)
	if is_instance_valid(pk):
		pk.queue_free()
	_relay_to_other_peers("_rpc_collect_pickup", [pid])


# --- Công trình --------------------------------------------------------------

func _on_crafted(id: String) -> void:
	match id:
		"campfire":
			_place_at_player(CAMPFIRE_SCRIPT, "campfire")
		"beacon":
			_place_at_player(BEACON_SCRIPT, "beacon")
		"wall":
			_place_in_front(WALL_SCRIPT, "wall")
		"farm":
			_place_in_front(FARM_SCRIPT, "farm")
		"trough":
			_place_in_front(TROUGH_SCRIPT, "trough")
		"wood_floor":
			_place_in_front(FLOOR_SCRIPT, "wood_floor")
		"house_wall":
			_place_in_front(HOUSE_WALL_SCRIPT, "house_wall")
		"door":
			_place_in_front(DOOR_SCRIPT, "door")
		"fence_gate":
			_place_in_front(GATE_SCRIPT, "fence_gate")
		"chest":
			_place_in_front(CHEST_SCRIPT, "chest")
		"furnace":
			_place_in_front(FURNACE_SCRIPT, "furnace")
		"beehive":
			_place_in_front(BEEHIVE_SCRIPT, "beehive")
		"bed":
			_place_in_front(BED_SCRIPT, "bed")
		"torch_post":
			_place_in_front(TORCH_POST_SCRIPT, "torch_post")
		"fish_pond":
			_place_in_front(POND_SCRIPT, "fish_pond")
		"spike_trap":
			_place_in_front(SPIKE_TRAP_SCRIPT, "spike_trap")
		"boss_horn":
			GameState.remove_item("boss_horn", 1)
			if _is_online() and not multiplayer.is_server():
				rpc_id(1, "_rpc_request_boss_rex")
			else:
				spawn_boss_rex()
		_:
			pass


## Lưới ô đang bị công trình chiếm — dùng để không đặt chồng lên nhau.
func is_tile_free(tile: Vector2i, item_id: String = "") -> bool:
	if item_id == "wood_floor":
		if _floor_occupied.has(tile) or world_generation.is_water_tile(tile) or world_generation.tile_nodes.has(tile):
			return false
		return true
	if _occupied.has(tile):
		return false
	if world_generation.is_water_tile(tile):
		return false
	# ô đang có cây / đá / bụi thì không dựng được
	if world_generation.tile_nodes.has(tile):
		return false
	# không dựng vật cản ngay dưới chân chính mình
	if is_instance_valid(local_player):
		var player_tile: Vector2i = world_generation.tilemap_layer.local_to_map(local_player.global_position)
		if tile == player_tile:
			return false
	return true


func release_tile(tile: Vector2i, broadcast: bool = true) -> void:
	var old = _occupied.get(tile)
	_occupied.erase(tile)
	if is_instance_valid(old):
		_structures.erase(old)
	refresh_neighbors(tile)
	if broadcast and _is_online():
		_rpc_to_ready_peers("_rpc_break_structure", [tile.x, tile.y, false])


func release_floor_tile(tile: Vector2i, broadcast: bool = true) -> void:
	var old = _floor_occupied.get(tile)
	_floor_occupied.erase(tile)
	if is_instance_valid(old):
		_structures.erase(old)
	if broadcast and _is_online():
		_rpc_to_ready_peers("_rpc_break_structure", [tile.x, tile.y, true])


func has_fence_at(tile: Vector2i) -> bool:
	var n = _occupied.get(tile)
	return is_instance_valid(n) and (n.is_in_group("wall") or n.is_in_group("fence_gate"))


func has_house_at(tile: Vector2i) -> bool:
	var n = _occupied.get(tile)
	return is_instance_valid(n) and (n.is_in_group("house_wall") or n.is_in_group("door"))


func refresh_neighbors(tile: Vector2i) -> void:
	for off in [Vector2i.ZERO, Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		var n = _occupied.get(tile + off)
		if is_instance_valid(n) and n.has_method("update_connections"):
			n.update_connections(self)


func _refresh_all_connections() -> void:
	for t in _occupied.keys():
		var n = _occupied.get(t)
		if is_instance_valid(n) and n.has_method("update_connections"):
			n.update_connections(self)


func _update_shelter() -> void:
	if not is_instance_valid(local_player) or world_generation.tilemap_layer == null:
		GameState.in_shelter = false
		return
	var pt: Vector2i = world_generation.tilemap_layer.local_to_map(local_player.global_position)
	if not _floor_occupied.has(pt):
		GameState.in_shelter = false
		return
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var covered := 0
	for d in dirs:
		for step in range(1, 7):
			var c: Vector2i = pt + d * step
			if has_house_at(c) or has_fence_at(c):
				covered += 1
				break
	GameState.in_shelter = covered >= 3


func try_interact_at_mouse(player: Node2D) -> bool:
	if not is_instance_valid(player):
		return false
	# Bấm chuột phải lên đồng đội đang gục -> cứu dậy ngay!
	var mpos := get_global_mouse_position()
	for p_node in get_tree().get_nodes_in_group("player"):
		if p_node == player or not is_instance_valid(p_node) or not (p_node is Node2D):
			continue
		if bool(p_node.get("is_downed")):
			var pn := p_node as Node2D
			if pn.global_position.distance_to(mpos) <= 52.0 and pn.global_position.distance_to(player.global_position) <= 96.0:
				request_revive_player(pn)
				return true
	var tilemap: TileMapLayer = world_generation.tilemap_layer
	var target: Vector2i = tilemap.local_to_map(get_global_mouse_position())
	var player_tile: Vector2i = tilemap.local_to_map(player.global_position)
	if Vector2(target - player_tile).length() > BUILD_RANGE:
		return false
	var tnode = world_generation.tile_nodes.get(target)
	if is_instance_valid(tnode) and tnode.is_in_group("portal") and tnode.has_method("interact"):
		tnode.interact(player)
		return true
	var node = _occupied.get(target)
	if not is_instance_valid(node) or not node.has_method("interact"):
		return false
	for grp in ["door", "fence_gate", "chest", "furnace", "beehive", "bed", "trough", "fish_pond", "farm"]:
		if node.is_in_group(grp):
			node.interact(player)
			return true
	return false


func _script_for_item(item_id: String) -> Script:
	match item_id:
		"wood_floor": return FLOOR_SCRIPT
		"house_wall": return HOUSE_WALL_SCRIPT
		"wall": return WALL_SCRIPT
		"fence_gate": return GATE_SCRIPT
		"door": return DOOR_SCRIPT
		"chest": return CHEST_SCRIPT
		"furnace": return FURNACE_SCRIPT
		"beehive": return BEEHIVE_SCRIPT
		"bed": return BED_SCRIPT
		"torch_post": return TORCH_POST_SCRIPT
		"farm": return FARM_SCRIPT
		"trough": return TROUGH_SCRIPT
		"fish_pond": return POND_SCRIPT
		"spike_trap": return SPIKE_TRAP_SCRIPT
		"campfire": return CAMPFIRE_SCRIPT
		"beacon": return BEACON_SCRIPT
	return null


func _update_build_ghost() -> void:
	if not _build_ghost:
		return
	var item_id := GameState.build_item if GameState.build_item != "" else GameState.selected_item()
	if not GameState.in_build_mode() or not GameState.active or not is_instance_valid(local_player) or GameState.is_dead:
		_build_ghost.visible = false
		return

	var tilemap: TileMapLayer = world_generation.tilemap_layer
	var target: Vector2i = tilemap.local_to_map(get_global_mouse_position())
	var player_tile: Vector2i = tilemap.local_to_map(local_player.global_position)
	var in_range := Vector2(target - player_tile).length() <= BUILD_RANGE
	var has_block := GameState.count(item_id) > 0
	var valid := in_range and has_block and is_tile_free(target, item_id)
	var breakable := in_range and _structure_at(target) != null

	_build_ghost.visible = true
	_build_ghost.global_position = tilemap.map_to_local(target)
	if valid:
		_ghost_rect.color = Color(0.30, 0.92, 0.45, 0.36)   # xanh: đặt được (chuột phải)
	elif breakable:
		_ghost_rect.color = Color(1.0, 0.72, 0.20, 0.40)    # cam: có khối, phá được (chuột trái)
	else:
		_ghost_rect.color = Color(0.95, 0.25, 0.25, 0.38)   # đỏ: không làm gì được
	var gtex := ItemDB.item_icon(item_id)
	_ghost_icon.texture = gtex
	if gtex:
		var gs := 46.0 / float(maxi(32, maxi(gtex.get_width(), gtex.get_height())))
		_ghost_icon.scale = Vector2(gs, gs)
	_ghost_icon.visible = valid


## Công trình đang nằm ở ô (ưu tiên khối đứng trên sàn trước, rồi tới sàn).
func _structure_at(tile: Vector2i) -> Node2D:
	var n = _occupied.get(tile)
	if is_instance_valid(n):
		return n
	n = _floor_occupied.get(tile)
	if is_instance_valid(n):
		return n
	return null


func _item_id_for_structure(node: Node) -> String:
	var s: Script = node.get_script()
	match s:
		FLOOR_SCRIPT: return "wood_floor"
		HOUSE_WALL_SCRIPT: return "house_wall"
		WALL_SCRIPT: return "wall"
		GATE_SCRIPT: return "fence_gate"
		DOOR_SCRIPT: return "door"
		CHEST_SCRIPT: return "chest"
		FURNACE_SCRIPT: return "furnace"
		BEEHIVE_SCRIPT: return "beehive"
		BED_SCRIPT: return "bed"
		TORCH_POST_SCRIPT: return "torch_post"
		FARM_SCRIPT: return "farm"
		TROUGH_SCRIPT: return "trough"
		POND_SCRIPT: return "fish_pond"
		SPIKE_TRAP_SCRIPT: return "spike_trap"
		CAMPFIRE_SCRIPT: return "campfire"
	return ""   # tín hiệu lửa và thứ lạ không cho phá


## Phá khối dưới con trỏ — trả nguyên khối đó về túi (kiểu Minecraft).
func try_break_at_mouse() -> bool:
	if not is_instance_valid(local_player):
		return false
	var tilemap: TileMapLayer = world_generation.tilemap_layer
	var target: Vector2i = tilemap.local_to_map(get_global_mouse_position())
	var player_tile: Vector2i = tilemap.local_to_map(local_player.global_position)
	if Vector2(target - player_tile).length() > BUILD_RANGE:
		return false

	var node := _structure_at(target)
	if node == null:
		return false
	var item_id := _item_id_for_structure(node)
	if item_id == "":
		return false

	# không để mất công sức: thu hoạch cây chín / trả lại cá trong ao trước khi phá
	if item_id == "farm" and node.has_method("harvest"):
		node.harvest()
	elif item_id == "fish_pond":
		var fish := int(node.get("fish_count"))
		if fish > 0:
			GameState.add_item("fish", fish)
	elif item_id == "chest" and node.has_method("dump_all_to_player"):
		node.dump_all_to_player()
	elif item_id == "beehive":
		var hn := int(node.get("honey"))
		if hn > 0:
			GameState.add_item("honey", hn)

	var was_occupied: bool = (_occupied.get(target) == node)
	if was_occupied:
		_occupied.erase(target)
	else:
		_floor_occupied.erase(target)
	_structures.erase(node)
	if was_occupied:
		refresh_neighbors(target)

	VFX.spawn_burst(entity_container, node.global_position + Vector2(0, -12), ItemDB.item_color(item_id), 10, 95.0, 0.9, 200.0)
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_break_wood(), node.global_position, randf_range(0.92, 1.08), -3.0)
	node.queue_free()

	GameState.add_item(item_id, 1)
	VFX.spawn_floating_text(entity_container, node.global_position, "+1 %s" % ItemDB.item_name(item_id), Color("ffe8a3"))
	if _is_online():
		_rpc_to_ready_peers("_rpc_break_structure", [target.x, target.y, not was_occupied])
	return true


func try_place_build_at_mouse() -> bool:
	var item_id := GameState.build_item if GameState.build_item != "" else GameState.selected_item()
	if not GameState.is_buildable(item_id) or not is_instance_valid(local_player):
		return false
	if GameState.count(item_id) <= 0:
		return false

	var tilemap: TileMapLayer = world_generation.tilemap_layer
	var target: Vector2i = tilemap.local_to_map(get_global_mouse_position())
	var player_tile: Vector2i = tilemap.local_to_map(local_player.global_position)
	if Vector2(target - player_tile).length() > BUILD_RANGE or not is_tile_free(target, item_id):
		return false

	var script_res := _script_for_item(item_id)
	if script_res == null:
		return false

	var node = script_res.new()
	node.name = "%s_%d_%d" % [item_id.capitalize(), target.x, target.y]
	entity_container.add_child(node)
	_structures.append(node)
	node.global_position = tilemap.map_to_local(target)
	if "tile_pos" in node:
		node.set("tile_pos", target)
	if item_id == "wood_floor":
		_floor_occupied[target] = node
	else:
		_occupied[target] = node
		refresh_neighbors(target)

	GameState.remove_item(item_id, 1)
	if item_id == "campfire":
		GameState.has_built_fire = true
	elif item_id == "farm":
		GameState.has_farm = true
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_place_wood(), node.global_position, randf_range(0.95, 1.08), -3.0)
	if _is_online():
		_rpc_to_ready_peers("_rpc_place_structure", [item_id, target.x, target.y, node.global_position.x, node.global_position.y, _get_structure_net_state(node)])
	return true


## Đặt công trình vào ô ngay trước mặt, tự né sang ô bên nếu bị chặn.
func _place_in_front(script_res: Script, item_id: String) -> void:
	if not is_instance_valid(local_player):
		GameState.refund(item_id)
		return

	var dir: Vector2 = local_player.last_direction
	var tilemap: TileMapLayer = world_generation.tilemap_layer
	var player_tile: Vector2i = tilemap.local_to_map(local_player.global_position)

	# quy hướng nhìn về một bước lưới (mỗi lần đúng 1 ô, không phụ thuộc pixel lẻ)
	var step := Vector2i(int(signf(dir.x)), int(signf(dir.y)))
	if step == Vector2i.ZERO:
		step = Vector2i.DOWN
	var side := Vector2i(-step.y, step.x)

	var candidates: Array[Vector2i] = [
		player_tile + step,                    # ngay trước mặt
		player_tile + step + side,             # né sang trái
		player_tile + step - side,             # né sang phải
		player_tile + step * 2,                # xa hơn một ô
	]

	var target := Vector2i(2147483647, 2147483647)
	for c in candidates:
		if is_tile_free(c, item_id):
			target = c
			break

	if target.x == 2147483647:
		GameState.refund(item_id)
		return

	var node = script_res.new()
	node.name = "%s_%d_%d" % [item_id.capitalize(), target.x, target.y]
	entity_container.add_child(node)
	_structures.append(node)
	node.global_position = tilemap.map_to_local(target)
	if "tile_pos" in node:
		node.set("tile_pos", target)
	if item_id == "wood_floor":
		_floor_occupied[target] = node
	else:
		_occupied[target] = node
		refresh_neighbors(target)

	GameState.remove_item(item_id, 1)
	EventBus.play_sfx.emit(load("res://assets/sfx_craft.wav"), 0.9, -8.0)
	if _is_online():
		_rpc_to_ready_peers("_rpc_place_structure", [item_id, target.x, target.y, node.global_position.x, node.global_position.y, _get_structure_net_state(node)])

	match item_id:
		"farm":
			GameState.has_farm = true
			GameState.message_requested.emit("Đất trồng xong. Bấm E để gieo hạt.", Color("8ee88e"))
		"trough":
			GameState.message_requested.emit("Máng ăn xong. Đổ quả mọng vào để vật nuôi tự ăn.", Color("8ee88e"))
		"wood_floor":
			GameState.message_requested.emit("Đã lát sàn gỗ. Ghép thêm tường và cửa để dựng nhà!", Color("8ee88e"))
		"door":
			GameState.message_requested.emit("Cửa gỗ đã dựng. Bấm E để đóng/mở.", Color("8ee88e"))
		"fish_pond":
			GameState.message_requested.emit("Ao nuôi cá xong. Dùng Cần câu lấy Cá tươi rồi thả vào ao.", Color("78c8f5"))
		"spike_trap":
			GameState.message_requested.emit("Đã đặt Bẫy chông! Bóng đêm & Boss đi qua sẽ bị đâm.", Color("8ee88e"))
		_:
			GameState.message_requested.emit("Hàng rào đã dựng. Bóng đêm phải phá mới qua được.", Color("8ee88e"))


func _place_at_player(script_res: Script, item_id: String) -> void:
	if not is_instance_valid(local_player):
		GameState.refund(item_id)
		return
	var tilemap: TileMapLayer = world_generation.tilemap_layer
	var pos := local_player.global_position + Vector2(0, 18)
	var pt: Vector2i = tilemap.local_to_map(pos)
	# Tránh đặt đè 2 lửa trại lên đúng cùng 1 ô lưới
	if _occupied.has(pt):
		for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not _occupied.has(pt + off) and not world_generation.is_water_tile(pt + off):
				pt = pt + off
				pos = tilemap.map_to_local(pt)
				break

	var node = script_res.new()
	node.name = "%s_%d_%d" % [item_id.capitalize(), pt.x, pt.y]
	entity_container.add_child(node)
	_structures.append(node)
	node.global_position = pos
	if "tile_pos" in node:
		node.set("tile_pos", pt)
	# Sàn gỗ thuộc lớp riêng — ghi vào _occupied sẽ làm hỏng kiểm tra
	# "trong nhà" và chặn việc dựng tường lên trên sàn.
	if item_id == "wood_floor":
		_floor_occupied[pt] = node
	else:
		_occupied[pt] = node
		refresh_neighbors(pt)

	if item_id == "campfire":
		GameState.has_built_fire = true
		GameState.remove_item("campfire", 1)
		GameState.message_requested.emit("Lửa trại đã được dựng. Đứng gần để sưởi ấm.", Color("8ee88e"))
	elif item_id == "beacon":
		GameState.remove_item("beacon", 1)
	if _is_online():
		_rpc_to_ready_peers("_rpc_place_structure", [item_id, pt.x, pt.y, pos.x, pos.y, _get_structure_net_state(node)])


# --- Vòng đời màn chơi -------------------------------------------------------

func _on_new_day(day: int) -> void:
	GameState.on_night_passed()
	if day == 2:
		GameState.unlock_lore(
			"NHẬT KÝ NGÀY 2 — KỶ TIỀN SỬ",
			"\"Quặng sắt nằm trên các đồi đá cao, còn Rương Kho Báu Cổ Đại ẩn sâu ngoài bìa rừng. Hãy rèn đồ sắt, thuần khủng long để cưỡi (R) và đặt Bẫy chông phòng thủ!\""
		)


# --- Đồng bộ multiplayer -----------------------------------------------------

func notify_depleted(tile: Vector2i) -> void:
	# Offline: chỉ cần đánh dấu local
	if not _is_online():
		world_generation.mark_depleted(tile)
		return

	# Host: áp dụng rồi phát cho mọi client đã vào World
	if multiplayer.is_server():
		world_generation.mark_depleted(tile)
		_rpc_to_ready_peers("_apply_depletion", [tile])
		return

	# Client: đánh dấu cạn local ngay và báo lên host để host xoá trên Host & phát cho mọi client khác
	world_generation.mark_depleted(tile)
	rpc_id(1, "_request_depletion", tile)


@rpc("any_peer", "call_remote", "reliable")
func _request_depletion(tile: Vector2i) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	# QUAN TRỌNG: remove_node = true để cây/đá/rương/cá do Client chặt/nhặt biến mất ngay trên máy Host!
	world_generation.mark_depleted(tile, true)
	_rpc_to_ready_peers("_apply_depletion", [tile])


func notify_fruit_picked(tile: Vector2i) -> void:
	world_generation.mark_fruit_picked(tile, false)
	if _is_online():
		_rpc_to_ready_peers("_rpc_fruit_picked", [tile.x, tile.y])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_fruit_picked(tx: int, ty: int) -> void:
	world_generation.mark_fruit_picked(Vector2i(tx, ty), true)
	_relay_to_other_peers("_rpc_fruit_picked", [tx, ty])


@rpc("authority", "call_remote", "reliable")
func _sync_picked_fruits(tiles: Array) -> void:
	for t in tiles:
		world_generation.mark_fruit_picked(t, true)


@rpc("authority", "call_remote", "unreliable")
func _sync_environment(p_day: int, p_time: float, p_is_night: bool, p_rain: bool, p_diff: int) -> void:
	TimeManager.apply_network_time(p_day, p_time, p_is_night)
	GameState.difficulty = p_diff
	if GameState.is_raining != p_rain:
		_apply_remote_weather(p_rain)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_weather(p_rain: bool) -> void:
	_apply_remote_weather(p_rain)


func _apply_remote_weather(p_rain: bool) -> void:
	GameState.is_raining = p_rain
	if p_rain:
		if _rain_audio and not _rain_audio.playing:
			_rain_audio.play()
		GameState.message_requested.emit("Trời đổ cơn mưa rào — cây trồng lớn nhanh hơn!", Color("78c8f5"))
	else:
		GameState.message_requested.emit("Cơn mưa đã tạnh.", Color("ffd166"))


func notify_resource_hit(tile: Vector2i, hits: int, from_pos: Vector2) -> void:
	if not _is_online():
		return
	_rpc_to_ready_peers("_rpc_resource_hit", [tile.x, tile.y, hits, from_pos.x, from_pos.y])


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_resource_hit(tx: int, ty: int, hits: int, fx: float, fy: float) -> void:
	var n = world_generation.tile_nodes.get(Vector2i(tx, ty))
	if is_instance_valid(n) and n.has_method("apply_hit_remote"):
		n.apply_hit_remote(hits, Vector2(fx, fy))
	_relay_to_other_peers("_rpc_resource_hit", [tx, ty, hits, fx, fy])


@rpc("authority", "call_remote", "reliable")
func _apply_depletion(tile: Vector2i) -> void:
	world_generation.mark_depleted(tile, true)


func sync_door_state(tile: Vector2i, open_st: bool) -> void:
	if _is_online():
		_rpc_to_ready_peers("_rpc_set_door_state", [tile.x, tile.y, open_st])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_door_state(tx: int, ty: int, open_st: bool) -> void:
	var n = _occupied.get(Vector2i(tx, ty))
	if is_instance_valid(n) and n.has_method("set_open_remote"):
		n.set_open_remote(open_st)
	_relay_to_other_peers("_rpc_set_door_state", [tx, ty, open_st])


func sync_chest_items(tile: Vector2i, items: Dictionary) -> void:
	if _is_online():
		_rpc_to_ready_peers("_rpc_set_chest_items", [tile.x, tile.y, items])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_chest_items(tx: int, ty: int, new_items: Dictionary) -> void:
	var n = _occupied.get(Vector2i(tx, ty))
	if is_instance_valid(n) and n.has_method("set_items_remote"):
		n.set_items_remote(new_items)
	_relay_to_other_peers("_rpc_set_chest_items", [tx, ty, new_items])


func sync_structure_state(tile: Vector2i, state: Dictionary) -> void:
	if _is_online():
		_rpc_to_ready_peers("_rpc_sync_structure_state", [tile.x, tile.y, state])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_sync_structure_state(tx: int, ty: int, state: Dictionary) -> void:
	var n = _occupied.get(Vector2i(tx, ty))
	if is_instance_valid(n):
		_apply_structure_net_state(n, state)
	_relay_to_other_peers("_rpc_sync_structure_state", [tx, ty, state])


func request_animal_action(animal_name: String, action: String) -> void:
	if _is_online() and not multiplayer.is_server():
		rpc_id(1, "_rpc_animal_action", animal_name, action)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_animal_action(animal_name: String, action: String) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	var node := entity_container.get_node_or_null(animal_name)
	if not is_instance_valid(node) or not (node is Animal):
		return
	var a := node as Animal
	if a.is_dead():
		return
	if action == "tame" and a.state == Animal.State.WILD:
		a.state = Animal.State.TAMED
		a.home = a.global_position
		a.hunger = Animal.HUNGER_MAX
		a.produce_timer = 0.0
		a._tame_pop()
	elif action == "feed" and a.state == Animal.State.TAMED:
		var was_well_fed := a.hunger >= 75.0
		a.hunger = minf(Animal.HUNGER_MAX, a.hunger + Animal.FEED_VALUE)
		if not a.is_baby and was_well_fed and a._breed_cooldown <= 0.0 and a._love_timer <= 0.0:
			a._love_timer = 24.0


func sync_mounted_animal(animal_name: String, mounted: bool, pos: Vector2, flip_h: bool) -> void:
	if _is_online() and not multiplayer.is_server():
		rpc_id(1, "_rpc_animal_mount", animal_name, mounted, pos.x, pos.y, flip_h)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_animal_mount(animal_name: String, mounted: bool, wx: float, wy: float, flip_h: bool) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	var node := entity_container.get_node_or_null(animal_name)
	if not is_instance_valid(node) or not (node is Animal):
		return
	var a := node as Animal
	a.is_mounted = mounted
	a.global_position = Vector2(wx, wy)
	a.home = Vector2(wx, wy)
	if a._sprite:
		a._sprite.flip_h = flip_h


func hurt_player_node(target: Node2D, dmg: float, reason: String) -> void:
	if not _is_online() or target.is_multiplayer_authority():
		GameState.hurt(dmg, reason)
		return
	var peer_id := target.name.to_int()
	if peer_id > 0:
		rpc_id(peer_id, "_rpc_hurt_local_player", dmg, reason)


@rpc("authority", "call_remote", "reliable")
func _rpc_hurt_local_player(dmg: float, reason: String) -> void:
	GameState.hurt(dmg, reason)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_damage_enemy(enemy_name: String, dmg: float, fx: float, fy: float) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	var node := _enemies.get_node_or_null(enemy_name)
	if node == null:
		# Tên đã chuẩn hoá (bỏ "@") — tìm theo tên chuẩn hoá của node trên Host.
		for c in _enemies.get_children():
			if String(c.name).validate_node_name() == enemy_name:
				node = c
				break
	if is_instance_valid(node) and node.has_method("hurt"):
		node.hurt(dmg, Vector2(fx, fy))


## Client báo đã gây sát thương lên thú rừng (cung/giá/súng/tấn công).
## Trước đây Client tự trừ máu cục bộ -> Host không biết -> snapshot sau
## gửi lại con vật còn sống nên nó "hồi sinh". Giờ Host là bên trừ máu duy nhất.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_damage_animal(animal_name: String, dmg: float, fx: float, fy: float) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	var node := entity_container.get_node_or_null(animal_name)
	if not is_instance_valid(node) or not (node is Animal):
		return
	var a := node as Animal
	if a.is_dead():
		return
	a.hurt(dmg, Vector2(fx, fy))


func broadcast_gun_shot(gun_id: String, from_pos: Vector2, end_pos: Vector2) -> void:
	if not _is_online():
		return
	if multiplayer.is_server():
		_rpc_to_ready_peers("_rpc_gun_shot_fx", [gun_id, from_pos.x, from_pos.y, end_pos.x, end_pos.y])
	else:
		rpc_id(1, "_rpc_client_gun_shot", gun_id, from_pos.x, from_pos.y, end_pos.x, end_pos.y)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_client_gun_shot(gun_id: String, fx: float, fy: float, ex: float, ey: float) -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	_play_remote_gun_shot_fx(gun_id, Vector2(fx, fy), Vector2(ex, ey))
	for pid in _ready_peers.keys():
		var p := int(pid)
		if p != sender and p > 1:
			rpc_id(p, "_rpc_gun_shot_fx", gun_id, fx, fy, ex, ey)


@rpc("authority", "call_remote", "unreliable")
func _rpc_gun_shot_fx(gun_id: String, fx: float, fy: float, ex: float, ey: float) -> void:
	_play_remote_gun_shot_fx(gun_id, Vector2(fx, fy), Vector2(ex, ey))


func _play_remote_gun_shot_fx(gun_id: String, from_pos: Vector2, end_pos: Vector2) -> void:
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_gun(gun_id), from_pos, randf_range(0.96, 1.04), -1.5)
	if GameState.low_spec:
		return
	var line := Line2D.new()
	line.top_level = true
	line.z_index = 12
	line.width = 1.8
	line.default_color = Color(1.0, 0.94, 0.7, 0.88)
	line.points = PackedVector2Array([from_pos, end_pos])
	entity_container.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.09)
	tw.tween_callback(line.queue_free)
	VFX.spawn_sparks(entity_container, from_pos, Color("ffb84d"), 4)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_boss_rex() -> void:
	if not _is_online() or not multiplayer.is_server():
		return
	spawn_boss_rex()


## Số dòng thú tối đa trong 1 gói đồng bộ. Gói unreliable vượt MTU (~1392 byte)
## dễ bị ENet cắt nhỏ rồi rơi mất cả gói -> Client không thấy bóng đêm / thú.
const ANIMAL_SYNC_CHUNK := 8

var _animal_snap_seq := 0
var _animal_sync_id := -1
var _animal_sync_seen := {}
var _animal_sync_chunks := {}


func _send_mob_rpc(target_peer: int, method: String, args: Array) -> void:
	if target_peer > 1:
		callv("rpc_id", [target_peer, method] + args)
	else:
		_rpc_to_ready_peers(method, args)


func _broadcast_mob_snapshot(target_peer: int = -1) -> void:
	var enemies_arr: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Enemy) or e.is_dead():
			continue
		var kind := "enemy"
		if e.is_in_group("boss"):
			kind = "boss"
		elif e.is_in_group("cave_bat"):
			kind = "cave_bat"
		elif e.is_in_group("crocodile"):
			kind = "crocodile"
		elif e.is_in_group("polar_bear"):
			kind = "polar_bear"
		elif e.is_in_group("raptor"):
			kind = "raptor"
		var flip := bool(e._sprite.flip_h) if e._sprite else false
		# Chuẩn hoá tên node (bỏ ký tự "@" của tên tự động) để Client tạo được node cùng tên.
		enemies_arr.append([String(e.name).validate_node_name(), kind, e.global_position.x, e.global_position.y, e.hp, flip])

	var animals_arr: Array = []
	for a in get_tree().get_nodes_in_group("animal"):
		if not is_instance_valid(a) or not (a is Animal) or a.is_dead():
			continue
		var flip := bool(a._sprite.flip_h) if a._sprite else false
		animals_arr.append([String(a.name), a.species, a.global_position.x, a.global_position.y, int(a.state), a.is_baby, flip, a.is_mounted, a.hp])

	# Bóng đêm / quái: 1 gói riêng (nhỏ, luôn lọt MTU).
	_send_mob_rpc(target_peer, "_rpc_sync_mobs", [enemies_arr])

	# Thú rừng: chia gói nhỏ, mỗi gói kèm số hiệu snapshot + số thứ tự mảnh.
	# Client ghép đủ mảnh mới xoá con vật không còn trong snapshot.
	_animal_snap_seq += 1
	var total := animals_arr.size()
	var chunk_count := maxi(1, int(ceil(float(total) / float(ANIMAL_SYNC_CHUNK))))
	for ci in chunk_count:
		var rows: Array = animals_arr.slice(ci * ANIMAL_SYNC_CHUNK, mini(total, (ci + 1) * ANIMAL_SYNC_CHUNK))
		_send_mob_rpc(target_peer, "_rpc_sync_animals", [_animal_snap_seq, ci, chunk_count, rows])


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_sync_mobs(enemies_arr: Array) -> void:
	var seen_e := {}
	for row in enemies_arr:
		var ename := String(row[0]).validate_node_name()
		if ename == "":
			continue
		seen_e[ename] = true
		var node := _enemies.get_node_or_null(ename)
		if node != null and node.has_method("is_dead") and node.is_dead():
			node.name = ename + "_fading"
			node = null
		if node == null:
			var kind := String(row[1])
			if kind == "boss":
				node = BOSS_REX_SCRIPT.new()
			elif kind == "cave_bat":
				node = CAVE_BAT_SCRIPT.new()
			elif kind == "crocodile":
				node = CROCODILE_SCRIPT.new()
			elif kind == "polar_bear":
				node = POLAR_BEAR_SCRIPT.new()
			elif kind == "raptor":
				node = RAPTOR_SCRIPT.new()
			else:
				node = Enemy.new()
			node.name = ename
			_enemies.add_child(node)
			node.global_position = Vector2(float(row[2]), float(row[3]))
		if node.has_method("apply_net_state"):
			node.apply_net_state(Vector2(float(row[2]), float(row[3])), float(row[4]), bool(row[5]))

	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not seen_e.has(String(e.name)):
			# Mờ dần rồi xoá (giống lúc chết trên Host) thay vì biến mất đột ngột.
			if e.has_method("despawn_at_dawn"):
				e.despawn_at_dawn()
			else:
				e.queue_free()


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_sync_animals(snap_id: int, chunk_idx: int, chunk_count: int, rows: Array) -> void:
	if snap_id != _animal_sync_id:
		_animal_sync_id = snap_id
		_animal_sync_seen.clear()
		_animal_sync_chunks.clear()
	_animal_sync_chunks[chunk_idx] = true
	for row in rows:
		var aname := String(row[0]).validate_node_name()
		if aname == "":
			continue
		_animal_sync_seen[aname] = true
		var node := entity_container.get_node_or_null(aname)
		if node == null:
			node = _spawn_animal(Vector2(float(row[2]), float(row[3])), String(row[1]), aname)
		if node.has_method("apply_net_state"):
			var net_m := bool(row[7]) if row.size() >= 8 else false
			var net_hp := float(row[8]) if row.size() >= 9 else -1.0
			node.apply_net_state(Vector2(float(row[2]), float(row[3])), int(row[4]), bool(row[5]), bool(row[6]), net_m, net_hp)
	# Đủ mọi mảnh của snapshot này -> con vật nào không còn trên Host thì mờ dần rồi xoá.
	if _animal_sync_chunks.size() >= chunk_count:
		for a in get_tree().get_nodes_in_group("animal"):
			if is_instance_valid(a) and not _animal_sync_seen.has(String(a.name)):
				if a.has_method("despawn_net"):
					a.despawn_net()
				else:
					a.queue_free()


@rpc("authority", "call_remote", "reliable")
func _sync_depleted_tiles(tiles: Array) -> void:
	for t in tiles:
		world_generation.mark_depleted(t, true)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_place_structure(item_id: String, tx: int, ty: int, wx: float, wy: float, state: Dictionary = {}) -> void:
	var script_res := _script_for_item(item_id)
	if script_res == null:
		return
	var target := Vector2i(tx, ty)
	if item_id == "wood_floor":
		if _floor_occupied.has(target) and is_instance_valid(_floor_occupied[target]):
			return
	else:
		if _occupied.has(target) and is_instance_valid(_occupied[target]):
			var existing = _occupied[target]
			if _item_id_for_structure(existing) == item_id:
				_apply_structure_net_state(existing, state)
			return
	var node = script_res.new()
	node.name = "%s_%d_%d_net" % [item_id.capitalize(), tx, ty]
	entity_container.add_child(node)
	_structures.append(node)
	node.global_position = Vector2(wx, wy)
	if "tile_pos" in node:
		node.set("tile_pos", target)
	if item_id == "wood_floor":
		_floor_occupied[target] = node
	else:
		_occupied[target] = node
		refresh_neighbors(target)
	_apply_structure_net_state(node, state)
	_relay_to_other_peers("_rpc_place_structure", [item_id, tx, ty, wx, wy, state])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_break_structure(tx: int, ty: int, is_floor: bool = false) -> void:
	var target := Vector2i(tx, ty)
	var node: Node2D = null
	var was_occupied := false
	if is_floor:
		var fn = _floor_occupied.get(target)
		if is_instance_valid(fn):
			node = fn
	else:
		var on = _occupied.get(target)
		if is_instance_valid(on):
			node = on
			was_occupied = true
		else:
			var fn2 = _floor_occupied.get(target)
			if is_instance_valid(fn2):
				node = fn2
	if node == null:
		return
	if was_occupied:
		_occupied.erase(target)
	else:
		_floor_occupied.erase(target)
	_structures.erase(node)
	if was_occupied:
		refresh_neighbors(target)
	node.queue_free()
	_relay_to_other_peers("_rpc_break_structure", [tx, ty, is_floor])


func broadcast_my_appearance() -> void:
	var h := GameState.hair_color.to_html(false)
	var s := GameState.shirt_color.to_html(false)
	var p := GameState.pants_color.to_html(false)
	var pn := GameState.player_name
	var cid := GameState.character_id
	var my_id := multiplayer.get_unique_id() if _is_online() else 1
	_peer_appearances[my_id] = [h, s, p, pn, cid]
	if _is_online():
		_rpc_to_ready_peers("_rpc_set_player_appearance", [my_id, h, s, p, pn, cid])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_player_appearance(peer_id: int, hair_hex: String, shirt_hex: String, pants_hex: String, p_name: String = "", char_id: String = "") -> void:
	_peer_appearances[peer_id] = [hair_hex, shirt_hex, pants_hex, p_name, char_id]
	var p_node := entity_container.get_node_or_null(str(peer_id))
	if is_instance_valid(p_node) and p_node.has_method("apply_appearance"):
		p_node.apply_appearance(Color(hair_hex), Color(shirt_hex), Color(pants_hex), p_name, char_id)
	_relay_to_other_peers("_rpc_set_player_appearance", [peer_id, hair_hex, shirt_hex, pants_hex, p_name, char_id])


## Người chơi báo món đang cầm trên tay (súng / rìu / kiếm / cung / đuốc...)
## để máy khác vẽ đúng vũ khí trên nhân vật của mình.
func broadcast_held_item(key: String) -> void:
	if not _is_online():
		return
	var my_id := multiplayer.get_unique_id()
	_peer_held[my_id] = key
	_rpc_to_ready_peers("_rpc_set_player_held", [my_id, key])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_player_held(peer_id: int, key: String) -> void:
	_peer_held[peer_id] = key
	var p_node := entity_container.get_node_or_null(str(peer_id))
	if is_instance_valid(p_node) and p_node.has_method("set_remote_held"):
		p_node.set_remote_held(key)
	_relay_to_other_peers("_rpc_set_player_held", [peer_id, key])


## Góc ngắm của người đang cầm súng (radian) — gửi dạng unreliable ~10 lần/giây
## để họng súng trên máy kia hướng đúng chỗ đang nhắm.
func broadcast_aim(ang: float) -> void:
	if not _is_online():
		return
	var my_id := multiplayer.get_unique_id()
	_peer_aim[my_id] = ang
	_rpc_to_ready_peers("_rpc_set_player_aim", [my_id, ang])


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_set_player_aim(peer_id: int, ang: float) -> void:
	_peer_aim[peer_id] = ang
	var p_node := entity_container.get_node_or_null(str(peer_id))
	if is_instance_valid(p_node) and p_node.has_method("set_remote_aim"):
		p_node.set_remote_aim(ang)
	_relay_to_other_peers("_rpc_set_player_aim", [peer_id, ang])


var _peer_riding := {}


func broadcast_player_fx(kind: String, data: Array) -> void:
	if not _is_online():
		return
	var my_id := multiplayer.get_unique_id()
	if kind == "ride":
		_peer_riding[my_id] = bool(data[0])
	_rpc_to_ready_peers("_rpc_player_fx", [my_id, kind, data])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_player_fx(peer_id: int, kind: String, data: Array) -> void:
	if kind == "ride":
		_peer_riding[peer_id] = bool(data[0])
	var p_node := entity_container.get_node_or_null(str(peer_id))
	if is_instance_valid(p_node) and p_node.has_method("play_remote_fx"):
		p_node.play_remote_fx(kind, data)
	_relay_to_other_peers("_rpc_player_fx", [peer_id, kind, data])


func broadcast_downed_state(down: bool) -> void:
	if not _is_online():
		return
	var my_id := multiplayer.get_unique_id()
	_peer_downed[my_id] = down
	_rpc_to_ready_peers("_rpc_set_player_downed", [my_id, down])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_player_downed(peer_id: int, down: bool) -> void:
	_peer_downed[peer_id] = down
	var p_node := entity_container.get_node_or_null(str(peer_id))
	if is_instance_valid(p_node) and p_node.has_method("set_downed"):
		p_node.set_downed(down)
	if down:
		var pname := String(p_node.get("display_name")) if is_instance_valid(p_node) else "Đồng đội"
		GameState.message_requested.emit("🆘 %s đã gục! Chạy lại chấm đỏ trên bản đồ bấm E để cứu!" % pname, Color("ff6b6b"))
		EventBus.play_sfx.emit(ProceduralAudio.sfx_sos_ping(), 1.0, -4.0)
	_relay_to_other_peers("_rpc_set_player_downed", [peer_id, down])


func request_revive_player(target: Node2D) -> void:
	if not is_instance_valid(target):
		return
	var rescuer := GameState.player_name
	if target == local_player:
		if target.has_method("on_respawned"):
			target.call("on_respawned")
		else:
			target.set_downed(false)
		GameState.revive_self(55.0, rescuer)
		VFX.spawn_revive_fx(entity_container, target.global_position)
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_revive(), target.global_position, 1.0, -2.0)
		return
	var peer_id := target.name.to_int()
	_peer_downed[peer_id] = false
	if target.has_method("on_respawned"):
		target.call("on_respawned")
	elif target.has_method("set_downed"):
		target.set_downed(false)
	VFX.spawn_revive_fx(entity_container, target.global_position)
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_revive(), target.global_position, 1.0, -2.0)
	GameState.message_requested.emit("✚ Bạn đã cứu %s dậy!" % String(target.get("display_name")), Color("8ee88e"))
	if _is_online() and peer_id > 0:
		_rpc_to_ready_peers("_rpc_revive_peer", [peer_id, rescuer])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_revive_peer(target_peer_id: int, rescuer_name: String) -> void:
	_peer_downed[target_peer_id] = false
	var p_node := entity_container.get_node_or_null(str(target_peer_id)) as Node2D
	if is_instance_valid(p_node):
		if p_node.has_method("on_respawned"):
			p_node.call("on_respawned")
		elif p_node.has_method("set_downed"):
			p_node.set_downed(false)
		VFX.spawn_revive_fx(entity_container, p_node.global_position)
		EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_revive(), p_node.global_position, 1.0, -2.0)
	if multiplayer.is_server():
		_relay_to_other_peers("_rpc_revive_peer", [target_peer_id, rescuer_name])
	if _is_online() and target_peer_id == multiplayer.get_unique_id():
		GameState.revive_self(55.0, rescuer_name)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_revive_self(rescuer_name: String) -> void:
	GameState.revive_self(55.0, rescuer_name)


## Gửi tín hiệu cầu cứu SOS kèm tên vùng đất cho mọi đồng đội trong phòng LAN
func broadcast_sos_ping() -> void:
	if not is_instance_valid(local_player):
		return
	var zid := ZoneDB.zone_at_world_pos(local_player.global_position)
	var zname := ZoneDB.zone_name(zid)
	var sender := GameState.player_name
	var msg := "🆘 Đang gục tại %s! Chạy tới hoặc bấm G dịch chuyển cứu với!" % zname
	GameState.chat_received.emit(sender, msg)
	VFX.spawn_hit_ring(entity_container, local_player.global_position + Vector2(0, -6), Color("ff6b6b"), 46.0)
	EventBus.play_sfx.emit(ProceduralAudio.sfx_sos_ping(), 1.0, -2.0)
	if _is_online():
		_rpc_to_ready_peers("_rpc_sos_ping", [multiplayer.get_unique_id(), sender, zname])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_sos_ping(peer_id: int, sender_name: String, zone_title: String) -> void:
	var msg := "🆘 Đang gục tại %s! Chạy tới hoặc bấm G dịch chuyển cứu với!" % zone_title
	GameState.chat_received.emit(sender_name, msg)
	GameState.message_requested.emit("🆘 %s gọi cứu trợ tại %s!" % [sender_name, zone_title], Color("ff6b6b"))
	EventBus.play_sfx.emit(ProceduralAudio.sfx_sos_ping(), 1.0, -2.0)
	var p_node := entity_container.get_node_or_null(str(peer_id)) as Node2D
	if is_instance_valid(p_node):
		VFX.spawn_hit_ring(entity_container, p_node.global_position + Vector2(0, -6), Color("ff6b6b"), 48.0)
	_relay_to_other_peers("_rpc_sos_ping", [peer_id, sender_name, zone_title])


## Tự hồi sinh tại Giường ngủ (nếu đã dựng) hoặc Đài Phun Nước Làng Bồ Câu khi không ai cứu
func respawn_local_player() -> void:
	if not is_instance_valid(local_player):
		return
	var dest := Vector2.ZERO
	var spawned_at_bed := false
	var beds := get_tree().get_nodes_in_group("bed")
	if not beds.is_empty():
		var best_bed: Node2D = null
		var best_d := INF
		for b in beds:
			if is_instance_valid(b) and b is Node2D:
				var d := (b as Node2D).global_position.distance_squared_to(local_player.global_position)
				if d < best_d:
					best_d = d
					best_bed = b as Node2D
		if best_bed != null:
			dest = best_bed.global_position + Vector2(0, 20)
			spawned_at_bed = true
	if not spawned_at_bed:
		var sp_tile := ZoneDB.spawn_tile_for("pigeon_village")
		dest = Vector2(sp_tile.x * 64.0 + 32.0, sp_tile.y * 64.0 + 32.0)
		if world_generation and world_generation.tilemap_layer:
			dest = world_generation.tilemap_layer.map_to_local(sp_tile)
		var pid_off := multiplayer.get_unique_id() if _is_online() else 1
		if pid_off != 1:
			dest += Vector2(36.0 * float((pid_off % 3) - 1), 14.0)

	local_player.global_position = dest
	GameState.in_cold_biome = (ZoneDB.zone_at_world_pos(dest) == "ice_age_map")
	if _snow:
		_snow.emitting = GameState.in_cold_biome and GameState.active
	if world_generation and world_generation.has_method("force_refresh_chunks"):
		world_generation.force_refresh_chunks()
	var cam := local_player.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.reset_smoothing()

	GameState.respawn_at_safe_point()
	if local_player.has_method("on_respawned"):
		local_player.call("on_respawned")
	VFX.spawn_revive_fx(entity_container, dest)
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_revive(), dest, 1.0, -2.0)
	var where_txt := "Giường ngủ" if spawned_at_bed else "Làng Bồ Câu"
	GameState.message_requested.emit("✚ Đã hồi sinh tại %s! (+75 máu · 3s bảo vệ)" % where_txt, Color("8ee88e"))

	var my_id := multiplayer.get_unique_id() if _is_online() else 1
	_peer_downed[my_id] = false
	if _is_online():
		_rpc_to_ready_peers("_rpc_player_respawned", [my_id, dest.x, dest.y])
	else:
		save_game()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_player_respawned(peer_id: int, wx: float, wy: float) -> void:
	_peer_downed[peer_id] = false
	var p_node := entity_container.get_node_or_null(str(peer_id)) as Node2D
	if is_instance_valid(p_node):
		p_node.global_position = Vector2(wx, wy)
		if p_node.has_method("on_respawned"):
			p_node.call("on_respawned")
		elif p_node.has_method("set_downed"):
			p_node.set_downed(false)
		VFX.spawn_revive_fx(entity_container, Vector2(wx, wy))
	_relay_to_other_peers("_rpc_player_respawned", [peer_id, wx, wy])


func send_chat_message(text: String) -> void:
	var clean := text.strip_edges().left(120)
	if clean == "":
		return
	var sender := GameState.player_name
	GameState.chat_received.emit(sender, clean)
	if _is_online():
		_rpc_to_ready_peers("_rpc_chat_message", [sender, clean])


@rpc("any_peer", "call_remote", "reliable")
func _rpc_chat_message(sender: String, text: String) -> void:
	GameState.chat_received.emit(sender, text)
	_relay_to_other_peers("_rpc_chat_message", [sender, text])


@rpc("authority", "call_remote", "reliable")
func sync_world_to_client(p_seed: int) -> void:
	var my_id = multiplayer.get_unique_id()
	var my_player = entity_container.get_node_or_null(str(my_id))

	if my_player:
		_client_world_synced = true
		local_player = my_player
		current_world_seed = p_seed
		world_generation.setup_world_data(p_seed, my_player)
		if not GameState.active and _hud and _hud.has_method("skip_intro"):
			_hud.call("skip_intro")
		if is_instance_valid(local_player) and local_player.has_method("_refresh_tool_visibility"):
			local_player.set("_last_held_sent", "__resync__")
			local_player.call("_refresh_tool_visibility")
		GameState.active = true
		TimeManager.active = true
		broadcast_my_appearance()
		for pid in _peer_appearances.keys():
			var arr: Array = _peer_appearances[pid]
			var pn := entity_container.get_node_or_null(str(pid))
			if is_instance_valid(pn) and pn.has_method("apply_appearance") and arr.size() >= 3:
				var pname := String(arr[3]) if arr.size() >= 4 else ""
				var pcid := String(arr[4]) if arr.size() >= 5 else ""
				pn.apply_appearance(Color(String(arr[0])), Color(String(arr[1])), Color(String(arr[2])), pname, pcid)
	else:
		await get_tree().create_timer(0.1).timeout
		if is_inside_tree():
			sync_world_to_client(p_seed)
