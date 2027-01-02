extends SceneTree

## Standalone baker cho 9 loài thú mới + nâng cấp Frame 1 (Thân+Đầu sạch không chân tĩnh)
## cho toàn bộ 42 loài thú/quái có khớp trong Primal Lands.
## KHÔNG bao giờ đụng tới statue_*.png, memorial_statue.gd, zone_db.gd hay bất kỳ tài nguyên nào khác!
##
## Chạy: D:\Godot_v4.7-stable_win64_console.exe --headless --path src -s ../tools/bake_articulated_animals.gd

const OUT_LINE := Color("181425")
const ASSETS_DIR := "res://assets/"
const BACKUP_DIR := "../nhu-that/ban-goc/animals/"


func _init() -> void:
	print("=== BAKE ARTICULATED ANIMALS (NHU-THAT) ===")
	_bake_9_new_animals()
	_upgrade_existing_42_sheets()
	print("=== HOAN TAT BAKE 51 LOAI CO KHOP ===")
	quit(0)


# --- Helpers vẽ pixel giải phẫu mịn ------------------------------------------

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
	var x0 := int(floor(cx - rx - 1.0))
	var x1 := int(ceil(cx + rx + 1.0))
	var y0 := int(floor(cy - ry - 1.0))
	var y1 := int(ceil(cy + ry + 1.0))
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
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


func _poly_tri(img: Image, p0: Vector2, p1: Vector2, p2: Vector2, col: Color) -> void:
	var min_x := int(floor(minf(p0.x, minf(p1.x, p2.x))))
	var max_x := int(ceil(maxf(p0.x, maxf(p1.x, p2.x))))
	var min_y := int(floor(minf(p0.y, minf(p1.y, p2.y))))
	var max_y := int(ceil(maxf(p0.y, maxf(p1.y, p2.y))))
	var area := (p1.x - p0.x) * (p2.y - p0.y) - (p2.x - p0.x) * (p1.y - p0.y)
	if absf(area) < 0.001:
		return
	for y: int in range(min_y, max_y + 1):
		for x: int in range(min_x, max_x + 1):
			var px := float(x) + 0.5
			var py := float(y) + 0.5
			var w0 := ((p1.x - px) * (p2.y - py) - (p2.x - px) * (p1.y - py)) / area
			var w1 := ((p2.x - px) * (p0.y - py) - (p0.x - px) * (p2.y - py)) / area
			var w2 := 1.0 - w0 - w1
			if w0 >= -0.001 and w1 >= -0.001 and w2 >= -0.001:
				_pset(img, x, y, col)


func _outline(img: Image, col: Color = OUT_LINE) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := img.duplicate() as Image
	for y: int in range(h):
		for x: int in range(w):
			if img.get_pixel(x, y).a > 0.2:
				continue
			var hit := false
			for off: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var nx := x + off.x
				var ny := y + off.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h:
					if img.get_pixel(nx, ny).a > 0.5:
						hit = true
						break
			if hit:
				out.set_pixel(x, y, col)
	return out


func _strip_outline(img: Image) -> Image:
	# Gỡ lớp viền đen ngoài cùng (OUT_LINE) trước khi tỉa sạch chân/cánh rồi viền lại mịn
	var w := img.get_width()
	var h := img.get_height()
	var out := img.duplicate() as Image
	for y: int in range(h):
		for x: int in range(w):
			var c := img.get_pixel(x, y)
			if c.a < 0.2:
				continue
			var luma := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			if luma < 0.15:
				var near_trans := false
				for off: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					var nx := x + off.x
					var ny := y + off.y
					if nx < 0 or ny < 0 or nx >= w or ny >= h or img.get_pixel(nx, ny).a < 0.2:
						near_trans = true
						break
				if near_trans:
					out.set_pixel(x, y, Color(0, 0, 0, 0))
	return out


