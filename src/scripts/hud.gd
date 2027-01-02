extends CanvasLayer

## HUD: thanh máu / đói / ấm, hotbar, mục tiêu, thông báo,
## bảng chế tạo, màn hình mở đầu - tạm dừng - chết - chiến thắng.

const MINIMAP_SCRIPT := preload("res://scripts/minimap.gd")

const C_TEXT := Color("f2ece1")
const C_DIM := Color("b9b2a6")
const C_GOLD := Color("ffd166")
const C_BAD := Color("ff6b6b")
const C_GOOD := Color("8ee88e")
const C_PANEL := Color(0.08, 0.09, 0.11, 0.95)

const STORY_INTRO := """Bạn là người sống sót duy nhất của đoàn thám hiểm Rạng Đông.

Con tàu đắm ngoài khơi. Bạn tỉnh dậy trên một hòn đảo không có trên bất kỳ hải đồ nào — không dấu vết văn minh, không một ai trả lời.

Ba đêm nữa mới có tàu tuần tra đi ngang vùng biển này. Bạn phải sống đến lúc đó, rồi đốt một tín hiệu lửa đủ lớn để họ nhìn thấy."""

const STORY_CONTROLS := """E  —  chặt cây / đập đá / gieo hạt / thuần hoá vật      C  —  chế tạo
Q  —  ăn món no nhất                    Shift  —  chạy
Đêm xuống, hãy đứng gần lửa trại.
Dựng hàng rào, đất trồng và máng ăn để không phải đi xa kiếm ăn."""

var _root: Control
var _stats_panel: Control
var _info_panel: Control
var _hotbar_bar: Control
var _bars := {}
var _hotbar_slots := {}
var _objective_label: Label
var _zone_label: Label
var _status_label: Label
var _day_label: Label
var _clock_label: Label
var _info_details: VBoxContainer
var _info_toggle_btn: Button
var _info_expanded := false
var _toast_box: VBoxContainer
var _hint_label: Label
var _interact_label: Label
var _build_banner: Label
var _minimap: Control
var _vignette: TextureRect
var _boss_panel: PanelContainer
var _boss_bar: ProgressBar
var _boss_label: Label
var _story_panel: PanelContainer
var _story_title: Label
var _story_body: Label
var _story_tween: Tween

var _craft_panel: PanelContainer
var _craft_list: VBoxContainer
var _craft_scroll: ScrollContainer
var _craft_search: LineEdit
var _craft_affordable_btn: Button
var _craft_affordable_only := false
var _craft_tab := "all"
var _craft_tab_btns := {}
var _chat_log: VBoxContainer
var _chat_input: LineEdit
var _inv_panel: PanelContainer
var _inv_grid: GridContainer
var _inv_count_label: Label
var _inv_sort_btn: Button
var _inv_sort_by_qty := false
var _selected_inv_item := ""
var _inv_detail_icon: TextureRect
var _inv_detail_name: Label
var _inv_detail_desc: Label
var _inv_use_btn: Button
var _inv_drop1_btn: Button
var _inv_drop_all_btn: Button
var _world_map_panel: PanelContainer
var _world_map_list: VBoxContainer
var _world_map_scroll: ScrollContainer
var _world_map_canvas: Control
var _world_map_pins: Control
var _world_map_caption: Label
var _world_map_mode_btn: Button
var _world_map_list_mode := false
var _world_map_open := false
var _chest_panel: PanelContainer
var _chest_bag_grid: GridContainer
var _chest_box_grid: GridContainer
var _active_chest: Node = null
var _shop_panel: PanelContainer
var _shop_coin_label: Label
var _shop_list: VBoxContainer
var _shop_buy_tab_btn: Button
var _shop_sell_tab_btn: Button
var _shop_tab := "buy"
var _shop_open := false
var _active_shop: Node = null
var _shop_opened_player_pos := Vector2.ZERO
var _food_shop_panel: PanelContainer
var _food_shop_coin_label: Label
var _food_shop_list: VBoxContainer
var _food_shop_buy_tab_btn: Button
var _food_shop_sell_tab_btn: Button
var _food_shop_tab := "buy"
var _food_shop_open := false
var _active_food_shop: Node = null
var _well_fed_label: Label
var _coin_ammo_label: Label
var _pause_panel: Control
var _pause_net_panel: PanelContainer
var _pause_net_lbl: Label
var _pause_net_copy_btn: Button
var _low_spec_btn: Button
var _fullscreen_btn: Button
var _music_vol_label: Label
var _music_vol_slider: HSlider
var _sfx_vol_label: Label
var _sfx_vol_slider: HSlider
var _intro_panel: Control
var _death_panel: Control
var _death_stats_label: Label
var _death_warn_label: Label
var _death_retry_btn: Button
var _respawn_btn: Button
var _downed_panel: PanelContainer
var _downed_bar: ProgressBar
var _downed_timer_label: Label
var _sos_btn: Button
var _downed_respawn_btn: Button
var _sos_cooldown := 0.0
var _teammate_down_banner: PanelContainer
var _teammate_down_label: Label
var _solo_bar: PanelContainer
var _solo_score_lbl: Label
var _solo_bot_btn: Button
var _win_panel: Control
var _win_title_label: Label
var _win_body_label: Label
var _win_stats_label: Label

var _craft_open := false
var _inv_open := false
var _paused := false
var _ui_tick := 0.0


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()

	GameState.stats_changed.connect(_refresh_stats)
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.hotbar_changed.connect(_on_hotbar_changed)
	GameState.gun_changed.connect(_refresh_inventory)
	GameState.build_item_changed.connect(_refresh_build_banner)
	GameState.message_requested.connect(_show_toast)
	GameState.chat_received.connect(_on_chat_received)
	GameState.story_banner_requested.connect(_show_story_banner)
	GameState.player_died.connect(_show_death)
	GameState.player_downed_changed.connect(_on_player_downed_changed)
	GameState.player_respawned.connect(_on_player_respawned)
	GameState.solo_state_changed.connect(_refresh_solo_bar)
	GameState.game_won.connect(_show_win)
	EventBus.request_toggle_craft.connect(_toggle_craft)
	EventBus.request_toggle_pause.connect(_toggle_pause)
	EventBus.request_open_chest.connect(_open_chest)
	EventBus.request_open_shop.connect(_open_shop)
	EventBus.request_open_food_shop.connect(_open_food_shop)
	EventBus.interact_hint_changed.connect(_on_interact_hint)

	_refresh_stats()
	_refresh_inventory()
	_refresh_objective()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _chat_input and _chat_input.visible:
			if event.keycode == KEY_ESCAPE:
				_close_chat()
				get_viewport().set_input_as_handled()
			return
		if _craft_search and _craft_search.has_focus():
			if event.keycode == KEY_ESCAPE:
				_craft_search.release_focus()
				get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F11:
			GameState.toggle_fullscreen()
			_refresh_pause_settings()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("pause"):
			_handle_pause_key()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_X and _inv_open and _selected_inv_item != "":
			_drop_selected_inv_item(1)
			get_viewport().set_input_as_handled()
			return
		if (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and GameState.active and not _paused and not _craft_open and not _inv_open:
			_open_chat()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_TAB or event.keycode == KEY_I:
			_toggle_inventory()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_M and _minimap:
			_minimap.visible = not _minimap.visible
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_G and GameState.active and not _paused:
			_toggle_world_map()
		elif event.keycode == KEY_F5 and GameState.active and GameState.in_solo_arena and not _paused:
			var ws := get_tree().get_first_node_in_group("world")
			if ws and ws.has_method("request_solo_rematch"):
				ws.request_solo_rematch()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_O and GameState.active and not _paused and not _craft_open and not _inv_open:
			_toggle_info_expanded()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F3:
			GameState.toggle_low_spec()
			_refresh_low_spec_btn()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_H and GameState.is_downed and not GameState.is_dead:
			_on_sos_pressed()
			get_viewport().set_input_as_handled()


## Mất focus (Alt-Tab, bấm sang cửa sổ khác) -> tự tạm dừng. Nếu không,
## thân nhiệt vẫn tụt và đêm vẫn trôi trong lúc người chơi không nhìn màn hình.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not is_node_ready():
			return
		if not GameState.active or _paused or GameState.is_dead or GameState.has_won or GameState.is_lan_session():
			return
		if _intro_panel and _intro_panel.visible:
			return
		_toggle_pause()


func _process(delta: float) -> void:
	_ui_tick += delta
	if _ui_tick < 0.20:
		return
	_ui_tick = 0.0
	if _day_label and TimeManager.active:
		var day_txt := "NGÀY %d" % TimeManager.day
		if _day_label.text != day_txt:
			_day_label.text = day_txt
		var clk_txt := TimeManager.get_clock_text()
		if _clock_label.text != clk_txt:
			_clock_label.text = clk_txt
		_refresh_objective()
		_refresh_zone_banner()
		var night_tint := TimeManager.is_night
		_clock_label.add_theme_color_override("font_color", Color("8fa4ff") if night_tint else C_DIM)
		if _status_label:
			var tags: Array[String] = []
			if GameState.in_shelter:
				tags.append("Trong nhà ấm áp")
			if GameState.count("iron_armor") > 0:
				tags.append("Giáp sắt (-40% sát thương)")
			if GameState.in_cold_biome:
				tags.append("❄️ Tuyết rơi lạnh buốt (Kỷ Băng Hà)")
			if GameState.is_raining and not GameState.in_cold_biome:
				tags.append("Trời đang mưa (cây lớn nhanh)")
			if GameState.low_spec:
				tags.append("Chế độ Máy yếu (F3)")
			var st_txt := "  ·  ".join(tags)
			if _status_label.text != st_txt:
				_status_label.text = st_txt
			_status_label.visible = not tags.is_empty()
	_update_boss_bar()
	_update_vignette()
	_refresh_well_fed_badge()
	_update_downed_and_rescue_hud(0.20)
	if _shop_open and is_instance_valid(_active_shop):
		var w := get_tree().get_first_node_in_group("world")
		var lp: Node2D = w.get("local_player") if w else null
		if is_instance_valid(lp) and lp.global_position.distance_to((_active_shop as Node2D).global_position) > 220.0 \
				and lp.global_position.distance_to(_shop_opened_player_pos) > 32.0:
			_close_shop()
	if _food_shop_open and is_instance_valid(_active_food_shop):
		var wf := get_tree().get_first_node_in_group("world")
		var lpf: Node2D = wf.get("local_player") if wf else null
		if is_instance_valid(lpf) and lpf.global_position.distance_to((_active_food_shop as Node2D).global_position) > 220.0 \
				and lpf.global_position.distance_to(_shop_opened_player_pos) > 32.0:
			_close_food_shop()


func is_modal_open() -> bool:
	return _paused or _craft_open or _inv_open or _world_map_open or _shop_open or _food_shop_open \
		or (_chest_panel != null and _chest_panel.visible) \
		or (_intro_panel != null and _intro_panel.visible)


# --- Dựng giao diện ----------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_vignette()

	_build_stats()
	_build_info()
	_build_boss_bar()
	_build_story_banner()
	_build_minimap()
	_build_hotbar()
	_build_interact_hint()
	_build_toasts()
	_build_chat_box()
	_build_hint()
	_build_craft_panel()
	_build_inventory_panel()
	_build_world_map_panel()
	_build_chest_panel()
	_build_shop_panel()
	_build_food_shop_panel()
	_build_downed_panel()
	_build_teammate_down_banner()
	_build_solo_bar()
	_build_pause_panel()
	_build_intro_panel()
	_build_death_panel()
	_build_win_panel()


func _build_stats() -> void:
	var panel := PanelContainer.new()
	_stats_panel = panel
	panel.position = Vector2(14, 14)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.08, 0.94)
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(1)
	sb.border_color = Color(0, 0, 0, 0.7)
	sb.content_margin_left = 12
	sb.content_margin_right = 14
	sb.content_margin_top = 11
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	_bars["health"] = _make_bar(box, "MÁU", Color("d84a4a"))
	_bars["hunger"] = _make_bar(box, "ĐÓI", Color("e0913c"))
	_well_fed_label = _label("", 11, C_GOOD)
	_well_fed_label.add_theme_constant_override("outline_size", 3)
	_well_fed_label.visible = false
	box.add_child(_well_fed_label)
	_bars["warmth"] = _make_bar(box, "ẤM", Color("ffb347"))
	_coin_ammo_label = _label("🪙 0 Xu", 12, C_GOLD)
	_coin_ammo_label.add_theme_constant_override("outline_size", 3)
	box.add_child(_coin_ammo_label)


func _make_bar(parent: Control, title: String, color: Color) -> ProgressBar:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)

	var label := _label(title, 13, C_TEXT)
	label.add_theme_constant_override("outline_size", 3)
	row.add_child(label)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(210, 16)
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	bg.set_border_width_all(1)
	bg.border_color = Color(0, 0, 0, 0.8)
	bar.add_theme_stylebox_override("background", bg)

	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)

	row.add_child(bar)
	return bar


func _build_vignette() -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.85)])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)

	_vignette = TextureRect.new()
	_vignette.name = "DangerVignette"
	_vignette.texture = tex
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.modulate = Color(1, 1, 1, 0.0)
	_root.add_child(_vignette)


func _update_vignette() -> void:
	if not _vignette:
		return
	if not GameState.active or GameState.is_dead or GameState.has_won:
		_vignette.modulate.a = 0.0
		return
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	if GameState.health < 28.0:
		var sev := clampf(1.0 - GameState.health / 28.0, 0.25, 1.0)
		_vignette.modulate = Color(0.9, 0.14, 0.14, (0.28 + 0.24 * pulse) * sev)
	elif GameState.warmth < 25.0:
		var sev := clampf(1.0 - GameState.warmth / 25.0, 0.25, 1.0)
		_vignette.modulate = Color(0.28, 0.68, 0.98, (0.24 + 0.20 * pulse) * sev)
	elif GameState.in_cold_biome:
		_vignette.modulate = Color(0.58, 0.86, 1.0, 0.13 + 0.04 * pulse)
	else:
		_vignette.modulate.a = lerpf(_vignette.modulate.a, 0.0, 0.15)


