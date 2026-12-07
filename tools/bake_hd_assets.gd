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
	_bake_aquatic_and_zone_fauna()
	_bake_mangrove_and_ice_age()
	# Lưu ý: 12 tượng kỷ niệm (statue_*.png) là sprite pixel-art HD dựng riêng từ ảnh gốc,
	# không chạy _bake_memorial_statues() để tránh ghi đè bản HD.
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

	# 6. Giáp Sắt (Iron Armor)
	var arm := _new_img(32, 32)
	_rect(arm, 8, 7, 16, 18, Color("8a95a5"))          # thân giáp thép
	_rect(arm, 5, 7, 5, 8, Color("a9b4c4"))           # cầu vai trái
	_rect(arm, 22, 7, 5, 8, Color("a9b4c4"))          # cầu vai phải
	_rect(arm, 10, 9, 12, 6, Color("c7d1de"))         # mảng ngực sáng
	_rect(arm, 12, 5, 8, 3, Color("4b5463"))          # cổ áo
	_rect(arm, 8, 20, 16, 3, Color("6b4423"))         # thắt lưng da
	_rect(arm, 14, 20, 4, 3, Color("ffd166"))         # khoá vàng
	_save_asset(_outline(arm), "item_iron_armor.png")

	# 7. Bẫy chông (Item & World Sprite)
	var st_i := _new_img(32, 32)
	_rect(st_i, 5, 18, 22, 9, Color("7c4f28"))
	_rect(st_i, 7, 19, 18, 5, Color("9e6838"))
	for sx in [9, 15, 21]:
		_line(st_i, sx, 20, sx, 8, Color("b8c2cf"), 2)
		_pset(st_i, sx, 7, Color.WHITE)
	_save_asset(_outline(st_i), "item_spike_trap.png")

	var st_w := _new_img(56, 48)
	_rect(st_w, 6, 22, 44, 18, Color("633d1d"))
	_rect(st_w, 9, 24, 38, 13, Color("8f5c30"))
	for row_y in [26, 33]:
		for sx in [14, 24, 34, 42]:
			_line(st_w, sx, row_y + 2, sx, row_y - 11, Color("9aa6b8"), 3)
			_line(st_w, sx, row_y, sx, row_y - 12, Color("d8e1ed"), 1)
			_pset(st_w, sx, row_y - 13, Color.WHITE)
	_save_asset(_outline(st_w), "spike_trap.png")

	# 8. Xác tàu đắm Rạng Đông (Shipwreck landmark 96x64)
	var sw := _new_img(96, 64)
	# Thân tàu gỗ gãy nghiêng cắm xuống cát
	for y in range(28, 54):
		var shrink := int(maxf(0.0, float(y - 36) * 0.85))
		var x0 := 12 + shrink
		var x1 := 82 - shrink
		for x in range(x0, x1):
			var plank := Color("6e4321") if (y % 5 == 0) else (Color("8c582e") if y < 40 else Color("543218"))
			_pset(sw, x, y, plank)
	# Vết gãy thân tàu bên phải
	_rect(sw, 66, 28, 12, 10, Color(0, 0, 0, 0))
	_line(sw, 64, 28, 72, 42, Color("422510"), 2)
	# Cột buồm gãy + cánh buồm rách màu kem
	_line(sw, 36, 32, 44, 7, Color("593518"), 4)
	_line(sw, 24, 15, 58, 12, Color("6e4321"), 2)
	for y in range(14, 31):
		var w_s := 22 - int(absf(float(y - 21)) * 0.8)
		for x in range(27, 27 + w_s):
			if (x + y) % 9 != 0:
				_pset(sw, x, y, Color("e8dec8") if y < 22 else Color("cfc3a9"))
	# Lan can, cửa sổ tròn đồng & rương tiếp tế nhỏ trên boong
	for px in [22, 34, 48, 60]:
		_ellipse(sw, px, 38, 2.5, 2.5, Color("d4a843"))
		_ellipse(sw, px, 38, 1.3, 1.3, Color("202a36"))
	_rect(sw, 44, 24, 12, 8, Color("9e6b38"))
	_rect(sw, 49, 26, 2, 3, Color("ffd166"))
	_save_asset(_outline(sw), "shipwreck.png")

	# 9. Cột đá tàn tích cổ đại rêu phong (Ruin Pillar 36x52)
	var rp := _new_img(36, 52)
	_rect(rp, 8, 38, 20, 9, Color("5d6470"))          # đế cột
	_rect(rp, 10, 39, 16, 4, Color("7b8494"))
	_rect(rp, 11, 14, 14, 25, Color("737b8a"))         # thân cột
	_rect(rp, 13, 16, 4, 21, Color("97a1b3"))          # gờ sáng
	_rect(rp, 20, 18, 3, 19, Color("505763"))          # rãnh tối
	# Đầu cột vỡ nham nhở + mảng rêu xanh cổ đại
	_rect(rp, 11, 10, 8, 5, Color("848d9e"))
	_ellipse(rp, 14, 17, 4, 3, Color("498c53"))
	_ellipse(rp, 22, 32, 3.5, 2.5, Color("3b7544"))
	_rect(rp, 14, 24, 6, 2, Color("3bf2c5"))           # ký tự cổ phát sáng nhẹ
	_save_asset(_outline(rp), "ruin_pillar.png")

	# 10. Chim Bồ Câu Trắng biểu tượng Làng Bồ Câu (pigeon.png 32x30)
	var pg := _new_img(32, 30)
	# Đuôi xoè trắng xám nhẹ bên phải (mặt quay sang trái chuẩn animal.gd)
	_line(pg, 20, 17, 27, 14, Color("dce3ec"), 4)
	_line(pg, 21, 19, 27, 19, Color("c2ccd9"), 3)
	# Thân tròn mập trắng muốt + cánh xám bạc thanh lịch
	_ellipse(pg, 16, 17, 7.5, 5.5, Color("f5f8fc"))
	_ellipse(pg, 17, 17, 5.0, 3.6, Color("d4dde8"))
	# Cổ & đầu tròn
	_ellipse(pg, 10, 12, 4.2, 4.0, Color("ffffff"))
	_rect(pg, 9, 14, 4, 2, Color("84c7a5"))            # vòng cổ ánh xanh ngọc bồ câu
	# Mỏ vàng cam nhỏ + mắt đen láy + chân hồng
	_rect(pg, 4, 12, 3, 2, Color("f4a236"))
	_pset(pg, 9, 11, Color("181425"))
	_line(pg, 14, 22, 13, 26, Color("e06d79"), 1)
	_line(pg, 18, 22, 17, 26, Color("e06d79"), 1)
	_save_asset(_outline(pg), "pigeon.png")

	# 11. Cổng Đá Dịch Chuyển Giữa Các Map (map_portal.png 64x72)
	var mp := _new_img(64, 72)
	# Bậc thềm đá
	_rect(mp, 8, 58, 48, 8, Color("565e6e"))
	_rect(mp, 11, 55, 42, 5, Color("727c8f"))
	# Vòm cổng đá cổ
	_ellipse(mp, 32, 34, 21, 24, Color("667082"))
	_ellipse(mp, 32, 34, 17, 20, Color("8893a8"))
	# Lõi xoáy dịch chuyển xanh ngọc - tím ánh sao
	_ellipse(mp, 32, 36, 13, 17, Color("1d3557"))
	_ellipse(mp, 32, 36, 10, 14, Color("2ec4b6"))
	_ellipse(mp, 32, 36, 6.5, 9.5, Color("80ffdb"))
	_ellipse(mp, 32, 36, 3.0, 5.0, Color("ffffff"))
	# Ngọc đỉnh cổng vàng rực
	_ellipse(mp, 32, 12, 4.5, 4.5, Color("ffd166"))
	_ellipse(mp, 32, 12, 2.2, 2.2, Color("ff9f1c"))
	_save_asset(_outline(mp), "map_portal.png")

	# 12. Đài Phun Nước Bồ Câu ở Quảng Trường Làng Chính (village_fountain.png 64x64)
	var vf := _new_img(64, 64)
	_ellipse(vf, 32, 44, 24, 12, Color("6c7585"))      # thành hồ đá
	_ellipse(vf, 32, 43, 21, 9.5, Color("8e98ab"))
	_ellipse(vf, 32, 43, 18, 7.5, Color("3898d4"))     # mặt nước trong xanh
	_ellipse(vf, 30, 42, 12, 4.5, Color("6ec6f5"))
	# Trụ đá giữa đài + tượng chim bồ câu đá trắng trên đỉnh
	_rect(vf, 28, 24, 8, 19, Color("9aa4b8"))
	_ellipse(vf, 32, 25, 10, 4, Color("b4bfd4"))
	_ellipse(vf, 32, 17, 6, 4.2, Color("f2f6fc"))      # thân tượng bồ câu
	_ellipse(vf, 28, 13, 3.2, 3.0, Color("ffffff"))    # đầu tượng
	# Tia nước phun lấp lánh hai bên
	_line(vf, 26, 23, 20, 38, Color("a8e6ff"), 2)
	_line(vf, 38, 23, 44, 38, Color("a8e6ff"), 2)
	_save_asset(_outline(vf), "village_fountain.png")


