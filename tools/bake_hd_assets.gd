extends SceneTree

## Bake toàn bộ bộ sprite Pixel-Art HD trực tiếp ra thư mục res://assets/.
## Chạy: godot --headless --path src -s ../tools/bake_hd_assets.gd

const CC0_DIR := "user://cc0"
const OUT_LINE := Color("181425")


func _init() -> void:
	print("=== BAKING HD PIXEL-ART ASSETS ===")
	_import_cc0_sprites()
	_bake_animals()
	_bake_flora_and_ores()
	_bake_structures()
	_bake_items()
	_bake_prehistoric()
	_bake_endgame()
	print("=== DONE BAKING HD ASSETS ===")
	quit(0)


# --- Tiện ích vẽ Pixel-Art ---------------------------------------------------

func _new_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


func _pset(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, col)


func _rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for x in range(x0, x0 + w):
		for y in range(y0, y0 + h):
			_pset(img, x, y, col)


func _ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	var x0 := int(floor(cx - rx))
	var x1 := int(ceil(cx + rx))
	var y0 := int(floor(cy - ry))
	var y1 := int(ceil(cy + ry))
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			var dx := (float(x) - cx) / maxf(0.5, rx)
			var dy := (float(y) - cy) / maxf(0.5, ry)
			if dx * dx + dy * dy <= 1.0:
				_pset(img, x, y, col)


func _line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thick: int = 1) -> void:
	var steps := maxi(absi(x1 - x0), absi(y1 - y0))
	if steps == 0:
		_rect(img, x0, y0, thick, thick, col)
		return
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var px := int(round(lerpf(x0, x1, t)))
		var py := int(round(lerpf(y0, y1, t)))
		_rect(img, px - thick / 2, py - thick / 2, thick, thick, col)


## Thêm viền mảnh 1px chuẩn Pixel-Art quanh vùng có hình
func _outline(img: Image, col: Color = OUT_LINE) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := img.duplicate() as Image
	var offs := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for x in w:
		for y in h:
			if img.get_pixel(x, y).a > 0.1:
				continue
			for o in offs:
				var nx: int = x + o.x
				var ny: int = y + o.y
				if nx >= 0 and nx < w and ny >= 0 and ny < h and img.get_pixel(nx, ny).a > 0.5:
					out.set_pixel(x, y, col)
					break
	return out


func _scale_nearest(img: Image, factor: int) -> Image:
	var out := img.duplicate() as Image
	out.resize(img.get_width() * factor, img.get_height() * factor, Image.INTERPOLATE_NEAREST)
	return out


func _save_asset(img: Image, filename: String) -> void:
	var path := ProjectSettings.globalize_path("res://assets/" + filename)
	img.save_png(path)
	print("  saved ", filename, " (", img.get_width(), "x", img.get_height(), ")")


# --- 1. Nhập trực tiếp Sprite CC0 từ NinjaAdventure ---------------------------

func _import_cc0_sprites() -> void:
	var axe_p := CC0_DIR + "/content_weapon_axe_sprite.png"
	if FileAccess.file_exists(axe_p):
		var im := Image.load_from_file(axe_p)
		if im:
			_save_asset(_scale_nearest(im, 2), "item_iron_axe.png")

	var sw_p := CC0_DIR + "/content_weapon_big_sword_sprite.png"
	if FileAccess.file_exists(sw_p):
		var im := Image.load_from_file(sw_p)
		if im:
			_save_asset(_scale_nearest(im, 2), "item_iron_sword.png")

	var pig_p := CC0_DIR + "/content_character_pig_pig.png"
	if FileAccess.file_exists(pig_p):
		var im := Image.load_from_file(pig_p)
		if im:
			var fw := im.get_width() / 2
			var fh := im.get_height()
			var f0 := _new_img(fw + 4, fh + 4)
			f0.blit_rect(im, Rect2i(0, 0, fw, fh), Vector2i(2, 2))
			# Nhuộm sắc nâu rừng ấm áp + thêm nanh trắng nhỏ thành Heo rừng dễ thương
			for x in f0.get_width():
				for y in f0.get_height():
					var c := f0.get_pixel(x, y)
					if c.a > 0.5 and c.r > 0.55 and c.g > 0.35:
						f0.set_pixel(x, y, c.darkened(0.28))
			_pset(f0, 3, fh - 4, Color("fff8e7"))
			_pset(f0, 3, fh - 5, Color("fff8e7"))
			_save_asset(_scale_nearest(f0, 2), "boar.png")


# --- 2. Động vật chi tiết cao (Gà, Dê, Cừu, Thỏ) -----------------------------

