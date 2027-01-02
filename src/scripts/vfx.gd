class_name VFX
extends RefCounted

## Tiện ích hiệu ứng hình ảnh chân thật:
## - Bóng tiếp xúc AO dưới chân (elip 3 tầng sắc nét kiểu pixel-art)
## - Bóng đổ Silhouette theo góc Mặt Trời & Ánh Lửa (dùng chung ShaderMaterial pool -> giữ FPS cao)
## - Lá rơi, tia lửa kim loại, vòng xung kích va chạm, dấu chân địa hình, hơi thở lạnh & gợn nước.

const SUN_SHADOW_SHADER := preload("res://shaders/sun_shadow.gdshader")
const ENTITY_LIT_SHADER := preload("res://shaders/entity_lit.gdshader")

static var _shadow_tex: Texture2D
static var _pixel_tex: Texture2D
static var _leaf_tex: Texture2D
static var _base_tuft_tex: Texture2D
static var _punch_fist_tex: Texture2D
static var _sun_mat_static: ShaderMaterial
static var _sun_mats_sway: Array[ShaderMaterial] = []
static var _entity_lit_mat: ShaderMaterial


static func get_shadow_texture() -> Texture2D:
	if _shadow_tex == null:
		# Bóng tiếp xúc AO 64x32 mềm mượt vật lý: lõi đậm sát điểm chạm đất + penumbra dịu xanh trời
		var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for x: int in range(64):
			for y: int in range(32):
				var dx := (float(x) - 31.5) / 30.0
				var dy := (float(y) - 15.5) / 14.5
				var d := sqrt(dx * dx + dy * dy)
				if d >= 1.0:
					continue
				# Contact AO đậm ở tâm (d < 0.45), tan mượt ra viền ngoài
				var core := pow(clampf(1.0 - d / 0.62, 0.0, 1.0), 1.6) * 0.34
				var penumbra := pow(clampf(1.0 - d, 0.0, 1.0), 1.85) * 0.30
				var a := clampf(core + penumbra, 0.0, 0.58)
				img.set_pixel(x, y, Color(0.03, 0.05, 0.13, a))
		_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex


