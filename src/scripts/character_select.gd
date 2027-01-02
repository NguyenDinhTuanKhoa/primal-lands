extends Control

## Màn hình CHỌN NHÂN VẬT khi bắt đầu vào đảo (mode "start") hoặc khi bấm
## "Đổi nhân vật" từ menu chính / menu chơi chung (mode "pick").
## - mode == "start": bấm "BẮT ĐẦU" -> xoá file lưu cũ và vào ván đơn mới.
## - mode == "pick": bấm "XONG" -> quay lại menu đã mở màn này
##   (return_to == "main" -> menu chính, "multi" -> menu chơi chung).

const RECOLOR_SHADER := preload("res://shaders/player_recolor.gdshader")
const MENU_VISTA_SHADER := preload("res://shaders/menu_vista.gdshader")
const C_GOLD := Color("ffd166")
const C_TEXT := Color("efe8d8")
const C_DIM := Color("9aa5b1")
const C_OK := Color("8ee88e")

var mode := "start"
var return_to := "main"

var _cards := {}          # cid -> {"panel": PanelContainer, "label": Label, "mark": Label, "mat": ShaderMaterial}
var _swatch_btns := {"hair": [], "shirt": [], "pants": []}
var _name_edit: LineEdit
var _primary_btn: Button
var _subtitle: Label


func _ready() -> void:
	_build_backdrop()
	_build_layout()
	_refresh_all()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
		return
	# Phím trái/phải đổi nhanh nhân vật khi không gõ chữ
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		if get_viewport().gui_get_focus_owner() is LineEdit:
			return
		get_viewport().set_input_as_handled()
		var step := -1 if event.is_action_pressed("ui_left") else 1
		GameState.cycle_character(step)
		_apply_character_signature_colors(GameState.character_id)
		_refresh_all()


func _card_style(border_col: Color, bg_col: Color, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(border_w)
	sb.border_color = border_col
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.52)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb


func _build_backdrop() -> void:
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
	move_child(vista, 0)

	# Lớp tối rất nhẹ để 8 thẻ nhân vật nổi bật hẳn lên trên bức tranh cảnh đảo
	var scrim := ColorRect.new()
	scrim.name = "SoftScrim"
	scrim.color = Color(0.03, 0.05, 0.09, 0.36)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vista.add_child(scrim)

	if not GameState.low_spec:
		var flies := CPUParticles2D.new()
		flies.name = "SelectFireflies"
		flies.position = Vector2(640, 360)
		flies.amount = 24
		flies.lifetime = 5.0
		flies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		flies.emission_rect_extents = Vector2(640, 340)
		flies.gravity = Vector2(3, -6)
		flies.initial_velocity_min = 5.0
		flies.initial_velocity_max = 15.0
		flies.spread = 180.0
		flies.scale_amount_min = 2.0
		flies.scale_amount_max = 3.4
		flies.color = Color(1.0, 0.88, 0.45, 0.60)
		vista.add_child(flies)