func _enrich_nhu_that(raw_img: Image, species: String) -> Image:
	# Chất liệu NHƯ THẬT: ánh sáng đỉnh lưng ấm, AO gầm bụng + vân lông/vảy vi mô bất đẳng hướng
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
			if luma < 0.14 or luma > 0.94:
				continue
			# Vân lông chạy ngang (x*9 + y*31) tạo sợi lông / nếp da tự nhiên
			var grain := sin(float(x * 9 + y * 31 + seed_sp) * 1.13) * 0.5 + 0.5
			var micro := (grain - 0.5) * 0.065
			var form := lerpf(0.055, -0.065, vt)
			var dv := form + micro
			if dv > 0.0:
				out.set_pixel(x, y, c.lightened(dv))
			else:
				out.set_pixel(x, y, c.darkened(-dv))
	return out


func _save_asset(img: Image, filename: String) -> void:
	var err := img.save_png(ASSETS_DIR + filename)
	if err != OK:
		push_error("Failed to save %s: %d" % [filename, err])


func _save_new_creature(full_raw: Image, torso_raw: Image, species: String) -> void:
	var w := full_raw.get_width()
	var h := full_raw.get_height()
	var full_rich := _enrich_nhu_that(full_raw, species)
	var torso_rich := _enrich_nhu_that(torso_raw, species)
	var full_out := _outline(full_rich)
	var torso_out := _outline(torso_rich)
	_save_asset(full_out, "%s.png" % species)

	# Sheet 4 khung: Frame 0 = Full (cho SunShadow & low_spec), Frame 1 = Torso+Head SẠCH (cho CreatureLimbs!),
	# Frame 2 & 3 = biến thể nhịp bước nhẹ (cho low_spec)
	var sheet := _new_img(w * 4, h)
	sheet.blit_rect(full_out, Rect2i(0, 0, w, h), Vector2i(0, 0))
	sheet.blit_rect(torso_out, Rect2i(0, 0, w, h), Vector2i(w, 0))
	var f2 := _shift_bob(full_out, 0, -1)
	var f3 := _shift_bob(full_out, 1, 0)
	sheet.blit_rect(f2, Rect2i(0, 0, w, h), Vector2i(w * 2, 0))
	sheet.blit_rect(f3, Rect2i(0, 0, w, h), Vector2i(w * 3, 0))
	_save_asset(sheet, "%s_sheet.png" % species)


func _shift_bob(src: Image, dx: int, dy: int) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var dst := _new_img(w, h)
	for y: int in range(h):
		for x: int in range(w):
			var nx := x + dx
			var ny := y + dy
			if nx >= 0 and ny >= 0 and nx < w and ny < h:
				dst.set_pixel(nx, ny, src.get_pixel(x, y))
	return dst


# --- 1) BAKE 9 LOÀI ĐỘNG VẬT MỚI (NHƯ THẬT) ---------------------------------

