class_name VillageFountain
extends StaticBody2D

## Đài Phun Nước Bồ Câu ở quảng trường trung tâm Làng Bồ Câu (Map Chính).

var item_id := "fountain"
var tile_pos := Vector2i.ZERO
var _sprite: Sprite2D
var _deco_pigeons: Array[Sprite2D] = []
var _hop_t := 0.0
var _coo_timer := 4.5


func _ready() -> void:
	add_to_group("landmark")
	collision_layer = 1
	collision_mask = 0
	z_index = 0

	if not GameState.low_spec:
		VFX.add_drop_shadow(self, Vector2(54, 18), Vector2(0, 6))

	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/village_fountain.png")
	_sprite.offset = Vector2(0, -16)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 3.0)

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20.0
	shape.shape = circle
	add_child(shape)

	var lbl := Label.new()
	lbl.text = "🕊 Làng Bồ Câu"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(-75, -58)
	lbl.custom_minimum_size = Vector2(150, 0)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color("ffd166"))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.z_index = 10
	add_child(lbl)

	# Đàn bồ câu trắng đậu quanh đài phun nước tạo sức sống cho Làng Bồ Câu
	var use_sheet := ResourceLoader.exists("res://assets/pigeon_sheet.png")
	var ppath := "res://assets/pigeon_sheet.png" if use_sheet else "res://assets/pigeon.png"
	if ResourceLoader.exists(ppath):
		var ptex := load(ppath) as Texture2D
		var offsets := [Vector2(-34, 16), Vector2(36, 14), Vector2(-18, -28)]
		for i in offsets.size():
			var pg := Sprite2D.new()
			pg.texture = ptex
			if use_sheet:
				pg.hframes = 4
				pg.frame = i % 4
			pg.position = offsets[i]
			pg.flip_h = (i == 0)
			pg.scale = Vector2(0.85, 0.85)
			add_child(pg)
			_deco_pigeons.append(pg)


func _process(delta: float) -> void:
	if GameState.active:
		_coo_timer -= delta
		if _coo_timer <= 0.0:
			_coo_timer = randf_range(6.5, 11.5)
			if not TimeManager.is_night:
				AudioManager.play_creature_call("pigeon", global_position, randf_range(0.95, 1.08), -6.0)
	if GameState.low_spec or _deco_pigeons.is_empty():
		return
	_hop_t += delta * 4.2
	for i in _deco_pigeons.size():
		var pg := _deco_pigeons[i]
		var phase := _hop_t + float(i) * 2.1
		var bob := absf(sin(phase))
		pg.offset.y = -bob * 2.8 if bob > 0.65 else 0.0
		if pg.hframes > 1:
			pg.frame = int(phase * 1.1) % pg.hframes if bob > 0.55 else 0


func get_prompt() -> String:
	return "E — Uống nước suối Làng Bồ Câu  ·  Bấm G mở Bản Đồ 5 Vùng Đất"


func set_highlight(on: bool) -> void:
	if _sprite:
		_sprite.modulate = Color(1.18, 1.18, 1.05) if on else Color.WHITE


func interact(_player: Node2D) -> void:
	GameState.health = minf(GameState.MAX_HEALTH, GameState.health + 8.0)
	GameState.hunger = minf(GameState.MAX_HUNGER, GameState.hunger + 6.0)
	GameState.stats_changed.emit()
	EventBus.play_sfx_2d.emit(ProceduralAudio.sfx_splash(), global_position, 1.2, -5.0)
	GameState.message_requested.emit("Nước suối Làng Bồ Câu mát lành! (+8 máu, +6 đói · Bấm G để chuyển Map nhanh)", Color("8ee88e"))