func _build_layout() -> void:
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -8
	add_child(center)

	var col := VBoxContainer.new()
	col.name = "Column"
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	center.add_child(col)

	var title := Label.new()
	title.name = "Title"
	title.text = "CHỌN NHÂN VẬT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", C_GOLD)
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.09, 1.0))
	title.add_theme_constant_override("outline_size", 8)
	col.add_child(title)

	_subtitle = Label.new()
	_subtitle.name = "Subtitle"
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_size_override("font_size", 14)
	_subtitle.add_theme_color_override("font_color", Color("f2ece1"))
	_subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.90))
	_subtitle.add_theme_constant_override("outline_size", 4)
	if mode == "start":
		_subtitle.text = "Chọn 1 trong 8 nhân vật rồi bấm BẮT ĐẦU để bước vào hòn đảo"
	else:
		_subtitle.text = "Bấm vào thẻ nhân vật để chọn · phím ◀ ▶ để đổi nhanh"
	col.add_child(_subtitle)

	# --- Lưới 2x4 gồm đầy đủ 8 nhân vật (cả Trưởng Làng, Thiện Xạ, Thợ Mỏ) ---
	var cards_grid := GridContainer.new()
	cards_grid.name = "CharacterCards"
	cards_grid.columns = 4
	cards_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cards_grid.add_theme_constant_override("h_separation", 12)
	cards_grid.add_theme_constant_override("v_separation", 10)
	col.add_child(cards_grid)
	for cid in GameState.CHARACTER_ORDER:
		cards_grid.add_child(_make_character_card(cid))

	# --- Tên + màu sắc + nút ngẫu nhiên/mặc định ---
	var custom_row := HBoxContainer.new()
	custom_row.name = "CustomRow"
	custom_row.alignment = BoxContainer.ALIGNMENT_CENTER
	custom_row.add_theme_constant_override("separation", 16)
	col.add_child(custom_row)

	var custom_panel := PanelContainer.new()
	custom_panel.name = "CustomPanel"
	custom_panel.custom_minimum_size = Vector2(560, 0)
	custom_panel.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.82, 0.40, 0.38), Color(0.05, 0.08, 0.12, 0.86)))
	custom_row.add_child(custom_panel)

	var cbox := VBoxContainer.new()
	cbox.add_theme_constant_override("separation", 4)
	custom_panel.add_child(cbox)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	cbox.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "Tên nhân vật"
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", C_TEXT)
	name_lbl.custom_minimum_size = Vector2(96, 0)
	name_row.add_child(name_lbl)

	_name_edit = LineEdit.new()
	_name_edit.name = "PlayerNameEdit"
	_name_edit.placeholder_text = "Nhập tên nhân vật..."
	_name_edit.text = GameState.player_name
	_name_edit.max_length = 16
	_name_edit.custom_minimum_size = Vector2(0, 32)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.add_theme_font_size_override("font_size", 14)
	_name_edit.text_changed.connect(func(txt: String) -> void:
		GameState.set_player_name(txt)
	)
	name_row.add_child(_name_edit)

	_add_color_row(cbox, "Màu tóc", "hair", GameState.HAIR_PALETTE)
	_add_color_row(cbox, "Màu áo", "shirt", GameState.SHIRT_PALETTE)
	_add_color_row(cbox, "Màu quần", "pants", GameState.PANTS_PALETTE)

	var side_panel := PanelContainer.new()
	side_panel.name = "SidePanel"
	side_panel.custom_minimum_size = Vector2(190, 0)
	side_panel.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.82, 0.40, 0.35), Color(0.06, 0.09, 0.13, 0.90)))
	custom_row.add_child(side_panel)

	var sbox := VBoxContainer.new()
	sbox.alignment = BoxContainer.ALIGNMENT_CENTER
	sbox.add_theme_constant_override("separation", 10)
	side_panel.add_child(sbox)

	var rand_btn := Button.new()
	rand_btn.name = "RandomButton"
	rand_btn.text = "Ngẫu nhiên"
	rand_btn.custom_minimum_size = Vector2(0, 38)
	rand_btn.add_theme_font_size_override("font_size", 15)
	rand_btn.pressed.connect(_on_random_pressed)
	sbox.add_child(rand_btn)

	var reset_btn := Button.new()
	reset_btn.name = "ResetButton"
	reset_btn.text = "Mặc định"
	reset_btn.custom_minimum_size = Vector2(0, 38)
	reset_btn.add_theme_font_size_override("font_size", 15)
	reset_btn.pressed.connect(_on_reset_pressed)
	sbox.add_child(reset_btn)

	# --- Nút Quay lại / Bắt đầu ---
	var btn_row := HBoxContainer.new()
	btn_row.name = "ButtonRow"
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 24)
	col.add_child(btn_row)

	var back_btn := Button.new()
	back_btn.name = "BackButton"
	back_btn.text = "◀ Quay lại"
	back_btn.custom_minimum_size = Vector2(210, 44)
	back_btn.add_theme_font_size_override("font_size", 18)
	back_btn.pressed.connect(_on_back_pressed)
	btn_row.add_child(back_btn)

	_primary_btn = Button.new()
	_primary_btn.name = "PrimaryButton"
	_primary_btn.text = "BẮT ĐẦU  ▶" if mode == "start" else "XONG  ✓"
	_primary_btn.custom_minimum_size = Vector2(290, 44)
	_primary_btn.add_theme_font_size_override("font_size", 20)
	var p_normal := StyleBoxFlat.new()
	p_normal.set_corner_radius_all(9)
	p_normal.set_border_width_all(2)
	p_normal.bg_color = Color(0.16, 0.42, 0.28, 0.96) if mode == "start" else Color(0.20, 0.30, 0.44, 0.96)
	p_normal.border_color = Color("7ae582") if mode == "start" else Color("6ec1ff")
	var p_hover := p_normal.duplicate() as StyleBoxFlat
	p_hover.bg_color = p_normal.bg_color.lightened(0.16)
	p_hover.border_color = C_GOLD
	_primary_btn.add_theme_stylebox_override("normal", p_normal)
	_primary_btn.add_theme_stylebox_override("hover", p_hover)
	_primary_btn.add_theme_stylebox_override("pressed", p_hover)
	_primary_btn.add_theme_color_override("font_color", Color.WHITE)
	_primary_btn.pressed.connect(_on_primary_pressed)
	btn_row.add_child(_primary_btn)