func _build_info() -> void:
	var panel := PanelContainer.new()
	_info_panel = panel
	# B2: Banner thu gọn mặc định 1 dòng (rộng <= 40% màn hình 1280, cách mép trên 8px, cao <= 48px)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -228
	panel.offset_right = 228
	panel.offset_top = 8
	panel.custom_minimum_size = Vector2(456, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_toggle_info_expanded()
	)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.08, 0.80)
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.55, 0.45, 0.28, 0.55)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 7)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top_row)

	_day_label = _label("NGÀY 1", 14, C_GOLD)
	_day_label.add_theme_constant_override("outline_size", 4)
	_day_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	top_row.add_child(_day_label)

	top_row.add_child(_label("·", 13, C_DIM))

	_clock_label = _label("06:00", 13, C_DIM)
	_clock_label.add_theme_constant_override("outline_size", 4)
	_clock_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	top_row.add_child(_clock_label)

	top_row.add_child(_label("·", 13, C_DIM))

	_zone_label = _label("📍 Làng Bồ Câu", 13, Color("8ee88e"))
	_zone_label.add_theme_constant_override("outline_size", 4)
	_zone_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	top_row.add_child(_zone_label)

	_info_toggle_btn = Button.new()
	_info_toggle_btn.text = "▸ Mục tiêu"
	_info_toggle_btn.flat = true
	_info_toggle_btn.focus_mode = Control.FOCUS_NONE
	_info_toggle_btn.custom_minimum_size = Vector2(0, 22)
	_info_toggle_btn.add_theme_font_size_override("font_size", 12)
	_info_toggle_btn.add_theme_color_override("font_color", C_GOLD)
	_info_toggle_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_info_toggle_btn.pressed.connect(_toggle_info_expanded)
	top_row.add_child(_info_toggle_btn)

	_info_details = VBoxContainer.new()
	_info_details.alignment = BoxContainer.ALIGNMENT_CENTER
	_info_details.add_theme_constant_override("separation", 3)
	_info_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_details.visible = false
	box.add_child(_info_details)

	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_details.add_child(sep)

	_objective_label = _label("", 14, C_TEXT)
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_constant_override("outline_size", 4)
	_objective_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_objective_label.custom_minimum_size = Vector2(432, 0)
	_info_details.add_child(_objective_label)

	_status_label = _label("", 12, Color("8ce0ff"))
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_constant_override("outline_size", 4)
	_status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_status_label.visible = false
	_info_details.add_child(_status_label)


func _toggle_info_expanded() -> void:
	_info_expanded = not _info_expanded
	if _info_details:
		_info_details.visible = _info_expanded
	if _info_toggle_btn:
		_info_toggle_btn.text = "▾ Thu gọn" if _info_expanded else "▸ Mục tiêu"
	if _boss_panel:
		_boss_panel.position.y = 128.0 if _info_expanded else 54.0


func _build_boss_bar() -> void:
	_boss_panel = PanelContainer.new()
	_boss_panel.name = "BossHealthPanel"
	_boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.position = Vector2(-210, 54)
	_boss_panel.custom_minimum_size = Vector2(420, 0)
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.04, 0.05, 0.92)
	sb.set_corner_radius_all(7)
	sb.set_border_width_all(2)
	sb.border_color = Color("ffd166")
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	_boss_panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(_boss_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_child(vbox)

	_boss_label = _label("CHÚA TỂ T-REX", 13, C_GOLD)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_constant_override("outline_size", 4)
	vbox.add_child(_boss_label)

	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(396, 14)
	_boss_bar.max_value = 150.0
	_boss_bar.value = 150.0
	_boss_bar.show_percentage = false
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.02, 0.02, 0.85)
	bg.set_corner_radius_all(4)
	_boss_bar.add_theme_stylebox_override("background", bg)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("e63946")
	fill.set_corner_radius_all(4)
	_boss_bar.add_theme_stylebox_override("fill", fill)
	vbox.add_child(_boss_bar)


func _build_story_banner() -> void:
	_story_panel = PanelContainer.new()
	_story_panel.name = "StoryBanner"
	_story_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_story_panel.position = Vector2(-280, 152)
	_story_panel.custom_minimum_size = Vector2(560, 0)
	_story_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_panel.visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.11, 0.94)
	sb.set_corner_radius_all(9)
	sb.set_border_width_all(2)
	sb.border_color = Color("ffd166")
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	_story_panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(_story_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_panel.add_child(vbox)

	_story_title = _label("", 15, C_GOLD)
	_story_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_story_title)

	_story_body = _label("", 14, C_TEXT)
	_story_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_body.custom_minimum_size = Vector2(520, 0)
	vbox.add_child(_story_body)


func _show_story_banner(title: String, body: String) -> void:
	if not _story_panel:
		return
	if _story_tween and _story_tween.is_valid():
		_story_tween.kill()
	_story_title.text = title
	_story_body.text = body
	_story_panel.visible = true
	_story_panel.modulate.a = 0.0
	_story_tween = create_tween()
	_story_tween.tween_property(_story_panel, "modulate:a", 1.0, 0.35)
	_story_tween.tween_interval(6.5)
	_story_tween.tween_property(_story_panel, "modulate:a", 0.0, 0.8)
	_story_tween.tween_callback(func() -> void: _story_panel.visible = false)


func _update_boss_bar() -> void:
	if not _boss_panel:
		return
	var boss := get_tree().get_first_node_in_group("boss")
	if is_instance_valid(boss) and boss.has_method("is_dead") and not boss.is_dead():
		var cur_hp := float(boss.get("hp"))
		var max_hp := maxf(1.0, float(boss.get("max_hp")))
		_boss_bar.max_value = max_hp
		_boss_bar.value = clampf(cur_hp, 0.0, max_hp)
		_boss_label.text = "CHÚA TỂ T-REX  —  %d / %d MÁU" % [int(ceil(cur_hp)), int(max_hp)]
		_boss_panel.visible = true
	else:
		_boss_panel.visible = false


func _build_hotbar() -> void:
	# tự canh giữa theo số ô -> thêm/bớt vật phẩm không phải sửa offset tay
	var bar := HBoxContainer.new()
	_hotbar_bar = bar
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -90
	bar.offset_bottom = -90 + 54
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 4)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)

	for i in ItemDB.HOTBAR.size():
		var id: String = ItemDB.HOTBAR[i]
		var slot := _make_slot(id, i)
		bar.add_child(slot)
		_hotbar_slots[id] = slot


func _make_slot(id: String, idx: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(52, 52)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.tooltip_text = ItemDB.item_name(id)
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			GameState.select_slot(idx)
	)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.10, 0.90)
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(2)
	sb.border_color = Color(0, 0, 0, 0.65)
	panel.add_theme_stylebox_override("panel", sb)

	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(holder)

	var icon := TextureRect.new()
	icon.texture = ItemDB.item_icon(id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 6
	icon.offset_top = 6
	icon.offset_right = -6
	icon.offset_bottom = -12
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(icon)

	var count := _label("0", 12, C_TEXT)
	count.name = "Count"
	count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	count.position = Vector2(-20, -18)
	count.add_theme_constant_override("outline_size", 4)
	holder.add_child(count)

	return panel


func _build_interact_hint() -> void:
	_interact_label = _label("", 16, C_GOLD)
	_interact_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_label.position = Vector2(-320, -152)
	_interact_label.custom_minimum_size = Vector2(640, 0)
	_interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_label.add_theme_constant_override("outline_size", 6)
	_interact_label.visible = false
	_root.add_child(_interact_label)


func _build_toasts() -> void:
	# neo dưới bảng chỉ số, phát triển xuống dưới -> không bao giờ đè lên hotbar
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_toast_box.position = Vector2(18, 192)
	_toast_box.add_theme_constant_override("separation", 4)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toast_box)


func _build_minimap() -> void:
	_minimap = MINIMAP_SCRIPT.new()
	_minimap.name = "Minimap"
	_minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_minimap.position = Vector2(-150, 14)
	_root.add_child(_minimap)


func _build_chat_box() -> void:
	var wrap := VBoxContainer.new()
	wrap.name = "ChatBox"
	wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	wrap.position = Vector2(16, -245)
	wrap.custom_minimum_size = Vector2(330, 140)
	wrap.alignment = BoxContainer.ALIGNMENT_END
	wrap.add_theme_constant_override("separation", 4)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)

	_chat_log = VBoxContainer.new()
	_chat_log.add_theme_constant_override("separation", 3)
	_chat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(_chat_log)

	_chat_input = LineEdit.new()
	_chat_input.name = "ChatInput"
	_chat_input.placeholder_text = "Nhắn cho đồng đội... (Enter gửi, Esc đóng)"
	_chat_input.max_length = 120
	_chat_input.custom_minimum_size = Vector2(330, 32)
	_chat_input.add_theme_font_size_override("font_size", 14)
	_chat_input.visible = false
	_chat_input.text_submitted.connect(_on_chat_submitted)
	wrap.add_child(_chat_input)


func _open_chat() -> void:
	if not _chat_input:
		return
	_chat_input.visible = true
	_chat_input.text = ""
	_chat_input.grab_focus()


func _close_chat() -> void:
	if not _chat_input:
		return
	_chat_input.visible = false
	_chat_input.release_focus()


func _on_chat_submitted(text: String) -> void:
	var msg := text.strip_edges()
	_close_chat()
	if msg == "":
		return
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("send_chat_message"):
		world.send_chat_message(msg)
	else:
		_on_chat_received(GameState.player_name, msg)


func _on_chat_received(sender: String, text: String) -> void:
	if not _chat_log:
		return
	var lbl := _label("[%s]: %s" % [sender, text], 14, Color("f5f0e4"))
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(320, 0)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_chat_log.add_child(lbl)

	while _chat_log.get_child_count() > 6:
		var old := _chat_log.get_child(0)
		_chat_log.remove_child(old)
		old.queue_free()

	var tw := create_tween()
	tw.tween_interval(10.0)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.8)
	tw.tween_callback(lbl.queue_free)


func _build_hint() -> void:
	_hint_label = _label("E đánh·phá  ·  Chuột phải đặt khối  ·  B đổi khối xây  ·  G bản đồ  ·  Tab túi  ·  C chế tạo  ·  ESC tạm dừng", 15, C_TEXT)
	_hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_label.position = Vector2(-460, -34)
	_hint_label.custom_minimum_size = Vector2(920, 0)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_constant_override("outline_size", 5)
	_hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_root.add_child(_hint_label)

	_build_banner = _label("", 14, C_GOLD)
	_build_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_build_banner.position = Vector2(-360, -134)
	_build_banner.custom_minimum_size = Vector2(720, 0)
	_build_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_build_banner.add_theme_constant_override("outline_size", 5)
	_build_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_build_banner.visible = false
	_root.add_child(_build_banner)


# --- Cập nhật trạng thái -----------------------------------------------------

func _refresh_stats() -> void:
	if _bars.is_empty():
		return
	_set_bar("health", GameState.health, GameState.MAX_HEALTH)
	_set_bar("hunger", GameState.hunger, GameState.MAX_HUNGER)
	_set_bar("warmth", GameState.warmth, GameState.MAX_WARMTH)
	_refresh_well_fed_badge()


func _refresh_well_fed_badge() -> void:
	if not _well_fed_label:
		return
	if GameState.well_fed_timer > 0.5:
		var total_s := int(ceilf(GameState.well_fed_timer))
		var mins := total_s / 60
		var secs := total_s % 60
		_well_fed_label.text = "🍲 No lâu: %02d:%02d (-68%% đói)" % [mins, secs]
		_well_fed_label.visible = true
	else:
		_well_fed_label.visible = false


func _set_bar(key: String, value: float, max_value: float) -> void:
	var bar: ProgressBar = _bars.get(key)
	if bar:
		bar.max_value = max_value
		bar.value = value
		var ratio := clampf(value / maxf(1.0, max_value), 0.0, 1.0)
		# B1: thanh ẤM đổi màu theo thang nhiệt (đầy cam ấm #ffb347 -> vơi đỏ #ff5a3c)
		if key == "warmth":
			var fill_sb := bar.get_theme_stylebox("fill") as StyleBoxFlat
			if fill_sb:
				fill_sb.bg_color = Color("ff5a3c").lerp(Color("ffb347"), ratio)
		# nhấp nháy khi nguy hiểm
		var critical := ratio < 0.25
		bar.modulate.a = 0.55 if (critical and fmod(Time.get_ticks_msec() / 400.0, 2.0) < 1.0) else 1.0


func _on_hotbar_changed(_idx: int) -> void:
	_refresh_inventory()


func _refresh_inventory() -> void:
	for i in ItemDB.HOTBAR.size():
		var id: String = ItemDB.HOTBAR[i]
		var panel: PanelContainer = _hotbar_slots.get(id)
		if panel == null:
			continue
		var holder := panel.get_child(0)
		var count_label: Label = holder.get_node("Count")
		var is_sel := (i == GameState.selected_slot)
		if id == "gun":
			GameState.ensure_equipped_gun()
			var eq := GameState.equipped_gun
			var icon_rect := holder.get_child(0) as TextureRect
			if icon_rect:
				icon_rect.texture = ItemDB.item_icon(eq if eq != "" else "pistol")
			if eq != "" and GunDB.GUNS.has(eq):
				var ammo_id := String(GunDB.GUNS[eq]["ammo"])
				count_label.text = "NẠP" if GameState.gun_reloading else ("%d/%d" % [GameState.gun_mag(eq), GameState.count(ammo_id)])
				panel.tooltip_text = "%s (V đổi súng · T nạp đạn)" % ItemDB.item_name(eq)
				panel.modulate = Color.WHITE
			else:
				count_label.text = ""
				panel.tooltip_text = "Súng (mua tại Cửa Hàng Súng Đạn Làng Bồ Câu)"
				panel.modulate = Color.WHITE if is_sel else Color(1, 1, 1, 0.45)
		else:
			var n := GameState.count(id)
			count_label.text = str(n) if n > 0 else ""
			panel.modulate = Color.WHITE if (n > 0 or is_sel) else Color(1, 1, 1, 0.45)
		var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.border_color = C_GOLD if is_sel else Color(0, 0, 0, 0.65)
			sb.set_border_width_all(3 if is_sel else 2)
	_refresh_coin_ammo_hud()
	if _craft_open:
		_refresh_craft_list()
	if _inv_open:
		_refresh_inventory_panel()
	if _chest_panel and _chest_panel.visible:
		_refresh_chest_panel()
	if _shop_open:
		_refresh_shop_panel()
	if _food_shop_open:
		_refresh_food_shop_panel()
	_refresh_build_banner(GameState.build_item)


func _refresh_coin_ammo_hud() -> void:
	if not _coin_ammo_label:
		return
	var coins := GameState.count("coin")
	var sel := GameState.selected_item()
	if GunDB.is_gun(sel) and GameState.count(sel) > 0:
		var ammo_id := String(GunDB.GUNS[sel]["ammo"])
		var st := "ĐANG NẠP..." if GameState.gun_reloading else ("%d/%d" % [GameState.gun_mag(sel), GameState.count(ammo_id)])
		_coin_ammo_label.text = "🪙 %d Xu  ·  🔫 %s (%s)" % [coins, ItemDB.item_name(sel), st]
	else:
		_coin_ammo_label.text = "🪙 %d Xu" % coins


