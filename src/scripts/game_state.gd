extends Node

## Trạng thái sống còn của người chơi: máu, đói, ấm + túi đồ.
## Chỉ tồn tại một bản (autoload) nên HUD và Player đọc chung.

signal stats_changed
signal inventory_changed
signal message_requested(text: String, color: Color)
signal player_died
signal game_won
signal ate_food(food_name: String)
signal crafted(id: String)
signal tamed_animal(species: String)
signal hotbar_changed(index: int)
signal gun_changed
signal build_item_changed(id: String)
signal low_spec_changed(enabled: bool)
signal appearance_changed
signal player_downed_changed(downed: bool)
signal player_respawned
signal solo_ko_triggered
signal solo_state_changed
signal chat_received(sender: String, text: String)
signal story_banner_requested(title: String, body: String)

const HAIR_PALETTE: Array[String] = ["0047aa", "22242c", "6b3e26", "e8c24a", "c83b3b", "d8e2ec", "7d48b8", "2d8a4e"]
const SHIRT_PALETTE: Array[String] = ["1c75fd", "d63838", "2ea852", "f09b28", "8042c7", "e85a90", "e8e4da", "2b2f38"]
const PANTS_PALETTE: Array[String] = ["4d2689", "2b508a", "69462b", "2a2d34", "365c3a", "7a2632", "c9b286", "69727d"]
const CHARACTER_ORDER: Array[String] = ["explorer", "ranger", "hunter", "scholar", "glacier", "elder", "gunsmith", "miner"]
const CHARACTER_DEFS := {
	"explorer": {
		"name": "Nhà Thám Hiểm",
		"desc": "Cân bằng, bền bỉ — hợp với người mới bước vào đảo.",
		"texture": "res://assets/player.png",
		"hair": "0047aa", "shirt": "1c75fd", "pants": "4d2689",
	},
	"ranger": {
		"name": "Nữ Kiểm Lâm",
		"desc": "Tóc đuôi ngựa, áo choàng ngắn & ống tên — quen rừng già.",
		"texture": "res://assets/player_ranger.png",
		"hair": "6b3e26", "shirt": "2ea852", "pants": "365c3a",
	},
	"hunter": {
		"name": "Thợ Săn Tiền Sử",
		"desc": "Băng trán da thú & giáp vai xương — dẻo dai truy dấu mồi.",
		"texture": "res://assets/player_hunter.png",
		"hair": "22242c", "shirt": "f09b28", "pants": "69462b",
	},
	"scholar": {
		"name": "Học Giả Cổ Đại",
		"desc": "Kính gọng tròn & cuộn bản đồ — điềm tĩnh khám phá di tích.",
		"texture": "res://assets/player_scholar.png",
		"hair": "6b3e26", "shirt": "8042c7", "pants": "2a2d34",
	},
	"glacier": {
		"name": "Chiến Binh Băng Giá",
		"desc": "Áo choàng lông tuyết dày — vững chãi nơi Kỷ Băng Hà.",
		"texture": "res://assets/player_glacier.png",
		"hair": "e8c24a", "shirt": "1c75fd", "pants": "2b508a",
	},
	"elder": {
		"name": "Trưởng Làng Râu Trắng",
		"desc": "Râu bạc dài & gậy trúc — thông thái, dẫn dắt dân làng.",
		"texture": "res://assets/player_elder.png",
		"hair": "d8e2ec", "shirt": "8042c7", "pants": "69462b",
	},
	"gunsmith": {
		"name": "Thiện Xạ Cao Bồi",
		"desc": "Mũ cao bồi vành rộng & dây đạn đồng — xạ thủ bậc thầy.",
		"texture": "res://assets/player_gunsmith.png",
		"hair": "d8e2ec", "shirt": "2b2f38", "pants": "69462b",
	},
	"miner": {
		"name": "Thợ Mỏ Đèn Pin",
		"desc": "Mũ bảo hộ đèn pha xanh ngọc — chuyên gia săn quặng sắt.",
		"texture": "res://assets/player_miner.png",
		"hair": "22242c", "shirt": "f09b28", "pants": "2b508a",
	},
}
const APPEARANCE_PATH := "user://appearance.cfg"
const SETTINGS_PATH := "user://settings.cfg"

const MAX_HEALTH := 100.0
const MAX_HUNGER := 100.0
const MAX_WARMTH := 100.0