func _bake_aquatic_and_zone_fauna() -> void:
	# --- A. 5 LOÀI SINH VẬT DƯỚI NƯỚC ---
	# 1. Cá Chép Koi Vàng Đỏ (koi_fish.png 28x22)
	var koi := _new_img(28, 22)
	_line(koi, 19, 11, 25, 7, Color("ff7b29"), 3)
	_line(koi, 19, 11, 25, 15, Color("ffffff"), 3)
	_ellipse(koi, 13, 11, 7.5, 4.5, Color("fff8f0"))
	_ellipse(koi, 11, 10, 3.2, 2.5, Color("e63946"))    # đốm đỏ Kohaku
	_ellipse(koi, 16, 12, 2.8, 2.2, Color("ff9f1c"))    # đốm cam vàng
	_line(koi, 12, 6, 15, 7, Color("ffd166"), 2)        # vây lưng
	_pset(koi, 7, 10, Color("181425"))
	_save_asset(_outline(koi), "koi_fish.png")

	# 2. Rùa Biển Xanh (sea_turtle.png 36x28)
	var st := _new_img(36, 28)
	_line(st, 13, 8, 9, 3, Color("4da874"), 3)          # chân bơi trước trên
	_line(st, 13, 20, 9, 25, Color("4da874"), 3)        # chân bơi trước dưới
	_line(st, 24, 9, 28, 5, Color("3c8c5e"), 2)         # chân sau
	_line(st, 24, 19, 28, 23, Color("3c8c5e"), 2)
	_ellipse(st, 19, 14, 8.5, 6.5, Color("2d6a4f"))     # mai xanh ngọc
	_ellipse(st, 19, 14, 6.2, 4.5, Color("52b788"))
	_rect(st, 16, 12, 6, 4, Color("74c69d"))
	_ellipse(st, 8, 14, 3.8, 3.0, Color("65c18c"))      # đầu rùa
	_pset(st, 6, 13, Color("181425"))
	_save_asset(_outline(st), "sea_turtle.png")

	# 3. Cua Đá Đỏ (crab.png 30x24)
	var cb := _new_img(30, 24)
	for lx in [8, 11, 19, 22]:
		_line(cb, lx, 15, lx - 3 if lx < 15 else lx + 3, 20, Color("c1121f"), 2)
	_line(cb, 9, 11, 5, 6, Color("e63946"), 3)          # càng trái
	_line(cb, 21, 11, 25, 6, Color("e63946"), 3)        # càng phải
	_ellipse(cb, 5, 5, 2.5, 2.0, Color("ff6b6b"))
	_ellipse(cb, 25, 5, 2.5, 2.0, Color("ff6b6b"))
	_ellipse(cb, 15, 13, 7.0, 5.0, Color("d62828"))     # mai cua đỏ cam
	_ellipse(cb, 15, 12, 5.0, 3.0, Color("f77f00"))
	_pset(cb, 12, 8, Color("181425"))
	_pset(cb, 18, 8, Color("181425"))
	_save_asset(_outline(cb), "crab.png")

	# 4. Sứa Phát Sáng Hang Mỏ (glow_jelly.png 28x30)
	var gj := _new_img(28, 30)
	for tx in [10, 14, 18]:
		_line(gj, tx, 15, tx - 1, 25, Color("48cae4"), 2)
	_ellipse(gj, 14, 11, 7.5, 6.5, Color("00b4d8"))
	_ellipse(gj, 14, 10, 5.5, 4.5, Color("90e0ef"))
	_ellipse(gj, 13, 9, 2.8, 2.2, Color("caf0f8"))
	_save_asset(_outline(gj), "glow_jelly.png")

	# 5. Khủng Long Cổ Dài Dưới Nước Plesiosaur (plesiosaur.png 56x40)
	var pl := _new_img(56, 40)
	_line(pl, 38, 26, 51, 24, Color("2a7b88"), 4)       # đuôi nhọn
	_line(pl, 23, 29, 17, 36, Color("226470"), 4)       # vây bơi trước
	_line(pl, 35, 29, 40, 36, Color("226470"), 4)       # vây bơi sau
	_ellipse(pl, 30, 26, 11.5, 6.5, Color("3391a1"))    # thân lớn nửa nổi nửa chìm
	_ellipse(pl, 30, 24, 8.5, 4.2, Color("56b4c4"))
	# Cổ dài uốn cong vươn cao khỏi mặt nước
	_line(pl, 21, 24, 13, 10, Color("3391a1"), 5)
	_ellipse(pl, 10, 9, 5.0, 3.2, Color("48a9b8"))      # đầu nhỏ
	_pset(pl, 8, 8, Color("ffd166"))
	_save_asset(_outline(pl), "plesiosaur.png")

	# --- B. 3 LOÀI KHỦNG LONG MỚI CHO MAP KỶ KHỦNG LONG ---
	# 6. Khủng Long Gai Lưng Stegosaurus (stegosaurus.png 58x44)
	var sg := _new_img(58, 44)
	# Hàng tấm sừng lưng hình thoi màu cam hổ phách nổi bật
	for plate in [[20, 14, 4], [27, 11, 5], [34, 12, 5], [41, 16, 4]]:
		_ellipse(sg, plate[0], plate[1], plate[2] * 0.85, plate[2] * 1.25, Color("e76f51"))
		_ellipse(sg, plate[0], plate[1], plate[2] * 0.45, plate[2] * 0.75, Color("f4a261"))
	# Đuôi gai nhọn (thagomizer)
	_line(sg, 41, 25, 53, 22, Color("588157"), 5)
	_line(sg, 50, 22, 54, 16, Color("f2ece1"), 2)
	_line(sg, 52, 23, 56, 18, Color("f2ece1"), 2)
	# Chân trụ & thân vòm lớn xanh rêu
	for lx in [19, 25, 34, 39]:
		_rect(sg, lx, 30, 5, 9, Color("3a5a40"))
	_ellipse(sg, 29, 25, 14.0, 9.0, Color("588157"))
	_ellipse(sg, 29, 26, 10.5, 6.2, Color("76a371"))
	# Cổ thấp & đầu nhỏ hiền
	_line(sg, 16, 26, 9, 25, Color("588157"), 5)
	_ellipse(sg, 8, 25, 4.5, 3.2, Color("6b9969"))
	_pset(sg, 6, 24, Color("181425"))
	_save_asset(_outline(sg), "stegosaurus.png")

	# 7. Khủng Long Bọc Giáp Ankylosaurus (ankylosaurus.png 58x40)
	var ak := _new_img(58, 40)
	# Đuôi chùy đá khổng lồ phía sau
	_line(ak, 40, 24, 51, 23, Color("6c584c"), 4)
	_ellipse(ak, 52, 23, 4.8, 4.2, Color("8d99ae"))
	_ellipse(ak, 52, 22, 2.8, 2.2, Color("cbd5e1"))
	for lx in [17, 24, 33, 38]:
		_rect(ak, lx, 28, 5, 8, Color("52433a"))
	# Mai giáp cứng nâu đồng + gai trắng dọc lưng
	_ellipse(ak, 28, 24, 14.0, 8.0, Color("7f5539"))
	_ellipse(ak, 28, 22, 11.5, 5.5, Color("9c6644"))
	for spx in [18, 24, 30, 36]:
		_rect(ak, spx, 14, 3, 4, Color("e5ded2"))
		_rect(ak, spx + 1, 20, 3, 3, Color("ddb892"))
	_ellipse(ak, 11, 24, 5.2, 4.0, Color("7f5539"))
	_line(ak, 12, 20, 15, 17, Color("e5ded2"), 2)       # sừng đầu
	_pset(ak, 8, 23, Color("ffd166"))
	_save_asset(_outline(ak), "ankylosaurus.png")

	# 8. Dực Long Sải Cánh Pteranodon (pterosaur.png 52x40)
	var pt := _new_img(52, 40)
	# Hai cánh da cam đỏ dang rộng lượn gió
	_line(pt, 25, 20, 12, 8, Color("bc4749"), 5)
	_line(pt, 25, 20, 42, 9, Color("bc4749"), 5)
	_line(pt, 12, 8, 24, 23, Color("e07a5f"), 4)
	_line(pt, 42, 9, 28, 23, Color("e07a5f"), 4)
	_ellipse(pt, 25, 22, 6.5, 4.2, Color("d65a47"))
	# Mào dài phía sau gáy & mỏ nhọn dài phía trước
	_line(pt, 16, 15, 24, 11, Color("f2cc8f"), 3)
	_line(pt, 16, 16, 5, 18, Color("f4a261"), 3)
	_ellipse(pt, 16, 16, 3.8, 3.2, Color("e07a5f"))
	_pset(pt, 14, 15, Color("181425"))
	_save_asset(_outline(pt), "pterosaur.png")

	# --- C. ĐỘNG VẬT MỚI CHO CÁC MAP KHÁC & QUÁI HANG MỎ ---
	# 9. Vịt Trời Làng Bồ Câu (duck.png 34x30)
	var dk := _new_img(34, 30)
	_ellipse(dk, 18, 19, 8.0, 5.2, Color("b08968"))
	_ellipse(dk, 19, 19, 5.2, 3.2, Color("7f5539"))
	_rect(dk, 11, 15, 4, 2, Color("ffffff"))            # vòng cổ trắng
	_ellipse(dk, 11, 11, 4.2, 4.0, Color("2d6a4f"))     # đầu xanh cổ vịt óng ánh
	_rect(dk, 4, 11, 4, 2, Color("ffb703"))             # mỏ vàng dẹt
	_pset(dk, 9, 10, Color("181425"))
	_line(dk, 16, 24, 15, 27, Color("fb8500"), 2)
	_line(dk, 20, 24, 19, 27, Color("fb8500"), 2)
	_save_asset(_outline(dk), "duck.png")

	# 10. Hươu Sao Rừng Nguyên Sinh (deer.png 48x46)
	var dr := _new_img(48, 46)
	# Gạc sừng nhánh vàng kem thanh thoát
	_line(dr, 12, 13, 10, 4, Color("e9d8a6"), 2)
	_line(dr, 10, 8, 6, 6, Color("e9d8a6"), 2)
	_line(dr, 14, 13, 17, 5, Color("e9d8a6"), 2)
	_line(dr, 16, 8, 20, 6, Color("e9d8a6"), 2)
	for lx in [17, 21, 31, 35]:
		_rect(dr, lx, 29, 3, 12, Color("8c5327"))
	_ellipse(dr, 26, 25, 10.5, 6.2, Color("bb6b2c"))    # thân nâu cam rừng
	for sp in [Vector2i(23, 23), Vector2i(28, 22), Vector2i(32, 24), Vector2i(26, 26)]:
		_rect(dr, sp.x, sp.y, 2, 2, Color("fff8e7"))    # đốm sao trắng
	_rect(dr, 36, 22, 3, 4, Color("fff8e7"))            # đuôi bông trắng
	_line(dr, 17, 23, 12, 14, Color("bb6b2c"), 4)       # cổ cao
	_ellipse(dr, 10, 14, 4.5, 3.2, Color("ca7836"))
	_pset(dr, 8, 13, Color("181425"))
	_save_asset(_outline(dr), "deer.png")

	# 11. Cáo Đỏ Rừng Thu (fox.png 40x32)
	var fx := _new_img(40, 32)
	# Đuôi bông xù to cam-trắng đặc trưng
	_ellipse(fx, 31, 18, 6.5, 3.8, Color("e85d04"))
	_ellipse(fx, 35, 17, 3.0, 2.5, Color("ffffff"))
	for lx in [13, 17, 23, 26]:
		_rect(fx, lx, 22, 2, 6, Color("2b2d42"))        # tất chân đen
	_ellipse(fx, 20, 19, 8.0, 4.8, Color("f48c06"))
	_ellipse(fx, 11, 15, 4.8, 4.0, Color("e85d04"))
	_rect(fx, 9, 11, 2, 3, Color("d00000"))             # tai nhọn
	_rect(fx, 13, 11, 2, 3, Color("d00000"))
	_rect(fx, 6, 16, 4, 2, Color("ffffff"))             # má trắng
	_pset(fx, 9, 14, Color("181425"))
	_save_asset(_outline(fx), "fox.png")

	# 12. Chuột Chũi Đào Mỏ (mole.png 36x30)
	var ml := _new_img(36, 30)
	_ellipse(ml, 19, 18, 8.5, 6.5, Color("5c4742"))
	_ellipse(ml, 18, 19, 6.0, 4.5, Color("7d635c"))
	_ellipse(ml, 10, 18, 4.5, 4.0, Color("5c4742"))
	_ellipse(ml, 5, 18, 2.2, 1.8, Color("ff8fa3"))      # mũi hồng nhạy bén
	# Móng vuốt trắng đào quặng + mũ thợ mỏ vàng có đèn nhỏ!
	_line(ml, 9, 23, 5, 25, Color("f2ece1"), 2)
	_line(ml, 13, 24, 9, 26, Color("f2ece1"), 2)
	_ellipse(ml, 12, 12, 5.2, 3.0, Color("ffd166"))     # mũ cứng vàng thợ mỏ
	_rect(ml, 7, 11, 3, 3, Color("80ffdb"))             # đèn pin trán sáng xanh
	_pset(ml, 9, 16, Color("181425"))
	_save_asset(_outline(ml), "mole.png")

	# 13. Rùa Cổ Đại Mai Vàng Đảo Tàn Tích (tortoise.png 44x34)
	var tt := _new_img(44, 34)
	for lx in [13, 18, 28, 32]:
		_rect(tt, lx, 24, 4, 6, Color("5c6b57"))
	_ellipse(tt, 24, 19, 11.5, 8.5, Color("4a5745"))
	_ellipse(tt, 24, 18, 9.5, 6.8, Color("6b705c"))
	# Hoa văn cổ đại khảm vàng & ngọc trên mai
	_rect(tt, 19, 15, 10, 2, Color("ffd166"))
	_ellipse(tt, 24, 16, 2.5, 2.5, Color("3bf2c5"))
	_rect(tt, 14, 22, 20, 2, Color("cb997e"))
	_ellipse(tt, 9, 20, 4.2, 3.2, Color("6b7f65"))
	_pset(tt, 7, 19, Color("ffd166"))
	_save_asset(_outline(tt), "tortoise.png")

	# 14. Dơi Hang Đá Quái Vật Map Mỏ (cave_bat.png 42x30)
	var bt := _new_img(42, 30)
	_line(bt, 20, 16, 7, 8, Color("4a2545"), 5)         # cánh dơi trái
	_line(bt, 22, 16, 35, 8, Color("4a2545"), 5)        # cánh dơi phải
	_line(bt, 7, 8, 16, 20, Color("6d3b66"), 4)
	_line(bt, 35, 8, 26, 20, Color("6d3b66"), 4)
	_ellipse(bt, 21, 17, 5.2, 5.0, Color("3c1e38"))
	_rect(bt, 17, 9, 2, 4, Color("5a2d54"))             # tai dơi nhọn
	_rect(bt, 23, 9, 2, 4, Color("5a2d54"))
	_pset(bt, 19, 15, Color("ff4d6d"))                  # mắt đỏ rực trong hang tối
	_pset(bt, 23, 15, Color("ff4d6d"))
	_save_asset(_outline(bt), "cave_bat.png")