func _make_character_card(cid: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Card_%s" % cid
	panel.custom_minimum_size = Vector2(226, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_on_card_clicked(cid)
	)
	panel.mouse_entered.connect(func() -> void:
		if GameState.character_id != cid:
			panel.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.82, 0.40, 0.78), Color(0.09, 0.13, 0.18, 0.94)))
	)
	panel.mouse_exited.connect(func() -> void:
		_refresh_cards()
	)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)

	var prev_wrap := PanelContainer.new()
	prev_wrap.custom_minimum_size = Vector2(0, 74)
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.10, 0.15, 0.19, 0.92)
	p_sb.set_corner_radius_all(8)
	p_sb.set_border_width_all(1)
	p_sb.border_color = Color(1.0, 0.82, 0.40, 0.28)
	prev_wrap.add_theme_stylebox_override("panel", p_sb)
	box.add_child(prev_wrap)

	var prev_center := CenterContainer.new()
	prev_wrap.add_child(prev_center)

	var atlas := AtlasTexture.new()
	atlas.atlas = GameState.get_character_texture(cid)
	atlas.region = Rect2(0, 0, 64, 64)

	var mat := ShaderMaterial.new()
	mat.shader = RECOLOR_SHADER
	mat.set_shader_parameter("enable_rim", 0.0)

	var preview := TextureRect.new()
	preview.name = "Preview"
	preview.texture = atlas
	preview.custom_minimum_size = Vector2(70, 70)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.material = mat
	prev_center.add_child(preview)

	var name_lbl := Label.new()
	name_lbl.name = "NameLabel"
	name_lbl.text = GameState.get_character_name(cid)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", C_GOLD)
	box.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.name = "DescLabel"
	desc_lbl.text = GameState.get_character_desc(cid)
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.custom_minimum_size = Vector2(0, 30)
	desc_lbl.add_theme_font_size_override("font_size", 10)
	desc_lbl.add_theme_color_override("font_color", C_DIM)
	box.add_child(desc_lbl)

	var mark := Label.new()
	mark.name = "SelectedMark"
	mark.text = "✓ Đang chọn"
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.add_theme_font_size_override("font_size", 11)
	mark.add_theme_color_override("font_color", C_OK)
	box.add_child(mark)

	_cards[cid] = {"panel": panel, "label": name_lbl, "mark": mark, "mat": mat}
	return panel


func _add_color_row(parent: VBoxContainer, title_text: String, part: String, palette: Array[String]) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", C_TEXT)
	lbl.custom_minimum_size = Vector2(96, 0)
	row.add_child(lbl)

	var sw := HBoxContainer.new()
	sw.add_theme_constant_override("separation", 5)
	sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sw)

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
			_refresh_colors()
		)
		sw.add_child(btn)
		_swatch_btns[part].append(btn)


func _apply_character_signature_colors(cid: String) -> void:
	var def: Dictionary = GameState.CHARACTER_DEFS.get(cid, {})
	if def.has("hair") and def.has("shirt") and def.has("pants"):
		GameState.set_appearance(
			Color(String(def["hair"])),
			Color(String(def["shirt"])),
			Color(String(def["pants"]))
		)


func _on_card_clicked(cid: String) -> void:
	if GameState.character_id != cid:
		GameState.set_character_id(cid)
		_apply_character_signature_colors(cid)
	_refresh_all()


func _on_random_pressed() -> void:
	GameState.set_character_id(GameState.CHARACTER_ORDER.pick_random())
	GameState.set_appearance(
		Color(GameState.HAIR_PALETTE.pick_random()),
		Color(GameState.SHIRT_PALETTE.pick_random()),
		Color(GameState.PANTS_PALETTE.pick_random())
	)
	_refresh_all()


func _on_reset_pressed() -> void:
	_apply_character_signature_colors(GameState.character_id)
	_refresh_all()


func _on_primary_pressed() -> void:
	if mode == "start":
		SaveGame.erase()
		EventBus.request_start_singleplayer.emit()
	else:
		_go_back()


func _on_back_pressed() -> void:
	_go_back()


func _go_back() -> void:
	if return_to == "multi":
		EventBus.request_start_multiplayer_menu.emit()
	else:
		EventBus.request_back_to_menu.emit()


func _refresh_all() -> void:
	_refresh_cards()
	_refresh_colors()


func _refresh_cards() -> void:
	for cid in _cards.keys():
		var c: Dictionary = _cards[cid]
		var panel: PanelContainer = c["panel"]
		var selected: bool = cid == GameState.character_id
		if selected:
			panel.add_theme_stylebox_override("panel", _card_style(C_GOLD, Color(0.10, 0.16, 0.18, 0.94), 3))
		else:
			panel.add_theme_stylebox_override("panel", _card_style(Color(1.0, 0.82, 0.40, 0.30), Color(0.05, 0.08, 0.12, 0.84), 2))
		var mark: Label = c["mark"]
		mark.text = "✓ Đang chọn" if selected else ""
		var mat: ShaderMaterial = c["mat"]
		if selected:
			mat.set_shader_parameter("hair_color", GameState.hair_color)
			mat.set_shader_parameter("shirt_color", GameState.shirt_color)
			mat.set_shader_parameter("pants_color", GameState.pants_color)
		else:
			var def: Dictionary = GameState.CHARACTER_DEFS.get(cid, {})
			mat.set_shader_parameter("hair_color", Color(String(def.get("hair", "0047aa"))))
			mat.set_shader_parameter("shirt_color", Color(String(def.get("shirt", "1c75fd"))))
			mat.set_shader_parameter("pants_color", Color(String(def.get("pants", "4d2689"))))


func _refresh_colors() -> void:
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
			sb.border_color = C_GOLD if active else Color(0, 0, 0, 0.75)
			btn.add_theme_stylebox_override("normal", sb)
			btn.add_theme_stylebox_override("hover", sb)
			btn.add_theme_stylebox_override("pressed", sb)
	_refresh_cards()