# --- Cân bằng độ khó ---------------------------------------------------------
const HUNGER_DRAIN := 0.60          # mỗi giây
const WARMTH_DRAIN_NIGHT := 2.45    # mỗi giây khi đêm và không có lửa
const TORCH_WARMTH_MULT := 0.55     # cầm đuốc giảm một nửa tốc độ mất ấm
const WARMTH_REGEN_FIRE := 11.0     # mỗi giây khi đứng gần lửa
const WARMTH_REGEN_DAY := 2.2       # mỗi giây ban ngày
const STARVE_DAMAGE := 1.4          # máu/giây khi đói = 0
const FREEZE_DAMAGE := 2.2          # máu/giây khi ấm = 0
const SPRINT_HUNGER_MULT := 2.2

var health := MAX_HEALTH
var hunger := 80.0
var warmth := MAX_WARMTH
var well_fed_timer := 0.0    # Hiệu ứng "No lâu" từ Quán Ăn (giảm 68% tốc độ tụt đói)

var inventory := {}          # id -> số lượng
var equipped_gun := ""       # súng đang cầm khi chọn ô "gun" trên hotbar (phím V đổi súng)
var gun_mags := {}           # id súng -> số đạn đang trong băng
var gun_reloading := false
var nights_survived := 0
var bosses_slain := 0
var ruins_opened := 0
var shipwreck_looted := false
var lore_unlocked: Array[String] = []
var difficulty := 1          # 0: Bình yên (0.65x) · 1: Sinh tồn (1.0x) · 2: Khắc nghiệt (1.4x)
var has_built_fire := false
var has_farm := false
var has_animal := false
var animals_tamed := 0
var trees_chopped := 0
var stones_mined := 0
var items_crafted := 0
var enemies_slain := 0
var distance_traveled := 0.0
var freeplay_after_win := false

var master_volume := 100.0
var music_volume := 80.0
var sfx_volume := 85.0
var fullscreen := false

const DOWNED_DURATION := 35.0
var active := false          # chỉ tick khi đang trong màn chơi
var is_dead := false
var is_downed := false       # chế độ co-op LAN: gục chờ đồng đội cứu trong 35s
var in_solo_arena := false   # đang ở trong Phòng Đấu Solo 1v1 (5 Mạng, không tụt đói/lạnh, không gục co-op)
var spawn_protect_timer := 0.0 # bảo vệ miễn sát thương 3s ngay sau khi được cứu / hồi sinh
var has_won := false
var near_fire := false
var in_shelter := false      # đang đứng trong nhà có sàn + tường che chắn
var is_raining := false      # trời đang mưa rào
var in_cold_biome := false   # đang ở Kỷ Băng Hà — tuyết rơi lạnh buốt cả ban ngày
var sprinting := false
var load_on_start := false   # cờ một lần: lần vào World tới thì nạp file lưu
var selected_slot := 5       # mặc định trỏ vào Rìu đá trên hotbar (ItemDB.HOTBAR[5])
var build_item := ""         # công trình đang chọn để đặt bằng chuột
var low_spec := false        # chế độ tối ưu cho máy yếu (bật/tắt bằng F3 hoặc menu tạm dừng)
var hair_color := Color("0047aa")
var shirt_color := Color("1c75fd")
var pants_color := Color("4d2689")
var character_id := "explorer"
var player_name := "Người chơi"

var _damage_cooldown := 0.0
var _stats_emit_accum := 0.0


func _ready() -> void:
	tamed_animal.connect(_on_tamed_animal)
	load_appearance()
	load_settings()


func _apply_bus_volume(bus_name: String, pct: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped := clampf(pct, 0.0, 100.0)
	if clamped <= 0.5:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(clamped / 100.0))


func set_master_volume(pct: float) -> void:
	master_volume = clampf(pct, 0.0, 100.0)
	_apply_bus_volume("Master", master_volume)
	save_settings()


func set_music_volume(pct: float) -> void:
	music_volume = clampf(pct, 0.0, 100.0)
	_apply_bus_volume("Music", music_volume)
	save_settings()


func set_sfx_volume(pct: float) -> void:
	sfx_volume = clampf(pct, 0.0, 100.0)
	_apply_bus_volume("SFX", sfx_volume)
	save_settings()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
		)
	save_settings()


func toggle_fullscreen() -> void:
	set_fullscreen(not fullscreen)
	message_requested.emit("Toàn màn hình: %s" % ("BẬT" if fullscreen else "TẮT"), Color("8ee88e"))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "low_spec", low_spec)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		master_volume = clampf(float(cfg.get_value("audio", "master", 100.0)), 0.0, 100.0)
		music_volume = clampf(float(cfg.get_value("audio", "music", 80.0)), 0.0, 100.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 85.0)), 0.0, 100.0)
		fullscreen = bool(cfg.get_value("video", "fullscreen", false))
		low_spec = bool(cfg.get_value("video", "low_spec", false))
	_apply_bus_volume("Master", master_volume)
	_apply_bus_volume("Music", music_volume)
	_apply_bus_volume("SFX", sfx_volume)
	if fullscreen and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func distance_meters() -> int:
	return int(round(distance_traveled / 64.0))