func _refresh_build_banner(_id: String) -> void:
	if not _build_banner:
		return
	if not GameState.in_build_mode():
		_build_banner.visible = false
		return
	var item_id := GameState.build_item if GameState.build_item != "" else GameState.selected_item()
	var n := GameState.count(item_id)
	_build_banner.visible = true
	if n > 0:
		_build_banner.text = "ĐANG XÂY: %s (còn %d)  ·  Chuột phải: Đặt  ·  Chuột trái: Phá  ·  Esc: Thoát" % [
			ItemDB.item_name(item_id), n
		]
	else:
		_build_banner.text = "ĐANG XÂY: %s (hết)  ·  Chuột trái: Phá khối để lấy lại  ·  C: Chế thêm  ·  Esc: Thoát" % [
			ItemDB.item_name(item_id)
		]


func _refresh_objective() -> void:
	if _objective_label:
		var obj := GameState.get_objective()
		if _objective_label.text != obj:
			_objective_label.text = obj
		if _info_panel:
			_info_panel.tooltip_text = obj


func _refresh_zone_banner() -> void:
	if not _zone_label:
		return
	var world := get_tree().get_first_node_in_group("world")
	if world == null:
		return
	# đọc qua Variant trước: nếu người chơi đã bị giải phóng (host thoát) thì
	# gán thẳng vào Node2D sẽ lỗi "assign invalid previously freed instance"
	var raw_p: Variant = world.get("local_player")
	if not is_instance_valid(raw_p):
		return
	var p: Node2D = raw_p
	var zid := ZoneDB.zone_at_world_pos(p.global_position)
	var cfg: Dictionary = ZoneDB.ZONES.get(zid, ZoneDB.ZONES["pigeon_village"])
	var txt := "📍 %s [G]" % String(cfg.get("short", ZoneDB.zone_name(zid)))
	if GameState.is_lan_session():
		txt += " · 🌐 %d người" % NetworkManager.get_connected_player_count()
	if _zone_label.text != txt:
		_zone_label.text = txt
		_zone_label.add_theme_color_override("font_color", ZoneDB.zone_color(zid))


const WORLD_MAP_PINS := {
	"pigeon_village": Vector2(280, 200),
	"forest_map": Vector2(108, 88),
	"mine_map": Vector2(280, 66),
	"dino_map": Vector2(452, 88),
	"ruins_map": Vector2(474, 212),
	"mangrove_map": Vector2(122, 314),
	"ice_age_map": Vector2(434, 318),
}


func _build_world_map_panel() -> void:
	_world_map_panel = PanelContainer.new()
	_world_map_panel.name = "WorldMapPanel"
	_world_map_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_world_map_panel.position = Vector2(-298, -276)
	_world_map_panel.custom_minimum_size = Vector2(596, 552)
	_world_map_panel.add_theme_stylebox_override("panel", _panel_style())
	_world_map_panel.visible = false
	_root.add_child(_world_map_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_world_map_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vbox.add_child(hdr)

	var title := _label("BẢN ĐỒ 7 VÙNG ĐẤT (DỊCH CHUYỂN NHANH)", 17, C_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_child(title)

	_world_map_mode_btn = Button.new()
	_world_map_mode_btn.text = "📋 Danh sách"
	_world_map_mode_btn.custom_minimum_size = Vector2(116, 28)
	_world_map_mode_btn.add_theme_font_size_override("font_size", 12)
	_world_map_mode_btn.pressed.connect(func() -> void:
		_world_map_list_mode = not _world_map_list_mode
		_apply_world_map_mode()
	)
	hdr.add_child(_world_map_mode_btn)

	# B6: Hải đồ hình ảnh 560x400 với 7 ghim đảo bấm được trực tiếp
	_world_map_canvas = Control.new()
	_world_map_canvas.custom_minimum_size = Vector2(560, 400)
	_world_map_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(_world_map_canvas)

	var map_tex := TextureRect.new()
	map_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/ui_world_map.png"):
		map_tex.texture = load("res://assets/ui_world_map.png") as Texture2D
	_world_map_canvas.add_child(map_tex)

	_world_map_pins = Control.new()
	_world_map_pins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world_map_pins.mouse_filter = Control.MOUSE_FILTER_PASS
	_world_map_canvas.add_child(_world_map_pins)

	_world_map_scroll = ScrollContainer.new()
	_world_map_scroll.custom_minimum_size = Vector2(560, 400)
	_world_map_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_world_map_scroll.visible = false
	vbox.add_child(_world_map_scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 10)
	_world_map_scroll.add_child(margin)

	_world_map_list = VBoxContainer.new()
	_world_map_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_map_list.add_theme_constant_override("separation", 8)
	margin.add_child(_world_map_list)

	_world_map_caption = _label("Bấm trực tiếp vào hòn đảo để dịch chuyển nhanh.", 12, C_DIM)
	_world_map_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_map_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_world_map_caption.custom_minimum_size = Vector2(552, 28)
	vbox.add_child(_world_map_caption)

	var solo_btn := Button.new()
	solo_btn.text = "⚔ Vào Phòng Đấu Solo 1v1 (5 Mạng · Súng & Búa · Có chỗ núp)"
	solo_btn.custom_minimum_size = Vector2(0, 36)
	solo_btn.add_theme_font_size_override("font_size", 13)
	solo_btn.add_theme_color_override("font_color", Color("ffd166"))
	solo_btn.pressed.connect(func() -> void:
		var w := get_tree().get_first_node_in_group("world")
		if w and w.has_method("enter_solo_arena"):
			w.enter_solo_arena()
		_world_map_open = false
		_world_map_panel.visible = false
	)
	vbox.add_child(solo_btn)

	var close_btn := Button.new()
	close_btn.text = "Đóng (G)"
	close_btn.custom_minimum_size = Vector2(0, 34)
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.pressed.connect(_toggle_world_map)
	vbox.add_child(close_btn)


func _apply_world_map_mode() -> void:
	if _world_map_canvas:
		_world_map_canvas.visible = not _world_map_list_mode
	if _world_map_scroll:
		_world_map_scroll.visible = _world_map_list_mode
	if _world_map_mode_btn:
		_world_map_mode_btn.text = "🗺 Hải đồ" if _world_map_list_mode else "📋 Danh sách"


func _toggle_world_map() -> void:
	if not _world_map_panel:
		return
	_world_map_open = not _world_map_open
	_world_map_panel.visible = _world_map_open
	if _world_map_open:
		_craft_panel.visible = false
		_craft_open = false
		_inv_panel.visible = false
		_inv_open = false
		_refresh_world_map_list()


func _refresh_world_map_list() -> void:
	if not _world_map_list:
		return
	for ch in _world_map_list.get_children():
		_world_map_list.remove_child(ch)
		ch.queue_free()
	if _world_map_pins:
		for ch in _world_map_pins.get_children():
			_world_map_pins.remove_child(ch)
			ch.queue_free()

	var world := get_tree().get_first_node_in_group("world")
	var raw_p: Variant = world.get("local_player") if world else null
	var p: Node2D = raw_p if is_instance_valid(raw_p) else null
	var cur_zid := ZoneDB.zone_at_world_pos(p.global_position) if p != null else "pigeon_village"
	if _world_map_caption:
		var ccfg: Dictionary = ZoneDB.ZONES.get(cur_zid, ZoneDB.ZONES["pigeon_village"])
		_world_map_caption.text = "Đang ở: %s — %s" % [String(ccfg["name"]), String(ccfg["desc"])]
	_apply_world_map_mode()

	for zid in ZoneDB.ZONE_ORDER:
		var cfg: Dictionary = ZoneDB.ZONES[zid]
		# Ghim bấm trực tiếp trên Hải đồ 560x400
		if _world_map_pins and WORLD_MAP_PINS.has(zid):
			var pin_pos: Vector2 = WORLD_MAP_PINS[zid]
			var pbtn := Button.new()
			pbtn.text = ("★ " if zid == cur_zid else "📍 ") + String(cfg["short"])
			pbtn.custom_minimum_size = Vector2(118, 26)
			pbtn.position = pin_pos - Vector2(59, 13)
			pbtn.add_theme_font_size_override("font_size", 11)
			pbtn.add_theme_color_override("font_color", C_GOLD if zid == cur_zid else ZoneDB.zone_color(zid))
			var psb := StyleBoxFlat.new()
			psb.bg_color = Color(0.08, 0.11, 0.16, 0.92)
			psb.set_corner_radius_all(6)
			psb.set_border_width_all(2 if zid == cur_zid else 1)
			psb.border_color = C_GOLD if zid == cur_zid else ZoneDB.zone_color(zid)
			pbtn.add_theme_stylebox_override("normal", psb)
			pbtn.add_theme_stylebox_override("hover", psb)
			pbtn.mouse_entered.connect(func() -> void:
				if _world_map_caption:
					_world_map_caption.text = "%s — %s" % [String(cfg["name"]), String(cfg["desc"])]
			)
			pbtn.pressed.connect(func() -> void:
				if zid != cur_zid and world and is_instance_valid(p) and world.has_method("teleport_player_to_zone"):
					world.teleport_player_to_zone(p, zid)
				_world_map_open = false
				_world_map_panel.visible = false
			)
			_world_map_pins.add_child(pbtn)
		var row_card := PanelContainer.new()
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.12, 0.16, 0.20, 0.92) if zid == cur_zid else Color(0.08, 0.10, 0.13, 0.88)
		rsb.set_corner_radius_all(7)
		rsb.set_border_width_all(2 if zid == cur_zid else 1)
		rsb.border_color = ZoneDB.zone_color(zid) if zid == cur_zid else Color(0.30, 0.34, 0.40, 0.7)
		rsb.content_margin_left = 12
		rsb.content_margin_right = 12
		rsb.content_margin_top = 8
		rsb.content_margin_bottom = 8
		row_card.add_theme_stylebox_override("panel", rsb)
		_world_map_list.add_child(row_card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row_card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var ztitle := _label(String(cfg["name"]), 16, ZoneDB.zone_color(zid))
		info.add_child(ztitle)

		var zdesc := _label(String(cfg["desc"]), 13, Color("d2cbc0"))
		zdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(zdesc)

		var go_btn := Button.new()
		go_btn.text = "Đang ở đây" if zid == cur_zid else "Đi tới"
		go_btn.disabled = (zid == cur_zid)
		go_btn.custom_minimum_size = Vector2(96, 36)
		go_btn.add_theme_font_size_override("font_size", 14)
		if zid != cur_zid:
			go_btn.add_theme_color_override("font_color", C_GOOD)
		go_btn.pressed.connect(func() -> void:
			if world and is_instance_valid(p) and world.has_method("teleport_player_to_zone"):
				world.teleport_player_to_zone(p, zid)
			_world_map_open = false
			_world_map_panel.visible = false
		)
		row.add_child(go_btn)


func _on_interact_hint(text: String) -> void:
	if not _interact_label:
		return
	_interact_label.text = text
	_interact_label.visible = text != ""


func _show_toast(text: String, color: Color = C_TEXT) -> void:
	if _toast_box == null:
		return

	# Chống trùng: cùng một thông báo lặp lại liên tiếp (vd. gieo 5 hạt) chỉ
	# hiện một dòng và được làm mới thời gian, thay vì xếp 5 dòng giống hệt.
	for child in _toast_box.get_children():
		if child is Label and (child as Label).text == text:
			var old_tw = child.get_meta("fade", null)
			if old_tw is Tween and old_tw.is_valid():
				old_tw.kill()
			child.modulate.a = 1.0
			child.add_theme_color_override("font_color", color)
			_start_toast_fade(child)
			return

	var label := _label(text, 15, color)
	label.add_theme_constant_override("outline_size", 5)
	_toast_box.add_child(label)

	while _toast_box.get_child_count() > 5:
		var oldest := _toast_box.get_child(0)
		_toast_box.remove_child(oldest)
		oldest.queue_free()

	_start_toast_fade(label)


func _start_toast_fade(label: Label) -> void:
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(label, "modulate:a", 0.0, 0.6)
	tw.tween_callback(label.queue_free)
	label.set_meta("fade", tw)


# --- Bảng chế tạo ------------------------------------------------------------

func _build_craft_panel() -> void:
	_craft_panel = PanelContainer.new()
	# Ghim bằng offset thay vì position: hàng 5 tab cần ~446px nên panel phình
	# lên 481px, đặt bằng position = -464 làm mép phải tràn ra ngoài màn hình
	# 17px và cắt mất viền. Giữ đúng 14px cách mép phải ở mọi độ phân giải.
	_craft_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_craft_panel.custom_minimum_size = Vector2(492, 0)
	_craft_panel.offset_left = -506
	_craft_panel.offset_right = -14
	# Hạ panel xuống dưới banner mục tiêu: banner nằm ở đỉnh giữa màn hình,
	# đặt panel cao 510px quanh tâm thì nó đè mất nửa phải banner.
	_craft_panel.offset_top = -210
	_craft_panel.offset_bottom = 252
	_craft_panel.add_theme_stylebox_override("panel", _panel_style())
	_craft_panel.visible = false
	_root.add_child(_craft_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_craft_panel.add_child(vbox)

	var title := _label("CHẾ TẠO", 23, C_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	# 5 tab phân loại gọn để không phải cuộn quá dài
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	vbox.add_child(tab_row)
	var tabs := [
		["all", "Tất cả"],
		["gear", "Công cụ"],
		["build", "Xây nhà"],
		["farm", "Nông trại"],
		["cook", "Nấu ăn"],
	]
	for t in tabs:
		var tid := String(t[0])
		var tb := Button.new()
		tb.text = String(t[1])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 30)
		tb.add_theme_font_size_override("font_size", 13)
		tb.pressed.connect(func() -> void:
			set_craft_tab(tid)
		)
		tab_row.add_child(tb)
		_craft_tab_btns[tid] = tb
	_refresh_craft_tab_styles()

	# Hàng lọc nhanh: ô tìm kiếm không dấu + nút lọc chỉ hiện món đủ nguyên liệu
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	vbox.add_child(filter_row)

	_craft_search = LineEdit.new()
	_craft_search.name = "CraftSearchEdit"
	_craft_search.placeholder_text = "Tìm món (vd: riu, giap, ca)..."
	_craft_search.clear_button_enabled = true
	_craft_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft_search.custom_minimum_size = Vector2(0, 30)
	_craft_search.add_theme_font_size_override("font_size", 13)
	_craft_search.text_changed.connect(func(_t: String) -> void:
		_refresh_craft_list(true)
	)
	filter_row.add_child(_craft_search)

	_craft_affordable_btn = Button.new()
	_craft_affordable_btn.name = "CraftAffordableBtn"
	_craft_affordable_btn.text = "Đủ NL"
	_craft_affordable_btn.custom_minimum_size = Vector2(74, 30)
	_craft_affordable_btn.add_theme_font_size_override("font_size", 13)
	_craft_affordable_btn.tooltip_text = "Chỉ hiện các món hiện đang đủ nguyên liệu để chế ngay"
	_craft_affordable_btn.pressed.connect(func() -> void:
		_craft_affordable_only = not _craft_affordable_only
		_refresh_craft_filter_btn()
		_refresh_craft_list(true)
	)
	filter_row.add_child(_craft_affordable_btn)
	_refresh_craft_filter_btn()

	# danh sách dài hơn bảng -> cho cuộn để không tràn màn hình
	var scroll := ScrollContainer.new()
	_craft_scroll = scroll
	scroll.custom_minimum_size = Vector2(408, 286)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 14)
	scroll.add_child(margin)

	_craft_list = VBoxContainer.new()
	_craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft_list.add_theme_constant_override("separation", 8)
	margin.add_child(_craft_list)

	var close := Button.new()
	close.text = "Đóng (C)"
	close.custom_minimum_size = Vector2(0, 38)
	close.add_theme_font_size_override("font_size", 16)
	close.pressed.connect(_toggle_craft)
	vbox.add_child(close)


func set_craft_tab(tab_id: String) -> void:
	_craft_tab = tab_id
	_refresh_craft_tab_styles()
	_refresh_craft_list(true)


func _refresh_craft_tab_styles() -> void:
	for tid in _craft_tab_btns.keys():
		var btn := _craft_tab_btns[tid] as Button
		if not btn:
			continue
		var active := (String(tid) == _craft_tab)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.24, 0.20, 0.10, 0.96) if active else Color(0.11, 0.13, 0.16, 0.90)
		sb.set_corner_radius_all(5)
		sb.set_border_width_all(2 if active else 1)
		sb.border_color = C_GOLD if active else Color(0.32, 0.35, 0.40, 0.7)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_color_override("font_color", C_GOLD if active else C_DIM)


func _refresh_craft_filter_btn() -> void:
	if not _craft_affordable_btn:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.28, 0.16, 0.96) if _craft_affordable_only else Color(0.11, 0.13, 0.16, 0.90)
	sb.set_corner_radius_all(5)
	sb.set_border_width_all(2 if _craft_affordable_only else 1)
	sb.border_color = C_GOOD if _craft_affordable_only else Color(0.32, 0.35, 0.40, 0.7)
	_craft_affordable_btn.add_theme_stylebox_override("normal", sb)
	_craft_affordable_btn.add_theme_stylebox_override("hover", sb)
	_craft_affordable_btn.add_theme_color_override("font_color", C_GOOD if _craft_affordable_only else C_DIM)