func _bake_animals() -> void:
	# Gà rừng tròn trịa có vân cánh, mào đỏ tươi, viền mảnh
	var f := _new_img(36, 34)
	_line(f, 15, 25, 15, 31, Color("e69c24"), 2)
	_line(f, 21, 25, 21, 31, Color("d48417"), 2)
	_ellipse(f, 26, 15, 5, 6, Color("b8834b"))       # đuôi
	_ellipse(f, 27, 13, 3, 4, Color("d49f66"))
	_ellipse(f, 18, 19, 9, 7, Color("e6cfa8"))       # thân dưới
	_ellipse(f, 18, 17, 8, 6, Color("f5e5c6"))       # thân sáng
	_ellipse(f, 13, 12, 5.5, 5.5, Color("f7ebd2"))   # đầu
	_ellipse(f, 19, 19, 4.5, 3.2, Color("c7965f"))   # cánh
	_ellipse(f, 13, 6, 3.2, 2.5, Color("e03c4a"))    # mào đỏ
	_rect(f, 6, 12, 4, 2, Color("f5a623"))           # mỏ
	_rect(f, 9, 14, 2, 3, Color("d93848"))           # tích đỏ
	_rect(f, 11, 11, 2, 2, OUT_LINE)                 # mắt
	_pset(f, 11, 11, Color.WHITE)
	_save_asset(_outline(f), "fowl.png")

	# Dê núi sừng cong, bộ lông trắng kem đổ bóng mượt
	var g := _new_img(42, 38)
	for lx in [13, 17, 26, 30]:
		_rect(g, lx, 25, 3, 10, Color("cfc4b4"))
		_rect(g, lx, 33, 3, 2, Color("523d2b"))
	_ellipse(g, 22, 21, 11, 7, Color("ded6c8"))
	_ellipse(g, 22, 19, 9.5, 5.5, Color("f4efe6"))
	_ellipse(g, 33, 18, 3, 2, Color("cfc4b4"))       # đuôi
	_ellipse(g, 12, 14, 6, 5, Color("f4efe6"))       # đầu
	_line(g, 11, 9, 14, 3, Color("8a6a46"), 2)       # sừng
	_line(g, 15, 9, 19, 4, Color("705436"), 2)
	_rect(g, 9, 19, 2, 4, Color("cfc4b4"))           # râu dê
	_rect(g, 10, 13, 2, 2, OUT_LINE)
	_save_asset(_outline(g), "goat.png")

	# Cừu trắng lông xù bồng bềnh kiểu đám mây
	var sh := _new_img(42, 36)
	for lx in [13, 18, 25, 29]:
		_rect(sh, lx, 25, 3, 8, Color("5c483d"))
	_ellipse(sh, 22, 19, 12, 8.5, Color("dfdbe0"))
	for c in [Vector2(16, 15), Vector2(22, 14), Vector2(28, 16), Vector2(18, 21), Vector2(26, 21), Vector2(31, 18)]:
		_ellipse(sh, c.x, c.y, 5.5, 4.5, Color("faf8fc"))
	_ellipse(sh, 10, 16, 5, 4.5, Color("5c483d"))    # mặt cừu nâu sẫm
	_ellipse(sh, 13, 13, 2.5, 1.5, Color("47362d"))  # tai
	_ellipse(sh, 11, 11, 4, 2.5, Color("faf8fc"))    # chỏm lông đầu
	_pset(sh, 9, 15, Color.WHITE)
	_pset(sh, 8, 15, OUT_LINE)
	_save_asset(_outline(sh), "sheep.png")

	# Thỏ trắng tai dài đáng yêu
	var rb := _new_img(32, 32)
	_ellipse(rb, 23, 22, 3, 3, Color("ffffff"))      # đuôi bông
	_ellipse(rb, 17, 22, 7, 5.5, Color("e8e2dc"))
	_ellipse(rb, 16, 21, 6, 4.5, Color("fbf9f7"))
	_ellipse(rb, 11, 17, 4.5, 4, Color("fbf9f7"))    # đầu
	_ellipse(rb, 11, 9, 2, 5.5, Color("fbf9f7"))     # tai 1
	_ellipse(rb, 14, 10, 2, 5.0, Color("ede6e1"))    # tai 2
	_line(rb, 11, 7, 11, 12, Color("f2a7b5"), 1)     # lòng tai hồng
	_rect(rb, 12, 26, 4, 2, Color("e8e2dc"))
	_rect(rb, 18, 26, 4, 2, Color("dfd7d0"))
	_pset(rb, 9, 16, Color("d93848"))                # mắt hồng ngọc
	_pset(rb, 7, 18, Color("f2a7b5"))                # mũi hồng
	_save_asset(_outline(rb), "rabbit.png")


# --- 3. Cây cối, Thực vật & Quặng khoáng sản ----------------------------------

