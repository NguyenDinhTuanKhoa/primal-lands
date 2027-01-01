# MainMenu.gd
extends Control

const RECOLOR_SHADER := preload("res://shaders/player_recolor.gdshader")

@onready var old_vbox: VBoxContainer = $VBoxContainer
@onready var title_lbl: Label = $VBoxContainer/Title
@onready var subtitle_lbl: Label = $VBoxContainer/Subtitle
@onready var spacer_ctl: Control = $VBoxContainer/Spacer
@onready var btn_continue: Button = $VBoxContainer/ContinueButton
@onready var btn_start: Button = $VBoxContainer/StartButton
@onready var btn_multi: Button = $VBoxContainer/MultiplayerButton
@onready var btn_quit: Button = $VBoxContainer/QuitButton
@onready var bg_rect: ColorRect = $Background
@onready var footer_lbl: Label = $Footer

var _diff_btn: Button
var _low_spec_btn: Button
var _vol_label: Label
var _preview_mat: ShaderMaterial
var _preview_atlas: AtlasTexture
var _char_label: Label
var _swatch_btns := {"hair": [], "shirt": [], "pants": []}


func _ready() -> void:
	btn_continue.pressed.connect(_on_continue_pressed)
	btn_start.pressed.connect(_on_start_pressed)
	btn_quit.pressed.connect(_on_quit_pressed)
	btn_continue.visible = SaveGame.has_save()

	_build_backdrop()
	_build_main_layout()
	_style_main_buttons()
	_style_footer()


func _card_style(border_col: Color = Color(1.0, 0.82, 0.40, 0.35), bg_col: Color = Color(0.06, 0.09, 0.13, 0.90)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(2)
	sb.border_color = border_col
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb


func _build_backdrop() -> void:
	# Bầu trời rừng đêm hoàng hôn có chiều sâu (không còn đen sì trơn)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.05, 0.09, 0.16, 1.0),
		Color(0.09, 0.17, 0.22, 1.0),
		Color(0.14, 0.26, 0.23, 1.0),
		Color(0.19, 0.29, 0.18, 1.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.42, 0.78, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 64
	gtex.height = 256
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)

	var sky := TextureRect.new()
	sky.name = "JungleSky"
	sky.texture = gtex
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	move_child(sky, 1)

	# Dải nền cỏ tối ở đáy màn hình (luôn neo chặt đáy ở mọi độ phân giải)
	var ground_band := ColorRect.new()
	ground_band.name = "GroundBand"
	ground_band.color = Color(0.08, 0.15, 0.11, 0.92)
	ground_band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	ground_band.offset_top = -92
	ground_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_child(ground_band)

	var grass_line := ColorRect.new()
	grass_line.color = Color(0.24, 0.44, 0.26, 0.85)
	grass_line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	grass_line.offset_bottom = 4
	grass_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_band.add_child(grass_line)

	# Cụm rừng & khủng long neo góc dưới TRÁI
	var left_scene := HBoxContainer.new()
	left_scene.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	left_scene.offset_left = 20
	left_scene.offset_top = -175
	left_scene.offset_right = 340
	left_scene.offset_bottom = -28
	left_scene.alignment = BoxContainer.ALIGNMENT_BEGIN
	left_scene.add_theme_constant_override("separation", 6)
	left_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_child(left_scene)
	_add_prop_rect(left_scene, "res://assets/giant_fern.png", Vector2(106, 132), false)
	_add_prop_rect(left_scene, "res://assets/triceratops.png", Vector2(118, 96), true)

	# Cụm tàn tích & T-Rex neo góc dưới PHẢI
	var right_scene := HBoxContainer.new()
	right_scene.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	right_scene.offset_left = -340
	right_scene.offset_top = -182
	right_scene.offset_right = -20
	right_scene.offset_bottom = -28
	right_scene.alignment = BoxContainer.ALIGNMENT_END
	right_scene.add_theme_constant_override("separation", 8)
	right_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_child(right_scene)
	_add_prop_rect(right_scene, "res://assets/ancient_chest.png", Vector2(82, 76), false)
	_add_prop_rect(right_scene, "res://assets/boss_rex.png", Vector2(150, 128), false)

	# Đom đóm bay nhẹ
	if not GameState.low_spec:
		var flies := CPUParticles2D.new()
		flies.name = "MenuFireflies"
		flies.position = Vector2(640, 360)
		flies.amount = 28
		flies.lifetime = 4.5
		flies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		flies.emission_rect_extents = Vector2(640, 340)
		flies.gravity = Vector2(0, -6)
		flies.initial_velocity_min = 6.0
		flies.initial_velocity_max = 18.0
		flies.spread = 180.0
		flies.scale_amount_min = 2.0
		flies.scale_amount_max = 3.6
		flies.color = Color(1.0, 0.90, 0.45, 0.62)
		sky.add_child(flies)


func _add_prop_rect(parent: Control, path: String, min_sz: Vector2, flip_h: bool) -> void:
	if not ResourceLoader.exists(path):
		return
	var tr := TextureRect.new()
	tr.texture = load(path)
	tr.custom_minimum_size = min_sz
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.flip_h = flip_h
	tr.size_flags_vertical = Control.SIZE_SHRINK_END
	tr.modulate = Color(0.92, 0.96, 0.90, 0.92)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tr)


