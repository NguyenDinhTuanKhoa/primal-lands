# MainMenu.gd
extends Control

const RECOLOR_SHADER := preload("res://shaders/player_recolor.gdshader")
const MENU_VISTA_SHADER := preload("res://shaders/menu_vista.gdshader")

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
var _name_label: Label


func _ready() -> void:
	btn_continue.pressed.connect(_on_continue_pressed)
	btn_start.pressed.connect(_on_start_pressed)
	btn_quit.pressed.connect(_on_quit_pressed)
	btn_continue.visible = SaveGame.has_save()

	_build_backdrop()
	_build_main_layout()
	_style_main_buttons()
	_style_footer()


func _card_style(border_col: Color = Color(1.0, 0.84, 0.45, 0.42), bg_col: Color = Color(0.05, 0.07, 0.11, 0.82)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.border_color = border_col
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	sb.shadow_color = Color(0, 0, 0, 0.58)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 6)
	return sb


func _build_backdrop() -> void:
	# Bức tranh cảnh đảo hoàng hôn HD-2D có shader sống động (mặt biển lấp lánh, tia nắng, lửa trại)
	var vista := TextureRect.new()
	vista.name = "VistaBackdrop"
	if ResourceLoader.exists("res://assets/ui_menu_bg.png"):
		vista.texture = load("res://assets/ui_menu_bg.png") as Texture2D
	vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat := ShaderMaterial.new()
	vmat.shader = MENU_VISTA_SHADER
	vmat.set_shader_parameter("low_spec_mode", 1.0 if GameState.low_spec else 0.0)
	vista.material = vmat
	add_child(vista)
	move_child(vista, 1)

	# Dải mờ nhẹ ở đáy màn hình giúp dòng phím tắt luôn sắc nét
	var footer_scrim := ColorRect.new()
	footer_scrim.name = "FooterScrim"
	footer_scrim.color = Color(0.03, 0.04, 0.06, 0.52)
	footer_scrim.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer_scrim.offset_top = -38
	footer_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vista.add_child(footer_scrim)

	# Đom đóm ánh vàng bay nhẹ trong chiều hoàng hôn
	if not GameState.low_spec:
		var flies := CPUParticles2D.new()
		flies.name = "MenuFireflies"
		flies.position = Vector2(640, 380)
		flies.amount = 34
		flies.lifetime = 5.0
		flies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		flies.emission_rect_extents = Vector2(640, 340)
		flies.gravity = Vector2(4, -7)
		flies.initial_velocity_min = 6.0
		flies.initial_velocity_max = 18.0
		flies.spread = 180.0
		flies.scale_amount_min = 2.0
		flies.scale_amount_max = 3.8
		flies.color = Color(1.0, 0.88, 0.45, 0.72)
		vista.add_child(flies)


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
	card.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.84, 0.45, 0.62), Color(0.05, 0.08, 0.12, 0.86)))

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
	# Thẻ gọn: chỉ xem lại nhân vật đang chọn + nút mở màn hình chọn nhân vật.
	# Việc chọn nhân vật diễn ra ở màn hình CHỌN NHÂN VẬT khi bắt đầu vào đảo.
	var panel := PanelContainer.new()
	panel.name = "CharacterPanel"
	panel.custom_minimum_size = Vector2(300, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _card_style())

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	var header := Label.new()
	header.text = "NHÂN VẬT CỦA BẠN"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 16)
	header.add_theme_color_override("font_color", Color("ffd166"))
	box.add_child(header)

	# Khung xem trước nhân vật phóng to sắc nét
	var prev_wrap := PanelContainer.new()
	prev_wrap.custom_minimum_size = Vector2(0, 108)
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
	preview.custom_minimum_size = Vector2(100, 100)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.material = _preview_mat
	prev_center.add_child(preview)

	_char_label = Label.new()
	_char_label.name = "CharacterNameLabel"
	_char_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_char_label.add_theme_font_size_override("font_size", 17)
	_char_label.add_theme_color_override("font_color", Color("ffd166"))
	box.add_child(_char_label)

	_name_label = Label.new()
	_name_label.name = "PlayerNameLabel"
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 14)
	_name_label.add_theme_color_override("font_color", Color("efe8d8"))
	box.add_child(_name_label)

	var change_btn := Button.new()
	change_btn.name = "ChangeCharacterButton"
	change_btn.text = "Đổi nhân vật"
	change_btn.custom_minimum_size = Vector2(0, 40)
	change_btn.add_theme_font_size_override("font_size", 16)
	change_btn.pressed.connect(func() -> void:
		EventBus.request_open_character_select.emit("pick", "main")
	)
	box.add_child(change_btn)

	var hint := Label.new()
	hint.text = "Chọn nhân vật mỗi khi bắt đầu vào đảo."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color("9aa5b1"))
	box.add_child(hint)

	_refresh_character_preview()
	return panel


func _refresh_character_preview() -> void:
	if _preview_atlas:
		_preview_atlas.atlas = GameState.get_character_texture()
	if _char_label:
		_char_label.text = GameState.get_character_name()
	if _name_label:
		_name_label.text = GameState.player_name
	if _preview_mat:
		_preview_mat.set_shader_parameter("hair_color", GameState.hair_color)
		_preview_mat.set_shader_parameter("shirt_color", GameState.shirt_color)
		_preview_mat.set_shader_parameter("pants_color", GameState.pants_color)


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
	# Chọn nhân vật ngay khi bắt đầu vào đảo (màn hình CHỌN NHÂN VẬT).
	EventBus.request_open_character_select.emit("start", "main")


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_multiplayer_button_pressed() -> void:
	EventBus.request_start_multiplayer_menu.emit()