func _bake_9_new_animals() -> void:
	print("  -- Baking 9 brand-new articulated animals --")

	# 1. Sư tử bờm vàng (lion 54x40)
	var ln_t := _new_img(54, 40)
	_ellipse(ln_t, 30, 21, 13.0, 6.8, Color("b37e32"))
	_ellipse(ln_t, 30, 19, 11.8, 5.6, Color("dba44e"))
	_ellipse(ln_t, 29, 16, 8.8, 3.0, Color("f5cb78"))
	_ellipse(ln_t, 29, 25, 9.2, 2.4, Color("f7e4bc"))
	# Bờm sư tử nhiều lớp rậm rạp ôm vai và cổ
	_ellipse(ln_t, 16, 17, 8.8, 9.2, Color("4a2611"))
	_ellipse(ln_t, 15, 16, 7.6, 8.0, Color("703b19"))
	_ellipse(ln_t, 15, 14, 6.2, 5.2, Color("945123"))
	# Đầu, mõm sáng, tai tròn & mắt hổ phách
	_ellipse(ln_t, 12, 16, 5.2, 4.6, Color("e3ac54"))
	_ellipse(ln_t, 7, 18, 3.4, 2.6, Color("f7e5c0"))
	_ellipse(ln_t, 12, 10, 2.2, 2.2, Color("703b19"))
	_ellipse(ln_t, 16, 10, 2.2, 2.2, Color("4a2611"))
	_pset(ln_t, 4, 17, Color("38211a"))
	_rect(ln_t, 9, 14, 2, 2, Color("ffb703"))
	_pset(ln_t, 9, 14, OUT_LINE)
	var ln_f := ln_t.duplicate() as Image
	_line(ln_f, 41, 20, 49, 15, Color("c48d3b"), 3)
	_ellipse(ln_f, 50, 14, 2.8, 2.4, Color("4a2611"))
	for lx: int in [18, 34]:
		_rect(ln_f, lx, 25, 4, 12, Color("dba44e"))
		_rect(ln_f, lx, 35, 4, 2, Color("f7e4bc"))
	_save_new_creature(ln_f, ln_t, "lion")

	# 2. Sói xám rừng sâu (wolf 48x36)
	var wf_t := _new_img(48, 36)
	_ellipse(wf_t, 26, 18, 11.4, 5.8, Color("5f6773"))
	_ellipse(wf_t, 26, 16, 10.2, 4.6, Color("8a929e"))
	_ellipse(wf_t, 25, 14, 7.4, 2.4, Color("b8c0cc"))
	_ellipse(wf_t, 25, 22, 8.2, 2.2, Color("dfe5ed"))
	# Bờm cổ lông dày + đầu sói sắc sảo + tai nhọn
	_ellipse(wf_t, 15, 16, 5.8, 5.4, Color("707885"))
	_ellipse(wf_t, 14, 18, 4.8, 3.2, Color("dce3eb"))
	_ellipse(wf_t, 10, 14, 4.6, 3.8, Color("8a929e"))
	_ellipse(wf_t, 5, 15, 3.2, 2.0, Color("c5cdd9"))
	_poly_tri(wf_t, Vector2(9, 11), Vector2(10, 5), Vector2(13, 11), Color("4f5661"))
	_poly_tri(wf_t, Vector2(12, 11), Vector2(14, 6), Vector2(16, 11), Color("8a929e"))
	_pset(wf_t, 2, 15, OUT_LINE)
	_rect(wf_t, 8, 13, 2, 2, Color("ffd166"))
	_pset(wf_t, 8, 13, OUT_LINE)
	var wf_f := wf_t.duplicate() as Image
	_line(wf_f, 36, 17, 44, 14, Color("6c7480"), 4)
	for lx: int in [17, 30]:
		_rect(wf_f, lx, 22, 3, 11, Color("8a929e"))
	_save_new_creature(wf_f, wf_t, "wolf")

	# 3. Hươu cao cổ (giraffe 52x62)
	var gf_t := _new_img(52, 62)
	# Thân nghiêng dốc đặc trưng + cổ vươn cao thanh thoát
	_ellipse(gf_t, 29, 36, 11.5, 7.6, Color("c79544"))
	_ellipse(gf_t, 28, 34, 10.4, 6.4, Color("ebbf6e"))
	_ellipse(gf_t, 27, 31, 7.5, 3.4, Color("fae0a2"))
	_line(gf_t, 20, 32, 15, 12, Color("ebbf6e"), 6)
	_line(gf_t, 21, 31, 16, 12, Color("fae0a2"), 2)
	# Bờm cổ ngắn sẫm
	_line(gf_t, 23, 30, 18, 11, Color("5c3214"), 2)
	# Mảng đốm đa giác nâu hạt dẻ trên cổ và thân
	for sp: Vector2i in [Vector2i(16, 18), Vector2i(18, 24), Vector2i(19, 29), Vector2i(24, 33), Vector2i(29, 32), Vector2i(34, 34), Vector2i(26, 38), Vector2i(32, 38)]:
		_ellipse(gf_t, float(sp.x), float(sp.y), 2.1, 1.8, Color("8c4d20"))
	# Đầu hươu cao cổ + 2 sừng ossicones + mõm dài
	_ellipse(gf_t, 13, 11, 4.4, 3.4, Color("ebbf6e"))
	_ellipse(gf_t, 8, 12, 3.0, 2.2, Color("fae0a2"))
	_line(gf_t, 14, 8, 14, 4, Color("8c4d20"), 2)
	_line(gf_t, 17, 8, 18, 4, Color("8c4d20"), 2)
	_pset(gf_t, 14, 4, Color("3d200d"))
	_pset(gf_t, 18, 4, Color("3d200d"))
	_rect(gf_t, 11, 10, 2, 2, OUT_LINE)
	_pset(gf_t, 11, 10, Color.WHITE)
	var gf_f := gf_t.duplicate() as Image
	_line(gf_f, 39, 36, 44, 48, Color("c79544"), 2)
	for lx: int in [20, 34]:
		_rect(gf_f, lx, 40, 3, 19, Color("ebbf6e"))
		_rect(gf_f, lx, 57, 3, 2, Color("2b2119"))
	_save_new_creature(gf_f, gf_t, "giraffe")

	# 4. Ngựa vằn thảo nguyên (zebra 50x40)
	var zb_t := _new_img(50, 40)
	_ellipse(zb_t, 27, 21, 11.8, 6.6, Color("d4cfc4"))
	_ellipse(zb_t, 27, 19, 10.8, 5.6, Color("f5f2eb"))
	_ellipse(zb_t, 26, 16, 7.6, 2.8, Color("ffffff"))
	_line(zb_t, 18, 19, 14, 11, Color("f5f2eb"), 6)
	# Bờm dựng sọc đen-trắng đặc trưng
	_line(zb_t, 20, 16, 16, 8, Color("1e1c24"), 3)
	for my: int in [9, 12, 15]:
		_pset(zb_t, 17 + (my - 9) / 2, my, Color("ffffff"))
	# Vằn đen cong sắc nét trên thân & cổ
	for sx: int in [20, 24, 28, 32, 36]:
		_line(zb_t, sx, 14, sx + 1, 23, Color("1e1c24"), 2)
	_line(zb_t, 14, 13, 18, 14, Color("1e1c24"), 1)
	_line(zb_t, 15, 16, 19, 17, Color("1e1c24"), 1)
	# Đầu & mõm đen
	_ellipse(zb_t, 12, 11, 4.4, 3.6, Color("f5f2eb"))
	_ellipse(zb_t, 7, 13, 2.8, 2.4, Color("2e2c36"))
	_poly_tri(zb_t, Vector2(12, 8), Vector2(13, 4), Vector2(15, 8), Color("1e1c24"))
	_rect(zb_t, 10, 10, 2, 2, OUT_LINE)
	_pset(zb_t, 10, 10, Color.WHITE)
	var zb_f := zb_t.duplicate() as Image
	_line(zb_f, 38, 19, 44, 28, Color("1e1c24"), 2)
	for lx: int in [18, 32]:
		_rect(zb_f, lx, 25, 3, 12, Color("f5f2eb"))
		_rect(zb_f, lx, 35, 3, 2, Color("1e1c24"))
	_save_new_creature(zb_f, zb_t, "zebra")

	# 5. Tê giác một sừng (rhino 58x42)
	var rh_t := _new_img(58, 42)
	_ellipse(rh_t, 33, 22, 14.5, 9.4, Color("4e525c"))
	_ellipse(rh_t, 32, 20, 13.2, 8.0, Color("707582"))
	_ellipse(rh_t, 30, 16, 9.4, 4.0, Color("969ca8"))
	# Nếp da giáp vai & hông đặc trưng tê giác
	_line(rh_t, 24, 14, 24, 28, Color("3e424a"), 2)
	_line(rh_t, 39, 15, 39, 28, Color("3e424a"), 2)
	# Đầu nặng, tai nhọn & cặp sừng cong uy lực
	_ellipse(rh_t, 16, 21, 7.2, 6.2, Color("686d78"))
	_ellipse(rh_t, 10, 23, 4.8, 3.8, Color("5a5e69"))
	_ellipse(rh_t, 19, 13, 2.2, 2.8, Color("4e525c"))
	_poly_tri(rh_t, Vector2(6, 21), Vector2(4, 11), Vector2(10, 20), Color("d9d2be"))
	_poly_tri(rh_t, Vector2(11, 20), Vector2(11, 15), Vector2(14, 19), Color("bdb6a2"))
	_rect(rh_t, 14, 19, 2, 2, OUT_LINE)
	_pset(rh_t, 14, 19, Color.WHITE)
	var rh_f := rh_t.duplicate() as Image
	for lx: int in [21, 38]:
		_rect(rh_f, lx, 27, 6, 12, Color("686d78"))
		_rect(rh_f, lx, 37, 6, 2, Color("d9d4c7"))
	_save_new_creature(rh_f, rh_t, "rhino")

	# 6. Hà mã đầm lầy (hippo 56x40)
	var hp_t := _new_img(56, 40)
	_ellipse(hp_t, 32, 22, 14.5, 9.6, Color("5e4a54"))
	_ellipse(hp_t, 31, 20, 13.4, 8.2, Color("856b78"))
	_ellipse(hp_t, 30, 16, 9.8, 4.2, Color("ad919f"))
	_ellipse(hp_t, 31, 27, 10.2, 3.2, Color("c4a7b2"))
	# Đầu & mõm vuông rộng cực to + lỗ mũi, mắt, tai nhỏ nhô cao
	_ellipse(hp_t, 16, 21, 7.8, 6.8, Color("856b78"))
	_ellipse(hp_t, 9, 22, 5.8, 5.0, Color("a68896"))
	_ellipse(hp_t, 10, 24, 4.6, 2.8, Color("c7a3ae"))
	_ellipse(hp_t, 17, 13, 2.0, 2.2, Color("6e5662"))
	_ellipse(hp_t, 20, 13, 2.0, 2.2, Color("5e4a54"))
	_pset(hp_t, 6, 20, Color("3b2c33"))
	_pset(hp_t, 9, 20, Color("3b2c33"))
	_rect(hp_t, 14, 17, 2, 2, OUT_LINE)
	_pset(hp_t, 14, 17, Color.WHITE)
	var hp_f := hp_t.duplicate() as Image
	for lx: int in [19, 36]:
		_rect(hp_f, lx, 27, 6, 10, Color("7a616e"))
	_save_new_creature(hp_f, hp_t, "hippo")

	# 7. Lạc đà hai bướu (camel 56x48)
	var cm_t := _new_img(56, 48)
	# Thân & 2 bướu lông dày
	_ellipse(cm_t, 30, 26, 13.5, 7.4, Color("ad7d40"))
	_ellipse(cm_t, 30, 24, 12.4, 6.2, Color("d9a662"))
	_ellipse(cm_t, 25, 17, 4.8, 5.2, Color("c99553"))
	_ellipse(cm_t, 25, 16, 3.6, 3.8, Color("f0c486"))
	_ellipse(cm_t, 35, 17, 4.8, 5.2, Color("c99553"))
	_ellipse(cm_t, 35, 16, 3.6, 3.8, Color("f0c486"))
	# Cổ cong chữ U + bờm lông cổ xù + đầu thanh
	_line(cm_t, 19, 25, 14, 27, Color("c4904d"), 6)
	_line(cm_t, 14, 27, 12, 16, Color("d9a662"), 5)
	_ellipse(cm_t, 14, 28, 3.8, 3.2, Color("a67437"))
	_ellipse(cm_t, 10, 15, 4.6, 3.4, Color("e8b976"))
	_ellipse(cm_t, 5, 16, 2.8, 2.2, Color("f5cf95"))
	_ellipse(cm_t, 13, 12, 1.8, 1.8, Color("ad7d40"))
	_rect(cm_t, 9, 14, 2, 2, OUT_LINE)
	_pset(cm_t, 9, 14, Color.WHITE)
	var cm_f := cm_t.duplicate() as Image
	for lx: int in [19, 36]:
		_rect(cm_f, lx, 30, 4, 15, Color("d9a662"))
	_save_new_creature(cm_f, cm_t, "camel")

	# 8. Chuột túi Kangaroo (kangaroo 44x44)
	var kg_t := _new_img(44, 44)
	# Thân dựng chéo năng động + bụng sáng + túi trước bụng
	_ellipse(kg_t, 24, 26, 8.6, 9.2, Color("995b2e"))
	_ellipse(kg_t, 23, 25, 7.6, 8.0, Color("c77d46"))
	_ellipse(kg_t, 21, 22, 5.4, 5.2, Color("e39f68"))
	_ellipse(kg_t, 19, 28, 4.4, 5.4, Color("f2d5b3"))
	_line(kg_t, 16, 27, 21, 29, Color("8c5227"), 1)  # miệng túi
	# Cổ & đầu thon + đôi tai dài dựng
	_line(kg_t, 19, 19, 16, 12, Color("c77d46"), 5)
	_ellipse(kg_t, 14, 12, 4.4, 3.4, Color("d68c54"))
	_ellipse(kg_t, 9, 13, 2.8, 2.0, Color("e8a974"))
	_ellipse(kg_t, 16, 6, 1.8, 3.6, Color("995b2e"))
	_ellipse(kg_t, 19, 7, 1.8, 3.4, Color("c77d46"))
	_pset(kg_t, 6, 13, OUT_LINE)
	_rect(kg_t, 12, 11, 2, 2, OUT_LINE)
	_pset(kg_t, 12, 11, Color.WHITE)
	var kg_f := kg_t.duplicate() as Image
	_line(kg_f, 30, 30, 41, 37, Color("b06b38"), 4)
	_line(kg_f, 25, 32, 28, 39, Color("c77d46"), 4)
	_line(kg_f, 28, 39, 18, 41, Color("995b2e"), 3)
	_save_new_creature(kg_f, kg_t, "kangaroo")

	# 9. Cú mèo mắt vàng (owl 44x36) — Frame 1 chỉ có thân+đầu tròn để CreatureLimbs vẽ cánh 2 khớp!
	var ow_t := _new_img(44, 36)
	_ellipse(ow_t, 22, 21, 7.6, 8.6, Color("634128"))
	_ellipse(ow_t, 22, 20, 6.6, 7.4, Color("8f6340"))
	_ellipse(ow_t, 22, 22, 4.8, 5.4, Color("e8d8c0")) # ngực kem vằn nâu
	for by: int in [19, 22, 25]:
		_line(ow_t, 19, by, 25, by, Color("734f32"), 1)
	# Đầu tròn, đĩa mặt sáng, 2 chùm lông tai, mỏ quặp & đôi mắt vàng rực
	_ellipse(ow_t, 22, 11, 6.6, 5.6, Color("8f6340"))
	_ellipse(ow_t, 22, 12, 5.2, 4.0, Color("f0e2cc"))
	_poly_tri(ow_t, Vector2(16, 9), Vector2(14, 4), Vector2(19, 7), Color("593a22"))
	_poly_tri(ow_t, Vector2(28, 9), Vector2(30, 4), Vector2(25, 7), Color("593a22"))
	_rect(ow_t, 18, 10, 3, 3, Color("ffbe0b"))
	_pset(ow_t, 19, 11, OUT_LINE)
	_pset(ow_t, 18, 10, Color.WHITE)
	_rect(ow_t, 23, 10, 3, 3, Color("ffbe0b"))
	_pset(ow_t, 24, 11, OUT_LINE)
	_pset(ow_t, 23, 10, Color.WHITE)
	_poly_tri(ow_t, Vector2(21, 12), Vector2(23, 12), Vector2(22, 15), Color("d98a2b"))
	var ow_f := ow_t.duplicate() as Image
	_poly_tri(ow_f, Vector2(16, 18), Vector2(3, 12), Vector2(11, 25), Color("634128"))
	_poly_tri(ow_f, Vector2(28, 18), Vector2(41, 12), Vector2(33, 25), Color("634128"))
	_save_new_creature(ow_f, ow_t, "owl")