static func _strip_vi_accents(raw: String) -> String:
	var s := raw.to_lower()
	var groups := [
		["a", "àáạảãâầấậẩẫăằắặẳẵ"],
		["e", "èéẹẻẽêềếệểễ"],
		["i", "ìíịỉĩ"],
		["o", "òóọỏõôồốộổỗơờớợởỡ"],
		["u", "ùúụủũưừứựửữ"],
		["y", "ỳýỵỷỹ"],
		["d", "đ"],
	]
	for g in groups:
		var rep: String = g[0]
		var chars: String = g[1]
		for i in chars.length():
			s = s.replace(chars.substr(i, 1), rep)
	return s


func _recipe_matches_tab(id: String) -> bool:
	var recipe: Dictionary = ItemDB.RECIPES.get(id, {})
	if _craft_tab != "all":
		if bool(recipe.get("requires_fire", false)):
			if _craft_tab != "cook":
				return false
		elif id in ["farm", "seed", "trough", "beehive", "fish_pond"]:
			if _craft_tab != "farm":
				return false
		elif GameState.is_buildable(id):
			if _craft_tab != "build":
				return false
		else:
			if _craft_tab != "gear":
				return false

	if _craft_search != null:
		var q := _strip_vi_accents(_craft_search.text.strip_edges())
		if q != "":
			var hay := _strip_vi_accents(ItemDB.item_name(id) + " " + String(recipe.get("desc", "")) + " " + id)
			if hay.find(q) == -1:
				return false

	if _craft_affordable_only:
		var cost: Dictionary = recipe.get("cost", {})
		var req_nights := int(recipe.get("requires_nights", 0))
		var need_fire := bool(recipe.get("requires_fire", false)) and not GameState.near_fire
		var locked := (req_nights > 0 and GameState.nights_survived < req_nights) or need_fire
		var already := bool(recipe.get("unique", false)) and GameState.count(id) > 0
		if locked or already or not GameState.can_afford(cost):
			return false

	return true


func _refresh_craft_list(reset_scroll: bool = false) -> void:
	if not _craft_list:
		return

	# Giữ vị trí cuộn: danh sách bị dựng lại sau mỗi lần chế nên trước đây
	# chế một món là danh sách nhảy về đầu, phải cuộn lại từ trên.
	var keep_scroll := 0
	if _craft_scroll and not reset_scroll:
		keep_scroll = _craft_scroll.scroll_vertical

	for child in _craft_list.get_children():
		_craft_list.remove_child(child)
		child.queue_free()

	for id in ItemDB.recipe_ids():
		if _recipe_matches_tab(id):
			_craft_list.add_child(_make_recipe_row(id))

	if reset_scroll and _craft_scroll:
		_craft_scroll.scroll_vertical = 0
	elif keep_scroll > 0 and _craft_scroll:
		# chờ 1 frame để VBoxContainer tính lại chiều cao rồi mới cuộn lại
		await get_tree().process_frame
		if is_instance_valid(_craft_scroll):
			_craft_scroll.scroll_vertical = keep_scroll