func set_appearance(hair: Color, shirt: Color, pants: Color) -> void:
	hair_color = hair
	shirt_color = shirt
	pants_color = pants
	save_appearance()
	appearance_changed.emit()


func set_character_id(cid: String) -> void:
	if not CHARACTER_DEFS.has(cid):
		cid = "explorer"
	if character_id != cid:
		character_id = cid
		save_appearance()
		appearance_changed.emit()


func cycle_character(step: int = 1) -> void:
	var idx := CHARACTER_ORDER.find(character_id)
	if idx < 0:
		idx = 0
	var next_idx := posmod(idx + step, CHARACTER_ORDER.size())
	set_character_id(CHARACTER_ORDER[next_idx])


func get_character_name(cid: String = "") -> String:
	var key := cid if cid != "" else character_id
	var def: Dictionary = CHARACTER_DEFS.get(key, CHARACTER_DEFS["explorer"])
	return String(def.get("name", "Nhà Thám Hiểm"))


func get_character_desc(cid: String = "") -> String:
	var key := cid if cid != "" else character_id
	var def: Dictionary = CHARACTER_DEFS.get(key, CHARACTER_DEFS["explorer"])
	return String(def.get("desc", ""))


func get_character_texture(cid: String = "") -> Texture2D:
	var key := cid if cid != "" else character_id
	var def: Dictionary = CHARACTER_DEFS.get(key, CHARACTER_DEFS["explorer"])
	var path := String(def.get("texture", "res://assets/player.png"))
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return load("res://assets/player.png") as Texture2D


func set_player_name(new_name: String) -> void:
	var cleaned := new_name.strip_edges().left(16)
	player_name = cleaned if cleaned != "" else "Người chơi"
	save_appearance()
	appearance_changed.emit()


func save_appearance() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("appearance", "name", player_name)
	cfg.set_value("appearance", "character", character_id)
	cfg.set_value("appearance", "hair", hair_color.to_html(false))
	cfg.set_value("appearance", "shirt", shirt_color.to_html(false))
	cfg.set_value("appearance", "pants", pants_color.to_html(false))
	cfg.save(APPEARANCE_PATH)


func load_appearance() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(APPEARANCE_PATH) != OK:
		return
	var saved_name := String(cfg.get_value("appearance", "name", "Người chơi")).strip_edges().left(16)
	player_name = saved_name if saved_name != "" else "Người chơi"
	var saved_char := String(cfg.get_value("appearance", "character", "explorer"))
	character_id = saved_char if CHARACTER_DEFS.has(saved_char) else "explorer"
	hair_color = Color(String(cfg.get_value("appearance", "hair", "0047aa")))
	shirt_color = Color(String(cfg.get_value("appearance", "shirt", "1c75fd")))
	pants_color = Color(String(cfg.get_value("appearance", "pants", "4d2689")))


func _on_tamed_animal(_species: String) -> void:
	has_animal = true
	animals_tamed += 1


func difficulty_mult() -> float:
	if difficulty == 0:
		return 0.65
	if difficulty == 2:
		return 1.4
	return 1.0


func difficulty_name() -> String:
	match difficulty:
		0: return "Bình yên"
		2: return "Khắc nghiệt"
		_: return "Sinh tồn"


func cycle_difficulty() -> void:
	difficulty = posmod(difficulty + 1, 3)


