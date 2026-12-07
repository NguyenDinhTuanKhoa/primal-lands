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
var _bars := {}
var _hotbar_slots := {}
var _objective_label: Label
var _zone_label: Label
var _status_label: Label
var _day_label: Label
var _clock_label: Label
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
var _craft_tab := "all"
var _craft_tab_btns := {}
var _chat_log: VBoxContainer
var _chat_input: LineEdit
var _inv_panel: PanelContainer
var _inv_grid: GridContainer
var _world_map_panel: PanelContainer
var _world_map_list: VBoxContainer
var _world_map_open := false
var _chest_panel: PanelContainer
var _chest_bag_grid: GridContainer
var _chest_box_grid: GridContainer
var _active_chest: Node = null
var _pause_panel: Control
var _low_spec_btn: Button
var _intro_panel: Control
var _death_panel: Control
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
	GameState.build_item_changed.connect(_refresh_build_banner)
	GameState.message_requested.connect(_show_toast)
	GameState.chat_received.connect(_on_chat_received)
	GameState.story_banner_requested.connect(_show_story_banner)
	GameState.player_died.connect(_show_death)
	GameState.game_won.connect(_show_win)
	EventBus.request_toggle_craft.connect(_toggle_craft)
	EventBus.request_toggle_pause.connect(_toggle_pause)
	EventBus.request_open_chest.connect(_open_chest)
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
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F3:
			GameState.toggle_low_spec()
			_refresh_low_spec_btn()
			get_viewport().set_input_as_handled()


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
	_build_pause_panel()
	_build_intro_panel()
	_build_death_panel()
	_build_win_panel()


func _build_stats() -> void:
	var panel := PanelContainer.new()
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
	_bars["warmth"] = _make_bar(box, "ẤM", Color("59b6e0"))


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
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.position = Vector2(-240, 10)
	panel.custom_minimum_size = Vector2(480, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.08, 0.62)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	_day_label = _label("NGÀY 1", 20, C_GOLD)
	_day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_day_label.add_theme_constant_override("outline_size", 5)
	_day_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	box.add_child(_day_label)

	_clock_label = _label("06:00", 13, C_DIM)
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_label.add_theme_constant_override("outline_size", 4)
	_clock_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	box.add_child(_clock_label)

	_zone_label = _label("📍 Làng Bồ Câu (Map Chính)", 14, Color("8ee88e"))
	_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_label.add_theme_constant_override("outline_size", 5)
	_zone_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	box.add_child(_zone_label)

	_status_label = _label("", 12, Color("8ce0ff"))
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_constant_override("outline_size", 4)
	_status_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_status_label.visible = false
	box.add_child(_status_label)

	_objective_label = _label("", 16, C_TEXT)
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_constant_override("outline_size", 5)
	_objective_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_objective_label.custom_minimum_size = Vector2(480, 0)
	box.add_child(_objective_label)


func _build_boss_bar() -> void:
	_boss_panel = PanelContainer.new()
	_boss_panel.name = "BossHealthPanel"
	_boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.position = Vector2(-210, 96)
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
	_toast_box.position = Vector2(18, 168)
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
	_hint_label = _label("Chuột/E đánh·phá  ·  Chuột phải đặt khối  ·  G đổi Map  ·  R cưỡi thú  ·  Enter chat  ·  Tab túi  ·  C chế tạo", 14, C_TEXT)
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


func _set_bar(key: String, value: float, max_value: float) -> void:
	var bar: ProgressBar = _bars.get(key)
	if bar:
		bar.max_value = max_value
		bar.value = value
		# nhấp nháy khi nguy hiểm
		var critical := value / max_value < 0.25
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
		var n := GameState.count(id)
		count_label.text = str(n) if n > 0 else ""
		var is_sel := (i == GameState.selected_slot)
		panel.modulate = Color.WHITE if (n > 0 or is_sel) else Color(1, 1, 1, 0.45)
		var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.border_color = C_GOLD if is_sel else Color(0, 0, 0, 0.65)
			sb.set_border_width_all(3 if is_sel else 2)
	if _craft_open:
		_refresh_craft_list()
	if _inv_open:
		_refresh_inventory_panel()
	if _chest_panel and _chest_panel.visible:
		_refresh_chest_panel()
	_refresh_build_banner(GameState.build_item)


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
	var txt := "📍 %s  ·  [G] Bản đồ 7 Vùng" % ZoneDB.zone_name(zid)
	if _zone_label.text != txt:
		_zone_label.text = txt
		_zone_label.add_theme_color_override("font_color", ZoneDB.zone_color(zid))