func _make_recipe_row(id: String) -> Control:
	var recipe: Dictionary = ItemDB.RECIPES[id]
	var cost: Dictionary = recipe.get("cost", {})

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var icon := TextureRect.new()
	icon.texture = ItemDB.item_icon(id)
	icon.custom_minimum_size = Vector2(46, 46)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var name_label := _label(ItemDB.item_name(id), 17, C_TEXT)
	info.add_child(name_label)

	# Nguyên liệu: tô xanh phần đã đủ, đỏ phần còn thiếu — trước đây tất cả
	# cùng một màu nên người chơi phải tự đọc "0/3" rồi tự so sánh.
	var cost_box := HBoxContainer.new()
	cost_box.add_theme_constant_override("separation", 6)
	info.add_child(cost_box)

	var desc := _label(String(recipe.get("desc", "")), 13, Color("bdb6a8"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(228, 0)
	info.add_child(desc)

	var can := GameState.can_afford(cost)
	var req_nights := int(recipe.get("requires_nights", 0))
	var need_fire := bool(recipe.get("requires_fire", false)) and not GameState.near_fire
	var locked := (req_nights > 0 and GameState.nights_survived < req_nights) or need_fire
	if req_nights > 0 and GameState.nights_survived < req_nights:
		cost_box.add_child(_label("Cần sống qua %d đêm" % req_nights, 14, C_BAD))
	else:
		var first_mat := true
		for mat in cost.keys():
			if not first_mat:
				cost_box.add_child(_label("·", 14, Color("6f6a60")))
			first_mat = false
			var need := int(cost[mat])
			var have := GameState.count(mat)
			cost_box.add_child(_label(
				"%s %d/%d" % [ItemDB.item_name(mat), have, need],
				14,
				C_GOOD if have >= need else C_BAD))
		if need_fire:
			cost_box.add_child(_label("·", 14, Color("6f6a60")))
			cost_box.add_child(_label("Cần Lửa trại", 14, Color("ffb84d")))
	row.add_child(info)

	var btn := Button.new()
	var already_owned := bool(recipe.get("unique", false)) and GameState.count(id) > 0
	btn.text = "Đã có" if already_owned else "Làm"
	btn.custom_minimum_size = Vector2(66, 36)
	btn.add_theme_font_size_override("font_size", 14)
	btn.disabled = locked or not can or already_owned
	# Trước đây thiếu nguyên liệu thì nút vẫn sáng nhưng bấm không có gì xảy ra.
	btn.add_theme_color_override("font_disabled_color", C_GOOD if already_owned else Color("8a8578"))
	if not btn.disabled and can:
		btn.add_theme_color_override("font_color", C_GOOD)
	btn.pressed.connect(_on_craft_pressed.bind(id))
	row.add_child(btn)

	if GameState.is_buildable(id) and GameState.count(id) > 0:
		var place_btn := Button.new()
		place_btn.text = "Đặt"
		place_btn.custom_minimum_size = Vector2(54, 38)
		place_btn.add_theme_font_size_override("font_size", 15)
		place_btn.add_theme_color_override("font_color", C_GOLD)
		place_btn.pressed.connect(_on_place_pressed.bind(id))
		row.add_child(place_btn)

	return row


func _on_craft_pressed(id: String) -> void:
	if GameState.craft(id, false):
		_refresh_craft_list()


func _on_place_pressed(id: String) -> void:
	GameState.set_build_item(id)
	if _craft_open:
		_toggle_craft()


func _toggle_craft() -> void:
	if GameState.is_dead or GameState.has_won or _intro_panel.visible:
		return
	_craft_open = not _craft_open
	_craft_panel.visible = _craft_open
	if _craft_open:
		_refresh_craft_list()
		EventBus.play_sfx.emit(load("res://assets/sfx_ui.wav"), 1.0, -6.0)


# --- Túi đồ đầy đủ (Tab / I) -------------------------------------------------

func _build_inventory_panel() -> void:
	_inv_panel = PanelContainer.new()
	_inv_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_inv_panel.offset_left = -256
	_inv_panel.offset_right = 256
	_inv_panel.offset_top = -225
	_inv_panel.offset_bottom = 225
	_inv_panel.custom_minimum_size = Vector2(512, 450)
	_inv_panel.add_theme_stylebox_override("panel", _panel_style())
	_inv_panel.visible = false
	_root.add_child(_inv_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_inv_panel.add_child(vbox)

	var title := _label("TÚI ĐỒ (Tab / I)", 20, C_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	vbox.add_child(top_bar)

	_inv_count_label = _label("Chọn vật phẩm để dùng hoặc vứt (X)", 12, C_DIM)
	_inv_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_inv_count_label)

	_inv_sort_btn = Button.new()
	_inv_sort_btn.text = "Sắp xếp: Nhóm"
	_inv_sort_btn.custom_minimum_size = Vector2(132, 26)
	_inv_sort_btn.add_theme_font_size_override("font_size", 12)
	_inv_sort_btn.pressed.connect(func() -> void:
		_inv_sort_by_qty = not _inv_sort_by_qty
		_inv_sort_btn.text = "Sắp xếp: Số lượng" if _inv_sort_by_qty else "Sắp xếp: Nhóm"
		_refresh_inventory_panel()
	)
	top_bar.add_child(_inv_sort_btn)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(468, 224)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_inv_grid = GridContainer.new()
	_inv_grid.columns = 5
	_inv_grid.add_theme_constant_override("h_separation", 8)
	_inv_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_inv_grid)

	# Thanh chi tiết & thao tác món đang chọn (ăn an toàn, trang bị/đặt, vứt ra đất/chia đồ LAN)
	var detail_panel := PanelContainer.new()
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.05, 0.06, 0.09, 0.92)
	dsb.set_corner_radius_all(7)
	dsb.set_border_width_all(1)
	dsb.border_color = Color(0.45, 0.37, 0.24, 0.8)
	dsb.content_margin_left = 10
	dsb.content_margin_right = 10
	dsb.content_margin_top = 8
	dsb.content_margin_bottom = 8
	detail_panel.add_theme_stylebox_override("panel", dsb)
	vbox.add_child(detail_panel)

	var dbox := VBoxContainer.new()
	dbox.add_theme_constant_override("separation", 6)
	detail_panel.add_child(dbox)

	var dtop := HBoxContainer.new()
	dtop.add_theme_constant_override("separation", 10)
	dbox.add_child(dtop)

	_inv_detail_icon = TextureRect.new()
	_inv_detail_icon.custom_minimum_size = Vector2(36, 36)
	_inv_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_inv_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dtop.add_child(_inv_detail_icon)

	var dinfo := VBoxContainer.new()
	dinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dinfo.add_theme_constant_override("separation", 2)
	dtop.add_child(dinfo)

	_inv_detail_name = _label("Chưa chọn vật phẩm", 14, C_GOLD)
	dinfo.add_child(_inv_detail_name)
	_inv_detail_desc = _label("Bấm vào một ô ở trên để xem chi tiết, ăn hoặc vứt ra đất (chia đồ LAN).", 11, C_DIM)
	_inv_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dinfo.add_child(_inv_detail_desc)

	var dactions := HBoxContainer.new()
	dactions.add_theme_constant_override("separation", 8)
	dbox.add_child(dactions)

	_inv_use_btn = Button.new()
	_inv_use_btn.text = "Dùng"
	_inv_use_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_use_btn.custom_minimum_size = Vector2(0, 30)
	_inv_use_btn.add_theme_font_size_override("font_size", 13)
	_inv_use_btn.add_theme_color_override("font_color", C_GOOD)
	_inv_use_btn.pressed.connect(_use_selected_inv_item)
	dactions.add_child(_inv_use_btn)

	_inv_drop1_btn = Button.new()
	_inv_drop1_btn.text = "Vứt 1 (X)"
	_inv_drop1_btn.custom_minimum_size = Vector2(96, 30)
	_inv_drop1_btn.add_theme_font_size_override("font_size", 13)
	_inv_drop1_btn.add_theme_color_override("font_color", C_GOLD)
	_inv_drop1_btn.pressed.connect(_drop_selected_inv_item.bind(1))
	dactions.add_child(_inv_drop1_btn)

	_inv_drop_all_btn = Button.new()
	_inv_drop_all_btn.text = "Vứt hết"
	_inv_drop_all_btn.custom_minimum_size = Vector2(88, 30)
	_inv_drop_all_btn.add_theme_font_size_override("font_size", 13)
	_inv_drop_all_btn.add_theme_color_override("font_color", C_BAD)
	_inv_drop_all_btn.pressed.connect(func() -> void:
		if _selected_inv_item != "":
			_drop_selected_inv_item(GameState.count(_selected_inv_item))
	)
	dactions.add_child(_inv_drop_all_btn)

	var close := Button.new()
	close.text = "Đóng (Tab)"
	close.custom_minimum_size = Vector2(0, 34)
	close.add_theme_font_size_override("font_size", 14)
	close.pressed.connect(_toggle_inventory)
	vbox.add_child(close)


func _toggle_inventory() -> void:
	if GameState.is_dead or GameState.has_won or _intro_panel.visible or _paused:
		return
	_inv_open = not _inv_open
	_inv_panel.visible = _inv_open
	if _inv_open:
		_refresh_inventory_panel()
		EventBus.play_sfx.emit(load("res://assets/sfx_ui.wav"), 1.0, -6.0)


func _inv_category_rank(id: String) -> int:
	if id in ItemDB.HOTBAR:
		return 0
	for f in ItemDB.FOODS:
		if String(f["id"]) == id:
			return 1
	if GameState.is_buildable(id):
		return 2
	return 3


func _find_food_info(id: String) -> Dictionary:
	for f in ItemDB.FOODS:
		if String(f["id"]) == id:
			return f
	return {}


func _refresh_inventory_panel() -> void:
	if not _inv_grid:
		return
	for c in _inv_grid.get_children():
		_inv_grid.remove_child(c)
		c.queue_free()

	var owned: Array[String] = []
	for id in ItemDB.ITEMS.keys():
		if GameState.count(String(id)) > 0:
			owned.append(String(id))

	if _inv_sort_by_qty:
		owned.sort_custom(func(a: String, b: String) -> bool:
			var ca := GameState.count(a)
			var cb := GameState.count(b)
			if ca != cb:
				return ca > cb
			return a < b
		)
	else:
		owned.sort_custom(func(a: String, b: String) -> bool:
			var ra := _inv_category_rank(a)
			var rb := _inv_category_rank(b)
			if ra != rb:
				return ra < rb
			return ItemDB.item_name(a) < ItemDB.item_name(b)
		)

	if _selected_inv_item == "" or GameState.count(_selected_inv_item) <= 0:
		_selected_inv_item = owned[0] if not owned.is_empty() else ""

	if _inv_count_label:
		_inv_count_label.text = "Đang mang: %d loại vật phẩm" % owned.size()

	for id in owned:
		var n := GameState.count(id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(84, 72)
		btn.tooltip_text = "%s (x%d)" % [ItemDB.item_name(id), n]

		var selected := (id == _selected_inv_item)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.24, 0.20, 0.11, 0.96) if selected else Color(0.11, 0.13, 0.16, 0.92)
		sb.set_corner_radius_all(6)
		sb.set_border_width_all(2 if selected else 1)
		sb.border_color = C_GOLD if selected else Color(0.32, 0.34, 0.38, 0.75)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)

		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(box)

		var ic := TextureRect.new()
		ic.texture = ItemDB.item_icon(id)
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(ic)

		var lbl := _label("%s x%d" % [ItemDB.item_name(id), n], 10, C_TEXT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.custom_minimum_size = Vector2(78, 0)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(lbl)

		btn.pressed.connect(_on_inv_item_clicked.bind(id))
		_inv_grid.add_child(btn)

	if owned.is_empty():
		_inv_grid.add_child(_label("Túi đồ đang trống.", 14, C_DIM))

	_refresh_inv_detail()


func _refresh_inv_detail() -> void:
	if not _inv_detail_name:
		return
	var id := _selected_inv_item
	var n := GameState.count(id) if id != "" else 0
	if id == "" or n <= 0:
		_inv_detail_icon.texture = null
		_inv_detail_name.text = "Chưa chọn vật phẩm"
		_inv_detail_desc.text = "Bấm vào một ô ở trên để ăn an toàn, trang bị hoặc vứt ra đất."
		_inv_use_btn.visible = false
		_inv_drop1_btn.disabled = true
		_inv_drop_all_btn.disabled = true
		return

	_inv_detail_icon.texture = ItemDB.item_icon(id)
	_inv_detail_name.text = "%s (x%d)" % [ItemDB.item_name(id), n]
	_inv_drop1_btn.disabled = false
	_inv_drop_all_btn.disabled = false

	var food := _find_food_info(id)
	if not food.is_empty():
		var parts: Array[String] = ["+%d Đói" % int(food["hunger"])]
		if float(food["health"]) > 0.0:
			parts.append("+%d Máu" % int(food["health"]))
		if float(food.get("warmth", 0.0)) > 0.0:
			parts.append("+%d Ấm" % int(food["warmth"]))
		var sat_s := float(food.get("satiety_sec", 0.0))
		if sat_s > 0.0:
			parts.append("No lâu %d phút (-68%% đói)" % int(round(sat_s / 60.0)))
		_inv_detail_desc.text = "Thức ăn · " + " · ".join(parts)
		_inv_use_btn.text = "Ăn (%s)" % parts[0]
		_inv_use_btn.visible = true
	elif GameState.is_buildable(id):
		_inv_detail_desc.text = "Công trình xây dựng · Chọn đặt trực tiếp ngoài bản đồ."
		_inv_use_btn.text = "Đặt khối"
		_inv_use_btn.visible = true
	elif ItemDB.HOTBAR.find(id) != -1:
		_inv_detail_desc.text = "Công cụ / Vũ khí trên thanh phím tắt."
		_inv_use_btn.text = "Cầm trên tay"
		_inv_use_btn.visible = true
	elif GunDB.is_gun(id):
		_inv_detail_desc.text = "%s\n%s" % [GunDB.stats_line(id), String(GunDB.GUNS[id]["desc"])]
		_inv_use_btn.text = "Cầm súng này"
		_inv_use_btn.visible = true
	elif GunDB.is_ammo(id):
		_inv_detail_desc.text = "Đạn dùng cho súng · Bấm phím T khi cầm súng để nạp đạn."
		_inv_use_btn.visible = false
	elif id == "coin":
		_inv_detail_desc.text = "Đồng Xu vàng · Dùng mua Súng & Đạn tại Cửa Hàng Súng Đạn ở Làng Bồ Câu."
		_inv_use_btn.visible = false
	else:
		var recipe_desc := String(ItemDB.RECIPES.get(id, {}).get("desc", ""))
		_inv_detail_desc.text = recipe_desc if recipe_desc != "" else "Nguyên liệu chế tạo · Có thể vứt ra đất để chia cho bạn."
		_inv_use_btn.visible = false


func _on_inv_item_clicked(id: String) -> void:
	_selected_inv_item = id
	_refresh_inventory_panel()


func _use_selected_inv_item() -> void:
	var id := _selected_inv_item
	if id == "" or GameState.count(id) <= 0:
		return
	if GameState.is_buildable(id):
		GameState.set_build_item(id)
		_toggle_inventory()
		return
	var hb := ItemDB.HOTBAR.find(id)
	if hb != -1:
		GameState.select_slot(hb)
		_toggle_inventory()
		return
	if GunDB.is_gun(id):
		GameState.equipped_gun = id
		GameState.select_slot(ItemDB.HOTBAR.find("gun"))
		GameState.gun_changed.emit()
		_toggle_inventory()
		return
	var food := _find_food_info(id)
	if not food.is_empty() and GameState.remove_item(id, 1):
		GameState.hunger = minf(GameState.MAX_HUNGER, GameState.hunger + float(food["hunger"]))
		GameState.health = minf(GameState.MAX_HEALTH, GameState.health + float(food["health"]))
		GameState.warmth = minf(GameState.MAX_WARMTH, GameState.warmth + float(food.get("warmth", 0.0)))
		var sat := float(food.get("satiety_sec", 0.0))
		if sat > 0.0:
			GameState.well_fed_timer = maxf(GameState.well_fed_timer, sat)
		GameState.stats_changed.emit()
		var msg := "Đã ăn %s (+%d đói)" % [food["name"], int(food["hunger"])]
		if sat > 0.0:
			msg = "Đã ăn %s (+%d đói · No lâu %d phút!)" % [food["name"], int(food["hunger"]), int(round(sat / 60.0))]
		GameState.message_requested.emit(msg, C_GOLD)
		EventBus.play_sfx.emit(load("res://assets/sfx_eat.wav"), 1.0, -2.0)
		_refresh_inventory_panel()


func _drop_selected_inv_item(qty: int) -> void:
	var id := _selected_inv_item
	if id == "" or qty <= 0:
		return
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("drop_player_item"):
		if world.drop_player_item(id, qty):
			_refresh_inventory_panel()


# --- Rương cất đồ ------------------------------------------------------------

func _build_chest_panel() -> void:
	_chest_panel = PanelContainer.new()
	_chest_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_chest_panel.position = Vector2(-290, -195)
	_chest_panel.custom_minimum_size = Vector2(580, 390)
	_chest_panel.add_theme_stylebox_override("panel", _panel_style())
	_chest_panel.visible = false
	_root.add_child(_chest_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_chest_panel.add_child(vbox)

	var title := _label("RƯƠNG GỖ CẤT ĐỒ", 20, C_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var sub := _label("Bấm món bên trái để gửi vào rương · Bấm món bên phải để lấy ra", 12, C_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(cols)

	var left_box := VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.add_child(_label("Túi đồ của bạn", 13, C_TEXT))
	var sc_left := ScrollContainer.new()
	sc_left.custom_minimum_size = Vector2(260, 230)
	sc_left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_box.add_child(sc_left)
	_chest_bag_grid = GridContainer.new()
	_chest_bag_grid.columns = 3
	_chest_bag_grid.add_theme_constant_override("h_separation", 6)
	_chest_bag_grid.add_theme_constant_override("v_separation", 6)
	sc_left.add_child(_chest_bag_grid)
	cols.add_child(left_box)

	var right_box := VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.add_child(_label("Trong rương", 13, C_GOLD))
	var sc_right := ScrollContainer.new()
	sc_right.custom_minimum_size = Vector2(260, 230)
	sc_right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_box.add_child(sc_right)
	_chest_box_grid = GridContainer.new()
	_chest_box_grid.columns = 3
	_chest_box_grid.add_theme_constant_override("h_separation", 6)
	_chest_box_grid.add_theme_constant_override("v_separation", 6)
	sc_right.add_child(_chest_box_grid)
	cols.add_child(right_box)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	var take_all := Button.new()
	take_all.text = "Lấy tất cả"
	take_all.pressed.connect(func() -> void:
		if is_instance_valid(_active_chest) and _active_chest.has_method("dump_all_to_player"):
			_active_chest.dump_all_to_player()
			_refresh_chest_panel()
	)
	btns.add_child(take_all)
	var close := Button.new()
	close.text = "Đóng"
	close.pressed.connect(_close_chest)
	btns.add_child(close)
	vbox.add_child(btns)


func _open_chest(chest_node: Node) -> void:
	if not is_instance_valid(chest_node):
		return
	_active_chest = chest_node
	_chest_panel.visible = true
	_refresh_chest_panel()


func _close_chest() -> void:
	_active_chest = null
	if _chest_panel:
		_chest_panel.visible = false


func _make_chest_item_btn(id: String, n: int, to_chest: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(76, 68)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(box)
	var ic := TextureRect.new()
	ic.texture = ItemDB.item_icon(id)
	ic.custom_minimum_size = Vector2(30, 30)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ic)
	var lbl := _label("%s x%d" % [ItemDB.item_name(id), n], 10, C_TEXT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.custom_minimum_size = Vector2(70, 0)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lbl)
	btn.pressed.connect(func() -> void:
		if not is_instance_valid(_active_chest):
			_close_chest()
			return
		var qty := n if Input.is_key_pressed(KEY_SHIFT) else 1
		if to_chest:
			_active_chest.deposit(id, qty)
		else:
			_active_chest.withdraw(id, qty)
		_refresh_chest_panel()
	)
	return btn


func _refresh_chest_panel() -> void:
	if not _chest_bag_grid or not _chest_box_grid or not is_instance_valid(_active_chest):
		return
	for c in _chest_bag_grid.get_children():
		_chest_bag_grid.remove_child(c)
		c.queue_free()
	for c in _chest_box_grid.get_children():
		_chest_box_grid.remove_child(c)
		c.queue_free()

	for id in ItemDB.ITEMS.keys():
		var nb := GameState.count(id)
		if nb > 0:
			_chest_bag_grid.add_child(_make_chest_item_btn(id, nb, true))
	var chest_items: Dictionary = _active_chest.get("items")
	for id in chest_items.keys():
		var nc := int(chest_items[id])
		if nc > 0:
			_chest_box_grid.add_child(_make_chest_item_btn(String(id), nc, false))


# --- Cửa Hàng Súng Đạn Làng Bồ Câu -------------------------------------------

func _build_shop_panel() -> void:
	_shop_panel = PanelContainer.new()
	_shop_panel.name = "GunShopPanel"
	_shop_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_shop_panel.position = Vector2(-320, -215)
	_shop_panel.custom_minimum_size = Vector2(640, 430)
	_shop_panel.add_theme_stylebox_override("panel", _panel_style())
	_shop_panel.visible = false
	_root.add_child(_shop_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_shop_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vbox.add_child(hdr)

	var title := _label("🔫 CỬA HÀNG SÚNG ĐẠN LÀNG BỒ CÂU", 19, C_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_shop_coin_label = _label("🪙 Xu của bạn: 0", 15, C_GOLD)
	hdr.add_child(_shop_coin_label)

	var sub := _label("Chuột trái: Bắn  ·  Phím T: Nạp đạn  ·  Phím V: Đổi nhanh giữa các súng đã mua", 12, C_DIM)
	vbox.add_child(sub)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vbox.add_child(tabs)

	_shop_buy_tab_btn = Button.new()
	_shop_buy_tab_btn.text = "🔫 Mua Súng & Đạn"
	_shop_buy_tab_btn.custom_minimum_size = Vector2(190, 32)
	_shop_buy_tab_btn.pressed.connect(func() -> void:
		_shop_tab = "buy"
		_refresh_shop_panel()
	)
	tabs.add_child(_shop_buy_tab_btn)

	_shop_sell_tab_btn = Button.new()
	_shop_sell_tab_btn.text = "💰 Bán Nguyên Liệu Lấy Xu"
	_shop_sell_tab_btn.custom_minimum_size = Vector2(215, 32)
	_shop_sell_tab_btn.pressed.connect(func() -> void:
		_shop_tab = "sell"
		_refresh_shop_panel()
	)
	tabs.add_child(_shop_sell_tab_btn)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 268)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(sc)

	_shop_list = VBoxContainer.new()
	_shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_list.add_theme_constant_override("separation", 6)
	sc.add_child(_shop_list)

	var close := Button.new()
	close.text = "Đóng Cửa Hàng (ESC)"
	close.custom_minimum_size = Vector2(0, 34)
	close.pressed.connect(_close_shop)
	vbox.add_child(close)


func _open_shop(shop_node: Node = null) -> void:
	if GameState.is_dead or GameState.has_won or _paused:
		return
	if _craft_open:
		_toggle_craft()
	if _inv_open:
		_toggle_inventory()
	if _world_map_open:
		_toggle_world_map()
	if _food_shop_open:
		_close_food_shop()
	_active_shop = shop_node
	var ws_o := get_tree().get_first_node_in_group("world")
	var lp_o: Node2D = ws_o.get("local_player") if ws_o else null
	if is_instance_valid(lp_o):
		_shop_opened_player_pos = lp_o.global_position
	_shop_open = true
	_shop_panel.visible = true
	_refresh_shop_panel()


# --- Quán Ăn Làng Bồ Câu (Đồ Ăn No Lâu) --------------------------------------

func _build_food_shop_panel() -> void:
	_food_shop_panel = PanelContainer.new()
	_food_shop_panel.name = "FoodShopPanel"
	_food_shop_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_food_shop_panel.position = Vector2(-320, -220)
	_food_shop_panel.custom_minimum_size = Vector2(640, 440)
	_food_shop_panel.add_theme_stylebox_override("panel", _panel_style())
	_food_shop_panel.visible = false
	_root.add_child(_food_shop_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_food_shop_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vbox.add_child(hdr)

	var title := _label("🍜 QUÁN ĂN LÀNG BỒ CÂU — ĐỒ ĂN NO LÂU", 19, C_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_food_shop_coin_label = _label("🪙 Xu của bạn: 0", 15, C_GOLD)
	hdr.add_child(_food_shop_coin_label)

	var sub := _label("Món ngon đặc sản giúp giảm 68% tốc độ tụt đói (No lâu gấp 3 lần bình thường) · Bấm Q để ăn nhanh!", 12, C_GOOD)
	vbox.add_child(sub)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vbox.add_child(tabs)

	_food_shop_buy_tab_btn = Button.new()
	_food_shop_buy_tab_btn.text = "🍲 Thực Đơn No Lâu"
	_food_shop_buy_tab_btn.custom_minimum_size = Vector2(190, 32)
	_food_shop_buy_tab_btn.pressed.connect(func() -> void:
		_food_shop_tab = "buy"
		_refresh_food_shop_panel()
	)
	tabs.add_child(_food_shop_buy_tab_btn)

	_food_shop_sell_tab_btn = Button.new()
	_food_shop_sell_tab_btn.text = "💰 Bán Nguyên Liệu Lấy Xu"
	_food_shop_sell_tab_btn.custom_minimum_size = Vector2(215, 32)
	_food_shop_sell_tab_btn.pressed.connect(func() -> void:
		_food_shop_tab = "sell"
		_refresh_food_shop_panel()
	)
	tabs.add_child(_food_shop_sell_tab_btn)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 276)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(sc)

	_food_shop_list = VBoxContainer.new()
	_food_shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_food_shop_list.add_theme_constant_override("separation", 6)
	sc.add_child(_food_shop_list)

	var close := Button.new()
	close.text = "Đóng Quán Ăn (ESC)"
	close.custom_minimum_size = Vector2(0, 34)
	close.pressed.connect(_close_food_shop)
	vbox.add_child(close)


func _open_food_shop(shop_node: Node = null) -> void:
	if GameState.is_dead or GameState.has_won or _paused:
		return
	if _craft_open:
		_toggle_craft()
	if _inv_open:
		_toggle_inventory()
	if _world_map_open:
		_toggle_world_map()
	if _shop_open:
		_close_shop()
	_active_food_shop = shop_node
	var wf_o := get_tree().get_first_node_in_group("world")
	var lpf_o: Node2D = wf_o.get("local_player") if wf_o else null
	if is_instance_valid(lpf_o):
		_shop_opened_player_pos = lpf_o.global_position
	_food_shop_open = true
	_food_shop_panel.visible = true
	_refresh_food_shop_panel()


func _close_food_shop() -> void:
	_food_shop_open = false
	_active_food_shop = null
	if _food_shop_panel:
		_food_shop_panel.visible = false


func _refresh_food_shop_panel() -> void:
	if not _food_shop_panel or not _food_shop_list:
		return
	var coins := GameState.count("coin")
	if _food_shop_coin_label:
		_food_shop_coin_label.text = "🪙 Xu của bạn: %d" % coins
	if _food_shop_buy_tab_btn:
		_food_shop_buy_tab_btn.add_theme_color_override("font_color", C_GOLD if _food_shop_tab == "buy" else C_DIM)
	if _food_shop_sell_tab_btn:
		_food_shop_sell_tab_btn.add_theme_color_override("font_color", C_GOLD if _food_shop_tab == "sell" else C_DIM)

	for c in _food_shop_list.get_children():
		_food_shop_list.remove_child(c)
		c.queue_free()

	if _food_shop_tab == "buy":
		for id in ItemDB.FOOD_SHOP_STOCK:
			_food_shop_list.add_child(_make_food_shop_buy_row(id, coins))
	else:
		var any_sellable := false
		for id in GunDB.SELL_PRICE.keys():
			var s_id := String(id)
			var qty := GameState.count(s_id)
			if qty > 0:
				any_sellable = true
				_food_shop_list.add_child(_make_shop_sell_row(s_id, qty, int(GunDB.SELL_PRICE[id])))
		if not any_sellable:
			var empty_lbl := _label("Túi đồ chưa có nguyên liệu để bán. Hãy chặt gỗ, đào quặng, câu cá hoặc săn quái kiếm Xu!", 13, C_DIM)
			empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_lbl.custom_minimum_size = Vector2(560, 0)
			_food_shop_list.add_child(empty_lbl)


func _make_food_shop_buy_row(id: String, coins: int) -> PanelContainer:
	var card := _make_shop_row_card()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var ic := TextureRect.new()
	ic.texture = ItemDB.item_icon(id)
	ic.custom_minimum_size = Vector2(44, 44)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)

	var price := int(ItemDB.FOOD_SHOP_PRICE.get(id, 10))
	var owned := GameState.count(id)
	var food := _find_food_info(id)
	var parts: Array[String] = []
	if not food.is_empty():
		parts.append("+%d Đói" % int(food["hunger"]))
		if float(food.get("health", 0.0)) > 0.0:
			parts.append("+%d Máu" % int(food["health"]))
		if float(food.get("warmth", 0.0)) > 0.0:
			parts.append("+%d Ấm" % int(food["warmth"]))
		var sat_s := float(food.get("satiety_sec", 0.0))
		if sat_s > 0.0:
			parts.append("No lâu %d phút" % int(round(sat_s / 60.0)))

	var owned_txt := ("  ·  Đang có: %d" % owned) if owned > 0 else ""
	info.add_child(_label("%s%s" % [ItemDB.item_name(id), owned_txt], 14, C_GOLD))
	info.add_child(_label(" · ".join(parts), 12, C_GOOD))

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(132, 36)
	btn.text = "Mua (%d Xu)" % price
	btn.add_theme_color_override("font_color", C_GOLD if coins >= price else C_BAD)
	btn.pressed.connect(func() -> void:
		GameState.food_shop_buy(id)
		_refresh_food_shop_panel()
	)
	row.add_child(btn)
	return card


func _close_shop() -> void:
	_shop_open = false
	_active_shop = null
	if _shop_panel:
		_shop_panel.visible = false


func _refresh_shop_panel() -> void:
	if not _shop_panel or not _shop_list:
		return
	var coins := GameState.count("coin")
	if _shop_coin_label:
		_shop_coin_label.text = "🪙 Xu của bạn: %d" % coins
	if _shop_buy_tab_btn:
		_shop_buy_tab_btn.add_theme_color_override("font_color", C_GOLD if _shop_tab == "buy" else C_DIM)
	if _shop_sell_tab_btn:
		_shop_sell_tab_btn.add_theme_color_override("font_color", C_GOLD if _shop_tab == "sell" else C_DIM)

	for c in _shop_list.get_children():
		_shop_list.remove_child(c)
		c.queue_free()

	if _shop_tab == "buy":
		for id in GunDB.SHOP_STOCK:
			_shop_list.add_child(_make_shop_buy_row(id, coins))
	else:
		var any_sellable := false
		for id in GunDB.SELL_PRICE.keys():
			var s_id := String(id)
			var qty := GameState.count(s_id)
			if qty > 0:
				any_sellable = true
				_shop_list.add_child(_make_shop_sell_row(s_id, qty, int(GunDB.SELL_PRICE[id])))
		if not any_sellable:
			var empty_lbl := _label("Túi đồ chưa có nguyên liệu để bán. Hãy chặt gỗ, đào quặng, câu cá hoặc săn quái kiếm Xu!", 13, C_DIM)
			empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_lbl.custom_minimum_size = Vector2(560, 0)
			_shop_list.add_child(empty_lbl)


func _make_shop_row_card() -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.12, 0.16, 0.94)
	sb.set_corner_radius_all(7)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.42, 0.36, 0.24, 0.78)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	card.add_theme_stylebox_override("panel", sb)
	return card


func _make_shop_buy_row(id: String, coins: int) -> PanelContainer:
	var card := _make_shop_row_card()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var ic := TextureRect.new()
	ic.texture = ItemDB.item_icon(id)
	ic.custom_minimum_size = Vector2(44, 44)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)

	var price := int(GunDB.SHOP_PRICE[id])
	var is_gun := GunDB.is_gun(id)
	var owned := GameState.count(id) > 0
	if is_gun:
		var ammo_name := ItemDB.item_name(String(GunDB.GUNS[id]["ammo"]))
		var tag := "  [Đã sở hữu]" if owned else ""
		info.add_child(_label("%s%s" % [ItemDB.item_name(id), tag], 14, C_GOOD if owned else C_GOLD))
		info.add_child(_label("%s · Dùng %s" % [GunDB.stats_line(id), ammo_name], 11, Color("80ffdb")))
		info.add_child(_label(String(GunDB.GUNS[id]["desc"]), 11, C_DIM))
	else:
		var pack_amt := int(GunDB.AMMO[id]["amount"])
		var cur_ammo := GameState.count(id)
		info.add_child(_label("%s (Gói +%d viên)  ·  Đang có: %d" % [ItemDB.item_name(id), pack_amt, cur_ammo], 14, C_TEXT))
		info.add_child(_label("Bấm T khi cầm súng để nạp băng đạn mới.", 11, C_DIM))

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(132, 36)
	if is_gun and owned:
		var eq_now: bool = (GameState.equipped_gun == id and String(ItemDB.HOTBAR[GameState.selected_slot]) == "gun")
		btn.text = "Đang cầm" if eq_now else "Cầm ngay"
		btn.disabled = eq_now
		btn.add_theme_color_override("font_color", C_GOOD)
		btn.pressed.connect(func() -> void:
			GameState.equipped_gun = id
			GameState.select_slot(ItemDB.HOTBAR.find("gun"))
			GameState.gun_changed.emit()
			_refresh_shop_panel()
		)
	else:
		btn.text = "Mua (%d Xu)" % price
		btn.add_theme_color_override("font_color", C_GOLD if coins >= price else C_BAD)
		btn.pressed.connect(func() -> void:
			GameState.shop_buy(id)
			_refresh_shop_panel()
		)
	row.add_child(btn)
	return card


func _make_shop_sell_row(id: String, qty: int, unit_price: int) -> PanelContainer:
	var card := _make_shop_row_card()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var ic := TextureRect.new()
	ic.texture = ItemDB.item_icon(id)
	ic.custom_minimum_size = Vector2(38, 38)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	info.add_child(_label("%s  (Đang có: %d)" % [ItemDB.item_name(id), qty], 14, C_TEXT))
	info.add_child(_label("Giá thu mua: +%d Xu / món" % unit_price, 11, C_GOLD))
	row.add_child(info)

	var b1 := Button.new()
	b1.text = "Bán 1 (+%d)" % unit_price
	b1.custom_minimum_size = Vector2(102, 34)
	b1.pressed.connect(func() -> void:
		GameState.shop_sell(id, 1)
		_refresh_shop_panel()
	)
	row.add_child(b1)

	var ball := Button.new()
	ball.text = "Bán hết (+%d)" % (unit_price * qty)
	ball.custom_minimum_size = Vector2(118, 34)
	ball.add_theme_color_override("font_color", C_GOLD)
	ball.pressed.connect(func() -> void:
		GameState.shop_sell(id, qty)
		_refresh_shop_panel()
	)
	row.add_child(ball)
	return card


# --- Tạm dừng & Cài đặt ------------------------------------------------------

func _build_solo_bar() -> void:
	_solo_bar = PanelContainer.new()
	_solo_bar.name = "SoloScoreboardBar"
	_solo_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_solo_bar.offset_left = 240
	_solo_bar.offset_right = -240
	_solo_bar.offset_top = 48
	_solo_bar.offset_bottom = 94
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.11, 0.92)
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(2)
	sb.border_color = Color("ff8c42")
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_solo_bar.add_theme_stylebox_override("panel", sb)
	_solo_bar.visible = false
	_root.add_child(_solo_bar)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	_solo_bar.add_child(hbox)

	_solo_score_lbl = _label("⚔ PHÒNG SOLO 1v1 · ♥♥♥♥♥ (5 Mạng)", 13, Color("ffd166"))
	_solo_score_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_solo_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hbox.add_child(_solo_score_lbl)

	var rematch_btn := Button.new()
	rematch_btn.text = "🔄 Đấu lại (F5)"
	rematch_btn.custom_minimum_size = Vector2(108, 28)
	rematch_btn.add_theme_font_size_override("font_size", 11)
	rematch_btn.pressed.connect(func() -> void:
		var w := get_tree().get_first_node_in_group("world")
		if w and w.has_method("request_solo_rematch"):
			w.request_solo_rematch()
	)
	hbox.add_child(rematch_btn)

	_solo_bot_btn = Button.new()
	_solo_bot_btn.text = "🤖 Đấu sĩ tập"
	_solo_bot_btn.custom_minimum_size = Vector2(100, 28)
	_solo_bot_btn.add_theme_font_size_override("font_size", 11)
	_solo_bot_btn.pressed.connect(func() -> void:
		var w := get_tree().get_first_node_in_group("world")
		if w and w.has_method("interact_solo_pedestal"):
			w.interact_solo_pedestal()
	)
	hbox.add_child(_solo_bot_btn)

	var exit_btn := Button.new()
	exit_btn.text = "🚪 Về Làng"
	exit_btn.custom_minimum_size = Vector2(84, 28)
	exit_btn.add_theme_font_size_override("font_size", 11)
	exit_btn.pressed.connect(func() -> void:
		var w := get_tree().get_first_node_in_group("world")
		if w and w.has_method("exit_solo_arena"):
			w.exit_solo_arena()
	)
	hbox.add_child(exit_btn)


func _hearts_str(n: int) -> String:
	var c := clampi(n, 0, 5)
	return "♥".repeat(c) + "♡".repeat(5 - c)


func _refresh_solo_bar() -> void:
	if not _solo_bar or not _solo_score_lbl:
		return
	_solo_bar.visible = GameState.in_solo_arena
	if not GameState.in_solo_arena:
		return
	var w := get_tree().get_first_node_in_group("world")
	if w == null or not w.has_method("get_solo_scoreboard"):
		return
	var sb: Dictionary = w.get_solo_scoreboard()
	var lives: Dictionary = sb["lives"]
	var names: Dictionary = sb["names"]
	var winner := String(sb["winner"])
	var bot_on := bool(sb["bot_active"])
	var bot_lives := int(sb["bot_lives"])
	var pids: Array = lives.keys()
	pids.sort()
	if _solo_bot_btn:
		_solo_bot_btn.visible = pids.size() < 2
		_solo_bot_btn.text = "🤖 Tắt Bot" if bot_on else "🤖 Đấu sĩ tập"
	if winner != "":
		_solo_score_lbl.text = "🏆 %s CHIẾN THẮNG SOLO!  ·  Bấm 🔄 Đấu lại (F5)" % winner
		return
	if pids.size() >= 3:
		var parts: Array[String] = []
		var shown := 0
		for pid_v in pids:
			if shown >= 5:
				parts.append("+%d" % (pids.size() - shown))
				break
			var pid := int(pid_v)
			parts.append("%s %d♥" % [String(names.get(pid, "P%d" % pid)).left(8), int(lives[pid])])
			shown += 1
		_solo_score_lbl.text = "⚔ SOLO (%d người): %s" % [pids.size(), " · ".join(parts)]
	elif pids.size() == 2:
		var p1 := int(pids[0])
		var p2 := int(pids[1])
		_solo_score_lbl.text = "🔴 %s %s (%d)   ⚔   (%d) %s %s 🔵" % [
			String(names.get(p1, "P1")), _hearts_str(int(lives[p1])), int(lives[p1]),
			int(lives[p2]), _hearts_str(int(lives[p2])), String(names.get(p2, "P2"))
		]
	elif pids.size() == 1:
		var p1 := int(pids[0])
		if bot_on:
			_solo_score_lbl.text = "🔴 %s %s (%d)   ⚔   (%d) %s 🤖 Đấu Sĩ Tập" % [
				String(names.get(p1, "Bạn")), _hearts_str(int(lives[p1])), int(lives[p1]),
				bot_lives, _hearts_str(bot_lives)
			]
		else:
			_solo_score_lbl.text = "🔴 %s %s (%d)   ·   Đang chờ đối thủ vào phòng (hoặc bấm 🤖 Đấu sĩ tập)" % [
				String(names.get(p1, "Bạn")), _hearts_str(int(lives[p1])), int(lives[p1])
			]


func _build_pause_panel() -> void:
	var o := _overlay_panel("TẠM DỪNG", 520.0)
	_pause_panel = o.panel
	var vbox: VBoxContainer = o.vbox
	vbox.add_theme_constant_override("separation", 10)

	# Bảng phím tắt gọn đầy đủ (bổ sung O mục tiêu, X vứt đồ, F11 toàn màn hình)
	var keys := _label(
		"1-0 chọn ô · V đổi súng · T nạp đạn · B đổi khối · R cưỡi thú · Q ăn nhanh · X vứt đồ\n" +
		"Tab/I túi · C chế tạo · G bản đồ · O mục tiêu · M minimap · F3 máy yếu · F11 toàn màn",
		12, C_DIM)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(keys)

	# Thanh hiển thị Mã Phòng Online / IP LAN khi đang chơi nhiều người
	_pause_net_panel = PanelContainer.new()
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0.06, 0.10, 0.14, 0.94)
	nsb.set_corner_radius_all(8)
	nsb.set_border_width_all(1)
	nsb.border_color = Color("ffd166")
	nsb.content_margin_left = 12
	nsb.content_margin_right = 12
	nsb.content_margin_top = 8
	nsb.content_margin_bottom = 8
	_pause_net_panel.add_theme_stylebox_override("panel", nsb)
	_pause_net_panel.visible = false
	vbox.add_child(_pause_net_panel)

	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 8)
	_pause_net_panel.add_child(nrow)
	_pause_net_lbl = _label("🌐 Phòng: ...", 13, C_GOLD)
	_pause_net_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_net_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nrow.add_child(_pause_net_lbl)
	_pause_net_copy_btn = Button.new()
	_pause_net_copy_btn.text = "📋 Chép"
	_pause_net_copy_btn.custom_minimum_size = Vector2(78, 30)
	_pause_net_copy_btn.add_theme_font_size_override("font_size", 12)
	_pause_net_copy_btn.pressed.connect(_on_copy_room_info)
	nrow.add_child(_pause_net_copy_btn)

	# Khung Cài đặt Âm thanh & Hiển thị (lưu vĩnh viễn vào user://settings.cfg)
	var cfg_panel := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.05, 0.06, 0.09, 0.90)
	csb.set_corner_radius_all(8)
	csb.set_border_width_all(1)
	csb.border_color = Color(0.45, 0.37, 0.24, 0.8)
	csb.content_margin_left = 14
	csb.content_margin_right = 14
	csb.content_margin_top = 10
	csb.content_margin_bottom = 10
	cfg_panel.add_theme_stylebox_override("panel", csb)
	vbox.add_child(cfg_panel)

	var cbox := VBoxContainer.new()
	cbox.add_theme_constant_override("separation", 8)
	cfg_panel.add_child(cbox)

	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 10)
	cbox.add_child(m_row)
	_music_vol_label = _label("Nhạc nền: %d%%" % int(round(GameState.music_volume)), 13, C_TEXT)
	_music_vol_label.custom_minimum_size = Vector2(150, 0)
	m_row.add_child(_music_vol_label)
	_music_vol_slider = HSlider.new()
	_music_vol_slider.min_value = 0.0
	_music_vol_slider.max_value = 100.0
	_music_vol_slider.step = 5.0
	_music_vol_slider.value = GameState.music_volume
	_music_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_music_vol_slider.value_changed.connect(func(v: float) -> void:
		GameState.set_music_volume(v)
		_music_vol_label.text = "Nhạc nền: %d%%" % int(round(v))
	)
	m_row.add_child(_music_vol_slider)

	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 10)
	cbox.add_child(s_row)
	_sfx_vol_label = _label("Âm thanh (SFX): %d%%" % int(round(GameState.sfx_volume)), 13, C_TEXT)
	_sfx_vol_label.custom_minimum_size = Vector2(150, 0)
	s_row.add_child(_sfx_vol_label)
	_sfx_vol_slider = HSlider.new()
	_sfx_vol_slider.min_value = 0.0
	_sfx_vol_slider.max_value = 100.0
	_sfx_vol_slider.step = 5.0
	_sfx_vol_slider.value = GameState.sfx_volume
	_sfx_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_vol_slider.value_changed.connect(func(v: float) -> void:
		GameState.set_sfx_volume(v)
		_sfx_vol_label.text = "Âm thanh (SFX): %d%%" % int(round(v))
	)
	s_row.add_child(_sfx_vol_slider)

	var toggle_row := HBoxContainer.new()
	toggle_row.add_theme_constant_override("separation", 8)
	cbox.add_child(toggle_row)

	_fullscreen_btn = _big_button("Toàn màn hình (F11): TẮT")
	_fullscreen_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fullscreen_btn.custom_minimum_size = Vector2(0, 36)
	_fullscreen_btn.add_theme_font_size_override("font_size", 13)
	_fullscreen_btn.pressed.connect(func() -> void:
		GameState.toggle_fullscreen()
		_refresh_pause_settings()
	)
	toggle_row.add_child(_fullscreen_btn)

	_low_spec_btn = _big_button("Máy yếu (F3): TẮT")
	_low_spec_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_low_spec_btn.custom_minimum_size = Vector2(0, 36)
	_low_spec_btn.add_theme_font_size_override("font_size", 13)
	_low_spec_btn.pressed.connect(func() -> void:
		GameState.toggle_low_spec()
		_refresh_pause_settings()
	)
	toggle_row.add_child(_low_spec_btn)

	var resume := _big_button("Tiếp tục (ESC)")
	resume.pressed.connect(_toggle_pause)
	vbox.add_child(resume)

	var menu := _big_button("Lưu & Về menu chính")
	menu.pressed.connect(_on_quit_to_menu)
	vbox.add_child(menu)

	_pause_panel.visible = false