func _process(delta: float) -> void:
	if not active or is_dead or has_won:
		return

	var d_mult := difficulty_mult()
	if spawn_protect_timer > 0.0:
		spawn_protect_timer = maxf(0.0, spawn_protect_timer - delta)
	if in_solo_arena:
		_damage_cooldown -= delta
		_stats_emit_accum += delta
		if _stats_emit_accum >= 0.125:
			_stats_emit_accum = 0.0
			stats_changed.emit()
		return
	if well_fed_timer > 0.0:
		well_fed_timer = maxf(0.0, well_fed_timer - delta)
	var well_fed_mult := 0.32 if well_fed_timer > 0.0 else 1.0
	var drain := HUNGER_DRAIN * d_mult * well_fed_mult * (SPRINT_HUNGER_MULT if sprinting else 1.0)
	hunger = maxf(0.0, hunger - drain * delta)

	if count("primal_amulet") > 0 and health < MAX_HEALTH:
		health = minf(MAX_HEALTH, health + 1.2 * delta)

	if TimeManager.is_night:
		if near_fire:
			warmth = minf(MAX_WARMTH, warmth + WARMTH_REGEN_FIRE * delta)
		else:
			var mult := TORCH_WARMTH_MULT if count("torch") > 0 else 1.0
			if count("wool_coat") > 0:
				mult *= 0.50   # Áo choàng lông cừu giảm một nửa mất ấm
			if in_shelter:
				mult *= 0.25   # trong nhà chắn gió lạnh: giảm 75% tốc độ mất ấm
			elif is_raining:
				mult *= 1.25   # dầm mưa ngoài trời lạnh nhanh hơn
			if in_cold_biome:
				mult *= 1.30   # đêm Kỷ Băng Hà lạnh cắt da
			if difficulty == 0:
				mult *= 0.88   # độ khó Bình yên dễ thở hơn cho người mới đêm đầu
			warmth = maxf(0.0, warmth - WARMTH_DRAIN_NIGHT * d_mult * mult * delta)
	else:
		if near_fire:
			warmth = minf(MAX_WARMTH, warmth + WARMTH_REGEN_FIRE * delta)
		elif in_cold_biome:
			var cmult := 0.50 * (TORCH_WARMTH_MULT if count("torch") > 0 else 1.0)
			if count("wool_coat") > 0:
				cmult *= 0.45   # mặc Áo choàng lông cừu giữ ấm cực tốt ở Kỷ Băng Hà
			if in_shelter:
				cmult *= 0.20
			warmth = maxf(0.0, warmth - WARMTH_DRAIN_NIGHT * d_mult * cmult * delta)
		else:
			warmth = minf(MAX_WARMTH, warmth + WARMTH_REGEN_DAY * delta)

	_damage_cooldown -= delta
	if hunger <= 0.0:
		_apply_damage(STARVE_DAMAGE * delta, "Bạn đang chết đói...")
	if warmth <= 0.0:
		_apply_damage(FREEZE_DAMAGE * delta, "Bạn chết cóng...")

	_stats_emit_accum += delta
	if _stats_emit_accum >= 0.125:
		_stats_emit_accum = 0.0
		stats_changed.emit()


func toggle_low_spec() -> void:
	low_spec = not low_spec
	save_settings()
	low_spec_changed.emit(low_spec)
	message_requested.emit("Chế độ Máy yếu: %s" % ("ĐÃ BẬT (Tăng FPS)" if low_spec else "ĐÃ TẮT (Đồ họa đầy đủ)"), Color("8ee88e"))


func is_lan_session() -> bool:
	if not multiplayer.has_multiplayer_peer():
		return false
	var mp := multiplayer.multiplayer_peer
	if mp is OfflineMultiplayerPeer:
		return false
	return mp.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED


func _can_enter_downed() -> bool:
	return (not in_solo_arena) and (not is_downed) and is_lan_session()


func _enter_downed() -> void:
	is_downed = true
	health = 1.0
	EventBus.play_sfx.emit(_sfx("res://assets/sfx_hurt.wav"), 0.85, -2.0)
	message_requested.emit("Bạn đã gục! Chờ đồng đội tới bấm E cứu trong %d giây, hoặc bấm Hồi sinh ngay." % int(DOWNED_DURATION), Color("ff6b6b"))
	player_downed_changed.emit(true)
	stats_changed.emit()


func revive_self(hp_amount: float = 55.0, rescuer: String = "") -> void:
	if not is_downed and not (is_dead and is_lan_session()):
		return
	is_downed = false
	is_dead = false
	active = true
	health = minf(MAX_HEALTH, maxf(hp_amount, 45.0))
	hunger = maxf(hunger, 35.0)
	warmth = maxf(warmth, 45.0)
	spawn_protect_timer = 3.0
	player_downed_changed.emit(false)
	player_respawned.emit()
	var by_txt := (" được %s cứu dậy!" % rescuer) if rescuer != "" else " đã hồi phục!"
	message_requested.emit("✚ Bạn%s (+%d máu · 3s bảo vệ)" % [by_txt, int(health)], Color("8ee88e"))
	stats_changed.emit()


func respawn_at_safe_point() -> void:
	is_downed = false
	is_dead = false
	active = true
	health = 75.0
	hunger = maxf(hunger, 70.0)
	warmth = maxf(warmth, 85.0)
	spawn_protect_timer = 3.5
	player_downed_changed.emit(false)
	player_respawned.emit()
	stats_changed.emit()