func _build_main_layout() -> void:
	# Ẩn spacer cũ & dùng bố cục CenterContainer -> VBox(Header + 3 Cột cân đối)
	if spacer_ctl:
		spacer_ctl.visible = false

	var center := CenterContainer.new()
	center.name = "MainLayoutCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -38
	add_child(center)

	var outer := VBoxContainer.new()
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_theme_constant_override("separation", 24)
	center.add_child(outer)

	# --- Header tiêu đề ---
	var header_box := VBoxContainer.new()
	header_box.alignment = BoxContainer.ALIGNMENT_CENTER
	header_box.add_theme_constant_override("separation", 6)
	outer.add_child(header_box)

	title_lbl.reparent(header_box)
	title_lbl.add_theme_font_size_override("font_size", 62)
	title_lbl.add_theme_color_override("font_color", Color("ffd166"))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.09, 1.0))
	title_lbl.add_theme_constant_override("outline_size", 10)

	subtitle_lbl.reparent(header_box)
	subtitle_lbl.text = "Sống sót · Xây nhà · Thuần hoá Khủng long · Chinh phục Chúa Tể T-Rex"
	subtitle_lbl.add_theme_font_size_override("font_size", 16)
	subtitle_lbl.add_theme_color_override("font_color", Color("e6dfd1"))
	subtitle_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	subtitle_lbl.add_theme_constant_override("outline_size", 4)

	# --- 3 Cột cân đối ở giữa màn hình ---
	var cols := HBoxContainer.new()
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	cols.add_theme_constant_override("separation", 24)
	outer.add_child(cols)

	cols.add_child(_make_character_card())
	cols.add_child(_make_menu_card())
	cols.add_child(_make_settings_card())

	if old_vbox:
		old_vbox.visible = false


func _make_menu_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "MenuCard"
	card.custom_minimum_size = Vector2(360, 0)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.82, 0.40, 0.50), Color(0.06, 0.09, 0.13, 0.92)))

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	for b in [btn_continue, btn_start, btn_multi, btn_quit]:
		b.reparent(box)
		b.custom_minimum_size = Vector2(320, 54)
		b.add_theme_font_size_override("font_size", 22)

	return card