# --- Tượng đài kỷ niệm: người pixel-art dựng bằng code theo từng ảnh ---------

func _px_arm_up(img: Image, ox: int, oy: int, s: int, sleeve: Color, skin: Color, v_sign: bool) -> void:
	var x0 := ox + 7 if s > 0 else ox - 10
	_rect(img, x0, oy + 21, 3, 9, sleeve)
	_rect(img, x0, oy + 17, 3, 4, skin)
	if v_sign:
		_rect(img, x0, oy + 13, 1, 4, skin)
		_rect(img, x0 + 2, oy + 13, 1, 4, skin)
	else:
		_rect(img, x0 + 1, oy + 13, 1, 4, skin)


func _px_person(img: Image, ox: int, oy: int, p: Dictionary) -> void:
	var skin: Color = p.get("skin", Color("e8b98a"))
	var hair: Color = p.get("hair", Color("1b1b24"))
	var gown: bool = p.get("gown", false)
	var pants: Color = p.get("pants", Color("1c1c26"))
	var shoe: Color = p.get("shoe", Color("2a2a30"))
	var top: Color = p.get("top", Color("2b3a67"))
	var pose: String = p.get("pose", "down")
	var sleeve: Color = Color("1f3fa8") if gown else top

	# Chân + giày
	_rect(img, ox - 5, oy + 36, 4, 8, pants)
	_rect(img, ox + 1, oy + 36, 4, 8, pants)
	_rect(img, ox - 6, oy + 43, 5, 3, shoe)
	_rect(img, ox + 1, oy + 43, 5, 3, shoe)

	# Thân
	if gown:
		_rect(img, ox - 8, oy + 15, 16, 25, Color("1f3fa8"))
		_rect(img, ox - 4, oy + 15, 3, 25, Color("f2d94e"))
		_rect(img, ox + 1, oy + 15, 3, 25, Color("f4efc0"))
		_rect(img, ox - 7, oy + 15, 14, 2, Color("e9edf8"))   # cổ áo sơ mi trắng
		_ellipse(img, ox + 5, oy + 22, 2.4, 2.4, Color("dfe9ff"))
		_pset(img, ox + 5, oy + 22, Color("1d4ed8"))
	else:
		_rect(img, ox - 7, oy + 15, 14, 21, top)
		if p.has("collar"):
			_rect(img, ox - 3, oy + 15, 6, 3, p["collar"])
		if p.has("stripe"):
			_rect(img, ox - 1, oy + 17, 2, 18, p["stripe"])

	# Tay buông hai bên
	_rect(img, ox - 10, oy + 16, 3, 13, sleeve)
	_rect(img, ox + 7, oy + 16, 3, 13, sleeve)
	_rect(img, ox - 10, oy + 29, 3, 3, skin)
	_rect(img, ox + 7, oy + 29, 3, 3, skin)

	match pose:
		"thumb_r": _px_arm_up(img, ox, oy, 1, sleeve, skin, false)
		"thumb_l": _px_arm_up(img, ox, oy, -1, sleeve, skin, false)
		"v_r": _px_arm_up(img, ox, oy, 1, sleeve, skin, true)
		"v_l": _px_arm_up(img, ox, oy, -1, sleeve, skin, true)
		"hip":
			_rect(img, ox - 12, oy + 24, 3, 3, sleeve)
			_rect(img, ox - 8, oy + 27, 3, 3, skin)

	# Đầu + tóc
	_ellipse(img, ox, oy + 7, 6.2, 7.2, skin)
	_rect(img, ox - 6, oy, 12, 4, hair)
	_rect(img, ox - 6, oy + 3, 2, 4, hair)
	_rect(img, ox + 4, oy + 3, 2, 4, hair)
	if p.get("spiky", false):
		for i in range(5):
			_rect(img, ox - 6 + i * 3, oy - 2, 2, 3, hair)

	# Mắt, kính, khẩu trang, miệng
	if p.get("sunglasses", false):
		_rect(img, ox - 5, oy + 6, 10, 4, Color("23232b"))
	else:
		_pset(img, ox - 3, oy + 8, Color("181425"))
		_pset(img, ox + 2, oy + 8, Color("181425"))
		if p.get("glasses", false):
			var fr: Color = p.get("frame", Color("2c2c34"))
			_rect(img, ox - 5, oy + 6, 4, 1, fr)
			_rect(img, ox + 1, oy + 6, 4, 1, fr)
			_rect(img, ox - 5, oy + 9, 4, 1, fr)
			_rect(img, ox + 1, oy + 9, 4, 1, fr)
			_rect(img, ox - 5, oy + 6, 1, 4, fr)
			_rect(img, ox + 4, oy + 6, 1, 4, fr)
			_rect(img, ox - 1, oy + 7, 2, 1, fr)
	if p.get("mask", false):
		_rect(img, ox - 5, oy + 9, 10, 5, Color("f4f4f8"))
		_rect(img, ox - 5, oy + 11, 10, 1, Color("d5d9e2"))
	else:
		var smile: bool = p.get("smile", true)
		_rect(img, ox - 2, oy + 12, 4 if smile else 3, 1, Color("a34a3c"))

	if p.get("chain", false):
		_rect(img, ox - 3, oy + 15, 6, 1, Color("d9dde6"))

	# Mũ cử nhân + tua vàng
	if p.get("cap", false):
		_rect(img, ox - 9, oy - 4, 18, 3, Color("15151c"))
		_rect(img, ox - 6, oy - 1, 12, 3, Color("1f3fa8"))
		_rect(img, ox - 9, oy - 1, 1, 10, Color("f2d94e"))

	# Vật cầm tay
	match String(p.get("item", "")):
		"bq_pink":
			_rect(img, ox - 8, oy + 27, 16, 11, Color("f2a3c7"))
			_ellipse(img, ox - 3, oy + 25, 3.2, 3.0, Color("ffd23f"))
			_ellipse(img, ox + 3, oy + 25, 3.2, 3.0, Color("f4b400"))
			_ellipse(img, ox, oy + 22, 3.0, 3.0, Color("f7f7f7"))      # gấu panda
			_pset(img, ox - 1, oy + 22, Color("181425"))
			_pset(img, ox + 1, oy + 22, Color("181425"))
			_rect(img, ox - 1, oy + 36, 2, 3, Color("d8274b"))
		"bq_red":
			_rect(img, ox - 6, oy + 28, 12, 10, Color("f6f6f8"))
			_ellipse(img, ox - 2, oy + 27, 2.6, 2.4, Color("d8274b"))
			_ellipse(img, ox + 2, oy + 26, 2.6, 2.4, Color("e63946"))
			_ellipse(img, ox, oy + 24, 2.4, 2.2, Color("c1121f"))
		"bq_teal":
			_rect(img, ox - 7, oy + 27, 14, 11, Color("7fd8d3"))
			_ellipse(img, ox - 3, oy + 26, 3.0, 2.8, Color("ffd23f"))
			_ellipse(img, ox + 3, oy + 25, 3.0, 2.8, Color("f4a300"))
			_rect(img, ox - 1, oy + 36, 2, 3, Color("d8274b"))
		"helmet":
			_ellipse(img, ox + 11, oy + 34, 5.0, 4.0, Color("d62828"))
			_rect(img, ox + 7, oy + 34, 9, 1, Color("d9dde6"))
			_line(img, ox + 8, oy + 30, ox + 8, oy + 33, Color("2b2d42"), 1)