func _make_oak_canopy(with_apples: bool, ripe: bool) -> Image:
	var im := _new_img(68, 86)
	# Thân gỗ sồi chắc khỏe có rễ xoè
	_rect(im, 28, 52, 12, 28, Color("6e472b"))
	_rect(im, 30, 52, 5, 27, Color("8c5d38"))
	_line(im, 28, 76, 23, 81, Color("6e472b"), 3)
	_line(im, 39, 76, 44, 81, Color("57361f"), 3)
	# Tán lá nhiều cụm tròn chồng lớp tạo khối 3D
	var dark_blobs := [Vector2(20, 42), Vector2(48, 42), Vector2(34, 46), Vector2(16, 30), Vector2(52, 30)]
	for b in dark_blobs:
		_ellipse(im, b.x, b.y, 13, 11, Color("2e6e3e"))
	var mid_blobs := [Vector2(22, 28), Vector2(46, 28), Vector2(34, 34), Vector2(34, 20)]
	for b in mid_blobs:
		_ellipse(im, b.x, b.y, 14, 12, Color("439450"))
	var hi_blobs := [Vector2(25, 22), Vector2(41, 23), Vector2(33, 15)]
	for b in hi_blobs:
		_ellipse(im, b.x, b.y, 10, 8, Color("63ba65"))
	_ellipse(im, 31, 13, 6, 4, Color("87d67c"))

	if with_apples and ripe:
		for ap in [Vector2(20, 32), Vector2(34, 25), Vector2(46, 33), Vector2(27, 41), Vector2(41, 42)]:
			_ellipse(im, ap.x, ap.y, 3.2, 3.2, Color("d93240"))
			_pset(im, int(ap.x) - 1, int(ap.y) - 1, Color("ff858f"))
			_pset(im, int(ap.x), int(ap.y) - 3, Color("3c2415"))
	return _outline(im)


func _bake_flora_and_ores() -> void:
	_save_asset(_make_oak_canopy(false, false), "oak_tree.png")
	_save_asset(_make_oak_canopy(true, true), "apple_tree.png")
	_save_asset(_make_oak_canopy(true, false), "apple_tree_picked.png")

	# Cây dừa bờ cát uốn cong duyên dáng
	var palm := _new_img(72, 90)
	for i in range(48):
		var t := float(i) / 47.0
		var px := int(round(34.0 + sin(t * 1.4) * 7.0))
		var py := 82 - i
		var w := int(round(lerpf(5.0, 3.0, t)))
		var col := Color("8a5d3b") if (i % 5 == 0) else Color("a8774c")
		_rect(palm, px - w, py, w * 2, 2, col)
	var top := Vector2(40, 33)
	# Tán tàu lá dừa toả 6 hướng
	for ang in [-2.6, -2.0, -1.1, -0.3, 0.4, 2.8]:
		for s in range(24):
			var st := float(s) / 23.0
			var lx := int(round(top.x + cos(ang) * s * 1.15))
			var ly := int(round(top.y + sin(ang) * s * 0.75 + st * st * 9.0))
			var lc := Color("3b8c47") if st > 0.6 else Color("5ec264")
			_ellipse(palm, lx, ly, lerpf(3.5, 1.2, st), lerpf(2.5, 1.0, st), lc)
	# Chùm quả dừa nâu dưới tán
	for cc in [Vector2(37, 36), Vector2(43, 36), Vector2(40, 39)]:
		_ellipse(palm, cc.x, cc.y, 2.8, 2.8, Color("694224"))
		_pset(palm, int(cc.x) - 1, int(cc.y) - 1, Color("99663d"))
	_save_asset(_outline(palm), "palm_tree.png")

	# Đá tảng đa diện 3D có rêu xanh bám
	var rk := _new_img(56, 44)
	_ellipse(rk, 28, 26, 22, 13, Color("5b5d69"))
	_ellipse(rk, 27, 22, 20, 12, Color("7d808f"))
	_ellipse(rk, 23, 18, 13, 8, Color("a3a7b8"))
	_ellipse(rk, 20, 15, 7, 4, Color("c5c9d6"))
	_line(rk, 30, 18, 36, 26, Color("484a54"), 2)
	# Đốm rêu xanh tự nhiên
	_ellipse(rk, 15, 29, 5, 3, Color("4b9452"))
	_ellipse(rk, 39, 31, 4, 2.5, Color("3c7d44"))
	_save_asset(_outline(rk), "rock.png")

	# Mỏ Quặng Sắt: đá sẫm lộ mạch sắt ánh cam-kim loại
	var ore := _new_img(56, 44)
	_ellipse(ore, 28, 26, 22, 13, Color("3f404a"))
	_ellipse(ore, 27, 22, 20, 12, Color("585a66"))
	_ellipse(ore, 23, 18, 12, 7, Color("727585"))
	for vn in [Vector2(18, 22), Vector2(29, 17), Vector2(36, 24), Vector2(25, 28), Vector2(15, 29)]:
		_ellipse(ore, vn.x, vn.y, 3.5, 2.5, Color("c77b48"))
		_ellipse(ore, vn.x - 1, vn.y - 1, 1.8, 1.4, Color("ffd29e"))
	_save_asset(_outline(ore), "iron_ore.png")

	# Bụi quả mọng làm lại dày lá & quả bóng
	var bush := _new_img(54, 46)
	for b in [Vector2(18, 28), Vector2(36, 28), Vector2(27, 30)]:
		_ellipse(bush, b.x, b.y, 13, 10, Color("2d6e3e"))
	for b in [Vector2(20, 22), Vector2(34, 23), Vector2(27, 18)]:
		_ellipse(bush, b.x, b.y, 12, 9, Color("459952"))
	_ellipse(bush, 25, 15, 8, 5, Color("68c26a"))
	for bp in [Vector2(16, 25), Vector2(25, 22), Vector2(35, 26), Vector2(22, 31), Vector2(31, 32), Vector2(29, 16)]:
		_ellipse(bush, bp.x, bp.y, 2.6, 2.6, Color("d93245"))
		_pset(bush, int(bp.x) - 1, int(bp.y) - 1, Color("ff99a4"))
	_save_asset(_outline(bush), "berry_bush.png")

	# Cụm Nấm Rừng đỏ chấm trắng + nấm nâu
	var mush := _new_img(42, 38)
	_ellipse(mush, 21, 31, 14, 4, Color("3c7d44"))
	# Nấm lớn
	_rect(mush, 15, 20, 6, 11, Color("f2eadc"))
	_ellipse(mush, 18, 17, 10, 6.5, Color("d9363e"))
	for sp in [Vector2(13, 16), Vector2(19, 14), Vector2(23, 17)]:
		_ellipse(mush, sp.x, sp.y, 1.8, 1.4, Color("fff8f0"))
	# Nấm nhỏ bên cạnh
	_rect(mush, 28, 24, 4, 7, Color("e8dec8"))
	_ellipse(mush, 30, 22, 6.5, 4.5, Color("e07a38"))
	_pset(mush, 29, 21, Color("fff8f0"))
	_save_asset(_outline(mush), "mushroom_patch.png")

	# Bụi Hoa Hướng Dương / Hoa Rừng rực rỡ
	var flw := _new_img(46, 44)
	_ellipse(flw, 23, 33, 14, 7, Color("388045"))
	_ellipse(flw, 23, 30, 12, 6, Color("52ab5c"))
	for fp in [Vector2(15, 21), Vector2(30, 18), Vector2(23, 27)]:
		_line(flw, int(fp.x), int(fp.y), int(fp.x), 34, Color("388045"), 2)
		_ellipse(flw, fp.x, fp.y, 6.0, 6.0, Color("ffca3a"))
		_ellipse(flw, fp.x, fp.y, 2.8, 2.8, Color("784421"))
	_save_asset(_outline(flw), "wildflower_bush.png")