## Phím ESC phải đóng được đúng thứ đang mở, theo thứ tự ưu tiên.
## Trước đây phím này do Player xử lý, mà Player bị dừng khi tree.paused
## -> ESC mở được bảng Tạm dừng nhưng không tự đóng lại được.
func _handle_pause_key() -> void:
	if _paused:
		_toggle_pause()
		return
	if _shop_open:
		_close_shop()
		return
	if _food_shop_open:
		_close_food_shop()
		return
	if _chest_panel and _chest_panel.visible:
		_close_chest()
		return
	if _world_map_open:
		_toggle_world_map()
		return
	if _craft_open:
		_toggle_craft()
		return
	if _inv_open:
		_toggle_inventory()
		return
	if GameState.in_build_mode():
		GameState.exit_build_mode()
		return
	_toggle_pause()


func _toggle_pause() -> void:
	if GameState.is_dead or GameState.has_won:
		return
	if _intro_panel.visible:
		return

	_paused = not _paused
	get_tree().paused = _paused
	_pause_panel.visible = _paused
	if _paused:
		_refresh_pause_settings()
	if _paused and _craft_open:
		_craft_open = false
		_craft_panel.visible = false


func _refresh_pause_settings() -> void:
	_refresh_low_spec_btn()
	if _pause_net_panel and _pause_net_lbl:
		var in_mp := GameState.is_lan_session()
		_pause_net_panel.visible = in_mp
		if in_mp:
			var pcnt := NetworkManager.get_connected_player_count()
			if NetworkManager.online_room_code != "":
				_pause_net_lbl.text = "🌐 Mã Phòng Online: %s  (%d/17 người)" % [NetworkManager.online_room_code, pcnt]
			elif NetworkManager.upnp_external_ip != "":
				_pause_net_lbl.text = "🌐 IP Online (UPnP): %s:%d  (%d/17 người)" % [NetworkManager.upnp_external_ip, NetworkManager.active_port, pcnt]
			else:
				_pause_net_lbl.text = "🏠 Phòng LAN: %s:%d  (%d/17 người)" % [NetworkManager.get_primary_lan_ip(), NetworkManager.active_port, pcnt]
	if _fullscreen_btn:
		_fullscreen_btn.text = "Toàn màn (F11): %s" % ("BẬT" if GameState.fullscreen else "TẮT")
	if _music_vol_slider:
		_music_vol_slider.set_value_no_signal(GameState.music_volume)
	if _music_vol_label:
		_music_vol_label.text = "Nhạc nền: %d%%" % int(round(GameState.music_volume))
	if _sfx_vol_slider:
		_sfx_vol_slider.set_value_no_signal(GameState.sfx_volume)
	if _sfx_vol_label:
		_sfx_vol_label.text = "Âm thanh (SFX): %d%%" % int(round(GameState.sfx_volume))