func _make_character_card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "CharacterPanel"
	panel.custom_minimum_size = Vector2(320, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _card_style())

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var header := Label.new()
	header.text = "NHÂN VẬT CỦA BẠN"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", Color("ffd166"))
	box.add_child(header)

	var name_input := LineEdit.new()
	name_input.name = "PlayerNameEdit"
	name_input.placeholder_text = "Nhập tên nhân vật..."
	name_input.text = GameState.player_name
	name_input.max_length = 16
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_input.custom_minimum_size = Vector2(0, 32)
	name_input.add_theme_font_size_override("font_size", 14)
	name_input.text_changed.connect(func(txt: String) -> void:
		GameState.set_player_name(txt)
	)
	box.add_child(name_input)

	# Hàng chọn 5 lớp nhân vật chơi mới (◀ Nhân vật ▶)
	var char_row := HBoxContainer.new()
	char_row.add_theme_constant_override("separation", 6)
	box.add_child(char_row)

	var prev_char_btn := Button.new()
	prev_char_btn.name = "PrevCharButton"
	prev_char_btn.text = "◀"
	prev_char_btn.custom_minimum_size = Vector2(32, 30)
	prev_char_btn.pressed.connect(func() -> void:
		GameState.cycle_character(-1)
		_refresh_character_preview()
	)
	char_row.add_child(prev_char_btn)

	_char_label = Label.new()
	_char_label.name = "CharacterNameLabel"
	_char_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_char_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_char_label.add_theme_font_size_override("font_size", 14)
	_char_label.add_theme_color_override("font_color", Color("ffd166"))
	char_row.add_child(_char_label)

	var next_char_btn := Button.new()
	next_char_btn.name = "NextCharButton"
	next_char_btn.text = "▶"
	next_char_btn.custom_minimum_size = Vector2(32, 30)
	next_char_btn.pressed.connect(func() -> void:
		GameState.cycle_character(1)
		_refresh_character_preview()
	)
	char_row.add_child(next_char_btn)

	# Khung xem trước nhân vật phóng to sắc nét
	var prev_wrap := PanelContainer.new()
	prev_wrap.custom_minimum_size = Vector2(0, 96)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.11, 0.17, 0.19, 0.95)
	p_sb.set_corner_radius_all(8)
	p_sb.set_border_width_all(1)
	p_sb.border_color = Color(1.0, 0.82, 0.40, 0.25)
	prev_wrap.add_theme_stylebox_override("panel", p_sb)
	box.add_child(prev_wrap)

	var prev_center := CenterContainer.new()
	prev_wrap.add_child(prev_center)

	_preview_atlas = AtlasTexture.new()
	_preview_atlas.atlas = GameState.get_character_texture()
	_preview_atlas.region = Rect2(0, 0, 64, 64)

	_preview_mat = ShaderMaterial.new()
	_preview_mat.shader = RECOLOR_SHADER
	_preview_mat.set_shader_parameter("enable_rim", 0.0)

	var preview := TextureRect.new()
	preview.name = "CharacterPreview"
	preview.texture = _preview_atlas
	preview.custom_minimum_size = Vector2(92, 92)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.material = _preview_mat
	prev_center.add_child(preview)

	_add_color_row(box, "Màu tóc", "hair", GameState.HAIR_PALETTE)
	_add_color_row(box, "Màu áo", "shirt", GameState.SHIRT_PALETTE)
	_add_color_row(box, "Màu quần", "pants", GameState.PANTS_PALETTE)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	box.add_child(btn_row)

	var rand_btn := Button.new()
	rand_btn.text = "Ngẫu nhiên"
	rand_btn.custom_minimum_size = Vector2(0, 34)
	rand_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rand_btn.add_theme_font_size_override("font_size", 14)
	rand_btn.pressed.connect(func() -> void:
		GameState.set_character_id(GameState.CHARACTER_ORDER.pick_random())
		var h := Color(GameState.HAIR_PALETTE.pick_random())
		var s := Color(GameState.SHIRT_PALETTE.pick_random())
		var p := Color(GameState.PANTS_PALETTE.pick_random())
		GameState.set_appearance(h, s, p)
		_refresh_character_preview()
	)
	btn_row.add_child(rand_btn)

	var reset_btn := Button.new()
	reset_btn.text = "Mặc định"
	reset_btn.custom_minimum_size = Vector2(0, 34)
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.add_theme_font_size_override("font_size", 14)
	reset_btn.pressed.connect(func() -> void:
		GameState.set_character_id("explorer")
		GameState.set_appearance(Color("0047aa"), Color("1c75fd"), Color("4d2689"))
		_refresh_character_preview()
	)
	btn_row.add_child(reset_btn)

	_refresh_character_preview()
	return panel