# --- 4. Công trình mới: Lò nung đá (Furnace) & Tổ ong gỗ (Beehive) -----------

func _bake_structures() -> void:
	for lit in [false, true]:
		var fn := _new_img(56, 58)
		_ellipse(fn, 28, 46, 22, 9, Color("4a4c57"))
		_rect(fn, 10, 18, 36, 30, Color("6d7080"))
		_ellipse(fn, 28, 18, 18, 9, Color("8c90a1"))
		# Đường mạch gạch đá
		_line(fn, 10, 28, 45, 28, Color("4a4c57"), 1)
		_line(fn, 28, 18, 28, 28, Color("4a4c57"), 1)
		_line(fn, 19, 28, 19, 46, Color("4a4c57"), 1)
		_line(fn, 37, 28, 37, 46, Color("4a4c57"), 1)
		# Cửa lò vòm
		_ellipse(fn, 28, 38, 9, 8, Color("231f26"))
		if lit:
			_ellipse(fn, 28, 39, 7, 6, Color("f26419"))
			_ellipse(fn, 28, 40, 4.5, 4, Color("ffd166"))
		_save_asset(_outline(fn), "furnace_lit.png" if lit else "furnace.png")

	# Tổ ong gỗ nhiều tầng có giọt mật vàng
	var bh := _new_img(50, 54)
	_rect(bh, 13, 38, 6, 10, Color("5c3b1e"))
	_rect(bh, 31, 38, 6, 10, Color("5c3b1e"))
	_rect(bh, 10, 16, 30, 26, Color("c98d42"))
	for y in [22, 29, 36]:
		_line(bh, 10, y, 39, y, Color("8f5c26"), 2)
	# Mái gỗ dốc
	_line(bh, 7, 17, 25, 8, Color("7d4e24"), 4)
	_line(bh, 43, 17, 25, 8, Color("69401c"), 4)
	# Lỗ ong bay ra + giọt mật vàng óng
	_ellipse(bh, 25, 32, 3.5, 2.5, Color("291a0d"))
	_ellipse(bh, 29, 35, 2.0, 2.8, Color("ffbe0b"))
	_save_asset(_outline(bh), "beehive.png")


# --- 5. Vũ khí, Công cụ, Áo ấm & Vật phẩm 32x32 sắc nét -----------------------