func _refresh_low_spec_btn() -> void:
	if _low_spec_btn:
		_low_spec_btn.text = "Máy yếu (F3): %s" % ("BẬT" if GameState.low_spec else "TẮT")


func _on_copy_room_info() -> void:
	var txt := ""
	if NetworkManager.online_room_code != "":
		txt = NetworkManager.online_room_code
	elif NetworkManager.upnp_external_ip != "":
		txt = "%s:%d" % [NetworkManager.upnp_external_ip, NetworkManager.active_port]
	else:
		txt = "%s:%d" % [NetworkManager.get_primary_lan_ip(), NetworkManager.active_port]
	DisplayServer.clipboard_set(txt)
	_show_toast("📋 Đã chép '%s' — gửi cho bạn bè dán vào Vào phòng!" % txt, C_GOOD)


# --- Màn hình mở đầu ---------------------------------------------------------

func _build_intro_panel() -> void:
	var o := _overlay_panel("PRIMAL LANDS", 560)
	_intro_panel = o.panel
	var vbox: VBoxContainer = o.vbox

	vbox.add_child(_paragraph(STORY_INTRO))

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var controls := _label(STORY_CONTROLS, 14, C_GOLD)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(controls)

	var start := _big_button("Bắt đầu sinh tồn")
	start.pressed.connect(_on_intro_dismissed)
	vbox.add_child(start)

	# Ẩn HUD trong-game khi còn ở màn mở đầu: trước đây thanh máu, banner mục
	# tiêu và hotbar vẫn sáng xuyên qua lớp phủ, chồng lên thẻ giới thiệu.
	_set_gameplay_hud_visible(false)


## Ẩn/hiện nhóm HUD chỉ có ý nghĩa khi đang chơi (không đụng tới toast,
## gợi ý tương tác... vì chúng tự bật/tắt theo ngữ cảnh).
func _set_gameplay_hud_visible(v: bool) -> void:
	for n in [_stats_panel, _info_panel, _hotbar_bar, _hint_label, _minimap]:
		if is_instance_valid(n):
			n.visible = v


func _on_intro_dismissed() -> void:
	_intro_panel.visible = false
	_set_gameplay_hud_visible(true)
	GameState.active = true
	TimeManager.active = true
	EventBus.play_sfx.emit(load("res://assets/sfx_ui.wav"), 0.9, -4.0)


## Bỏ qua màn mở đầu (dùng khi nạp file lưu)
func skip_intro() -> void:
	if _intro_panel:
		_intro_panel.visible = false
	_set_gameplay_hud_visible(true)
	GameState.active = true
	TimeManager.active = true


# --- Chết / thắng ------------------------------------------------------------

func _build_death_panel() -> void:
	var o := _overlay_panel("BẠN ĐÃ GỤC NGÃ", 556)
	_death_panel = o.panel
	var vbox: VBoxContainer = o.vbox
	vbox.add_theme_constant_override("separation", 10)

	# B5: Minh hoạ màn chết (520x240 pixel-art)
	if ResourceLoader.exists("res://assets/ui_death_banner.png"):
		var art := TextureRect.new()
		art.name = "DeathIllustration"
		art.texture = load("res://assets/ui_death_banner.png") as Texture2D
		art.custom_minimum_size = Vector2(520, 196)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(art)
		vbox.move_child(art, 0)

	vbox.add_child(_paragraph("Hòn đảo đã giữ bạn lại.\nNhưng lần này, bạn đã biết phải làm gì."))

	_death_warn_label = _paragraph("Bấm \"Hồi sinh tại Làng / Giường\" để tiếp tục ngay tại thế giới này, hoặc \"Thử lại từ đầu\" để chơi ván mới từ Đêm 1.")
	_death_warn_label.add_theme_color_override("font_color", Color("ff8f7a"))
	vbox.add_child(_death_warn_label)

	_death_stats_label = _label("", 13, C_GOLD)
	_death_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_death_stats_label.custom_minimum_size = Vector2(520, 0)
	vbox.add_child(_death_stats_label)

	_respawn_btn = _big_button("✚ Hồi sinh tại Làng / Giường")
	_respawn_btn.name = "RespawnButton"
	_respawn_btn.add_theme_color_override("font_color", C_GOOD)
	var r_sb := StyleBoxFlat.new()
	r_sb.bg_color = Color(0.14, 0.36, 0.22, 0.96)
	r_sb.set_corner_radius_all(6)
	r_sb.set_border_width_all(2)
	r_sb.border_color = Color("7ae582")
	r_sb.content_margin_top = 8
	r_sb.content_margin_bottom = 8
	var r_hv := r_sb.duplicate() as StyleBoxFlat
	r_hv.bg_color = r_sb.bg_color.lightened(0.15)
	_respawn_btn.add_theme_stylebox_override("normal", r_sb)
	_respawn_btn.add_theme_stylebox_override("hover", r_hv)
	_respawn_btn.add_theme_stylebox_override("pressed", r_hv)
	_respawn_btn.pressed.connect(_on_respawn_pressed)
	vbox.add_child(_respawn_btn)

	_death_retry_btn = _big_button("Thử lại từ đầu")
	_death_retry_btn.pressed.connect(_on_restart)
	vbox.add_child(_death_retry_btn)

	var menu := _big_button("Về menu chính")
	menu.pressed.connect(_on_quit_to_menu)
	vbox.add_child(menu)

	_death_panel.visible = false