func _px_pedestal(img: Image, x0: int, y0: int, w: int, h: int, lotus: bool, plaque: bool) -> void:
	_rect(img, x0, y0, w, h, Color("6f7889"))
	_rect(img, x0, y0, w, 4, Color("9aa4b8"))                 # mặt trên
	_rect(img, x0, y0 + 4, w, 1, Color("c4cddd"))
	_rect(img, x0, y0 + h - 3, w, 3, Color("565e6e"))         # chân đế tối
	if plaque:
		var cx := x0 + w / 2
		_rect(img, cx - 8, y0 + h / 2 - 1, 16, 7, Color("c99726"))
		_rect(img, cx - 7, y0 + h / 2, 14, 5, Color("f2c94c"))
		_rect(img, cx - 4, y0 + h / 2 + 2, 8, 1, Color("8a6414"))
	if lotus:
		var n := int((w - 40) / 22)
		for i in range(n + 1):
			var lx := x0 + 10 + i * 22
			if absi(lx - (x0 + w / 2)) < 14:
				continue
			_ellipse(img, lx, y0 + h / 2 + 2, 4.0, 2.5, Color("ec6fa4"))
			_ellipse(img, lx, y0 + h / 2, 2.0, 2.5, Color("f8a8cc"))


func _bake_memorial_statues() -> void:
	var gown_hair := Color("1b1b24")

	# 1. Hai người đeo khẩu trang (ảnh trực thăng)
	var d := _new_img(62, 78)
	_px_pedestal(d, 2, 54, 58, 22, false, true)
	_px_person(d, 20, 8, {"top": Color("c2c6ce"), "mask": true, "pose": "down", "shoe": Color("8a5a3c")})
	_px_person(d, 42, 8, {"top": Color("2f5fd0"), "mask": true, "pose": "down", "shoe": Color("8a5a3c")})
	_rect(d, 30, 24, 10, 3, Color("2f5fd0"))    # tay khoác vai
	_save_asset(_outline(d), "statue_masked_duo.png")

	# 2. Ba người bạn (kính + hoodie xám, polo vàng, áo NEW YORK)
	var t := _new_img(86, 78)
	_px_pedestal(t, 2, 54, 82, 22, false, true)
	_px_person(t, 18, 8, {"top": Color("9a9ca6"), "glasses": true, "frame": Color("d8d2c0"), "pose": "v_l", "pants": Color("2b2b33"), "shoe": Color("e8e8ee")})
	_px_person(t, 43, 11, {"top": Color("f2d034"), "spiky": true, "smile": false, "collar": Color("f8e47a"), "pants": Color("2b2b33")})
	_px_person(t, 68, 8, {"top": Color("232f55"), "chain": true, "pose": "thumb_r", "hair": Color("15151c"), "pants": Color("1f1f28")})
	_rect(t, 52, 24, 8, 3, Color("232f55"))     # tay khoác vai người giữa
	_save_asset(_outline(t), "statue_trio.png")

	# 3. Người ngồi ghế (hoodie nâu, áo trắng, quần jeans)
	var s := _new_img(60, 70)
	_px_pedestal(s, 2, 50, 56, 18, false, true)
	var ox := 34
	var oy := 4
	_rect(s, ox - 17, oy + 36, 2, 10, Color("9aa0ad"))      # chân ghế xếp
	_rect(s, ox + 3, oy + 36, 2, 10, Color("9aa0ad"))
	_rect(s, ox - 16, oy + 34, 22, 2, Color("b4bac6"))
	_rect(s, ox - 7, oy + 15, 14, 18, Color("4a3a33"))          # hoodie nâu
	_rect(s, ox - 3, oy + 15, 6, 4, Color("f1f1f4"))            # cổ áo trắng
	_rect(s, ox - 16, oy + 29, 22, 6, Color("3d6ea8"))          # đùi jeans
	_rect(s, ox - 16, oy + 33, 5, 11, Color("3d6ea8"))          # cẳng chân
	_rect(s, ox - 1, oy + 33, 5, 11, Color("3d6ea8"))
	_rect(s, ox - 18, oy + 43, 7, 3, Color("f1efe6"))           # dép
	_rect(s, ox - 2, oy + 43, 7, 3, Color("2a2a30"))
	_rect(s, ox - 12, oy + 22, 6, 5, Color("4a3a33"))           # tay chắp
	_rect(s, ox - 14, oy + 24, 5, 4, Color("e8b98a"))
	_ellipse(s, ox - 3, oy + 7, 6.2, 7.2, Color("e8b98a"))
	_rect(s, ox - 9, oy, 12, 4, Color("1b1b24"))
	_rect(s, ox - 9, oy + 3, 2, 4, Color("1b1b24"))
	_pset(s, ox - 6, oy + 8, Color("181425"))
	_rect(s, ox - 7, oy + 12, 3, 1, Color("a34a3c"))
	_save_asset(_outline(s), "statue_seated.png")

	# 4. Đài 8 người tốt nghiệp (ảnh nhóm mới)
	var g := _new_img(192, 84)
	_px_pedestal(g, 2, 58, 188, 24, true, true)
	var crew: Array = [
		{"gown": true, "cap": true, "pose": "thumb_l", "shoe": Color("5a4a3a")},
		{"gown": true, "cap": true, "glasses": true, "item": "bq_red", "shoe": Color("15151c")},
		{"gown": true, "cap": true, "pose": "thumb_r", "shoe": Color("f1f1f4")},
		{"gown": true, "cap": true, "item": "bq_teal", "shoe": Color("15151c")},
		{"gown": true, "cap": true, "sunglasses": true, "item": "bq_pink", "shoe": Color("15151c")},
		{"gown": true, "cap": true, "spiky": true, "shoe": Color("5a4a3a")},
		{"gown": true, "cap": true, "glasses": true, "pose": "v_r", "shoe": Color("5a4a3a")},
		{"gown": true, "cap": true, "pose": "thumb_r", "shoe": Color("15151c")},
	]
	for i in range(crew.size()):
		_px_person(g, 14 + i * 23, 12 + (3 if i == 5 else 0), crew[i])
	_save_asset(_outline(g), "statue_tvu_group8.png")

	# 5. Tượng bán thân chân dung (áo sơ mi xám, tay chữ V)
	var b := _new_img(44, 64)
	_px_person(b, 22, 4, {"top": Color("b9bbc6"), "collar": Color("d6d8e0"), "pose": "v_r", "smile": true})
	_px_pedestal(b, 2, 34, 40, 28, false, true)
	_save_asset(_outline(b), "statue_portrait.png")