func _add_color_row(parent: VBoxContainer, title_text: String, part: String, palette: Array[String]) -> void:
	var lbl := Label.new()
	lbl.text = title_text
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color("efe8d8"))
	parent.add_child(lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	parent.add_child(row)

	for hex in palette:
		var col := Color(hex)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(28, 26)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.set_meta("hex", hex)
		btn.pressed.connect(func() -> void:
			var h := col if part == "hair" else GameState.hair_color
			var s := col if part == "shirt" else GameState.shirt_color
			var p := col if part == "pants" else GameState.pants_color
			GameState.set_appearance(h, s, p)
			_refresh_character_preview()
		)
		row.add_child(btn)
		_swatch_btns[part].append(btn)


func _refresh_character_preview() -> void:
	if _preview_atlas:
		_preview_atlas.atlas = GameState.get_character_texture()
	if _char_label:
		_char_label.text = GameState.get_character_name()
	if _preview_mat:
		_preview_mat.set_shader_parameter("hair_color", GameState.hair_color)
		_preview_mat.set_shader_parameter("shirt_color", GameState.shirt_color)
		_preview_mat.set_shader_parameter("pants_color", GameState.pants_color)

	var cur := {
		"hair": GameState.hair_color.to_html(false).to_lower(),
		"shirt": GameState.shirt_color.to_html(false).to_lower(),
		"pants": GameState.pants_color.to_html(false).to_lower(),
	}
	for part in ["hair", "shirt", "pants"]:
		for b in _swatch_btns[part]:
			var btn := b as Button
			var hex := String(btn.get_meta("hex")).to_lower()
			var active := (hex == String(cur[part]))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(hex)
			sb.set_corner_radius_all(5)
			sb.set_border_width_all(3 if active else 1)
			sb.border_color = Color("ffd166") if active else Color(0, 0, 0, 0.75)
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb)
			btn.add_theme_stylebox_override("pressed", sb)


func _make_settings_card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "SettingsPanel"
	panel.custom_minimum_size = Vector2(316, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _card_style())

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var header := Label.new()
	header.text = "TUỲ CHỈNH NHANH"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", Color("ffd166"))
	box.add_child(header)

	_diff_btn = Button.new()
	_diff_btn.name = "DifficultyButton"
	_diff_btn.custom_minimum_size = Vector2(0, 40)
	_diff_btn.add_theme_font_size_override("font_size", 15)
	_diff_btn.pressed.connect(func() -> void:
		GameState.cycle_difficulty()
		_refresh_settings_labels()
	)
	box.add_child(_diff_btn)

	var vol_box := VBoxContainer.new()
	vol_box.add_theme_constant_override("separation", 4)
	box.add_child(vol_box)

	var cur_pct := GameState.master_volume

	_vol_label = Label.new()
	_vol_label.text = "Âm lượng tổng: %d%%" % int(round(cur_pct))
	_vol_label.add_theme_font_size_override("font_size", 14)
	_vol_label.add_theme_color_override("font_color", Color("efe8d8"))
	vol_box.add_child(_vol_label)

	var slider := HSlider.new()
	slider.name = "VolumeSlider"
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.value = cur_pct
	slider.value_changed.connect(func(val: float) -> void:
		_vol_label.text = "Âm lượng tổng: %d%%" % int(round(val))
		GameState.set_master_volume(val)
	)
	vol_box.add_child(slider)

	_low_spec_btn = Button.new()
	_low_spec_btn.name = "LowSpecButton"
	_low_spec_btn.custom_minimum_size = Vector2(0, 38)
	_low_spec_btn.add_theme_font_size_override("font_size", 14)
	_low_spec_btn.pressed.connect(func() -> void:
		GameState.toggle_low_spec()
		_refresh_settings_labels()
	)
	box.add_child(_low_spec_btn)

	# Hộp phím tắt gọn gàng dễ đọc
	var tips_panel := PanelContainer.new()
	var t_sb := StyleBoxFlat.new()
	t_sb.bg_color = Color(0.04, 0.06, 0.09, 0.72)
	t_sb.set_corner_radius_all(8)
	t_sb.content_margin_left = 10
	t_sb.content_margin_right = 10
	t_sb.content_margin_top = 8
	t_sb.content_margin_bottom = 8
	tips_panel.add_theme_stylebox_override("panel", t_sb)
	box.add_child(tips_panel)

	var tips := Label.new()
	tips.text = "Mẹo nhanh:\n• G: Bản đồ 7 Vùng  ·  C: Chế tạo  ·  O: Mục tiêu\n• R: Cưỡi thú  ·  Tab: Túi (X vứt đồ)\n• F11: Toàn màn hình  ·  F3: Máy yếu"
	tips.add_theme_font_size_override("font_size", 13)
	tips.add_theme_color_override("font_color", Color("c9c2b4"))
	tips_panel.add_child(tips)

	_refresh_settings_labels()
	return panel