func _build_downed_panel() -> void:
	_downed_panel = PanelContainer.new()
	_downed_panel.name = "DownedPanel"
	_downed_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_downed_panel.position = Vector2(-248, -222)
	_downed_panel.custom_minimum_size = Vector2(496, 122)
	var sb := _panel_style()
	sb.bg_color = Color(0.11, 0.05, 0.06, 0.94)
	sb.border_color = Color("ff6b6b")
	_downed_panel.add_theme_stylebox_override("panel", sb)
	_downed_panel.visible = false
	_root.add_child(_downed_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_downed_panel.add_child(box)

	var hdr := _label("✚ BẠN ĐÃ GỤC — CHỜ ĐỒNG ĐỘI CỨU!", 17, Color("ff8080"))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hdr)

	_downed_bar = ProgressBar.new()
	_downed_bar.custom_minimum_size = Vector2(456, 14)
	_downed_bar.max_value = GameState.DOWNED_DURATION
	_downed_bar.value = GameState.DOWNED_DURATION
	_downed_bar.show_percentage = false
	var b_bg := StyleBoxFlat.new()
	b_bg.bg_color = Color(0, 0, 0, 0.6)
	b_bg.set_corner_radius_all(4)
	var b_fill := StyleBoxFlat.new()
	b_fill.bg_color = Color("ff595e")
	b_fill.set_corner_radius_all(4)
	_downed_bar.add_theme_stylebox_override("background", b_bg)
	_downed_bar.add_theme_stylebox_override("fill", b_fill)
	box.add_child(_downed_bar)

	_downed_timer_label = _label("Còn 35 giây · Đồng đội lại gần bấm E hoặc Chuột phải để cứu dậy!", 12, C_TEXT)
	_downed_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_downed_timer_label)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 10)
	box.add_child(btns)

	_sos_btn = Button.new()
	_sos_btn.name = "SosButton"
	_sos_btn.text = "📣 Gọi cứu trợ (H)"
	_sos_btn.custom_minimum_size = Vector2(180, 34)
	_sos_btn.add_theme_font_size_override("font_size", 13)
	_sos_btn.add_theme_color_override("font_color", C_GOLD)
	_sos_btn.pressed.connect(_on_sos_pressed)
	btns.add_child(_sos_btn)

	_downed_respawn_btn = Button.new()
	_downed_respawn_btn.name = "DownedRespawnButton"
	_downed_respawn_btn.text = "✚ Hồi sinh ngay (Về Làng / Giường)"
	_downed_respawn_btn.custom_minimum_size = Vector2(260, 34)
	_downed_respawn_btn.add_theme_font_size_override("font_size", 13)
	_downed_respawn_btn.add_theme_color_override("font_color", C_GOOD)
	_downed_respawn_btn.pressed.connect(_on_respawn_pressed)
	btns.add_child(_downed_respawn_btn)


func _build_teammate_down_banner() -> void:
	_teammate_down_banner = PanelContainer.new()
	_teammate_down_banner.name = "TeammateDownBanner"
	_teammate_down_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_teammate_down_banner.position = Vector2(-280, 74)
	_teammate_down_banner.custom_minimum_size = Vector2(560, 34)
	_teammate_down_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.28, 0.05, 0.06, 0.92)
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(2)
	sb.border_color = Color("ff6b6b")
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	_teammate_down_banner.add_theme_stylebox_override("panel", sb)
	_teammate_down_banner.visible = false
	_root.add_child(_teammate_down_banner)

	_teammate_down_label = _label("", 13, Color("ffe5b4"))
	_teammate_down_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_teammate_down_banner.add_child(_teammate_down_label)


func _on_player_downed_changed(downed: bool) -> void:
	if _downed_panel:
		_downed_panel.visible = downed and not GameState.is_dead
	if downed:
		_craft_panel.visible = false
		_craft_open = false
		_inv_panel.visible = false
		_inv_open = false
		_close_shop()
		_close_food_shop()
		_sos_cooldown = 0.0


func _on_player_respawned() -> void:
	get_tree().paused = false
	_paused = false
	if _pause_panel:
		_pause_panel.visible = false
	if _death_panel:
		_death_panel.visible = false
	if _downed_panel:
		_downed_panel.visible = false
	_set_gameplay_hud_visible(true)


func _on_sos_pressed() -> void:
	if _sos_cooldown > 0.0:
		return
	_sos_cooldown = 4.0
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("broadcast_sos_ping"):
		world.call("broadcast_sos_ping")


func _on_respawn_pressed() -> void:
	_on_player_respawned()
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("respawn_local_player"):
		world.call("respawn_local_player")


func _update_downed_and_rescue_hud(dt: float) -> void:
	if _sos_cooldown > 0.0:
		_sos_cooldown = maxf(0.0, _sos_cooldown - dt)
	var world := get_tree().get_first_node_in_group("world")
	var raw_lp: Variant = world.get("local_player") if world else null
	var lp: Node2D = raw_lp if is_instance_valid(raw_lp) else null

	# 1) Bảng chờ đồng đội cứu của chính mình
	if _downed_panel:
		var show_d := GameState.is_downed and not GameState.is_dead
		_downed_panel.visible = show_d
		if show_d:
			var t_left := float(lp.get("_bleedout_timer")) if lp != null else GameState.DOWNED_DURATION
			if _downed_bar:
				_downed_bar.max_value = GameState.DOWNED_DURATION
				_downed_bar.value = clampf(t_left, 0.0, GameState.DOWNED_DURATION)
			if _downed_timer_label:
				_downed_timer_label.text = "Còn %d giây · Đồng đội lại gần bấm E / Chuột phải để cứu dậy!" % int(ceilf(maxf(0.0, t_left)))
			if _sos_btn:
				_sos_btn.disabled = _sos_cooldown > 0.0
				_sos_btn.text = ("📣 Chờ %ds..." % int(ceilf(_sos_cooldown))) if _sos_cooldown > 0.0 else "📣 Gọi cứu trợ (H)"

	# 2) Banner chỉ hướng đồng đội đang gục cần cứu
	if _teammate_down_banner and lp != null:
		var downed_peer: Node2D = null
		var best_d := INF
		for p_node in get_tree().get_nodes_in_group("player"):
			if p_node == lp or not is_instance_valid(p_node) or not (p_node is Node2D):
				continue
			if bool(p_node.get("is_downed")):
				var d := (p_node as Node2D).global_position.distance_squared_to(lp.global_position)
				if d < best_d:
					best_d = d
					downed_peer = p_node as Node2D
		if downed_peer != null:
			var dv := downed_peer.global_position - lp.global_position
			var dist_m := int(round(dv.length() / 24.0))
			var arrows := ["➡", "↘", "⬇", "↙", "⬅", "↖", "⬆", "↗"]
			var a_idx := posmod(int(round(dv.angle() / (TAU / 8.0))), 8)
			var zid := ZoneDB.zone_at_world_pos(downed_peer.global_position)
			var zshort := String(ZoneDB.ZONES.get(zid, {}).get("short", "Làng Bồ Câu"))
			var pname := String(downed_peer.get("display_name"))
			var sec_left := int(ceilf(maxf(0.0, float(downed_peer.get("_bleedout_timer")))))
			_teammate_down_label.text = "🆘 %s ĐANG GỤC (%ds)! (%s %dm · %s) — Lại gần bấm E để cứu!" % [pname, sec_left, arrows[a_idx], dist_m, zshort]
			_teammate_down_banner.visible = true
		else:
			_teammate_down_banner.visible = false
	elif _teammate_down_banner:
		_teammate_down_banner.visible = false


func _build_win_panel() -> void:
	var o := _overlay_panel("KẾT THÚC SINH TỒN — ĐƯỢC CỨU", 580)
	_win_panel = o.panel
	var vbox: VBoxContainer = o.vbox
	vbox.add_theme_constant_override("separation", 10)
	_win_title_label = vbox.get_child(0) as Label

	# B5: Minh hoạ màn thắng (520x240 pixel-art)
	if ResourceLoader.exists("res://assets/ui_win_banner.png"):
		var art := TextureRect.new()
		art.name = "WinIllustration"
		art.texture = load("res://assets/ui_win_banner.png") as Texture2D
		art.custom_minimum_size = Vector2(520, 180)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(art)
		vbox.move_child(art, 0)
	_win_body_label = _paragraph("Ánh lửa bùng lên, soi đỏ cả mặt biển.\n\nXa ngoài khơi, một đốm sáng nhỏ nhấp nháy trả lời.\n\nCon tàu tuần tra sẽ đến trước bình minh.")
	vbox.add_child(_win_body_label)

	_win_stats_label = _label("", 13, C_GOLD)
	_win_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_win_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_win_stats_label.custom_minimum_size = Vector2(540, 0)
	vbox.add_child(_win_stats_label)

	var freeplay := _big_button("Tiếp tục khám phá tự do")
	freeplay.add_theme_color_override("font_color", C_GOOD)
	freeplay.pressed.connect(_on_continue_freeplay)
	vbox.add_child(freeplay)

	var menu := _big_button("Về menu chính")
	menu.pressed.connect(_on_quit_to_menu)
	vbox.add_child(menu)

	_win_panel.visible = false


func _format_run_stats() -> String:
	return "Độ khó: %s · Sống sót: %d đêm · Di chuyển: %dm · Quái hạ: %d\nCây chặt: %d · Đá/Quặng: %d · Chế tạo: %d · Thú thuần: %d · T-Rex: %d" % [
		GameState.difficulty_name(),
		GameState.nights_survived,
		GameState.distance_meters(),
		GameState.enemies_slain,
		GameState.trees_chopped,
		GameState.stones_mined,
		GameState.items_crafted,
		GameState.animals_tamed,
		GameState.bosses_slain,
	]


func _show_death() -> void:
	_craft_panel.visible = false
	_craft_open = false
	if _downed_panel:
		_downed_panel.visible = false
	if _death_stats_label:
		_death_stats_label.text = _format_run_stats()
	var in_lan := GameState.is_lan_session()
	if _death_warn_label:
		if in_lan:
			_death_warn_label.text = "Không có ai kịp cứu bạn!\nBấm \"Hồi sinh tại Làng / Giường\" để quay lại sát cánh cùng đồng đội (giữ nguyên toàn bộ đồ đạc & công trình)."
		else:
			_death_warn_label.text = "Bấm \"Hồi sinh tại Làng / Giường\" để tiếp tục ngay tại thế giới này, hoặc \"Thử lại từ đầu\" để chơi ván mới từ Đêm 1."
	if _death_retry_btn:
		_death_retry_btn.visible = not in_lan
	_death_panel.visible = true
	if not in_lan:
		get_tree().paused = true


func _show_win() -> void:
	_craft_panel.visible = false
	_craft_open = false
	_win_panel.visible = true
	get_tree().paused = true
	var legendary := GameState.bosses_slain > 0
	if _win_title_label:
		_win_title_label.text = "KẾT THÚC HUYỀN THOẠI — CHINH PHỤC HÒN ĐẢO" if legendary else "KẾT THÚC SINH TỒN — ĐƯỢC CỨU"
	if _win_body_label:
		if legendary:
			_win_body_label.text = "Bạn không chỉ sống sót — bạn đã đánh bại Chúa Tể T-Rex và mang theo Bùa Cổ Đại huyền thoại!\n\nÁnh lửa tín hiệu rực sáng chân trời. Con tàu tuần tra tiến vào bờ đón người hùng cuối cùng của đoàn Rạng Đông."
		else:
			_win_body_label.text = "Ánh lửa bùng lên, soi đỏ cả mặt biển.\n\nXa ngoài khơi, một đốm sáng nhỏ nhấp nháy trả lời. Con tàu tuần tra đã nhìn thấy tín hiệu của bạn!\n(Mẹo: Hạ Chúa Tể T-Rex ở Đêm 3 để mở khoá Kết thúc Huyền Thoại!)"
	if _win_stats_label:
		_win_stats_label.text = _format_run_stats()


func _on_continue_freeplay() -> void:
	GameState.continue_freeplay()
	_win_panel.visible = false
	get_tree().paused = false
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("save_game"):
		world.save_game()
	_refresh_objective()
	GameState.message_requested.emit("Đã mở Chế độ Tự Do — chúc bạn khám phá vui vẻ!", C_GOOD)


func _on_restart() -> void:
	get_tree().paused = false
	_death_panel.visible = false
	_win_panel.visible = false
	EventBus.request_restart_game.emit()


func _on_quit_to_menu() -> void:
	# lưu trước khi rời màn chơi (nếu còn sống)
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("save_game"):
		world.save_game()
	get_tree().paused = false
	EventBus.request_back_to_menu.emit()


# --- Tiện ích dựng UI --------------------------------------------------------

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _paragraph(text: String) -> Label:
	var l := _label(text, 15, C_TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(480, 0)
	return l


func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_PANEL
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.55, 0.45, 0.28, 0.9)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb


func _overlay_panel(title: String, width: float = 520.0) -> Dictionary:
	# Control gốc full màn hình: lớp phủ tối + thẻ nội dung canh giữa
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(layer)

	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.03, 0.05, 0.62)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(width, 0)
	card.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var title_label := _label(title, 34, C_GOLD)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title_label)

	return {"panel": layer, "vbox": vbox}


func _big_button(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 46)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", C_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.20, 0.17, 0.13, 0.95)
	normal.set_corner_radius_all(6)
	normal.set_border_width_all(1)
	normal.border_color = Color(0.55, 0.45, 0.28, 0.9)
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", normal)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.31, 0.26, 0.17, 1.0)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.14, 0.12, 0.09, 1.0)
	btn.add_theme_stylebox_override("pressed", pressed)

	return btn
