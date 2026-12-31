class_name FarmPlot
extends StaticBody2D

## Đất trồng: gieo hạt -> mầm lớn dần -> chín -> thu hoạch.
## Cây chỉ lớn nhanh ban ngày, ban đêm gần như đứng yên — nên trồng sớm mới kịp ăn.

enum State { EMPTY, GROWING, RIPE }

const GROW_TIME := 52.0          # giây "trời sáng" để chín hoàn toàn
const NIGHT_GROWTH := 0.35       # ban đêm chỉ lớn bằng 35% tốc độ
const HARVEST_CROP := 2
const HARVEST_SEED := 1
const TILE := 64.0

var state: State = State.EMPTY
var growth := 0.0                # 0 .. GROW_TIME
var crop_type := "crop"          # "crop" (củ mì) hoặc "veg" (rau xanh)
var tile_pos := Vector2i.ZERO
var _last_vis_growth := -10.0

var _soil: Sprite2D
var _crop: Sprite2D
var _pulse: Tween

# nạp sẵn — _refresh_visual() chạy mỗi khung hình lúc cây đang mọc
var _tex_sprout: Texture2D
var _tex_ripe: Texture2D


func _ready() -> void:
	add_to_group("structure")
	add_to_group("farm")
	collision_layer = 2        # cùng tầng bụi quả: không chặn đường, chỉ để bấm E
	collision_mask = 0
	# -1: nằm trên mặt đất (TileMapDual ở -2) nhưng dưới mọi thứ khác
	z_index = -1
	_tex_sprout = load("res://assets/crop_sprout.png")
	_tex_ripe = load("res://assets/crop_ripe.png")
	_build_visual()
	_build_collision()
	_refresh_visual()


func _build_visual() -> void:
	_soil = Sprite2D.new()
	_soil.name = "Soil"
	_soil.texture = load("res://assets/farm_soil.png")
	add_child(_soil)

	_crop = Sprite2D.new()
	_crop.name = "Crop"
	_crop.offset = Vector2(0, -10)
	_crop.visible = false
	add_child(_crop)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 12.0, TILE - 20.0)
	shape.shape = rect
	add_child(shape)


func _process(delta: float) -> void:
	if state != State.GROWING or not GameState.active:
		return

	var rate := NIGHT_GROWTH if TimeManager.is_night else 1.0
	if GameState.is_raining:
		rate *= 1.6   # mưa tưới đất làm cây lớn nhanh hơn 60%
	var target_time := GROW_TIME * 0.72 if crop_type == "veg" else GROW_TIME
	growth = minf(target_time, growth + delta * rate)
	if growth >= target_time:
		state = State.RIPE
		_last_vis_growth = growth
		_refresh_visual()
		GameState.message_requested.emit("Cây trồng đã chín.", Color("8ee88e"))
	elif absf(growth - _last_vis_growth) >= 0.8:
		_last_vis_growth = growth
		_refresh_visual()


func _refresh_visual() -> void:
	if not _crop:
		return

	if crop_type == "veg":
		_crop.modulate = Color(0.75, 1.15, 0.72)
	elif crop_type == "carrot":
		_crop.modulate = Color(1.18, 0.86, 0.62)
	else:
		_crop.modulate = Color.WHITE

	match state:
		State.EMPTY:
			_crop.visible = false
		State.GROWING:
			_crop.visible = true
			_crop.texture = _tex_sprout
			_crop.offset = Vector2(0, -10)
			# mầm nhỏ lúc mới gieo, lớn dần tới khi chín
			var t := clampf(growth / GROW_TIME, 0.0, 1.0)
			var s := lerpf(0.65, 1.0, t)
			_crop.scale = Vector2(s, s)
		State.RIPE:
			_crop.visible = true
			_crop.texture = _tex_ripe
			_crop.offset = Vector2(0, -14)
			_crop.scale = Vector2.ONE
			_start_pulse()