func _build_world_map_panel() -> void:
	_world_map_panel = PanelContainer.new()
	_world_map_panel.name = "WorldMapPanel"
	_world_map_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_world_map_panel.position = Vector2(-295, -260)
	_world_map_panel.custom_minimum_size = Vector2(590, 520)
	_world_map_panel.add_theme_stylebox_override("panel", _panel_style())
	_world_map_panel.visible = false
	_root.add_child(_world_map_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_world_map_panel.add_child(vbox)

	var title := _label("BẢN ĐỒ 7 VÙNG ĐẤT (DỊCH CHUYỂN NHANH)", 20, C_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(552, 405)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 10)
	scroll.add_child(margin)

	_world_map_list = VBoxContainer.new()
	_world_map_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_map_list.add_theme_constant_override("separation", 8)
	margin.add_child(_world_map_list)

	var close_btn := Button.new()
	close_btn.text = "Đóng (G)"
	close_btn.custom_minimum_size = Vector2(0, 36)
	close_btn.add_theme_font_size_override("font_size", 15)
	close_btn.pressed.connect(_toggle_world_map)
	vbox.add_child(close_btn)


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

	var world := get_tree().get_first_node_in_group("world")
	var raw_p: Variant = world.get("local_player") if world else null
	var p: Node2D = raw_p if is_instance_valid(raw_p) else null
	var cur_zid := ZoneDB.zone_at_world_pos(p.global_position) if p != null else "pigeon_village"

	for zid in ZoneDB.ZONE_ORDER:
		var cfg: Dictionary = ZoneDB.ZONES[zid]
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
	var label := _label(text, 15, color)
	label.add_theme_constant_override("outline_size", 5)
	_toast_box.add_child(label)

	while _toast_box.get_child_count() > 5:
		var oldest := _toast_box.get_child(0)
		_toast_box.remove_child(oldest)
		oldest.queue_free()

	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(label, "modulate:a", 0.0, 0.6)
	tw.tween_callback(label.queue_free)


# --- Bảng chế tạo ------------------------------------------------------------

func _build_craft_panel() -> void:
	_craft_panel = PanelContainer.new()
	_craft_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_craft_panel.position = Vector2(-464, -255)
	_craft_panel.custom_minimum_size = Vector2(444, 510)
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

	# danh sách dài hơn bảng -> cho cuộn để không tràn màn hình
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(408, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 14)
	scroll.add_child(margin)

	_craft_list = VBoxContainer.new()
	_craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft_list.add_theme_constant_override("separation", 10)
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
	_refresh_craft_list()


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


func _recipe_matches_tab(id: String) -> bool:
	if _craft_tab == "all":
		return true
	var recipe: Dictionary = ItemDB.RECIPES.get(id, {})
	if bool(recipe.get("requires_fire", false)):
		return _craft_tab == "cook"
	if id in ["farm", "seed", "trough", "beehive", "fish_pond"]:
		return _craft_tab == "farm"
	if GameState.is_buildable(id):
		return _craft_tab == "build"
	return _craft_tab == "gear"


func _refresh_craft_list() -> void:
	if not _craft_list:
		return
	for child in _craft_list.get_children():
		_craft_list.remove_child(child)
		child.queue_free()

	for id in ItemDB.recipe_ids():
		if _recipe_matches_tab(id):
			_craft_list.add_child(_make_recipe_row(id))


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

	var cost_parts: Array[String] = []
	for mat in cost.keys():
		var need := int(cost[mat])
		var have := GameState.count(mat)
		cost_parts.append("%s %d/%d" % [ItemDB.item_name(mat), have, need])
	var cost_label := _label("  ·  ".join(cost_parts), 14, Color("e5ded2"))
	info.add_child(cost_label)

	var desc := _label(String(recipe.get("desc", "")), 13, Color("bdb6a8"))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(228, 0)
	info.add_child(desc)

	var can := GameState.can_afford(cost)
	var req_nights := int(recipe.get("requires_nights", 0))
	var need_fire := bool(recipe.get("requires_fire", false)) and not GameState.near_fire
	var locked := (req_nights > 0 and GameState.nights_survived < req_nights) or need_fire
	if req_nights > 0 and GameState.nights_survived < req_nights:
		cost_label.text = "Cần sống qua %d đêm" % req_nights
		cost_label.add_theme_color_override("font_color", C_BAD)
	elif need_fire:
		cost_label.text += "  ·  Đứng gần Lửa trại"
		cost_label.add_theme_color_override("font_color", Color("ffb84d"))
	row.add_child(info)

	var btn := Button.new()
	btn.text = "Làm"
	btn.custom_minimum_size = Vector2(64, 38)
	btn.add_theme_font_size_override("font_size", 15)
	btn.disabled = locked or (recipe.get("unique", false) and GameState.count(id) > 0)
	if can and not btn.disabled:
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
	_inv_panel.position = Vector2(-230, -190)
	_inv_panel.custom_minimum_size = Vector2(460, 380)
	_inv_panel.add_theme_stylebox_override("panel", _panel_style())
	_inv_panel.visible = false
	_root.add_child(_inv_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_inv_panel.add_child(vbox)

	var title := _label("TÚI ĐỒ (Tab / I)", 20, C_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var sub := _label("Bấm vào khối xây dựng để cầm · Bấm vào đồ ăn để ăn", 12, C_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(424, 260)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_inv_grid = GridContainer.new()
	_inv_grid.columns = 5
	_inv_grid.add_theme_constant_override("h_separation", 8)
	_inv_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_inv_grid)

	var close := Button.new()
	close.text = "Đóng (Tab)"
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


func _refresh_inventory_panel() -> void:
	if not _inv_grid:
		return
	for c in _inv_grid.get_children():
		_inv_grid.remove_child(c)
		c.queue_free()

	var shown := 0
	for id in ItemDB.ITEMS.keys():
		var n := GameState.count(id)
		if n <= 0:
			continue
		shown += 1
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(76, 76)
		btn.tooltip_text = "%s (x%d)" % [ItemDB.item_name(id), n]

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
		lbl.custom_minimum_size = Vector2(70, 0)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(lbl)

		btn.pressed.connect(_on_inv_item_clicked.bind(id))
		_inv_grid.add_child(btn)

	if shown == 0:
		_inv_grid.add_child(_label("Túi đồ đang trống.", 14, C_DIM))


func _on_inv_item_clicked(id: String) -> void:
	if GameState.is_buildable(id):
		GameState.set_build_item(id)
		_toggle_inventory()
		return
	var hb := ItemDB.HOTBAR.find(id)
	if hb != -1:
		GameState.select_slot(hb)
		_toggle_inventory()
		return
	for f in ItemDB.FOODS:
		if f["id"] == id and GameState.remove_item(id, 1):
			GameState.hunger = minf(GameState.MAX_HUNGER, GameState.hunger + float(f["hunger"]))
			GameState.health = minf(GameState.MAX_HEALTH, GameState.health + float(f["health"]))
			GameState.stats_changed.emit()
			GameState.message_requested.emit("Đã ăn %s (+%d đói)" % [f["name"], int(f["hunger"])], C_GOLD)
			EventBus.play_sfx.emit(load("res://assets/sfx_eat.wav"), 1.0, -2.0)
			return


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


# --- Tạm dừng ----------------------------------------------------------------

func _build_pause_panel() -> void:
	var o := _overlay_panel("TẠM DỪNG")
	_pause_panel = o.panel
	var vbox: VBoxContainer = o.vbox

	vbox.add_child(_paragraph("Thế giới đang đợi bạn quay lại."))

	var resume := _big_button("Tiếp tục")
	resume.pressed.connect(_toggle_pause)
	vbox.add_child(resume)

	_low_spec_btn = _big_button("Chế độ Máy yếu (F3): TẮT")
	_low_spec_btn.pressed.connect(func() -> void:
		GameState.toggle_low_spec()
		_refresh_low_spec_btn()
	)
	vbox.add_child(_low_spec_btn)

	var menu := _big_button("Về menu chính")
	menu.pressed.connect(_on_quit_to_menu)
	vbox.add_child(menu)

	_pause_panel.visible = false


func _toggle_pause() -> void:
	if GameState.is_dead or GameState.has_won:
		return
	if _intro_panel.visible:
		return

	_paused = not _paused
	get_tree().paused = _paused
	_pause_panel.visible = _paused
	if _paused:
		_refresh_low_spec_btn()
	if _paused and _craft_open:
		_craft_open = false
		_craft_panel.visible = false


func _refresh_low_spec_btn() -> void:
	if _low_spec_btn:
		_low_spec_btn.text = "Chế độ Máy yếu (F3): %s" % ("BẬT" if GameState.low_spec else "TẮT")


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


func _on_intro_dismissed() -> void:
	_intro_panel.visible = false
	GameState.active = true
	TimeManager.active = true
	EventBus.play_sfx.emit(load("res://assets/sfx_ui.wav"), 0.9, -4.0)


## Bỏ qua màn mở đầu (dùng khi nạp file lưu)
func skip_intro() -> void:
	if _intro_panel:
		_intro_panel.visible = false
	GameState.active = true
	TimeManager.active = true


# --- Chết / thắng ------------------------------------------------------------

func _build_death_panel() -> void:
	var o := _overlay_panel("BẠN ĐÃ GỤC NGÃ")
	_death_panel = o.panel
	var vbox: VBoxContainer = o.vbox
	vbox.add_child(_paragraph("Hòn đảo đã giữ bạn lại.\nNhưng lần này, bạn đã biết phải làm gì."))

	var retry := _big_button("Thử lại từ đầu")
	retry.pressed.connect(_on_restart)
	vbox.add_child(retry)

	var menu := _big_button("Về menu chính")
	menu.pressed.connect(_on_quit_to_menu)
	vbox.add_child(menu)

	_death_panel.visible = false


func _build_win_panel() -> void:
	var o := _overlay_panel("KẾT THÚC SINH TỒN — ĐƯỢC CỨU", 600)
	_win_panel = o.panel
	var vbox: VBoxContainer = o.vbox
	_win_title_label = vbox.get_child(0) as Label
	_win_body_label = _paragraph("Ánh lửa bùng lên, soi đỏ cả mặt biển.\n\nXa ngoài khơi, một đốm sáng nhỏ nhấp nháy trả lời.\n\nCon tàu tuần tra sẽ đến trước bình minh.")
	vbox.add_child(_win_body_label)

	_win_stats_label = _label("", 15, C_GOLD)
	_win_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_win_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_win_stats_label.custom_minimum_size = Vector2(540, 0)
	vbox.add_child(_win_stats_label)

	var menu := _big_button("Về menu chính")
	menu.pressed.connect(_on_quit_to_menu)
	vbox.add_child(menu)

	_win_panel.visible = false


func _show_death() -> void:
	_craft_panel.visible = false
	_craft_open = false
	_death_panel.visible = true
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
		_win_stats_label.text = "Độ khó: %s  ·  Sống sót: %d đêm  ·  Vật nuôi/Khủng long: %d\nRương Cổ Đại: %d  ·  Trùm T-Rex đã hạ: %d  ·  Nhật ký: %d" % [
			GameState.difficulty_name(),
			GameState.nights_survived,
			GameState.animals_tamed,
			GameState.ruins_opened,
			GameState.bosses_slain,
			GameState.lore_unlocked.size(),
		]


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