func _bake_items() -> void:
	# Cuốc chim đá/sắt (Pickaxe)
	var pk := _new_img(32, 32)
	_line(pk, 7, 25, 23, 9, Color("8f5c34"), 3)
	_line(pk, 13, 6, 26, 19, Color("9da3b5"), 4)
	_line(pk, 14, 6, 25, 17, Color("cfd5e6"), 2)
	_save_asset(_outline(pk), "item_pickaxe.png")

	# Cung săn (Bow)
	var bw := _new_img(32, 32)
	for i in range(21):
		var a := lerpf(-1.15, 1.15, float(i) / 20.0)
		var bx := int(round(12.0 + cos(a) * 11.0))
		var by := int(round(16.0 + sin(a) * 11.0))
		_rect(bw, bx, by, 2, 2, Color("a66b38"))
	_line(bw, 17, 6, 17, 26, Color("e6e1d8"), 1)
	_save_asset(_outline(bw), "item_bow.png")

	# Mũi tên (Arrow)
	var ar := _new_img(32, 32)
	_line(ar, 7, 25, 24, 8, Color("b57c47"), 2)
	_line(ar, 21, 7, 26, 6, Color("cfd5e6"), 2)
	_line(ar, 25, 11, 26, 6, Color("cfd5e6"), 2)
	_line(ar, 6, 23, 9, 26, Color("e03c4a"), 2)
	_save_asset(_outline(ar), "item_arrow.png")

	# Áo choàng lông cừu ấm (Wool Coat)
	var wc := _new_img(32, 32)
	_rect(wc, 9, 9, 14, 17, Color("dfdbe0"))
	_rect(wc, 5, 10, 5, 10, Color("cfc9d1"))
	_rect(wc, 22, 10, 5, 10, Color("cfc9d1"))
	_ellipse(wc, 16, 9, 5, 3, Color("ffffff"))
	_rect(wc, 15, 12, 2, 14, Color("8a5a36"))
	_save_asset(_outline(wc), "item_wool_coat.png")

	# Quặng sắt & Phôi sắt
	var io := _new_img(32, 32)
	_ellipse(io, 16, 17, 9, 7, Color("5c5e6b"))
	for p in [Vector2(13, 15), Vector2(19, 16), Vector2(16, 20)]:
		_ellipse(io, p.x, p.y, 2.5, 2.0, Color("e08a4b"))
	_save_asset(_outline(io), "item_iron_ore.png")

	var ib := _new_img(32, 32)
	_line(ib, 7, 20, 22, 11, Color("8c93a8"), 7)
	_line(ib, 8, 18, 21, 10, Color("dce2f2"), 4)
	_save_asset(_outline(ib), "item_iron_bar.png")

	# Lông cừu, Thịt sống, Thịt nướng, Táo, Dừa, Nấm, Súp nấm, Mật ong, Cà rốt, Hạt cà rốt
	var wl := _new_img(32, 32)
	for p in [Vector2(13, 17), Vector2(19, 17), Vector2(16, 13), Vector2(16, 20)]:
		_ellipse(wl, p.x, p.y, 5.5, 4.5, Color("faf8fc"))
	_save_asset(_outline(wl), "item_wool.png")

	for cooked in [false, true]:
		var mt := _new_img(32, 32)
		_line(mt, 8, 23, 13, 18, Color("f2eadc"), 3)
		_ellipse(mt, 18, 15, 8, 6, Color("9e4724") if cooked else Color("d94c57"))
		_ellipse(mt, 17, 13, 5, 3.5, Color("c96b38") if cooked else Color("f27983"))
		_save_asset(_outline(mt), "item_cooked_meat.png" if cooked else "item_raw_meat.png")

	var ap := _new_img(32, 32)
	_ellipse(ap, 16, 18, 8, 7.5, Color("d93240"))
	_ellipse(ap, 13, 15, 3, 3, Color("ff858f"))
	_line(ap, 16, 9, 17, 6, Color("5c3b1e"), 2)
	_ellipse(ap, 19, 9, 3, 1.8, Color("52ab5c"))
	_save_asset(_outline(ap), "item_apple.png")

	var co := _new_img(32, 32)
	_ellipse(co, 16, 17, 8, 8, Color("6e4526"))
	_ellipse(co, 14, 14, 4, 4, Color("8f5d38"))
	for p in [Vector2(18, 18), Vector2(20, 15), Vector2(20, 20)]:
		_pset(co, int(p.x), int(p.y), Color("361f0f"))
	_save_asset(_outline(co), "item_coconut.png")

	var mu := _new_img(32, 32)
	_rect(mu, 13, 17, 6, 9, Color("f2eadc"))
	_ellipse(mu, 16, 14, 9, 6, Color("d9363e"))
	_ellipse(mu, 13, 13, 2, 1.5, Color.WHITE)
	_ellipse(mu, 19, 15, 1.8, 1.5, Color.WHITE)
	_save_asset(_outline(mu), "item_mushroom.png")

	var ms := _new_img(32, 32)
	_ellipse(ms, 16, 20, 10, 6, Color("8a5a36"))
	_ellipse(ms, 16, 17, 8.5, 4, Color("e6b88a"))
	_ellipse(ms, 14, 17, 2.5, 1.5, Color("d9363e"))
	_save_asset(_outline(ms), "item_mushroom_soup.png")

	var hn := _new_img(32, 32)
	_rect(hn, 10, 11, 12, 14, Color("f5a623"))
	_rect(hn, 12, 13, 4, 10, Color("ffd666"))
	_rect(hn, 9, 8, 14, 3, Color("d9c7a3"))
	_save_asset(_outline(hn), "item_honey.png")

	var cr := _new_img(32, 32)
	_line(cr, 9, 24, 21, 12, Color("f2741f"), 5)
	_line(cr, 10, 23, 20, 13, Color("ff9b42"), 2)
	_line(cr, 22, 11, 26, 7, Color("4ea854"), 2)
	_line(cr, 22, 11, 23, 5, Color("63c768"), 2)
	_save_asset(_outline(cr), "item_carrot.png")

	var cs := _new_img(32, 32)
	for p in [Vector2(11, 16), Vector2(17, 13), Vector2(15, 20), Vector2(20, 18)]:
		_ellipse(cs, p.x, p.y, 2.2, 1.8, Color("e8833a"))
	_save_asset(_outline(cs), "item_carrot_seed.png")