func force_die_from_bleedout() -> void:
	if is_dead:
		return
	is_downed = false
	health = 0.0
	is_dead = true
	active = false
	EventBus.play_sfx.emit(_sfx("res://assets/sfx_hurt.wav"), 0.8, -2.0)
	player_downed_changed.emit(false)
	player_died.emit()
	stats_changed.emit()


func _apply_damage(amount: float, reason: String) -> void:
	if is_dead or is_downed or spawn_protect_timer > 0.0:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		if in_solo_arena:
			health = MAX_HEALTH
			spawn_protect_timer = 2.0
			EventBus.play_sfx.emit(_sfx("res://assets/sfx_hurt.wav"), 0.82, -2.0)
			solo_ko_triggered.emit()
			stats_changed.emit()
			return
		if _can_enter_downed():
			_enter_downed()
			return
		is_dead = true
		active = false
		EventBus.play_sfx.emit(_sfx("res://assets/sfx_hurt.wav"), 0.8, -2.0)
		player_died.emit()
	elif _damage_cooldown <= 0.0:
		_damage_cooldown = 4.0
		EventBus.play_sfx.emit(_sfx("res://assets/sfx_hurt.wav"), 1.0, -6.0)
		message_requested.emit(reason, Color("ff6b6b"))


func hurt(amount: float, reason: String = "") -> void:
	if is_dead or is_downed or spawn_protect_timer > 0.0:
		return
	var final_dmg := amount * (0.60 if count("iron_armor") > 0 else 1.0)
	health = maxf(0.0, health - final_dmg)
	if health <= 0.0:
		if in_solo_arena:
			health = MAX_HEALTH
			spawn_protect_timer = 2.0
			EventBus.play_sfx.emit(_sfx("res://assets/sfx_hurt.wav"), 0.82, -2.0)
			solo_ko_triggered.emit()
			stats_changed.emit()
			return
		if _can_enter_downed():
			_enter_downed()
			return
		is_dead = true
		active = false
		player_died.emit()
	else:
		EventBus.play_sfx.emit(_sfx("res://assets/sfx_hurt.wav"), 1.0, -4.0)
	stats_changed.emit()


# --- Túi đồ ------------------------------------------------------------------

func add_item(id: String, amount: int = 1) -> void:
	inventory[id] = int(inventory.get(id, 0)) + amount
	inventory_changed.emit()
	# đang cầm ô khối này mà vừa có thêm -> tự bật lại chế độ đặt
	if selected_item() == id and is_buildable(id) and build_item != id:
		set_build_item(id)


func remove_item(id: String, amount: int = 1) -> bool:
	var have := int(inventory.get(id, 0))
	if have < amount:
		return false
	if have == amount:
		inventory.erase(id)
	else:
		inventory[id] = have - amount
	inventory_changed.emit()
	return true


func count(id: String) -> int:
	return int(inventory.get(id, 0))


func has_axe() -> bool:
	return count("axe") > 0 or count("iron_axe") > 0


func selected_item() -> String:
	if selected_slot >= 0 and selected_slot < ItemDB.HOTBAR.size():
		var sid: String = ItemDB.HOTBAR[selected_slot]
		if sid == "gun":
			ensure_equipped_gun()
			return equipped_gun
		return sid
	return ""


# --- Súng & Cửa Hàng Súng Đạn ----------------------------------------------------

func owned_guns() -> Array[String]:
	var out: Array[String] = []
	for gid in GunDB.GUNS.keys():
		if count(String(gid)) > 0:
			out.append(String(gid))
	return out


func ensure_equipped_gun() -> void:
	if equipped_gun != "" and count(equipped_gun) > 0:
		return
	var owned := owned_guns()
	equipped_gun = owned[0] if not owned.is_empty() else ""


func gun_mag(id: String) -> int:
	if not GunDB.GUNS.has(id):
		return 0
	return int(gun_mags.get(id, int(GunDB.GUNS[id]["mag"])))


func has_any_gun() -> bool:
	return not owned_guns().is_empty()


## Phím V: chọn ô súng, bấm tiếp để đổi sang khẩu súng khác đang sở hữu.
func cycle_gun() -> void:
	var owned := owned_guns()
	if owned.is_empty():
		message_requested.emit("Bạn chưa có súng — ghé Cửa Hàng Súng Đạn ở Làng Bồ Câu!", Color("ffb84d"))
		return
	var slot_idx := ItemDB.HOTBAR.find("gun")
	if selected_slot != slot_idx:
		ensure_equipped_gun()
		select_slot(slot_idx)
		return
	var i := owned.find(equipped_gun)
	equipped_gun = owned[(i + 1) % owned.size()]
	gun_changed.emit()
	hotbar_changed.emit(selected_slot)


