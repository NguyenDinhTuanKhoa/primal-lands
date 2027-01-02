extends SceneTree

## Standalone baker cho Búa Chiến Sắt (item_war_hammer.png) và Cổng Phòng Solo (solo_portal.png).
## KHÔNG bao giờ đụng tới statue_*.png, memorial_statue.gd hay zone_db.gd!

const OUT_LINE := Color("181425")
const ASSETS_DIR := "res://assets/"


func _init() -> void:
	print("=== BAKE SOLO ARENA ASSETS ===")
	_bake_war_hammer()
	_bake_solo_portal()
	print("=== DONE SOLO ARENA ASSETS ===")
	quit(0)


func _new_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


func _pset(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


func _rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y: int in range(y0, y0 + h):
		for x: int in range(x0, x0 + w):
			_pset(img, x, y, col)


func _ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	if rx <= 0.1 or ry <= 0.1:
		return
	for y: int in range(int(floor(cy - ry - 1.0)), int(ceil(cy + ry + 1.0)) + 1):
		for x: int in range(int(floor(cx - rx - 1.0)), int(ceil(cx + rx + 1.0)) + 1):
			var dx := (float(x) - cx) / rx
			var dy := (float(y) - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				_pset(img, x, y, col)


func _line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thick: int = 1) -> void:
	var steps := maxi(1, maxi(absi(x1 - x0), absi(y1 - y0)) * 2)
	var r := float(thick) * 0.5
	for i: int in range(steps + 1):
		var t := float(i) / float(steps)
		var fx := lerpf(float(x0), float(x1), t)
		var fy := lerpf(float(y0), float(y1), t)
		if thick <= 1:
			_pset(img, int(round(fx)), int(round(fy)), col)
		else:
			_ellipse(img, fx, fy, r, r, col)


func _outline(img: Image, col: Color = OUT_LINE) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := img.duplicate() as Image
	for y: int in range(h):
		for x: int in range(w):
			if img.get_pixel(x, y).a > 0.2:
				continue
			for off: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx := x + off.x
				var ny := y + off.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and img.get_pixel(nx, ny).a > 0.5:
					out.set_pixel(x, y, col)
					break
	return out


func _bake_war_hammer() -> void:
	# Búa Chiến Sắt 64x64 (dựng thẳng đứng để vừa đẹp icon hotbar vừa gắn chuẩn vào bàn tay PlayerLimbs!)
	var img := _new_img(64, 64)
	# Cán gỗ sồi bọc da + chuôi đồng thau
	_rect(img, 29, 16, 6, 42, Color("5c391e"))
	_rect(img, 30, 16, 3, 42, Color("8a5832"))
	_rect(img, 30, 16, 1, 42, Color("b87d4b"))
	# Băng da quấn tay cầm (y=36..52)
	for gy: int in range(36, 53, 3):
		_rect(img, 28, gy, 8, 2, Color("382114"))
		_rect(img, 29, gy, 5, 1, Color("663c24"))
	# Chuôi bọc đồng & vòng cổ đồng thau
	_rect(img, 28, 55, 8, 5, Color("a67b2e"))
	_rect(img, 29, 56, 5, 3, Color("f0c451"))
	_rect(img, 28, 25, 8, 4, Color("a67b2e"))
	_rect(img, 29, 25, 5, 2, Color("f5d26b"))

	# Đầu búa thép rèn 2 mặt vát cạnh sáng (x=11..53, y=9..26)
	_rect(img, 14, 10, 36, 16, Color("5d6778"))
	_rect(img, 15, 10, 34, 6, Color("99a6ba"))
	_rect(img, 16, 11, 32, 3, Color("dce6f5"))
	_rect(img, 15, 22, 34, 4, Color("3c4352"))
	# Hai mặt đập búa to bè hơn ở 2 đầu trái/phải
	_rect(img, 10, 8, 6, 20, Color("707c91"))
	_rect(img, 11, 9, 4, 7, Color("c4d0e3"))
	_rect(img, 10, 9, 2, 18, Color("eef4fc"))
	_rect(img, 48, 8, 6, 20, Color("707c91"))
	_rect(img, 49, 9, 4, 7, Color("c4d0e3"))
	_rect(img, 52, 9, 2, 18, Color("4a5263"))
	# Rãnh fuller & đinh tán đồng ở thân búa
	_rect(img, 20, 16, 24, 3, Color("353b47"))
	_rect(img, 29, 8, 6, 19, Color("a67b2e"))
	_rect(img, 30, 9, 3, 17, Color("f0c451"))
	# Chóp đỉnh đầu búa
	_rect(img, 29, 5, 6, 4, Color("99a6ba"))
	_rect(img, 30, 5, 3, 2, Color("eef4fc"))

	var final_img := _outline(img)
	final_img.save_png(ASSETS_DIR + "item_war_hammer.png")
	print("  Saved item_war_hammer.png")


func _bake_solo_portal() -> void:
	# Cổng Đấu Trường Solo 1v1 (76x72): vòm đá xám viền sắt + 2 đuốc cháy + biểu tượng Súng & Búa bắt chéo
	var img := _new_img(76, 72)
	# Nền bậc đá phía dưới
	_rect(img, 8, 60, 60, 9, Color("4e5461"))
	_rect(img, 10, 60, 56, 4, Color("7a8294"))
	# 2 trụ đá cổng dày hai bên
	_rect(img, 10, 20, 13, 42, Color("4c525e"))
	_rect(img, 12, 20, 6, 40, Color("747c8c"))
	_rect(img, 53, 20, 13, 42, Color("4c525e"))
	_rect(img, 55, 20, 6, 40, Color("747c8c"))
	# Vòm ngang trên cùng có khe răng cưa pháo đài
	_rect(img, 8, 12, 60, 11, Color("3f4450"))
	_rect(img, 10, 13, 56, 5, Color("6c7485"))
	for cx: int in [10, 24, 38, 52, 62]:
		_rect(img, cx, 7, 8, 6, Color("5a6170"))
		_rect(img, cx + 1, 7, 5, 2, Color("8d96a8"))
	# Lòng cổng xoáy năng lượng đấu trường cam-đỏ rực rỡ
	_rect(img, 23, 23, 30, 38, Color("291624"))
	_ellipse(img, 38, 42, 12.5, 16.0, Color("7a2233"))
	_ellipse(img, 38, 42, 9.5, 12.5, Color("d9483b"))
	_ellipse(img, 38, 42, 6.0, 8.5, Color("ff9f38"))
	_ellipse(img, 38, 42, 3.0, 4.5, Color("fff0b8"))
	# Biểu tượng Búa & Súng bắt chéo trên đỉnh vòm
	_line(img, 30, 22, 46, 12, Color("d9e2f2"), 2)
	_line(img, 30, 12, 46, 22, Color("f0c451"), 2)
	_rect(img, 35, 14, 6, 6, Color("ffd166"))
	# 2 chậu lửa đuốc 2 bên trụ
	for fx: int in [16, 60]:
		_rect(img, fx - 4, 24, 8, 4, Color("2e323d"))
		_ellipse(img, float(fx), 21.0, 4.0, 4.5, Color("ff6b2b"))
		_ellipse(img, float(fx), 20.0, 2.5, 3.0, Color("ffd166"))
		_pset(img, fx, 19, Color("fff8dc"))

	var final_img := _outline(img)
	final_img.save_png(ASSETS_DIR + "solo_portal.png")
	print("  Saved solo_portal.png")
