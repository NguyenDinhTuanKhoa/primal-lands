class_name VFX
extends RefCounted

## Tiện ích hiệu ứng hình ảnh nhẹ: bóng đổ dưới chân, hạt văng và chữ nổi.

static var _shadow_tex: Texture2D
static var _pixel_tex: Texture2D


static func get_shadow_texture() -> Texture2D:
	if _shadow_tex == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0)])
		grad.offsets = PackedFloat32Array([0.0, 1.0])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.width = 32
		tex.height = 16
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		_shadow_tex = tex
	return _shadow_tex


static func get_pixel_texture() -> Texture2D:
	if _pixel_tex == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_pixel_tex = ImageTexture.create_from_image(img)
	return _pixel_tex


static func add_drop_shadow(parent: Node2D, size: Vector2 = Vector2(26, 12), offset: Vector2 = Vector2(0, 2)) -> Sprite2D:
	var shadow := Sprite2D.new()
	shadow.name = "DropShadow"
	shadow.texture = get_shadow_texture()
	shadow.position = offset
	shadow.scale = Vector2(size.x / 32.0, size.y / 16.0)
	shadow.z_index = -1
	shadow.show_behind_parent = true
	parent.add_child(shadow)
	return shadow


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
