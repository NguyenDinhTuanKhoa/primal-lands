extends StaticBody2D

## Tương tác cho Cổng thoát phía Bắc & Đài Đấu trung tâm trong Phòng Solo 1v1.

var action_kind := "exit"  # "exit" | "pedestal"


func get_prompt() -> String:
	if action_kind == "exit":
		return "E / Chuột phải — Rời Phòng Solo & Về Làng Bồ Câu (Khôi phục túi đồ)"
	return "E / Chuột phải — Đấu lại ván mới (5 Mạng) · Hoặc gọi Đấu Sĩ Tập Luyện"


func set_highlight(_on: bool) -> void:
	pass


func interact(_player: Node2D) -> void:
	var w := get_tree().get_first_node_in_group("world")
	if w == null:
		return
	if action_kind == "exit":
		if w.has_method("exit_solo_arena"):
			w.exit_solo_arena()
	else:
		if w.has_method("interact_solo_pedestal"):
			w.interact_solo_pedestal()