func _start_pulse() -> void:
	if _pulse and _pulse.is_valid():
		return
	_pulse = create_tween().set_loops()
	_pulse.tween_property(_crop, "scale", Vector2(1.08, 1.08), 0.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse.tween_property(_crop, "scale", Vector2.ONE, 0.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func progress_ratio() -> float:
	var target_time := GROW_TIME * 0.72 if crop_type == "veg" else GROW_TIME
	return clampf(growth / target_time, 0.0, 1.0)


# --- Gieo hạt / thu hoạch ----------------------------------------------------

func plant() -> bool:
	if state != State.EMPTY:
		return false

	var chosen_seed := ""
	var sel := GameState.selected_item()
	if sel in ["seed", "veg_seed", "carrot_seed"] and GameState.count(sel) > 0:
		chosen_seed = sel
	elif GameState.count("seed") > 0:
		chosen_seed = "seed"
	elif GameState.count("veg_seed") > 0:
		chosen_seed = "veg_seed"
	elif GameState.count("carrot_seed") > 0:
		chosen_seed = "carrot_seed"
	else:
		GameState.message_requested.emit("Cần 1 hạt giống / hạt rau / hạt cà rốt (C).", Color("ffb84d"))
		return false

	GameState.remove_item(chosen_seed, 1)
	if chosen_seed == "veg_seed":
		crop_type = "veg"
	elif chosen_seed == "carrot_seed":
		crop_type = "carrot"
	else:
		crop_type = "crop"

	state = State.GROWING
	growth = 0.0
	_refresh_visual()
	_sync_state()
	EventBus.play_sfx_2d.emit(load("res://assets/sfx_craft.wav"), global_position, 1.15, -6.0)
	GameState.message_requested.emit("Đã gieo %s. Cây lớn nhanh vào ban ngày." % ItemDB.item_name(chosen_seed).to_lower(), Color("8ee88e"))
	return true


func harvest() -> bool:
	if state != State.RIPE:
		return false

	var harvested_type := crop_type
	var seed_out := "seed"
	if harvested_type == "veg":
		seed_out = "veg_seed"
	elif harvested_type == "carrot":
		seed_out = "carrot_seed"
	state = State.EMPTY
	growth = 0.0
	crop_type = "crop"
	if _pulse and _pulse.is_valid():
		_pulse.kill()
	_pulse = null
	_refresh_visual()
	_sync_state()

	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("spawn_pickup"):
		world.spawn_pickup(harvested_type, HARVEST_CROP, global_position + Vector2(-10, -14))
		world.spawn_pickup(seed_out, HARVEST_SEED, global_position + Vector2(12, -10))
	else:
		GameState.add_item(harvested_type, HARVEST_CROP)
		GameState.add_item(seed_out, HARVEST_SEED)

	EventBus.play_sfx_2d.emit(load("res://assets/sfx_pickup.wav"), global_position, 1.0, -4.0)
	GameState.message_requested.emit("Thu hoạch %d %s." % [HARVEST_CROP, ItemDB.item_name(harvested_type)], Color("8ee88e"))
	return true


# --- Giao diện tương tác chung ----------------------------------------------

func get_prompt() -> String:
	match state:
		State.EMPTY:
			if GameState.count("seed") > 0 or GameState.count("veg_seed") > 0 or GameState.count("carrot_seed") > 0:
				return "E — Gieo hạt xuống đất"
			return "Đất trống   ·   cần 1 hạt giống / hạt rau / hạt cà rốt"
		State.GROWING:
			return "Đang mọc…  %d%%   ·   cây lớn nhanh khi trời sáng" % int(progress_ratio() * 100.0)
		_:
			return "E — Thu hoạch (%d %s + 1 hạt)" % [HARVEST_CROP, ItemDB.item_name(crop_type).to_lower()]


func interact(_player: Node2D) -> void:
	match state:
		State.EMPTY:
			plant()
		State.GROWING:
			GameState.message_requested.emit(
				"Cây chưa chín — còn %d%%." % int((1.0 - progress_ratio()) * 100.0),
				Color("ffb84d"))
		_:
			harvest()


func set_highlight(on: bool) -> void:
	if _soil:
		_soil.modulate = Color(1.2, 1.15, 1.0) if on else Color.WHITE


## Dùng khi lưu / nạp file.
func get_save_data() -> Dictionary:
	return {
		"type": "farm",
		"x": global_position.x,
		"y": global_position.y,
		"state": int(state),
		"growth": growth,
		"crop_type": crop_type,
		"tile": [tile_pos.x, tile_pos.y],
	}


func _sync_state() -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("sync_structure_state"):
		world.sync_structure_state(tile_pos, get_net_state())


func get_net_state() -> Dictionary:
	return {"state": int(state), "growth": growth, "crop_type": crop_type}


func apply_net_state(data: Dictionary) -> void:
	restore(data)


func restore(data: Dictionary) -> void:
	state = int(data.get("state", State.EMPTY)) as State
	growth = float(data.get("growth", 0.0))
	crop_type = String(data.get("crop_type", "crop"))
	if state != State.RIPE and _pulse and _pulse.is_valid():
		_pulse.kill()
		_pulse = null
	_refresh_visual()
