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
	_bake_icons_64()
	_bake_world_baselines_a3()
	_bake_ui_art()
	_bake_campfire_hd()
	_bake_player_sheet()
	_bake_realistic_flora()
	_bake_realistic_fauna()
	_bake_guns_and_shop()
	_bake_extra_biodiversity()
	_bake_nhu_that_new_creatures()
	_bake_nhu_that_terrain_and_lighting()
	_bake_food_shop_and_meals()
	_bake_menu_vista_bg()
	# Lưu ý: 14 tượng kỷ niệm (statue_*.png) là đặc trưng nhận diện của game,
	# TUYỆT ĐỐI không chạy _bake_memorial_statues() để giữ nguyên byte-for-byte.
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
	_save_creature_with_sheet(f, "fowl", "biped")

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
	_save_creature_with_sheet(g, "goat", "quadruped")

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
	_save_creature_with_sheet(sh, "sheep", "quadruped")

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
	_save_creature_with_sheet(rb, "rabbit", "biped")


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
	_save_creature_with_sheet(tri, "triceratops", "quadruped")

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
	_save_creature_with_sheet(rex, "boss_rex", "biped")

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
	_save_creature_with_sheet(dr, "deer", "quadruped")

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
	_save_creature_with_sheet(fx, "fox", "quadruped")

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
	_save_creature_with_sheet(mm, "mammoth", "quadruped")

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
	_save_creature_with_sheet(pb, "polar_bear", "quadruped")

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


# --- 9. Trọn bộ 58 Icon Vật Phẩm chuẩn 64x64 (A1 + B4) -----------------------

func _poly_tri(img: Image, p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	var minx := maxi(0, int(floor(minf(p0.x, minf(p1.x, p2.x)))))
	var maxx := mini(img.get_width() - 1, int(ceil(maxf(p0.x, maxf(p1.x, p2.x)))))
	var miny := maxi(0, int(floor(minf(p0.y, minf(p1.y, p2.y)))))
	var maxy := mini(img.get_height() - 1, int(ceil(maxf(p0.y, maxf(p1.y, p2.y)))))
	var denom := (p1.y - p2.y) * (p0.x - p2.x) + (p2.x - p1.x) * (p0.y - p2.y)
	if absf(denom) < 0.0001:
		return
	for x in range(minx, maxx + 1):
		for y in range(miny, maxy + 1):
			var a := ((p1.y - p2.y) * (x - p2.x) + (p2.x - p1.x) * (y - p2.y)) / denom
			var b := ((p2.y - p0.y) * (x - p2.x) + (p0.x - p2.x) * (y - p2.y)) / denom
			var c := 1.0 - a - b
			if a >= 0.0 and b >= 0.0 and c >= 0.0:
				_pset(img, x, y, col)


func _save_icon64(img: Image, filename: String) -> void:
	_save_asset(_outline(img), filename)


func _bake_icons_64() -> void:
	print("  -- Baking 58 crisp 64x64 item icons (A1 + B4) --")
	# Bảng màu chuẩn pixel-art (3-4 tông mỗi chất liệu)
	var wd_d := Color("59361a")
	var wd_m := Color("8f5c30")
	var wd_l := Color("bd8854")
	var wd_hi := Color("dbb07a")
	var st_d := Color("525663")
	var st_m := Color("878c9c")
	var st_l := Color("b6bccb")
	var st_hi := Color("dde3f0")
	var ir_d := Color("6c768a")
	var ir_m := Color("aeb8cc")
	var ir_l := Color("dce4f5")
	var ir_hi := Color("ffffff")
	var gd_d := Color("a87419")
	var gd_m := Color("e6b032")
	var gd_l := Color("ffd966")
	var lf_d := Color("1f6b3a")
	var lf_m := Color("3fa352")
	var lf_l := Color("76d475")
	var lf_hi := Color("b9f2aa")
	var fl_r := Color("d93b2b")
	var fl_o := Color("f58529")
	var fl_y := Color("ffd954")
	var fl_w := Color("fff9d6")

	# === PHẦN A1: 14 ICON VẬT PHẨM CÒN THIẾU (64x64, safe area 56x56) ===

	# 1. veg — Rau xanh (bó cải xanh mướt nhiều lớp lá)
	var ic := _new_img(64, 64)
	_ellipse(ic, 20, 26, 13, 18, lf_d)
	_ellipse(ic, 44, 26, 13, 18, lf_d)
	_ellipse(ic, 32, 22, 16, 16, lf_m)
	_ellipse(ic, 22, 25, 10, 14, lf_m)
	_ellipse(ic, 42, 25, 10, 14, lf_m)
	_ellipse(ic, 31, 20, 11, 11, lf_l)
	_ellipse(ic, 27, 17, 6, 6, lf_hi)
	# Cuống cải trắng xanh
	_ellipse(ic, 32, 46, 11, 11, Color("cbe6be"))
	_ellipse(ic, 30, 44, 7, 8, Color("eef9e6"))
	_line(ic, 32, 54, 32, 30, Color("eef9e6"), 4)
	_line(ic, 25, 50, 20, 32, Color("d8f0cc"), 3)
	_line(ic, 39, 50, 44, 32, Color("c4e0b6"), 3)
	_save_icon64(ic, "item_veg.png")

	# 2. veg_seed — Hạt rau (túi hạt + cụm hạt xanh nảy mầm)
	ic = _new_img(64, 64)
	# Túi vải nâu nhỏ mở miệng
	_ellipse(ic, 32, 42, 18, 15, Color("9e7244"))
	_ellipse(ic, 30, 39, 14, 11, Color("c29560"))
	_rect(ic, 19, 25, 26, 6, Color("7d552d"))
	_rect(ic, 21, 23, 22, 4, Color("d9b27e"))
	# Hạt xanh tươi & mầm non nhô lên
	for pt in [Vector2(24, 21), Vector2(32, 19), Vector2(40, 21), Vector2(28, 25), Vector2(36, 25)]:
		_ellipse(ic, pt.x, pt.y, 4.5, 4.0, lf_m)
		_ellipse(ic, pt.x - 1, pt.y - 1, 2.0, 1.8, lf_hi)
	_line(ic, 32, 18, 32, 10, lf_m, 3)
	_ellipse(ic, 26, 11, 6, 3.5, lf_l)
	_ellipse(ic, 38, 11, 6, 3.5, lf_l)
	_ellipse(ic, 25, 10, 3, 1.8, lf_hi)
	_save_icon64(ic, "item_veg_seed.png")

	# 3. fish — Cá tươi (cá sông xanh bạc vây rõ nét)
	ic = _new_img(64, 64)
	# Đuôi chẻ
	_poly_tri(ic, Vector2(44, 34), Vector2(58, 20), Vector2(55, 34), Color("286b99"))
	_poly_tri(ic, Vector2(44, 34), Vector2(58, 48), Vector2(55, 34), Color("1f547a"))
	# Vây lưng & vây bụng
	_poly_tri(ic, Vector2(22, 22), Vector2(38, 13), Vector2(41, 24), Color("3687bf"))
	_poly_tri(ic, Vector2(26, 44), Vector2(38, 52), Vector2(38, 42), Color("286b99"))
	# Thân cá bầu bĩnh
	_ellipse(ic, 28, 34, 20, 12, Color("2e7bb0"))
	_ellipse(ic, 27, 31, 18, 9, Color("56b2e8"))
	_ellipse(ic, 27, 38, 15, 5, Color("d4effc"))
	_ellipse(ic, 24, 28, 11, 3.5, Color("9ce0ff"))
	# Mang cá, vảy & mắt
	_line(ic, 19, 27, 21, 41, Color("1d4f73"), 2)
	for sx in [26, 33, 40]:
		_line(ic, sx, 30, sx + 2, 34, Color("3c93cc"), 2)
	_ellipse(ic, 14, 31, 3.5, 3.5, Color.WHITE)
	_ellipse(ic, 13, 31, 1.8, 1.8, OUT_LINE)
	_save_icon64(ic, "item_fish.png")

	# 4. cooked_fish — Cá nướng vàng ruộm xiên que gỗ
	ic = _new_img(64, 64)
	_line(ic, 8, 54, 55, 10, wd_d, 5)
	_line(ic, 9, 53, 54, 11, wd_l, 2)
	# Đuôi nướng giòn
	_poly_tri(ic, Vector2(42, 24), Vector2(54, 14), Vector2(50, 28), Color("8f3f14"))
	# Thân cá nướng vàng nâu bóng mỡ
	_ellipse(ic, 30, 34, 18, 12, Color("9e4716"))
	_ellipse(ic, 29, 32, 16, 10, Color("d97629"))
	_ellipse(ic, 27, 29, 11, 5.5, Color("f5a847"))
	_ellipse(ic, 25, 27, 5, 2.5, Color("ffd680"))
	# 3 vệt nướng cháy thơm ngon
	for gx in [22, 29, 36]:
		_line(ic, gx, 25, gx + 4, 41, Color("5c240a"), 3)
	_ellipse(ic, 18, 35, 2.5, 2.5, Color("471c08"))
	_save_icon64(ic, "item_cooked_fish.png")

	# 5. warm_meal — Súp nóng (bát gỗ đầy súp vàng cam, trứng, rau & khói ấm)
	ic = _new_img(64, 64)
	# Khói bốc lên
	_line(ic, 22, 21, 20, 10, Color("e6eef5"), 3)
	_line(ic, 32, 19, 34, 8, Color("ffffff"), 3)
	_line(ic, 42, 21, 44, 11, Color("e6eef5"), 3)
	# Bát gỗ ấm
	_ellipse(ic, 32, 43, 24, 13, wd_d)
	_ellipse(ic, 32, 41, 22, 11, wd_m)
	_ellipse(ic, 32, 34, 24, 10, wd_l)
	# Lòng súp vàng cam sánh mịn
	_ellipse(ic, 32, 34, 20, 7.5, Color("e8842c"))
	_ellipse(ic, 31, 33, 17, 6.0, Color("f7b249"))
	# Nửa quả trứng luộc & lá hành
	_ellipse(ic, 25, 33, 6, 4.2, Color("fff8eb"))
	_ellipse(ic, 25, 33, 3.2, 2.4, Color("ff9e1b"))
	_ellipse(ic, 39, 34, 4.5, 2.8, lf_m)
	_ellipse(ic, 35, 37, 3.5, 2.2, Color("d9483b"))
	_ellipse(ic, 41, 31, 2.5, 1.8, lf_l)
	_save_icon64(ic, "item_warm_meal.png")

	# 6. fishing_rod — Cần câu (dựng đứng hơi cong để cầm tay & hotbar đều đẹp)
	ic = _new_img(64, 64)
	# Thân cần gỗ cong thanh thoát từ đáy giữa lên trên-phải
	_line(ic, 28, 56, 30, 32, wd_d, 6)
	_line(ic, 28, 56, 30, 32, wd_m, 4)
	_line(ic, 30, 32, 38, 12, wd_m, 4)
	_line(ic, 38, 12, 46, 9, wd_l, 3)
	# Tay cầm quấn da + máy quay cước bạc
	_rect(ic, 25, 45, 7, 12, Color("4a2d18"))
	_rect(ic, 26, 47, 5, 8, Color("704628"))
	_ellipse(ic, 34, 42, 4.5, 4.5, st_l)
	_ellipse(ic, 34, 42, 2.0, 2.0, st_d)
	# Dây cước & phao đỏ trắng + lưỡi câu
	_line(ic, 46, 10, 46, 36, Color("dceef7"), 2)
	_ellipse(ic, 46, 36, 6, 6, Color("e63946"))
	_rect(ic, 40, 36, 12, 5, Color("ffffff"))
	_ellipse(ic, 46, 39, 5.5, 3.5, Color("ffffff"))
	_line(ic, 46, 43, 46, 51, st_l, 2)
	_line(ic, 46, 51, 41, 49, st_l, 2)
	_save_icon64(ic, "item_fishing_rod.png")

	# 7. fish_pond — Ao nuôi cá (bờ đá-gỗ khung vuông bo góc, nước xanh & 2 cá Koi)
	ic = _new_img(64, 64)
	_rect(ic, 6, 11, 52, 44, wd_d)
	_rect(ic, 8, 13, 48, 40, wd_m)
	_rect(ic, 8, 13, 48, 6, wd_l)
	# Đá cuội trang trí 4 góc ao
	for cp in [Vector2(10, 14), Vector2(54, 14), Vector2(10, 52), Vector2(54, 52)]:
		_ellipse(ic, cp.x, cp.y, 6, 5, st_m)
		_ellipse(ic, cp.x - 1, cp.y - 1, 3.5, 2.8, st_l)
	# Mặt nước xanh biếc
	_rect(ic, 12, 19, 40, 28, Color("1f6f9e"))
	_rect(ic, 14, 21, 36, 24, Color("3898cf"))
	_line(ic, 17, 25, 27, 25, Color("8fd3f5"), 2)
	_line(ic, 35, 41, 46, 41, Color("8fd3f5"), 2)
	# Cá Koi cam & trắng bơi trong ao
	_ellipse(ic, 26, 32, 8, 4, Color("f57c20"))
	_ellipse(ic, 24, 31, 4, 2, Color("ffbe55"))
	_line(ic, 34, 32, 38, 29, Color("f57c20"), 2)
	_line(ic, 34, 32, 38, 35, Color("f57c20"), 2)
	_ellipse(ic, 41, 35, 5.5, 2.8, Color("fff3d6"))
	_save_icon64(ic, "item_fish_pond.png")

	# 8. wood_floor — Sàn gỗ (tấm lát ván gỗ 3/4 nhìn từ trên, khác biệt rõ với tường/cửa)
	ic = _new_img(64, 64)
	_rect(ic, 6, 12, 52, 42, wd_d)
	_rect(ic, 8, 14, 48, 36, wd_m)
	# 4 hàng ván gỗ sáng tối xen kẽ
	for row_i in range(4):
		var ry := 14 + row_i * 9
		_rect(ic, 8, ry, 48, 7, wd_l if (row_i % 2 == 0) else wd_m)
		_rect(ic, 8, ry, 48, 2, wd_hi if (row_i % 2 == 0) else wd_l)
		_rect(ic, 8, ry + 7, 48, 2, wd_d)
		var joint := 24 if (row_i % 2 == 0) else 38
		_rect(ic, joint, ry, 2, 9, wd_d)
	# Cạnh dày mặt trước 3/4 tạo cảm giác tấm sàn phẳng
	_rect(ic, 8, 49, 48, 4, Color("6e4422"))
	# Đinh gỗ 4 góc
	for np in [Vector2i(11, 17), Vector2i(51, 17), Vector2i(11, 44), Vector2i(51, 44)]:
		_rect(ic, np.x, np.y, 2, 2, wd_d)
	_save_icon64(ic, "item_wood_floor.png")

	# 9. house_wall — Tường nhà gỗ (vách gỗ đứng có nóc xà & ô cửa sổ vàng ấm)
	ic = _new_img(64, 64)
	_rect(ic, 8, 8, 48, 48, wd_d)
	# Nóc tường mái hiên sáng
	_rect(ic, 10, 10, 44, 13, wd_l)
	_rect(ic, 10, 10, 44, 4, wd_hi)
	_rect(ic, 10, 22, 44, 3, wd_d)
	# Vách gỗ dọc
	_rect(ic, 10, 25, 44, 29, wd_m)
	for vx in [19, 28, 37, 46]:
		_rect(ic, vx, 25, 2, 29, Color("6b4220"))
	# Ô cửa sổ sáng ấm ở giữa (nhận diện ngay là Tường Nhà!)
	_rect(ic, 21, 30, 22, 18, wd_d)
	_rect(ic, 24, 33, 16, 12, Color("ffd97d"))
	_rect(ic, 24, 33, 7, 5, Color("fff3c4"))
	_rect(ic, 31, 33, 2, 12, wd_d)
	_rect(ic, 24, 38, 16, 2, wd_d)
	_save_icon64(ic, "item_house_wall.png")

	# 10. door — Cửa gỗ (cánh cửa cao có khung, song cửa sổ trên, bản lề sắt & nắm đấm vàng)
	ic = _new_img(64, 64)
	_rect(ic, 14, 6, 36, 52, wd_d)
	_rect(ic, 18, 10, 28, 46, wd_m)
	for px in [25, 32, 39]:
		_rect(ic, px, 10, 2, 46, Color("6e4422"))
	# Viền sáng trên-trái
	_rect(ic, 18, 10, 28, 3, wd_l)
	_rect(ic, 18, 10, 3, 46, wd_l)
	# Ô cửa kính nhỏ phía trên cánh cửa
	_rect(ic, 23, 15, 18, 12, wd_d)
	_rect(ic, 25, 17, 14, 8, Color("8fd3f5"))
	_rect(ic, 31, 17, 2, 8, wd_d)
	# 2 bản lề sắt trái + tay nắm tròn vàng phải
	_rect(ic, 15, 18, 7, 4, st_d)
	_rect(ic, 15, 42, 7, 4, st_d)
	_ellipse(ic, 41, 35, 3.8, 3.8, gd_d)
	_ellipse(ic, 40, 34, 2.5, 2.5, gd_l)
	_save_icon64(ic, "item_door.png")

	# 11. bed — Giường gỗ (thành đầu giường, gối trắng kem & chăn đỏ ấm áp)
	ic = _new_img(64, 64)
	# 4 chân & khung giường
	_rect(ic, 8, 12, 48, 42, wd_d)
	_rect(ic, 10, 12, 44, 10, wd_l)          # đầu giường gỗ
	_rect(ic, 10, 12, 44, 3, wd_hi)
	_rect(ic, 10, 50, 8, 6, wd_d)            # chân trái
	_rect(ic, 46, 50, 8, 6, wd_d)            # chân phải
	# Gối trắng bông mềm
	_rect(ic, 13, 21, 38, 11, Color("d9d2c5"))
	_rect(ic, 15, 22, 34, 8, Color("faf5eb"))
	# Chăn đỏ dày có nếp gấp trắng
	_rect(ic, 12, 31, 40, 4, Color("f0e8da"))
	_rect(ic, 12, 35, 40, 16, Color("a82c2c"))
	_rect(ic, 14, 36, 36, 12, Color("d43f3f"))
	_rect(ic, 14, 36, 36, 3, Color("eb6060"))
	_save_icon64(ic, "item_bed.png")

	# 12. torch_post — Cột đuốc (đế đá + trụ gỗ cao + bát sắt + lửa lớn)
	ic = _new_img(64, 64)
	# Đế đá vững chãi
	_ellipse(ic, 32, 54, 15, 5.5, st_d)
	_ellipse(ic, 32, 52, 13, 4.5, st_m)
	_ellipse(ic, 30, 51, 8, 2.5, st_l)
	# Cột gỗ cao đứng thẳng
	_rect(ic, 27, 25, 10, 28, wd_d)
	_rect(ic, 29, 25, 6, 27, wd_m)
	_rect(ic, 29, 25, 2, 27, wd_l)
	# Bát sắt đựng lửa
	_rect(ic, 22, 22, 20, 6, st_d)
	_rect(ic, 24, 23, 16, 3, st_l)
	# Ngọn lửa 3 tầng rực rỡ
	_poly_tri(ic, Vector2(32, 6), Vector2(21, 22), Vector2(43, 22), fl_r)
	_poly_tri(ic, Vector2(32, 10), Vector2(24, 22), Vector2(40, 22), fl_o)
	_poly_tri(ic, Vector2(32, 14), Vector2(27, 22), Vector2(37, 22), fl_y)
	_ellipse(ic, 32, 20, 3, 3, fl_w)
	_save_icon64(ic, "item_torch_post.png")

	# 13. fence_gate — Cổng rào (2 trụ dày, thanh ngang đôi, thanh chéo Z & chốt vàng)
	ic = _new_img(64, 64)
	# 2 trụ lớn hai bên
	for px in [7, 47]:
		_rect(ic, px, 12, 10, 44, wd_d)
		_rect(ic, px + 2, 14, 6, 40, wd_m)
		_rect(ic, px + 2, 14, 6, 5, wd_hi)
	# 2 thanh ngang + thanh chéo chữ Z ở cánh cổng giữa
	_rect(ic, 17, 22, 30, 7, wd_d)
	_rect(ic, 17, 23, 30, 5, wd_l)
	_rect(ic, 17, 39, 30, 7, wd_d)
	_rect(ic, 17, 40, 30, 5, wd_l)
	_line(ic, 19, 43, 44, 25, wd_m, 5)
	_line(ic, 19, 42, 44, 24, wd_hi, 2)
	# Chốt cổng vàng ở chính giữa
	_rect(ic, 28, 30, 8, 9, gd_d)
	_rect(ic, 29, 31, 6, 7, gd_l)
	_save_icon64(ic, "item_fence_gate.png")

	# 14. chest — Rương gỗ (rương kho đồ nắp vòm 3/4, đai sắt & khoá vàng nổi bật)
	ic = _new_img(64, 64)
	# Thân rương & nắp vòm
	_rect(ic, 8, 22, 48, 32, wd_d)
	_rect(ic, 10, 14, 44, 14, wd_d)
	_rect(ic, 12, 16, 40, 11, wd_l)
	_rect(ic, 12, 16, 40, 4, wd_hi)
	_rect(ic, 10, 29, 44, 23, wd_m)
	# 2 đai sắt bọc quanh rương
	for bx in [15, 43]:
		_rect(ic, bx, 14, 6, 40, st_d)
		_rect(ic, bx + 1, 15, 3, 38, st_m)
	# Viền ngang chia nắp & thân
	_rect(ic, 8, 27, 48, 4, st_d)
	# Khoá vàng to sáng giữa rương
	_rect(ic, 26, 24, 12, 14, gd_d)
	_rect(ic, 28, 26, 8, 10, gd_m)
	_rect(ic, 28, 26, 4, 4, gd_l)
	_rect(ic, 31, 30, 2, 4, OUT_LINE)
	_save_icon64(ic, "item_chest.png")

	# === PHẦN B4: 44 ICON CÒN LẠI ĐỒNG BỘ 64x64 ===

	# 15. wood (item_log.png) — Khúc gỗ tròn có vân vòng năm
	ic = _new_img(64, 64)
	_rect(ic, 14, 20, 42, 26, wd_d)
	_rect(ic, 14, 22, 40, 20, wd_m)
	_rect(ic, 16, 23, 38, 6, wd_l)
	_line(ic, 26, 30, 48, 30, wd_d, 2)
	_line(ic, 24, 38, 46, 38, wd_d, 2)
	_ellipse(ic, 15, 33, 9, 13, wd_l)
	_ellipse(ic, 15, 33, 6, 9, wd_hi)
	_ellipse(ic, 15, 33, 3, 5, wd_m)
	_ellipse(ic, 55, 33, 4, 12, wd_d)
	_save_icon64(ic, "item_log.png")

	# 16. stone (item_stone.png) — Tảng đá góc cạnh 3 tông
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 36, 22, 17, st_d)
	_ellipse(ic, 30, 32, 19, 14, st_m)
	_ellipse(ic, 26, 27, 12, 8, st_l)
	_ellipse(ic, 23, 24, 6, 4, st_hi)
	_line(ic, 34, 34, 46, 40, st_d, 3)
	_save_icon64(ic, "item_stone.png")

	# 17. iron_ore (item_iron_ore.png) — Cục đá có mạch quặng sắt cam-đồng
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 35, 22, 17, Color("4c505e"))
	_ellipse(ic, 30, 32, 19, 14, Color("686d7d"))
	for op in [Vector2(24, 28), Vector2(39, 30), Vector2(30, 40), Vector2(42, 41)]:
		_ellipse(ic, op.x, op.y, 6, 4.5, Color("b8622a"))
		_ellipse(ic, op.x - 1, op.y - 1, 3.5, 2.5, Color("f29a52"))
	_save_icon64(ic, "item_iron_ore.png")

	# 18. iron_bar (item_iron_bar.png) — Thỏi phôi sắt sáng bóng
	ic = _new_img(64, 64)
	_poly_tri(ic, Vector2(8, 38), Vector2(22, 22), Vector2(56, 26), ir_m)
	_poly_tri(ic, Vector2(8, 38), Vector2(56, 26), Vector2(42, 44), ir_m)
	_poly_tri(ic, Vector2(8, 38), Vector2(42, 44), Vector2(42, 50), ir_d)
	_poly_tri(ic, Vector2(8, 38), Vector2(8, 44), Vector2(42, 50), ir_d)
	_poly_tri(ic, Vector2(42, 44), Vector2(56, 26), Vector2(56, 34), ir_d)
	_poly_tri(ic, Vector2(42, 44), Vector2(56, 34), Vector2(42, 50), ir_d)
	_line(ic, 16, 34, 46, 27, ir_l, 5)
	_line(ic, 18, 32, 34, 28, ir_hi, 3)
	_save_icon64(ic, "item_iron_bar.png")

	# 19. wool (item_wool.png) — Cuộn bông lông cừu mềm
	ic = _new_img(64, 64)
	for wp in [Vector2(22, 35), Vector2(42, 35), Vector2(32, 24), Vector2(32, 42), Vector2(24, 26), Vector2(40, 26)]:
		_ellipse(ic, wp.x, wp.y, 12, 10, Color("d8d2de"))
	for wp in [Vector2(23, 33), Vector2(41, 33), Vector2(32, 23), Vector2(32, 39)]:
		_ellipse(ic, wp.x, wp.y, 10, 8, Color("f5f2f7"))
	_ellipse(ic, 28, 25, 7, 5, Color.WHITE)
	_save_icon64(ic, "item_wool.png")

	# 20. apple (item_apple.png)
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 37, 19, 18, Color("a61c28"))
	_ellipse(ic, 30, 35, 17, 16, Color("de3342"))
	_ellipse(ic, 24, 29, 7, 7, Color("ff808b"))
	_ellipse(ic, 22, 26, 3, 3, Color("ffd6da"))
	_line(ic, 32, 19, 34, 10, wd_d, 4)
	_ellipse(ic, 41, 15, 8, 4.5, lf_m)
	_ellipse(ic, 40, 14, 5, 2.5, lf_l)
	_save_icon64(ic, "item_apple.png")

	# 21. coconut (item_coconut.png)
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 34, 20, 20, Color("59351c"))
	_ellipse(ic, 29, 31, 17, 17, Color("855431"))
	_ellipse(ic, 24, 25, 9, 8, Color("a87048"))
	for cp in [Vector2(37, 34), Vector2(42, 29), Vector2(42, 39)]:
		_ellipse(ic, cp.x, cp.y, 3.2, 3.2, Color("2e190b"))
	_save_icon64(ic, "item_coconut.png")

	# 22. mushroom (item_mushroom.png)
	ic = _new_img(64, 64)
	_rect(ic, 25, 34, 14, 22, Color("d9ccb8"))
	_rect(ic, 27, 34, 7, 21, Color("f7efe1"))
	_ellipse(ic, 32, 27, 22, 15, Color("b0232c"))
	_ellipse(ic, 31, 25, 20, 13, Color("e03a45"))
	for mp in [Vector2(21, 24), Vector2(33, 18), Vector2(43, 26), Vector2(28, 30)]:
		_ellipse(ic, mp.x, mp.y, 4.2, 3.2, Color("fffaf0"))
	_save_icon64(ic, "item_mushroom.png")

	# 23. fern_shoot (item_fern_shoot.png)
	ic = _new_img(64, 64)
	_line(ic, 22, 54, 24, 22, lf_d, 7)
	_line(ic, 22, 53, 24, 22, lf_m, 4)
	_ellipse(ic, 36, 22, 13, 13, lf_d)
	_ellipse(ic, 36, 21, 10, 10, lf_l)
	_ellipse(ic, 36, 22, 5.5, 5.5, lf_d)
	_ellipse(ic, 35, 22, 3.5, 3.5, lf_hi)
	_ellipse(ic, 16, 40, 7, 3.5, lf_l)
	_ellipse(ic, 31, 44, 7, 3.5, lf_m)
	_save_icon64(ic, "item_fern_shoot.png")

	# 24. dino_egg (item_dino_egg.png)
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 35, 17, 22, Color("bfb69d"))
	_ellipse(ic, 30, 33, 15, 19, Color("ece5d0"))
	_ellipse(ic, 25, 25, 6, 8, Color("fffdf5"))
	for dp in [Vector2(26, 39), Vector2(39, 32), Vector2(35, 45), Vector2(27, 24)]:
		_ellipse(ic, dp.x, dp.y, 4.5, 3.8, Color("4da35c"))
	_save_icon64(ic, "item_dino_egg.png")

	# 25. dino_tooth (item_dino_tooth.png)
	ic = _new_img(64, 64)
	_poly_tri(ic, Vector2(18, 12), Vector2(46, 18), Vector2(36, 56), Color("d4cbb4"))
	_poly_tri(ic, Vector2(20, 13), Vector2(40, 18), Vector2(35, 54), Color("f5efe0"))
	_poly_tri(ic, Vector2(22, 15), Vector2(30, 17), Vector2(34, 48), Color.WHITE)
	_rect(ic, 18, 10, 28, 7, Color("b8a88a"))
	_save_icon64(ic, "item_dino_tooth.png")

	# 26. saddle (item_saddle.png)
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 30, 22, 13, wd_d)
	_ellipse(ic, 32, 27, 19, 10, wd_m)
	_ellipse(ic, 30, 24, 13, 6, wd_l)
	_rect(ic, 14, 17, 10, 12, Color("e6e0ea"))      # đệm lông cừu
	_line(ic, 31, 37, 31, 53, wd_d, 4)              # dây bàn đạp
	_rect(ic, 25, 50, 12, 6, gd_m)
	_rect(ic, 27, 51, 8, 3, gd_l)
	_save_icon64(ic, "item_saddle.png")

	# 27. boss_horn (item_boss_horn.png)
	ic = _new_img(64, 64)
	for i in range(28):
		var t := float(i) / 27.0
		var hx := int(round(12.0 + t * 38.0))
		var hy := int(round(46.0 - sin(t * 2.2) * 18.0 - t * 14.0))
		var r := lerpf(3.5, 10.5, t)
		var col := Color("a84c2c") if (i % 6 == 0) else (Color("f5eedc") if i > 14 else Color("d6cbb4"))
		_ellipse(ic, hx, hy, r, r, col)
	_ellipse(ic, 50, 24, 6, 8, Color("592c1b"))
	_save_icon64(ic, "item_boss_horn.png")

	# 28. primal_amulet (item_primal_amulet.png)
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 25, 16, 15, Color("785233"))
	_ellipse(ic, 32, 25, 12, 11, Color(0, 0, 0, 0))
	_ellipse(ic, 32, 41, 15, 15, gd_d)
	_ellipse(ic, 32, 40, 13, 13, gd_l)
	_ellipse(ic, 32, 40, 8.5, 8.5, Color("e62e4d"))
	_ellipse(ic, 29, 37, 4.0, 4.0, Color("ff8099"))
	_rect(ic, 28, 35, 2, 2, Color.WHITE)
	_save_icon64(ic, "item_primal_amulet.png")

	# 29. honey (item_honey.png)
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 39, 17, 17, Color("c97b14"))
	_ellipse(ic, 31, 38, 15, 15, Color("f5a623"))
	_rect(ic, 22, 28, 7, 18, Color("ffd966"))
	_rect(ic, 18, 14, 28, 9, Color("d9c7a3"))
	_rect(ic, 20, 15, 24, 4, Color("f5ebd6"))
	_ellipse(ic, 39, 24, 4, 6, Color("f5a623"))     # giọt mật tràn
	_save_icon64(ic, "item_honey.png")

	# 30. carrot (item_carrot.png)
	ic = _new_img(64, 64)
	_line(ic, 14, 52, 42, 24, Color("c95712"), 12)
	_line(ic, 16, 50, 42, 24, Color("f57b24"), 8)
	_line(ic, 20, 44, 40, 24, Color("ffa64d"), 3)
	_line(ic, 44, 22, 54, 12, lf_m, 5)
	_line(ic, 44, 22, 46, 9, lf_l, 4)
	_line(ic, 44, 22, 56, 20, lf_d, 4)
	_save_icon64(ic, "item_carrot.png")

	# 31. carrot_seed (item_carrot_seed.png)
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 42, 18, 14, Color("9e7244"))
	_ellipse(ic, 30, 39, 14, 10, Color("c29560"))
	_rect(ic, 20, 25, 24, 6, Color("7d552d"))
	for pt in [Vector2(24, 21), Vector2(32, 18), Vector2(40, 21), Vector2(28, 25), Vector2(36, 25)]:
		_ellipse(ic, pt.x, pt.y, 4.5, 3.8, Color("e87424"))
		_ellipse(ic, pt.x - 1, pt.y - 1, 2.0, 1.5, Color("ffb366"))
	_save_icon64(ic, "item_carrot_seed.png")

	# 32 & 33. raw_meat / cooked_meat
	for cooked in [false, true]:
		ic = _new_img(64, 64)
		_line(ic, 12, 50, 26, 36, Color("d9ceb8"), 7)
		_ellipse(ic, 12, 50, 5, 5, Color("f5efe0"))
		_ellipse(ic, 36, 30, 19, 15, Color("7a3316") if cooked else Color("a82e38"))
		_ellipse(ic, 35, 28, 16, 12, Color("bd5a28") if cooked else Color("e04f5c"))
		_ellipse(ic, 32, 24, 10, 6, Color("e68945") if cooked else Color("ff919b"))
		_ellipse(ic, 41, 31, 4.5, 4.5, Color("f5efe0"))
		_save_icon64(ic, "item_cooked_meat.png" if cooked else "item_raw_meat.png")

	# 34. mushroom_soup (item_mushroom_soup.png)
	ic = _new_img(64, 64)
	_line(ic, 25, 22, 24, 12, Color("e6eef5"), 3)
	_line(ic, 38, 21, 39, 11, Color("ffffff"), 3)
	_ellipse(ic, 32, 43, 23, 13, wd_d)
	_ellipse(ic, 32, 40, 21, 10, wd_m)
	_ellipse(ic, 32, 34, 23, 9, wd_l)
	_ellipse(ic, 32, 34, 19, 7, Color("d9ad7c"))
	_ellipse(ic, 30, 33, 15, 5, Color("f0cca0"))
	_ellipse(ic, 26, 34, 5, 3, Color("d9363e"))
	_ellipse(ic, 38, 33, 4.5, 2.8, Color("d9363e"))
	_save_icon64(ic, "item_mushroom_soup.png")

	# 35. berry (item_berry.png) — Chùm 3 quả mọng đỏ rực + lá xanh
	ic = _new_img(64, 64)
	_ellipse(ic, 24, 18, 9, 5, lf_m)
	_ellipse(ic, 40, 18, 9, 5, lf_l)
	for bp in [Vector2(22, 38), Vector2(42, 38), Vector2(32, 44), Vector2(32, 29)]:
		_ellipse(ic, bp.x, bp.y, 11, 11, Color("9e1c28"))
		_ellipse(ic, bp.x - 1, bp.y - 1, 9, 9, Color("db3242"))
		_ellipse(ic, bp.x - 4, bp.y - 4, 3.5, 3.5, Color("ff8f99"))
	_save_icon64(ic, "item_berry.png")

	# 36. seed (item_seed.png) — Hạt giống vàng rõ ràng (không còn tí xíu 14x14!)
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 42, 18, 14, Color("8f683e"))
	_ellipse(ic, 30, 39, 14, 10, Color("b88b58"))
	_rect(ic, 20, 25, 24, 6, Color("6e4d29"))
	for pt in [Vector2(23, 21), Vector2(32, 18), Vector2(41, 21), Vector2(28, 25), Vector2(36, 25)]:
		_ellipse(ic, pt.x, pt.y, 5, 4, gd_d)
		_ellipse(ic, pt.x - 1, pt.y - 1, 3.5, 2.5, gd_l)
	_save_icon64(ic, "item_seed.png")

	# 37. crop (item_crop.png) — Củ mì đầy đặn + chùm lá xanh
	ic = _new_img(64, 64)
	_ellipse(ic, 30, 40, 18, 12, Color("9e6e3e"))
	_ellipse(ic, 29, 38, 15, 9.5, Color("d4a266"))
	_ellipse(ic, 26, 35, 9, 4.5, Color("ebd09e"))
	_line(ic, 38, 30, 48, 14, lf_d, 5)
	_ellipse(ic, 46, 16, 10, 6, lf_m)
	_ellipse(ic, 44, 14, 6, 3.5, lf_l)
	_save_icon64(ic, "item_crop.png")

	# 38. egg (item_egg.png)
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 35, 16, 21, Color("cfc6b4"))
	_ellipse(ic, 30, 33, 14, 18, Color("f5eedc"))
	_ellipse(ic, 25, 26, 5.5, 7.5, Color.WHITE)
	_save_icon64(ic, "item_egg.png")

	# 39. milk (item_milk.png) — Bình sữa gốm/thuỷ tinh
	ic = _new_img(64, 64)
	_rect(ic, 20, 22, 24, 34, Color("c4ccd9"))
	_rect(ic, 22, 24, 20, 30, Color("f7f5f0"))
	_rect(ic, 24, 26, 6, 26, Color.WHITE)
	_rect(ic, 24, 12, 16, 10, Color("d8e0eb"))
	_rect(ic, 22, 9, 20, 5, Color("7ca6d9"))
	_rect(ic, 22, 35, 20, 6, Color("5693d4"))
	_save_icon64(ic, "item_milk.png")

	# 40-47. CÔNG CỤ & VŨ KHÍ CẦM TAY (dựng thẳng đứng, cán dưới tâm, đầu trên -> khớp cả hotbar lẫn ToolPivot!)
	# 40. axe (item_axe.png) — Rìu đá
	ic = _new_img(64, 64)
	_rect(ic, 29, 14, 7, 44, wd_d)
	_rect(ic, 30, 14, 4, 43, wd_m)
	_rect(ic, 30, 14, 2, 43, wd_l)
	_rect(ic, 16, 12, 30, 17, st_d)
	_rect(ic, 18, 14, 26, 13, st_m)
	_rect(ic, 36, 14, 10, 13, st_l)
	_rect(ic, 44, 15, 3, 11, st_hi)
	_rect(ic, 28, 14, 9, 4, Color("5c3a1e"))
	_save_icon64(ic, "item_axe.png")

	# 41. iron_axe (item_iron_axe.png) — Rìu sắt sắc bén
	ic = _new_img(64, 64)
	_rect(ic, 29, 13, 7, 45, wd_d)
	_rect(ic, 30, 13, 4, 44, wd_m)
	_rect(ic, 30, 13, 2, 44, wd_l)
	_poly_tri(ic, Vector2(28, 12), Vector2(51, 9), Vector2(49, 32), ir_d)
	_poly_tri(ic, Vector2(28, 12), Vector2(49, 32), Vector2(28, 28), ir_m)
	_poly_tri(ic, Vector2(32, 13), Vector2(49, 11), Vector2(47, 30), ir_l)
	_line(ic, 49, 11, 48, 30, ir_hi, 3)
	_rect(ic, 22, 15, 10, 11, ir_d)
	_save_icon64(ic, "item_iron_axe.png")

	# 42. pickaxe (item_pickaxe.png) — Cuốc chim đá (dựng thẳng)
	ic = _new_img(64, 64)
	_rect(ic, 29, 15, 6, 43, wd_d)
	_rect(ic, 30, 15, 4, 42, wd_m)
	_rect(ic, 30, 15, 2, 42, wd_l)
	_line(ic, 12, 23, 32, 12, st_d, 8)
	_line(ic, 32, 12, 52, 23, st_d, 8)
	_line(ic, 13, 22, 32, 12, st_l, 4)
	_line(ic, 32, 12, 51, 22, st_l, 4)
	_rect(ic, 28, 11, 8, 8, st_hi)
	_save_icon64(ic, "item_pickaxe.png")

	# 43. spear (item_spear.png) — Giáo đá thẳng đứng
	ic = _new_img(64, 64)
	_rect(ic, 29, 20, 6, 38, wd_d)
	_rect(ic, 30, 20, 4, 37, wd_m)
	_rect(ic, 30, 20, 2, 37, wd_l)
	_rect(ic, 27, 22, 10, 5, Color("6e3b1b"))
	_poly_tri(ic, Vector2(32, 6), Vector2(22, 23), Vector2(42, 23), st_m)
	_poly_tri(ic, Vector2(32, 7), Vector2(25, 22), Vector2(34, 22), st_l)
	_line(ic, 32, 8, 32, 21, st_hi, 2)
	_save_icon64(ic, "item_spear.png")

	# 44. dino_spear (item_dino_spear.png) — Giáo răng khủng long thẳng đứng
	ic = _new_img(64, 64)
	_rect(ic, 29, 22, 6, 36, Color("592c1b"))
	_rect(ic, 30, 22, 4, 35, Color("8f4929"))
	_rect(ic, 26, 22, 12, 5, Color("d93b2b"))
	_poly_tri(ic, Vector2(32, 6), Vector2(21, 24), Vector2(43, 24), Color("d6cbb4"))
	_poly_tri(ic, Vector2(32, 7), Vector2(24, 23), Vector2(36, 23), Color("faf4e6"))
	_line(ic, 32, 8, 32, 22, Color.WHITE, 2)
	_save_icon64(ic, "item_dino_spear.png")

	# 45. iron_sword (item_iron_sword.png) — Kiếm sắt thẳng đứng
	ic = _new_img(64, 64)
	_rect(ic, 29, 44, 6, 13, wd_d)
	_rect(ic, 30, 45, 4, 10, wd_m)
	_ellipse(ic, 32, 56, 4.5, 3.5, gd_m)
	_rect(ic, 19, 41, 26, 5, gd_d)
	_rect(ic, 20, 42, 24, 3, gd_l)
	_poly_tri(ic, Vector2(32, 6), Vector2(26, 16), Vector2(38, 16), ir_l)
	_rect(ic, 26, 16, 12, 25, ir_m)
	_rect(ic, 27, 15, 5, 26, ir_l)
	_line(ic, 32, 8, 32, 40, ir_hi, 2)
	_save_icon64(ic, "item_iron_sword.png")

	# 46. torch (item_torch.png) — Đuốc thẳng đứng
	ic = _new_img(64, 64)
	_rect(ic, 28, 25, 8, 33, wd_d)
	_rect(ic, 30, 25, 4, 32, wd_m)
	_rect(ic, 30, 25, 2, 32, wd_l)
	_rect(ic, 25, 23, 14, 5, Color("472a14"))
	_poly_tri(ic, Vector2(32, 6), Vector2(21, 23), Vector2(43, 23), fl_r)
	_poly_tri(ic, Vector2(32, 10), Vector2(24, 23), Vector2(40, 23), fl_o)
	_poly_tri(ic, Vector2(32, 15), Vector2(27, 23), Vector2(37, 23), fl_y)
	_ellipse(ic, 32, 21, 3, 3, fl_w)
	_save_icon64(ic, "item_torch.png")

	# 47. bow (item_bow.png) — Cung săn thẳng đứng
	ic = _new_img(64, 64)
	for i in range(36):
		var a := lerpf(-1.22, 1.22, float(i) / 35.0)
		var bx := int(round(20.0 + cos(a) * 22.0))
		var by := int(round(32.0 + sin(a) * 24.0))
		_ellipse(ic, bx, by, 3.2, 3.2, wd_d)
		_ellipse(ic, bx - 1, by - 1, 2.0, 2.0, wd_l)
	_line(ic, 28, 10, 28, 54, Color("e6e1d8"), 2)
	_rect(ic, 39, 28, 6, 8, Color("704020"))
	_save_icon64(ic, "item_bow.png")

	# 48. arrow (item_arrow.png) — Mũi tên hướng 45° lên trên-phải (khớp dir.angle() + PI*0.25)
	ic = _new_img(64, 64)
	_line(ic, 12, 52, 48, 16, wd_d, 5)
	_line(ic, 13, 51, 47, 17, wd_l, 2)
	_poly_tri(ic, Vector2(54, 10), Vector2(40, 14), Vector2(50, 24), ir_l)
	_poly_tri(ic, Vector2(54, 10), Vector2(43, 15), Vector2(49, 21), ir_hi)
	_poly_tri(ic, Vector2(10, 54), Vector2(10, 42), Vector2(18, 46), Color("d93240"))
	_poly_tri(ic, Vector2(10, 54), Vector2(22, 54), Vector2(18, 46), Color("a8202c"))
	_save_icon64(ic, "item_arrow.png")

	# 49. wool_coat (item_wool_coat.png)
	ic = _new_img(64, 64)
	_rect(ic, 18, 16, 28, 38, Color("cfc9d6"))
	_rect(ic, 10, 18, 10, 22, Color("bfb8c7"))
	_rect(ic, 44, 18, 10, 22, Color("bfb8c7"))
	_rect(ic, 20, 18, 24, 34, Color("ebe6f0"))
	_ellipse(ic, 32, 16, 12, 6, Color.WHITE)
	_rect(ic, 30, 22, 4, 32, wd_m)
	_save_icon64(ic, "item_wool_coat.png")

	# 50. iron_armor (item_iron_armor.png)
	ic = _new_img(64, 64)
	_rect(ic, 16, 14, 32, 38, ir_d)
	_rect(ic, 9, 14, 10, 16, ir_m)
	_rect(ic, 45, 14, 10, 16, ir_m)
	_rect(ic, 19, 17, 26, 16, ir_l)
	_rect(ic, 21, 18, 10, 12, ir_hi)
	_rect(ic, 24, 10, 16, 6, st_d)
	_rect(ic, 16, 40, 32, 6, wd_d)
	_rect(ic, 28, 40, 8, 6, gd_l)
	_save_icon64(ic, "item_iron_armor.png")

	# 51. spike_trap (item_spike_trap.png)
	ic = _new_img(64, 64)
	_rect(ic, 8, 36, 48, 18, wd_d)
	_rect(ic, 11, 38, 42, 12, wd_m)
	for sx in [18, 32, 46]:
		_poly_tri(ic, Vector2(sx, 14), Vector2(sx - 5, 40), Vector2(sx + 5, 40), ir_m)
		_poly_tri(ic, Vector2(sx, 14), Vector2(sx - 3, 39), Vector2(sx + 1, 39), ir_hi)
	_save_icon64(ic, "item_spike_trap.png")

	# 52-58. 7 ICON CÔNG TRÌNH RIÊNG 64x64
	# 52. item_trough.png — Máng ăn đầy cỏ vàng
	ic = _new_img(64, 64)
	_rect(ic, 12, 44, 6, 12, wd_d)
	_rect(ic, 46, 44, 6, 12, wd_d)
	_rect(ic, 8, 24, 48, 24, wd_d)
	_rect(ic, 11, 26, 42, 19, wd_m)
	_rect(ic, 11, 26, 42, 4, wd_l)
	_ellipse(ic, 32, 24, 20, 8, Color("c49b39"))
	_ellipse(ic, 31, 22, 16, 5.5, Color("f0cf65"))
	_save_icon64(ic, "item_trough.png")

	# 53. item_wall.png — Hàng rào gỗ 2 cọc
	ic = _new_img(64, 64)
	_rect(ic, 8, 24, 48, 7, wd_m)
	_rect(ic, 8, 24, 48, 2, wd_l)
	_rect(ic, 8, 39, 48, 7, wd_m)
	_rect(ic, 8, 39, 48, 2, wd_l)
	for px in [12, 40]:
		_rect(ic, px, 12, 12, 44, wd_d)
		_rect(ic, px + 2, 14, 8, 40, wd_m)
		_rect(ic, px + 2, 14, 8, 5, wd_hi)
	_save_icon64(ic, "item_wall.png")

	# 54. item_farm.png — Đất trồng 3 luống + mầm xanh
	ic = _new_img(64, 64)
	_rect(ic, 8, 18, 48, 36, Color("4d331d"))
	_rect(ic, 11, 21, 42, 30, Color("704c2e"))
	for fy in [25, 34, 43]:
		_rect(ic, 13, fy, 38, 4, Color("54361d"))
	for sx in [22, 32, 42]:
		_line(ic, sx, 34, sx, 22, lf_m, 3)
		_ellipse(ic, sx - 3, 21, 4, 2.5, lf_l)
		_ellipse(ic, sx + 3, 22, 4, 2.5, lf_m)
	_save_icon64(ic, "item_farm.png")

	# 55. item_furnace.png — Lò nung đá rực lửa
	ic = _new_img(64, 64)
	_rect(ic, 12, 14, 40, 42, st_d)
	_rect(ic, 15, 17, 34, 36, st_m)
	_rect(ic, 15, 17, 34, 5, st_l)
	_rect(ic, 23, 8, 18, 8, st_m)
	_ellipse(ic, 32, 44, 10, 10, Color("38140d"))
	_ellipse(ic, 32, 46, 7, 7, fl_o)
	_ellipse(ic, 32, 47, 4, 4, fl_y)
	_save_icon64(ic, "item_furnace.png")

	# 56. item_beehive.png — Tổ ong gỗ vàng
	ic = _new_img(64, 64)
	_rect(ic, 16, 22, 32, 34, Color("b87825"))
	_rect(ic, 18, 24, 28, 30, Color("e6a53c"))
	for hy in [32, 41]:
		_rect(ic, 16, hy, 32, 2, wd_d)
	_poly_tri(ic, Vector2(32, 8), Vector2(10, 24), Vector2(54, 24), wd_m)
	_poly_tri(ic, Vector2(32, 10), Vector2(14, 23), Vector2(50, 23), wd_l)
	_ellipse(ic, 32, 37, 4.5, 4.5, Color("3b220e"))
	_save_icon64(ic, "item_beehive.png")

	# 57. item_campfire.png — Lửa trại vòng đá
	ic = _new_img(64, 64)
	for sp in [Vector2(14, 46), Vector2(23, 52), Vector2(32, 54), Vector2(41, 52), Vector2(50, 46)]:
		_ellipse(ic, sp.x, sp.y, 6, 4.5, st_m)
		_ellipse(ic, sp.x - 1, sp.y - 1, 3, 2, st_l)
	_line(ic, 16, 46, 48, 36, wd_d, 6)
	_line(ic, 16, 36, 48, 46, wd_m, 6)
	_poly_tri(ic, Vector2(32, 8), Vector2(17, 40), Vector2(47, 40), fl_r)
	_poly_tri(ic, Vector2(32, 15), Vector2(21, 40), Vector2(43, 40), fl_o)
	_poly_tri(ic, Vector2(32, 24), Vector2(25, 40), Vector2(39, 40), fl_y)
	_ellipse(ic, 32, 37, 4, 4, fl_w)
	_save_icon64(ic, "item_campfire.png")

	# 58. item_beacon.png — Tín hiệu lửa cứu hộ
	ic = _new_img(64, 64)
	_poly_tri(ic, Vector2(14, 56), Vector2(50, 56), Vector2(44, 38), wd_m)
	_poly_tri(ic, Vector2(14, 56), Vector2(44, 38), Vector2(20, 38), wd_l)
	_line(ic, 18, 47, 46, 47, wd_d, 3)
	_poly_tri(ic, Vector2(32, 6), Vector2(16, 39), Vector2(48, 39), fl_r)
	_poly_tri(ic, Vector2(32, 12), Vector2(20, 39), Vector2(44, 39), fl_o)
	_poly_tri(ic, Vector2(32, 20), Vector2(25, 39), Vector2(39, 39), fl_y)
	_ellipse(ic, 32, 35, 5, 5, fl_w)
	_save_icon64(ic, "item_beacon.png")


# --- 10. Sửa Baseline & Tỉ Lệ 6 Sprite Thế Giới (A3) -------------------------

func _bake_world_baselines_a3() -> void:
	print("  -- Fixing 6 world sprite baselines (A3) --")
	var wd_d := Color("543318")
	var wd_m := Color("8f5c30")
	var wd_l := Color("bd8854")
	var wd_hi := Color("dbb07a")
	var lf_d := Color("1f6b3a")
	var lf_m := Color("3fa352")
	var lf_l := Color("76d475")
	var lf_hi := Color("b9f2aa")

	# 1. wall.png (64x64) — hàng rào gỗ chạm đáy lưới chuẩn 64x64
	var wl := _new_img(64, 64)
	_rect(wl, 3, 24, 58, 8, wd_m)
	_rect(wl, 3, 24, 58, 2, wd_l)
	_rect(wl, 3, 41, 58, 8, wd_m)
	_rect(wl, 3, 41, 58, 2, wd_l)
	for px in [8, 46]:
		_rect(wl, px, 12, 10, 50, wd_d)
		_rect(wl, px + 1, 13, 8, 48, wd_m)
		_rect(wl, px + 1, 13, 8, 5, wd_hi)
	_save_asset(_outline(wl), "wall.png")

	# 2. farm_soil.png (64x56) — luống đất cày 3 rãnh có viền gỗ chắc chắn khớp lưới 64px
	var fs := _new_img(64, 56)
	_rect(fs, 3, 4, 58, 48, wd_d)
	_rect(fs, 5, 6, 54, 44, wd_m)
	_rect(fs, 7, 8, 50, 40, Color("664428"))
	for fy in [12, 23, 34]:
		_rect(fs, 9, fy, 46, 8, Color("7c5534"))
		_rect(fs, 9, fy, 46, 2, Color("946842"))
		_rect(fs, 9, fy + 6, 46, 2, Color("4a2f1a"))
	for dt in [Vector2i(14, 15), Vector2i(33, 26), Vector2i(47, 37), Vector2i(22, 38)]:
		_rect(fs, dt.x, dt.y, 2, 2, Color("4a2f1a"))
	_save_asset(_outline(fs), "farm_soil.png")

	# 3. crop_sprout.png (48x44) — 3 khóm mầm cây cân đối trên luống 64px
	var cs := _new_img(48, 44)
	for cx in [12, 24, 36]:
		var cy := 38 if cx == 24 else 35
		_line(cs, cx, cy, cx, cy - 16, lf_d, 3)
		_line(cs, cx, cy - 2, cx, cy - 16, lf_m, 2)
		_ellipse(cs, cx - 5, cy - 15, 5.5, 3.5, lf_l)
		_ellipse(cs, cx + 5, cy - 13, 5.5, 3.5, lf_m)
		_ellipse(cs, cx - 6, cy - 16, 2.5, 1.5, lf_hi)
	_save_asset(_outline(cs), "crop_sprout.png")

	# 4. crop_ripe.png (52x56) — bụi cây chín sum suê + củ chín vàng óng
	var cr := _new_img(52, 56)
	_ellipse(cr, 26, 46, 15, 7, Color("a8743c"))
	_ellipse(cr, 25, 44, 12, 5, Color("deb068"))
	for lx in [15, 26, 37]:
		_line(cr, lx, 44, lx, 22, lf_d, 4)
	_ellipse(cr, 26, 24, 19, 14, lf_d)
	_ellipse(cr, 25, 21, 16, 11, lf_m)
	_ellipse(cr, 23, 17, 11, 7, lf_l)
	_ellipse(cr, 20, 15, 5, 3.5, lf_hi)
	for gp in [Vector2(18, 28), Vector2(33, 25), Vector2(26, 32)]:
		_ellipse(cr, gp.x, gp.y, 4.0, 3.5, Color("ffd166"))
	_save_asset(_outline(cr), "crop_ripe.png")

	# 5. trough.png (60x52) — máng ăn gỗ chân cao đồng bộ chiều cao với furnace/beehive
	var tr := _new_img(60, 52)
	_rect(tr, 9, 36, 7, 13, wd_d)
	_rect(tr, 44, 36, 7, 13, wd_d)
	_rect(tr, 5, 18, 50, 23, wd_d)
	_rect(tr, 7, 20, 46, 18, wd_m)
	_rect(tr, 7, 20, 46, 4, wd_l)
	_rect(tr, 7, 30, 46, 2, wd_d)
	# Cỏ khô & thóc vàng đầy máng
	_ellipse(tr, 30, 17, 21, 8, Color("b88c2c"))
	_ellipse(tr, 29, 15, 18, 6, Color("e6bd4e"))
	_ellipse(tr, 26, 13, 11, 3.5, Color("ffe285"))
	_save_asset(_outline(tr), "trough.png")

	# 6. tree.png (58x86) — cây rừng cỡ nhỏ chuẩn A3 (khớp baseline & phong cách với oak_tree 68x86)
	var t := _new_img(58, 86)
	_rect(t, 24, 52, 10, 30, wd_d)
	_rect(t, 26, 52, 6, 29, wd_m)
	_rect(t, 26, 53, 2, 27, wd_l)
	# Rễ bám đất đáy-giữa
	_line(t, 25, 78, 19, 82, wd_d, 3)
	_line(t, 33, 78, 39, 82, wd_d, 3)
	# Tán lá xanh phân tầng 3-4 tông
	_ellipse(t, 29, 35, 22, 18, Color("1d5e37"))
	_ellipse(t, 20, 38, 12, 11, Color("1d5e37"))
	_ellipse(t, 38, 38, 12, 11, Color("1d5e37"))
	_ellipse(t, 29, 29, 19, 15, Color("318549"))
	_ellipse(t, 22, 33, 10, 9, Color("318549"))
	_ellipse(t, 36, 33, 10, 9, Color("318549"))
	_ellipse(t, 26, 22, 13, 9, Color("56b360"))
	_ellipse(t, 23, 18, 7, 5, Color("84d97c"))
	_save_asset(_outline(t), "tree.png")


# --- 11. Tranh Minh Hoạ & Khung UI Pixel-Art (B5, B6, B7) --------------------

func _bake_ui_art() -> void:
	print("  -- Baking UI pixel-art frames & banners (B5, B6, B7) --")
	var wd_d := Color("3b2312")
	var wd_m := Color("6e4422")
	var wd_l := Color("9e6b3b")
	var gd_d := Color("8c6018")
	var gd_m := Color("d9a432")
	var gd_l := Color("ffd966")

	# 1. ui_minimap_frame.png (136x136) — B7: khung gỗ/đồng 4 góc nhấn, lòng trong 128x128 trong suốt
	var mf := _new_img(136, 136)
	# Viền ngoài 4px
	for i in 136:
		for t in 4:
			var col := OUT_LINE if t == 0 else (wd_l if t == 1 else (wd_m if t == 2 else wd_d))
			_pset(mf, i, t, col)
			_pset(mf, i, 135 - t, col)
			_pset(mf, t, i, col)
			_pset(mf, 135 - t, i, col)
	# 4 góc nẹp đồng vàng đinh tán (6x6)
	for corner in [Vector2i(0, 0), Vector2i(128, 0), Vector2i(0, 128), Vector2i(128, 128)]:
		_rect(mf, corner.x, corner.y, 8, 8, OUT_LINE)
		_rect(mf, corner.x + 1, corner.y + 1, 6, 6, gd_d)
		_rect(mf, corner.x + 2, corner.y + 2, 4, 4, gd_m)
		_rect(mf, corner.x + 2, corner.y + 2, 2, 2, gd_l)
	# Nẹp chữ thập nhỏ ở tâm 4 cạnh (kim chỉ hướng)
	_rect(mf, 64, 0, 8, 4, gd_m)
	_rect(mf, 66, 1, 4, 2, gd_l)
	_rect(mf, 64, 132, 8, 4, gd_m)
	_rect(mf, 0, 64, 4, 8, gd_m)
	_rect(mf, 132, 64, 4, 8, gd_m)
	_save_asset(mf, "ui_minimap_frame.png")

	# 2. ui_death_banner.png (520x240) — B5: Minh hoạ màn chết (đêm mưa, lửa tàn, bóng đêm)
	var db := _new_img(520, 240)
	# Bầu trời đêm phân tầng phẳng (không gradient mượt)
	_rect(db, 0, 0, 520, 55, Color("0b0f1c"))
	_rect(db, 0, 55, 520, 55, Color("12192c"))
	_rect(db, 0, 110, 520, 50, Color("19233b"))
	# Trăng khuyết mờ sau mây
	_ellipse(db, 420, 48, 22, 22, Color("c4d4e8"))
	_ellipse(db, 429, 44, 19, 19, Color("0b0f1c"))
	# Rừng cây tối phía sau
	for tx in range(12, 515, 36):
		var th := 48 + ((tx * 17) % 34)
		_poly_tri(db, Vector2(tx, 162 - th), Vector2(tx - 22, 166), Vector2(tx + 22, 166), Color("0d1421"))
	# Mặt đất ẩm ướt ban đêm
	_rect(db, 0, 160, 520, 80, Color("171f24"))
	_rect(db, 0, 178, 520, 62, Color("12181c"))
	# Đôi mắt đỏ của Bóng đêm rình trong rừng
	for ex in [78, 438]:
		_ellipse(db, ex, 138, 16, 16, Color("161224"))
		_rect(db, ex - 6, 136, 4, 3, Color("ff4d5a"))
		_rect(db, ex + 3, 136, 4, 3, Color("ff4d5a"))
	# Đống lửa trại đã tàn (vòng đá + củi đen + đốm than hồng + làn khói)
	for sx in [218, 238, 260, 282, 302]:
		_ellipse(db, sx, 204, 12, 7, Color("3c4352"))
		_ellipse(db, sx - 2, 202, 7, 4, Color("576073"))
	_line(db, 230, 200, 290, 190, Color("292324"), 7)
	_line(db, 232, 190, 288, 200, Color("362d2e"), 7)
	# Đốm than đỏ leo lét
	for ep in [Vector2(252, 196), Vector2(264, 193), Vector2(272, 197), Vector2(258, 198)]:
		_ellipse(db, ep.x, ep.y, 4, 3, Color("ff5a3c"))
		_rect(db, int(ep.x) - 1, int(ep.y) - 1, 2, 2, Color("ffd166"))
	# Khói tàn bay lên trời mưa
	for k in range(5):
		_ellipse(db, 260 + k * 7, 176 - k * 20, 9 + k * 3, 6 + k, Color(0.45, 0.50, 0.58, 0.45))
	# Rìu đá & ba lô bỏ lại bên cạnh
	_line(db, 162, 208, 196, 192, wd_m, 5)
	_rect(db, 186, 182, 16, 12, Color("7e8696"))
	_ellipse(db, 352, 196, 18, 13, Color("4a3222"))
	_ellipse(db, 348, 192, 12, 8, Color("6e4a32"))
	# Mưa xiên nhẹ toàn cảnh
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for _r in 65:
		var rx := rng.randi_range(6, 514)
		var ry := rng.randi_range(6, 224)
		_line(db, rx, ry, rx - 4, ry + 12, Color(0.55, 0.72, 0.92, 0.45), 1)
	# Viền khung mảnh
	for x in 520:
		_pset(db, x, 0, gd_d); _pset(db, x, 1, gd_d)
		_pset(db, x, 238, gd_d); _pset(db, x, 239, gd_d)
	for y in 240:
		_pset(db, 0, y, gd_d); _pset(db, 1, y, gd_d)
		_pset(db, 518, y, gd_d); _pset(db, 519, y, gd_d)
	_save_asset(db, "ui_death_banner.png")

	# 3. ui_win_banner.png (520x240) — B5: Minh hoạ màn thắng (bình minh, lửa hiệu cháy lớn, tàu tuần tra)
	var wb := _new_img(520, 240)
	# Bầu trời bình minh phân tầng pixel-art
	_rect(wb, 0, 0, 520, 38, Color("1d2b4f"))
	_rect(wb, 0, 38, 520, 36, Color("4a3b63"))
	_rect(wb, 0, 74, 520, 34, Color("a64b55"))
	_rect(wb, 0, 108, 520, 30, Color("e68545"))
	_rect(wb, 0, 138, 520, 18, Color("ffd166"))
	# Mặt trời mọc trên đường chân trời
	_ellipse(wb, 340, 152, 34, 34, Color("ffe58f"))
	_ellipse(wb, 340, 152, 24, 24, Color("fff9db"))
	# Biển bình minh & dải phản chiếu ánh nắng
	_rect(wb, 0, 152, 520, 88, Color("1d4e78"))
	_rect(wb, 0, 174, 520, 66, Color("163d61"))
	for wy in range(158, 234, 8):
		var span := 42 - (wy - 158) / 3
		_rect(wb, 340 - span, wy, span * 2, 3, Color("ffd166"))
		_rect(wb, 340 - span / 2, wy, span, 2, Color("fff6cc"))
	# Con tàu tuần tra tiến vào bờ (bên phải)
	_poly_tri(wb, Vector2(360, 156), Vector2(456, 156), Vector2(442, 174), Color("243042"))
	_poly_tri(wb, Vector2(360, 156), Vector2(372, 174), Vector2(442, 174), Color("243042"))
	_rect(wb, 386, 140, 42, 16, Color("dce4f0"))
	_rect(wb, 396, 130, 18, 10, Color("b8c4d6"))
	_line(wb, 405, 130, 405, 114, Color("243042"), 2)
	# Đèn tàu sáng ấm
	for lx in [392, 404, 416]:
		_rect(wb, lx, 145, 5, 5, Color("ffd954"))
	# Đèn pha chiếu về phía đảo
	_poly_tri(wb, Vector2(386, 146), Vector2(280, 165), Vector2(280, 178), Color(1.0, 0.92, 0.65, 0.25))
	# Bờ cát & mỏm đá đảo phía trái + Lửa tín hiệu cháy rực
	_poly_tri(wb, Vector2(0, 158), Vector2(205, 240), Vector2(0, 240), Color("365c3a"))
	_poly_tri(wb, Vector2(0, 182), Vector2(180, 240), Vector2(0, 240), Color("c49b5c"))
	# Giàn củi tín hiệu
	_poly_tri(wb, Vector2(82, 198), Vector2(150, 198), Vector2(138, 166), wd_m)
	_poly_tri(wb, Vector2(82, 198), Vector2(138, 166), Vector2(94, 166), wd_l)
	# Ngọn lửa tín hiệu bùng cao
	_poly_tri(wb, Vector2(116, 62), Vector2(86, 168), Vector2(146, 168), Color("e6392e"))
	_poly_tri(wb, Vector2(116, 86), Vector2(94, 168), Vector2(138, 168), Color("f58529"))
	_poly_tri(wb, Vector2(116, 114), Vector2(102, 168), Vector2(130, 168), Color("ffd954"))
	_ellipse(wb, 116, 158, 10, 12, Color("fff9d6"))
	# Viền khung vàng
	for x in 520:
		_pset(wb, x, 0, gd_m); _pset(wb, x, 1, gd_m)
		_pset(wb, x, 238, gd_m); _pset(wb, x, 239, gd_m)
	for y in 240:
		_pset(wb, 0, y, gd_m); _pset(wb, 1, y, gd_m)
		_pset(wb, 518, y, gd_m); _pset(wb, 519, y, gd_m)
	_save_asset(wb, "ui_win_banner.png")

	# 4. ui_world_map.png (560x400) — B6: Hải đồ 7 vùng đất pixel-art
	var wm := _new_img(560, 400)
	_rect(wm, 0, 0, 560, 400, Color("163652"))
	# Sóng biển pixel-art phân lớp
	for gy in range(16, 388, 28):
		for gx in range(18 + ((gy / 28) % 2) * 24, 540, 56):
			_line(wm, gx, gy, gx + 14, gy, Color("204d73"), 2)
			_line(wm, gx + 4, gy + 3, gx + 10, gy + 3, Color("2a618f"), 1)
	# Đường hải trình chấm vàng nối từ Làng Bồ Câu (280,200) tới 6 vùng
	var hub := Vector2(280, 200)
	var targets := [
		Vector2(108, 88),   # forest_map
		Vector2(280, 66),   # mine_map
		Vector2(452, 88),   # dino_map
		Vector2(474, 212),  # ruins_map
		Vector2(122, 314),  # mangrove_map
		Vector2(434, 318),  # ice_age_map
	]
	for dst in targets:
		for step in range(2, 18, 2):
			var p := hub.lerp(dst, float(step) / 18.0)
			_rect(wm, int(p.x) - 1, int(p.y) - 1, 3, 3, Color("e6c87a"))

	# Vẽ 7 hòn đảo đặc trưng sinh thái
	# 1) Làng Bồ Câu (tâm 280, 200)
	_ellipse(wm, 280, 200, 64, 46, Color("2c7a9e"))
	_ellipse(wm, 280, 200, 54, 38, Color("d9be7c"))
	_ellipse(wm, 280, 198, 46, 31, Color("5eb55e"))
	_rect(wm, 274, 186, 12, 18, Color("c4ccd9"))     # biểu tượng đài kỷ niệm
	_ellipse(wm, 304, 206, 9, 6, Color("3898cf"))    # hồ cá Koi

	# 2) Rừng Nguyên Sinh (108, 88)
	_ellipse(wm, 108, 88, 56, 40, Color("256e8f"))
	_ellipse(wm, 108, 88, 48, 32, Color("3c8f52"))
	for tp in [Vector2(88, 82), Vector2(106, 74), Vector2(124, 84), Vector2(98, 96), Vector2(118, 98)]:
		_ellipse(wm, tp.x, tp.y, 11, 9, Color("1f6b3a"))
		_ellipse(wm, tp.x - 1, tp.y - 2, 7, 5, Color("52b788"))

	# 3) Hầm Mỏ Đá Sắt (280, 66)
	_ellipse(wm, 280, 66, 52, 34, Color("256e8f"))
	_ellipse(wm, 280, 66, 44, 27, Color("6c7482"))
	_poly_tri(wm, Vector2(262, 72), Vector2(278, 44), Vector2(294, 72), Color("8d96a6"))
	_poly_tri(wm, Vector2(280, 74), Vector2(298, 50), Vector2(314, 74), Color("5a6270"))
	_ellipse(wm, 278, 66, 6, 4, Color("e08a4b"))

	# 4) Kỷ Khủng Long (452, 88)
	_ellipse(wm, 452, 88, 58, 40, Color("256e8f"))
	_ellipse(wm, 452, 88, 49, 32, Color("997036"))
	_ellipse(wm, 448, 86, 38, 23, Color("5e8f3c"))
	_poly_tri(wm, Vector2(442, 92), Vector2(460, 56), Vector2(478, 92), Color("6e3b28"))
	_ellipse(wm, 460, 56, 6, 4, Color("ff8529"))     # miệng núi lửa tiền sử

	# 5) Đảo Tàn Tích Cổ Đại (474, 212)
	_ellipse(wm, 474, 212, 52, 36, Color("2d9eb5"))
	_ellipse(wm, 474, 212, 43, 28, Color("ebd083"))
	_ellipse(wm, 474, 212, 16, 11, Color("3bf2c5"))
	_rect(wm, 454, 198, 6, 16, Color("b8c2cf"))      # cột đền cổ
	_rect(wm, 488, 198, 6, 16, Color("b8c2cf"))

	# 6) Rừng Ngập Mặn (122, 314)
	_ellipse(wm, 122, 314, 58, 40, Color("1f5d66"))
	_ellipse(wm, 122, 314, 49, 32, Color("2d6a4f"))
	_line(wm, 86, 310, 158, 320, Color("266e80"), 6) # rạch nước đan xen
	_line(wm, 118, 286, 128, 342, Color("266e80"), 5)
	for mp in [Vector2(98, 298), Vector2(142, 302), Vector2(102, 328), Vector2(144, 330)]:
		_ellipse(wm, mp.x, mp.y, 10, 8, Color("164234"))
		_ellipse(wm, mp.x, mp.y - 2, 6, 4, Color("40916c"))

	# 7) Kỷ Băng Hà (434, 318)
	_ellipse(wm, 434, 318, 58, 40, Color("2d7ea3"))
	_ellipse(wm, 434, 318, 49, 32, Color("cde8fa"))
	_ellipse(wm, 432, 315, 40, 24, Color("eef9ff"))
	_poly_tri(wm, Vector2(422, 322), Vector2(434, 292), Vector2(446, 322), Color("72c7f0"))
	_poly_tri(wm, Vector2(444, 324), Vector2(454, 302), Vector2(464, 324), Color("a8e2ff"))

	# La bàn cổ góc trái dưới
	_ellipse(wm, 42, 356, 20, 20, Color("10263b"))
	_ellipse(wm, 42, 356, 17, 17, Color("20405c"))
	_poly_tri(wm, Vector2(42, 338), Vector2(37, 356), Vector2(47, 356), Color("ff6b6b"))
	_poly_tri(wm, Vector2(42, 374), Vector2(37, 356), Vector2(47, 356), Color("dce4f0"))
	_poly_tri(wm, Vector2(24, 356), Vector2(42, 351), Vector2(42, 361), gd_m)
	_poly_tri(wm, Vector2(60, 356), Vector2(42, 351), Vector2(42, 361), gd_l)

	# Viền khung bản đồ
	for x in 560:
		_pset(wm, x, 0, gd_d); _pset(wm, x, 1, gd_m)
		_pset(wm, x, 398, gd_m); _pset(wm, x, 399, gd_d)
	for y in 400:
		_pset(wm, 0, y, gd_d); _pset(wm, 1, y, gd_m)
		_pset(wm, 558, y, gd_m); _pset(wm, 559, y, gd_d)
	_save_asset(wm, "ui_world_map.png")


func _bake_campfire_hd() -> void:
	# Lửa trại ngoài thế giới 64x60 sắc nét (thay thế sprite cũ bị khối pixel 4x4 thô)
	var img := _new_img(64, 60)
	# Lớp than nóng trung tâm dưới củi
	_ellipse(img, 32, 46, 17, 7, Color("3c241b"))
	_ellipse(img, 32, 46, 12, 4.5, Color("7a2c16"))
	_ellipse(img, 32, 46, 7, 2.5, Color("d95326"))

	# Vòng đá cuội phía sau (nửa trên elip)
	var back_stones := [
		Vector3(16, 43, 4.5), Vector3(23, 39, 4.5), Vector3(32, 38, 4.8),
		Vector3(41, 39, 4.5), Vector3(48, 43, 4.5)
	]
	for s in back_stones:
		_ellipse(img, s.x, s.y, s.z, s.z * 0.72, Color("5a606c"))
		_ellipse(img, s.x - 1, s.y - 1, s.z * 0.55, s.z * 0.42, Color("8d95a3"))

	# Thanh củi cháy xém bắt chéo ở đáy
	for i in range(-15, 16):
		var lx := 32 + i
		var ly1 := 45 + int(round(float(i) * 0.28))
		var ly2 := 45 - int(round(float(i) * 0.28))
		_rect(img, lx, ly1 - 2, 2, 5, Color("4f311b"))
		_rect(img, lx, ly1 - 2, 2, 2, Color("7c4f2b"))
		_rect(img, lx, ly2 - 2, 2, 5, Color("4a2d18"))
		_rect(img, lx, ly2 - 2, 2, 2, Color("734826"))
	# Đầu củi cháy đỏ gần tâm
	_ellipse(img, 32, 44, 6, 3, Color("c44720"))
	_ellipse(img, 32, 44, 3.5, 1.8, Color("ff9e36"))

	# Vòng đá cuội phía trước (nửa dưới elip, rõ khối sáng góc trên-trái)
	var front_stones := [
		Vector3(14, 48, 4.8), Vector3(21, 52, 5.0), Vector3(32, 54, 5.2),
		Vector3(43, 52, 5.0), Vector3(50, 48, 4.8)
	]
	for s in front_stones:
		_ellipse(img, s.x, s.y, s.z, s.z * 0.72, Color("525866"))
		_ellipse(img, s.x - 1, s.y - 1, s.z * 0.62, s.z * 0.44, Color("7f8796"))
		_ellipse(img, s.x - 1.5, s.y - 1.5, s.z * 0.30, s.z * 0.22, Color("b0b8c7"))

	# Ngọn lửa 4 tầng màu pixel sắc nét (đỏ cam -> cam -> vàng -> lõi trắng kem)
	# Tầng 1: đỏ cam ngoài cùng
	for y in range(10, 45):
		var t := float(45 - y) / 35.0
		var half_w := (1.0 - pow(t, 1.35)) * 14.5 + sin(float(y) * 0.45) * 1.6
		var cx := 32.0 + sin(float(y) * 0.24) * 2.2 * t
		for x in range(int(floor(cx - half_w)), int(ceil(cx + half_w)) + 1):
			_pset(img, x, y, Color("e84a27"))
	# Nhánh lửa phụ bên trái & phải
	for y in range(20, 42):
		var t := float(42 - y) / 22.0
		var hw := (1.0 - t) * 5.2
		for x in range(int(21.0 - hw), int(21.0 + hw) + 1):
			_pset(img, x, y, Color("e84a27"))
		for x in range(int(43.0 - hw), int(43.0 + hw) + 1):
			_pset(img, x, y, Color("e84a27"))

	# Tầng 2: cam sáng
	for y in range(16, 44):
		var t := float(44 - y) / 28.0
		var half_w := (1.0 - pow(t, 1.25)) * 10.5 + sin(float(y) * 0.5) * 1.1
		var cx := 32.0 + sin(float(y) * 0.26) * 1.5 * t
		for x in range(int(floor(cx - half_w)), int(ceil(cx + half_w)) + 1):
			_pset(img, x, y, Color("ff8c24"))

	# Tầng 3: vàng rực
	for y in range(23, 44):
		var t := float(44 - y) / 21.0
		var half_w := (1.0 - pow(t, 1.2)) * 7.0
		for x in range(int(floor(32.0 - half_w)), int(ceil(32.0 + half_w)) + 1):
			_pset(img, x, y, Color("ffd152"))

	# Tầng 4: lõi trắng kem nóng rực
	for y in range(32, 44):
		var t := float(44 - y) / 12.0
		var half_w := (1.0 - t) * 3.8
		for x in range(int(floor(32.0 - half_w)), int(ceil(32.0 + half_w)) + 1):
			_pset(img, x, y, Color("fff6c4"))

	# Viền 1px đậm cho toàn bộ lửa trại
	img = _outline(img, OUT_LINE)

	# Tàn lửa nhỏ bay phía trên (vẽ sau outline để nhẹ mắt)
	for sp in [Vector2i(25, 8), Vector2i(39, 6), Vector2i(31, 4), Vector2i(44, 14), Vector2i(19, 15)]:
		_rect(img, sp.x, sp.y, 2, 2, Color("ffd152"))
		_pset(img, sp.x, sp.y, Color("fff6c4"))

	_save_asset(img, "campfire.png")


# --- 12. Nhân vật Nhà Thám Hiểm Sinh Tồn Đa Sắc Độ (player.png 384x384) ------

func _draw_player_frame(facing: String, step_idx: int, char_id: String = "explorer", body_only: bool = false) -> Image:
	# Mỗi ô 64x64: tâm ngang x=32, đế giày chạm y=46..47 (khớp offset=(0,-14)), tay phải quanh (40,32)
	var f := _new_img(64, 64)
	# Bảng màu khóa cho player_recolor.gdshader (4 tông tóc, 4 tông áo, 3 tông quần)
	var h_sh := Color("002255")
	var h_md := Color("0047aa")
	var h_lt := Color("006be0")
	var h_sp := Color("3399ff")

	var s_sh := Color("145599")
	var s_md := Color("1c75fd")
	var s_lt := Color("4da0ff")
	var s_sp := Color("85c2ff")

	var p_sh := Color("2d1452")
	var p_md := Color("4d2689")
	var p_lt := Color("7342bf")

	# Chất liệu tự nhiên NHƯ THẬT (da có ửng má ấm, da thuộc 3 tông, lông thú, kim loại đồng/bạc)
	var sk_sh := Color("b87852")
	var sk_md := Color("e6aa82")
	var sk_lt := Color("f9ceaa")
	var cheek := Color("e38c76")
	var lt_d := Color("382113")
	var lt_m := Color("6e4326")
	var lt_l := Color("a36c40")
	var fur_d := Color("c7ccd6")
	var fur_l := Color("f5f7fa")
	var bone := Color("f2ebd9")
	var brass := Color("ffd166")
	var silver := Color("dce6f2")
	var eye_ink := Color("181425")
	var brow := Color("3b2518")

	# Chu kỳ bước đi 6 frame tự nhiên có nhịp nhún vai & vung tay cong
	var bob := 0
	var leg_l := 0
	var leg_r := 0
	var arm_l := 0
	var arm_r := 0
	if step_idx >= 0:
		var bobs := [0, -1, -1, 0, -1, 0]
		var ll := [0, -3, -1, 0, 2, 1]
		var lr := [0, 2, 1, 0, -3, -1]
		var al := [0, 2, 1, 0, -2, -1]
		var ar := [0, -2, -1, 0, 2, 1]
		bob = bobs[step_idx % 6]
		leg_l = ll[step_idx % 6]
		leg_r = lr[step_idx % 6]
		arm_l = al[step_idx % 6]
		arm_r = ar[step_idx % 6]

	var oy := bob

	if facing == "down":
		# --- CHÂN & GIÀY BỐT DA 3D (bỏ qua khi body_only để PlayerLimbs vẽ 60-FPS mượt) ---
		if not body_only:
			var ly_l := 35 + oy + mini(0, leg_l)
			var ly_r := 35 + oy + mini(0, leg_r)
			var lx_shift := 1 if (step_idx >= 0 and leg_l < 0) else 0
			var rx_shift := -1 if (step_idx >= 0 and leg_r < 0) else 0
			# Quần có nếp đầu gối & bóng trong đùi
			_rect(f, 27 + lx_shift, ly_l, 5, 8, p_md)
			_rect(f, 27 + lx_shift, ly_l + 1, 2, 6, p_lt)
			_rect(f, 31 + lx_shift, ly_l, 1, 8, p_sh)
			_rect(f, 28 + lx_shift, ly_l + 4, 2, 1, p_sh)
			# Giày bốt cổ cao (glacier có viền lông tuyết)
			_rect(f, 26 + lx_shift, ly_l + 7, 6, 5, lt_m)
			_rect(f, 27 + lx_shift, ly_l + 8, 3, 2, lt_l)
			_rect(f, 26 + lx_shift, ly_l + 11, 6, 1, lt_d)
			if char_id == "glacier":
				_rect(f, 26 + lx_shift, ly_l + 7, 6, 2, fur_l)

			_rect(f, 32 + rx_shift, ly_r, 5, 8, p_md)
			_rect(f, 33 + rx_shift, ly_r + 1, 2, 6, p_lt)
			_rect(f, 36 + rx_shift, ly_r, 1, 8, p_sh)
			_rect(f, 34 + rx_shift, ly_r + 4, 2, 1, p_sh)
			_rect(f, 32 + rx_shift, ly_r + 7, 6, 5, lt_m)
			_rect(f, 33 + rx_shift, ly_r + 8, 3, 2, lt_l)
			_rect(f, 32 + rx_shift, ly_r + 11, 6, 1, lt_d)
			if char_id == "glacier":
				_rect(f, 32 + rx_shift, ly_r + 7, 6, 2, fur_l)

		# --- THÂN ÁO PHÂN TẦNG THEO TỪNG LỚP NHÂN VẬT ---
		# Vai bo tròn tự nhiên (không vuông gạch)
		_rect(f, 26, 24 + oy, 12, 11, s_md)
		_rect(f, 27, 23 + oy, 10, 2, s_lt)
		_rect(f, 27, 24 + oy, 5, 8, s_lt)
		_rect(f, 28, 24 + oy, 3, 2, s_sp)
		_rect(f, 35, 24 + oy, 3, 10, s_sh)
		_rect(f, 26, 32 + oy, 12, 2, s_sh)
		# Vạt áo dài cho Học Giả & Chiến Binh Băng Giá
		if char_id == "scholar" or char_id == "glacier":
			_rect(f, 26, 35 + oy, 4, 3, s_md)
			_rect(f, 34, 35 + oy, 4, 3, s_sh)
		# Cổ áo & chi tiết đặc trưng
		_rect(f, 30, 23 + oy, 4, 2, sk_sh)
		_rect(f, 31, 23 + oy, 2, 1, sk_md)
		if char_id == "explorer":
			_line(f, 28, 24 + oy, 36, 32 + oy, lt_d, 1)
			_line(f, 29, 24 + oy, 36, 31 + oy, lt_m, 1)
			_pset(f, 34, 29 + oy, brass)
		elif char_id == "ranger":
			# Áo choàng ngắn khoác vai kiểm lâm
			_rect(f, 25, 23 + oy, 14, 4, s_sh)
			_rect(f, 26, 23 + oy, 12, 2, s_lt)
			_rect(f, 30, 25 + oy, 4, 2, brass)
		elif char_id == "hunter":
			# Giáp vai xương răng nanh & viền lông thú
			_rect(f, 25, 23 + oy, 5, 4, bone)
			_rect(f, 26, 23 + oy, 3, 2, Color.WHITE)
			_rect(f, 29, 24 + oy, 6, 2, fur_d)
			_line(f, 27, 25 + oy, 36, 33 + oy, lt_d, 1)
		elif char_id == "scholar":
			# Khuy áo đồng dọc thân & cổ áo trắng
			_rect(f, 29, 23 + oy, 2, 2, fur_l)
			_rect(f, 33, 23 + oy, 2, 2, fur_l)
			for by: int in [26, 29, 32]:
				_pset(f, 32, by + oy, brass)
		elif char_id == "glacier":
			# Cổ áo lông tuyết trắng dày ấm ôm vai
			_ellipse(f, 32, 24 + oy, 7.2, 2.5, fur_d)
			_ellipse(f, 32, 23 + oy, 6.4, 2.0, fur_l)
		elif char_id == "elder":
			# Áo choàng dài cổ truyền & dây đai vàng + gậy trúc bên phải
			_rect(f, 26, 35 + oy, 4, 4, s_md)
			_rect(f, 34, 35 + oy, 4, 4, s_sh)
			if not body_only:
				_line(f, 43, 12 + oy, 43, 46, lt_m, 2)
				_line(f, 43, 12 + oy, 43, 45, lt_l, 1)
				_rect(f, 41, 10 + oy, 4, 2, lt_d)
		elif char_id == "gunsmith":
			# Dây đeo đạn đồng chéo ngực đầy khí chất cao bồi
			_line(f, 27, 24 + oy, 36, 33 + oy, lt_d, 2)
			for bi: int in range(4):
				_pset(f, 28 + bi * 2, 25 + bi * 2 + oy, brass)
		elif char_id == "miner":
			# Áo gi-lê phản quang & móc đèn thợ mỏ
			_rect(f, 27, 25 + oy, 2, 8, brass)
			_rect(f, 35, 25 + oy, 2, 8, brass)
			_rect(f, 26, 29 + oy, 12, 1, fur_l)
		# Thắt lưng da + khóa đồng/bạc
		_rect(f, 26, 33 + oy, 12, 2, lt_d)
		_rect(f, 27, 33 + oy, 10, 1, lt_m)
		_rect(f, 30, 33 + oy, 4, 2, silver if char_id == "glacier" else brass)

		# --- HAI TAY VUNG TỰ NHIÊN (bỏ qua khi body_only để PlayerLimbs vẽ 2-khớp thật) ---
		if not body_only:
			var ay_l := 24 + oy + arm_l
			var ay_r := 24 + oy + arm_r
			_rect(f, 23, ay_l, 3, 6, s_lt)
			_rect(f, 25, ay_l + 1, 1, 5, s_sh)
			_rect(f, 23, ay_l + 6, 3, 4, sk_md)
			_rect(f, 23, ay_l + 6, 1, 3, sk_lt)
			_rect(f, 38, ay_r, 3, 6, s_md)
			_rect(f, 40, ay_r + 1, 1, 5, s_sh)
			_rect(f, 38, ay_r + 6, 3, 4, sk_md)
			_rect(f, 39, ay_r + 6, 1, 3, sk_lt)
			if char_id == "hunter":
				_rect(f, 23, ay_l + 5, 3, 2, lt_m)
				_rect(f, 38, ay_r + 5, 3, 2, lt_m)

		# --- ĐẦU, KHUÔN MẶT CÓ HỒN & MÁI TÓC 4 SẮC ĐỘ ---
		_rect(f, 24, 17 + oy, 2, 4, sk_sh)
		_rect(f, 38, 17 + oy, 2, 4, sk_sh)
		_ellipse(f, 32, 18 + oy, 6.2, 5.6, sk_md)
		_ellipse(f, 31, 17 + oy, 4.6, 4.0, sk_lt)
		_rect(f, 28, 22 + oy, 8, 2, sk_sh)
		# Ửng má ấm tự nhiên & sống mũi mềm
		_pset(f, 27, 19 + oy, cheek)
		_pset(f, 36, 19 + oy, cheek)
		_pset(f, 32, 19 + oy, sk_sh)
		# Chân mày & đôi mắt long lanh
		_rect(f, 28, 16 + oy, 3, 1, brow)
		_rect(f, 33, 16 + oy, 3, 1, brow)
		_rect(f, 28, 17 + oy, 2, 2, eye_ink)
		_pset(f, 28, 17 + oy, Color.WHITE)
		_rect(f, 34, 17 + oy, 2, 2, eye_ink)
		_pset(f, 34, 17 + oy, Color.WHITE)
		if char_id == "scholar":
			# Kính tròn gọng đồng có ánh phản chiếu trắng
			_rect(f, 27, 16 + oy, 4, 4, Color(0.85, 0.94, 1.0, 0.45))
			_rect(f, 33, 16 + oy, 4, 4, Color(0.85, 0.94, 1.0, 0.45))
			_pset(f, 31, 18 + oy, brass)
			_rect(f, 28, 17 + oy, 2, 2, eye_ink)
			_pset(f, 28, 17 + oy, Color.WHITE)
			_rect(f, 34, 17 + oy, 2, 2, eye_ink)
			_pset(f, 34, 17 + oy, Color.WHITE)
		_rect(f, 31, 21 + oy, 2, 1, Color("b56852"))

		# Mái tóc đặc trưng từng nhân vật
		_ellipse(f, 32, 12 + oy, 7.6, 4.8, h_md)
		_ellipse(f, 31, 11 + oy, 6.2, 3.6, h_lt)
		_ellipse(f, 30, 10 + oy, 3.8, 2.0, h_sp)
		_rect(f, 25, 14 + oy, 3, 3, h_sh)
		_rect(f, 36, 14 + oy, 3, 3, h_sh)
		_rect(f, 27, 14 + oy, 4, 2, h_md)
		_rect(f, 32, 13 + oy, 4, 2, h_lt)
		_pset(f, 31, 15 + oy, h_sh)
		if char_id == "ranger":
			# Tóc mai dài mềm hai bên má + chỏm đuôi ngựa sau đầu
			_rect(f, 25, 16 + oy, 2, 6, h_md)
			_rect(f, 37, 16 + oy, 2, 6, h_sh)
			_ellipse(f, 37, 11 + oy, 3.0, 2.2, h_lt)
		elif char_id == "hunter":
			# Băng trán da thú & chỏm tóc dựng năng động
			_rect(f, 25, 13 + oy, 14, 2, lt_m)
			_rect(f, 27, 13 + oy, 10, 1, lt_l)
			_pset(f, 32, 13 + oy, bone)
		elif char_id == "glacier":
			# Bím tóc chiến binh thả hai bên vai
			_rect(f, 25, 16 + oy, 2, 7, h_sh)
			_rect(f, 37, 16 + oy, 2, 7, h_sh)
			_pset(f, 25, 22 + oy, silver)
			_pset(f, 37, 22 + oy, silver)
		elif char_id == "elder":
			# Râu dài trắng bạc phủ ngực đầy uy nghiêm
			_ellipse(f, 32, 23 + oy, 4.8, 3.6, fur_l)
			_ellipse(f, 32, 25 + oy, 3.2, 2.8, fur_d)
			_ellipse(f, 32, 22 + oy, 3.8, 2.2, Color.WHITE)
		elif char_id == "gunsmith":
			# Mũ cao bồi vành rộng có dây đai đồng + râu mép bạc
			_rect(f, 27, 5 + oy, 10, 5, lt_m)
			_rect(f, 28, 6 + oy, 7, 3, lt_l)
			_rect(f, 27, 9 + oy, 10, 1, brass)
			_rect(f, 21, 10 + oy, 22, 2, lt_m)
			_rect(f, 22, 10 + oy, 20, 1, lt_l)
			_rect(f, 29, 20 + oy, 6, 1, fur_l)
		elif char_id == "miner":
			# Mũ bảo hộ thợ mỏ vàng bóng có đèn pin xanh ngọc phát sáng
			_ellipse(f, 32, 10 + oy, 7.6, 4.5, Color("d99a16"))
			_ellipse(f, 31, 9 + oy, 6.2, 3.2, Color("ffd166"))
			_rect(f, 23, 12 + oy, 18, 2, Color("b0730e"))
			_rect(f, 30, 8 + oy, 4, 3, Color("434b5c"))
			_rect(f, 31, 8 + oy, 2, 3, Color("80ffdb"))
			_pset(f, 31, 8 + oy, Color.WHITE)

	elif facing == "side":
		var stride_a := leg_r * 2
		var stride_b := leg_l * 2
		# Chân xa & tay xa tối hơn tạo chiều sâu 3D (bỏ qua khi body_only)
		if not body_only:
			_rect(f, 30 + stride_b, 35 + oy, 4, 8, p_sh)
			_rect(f, 30 + stride_b, 43 + oy, 6, 4, lt_d)
			_rect(f, 31 + arm_l * 2, 24 + oy, 3, 6, s_sh)
			_rect(f, 32 + arm_l * 2, 30 + oy, 3, 3, sk_sh)
			# Chân gần
			_rect(f, 30 + stride_a, 35 + oy, 5, 8, p_md)
			_rect(f, 31 + stride_a, 36 + oy, 2, 6, p_lt)
			_rect(f, 30 + stride_a, 42 + oy, 7, 5, lt_m)
			_rect(f, 32 + stride_a, 43 + oy, 4, 2, lt_l)
			_rect(f, 30 + stride_a, 46 + oy, 7, 1, lt_d)
			if char_id == "glacier":
				_rect(f, 30 + stride_a, 42 + oy, 6, 2, fur_l)

		# Phụ kiện sau lưng (ba lô / ống tên / cuộn sách)
		if char_id == "ranger":
			_line(f, 24, 22 + oy, 27, 32 + oy, lt_m, 3)
			_pset(f, 23, 20 + oy, fur_l)
			_pset(f, 25, 20 + oy, Color("d93848"))
		elif char_id == "scholar":
			_rect(f, 24, 25 + oy, 4, 8, lt_m)
			_rect(f, 24, 23 + oy, 5, 2, bone) # cuộn bản đồ cổ
		else:
			_rect(f, 24, 24 + oy, 4, 9, lt_m)
			_rect(f, 24, 24 + oy, 2, 4, lt_l)
			_rect(f, 24, 31 + oy, 4, 2, lt_d)

		_rect(f, 28, 23 + oy, 9, 12, s_md)
		_rect(f, 31, 23 + oy, 5, 9, s_lt)
		_rect(f, 32, 23 + oy, 3, 2, s_sp)
		_rect(f, 28, 24 + oy, 2, 10, s_sh)
		if char_id == "glacier":
			_ellipse(f, 32, 24 + oy, 5.5, 2.2, fur_l)
		elif char_id == "hunter":
			_rect(f, 29, 23 + oy, 5, 3, bone)
		_rect(f, 28, 33 + oy, 9, 2, lt_d)
		_rect(f, 33, 33 + oy, 3, 2, silver if char_id == "glacier" else brass)

		if not body_only:
			var ax := 31 + arm_r * 2
			_rect(f, ax, 24 + oy, 4, 6, s_lt)
			_rect(f, ax, 24 + oy, 1, 6, s_sh)
			_rect(f, ax + 1, 30 + oy, 3, 4, sk_md)
			_rect(f, ax + 2, 30 + oy, 1, 3, sk_lt)

		# Đầu nghiêng sang phải
		_ellipse(f, 33, 18 + oy, 5.8, 5.5, sk_md)
		_ellipse(f, 34, 17 + oy, 4.2, 4.0, sk_lt)
		_rect(f, 30, 22 + oy, 7, 2, sk_sh)
		_pset(f, 35, 19 + oy, cheek)
		_rect(f, 35, 16 + oy, 3, 1, brow)
		_rect(f, 36, 17 + oy, 2, 2, eye_ink)
		_pset(f, 36, 17 + oy, Color.WHITE)
		_pset(f, 39, 19 + oy, sk_lt)
		_ellipse(f, 31, 13 + oy, 7.2, 5.0, h_md)
		_ellipse(f, 32, 11 + oy, 5.8, 3.6, h_lt)
		_ellipse(f, 33, 10 + oy, 3.2, 1.8, h_sp)
		_rect(f, 25, 14 + oy, 5, 6, h_sh)
		_rect(f, 26, 14 + oy, 3, 4, h_md)
		_rect(f, 30, 17 + oy, 2, 3, sk_sh)
		if char_id == "ranger":
			# Đuôi ngựa tung nhẹ phía sau theo bước chạy
			var sw := -1 if (step_idx >= 0 and (step_idx % 2 == 1)) else 0
			_line(f, 25, 14 + oy, 20, 19 + oy + sw, h_md, 3)
			_line(f, 24, 14 + oy, 20, 18 + oy + sw, h_lt, 1)
		elif char_id == "hunter":
			_rect(f, 25, 13 + oy, 13, 2, lt_m)
			_line(f, 25, 14 + oy, 21, 17 + oy, lt_d, 2)
		elif char_id == "elder":
			_ellipse(f, 37, 23 + oy, 3.6, 4.0, fur_l)
			if not body_only:
				_line(f, 44, 12 + oy, 44, 46, lt_m, 2)
				_rect(f, 42, 10 + oy, 4, 2, lt_d)
		elif char_id == "gunsmith":
			_rect(f, 27, 5 + oy, 10, 5, lt_m)
			_rect(f, 27, 9 + oy, 10, 1, brass)
			_rect(f, 22, 10 + oy, 21, 2, lt_m)
			_rect(f, 35, 20 + oy, 4, 1, fur_l)
		elif char_id == "miner":
			_ellipse(f, 32, 10 + oy, 7.2, 4.4, Color("d99a16"))
			_ellipse(f, 33, 9 + oy, 5.6, 3.0, Color("ffd166"))
			_rect(f, 24, 12 + oy, 17, 2, Color("b0730e"))
			_rect(f, 37, 8 + oy, 3, 3, Color("80ffdb"))

	else:
		# Quay lưng (facing == "up")
		if not body_only:
			var ly_l := 35 + oy + mini(0, leg_l)
			var ly_r := 35 + oy + mini(0, leg_r)
			_rect(f, 27, ly_l, 5, 8, p_sh)
			_rect(f, 28, ly_l + 1, 3, 6, p_md)
			_rect(f, 26, ly_l + 8, 6, 4, lt_d)
			_rect(f, 27, ly_l + 8, 4, 2, lt_m)
			_rect(f, 32, ly_r, 5, 8, p_sh)
			_rect(f, 33, ly_r + 1, 3, 6, p_md)
			_rect(f, 32, ly_r + 8, 6, 4, lt_d)
			_rect(f, 33, ly_r + 8, 4, 2, lt_m)

		_rect(f, 26, 23 + oy, 12, 12, s_md)
		_rect(f, 27, 23 + oy, 10, 3, s_lt)
		_rect(f, 26, 32 + oy, 12, 3, s_sh)
		_rect(f, 26, 33 + oy, 12, 2, lt_d)
		if char_id == "ranger":
			_rect(f, 26, 24 + oy, 12, 5, s_sh)
			_line(f, 28, 22 + oy, 35, 31 + oy, lt_m, 3)
			_pset(f, 27, 20 + oy, fur_l)
			_pset(f, 29, 20 + oy, Color("d93848"))
		elif char_id == "glacier":
			_ellipse(f, 32, 24 + oy, 7.2, 2.5, fur_l)
			_rect(f, 28, 26 + oy, 8, 7, lt_m)
		else:
			_rect(f, 28, 24 + oy, 8, 9, lt_m)
			_rect(f, 29, 24 + oy, 6, 3, lt_l)
			_rect(f, 28, 31 + oy, 8, 2, lt_d)
			_rect(f, 31, 27 + oy, 2, 2, brass)
			if char_id == "scholar":
				_rect(f, 27, 23 + oy, 10, 2, bone)

		if not body_only:
			var ay_l := 24 + oy + arm_l
			var ay_r := 24 + oy + arm_r
			_rect(f, 23, ay_l, 3, 6, s_md)
			_rect(f, 23, ay_l + 6, 3, 4, sk_sh)
			_rect(f, 38, ay_r, 3, 6, s_sh)
			_rect(f, 38, ay_r + 6, 3, 4, sk_sh)

		_rect(f, 24, 17 + oy, 2, 4, sk_sh)
		_rect(f, 38, 17 + oy, 2, 4, sk_sh)
		_ellipse(f, 32, 16 + oy, 7.2, 6.8, h_md)
		_ellipse(f, 31, 13 + oy, 6.0, 4.2, h_lt)
		_ellipse(f, 30, 11 + oy, 3.6, 2.0, h_sp)
		_rect(f, 26, 19 + oy, 12, 4, h_sh)
		_rect(f, 29, 22 + oy, 6, 2, sk_sh)
		if char_id == "ranger":
			_ellipse(f, 32, 21 + oy, 2.5, 4.0, h_md)
			_pset(f, 32, 18 + oy, brass)
		elif char_id == "elder":
			if not body_only:
				_line(f, 43, 12 + oy, 43, 46, lt_m, 2)
				_rect(f, 41, 10 + oy, 4, 2, lt_d)
		elif char_id == "gunsmith":
			_rect(f, 27, 5 + oy, 10, 5, lt_m)
			_rect(f, 27, 9 + oy, 10, 1, brass)
			_rect(f, 21, 10 + oy, 22, 2, lt_m)
		elif char_id == "miner":
			_ellipse(f, 32, 10 + oy, 7.6, 4.5, Color("d99a16"))
			_ellipse(f, 31, 9 + oy, 6.2, 3.2, Color("ffd166"))
			_rect(f, 23, 12 + oy, 18, 2, Color("b0730e"))

	return _outline(f, OUT_LINE)


func _bake_player_sheet() -> void:
	print("  -- Baking 8 NHU THAT playable character sheets (384x384 each) --")
	var char_files := {
		"explorer": "player.png",
		"ranger": "player_ranger.png",
		"hunter": "player_hunter.png",
		"scholar": "player_scholar.png",
		"glacier": "player_glacier.png",
		"elder": "player_elder.png",
		"gunsmith": "player_gunsmith.png",
		"miner": "player_miner.png",
	}
	for cid: String in char_files.keys():
		var sheet := _new_img(384, 384)
		# Col 0: idle đủ tay chân (dùng cho Menu chính, Chọn nhân vật & SunShadow)
		sheet.blit_rect(_draw_player_frame("down", -1, cid, false), Rect2i(0, 0, 64, 64), Vector2i(0, 0))
		sheet.blit_rect(_draw_player_frame("side", -1, cid, false), Rect2i(0, 0, 64, 64), Vector2i(0, 64))
		sheet.blit_rect(_draw_player_frame("up", -1, cid, false), Rect2i(0, 0, 64, 64), Vector2i(0, 128))
		# Col 1 (frames 1, 7, 13): thân + đầu + mũ/râu/ba lô (không tay chân) để PlayerLimbs vẽ tay chân 2 khớp mượt 60-FPS!
		sheet.blit_rect(_draw_player_frame("down", -1, cid, true), Rect2i(0, 0, 64, 64), Vector2i(64, 0))
		sheet.blit_rect(_draw_player_frame("side", -1, cid, true), Rect2i(0, 0, 64, 64), Vector2i(64, 64))
		sheet.blit_rect(_draw_player_frame("up", -1, cid, true), Rect2i(0, 0, 64, 64), Vector2i(64, 128))
		for c: int in range(6):
			sheet.blit_rect(_draw_player_frame("down", c, cid, false), Rect2i(0, 0, 64, 64), Vector2i(c * 64, 192))
			sheet.blit_rect(_draw_player_frame("side", c, cid, false), Rect2i(0, 0, 64, 64), Vector2i(c * 64, 256))
			sheet.blit_rect(_draw_player_frame("up", c, cid, false), Rect2i(0, 0, 64, 64), Vector2i(c * 64, 320))
		_save_asset(sheet, String(char_files[cid]))


# --- 13. Cây cối, Bụi cây & Nông sản Tán Lá Phân Tầng Hữu Cơ -----------------

func _draw_bark_trunk(img: Image, cx: int, y_top: int, y_bot: int, hw_top: float, hw_bot: float,
		c_deep: Color, c_dark: Color, c_mid: Color, c_lit: Color, mossy: bool = true) -> void:
	var h := maxi(1, y_bot - y_top)
	for y in range(y_top, y_bot + 1):
		var t := float(y - y_top) / float(h)
		var curve := int(round(sin(t * 2.4) * 1.4))
		var hw := lerpf(hw_top, hw_bot, t * t * 0.7 + t * 0.3)
		var x0 := int(round(float(cx + curve) - hw))
		var x1 := int(round(float(cx + curve) + hw))
		for x in range(x0, x1 + 1):
			var u := float(x - x0) / maxf(1.0, float(x1 - x0))
			var ridge := ((x * 3 + y / 4) % 5 == 0)
			var col := c_mid
			if u < 0.24:
				col = c_lit
			elif u > 0.76:
				col = c_deep
			elif u > 0.56 or ridge:
				col = c_dark
			if mossy and t > 0.78 and ((x + y) % 3 == 0) and u < 0.55:
				col = Color("3b7a42") if u < 0.35 else Color("285930")
			_pset(img, x, y, col)
	# Rễ xoè bám đất
	_line(img, cx - int(hw_bot) + 1, y_bot - 4, cx - int(hw_bot) - 6, y_bot + 2, c_dark, 3)
	_line(img, cx - int(hw_bot) + 1, y_bot - 5, cx - int(hw_bot) - 5, y_bot + 1, c_lit, 1)
	_line(img, cx + int(hw_bot) - 1, y_bot - 4, cx + int(hw_bot) + 6, y_bot + 2, c_deep, 3)
	_line(img, cx + int(hw_bot) - 1, y_bot - 5, cx + int(hw_bot) + 4, y_bot + 1, c_dark, 1)
	# Chạc cành nhỏ nâng tán lá
	_line(img, cx - 2, y_top + 6, cx - 9, y_top - 4, c_dark, 3)
	_line(img, cx + 2, y_top + 5, cx + 9, y_top - 4, c_deep, 3)
	# Mắt gỗ nhỏ tự nhiên trên thân
	_ellipse(img, cx + 1, y_top + int(h * 0.45), 1.6, 2.2, c_deep)


func _draw_leaf_bough(img: Image, cx: float, cy: float, rx: float, ry: float,
		c_deep: Color, c_dark: Color, c_mid: Color, c_lit: Color, c_spec: Color, seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	# 1. Nền bóng râm sâu dưới vòm cành
	var tufts := int(clampf((rx * ry) * 0.22, 12.0, 44.0))
	for i in tufts:
		var ang := rng.randf() * TAU
		var rad := sqrt(rng.randf())
		var px := cx + cos(ang) * rx * rad
		var py := cy + sin(ang) * ry * rad
		var tr := rng.randf_range(2.6, 4.6)
		_ellipse(img, px, py + 2.0, tr, tr * 0.82, c_deep)
	# 2. Khóm lá xanh râm & xanh trung phân tầng răng cưa
	for i in tufts + 6:
		var ang := rng.randf() * TAU
		var rad := sqrt(rng.randf()) * 0.96
		var px := cx + cos(ang) * rx * rad
		var py := cy + sin(ang) * ry * rad
		var tr := rng.randf_range(2.4, 4.2)
		var light_bias := (cx - px) / maxf(1.0, rx) * 0.35 + (cy - py) / maxf(1.0, ry) * 0.65
		var col := c_dark if light_bias < -0.15 else (c_mid if light_bias < 0.32 else c_lit)
		_ellipse(img, px, py, tr, tr * 0.82, col)
	# 3. Cụm chóp lá đón nắng góc trên-trái
	for i in maxi(5, tufts / 3):
		var px := cx - rx * rng.randf_range(-0.25, 0.65)
		var py := cy - ry * rng.randf_range(0.10, 0.78)
		var tr := rng.randf_range(1.8, 3.1)
		_ellipse(img, px, py, tr, tr * 0.75, c_lit)
		if rng.randf() < 0.55:
			_pset(img, int(px) - 1, int(py) - 1, c_spec)
			_pset(img, int(px), int(py) - 1, c_spec)


func _make_realistic_oak(with_apples: bool, ripe: bool, seed_base: int) -> Image:
	var im := _new_img(68, 86)
	_draw_bark_trunk(im, 34, 48, 79, 5.2, 7.2, Color("382112"), Color("59371e"), Color("7d502d"), Color("a36d41"), true)
	var c_dp := Color("143d24")
	var c_dk := Color("24663b")
	var c_md := Color("3c9452")
	var c_lt := Color("68c76b")
	var c_sp := Color("a3eb96")
	# 6 vòm cành xếp lớp từ dưới lên trên tạo hình dáng cổ thụ tự nhiên
	_draw_leaf_bough(im, 19, 41, 13, 10, c_dp, c_dk, c_md, c_lt, c_sp, seed_base + 1)
	_draw_leaf_bough(im, 49, 41, 13, 10, c_dp, c_dk, c_md, c_lt, c_sp, seed_base + 2)
	_draw_leaf_bough(im, 34, 43, 15, 11, c_dp, c_dk, c_md, c_lt, c_sp, seed_base + 3)
	_draw_leaf_bough(im, 22, 28, 14, 11, c_dp, c_dk, c_md, c_lt, c_sp, seed_base + 4)
	_draw_leaf_bough(im, 46, 29, 14, 11, c_dp, c_dk, c_md, c_lt, c_sp, seed_base + 5)
	_draw_leaf_bough(im, 34, 21, 15, 12, c_dp, c_dk, c_md, c_lt, c_sp, seed_base + 6)
	if with_apples and ripe:
		for ap in [Vector2(19, 34), Vector2(33, 25), Vector2(47, 34), Vector2(26, 43), Vector2(42, 42), Vector2(38, 17)]:
			_ellipse(im, ap.x, ap.y + 1, 3.0, 2.8, Color("7a1622"))
			_ellipse(im, ap.x, ap.y, 2.8, 2.8, Color("d93240"))
			_pset(im, int(ap.x) - 1, int(ap.y) - 1, Color("ff9ea6"))
			_pset(im, int(ap.x), int(ap.y) - 3, Color("3c2415"))
			_pset(im, int(ap.x) + 1, int(ap.y) - 3, c_lt)
	return _outline(im)


func _bake_realistic_flora() -> void:
	print("  -- Baking realistic layered foliage trees, bushes, crops & rocks --")
	var c_dp := Color("143d24")
	var c_dk := Color("24663b")
	var c_md := Color("3c9452")
	var c_lt := Color("68c76b")
	var c_sp := Color("a3eb96")

	# 1. tree.png (58x86) — cây rừng tầm trung với vỏ sần rêu bám & 5 vòm lá răng cưa
	var t := _new_img(58, 86)
	_draw_bark_trunk(t, 29, 49, 80, 4.2, 5.8, Color("382112"), Color("59371e"), Color("7d502d"), Color("a36d41"), true)
	_draw_leaf_bough(t, 18, 40, 11, 9, c_dp, c_dk, c_md, c_lt, c_sp, 101)
	_draw_leaf_bough(t, 40, 40, 11, 9, c_dp, c_dk, c_md, c_lt, c_sp, 102)
	_draw_leaf_bough(t, 29, 42, 13, 10, c_dp, c_dk, c_md, c_lt, c_sp, 103)
	_draw_leaf_bough(t, 22, 27, 12, 10, c_dp, c_dk, c_md, c_lt, c_sp, 104)
	_draw_leaf_bough(t, 36, 28, 12, 10, c_dp, c_dk, c_md, c_lt, c_sp, 105)
	_draw_leaf_bough(t, 29, 19, 12, 10, c_dp, c_dk, c_md, c_lt, c_sp, 106)
	_save_asset(_outline(t), "tree.png")

	# 2. stump.png (48x32) — gốc cây có vòng gỗ đồng tâm, rễ rêu & chồi non
	var st := _new_img(48, 32)
	_draw_bark_trunk(st, 24, 13, 27, 6.5, 8.8, Color("382112"), Color("59371e"), Color("7d502d"), Color("a36d41"), true)
	_ellipse(st, 24, 12, 7.6, 3.8, Color("8c5d38"))
	_ellipse(st, 24, 12, 6.4, 3.0, Color("e3be8a"))
	_ellipse(st, 24, 12, 4.2, 2.0, Color("c4965e"))
	_ellipse(st, 24, 12, 2.0, 1.0, Color("e3be8a"))
	# Chồi lá non mọc cạnh gốc cây
	_line(st, 33, 24, 36, 17, c_dk, 1)
	_ellipse(st, 37, 16, 2.2, 1.4, c_lt)
	_ellipse(st, 34, 18, 2.0, 1.2, c_md)
	_save_asset(_outline(st), "stump.png")

	# 3. oak_tree / apple_tree / apple_tree_picked (68x86)
	_save_asset(_make_realistic_oak(false, false, 200), "oak_tree.png")
	_save_asset(_make_realistic_oak(true, true, 220), "apple_tree.png")
	_save_asset(_make_realistic_oak(true, false, 220), "apple_tree_picked.png")

	# 4. palm_tree.png (72x90) — thân đốt dừa cong + 7 tàu lá xẻ lá chét mảnh
	var palm := _new_img(72, 90)
	for i in range(50):
		var u := float(i) / 49.0
		var px := int(round(33.0 + sin(u * 1.55) * 8.0))
		var py := 83 - i
		var hw := int(round(lerpf(5.2, 2.8, u)))
		var is_ring := (i % 4 == 0)
		for x in range(px - hw, px + hw + 1):
			var side := float(x - (px - hw)) / maxf(1.0, float(hw * 2))
			var col := Color("59381e") if (is_ring or side > 0.72) else (Color("b88656") if side < 0.30 else Color("8f6038"))
			_pset(palm, x, py, col)
	var ptop := Vector2(40, 32)
	for ang in [-2.75, -2.15, -1.45, -0.75, -0.15, 0.42, 2.85]:
		var prev := ptop
		for s in range(1, 27):
			var ft := float(s) / 26.0
			var cur := Vector2(ptop.x + cos(ang) * s * 1.12, ptop.y + sin(ang) * s * 0.72 + ft * ft * 11.0)
			_line(palm, int(prev.x), int(prev.y), int(cur.x), int(cur.y), Color("286b36") if ft > 0.55 else Color("49a653"), 2)
			# Lá chét mảnh rủ xuống dọc tàu lá dừa
			if s >= 4 and s % 2 == 0:
				var len_l := lerpf(6.5, 2.2, ft)
				_line(palm, int(cur.x), int(cur.y), int(cur.x + cos(ang) * 1.5), int(cur.y + len_l), Color("1e572c") if ft > 0.5 else Color("3b8c47"), 1)
				if ft < 0.55:
					_pset(palm, int(cur.x), int(cur.y) - 1, Color("7bd67a"))
			prev = cur
	for cc in [Vector2(37, 36), Vector2(43, 36), Vector2(40, 39)]:
		_ellipse(palm, cc.x, cc.y, 3.0, 3.0, Color("543218"))
		_ellipse(palm, cc.x - 0.6, cc.y - 0.6, 2.0, 2.0, Color("8a5832"))
		_pset(palm, int(cc.x) - 1, int(cc.y) - 1, Color("b88456"))
	_save_asset(_outline(palm), "palm_tree.png")

	# 5. giant_fern.png (74x92) & fern_bush.png (56x46) — dương xỉ tiền sử xẻ lông chim
	var gf := _new_img(74, 92)
	_draw_bark_trunk(gf, 37, 36, 85, 3.8, 6.2, Color("331f14"), Color("523320"), Color("6e4830"), Color("8f6242"), true)
	var fcrown := Vector2(37, 35)
	for ang in [-2.85, -2.30, -1.80, -1.30, -0.80, -0.30, 0.20, 2.95]:
		var prev := fcrown
		for s in range(1, 28):
			var ft := float(s) / 27.0
			var cur := Vector2(fcrown.x + cos(ang) * s * 1.15, fcrown.y + sin(ang) * s * 0.72 + ft * ft * 11.0)
			_line(gf, int(prev.x), int(prev.y), int(cur.x), int(cur.y), Color("1f5c35"), 2)
			if s >= 3 and s % 2 == 0:
				var perp := Vector2(-sin(ang), cos(ang)) * lerpf(5.5, 1.5, ft)
				var lc := Color("2d7d47") if ft > 0.6 else (Color("48b562") if s % 4 == 0 else Color("74de7e"))
				_line(gf, int(cur.x - perp.x), int(cur.y - perp.y), int(cur.x + perp.x), int(cur.y + perp.y), lc, 1)
			prev = cur
	_ellipse(gf, 35, 33, 2.8, 2.8, Color("84e386"))
	_ellipse(gf, 40, 34, 2.4, 2.4, Color("56bd66"))
	_save_asset(_outline(gf), "giant_fern.png")

	var fb := _new_img(56, 46)
	for ang in [-2.6, -2.0, -1.45, -0.95, -0.45]:
		var prev := Vector2(28, 39)
		for s in range(1, 20):
			var ft := float(s) / 19.0
			var cur := Vector2(28.0 + cos(ang) * s * 1.1, 39.0 + sin(ang) * s * 1.05 + ft * ft * 5.0)
			_line(fb, int(prev.x), int(prev.y), int(cur.x), int(cur.y), Color("1d5934"), 2)
			if s >= 3 and s % 2 == 0:
				var perp := Vector2(-sin(ang), cos(ang)) * lerpf(4.2, 1.2, ft)
				_line(fb, int(cur.x - perp.x), int(cur.y - perp.y), int(cur.x + perp.x), int(cur.y + perp.y), Color("46ad5d") if ft > 0.4 else Color("7be082"), 1)
			prev = cur
	_line(fb, 28, 39, 28, 25, Color("56bd66"), 2)
	_ellipse(fb, 30, 24, 2.8, 2.8, Color("9ef09b"))
	_save_asset(_outline(fb), "fern_bush.png")

	# 6. mangrove_tree.png (68x88) — rễ chống đước & tán lá đước phân tầng dày
	var mt := _new_img(68, 88)
	_ellipse(mt, 34, 80, 25.0, 5.0, Color("244f52"))
	_ellipse(mt, 34, 79, 20.0, 3.2, Color("3c7a7d"))
	var rd := Color("422816"); var rm := Color("6e4527"); var rl := Color("94623c")
	for rseg in [[31,56,13,78],[33,58,22,81],[35,58,46,81],[37,56,55,78],[34,59,34,82],[25,66,18,80],[43,66,50,80]]:
		_line(mt, rseg[0], rseg[1], rseg[2], rseg[3], rd, 4)
		_line(mt, rseg[0], rseg[1], rseg[2], rseg[3] - 1, rm, 2)
		_line(mt, rseg[0] - 1, rseg[1], rseg[2] - 1, rseg[3] - 2, rl, 1)
	_draw_bark_trunk(mt, 34, 37, 60, 4.0, 5.0, Color("362011"), rd, rm, rl, true)
	_draw_leaf_bough(mt, 19, 31, 13, 10, Color("103328"), Color("1c523d"), Color("2f7a58"), Color("4fa374"), Color("7dd199"), 301)
	_draw_leaf_bough(mt, 49, 31, 13, 10, Color("103328"), Color("1c523d"), Color("2f7a58"), Color("4fa374"), Color("7dd199"), 302)
	_draw_leaf_bough(mt, 34, 24, 20, 14, Color("103328"), Color("1c523d"), Color("2f7a58"), Color("4fa374"), Color("7dd199"), 303)
	_line(mt, 16, 40, 15, 55, rd, 1)
	_line(mt, 52, 39, 53, 54, rd, 1)
	_save_asset(_outline(mt), "mangrove_tree.png")

	# 7. snow_pine.png (64x86) — thông tuyết 4 tầng nhánh kim sắc + tuyết đọng uốn lượn
	var sp := _new_img(64, 86)
	_draw_bark_trunk(sp, 32, 58, 80, 3.8, 5.2, Color("2e1d13"), Color("4a3222"), Color("6e4c36"), Color("8f684e"), false)
	_ellipse(sp, 32, 81, 15.0, 4.0, Color("c4e3f7"))
	_ellipse(sp, 31, 80, 11.0, 2.6, Color("f0f9ff"))
	var tiers := [[67, 45, 22], [50, 30, 18], [34, 17, 13], [21, 7, 8]]
	for ti in tiers.size():
		var yb: int = tiers[ti][0]; var yt: int = tiers[ti][1]; var max_hw: int = tiers[ti][2]
		for y in range(yt, yb + 1):
			var u := float(y - yt) / maxf(1.0, float(yb - yt))
			var jag := ((y * 5 + ti * 3) % 4) - 1
			var hw := maxi(1, int(round(u * float(max_hw))) + (jag if u > 0.3 else 0))
			for x in range(32 - hw, 32 + hw + 1):
				var side := float(x - (32 - hw)) / maxf(1.0, float(hw * 2))
				var col := Color("12323b") if (u > 0.72 or side > 0.70) else (Color("2b6d78") if side < 0.38 else Color("1d4f59"))
				_pset(sp, x, y, col)
		# Mảng tuyết đọng uốn lượn trên vai cành thông
		var sw_hw := int(float(max_hw) * 0.78)
		for sx in range(32 - sw_hw, 32 + sw_hw + 1):
			var du := absf(float(sx - 32)) / maxf(1.0, float(sw_hw))
			var sy := yt + int(du * float(yb - yt) * 0.48) + int(sin(float(sx) * 0.6) * 1.4)
			_rect(sp, sx, sy, 1, 4, Color("b4d8f0"))
			_rect(sp, sx, sy - 1, 1, 3, Color("f5fbff"))
	_save_asset(_outline(sp), "snow_pine.png")

	# 8. berry_bush.png (54x46) — bụi lá răng cưa thật (xoá hình vòm trơn cũ) + chùm quả mọng
	var bush := _new_img(54, 46)
	_line(bush, 22, 38, 17, 29, Color("4a2e19"), 2)
	_line(bush, 31, 38, 36, 29, Color("4a2e19"), 2)
	_draw_leaf_bough(bush, 17, 29, 11, 9, c_dp, c_dk, c_md, c_lt, c_sp, 401)
	_draw_leaf_bough(bush, 37, 29, 11, 9, c_dp, c_dk, c_md, c_lt, c_sp, 402)
	_draw_leaf_bough(bush, 27, 23, 14, 11, c_dp, c_dk, c_md, c_lt, c_sp, 403)
	for bp in [Vector2(15, 27), Vector2(18, 30), Vector2(26, 20), Vector2(29, 23), Vector2(36, 27), Vector2(33, 31), Vector2(22, 32)]:
		_ellipse(bush, bp.x, bp.y + 0.6, 2.5, 2.5, Color("7a1424"))
		_ellipse(bush, bp.x, bp.y, 2.3, 2.3, Color("e02f46"))
		_pset(bush, int(bp.x) - 1, int(bp.y) - 1, Color("ffb3bc"))
	_save_asset(_outline(bush), "berry_bush.png")

	# 9. wildflower_bush.png (46x44) — khóm lá + nhiều cánh hoa hướng dương/hoa dại sắc nét
	var flw := _new_img(46, 44)
	_draw_leaf_bough(flw, 23, 33, 14, 7, c_dp, c_dk, c_md, c_lt, c_sp, 410)
	for fp: Vector2 in [Vector2(14, 20), Vector2(31, 17), Vector2(23, 26)]:
		_line(flw, int(fp.x), int(fp.y) + 2, int(fp.x), 35, c_dk, 2)
		for a_i in 8:
			var ang := float(a_i) * (TAU / 8.0)
			var px: float = fp.x + cos(ang) * 4.5
			var py: float = fp.y + sin(ang) * 4.5
			_ellipse(flw, px, py, 2.2, 2.2, Color("f59e0b") if a_i % 2 == 0 else Color("ffd166"))
		_ellipse(flw, fp.x, fp.y, 2.8, 2.8, Color("6b3818"))
		_pset(flw, int(fp.x) - 1, int(fp.y) - 1, Color("a66332"))
	_save_asset(_outline(flw), "wildflower_bush.png")

	# 10. mushroom_patch.png (42x38) — nấm rừng có mang nấm, bóng thân & thảm rêu
	var mush := _new_img(42, 38)
	_draw_leaf_bough(mush, 21, 32, 13, 4, Color("1d4a29"), Color("2f703d"), Color("499952"), Color("74c76e"), Color("9ef09b"), 420)
	# Nấm lớn đỏ chấm trắng
	_rect(mush, 15, 20, 6, 12, Color("d4c7b4"))
	_rect(mush, 16, 20, 3, 11, Color("f5efe4"))
	_rect(mush, 15, 20, 6, 2, Color("a69682")) # bóng dưới mũ nấm
	_ellipse(mush, 18, 17, 10.5, 6.2, Color("9e1c24"))
	_ellipse(mush, 17, 15, 9.2, 5.2, Color("d9363e"))
	_ellipse(mush, 16, 13, 5.5, 3.0, Color("f25c54"))
	for sp_pt in [Vector2(12, 16), Vector2(18, 13), Vector2(23, 16), Vector2(15, 18)]:
		_ellipse(mush, sp_pt.x, sp_pt.y, 1.7, 1.3, Color("fff8f0"))
	# Nấm nâu cam nhỏ bên cạnh
	_rect(mush, 28, 24, 4, 8, Color("d4c7b4"))
	_rect(mush, 29, 24, 2, 7, Color("f2eadc"))
	_ellipse(mush, 30, 22, 6.5, 4.2, Color("a64b17"))
	_ellipse(mush, 29, 21, 5.5, 3.2, Color("e07a38"))
	_pset(mush, 28, 20, Color("ffd2a6"))
	_save_asset(_outline(mush), "mushroom_patch.png")

	# 11. crop_sprout.png (48x44) & crop_ripe.png (52x56) — cây nông sản thật (hết dáng quả cầu xanh!)
	var cs := _new_img(48, 44)
	for cx in [12, 24, 36]:
		var cy := 38 if cx == 24 else 35
		_ellipse(cs, cx, cy + 1, 5.0, 2.2, Color("54351e"))
		_line(cs, cx, cy, cx, cy - 14, c_dk, 2)
		_line(cs, cx, cy - 8, cx - 7, cy - 16, c_md, 3)
		_line(cs, cx, cy - 9, cx - 7, cy - 16, c_lt, 1)
		_line(cs, cx, cy - 7, cx + 7, cy - 14, c_md, 3)
		_line(cs, cx, cy - 8, cx + 7, cy - 14, c_sp, 1)
		_ellipse(cs, cx, cy - 16, 2.2, 3.0, c_lt)
	_save_asset(_outline(cs), "crop_sprout.png")

	var cr := _new_img(52, 56)
	# Chùm củ mì / nông sản chín vàng nâu mập mạp lộ rõ trên mặt luống
	for tb in [[17, 45, 7, 4.2], [35, 45, 7, 4.2], [26, 47, 9, 4.8]]:
		_ellipse(cr, tb[0], tb[1] + 1, tb[2], tb[3], Color("754822"))
		_ellipse(cr, tb[0], tb[1], tb[2] - 1, tb[3] - 0.8, Color("c48a47"))
		_ellipse(cr, tb[0] - 1.5, tb[1] - 1, tb[2] * 0.55, tb[3] * 0.45, Color("f0c97d"))
	# 3 thân nhánh vươn lên + tán lá chân vịt xòe rộng sum suê
	for stem in [[20, 43, 14, 24], [26, 44, 26, 18], [32, 43, 38, 24]]:
		_line(cr, stem[0], stem[1], stem[2], stem[3], Color("286b36"), 3)
		_line(cr, stem[0], stem[1], stem[2], stem[3], Color("4ca657"), 1)
	# Các phiến lá dài toả tự nhiên (không phải hình cầu)
	for fan in [
		[15, 27, -2.5], [17, 23, -1.9], [22, 20, -1.4], [26, 17, -1.55],
		[30, 20, -1.1], [35, 23, -0.7], [37, 27, -0.4], [26, 26, -2.2], [26, 26, -0.9]
	]:
		var fx: float = fan[0]; var fy: float = fan[1]; var fa: float = fan[2]
		for s in range(1, 13):
			var u := float(s) / 12.0
			var lx := fx + cos(fa) * s
			var ly := fy + sin(fa) * s
			var r := sin(u * PI) * 3.2 + 0.8
			var lc := c_dk if u < 0.25 else (c_md if u < 0.6 else (c_lt if u < 0.85 else c_sp))
			_ellipse(cr, lx, ly, r, r * 0.78, lc)
	# Bông chín vàng óng điểm trên ngọn lá báo hiệu sẵn sàng thu hoạch
	for ear in [Vector2(18, 16), Vector2(26, 12), Vector2(34, 16)]:
		_ellipse(cr, ear.x, ear.y, 2.6, 4.2, Color("d99a26"))
		_ellipse(cr, ear.x - 0.5, ear.y - 0.8, 1.5, 2.8, Color("ffe066"))
	_save_asset(_outline(cr), "crop_ripe.png")

	# 12. rock.png & iron_ore.png (56x44) — khối đá đa diện sắc cạnh có rêu & mạch quặng
	var rk := _new_img(56, 44)
	_poly_tri(rk, Vector2(6, 35), Vector2(18, 11), Vector2(40, 13), Color("6b707d"))
	_poly_tri(rk, Vector2(6, 35), Vector2(40, 13), Vector2(50, 34), Color("545866"))
	_poly_tri(rk, Vector2(6, 35), Vector2(28, 39), Vector2(50, 34), Color("40434f"))
	_poly_tri(rk, Vector2(10, 31), Vector2(18, 11), Vector2(33, 18), Color("969cad"))
	_poly_tri(rk, Vector2(18, 11), Vector2(33, 18), Vector2(40, 13), Color("b8bfd1"))
	_line(rk, 27, 19, 34, 31, Color("353842"), 2)
	_draw_leaf_bough(rk, 15, 32, 6, 3, Color("1f542c"), Color("357d43"), Color("53a85c"), Color("7bd47a"), Color("a3eb96"), 430)
	_save_asset(_outline(rk), "rock.png")

	var ore := _new_img(56, 44)
	_poly_tri(ore, Vector2(6, 35), Vector2(18, 11), Vector2(40, 13), Color("464954"))
	_poly_tri(ore, Vector2(6, 35), Vector2(40, 13), Vector2(50, 34), Color("363842"))
	_poly_tri(ore, Vector2(6, 35), Vector2(28, 39), Vector2(50, 34), Color("282a33"))
	_poly_tri(ore, Vector2(10, 31), Vector2(18, 11), Vector2(33, 18), Color("626675"))
	_poly_tri(ore, Vector2(18, 11), Vector2(33, 18), Vector2(40, 13), Color("7d8294"))
	for vn in [Vector2(17, 23), Vector2(28, 16), Vector2(37, 24), Vector2(24, 29), Vector2(41, 30)]:
		_ellipse(ore, vn.x, vn.y, 3.8, 2.8, Color("8f4a22"))
		_ellipse(ore, vn.x - 0.5, vn.y - 0.5, 2.6, 1.8, Color("d98448"))
		_pset(ore, int(vn.x) - 1, int(vn.y) - 1, Color("ffe0b3"))
	_save_asset(_outline(ore), "iron_ore.png")


# --- 14. Động vật, Khủng long & Quái vật Giải phẫu Chi tiết + 4-Frame Sheet ---

func _deform_creature_frame(src: Image, species: String, anim_kind: String, phase: int) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	if phase == 0:
		return src.duplicate()
	var dst := _new_img(w, h)
	var leg_y := int(float(h) * (0.74 if species in ["crocodile", "mole", "tortoise", "brachiosaurus", "panda"] else (0.63 if anim_kind == "quadruped" else 0.68)))
	var split_x := int(float(w) * (0.39 if species == "peacock" else (0.48 if anim_kind == "quadruped" else 0.45)))
	var tail_x := int(float(w) * 0.72)
	var head_x := int(float(w) * 0.34)
	var head_y := int(float(h) * 0.56)
	var cx := float(w) * 0.5

	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := src.get_pixel(x, y)
			if c.a < 0.05:
				continue
			var dx := 0
			var dy := 0
			match anim_kind:
				"quadruped":
					if y >= leg_y:
						var is_front := x < split_x
						if phase == 1:
							dx = -2 if is_front else 1
							dy = -1 if is_front else 0
						elif phase == 2:
							dx = 0
							dy = -1 if y < h - 3 else 0
						else:
							dx = 1 if is_front else -2
							dy = 0 if is_front else -1
					else:
						if phase == 2:
							dy = -1
						elif x < head_x and y < head_y:
							dy = 1 if phase == 1 else 0
						elif x > tail_x:
							dy = -1 if phase == 1 else 1
				"biped":
					if y >= leg_y:
						var is_left := x < split_x
						if phase == 1:
							dx = -2 if is_left else 2
							dy = -1 if is_left else 0
						elif phase == 2:
							dx = 0
							dy = -1 if y < h - 3 else 0
						else:
							dx = 2 if is_left else -2
							dy = 0 if is_left else -1
					else:
						if phase == 2:
							dy = -1
						elif x < head_x and y < head_y:
							dy = 1 if phase == 1 else 0
						elif x > tail_x:
							dy = -1 if phase == 1 else 1
				"flyer":
					var body_r := 5.5 if species == "cave_bat" else 6.0
					var wing_cx := cx if species == "cave_bat" else 25.0
					var dist := absf(float(x) - wing_cx)
					if dist > body_r:
						var ratio := clampf((dist - body_r) / maxf(1.0, wing_cx - body_r - 2.0), 0.0, 1.0)
						var flap_y := -5.0 if phase == 1 else (1.5 if phase == 2 else 5.5)
						dy = int(round(flap_y * ratio))
						if phase == 3:
							dx = int(round((-1.0 if float(x) > wing_cx else 1.0) * ratio * 1.4))
					else:
						dy = 1 if phase == 1 else (-1 if phase == 3 else 0)
				"swimmer":
					var u := float(x) / maxf(1.0, float(w - 1))
					var amp := lerpf(0.25, 2.4, u * u)
					var wave := sin(u * PI * 1.45 - float(phase) * PI * 0.5)
					dy = int(round(wave * amp))
				"pulse":
					if species == "glow_jelly":
						if y >= int(float(h) * 0.52):
							var u := float(y - int(float(h) * 0.52)) / maxf(1.0, float(h) * 0.45)
							dx = int(round(sin(u * PI + float(phase) * PI * 0.5) * 1.8))
						else:
							dy = -1 if phase == 1 else (1 if phase == 3 else 0)
							if phase == 1:
								dx = -1 if float(x) < cx - 2.0 else (1 if float(x) > cx + 2.0 else 0)
					elif species == "crab":
						if y <= int(float(h) * 0.46) and (x < 10 or x > w - 10):
							dy = -2 if phase == 1 else (1 if phase == 3 else 0)
						elif y >= int(float(h) * 0.58):
							var side := -1 if float(x) < cx else 1
							dx = side if (phase == 1 or phase == 3) else 0
							dy = -1 if ((phase == 1 and side < 0) or (phase == 3 and side > 0)) else 0
					else:
						# enemy_shadow: khói chân uốn lượn & tay vuốt vươn
						if y >= int(float(h) * 0.62):
							var u := float(y - int(float(h) * 0.62)) / maxf(1.0, float(h) * 0.36)
							dx = int(round(sin(u * PI + float(phase) * PI * 0.5) * 2.0))
						elif x < 14 or x > w - 14:
							dy = -2 if phase == 1 else (2 if phase == 3 else 0)
						else:
							dy = -1 if phase == 2 else 0

			var nx := clampi(x + dx, 1, w - 2)
			var ny := clampi(y + dy, 1, h - 2)
			dst.set_pixel(nx, ny, c)

	# Lấp lỗ 1px phát sinh khi giãn pixel chân/cánh để không bao giờ rách viền
	var filled := dst.duplicate()
	for y in range(2, h - 2):
		for x in range(2, w - 2):
			if dst.get_pixel(x, y).a < 0.05:
				var up := dst.get_pixel(x, y - 1)
				var dn := dst.get_pixel(x, y + 1)
				var lt := dst.get_pixel(x - 1, y)
				var rt := dst.get_pixel(x + 1, y)
				if up.a > 0.5 and dn.a > 0.5:
					filled.set_pixel(x, y, up)
				elif lt.a > 0.5 and rt.a > 0.5:
					filled.set_pixel(x, y, lt)
	return filled


func _enrich_creature_surface(raw_img: Image, species: String) -> Image:
	# Làm giàu chất liệu bề mặt NHƯ THẬT: chuyển khối sáng lưng - tối bụng & vân lông/vảy vi mô
	var w := raw_img.get_width()
	var h := raw_img.get_height()
	var out := raw_img.duplicate() as Image
	var seed_sp := absi(species.hash()) % 997
	for y: int in range(h):
		var vt := float(y) / maxf(1.0, float(h - 1))
		for x: int in range(w):
			var c := raw_img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var luma := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			# Giữ nguyên tuyệt đối pixel mắt trắng/đen sắc nét & viền tối
			if luma < 0.14 or luma > 0.94:
				continue
			var grain := sin(float(x * 13 + y * 29 + seed_sp) * 1.37) * 0.5 + 0.5
			var micro := (grain - 0.5) * 0.055
			# Đỉnh lưng sáng ấm hơn nhẹ, gầm bụng/chân trầm sâu hơn tạo khối trụ 3D
			var form_shift := lerpf(0.045, -0.055, vt)
			var delta_v := form_shift + micro
			if delta_v > 0.0:
				out.set_pixel(x, y, c.lightened(delta_v))
			else:
				out.set_pixel(x, y, c.darkened(-delta_v))
	return out


func _save_creature_with_sheet(raw_img: Image, species: String, anim_kind: String) -> void:
	var w := raw_img.get_width()
	var h := raw_img.get_height()
	var rich := _enrich_creature_surface(raw_img, species)
	_save_asset(_outline(rich.duplicate()), "%s.png" % species)
	var sheet := _new_img(w * 4, h)
	for phase: int in range(4):
		var frame_raw := _deform_creature_frame(rich, species, anim_kind, phase)
		var frame_out := _outline(frame_raw)
		sheet.blit_rect(frame_out, Rect2i(0, 0, w, h), Vector2i(phase * w, 0))
	_save_asset(sheet, "%s_sheet.png" % species)


func _bake_realistic_fauna() -> void:
	print("  -- Baking 34 realistic shaded creatures + 4-frame animation sheets --")

	# 1. Gà rừng (fowl.png 36x34) — lông mật ong chuyển sắc, cánh xếp 3 lớp, đuôi cong & cựa
	var f := _new_img(36, 34)
	# Chân xa tối hơn chân gần + ngón chân
	_line(f, 15, 24, 15, 31, Color("b87314"), 2)
	_line(f, 12, 31, 17, 31, Color("b87314"), 1)
	_line(f, 20, 24, 20, 31, Color("f0a52b"), 2)
	_line(f, 18, 31, 23, 31, Color("f0a52b"), 1)
	# Đuôi cong nhiều sợi lông
	_line(f, 24, 18, 31, 10, Color("7d4924"), 3)
	_line(f, 25, 19, 32, 14, Color("a66332"), 3)
	_line(f, 25, 20, 31, 19, Color("c98447"), 2)
	# Thân tròn phân khối sáng-tối
	_ellipse(f, 18, 20, 9.2, 6.8, Color("c9a473"))
	_ellipse(f, 17, 18, 8.2, 5.6, Color("ebcfa3"))
	_ellipse(f, 16, 16, 5.8, 3.4, Color("faf0dc"))
	# Cánh xếp 3 tầng lông vũ rõ nét
	_ellipse(f, 20, 19, 5.5, 3.8, Color("9e6b3b"))
	_ellipse(f, 19, 18, 4.5, 2.8, Color("c48a52"))
	_line(f, 17, 19, 24, 20, Color("7d4e24"), 1)
	_line(f, 18, 21, 23, 21, Color("7d4e24"), 1)
	# Cổ & đầu có mào 3 chóp + tích đỏ + mỏ nhọn 2 tông
	_ellipse(f, 12, 12, 5.2, 5.2, Color("f2dfc0"))
	_ellipse(f, 11, 11, 3.8, 3.6, Color("fff7e8"))
	_ellipse(f, 10, 6, 2.2, 2.2, Color("c92a37"))
	_ellipse(f, 13, 5, 2.4, 2.5, Color("e63946"))
	_ellipse(f, 16, 7, 2.0, 2.0, Color("c92a37"))
	_poly_tri(f, Vector2(5, 13), Vector2(9, 11), Vector2(9, 14), Color("f59e0b"))
	_pset(f, 7, 12, Color("ffd166"))
	_ellipse(f, 9, 16, 1.8, 2.5, Color("d93240"))
	_rect(f, 10, 11, 2, 2, OUT_LINE)
	_pset(f, 10, 11, Color.WHITE)
	_save_creature_with_sheet(f, "fowl", "biped")

	# 2. Dê núi (goat.png 42x38) — phối cảnh 4 chân gần/xa, sừng khía, bờm cổ & râu
	var g := _new_img(42, 38)
	# Chân xa tối hơn
	for lx in [17, 29]:
		_rect(g, lx, 24, 3, 11, Color("a69b8d"))
		_rect(g, lx, 33, 3, 2, Color("38291e"))
	# Chân gần sáng hơn + đùi sau khỏe
	for lx in [13, 25]:
		_rect(g, lx, 24, 3, 11, Color("ded6c8"))
		_rect(g, lx, 24, 1, 9, Color("f5f0e6"))
		_rect(g, lx, 33, 3, 2, Color("4a3525"))
	# Thân dê có bụng sẫm, lưng sáng, mảng lông xám vai
	_ellipse(g, 22, 21, 11.2, 7.0, Color("bfb6a8"))
	_ellipse(g, 22, 19, 10.2, 5.8, Color("e6dfd2"))
	_ellipse(g, 21, 16, 8.2, 3.2, Color("faf7f0"))
	_ellipse(g, 28, 21, 4.5, 4.2, Color("d1c9bc")) # đùi sau
	_line(g, 33, 18, 36, 14, Color("ded6c8"), 2)  # đuôi vểnh
	# Cổ + bờm cổ + đầu dê góc cạnh + tai + sừng cong khía + râu
	_line(g, 16, 20, 12, 14, Color("e6dfd2"), 6)
	_ellipse(g, 11, 14, 5.8, 4.4, Color("f2ece1"))
	_ellipse(g, 7, 16, 3.2, 2.5, Color("dfd7c8")) # mõm
	_pset(g, 4, 15, Color("4a3b32"))              # mũi
	_line(g, 14, 12, 18, 13, Color("cfc4b4"), 2)  # tai vểnh
	_line(g, 12, 9, 16, 3, Color("6e5236"), 2)
	_line(g, 14, 9, 20, 4, Color("8f6e49"), 2)
	_pset(g, 14, 6, Color("4a3522"))              # khía sừng
	_pset(g, 17, 6, Color("4a3522"))
	_line(g, 9, 18, 8, 23, Color("c4b9a8"), 2)    # râu cằm
	_rect(g, 9, 13, 2, 2, OUT_LINE)
	_pset(g, 9, 13, Color("ffd166"))              # mắt vàng dê núi
	_save_creature_with_sheet(g, "goat", "quadruped")

	# 3. Cừu bông (sheep.png 42x36) — búi lông cuộn đa tầng 4 sắc độ
	var sh := _new_img(42, 36)
	for lx in [17, 29]:
		_rect(sh, lx, 24, 3, 9, Color("3b2d26"))
	for lx in [13, 25]:
		_rect(sh, lx, 24, 3, 9, Color("5c483d"))
		_rect(sh, lx, 31, 3, 2, Color("291f1a"))
	_ellipse(sh, 22, 20, 12.2, 8.5, Color("bfb8c4"))
	for c: Vector2 in [Vector2(15, 22), Vector2(22, 23), Vector2(29, 21), Vector2(32, 18)]:
		_ellipse(sh, c.x, c.y, 4.8, 4.0, Color("dbd5df"))
	for c: Vector2 in [Vector2(16, 15), Vector2(22, 14), Vector2(28, 15), Vector2(19, 19), Vector2(26, 19), Vector2(31, 16)]:
		_ellipse(sh, c.x, c.y, 5.0, 4.2, Color("f0ecf2"))
	for c: Vector2 in [Vector2(17, 13), Vector2(23, 12), Vector2(28, 14)]:
		_ellipse(sh, c.x, c.y, 3.0, 2.2, Color("ffffff"))
	_ellipse(sh, 10, 16, 5.0, 4.5, Color("4a382e"))
	_ellipse(sh, 9, 15, 3.6, 3.2, Color("634c40"))
	_ellipse(sh, 14, 15, 2.8, 1.6, Color("3b2d26")) # tai rủ
	_ellipse(sh, 11, 11, 4.2, 2.6, Color("ffffff")) # chỏm lông trán
	_rect(sh, 8, 15, 2, 2, OUT_LINE)
	_pset(sh, 8, 15, Color.WHITE)
	_save_creature_with_sheet(sh, "sheep", "quadruped")

	# 4. Thỏ rừng (rabbit.png 32x32) — lông xám kem mềm, đùi sau khoẻ & tai dài viền sẫm
	var rb := _new_img(32, 32)
	_ellipse(rb, 24, 22, 3.2, 3.0, Color("ffffff"))
	_ellipse(rb, 18, 22, 7.2, 5.6, Color("c4b7aa"))
	_ellipse(rb, 17, 20, 6.2, 4.6, Color("e6dcd1"))
	_ellipse(rb, 15, 18, 4.2, 2.8, Color("faf5ef"))
	_ellipse(rb, 20, 23, 4.0, 3.5, Color("d4c7ba")) # đùi bật nhảy
	_rect(rb, 11, 26, 4, 2, Color("d4c7ba"))
	_rect(rb, 18, 26, 5, 2, Color("c4b7aa"))
	_ellipse(rb, 11, 17, 4.5, 4.0, Color("f0e8df"))
	_ellipse(rb, 11, 9, 2.1, 5.6, Color("e6dcd1"))
	_ellipse(rb, 14, 10, 2.0, 5.2, Color("c4b7aa"))
	_line(rb, 11, 7, 11, 12, Color("f29eb0"), 1)
	_rect(rb, 9, 15, 2, 2, OUT_LINE)
	_pset(rb, 9, 15, Color.WHITE)
	_pset(rb, 6, 17, Color("f2889b"))
	_save_creature_with_sheet(rb, "rabbit", "biped")

	# 5. Heo rừng (boar.png 40x40) — lông nâu sẫm, bờm lưng dựng, nanh ngà cong sắc
	var br := _new_img(40, 40)
	for lx in [15, 27]:
		_rect(br, lx, 27, 3, 9, Color("472b1c"))
	for lx in [11, 23]:
		_rect(br, lx, 27, 4, 9, Color("69402a"))
		_rect(br, lx, 34, 4, 2, Color("291810"))
	_line(br, 31, 22, 36, 19, Color("472b1c"), 2)  # đuôi xoắn
	_ellipse(br, 21, 23, 11.5, 7.8, Color("543321"))
	_ellipse(br, 20, 21, 10.2, 6.4, Color("7c4c32"))
	_ellipse(br, 19, 18, 7.5, 3.6, Color("9c6444"))
	# Bờm lưng lông cứng sẫm màu
	for mx in [13, 17, 21, 25]:
		_rect(br, mx, 13, 3, 3, Color("382014"))
	_ellipse(br, 10, 21, 5.5, 5.0, Color("7c4c32"))
	_ellipse(br, 5, 23, 2.8, 2.6, Color("c98878")) # mõm ướt
	_pset(br, 4, 22, Color("472b1c"))
	_line(br, 7, 24, 3, 20, Color("fff8e7"), 2)    # nanh ngà cong lên
	_rect(br, 11, 15, 3, 3, Color("543321"))       # tai
	_rect(br, 8, 19, 2, 2, OUT_LINE)
	_pset(br, 8, 19, Color.WHITE)
	_save_creature_with_sheet(br, "boar", "quadruped")

	# 6. Hươu sao (deer.png 48x46) — thân thon cơ bắp, gạc nhánh vàng, đốm sao & bụng trắng
	var dr := _new_img(48, 46)
	_line(dr, 12, 13, 9, 4, Color("d9c48c"), 2)
	_line(dr, 9, 8, 5, 5, Color("f0e2b6"), 1)
	_line(dr, 14, 13, 18, 4, Color("c2ab74"), 2)
	_line(dr, 17, 8, 21, 6, Color("e8d7a5"), 1)
	for lx in [21, 35]:
		_rect(dr, lx, 28, 3, 13, Color("6e3e1c"))
	for lx in [17, 31]:
		_rect(dr, lx, 28, 3, 13, Color("995a2b"))
		_rect(dr, lx, 39, 3, 2, Color("362214"))
	_ellipse(dr, 26, 25, 10.8, 6.2, Color("995a2b"))
	_ellipse(dr, 26, 23, 9.6, 4.8, Color("c47435"))
	_ellipse(dr, 26, 28, 7.2, 2.2, Color("f2ead8")) # bụng trắng kem
	for sp in [Vector2i(22, 22), Vector2i(26, 21), Vector2i(30, 22), Vector2i(24, 24), Vector2i(29, 25)]:
		_rect(dr, sp.x, sp.y, 2, 2, Color("fff7e3"))
	_ellipse(dr, 37, 23, 2.5, 3.0, Color("fff7e3"))
	_line(dr, 18, 24, 12, 14, Color("c47435"), 5)
	_line(dr, 17, 25, 13, 17, Color("f2ead8"), 2)   # cổ trắng
	_ellipse(dr, 10, 14, 4.8, 3.2, Color("d48544"))
	_pset(dr, 5, 14, OUT_LINE)
	_rect(dr, 8, 13, 2, 2, OUT_LINE)
	_pset(dr, 8, 13, Color.WHITE)
	_save_creature_with_sheet(dr, "deer", "quadruped")

	# 7. Cáo đỏ (fox.png 40x32) — lưng cam cháy, yếm trắng, tất chân đen & đuôi xù
	var fx := _new_img(40, 32)
	_ellipse(fx, 31, 18, 7.0, 4.0, Color("c44900"))
	_ellipse(fx, 31, 17, 5.8, 3.0, Color("f47d16"))
	_ellipse(fx, 36, 17, 3.2, 2.5, Color("ffffff"))
	for lx in [16, 26]:
		_rect(fx, lx, 22, 2, 7, Color("1f2130"))
	for lx in [13, 23]:
		_rect(fx, lx, 22, 2, 7, Color("33374d"))
	_ellipse(fx, 20, 19, 8.2, 5.0, Color("d65a08"))
	_ellipse(fx, 19, 17, 7.0, 3.6, Color("f78c1e"))
	_ellipse(fx, 16, 21, 4.8, 2.2, Color("f7f3eb")) # yếm ngực trắng
	_ellipse(fx, 11, 15, 5.0, 4.0, Color("eb6b10"))
	_poly_tri(fx, Vector2(9, 12), Vector2(10, 8), Vector2(12, 12), Color("b82c0b"))
	_poly_tri(fx, Vector2(12, 12), Vector2(14, 8), Vector2(15, 12), Color("d64015"))
	_ellipse(fx, 7, 16, 3.2, 2.0, Color("ffffff"))
	_pset(fx, 4, 16, OUT_LINE)
	_rect(fx, 9, 13, 2, 2, OUT_LINE)
	_pset(fx, 9, 13, Color.WHITE)
	_save_creature_with_sheet(fx, "fox", "quadruped")

	# 8. Khủng long Ba Sừng Triceratops (triceratops.png 56x42) — vảy da, diềm cổ hoa văn & cơ bắp
	var tri := _new_img(56, 42)
	for lx in [23, 39]:
		_rect(tri, lx, 27, 5, 11, Color("355436"))
		_rect(tri, lx, 36, 5, 2, Color("b8b0a0"))
	for lx in [18, 34]:
		_rect(tri, lx, 27, 5, 11, Color("4f7a4d"))
		_rect(tri, lx, 27, 2, 9, Color("6c9e66"))
		_rect(tri, lx, 36, 5, 2, Color("ede7d8"))
	_line(tri, 43, 23, 53, 27, Color("3e633e"), 6)
	_line(tri, 43, 22, 52, 26, Color("5f915a"), 3)
	_ellipse(tri, 31, 23, 14.2, 9.6, Color("3e633e"))
	_ellipse(tri, 31, 20, 12.6, 7.2, Color("5e9459"))
	_ellipse(tri, 30, 17, 9.0, 3.6, Color("84bd79"))
	_ellipse(tri, 31, 28, 9.5, 2.8, Color("b8c499")) # bụng sáng
	# Vảy lưng bò sát
	for sx in [25, 30, 35, 40]:
		_rect(tri, sx, 16, 2, 2, Color("355436"))
		_rect(tri, sx + 1, 20, 2, 2, Color("477045"))
	# Diềm cổ lớn có hoa văn vằn cam đất & viền gai trắng
	_ellipse(tri, 19, 16, 6.8, 9.6, Color("3f6940"))
	_ellipse(tri, 19, 16, 5.0, 7.6, Color("69a163"))
	_ellipse(tri, 19, 13, 2.2, 2.4, Color("c48a47"))
	_ellipse(tri, 19, 19, 2.2, 2.2, Color("c48a47"))
	for fy in [8, 12, 16, 20, 23]:
		_rect(tri, 23, fy, 2, 2, Color("f5efe0"))
	_ellipse(tri, 12, 21, 7.5, 6.0, Color("5e9459"))
	_ellipse(tri, 11, 19, 5.0, 3.5, Color("7eb874"))
	_rect(tri, 5, 22, 4, 4, Color("3e633e"))
	_line(tri, 13, 15, 3, 10, Color("f5efe0"), 2)
	_line(tri, 15, 17, 5, 13, Color("d9d0bc"), 2)
	_line(tri, 7, 20, 4, 16, Color("f5efe0"), 2)
	_rect(tri, 10, 19, 2, 2, OUT_LINE)
	_pset(tri, 10, 19, Color("ffd166"))
	_save_creature_with_sheet(tri, "triceratops", "quadruped")

	# 9. Trùm Chúa Tể T-Rex (boss_rex.png 76x62) — cơ bắp cuồn cuộn, vảy giáp, vết sẹo & hàm răng nanh
	var rex := _new_img(76, 62)
	# Chân xa tối hơn
	_rect(rex, 30, 40, 7, 16, Color("3d1616"))
	_rect(rex, 26, 54, 9, 3, Color("c9bfa6"))
	# Đuôi cơ bắp vươn dài có vằn hổ
	_line(rex, 48, 34, 72, 27, Color("541f1d"), 9)
	_line(rex, 49, 32, 71, 26, Color("7d2e28"), 5)
	_line(rex, 51, 30, 68, 26, Color("a64235"), 2)
	# Thân khổng lồ với bụng kem sẫm & sống lưng vảy
	_ellipse(rex, 39, 33, 16.5, 11.2, Color("4a1a19"))
	_ellipse(rex, 38, 30, 14.5, 8.8, Color("7d2e28"))
	_ellipse(rex, 37, 26, 11.0, 4.6, Color("a64235"))
	_ellipse(rex, 36, 37, 11.0, 4.2, Color("c4855c")) # bụng bò sát
	# Vằn săn mồi trên thân
	for sx in [31, 37, 43, 49]:
		_line(rex, sx, 23, sx + 2, 31, Color("3b1312"), 2)
	# Chân gần cơ đùi nở to + vuốt trắng
	_ellipse(rex, 42, 38, 7.0, 6.2, Color("6b2522"))
	_rect(rex, 40, 41, 8, 15, Color("7d2e28"))
	_rect(rex, 41, 41, 3, 13, Color("a64235"))
	_rect(rex, 37, 54, 9, 3, Color("fff8e7"))
	# Hàng gai lưng rực lửa
	for gx in [27, 33, 39, 45, 51, 57, 63]:
		_poly_tri(rex, Vector2(gx, 22), Vector2(gx + 2, 17), Vector2(gx + 4, 22), Color("e85d04"))
		_pset(rex, gx + 2, 18, Color("ffd166"))
	# Cổ cơ bắp & đầu bạo chúa + vết sẹo chiến trận
	_line(rex, 27, 29, 20, 17, Color("7d2e28"), 11)
	_line(rex, 26, 28, 20, 16, Color("a64235"), 5)
	_ellipse(rex, 14, 15, 11.2, 6.8, Color("8c342b"))
	_ellipse(rex, 13, 13, 8.2, 4.0, Color("b3493b"))
	_rect(rex, 5, 19, 15, 5, Color("541c19"))
	_rect(rex, 6, 17, 13, 2, Color("9e2a2b")) # nướu hàm trong
	for tx in [6, 9, 12, 15, 18]:
		_rect(rex, tx, 16, 2, 4 if tx % 2 == 0 else 3, Color("ffffff"))
	# Vết sẹo ngang mõm + mắt vàng rực
	_line(rex, 16, 13, 19, 17, Color("f0c6b1"), 1)
	_rect(rex, 12, 11, 4, 2, Color("ffbe0b"))
	_pset(rex, 13, 11, OUT_LINE)
	_line(rex, 11, 9, 17, 8, Color("f26419"), 2)
	_line(rex, 25, 34, 19, 38, Color("6b2522"), 3)
	_save_creature_with_sheet(rex, "boss_rex", "biped")

	# 10. Voi Ma Mút (mammoth.png 74x58) — từng lọn lông dài rủ tầng, ngà cong 3 tông
	var mm := _new_img(74, 58)
	_line(mm, 57, 28, 66, 35, Color("3b2214"), 3)
	_ellipse(mm, 67, 37, 3.2, 2.5, Color("3b2214"))
	# Chân xa tối -> chân gần sáng
	for lx in [34, 54]:
		_rect(mm, lx, 35, 7, 18, Color("3b2214"))
		_rect(mm, lx, 51, 7, 3, Color("b5ad9e"))
	for lx in [26, 46]:
		_rect(mm, lx, 35, 7, 18, Color("5e361e"))
		_rect(mm, lx + 1, 35, 3, 15, Color("824d2c"))
		_rect(mm, lx, 51, 7, 3, Color("ede7d8"))
	_ellipse(mm, 42, 27, 18.8, 13.8, Color("4a2c1a"))
	_ellipse(mm, 41, 24, 16.8, 11.4, Color("734428"))
	_ellipse(mm, 37, 19, 12.0, 6.8, Color("9c623a"))
	_ellipse(mm, 34, 16, 7.5, 3.5, Color("bd7e50"))
	# Lọn lông dài rủ từng sợi dọc hông & bụng
	for mfx in range(25, 59, 3):
		var flen := 5 + (mfx % 3)
		_line(mm, mfx, 34, mfx - 1, 34 + flen, Color("3b2214") if mfx % 2 == 0 else Color("5e361e"), 2)
		_line(mm, mfx, 24, mfx, 31, Color("5e361e"), 1)
	_ellipse(mm, 24, 19, 10.6, 10.2, Color("4a2c1a"))
	_ellipse(mm, 24, 17, 9.2, 8.8, Color("734428"))
	_ellipse(mm, 23, 12, 6.8, 4.6, Color("a66940"))
	_ellipse(mm, 31, 20, 4.0, 5.2, Color("3b2214"))
	_ellipse(mm, 31, 20, 2.5, 3.8, Color("5e361e"))
	_line(mm, 17, 24, 12, 38, Color("4a2c1a"), 6)
	_line(mm, 17, 24, 12, 37, Color("7c4a2b"), 4)
	_line(mm, 12, 38, 17, 43, Color("8f5834"), 4)
	# Đôi ngà cong lớn 3 tông ngà voi
	_line(mm, 20, 27, 9, 34, Color("cfc5ae"), 5)
	_line(mm, 9, 34, 4, 24, Color("ede7d5"), 4)
	_line(mm, 4, 24, 7, 14, Color("ffffff"), 3)
	_line(mm, 22, 29, 12, 36, Color("b8ae98"), 3)
	_line(mm, 12, 36, 8, 28, Color("e6dec8"), 2)
	_rect(mm, 19, 18, 2, 2, OUT_LINE)
	_pset(mm, 19, 18, Color.WHITE)
	_save_creature_with_sheet(mm, "mammoth", "quadruped")

	# 11. Gấu Bắc Cực (polar_bear.png 58x44) — khối cơ vai săn chắc & lông trắng ánh băng
	var pb := _new_img(58, 44)
	_ellipse(pb, 50, 22, 3.8, 3.5, Color("dcebf5"))
	for lx in [24, 44]:
		_rect(pb, lx, 27, 7, 13, Color("9cbcd1"))
		_rect(pb, lx - 1, 38, 4, 2, Color("1f2230"))
	for lx in [17, 37]:
		_rect(pb, lx, 27, 7, 13, Color("d4e7f4"))
		_rect(pb, lx + 1, 27, 4, 11, Color("f5fbff"))
		_rect(pb, lx - 1, 38, 4, 2, Color("2b2d42"))
	_ellipse(pb, 34, 22, 16.2, 11.0, Color("a9c7db"))
	_ellipse(pb, 33, 19, 14.8, 9.2, Color("e4f1f8"))
	_ellipse(pb, 30, 15, 11.2, 5.2, Color("ffffff"))
	_ellipse(pb, 16, 18, 8.6, 7.2, Color("d9ecf7"))
	_ellipse(pb, 15, 16, 7.2, 5.5, Color("ffffff"))
	_ellipse(pb, 18, 10, 2.8, 2.8, Color("a9c7db"))
	_ellipse(pb, 13, 11, 2.6, 2.6, Color("e4f1f8"))
	_ellipse(pb, 8, 20, 4.8, 3.5, Color("e4f1f8"))
	_ellipse(pb, 5, 19, 2.3, 1.9, Color("1b1d26"))
	_pset(pb, 5, 18, Color("5a6275"))
	_rect(pb, 6, 22, 5, 1, Color("3b3e4f"))
	_rect(pb, 11, 16, 2, 2, OUT_LINE)
	_pset(pb, 11, 16, Color.WHITE)
	_save_creature_with_sheet(pb, "polar_bear", "quadruped")

	# 12. Bóng Đêm (enemy_shadow.png 48x48) — thực thể khói hắc ám có gai lưng, vuốt & mắt đỏ rực
	var en := _new_img(48, 48)
	# Luồng khói chân bồng bềnh
	for cx in [14, 20, 26, 32]:
		_poly_tri(en, Vector2(cx - 3, 35), Vector2(cx, 44 + (cx % 3)), Vector2(cx + 3, 35), Color("161224"))
	# Thân khói hắc ám nhiều tầng
	_ellipse(en, 24, 25, 15.0, 14.5, Color("141021"))
	_ellipse(en, 24, 24, 12.5, 12.0, Color("241b38"))
	_ellipse(en, 23, 21, 9.0, 8.2, Color("352752"))
	# Gai khói trên vai & đỉnh đầu
	_poly_tri(en, Vector2(12, 16), Vector2(9, 8), Vector2(17, 13), Color("241b38"))
	_poly_tri(en, Vector2(31, 13), Vector2(39, 8), Vector2(36, 16), Color("241b38"))
	_poly_tri(en, Vector2(21, 11), Vector2(24, 4), Vector2(27, 11), Color("352752"))
	# Hai cánh tay vuốt bóng đêm
	_line(en, 11, 27, 5, 34, Color("1d162e"), 4)
	_line(en, 37, 27, 43, 34, Color("1d162e"), 4)
	_pset(en, 4, 36, Color("8a6eb8"))
	_pset(en, 44, 36, Color("8a6eb8"))
	# Đôi mắt đỏ rực có quầng sáng & tâm vàng
	_ellipse(en, 18, 23, 3.6, 2.8, Color("8f192b"))
	_ellipse(en, 30, 23, 3.6, 2.8, Color("8f192b"))
	_rect(en, 16, 22, 4, 2, Color("ff3b5c"))
	_rect(en, 28, 22, 4, 2, Color("ff3b5c"))
	_pset(en, 17, 22, Color("ffd166"))
	_pset(en, 29, 22, Color("ffd166"))
	_save_creature_with_sheet(en, "enemy_shadow", "pulse")

	# 13. Chim Bồ Câu Làng Bồ Câu (pigeon.png 32x30) — lông ngọc trai, cánh xếp vằn bạc & cổ ánh xanh tím
	var pg := _new_img(32, 30)
	_line(pg, 13, 21, 12, 27, Color("b84b58"), 1)
	_line(pg, 11, 27, 14, 27, Color("b84b58"), 1)
	_line(pg, 18, 21, 17, 27, Color("e86d7a"), 1)
	_line(pg, 15, 27, 19, 27, Color("e86d7a"), 1)
	_line(pg, 20, 17, 28, 13, Color("b8c4d4"), 3)
	_line(pg, 21, 19, 28, 18, Color("dce4ef"), 3)
	_line(pg, 22, 20, 27, 21, Color("9aa9bd"), 2)
	_ellipse(pg, 16, 17, 7.6, 5.6, Color("cfd8e6"))
	_ellipse(pg, 15, 16, 6.8, 4.6, Color("edf2f8"))
	_ellipse(pg, 13, 14, 4.6, 2.8, Color("ffffff"))
	_ellipse(pg, 18, 17, 5.2, 3.6, Color("9ba9bd"))
	_ellipse(pg, 17, 16, 4.2, 2.6, Color("c4d0e0"))
	_line(pg, 15, 17, 22, 18, Color("6c7a8f"), 1)
	_line(pg, 16, 19, 21, 19, Color("7e8da3"), 1)
	_ellipse(pg, 10, 11, 4.4, 4.2, Color("f5f8fc"))
	_ellipse(pg, 9, 10, 3.2, 3.0, Color("ffffff"))
	_rect(pg, 9, 13, 4, 2, Color("56b896"))
	_pset(pg, 12, 13, Color("8b6ec4"))
	_poly_tri(pg, Vector2(4, 12), Vector2(7, 11), Vector2(7, 13), Color("f4a236"))
	_pset(pg, 6, 11, Color("ffd166"))
	_rect(pg, 8, 10, 2, 2, OUT_LINE)
	_pset(pg, 8, 10, Color("ffd166"))
	_save_creature_with_sheet(pg, "pigeon", "biped")

	# 14. Vịt Trời Mallard (duck.png 34x30) — đầu xanh cổ vịt óng ánh, vòng cổ trắng, cánh xanh lam & chân màng
	var dk := _new_img(34, 30)
	_line(dk, 15, 22, 14, 27, Color("c96408"), 2)
	_line(dk, 12, 27, 16, 27, Color("c96408"), 1)
	_line(dk, 20, 22, 19, 27, Color("fb8500"), 2)
	_line(dk, 17, 27, 22, 27, Color("fb8500"), 1)
	_line(dk, 24, 17, 30, 14, Color("5c3d28"), 3)
	_line(dk, 25, 16, 29, 13, Color("8a6042"), 2)
	_ellipse(dk, 18, 19, 8.6, 5.5, Color("7f5539"))
	_ellipse(dk, 18, 18, 7.6, 4.4, Color("b08968"))
	_ellipse(dk, 13, 20, 4.2, 3.6, Color("6e3422")) # ngực nâu đỏ
	_ellipse(dk, 20, 18, 5.2, 3.2, Color("6b4932"))
	_rect(dk, 19, 18, 4, 2, Color("2b7de9"))       # vệt lông cánh xanh coban
	_pset(dk, 20, 17, Color("ffffff"))
	_rect(dk, 10, 14, 5, 2, Color("ffffff"))       # vòng cổ trắng
	_ellipse(dk, 11, 10, 4.5, 4.2, Color("1b4d3e"))
	_ellipse(dk, 10, 9, 3.4, 3.2, Color("2d8a64"))
	_pset(dk, 9, 8, Color("56d19a"))
	_rect(dk, 4, 10, 5, 2, Color("ffb703"))
	_rect(dk, 4, 11, 4, 1, Color("e08b00"))
	_rect(dk, 8, 9, 2, 2, OUT_LINE)
	_pset(dk, 8, 9, Color.WHITE)
	_save_creature_with_sheet(dk, "duck", "biped")

	# 15. Chuột Chũi Thợ Mỏ (mole.png 36x30) — lông nhung 4 tông, mũ bảo hộ đèn pin xanh & móng đào đất
	var ml := _new_img(36, 30)
	_rect(ml, 24, 22, 4, 5, Color("3b2c29"))
	_rect(ml, 11, 22, 5, 5, Color("59443e"))
	_line(ml, 10, 25, 5, 27, Color("ede7d8"), 2)
	_line(ml, 13, 26, 8, 28, Color("f8f5ec"), 2)
	_line(ml, 25, 26, 22, 27, Color("d9d0bc"), 2)
	_ellipse(ml, 19, 19, 9.2, 6.8, Color("3d2d29"))
	_ellipse(ml, 19, 18, 8.0, 5.6, Color("5c4640"))
	_ellipse(ml, 18, 16, 5.8, 3.4, Color("7d625a"))
	_ellipse(ml, 18, 22, 6.2, 2.4, Color("997d74")) # bụng sáng
	_ellipse(ml, 10, 18, 4.8, 4.2, Color("5c4640"))
	_ellipse(ml, 5, 18, 2.5, 2.0, Color("ff8fa3"))
	_pset(ml, 4, 17, Color("ffc2ce"))
	# Mũ thợ mỏ vàng bóng + đèn pin phát sáng
	_ellipse(ml, 12, 12, 5.8, 3.4, Color("c98a14"))
	_ellipse(ml, 12, 11, 5.0, 2.6, Color("ffd166"))
	_rect(ml, 6, 13, 12, 2, Color("b0730e"))
	_rect(ml, 6, 10, 4, 3, Color("434b5c"))
	_rect(ml, 6, 10, 2, 3, Color("80ffdb"))
	_pset(ml, 6, 10, Color.WHITE)
	_rect(ml, 8, 16, 2, 2, OUT_LINE)
	_pset(ml, 8, 16, Color.WHITE)
	_save_creature_with_sheet(ml, "mole", "quadruped")

	# 16. Rùa Cổ Đại Mai Vàng (tortoise.png 44x34) — mai lục giác khảm vàng & ngọc cổ đại, chân vảy
	var tt := _new_img(44, 34)
	for lx in [17, 31]:
		_rect(tt, lx, 23, 4, 7, Color("3c4738"))
		_rect(tt, lx - 1, 29, 3, 2, Color("cfc6b4"))
	for lx in [12, 26]:
		_rect(tt, lx, 23, 5, 7, Color("5c6e55"))
		_rect(tt, lx, 23, 2, 6, Color("7b9172"))
		_rect(tt, lx - 1, 29, 3, 2, Color("f0ead8"))
	_line(tt, 35, 22, 39, 25, Color("4a5745"), 2)
	# Mai vòm đa tầng có hoạ tiết lục giác & viền vàng cổ đại
	_ellipse(tt, 24, 18, 12.2, 8.8, Color("354032"))
	_ellipse(tt, 24, 17, 10.8, 7.5, Color("56664c"))
	_ellipse(tt, 23, 14, 8.0, 4.4, Color("768a68"))
	_rect(tt, 14, 22, 20, 3, Color("b88b4a"))      # viền yếm vàng đồng
	_rect(tt, 15, 22, 18, 1, Color("ffd166"))
	for gx in [18, 24, 30]:
		_line(tt, gx, 11, gx, 21, Color("3c4738"), 1)
	_line(tt, 16, 16, 32, 16, Color("3c4738"), 1)
	_ellipse(tt, 24, 15, 3.0, 2.8, Color("d99a26"))
	_ellipse(tt, 24, 15, 1.8, 1.8, Color("3bf2c5"))
	_pset(tt, 23, 14, Color.WHITE)
	_ellipse(tt, 9, 20, 4.6, 3.4, Color("6b8262"))
	_ellipse(tt, 8, 19, 3.2, 2.2, Color("8ba67e"))
	_rect(tt, 6, 19, 2, 2, OUT_LINE)
	_pset(tt, 6, 19, Color("ffd166"))
	_save_creature_with_sheet(tt, "tortoise", "quadruped")

	# 17. Khủng Long Mào Dài Parasaurolophus (parasaur.png 52x46) — thân xanh ngọc có sọc hổ phách & mào kèn cong
	var para := _new_img(52, 46)
	# Chân xa tối -> chân gần sáng có cơ đùi & móng
	_rect(para, 21, 28, 4, 13, Color("1f5c57"))
	_rect(para, 19, 40, 5, 2, Color("b8b09c"))
	_ellipse(para, 29, 29, 4.5, 4.8, Color("2e7d75"))
	_rect(para, 27, 29, 5, 12, Color("3b998f"))
	_rect(para, 28, 29, 2, 10, Color("66c9bc"))
	_rect(para, 25, 40, 6, 2, Color("f0ead8"))
	# Đuôi dài uyển chuyển 2 tông
	_line(para, 34, 24, 49, 27, Color("266962"), 6)
	_line(para, 34, 23, 48, 26, Color("48b5a8"), 3)
	# Thân cơ bắp xanh ngọc + bụng kem + sọc cam
	_ellipse(para, 27, 24, 11.4, 7.6, Color("266962"))
	_ellipse(para, 27, 22, 10.2, 6.2, Color("42ab9e"))
	_ellipse(para, 26, 19, 7.6, 3.2, Color("72d4c7"))
	_ellipse(para, 26, 28, 8.0, 2.4, Color("e6dfbe"))
	for sx in [22, 26, 30, 34]:
		_line(para, sx, 17, sx + 1, 23, Color("e07b39"), 2)
		_pset(para, sx, 18, Color("ffb86c"))
	# Tay trước nhỏ + cổ cong thanh thoát + đầu & mào kèn dài
	_line(para, 18, 27, 14, 32, Color("3b998f"), 2)
	_line(para, 18, 22, 14, 12, Color("3b998f"), 6)
	_line(para, 17, 21, 13, 12, Color("66c9bc"), 2)
	_ellipse(para, 11, 12, 5.6, 4.0, Color("48b5a8"))
	_ellipse(para, 8, 13, 3.4, 2.4, Color("72d4c7"))
	_line(para, 12, 10, 24, 5, Color("c45525"), 4)
	_line(para, 13, 10, 24, 5, Color("f48c42"), 2)
	_line(para, 14, 9, 22, 6, Color("ffd166"), 1)
	_rect(para, 9, 11, 2, 2, OUT_LINE)
	_pset(para, 9, 11, Color("ffd166"))
	_save_creature_with_sheet(para, "parasaur", "biped")

	# 18. Khủng Long Săn Mồi Velociraptor (raptor.png 52x42) — vằn săn mồi, lông cánh, móng liềm & hàm răng
	var rap := _new_img(52, 42)
	# Chân xa tối -> chân gần sáng + móng vuốt liềm đặc trưng
	_line(rap, 21, 26, 19, 36, Color("5c3018"), 3)
	_line(rap, 15, 36, 20, 36, Color("cfc6b0"), 2)
	_ellipse(rap, 27, 27, 4.2, 4.4, Color("8c4b26"))
	_line(rap, 27, 27, 29, 36, Color("b86432"), 3)
	_line(rap, 25, 36, 30, 36, Color("fff8e7"), 2)
	_line(rap, 25, 35, 24, 33, Color("ffffff"), 1) # vuốt liềm cong lên
	# Đuôi thăng bằng + chùm lông đuôi cuối
	_line(rap, 32, 22, 49, 17, Color("7a3f1e"), 4)
	_line(rap, 33, 21, 48, 17, Color("c4723d"), 2)
	_ellipse(rap, 47, 17, 4.2, 2.5, Color("d94e28"))
	_ellipse(rap, 48, 16, 2.6, 1.5, Color("f79d42"))
	# Thân thon cơ bắp + bụng sáng + vằn hổ
	_ellipse(rap, 25, 22, 10.2, 6.4, Color("7a3f1e"))
	_ellipse(rap, 25, 20, 9.0, 5.0, Color("c4723d"))
	_ellipse(rap, 24, 18, 6.5, 2.6, Color("e09152"))
	_ellipse(rap, 24, 25, 7.0, 2.0, Color("e8cda6"))
	for sx in [20, 24, 28, 32]:
		_line(rap, sx, 16, sx + 1, 21, Color("3d1d0e"), 2)
	# Tay vuốt săn mồi có lông cánh + cổ + đầu hàm răng sắc
	_line(rap, 16, 24, 11, 28, Color("a85c30"), 3)
	_pset(rap, 10, 29, Color("fff8e7"))
	_line(rap, 17, 19, 13, 12, Color("c4723d"), 5)
	_ellipse(rap, 9, 12, 6.8, 4.2, Color("c4723d"))
	_ellipse(rap, 9, 10, 5.0, 2.2, Color("e09152"))
	_rect(rap, 4, 14, 9, 2, Color("5c2614"))
	for tx in [4, 6, 8, 10]:
		_pset(rap, tx, 14, Color("ffffff"))
	_rect(rap, 8, 10, 2, 2, Color("ffd13b"))
	_pset(rap, 8, 10, OUT_LINE)
	_save_creature_with_sheet(rap, "raptor", "biped")

	# 19. Khủng Long Gai Lưng Stegosaurus (stegosaurus.png 58x44) — 2 hàng tấm sừng hổ phách & đuôi 4 gai
	var sg := _new_img(58, 44)
	# Hàng tấm sừng xa tối hơn
	for plate in [[23, 13, 3.8], [30, 10, 4.6], [37, 12, 4.4]]:
		_poly_tri(sg, Vector2(plate[0] - plate[2], plate[1] + plate[2]), Vector2(plate[0], plate[1] - plate[2]), Vector2(plate[0] + plate[2], plate[1] + plate[2]), Color("9e3d28"))
	# Hàng tấm sừng gần rực rỡ
	for plate in [[19, 15, 4.0], [26, 11, 5.2], [33, 12, 5.0], [40, 16, 4.0]]:
		_poly_tri(sg, Vector2(plate[0] - plate[2], plate[1] + plate[2]), Vector2(plate[0], plate[1] - plate[2]), Vector2(plate[0] + plate[2], plate[1] + plate[2]), Color("d9593b"))
		_poly_tri(sg, Vector2(plate[0] - plate[2] * 0.55, plate[1] + plate[2] * 0.6), Vector2(plate[0], plate[1] - plate[2] * 0.7), Vector2(plate[0] + plate[2] * 0.45, plate[1] + plate[2] * 0.6), Color("f7a959"))
	# Đuôi cơ bắp + 4 gai nhọn Thagomizer
	_line(sg, 41, 25, 54, 21, Color("3a5a40"), 6)
	_line(sg, 41, 24, 53, 21, Color("588157"), 3)
	_line(sg, 49, 22, 53, 15, Color("f5efe0"), 2)
	_line(sg, 52, 22, 56, 16, Color("ffffff"), 2)
	_line(sg, 50, 23, 55, 27, Color("dfd7c5"), 2)
	# 4 chân trụ xa/gần
	for lx in [24, 38]:
		_rect(sg, lx, 29, 5, 10, Color("2b4531"))
		_rect(sg, lx, 37, 5, 2, Color("b8b09c"))
	for lx in [18, 33]:
		_rect(sg, lx, 29, 5, 10, Color("486e4c"))
		_rect(sg, lx + 1, 29, 2, 8, Color("6c996b"))
		_rect(sg, lx, 37, 5, 2, Color("f0ead8"))
	# Thân vòm cơ bắp xanh rêu + vảy lưng + bụng sáng
	_ellipse(sg, 29, 25, 14.2, 9.2, Color("3a5a40"))
	_ellipse(sg, 29, 23, 12.8, 7.6, Color("5c8a5a"))
	_ellipse(sg, 28, 20, 9.5, 4.0, Color("84b57e"))
	_ellipse(sg, 29, 30, 9.5, 2.5, Color("c4cfa3"))
	for sx in [22, 27, 32, 37]:
		_rect(sg, sx, 22, 2, 2, Color("3a5a40"))
	_line(sg, 16, 26, 9, 25, Color("5c8a5a"), 5)
	_ellipse(sg, 8, 25, 4.8, 3.4, Color("6c996b"))
	_ellipse(sg, 7, 24, 3.2, 2.0, Color("8ec288"))
	_rect(sg, 6, 24, 2, 2, OUT_LINE)
	_pset(sg, 6, 24, Color("ffd166"))
	_save_creature_with_sheet(sg, "stegosaurus", "quadruped")

	# 20. Khủng Long Bọc Giáp Ankylosaurus (ankylosaurus.png 58x40) — giáp vảy đồng, gai sườn & chùy đá
	var ak := _new_img(58, 40)
	_line(ak, 40, 24, 51, 23, Color("523a2c"), 5)
	_line(ak, 40, 23, 50, 22, Color("7f5539"), 2)
	_ellipse(ak, 52, 23, 5.2, 4.4, Color("5d6778"))
	_ellipse(ak, 52, 22, 4.0, 3.2, Color("94a3b8"))
	_ellipse(ak, 51, 21, 2.0, 1.6, Color("e2e8f0"))
	for lx in [22, 37]:
		_rect(ak, lx, 27, 5, 9, Color("3d2d24"))
		_rect(ak, lx, 34, 5, 2, Color("b8b09c"))
	for lx in [16, 32]:
		_rect(ak, lx, 27, 5, 9, Color("664a3a"))
		_rect(ak, lx + 1, 27, 2, 7, Color("8c664f"))
		_rect(ak, lx, 34, 5, 2, Color("ede7d8"))
	_ellipse(ak, 28, 24, 14.4, 8.2, Color("593b28"))
	_ellipse(ak, 28, 22, 13.0, 6.6, Color("85583c"))
	_ellipse(ak, 27, 19, 10.0, 3.8, Color("ad7653"))
	for spx in [17, 23, 29, 35]:
		_poly_tri(ak, Vector2(spx, 18), Vector2(spx + 2, 13), Vector2(spx + 4, 18), Color("ede7d8"))
		_pset(ak, spx + 2, 14, Color.WHITE)
		_rect(ak, spx + 1, 20, 3, 3, Color("cfa682"))
		_rect(ak, spx + 1, 24, 3, 2, Color("593b28"))
	_ellipse(ak, 11, 24, 5.6, 4.2, Color("7f5539"))
	_ellipse(ak, 10, 22, 4.0, 2.4, Color("a6714e"))
	_line(ak, 12, 20, 16, 16, Color("f5efe0"), 2)
	_line(ak, 11, 27, 15, 28, Color("dfd7c5"), 2)
	_rect(ak, 8, 23, 2, 2, OUT_LINE)
	_pset(ak, 8, 23, Color("ffd166"))
	_save_creature_with_sheet(ak, "ankylosaurus", "quadruped")

	# 21. Dực Long Pteranodon (pterosaur.png 52x40) — màng cánh da gân xương, mào sau gáy & mỏ vàng
	var pt := _new_img(52, 40)
	# Màng cánh trái & phải có gân xương nổi rõ
	_poly_tri(pt, Vector2(24, 21), Vector2(8, 8), Vector2(22, 25), Color("9e3438"))
	_poly_tri(pt, Vector2(24, 21), Vector2(10, 10), Vector2(23, 23), Color("d95b48"))
	_poly_tri(pt, Vector2(26, 21), Vector2(44, 8), Vector2(28, 25), Color("9e3438"))
	_poly_tri(pt, Vector2(26, 21), Vector2(42, 10), Vector2(27, 23), Color("e07a5f"))
	_line(pt, 24, 20, 8, 8, Color("f2cc8f"), 2)    # xương cánh trước trái
	_line(pt, 26, 20, 44, 8, Color("f2cc8f"), 2)   # xương cánh trước phải
	_line(pt, 16, 15, 19, 22, Color("7d2428"), 1)  # gân màng cánh
	_line(pt, 36, 15, 33, 22, Color("7d2428"), 1)
	# Thân khí động học + chân gấp sau
	_ellipse(pt, 25, 22, 6.8, 4.4, Color("a63c32"))
	_ellipse(pt, 25, 21, 5.6, 3.2, Color("e07a5f"))
	_line(pt, 29, 25, 34, 29, Color("a63c32"), 2)
	# Đầu, mào dài phía sau & mỏ nhọn sắc
	_line(pt, 16, 15, 26, 10, Color("c48a47"), 3)
	_line(pt, 17, 15, 25, 11, Color("f7d99c"), 1)
	_ellipse(pt, 16, 16, 4.2, 3.4, Color("e07a5f"))
	_poly_tri(pt, Vector2(4, 18), Vector2(14, 15), Vector2(14, 19), Color("f4a261"))
	_line(pt, 5, 18, 14, 16, Color("ffd166"), 1)
	_rect(pt, 13, 15, 2, 2, OUT_LINE)
	_pset(pt, 13, 15, Color("ffd166"))
	_save_creature_with_sheet(pt, "pterosaur", "flyer")

	# 22. Cá Sấu Rừng Ngập Mặn (crocodile.png 64x30) — giáp vảy sừng dọc sống lưng, đuôi gai & hàm răng trắng
	var cr := _new_img(64, 30)
	_line(cr, 39, 17, 61, 16, Color("1d331f"), 7)
	_line(cr, 40, 16, 60, 15, Color("385e36"), 4)
	_line(cr, 42, 15, 58, 15, Color("55854b"), 2)
	for tx in [43, 47, 51, 55, 58]:
		_poly_tri(cr, Vector2(tx, 14), Vector2(tx + 1, 10), Vector2(tx + 3, 14), Color("55854b"))
	# Chân xa tối -> chân gần sáng có móng
	_rect(cr, 24, 21, 4, 6, Color("1d331f"))
	_rect(cr, 39, 21, 4, 6, Color("1d331f"))
	_rect(cr, 19, 21, 5, 6, Color("385e36"))
	_rect(cr, 17, 25, 6, 2, Color("55854b"))
	_rect(cr, 34, 21, 5, 6, Color("385e36"))
	_rect(cr, 32, 25, 6, 2, Color("55854b"))
	# Thân bọc giáp vảy + bụng vàng ô-liu
	_ellipse(cr, 31, 17, 14.5, 6.4, Color("1d331f"))
	_ellipse(cr, 31, 16, 13.0, 5.2, Color("385e36"))
	_ellipse(cr, 30, 14, 10.2, 2.8, Color("55854b"))
	_ellipse(cr, 30, 20, 10.8, 2.4, Color("b8c484"))
	for sx in [21, 25, 29, 33, 37]:
		_rect(cr, sx, 10, 3, 3, Color("669959"))
		_rect(cr, sx + 1, 14, 2, 2, Color("243d25"))
	# Đầu & hàm dài đầy răng sắc
	_ellipse(cr, 17, 15, 6.4, 4.6, Color("385e36"))
	_rect(cr, 3, 14, 15, 4, Color("385e36"))
	_rect(cr, 3, 14, 14, 2, Color("55854b"))
	_rect(cr, 5, 19, 13, 3, Color("243d25"))
	_rect(cr, 4, 12, 3, 2, Color("669959"))
	for tooth_x in [4, 7, 10, 13]:
		_rect(cr, tooth_x, 18, 2, 2, Color("ffffff"))
	_rect(cr, 15, 10, 4, 3, Color("55854b"))
	_rect(cr, 16, 11, 2, 2, Color("ffbe0b"))
	_pset(cr, 16, 11, OUT_LINE)
	_save_creature_with_sheet(cr, "crocodile", "quadruped")

	# 23. Chim Cò Trắng (heron.png 40x48) — cổ chữ S mượt, lông cánh xếp lớp, chỏm lông gáy & chân lội nước
	var hr := _new_img(40, 48)
	_line(hr, 26, 30, 28, 44, Color("8f4f1c"), 2)
	_line(hr, 25, 44, 30, 44, Color("8f4f1c"), 1)
	_line(hr, 21, 30, 19, 44, Color("d9822b"), 2)
	_line(hr, 16, 44, 21, 44, Color("d9822b"), 1)
	_ellipse(hr, 24, 25, 9.8, 6.6, Color("c4d7e8"))
	_ellipse(hr, 23, 23, 8.8, 5.4, Color("edf5fc"))
	_ellipse(hr, 22, 21, 6.5, 3.2, Color("ffffff"))
	_ellipse(hr, 27, 25, 6.2, 3.6, Color("a9c2d9"))
	_line(hr, 24, 25, 33, 27, Color("8aa7c2"), 1)
	_line(hr, 32, 25, 36, 30, Color("dbe7f0"), 3)
	_line(hr, 17, 23, 14, 15, Color("dbe7f0"), 4)
	_line(hr, 14, 15, 16, 9, Color("ffffff"), 4)
	_ellipse(hr, 15, 9, 4.4, 3.6, Color("ffffff"))
	_line(hr, 18, 7, 24, 5, Color("c4d7e8"), 2)
	_line(hr, 18, 8, 25, 8, Color("edf5fc"), 1)
	_poly_tri(hr, Vector2(2, 11), Vector2(11, 8), Vector2(11, 11), Color("f77f00"))
	_line(hr, 3, 10, 11, 9, Color("ffd166"), 1)
	_rect(hr, 12, 8, 2, 2, OUT_LINE)
	_pset(hr, 12, 8, Color("ffd166"))
	_save_creature_with_sheet(hr, "heron", "biped")

	# 24. Khỉ Rừng Ngập Mặn (monkey.png 40x40) — lông nâu quế 4 tông, đuôi xoắn, mặt sáng tinh nghịch
	var mk := _new_img(40, 40)
	_line(mk, 27, 25, 34, 19, Color("4a2815"), 3)
	_line(mk, 34, 19, 34, 11, Color("8c522d"), 3)
	_line(mk, 34, 11, 29, 9, Color("b87344"), 2)
	_rect(mk, 22, 28, 4, 8, Color("4a2815"))
	_rect(mk, 21, 34, 5, 3, Color("d4a47a"))
	_rect(mk, 14, 28, 4, 8, Color("734122"))
	_rect(mk, 13, 34, 5, 3, Color("f0c69d"))
	_ellipse(mk, 20, 24, 7.8, 7.4, Color("59321b"))
	_ellipse(mk, 20, 22, 6.8, 6.2, Color("8c522d"))
	_ellipse(mk, 21, 20, 4.8, 3.6, Color("b87344"))
	_ellipse(mk, 17, 25, 4.2, 4.4, Color("f0c69d"))
	_line(mk, 15, 22, 9, 26, Color("8c522d"), 3)
	_rect(mk, 7, 25, 3, 3, Color("f0c69d"))
	_ellipse(mk, 10, 13, 2.8, 3.0, Color("8c522d"))
	_ellipse(mk, 10, 13, 1.5, 1.8, Color("f0c69d"))
	_ellipse(mk, 23, 13, 2.8, 3.0, Color("734122"))
	_ellipse(mk, 23, 13, 1.5, 1.8, Color("d4a47a"))
	_ellipse(mk, 17, 13, 6.4, 5.8, Color("8c522d"))
	_ellipse(mk, 17, 9, 4.8, 2.4, Color("b87344"))
	_ellipse(mk, 15, 14, 4.6, 4.2, Color("f5cfa6"))
	_rect(mk, 12, 12, 2, 2, OUT_LINE)
	_pset(mk, 12, 12, Color.WHITE)
	_rect(mk, 16, 12, 2, 2, OUT_LINE)
	_pset(mk, 16, 12, Color.WHITE)
	_rect(mk, 14, 16, 3, 1, Color("59321b"))
	_save_creature_with_sheet(mk, "monkey", "biped")

	# 25. Chim Cánh Cụt Hoàng Đế (penguin.png 32x38) — bộ lông đen lam bóng, cổ ánh vàng cam & bụng tuyết
	var pen := _new_img(32, 38)
	_rect(pen, 18, 32, 6, 3, Color("c94e04"))
	_rect(pen, 10, 32, 6, 3, Color("f77f00"))
	_rect(pen, 10, 32, 4, 1, Color("ffb703"))
	_ellipse(pen, 17, 22, 8.8, 10.6, Color("14202e"))
	_ellipse(pen, 18, 21, 7.6, 9.6, Color("26394f"))
	_ellipse(pen, 14, 23, 6.2, 8.6, Color("dce8f2"))
	_ellipse(pen, 14, 22, 5.2, 7.6, Color("ffffff"))
	_ellipse(pen, 15, 15, 4.8, 3.2, Color("f48c06"))
	_ellipse(pen, 15, 14, 3.6, 2.2, Color("ffd166"))
	_ellipse(pen, 24, 23, 3.2, 7.4, Color("14202e"))
	_ellipse(pen, 23, 22, 2.2, 6.0, Color("344d69"))
	_ellipse(pen, 15, 10, 6.0, 5.6, Color("14202e"))
	_ellipse(pen, 16, 9, 4.6, 4.2, Color("2c4159"))
	_ellipse(pen, 13, 11, 2.8, 2.8, Color("ffe082"))
	_poly_tri(pen, Vector2(3, 11), Vector2(10, 9), Vector2(10, 12), Color("f77f00"))
	_line(pen, 4, 10, 10, 9, Color("14202e"), 1)
	_rect(pen, 11, 9, 2, 2, OUT_LINE)
	_pset(pen, 11, 9, Color.WHITE)
	_save_creature_with_sheet(pen, "penguin", "biped")

	# 26. Cáo Tuyết Bắc Cực (arctic_fox.png 42x32) — lông trắng muốt ánh băng lam & đuôi bông khổng lồ
	var af := _new_img(42, 32)
	_ellipse(af, 33, 17, 7.8, 4.6, Color("a9cbe0"))
	_ellipse(af, 33, 16, 6.8, 3.8, Color("e4f3fc"))
	_ellipse(af, 35, 15, 4.6, 2.6, Color("ffffff"))
	for lx in [17, 27]:
		_rect(af, lx, 22, 2, 7, Color("8fb2c9"))
		_rect(af, lx, 27, 2, 2, Color("638299"))
	for lx in [13, 23]:
		_rect(af, lx, 22, 2, 7, Color("d4e9f7"))
		_rect(af, lx, 27, 2, 2, Color("8fb2c9"))
	_ellipse(af, 21, 19, 8.6, 5.4, Color("b8d7eb"))
	_ellipse(af, 20, 18, 7.8, 4.4, Color("edf7fc"))
	_ellipse(af, 19, 16, 5.8, 2.6, Color("ffffff"))
	_ellipse(af, 11, 15, 5.2, 4.2, Color("edf7fc"))
	_ellipse(af, 10, 14, 3.8, 3.0, Color("ffffff"))
	_poly_tri(af, Vector2(8, 12), Vector2(10, 8), Vector2(12, 12), Color("b8d7eb"))
	_poly_tri(af, Vector2(12, 12), Vector2(14, 8), Vector2(16, 12), Color("d4e9f7"))
	_ellipse(af, 6, 16, 2.8, 2.0, Color("ffffff"))
	_pset(af, 4, 16, OUT_LINE)
	_rect(af, 9, 13, 2, 2, OUT_LINE)
	_pset(af, 9, 13, Color.WHITE)
	_save_creature_with_sheet(af, "arctic_fox", "quadruped")

	# 27. Cá Chép Koi (koi_fish.png 28x22) — thân ngọc trai đỏ-cam Kohaku, vây mềm & râu cá
	var koi := _new_img(28, 22)
	_line(koi, 19, 11, 25, 6, Color("ff8c38"), 3)
	_line(koi, 19, 11, 25, 16, Color("f5efe6"), 3)
	_line(koi, 21, 11, 25, 11, Color("ffd166"), 1)
	_line(koi, 12, 14, 16, 18, Color("ffd9a8"), 2)
	_ellipse(koi, 13, 11, 7.6, 4.6, Color("d8d0c5"))
	_ellipse(koi, 13, 10, 7.0, 4.0, Color("fffaf2"))
	_ellipse(koi, 10, 9, 3.4, 2.6, Color("d92b3a"))
	_ellipse(koi, 16, 11, 3.0, 2.4, Color("f77f00"))
	_ellipse(koi, 12, 8, 2.0, 1.2, Color("ff6b6b"))
	_line(koi, 12, 6, 17, 7, Color("ffd166"), 2)
	_pset(koi, 4, 12, Color("f77f00"))
	_rect(koi, 6, 9, 2, 2, OUT_LINE)
	_pset(koi, 6, 9, Color.WHITE)
	_save_creature_with_sheet(koi, "koi_fish", "swimmer")

	# 28. Rùa Biển Xanh (sea_turtle.png 36x28) — mai ngọc lục bảo lục giác & 4 chân bơi vảy
	var st := _new_img(36, 28)
	_line(st, 13, 8, 8, 3, Color("2d7a56"), 4)
	_line(st, 12, 8, 9, 4, Color("52b788"), 2)
	_line(st, 13, 20, 8, 25, Color("2d7a56"), 4)
	_line(st, 12, 20, 9, 24, Color("52b788"), 2)
	_line(st, 24, 9, 29, 5, Color("266347"), 3)
	_line(st, 24, 19, 29, 23, Color("266347"), 3)
	_ellipse(st, 19, 14, 8.8, 6.8, Color("1f4d3a"))
	_ellipse(st, 19, 14, 7.6, 5.6, Color("388c65"))
	_ellipse(st, 18, 13, 5.5, 3.8, Color("52b788"))
	_rect(st, 15, 11, 7, 5, Color("74c69d"))
	_line(st, 18, 9, 18, 19, Color("266347"), 1)
	_line(st, 13, 14, 25, 14, Color("266347"), 1)
	_ellipse(st, 8, 14, 4.0, 3.2, Color("52b788"))
	_ellipse(st, 7, 13, 2.5, 2.0, Color("84dbb0"))
	_rect(st, 5, 13, 2, 2, OUT_LINE)
	_pset(st, 5, 13, Color.WHITE)
	_save_creature_with_sheet(st, "sea_turtle", "swimmer")

	# 29. Cua Đá Đỏ (crab.png 30x24) — mai điêu khắc 3 tông, 6 chân khớp & đôi càng lớn
	var cb := _new_img(30, 24)
	for lx in [7, 10, 20, 23]:
		_line(cb, lx, 15, lx - 4 if lx < 15 else lx + 4, 20, Color("9e121e"), 2)
		_pset(cb, lx - 4 if lx < 15 else lx + 4, 20, Color("f77f00"))
	_line(cb, 9, 11, 4, 6, Color("c1121f"), 3)
	_line(cb, 21, 11, 26, 6, Color("c1121f"), 3)
	_ellipse(cb, 5, 5, 2.8, 2.4, Color("e63946"))
	_ellipse(cb, 25, 5, 2.8, 2.4, Color("e63946"))
	_pset(cb, 4, 4, Color("fff3d6"))
	_pset(cb, 26, 4, Color("fff3d6"))
	_ellipse(cb, 15, 14, 7.4, 5.2, Color("9e121e"))
	_ellipse(cb, 15, 13, 6.4, 4.2, Color("d62828"))
	_ellipse(cb, 15, 11, 4.4, 2.4, Color("f77f00"))
	_pset(cb, 14, 10, Color("ffd166"))
	_line(cb, 12, 10, 12, 7, Color("d62828"), 1)
	_line(cb, 18, 10, 18, 7, Color("d62828"), 1)
	_pset(cb, 12, 7, OUT_LINE)
	_pset(cb, 18, 7, OUT_LINE)
	_save_creature_with_sheet(cb, "crab", "pulse")

	# 30. Sứa Phát Sáng Hang Mỏ (glow_jelly.png 28x30) — vòm pha lê phát quang & 4 xúc tu uốn lượn
	var gj := _new_img(28, 30)
	for tx in [9, 12, 16, 19]:
		_line(gj, tx, 15, tx + (1 if tx % 2 == 0 else -1), 26, Color("0096c7"), 2)
		_line(gj, tx, 15, tx, 24, Color("90e0ef"), 1)
	_ellipse(gj, 14, 11, 7.8, 6.6, Color("0077b6"))
	_ellipse(gj, 14, 10, 6.6, 5.4, Color("00b4d8"))
	_ellipse(gj, 14, 9, 4.8, 3.8, Color("90e0ef"))
	_ellipse(gj, 13, 8, 2.5, 2.0, Color("ffffff"))
	for rx in [8, 11, 14, 17, 20]:
		_pset(gj, rx, 15, Color("caf0f8"))
	_save_creature_with_sheet(gj, "glow_jelly", "pulse")

	# 31. Khủng Long Nước Plesiosaur (plesiosaur.png 56x40) — thân đốm vảy biển, 4 vây chèo & cổ thiên nga
	var pl := _new_img(56, 40)
	_line(pl, 38, 26, 52, 23, Color("1d5c69"), 5)
	_line(pl, 38, 25, 51, 23, Color("3391a1"), 2)
	_line(pl, 23, 29, 15, 36, Color("184e59"), 5)
	_line(pl, 23, 29, 16, 35, Color("3fa3b5"), 2)
	_line(pl, 35, 29, 42, 36, Color("184e59"), 5)
	_line(pl, 35, 29, 41, 35, Color("3fa3b5"), 2)
	_ellipse(pl, 30, 26, 12.0, 6.8, Color("1d5c69"))
	_ellipse(pl, 30, 24, 10.6, 5.4, Color("3391a1"))
	_ellipse(pl, 29, 22, 7.6, 3.0, Color("66c7d6"))
	_ellipse(pl, 30, 29, 8.5, 2.0, Color("c4ebe8"))
	for sp_pt in [Vector2i(25, 23), Vector2i(30, 21), Vector2i(35, 23)]:
		_rect(pl, sp_pt.x, sp_pt.y, 2, 2, Color("90e0ef"))
	_line(pl, 21, 24, 13, 10, Color("267582"), 6)
	_line(pl, 20, 23, 13, 10, Color("56b4c4"), 3)
	_ellipse(pl, 10, 9, 5.2, 3.4, Color("48a9b8"))
	_ellipse(pl, 9, 8, 3.4, 2.0, Color("7bd4e3"))
	_rect(pl, 7, 8, 2, 2, OUT_LINE)
	_pset(pl, 7, 8, Color("ffd166"))
	_save_creature_with_sheet(pl, "plesiosaur", "swimmer")

	# 32. Cá Thòi Lòi Rừng Ngập Mặn (mudskipper.png 34x24) — vây lưng đốm ngọc lam & đôi mắt lồi bóng
	var msf := _new_img(34, 24)
	_ellipse(msf, 18, 9, 6.8, 4.6, Color("3b5746"))
	_ellipse(msf, 18, 9, 5.2, 3.4, Color("567d65"))
	for dp in [Vector2i(15, 8), Vector2i(18, 7), Vector2i(21, 9)]:
		_pset(msf, dp.x, dp.y, Color("72efdd"))
	_line(msf, 26, 15, 31, 12, Color("4a6350"), 3)
	_line(msf, 26, 16, 31, 19, Color("4a6350"), 3)
	_ellipse(msf, 17, 15, 10.6, 4.8, Color("475944"))
	_ellipse(msf, 16, 14, 9.2, 3.8, Color("748c6b"))
	_ellipse(msf, 15, 12, 6.5, 2.0, Color("99b38b"))
	_ellipse(msf, 15, 17, 7.6, 2.0, Color("d4dcc0"))
	_line(msf, 13, 17, 9, 21, Color("5c7056"), 3)
	_ellipse(msf, 9, 9, 2.8, 3.0, Color("edf7e1"))
	_ellipse(msf, 12, 9, 2.5, 2.8, Color("edf7e1"))
	_rect(msf, 7, 8, 2, 2, OUT_LINE)
	_pset(msf, 7, 8, Color.WHITE)
	_rect(msf, 11, 8, 2, 2, OUT_LINE)
	_pset(msf, 11, 8, Color.WHITE)
	_save_creature_with_sheet(msf, "mudskipper", "swimmer")

	# 33. Hải Cẩu Bạc Bắc Cực (seal.png 44x28) — da bạc đốm xám, vây chèo & mắt tròn long lanh
	var sl := _new_img(44, 28)
	_line(sl, 34, 18, 41, 13, Color("667887"), 4)
	_line(sl, 34, 19, 41, 22, Color("667887"), 4)
	_ellipse(sl, 23, 18, 12.8, 6.6, Color("768899"))
	_ellipse(sl, 22, 16, 11.4, 5.4, Color("c4d3e0"))
	_ellipse(sl, 21, 14, 8.2, 3.0, Color("edf4fa"))
	_ellipse(sl, 22, 21, 9.0, 2.2, Color("dce7f2"))
	for sp_pt in [Vector2i(20, 15), Vector2i(25, 14), Vector2i(29, 17), Vector2i(24, 18)]:
		_rect(sl, sp_pt.x, sp_pt.y, 2, 2, Color("637485"))
	_ellipse(sl, 18, 22, 4.8, 2.6, Color("768899"))
	_ellipse(sl, 10, 14, 5.6, 4.8, Color("c4d3e0"))
	_ellipse(sl, 9, 13, 4.2, 3.4, Color("edf4fa"))
	_pset(sl, 5, 14, OUT_LINE)
	_rect(sl, 8, 12, 2, 2, OUT_LINE)
	_pset(sl, 8, 12, Color.WHITE)
	_line(sl, 4, 16, 7, 15, Color("4a5866"), 1)
	_save_creature_with_sheet(sl, "seal", "swimmer")

	# 34. Cá Voi Kỳ Lân Narwhal (narwhal.png 58x30) — sừng ngà xoắn, thân xanh đốm trắng & đuôi trăng khuyết
	var nw := _new_img(58, 30)
	_line(nw, 19, 15, 2, 12, Color("dfd6be"), 3)
	_line(nw, 18, 14, 3, 12, Color("ffffff"), 1)
	for stripe_x in [5, 9, 13, 16]:
		_pset(nw, stripe_x, 13, Color("b09e7d"))
	_line(nw, 48, 17, 55, 10, Color("2e4863"), 4)
	_line(nw, 48, 18, 55, 24, Color("2e4863"), 4)
	_ellipse(nw, 34, 17, 15.8, 7.6, Color("355270"))
	_ellipse(nw, 33, 15, 14.0, 5.6, Color("5a82a8"))
	_ellipse(nw, 32, 13, 10.2, 2.8, Color("84acd1"))
	_ellipse(nw, 32, 20, 12.2, 3.2, Color("eaf4fc"))
	for dt in [Vector2i(27, 13), Vector2i(32, 12), Vector2i(37, 14), Vector2i(42, 15), Vector2i(35, 16)]:
		_rect(nw, dt.x, dt.y, 2, 2, Color("cfe4f7"))
	_ellipse(nw, 29, 22, 4.8, 2.6, Color("355270"))
	_rect(nw, 22, 15, 2, 2, OUT_LINE)
	_pset(nw, 22, 15, Color.WHITE)
	_save_creature_with_sheet(nw, "narwhal", "swimmer")

	# 35 (34th unique creature): Dơi Hang Đá (cave_bat.png 42x30) — màng cánh dơi gân xương, tai nhọn & mắt đỏ
	var bt := _new_img(42, 30)
	_poly_tri(bt, Vector2(20, 16), Vector2(4, 7), Vector2(15, 22), Color("361833"))
	_poly_tri(bt, Vector2(20, 16), Vector2(6, 9), Vector2(16, 20), Color("5e2d59"))
	_poly_tri(bt, Vector2(22, 16), Vector2(38, 7), Vector2(27, 22), Color("361833"))
	_poly_tri(bt, Vector2(22, 16), Vector2(36, 9), Vector2(26, 20), Color("5e2d59"))
	_line(bt, 20, 15, 4, 7, Color("7d4177"), 2)
	_line(bt, 22, 15, 38, 7, Color("7d4177"), 2)
	_line(bt, 12, 12, 13, 20, Color("291126"), 1)
	_line(bt, 30, 12, 29, 20, Color("291126"), 1)
	_ellipse(bt, 21, 17, 5.4, 5.2, Color("291126"))
	_ellipse(bt, 21, 16, 4.4, 4.2, Color("4a2346"))
	_ellipse(bt, 21, 14, 3.0, 2.2, Color("6e3768"))
	_poly_tri(bt, Vector2(16, 13), Vector2(17, 8), Vector2(19, 12), Color("5e2d59"))
	_poly_tri(bt, Vector2(23, 12), Vector2(25, 8), Vector2(26, 13), Color("5e2d59"))
	_rect(bt, 18, 15, 2, 2, Color("ff3b5c"))
	_rect(bt, 22, 15, 2, 2, Color("ff3b5c"))
	_pset(bt, 18, 15, Color("ffd166"))
	_pset(bt, 22, 15, Color("ffd166"))
	_pset(bt, 19, 19, Color.WHITE)
	_pset(bt, 23, 19, Color.WHITE)
	_save_creature_with_sheet(bt, "cave_bat", "flyer")


# --- 15. Cửa Hàng Súng Đạn, 5 Khẩu Súng Thép-Gỗ Chân Thực, Đạn & Xu (64x64) ---

## Tạo icon 64x64 sắc nét bằng cách phóng 2x Nearest và căn nghiêng/giữa từ sprite súng gốc
func _gun_to_icon64(gun_raw: Image, scale_f: int = 2, rot_deg: float = -24.0) -> Image:
	var ic := _new_img(64, 64)
	var gw := gun_raw.get_width()
	var gh := gun_raw.get_height()
	var rad := deg_to_rad(rot_deg)
	var ca := cos(-rad)
	var sa := sin(-rad)
	var cx_src := float(gw) * 0.5
	var cy_src := float(gh) * 0.5
	for y in range(4, 60):
		for x in range(4, 60):
			var dx := (float(x) - 32.0) / float(scale_f)
			var dy := (float(y) - 32.0) / float(scale_f)
			var sx := int(round(dx * ca - dy * sa + cx_src))
			var sy := int(round(dx * sa + dy * ca + cy_src))
			if sx >= 0 and sx < gw and sy >= 0 and sy < gh:
				var c := gun_raw.get_pixel(sx, sy)
				if c.a > 0.2:
					ic.set_pixel(x, y, c)
	return ic


func _bake_guns_and_shop() -> void:
	print("  -- Baking realistic Gun Shop, 5 firearms, 3 ammo types, Coin & Crosshair --")
	# Bảng màu thép súng (Blued Gunmetal Steel 5 sắc độ) & gỗ óc chó (Oiled Walnut 4 sắc độ)
	var st_blk := Color("1c2029")
	var st_dk := Color("333b4a")
	var st_md := Color("556178")
	var st_lt := Color("8897b3")
	var st_sp := Color("cfd9ed")
	var wd_dk := Color("3b2110")
	var wd_md := Color("693b1d")
	var wd_lt := Color("995a30")
	var wd_hi := Color("c7824e")
	var br_dk := Color("8f6214")
	var br_md := Color("d69e2e")
	var br_lt := Color("ffe07d")

	# 1. Súng lục M1911 (gun_pistol.png 26x16, grip_x=8, barrel_y=4)
	var pis := _new_img(26, 16)
	# Tay cầm gỗ óc chó nhám + băng đạn đế thép + vành cò
	_line(pis, 8, 6, 6, 13, st_dk, 5)
	_line(pis, 8, 7, 6, 12, wd_md, 3)
	_line(pis, 8, 7, 7, 11, wd_lt, 1)
	_rect(pis, 4, 13, 5, 1, st_md)              # đế băng đạn
	_rect(pis, 10, 7, 4, 3, st_blk)             # vành bảo vệ cò
	_rect(pis, 11, 8, 2, 1, Color(0, 0, 0, 0))  # khe cò rỗng thật
	_pset(pis, 11, 7, br_md)                    # cò súng
	# Khung trượt thép (Slide) + rãnh kéo + cửa thoát vỏ đạn + thước ngắm
	_rect(pis, 5, 3, 19, 4, st_dk)
	_rect(pis, 6, 3, 17, 2, st_md)
	_rect(pis, 7, 3, 15, 1, st_lt)              # sống sáng trên nòng
	_rect(pis, 13, 4, 3, 1, st_sp)              # cửa thoát vỏ đạn bạc bóng
	for sx in [6, 8]:
		_line(pis, sx, 4, sx, 5, st_blk, 1)     # khía kéo khóa nòng
	_pset(pis, 4, 4, st_md)                     # búa đập
	_pset(pis, 6, 2, st_lt)                     # thước ngắm sau
	_pset(pis, 22, 2, st_sp)                    # đầu ruồi trước
	_rect(pis, 23, 4, 2, 2, st_blk)             # lỗ đầu nòng
	_save_asset(_outline(pis), "gun_pistol.png")
	_save_icon64(_gun_to_icon64(pis, 2, -26.0), "item_pistol.png")

	# 2. Tiểu liên Uzi (gun_smg.png 30x18, grip_x=11, barrel_y=5)
	var smg := _new_img(30, 18)
	# Báng gấp kim loại phía sau
	_line(smg, 3, 6, 7, 5, st_dk, 2)
	_pset(smg, 2, 7, st_md)
	# Tay cầm giữa + băng đạn thẳng dài nhô xuống dưới đặc trưng Uzi
	_rect(smg, 10, 8, 5, 5, st_dk)
	_rect(smg, 11, 8, 3, 4, wd_dk)
	_rect(smg, 11, 12, 3, 5, st_md)             # băng đạn dài 30 viên
	_rect(smg, 12, 12, 1, 4, st_lt)
	_rect(smg, 15, 8, 3, 3, st_blk)             # vành cò
	_pset(smg, 16, 8, br_md)
	# Thân hộp dập thép vuông vắn + núm lên đạn đỉnh + ốp lót tay & nòng ngắn
	_rect(smg, 6, 4, 17, 5, st_dk)
	_rect(smg, 7, 4, 15, 3, st_md)
	_rect(smg, 8, 4, 13, 1, st_lt)
	_rect(smg, 13, 2, 3, 2, st_md)              # núm kéo khoá nòng trên đỉnh
	_pset(smg, 14, 2, st_sp)
	_rect(smg, 17, 6, 5, 3, st_blk)             # ốp lót tay khía
	_rect(smg, 23, 5, 5, 2, st_md)              # đai ốc & nòng thép
	_pset(smg, 24, 5, st_sp)
	_pset(smg, 7, 3, st_lt)
	_pset(smg, 21, 3, st_sp)
	_save_asset(_outline(smg), "gun_smg.png")
	_save_icon64(_gun_to_icon64(smg, 2, -25.0), "item_smg.png")

	# 3. Súng săn Pump-Action (gun_shotgun.png 42x16, grip_x=18, barrel_y=4)
	var shg := _new_img(42, 16)
	# Báng gỗ óc chó cổ điển + đệm vai cao su đen
	_poly_tri(shg, Vector2(2, 8), Vector2(2, 13), Vector2(14, 7), wd_dk)
	_poly_tri(shg, Vector2(3, 8), Vector2(14, 7), Vector2(14, 10), wd_md)
	_line(shg, 4, 9, 13, 7, wd_lt, 2)
	_line(shg, 2, 8, 2, 13, st_blk, 2)          # đệm báng
	_line(shg, 14, 7, 17, 9, wd_md, 3)          # cổ báng cầm tay
	# Hộp khoá nòng thép + cửa nạp đạn bạc
	_rect(shg, 15, 4, 9, 5, st_dk)
	_rect(shg, 16, 4, 8, 3, st_md)
	_rect(shg, 16, 4, 7, 1, st_lt)
	_rect(shg, 18, 5, 3, 2, st_sp)              # cửa thoát vỏ ghém
	_rect(shg, 17, 9, 3, 2, st_blk)             # vành cò
	_pset(shg, 18, 9, br_md)
	# Nòng dài trên + ống đạn dưới + tay kéo Pump gỗ có rãnh khía
	_rect(shg, 24, 3, 16, 2, st_md)             # nòng trên
	_rect(shg, 24, 3, 15, 1, st_lt)
	_rect(shg, 24, 5, 13, 2, st_dk)             # ống chứa đạn ghém dưới
	_rect(shg, 26, 5, 8, 4, wd_md)              # ốp tay kéo Pump gỗ
	_rect(shg, 26, 6, 8, 2, wd_lt)
	for px in [27, 29, 31, 33]:
		_line(shg, px, 5, px, 8, wd_dk, 1)      # rãnh chống trượt tay kéo
	_pset(shg, 39, 2, br_lt)                    # hạt ngắm đồng đầu nòng
	_save_asset(_outline(shg), "gun_shotgun.png")
	_save_icon64(_gun_to_icon64(shg, 1, -24.0), "item_shotgun.png")

	# 4. Súng trường AK-47 (gun_rifle.png 44x18, grip_x=19, barrel_y=5)
	var ak := _new_img(44, 18)
	# Báng gỗ AK + tay cầm gỗ + băng đạn cong hình quả chuối đặc trưng
	_poly_tri(ak, Vector2(2, 7), Vector2(2, 12), Vector2(13, 6), wd_dk)
	_poly_tri(ak, Vector2(3, 7), Vector2(13, 6), Vector2(13, 9), wd_md)
	_line(ak, 4, 8, 12, 6, wd_lt, 2)
	_line(ak, 2, 7, 2, 12, st_blk, 1)
	_line(ak, 15, 9, 14, 14, wd_md, 3)          # tay cầm sau
	_line(ak, 15, 9, 14, 13, wd_lt, 1)
	# Băng đạn cong cam-thép Bakelite
	_line(ak, 22, 9, 24, 14, Color("9e4718"), 4)
	_line(ak, 24, 14, 27, 16, Color("c45b22"), 3)
	_line(ak, 22, 10, 25, 15, Color("e07838"), 1)
	# Thân hộp khoá nòng thép + nắp che bụi có gân
	_rect(ak, 13, 4, 13, 5, st_dk)
	_rect(ak, 14, 4, 11, 3, st_md)
	_rect(ak, 15, 4, 9, 1, st_lt)
	_pset(ak, 20, 6, st_sp)                     # tay kéo bệ khoá nòng
	_rect(ak, 17, 9, 3, 2, st_blk)
	# Ốp lót tay gỗ đôi + ống trích khí + nòng & thước ngắm chữ A đầu nòng
	_rect(ak, 26, 4, 8, 5, wd_dk)
	_rect(ak, 26, 5, 8, 3, wd_lt)
	_rect(ak, 26, 4, 8, 1, wd_hi)
	_rect(ak, 34, 4, 4, 2, st_dk)               # khâu trích khí chéo
	_rect(ak, 34, 6, 8, 2, st_md)               # nòng chính
	_rect(ak, 34, 6, 7, 1, st_lt)
	_poly_tri(ak, Vector2(39, 6), Vector2(40, 2), Vector2(41, 6), st_dk) # chân đầu ruồi chữ A
	_pset(ak, 40, 2, st_sp)
	_pset(ak, 25, 3, st_lt)                     # thước ngắm sau
	_save_asset(_outline(ak), "gun_rifle.png")
	_save_icon64(_gun_to_icon64(ak, 1, -24.0), "item_rifle.png")

	# 5. Súng bắn tỉa Kar98k Ống Ngắm (gun_sniper.png 52x18, grip_x=21, barrel_y=5)
	var snp := _new_img(52, 18)
	# Thân gỗ dài nguyên khối cổ điển từ báng tới nửa thân nòng
	_poly_tri(snp, Vector2(2, 8), Vector2(2, 14), Vector2(16, 7), wd_dk)
	_poly_tri(snp, Vector2(3, 8), Vector2(16, 7), Vector2(16, 11), wd_md)
	_line(snp, 4, 9, 15, 7, wd_lt, 2)
	_line(snp, 2, 8, 2, 14, st_blk, 2)
	_rect(snp, 16, 6, 20, 4, wd_dk)
	_rect(snp, 16, 6, 20, 3, wd_md)
	_rect(snp, 17, 6, 18, 1, wd_lt)
	_rect(snp, 29, 6, 2, 4, st_dk)              # đai thép kẹp thân gỗ
	# Nòng bắn tỉa siêu dài + chụp bù giật đầu nòng (Muzzle Brake)
	_rect(snp, 18, 5, 30, 2, st_md)
	_rect(snp, 18, 5, 29, 1, st_lt)
	_rect(snp, 47, 4, 3, 4, st_dk)              # đầu bù giật lớn
	_pset(snp, 48, 4, st_lt)
	# Cần lên đạn Bolt-Action bạc + cò súng
	_line(snp, 21, 7, 20, 9, st_sp, 2)
	_pset(snp, 19, 9, Color.WHITE)
	_rect(snp, 20, 10, 3, 2, st_blk)
	_pset(snp, 21, 10, br_lt)
	# Ống ngắm quang học gắn trên thân súng (Telescopic Scope có thấu kính xanh ngọc)
	_rect(snp, 19, 3, 2, 3, st_dk)              # chân kính sau
	_rect(snp, 27, 3, 2, 3, st_dk)              # chân kính trước
	_rect(snp, 16, 2, 15, 2, st_blk)            # thân ống ngắm
	_rect(snp, 17, 2, 13, 1, st_md)
	_rect(snp, 15, 1, 2, 3, st_dk)              # thị kính sau
	_rect(snp, 30, 1, 3, 3, st_dk)              # vật kính trước loe to
	_rect(snp, 32, 1, 1, 3, Color("64dfdf"))    # ánh phản quang thấu kính
	_pset(snp, 23, 1, br_md)                    # núm chỉnh tâm ngắm
	_save_asset(_outline(snp), "gun_sniper.png")
	_save_icon64(_gun_to_icon64(snp, 1, -24.0), "item_sniper.png")

	# --- Phóng to 5 icon súng 64x64 bằng bản vẽ chéo độ phân giải cao (56x56 full khung!) ---
	# Vẽ lại 5 icon súng ở tỷ lệ 64x64 chi tiết để lên Hotbar & Cửa Hàng to rõ, sắc nét như bộ 58 icon B4
	for entry in [
		["item_pistol.png", pis, 2.2],
		["item_smg.png", smg, 2.0],
		["item_shotgun.png", shg, 1.48],
		["item_rifle.png", ak, 1.44],
		["item_sniper.png", snp, 1.24],
	]:
		var ic_g := _new_img(64, 64)
		var src_g: Image = entry[1]
		var sf: float = float(entry[2])
		var gw := src_g.get_width()
		var gh := src_g.get_height()
		var rad := deg_to_rad(-28.0)
		var ca := cos(-rad)
		var sa := sin(-rad)
		for y in range(4, 60):
			for x in range(4, 60):
				var dx := (float(x) - 32.0) / sf
				var dy := (float(y) - 32.0) / sf
				var sx := int(round(dx * ca - dy * sa + float(gw) * 0.5))
				var sy := int(round(dx * sa + dy * ca + float(gh) * 0.5))
				if sx >= 0 and sx < gw and sy >= 0 and sy < gh:
					var c := src_g.get_pixel(sx, sy)
					if c.a > 0.2:
						ic_g.set_pixel(x, y, c)
		_save_icon64(ic_g, String(entry[0]))

	# 6. Đồng Xu Vàng (item_coin.png 64x64) — chồng xu vàng khắc ngôi sao lấp lánh
	var ic_coin := _new_img(64, 64)
	# Đồng xu phụ phía sau tạo chiều sâu
	_ellipse(ic_coin, 24, 36, 15, 15, Color("7a510c"))
	_ellipse(ic_coin, 24, 35, 13, 13, br_dk)
	_ellipse(ic_coin, 23, 34, 10, 10, br_md)
	# Đồng xu chính to sáng ở tiền cảnh
	_ellipse(ic_coin, 36, 31, 18, 18, Color("7a510c"))
	_ellipse(ic_coin, 36, 30, 16.5, 16.5, br_dk)
	_ellipse(ic_coin, 35, 29, 14.5, 14.5, Color("f0b429"))
	_ellipse(ic_coin, 35, 29, 11.5, 11.5, br_dk)
	_ellipse(ic_coin, 35, 29, 10.0, 10.0, Color("ffd166"))
	# Viền ánh kim trắng vàng & biểu tượng ngôi sao chạm nổi giữa đồng xu
	_line(ic_coin, 26, 18, 34, 15, Color("fff6cc"), 3)
	_rect(ic_coin, 34, 22, 3, 14, Color("fff3b0"))
	_rect(ic_coin, 29, 27, 13, 4, Color("fff3b0"))
	_rect(ic_coin, 35, 23, 2, 12, Color("b87d14"))
	_rect(ic_coin, 24, 19, 3, 3, Color.WHITE)
	_save_icon64(ic_coin, "item_coin.png")

	# 7. Đạn súng lục (item_ammo_pistol.png 64x64) — 3 viên đạn đồng 9mm/.45 đầu đồng đỏ FMJ
	var ic_ap := _new_img(64, 64)
	for cx in [18, 32, 46]:
		var oy := 2 if cx != 32 else 0
		# Vỏ đồng thau sáng bóng
		_rect(ic_ap, cx - 5, 26 + oy, 10, 26, br_dk)
		_rect(ic_ap, cx - 4, 26 + oy, 7, 25, br_md)
		_rect(ic_ap, cx - 3, 27 + oy, 3, 23, br_lt)
		_rect(ic_ap, cx - 5, 49 + oy, 10, 3, br_dk) # gờ móc vỏ đạn
		# Đầu đạn đồng đỏ bo tròn (FMJ)
		_ellipse(ic_ap, cx, 24 + oy, 4.8, 7.5, Color("8f411d"))
		_ellipse(ic_ap, cx - 0.5, 24 + oy, 3.6, 6.5, Color("cf6a38"))
		_rect(ic_ap, cx - 2, 20 + oy, 2, 5, Color("ffad80"))
	_save_icon64(ic_ap, "item_ammo_pistol.png")

	# 8. Đạn ghém Shotgun (item_ammo_shell.png 64x64) — 2 quả đạn ghém vỏ nhựa đỏ đế đồng cao
	var ic_sh := _new_img(64, 64)
	for cx in [23, 41]:
		var oy := 0 if cx == 23 else 3
		# Thân vỏ nhựa đỏ có gân dọc
		_rect(ic_sh, cx - 7, 13 + oy, 14, 26, Color("8c1c24"))
		_rect(ic_sh, cx - 6, 14 + oy, 11, 24, Color("d62839"))
		_rect(ic_sh, cx - 4, 14 + oy, 3, 24, Color("ff6b7a"))
		_line(ic_sh, cx, 15 + oy, cx, 37 + oy, Color("9e1f28"), 1)
		_line(ic_sh, cx + 4, 15 + oy, cx + 4, 37 + oy, Color("9e1f28"), 1)
		_rect(ic_sh, cx - 6, 12 + oy, 12, 2, Color("6b141a")) # mép gấp sao đầu đạn
		# Đế đồng cao (High-Brass Base)
		_rect(ic_sh, cx - 7, 39 + oy, 14, 13, br_dk)
		_rect(ic_sh, cx - 6, 39 + oy, 11, 11, br_md)
		_rect(ic_sh, cx - 4, 40 + oy, 3, 10, br_lt)
		_rect(ic_sh, cx - 8, 50 + oy, 16, 3, br_dk)
	_save_icon64(ic_sh, "item_ammo_shell.png")

	# 9. Đạn trường / bắn tỉa 7.62mm (item_ammo_rifle.png 64x64) — 3 viên đạn nhọn cổ chai trên kẹp thép
	var ic_rf := _new_img(64, 64)
	# Thanh kẹp đạn thép (Stripper Clip) dưới đáy
	_rect(ic_rf, 10, 49, 44, 7, st_dk)
	_rect(ic_rf, 11, 50, 42, 4, st_md)
	_rect(ic_rf, 12, 50, 40, 2, st_lt)
	for cx in [19, 32, 45]:
		# Thân vỏ đồng cổ chai
		_rect(ic_rf, cx - 5, 29, 10, 20, br_dk)
		_rect(ic_rf, cx - 4, 29, 7, 20, br_md)
		_rect(ic_rf, cx - 3, 30, 2, 18, br_lt)
		# Cổ chai thuôn + đầu đạn nhọn xuyên giáp
		_rect(ic_rf, cx - 3, 23, 6, 6, br_md)
		_poly_tri(ic_rf, Vector2(cx, 8), Vector2(cx - 3, 23), Vector2(cx + 3, 23), Color("9e4720"))
		_poly_tri(ic_rf, Vector2(cx, 9), Vector2(cx - 2, 23), Vector2(cx + 1, 23), Color("e07b48"))
		_line(ic_rf, cx - 1, 12, cx - 1, 21, Color("ffc299"), 1)
	_save_icon64(ic_rf, "item_ammo_rifle.png")

	# 10. Tâm ngắm bắn súng chuẩn xác (ui_crosshair.png 32x32, hotspot 16,16)
	var xh := _new_img(32, 32)
	var xh_col := Color("ffe066")
	# 4 vạch ngắm + chấm tâm trắng vàng có viền đen nổi bật trên mọi nền đất/tuyết/đêm
	_rect(xh, 15, 3, 2, 7, xh_col)
	_rect(xh, 15, 22, 2, 7, xh_col)
	_rect(xh, 3, 15, 7, 2, xh_col)
	_rect(xh, 22, 15, 7, 2, xh_col)
	_rect(xh, 15, 15, 2, 2, Color.WHITE)
	_save_asset(_outline(xh, Color(0.06, 0.06, 0.09, 0.96)), "ui_crosshair.png")

	# 11. Toà nhà Cửa Hàng Súng Đạn Làng Bồ Câu (gun_shop.png 116x104)
	var gs := _new_img(116, 104)
	# Nền móng bậc đá xám vững chãi
	_rect(gs, 8, 82, 100, 15, st_blk)
	_rect(gs, 10, 83, 96, 12, Color("565e6e"))
	_rect(gs, 10, 83, 96, 3, Color("848e9f"))
	for sx in range(18, 102, 14):
		_line(gs, sx, 84, sx, 94, st_blk, 1)
	# Bậc tam cấp gỗ trước quầy
	_rect(gs, 40, 91, 36, 8, wd_dk)
	_rect(gs, 42, 92, 32, 5, wd_lt)

	# Vách gỗ cabin 4 cột trụ dày
	_rect(gs, 14, 44, 88, 40, wd_dk)
	_rect(gs, 16, 45, 84, 38, wd_md)
	for py in range(49, 82, 6):
		_line(gs, 16, py, 99, py, wd_dk, 1)
		_line(gs, 16, py + 1, 99, py + 1, wd_lt, 1)
	for px in [14, 96]:
		_rect(gs, px, 42, 6, 42, wd_dk)
		_rect(gs, px + 1, 43, 4, 40, wd_lt)

	# Ô quầy trưng bày súng rộng sáng đèn ấm ở mặt tiền
	_rect(gs, 25, 50, 48, 25, st_blk)
	_rect(gs, 27, 52, 44, 21, Color("38281c"))
	_rect(gs, 28, 53, 42, 19, Color("5c4028"))
	# Ánh đèn vàng ấm hắt trong tủ trưng bày + 2 khẩu súng treo trên giá gỗ
	_rect(gs, 29, 54, 40, 6, Color("ffb84d"))
	_rect(gs, 31, 55, 36, 3, Color("ffe8a3"))
	# Giá treo 2 khẩu súng trường nhỏ bên trong quầy
	_line(gs, 33, 62, 51, 62, st_lt, 2)
	_line(gs, 32, 63, 37, 64, wd_hi, 2)
	_line(gs, 36, 68, 56, 68, st_sp, 2)
	_line(gs, 35, 69, 40, 70, wd_hi, 2)
	# Người thợ súng đội mũ cao bồi đứng sau quầy!
	_ellipse(gs, 61, 61, 4.0, 4.0, Color("f0c29c"))
	_rect(gs, 56, 57, 10, 2, wd_dk)             # vành mũ thợ súng
	_rect(gs, 58, 55, 6, 2, wd_lt)
	_rect(gs, 57, 65, 8, 7, Color("2b4c7e"))    # áo gile xanh
	_pset(gs, 59, 61, OUT_LINE)
	_pset(gs, 62, 61, OUT_LINE)
	# Mặt bàn quầy gỗ dày phía trước
	_rect(gs, 23, 72, 52, 5, wd_dk)
	_rect(gs, 24, 73, 50, 3, wd_hi)

	# Cửa gỗ kho đạn bên phải + đèn lồng đồng treo sáng rực
	_rect(gs, 77, 53, 16, 30, wd_dk)
	_rect(gs, 79, 55, 12, 27, wd_lt)
	_line(gs, 85, 55, 85, 81, wd_dk, 1)
	_rect(gs, 88, 68, 2, 2, br_lt)              # nắm đấm đồng
	# Đèn lồng treo cạnh quầy
	_rect(gs, 21, 53, 3, 2, st_dk)
	_rect(gs, 20, 55, 5, 6, br_md)
	_rect(gs, 21, 56, 3, 4, Color("fff3b0"))

	# Mái tôn thép xanh đen giật cấp + mái hiên sọc đỏ-kem che quầy
	_poly_tri(gs, Vector2(6, 44), Vector2(58, 17), Vector2(110, 44), st_dk)
	_poly_tri(gs, Vector2(10, 43), Vector2(58, 19), Vector2(106, 43), st_md)
	for rx in range(16, 102, 8):
		_line(gs, 58, 19, rx, 43, st_blk, 1)
	_line(gs, 8, 44, 58, 18, st_lt, 2)
	_line(gs, 58, 18, 108, 44, st_dk, 2)
	# Mái hiên che nắng trước quầy
	for ax in range(22, 74, 6):
		var acol := Color("b83227") if ((ax / 6) % 2 == 0) else Color("f0e6d2")
		_rect(gs, ax, 45, 6, 6, acol)
		_rect(gs, ax, 50, 6, 2, acol.darkened(0.25))

	# Biển hiệu lớn trên nóc mái: khung gỗ bọc đồng + hình khẩu súng trường sáng rõ!
	_rect(gs, 31, 10, 54, 18, wd_dk)
	_rect(gs, 33, 12, 50, 14, Color("242b38"))
	_rect(gs, 33, 12, 50, 2, br_md)
	_rect(gs, 33, 24, 50, 2, br_md)
	# Hình khẩu súng trường vàng-bạc chạm nổi trên biển hiệu
	_poly_tri(gs, Vector2(38, 19), Vector2(38, 22), Vector2(46, 18), br_md)
	_rect(gs, 46, 17, 16, 3, st_sp)
	_rect(gs, 62, 17, 16, 2, Color.WHITE)
	_line(gs, 53, 20, 55, 23, br_lt, 2)         # băng đạn cong trên biển
	_rect(gs, 50, 15, 9, 2, br_lt)              # ống ngắm trên biển

	# Hòm đạn quân dụng & bia tập bắn dựng bên ngoài cửa hàng
	_rect(gs, 12, 76, 14, 10, Color("3a4f32"))  # thùng đạn xanh lính
	_rect(gs, 13, 77, 12, 8, Color("526e47"))
	_rect(gs, 14, 79, 10, 2, br_lt)
	# Bia tập bắn tròn đỏ-trắng bên phải
	_line(gs, 100, 82, 98, 92, wd_dk, 2)
	_line(gs, 104, 82, 106, 92, wd_dk, 2)
	_ellipse(gs, 102, 77, 7.0, 7.0, Color("e63946"))
	_ellipse(gs, 102, 77, 4.6, 4.6, Color("f8f9fa"))
	_ellipse(gs, 102, 77, 2.2, 2.2, Color("e63946"))

	_save_asset(_outline(gs), "gun_shop.png")


# --- 16. Mở rộng Hệ Sinh Thái: 9 Động Vật Mới (4-Frame) + 7 Cây Cối Mới ------

func _bake_extra_biodiversity() -> void:
	print("  -- Baking 9 new realistic 4-frame creatures & 7 new layered trees/plants --")

	# === A. 9 LOÀI ĐỘNG VẬT MỚI (4-FRAME SHEET + ẢNH GỐC) ===

	# 1. Bò Sữa Đốm (cow.png 48x40) — lông trắng đốm đen Holstein, sừng ngà, bầu sữa hồng & chuông cổ vàng
	var cow := _new_img(48, 40)
	_line(cow, 38, 19, 44, 28, Color("292b36"), 2) # đuôi bò
	_ellipse(cow, 44, 29, 2.2, 2.2, Color("1c1e26"))
	for lx in [19, 34]:
		_rect(cow, lx, 26, 4, 10, Color("b8b5c2"))
		_rect(cow, lx, 34, 4, 2, Color("2b2629"))
	for lx in [14, 29]:
		_rect(cow, lx, 26, 4, 10, Color("ebe8f0"))
		_rect(cow, lx + 1, 26, 2, 8, Color("ffffff"))
		_rect(cow, lx, 34, 4, 2, Color("3b3438"))
	_ellipse(cow, 27, 28, 4.2, 2.6, Color("f7b5c4")) # bầu sữa hồng
	_ellipse(cow, 25, 21, 13.5, 8.2, Color("d4d0db"))
	_ellipse(cow, 25, 19, 12.2, 6.8, Color("f7f5fa"))
	_ellipse(cow, 24, 16, 9.0, 3.6, Color("ffffff"))
	# Đốm đen đặc trưng bò sữa Holstein
	_ellipse(cow, 21, 18, 4.2, 3.4, Color("232530"))
	_ellipse(cow, 32, 20, 4.5, 3.6, Color("232530"))
	_ellipse(cow, 27, 14, 3.0, 2.2, Color("2d303d"))
	# Cổ + chuông cổ vàng + đầu + sừng + mõm hồng
	_ellipse(cow, 12, 16, 5.8, 5.2, Color("f7f5fa"))
	_ellipse(cow, 13, 14, 3.2, 2.8, Color("232530"))
	_rect(cow, 13, 21, 3, 3, Color("ffd166"))       # chuông cổ
	_ellipse(cow, 6, 18, 3.4, 2.8, Color("f7b5c4")) # mõm hồng
	_pset(cow, 4, 17, Color("8c4d5c"))
	_pset(cow, 6, 17, Color("8c4d5c"))
	_line(cow, 10, 11, 7, 7, Color("f0e6d2"), 2)    # sừng trái
	_line(cow, 14, 11, 17, 7, Color("d9ccb2"), 2)   # sừng phải
	_ellipse(cow, 16, 13, 2.8, 1.6, Color("f7b5c4"))
	_rect(cow, 8, 14, 2, 2, OUT_LINE)
	_pset(cow, 8, 14, Color.WHITE)
	_save_creature_with_sheet(cow, "cow", "quadruped")

	# 2. Ngựa Thảo Nguyên (horse.png 52x46) — lông nâu đỏ bóng, bờm & đuôi đen mượt, vệt trán trắng, cưỡi siêu nhanh!
	var hrs := _new_img(52, 46)
	# Đuôi dài đen mượt tung gió
	_line(hrs, 38, 22, 47, 29, Color("1f1816"), 4)
	_line(hrs, 40, 23, 48, 33, Color("382924"), 3)
	# 4 chân dài khoẻ có vớ trắng & móng đen
	for lx in [21, 36]:
		_rect(hrs, lx, 27, 3, 14, Color("5c2d18"))
		_rect(hrs, lx, 36, 3, 3, Color("d9d4cc"))
		_rect(hrs, lx, 39, 3, 2, Color("1f1c1d"))
	for lx in [17, 32]:
		_rect(hrs, lx, 27, 3, 14, Color("8f4624"))
		_rect(hrs, lx, 27, 1, 9, Color("b86137"))
		_rect(hrs, lx, 36, 3, 3, Color("f7f5f0"))
		_rect(hrs, lx, 39, 3, 2, Color("292526"))
	# Thân ngựa cơ bắp 3 tông nâu hạt dẻ
	_ellipse(hrs, 27, 23, 12.2, 6.8, Color("6e341a"))
	_ellipse(hrs, 27, 21, 11.0, 5.6, Color("9e4e27"))
	_ellipse(hrs, 26, 18, 8.2, 2.8, Color("c76f3e"))
	# Cổ cao + bờm đen dày + đầu thon + vệt sao trắng trên trán
	_line(hrs, 18, 21, 13, 11, Color("9e4e27"), 6)
	_line(hrs, 19, 19, 16, 9, Color("241b19"), 3)   # bờm cổ đen
	_ellipse(hrs, 10, 11, 5.2, 3.6, Color("a65229"))
	_ellipse(hrs, 6, 13, 3.0, 2.2, Color("853f1f"))
	_line(hrs, 6, 11, 10, 9, Color("ffffff"), 1)    # vệt trắng sống mũi
	_poly_tri(hrs, Vector2(11, 8), Vector2(13, 4), Vector2(14, 8), Color("853f1f"))
	_rect(hrs, 8, 10, 2, 2, OUT_LINE)
	_pset(hrs, 8, 10, Color.WHITE)
	_save_creature_with_sheet(hrs, "horse", "quadruped")

	# 3. Gấu Trúc Lớn (panda.png 44x38) — lông kem trắng & đai vai đen, tai tròn, mảng mắt đen dễ thương
	var pd := _new_img(44, 38)
	_ellipse(pd, 35, 22, 2.8, 2.6, Color("ffffff")) # đuôi trắng nhỏ
	for lx in [18, 30]:
		_rect(pd, lx, 25, 5, 9, Color("1a1b24"))
	for lx in [13, 25]:
		_rect(pd, lx, 25, 5, 9, Color("2b2d3b"))
		_rect(pd, lx + 1, 25, 2, 7, Color("3e4254"))
	# Thân tròn mập mạp có dải đai vai đen
	_ellipse(pd, 24, 21, 11.8, 8.2, Color("d4d0dc"))
	_ellipse(pd, 24, 19, 10.6, 7.0, Color("f5f3f7"))
	_ellipse(pd, 24, 17, 7.5, 4.0, Color("ffffff"))
	_ellipse(pd, 18, 20, 4.8, 7.6, Color("242633")) # đai vai đen
	_ellipse(pd, 17, 19, 3.2, 5.5, Color("363a4d"))
	# Đầu tròn trắng + tai tròn đen + mảng mắt đen + mũi đen
	_ellipse(pd, 11, 15, 6.4, 5.8, Color("ebe8f0"))
	_ellipse(pd, 10, 14, 5.4, 4.8, Color("ffffff"))
	_ellipse(pd, 8, 9, 2.6, 2.5, Color("242633"))
	_ellipse(pd, 15, 9, 2.6, 2.5, Color("242633"))
	_ellipse(pd, 8, 15, 2.4, 2.0, Color("1f212b"))  # mảng mắt trái
	_ellipse(pd, 13, 15, 2.2, 2.0, Color("1f212b")) # mảng mắt phải
	_pset(pd, 8, 14, Color.WHITE)
	_pset(pd, 13, 14, Color.WHITE)
	_ellipse(pd, 10, 17, 1.8, 1.2, Color("1f212b")) # mũi
	_save_creature_with_sheet(pd, "panda", "quadruped")

	# 4. Chim Công Ngũ Sắc (peacock.png 44x40) — cổ xanh hoàng gia & đuôi xoè quạt có mắt công ngọc lục bảo
	var pc := _new_img(44, 40)
	# Đuôi quạt lộng lẫy phía sau có 5 đốm mắt công vàng-ngọc
	_ellipse(pc, 29, 17, 12.0, 11.2, Color("145e4b"))
	_ellipse(pc, 29, 17, 10.2, 9.2, Color("228f6e"))
	_ellipse(pc, 28, 17, 7.6, 6.8, Color("3bbf8c"))
	for eye_pt: Vector2 in [Vector2(25, 10), Vector2(32, 9), Vector2(37, 14), Vector2(37, 21), Vector2(30, 24)]:
		_ellipse(pc, eye_pt.x, eye_pt.y, 2.4, 2.4, Color("f4a236"))
		_ellipse(pc, eye_pt.x, eye_pt.y, 1.5, 1.5, Color("2ec4b6"))
		_pset(pc, int(eye_pt.x), int(eye_pt.y), Color("14286e"))
	# Chân chim mảnh
	_line(pc, 15, 27, 14, 35, Color("8f6840"), 1)
	_line(pc, 12, 35, 16, 35, Color("8f6840"), 1)
	_line(pc, 19, 27, 18, 35, Color("b88b58"), 1)
	_line(pc, 16, 35, 21, 35, Color("b88b58"), 1)
	# Thân & cổ xanh coban óng ánh + mào vương miện
	_ellipse(pc, 18, 23, 7.2, 5.2, Color("153b8a"))
	_ellipse(pc, 17, 22, 6.0, 4.0, Color("2262c7"))
	_ellipse(pc, 20, 23, 4.2, 2.6, Color("1b4ea3"))
	_line(pc, 13, 21, 10, 12, Color("2262c7"), 4)
	_ellipse(pc, 10, 11, 3.8, 3.4, Color("2d7be8"))
	_line(pc, 10, 7, 11, 4, Color("3bf2c5"), 1)
	_line(pc, 12, 7, 14, 5, Color("ffd166"), 1)
	_poly_tri(pc, Vector2(4, 12), Vector2(7, 10), Vector2(7, 13), Color("e6b032"))
	_rect(pc, 8, 10, 2, 2, OUT_LINE)
	_pset(pc, 8, 10, Color.WHITE)
	_save_creature_with_sheet(pc, "peacock", "biped")

	# 5. Khủng Long Cổ Dài Brachiosaurus (brachiosaurus.png 68x64) — vóc dáng cao vút, da vảy vàng-rêu, cưỡi được!
	var brac := _new_img(68, 64)
	# Đuôi dài thuôn dần
	_line(brac, 46, 38, 64, 46, Color("4c6b3b"), 7)
	_line(brac, 46, 37, 63, 45, Color("729c56"), 4)
	# 4 chân cột trụ (chân trước cao hơn chân sau — đặc trưng Brachiosaurus!)
	for lx in [30, 46]:
		_rect(brac, lx, 40, 6, 18, Color("3e5930"))
		_rect(brac, lx, 56, 6, 2, Color("b8b09c"))
	for lx in [24, 40]:
		_rect(brac, lx, 38 if lx == 24 else 42, 6, 20 if lx == 24 else 16, Color("5c8246"))
		_rect(brac, lx + 1, 38 if lx == 24 else 42, 2, 16 if lx == 24 else 13, Color("84b366"))
		_rect(brac, lx, 56, 6, 2, Color("f0ead8"))
	# Thân vòm nghiêng cao về phía vai + bụng kem + đốm vảy
	_ellipse(brac, 36, 36, 14.5, 9.8, Color("4c6b3b"))
	_ellipse(brac, 35, 34, 13.0, 8.2, Color("729c56"))
	_ellipse(brac, 33, 30, 9.5, 4.4, Color("99c774"))
	_ellipse(brac, 36, 42, 10.0, 3.0, Color("d4deb0"))
	for sp_pt in [Vector2i(30, 32), Vector2i(36, 31), Vector2i(41, 34), Vector2i(34, 36)]:
		_rect(brac, sp_pt.x, sp_pt.y, 2, 2, Color("4c6b3b"))
	# Cổ siêu cao vươn vút lên trời + đầu mào mũi tròn hiền lành
	_line(brac, 26, 31, 14, 11, Color("5c8246"), 9)
	_line(brac, 25, 30, 14, 11, Color("84b366"), 5)
	_line(brac, 24, 32, 15, 14, Color("d4deb0"), 2)
	_ellipse(brac, 11, 10, 6.0, 4.2, Color("84b366"))
	_ellipse(brac, 12, 7, 3.2, 2.5, Color("99c774")) # mào trán đặc trưng
	_ellipse(brac, 6, 11, 3.2, 2.2, Color("729c56"))
	_rect(brac, 9, 9, 2, 2, OUT_LINE)
	_pset(brac, 9, 9, Color("ffd166"))
	_save_creature_with_sheet(brac, "brachiosaurus", "quadruped")

	# 6. Tuần Lộc Bắc Cực (reindeer.png 50x46) — lông nâu bạc dày, cổ trắng xù, gạc nhánh lớn, cưỡi lướt tuyết!
	var rd := _new_img(50, 46)
	# Gạc tuần lộc phân nhánh rộng màu ngà băng
	_line(rd, 13, 13, 7, 4, Color("d9ceb8"), 2)
	_line(rd, 9, 8, 4, 7, Color("f5efe0"), 1)
	_line(rd, 11, 6, 13, 3, Color("f5efe0"), 1)
	_line(rd, 16, 13, 22, 4, Color("bfb49f"), 2)
	_line(rd, 19, 8, 25, 6, Color("e6dec8"), 1)
	for lx in [22, 36]:
		_rect(rd, lx, 28, 3, 13, Color("594c45"))
		_rect(rd, lx, 39, 3, 2, Color("292321"))
	for lx in [18, 32]:
		_rect(rd, lx, 28, 3, 13, Color("827168"))
		_rect(rd, lx, 39, 3, 2, Color("38302d"))
	_ellipse(rd, 27, 25, 11.2, 6.4, Color("6e5f57"))
	_ellipse(rd, 27, 23, 10.0, 5.2, Color("99877d"))
	_ellipse(rd, 26, 20, 7.5, 2.8, Color("bfb0a6"))
	_ellipse(rd, 38, 23, 3.0, 3.2, Color("f7f9fc")) # đuôi bông tuyết
	# Bờm cổ trắng dày đặc trưng Tuần lộc xứ lạnh
	_line(rd, 18, 24, 13, 14, Color("99877d"), 6)
	_ellipse(rd, 17, 22, 4.6, 5.2, Color("e6eef5"))
	_ellipse(rd, 16, 21, 3.4, 3.8, Color("ffffff"))
	_ellipse(rd, 11, 14, 5.0, 3.4, Color("a6958a"))
	_ellipse(rd, 5, 14, 1.8, 1.6, Color("d93240"))   # mũi đỏ ấm áp
	_rect(rd, 9, 13, 2, 2, OUT_LINE)
	_pset(rd, 9, 13, Color.WHITE)
	_save_creature_with_sheet(rd, "reindeer", "quadruped")

	# 7. Hồng Hạc Đầm Lầy (flamingo.png 40x48) — lông hồng san hô, cánh xếp đậm-nhạt, cổ S & mỏ cong chóp đen
	var fl := _new_img(40, 48)
	_line(fl, 25, 29, 27, 44, Color("c4546b"), 2)
	_line(fl, 24, 44, 29, 44, Color("c4546b"), 1)
	_line(fl, 21, 29, 19, 44, Color("f27c95"), 2)
	_line(fl, 16, 44, 21, 44, Color("f27c95"), 1)
	_ellipse(fl, 24, 24, 9.5, 6.4, Color("d64566"))
	_ellipse(fl, 23, 23, 8.6, 5.2, Color("ff7597"))
	_ellipse(fl, 22, 21, 6.2, 3.0, Color("ffadc2"))
	_ellipse(fl, 27, 24, 5.8, 3.4, Color("e65578"))
	_line(fl, 31, 25, 35, 28, Color("292530"), 2)   # chóp lông cánh đen
	_line(fl, 17, 22, 13, 15, Color("ff7597"), 4)
	_line(fl, 13, 15, 15, 9, Color("ff99b3"), 4)
	_ellipse(fl, 14, 9, 4.0, 3.4, Color("ff99b3"))
	_line(fl, 10, 9, 6, 10, Color("ffc2d1"), 3)
	_line(fl, 6, 10, 4, 13, Color("242029"), 2)     # mỏ cong chóp đen
	_rect(fl, 12, 8, 2, 2, OUT_LINE)
	_pset(fl, 12, 8, Color("ffd166"))
	_save_creature_with_sheet(fl, "flamingo", "biped")

	# 8. Rái Cá Sông (otter.png 40x24) — lông nâu ca cao mượt, bụng kem, đuôi lái dài & ria mép dễ thương
	var ot := _new_img(40, 24)
	_line(ot, 28, 14, 37, 15, Color("4a2c1a"), 4)
	_line(ot, 29, 14, 36, 14, Color("6e4328"), 2)
	_ellipse(ot, 20, 14, 10.2, 5.2, Color("4a2c1a"))
	_ellipse(ot, 20, 13, 9.0, 4.2, Color("7a4c2e"))
	_ellipse(ot, 19, 11, 6.4, 2.2, Color("9e6742"))
	_ellipse(ot, 19, 16, 7.2, 2.0, Color("e8d6be")) # bụng kem
	_ellipse(ot, 14, 18, 3.0, 2.0, Color("4a2c1a"))
	_ellipse(ot, 25, 18, 3.0, 2.0, Color("4a2c1a"))
	_ellipse(ot, 9, 12, 4.8, 4.0, Color("7a4c2e"))
	_ellipse(ot, 7, 13, 3.0, 2.2, Color("f0e2cc"))  # má kem
	_pset(ot, 5, 12, OUT_LINE)                      # mũi nhỏ
	_rect(ot, 8, 10, 2, 2, OUT_LINE)
	_pset(ot, 8, 10, Color.WHITE)
	_ellipse(ot, 12, 9, 1.8, 1.8, Color("5c3820"))  # tai tròn
	_save_creature_with_sheet(ot, "otter", "swimmer")

	# 9. Cá Heo Xanh (dolphin.png 52x28) — dáng khí động học xanh đại dương, vây lưng cong & bụng trắng bạc
	var dl := _new_img(52, 28)
	# Đuôi trăng khuyết
	_line(dl, 41, 15, 48, 9, Color("2b6ca3"), 4)
	_line(dl, 41, 16, 48, 22, Color("2b6ca3"), 4)
	# Vây lưng cong & vây ngực
	_poly_tri(dl, Vector2(22, 10), Vector2(28, 4), Vector2(31, 11), Color("2b6ca3"))
	_poly_tri(dl, Vector2(24, 10), Vector2(28, 6), Vector2(29, 10), Color("569cd6"))
	_line(dl, 20, 19, 25, 24, Color("2b6ca3"), 4)
	# Thân cá heo thon mượt
	_ellipse(dl, 26, 15, 15.0, 6.2, Color("2b6ca3"))
	_ellipse(dl, 26, 14, 13.6, 4.8, Color("4da3e0"))
	_ellipse(dl, 25, 12, 10.0, 2.4, Color("84c8f5"))
	_ellipse(dl, 25, 18, 11.5, 2.6, Color("edf7fc")) # bụng trắng bạc
	# Mõm cá heo cười thân thiện
	_ellipse(dl, 9, 16, 5.2, 2.4, Color("4da3e0"))
	_ellipse(dl, 8, 17, 4.0, 1.4, Color("edf7fc"))
	_rect(dl, 13, 14, 2, 2, OUT_LINE)
	_pset(dl, 13, 14, Color.WHITE)
	_save_creature_with_sheet(dl, "dolphin", "swimmer")

	# === B. 7 LOÀI CÂY CỐI & THỰC VẬT MỚI + QUẢ CHUỐI (64x64) ===

	# 1. Cây Hoa Anh Đào (cherry_tree.png 68x86)
	var ch := _new_img(68, 86)
	_draw_bark_trunk(ch, 34, 48, 79, 5.0, 7.0, Color("2e1924"), Color("4a2838"), Color("693a4f"), Color("874f68"), false)
	var pk_dp := Color("7a1c48"); var pk_dk := Color("b8326d"); var pk_md := Color("eb659e"); var pk_lt := Color("ffa6c9"); var pk_sp := Color("ffe6f0")
	_draw_leaf_bough(ch, 19, 41, 13, 10, pk_dp, pk_dk, pk_md, pk_lt, pk_sp, 501)
	_draw_leaf_bough(ch, 49, 41, 13, 10, pk_dp, pk_dk, pk_md, pk_lt, pk_sp, 502)
	_draw_leaf_bough(ch, 34, 43, 15, 11, pk_dp, pk_dk, pk_md, pk_lt, pk_sp, 503)
	_draw_leaf_bough(ch, 22, 28, 14, 11, pk_dp, pk_dk, pk_md, pk_lt, pk_sp, 504)
	_draw_leaf_bough(ch, 46, 29, 14, 11, pk_dp, pk_dk, pk_md, pk_lt, pk_sp, 505)
	_draw_leaf_bough(ch, 34, 20, 15, 12, pk_dp, pk_dk, pk_md, pk_lt, pk_sp, 506)
	# Cánh hoa rơi lấm tấm quanh gốc cây
	for pt_p in [Vector2i(20, 79), Vector2i(26, 81), Vector2i(43, 80), Vector2i(48, 78), Vector2i(36, 82)]:
		_rect(ch, pt_p.x, pt_p.y, 2, 2, pk_lt)
	_save_asset(_outline(ch), "cherry_tree.png")

	# 2. Cây Bạch Dương Vàng (birch_tree.png 62x86) — thân trắng vỏ sọc ngang đen + tán lá thu vàng rực
	var bc := _new_img(62, 86)
	_draw_bark_trunk(bc, 31, 46, 80, 4.0, 5.8, Color("8f949e"), Color("c8cdd6"), Color("e8ecf2"), Color("ffffff"), false)
	for by: int in [52, 57, 63, 68, 74]:
		var bx_off: int = -2 if (by % 2 == 0) else 0
		_rect(bc, 30 + bx_off, by, 4, 1, Color("2e313b"))
	var gd_dp := Color("6e3b12"); var gd_dk := Color("a65e18"); var gd_md := Color("db8c24"); var gd_lt := Color("f5be42"); var gd_sp := Color("ffeb99")
	_draw_leaf_bough(bc, 19, 39, 11, 9, gd_dp, gd_dk, gd_md, gd_lt, gd_sp, 511)
	_draw_leaf_bough(bc, 43, 39, 11, 9, gd_dp, gd_dk, gd_md, gd_lt, gd_sp, 512)
	_draw_leaf_bough(bc, 31, 41, 13, 10, gd_dp, gd_dk, gd_md, gd_lt, gd_sp, 513)
	_draw_leaf_bough(bc, 22, 27, 12, 10, gd_dp, gd_dk, gd_md, gd_lt, gd_sp, 514)
	_draw_leaf_bough(bc, 40, 27, 12, 10, gd_dp, gd_dk, gd_md, gd_lt, gd_sp, 515)
	_draw_leaf_bough(bc, 31, 18, 13, 11, gd_dp, gd_dk, gd_md, gd_lt, gd_sp, 516)
	_save_asset(_outline(bc), "birch_tree.png")

	# 3. Khóm Tre Trúc Xanh (bamboo_clump.png 54x86 & bamboo_stump.png 46x28)
	var bm := _new_img(54, 86)
	var stalks := [[17, 80, 14, 14], [24, 81, 23, 8], [30, 81, 31, 11], [37, 80, 40, 18], [27, 82, 27, 16]]
	for st_i in stalks.size():
		var s: Array = stalks[st_i]
		var x0: int = s[0]; var y0: int = s[1]; var x1: int = s[2]; var y1: int = s[3]
		_line(bm, x0, y0, x1, y1, Color("1f5932"), 4)
		_line(bm, x0, y0, x1, y1, Color("46a354"), 2)
		_line(bm, x0 - 1, y0, x1 - 1, y1, Color("84de7c"), 1)
		for ny in range(y1 + 8, y0, 10):
			var u := float(ny - y1) / maxf(1.0, float(y0 - y1))
			var nx := int(round(lerpf(float(x1), float(x0), u)))
			_rect(bm, nx - 2, ny, 5, 1, Color("143d22"))
			_rect(bm, nx - 2, ny + 1, 5, 1, Color("b8f5a6"))
			# Nhánh lá trúc mảnh toả 2 bên đốt tre
			if ny < 54:
				var dir_s := -1 if (ny + st_i) % 2 == 0 else 1
				_line(bm, nx, ny, nx + dir_s * 9, ny + 3, Color("2d7d43"), 2)
				_line(bm, nx + dir_s * 2, ny - 1, nx + dir_s * 10, ny + 1, Color("66c96b"), 1)
				_line(bm, nx, ny + 1, nx + dir_s * 7, ny + 6, Color("3fa352"), 1)
	_save_asset(_outline(bm), "bamboo_clump.png")

	var bms := _new_img(46, 28)
	for bx: int in [14, 20, 26, 32]:
		var bh: int = 10 + (bx % 3) * 2
		_rect(bms, bx - 2, 24 - bh, 5, bh, Color("24663b"))
		_rect(bms, bx - 1, 24 - bh, 3, bh, Color("4da858"))
		_ellipse(bms, bx, 24 - bh, 2.5, 1.3, Color("d8e8b0"))
		_pset(bms, bx, 24 - bh, Color("24663b"))
	_save_asset(_outline(bms), "bamboo_stump.png")

	# 4. Cây Chuối Rừng (banana_tree.png & banana_tree_picked.png 68x86) + item_banana.png (64x64)
	for with_bananas in [true, false]:
		var bn := _new_img(68, 86)
		_draw_bark_trunk(bn, 34, 40, 80, 4.4, 6.2, Color("2e5226"), Color("4a7836"), Color("6c9e4c"), Color("94c468"), false)
		for ry in [48, 56, 64, 72]:
			_line(bn, 30, ry, 38, ry - 2, Color("2e5226"), 1)
		var btop := Vector2(34, 39)
		for ang in [-2.85, -2.35, -1.85, -1.30, -0.75, -0.25, 0.25]:
			var prev := btop
			for s in range(1, 27):
				var ft := float(s) / 26.0
				var cur := Vector2(btop.x + cos(ang) * s * 1.15, btop.y + sin(ang) * s * 0.80 + ft * ft * 13.0)
				var lw := int(round(sin(ft * PI) * 4.5 + 1.5))
				var lc := Color("1f6332") if ft > 0.6 else (Color("3ba34d") if (s % 4 != 0) else Color("6bd164"))
				_line(bn, int(prev.x), int(prev.y), int(cur.x), int(cur.y), lc, lw)
				_line(bn, int(prev.x), int(prev.y), int(cur.x), int(cur.y), Color("96eb83"), 1)
				prev = cur
		if with_bananas:
			# Buồng chuối chín vàng rực + bắp chuối tím rủ xuống dưới tán
			_line(bn, 36, 41, 41, 51, Color("3ba34d"), 2)
			for by in [43, 46, 49]:
				_ellipse(bn, 41, by, 4.6, 2.2, Color("d99a16"))
				_ellipse(bn, 40, by - 0.5, 3.8, 1.5, Color("ffe052"))
				_pset(bn, 39, by - 1, Color("fff7b8"))
			_ellipse(bn, 42, 54, 2.4, 3.4, Color("7a2448")) # hoa bắp chuối tím
		_save_asset(_outline(bn), "banana_tree.png" if with_bananas else "banana_tree_picked.png")

	# Icon Chuối rừng (item_banana.png 64x64)
	var ic_bn := _new_img(64, 64)
	_rect(ic_bn, 17, 13, 8, 7, Color("593b18")) # cuống nải chuối
	_rect(ic_bn, 19, 14, 4, 5, Color("8a612c"))
	for off: Vector2 in [Vector2(-4, 0), Vector2(4, 3), Vector2(11, 7)]:
		for i in range(28):
			var t := float(i) / 27.0
			var bx := int(round(19.0 + off.x + t * 24.0 + sin(t * PI) * 5.0))
			var by := int(round(20.0 + off.y + t * 25.0 - sin(t * PI) * 8.0))
			var r := sin(t * PI) * 4.5 + 1.8
			_ellipse(ic_bn, bx, by + 1, r, r, Color("c48512"))
			_ellipse(ic_bn, bx, by, r * 0.85, r * 0.85, Color("ffd147"))
			if i > 6 and i < 22:
				_pset(ic_bn, bx - 1, by - 1, Color("fff7b8"))
	_save_icon64(ic_bn, "item_banana.png")

	# 5. Cây Tuế Cổ Đại (cycad_tree.png 62x74) — thân vảy kim cương + vương miện lá nhọn & nón vàng
	var cyc := _new_img(62, 74)
	_draw_bark_trunk(cyc, 31, 40, 68, 6.2, 8.2, Color("331f12"), Color("593722"), Color("7d5033"), Color("a36c48"), false)
	for dy in range(44, 66, 4):
		for dx in range(26, 37, 4):
			_pset(cyc, dx + ((dy / 4) % 2) * 2, dy, Color("29170d"))
	var ctop := Vector2(31, 37)
	for ang in [-2.95, -2.50, -2.05, -1.55, -1.10, -0.65, -0.20, 0.25]:
		var prev := ctop
		for s in range(1, 24):
			var ft := float(s) / 23.0
			var cur := Vector2(ctop.x + cos(ang) * s * 1.12, ctop.y + sin(ang) * s * 0.95 + ft * ft * 8.0)
			_line(cyc, int(prev.x), int(prev.y), int(cur.x), int(cur.y), Color("1f593b"), 2)
			if s >= 3 and s % 2 == 0:
				var perp := Vector2(-sin(ang), cos(ang)) * lerpf(4.0, 1.0, ft)
				_line(cyc, int(cur.x - perp.x), int(cur.y - perp.y), int(cur.x + perp.x), int(cur.y + perp.y), Color("368f5c") if ft > 0.45 else Color("68c982"), 1)
			prev = cur
	_ellipse(cyc, 31, 34, 4.0, 5.2, Color("c48512")) # nón hạt cổ đại vàng
	_ellipse(cyc, 30, 33, 2.8, 3.8, Color("ffd166"))
	_save_asset(_outline(cyc), "cycad_tree.png")

	# 6. Khóm Sen Hồng Đầm Lầy (lotus_patch.png 48x42)
	var lt := _new_img(48, 42)
	_ellipse(lt, 24, 31, 18.0, 6.5, Color("245b6e"))
	_ellipse(lt, 24, 30, 15.0, 4.8, Color("3c8da3"))
	# 3 lá sen xanh tròn có gân lá
	for pad in [[14, 28, 7.5, 4.5], [34, 29, 7.0, 4.2], [24, 33, 8.5, 4.8]]:
		_ellipse(lt, pad[0], pad[1], pad[2], pad[3], Color("1d5c38"))
		_ellipse(lt, pad[0], pad[1] - 0.6, pad[2] - 1.2, pad[3] - 0.8, Color("3ca35c"))
		_pset(lt, int(pad[0]), int(pad[1]) - 1, Color("7ee089"))
	# 2 bông sen hồng nhiều cánh & nhụy vàng rực
	for flw_pt: Vector2 in [Vector2(18, 22), Vector2(31, 20)]:
		_line(lt, int(flw_pt.x), int(flw_pt.y) + 3, int(flw_pt.x), 30, Color("246e42"), 2)
		_ellipse(lt, flw_pt.x - 4, flw_pt.y + 1, 3.2, 2.2, Color("d63c6c"))
		_ellipse(lt, flw_pt.x + 4, flw_pt.y + 1, 3.2, 2.2, Color("d63c6c"))
		_ellipse(lt, flw_pt.x - 2, flw_pt.y - 1, 3.0, 3.6, Color("ff75a0"))
		_ellipse(lt, flw_pt.x + 2, flw_pt.y - 1, 3.0, 3.6, Color("ff75a0"))
		_ellipse(lt, flw_pt.x, flw_pt.y - 2, 2.6, 3.8, Color("ffc2d6"))
		_ellipse(lt, flw_pt.x, flw_pt.y, 2.2, 1.8, Color("ffd166"))
	_save_asset(_outline(lt), "lotus_patch.png")

	# 7. Bụi Quả Tuyết Bắc Cực (frost_bush.png 52x44) — lá xanh băng phủ sương & chùm quả tuyết phát sáng
	var fb_ice := _new_img(52, 44)
	_ellipse(fb_ice, 26, 37, 15.0, 4.0, Color("c4e3f7"))
	_draw_leaf_bough(fb_ice, 16, 28, 10, 8, Color("143645"), Color("22596e"), Color("3e8ba3"), Color("87d5eb"), Color("e8f9ff"), 531)
	_draw_leaf_bough(fb_ice, 36, 28, 10, 8, Color("143645"), Color("22596e"), Color("3e8ba3"), Color("87d5eb"), Color("e8f9ff"), 532)
	_draw_leaf_bough(fb_ice, 26, 22, 13, 10, Color("143645"), Color("22596e"), Color("3e8ba3"), Color("87d5eb"), Color("e8f9ff"), 533)
	for bp: Vector2 in [Vector2(15, 26), Vector2(19, 29), Vector2(26, 19), Vector2(30, 23), Vector2(36, 26), Vector2(23, 30)]:
		_ellipse(fb_ice, bp.x, bp.y + 0.5, 2.4, 2.4, Color("1e40af"))
		_ellipse(fb_ice, bp.x, bp.y, 2.2, 2.2, Color("38bdf8"))
		_pset(fb_ice, int(bp.x) - 1, int(bp.y) - 1, Color("ffffff"))
	_save_asset(_outline(fb_ice), "frost_bush.png")


# --- 16. Nâng cấp Địa Hình, Mặt Nước & Ánh Sáng NHƯ THẬT ---------------------

func _periodic_noise_64(lx: int, ly: int, freq_x: float, freq_y: float, phase: float) -> float:
	var ax := TAU * float(lx) / 64.0
	var ay := TAU * float(ly) / 64.0
	return sin(ax * freq_x + ay * freq_y + phase) * 0.5 + 0.5


func _hash2_periodic(lx: int, ly: int, period: int, seed_v: int) -> float:
	var px := posmod(lx, period)
	var py := posmod(ly, period)
	var v := sin(float(px) * 12.9898 + float(py) * 78.233 + float(seed_v) * 37.719) * 43758.5453
	return v - floorf(v)


func _bake_nhu_that_terrain_and_lighting() -> void:
	print("  -- Baking NHU THAT terrain (ground.png), seamless water.png & light_soft.png --")

	# 1) ground.png (256x256 Dual-Grid 4x4) — giữ nguyên 100% mặt nạ 16 hình Dual-Grid từ bản gốc
	var src_path := "D:/primal-lands/nhu-that/ban-goc/ground.png"
	if not FileAccess.file_exists(src_path):
		src_path = ProjectSettings.globalize_path("res://assets/ground.png")
	var orig := Image.load_from_file(src_path)
	if orig and orig.get_width() == 256 and orig.get_height() == 256:
		var gw := 256
		var gh := 256
		var is_grass_arr := PackedByteArray()
		is_grass_arr.resize(gw * gh)
		for y: int in range(gh):
			for x: int in range(gw):
				var c := orig.get_pixel(x, y)
				is_grass_arr[y * gw + x] = 1 if (c.g > c.r * 1.04) else 0

		var out_g := Image.create(gw, gh, false, Image.FORMAT_RGBA8)
		for y: int in range(gh):
			var ly := y % 64
			var sub_y0 := (y / 64) * 64
			for x: int in range(gw):
				var lx := x % 64
				var sub_x0 := (x / 64) * 64
				var g_here := is_grass_arr[y * gw + x] == 1

				# Khoảng cách tới biên cỏ-đất trong phạm vi 5px (giữ trong cùng ô 64x64 để biên Dual-Grid luôn khớp)
				var min_d := 6.0
				var grass_above := false
				var grass_left := false
				for dy: int in range(-4, 5):
					var ny := clampi(y + dy, sub_y0, sub_y0 + 63)
					for dx: int in range(-4, 5):
						var nx := clampi(x + dx, sub_x0, sub_x0 + 63)
						var g_n := is_grass_arr[ny * gw + nx] == 1
						if g_n != g_here:
							var d := sqrt(float(dx * dx + dy * dy))
							if d < min_d:
								min_d = d
							if not g_here and dy < 0 and abs(dx) <= 1 and d <= 3.6:
								grass_above = true
							if not g_here and dx < 0 and abs(dy) <= 1 and d <= 2.6:
								grass_left = true

				# Sóng hài tuần hoàn 64px (zero seam giữa mọi ô Dual-Grid)
				var n1 := _periodic_noise_64(lx, ly, 1.0, 1.0, 0.4) * 0.45 \
					+ _periodic_noise_64(lx, ly, 2.0, -1.0, 1.7) * 0.30 \
					+ _periodic_noise_64(lx, ly, 3.0, 2.0, 3.1) * 0.25
				var n2 := _periodic_noise_64(lx, ly, 4.0, 3.0, 2.3) * 0.5 \
					+ _periodic_noise_64(lx, ly, -5.0, 4.0, 0.9) * 0.5
				var h_micro := _hash2_periodic(lx / 2, ly / 2, 32, 11)
				var h_blade := _hash2_periodic(lx, ly, 64, 29)

				if g_here:
					# Thảm cỏ hữu cơ nhiều tầng sắc độ (từ xanh rêu sâu -> xanh lục ấm -> ngọn nắng non)
					var col := Color("438a46").lerp(Color("5da854"), clampf(n1 * 1.15, 0.0, 1.0))
					col = col.lerp(Color("34703b"), clampf((0.45 - n2) * 0.85, 0.0, 0.45))
					# Cụm ngọn cỏ dọc 2-3px tạo độ nổi thảm cỏ thật
					var blade_pat := _hash2_periodic(lx / 2, (ly + (lx % 2)) / 3, 32, 53)
					if blade_pat > 0.78:
						col = col.lerp(Color("78bf62"), 0.48)
					elif blade_pat < 0.16:
						col = col.lerp(Color("2b5e33"), 0.42)
					# Hạt micro tự nhiên
					col = col.lightened((h_blade - 0.5) * 0.05)

					# Mép bờ cỏ giáp đất: ngọn cỏ rìa tươi phía trên, rìa đậm có bóng ôm đất
					if min_d <= 1.6:
						col = Color("2b5e34").lerp(Color("3e7d42"), h_micro)
					elif min_d <= 3.0:
						col = col.lerp(Color("68b55c"), 0.28)
					out_g.set_pixel(x, y, col)
				else:
					# Nền cát phù sa / đất ấm tự nhiên (loại bỏ sắc cam nhựa phẳng #f9c28b)
					var col := Color("c89f72").lerp(Color("ddb98b"), clampf(n1 * 1.1, 0.0, 1.0))
					col = col.lerp(Color("b68b5e"), clampf((0.42 - n2) * 0.75, 0.0, 0.42))
					# Hạt cát mịn & sỏi nhỏ tuần hoàn 64px
					if h_micro > 0.90:
						col = col.lerp(Color("ead0aa"), 0.45)
					elif h_micro < 0.09:
						col = col.lerp(Color("8f6844"), 0.42)
					col = col.lightened((h_blade - 0.5) * 0.04)

					# Gờ đất rễ cỏ 3D (Turf Lip & Contact Shadow) ngay dưới bờ cỏ
					if grass_above and min_d <= 2.3:
						col = col.lerp(Color("5d4029"), 0.78)
					elif grass_above and min_d <= 3.8:
						col = col.darkened(0.22)
					elif grass_left and min_d <= 2.2:
						col = col.darkened(0.16)
					elif min_d <= 1.8:
						col = col.darkened(0.14)
					out_g.set_pixel(x, y, col)

		_save_asset(out_g, "ground.png")

	# 2) water.png (128x128, 2x2 tiles) — tuần hoàn hoàn hảo theo chu kỳ 64px & 128px, KHÔNG đường nối chữ thập
	var wt := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in range(128):
		var ay := TAU * float(y) / 64.0
		var ay2 := TAU * float(y) / 128.0
		for x: int in range(128):
			var ax := TAU * float(x) / 64.0
			var ax2 := TAU * float(x) / 128.0
			var w1 := sin(ax * 1.0 + ay * 1.0 + 0.6) * 0.34
			var w2 := cos(ax * 2.0 - ay * 1.0 + 1.9) * 0.24
			var w3 := sin(ax * 1.0 - ay * 2.0 + 3.4) * 0.20
			var w4 := cos(ax2 * 3.0 + ay2 * 2.0 + 0.8) * 0.14
			var w5 := sin(ax * 3.0 + ay * 3.0 + 2.1) * 0.08
			var v := clampf((w1 + w2 + w3 + w4 + w5) * 0.52 + 0.5, 0.0, 1.0)
			# Tông xanh đại dương sâu mượt mà, để shader water_shimmer.gdshader vẽ sóng & phản chiếu tự do
			var deep := Color("17486b")
			var mid := Color("20608a")
			var crest := Color("2e7ca8")
			var col := deep.lerp(mid, clampf(v * 1.4, 0.0, 1.0))
			if v > 0.62:
				col = col.lerp(crest, clampf((v - 0.62) / 0.38, 0.0, 1.0) * 0.65)
			wt.set_pixel(x, y, col)
	_save_asset(wt, "water.png")

	# 3) light_soft.png (256x256) — suy giảm ánh sáng vật lý nghịch đảo bình phương + dithering chống banding
	var ls := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var center := 127.5
	for y: int in range(256):
		for x: int in range(256):
			var dx := (float(x) - center) / 127.5
			var dy := (float(y) - center) / 127.5
			var r := sqrt(dx * dx + dy * dy)
			if r >= 1.0:
				ls.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# Đường cong vật lý: lõi ấm rõ, lan mềm mịn ra rìa không lộ vòng
			var inv := 1.0 / (1.0 + 7.5 * r * r)
			var window := pow(clampf(1.0 - r * r, 0.0, 1.0), 1.85)
			var val := clampf(inv * window * 1.06, 0.0, 1.0)
			# Vi nhiễu Bayer 2x2 nhẹ chống bệt dải màu 8-bit
			var bayer := (float(((x & 1) * 2 + (y & 1))) / 4.0 - 0.375) / 255.0
			var v_d := clampf(val + bayer, 0.0, 1.0)
			# Sắc nhẹ ấm ở lõi, mượt về trung tính ở rìa
			var warm_r := clampf(v_d * 1.0, 0.0, 1.0)
			var warm_g := clampf(v_d * lerpf(0.95, 0.99, val), 0.0, 1.0)
			var warm_b := clampf(v_d * lerpf(0.84, 0.94, val), 0.0, 1.0)
			ls.set_pixel(x, y, Color(warm_r, warm_g, warm_b, v_d))
	_save_asset(ls, "light_soft.png")


# --- 17. Bổ sung 12 Loài Động Vật Mới (4-Frame NHƯ THẬT) ----------------------

func _bake_nhu_that_new_creatures() -> void:
	print("  -- Baking 12 new realistic 4-frame creatures --")

	# 1. Chó Phú Quốc Trung Thành (dog.png 38x34) — lông vàng lửa, xoáy lưng sẫm, tai vểnh, đuôi cong
	var dg := _new_img(38, 34)
	_line(dg, 29, 17, 34, 11, Color("b86b28"), 3) # đuôi cong vểnh
	_line(dg, 31, 14, 34, 10, Color("e69a45"), 2)
	for lx: int in [15, 27]:
		_rect(dg, lx, 22, 3, 9, Color("99541d"))
	for lx: int in [11, 23]:
		_rect(dg, lx, 22, 3, 9, Color("d48235"))
		_rect(dg, lx, 29, 3, 2, Color("f5e6cf"))
	_ellipse(dg, 20, 19, 9.6, 5.4, Color("b56522"))
	_ellipse(dg, 20, 17, 8.6, 4.2, Color("e08d3c"))
	_ellipse(dg, 19, 15, 5.6, 1.8, Color("8a4816")) # xoáy lưng đặc trưng Chó Phú Quốc
	_ellipse(dg, 16, 21, 5.2, 2.2, Color("f5e4c8")) # yếm ngực sáng
	_ellipse(dg, 10, 14, 4.8, 4.2, Color("e08d3c"))
	_ellipse(dg, 6, 15, 2.8, 2.2, Color("c47229"))  # mõm
	_pset(dg, 3, 15, OUT_LINE)
	_poly_tri(dg, Vector2(9, 11), Vector2(10, 6), Vector2(12, 11), Color("a6581c"))
	_poly_tri(dg, Vector2(12, 11), Vector2(14, 7), Vector2(15, 11), Color("d48235"))
	_rect(dg, 12, 18, 4, 2, Color("d93848"))       # vòng cổ đỏ
	_rect(dg, 8, 13, 2, 2, OUT_LINE)
	_pset(dg, 8, 13, Color.WHITE)
	_save_creature_with_sheet(dg, "dog", "quadruped")

	# 2. Mèo Tam Thể (cat.png 34x30) — lông kem điểm mảng cam & đen, mắt xanh ngọc, đuôi cong mềm
	var ct := _new_img(34, 30)
	_line(ct, 25, 17, 30, 10, Color("2b2d3b"), 2) # đuôi cong duyên dáng
	_line(ct, 29, 10, 31, 8, Color("e88435"), 2)
	for lx: int in [14, 23]:
		_rect(ct, lx, 21, 2, 6, Color("cfc7ba"))
	for lx: int in [11, 20]:
		_rect(ct, lx, 21, 2, 6, Color("faf6ef"))
	_ellipse(ct, 18, 18, 7.6, 4.8, Color("ded7cc"))
	_ellipse(ct, 18, 17, 6.8, 4.0, Color("fcf9f2"))
	_ellipse(ct, 16, 15, 3.2, 2.4, Color("e88435")) # mảng cam tam thể
	_ellipse(ct, 22, 16, 2.8, 2.4, Color("2b2d3b")) # mảng đen tam thể
	_ellipse(ct, 10, 14, 4.6, 4.0, Color("fcf9f2"))
	_ellipse(ct, 12, 12, 2.4, 2.0, Color("e88435"))
	_poly_tri(ct, Vector2(7, 11), Vector2(8, 7), Vector2(10, 11), Color("2b2d3b"))
	_poly_tri(ct, Vector2(11, 11), Vector2(13, 7), Vector2(14, 11), Color("e88435"))
	_pset(ct, 6, 15, Color("f29eb0"))               # mũi hồng
	_rect(ct, 7, 13, 2, 2, Color("2ec4b6"))         # mắt xanh ngọc
	_pset(ct, 7, 13, OUT_LINE)
	_save_creature_with_sheet(ct, "cat", "quadruped")

	# 3. Trâu Nước Việt Nam (buffalo.png 54x42) — thân vạm vỡ xám đen, cặp sừng cong vồng đặc trưng
	var bf := _new_img(54, 42)
	_line(bf, 42, 20, 49, 29, Color("2d3038"), 2)
	_ellipse(bf, 49, 30, 2.2, 2.2, Color("1d1f26"))
	for lx: int in [22, 37]:
		_rect(bf, lx, 27, 5, 11, Color("2c3038"))
		_rect(bf, lx, 36, 5, 2, Color("181a1f"))
	for lx: int in [16, 32]:
		_rect(bf, lx, 27, 5, 11, Color("484d59"))
		_rect(bf, lx + 1, 27, 2, 9, Color("666c7a"))
		_rect(bf, lx, 36, 5, 2, Color("202229"))
	_ellipse(bf, 29, 22, 14.8, 9.2, Color("343842"))
	_ellipse(bf, 28, 20, 13.5, 7.6, Color("4e5463"))
	_ellipse(bf, 26, 16, 10.0, 3.8, Color("737a8c"))
	_ellipse(bf, 13, 18, 6.2, 5.4, Color("484d59"))
	_ellipse(bf, 7, 20, 3.4, 2.8, Color("343842"))
	# Cặp sừng cong vồng rộng ra sau cực oai
	_line(bf, 12, 13, 17, 7, Color("2b2c33"), 3)
	_line(bf, 17, 7, 24, 9, Color("4a4d57"), 2)
	_line(bf, 9, 13, 4, 8, Color("3b3e47"), 3)
	_line(bf, 4, 8, 7, 5, Color("5c606e"), 2)
	_rect(bf, 9, 16, 2, 2, OUT_LINE)
	_pset(bf, 9, 16, Color.WHITE)
	_save_creature_with_sheet(bf, "buffalo", "quadruped")

	# 4. Voi Rừng Ngà Trắng (elephant.png 72x56) — da xám nâu nhăn, tai to, vòi dài, ngà trắng
	var el := _new_img(72, 56)
	_line(el, 56, 27, 65, 36, Color("4e525c"), 2)
	_ellipse(el, 65, 37, 2.4, 2.4, Color("2b2d36"))
	for lx: int in [33, 52]:
		_rect(el, lx, 33, 7, 18, Color("4c5059"))
		_rect(el, lx, 49, 7, 3, Color("cfc8b8"))
	for lx: int in [25, 44]:
		_rect(el, lx, 33, 7, 18, Color("6d727d"))
		_rect(el, lx + 1, 33, 3, 15, Color("8d93a1"))
		_rect(el, lx, 49, 7, 3, Color("f2ece0"))
	_ellipse(el, 41, 26, 18.0, 13.0, Color("585c66"))
	_ellipse(el, 40, 23, 16.5, 11.0, Color("777d8a"))
	_ellipse(el, 38, 18, 12.0, 5.8, Color("999fad"))
	# Đầu, tai lớn & vòi cong mềm mại
	_ellipse(el, 22, 20, 9.8, 9.2, Color("6d727d"))
	_ellipse(el, 21, 17, 7.2, 5.8, Color("949aa8"))
	_ellipse(el, 28, 22, 6.2, 8.2, Color("535761")) # tai voi lớn
	_ellipse(el, 28, 22, 4.4, 6.4, Color("7d8391"))
	_line(el, 15, 25, 10, 39, Color("646973"), 6)
	_line(el, 15, 25, 10, 38, Color("858b99"), 3)
	_line(el, 10, 39, 15, 43, Color("777d8a"), 4)
	# Đôi ngà trắng ngà
	_line(el, 17, 27, 6, 31, Color("ede7d5"), 3)
	_line(el, 6, 31, 4, 27, Color("ffffff"), 2)
	_rect(el, 17, 18, 2, 2, OUT_LINE)
	_pset(el, 17, 18, Color.WHITE)
	_save_creature_with_sheet(el, "elephant", "quadruped")

	# 5. Hổ Vằn Đông Dương (tiger.png 52x38) — lông cam hoàng kim, bụng & má trắng, vằn đen sắc
	var tg := _new_img(52, 38)
	_line(tg, 38, 19, 48, 14, Color("e67e22"), 3) # đuôi dài vằn đen
	for tx: int in [41, 44, 47]:
		_pset(tg, tx, 17 - (tx - 41) / 2, Color("1a1821"))
	for lx: int in [21, 35]:
		_rect(tg, lx, 24, 4, 10, Color("b85d12"))
		_rect(tg, lx, 32, 4, 2, Color("f7f3eb"))
	for lx: int in [16, 30]:
		_rect(tg, lx, 24, 4, 10, Color("e88323"))
		_rect(tg, lx + 1, 24, 2, 7, Color("ffa642"))
		_rect(tg, lx, 32, 4, 2, Color("ffffff"))
	_ellipse(tg, 27, 20, 12.6, 6.8, Color("cc6814"))
	_ellipse(tg, 27, 18, 11.4, 5.4, Color("f28b24"))
	_ellipse(tg, 26, 15, 8.5, 2.8, Color("ffb347"))
	_ellipse(tg, 26, 24, 9.0, 2.4, Color("faf6ee")) # bụng trắng
	# Vằn hổ sắc nét dọc thân
	for sx: int in [19, 23, 27, 31, 35]:
		_line(tg, sx, 14, sx + 1, 21, Color("1a1821"), 2)
	_ellipse(tg, 12, 16, 5.6, 5.0, Color("f28b24"))
	_ellipse(tg, 11, 18, 4.2, 2.8, Color("ffffff")) # má & cằm trắng
	_ellipse(tg, 9, 10, 2.2, 2.2, Color("1a1821"))
	_ellipse(tg, 14, 10, 2.2, 2.2, Color("1a1821"))
	_pset(tg, 9, 10, Color.WHITE)
	_pset(tg, 6, 17, Color("e07070"))
	_rect(tg, 9, 14, 2, 2, Color("ffd13b"))        # mắt hổ phách
	_pset(tg, 9, 14, OUT_LINE)
	_save_creature_with_sheet(tg, "tiger", "quadruped")

	# 6. Gấu Nâu Rừng Già (bear.png 56x44) — vai cơ bắp to khỏe, lông nâu hạt dẻ nhiều lớp
	var br := _new_img(56, 44)
	_ellipse(br, 48, 22, 3.4, 3.2, Color("54331d"))
	for lx: int in [23, 42]:
		_rect(br, lx, 27, 7, 13, Color("472a18"))
		_rect(br, lx - 1, 38, 4, 2, Color("d9ceb8"))
	for lx: int in [16, 35]:
		_rect(br, lx, 27, 7, 13, Color("6e4226"))
		_rect(br, lx + 1, 27, 3, 10, Color("945c38"))
		_rect(br, lx - 1, 38, 4, 2, Color("f2ead8"))
	_ellipse(br, 33, 22, 15.8, 10.8, Color("4d2e1a"))
	_ellipse(br, 32, 19, 14.4, 9.0, Color("75472a"))
	_ellipse(br, 29, 15, 10.5, 5.0, Color("9c633e"))
	_ellipse(br, 15, 18, 8.2, 7.0, Color("6e4226"))
	_ellipse(br, 14, 16, 6.6, 5.2, Color("8f5835"))
	_ellipse(br, 17, 11, 2.6, 2.6, Color("4d2e1a"))
	_ellipse(br, 12, 11, 2.4, 2.4, Color("75472a"))
	_ellipse(br, 8, 20, 4.4, 3.2, Color("b88258")) # mõm sáng
	_ellipse(br, 5, 19, 2.0, 1.6, OUT_LINE)
	_rect(br, 10, 16, 2, 2, OUT_LINE)
	_pset(br, 10, 16, Color.WHITE)
	_save_creature_with_sheet(br, "bear", "quadruped")

	# 7. Đà Điểu Thảo Nguyên (ostrich.png 46x50) — chân dài chạy siêu tốc, lông cánh đen-trắng xù
	var os := _new_img(46, 50)
	_line(os, 20, 31, 18, 45, Color("b89880"), 2)
	_line(os, 15, 45, 20, 45, Color("b89880"), 2)
	_line(os, 26, 31, 27, 45, Color("e6c8b0"), 2)
	_line(os, 24, 45, 29, 45, Color("e6c8b0"), 2)
	_ellipse(os, 24, 26, 11.2, 7.6, Color("20222b"))
	_ellipse(os, 24, 25, 9.6, 6.2, Color("323645"))
	_ellipse(os, 33, 25, 5.2, 4.2, Color("f5f3ef")) # chùm lông đuôi trắng xù
	_ellipse(os, 26, 27, 6.4, 3.6, Color("ffffff")) # viền lông cánh trắng
	_line(os, 16, 24, 13, 10, Color("e6c2a8"), 4)   # cổ cao thon dài
	_line(os, 16, 23, 13, 11, Color("f7dcc6"), 2)
	_ellipse(os, 12, 9, 4.2, 3.4, Color("f2d0b6"))
	_poly_tri(os, Vector2(5, 10), Vector2(9, 8), Vector2(9, 11), Color("f4a236"))
	_rect(os, 10, 8, 2, 2, OUT_LINE)
	_pset(os, 10, 8, Color.WHITE)
	_save_creature_with_sheet(os, "ostrich", "biped")

	# 8. Đại Bàng Đầu Trắng (eagle.png 50x38) — sải cánh rộng bay lượn (flyer), đầu & đuôi trắng, mỏ vàng
	var eg := _new_img(50, 38)
	# Sải cánh rộng trái/phải nhiều tầng lông vũ nâu sẫm
	_poly_tri(eg, Vector2(22, 19), Vector2(3, 11), Vector2(12, 24), Color("3d2516"))
	_poly_tri(eg, Vector2(22, 18), Vector2(6, 13), Vector2(15, 22), Color("633e24"))
	_poly_tri(eg, Vector2(28, 19), Vector2(47, 11), Vector2(38, 24), Color("3d2516"))
	_poly_tri(eg, Vector2(28, 18), Vector2(44, 13), Vector2(35, 22), Color("633e24"))
	# Đuôi quạt trắng
	_poly_tri(eg, Vector2(25, 24), Vector2(19, 34), Vector2(31, 34), Color("e6ebf2"))
	_poly_tri(eg, Vector2(25, 24), Vector2(21, 32), Vector2(29, 32), Color("ffffff"))
	# Thân nâu cơ bắp & cặp móng vuốt vàng
	_ellipse(eg, 25, 21, 6.2, 7.2, Color("4a2d1a"))
	_ellipse(eg, 25, 20, 4.8, 5.6, Color("73482b"))
	_line(eg, 22, 27, 20, 31, Color("f5b700"), 2)
	_line(eg, 28, 27, 30, 31, Color("f5b700"), 2)
	# Đầu trắng tinh & mỏ quặp vàng óng
	_ellipse(eg, 25, 11, 5.0, 4.6, Color("edf2f7"))
	_ellipse(eg, 25, 10, 3.8, 3.4, Color("ffffff"))
	_poly_tri(eg, Vector2(25, 11), Vector2(19, 13), Vector2(24, 15), Color("ffb703"))
	_rect(eg, 23, 10, 2, 2, OUT_LINE)
	_pset(eg, 23, 10, Color("ffd166"))
	_save_creature_with_sheet(eg, "eagle", "flyer")

	# 9. Báo Tuyết Bắc Cực (snow_leopard.png 50x36) — lông xám bạc dày đốm hoa hồng đen, đuôi xù dài
	var sl := _new_img(50, 36)
	_line(sl, 36, 18, 47, 13, Color("b8c4d1"), 4) # đuôi xù dài giữ thăng bằng
	_line(sl, 37, 17, 46, 13, Color("e8eff7"), 2)
	for lx: int in [20, 34]:
		_rect(sl, lx, 23, 4, 9, Color("99a7b8"))
	for lx: int in [15, 29]:
		_rect(sl, lx, 23, 4, 9, Color("d4dee8"))
		_rect(sl, lx, 30, 4, 2, Color("ffffff"))
	_ellipse(sl, 26, 19, 12.0, 6.2, Color("aebbc9"))
	_ellipse(sl, 26, 17, 10.8, 5.0, Color("dce5ef"))
	_ellipse(sl, 25, 15, 7.6, 2.6, Color("f5f9fc"))
	# Đốm hoa hồng đặc trưng Báo Tuyết
	for sp: Vector2i in [Vector2i(19, 16), Vector2i(24, 15), Vector2i(29, 17), Vector2i(33, 16), Vector2i(22, 20), Vector2i(28, 20)]:
		_rect(sl, sp.x, sp.y, 2, 2, Color("3c4454"))
	_ellipse(sl, 11, 15, 5.2, 4.4, Color("e6edf5"))
	_ellipse(sl, 9, 10, 2.0, 2.0, Color("b8c4d1"))
	_ellipse(sl, 14, 10, 2.0, 2.0, Color("dce5ef"))
	_rect(sl, 8, 14, 2, 2, Color("56ccf2"))        # mắt xanh băng
	_pset(sl, 8, 14, OUT_LINE)
	_save_creature_with_sheet(sl, "snow_leopard", "quadruped")

	# 10. Thiên Nga Trắng (swan.png 40x36) — cổ chữ S kiêu sa, cánh trắng xếp lớp nổi trên mặt hồ
	var sw := _new_img(40, 36)
	_ellipse(sw, 22, 25, 11.4, 6.2, Color("cfd9e6"))
	_ellipse(sw, 22, 23, 10.4, 5.2, Color("f0f5fa"))
	_ellipse(sw, 23, 21, 8.2, 4.0, Color("ffffff"))
	_line(sw, 18, 23, 29, 22, Color("b8c6d9"), 1)
	_line(sw, 19, 25, 28, 24, Color("c4d0e0"), 1)
	# Cổ S duyên dáng
	_line(sw, 13, 22, 10, 14, Color("f0f5fa"), 4)
	_line(sw, 10, 14, 13, 8, Color("ffffff"), 4)
	_ellipse(sw, 11, 8, 3.6, 3.0, Color("ffffff"))
	_poly_tri(sw, Vector2(4, 10), Vector2(8, 8), Vector2(8, 11), Color("f77f00"))
	_pset(sw, 8, 9, OUT_LINE)
	_rect(sw, 9, 7, 2, 2, OUT_LINE)
	_pset(sw, 9, 7, Color.WHITE)
	_save_creature_with_sheet(sw, "swan", "swimmer")

	# 11. Cá Đuối Đại Dương (manta_ray.png 50x36) — đôi vây cánh hình thoi rộng, đuôi roi dài
	var mr := _new_img(50, 36)
	_line(mr, 25, 23, 25, 34, Color("1d3557"), 2) # đuôi roi
	_poly_tri(mr, Vector2(25, 8), Vector2(3, 18), Vector2(25, 26), Color("1d3557"))
	_poly_tri(mr, Vector2(25, 8), Vector2(47, 18), Vector2(25, 26), Color("1d3557"))
	_poly_tri(mr, Vector2(25, 10), Vector2(8, 18), Vector2(25, 23), Color("365b8c"))
	_poly_tri(mr, Vector2(25, 10), Vector2(42, 18), Vector2(25, 23), Color("365b8c"))
	_ellipse(mr, 25, 16, 6.2, 5.2, Color("4d79b3"))
	# 2 vây đầu đặc trưng Cá Đuối Manta & đốm trắng vai
	_line(mr, 21, 10, 19, 5, Color("1d3557"), 2)
	_line(mr, 29, 10, 31, 5, Color("1d3557"), 2)
	for dp: Vector2i in [Vector2i(18, 16), Vector2i(32, 16), Vector2i(21, 19), Vector2i(29, 19)]:
		_rect(mr, dp.x, dp.y, 2, 2, Color("cce6ff"))
	_save_creature_with_sheet(mr, "manta_ray", "flyer")

	# 12. Ếch Xanh Đầm Lầy (frog.png 28x24) — lưng xanh ngọc bóng ẩm, mắt vàng nổi, đùi sau khoẻ
	var fg := _new_img(28, 24)
	_ellipse(fg, 20, 16, 4.6, 3.6, Color("1e6b3a")) # đùi sau
	_line(fg, 22, 19, 25, 21, Color("2e8f4e"), 2)
	_line(fg, 9, 18, 7, 21, Color("2e8f4e"), 2)
	_ellipse(fg, 14, 15, 7.6, 5.0, Color("227a42"))
	_ellipse(fg, 14, 14, 6.6, 3.8, Color("3cb85c"))
	_ellipse(fg, 13, 12, 4.4, 2.0, Color("7be082"))
	_ellipse(fg, 12, 18, 5.2, 2.0, Color("d9f5b8")) # bụng vàng chanh
	# Hai mắt vàng nổi cao trên trán
	_ellipse(fg, 9, 9, 2.4, 2.4, Color("3cb85c"))
	_ellipse(fg, 14, 9, 2.2, 2.2, Color("3cb85c"))
	_rect(fg, 8, 8, 2, 2, Color("ffd166"))
	_pset(fg, 8, 8, OUT_LINE)
	_rect(fg, 13, 8, 2, 2, Color("ffd166"))
	_pset(fg, 13, 8, OUT_LINE)
	_save_creature_with_sheet(fg, "frog", "swimmer")


# --- 18. Cửa Hàng Đồ Ăn "No Lâu" & 6 Icon Đặc Sản 64x64 -----------------------

func _bake_food_shop_and_meals() -> void:
	print("  -- Baking FoodShop (116x104) and 6 gourmet 64x64 meal icons --")
	var wd_dk := Color("3b2313")
	var wd_md := Color("6e4324")
	var wd_lt := Color("9e663b")
	var wd_hi := Color("c48b58")
	var roof_dk := Color("7d2b1d")
	var roof_md := Color("b0412c")
	var roof_lt := Color("d66245")
	var st_dk := Color("565b66")
	var st_md := Color("848a96")
	var st_lt := Color("b8bec9")
	var cream := Color("f7ecd6")

	# 1) Quán Ăn Làng Bồ Câu (food_shop.png 116x104)
	var fs := _new_img(116, 104)
	# Nền đá hiên quán
	_rect(fs, 12, 82, 92, 16, st_dk)
	_rect(fs, 14, 83, 88, 12, st_md)
	_rect(fs, 14, 83, 88, 3, st_lt)
	# Tường quán gỗ ấm + cửa sổ kính vàng ấm áp
	_rect(fs, 16, 42, 84, 42, wd_dk)
	_rect(fs, 18, 44, 80, 38, Color("e6d4b3"))
	for vx: int in [18, 22, 94, 96]:
		_rect(fs, vx, 44, 3, 38, wd_md)
	_rect(fs, 18, 74, 80, 8, wd_md)
	# Quầy bán đồ ăn lớn bên trái bày bánh mì vàng & nồi phở bốc khói
	_rect(fs, 24, 52, 46, 26, wd_dk)
	_rect(fs, 26, 54, 42, 14, Color("472b19"))
	_rect(fs, 24, 67, 46, 5, wd_hi)
	_rect(fs, 24, 71, 46, 8, wd_lt)
	# Ổ bánh mì vàng trên quầy
	for bx: int in [31, 39, 47]:
		_ellipse(fs, bx, 64, 3.8, 2.4, Color("c47a24"))
		_ellipse(fs, bx, 63, 2.8, 1.5, Color("f5ba51"))
	# Nồi súp / phở nóng bốc khói
	_ellipse(fs, 59, 64, 5.5, 4.2, Color("3c424d"))
	_ellipse(fs, 59, 61, 4.8, 2.0, Color("f09c3e"))
	_line(fs, 57, 58, 56, 53, Color(1, 1, 1, 0.72), 1)
	_line(fs, 60, 58, 61, 52, Color(1, 1, 1, 0.72), 1)
	# Cửa gỗ vòm bên phải + đèn lồng vàng ấm
	_rect(fs, 76, 52, 16, 30, wd_dk)
	_rect(fs, 78, 54, 12, 27, wd_md)
	_rect(fs, 80, 57, 8, 8, Color("ffd97d"))
	_pset(fs, 87, 69, Color("ffd166"))
	_rect(fs, 19, 54, 5, 7, Color("2e2826"))
	_rect(fs, 20, 55, 3, 5, Color("ffe27a"))
	# Ống khói đá trên mái phải
	_rect(fs, 80, 14, 12, 24, st_dk)
	_rect(fs, 82, 16, 8, 20, st_md)
	_rect(fs, 78, 12, 16, 4, st_lt)
	# Mái ngói đất nung ấm áp hình thang
	_poly_tri(fs, Vector2(8, 44), Vector2(58, 18), Vector2(108, 44), roof_dk)
	_poly_tri(fs, Vector2(11, 43), Vector2(58, 20), Vector2(105, 43), roof_md)
	for ry: int in range(25, 43, 4):
		var span := int(float(ry - 18) * 1.85)
		_line(fs, 58 - span, ry, 58 + span, ry, roof_lt, 1)
	# Mái hiên sọc đỏ-kem che nắng trước quầy ăn
	for ax: int in range(22, 72, 6):
		var acol := Color("d63838") if ((ax / 6) % 2 == 0) else cream
		_rect(fs, ax, 45, 6, 7, acol)
		_rect(fs, ax, 51, 6, 2, acol.darkened(0.25))
	# Biển hiệu gỗ trên mái có hình bát phở/bánh mì nóng vàng rực
	_rect(fs, 34, 11, 48, 17, wd_dk)
	_rect(fs, 36, 13, 44, 13, Color("2b1d14"))
	_rect(fs, 36, 13, 44, 2, Color("ffd166"))
	_rect(fs, 36, 24, 44, 2, Color("ffd166"))
	_ellipse(fs, 58, 20, 9.0, 4.0, cream)
	_ellipse(fs, 58, 18, 7.5, 2.2, Color("f59e0b"))
	_line(fs, 55, 16, 54, 13, Color.WHITE, 1)
	_line(fs, 60, 16, 61, 13, Color.WHITE, 1)
	# Bàn gỗ nhỏ & ghế đẩu bên ngoài quán
	_rect(fs, 97, 74, 12, 6, wd_lt)
	_rect(fs, 98, 80, 3, 7, wd_dk)
	_rect(fs, 105, 80, 3, 7, wd_dk)
	_ellipse(fs, 103, 72, 3.2, 2.0, cream)
	_save_asset(_outline(fs), "food_shop.png")

	# 2) 6 Icon Món Ăn Đặc Sản "No Lâu" chuẩn 64x64
	# bread — Bánh Mì Nóng
	var ic := _new_img(64, 64)
	_ellipse(ic, 32, 36, 23, 13, Color("9e5816"))
	_ellipse(ic, 32, 33, 21, 11, Color("db8b2e"))
	_ellipse(ic, 30, 29, 16, 6.5, Color("f7be59"))
	_ellipse(ic, 28, 27, 9, 3.0, Color("ffe59e"))
	for sx: int in [20, 29, 38]:
		_line(ic, sx, 25, sx + 5, 36, Color("8a480f"), 3)
		_line(ic, sx + 1, 25, sx + 6, 35, Color("ffe59e"), 1)
	_save_icon64(ic, "item_bread.png")

	# banh_mi — Bánh Mì Thịt Nướng Việt Nam
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 39, 23, 11, Color("a6601a"))
	_ellipse(ic, 32, 36, 22, 9, Color("e39838"))
	# Nhân rau xanh, thịt nướng & đồ chua đỏ cam kẹp ở giữa
	_ellipse(ic, 32, 31, 19, 6, Color("43a854"))
	for mx: int in [21, 30, 39]:
		_ellipse(ic, mx, 30, 5.5, 3.5, Color("8f3d18"))
		_ellipse(ic, mx, 29, 3.8, 2.0, Color("c45e28"))
	_ellipse(ic, 26, 28, 3.0, 2.0, Color("e63946"))
	_ellipse(ic, 37, 29, 3.0, 2.0, Color("ff9f1c"))
	_ellipse(ic, 32, 24, 21, 7.5, Color("e8a13f"))
	_ellipse(ic, 30, 22, 15, 4.0, Color("ffd478"))
	_save_icon64(ic, "item_banh_mi.png")

	# pho_bowl — Phở Bò Nóng Hổi
	ic = _new_img(64, 64)
	_line(ic, 22, 20, 20, 9, Color("eef4fa"), 3)
	_line(ic, 32, 18, 34, 7, Color("ffffff"), 3)
	_line(ic, 42, 20, 44, 10, Color("eef4fa"), 3)
	# Đũa gác ngang miệng bát
	_line(ic, 12, 27, 54, 18, Color("7d4e24"), 3)
	_line(ic, 14, 30, 55, 22, Color("a86f3b"), 3)
	# Bát sứ trắng viền xanh cổ điển
	_ellipse(ic, 32, 44, 23, 12, Color("c4cdd9"))
	_ellipse(ic, 32, 41, 22, 10, Color("f0f4f8"))
	_ellipse(ic, 32, 33, 24, 10, Color("2b5c94"))
	_ellipse(ic, 32, 33, 21, 8, Color("d99438"))  # nước dùng phở vàng trong
	# Sợi phở trắng, lát thịt bò & hành lá xanh
	for fy: int in [31, 34, 37]:
		_line(ic, 17, fy, 45, fy + 1, Color("fffaf0"), 2)
	_ellipse(ic, 24, 33, 6.0, 3.6, Color("8c3b20"))
	_ellipse(ic, 39, 34, 5.5, 3.4, Color("a64b29"))
	for hx: int in [20, 29, 35, 43]:
		_rect(ic, hx, 30 + (hx % 4), 3, 3, Color("43b854"))
	_save_icon64(ic, "item_pho_bowl.png")

	# honey_cake — Bánh Mật Ong Vàng
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 46, 22, 10, Color("9e5b1c"))
	_rect(ic, 12, 28, 40, 18, Color("cf832d"))
	_ellipse(ic, 32, 28, 20, 9, Color("f0a83e"))
	# Lớp mật ong vàng óng chảy rủ xuống thành bánh
	_ellipse(ic, 32, 26, 18, 7.5, Color("ffc833"))
	_ellipse(ic, 30, 24, 11, 4.0, Color("fff099"))
	for dx: int in [17, 26, 36, 44]:
		_rect(ic, dx, 29, 4, 8 + (dx % 4), Color("ffb703"))
	_ellipse(ic, 32, 21, 4.5, 4.0, Color("d93240")) # quả dâu đỏ trên đỉnh
	_ellipse(ic, 31, 20, 2.0, 1.8, Color("ff858f"))
	_save_icon64(ic, "item_honey_cake.png")

	# grilled_platter — Đĩa Thịt Nướng Thảo Mộc
	ic = _new_img(64, 64)
	_ellipse(ic, 32, 38, 25, 16, wd_dk)
	_ellipse(ic, 32, 36, 23, 14, wd_lt)
	_ellipse(ic, 32, 35, 20, 11, wd_hi)
	# Miếng sườn nướng lớn + xiên rau củ
	_ellipse(ic, 28, 34, 12, 8, Color("7d2e14"))
	_ellipse(ic, 27, 32, 10, 6.5, Color("b84c20"))
	_ellipse(ic, 25, 30, 6, 3.5, Color("e37c3b"))
	for gx: int in [21, 26, 31]:
		_line(ic, gx, 27, gx + 3, 38, Color("471808"), 2)
	_ellipse(ic, 43, 33, 6.5, 4.5, Color("43a854"))
	_ellipse(ic, 45, 38, 5.0, 3.5, Color("f4a236"))
	_ellipse(ic, 38, 41, 4.2, 3.0, Color("e63946"))
	_save_icon64(ic, "item_grilled_platter.png")

	# royal_feast — Tiệc Hoàng Gia Rạng Đông
	ic = _new_img(64, 64)
	# Mâm đồng vàng hoàng gia
	_ellipse(ic, 32, 42, 26, 14, Color("a87419"))
	_ellipse(ic, 32, 39, 25, 12, Color("e6b032"))
	_ellipse(ic, 32, 38, 21, 9.5, Color("ffd966"))
	# Gà quay nguyên con vàng bóng ở tâm
	_ellipse(ic, 31, 32, 13, 9, Color("8f3a12"))
	_ellipse(ic, 30, 30, 11, 7, Color("d46b24"))
	_ellipse(ic, 28, 27, 7, 4, Color("f7a645"))
	_line(ic, 41, 32, 47, 26, Color("f5efe0"), 4) # đùi gà
	# Chén rượu vàng & trái cây xung quanh
	_rect(ic, 14, 24, 7, 11, Color("ffd166"))
	_ellipse(ic, 17, 24, 4.5, 2.5, Color("fff3b0"))
	_ellipse(ic, 22, 40, 4.5, 3.5, Color("43a854"))
	_ellipse(ic, 43, 40, 4.5, 3.5, Color("e63946"))
	_ellipse(ic, 34, 42, 4.0, 3.0, Color("ffd166"))
	_save_icon64(ic, "item_royal_feast.png")


# --- 19. Tranh Phong Cảnh Menu Chính NHƯ THẬT (ui_menu_bg.png 1280x720) -------

func _bake_menu_vista_bg() -> void:
	print("  -- Baking crisp native 1280x720 FBM Golden-Hour Island Vista (ui_menu_bg.png) --")
	var w := 1280
	var h := 720
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	var noise_clouds := FastNoiseLite.new()
	noise_clouds.seed = 4217
	noise_clouds.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_clouds.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise_clouds.fractal_octaves = 5
	noise_clouds.frequency = 0.0085

	var noise_detail := FastNoiseLite.new()
	noise_detail.seed = 9083
	noise_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_detail.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise_detail.fractal_octaves = 5
	noise_detail.frequency = 0.022

	var sun_cx := 640.0
	var sun_cy := 255.0
	var horizon_y := 388
	var shore_base_y := 562

	# 1) Bầu trời hoàng hôn + mây FBM ráng chiều + Mặt biển vịnh FBM + Bờ cát & cỏ
	for y: int in range(h):
		var ty := float(y) / float(h)
		for x: int in range(w):
			var tx := float(x) / float(w)
			var col: Color
			if y < horizon_y:
				var sky_t := float(y) / float(horizon_y)
				var zenith := Color("0b162c")
				var mid_sky := Color("244263")
				var warm_low := Color("c86b48")
				var horizon := Color("f6bd6a")
				if sky_t < 0.42:
					col = zenith.lerp(mid_sky, sky_t / 0.42)
				elif sky_t < 0.78:
					col = mid_sky.lerp(warm_low, (sky_t - 0.42) / 0.36)
				else:
					col = warm_low.lerp(horizon, (sky_t - 0.78) / 0.22)

				# Quầng nắng mặt trời chiều
				var ds := Vector2(float(x) - sun_cx, (float(y) - sun_cy) * 1.12).length()
				var sun_glow := exp(-ds / 185.0) * 0.62 + exp(-ds / 54.0) * 0.48
				col = col.lerp(Color("ffe8a8"), clampf(sun_glow, 0.0, 0.85))
				if ds < 34.0:
					col = col.lerp(Color("fffbe6"), clampf((34.0 - ds) / 14.0, 0.0, 1.0))

				# Mây tích FBM đa tầng có bụng mây tím lam & viền sáng vàng cam hướng về mặt trời
				var cloud_band := clampf(1.0 - absf(sky_t - 0.42) / 0.38, 0.0, 1.0)
				if cloud_band > 0.02:
					var cn := noise_clouds.get_noise_2d(float(x) * 0.45, float(y) * 1.15)
					var cn2 := noise_clouds.get_noise_2d(float(x) * 0.45 + 16.0, float(y) * 1.15 + 12.0)
					var density := (cn * 0.65 + 0.35) * cloud_band
					if density > 0.38:
						var ca := clampf((density - 0.38) * 2.1, 0.0, 0.78)
						var lit := clampf((cn - cn2) * 3.2 + exp(-ds / 320.0) * 0.65, 0.0, 1.0)
						var c_dark := Color("3b3654").lerp(Color("7d4a57"), sky_t)
						var c_lit := Color("ffd494").lerp(Color("f08a60"), clampf(absf(tx - 0.5) * 1.7, 0.0, 1.0))
						col = col.lerp(c_dark.lerp(c_lit, lit), ca)

			elif y < shore_base_y:
				# Mặt biển vịnh phối cảnh FBM phản chiếu bầu trời + vệt nắng vàng lấp lánh
				var wt := float(y - horizon_y) / float(shore_base_y - horizon_y)
				var sea_far := Color("244c6e").lerp(Color("5e5468"), exp(-absf(tx - 0.5) * 3.5) * 0.35)
				var sea_near := Color("12445e")
				col = sea_far.lerp(sea_near, pow(wt, 0.85))

				var persp_x := (tx - 0.5) * 1100.0 / (0.25 + wt * 0.85)
				var persp_y := wt * 720.0
				var rip := noise_detail.get_noise_2d(persp_x * 0.55, persp_y * 2.6)
				var rip2 := noise_detail.get_noise_2d(persp_x * 1.2 + 70.0, persp_y * 4.8)
				var w_val := rip * 0.65 + rip2 * 0.35
				col = col.lightened(w_val * 0.09)

				# Vệt nắng vàng sắc nét đứt đoạn theo gợn sóng
				var path_w := 0.032 + wt * 0.105
				var sun_path := exp(-pow((tx - 0.50) / path_w, 2.0))
				var glint := smoothstep(0.08, 0.58, sun_path * (0.62 + w_val * 1.15))
				col = col.lerp(Color("ffd984"), glint * 0.82)
				if glint > 0.72 and w_val > 0.16:
					col = col.lerp(Color("fff6d1"), 0.55)

				# Bọt sóng trắng vỗ bờ cát (đường cong tự nhiên theo FBM)
				var foam_y := float(shore_base_y) - 8.0 + sin(tx * 11.0) * 6.0 + noise_detail.get_noise_2d(float(x) * 0.8, 12.0) * 8.0
				var df := float(y) - foam_y
				if df > -12.0:
					var lace := noise_detail.get_noise_2d(float(x) * 1.9, float(y) * 2.8)
					var foam_a := clampf((1.0 - absf(df) / 9.0) * (0.72 + lace * 0.55), 0.0, 0.90)
					if df > 0.0:
						# Nước nông phủ lên cát ướt
						var wet_sand := Color("6e523a").lerp(Color("285466"), clampf(1.0 - df / 14.0, 0.0, 0.7))
						col = wet_sand.lerp(Color("f5ebd6"), foam_a)
					else:
						col = col.lerp(Color("f5ebd6"), foam_a * 0.85)
			else:
				# Bờ cát ẩm chuyển dần sang thảm cỏ ven biển có hạt vi mô FBM
				var gt := float(y - shore_base_y) / float(h - shore_base_y)
				var grain := noise_detail.get_noise_2d(float(x) * 2.8, float(y) * 3.4)
				var macro := noise_clouds.get_noise_2d(float(x) * 1.1, float(y) * 1.6)
				var sand := Color("826245").lerp(Color("5e452f"), clampf(macro * 0.5 + 0.5, 0.0, 1.0))
				var grass := Color("1f3822").lerp(Color("142618"), gt)
				var grass_blend := smoothstep(0.22, 0.68, gt + macro * 0.14)
				col = sand.lerp(grass, grass_blend)
				col = col.lightened(grain * 0.08)
				# Ánh cam ấm hắt từ lửa trại (1050, 596) xuống nền cát
				var d_fire := Vector2(float(x) - 1050.0, (float(y) - 602.0) * 1.75).length()
				if d_fire < 185.0:
					var fg := pow(1.0 - d_fire / 185.0, 2.0) * 0.62
					col = col.lerp(Color("ff8833"), fg)
			img.set_pixel(x, y, col)

	# 2) 3 lớp dãy núi đảo lởm chởm FBM có sương khí quyển & viền nắng hoàng hôn
	var m_configs := [
		{"base_y": 390, "col": Color("3f4a66"), "haze": Color("a6746b"), "rim": Color("f0a973"), "amp": 122.0, "seed_off": 0.0, "center_dip": 0.22},
		{"base_y": 396, "col": Color("283e47"), "haze": Color("6b6268"), "rim": Color("d69367"), "amp": 92.0, "seed_off": 340.0, "center_dip": 0.12},
		{"base_y": 402, "col": Color("1a332e"), "haze": Color("3d524c"), "rim": Color("86ab70"), "amp": 66.0, "seed_off": 790.0, "center_dip": 0.04},
	]
	for li: int in range(m_configs.size()):
		var mc: Dictionary = m_configs[li]
		var base_y: int = int(mc["base_y"])
		var m_col: Color = mc["col"]
		var haze_col: Color = mc["haze"]
		var rim_col: Color = mc["rim"]
		var amp: float = float(mc["amp"])
		var soff: float = float(mc["seed_off"])
		var cdip: float = float(mc["center_dip"])
		for x: int in range(w):
			var tx := float(x) / float(w)
			# Hai cụm đỉnh đảo hai bên vịnh, giữa thoáng để mặt trời chiếu xuống biển
			var env := exp(-pow((tx - 0.18) / 0.20, 2.0)) + exp(-pow((tx - 0.83) / 0.21, 2.0)) * 0.95 + cdip * (1.0 - absf(tx - 0.5) * 1.4)
			var r1 := 1.0 - absf(noise_clouds.get_noise_2d(float(x) * 0.55 + soff, 30.0 + float(li) * 90.0))
			var r2 := 1.0 - absf(noise_detail.get_noise_2d(float(x) * 0.9 + soff, 120.0 + float(li) * 40.0))
			var ridge := maxf(0.0, env * (0.58 * r1 + 0.42 * r2) * amp)
			var top_y := clampi(base_y - int(ridge), 120, base_y)
			if top_y >= base_y - 1:
				continue
			for y: int in range(top_y, base_y + 2):
				var t_m := float(y - top_y) / maxf(1.0, float(base_y - top_y))
				var tex_n := noise_detail.get_noise_2d(float(x) * 1.6 + soff, float(y) * 1.6) * 0.08
				var c := m_col.lerp(haze_col, pow(t_m, 1.35) * 0.55).lightened(tex_n)
				if y - top_y <= 3:
					c = rim_col.lerp(c, float(y - top_y) / 4.0)
				img.set_pixel(x, y, c)

	# 3) Đàn chim biển nhỏ bay ngang bầu trời chiều (5 cánh chim V sắc nét)
	var birds := [Vector2(455, 168), Vector2(476, 178), Vector2(495, 163), Vector2(812, 152), Vector2(834, 164)]
	for bp: Vector2 in birds:
		var bx := int(bp.x)
		var by := int(bp.y)
		var bcol := Color("1c2333")
		_line(img, bx - 7, by - 3, bx, by + 1, bcol, 1)
		_line(img, bx, by + 1, bx + 7, by - 3, bcol, 1)

	# 4) Lửa trại chi tiết bên bờ cát (1050, 596 — khớp với menu_vista.gdshader UV 0.82, 0.83)
	var fcx := 1050.0
	var fcy := 598.0
	# Đá cuội xếp vòng quanh bếp lửa
	var stones := [
		Vector3(fcx - 22, fcy + 5, 6.5), Vector3(fcx - 13, fcy + 10, 6.8),
		Vector3(fcx, fcy + 12, 7.2), Vector3(fcx + 13, fcy + 10, 6.8),
		Vector3(fcx + 22, fcy + 5, 6.5), Vector3(fcx - 16, fcy - 1, 5.5),
		Vector3(fcx + 16, fcy - 1, 5.5),
	]
	for st: Vector3 in stones:
		_ellipse(img, st.x, st.y, st.z, st.z * 0.62, Color("3c3f4a"))
		_ellipse(img, st.x - 1.5, st.y - 1.2, st.z * 0.55, st.z * 0.36, Color("7d6f6a"))
	# Khúc củi cháy sém bắt chéo
	_line(img, int(fcx - 15), int(fcy + 4), int(fcx + 14), int(fcy - 2), Color("361e12"), 4)
	_line(img, int(fcx - 13), int(fcy - 3), int(fcx + 15), int(fcy + 5), Color("4f2d1b"), 4)
	# Ngọn lửa 4 tầng sắc nét
	for fy: int in range(int(fcy - 34), int(fcy + 3)):
		var ft := float(int(fcy + 3) - fy) / 37.0
		var sway := sin(float(fy) * 0.28) * 3.0 * ft
		var hw1 := (1.0 - pow(ft, 1.3)) * 13.5
		for fx: int in range(int(fcx + sway - hw1), int(fcx + sway + hw1) + 1):
			_pset(img, fx, fy, Color("d9381e"))
		if ft < 0.82:
			var hw2 := (1.0 - pow(ft / 0.82, 1.2)) * 9.5
			for fx: int in range(int(fcx + sway * 0.7 - hw2), int(fcx + sway * 0.7 + hw2) + 1):
				_pset(img, fx, fy, Color("ff7b1c"))
		if ft < 0.58:
			var hw3 := (1.0 - pow(ft / 0.58, 1.15)) * 6.0
			for fx: int in range(int(fcx + sway * 0.4 - hw3), int(fcx + sway * 0.4 + hw3) + 1):
				_pset(img, fx, fy, Color("ffd152"))
		if ft < 0.32:
			var hw4 := (1.0 - ft / 0.32) * 3.2
			for fx: int in range(int(fcx - hw4), int(fcx + hw4) + 1):
				_pset(img, fx, fy, Color("fff8d6"))
	# Tàn lửa nhỏ bay lên
	for sp: Vector2i in [Vector2i(1042, 558), Vector2i(1056, 550), Vector2i(1049, 540), Vector2i(1062, 566), Vector2i(1038, 570)]:
		_rect(img, sp.x, sp.y, 2, 2, Color("ffdd75"))

	# 5) Rặng cây dừa nhiệt đới & tán dương xỉ sắc nét đóng khung hai bên (chừa thoáng x=180..1100 cho UI)
	_draw_vista_palm(img, Vector2(68, 705), Vector2(142, 178), 1.0)
	_draw_vista_palm(img, Vector2(148, 718), Vector2(198, 258), 0.78)
	_draw_vista_palm(img, Vector2(1212, 705), Vector2(1134, 184), 1.0)
	_draw_vista_palm(img, Vector2(1132, 718), Vector2(1078, 268), 0.76)

	# Cụm dương xỉ & bụi cây có răng cưa lá FBM ở hai góc dưới (không dùng hình tròn trơn!)
	var fern_anchors := [
		Vector3(32, 706, 1.15), Vector3(95, 714, 0.95), Vector3(156, 718, 0.75),
		Vector3(1248, 706, 1.15), Vector3(1184, 714, 0.95), Vector3(1122, 718, 0.72),
	]
	for fa: Vector3 in fern_anchors:
		var is_left := fa.x < 640.0
		for k: int in range(7):
			var ang := (-2.35 + float(k) * 0.30) if is_left else (-0.79 - float(k) * 0.30)
			var flen := (64.0 + float(k % 3) * 24.0) * fa.z
			var col_f := Color("0d1f15") if k % 2 == 0 else Color("173322")
			var rim_f := Color("577d46")
			var steps := 24
			for s: int in range(steps):
				var t := float(s) / float(steps)
				var fx := fa.x + cos(ang) * flen * t
				var fy := fa.y + sin(ang) * flen * t + t * t * 18.0
				var leaf_w := sin(t * PI) * 11.0 * fa.z
				var perp := Vector2(-sin(ang), cos(ang))
				_line(img, int(fx - perp.x * leaf_w), int(fy - perp.y * leaf_w), int(fx + perp.x * leaf_w), int(fy + perp.y * leaf_w), col_f, 2)
				if s % 3 == 0 and t > 0.35:
					_pset(img, int(fx + (perp.x if is_left else -perp.x) * leaf_w * 0.8), int(fy - 1.0), rim_f)

	_save_asset(img, "ui_menu_bg.png")


func _draw_vista_palm(img: Image, base: Vector2, crown: Vector2, scale_f: float) -> void:
	# Thân dừa cong tự nhiên có đốt vỏ cây + viền sáng mặt trời chiều
	var ctrl := (base + crown) * 0.5 + Vector2(-42.0 if base.x < 640.0 else 42.0, -24.0) * scale_f
	var trunk_dk := Color("141b17")
	var trunk_md := Color("242b22")
	var trunk_rim := Color("8a6a43")
	var segs := 44
	for i: int in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var p0 := base.lerp(ctrl, t0).lerp(ctrl.lerp(crown, t0), t0)
		var p1 := base.lerp(ctrl, t1).lerp(ctrl.lerp(crown, t1), t1)
		var rad := int(maxf(3.0, lerpf(13.0, 5.0, t0) * scale_f))
		_line(img, int(p0.x), int(p0.y), int(p1.x), int(p1.y), trunk_dk, rad * 2)
		if i % 2 == 0:
			_line(img, int(p0.x), int(p0.y), int(p1.x), int(p1.y), trunk_md, maxi(2, rad))
		var rim_dx := int(float(rad) * (0.65 if base.x < 640.0 else -0.65))
		_line(img, int(p0.x) + rim_dx, int(p0.y), int(p1.x) + rim_dx, int(p1.y), trunk_rim, 2)

	# Chùm quả dừa dưới tán
	for ci: int in [-1, 0, 1]:
		_ellipse(img, crown.x + float(ci) * 6.0 * scale_f, crown.y + 8.0 * scale_f, 5.0 * scale_f, 5.5 * scale_f, Color("292116"))

	# 8 tàu lá dừa uốn cong duyên dáng với từng lá chét rủ xuống
	var angles := [-2.65, -2.25, -1.78, -1.25, -0.78, -0.35, 0.12, 0.55]
	for ai: int in range(angles.size()):
		var ang: float = angles[ai]
		var flen := (118.0 + float(ai % 3) * 22.0) * scale_f
		var droop := (48.0 + float(ai % 2) * 18.0) * scale_f
		var fcol := Color("0f2217") if ai % 2 == 0 else Color("173322")
		var frim := Color("69874a")
		var steps := 28
		var prev_p := crown
		for s: int in range(1, steps + 1):
			var t := float(s) / float(steps)
			var px := crown.x + cos(ang) * flen * t
			var py := crown.y + sin(ang) * flen * t + t * t * droop
			var cur_p := Vector2(px, py)
			_line(img, int(prev_p.x), int(prev_p.y), int(cur_p.x), int(cur_p.y), fcol, 3)
			if t > 0.12:
				var leaflet_len := sin(t * PI) * 28.0 * scale_f
				var dir_x := 1.0 if cos(ang) >= 0.0 else -1.0
				var lx := px + dir_x * leaflet_len * 0.25
				var ly := py + leaflet_len
				_line(img, int(px), int(py), int(lx), int(ly), fcol, 2)
				if s % 2 == 0:
					_pset(img, int(px), int(py) - 1, frim)
			prev_p = cur_p