# --- 6. Thế giới Tiền sử: Dương xỉ & Khủng long -------------------------------

func _bake_prehistoric() -> void:
	# 1. Bụi Dương xỉ cổ đại xoè nhiều nhánh lá răng cưa
	var fb := _new_img(56, 46)
	for ang in [-2.55, -2.05, -1.57, -1.08, -0.58, -2.85, -0.30]:
		var len_f := 20 if absf(ang + 1.57) > 0.6 else 24
		for s in range(len_f):
			var t := float(s) / float(len_f)
			var fx := int(round(28.0 + cos(ang) * s * 1.05))
			var fy := int(round(39.0 + sin(ang) * s * 0.85 + t * t * 5.0))
			var w := maxi(1, int(round((1.0 - absf(t - 0.45)) * 3.4)))
			var col := Color("24693d") if s % 3 == 0 else (Color("3ba158") if t < 0.65 else Color("68cf73"))
			_ellipse(fb, fx, fy, w, maxf(1.0, w * 0.7), col)
	# Mầm dương xỉ cuộn tròn ở giữa (fiddlehead)
	_line(fb, 28, 38, 28, 24, Color("56bd66"), 2)
	_ellipse(fb, 30, 23, 2.8, 2.8, Color("84e386"))
	_save_asset(_outline(fb), "fern_bush.png")

	# 2. Cây Dương xỉ Thân Gỗ khổng lồ (Tree Fern tiền sử)
	var gf := _new_img(74, 92)
	for i in range(48):
		var py := 84 - i
		var w := int(round(lerpf(6.0, 3.8, float(i) / 48.0)))
		var col := Color("4f3321") if (i % 4 == 0) else Color("6e4830")
		_rect(gf, 37 - w, py, w * 2, 2, col)
	var crown := Vector2(37, 35)
	for ang in [-2.8, -2.25, -1.75, -1.35, -0.85, -0.35, 0.15, 2.95]:
		for s in range(27):
			var st := float(s) / 26.0
			var lx := int(round(crown.x + cos(ang) * s * 1.15))
			var ly := int(round(crown.y + sin(ang) * s * 0.72 + st * st * 10.0))
			var lc := Color("277041") if (s % 3 == 0) else (Color("44ad5f") if st < 0.7 else Color("72d97b"))
			_ellipse(gf, lx, ly, lerpf(4.0, 1.2, st), lerpf(2.8, 1.0, st), lc)
	_ellipse(gf, 35, 32, 3.0, 3.0, Color("84e386"))
	_ellipse(gf, 40, 33, 2.6, 2.6, Color("84e386"))
	_save_asset(_outline(gf), "giant_fern.png")

	# 3. Khủng long Ba Sừng (Triceratops) - quay mặt sang trái khớp chiều flip_h của Animal
	var tri := _new_img(56, 42)
	for lx in [19, 25, 35, 41]:
		_rect(tri, lx, 28, 5, 10, Color("4a7048"))
		_rect(tri, lx, 36, 5, 2, Color("d9d2c5"))
	# Đuôi to khoẻ phía phải
	_line(tri, 43, 23, 52, 27, Color("5a8756"), 5)
	_line(tri, 48, 25, 53, 28, Color("4a7048"), 3)
	# Thân giáp dày
	_ellipse(tri, 31, 23, 14, 9.5, Color("4a7048"))
	_ellipse(tri, 31, 21, 12.5, 7.5, Color("669c60"))
	_ellipse(tri, 32, 18, 8, 4, Color("85bd79"))
	# Diềm cổ lớn đặc trưng (Frill)
	_ellipse(tri, 19, 16, 6.5, 9.5, Color("558552"))
	_ellipse(tri, 20, 16, 4.5, 7.5, Color("7ab370"))
	for fy in [8, 12, 16, 20]:
		_pset(tri, 23, fy, Color("f0ead8"))
	# Đầu + mỏ vẹt + 3 sừng ngà trắng
	_ellipse(tri, 12, 21, 7.5, 6.0, Color("669c60"))
	_rect(tri, 5, 22, 4, 4, Color("4a7048"))
	_line(tri, 13, 15, 4, 11, Color("f5efe0"), 2)    # 2 sừng dài trên trán
	_line(tri, 15, 17, 6, 14, Color("dfd7c5"), 2)
	_line(tri, 7, 20, 4, 17, Color("f5efe0"), 2)     # sừng mũi
	_rect(tri, 11, 19, 2, 2, OUT_LINE)
	_pset(tri, 11, 19, Color.WHITE)
	_save_asset(_outline(tri), "triceratops.png")

	# 4. Khủng long Mào Dài (Parasaurolophus) - xanh ngọc điểm sọc cam tiền sử
	var para := _new_img(52, 46)
	_rect(para, 22, 29, 4, 13, Color("2e7d75"))
	_rect(para, 29, 28, 5, 14, Color("3b998f"))
	_line(para, 34, 24, 48, 28, Color("3b998f"), 5)  # đuôi dài
	_ellipse(para, 27, 24, 11, 7.5, Color("2e7d75"))
	_ellipse(para, 27, 22, 9.5, 6.0, Color("48b5a8"))
	# Vằn cam ấm trên lưng
	for sx in [23, 28, 33]:
		_rect(para, sx, 17, 2, 5, Color("f29f4b"))
	# Cổ cao + đầu + mào cong dài ra sau
	_line(para, 18, 22, 14, 12, Color("48b5a8"), 6)
	_ellipse(para, 11, 12, 5.5, 4.0, Color("48b5a8"))
	_line(para, 12, 10, 23, 5, Color("e87a3d"), 3)   # mào hồng cam
	_line(para, 13, 11, 22, 6, Color("ffb566"), 1)
	_rect(para, 10, 11, 2, 2, OUT_LINE)
	_save_asset(_outline(para), "parasaur.png")

	# 5. Khủng long Săn Mồi (Velociraptor) - 2 chân nhanh nhẹn, vằn cam-nâu, vuốt sắc
	var rap := _new_img(52, 42)
	_line(rap, 21, 27, 19, 37, Color("8c4f2b"), 3)
	_line(rap, 27, 27, 29, 37, Color("a86036"), 3)
	_line(rap, 16, 37, 21, 37, Color("f0ead8"), 2)   # móng vuốt liềm
	_line(rap, 26, 37, 31, 37, Color("f0ead8"), 2)
	_line(rap, 32, 22, 49, 18, Color("a86036"), 4)   # đuôi vểnh thẳng thăng bằng
	_ellipse(rap, 25, 22, 10, 6.5, Color("8c4f2b"))
	_ellipse(rap, 25, 20, 8.5, 5.0, Color("c4723d"))
	for sx in [21, 25, 30]:
		_rect(rap, sx, 16, 2, 5, Color("522914"))    # vằn hổ trên lưng
	_line(rap, 17, 19, 13, 12, Color("c4723d"), 5)   # cổ
	_ellipse(rap, 9, 12, 6.5, 4.2, Color("c4723d"))  # hàm dài
	_line(rap, 5, 14, 12, 14, Color("f5efe0"), 1)    # hàng răng nhọn
	_line(rap, 15, 24, 11, 27, Color("a86036"), 2)   # tay trước có vuốt
	_pset(rap, 9, 11, Color("ffd13b"))               # mắt vàng dữ tợn
	_pset(rap, 8, 11, OUT_LINE)
	_save_asset(_outline(rap), "raptor.png")

	# 6. Vật phẩm Tiền sử: Đọt dương xỉ, Trứng khủng long, Răng khủng long, Giáo răng khủng long
	var fs := _new_img(32, 32)
	_line(fs, 11, 26, 17, 13, Color("3ba158"), 3)
	_ellipse(fs, 19, 11, 5.5, 5.5, Color("56bd66"))
	_ellipse(fs, 19, 11, 2.5, 2.5, Color("24693d"))
	_line(fs, 13, 21, 9, 17, Color("56bd66"), 2)
	_line(fs, 15, 19, 21, 19, Color("56bd66"), 2)
	_save_asset(_outline(fs), "item_fern_shoot.png")

	var de := _new_img(32, 32)
	_ellipse(de, 16, 17, 8.5, 10.5, Color("dfd9c3"))
	_ellipse(de, 14, 14, 5.5, 7.0, Color("f5f0de"))
	for sp in [Vector2(13, 13), Vector2(19, 16), Vector2(14, 21), Vector2(18, 22)]:
		_ellipse(de, sp.x, sp.y, 2.2, 2.0, Color("569e62"))
	_save_asset(_outline(de), "item_dino_egg.png")

	var dt := _new_img(32, 32)
	for i in range(16):
		var t := float(i) / 15.0
		var tx := int(round(12.0 + t * 8.0 - sin(t * 2.2) * 3.0))
		var ty := 24 - i
		var w := maxi(1, int(round((1.0 - t * 0.8) * 4.5)))
		_rect(dt, tx, ty, w, 2, Color("f5efe0") if i > 4 else Color("c9bfa6"))
	_save_asset(_outline(dt), "item_dino_tooth.png")

	var ds := _new_img(32, 32)
	_line(ds, 6, 26, 20, 12, Color("8a5832"), 3)
	_line(ds, 18, 14, 21, 11, Color("c93b3b"), 3)   # dây buộc đỏ tiền sử
	_line(ds, 20, 12, 27, 5, Color("f5efe0"), 4)
	_line(ds, 21, 11, 27, 5, Color("ffffff"), 2)
	_save_asset(_outline(ds), "item_dino_spear.png")


