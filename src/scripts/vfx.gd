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
