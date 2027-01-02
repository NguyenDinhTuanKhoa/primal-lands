extends Node

## QA: hình học HUD + các hành vi UI từng bị lỗi
##  1) Bảng CHẾ TẠO không được tràn ra ngoài mép phải màn hình.
##  2) HUD trong-game phải ẩn khi còn ở màn mở đầu.
##  3) Danh sách chế tạo phải giữ vị trí cuộn sau khi dựng lại.
##  4) Toast trùng nội dung chỉ hiện một dòng.

var _world: Node
var _hud: Node
var _pass := 0
var _fail := 0


func _ready() -> void:
	print("\n=== QA UI GEOMETRY ===")
	_world = load("res://scenes/World.tscn").instantiate()
	add_child(_world)
	await get_tree().create_timer(0.8).timeout
	GameState.active = true
	TimeManager.active = true

	_hud = _world.get_node("HUD")
	var vp := get_viewport().get_visible_rect().size
	print("Viewport: %.0f x %.0f" % [vp.x, vp.y])

	# --- 2) HUD phải ẩn khi còn ở màn mở đầu ---
	var intro: Control = _hud.get("_intro_panel")
	_check(intro.visible, "màn mở đầu đang hiện")
	_check(not (_hud.get("_stats_panel") as Control).visible, "ẩn thanh chỉ số khi ở màn mở đầu")
	_check(not (_hud.get("_hotbar_bar") as Control).visible, "ẩn hotbar khi ở màn mở đầu")
	_check(not (_hud.get("_info_panel") as Control).visible, "ẩn banner mục tiêu khi ở màn mở đầu")

	_hud.call("_on_intro_dismissed")
	await get_tree().create_timer(0.4).timeout
	_check((_hud.get("_stats_panel") as Control).visible, "vào game -> thanh chỉ số hiện lại")
	_check((_hud.get("_hotbar_bar") as Control).visible, "vào game -> hotbar hiện lại")
	_check((_hud.get("_info_panel") as Control).visible, "vào game -> banner mục tiêu hiện lại")

	# --- 1) Bảng chế tạo không tràn mép phải ---
	_hud.call("_toggle_craft")
	await get_tree().create_timer(0.5).timeout

	var panel: Control = _hud.get("_craft_panel")
	var pr: Rect2 = panel.get_global_rect()
	print("craft_panel rect: ", pr)
	_check(pr.end.x <= vp.x - 8.0,
		"panel chế tạo cách mép phải >= 8px (thực tế %.0fpx)" % (vp.x - pr.end.x))
	_check(pr.position.x >= 0.0, "panel chế tạo không tràn mép trái")

	# Không được đè lên banner mục tiêu ở đỉnh giữa
	var info: Control = _hud.get("_info_panel")
	var ir: Rect2 = info.get_global_rect()
	print("info banner rect: ", ir)
	_check(not pr.intersects(ir), "panel chế tạo KHÔNG đè banner mục tiêu")

	var tab_btns: Dictionary = _hud.get("_craft_tab_btns")
	for tid in tab_btns.keys():
		var b: Button = tab_btns[tid]
		var r: Rect2 = b.get_global_rect()
		_check(r.end.x <= pr.end.x + 0.5, "tab '%s' nằm trong panel" % b.text)

	var scroll: ScrollContainer = _hud.get("_craft_scroll")
	_check(scroll != null, "tìm thấy ScrollContainer của bảng chế tạo")
	if scroll:
		var sr: Rect2 = scroll.get_global_rect()
		print("scroll rect: x=%.0f..%.0f (rộng %.0f)" % [sr.position.x, sr.end.x, sr.size.x])
		_check(sr.end.x <= pr.end.x + 0.5, "danh sách chế tạo nằm trong panel")

	# --- 3) Giữ vị trí cuộn ---
	if scroll:
		scroll.scroll_vertical = 300
		await get_tree().process_frame
		await get_tree().process_frame
		var before := scroll.scroll_vertical
		_hud.call("_refresh_craft_list")
		await get_tree().process_frame
		await get_tree().process_frame
		print("scroll: trước %d / sau %d" % [before, scroll.scroll_vertical])
		_check(before > 0, "cuộn được danh sách (đặt %d)" % before)
		_check(scroll.scroll_vertical == before,
			"dựng lại danh sách vẫn giữ vị trí cuộn (%d -> %d)" % [before, scroll.scroll_vertical])

	# Nguyên liệu còn thiếu phải tô đỏ (trước đây tất cả cùng một màu)
	var list: VBoxContainer = _hud.get("_craft_list")
	_check(list.get_child_count() > 0, "danh sách chế tạo có dòng")
	var cost_box: Control = null
	if list.get_child_count() > 0:
		for c in list.get_child(0).get_child(1).get_children():
			if c is HBoxContainer:
				cost_box = c
				break
	var red := 0
	var checked := 0
	if cost_box:
		for c in cost_box.get_children():
			if c is Label and "/" in (c as Label).text:
				checked += 1
				if (c as Label).get_theme_color("font_color") == Color("ff6b6b"):
					red += 1
	_check(checked > 0 and red == checked,
		"nguyên liệu còn thiếu tô đỏ (%d/%d)" % [red, checked])

	_hud.call("_toggle_craft")
	await get_tree().process_frame

	# --- 4) Toast chống trùng ---
	var toast_box: VBoxContainer = _hud.get("_toast_box")
	for c in toast_box.get_children():
		toast_box.remove_child(c)
		c.queue_free()
	await get_tree().process_frame

	GameState.message_requested.emit("Đã gieo hạt giống", Color("8ee88e"))
	GameState.message_requested.emit("Đã gieo hạt giống", Color("8ee88e"))
	GameState.message_requested.emit("Đã gieo hạt giống", Color("8ee88e"))
	await get_tree().process_frame
	var same := 0
	for c in toast_box.get_children():
		if c is Label and (c as Label).text == "Đã gieo hạt giống":
			same += 1
	_check(same == 1, "3 toast trùng nội dung -> chỉ còn 1 dòng (thực tế %d)" % same)

	GameState.message_requested.emit("Thông báo khác", Color("ffffff"))
	await get_tree().process_frame
	_check(toast_box.get_child_count() == 2, "toast khác nội dung vẫn được thêm")

	# --- 5) Nghiệm thu ART_HANDOFF (A1, B4, A3, B1, B2, B3, B5, B6, B7) ---
	# A1 + B4: Toàn bộ 58 vật phẩm đều có file PNG 64x64
	var bad_icons: Array[String] = []
	for iid in ItemDB.ITEMS.keys():
		var ipath := String(ItemDB.ITEMS[iid].get("icon", ""))
		if ipath.is_empty() or not FileAccess.file_exists(ipath):
			bad_icons.append("%s(missing)" % String(iid))
			continue
		var itex := load(ipath) as Texture2D
		if itex == null or itex.get_width() != 64 or itex.get_height() != 64:
			bad_icons.append("%s(%dx%d)" % [String(iid), itex.get_width() if itex else 0, itex.get_height() if itex else 0])
	_check(bad_icons.is_empty(),
		"58/58 vật phẩm có icon PNG chuẩn 64x64%s" % ("" if bad_icons.is_empty() else " — lỗi: %s" % str(bad_icons.slice(0, 6))))

	# B1: Màu thanh ẤM nằm trong thang nhiệt cam-đỏ (không còn xanh dương)
	var warmth_bar: ProgressBar = (_hud.get("_bars") as Dictionary).get("warmth")
	var w_fill := warmth_bar.get_theme_stylebox("fill") as StyleBoxFlat if warmth_bar else null
	_check(w_fill != null and w_fill.bg_color.r > w_fill.bg_color.b + 0.25,
		"thanh ẤM dùng màu ấm (R=%.2f > B=%.2f)" % [w_fill.bg_color.r if w_fill else 0.0, w_fill.bg_color.b if w_fill else 0.0])

	# B2: Banner mục tiêu thu gọn mặc định <= 48px, rộng <= 40% (512px), cách đỉnh >= 8px
	var br: Rect2 = (_hud.get("_info_panel") as Control).get_global_rect()
	print("compact banner rect: ", br)
	_check(br.size.y <= 48.0, "banner mục tiêu thu gọn cao <= 48px (thực tế %.0fpx)" % br.size.y)
	_check(br.size.x <= vp.x * 0.40 + 1.0, "banner mục tiêu rộng <= 40%% màn hình (thực tế %.0fpx)" % br.size.x)
	_check(br.position.y >= 8.0, "banner mục tiêu cách mép trên >= 8px (thực tế %.0fpx)" % br.position.y)
	_hud.call("_toggle_info_expanded")
	await get_tree().process_frame
	_check((_hud.get("_objective_label") as Control).is_visible_in_tree(), "bấm mở rộng banner -> hiện đầy đủ mục tiêu")
	_hud.call("_toggle_info_expanded")
	await get_tree().process_frame

	# B3: Font pixel tiếng Việt tuỳ biến nạp thành công & đo hợp lệ ở 10px, 15px, 34px
	var cf_path := String(ProjectSettings.get_setting("gui/theme/custom_font", ""))
	var cf := load(cf_path) as Font if not cf_path.is_empty() else null
	var test_vi := "ĐƯỜNG LÊN ĐỈNH NÚI — ẤM ÁP, KHỎE MẠNH"
	_check(cf != null, "nạp được font pixel tiếng Việt (%s)" % cf_path)
	if cf != null:
		for fsz in [10, 15, 34]:
			var sz := cf.get_string_size(test_vi, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
			_check(sz.x > 60.0 and sz.y >= float(fsz), "font tiếng Việt hiển thị hợp lệ ở %dpx (%.0fx%.0f)" % [fsz, sz.x, sz.y])

	# B5, B6, B7 & A3: kiểm tra toàn bộ texture UI & thế giới mới
	var expected_tex := {
		"res://assets/ui_minimap_frame.png": Vector2i(136, 136),
		"res://assets/ui_death_banner.png": Vector2i(520, 240),
		"res://assets/ui_win_banner.png": Vector2i(520, 240),
		"res://assets/ui_world_map.png": Vector2i(560, 400),
		"res://assets/wall.png": Vector2i(64, 64),
		"res://assets/farm_soil.png": Vector2i(64, 56),
		"res://assets/crop_sprout.png": Vector2i(48, 44),
		"res://assets/crop_ripe.png": Vector2i(52, 56),
		"res://assets/trough.png": Vector2i(60, 52),
		"res://assets/tree.png": Vector2i(58, 86),
	}
	var bad_ui_tex: Array[String] = []
	for pth in expected_tex.keys():
		var t := load(pth) as Texture2D
		var want: Vector2i = expected_tex[pth]
		if t == null or t.get_width() != want.x or t.get_height() != want.y:
			bad_ui_tex.append(pth.get_file())
	_check(bad_ui_tex.is_empty(),
		"10/10 texture UI (B5-B7) & sprite thế giới (A3) đúng kích thước%s" % ("" if bad_ui_tex.is_empty() else " — sai: %s" % str(bad_ui_tex)))

	# --- 6) Nghiệm thu gói nâng cấp QoL & Đồ họa Công trình ---
	var cf_tex := load("res://assets/campfire.png") as Texture2D
	_check(cf_tex != null and cf_tex.get_width() == 64 and cf_tex.get_height() == 60,
		"campfire.png HD đúng kích thước 64x60")

	# Tìm kiếm không dấu trong bảng Chế tạo
	_hud.call("_toggle_craft")
	await get_tree().process_frame
	var total_recipes: int = (_hud.get("_craft_list") as VBoxContainer).get_child_count()
	var search_edit: LineEdit = _hud.get("_craft_search")
	_check(search_edit != null, "bảng chế tạo có ô tìm kiếm")
	if search_edit != null:
		search_edit.text = "riu"
		_hud.call("_refresh_craft_list", true)
		await get_tree().process_frame
		var found_riu: int = (_hud.get("_craft_list") as VBoxContainer).get_child_count()
		_check(found_riu > 0 and found_riu < total_recipes,
			"tìm không dấu 'riu' lọc chính xác (%d/%d món)" % [found_riu, total_recipes])
		search_edit.text = ""
		_hud.call("_refresh_craft_list", true)
		await get_tree().process_frame
		_check((_hud.get("_craft_list") as VBoxContainer).get_child_count() == total_recipes,
			"xoá từ khoá khôi phục đủ %d công thức" % total_recipes)
	_hud.call("_toggle_craft")
	await get_tree().process_frame

	# Vứt đồ từ túi tạo Pickup ngoài thế giới & trừ đúng túi đồ
	GameState.add_item("wood", 3)
	var w_before := GameState.count("wood")
	var pk_before := get_tree().get_nodes_in_group("pickup").size()
	var dropped: bool = _world.call("drop_player_item", "wood", 1)
	await get_tree().process_frame
	_check(dropped and GameState.count("wood") == w_before - 1 and get_tree().get_nodes_in_group("pickup").size() > pk_before,
		"vứt đồ trừ túi và thả Pickup ngoài thế giới")

	# Chơi tiếp tự do sau khi thắng
	GameState.win()
	_hud.call("_on_continue_freeplay")
	_check(GameState.active and not GameState.has_won and GameState.freeplay_after_win and not get_tree().paused,
		"nút Tiếp tục khám phá tự do hoạt động mượt sau chiến thắng")

	# Cài đặt âm lượng nhạc nền cập nhật đúng AudioServer bus Music
	var old_mv := GameState.music_volume
	GameState.set_music_volume(60.0)
	var m_idx := AudioServer.get_bus_index("Music")
	_check(m_idx >= 0 and not AudioServer.is_bus_mute(m_idx) and absf(db_to_linear(AudioServer.get_bus_volume_db(m_idx)) - 0.60) < 0.03,
		"cài đặt âm lượng Nhạc nền cập nhật đúng bus Music")
	GameState.set_music_volume(old_mv)

	# --- 7) Nghiệm thu hệ thống Đổ bóng động & Hiệu ứng chân thật ---
	var sh_shader := load("res://shaders/sun_shadow.gdshader") as Shader
	_check(sh_shader != null, "nạp được shader đổ bóng mặt trời sun_shadow.gdshader")

	var old_t := TimeManager.time_in_day
	var old_n := TimeManager.is_night
	TimeManager.is_night = false
	TimeManager.time_in_day = 5.0
	var p_morn := TimeManager.get_sun_shadow_params()
	TimeManager.time_in_day = TimeManager.DAY_LENGTH - 8.0
	var p_dusk := TimeManager.get_sun_shadow_params()
	TimeManager.time_in_day = old_t
	TimeManager.is_night = old_n
	_check(float(p_morn["skew_x"]) < -0.3 and float(p_dusk["skew_x"]) > 0.5,
		"bóng mặt trời xoay tự nhiên từ Tây (%.2f) sang Đông (%.2f)" % [float(p_morn["skew_x"]), float(p_dusk["skew_x"])])

	var lp: Node2D = _world.local_player
	var lp_drop := lp.get_node_or_null("DropShadow") as Sprite2D
	var lp_sun := lp.get_node_or_null("SunShadow") as Sprite2D
	_check(lp_drop != null and lp_sun != null and lp_sun.visible,
		"người chơi có đủ bóng tiếp xúc DropShadow và bóng Silhouette SunShadow")

	var found_res_shadow := false
	for nd in _world.world_generation.tile_nodes.values():
		if is_instance_valid(nd) and nd is ResourceNode and nd.get_node_or_null("SunShadow") != null:
			found_res_shadow = true
			break
	_check(found_res_shadow, "cây/đá tự nhiên có bóng Silhouette SunShadow")

	GameState.toggle_low_spec()
	await get_tree().process_frame
	_check(not lp_sun.visible, "bật Máy yếu (F3) tự ẩn bóng SunShadow để giữ FPS")
	GameState.toggle_low_spec()
	await get_tree().process_frame

	# --- 8) Nghiệm thu nâng cấp Nhân vật, Động vật & Cây cối chân thực ---
	var ptex := load("res://assets/player.png") as Texture2D
	_check(ptex != null and ptex.get_width() == 384 and ptex.get_height() == 384,
		"player.png đa sắc độ đúng kích thước 384x384")
	if ptex != null:
		var pimg := ptex.get_image()
		_check(pimg != null and pimg.get_pixel(32, 54).a < 0.05,
			"player.png đã bỏ bóng xám tĩnh dưới chân (alpha=%.2f)" % (pimg.get_pixel(32, 54).a if pimg else 1.0))
	var st_tex := load("res://assets/stump.png") as Texture2D
	var br_tex := load("res://assets/boar.png") as Texture2D
	var en_tex := load("res://assets/enemy_shadow.png") as Texture2D
	_check(st_tex != null and st_tex.get_width() == 48 and st_tex.get_height() == 32 \
		and br_tex != null and br_tex.get_width() == 40 and br_tex.get_height() == 40 \
		and en_tex != null and en_tex.get_width() == 48 and en_tex.get_height() == 48,
		"stump (48x32), boar (40x40), enemy_shadow (48x48) đúng kích thước")
	var lp_spr := lp.get_node_or_null("Sprite2D") as Sprite2D
	_check(lp_spr != null and lp_spr.material is ShaderMaterial,
		"player_recolor.gdshader đa sắc độ gắn hợp lệ trên nhân vật")

	# --- 9) Nghiệm thu 34 sinh vật 4-frame sheet, chuyển động mượt & âm thanh không gian 2D ---
	var all_creatures := [
		"fowl", "goat", "sheep", "rabbit", "boar", "deer", "fox", "triceratops",
		"boss_rex", "mammoth", "polar_bear", "enemy_shadow", "pigeon", "duck",
		"mole", "tortoise", "parasaur", "raptor", "stegosaurus", "ankylosaurus",
		"pterosaur", "crocodile", "heron", "monkey", "penguin", "arctic_fox",
		"koi_fish", "sea_turtle", "crab", "glow_jelly", "plesiosaur",
		"mudskipper", "seal", "narwhal", "cave_bat",
		"cow", "horse", "panda", "peacock", "brachiosaurus", "reindeer",
		"flamingo", "otter", "dolphin"
	]
	var sheets_ok := 0
	var voices_ok := 0
	for sp_id in all_creatures:
		var single_t := load("res://assets/%s.png" % sp_id) as Texture2D
		var sheet_t := load("res://assets/%s_sheet.png" % sp_id) as Texture2D
		if single_t != null and sheet_t != null \
				and sheet_t.get_width() == single_t.get_width() * 4 \
				and sheet_t.get_height() == single_t.get_height():
			sheets_ok += 1
		var wav := ProceduralAudio.sfx_animal(sp_id)
		if wav != null and wav.data.size() > 1000:
			voices_ok += 1
	_check(sheets_ok == all_creatures.size(),
		"đủ %d/%d sprite sheet 4-frame hợp lệ cho toàn bộ động vật & quái" % [sheets_ok, all_creatures.size()])
	_check(voices_ok == all_creatures.size(),
		"đủ %d/%d giọng kêu tự nhiên cho toàn bộ sinh vật" % [voices_ok, all_creatures.size()])

	var listener := lp.get_node_or_null("AudioListener2D") as AudioListener2D
	_check(listener != null and listener.is_current(),
		"người chơi gắn AudioListener2D đang hoạt động để tính âm lượng xa/gần chính xác")

	var spatial_ok := false
	for ch in AudioManager.get_children():
		if ch is AudioStreamPlayer2D:
			var p2d := ch as AudioStreamPlayer2D
			if p2d.max_distance <= 520.0 and p2d.attenuation >= 1.3:
				spatial_ok = true
				break
	_check(spatial_ok, "AudioManager 2D pool có suy hao khoảng cách rõ rệt (gần lớn, xa nhỏ)")

	# --- 10) Nghiệm thu Cửa Hàng Súng Đạn, 5 loại súng, hiệu ứng & âm thanh súng ---
	var shop_node := get_tree().get_first_node_in_group("gun_shop")
	_check(shop_node != null, "Làng Bồ Câu có địa danh Cửa Hàng Súng Đạn (gun_shop)")

	var gun_assets_ok := true
	for gp in [
		"res://assets/gun_shop.png", "res://assets/ui_crosshair.png", "res://assets/item_coin.png",
		"res://assets/gun_pistol.png", "res://assets/gun_smg.png", "res://assets/gun_shotgun.png",
		"res://assets/gun_rifle.png", "res://assets/gun_sniper.png",
		"res://assets/item_pistol.png", "res://assets/item_smg.png", "res://assets/item_shotgun.png",
		"res://assets/item_rifle.png", "res://assets/item_sniper.png",
		"res://assets/item_ammo_pistol.png", "res://assets/item_ammo_shell.png", "res://assets/item_ammo_rifle.png",
	]:
		var gt := load(gp) as Texture2D
		if gt == null or gt.get_width() < 16 or gt.get_height() < 14:
			gun_assets_ok = false
			break
	_check(gun_assets_ok, "nạp đủ 16 sprite Cửa Hàng, 5 khẩu súng, đạn, Xu & tâm ngắm")

	var gun_sfx_ok := true
	for gid in GunDB.GUNS.keys():
		var gs1 := ProceduralAudio.sfx_gun(String(gid))
		var gs2 := ProceduralAudio.sfx_gun_reload(String(gid))
		if gs1 == null or gs1.data.size() < 2000 or gs2 == null or gs2.data.size() < 2000:
			gun_sfx_ok = false
			break
	for extra_wav in [
		ProceduralAudio.sfx_gun_dry(), ProceduralAudio.sfx_gun_pump(),
		ProceduralAudio.sfx_shell_drop(), ProceduralAudio.sfx_bullet_impact(),
		ProceduralAudio.sfx_shop_bell(), ProceduralAudio.sfx_buy(), ProceduralAudio.sfx_coin(),
	]:
		if extra_wav == null or extra_wav.data.size() < 1000:
			gun_sfx_ok = false
			break
	_check(gun_sfx_ok, "tổng hợp đủ bộ âm thanh nổ, nạp đạn, lên đạn pump, vỏ đạn & cửa hàng")

	# Kiểm tra mở Cửa Hàng, mua súng + đạn, bắn & đóng bằng ESC
	EventBus.request_open_shop.emit(shop_node)
	await get_tree().process_frame
	var shop_panel := _hud.get("_shop_panel") as Control
	var spr_rect := shop_panel.get_global_rect() if shop_panel else Rect2()
	_check(shop_panel != null and shop_panel.visible and spr_rect.position.x >= 0.0 and spr_rect.end.x <= vp.x and spr_rect.end.y <= vp.y,
		"bảng Cửa Hàng Súng Đạn mở và nằm gọn trong khung hình")

	_hud.call("_handle_pause_key")
	await get_tree().process_frame
	_check(not shop_panel.visible and not get_tree().paused,
		"phím ESC đóng Cửa Hàng Súng Đạn trước mà không tạm dừng game")

	GameState.add_item("coin", 90)
	var bought_gun := GameState.shop_buy("pistol")
	var bought_ammo := GameState.shop_buy("ammo_pistol")
	await get_tree().process_frame
	var gun_piv := lp.get_node_or_null("GunPivot") as Node2D
	_check(bought_gun and bought_ammo and GameState.equipped_gun == "pistol" and gun_piv != null and gun_piv.visible,
		"mua Súng lục M1911 + đạn bằng Xu và hiển thị súng trên tay nhân vật")

	var mag_before := GameState.gun_mag("pistol")
	lp.set("_semi_ready", true)
	lp.call("_fire_gun", "pistol")
	await get_tree().process_frame
	_check(GameState.gun_mag("pistol") == mag_before - 1,
		"bắn súng trừ đúng đạn trong băng (%d -> %d)" % [mag_before, GameState.gun_mag("pistol")])

	GameState.add_item("wood", 2)
	var c_before := GameState.count("coin")
	var sold_ok := GameState.shop_sell("wood", 2)
	_check(sold_ok and GameState.count("coin") > c_before,
		"bán nguyên liệu cho Cửa Hàng Súng Đạn nhận đúng Xu")

	# --- 11) Nghiệm thu 7 loài cây cối mới & quả Chuối rừng ---
	var flora_ok := true
	for fsc_path in [
		"res://scenes/CherryTree.tscn", "res://scenes/BirchTree.tscn",
		"res://scenes/BambooClump.tscn", "res://scenes/BananaTree.tscn",
		"res://scenes/CycadTree.tscn", "res://scenes/LotusBush.tscn",
		"res://scenes/FrostBerryBush.tscn",
	]:
		var fsc := load(fsc_path) as PackedScene
		if fsc == null:
			flora_ok = false
			break
		var inst := fsc.instantiate()
		var spr := inst.get_node_or_null("Sprite2D") as Sprite2D
		if spr == null or spr.texture == null:
			flora_ok = false
		inst.free()
	var ban_ic := load("res://assets/item_banana.png") as Texture2D
	_check(flora_ok and ban_ic != null and ban_ic.get_width() == 64 and ban_ic.get_height() == 64,
		"đủ 7 scene cây cối mới & icon Chuối rừng 64x64 nạp hợp lệ")

	# --- 12) Nghiệm thu 8 nhân vật chơi, xoá NPC trong game, Quán Ăn No Lâu & 12 loài động vật mới ---
	var chars_ok := GameState.CHARACTER_ORDER.size() == 8
	for cid: String in GameState.CHARACTER_ORDER:
		var ctex := GameState.get_character_texture(cid)
		if ctex == null or ctex.get_width() != 384 or ctex.get_height() != 384:
			chars_ok = false
			break
	_check(chars_ok, "đủ 8 sprite sheet nhân vật chơi 384x384 (gồm Trưởng Làng, Thiện Xạ, Thợ Mỏ)")

	var npcs_found := get_tree().get_nodes_in_group("village_npc").size()
	_check(npcs_found == 0, "đã xoá toàn bộ NPC trong game để chuyển sang màn chọn nhân vật (thực tế %d)" % npcs_found)

	var food_shop_node := get_tree().get_first_node_in_group("food_shop")
	_check(food_shop_node != null, "Làng Bồ Câu có địa danh Quán Ăn No Lâu (food_shop)")

	var menu_bg_tex := load("res://assets/ui_menu_bg.png") as Texture2D
	var food_shop_tex := load("res://assets/food_shop.png") as Texture2D
	_check(menu_bg_tex != null and menu_bg_tex.get_width() == 1280 and menu_bg_tex.get_height() == 720 and food_shop_tex != null,
		"nạp hợp lệ nền Menu chính HD-2D 1280x720 & sprite Quán Ăn")

	EventBus.request_open_food_shop.emit(food_shop_node)
	await get_tree().process_frame
	var fshop_panel := _hud.get("_food_shop_panel") as Control
	var fspr_rect := fshop_panel.get_global_rect() if fshop_panel else Rect2()
	_check(fshop_panel != null and fshop_panel.visible and fspr_rect.position.x >= 0.0 and fspr_rect.end.x <= vp.x and fspr_rect.end.y <= vp.y,
		"bảng Quán Ăn No Lâu mở và nằm gọn trong khung hình")

	_hud.call("_handle_pause_key")
	await get_tree().process_frame
	_check(not fshop_panel.visible and not get_tree().paused,
		"phím ESC đóng Quán Ăn trước mà không tạm dừng game")

	GameState.add_item("coin", 60)
	var bought_pho := GameState.food_shop_buy("pho_bowl")
	GameState.hunger = 40.0
	GameState.well_fed_timer = 0.0
	GameState.eat_food()
	_check(bought_pho and GameState.hunger > 40.0 and GameState.well_fed_timer >= 170.0,
		"mua & ăn Phở Bò Đặc Biệt kích hoạt hiệu ứng No lâu (%.0fs)" % GameState.well_fed_timer)

	var h_before_buff := GameState.hunger
	GameState._process(10.0)
	var drain_with_buff := h_before_buff - GameState.hunger
	GameState.well_fed_timer = 0.0
	var h_before_norm := GameState.hunger
	GameState._process(10.0)
	var drain_norm := h_before_norm - GameState.hunger
	_check(drain_norm > 0.0 and drain_with_buff < drain_norm * 0.45,
		"hiệu ứng No lâu làm giảm rõ rệt tốc độ tụt đói (%.2f vs %.2f)" % [drain_with_buff, drain_norm])

	var new_creatures_ok := true
	for nsp: String in ["dog", "cat", "buffalo", "elephant", "tiger", "bear", "ostrich", "eagle", "snow_leopard", "swan", "manta_ray", "frog"]:
		var stex := load("res://assets/%s_sheet.png" % nsp) as Texture2D
		var csfx := ProceduralAudio.sfx_animal(nsp)
		if stex == null or stex.get_width() < 64 or csfx == null or csfx.data.size() < 1000:
			new_creatures_ok = false
			break
	_check(new_creatures_ok, "đủ 12 loài động vật mới có sheet 4-frame & âm thanh tiếng kêu riêng")

	# --- 13) Nghiệm thu tay chân 2 khớp mượt, đấm liên hoàn & hiệu ứng từng vũ khí ---
	var body_only_ok := true
	for cid: String in GameState.CHARACTER_ORDER:
		var ctex := GameState.get_character_texture(cid)
		var cimg := ctex.get_image() if ctex else null
		# Frame 1 (64..127, 0..63) là thân+đầu (không tay chân): ở vùng đầu (64+32, 18) có pixel, vùng chân (64+32, 44) trong suốt
		if cimg == null or cimg.get_pixel(96, 18).a < 0.5 or cimg.get_pixel(96, 44).a > 0.05:
			body_only_ok = false
			break
	_check(body_only_ok, "cả 8 nhân vật đều có khung thân+đầu tách tay chân (Col 1) để vẽ tay chân 2 khớp")

	var lb := lp.get_node_or_null("LimbsBack")
	var lf := lp.get_node_or_null("LimbsFront")
	_check(lb != null and lf != null and lb.visible and lf.visible,
		"Player khởi tạo đầy đủ LimbsBack & LimbsFront vẽ tay chân 2 khớp")

	var fist_tex := VFX.get_punch_fist_texture()
	var punch_wav := ProceduralAudio.sfx_punch_barrage()
	var swing_wav := ProceduralAudio.sfx_weapon_swing("iron_sword")
	_check(fist_tex != null and fist_tex.get_width() == 48 and fist_tex.get_height() == 40 and punch_wav != null and punch_wav.data.size() > 1000 and swing_wav != null and swing_wav.data.size() > 1000,
		"nạp hợp lệ sprite nắm đấm 3D 48x40 & âm thanh đấm liên hoàn / vung vũ khí")

	# Chuyển sang ô tay không (slot 0 wood) và tung cú đấm liên hoàn
	GameState.select_slot(0)
	await get_tree().process_frame
	_check(String(lp.call("active_weapon_kind")) == "fist",
		"chọn ô tài nguyên (slot 1) chuyển về chế độ tay không đấm liên hoàn")
	lp.call("_play_swing", Vector2.RIGHT)
	await get_tree().process_frame
	var barrage_found := false
	for ch in lp.get_parent().get_children():
		if String(ch.name).begins_with("PunchFistBarrage_"):
			barrage_found = true
			break
	_check(barrage_found, "đấm tay không sinh ra hiệu ứng liên hoàn nắm đấm (PunchFistBarrage)")

	# Kiểm tra vung vũ khí khác (Rìu sắt & Kiếm sắt)
	GameState.add_item("iron_sword", 1)
	GameState.select_slot(ItemDB.HOTBAR.find("iron_sword"))
	await get_tree().process_frame
	_check(String(lp.call("active_weapon_kind")) == "iron_sword",
		"chọn ô Kiếm sắt kích hoạt đúng trạng thái vũ khí iron_sword")
	lp.call("_play_swing", Vector2.RIGHT)
	await get_tree().process_frame

	# --- 14) Nghiệm thu giao diện Gục chờ cứu, Gọi cứu trợ & Nút Hồi sinh ---
	var downed_panel := _hud.get("_downed_panel") as Control
	var sos_btn := _hud.get("_sos_btn") as Button
	var downed_respawn := _hud.get("_downed_respawn_btn") as Button
	var respawn_btn := _hud.get("_respawn_btn") as Button
	var rescue_banner := _hud.get("_teammate_down_banner") as Control
	_check(downed_panel != null and sos_btn != null and downed_respawn != null and respawn_btn != null and rescue_banner != null,
		"HUD có đủ bảng Chờ cứu, nút Gọi cứu trợ, banner chỉ hướng & nút Hồi sinh")

	GameState._enter_downed()
	await get_tree().process_frame
	var dp_rect := downed_panel.get_global_rect() if downed_panel else Rect2()
	_check(downed_panel.visible and dp_rect.position.x >= 0.0 and dp_rect.end.x <= vp.x and dp_rect.end.y <= vp.y,
		"bảng Chờ đồng đội cứu hiện đúng vị trí gọn trong khung hình")

	GameState.force_die_from_bleedout()
	await get_tree().process_frame
	_check(GameState.is_dead and _hud.get("_death_panel").visible,
		"hết thời gian chờ cứu chuyển sang màn Hồi sinh / Gục ngã")
	_hud.call("_on_respawn_pressed")
	await get_tree().process_frame
	_check(not GameState.is_dead and not GameState.is_downed and GameState.health >= 70.0 and not _hud.get("_death_panel").visible,
		"bấm nút Hồi sinh khi không ai cứu đưa nhân vật sống lại an toàn (+75 máu)")

	print("=== QA UI: %d PASS / %d FAIL ===" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("  PASS  ", label)
	else:
		_fail += 1
		print("  FAIL  ", label)