# --- 7. Trùm T-Rex, Yên cưỡi, Tù và, Bùa cổ đại & Rương kho báu ---------------

func _bake_endgame() -> void:
	# 1. Trùm Khủng long Bạo Chúa (Boss T-Rex) 76x62 hùng dũng (quay mặt sang trái)
	var rex := _new_img(76, 62)
	# Chân sau cơ bắp + móng vuốt lớn
	_rect(rex, 30, 41, 7, 15, Color("4a1c1c"))
	_rect(rex, 40, 40, 8, 16, Color("6b2727"))
	_rect(rex, 26, 54, 9, 3, Color("e8dec8"))
	_rect(rex, 37, 54, 9, 3, Color("f5efe0"))
	# Đuôi dài lực lưỡng
	_line(rex, 49, 34, 71, 28, Color("6b2727"), 8)
	_line(rex, 60, 31, 73, 27, Color("4a1c1c"), 5)
	# Thân khổng lồ
	_ellipse(rex, 39, 33, 16, 11, Color("4a1c1c"))
	_ellipse(rex, 38, 31, 14, 9, Color("7d2e28"))
	_ellipse(rex, 36, 36, 10, 5, Color("a65238"))
	# Hàng gai lưng đỏ cam rực lửa
	for gx in [28, 34, 40, 46, 52, 58]:
		_rect(rex, gx, 20, 3, 4, Color("f26419"))
		_pset(rex, gx + 1, 19, Color("ffd166"))
	# Cổ to + Đầu bạo chúa + Hàm răng trắng sắc nhọn
	_line(rex, 26, 29, 20, 17, Color("7d2e28"), 10)
	_ellipse(rex, 14, 15, 11, 7, Color("8c342b"))
	_rect(rex, 5, 18, 15, 5, Color("591f1b"))         # hàm dưới
	for tx in [6, 9, 12, 15]:
		_rect(rex, tx, 16, 2, 3, Color("ffffff"))     # răng nanh
	# Tay nhỏ đặc trưng T-Rex
	_line(rex, 25, 34, 20, 38, Color("6b2727"), 3)
	# Mắt rực lửa vàng cam + sừng mày
	_rect(rex, 13, 11, 4, 2, Color("ffbe0b"))
	_line(rex, 12, 9, 17, 8, Color("f26419"), 2)
	_save_asset(_outline(rex), "boss_rex.png")

	# 2. Rương Kho Báu Cổ Đại (Ancient Chest đá viền vàng ngọc lục bảo)
	var ac := _new_img(56, 52)
	_rect(ac, 10, 16, 36, 28, Color("3c4252"))
	_rect(ac, 13, 19, 30, 10, Color("566075"))
	# Đai vàng cổ đại
	for bx in [14, 38]:
		_rect(ac, bx, 16, 4, 28, Color("e6b43b"))
	_rect(ac, 10, 28, 36, 3, Color("c99726"))
	# Ngọc quý phát sáng ở ổ khoá
	_ellipse(ac, 28, 29, 4, 4, Color("ffd166"))
	_ellipse(ac, 28, 29, 2.2, 2.2, Color("3bf2c5"))
	_save_asset(_outline(ac), "ancient_chest.png")

	# 3. Yên cưỡi Khủng long (Saddle)
	var sd := _new_img(32, 32)
	_ellipse(sd, 16, 16, 10, 6, Color("8f5329"))
	_ellipse(sd, 16, 14, 8, 4, Color("b86f3b"))
	_rect(sd, 8, 10, 4, 6, Color("cfc9d1"))           # đệm lông cừu êm
	_line(sd, 15, 20, 15, 27, Color("5c361a"), 2)     # bàn đạp
	_rect(sd, 13, 26, 5, 2, Color("d4af37"))
	_save_asset(_outline(sd), "item_saddle.png")

	# 4. Tù và Cổ Đại triệu hồi Boss (Boss Horn)
	var bh := _new_img(32, 32)
	for i in range(18):
		var t := float(i) / 17.0
		var hx := int(round(8.0 + t * 16.0))
		var hy := int(round(22.0 - sin(t * 2.2) * 8.0 - t * 6.0))
		var r := lerpf(1.5, 4.8, t)
		_ellipse(bh, hx, hy, r, r, Color("dfd7c5") if i % 4 != 0 else Color("a85432"))
	_save_asset(_outline(bh), "item_boss_horn.png")

	# 5. Bùa Cổ Đại chiến thắng T-Rex (Primal Amulet)
	var am := _new_img(32, 32)
	_ellipse(am, 16, 13, 8, 7, Color("785233"))
	_ellipse(am, 16, 19, 6.5, 6.5, Color("ffd166"))
	_ellipse(am, 16, 19, 4.0, 4.0, Color("ff3b5c"))
	_pset(am, 15, 17, Color.WHITE)
	_save_asset(_outline(am), "item_primal_amulet.png")