# --- 8. Hệ sinh thái Rừng Ngập Mặn & Kỷ Băng Hà ------------------------------

func _bake_mangrove_and_ice_age() -> void:
	# 1. Cây Đước Rừng Ngập Mặn (mangrove_tree.png 68x88) — rễ chống đặc trưng cắm xuống bùn nước
	var mt := _new_img(68, 88)
	# Vũng nước nông quanh gốc rễ
	_ellipse(mt, 34, 79, 25.0, 5.5, Color("2b5b5e"))
	_ellipse(mt, 34, 78, 20.0, 3.6, Color("3c7a7d"))
	# Hệ rễ chống đan xen cong vòm từ thân cắm xuống bùn
	var root_dark := Color("4f311c")
	var root_mid := Color("6e4527")
	var root_hi := Color("8a5a36")
	_line(mt, 31, 56, 13, 77, root_dark, 4)
	_line(mt, 31, 56, 14, 76, root_mid, 2)
	_line(mt, 33, 58, 22, 80, root_dark, 4)
	_line(mt, 33, 58, 23, 79, root_hi, 2)
	_line(mt, 35, 58, 46, 80, root_dark, 4)
	_line(mt, 35, 58, 45, 79, root_mid, 2)
	_line(mt, 37, 56, 55, 77, root_dark, 4)
	_line(mt, 37, 56, 54, 76, root_mid, 2)
	_line(mt, 34, 59, 34, 81, root_dark, 4)
	_line(mt, 34, 59, 34, 80, root_hi, 2)
	# Rễ phụ nhánh ngang
	_line(mt, 25, 66, 18, 79, root_mid, 2)
	_line(mt, 43, 66, 50, 79, root_mid, 2)
	# Thân chính uốn lượn
	_rect(mt, 30, 38, 9, 22, root_dark)
	_rect(mt, 31, 38, 6, 21, root_mid)
	_rect(mt, 32, 40, 2, 17, root_hi)
	_line(mt, 31, 44, 18, 33, root_mid, 4)
	_line(mt, 37, 43, 50, 32, root_mid, 4)
	# Tán lá đước xanh rậm rạp nhiều tầng
	var lf_deep := Color("164234")
	var lf_mid := Color("23634a")
	var lf_hi := Color("3b8c66")
	var lf_tip := Color("62b380")
	_ellipse(mt, 34, 30, 25.0, 17.0, lf_deep)
	_ellipse(mt, 19, 28, 13.0, 11.0, lf_deep)
	_ellipse(mt, 49, 28, 13.0, 11.0, lf_deep)
	_ellipse(mt, 34, 24, 21.0, 14.0, lf_mid)
	_ellipse(mt, 21, 24, 11.0, 9.0, lf_mid)
	_ellipse(mt, 47, 25, 11.0, 9.0, lf_mid)
	_ellipse(mt, 33, 18, 15.0, 9.5, lf_hi)
	_ellipse(mt, 24, 19, 8.0, 6.0, lf_hi)
	_ellipse(mt, 43, 19, 8.0, 6.0, lf_hi)
	for pt in [Vector2i(26, 13), Vector2i(35, 11), Vector2i(42, 14), Vector2i(20, 20), Vector2i(48, 21), Vector2i(32, 23)]:
		_ellipse(mt, pt.x, pt.y, 4.0, 2.6, lf_tip)
	# Rễ khí sinh buông từ cành xuống
	_line(mt, 16, 40, 15, 53, root_dark, 1)
	_line(mt, 52, 39, 53, 52, root_dark, 1)
	_save_asset(_outline(mt), "mangrove_tree.png")

	# 2. Gốc Cây Đước sau khi đốn (mangrove_stump.png 50x38)
	var ms := _new_img(50, 38)
	_line(ms, 23, 16, 8, 33, root_dark, 4)
	_line(ms, 23, 16, 9, 32, root_mid, 2)
	_line(ms, 25, 17, 17, 34, root_mid, 3)
	_line(ms, 27, 17, 34, 34, root_mid, 3)
	_line(ms, 27, 16, 42, 33, root_dark, 4)
	_line(ms, 27, 16, 41, 32, root_mid, 2)
	_rect(ms, 20, 10, 10, 10, root_mid)
	_ellipse(ms, 25, 10, 5.5, 2.8, Color("d4a373"))
	_ellipse(ms, 25, 10, 3.0, 1.4, Color("bc8a5f"))
	_save_asset(_outline(ms), "mangrove_stump.png")

	# 3. Bụi Lác & Dương Xỉ Ngập Mặn (mangrove_bush.png 46x36)
	var mb := _new_img(46, 36)
	_ellipse(mb, 23, 28, 17.0, 5.0, Color("2b5b5e"))
	for stalk in [
		[11, 29, 7, 11], [16, 29, 14, 7], [21, 29, 20, 9],
		[25, 29, 27, 6], [30, 29, 33, 10], [35, 29, 39, 13]
	]:
		_line(mb, stalk[0], stalk[1], stalk[2], stalk[3], Color("23634a"), 3)
		_line(mb, stalk[0], stalk[1] - 2, stalk[2], stalk[3], Color("4da167"), 1)
	# Bông cỏ nến nâu (cattails)
	_rect(mb, 13, 6, 3, 7, Color("6b3e26"))
	_rect(mb, 26, 5, 3, 7, Color("6b3e26"))
	_ellipse(mb, 23, 25, 12.0, 5.5, Color("2d7552"))
	_ellipse(mb, 23, 23, 8.0, 3.5, Color("57b575"))
	_save_asset(_outline(mb), "mangrove_bush.png")

	# 4. Cá Sấu Rừng Ngập Mặn (crocodile.png 64x30) — quay mặt sang trái
	var cr := _new_img(64, 30)
	var cr_dark := Color("243d25")
	var cr_mid := Color("385e36")
	var cr_hi := Color("55854b")
	var cr_belly := Color("a8b878")
	# Đuôi dài có vây gai lưng
	_line(cr, 39, 17, 60, 16, cr_dark, 6)
	_line(cr, 40, 16, 59, 15, cr_mid, 4)
	for tx in [43, 48, 53, 57]:
		_rect(cr, tx, 11, 3, 3, cr_hi)
	# Chân có móng bò sát
	_rect(cr, 20, 21, 5, 6, cr_dark)
	_rect(cr, 18, 25, 6, 2, cr_mid)
	_rect(cr, 35, 21, 5, 6, cr_dark)
	_rect(cr, 33, 25, 6, 2, cr_mid)
	# Thân cá sấu dài dẹp bọc giáp vảy
	_ellipse(cr, 31, 17, 14.0, 6.2, cr_dark)
	_ellipse(cr, 31, 16, 12.5, 5.0, cr_mid)
	_ellipse(cr, 30, 20, 10.0, 2.4, cr_belly)
	for sx in [21, 25, 29, 33, 37]:
		_rect(cr, sx, 10, 3, 3, cr_hi)
		_pset(cr, sx + 1, 13, cr_dark)
	# Đầu & mõm dài đầy răng sắc
	_ellipse(cr, 17, 15, 6.0, 4.5, cr_mid)
	_rect(cr, 3, 14, 15, 4, cr_mid)           # hàm trên
	_rect(cr, 5, 19, 13, 3, cr_dark)          # hàm dưới
	_rect(cr, 4, 13, 3, 2, cr_hi)             # chóp mũi nhô
	for tooth_x in [5, 8, 11, 14]:
		_rect(cr, tooth_x, 18, 2, 2, Color("f8f9fa"))  # răng trắng sắc nhọn
	# Mắt vàng hung dữ nhô trên đỉnh đầu
	_rect(cr, 15, 10, 4, 3, cr_hi)
	_rect(cr, 16, 11, 2, 2, Color("ffbe0b"))
	_pset(cr, 16, 11, Color("181425"))
	_save_asset(_outline(cr), "crocodile.png")

	# 5. Chim Cò Trắng (heron.png 40x48) — chân dài, cổ chữ S, mỏ vàng cam
	var hr := _new_img(40, 48)
	# Đôi chân lội nước dài mảnh màu cam nâu
	_line(hr, 21, 30, 19, 44, Color("c97b32"), 2)
	_line(hr, 26, 30, 28, 44, Color("a66124"), 2)
	_line(hr, 16, 44, 21, 44, Color("c97b32"), 2)
	_line(hr, 25, 44, 30, 44, Color("a66124"), 2)
	# Thân trắng muốt thanh thoát + cánh ánh lam nhạt
	_ellipse(hr, 24, 25, 9.5, 6.5, Color("dbe7f0"))
	_ellipse(hr, 23, 23, 8.8, 5.5, Color("ffffff"))
	_ellipse(hr, 27, 25, 6.0, 3.5, Color("c4d7e6"))     # viền cánh xếp
	_line(hr, 32, 25, 36, 29, Color("dbe7f0"), 3)       # đuôi nhọn
	# Cổ trắng uốn cong chữ S duyên dáng
	_line(hr, 17, 23, 14, 15, Color("f1f5f9"), 4)
	_line(hr, 14, 15, 16, 9, Color("ffffff"), 4)
	# Đầu trắng + chỏm lông mảnh sau gáy
	_ellipse(hr, 15, 9, 4.2, 3.5, Color("ffffff"))
	_line(hr, 18, 7, 23, 6, Color("dbe7f0"), 2)
	# Mỏ nhọn dài màu vàng cam
	_line(hr, 11, 9, 3, 11, Color("f77f00"), 3)
	_line(hr, 10, 9, 3, 10, Color("fcbf49"), 1)
	_pset(hr, 13, 8, Color("181425"))
	_save_asset(_outline(hr), "heron.png")

	# 6. Khỉ Rừng Ngập Mặn (monkey.png 40x40) — tinh nghịch, đuôi cong xoắn
	var mk := _new_img(40, 40)
	var mk_dark := Color("59321b")
	var mk_fur := Color("8c522d")
	var mk_hi := Color("b06e3f")
	var mk_skin := Color("f0c69d")
	# Đuôi dài cong xoắn lên trên
	_line(mk, 27, 25, 34, 19, mk_dark, 3)
	_line(mk, 34, 19, 34, 11, mk_fur, 3)
	_line(mk, 34, 11, 29, 9, mk_hi, 2)
	# Chân & tay nâu
	_rect(mk, 14, 29, 4, 7, mk_dark)
	_rect(mk, 22, 29, 4, 7, mk_dark)
	_rect(mk, 13, 34, 5, 3, mk_skin)
	_rect(mk, 21, 34, 5, 3, mk_skin)
	# Thân khỉ + bụng sáng
	_ellipse(mk, 20, 24, 7.5, 7.2, mk_dark)
	_ellipse(mk, 20, 23, 6.5, 6.2, mk_fur)
	_ellipse(mk, 18, 25, 4.0, 4.2, mk_skin)
	# Tay vươn về trước
	_line(mk, 15, 22, 10, 26, mk_fur, 3)
	_rect(mk, 8, 25, 3, 3, mk_skin)
	# Tai to hai bên + đầu khỉ
	_ellipse(mk, 11, 13, 2.8, 3.0, mk_fur)
	_ellipse(mk, 11, 13, 1.5, 1.8, mk_skin)
	_ellipse(mk, 23, 13, 2.8, 3.0, mk_fur)
	_ellipse(mk, 23, 13, 1.5, 1.8, mk_skin)
	_ellipse(mk, 17, 13, 6.2, 5.8, mk_fur)
	_ellipse(mk, 15, 14, 4.5, 4.2, mk_skin)             # mặt khỉ sáng
	_ellipse(mk, 17, 9, 4.5, 2.2, mk_hi)                # chỏm lông đỉnh đầu
	_pset(mk, 13, 13, Color("181425"))
	_pset(mk, 17, 13, Color("181425"))
	_rect(mk, 14, 16, 3, 1, mk_dark)                    # nụ cười tinh nghịch
	_save_asset(_outline(mk), "monkey.png")

	# 7. Cá Thòi Lòi Rừng Ngập Mặn (mudskipper.png 34x24) — mắt lồi ngộ nghĩnh
	var msf := _new_img(34, 24)
	# Vây lưng giương cao có đốm ngọc lam
	_ellipse(msf, 18, 9, 6.5, 4.5, Color("4a6b57"))
	_pset(msf, 15, 8, Color("72efdd"))
	_pset(msf, 19, 7, Color("72efdd"))
	_pset(msf, 22, 9, Color("72efdd"))
	# Đuôi quạt
	_line(msf, 26, 15, 31, 12, Color("5a735e"), 3)
	_line(msf, 26, 16, 31, 19, Color("5a735e"), 3)
	# Thân cá bùn thuôn dài
	_ellipse(msf, 17, 15, 10.5, 4.8, Color("5c6e58"))
	_ellipse(msf, 16, 14, 8.8, 3.6, Color("7d9174"))
	_ellipse(msf, 15, 17, 7.5, 2.0, Color("c4ccb0"))
	# Vây ngực khoẻ để trườn trên bùn
	_line(msf, 13, 17, 10, 21, Color("6b7f65"), 3)
	# Đôi mắt lồi to trên đỉnh đầu
	_ellipse(msf, 9, 9, 2.6, 2.8, Color("e9f5db"))
	_ellipse(msf, 12, 9, 2.3, 2.6, Color("e9f5db"))
	_pset(msf, 8, 9, Color("181425"))
	_pset(msf, 11, 9, Color("181425"))
	_save_asset(_outline(msf), "mudskipper.png")

	# 8. Cây Thông Tuyết Kỷ Băng Hà (snow_pine.png 64x86)
	var sp := _new_img(64, 86)
	# Thân thông nâu trầm phủ sương
	_rect(sp, 28, 60, 8, 22, Color("4a3222"))
	_rect(sp, 30, 60, 3, 21, Color("6e4c36"))
	_ellipse(sp, 32, 80, 14.0, 4.0, Color("d8eefc"))    # ụ tuyết dưới gốc
	# 3 tầng tán lá thông xanh lạnh + mũ tuyết trắng dày từng tầng
	var pine_d := Color("1a434e")
	var pine_m := Color("27636e")
	var snow_s := Color("b8dcf2")
	var snow_w := Color("f2faff")
	# Tầng đáy
	for y in range(44, 67):
		var hw := 8 + int((y - 44) * 0.85)
		_rect(sp, 32 - hw, y, hw * 2, 1, pine_d if y > 56 else pine_m)
	_ellipse(sp, 32, 48, 17.0, 4.5, snow_s)
	_ellipse(sp, 32, 46, 15.0, 3.5, snow_w)
	# Tầng giữa
	for y in range(26, 48):
		var hw := 5 + int((y - 26) * 0.78)
		_rect(sp, 32 - hw, y, hw * 2, 1, pine_d if y > 38 else pine_m)
	_ellipse(sp, 32, 30, 13.0, 4.0, snow_s)
	_ellipse(sp, 32, 28, 11.5, 3.0, snow_w)
	# Tầng ngọn
	for y in range(8, 29):
		var hw := 1 + int((y - 8) * 0.65)
		_rect(sp, 32 - hw, y, hw * 2, 1, pine_m)
	_ellipse(sp, 32, 14, 7.5, 4.2, snow_s)
	_ellipse(sp, 32, 12, 6.0, 3.5, snow_w)
	_rect(sp, 31, 6, 2, 4, snow_w)
	_save_asset(_outline(sp), "snow_pine.png")

	# 9. Tinh Thể Băng Vĩnh Cửu (ice_crystal.png 48x52) — khai thác Đá & Quặng Sắt
	var ic := _new_img(48, 52)
	_ellipse(ic, 24, 43, 17.0, 5.5, Color("c2e5fa"))
	# 3 trụ pha lê băng lấp lánh
	var ice_d := Color("3b82b8")
	var ice_m := Color("69c2f0")
	var ice_hi := Color("c2f0ff")
	var ice_w := Color("ffffff")
	# Trụ trái nghiêng
	_line(ic, 16, 42, 9, 20, ice_d, 8)
	_line(ic, 15, 40, 10, 21, ice_m, 4)
	_line(ic, 13, 35, 10, 22, ice_hi, 2)
	# Trụ phải nghiêng
	_line(ic, 32, 42, 39, 23, ice_d, 8)
	_line(ic, 33, 40, 38, 24, ice_m, 4)
	_line(ic, 34, 34, 37, 25, ice_hi, 2)
	# Trụ giữa cao vút sắc nét
	_rect(ic, 18, 12, 12, 31, ice_d)
	_rect(ic, 20, 10, 8, 32, ice_m)
	_rect(ic, 22, 6, 4, 34, ice_hi)
	_rect(ic, 23, 8, 2, 14, ice_w)
	_pset(ic, 24, 4, ice_w)
	_pset(ic, 12, 16, ice_w)
	_pset(ic, 36, 18, ice_w)
	_save_asset(_outline(ic), "ice_crystal.png")

	# 10. Voi Ma Mút Khổng Lồ (mammoth.png 74x58) — lông xù nâu, ngà cong khổng lồ, cưỡi được!
	var mm := _new_img(74, 58)
	var mm_dark := Color("4a2c1a")
	var mm_mid := Color("734428")
	var mm_hi := Color("995f38")
	var mm_shag := Color("5e361e")
	# Đuôi ngắn có chùm lông
	_line(mm, 57, 28, 66, 35, mm_dark, 3)
	_ellipse(mm, 67, 37, 3.0, 2.5, mm_dark)
	# 4 chân cột khổng lồ lông xù
	for lx in [26, 35, 47, 55]:
		_rect(mm, lx, 36, 7, 17, mm_dark)
		_rect(mm, lx + 1, 36, 4, 15, mm_mid)
		_rect(mm, lx, 51, 7, 3, Color("d9d2c5"))       # móng voi trắng ngà
	# Thân khổng lồ gù lưng đặc trưng Voi Ma Mút
	_ellipse(mm, 42, 27, 18.5, 13.5, mm_dark)
	_ellipse(mm, 41, 25, 16.5, 11.8, mm_mid)
	_ellipse(mm, 37, 20, 11.5, 7.5, mm_hi)
	# Lớp lông bụng rậm rủ xuống chống tuyết
	for fx in range(26, 58, 4):
		_rect(mm, fx, 37, 3, 5, mm_shag)
	# Đầu vòm cao phủ lông dày
	_ellipse(mm, 24, 19, 10.5, 10.0, mm_dark)
	_ellipse(mm, 24, 17, 9.2, 8.8, mm_mid)
	_ellipse(mm, 24, 12, 6.8, 4.8, mm_hi)
	# Tai nhỏ (đặc trưng voi ma mút xứ lạnh)
	_ellipse(mm, 31, 20, 4.0, 5.2, mm_dark)
	_ellipse(mm, 31, 20, 2.5, 3.8, mm_shag)
	# Vòi dài rậm lông rủ xuống và hơi cong
	_line(mm, 17, 24, 13, 38, mm_dark, 6)
	_line(mm, 17, 24, 13, 37, mm_mid, 4)
	_line(mm, 13, 38, 17, 43, mm_mid, 4)
	# Đôi NGÀ VOI MA MÚT cong vút trắng ngà khổng lồ
	_line(mm, 20, 27, 9, 34, Color("e6dec8"), 4)
	_line(mm, 9, 34, 4, 24, Color("faf6eb"), 4)
	_line(mm, 4, 24, 7, 15, Color("ffffff"), 3)
	_line(mm, 22, 29, 12, 36, Color("cfc5ae"), 3)
	_line(mm, 12, 36, 8, 28, Color("ede7d5"), 2)
	# Mắt sáng ấm áp
	_rect(mm, 19, 18, 2, 2, Color("181425"))
	_pset(mm, 19, 18, Color("ffffff"))
	_save_asset(_outline(mm), "mammoth.png")

	# 11. Gấu Bắc Cực (polar_bear.png 58x44) — to lớn, hung dữ, lông trắng ánh băng
	var pb := _new_img(58, 44)
	var pb_sh := Color("b4cedf")
	var pb_mid := Color("e4f1f8")
	var pb_hi := Color("ffffff")
	# Đuôi bông tròn
	_ellipse(pb, 50, 22, 3.8, 3.5, pb_mid)
	# 4 chân cơ bắp + móng đen sắc
	for lx in [17, 25, 37, 45]:
		_rect(pb, lx, 28, 7, 12, pb_sh)
		_rect(pb, lx + 1, 28, 5, 10, pb_mid)
		_rect(pb, lx - 1, 38, 4, 2, Color("2b2d42"))    # vuốt gấu đen
	# Thân vai u thịt bắp
	_ellipse(pb, 34, 22, 16.0, 10.8, pb_sh)
	_ellipse(pb, 33, 20, 14.5, 9.5, pb_mid)
	_ellipse(pb, 31, 16, 11.0, 5.5, pb_hi)
	# Cổ to + đầu gấu Bắc Cực đặc trưng
	_ellipse(pb, 16, 18, 8.5, 7.2, pb_mid)
	_ellipse(pb, 15, 16, 7.2, 5.5, pb_hi)
	_ellipse(pb, 18, 10, 2.8, 2.8, pb_sh)               # tai tròn
	_ellipse(pb, 13, 11, 2.6, 2.6, pb_mid)
	# Mõm vươn dài + mũi đen lớn
	_ellipse(pb, 8, 20, 4.8, 3.5, pb_mid)
	_ellipse(pb, 5, 19, 2.2, 1.8, Color("1b1d26"))
	_rect(pb, 6, 22, 5, 1, Color("3b3e4f"))
	# Mắt đen sắc lạnh
	_rect(pb, 11, 16, 2, 2, Color("181425"))
	_save_asset(_outline(pb), "polar_bear.png")

	# 12. Chim Cánh Cụt Hoàng Đế (penguin.png 32x38) — đáng yêu, bụng trắng, cổ ánh vàng
	var pg := _new_img(32, 38)
	# Chân màng màu cam
	_rect(pg, 10, 32, 6, 3, Color("f77f00"))
	_rect(pg, 18, 32, 6, 3, Color("e85d04"))
	# Thân đen xanh bóng + bụng tuyết trắng
	_ellipse(pg, 17, 22, 8.5, 10.5, Color("1d2b3a"))
	_ellipse(pg, 15, 23, 6.0, 8.5, Color("f8fafc"))
	_ellipse(pg, 16, 15, 4.8, 3.2, Color("ffb703"))     # mảng cổ vàng Hoàng Đế
	# Cánh vây hai bên
	_ellipse(pg, 24, 23, 3.2, 7.2, Color("2b3e54"))
	# Đầu tròn bóng + mỏ cam nhọn
	_ellipse(pg, 15, 10, 5.8, 5.5, Color("1d2b3a"))
	_ellipse(pg, 13, 10, 2.5, 2.8, Color("ffffff"))     # má sáng
	_line(pg, 10, 10, 4, 12, Color("fb8500"), 3)        # mỏ cam
	_pset(pg, 12, 9, Color("181425"))
	_save_asset(_outline(pg), "penguin.png")

	# 13. Cáo Tuyết Bắc Cực (arctic_fox.png 42x32) — đuôi bông tuyết trắng cực lớn
	var af := _new_img(42, 32)
	# Đuôi bông xù to trắng muốt ánh xanh băng
	_ellipse(af, 33, 17, 7.5, 4.5, Color("cce6f4"))
	_ellipse(af, 34, 16, 6.2, 3.4, Color("ffffff"))
	# 4 chân trắng thanh mảnh
	for lx in [13, 17, 24, 27]:
		_rect(af, lx, 22, 2, 7, Color("b4d2e7"))
		_rect(af, lx, 27, 2, 2, Color("7d9bb5"))
	# Thân & cổ xù lông trắng
	_ellipse(af, 21, 19, 8.5, 5.2, Color("d8edf8"))
	_ellipse(af, 20, 18, 7.5, 4.4, Color("ffffff"))
	# Đầu nhỏ + tai nhọn trắng
	_ellipse(af, 11, 15, 5.0, 4.2, Color("ffffff"))
	_rect(af, 9, 9, 2, 4, Color("cce6f4"))
	_rect(af, 13, 9, 2, 4, Color("cce6f4"))
	_ellipse(af, 6, 16, 2.5, 1.8, Color("f0f8ff"))
	_pset(af, 4, 16, Color("181425"))                   # chóp mũi đen
	_pset(af, 9, 14, Color("181425"))                   # mắt đen
	_save_asset(_outline(af), "arctic_fox.png")

	# 14. Hải Cẩu Bạc Bắc Cực (seal.png 44x28) — sinh vật nước Kỷ Băng Hà
	var sl := _new_img(44, 28)
	# Đuôi vây sau
	_line(sl, 34, 18, 41, 14, Color("7c8f9e"), 4)
	_line(sl, 34, 19, 41, 22, Color("7c8f9e"), 4)
	# Thân tròn béo ánh bạc
	_ellipse(sl, 23, 18, 12.5, 6.5, Color("8da1b2"))
	_ellipse(sl, 22, 16, 11.0, 5.2, Color("cdd9e5"))
	_ellipse(sl, 21, 15, 7.5, 3.0, Color("eef4f9"))
	# Đốm bạc nhỏ trên lưng
	for sp_pt in [Vector2i(21, 15), Vector2i(26, 14), Vector2i(29, 17)]:
		_rect(sl, sp_pt.x, sp_pt.y, 2, 2, Color("768899"))
	# Vây trước
	_ellipse(sl, 18, 22, 4.5, 2.5, Color("8da1b2"))
	# Đầu tròn dễ thương + ria mép
	_ellipse(sl, 10, 14, 5.5, 4.8, Color("cdd9e5"))
	_ellipse(sl, 9, 13, 4.2, 3.5, Color("eef4f9"))
	_pset(sl, 6, 14, Color("181425"))                   # mũi đen
	_rect(sl, 8, 12, 2, 2, Color("181425"))             # mắt to tròn
	_pset(sl, 8, 12, Color("ffffff"))
	_line(sl, 4, 16, 7, 15, Color("5c6b78"), 1)
	_save_asset(_outline(sl), "seal.png")

	# 15. Cá Voi Kỳ Lân Narwhal (narwhal.png 58x30) — sừng ngà xoắn đặc trưng Bắc Cực
	var nw := _new_img(58, 30)
	# Sừng ngà xoắn dài vươn về phía trước
	_line(nw, 19, 15, 2, 12, Color("f5eedc"), 3)
	_line(nw, 17, 15, 3, 12, Color("ffffff"), 1)
	for stripe_x in [6, 10, 14]:
		_pset(nw, stripe_x, 13, Color("c4b494"))
	# Đuôi cá voi hình trăng khuyết
	_line(nw, 48, 17, 55, 11, Color("3c5a78"), 4)
	_line(nw, 48, 18, 55, 23, Color("3c5a78"), 4)
	# Thân cá voi tròn mượt xám xanh đốm trắng
	_ellipse(nw, 34, 17, 15.5, 7.5, Color("436485"))
	_ellipse(nw, 33, 15, 13.5, 5.5, Color("638ab0"))
	_ellipse(nw, 32, 20, 12.0, 3.2, Color("e6f2fa"))
	for dt in [Vector2i(28, 13), Vector2i(34, 12), Vector2i(39, 14), Vector2i(43, 16)]:
		_rect(nw, dt.x, dt.y, 2, 2, Color("b8d4ec"))
	# Vây bơi
	_ellipse(nw, 29, 22, 4.5, 2.5, Color("436485"))
	# Mắt nhỏ hiền lành
	_rect(nw, 23, 16, 2, 2, Color("181425"))
	_pset(nw, 23, 16, Color("ffffff"))
	_save_asset(_outline(nw), "narwhal.png")