func _style_main_buttons() -> void:
	for b in [btn_continue, btn_start, btn_multi, btn_quit]:
		if b == null:
			continue
		var normal := StyleBoxFlat.new()
		normal.set_corner_radius_all(9)
		normal.set_border_width_all(2)
		if b == btn_start:
			normal.bg_color = Color(0.16, 0.42, 0.28, 0.96)
			normal.border_color = Color("7ae582")
			b.add_theme_color_override("font_color", Color.WHITE)
		elif b == btn_continue:
			normal.bg_color = Color(0.45, 0.31, 0.10, 0.96)
			normal.border_color = Color("ffd166")
			b.add_theme_color_override("font_color", Color("fff3c4"))
		elif b == btn_multi:
			normal.bg_color = Color(0.14, 0.24, 0.38, 0.94)
			normal.border_color = Color("6ec1ff")
			b.add_theme_color_override("font_color", Color.WHITE)
		else:
			normal.bg_color = Color(0.16, 0.14, 0.16, 0.90)
			normal.border_color = Color(0.55, 0.38, 0.38, 0.70)
			b.add_theme_color_override("font_color", Color("e6d5d5"))

		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = normal.bg_color.lightened(0.16)
		hover.border_color = Color("ffd166")
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", hover)


func _style_footer() -> void:
	if not footer_lbl:
		return
	footer_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer_lbl.offset_left = 0
	footer_lbl.offset_right = 0
	footer_lbl.offset_top = -30
	footer_lbl.offset_bottom = -6
	footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_lbl.add_theme_font_size_override("font_size", 14)
	footer_lbl.add_theme_color_override("font_color", Color("d8d2c5"))
	footer_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	footer_lbl.add_theme_constant_override("outline_size", 4)
	footer_lbl.text = "WASD di chuyển  ·  Chuột trái/E khai thác & đánh  ·  Chuột phải đặt khối  ·  R cưỡi khủng long  ·  C chế tạo"


func _refresh_settings_labels() -> void:
	if _diff_btn:
		_diff_btn.text = "Độ khó: %s" % GameState.difficulty_name()
		var col := Color("8ee88e") if GameState.difficulty == 0 else (Color("ff7b7b") if GameState.difficulty == 2 else Color("ffd166"))
		_diff_btn.add_theme_color_override("font_color", col)
	if _low_spec_btn:
		_low_spec_btn.text = "Đồ họa: %s" % ("Máy yếu (Tăng FPS)" if GameState.low_spec else "Đầy đủ")


func _on_continue_pressed() -> void:
	EventBus.request_continue_game.emit()


func _on_start_pressed() -> void:
	SaveGame.erase()
	EventBus.request_start_singleplayer.emit()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_multiplayer_button_pressed() -> void:
	EventBus.request_start_multiplayer_menu.emit()