func shop_buy(id: String) -> bool:
	if not GunDB.SHOP_PRICE.has(id):
		return false
	if GunDB.is_gun(id) and count(id) > 0:
		message_requested.emit("Bạn đã có %s rồi." % ItemDB.item_name(id), Color("ffb84d"))
		return false
	var price := int(GunDB.SHOP_PRICE[id])
	if not pay({"coin": price}):
		message_requested.emit("Không đủ Xu (cần %d). Hạ quái, mở rương hoặc bán nguyên liệu để kiếm Xu!" % price, Color("ff6b6b"))
		EventBus.play_sfx.emit(ProceduralAudio.sfx_gun_dry(), 1.0, -4.0)
		return false
	var amt := int(GunDB.AMMO[id]["amount"]) if GunDB.is_ammo(id) else 1
	add_item(id, amt)
	if GunDB.is_gun(id):
		var mag_sz := int(GunDB.GUNS[id]["mag"])
		var ammo_id := String(GunDB.GUNS[id]["ammo"])
		var bonus_ammo := mag_sz * 3
		gun_mags[id] = mag_sz
		add_item(ammo_id, bonus_ammo)
		equipped_gun = id
		select_slot(ItemDB.HOTBAR.find("gun"))
		message_requested.emit("Đã mua %s (sẵn %d viên trong băng + %d đạn dự trữ)!" % [ItemDB.item_name(id), mag_sz, bonus_ammo], Color("8ee88e"))
	else:
		message_requested.emit("Đã mua +%d %s" % [amt, ItemDB.item_name(id)], Color("8ee88e"))
	gun_changed.emit()
	EventBus.play_sfx.emit(ProceduralAudio.sfx_buy(), 1.0, -3.0)
	return true


func shop_sell(id: String, qty: int = 1) -> bool:
	var unit := int(GunDB.SELL_PRICE.get(id, 0))
	if unit <= 0 or qty <= 0 or count(id) < qty:
		return false
	remove_item(id, qty)
	add_item("coin", unit * qty)
	EventBus.play_sfx.emit(ProceduralAudio.sfx_coin(), 1.0, -3.0)
	return true


func select_slot(idx: int) -> void:
	var n := ItemDB.HOTBAR.size()
	if n <= 0:
		return
	selected_slot = posmod(idx, n)
	if ItemDB.HOTBAR[selected_slot] == "gun":
		ensure_equipped_gun()
	var item_id := selected_item()
	if is_buildable(item_id) and count(item_id) > 0:
		set_build_item(item_id)
	else:
		set_build_item("")
	hotbar_changed.emit(selected_slot)


func cycle_slot(step: int) -> void:
	select_slot(selected_slot + step)


## Đang cầm một ô khối xây dựng trên hotbar hoặc build_item (kể cả khi đã hết, vẫn phá khối được).
func in_build_mode() -> bool:
	return build_item != "" or is_buildable(selected_item())


func exit_build_mode() -> void:
	set_build_item("")
	var axe_idx := ItemDB.HOTBAR.find("axe")
	if axe_idx != -1:
		select_slot(axe_idx)


func is_buildable(id: String) -> bool:
	return id in ["wood_floor", "house_wall", "wall", "fence_gate", "door", "spike_trap", "bed", "chest", "furnace", "beehive", "torch_post", "campfire", "farm", "trough", "fish_pond", "beacon"]


func set_build_item(id: String) -> void:
	if id != "" and (not is_buildable(id) or count(id) <= 0):
		id = ""
	if build_item != id:
		build_item = id
		if id != "":
			var hb := ItemDB.HOTBAR.find(id)
			if hb != -1 and hb != selected_slot:
				selected_slot = hb
				hotbar_changed.emit(selected_slot)
		build_item_changed.emit(build_item)


func cycle_build_item() -> void:
	var owned: Array[String] = []
	for id in ["wood_floor", "house_wall", "wall", "fence_gate", "door", "spike_trap", "bed", "chest", "furnace", "beehive", "torch_post", "campfire", "farm", "trough", "fish_pond", "beacon"]:
		if count(id) > 0:
			owned.append(id)
	if owned.is_empty():
		set_build_item("")
		return
	var idx := owned.find(build_item)
	if idx == -1:
		set_build_item(owned[0])
	elif idx + 1 >= owned.size():
		set_build_item("")
	else:
		set_build_item(owned[idx + 1])


func can_afford(cost: Dictionary) -> bool:
	for id in cost.keys():
		if count(id) < int(cost[id]):
			return false
	return true