# --- 2) NÂNG CẤP 42 LOÀI HIỆN CÓ: TẠO FRAME 1 THÂN+ĐẦU SẠCH KHÔNG CHÂN TĨNH ---

func _upgrade_existing_42_sheets() -> void:
	# Quy tắc cắt chân/cánh/đuôi/vòi sạch cho từng loài (tính từ ảnh gốc <sp>.png trong ban-goc/animals/):
	# "cut_y": cắt toàn bộ pixel có y >= cut_y (loại bỏ sạch chân tĩnh để CreatureLimbs vẽ khớp 2 xương!)
	# "cut_tail_x": cắt phần đuôi tĩnh bên phải (x >= cut_tail_x) nếu CreatureLimbs vẽ đuôi 3 khớp
	# "cut_trunk_x": cắt vòi tĩnh bên trái nếu CreatureLimbs vẽ vòi 3 khớp
	# "keep_center_x": giữ dải thân giữa (cho loài bay eagle, pterosaur, cave_bat để cắt sạch cánh tĩnh)
	var specs := {
		"fowl": {"cut_y": 25},
		"pigeon": {"cut_y": 22},
		"duck": {"cut_y": 22},
		"goat": {"cut_y": 26, "cut_tail_x": 35},
		"sheep": {"cut_y": 26},
		"boar": {"cut_y": 29, "cut_tail_x": 35},
		"rabbit": {"cut_y": 24},
		"deer": {"cut_y": 31, "cut_tail_x": 40},
		"fox": {"cut_y": 23, "cut_tail_x": 30},
		"mole": {"cut_y": 23, "cut_tail_x": 30},
		"tortoise": {"cut_y": 26, "cut_tail_x": 38},
		"triceratops": {"cut_y": 29, "cut_tail_x": 45},
		"parasaur": {"cut_y": 30, "cut_tail_x": 37},
		"stegosaurus": {"cut_y": 30, "cut_tail_x": 45},
		"ankylosaurus": {"cut_y": 29, "cut_tail_x": 45},
		"heron": {"cut_y": 30},
		"monkey": {"cut_y": 29, "cut_tail_x": 31},
		"mammoth": {"cut_y": 37, "cut_tail_x": 60, "cut_trunk_x": 16, "cut_trunk_y": 28},
		"penguin": {"cut_y": 31},
		"arctic_fox": {"cut_y": 23, "cut_tail_x": 31},
		"cow": {"cut_y": 27, "cut_tail_x": 40},
		"horse": {"cut_y": 30, "cut_tail_x": 41},
		"panda": {"cut_y": 27},
		"peacock": {"cut_y": 29},
		"brachiosaurus": {"cut_y": 42, "cut_tail_x": 53},
		"reindeer": {"cut_y": 31, "cut_tail_x": 40},
		"flamingo": {"cut_y": 29},
		"dog": {"cut_y": 23, "cut_tail_x": 30},
		"cat": {"cut_y": 22, "cut_tail_x": 26},
		"buffalo": {"cut_y": 28, "cut_tail_x": 44},
		"elephant": {"cut_y": 35, "cut_tail_x": 58, "cut_trunk_x": 16, "cut_trunk_y": 27},
		"tiger": {"cut_y": 25, "cut_tail_x": 40},
		"bear": {"cut_y": 29},
		"ostrich": {"cut_y": 32},
		"snow_leopard": {"cut_y": 24, "cut_tail_x": 38},
		"raptor": {"cut_y": 28, "cut_tail_x": 37},
		"polar_bear": {"cut_y": 29},
		"crocodile": {"cut_y": 22, "cut_tail_x": 47},
		"boss_rex": {"cut_y": 39, "cut_tail_x": 54},
		# Loài bay: giữ thân+đầu+đuôi giữa, cắt sạch 2 cánh tĩnh để CreatureLimbs vẽ cánh 2 khớp
		"eagle": {"keep_x_min": 18, "keep_x_max": 32},
		"pterosaur": {"keep_x_min": 14, "keep_x_max": 36, "keep_y_min": 11, "keep_y_max": 31},
		"cave_bat": {"keep_x_min": 14, "keep_x_max": 28},
	}

	var count := 0
	for sp_var in specs.keys():
		var sp := String(sp_var)
		var cfg: Dictionary = specs[sp]
		var full_path := BACKUP_DIR + "%s.png" % sp
		var sheet_path := BACKUP_DIR + "%s_sheet.png" % sp
		var full_img := Image.new()
		var sheet_img := Image.new()
		if full_img.load(full_path) != OK or sheet_img.load(sheet_path) != OK:
			push_warning("Khong doc duoc ban goc cho %s" % sp)
			continue

		var w := full_img.get_width()
		var h := full_img.get_height()
		# Tạo Torso+Head sạch từ bản gốc không có viền cũ, tỉa sạch chân/cánh/đuôi tĩnh rồi làm giàu bề mặt & viền lại
		var clean := _strip_outline(full_img)
		if cfg.has("cut_y"):
			var cy := int(cfg["cut_y"])
			for y: int in range(cy, h):
				for x: int in range(w):
					clean.set_pixel(x, y, Color(0, 0, 0, 0))
		if cfg.has("cut_tail_x"):
			var tx := int(cfg["cut_tail_x"])
			for y: int in range(h):
				for x: int in range(tx, w):
					clean.set_pixel(x, y, Color(0, 0, 0, 0))
		if cfg.has("cut_trunk_x"):
			var trx := int(cfg["cut_trunk_x"])
			var tr_y := int(cfg.get("cut_trunk_y", 26))
			for y: int in range(tr_y, h):
				for x: int in range(0, trx):
					var pc := clean.get_pixel(x, y)
					var pl := pc.r * 0.299 + pc.g * 0.587 + pc.b * 0.114
					# Giữ nguyên cặp ngà trắng ngà của Voi / Ma Mút, chỉ tỉa thân vòi để CreatureLimbs vẽ vòi 3 khớp!
					if pl < 0.78:
						clean.set_pixel(x, y, Color(0, 0, 0, 0))
		if cfg.has("keep_x_min"):
			var xmin := int(cfg["keep_x_min"])
			var xmax := int(cfg["keep_x_max"])
			var ymin := int(cfg.get("keep_y_min", 0))
			var ymax := int(cfg.get("keep_y_max", h))
			for y: int in range(h):
				for x: int in range(w):
					if x < xmin or x > xmax or y < ymin or y > ymax:
						clean.set_pixel(x, y, Color(0, 0, 0, 0))

		var torso_rich := _enrich_nhu_that(clean, sp)
		var torso_out := _outline(torso_rich)

		# Ghi đè Frame 1 trong <sp>_sheet.png bằng Torso+Head sạch, giữ nguyên Frame 0, 2, 3 full-body cho SunShadow & low_spec!
		var new_sheet := sheet_img.duplicate() as Image
		new_sheet.blit_rect(torso_out, Rect2i(0, 0, w, h), Vector2i(w, 0))
		_save_asset(new_sheet, "%s_sheet.png" % sp)
		count += 1

	print("  -- Upgraded Frame 1 clean torso for %d existing creatures --" % count)
