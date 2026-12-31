class_name Trough
extends StaticBody2D

## Máng ăn: chứa thức ăn dự phòng, vật nuôi đã thuần tự tới ăn khi đói.
## Nhờ vậy nuôi vài con không phải chạy tới cho ăn bằng tay liên tục.

const MAX_FEED := 12
const TILE := 64.0
const FEED_ITEMS := ["fern_shoot", "berry", "crop", "veg", "carrot", "apple"]

var feed := 0
var tile_pos := Vector2i.ZERO

var _sprite: Sprite2D
var _highlight := false


func _ready() -> void:
	add_to_group("trough")
	add_to_group("structure")
	collision_layer = 2        # như bụi quả: không chặn đường, chỉ để bấm E
	collision_mask = 0
	_build_visual()
	_build_collision()
	_refresh_visual()


func _build_visual() -> void:
	VFX.add_drop_shadow(self, Vector2(54, 16), Vector2(0, 4))
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	_sprite.texture = load("res://assets/trough.png")
	_sprite.offset = Vector2(0, -12)
	add_child(_sprite)
	VFX.attach_sun_shadow(self, _sprite, 2.0)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(TILE - 14.0, TILE - 28.0)
	shape.shape = rect
	add_child(shape)


# --- Thức ăn -----------------------------------------------------------------

## Vật nuôi gọi hàm này. Trả về true nếu lấy được một suất.
func take_feed(amount: int = 1) -> bool:
	if feed < amount:
		return false
	feed -= amount
	_refresh_visual()
	_sync_state()
	return true


func add_feed(amount: int = 1) -> int:
	var space := MAX_FEED - feed
	var added := mini(space, amount)
	feed += added
	_refresh_visual()
	if added > 0:
		_sync_state()
	return added


func _sync_state() -> void:
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("sync_structure_state"):
		world.sync_structure_state(tile_pos, get_net_state())


func get_net_state() -> Dictionary:
	return {"feed": feed}


func apply_net_state(data: Dictionary) -> void:
	feed = clampi(int(data.get("feed", feed)), 0, MAX_FEED)
	_refresh_visual()


func _refresh_visual() -> void:
	if not _sprite:
		return
	# càng nhiều cỏ trong máng thì máng càng sáng
	var ratio := float(feed) / float(MAX_FEED)
	var base := Color(1, 1, 1).lerp(Color(0.62, 0.6, 0.56), 1.0 - ratio)
	_sprite.modulate = base.lightened(0.22) if _highlight else base


# --- Giao diện tương tác chung ----------------------------------------------

func get_prompt() -> String:
	if feed >= MAX_FEED:
		return "Máng đã đầy (%d/%d)" % [feed, MAX_FEED]
	return "E — Đổ thức ăn vào máng (%d/%d)" % [feed, MAX_FEED]


func interact(_player: Node2D) -> void:
	if feed >= MAX_FEED:
		GameState.message_requested.emit("Máng đã đầy.", Color("ffb84d"))
		return

	for id in FEED_ITEMS:
		if GameState.count(id) <= 0:
			continue
		if add_feed(1) > 0:
			GameState.remove_item(id, 1)
			EventBus.play_sfx_2d.emit(load("res://assets/sfx_craft.wav"), global_position, 1.2, -8.0)
			GameState.message_requested.emit("Đã đổ %s vào máng." % ItemDB.item_name(id), Color("8ee88e"))
		return

	GameState.message_requested.emit("Không có quả mọng hay củ mì để đổ.", Color("ffb84d"))


func set_highlight(on: bool) -> void:
	_highlight = on
	_refresh_visual()


# --- Lưu / nạp ---------------------------------------------------------------

func get_save_data() -> Dictionary:
	return {
		"type": "trough",
		"x": global_position.x,
		"y": global_position.y,
		"feed": feed,
		"tile": [tile_pos.x, tile_pos.y],
	}