func pay(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for id in cost.keys():
		remove_item(id, int(cost[id]))
	return true


func craft(id: String, auto_place: bool = true) -> bool:
	var recipe: Dictionary = ItemDB.RECIPES.get(id, {})
	if recipe.is_empty():
		return false

	var req_nights := int(recipe.get("requires_nights", 0))
	if req_nights > 0 and nights_survived < req_nights:
		message_requested.emit("Cần sống qua %d đêm trước đã." % req_nights, Color("ffb84d"))
		return false

	if bool(recipe.get("requires_fire", false)) and not near_fire:
		message_requested.emit("Cần đứng gần Lửa trại đang cháy để nấu món này!", Color("ffb84d"))
		return false

	if recipe.get("unique", false) and count(id) > 0:
		message_requested.emit("Bạn đã có %s rồi." % ItemDB.item_name(id), Color("ffb84d"))
		return false

	if not pay(recipe.get("cost", {})):
		message_requested.emit("Không đủ nguyên liệu.", Color("ff6b6b"))
		return false

	var out_qty := int(recipe.get("amount", 1))
	add_item(id, out_qty)
	items_crafted += 1
	var hb_idx := ItemDB.HOTBAR.find(id)
	if hb_idx == -1:
		if id == "iron_axe":
			hb_idx = ItemDB.HOTBAR.find("axe")
		elif id == "dino_spear":
			hb_idx = ItemDB.HOTBAR.find("spear")
	if hb_idx != -1:
		select_slot(hb_idx)
	if bool(recipe.get("requires_fire", false)):
		EventBus.play_sfx.emit(ProceduralAudio.sfx_sizzle(), 1.0, -3.0)
	else:
		EventBus.play_sfx.emit(_sfx("res://assets/sfx_craft.wav"), 1.0, -3.0)
	message_requested.emit("Đã chế tạo: %s" % ItemDB.item_name(id), Color("8ee88e"))
	if auto_place or not is_buildable(id):
		crafted.emit(id)
	else:
		set_build_item(id)
	return true


func eat_food() -> void:
	var food := ItemDB.best_food(inventory)
	if food.is_empty():
		message_requested.emit("Không có gì để ăn.", Color("ffb84d"))
		return
	remove_item(String(food["id"]), 1)
	hunger = minf(MAX_HUNGER, hunger + float(food["hunger"]))
	health = minf(MAX_HEALTH, health + float(food["health"]))
	warmth = minf(MAX_WARMTH, warmth + float(food.get("warmth", 0.0)))
	var sat := float(food.get("satiety_sec", 0.0))
	if sat > 0.0:
		well_fed_timer = maxf(well_fed_timer, sat)
	EventBus.play_sfx.emit(_sfx("res://assets/sfx_eat.wav"), 1.0, -2.0)
	ate_food.emit(String(food["name"]))
	if sat > 0.0:
		message_requested.emit("+%d đói · No lâu %d giây (giảm 68%% tụt đói)!" % [int(food["hunger"]), int(sat)], Color("ffd166"))
	else:
		message_requested.emit("+%d đói" % int(food["hunger"]), Color("ffd166"))
	stats_changed.emit()


## Mua món ăn đặc sản "No lâu" tại Quán Ăn Làng Bồ Câu bằng Xu.
func food_shop_buy(id: String) -> bool:
	var price := int(ItemDB.FOOD_SHOP_PRICE.get(id, 0))
	if price <= 0:
		return false
	if count("coin") < price:
		message_requested.emit("Cần %d Xu (đang có %d)." % [price, count("coin")], Color("ff6b6b"))
		return false
	remove_item("coin", price)
	add_item(id, 1)
	EventBus.play_sfx.emit(ProceduralAudio.sfx_buy(), 1.05, -2.0)
	message_requested.emit("Đã mua %s (-%d Xu) — bấm Q để ăn & kích hoạt No lâu!" % [ItemDB.item_name(id), price], Color("8ee88e"))
	stats_changed.emit()
	return true


## Giữ tên cũ cho tương thích (Q giờ ăn món no nhất đang có).
func eat_berry() -> void:
	eat_food()


## Trả lại nguyên liệu khi đặt công trình thất bại.
func refund(recipe_id: String) -> void:
	var recipe: Dictionary = ItemDB.RECIPES.get(recipe_id, {})
	if recipe.is_empty():
		return
	remove_item(recipe_id, 1)
	var cost: Dictionary = recipe.get("cost", {})
	for mat in cost.keys():
		add_item(String(mat), int(cost[mat]))
	message_requested.emit("Không đặt được ở đây — đã trả lại nguyên liệu.", Color("ffb84d"))


# --- Vòng đời ----------------------------------------------------------------

func unlock_lore(title: String, body: String) -> void:
	if title not in lore_unlocked:
		lore_unlocked.append(title)
	story_banner_requested.emit(title, body)


func start_new_run() -> void:
	health = MAX_HEALTH
	hunger = 100.0 if difficulty == 0 else 80.0
	warmth = MAX_WARMTH
	well_fed_timer = 0.0
	inventory = {}
	gun_mags = {}
	equipped_gun = ""
	gun_reloading = false
	nights_survived = 0
	bosses_slain = 0
	ruins_opened = 0
	shipwreck_looted = false
	lore_unlocked = []
	has_built_fire = false
	has_farm = false
	has_animal = false
	animals_tamed = 0
	trees_chopped = 0
	stones_mined = 0
	items_crafted = 0
	enemies_slain = 0
	distance_traveled = 0.0
	freeplay_after_win = false
	is_dead = false
	is_downed = false
	spawn_protect_timer = 0.0
	has_won = false
	near_fire = false
	in_shelter = false
	is_raining = false
	in_cold_biome = false
	sprinting = false
	build_item = ""
	selected_slot = maxi(0, ItemDB.HOTBAR.find("axe"))
	active = true
	stats_changed.emit()
	inventory_changed.emit()
	build_item_changed.emit("")


func reset_to_menu() -> void:
	active = false
	is_dead = false
	is_downed = false
	spawn_protect_timer = 0.0
	has_won = false
	freeplay_after_win = false
	near_fire = false
	in_shelter = false
	is_raining = false
	in_cold_biome = false
	sprinting = false
	build_item = ""
	inventory = {}
	gun_mags = {}
	equipped_gun = ""
	gun_reloading = false
	has_built_fire = false
	has_farm = false
	has_animal = false
	animals_tamed = 0
	trees_chopped = 0
	stones_mined = 0
	items_crafted = 0
	enemies_slain = 0
	distance_traveled = 0.0
	nights_survived = 0
	bosses_slain = 0
	ruins_opened = 0
	shipwreck_looted = false
	lore_unlocked = []
	health = MAX_HEALTH
	hunger = 100.0 if difficulty == 0 else 80.0
	warmth = MAX_WARMTH
	well_fed_timer = 0.0
	inventory_changed.emit()
	stats_changed.emit()


func on_night_passed() -> void:
	nights_survived += 1


func win() -> void:
	if has_won:
		return
	has_won = true
	active = false
	game_won.emit()


func continue_freeplay() -> void:
	has_won = false
	freeplay_after_win = true
	active = true
	TimeManager.active = true
	stats_changed.emit()


func get_objective() -> String:
	if has_won:
		return "Bạn đã được cứu."
	if freeplay_after_win:
		return "Chế độ Tự Do — Mở rộng căn cứ, khám phá 7 Vùng Đất & chinh phục Chúa Tể T-Rex!"
	if nights_survived >= 3:
		if bosses_slain > 0:
			return "Chúa Tể T-Rex đã gục! Đốt Tín hiệu lửa (C) để nhận Kết thúc Huyền Thoại!"
		return "Đốt Tín hiệu lửa (C) để gọi cứu (hoặc hạ T-Rex để mở Kết thúc Huyền Thoại)."
	if TimeManager.is_night:
		if near_fire:
			return "Đêm %d — đang sưởi ấm bên lửa. Chờ bình minh." % TimeManager.day
		return "Đêm %d — tìm lửa trại ngay, bạn đang mất thân nhiệt!" % TimeManager.day
	if not shipwreck_looted and not has_built_fire and TimeManager.day == 1:
		return "Đi về hướng Đông lục Xác tàu Rạng Đông (chấm xanh trên Minimap), rồi dựng Lửa trại!"
	if not has_built_fire and TimeManager.day == 1:
		return "Chế Rìu đá (C) để chặt nhanh hơn, rồi dựng Lửa trại trước khi trời tối."
	if count("seed") > 0 and not has_farm:
		return "Đang có hạt giống — chế Đất trồng (C) rồi gieo xuống trước mặt."
	if not has_farm and TimeManager.day >= 2:
		return "Dựng Đất trồng, Lò nung sắt & Bẫy chông để củng cố căn cứ."
	if not has_animal and TimeManager.day >= 2:
		return "Thuần hoá thú/khủng long (E) — chế Yên cưỡi (C) rồi bấm R để cưỡi đi săn Rương cổ!"
	if nights_survived < 3:
		return "Sống sót qua đêm thứ %d. Rèn Giáp sắt & săn Rương Kho Báu ngoài rìa bản đồ." % (nights_survived + 1)
	return "Dựng Tín hiệu lửa."


func _sfx(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	return null