static func get_base_tuft_texture() -> Texture2D:
	if _base_tuft_tex == null:
		# Khóm cỏ/rêu nhỏ ôm gốc cây và chân đá để xoá đường cắt cứng với mặt đất
		var img := Image.create(36, 14, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var blades := [
			[5, 11, 3, 6], [9, 12, 8, 5], [14, 12, 13, 7],
			[21, 12, 22, 6], [26, 12, 28, 5], [30, 11, 33, 6],
		]
		for b: Array in blades:
			var x0: int = b[0]
			var y0: int = b[1]
			var x1: int = b[2]
			var y1: int = b[3]
			var steps := maxi(absi(x1 - x0), absi(y1 - y0))
			for s: int in range(steps + 1):
				var t := float(s) / maxf(1.0, float(steps))
				var px := int(round(lerpf(float(x0), float(x1), t)))
				var py := int(round(lerpf(float(y0), float(y1), t)))
				var col := Color("275930").lerp(Color("66b55b"), t)
				if px >= 0 and px < 36 and py >= 0 and py < 14:
					img.set_pixel(px, py, col)
					if px + 1 < 36:
						img.set_pixel(px + 1, py, col.darkened(0.14))
		_base_tuft_tex = ImageTexture.create_from_image(img)
	return _base_tuft_tex


static func get_pixel_texture() -> Texture2D:
	if _pixel_tex == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_pixel_tex = ImageTexture.create_from_image(img)
	return _pixel_tex


static func _get_leaf_texture() -> Texture2D:
	if _leaf_tex == null:
		var img := Image.create(6, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for x in range(1, 5):
			img.set_pixel(x, 1, Color.WHITE)
			img.set_pixel(x, 2, Color(0.86, 0.92, 0.84, 1.0))
		img.set_pixel(0, 2, Color(0.75, 0.85, 0.72, 1.0))
		img.set_pixel(5, 1, Color.WHITE)
		_leaf_tex = ImageTexture.create_from_image(img)
	return _leaf_tex


static func add_drop_shadow(parent: Node2D, size: Vector2 = Vector2(26, 12), offset: Vector2 = Vector2(0, 2)) -> Sprite2D:
	var shadow := Sprite2D.new()
	shadow.name = "DropShadow"
	shadow.texture = get_shadow_texture()
	shadow.position = offset
	shadow.scale = Vector2(size.x / 64.0, size.y / 32.0)
	shadow.z_index = -1
	shadow.show_behind_parent = true
	parent.add_child(shadow)
	return shadow


# --- Hệ thống Bóng đổ Silhouette theo Mặt Trời (Shared Material Pool) --------

static func _ensure_sun_mats() -> void:
	if _sun_mat_static == null:
		_sun_mat_static = ShaderMaterial.new()
		_sun_mat_static.shader = SUN_SHADOW_SHADER
		_sun_mat_static.set_shader_parameter("base_y", 2.0)
		_sun_mat_static.set_shader_parameter("sway_strength", 0.0)
	if _sun_mats_sway.is_empty():
		for i in 4:
			var m := ShaderMaterial.new()
			m.shader = SUN_SHADOW_SHADER
			m.set_shader_parameter("base_y", 3.0)
			m.set_shader_parameter("sway_strength", 2.2)
			m.set_shader_parameter("sway_phase", float(i) * (TAU / 4.0))
			_sun_mats_sway.append(m)


static func _get_sun_mat(base_y: float, sway_idx: int, sway_amp: float, independent: bool) -> ShaderMaterial:
	_ensure_sun_mats()
	if independent:
		var m := ShaderMaterial.new()
		m.shader = SUN_SHADOW_SHADER
		m.set_shader_parameter("base_y", base_y)
		m.set_shader_parameter("sway_strength", sway_amp)
		var params := TimeManager.get_sun_shadow_params()
		m.set_shader_parameter("sun_skew_x", float(params["skew_x"]))
		m.set_shader_parameter("sun_scale_y", float(params["scale_y"]))
		m.set_shader_parameter("shadow_color", params["color"])
		return m
	if sway_amp > 0.01 and sway_idx >= 0:
		return _sun_mats_sway[posmod(sway_idx, 4)]
	return _sun_mat_static


static func attach_sun_shadow(parent: Node2D, source_sprite: Sprite2D, base_y: float = 2.0,
		sway_idx: int = -1, sway_amp: float = 0.0, independent_mat: bool = false) -> Sprite2D:
	if parent == null or source_sprite == null:
		return null
	var shadow := Sprite2D.new()
	shadow.name = "SunShadow"
	shadow.texture = source_sprite.texture
	shadow.offset = source_sprite.offset
	shadow.position = source_sprite.position
	shadow.scale = source_sprite.scale
	shadow.flip_h = source_sprite.flip_h
	shadow.hframes = source_sprite.hframes
	shadow.vframes = source_sprite.vframes
	shadow.frame = source_sprite.frame
	shadow.z_index = -1
	shadow.show_behind_parent = true
	shadow.material = _get_sun_mat(base_y, sway_idx, sway_amp, independent_mat)
	shadow.visible = source_sprite.visible and not GameState.low_spec
	parent.add_child(shadow)
	return shadow


static func sync_sun_shadow(shadow: Sprite2D, source_sprite: Sprite2D, force_hide: bool = false) -> void:
	if shadow == null or source_sprite == null:
		return
	var show := (not force_hide) and source_sprite.visible and not GameState.low_spec
	if shadow.visible != show:
		shadow.visible = show
	if not show:
		return
	if shadow.texture != source_sprite.texture:
		shadow.texture = source_sprite.texture
	if shadow.hframes != source_sprite.hframes:
		shadow.hframes = source_sprite.hframes
	if shadow.vframes != source_sprite.vframes:
		shadow.vframes = source_sprite.vframes
	if shadow.frame != source_sprite.frame:
		shadow.frame = source_sprite.frame
	if shadow.flip_h != source_sprite.flip_h:
		shadow.flip_h = source_sprite.flip_h
	if shadow.offset != source_sprite.offset:
		shadow.offset = source_sprite.offset


static func set_sun_shadow_static(shadow: Sprite2D) -> void:
	if shadow == null:
		return
	_ensure_sun_mats()
	shadow.material = _sun_mat_static


static func get_entity_lit_material() -> ShaderMaterial:
	if _entity_lit_mat == null:
		_entity_lit_mat = ShaderMaterial.new()
		_entity_lit_mat.shader = ENTITY_LIT_SHADER
	return _entity_lit_mat


static func update_environment_shadows(wetness: float = 0.0) -> void:
	_ensure_sun_mats()
	var params := TimeManager.get_sun_shadow_params()
	var skew_x := float(params["skew_x"])
	var scale_y := float(params["scale_y"])
	var col: Color = params["color"]
	_sun_mat_static.set_shader_parameter("sun_skew_x", skew_x)
	_sun_mat_static.set_shader_parameter("sun_scale_y", scale_y)
	_sun_mat_static.set_shader_parameter("shadow_color", col)
	for m in _sun_mats_sway:
		m.set_shader_parameter("sun_skew_x", skew_x)
		m.set_shader_parameter("sun_scale_y", scale_y)
		m.set_shader_parameter("shadow_color", col)
	if _entity_lit_mat != null:
		var linfo := TimeManager.get_sun_lighting_info()
		_entity_lit_mat.set_shader_parameter("sun_dir", linfo["sun_dir"])
		_entity_lit_mat.set_shader_parameter("sun_warmth", float(linfo["sun_warmth"]))
		_entity_lit_mat.set_shader_parameter("wetness", wetness)
		_entity_lit_mat.set_shader_parameter("night_strength", TimeManager.get_night_strength())


# --- Hiệu ứng hạt & chiến đấu / tương tác môi trường -------------------------

static func spawn_burst(parent: Node, pos: Vector2, color: Color, count: int = 8,
		speed: float = 85.0, scale_px: float = 0.85, gravity_y: float = 180.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var p := CPUParticles2D.new()
	p.texture = get_pixel_texture()
	p.global_position = pos
	p.z_index = 12
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = 0.38
	p.direction = Vector2(0, -1)
	p.spread = 160.0
	p.gravity = Vector2(0, gravity_y)
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed * 1.15
	p.scale_amount_min = scale_px * 0.65
	p.scale_amount_max = scale_px * 1.25
	p.color = color
	parent.add_child(p)
	p.finished.connect(p.queue_free)


static func spawn_falling_leaves(parent: Node, pos: Vector2, leaf_color: Color = Color("52b788"), count: int = 5) -> void:
	if parent == null or not is_instance_valid(parent) or GameState.low_spec:
		return
	var p := CPUParticles2D.new()
	p.texture = _get_leaf_texture()
	p.global_position = pos
	p.z_index = 13
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.78
	p.amount = count
	p.lifetime = 1.05
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 16.0
	p.direction = Vector2(0.35, -0.5)
	p.spread = 135.0
	p.gravity = Vector2(12, 42)
	p.initial_velocity_min = 16.0
	p.initial_velocity_max = 36.0
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.scale_amount_min = 0.85
	p.scale_amount_max = 1.25
	p.color = leaf_color
	parent.add_child(p)
	p.finished.connect(p.queue_free)


static func spawn_sparks(parent: Node, pos: Vector2, spark_color: Color = Color("ffd166"), count: int = 7) -> void:
	if parent == null or not is_instance_valid(parent) or GameState.low_spec:
		return
	var p := CPUParticles2D.new()
	p.texture = get_pixel_texture()
	p.global_position = pos
	p.z_index = 14
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.96
	p.amount = count
	p.lifetime = 0.24
	p.direction = Vector2(0, -1)
	p.spread = 170.0
	p.gravity = Vector2(0, 220)
	p.initial_velocity_min = 85.0
	p.initial_velocity_max = 155.0
	p.scale_amount_min = 0.45
	p.scale_amount_max = 0.85
	p.color = spark_color
	parent.add_child(p)
	p.finished.connect(p.queue_free)


static func spawn_hit_ring(parent: Node, pos: Vector2, ring_color: Color = Color(1.0, 0.95, 0.82, 0.82), max_radius: float = 20.0) -> void:
	if parent == null or not is_instance_valid(parent) or GameState.low_spec:
		return
	var line := Line2D.new()
	line.z_index = 13
	line.width = 2.6
	line.default_color = ring_color
	line.closed = true
	var pts := PackedVector2Array()
	for i in 12:
		var a := float(i) * (TAU / 12.0)
		pts.append(Vector2(cos(a), sin(a)) * 6.0)
	line.points = pts
	line.global_position = pos
	parent.add_child(line)
	var s := max_radius / 6.0
	var tw := line.create_tween()
	tw.set_parallel(true)
	tw.tween_property(line, "scale", Vector2(s, s), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(line, "modulate:a", 0.0, 0.15)
	tw.chain().tween_callback(line.queue_free)


static func spawn_footprint(parent: Node, pos: Vector2, dir: Vector2, step_side: float, tint: Color = Color(0.10, 0.12, 0.16, 0.24)) -> void:
	if parent == null or not is_instance_valid(parent) or GameState.low_spec:
		return
	var perp := Vector2(-dir.y, dir.x).normalized() if dir.length() > 0.1 else Vector2.RIGHT
	var spr := Sprite2D.new()
	spr.texture = get_pixel_texture()
	spr.global_position = pos + perp * (step_side * 3.2) + Vector2(0, 1.5)
	spr.scale = Vector2(1.25, 0.78)
	spr.rotation = dir.angle() if dir.length() > 0.1 else 0.0
	spr.modulate = tint
	spr.z_index = -1
	parent.add_child(spr)
	var tw := spr.create_tween()
	tw.tween_interval(1.2)
	tw.tween_property(spr, "modulate:a", 0.0, 1.0)
	tw.tween_callback(spr.queue_free)


static func spawn_cold_breath(parent: Node, pos: Vector2, facing_x: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent) or GameState.low_spec:
		return
	var p := CPUParticles2D.new()
	p.texture = get_pixel_texture()
	p.global_position = pos
	p.z_index = 12
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.65
	p.amount = 4
	p.lifetime = 0.85
	p.direction = Vector2(0.55 * signf(facing_x if absf(facing_x) > 0.1 else 1.0), -0.85).normalized()
	p.spread = 28.0
	p.gravity = Vector2(0, -14)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 18.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.45
	p.color = Color(0.92, 0.96, 1.0, 0.42)
	parent.add_child(p)
	p.finished.connect(p.queue_free)


static func spawn_water_ripple(parent: Node, pos: Vector2) -> void:
	if parent == null or not is_instance_valid(parent) or GameState.low_spec:
		return
	var line := Line2D.new()
	line.z_index = -1
	line.width = 1.4
	line.default_color = Color(0.76, 0.92, 1.0, 0.50)
	line.closed = true
	var pts := PackedVector2Array()
	for i in 12:
		var a := float(i) * (TAU / 12.0)
		pts.append(Vector2(cos(a) * 5.0, sin(a) * 2.8))
	line.points = pts
	line.global_position = pos
	parent.add_child(line)
	var tw := line.create_tween()
	tw.set_parallel(true)
	tw.tween_property(line, "scale", Vector2(2.6, 2.6), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(line, "modulate:a", 0.0, 0.42)
	tw.chain().tween_callback(line.queue_free)


static func spawn_floating_text(parent: Node, pos: Vector2, text: String, color: Color = Color.WHITE) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.z_index = 30
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.position = pos + Vector2(-24, -18)
	lbl.custom_minimum_size = Vector2(48, 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 22.0, 0.75) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.75) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(lbl.queue_free)


static func spawn_slash_arc(parent: Node, pos: Vector2, dir: Vector2,
		color: Color = Color(1.0, 0.96, 0.85, 0.78), radius: float = 28.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var line := Line2D.new()
	line.z_index = 11
	line.width = 7.0
	line.default_color = color
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.2))
	curve.add_point(Vector2(0.5, 1.0))
	curve.add_point(Vector2(1.0, 0.15))
	line.width_curve = curve

	var base_angle := dir.angle()
	var pts := PackedVector2Array()
	for i in range(9):
		var t := float(i) / 8.0
		var a := base_angle + lerpf(-0.95, 0.95, t)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	line.points = pts
	line.global_position = pos
	parent.add_child(line)

	var tw := line.create_tween()
	tw.set_parallel(true)
	tw.tween_property(line, "scale", Vector2(1.18, 1.18), 0.14) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(line, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(line.queue_free)


# =============================================================================
# HIỆU ỨNG ĐẤM LIÊN HOÀN KIỂU ANIME (GATLING FIST BARRAGE) & VŨ KHÍ ĐẶC TRƯNG
# =============================================================================

## Nắm đấm 3D phối cảnh 48x40 hướng sang phải (+X): 4 ngón tay cuộn tròn + ngón cái gập + viền mực đậm
static func get_punch_fist_texture() -> Texture2D:
	if _punch_fist_tex != null:
		return _punch_fist_tex
	var w := 48
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var ink := Color("1c1310")
	var sk_hi := Color("fbe4ca")
	var sk_md := Color("e8b28a")
	var sk_sh := Color("b87349")

	# Helper vẽ elip đặc vào img
	var fill_el := func(cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
		for y: int in range(maxi(0, int(floor(cy - ry - 1.0))), mini(h, int(ceil(cy + ry + 1.0)) + 1)):
			for x: int in range(maxi(0, int(floor(cx - rx - 1.0))), mini(w, int(ceil(cx + rx + 1.0)) + 1)):
				var dx := (float(x) - cx) / maxf(0.5, rx)
				var dy := (float(y) - cy) / maxf(0.5, ry)
				if dx * dx + dy * dy <= 1.0:
					img.set_pixel(x, y, col)

	# 1) Mu bàn tay & cổ tay nối phía sau (x=10..26)
	fill_el.call(18.0, 19.0, 11.5, 11.0, sk_sh)
	fill_el.call(19.0, 17.5, 9.5, 9.2, sk_md)
	fill_el.call(18.0, 14.0, 6.5, 4.2, sk_hi)

	# 2) 4 ngón tay cuộn tròn xếp chồng rõ rệt ở mặt trước (x=21..43, y=7..31)
	var fingers := [
		Vector4(30.5, 9.5, 10.5, 4.0),   # ngón út / trỏ trên
		Vector4(33.0, 15.8, 11.2, 4.3),  # ngón giữa trên
		Vector4(33.0, 22.4, 11.2, 4.3),  # ngón giữa dưới
		Vector4(30.0, 28.6, 10.0, 3.9),  # ngón dưới
	]
	for fg: Vector4 in fingers:
		fill_el.call(fg.x, fg.y, fg.z, fg.w, sk_sh)
		fill_el.call(fg.x + 0.8, fg.y - 0.6, fg.z * 0.86, fg.w * 0.78, sk_md)
		fill_el.call(fg.x + 2.2, fg.y - 1.2, fg.z * 0.56, fg.w * 0.45, sk_hi)

	# 3) Ngón cái cuộn gọn bên dưới (x=17..33, y=28..35)
	fill_el.call(24.5, 31.8, 8.8, 4.2, sk_sh)
	fill_el.call(25.2, 31.0, 7.2, 3.2, sk_md)
	fill_el.call(26.5, 30.2, 4.2, 1.8, sk_hi)

	# 4) Viền mực đậm 1.5px bao quanh toàn bộ nắm đấm
	var outlined := img.duplicate() as Image
	for y: int in range(h):
		for x: int in range(w):
			if img.get_pixel(x, y).a > 0.1:
				continue
			var near := false
			for oy: int in [-1, 0, 1]:
				for ox: int in [-1, 0, 1]:
					var nx := x + ox
					var ny := y + oy
					if nx >= 0 and nx < w and ny >= 0 and ny < h and img.get_pixel(nx, ny).a > 0.2:
						near = true
						break
				if near:
					break
			if near:
				outlined.set_pixel(x, y, ink)

	# 5) Đường nét mực tách khe 4 ngón tay & khớp ngón cái sắc nét như tranh vẽ tay!
	var draw_ink_line := func(x0: int, y0: int, x1: int, y1: int) -> void:
		var steps := maxi(absi(x1 - x0), absi(y1 - y0))
		for s: int in range(steps + 1):
			var t := float(s) / maxf(1.0, float(steps))
			var px := int(round(lerpf(float(x0), float(x1), t)))
			var py := int(round(lerpf(float(y0), float(y1), t)))
			if px >= 0 and px < w and py >= 0 and py < h:
				outlined.set_pixel(px, py, ink)

	draw_ink_line.call(22, 12, 41, 12)
	draw_ink_line.call(22, 19, 43, 19)
	draw_ink_line.call(22, 25, 41, 25)
	draw_ink_line.call(19, 28, 32, 28)
	draw_ink_line.call(31, 29, 32, 33)
	# Nếp khớp đốt ngón tay
	draw_ink_line.call(34, 8, 35, 11)
	draw_ink_line.call(36, 14, 37, 17)
	draw_ink_line.call(36, 21, 37, 24)
	draw_ink_line.call(33, 27, 34, 29)

	_punch_fist_tex = ImageTexture.create_from_image(outlined)
	return _punch_fist_tex


## Đấm liên hoàn 6 nắm đấm phối cảnh kèm vệt đuôi cong răng cưa (giống tranh Luffy Gatling!)
static func spawn_fist_barrage(parent: Node, origin: Vector2, dir: Vector2, hit_target: bool = true) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var base_dir := dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	var base_ang := base_dir.angle()
	var fist_tex := get_punch_fist_texture()

	var count := 3 if GameState.low_spec else 6
	var ang_offsets := [-0.56, 0.48, -0.20, 0.60, 0.06, -0.38]
	var scales := [0.54, 0.48, 0.66, 0.44, 0.60, 0.50]
	var reaches := [44.0, 40.0, 52.0, 38.0, 48.0, 42.0]

	# Vòng sóng xung kích nhẹ ngay trước nắm đấm
	if not GameState.low_spec:
		spawn_slash_arc(parent, origin + base_dir * 12.0, base_dir, Color(1.0, 0.96, 0.88, 0.72), 20.0)

	for i: int in range(count):
		var a_off: float = ang_offsets[i % ang_offsets.size()] + randf_range(-0.05, 0.05)
		var f_ang := base_ang + a_off
		var f_dir := Vector2.from_angle(f_ang)
		var perp := Vector2(-f_dir.y, f_dir.x)
		var f_scale: float = scales[i % scales.size()]
		var f_reach: float = reaches[i % reaches.size()]
		var flip_hand := (i % 2 == 1)
		var curve_s := 1.0 if (a_off >= 0.0) else -1.0

		var holder := Node2D.new()
		holder.name = "PunchFistBarrage_%d" % i
		holder.z_index = 14
		holder.global_position = origin + f_dir * 9.0 + perp * (curve_s * 3.5)
		holder.rotation = f_ang
		holder.scale = Vector2(f_scale * 0.45, f_scale * 0.45)
		holder.modulate.a = 0.0

		# Đuôi vệt tốc độ cong nhọn có răng cưa mực đen + lõi da-trắng (y hệt tranh mẫu!)
		var tail_out := Polygon2D.new()
		tail_out.color = Color("1c1310")
		tail_out.polygon = PackedVector2Array([
			Vector2(-2.0, -10.5),
			Vector2(-18.0, -7.0 + curve_s * 4.5),
			Vector2(-26.0, -2.5 + curve_s * 9.0),
			Vector2(-46.0, curve_s * 14.0),
			Vector2(-28.0, 3.0 + curve_s * 7.5),
			Vector2(-23.0, 0.5 + curve_s * 5.0),
			Vector2(-32.0, 6.5 + curve_s * 9.5),
			Vector2(-14.0, 6.5 + curve_s * 2.5),
			Vector2(-2.0, 10.5),
		])
		holder.add_child(tail_out)

		var tail_in := Polygon2D.new()
		tail_in.color = Color("f6d4b6")
		tail_in.polygon = PackedVector2Array([
			Vector2(-3.0, -8.2),
			Vector2(-17.0, -5.0 + curve_s * 4.2),
			Vector2(-24.0, -1.2 + curve_s * 8.2),
			Vector2(-41.0, curve_s * 12.8),
			Vector2(-26.0, 2.0 + curve_s * 6.8),
			Vector2(-21.0, 0.0 + curve_s * 4.6),
			Vector2(-28.0, 4.8 + curve_s * 8.2),
			Vector2(-13.0, 4.8 + curve_s * 2.2),
			Vector2(-3.0, 8.2),
		])
		holder.add_child(tail_in)

		var spr := Sprite2D.new()
		spr.texture = fist_tex
		spr.position = Vector2(6.0, 0.0)
		spr.flip_v = flip_hand
		holder.add_child(spr)

		parent.add_child(holder)

		var end_pos := origin + f_dir * f_reach + perp * (curve_s * 4.0)
		var delay := float(i) * 0.022
		var tw := holder.create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_property(holder, "modulate:a", 0.98, 0.025)
		tw.tween_property(holder, "global_position", end_pos, 0.115).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "scale", Vector2(f_scale * 1.12, f_scale * 1.12), 0.115).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(func() -> void:
			if hit_target and i in [2, 4] and is_instance_valid(parent):
				spawn_hit_ring(parent, end_pos, Color(1.0, 0.95, 0.85, 0.72), 16.0)
		)
		tw.set_parallel(true)
		tw.tween_property(holder, "scale", Vector2(f_scale * 1.24, f_scale * 1.24), 0.07)
		tw.tween_property(holder, "modulate:a", 0.0, 0.07)
		tw.chain().tween_callback(holder.queue_free)


## Hiệu ứng đánh/chém/đâm/bắn riêng biệt theo từng loại vũ khí!
static func spawn_weapon_strike_fx(parent: Node, origin: Vector2, dir: Vector2,
		weapon_kind: String, weapon_tex: Texture2D = null, combo_side: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var base_dir := dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
	var base_ang := base_dir.angle()

	if weapon_kind == "fist":
		spawn_fist_barrage(parent, origin, base_dir, true)
		return

	if weapon_kind in ["axe", "iron_axe"]:
		var is_iron := weapon_kind == "iron_axe"
		var outer_col := Color("48cae4") if is_iron else Color("ffb703")
		var rad := 33.0 if is_iron else 29.0
		# Vệt chém lưỡi liềm 3 lớp (viền mực đậm + luồng năng lượng + lõi trắng sắc)
		_spawn_layered_arc(parent, origin, base_ang, rad, 1.18, Color("1c1310"), 11.5, 0.16)
		_spawn_layered_arc(parent, origin, base_ang, rad, 1.15, outer_col, 8.2, 0.15)
		_spawn_layered_arc(parent, origin, base_ang, rad + 1.5, 1.08, Color(1, 1, 1, 0.95), 3.4, 0.13)
		# 3 ảnh bóng mờ lưỡi rìu quạt theo cung bổ
		if weapon_tex != null and not GameState.low_spec:
			_spawn_weapon_afterimages(parent, origin, base_ang, weapon_tex, rad * 0.72, 1.0, outer_col)
		spawn_hit_ring(parent, origin + base_dir * (rad * 0.9), outer_col, 18.0)

	elif weapon_kind == "pickaxe":
		_spawn_layered_arc(parent, origin, base_ang, 29.0, 1.05, Color("1c1310"), 10.5, 0.15)
		_spawn_layered_arc(parent, origin, base_ang, 29.0, 1.02, Color("ffd166"), 7.2, 0.14)
		_spawn_layered_arc(parent, origin, base_ang, 30.0, 0.95, Color.WHITE, 3.0, 0.12)
		if weapon_tex != null and not GameState.low_spec:
			_spawn_weapon_afterimages(parent, origin, base_ang, weapon_tex, 21.0, 1.0, Color("ffd166"))
		# 3 tia gai vỡ đá phóng thẳng về phía mục tiêu
		for si: int in [-1, 0, 1]:
			_spawn_thrust_streak(parent, origin + base_dir * 12.0, base_ang + float(si) * 0.28, 34.0, Color("ffd166"), Color("fff8dc"), float(si + 1) * 0.015)

	elif weapon_kind in ["spear", "dino_spear"]:
		var is_dino := weapon_kind == "dino_spear"
		var s_col := Color("ff6b6b") if is_dino else Color("90e0ef")
		var s_core := Color("fff5e4") if is_dino else Color("ffffff")
		# Đâm giáo liên hoàn 4 mũi nhọn phóng nón (tương ứng Gatling đấm cho vũ khí đâm!)
		var thrust_angs := [-0.30, 0.26, -0.08, 0.12]
		var thrust_lens := [42.0, 40.0, 50.0, 46.0]
		var cnt := 2 if GameState.low_spec else 4
		for i: int in range(cnt):
			_spawn_thrust_streak(parent, origin + base_dir * 8.0, base_ang + thrust_angs[i], thrust_lens[i], s_col, s_core, float(i) * 0.025)
		spawn_hit_ring(parent, origin + base_dir * 26.0, s_col, 15.0)

	elif weapon_kind == "iron_sword":
		# Nhát kiếm khí bán nguyệt trượt tới trước + ánh sao chữ thập
		var sw_col := Color("48cae4")
		_spawn_layered_arc(parent, origin, base_ang, 34.0, 1.32, Color("1c1310"), 11.5, 0.17, base_dir * 16.0)
		_spawn_layered_arc(parent, origin, base_ang, 34.0, 1.28, sw_col, 8.2, 0.16, base_dir * 18.0)
		_spawn_layered_arc(parent, origin, base_ang, 35.5, 1.20, Color.WHITE, 3.6, 0.14, base_dir * 20.0)
		if weapon_tex != null and not GameState.low_spec:
			_spawn_weapon_afterimages(parent, origin, base_ang, weapon_tex, 25.0, combo_side, sw_col)
		spawn_hit_ring(parent, origin + base_dir * 32.0, Color("caf0f8"), 20.0)

	elif weapon_kind == "torch":
		_spawn_layered_arc(parent, origin, base_ang, 27.0, 1.12, Color("d00000"), 9.5, 0.16)
		_spawn_layered_arc(parent, origin, base_ang, 27.0, 1.08, Color("ff9e00"), 6.2, 0.15)
		_spawn_layered_arc(parent, origin, base_ang, 28.0, 0.98, Color("fff3b0"), 2.8, 0.13)
		spawn_sparks(parent, origin + base_dir * 22.0, Color("ffb703"), 8)

	elif weapon_kind == "war_hammer":
		# Búa chiến đập sóng xung kích vàng-thép + tia lửa rèn + vòng chấn động mặt đất!
		_spawn_layered_arc(parent, origin, base_ang, 38.0, 1.35, Color("ffd166"), 8.5, 0.22)
		_spawn_layered_arc(parent, origin, base_ang, 34.0, 1.15, Color("ffffff"), 3.6, 0.17)
		var slam_pos := origin + base_dir * 32.0
		spawn_hit_ring(parent, slam_pos, Color(1.0, 0.82, 0.38, 0.92), 34.0)
		spawn_sparks(parent, slam_pos, Color("ffd166"), 10)
		spawn_burst(parent, slam_pos, Color(0.75, 0.68, 0.56, 0.72), 6, 85.0, 0.85, 110.0)
		if weapon_tex != null and not GameState.low_spec:
			_spawn_weapon_afterimages(parent, origin, base_ang, weapon_tex, 20.0, combo_side, Color("ffe082"))

	elif weapon_kind == "fishing_rod":
		_spawn_layered_arc(parent, origin, base_ang, 28.0, 1.0, Color("90e0ef"), 4.2, 0.16)

	elif weapon_kind == "bow":
		# Vòng xoáy gió ngay đầu cung khi mũi tên rời dây
		spawn_hit_ring(parent, origin + base_dir * 14.0, Color(0.92, 0.98, 1.0, 0.80), 16.0)
		for si: int in [-1, 1]:
			_spawn_thrust_streak(parent, origin + base_dir * 10.0, base_ang + float(si) * 0.24, 24.0, Color("bde0fe"), Color.WHITE, 0.0)

	elif weapon_kind == "gun_blast":
		# Vòng sóng áp suất đầu nòng súng phóng về phía trước
		spawn_hit_ring(parent, origin + base_dir * 8.0, Color(1.0, 0.90, 0.65, 0.78), 18.0)


static func _spawn_layered_arc(parent: Node, origin: Vector2, base_ang: float, radius: float,
		half_arc: float, col: Color, width_px: float, dur: float, travel: Vector2 = Vector2.ZERO) -> void:
	var line := Line2D.new()
	line.z_index = 13
	line.width = width_px
	line.default_color = col
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.15))
	curve.add_point(Vector2(0.5, 1.0))
	curve.add_point(Vector2(1.0, 0.12))
	line.width_curve = curve
	var pts := PackedVector2Array()
	for i: int in range(11):
		var t := float(i) / 10.0
		var a := base_ang + lerpf(-half_arc, half_arc, t)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	line.points = pts
	line.global_position = origin
	parent.add_child(line)
	var tw := line.create_tween()
	tw.set_parallel(true)
	tw.tween_property(line, "scale", Vector2(1.18, 1.18), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if travel != Vector2.ZERO:
		tw.tween_property(line, "global_position", origin + travel, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(line, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(line.queue_free)


static func _spawn_weapon_afterimages(parent: Node, origin: Vector2, base_ang: float,
		tex: Texture2D, dist: float, swing_dir: float, tint: Color) -> void:
	var sc := 24.0 / float(maxi(24, tex.get_height()))
	for i: int in range(3):
		var a := base_ang + lerpf(-0.95, 0.85, float(i) / 2.0) * swing_dir
		var ghost := Sprite2D.new()
		ghost.texture = tex
		ghost.z_index = 12
		ghost.scale = Vector2(sc, sc)
		ghost.global_position = origin + Vector2.from_angle(a) * dist
		ghost.rotation = a + PI * 0.5
		ghost.modulate = Color(tint.r, tint.g, tint.b, 0.58 - float(i) * 0.12)
		parent.add_child(ghost)
		var tw := ghost.create_tween()
		tw.tween_interval(float(i) * 0.018)
		tw.tween_property(ghost, "modulate:a", 0.0, 0.11)
		tw.tween_callback(ghost.queue_free)


static func _spawn_thrust_streak(parent: Node, origin: Vector2, ang: float, reach: float,
		edge_col: Color, core_col: Color, delay: float) -> void:
	var f_dir := Vector2.from_angle(ang)
	var holder := Node2D.new()
	holder.z_index = 14
	holder.global_position = origin
	holder.rotation = ang
	holder.scale = Vector2(0.45, 0.65)
	holder.modulate.a = 0.0

	var outer := Polygon2D.new()
	outer.color = Color("1c1310")
	outer.polygon = PackedVector2Array([
		Vector2(18.0, 0.0), Vector2(2.0, -6.5), Vector2(-18.0, -2.8),
		Vector2(-32.0, 0.0), Vector2(-18.0, 2.8), Vector2(2.0, 6.5),
	])
	holder.add_child(outer)

	var mid := Polygon2D.new()
	mid.color = edge_col
	mid.polygon = PackedVector2Array([
		Vector2(15.5, 0.0), Vector2(1.5, -4.8), Vector2(-16.0, -1.8),
		Vector2(-28.0, 0.0), Vector2(-16.0, 1.8), Vector2(1.5, 4.8),
	])
	holder.add_child(mid)

	var core := Polygon2D.new()
	core.color = core_col
	core.polygon = PackedVector2Array([
		Vector2(12.5, 0.0), Vector2(1.0, -2.2), Vector2(-14.0, -0.7),
		Vector2(-22.0, 0.0), Vector2(-14.0, 0.7), Vector2(1.0, 2.2),
	])
	holder.add_child(core)

	parent.add_child(holder)
	var tw := holder.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(holder, "modulate:a", 0.96, 0.02)
	tw.tween_property(holder, "global_position", origin + f_dir * reach, 0.11).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "scale", Vector2(1.12, 0.95), 0.11)
	tw.chain().tween_property(holder, "modulate:a", 0.0, 0.065)
	tw.chain().tween_callback(holder.queue_free)


## Hiệu ứng ánh sáng hồi sinh / cứu đồng đội (2 vòng sáng ngọc-vàng + hạt bay lên + chữ nổi)
static func spawn_revive_fx(parent: Node, pos: Vector2) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	spawn_hit_ring(parent, pos + Vector2(0, -8), Color("52e57b"), 26.0)
	spawn_hit_ring(parent, pos + Vector2(0, -8), Color("ffd166"), 36.0)
	spawn_burst(parent, pos + Vector2(0, -10), Color("7ae582"), 12, 95.0, 0.95, -55.0)
	spawn_floating_text(parent, pos + Vector2(0, -24), "✚ HỒI SINH!", Color("8ee88e"))
