# AudioManager.gd
extends Node

@export var default_pool_size: int = 16

const SPATIAL_MAX_DISTANCE := 480.0
const SPATIAL_ATTENUATION := 1.68
const SPATIAL_PANNING := 1.15

# Trạng thái Pool âm thanh
var _available_sfx_players: Array[AudioStreamPlayer] = []
var _available_sfx_2d_players: Array[AudioStreamPlayer2D] = []
var _last_call_msec: Dictionary = {}

# Music Player
var _music_player: AudioStreamPlayer
var _music_tween: Tween

func _ready() -> void:
	_setup_audio_pools()
	_setup_music_player()
	_connect_signals()

func _setup_audio_pools() -> void:
	# Khởi tạo Pool cho Global SFX
	for i in default_pool_size:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.finished.connect(_on_sfx_finished.bind(p))
		add_child(p)
		_available_sfx_players.append(p)

	# Khởi tạo Pool cho 2D Spatial SFX
	for i in default_pool_size:
		var p2d := AudioStreamPlayer2D.new()
		_configure_2d_player(p2d)
		p2d.finished.connect(_on_sfx_2d_finished.bind(p2d))
		add_child(p2d)
		_available_sfx_2d_players.append(p2d)


func _configure_2d_player(p2d: AudioStreamPlayer2D) -> void:
	p2d.bus = "SFX"
	p2d.max_distance = SPATIAL_MAX_DISTANCE
	p2d.attenuation = SPATIAL_ATTENUATION
	p2d.panning_strength = SPATIAL_PANNING

func _setup_music_player() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)

func _connect_signals() -> void:
	EventBus.play_sfx.connect(play_sfx)
	EventBus.play_sfx_2d.connect(play_sfx_2d)
	EventBus.play_music.connect(play_music)
	EventBus.stop_music.connect(stop_music)

# --- XỬ LÝ PLAY SFX ---

func play_sfx(stream: AudioStream, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	if not stream: return
	
	var player := _get_available_sfx_player()
	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = volume_db
	player.play()

func play_sfx_2d(stream: AudioStream, global_pos: Vector2, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	if not stream: return

	var player := _get_available_sfx_2d_player()
	player.stream = stream
	player.global_position = global_pos
	player.pitch_scale = pitch_scale
	player.volume_db = volume_db
	player.play()


## Phát tiếng kêu sinh vật theo không gian 2D (lại gần nghe rõ, đi xa nhỏ dần & tự tắt ngoài tầm nghe).
func play_creature_call(species: String, global_pos: Vector2, pitch_scale: float = 1.0, base_volume_db: float = -3.5) -> bool:
	var now := Time.get_ticks_msec()
	if now - int(_last_call_msec.get(species, -9999)) < 420:
		return false
	var lp := get_tree().get_first_node_in_group("local_player") as Node2D
	if lp == null:
		lp = get_tree().get_first_node_in_group("player") as Node2D
	if lp != null and lp.global_position.distance_squared_to(global_pos) > SPATIAL_MAX_DISTANCE * SPATIAL_MAX_DISTANCE:
		return false
	var stream: AudioStream = ProceduralAudio.sfx_boss_roar() if species == "boss_rex" else ProceduralAudio.sfx_animal(species)
	if stream == null:
		return false
	_last_call_msec[species] = now
	play_sfx_2d(stream, global_pos, pitch_scale, base_volume_db)
	return true

func play_music(stream: AudioStream, crossfade_time: float = 1.0) -> void:
	if not stream:
		return
	if _music_player.stream == stream and _music_player.playing:
		return
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()

	if _music_player.playing and crossfade_time > 0.05:
		_music_tween = create_tween()
		_music_tween.tween_property(_music_player, "volume_db", -42.0, crossfade_time * 0.5)
		_music_tween.tween_callback(func() -> void:
			_music_player.stream = stream
			_music_player.play()
		)
		_music_tween.tween_property(_music_player, "volume_db", -12.0, crossfade_time * 0.5)
	else:
		_music_player.stream = stream
		_music_player.volume_db = -32.0
		_music_player.play()
		_music_tween = create_tween()
		_music_tween.tween_property(_music_player, "volume_db", -12.0, maxf(0.1, crossfade_time))


func stop_music() -> void:
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	if _music_player and _music_player.playing:
		_music_player.stop()

# --- POOL MANAGEMENT ---

func _get_available_sfx_player() -> AudioStreamPlayer:
	if _available_sfx_players.is_empty():
		# Mở rộng pool nếu thiếu player
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.finished.connect(_on_sfx_finished.bind(p))
		add_child(p)
		return p
	return _available_sfx_players.pop_back()

func _on_sfx_finished(player: AudioStreamPlayer) -> void:
	_available_sfx_players.append(player)

func _get_available_sfx_2d_player() -> AudioStreamPlayer2D:
	if _available_sfx_2d_players.is_empty():
		var p2d := AudioStreamPlayer2D.new()
		_configure_2d_player(p2d)
		p2d.finished.connect(_on_sfx_2d_finished.bind(p2d))
		add_child(p2d)
		return p2d
	return _available_sfx_2d_players.pop_back()

func _on_sfx_2d_finished(player: AudioStreamPlayer2D) -> void:
	_available_sfx_2d_players.append(player)