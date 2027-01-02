class_name CreatureLimbs
extends Node2D

## Hệ thống khớp chân, đuôi, vòi & cánh 2-3 khớp mượt 60-120 FPS cho toàn bộ động vật & quái thú:
## - Gồm 2 lớp: Back (vẽ sau thân) và Front (vẽ trước thân) giống hệt PlayerLimbs.
## - Giải động học ngược 2 xương (2-bone IK) theo đúng giải phẫu từng họ:
##   * Pachyderm (voi, ma mút, khủng long cổ dài, tê giác, hà mã): 4 chân trụ nặng 4 nhịp + vòi voi 3 khớp uốn cong.
##   * Ungulate (ngựa, ngựa vằn, hươu cao cổ, hươu, tuần lộc, bò, trâu, dê, cừu, heo, lạc đà): gối trước gập sau, cổ chân sau gập ngược (hock) + móng guốc.
##   * Carnivore (hổ, sư tử, sói, báo tuyết, chó, mèo, cáo, gấu, gấu trúc, khỉ, chuột chũi): đệm bàn chân, chạy phi nước đại + đuôi S 3 khớp.
##   * Hopper (kangaroo, thỏ): cặp chân sau chữ Z bật nhảy đàn hồi + tay trước nhỏ + đuôi giữ thăng bằng.
##   * QuadDino (ba sừng, gai lưng, bọc giáp, rùa): 4 chân bò sát có móng vuốt + đuôi chùy/gai 3 khớp.
##   * BipedDino (raptor, parasaur, boss T-Rex): 2 chân khủng long cơ bắp + 2 tay vuốt + đuôi dài cân bằng.
##   * Sprawler (cá sấu): 4 chân bò sát xoải ngang + đuôi giáp uốn sóng.
##   * Bird (gà, bồ câu, vịt, cò, hồng hạc, công, đà điểu, cánh cụt): 2 chân chim gập khớp sau + ngón/màng bơi (+ cánh vây cánh cụt).
##   * Flyer (đại bàng, cú mèo, dực long, dơi hang): đôi cánh 2 khớp vỗ mượt + móng vuốt gập dưới bụng.

const C_OUTLINE := Color("181425")

var is_back_layer := false
var species := "fowl"
var flip_h := false            # false = quay mặt sang TRÁI (mặc định sprite), true = quay sang PHẢI

# Trạng thái chuyển động & biểu cảm
var gait_phase := 0.0
var move_blend := 0.0
var fast_blend := 0.0
var idle_t := 0.0
var peck_dip := 0.0
var call_pulse := 0.0
var is_flying := false

# Kết quả xuất ra cho Animal / Enemy để đồng bộ nhún thân & âm thanh bước chân
var torso_bob := 0.0
var torso_pitch := 0.0
var step_triggered := false
var step_sound_kind := "paw"

var _prev_step_half := -1

# Khớp đã tính cho tối đa 4 chân (F_near, F_far, H_near, H_far) + đuôi + vòi + cánh
var _f_sh_n := Vector2.ZERO
var _f_kn_n := Vector2.ZERO
var _f_ft_n := Vector2.ZERO
var _f_lf_n := 0.0

var _f_sh_f := Vector2.ZERO
var _f_kn_f := Vector2.ZERO
var _f_ft_f := Vector2.ZERO
var _f_lf_f := 0.0

var _h_hp_n := Vector2.ZERO
var _h_kn_n := Vector2.ZERO
var _h_ft_n := Vector2.ZERO
var _h_lf_n := 0.0

var _h_hp_f := Vector2.ZERO
var _h_kn_f := Vector2.ZERO
var _h_ft_f := Vector2.ZERO
var _h_lf_f := 0.0

var _tail_pts: PackedVector2Array = PackedVector2Array()
var _trunk_pts: PackedVector2Array = PackedVector2Array()
var _wing_n_pts: PackedVector2Array = PackedVector2Array()
var _wing_f_pts: PackedVector2Array = PackedVector2Array()

static var _rigs_cache: Dictionary = {}


static func has_rig(sp: String) -> bool:
	return _get_rigs().has(sp)


static func get_rig(sp: String) -> Dictionary:
	return _get_rigs().get(sp, {})


static func _make_rig(
	kind: String,
	sh: Vector2, hip: Vector2,
	lf1: float, lf2: float, lh1: float, lh2: float,
	rf: float, rh: float,
	stride: float, lift: float, cad: float,
	c_main: String, c_hi: String, c_dark: String, c_foot: String,
	extra: Dictionary = {}
) -> Dictionary:
	var d := {
		"kind": kind,
		"sh": sh,
		"hip": hip,
		"lf1": lf1,
		"lf2": lf2,
		"lh1": lh1,
		"lh2": lh2,
		"rf": rf,
		"rh": rh,
		"stride": stride,
		"lift": lift,
		"cad": cad,
		"c_main": Color(c_main),
		"c_hi": Color(c_hi),
		"c_dark": Color(c_dark),
		"c_foot": Color(c_foot),
	}
	for k in extra.keys():
		d[k] = extra[k]
	return d


static func _get_rigs() -> Dictionary:
	if not _rigs_cache.is_empty():
		return _rigs_cache

	# Tất cả toạ độ tính theo hướng chuẩn QUAY TRÁI (flip_h = false), mặt đất y = 0.0.
	# Khi flip_h = true (quay phải), mọi toạ độ X tự động đổi dấu theo flip_sign = -1.0.
	_rigs_cache = {
		# --- 1) PACHYDERM & SAUROPOD (Chân trụ lớn 4 nhịp + vòi / đuôi) ---
		"elephant": _make_rig("pachyderm", Vector2(-8.0, -19.5), Vector2(12.5, -19.5), 10.5, 10.0, 10.5, 10.0, 3.6, 3.8, 7.5, 3.2, 5.2, "767c8a", "9aa1b0", "4e535e", "ebe5d8", {
			"step": "heavy",
			"tail": {"root": Vector2(21.0, -25.0), "len": 11.0, "thick": 1.3, "style": "tuft"},
			"trunk": {"root": Vector2(-20.0, -27.5), "len": 19.5, "thick": 2.9},
		}),
		"mammoth": _make_rig("pachyderm", Vector2(-8.5, -20.5), Vector2(13.0, -20.5), 11.0, 10.5, 11.0, 10.5, 4.0, 4.1, 7.5, 3.2, 5.0, "7a4e32", "a36c47", "4d2e1b", "e0d5c1", {
			"step": "heavy",
			"tail": {"root": Vector2(21.5, -25.5), "len": 10.0, "thick": 1.6, "style": "tuft"},
			"trunk": {"root": Vector2(-20.5, -28.0), "len": 20.5, "thick": 3.0},
		}),
		"brachiosaurus": _make_rig("pachyderm", Vector2(-7.5, -22.5), Vector2(11.5, -20.5), 12.0, 11.5, 11.0, 10.5, 3.6, 3.7, 7.8, 3.0, 4.8, "6c8f63", "92b886", "486342", "d9d0b8", {
			"step": "heavy",
			"tail": {"root": Vector2(18.0, -22.0), "len": 18.0, "thick": 3.2, "style": "dino"},
		}),
		"rhino": _make_rig("pachyderm", Vector2(-8.5, -14.5), Vector2(10.5, -14.5), 7.8, 7.5, 8.0, 7.5, 3.2, 3.3, 6.8, 2.8, 6.0, "6e737d", "9298a3", "494d54", "d9d4c7", {
			"step": "heavy",
			"tail": {"root": Vector2(17.5, -18.5), "len": 8.5, "thick": 1.2, "style": "tuft"},
		}),
		"hippo": _make_rig("pachyderm", Vector2(-8.5, -12.0), Vector2(10.0, -12.0), 6.4, 6.4, 6.4, 6.4, 3.2, 3.3, 5.8, 2.4, 5.4, "856c78", "ab8f9d", "594650", "c7bcc2", {
			"step": "heavy",
			"tail": {"root": Vector2(17.0, -16.0), "len": 6.0, "thick": 1.4, "style": "short"},
		}),

		# --- 2) UNGULATE (Gối trước + cổ chân sau gập ngược + móng guốc) ---
		"horse": _make_rig("ungulate", Vector2(-7.5, -16.5), Vector2(9.0, -16.5), 8.8, 8.6, 8.8, 8.6, 1.85, 2.05, 8.4, 3.8, 8.4, "9e6238", "c78554", "6b3e1f", "26201e", {
			"step": "hoof",
			"tail": {"root": Vector2(14.5, -21.5), "len": 13.5, "thick": 2.4, "style": "horse", "col": Color("2e1c12")},
		}),
		"zebra": _make_rig("ungulate", Vector2(-7.0, -15.5), Vector2(8.5, -15.5), 8.4, 8.2, 8.4, 8.2, 1.75, 1.95, 8.2, 3.8, 8.6, "f2efe9", "ffffff", "c8c3b8", "1e1c24", {
			"step": "hoof",
			"stripes": Color("1e1c24"),
			"tail": {"root": Vector2(14.0, -20.0), "len": 12.0, "thick": 1.8, "style": "tuft", "col": Color("1e1c24")},
		}),
		"giraffe": _make_rig("ungulate", Vector2(-6.0, -22.5), Vector2(8.5, -20.5), 11.8, 11.5, 10.8, 10.6, 1.7, 1.9, 8.6, 3.8, 6.8, "e8bd6d", "f7d999", "bd8e42", "2b2119", {
			"step": "hoof",
			"spots": Color("8f4e22"),
			"tail": {"root": Vector2(14.0, -24.5), "len": 12.5, "thick": 1.3, "style": "tuft", "col": Color("472711")},
		}),
		"deer": _make_rig("ungulate", Vector2(-6.5, -15.5), Vector2(7.5, -15.5), 8.4, 8.0, 8.4, 8.0, 1.45, 1.65, 7.6, 3.6, 8.8, "b87b48", "db9f6b", "7d4e29", "2b211c", {
			"step": "hoof",
			"tail": {"root": Vector2(12.5, -19.0), "len": 5.0, "thick": 1.6, "style": "short", "col": Color("f5efe6")},
		}),
		"reindeer": _make_rig("ungulate", Vector2(-7.0, -15.5), Vector2(8.5, -15.5), 8.4, 8.0, 8.4, 8.0, 1.65, 1.85, 7.8, 3.6, 8.4, "8f6d52", "b59376", "5e4430", "241d19", {
			"step": "hoof",
			"tail": {"root": Vector2(13.5, -19.5), "len": 5.0, "thick": 1.7, "style": "short", "col": Color("eef2f7")},
		}),
		"camel": _make_rig("ungulate", Vector2(-8.0, -18.5), Vector2(9.5, -18.5), 9.8, 9.6, 9.8, 9.6, 2.0, 2.15, 7.6, 3.4, 6.4, "d9a662", "f2c688", "a3753b", "5c4329", {
			"step": "hoof",
			"tail": {"root": Vector2(16.0, -23.0), "len": 11.0, "thick": 1.4, "style": "tuft", "col": Color("6b4926")},
		}),
		"cow": _make_rig("ungulate", Vector2(-7.5, -13.0), Vector2(8.5, -13.0), 7.0, 6.8, 7.0, 6.8, 2.0, 2.15, 6.2, 2.6, 6.6, "f2eee6", "ffffff", "c2bcb0", "262326", {
			"step": "hoof",
			"tail": {"root": Vector2(14.5, -18.5), "len": 11.5, "thick": 1.2, "style": "tuft", "col": Color("2a2830")},
		}),
		"buffalo": _make_rig("ungulate", Vector2(-8.0, -13.5), Vector2(9.5, -13.5), 7.2, 7.0, 7.2, 7.0, 2.35, 2.5, 6.5, 2.6, 6.2, "4a4f5c", "6a7080", "2d313b", "1a1c22", {
			"step": "hoof",
			"tail": {"root": Vector2(16.0, -19.5), "len": 12.0, "thick": 1.3, "style": "tuft", "col": Color("1d1f26")},
		}),
		"goat": _make_rig("ungulate", Vector2(-5.5, -12.0), Vector2(6.5, -12.0), 6.5, 6.3, 6.5, 6.3, 1.4, 1.55, 6.2, 3.0, 8.6, "dfd7c8", "f7f2e8", "a89f8e", "2b2624", {
			"step": "hoof",
			"tail": {"root": Vector2(11.0, -16.5), "len": 4.8, "thick": 1.3, "style": "short"},
		}),
		"sheep": _make_rig("ungulate", Vector2(-5.5, -10.5), Vector2(6.5, -10.5), 5.8, 5.6, 5.8, 5.6, 1.45, 1.55, 5.6, 2.5, 8.0, "59514a", "786e65", "38322d", "211d1a", {
			"step": "hoof",
			"tail": {"root": Vector2(11.5, -15.5), "len": 4.5, "thick": 2.0, "style": "short", "col": Color("f5f2eb")},
		}),
		"boar": _make_rig("ungulate", Vector2(-6.0, -10.5), Vector2(6.5, -10.5), 5.8, 5.6, 5.8, 5.6, 1.65, 1.8, 6.0, 2.6, 8.8, "6e513e", "8f6c54", "473225", "241c17", {
			"step": "hoof",
			"tail": {"root": Vector2(11.5, -15.0), "len": 5.5, "thick": 1.1, "style": "short"},
		}),

		# --- 3) CARNIVORE & AGILE MAMMALS (Đệm bàn chân, phi nước đại + đuôi S 3 khớp) ---
		"tiger": _make_rig("carnivore", Vector2(-7.5, -12.5), Vector2(8.5, -12.5), 6.8, 6.6, 7.0, 6.8, 2.0, 2.15, 7.8, 3.6, 9.5, "eb8423", "ffaa4a", "b3580e", "f7f2e8", {
			"step": "paw",
			"stripes": Color("1a1821"),
			"tail": {"root": Vector2(14.0, -17.0), "len": 14.5, "thick": 1.8, "style": "feline", "stripes": Color("1a1821")},
		}),
		"lion": _make_rig("carnivore", Vector2(-8.0, -13.5), Vector2(9.0, -13.5), 7.2, 7.0, 7.4, 7.2, 2.15, 2.3, 8.0, 3.6, 9.2, "d9a24c", "f2c474", "a17028", "ebd5ad", {
			"step": "paw",
			"tail": {"root": Vector2(14.5, -18.0), "len": 15.0, "thick": 1.7, "style": "tuft", "col": Color("542f16")},
		}),
		"wolf": _make_rig("carnivore", Vector2(-6.5, -12.5), Vector2(7.5, -12.5), 6.8, 6.6, 7.0, 6.8, 1.65, 1.8, 7.8, 3.6, 9.8, "8a929e", "b4bcc7", "59606b", "dce2eb", {
			"step": "paw",
			"tail": {"root": Vector2(12.5, -16.5), "len": 12.5, "thick": 2.4, "style": "bushy", "col": Color("59606b")},
		}),
		"snow_leopard": _make_rig("carnivore", Vector2(-7.0, -11.5), Vector2(8.0, -11.5), 6.2, 6.0, 6.4, 6.2, 1.85, 2.0, 7.6, 3.6, 9.8, "d4dee8", "f2f7fc", "98a7b8", "ffffff", {
			"step": "paw",
			"spots": Color("3c4454"),
			"tail": {"root": Vector2(13.0, -16.0), "len": 15.5, "thick": 2.2, "style": "feline", "spots": Color("3c4454")},
		}),
		"dog": _make_rig("carnivore", Vector2(-5.5, -10.5), Vector2(6.5, -10.5), 5.6, 5.5, 5.8, 5.6, 1.45, 1.55, 6.4, 3.2, 10.5, "d48235", "f0a656", "99541d", "f5e6cf", {
			"step": "paw",
			"tail": {"root": Vector2(10.5, -15.0), "len": 9.5, "thick": 1.6, "style": "feline"},
		}),
		"cat": _make_rig("carnivore", Vector2(-4.5, -8.5), Vector2(5.5, -8.5), 4.6, 4.5, 4.8, 4.6, 1.15, 1.25, 5.4, 2.6, 10.8, "f7f3eb", "ffffff", "ccc5b8", "ffffff", {
			"step": "paw",
			"tail": {"root": Vector2(9.0, -12.5), "len": 10.5, "thick": 1.3, "style": "feline", "col": Color("2b2d3b")},
		}),
		"fox": _make_rig("carnivore", Vector2(-5.5, -9.5), Vector2(6.5, -9.5), 5.2, 5.0, 5.4, 5.2, 1.3, 1.45, 6.4, 3.0, 10.8, "d96528", "f28a49", "963d14", "241d1c", {
			"step": "paw",
			"tail": {"root": Vector2(10.5, -13.5), "len": 11.5, "thick": 2.5, "style": "bushy", "tip": Color("ffffff")},
		}),
		"arctic_fox": _make_rig("carnivore", Vector2(-5.5, -9.5), Vector2(6.5, -9.5), 5.2, 5.0, 5.4, 5.2, 1.35, 1.45, 6.4, 3.0, 10.8, "eaf2fa", "ffffff", "b5c6d9", "d8e4f0", {
			"step": "paw",
			"tail": {"root": Vector2(10.5, -13.5), "len": 12.0, "thick": 2.6, "style": "bushy", "tip": Color("ffffff")},
		}),
		"bear": _make_rig("carnivore", Vector2(-9.0, -14.0), Vector2(10.0, -14.0), 7.6, 7.2, 7.8, 7.4, 3.0, 3.2, 7.0, 3.0, 6.4, "6e4226", "945c38", "472a18", "e6dcc8", {
			"step": "heavy",
			"tail": {"root": Vector2(17.5, -19.0), "len": 4.0, "thick": 2.2, "style": "short"},
		}),
		"polar_bear": _make_rig("carnivore", Vector2(-9.5, -14.5), Vector2(10.5, -14.5), 7.8, 7.5, 8.0, 7.6, 3.1, 3.3, 7.4, 3.2, 6.8, "e6eef7", "ffffff", "b2c3d6", "d0dbe6", {
			"step": "heavy",
			"tail": {"root": Vector2(18.0, -19.5), "len": 4.2, "thick": 2.2, "style": "short"},
		}),
		"panda": _make_rig("carnivore", Vector2(-6.5, -11.5), Vector2(7.5, -11.5), 6.2, 6.0, 6.4, 6.2, 2.35, 2.45, 5.6, 2.5, 6.4, "252730", "3d414f", "14151c", "14151c", {
			"step": "paw",
			"tail": {"root": Vector2(13.0, -15.5), "len": 3.5, "thick": 2.0, "style": "short", "col": Color("f5f5f7")},
		}),
		"monkey": _make_rig("carnivore", Vector2(-5.0, -12.0), Vector2(5.5, -11.5), 6.5, 6.2, 6.2, 6.0, 1.45, 1.55, 6.2, 3.4, 10.8, "8c5b34", "b37a4b", "5e3a1e", "d4a373", {
			"step": "paw",
			"tail": {"root": Vector2(9.5, -15.0), "len": 15.0, "thick": 1.35, "style": "feline"},
		}),
		"mole": _make_rig("carnivore", Vector2(-5.0, -7.0), Vector2(5.5, -7.0), 4.0, 3.8, 4.0, 3.8, 1.65, 1.55, 4.2, 2.0, 10.5, "5c4e48", "7a6962", "3b312d", "e0a99d", {
			"step": "paw",
			"tail": {"root": Vector2(10.0, -9.0), "len": 5.5, "thick": 1.0, "style": "short", "col": Color("d99a8e")},
		}),

		# --- 4) HOPPER (Chân sau chữ Z bật nhảy + tay trước nhỏ) ---
		"kangaroo": _make_rig("hopper", Vector2(-5.5, -17.0), Vector2(3.5, -12.5), 5.0, 4.6, 8.2, 8.8, 1.45, 2.35, 9.0, 5.8, 10.5, "c47b45", "e39e66", "8c5227", "593418", {
			"step": "hop",
			"tail": {"root": Vector2(9.0, -12.0), "len": 16.5, "thick": 2.7, "style": "dino"},
		}),
		"rabbit": _make_rig("hopper", Vector2(-4.5, -8.5), Vector2(3.5, -8.0), 4.6, 4.4, 5.4, 5.6, 1.25, 1.75, 6.4, 4.2, 11.8, "f2eee9", "ffffff", "ccc5bc", "f7d4d8", {
			"step": "hop",
			"tail": {"root": Vector2(8.5, -11.0), "len": 3.5, "thick": 2.6, "style": "short", "col": Color("ffffff")},
		}),

		# --- 5) QUADRUPED DINOSAUR & TORTOISE ---
		"triceratops": _make_rig("quad_dino", Vector2(-7.0, -13.5), Vector2(9.5, -14.0), 7.4, 7.2, 7.6, 7.4, 2.8, 3.0, 6.8, 2.8, 5.8, "698752", "8fb074", "455c34", "ded6bd", {
			"step": "heavy",
			"tail": {"root": Vector2(16.0, -16.5), "len": 14.0, "thick": 2.8, "style": "dino"},
		}),
		"stegosaurus": _make_rig("quad_dino", Vector2(-8.0, -13.0), Vector2(8.5, -15.0), 7.2, 7.0, 8.2, 7.8, 2.7, 3.0, 6.8, 2.8, 5.6, "568068", "7aa88d", "385745", "d9d0b8", {
			"step": "heavy",
			"tail": {"root": Vector2(15.5, -17.5), "len": 15.5, "thick": 2.7, "style": "spikes"},
		}),
		"ankylosaurus": _make_rig("quad_dino", Vector2(-7.5, -11.0), Vector2(8.5, -11.5), 6.2, 6.0, 6.4, 6.2, 2.7, 2.9, 6.0, 2.4, 5.4, "806652", "a88a72", "544133", "cfc5b0", {
			"step": "heavy",
			"tail": {"root": Vector2(15.5, -14.0), "len": 15.5, "thick": 2.5, "style": "club"},
		}),
		"tortoise": _make_rig("quad_dino", Vector2(-7.5, -8.5), Vector2(7.5, -8.5), 4.8, 4.6, 4.8, 4.6, 2.2, 2.3, 4.4, 1.8, 4.6, "687d56", "8ca377", "435436", "cfc7b0", {
			"step": "paw",
			"tail": {"root": Vector2(13.0, -10.5), "len": 4.5, "thick": 1.3, "style": "short"},
		}),

		# --- 6) BIPED DINOSAUR (2 chân khủng long cơ bắp + 2 tay vuốt + đuôi cân bằng) ---
		"parasaur": _make_rig("biped_dino", Vector2(-5.5, -19.0), Vector2(3.5, -16.5), 5.2, 4.8, 9.2, 9.0, 1.5, 2.55, 8.2, 3.8, 8.4, "5c8c78", "80b39e", "3a5e4f", "ded5bc", {
			"step": "paw",
			"tail": {"root": Vector2(10.0, -18.5), "len": 16.5, "thick": 2.7, "style": "dino"},
		}),
		"raptor": _make_rig("biped_dino", Vector2(-6.5, -17.0), Vector2(2.5, -14.5), 5.0, 4.6, 8.2, 8.0, 1.35, 2.15, 8.6, 4.2, 11.2, "6c8745", "92b066", "445929", "f0e5c8", {
			"step": "paw",
			"sickle": true,
			"tail": {"root": Vector2(9.0, -16.5), "len": 16.5, "thick": 2.3, "style": "dino"},
		}),
		"boss_rex": _make_rig("biped_dino", Vector2(-10.0, -25.0), Vector2(3.5, -22.5), 5.5, 4.8, 12.6, 12.2, 1.8, 4.0, 11.5, 5.2, 8.6, "8a382c", "b55443", "592119", "ede3c7", {
			"step": "heavy",
			"tail": {"root": Vector2(14.0, -25.0), "len": 23.0, "thick": 4.2, "style": "dino"},
		}),

		# --- 7) SPRAWLER (Cá sấu 4 chân xoải + đuôi giáp uốn sóng) ---
		"crocodile": _make_rig("sprawler", Vector2(-8.0, -7.5), Vector2(8.5, -7.5), 4.8, 4.6, 5.0, 4.8, 2.0, 2.15, 6.2, 2.0, 8.5, "4c6e46", "6f9668", "2f472b", "d6cfb8", {
			"step": "paw",
			"tail": {"root": Vector2(15.0, -9.5), "len": 18.0, "thick": 2.8, "style": "croc"},
		}),

		# --- 8) BIRDS (2 chân chim gập khớp sau + ngón/màng bơi) ---
		"fowl": _make_rig("bird", Vector2.ZERO, Vector2(0.5, -9.5), 0.0, 0.0, 5.4, 5.2, 0.0, 1.05, 5.0, 2.5, 10.5, "e89c28", "ffc45e", "a66612", "e89c28", {
			"step": "paw",
		}),
		"pigeon": _make_rig("bird", Vector2.ZERO, Vector2(0.5, -8.5), 0.0, 0.0, 4.8, 4.6, 0.0, 0.95, 4.4, 2.2, 11.0, "d96b6b", "f59898", "9e4242", "d96b6b", {
			"step": "paw",
		}),
		"duck": _make_rig("bird", Vector2.ZERO, Vector2(1.0, -8.0), 0.0, 0.0, 4.6, 4.4, 0.0, 1.05, 4.5, 2.2, 10.5, "f08a24", "ffb45e", "ad5b0e", "f08a24", {
			"step": "paw",
			"webbed": true,
		}),
		"heron": _make_rig("bird", Vector2.ZERO, Vector2(1.0, -18.5), 0.0, 0.0, 10.0, 9.8, 0.0, 1.05, 6.8, 4.2, 7.6, "c99648", "ebbc71", "8c6428", "c99648", {
			"step": "paw",
		}),
		"flamingo": _make_rig("bird", Vector2.ZERO, Vector2(1.0, -19.5), 0.0, 0.0, 10.4, 10.2, 0.0, 1.0, 6.6, 4.2, 7.4, "f27999", "ffa8bf", "b84c6a", "f27999", {
			"step": "paw",
			"webbed": true,
		}),
		"peacock": _make_rig("bird", Vector2.ZERO, Vector2(-1.5, -11.0), 0.0, 0.0, 6.2, 6.0, 0.0, 1.1, 5.4, 2.6, 8.8, "9c8268", "c4aa8f", "695542", "9c8268", {
			"step": "paw",
		}),
		"ostrich": _make_rig("bird", Vector2.ZERO, Vector2(1.0, -18.0), 0.0, 0.0, 9.8, 9.6, 0.0, 1.55, 9.4, 5.0, 10.2, "e6c2a8", "fce0ca", "b08c72", "4a3a30", {
			"step": "hoof",
		}),
		"penguin": _make_rig("bird", Vector2.ZERO, Vector2(0.0, -7.0), 0.0, 0.0, 4.2, 4.0, 0.0, 1.35, 3.8, 2.0, 9.5, "f29422", "ffb859", "b3650d", "f29422", {
			"step": "paw",
			"webbed": true,
			"wings": {"root": Vector2(1.5, -15.5), "span": 8.5, "chord": 3.4, "col2": Color("2a3242"), "style": "flipper"},
		}),

		# --- 9) FLYERS (Đôi cánh 2 khớp vỗ mượt 60 FPS + móng vuốt) ---
		"eagle": _make_rig("flyer", Vector2.ZERO, Vector2(0.0, -13.0), 0.0, 0.0, 5.0, 4.6, 0.0, 1.1, 0.0, 0.0, 7.2, "59371f", "825332", "362011", "f5b700", {
			"step": "wing",
			"wings": {"root": Vector2(4.5, -19.5), "span": 21.0, "chord": 8.0, "col2": Color("3b2314"), "style": "feathered"},
		}),
		"owl": _make_rig("flyer", Vector2.ZERO, Vector2(0.0, -12.0), 0.0, 0.0, 4.8, 4.4, 0.0, 1.1, 0.0, 0.0, 6.4, "8f6340", "bd8f66", "593a22", "d9a23b", {
			"step": "wing",
			"wings": {"root": Vector2(5.5, -18.5), "span": 18.0, "chord": 7.5, "col2": Color("5c3e26"), "style": "feathered"},
		}),
		"pterosaur": _make_rig("flyer", Vector2.ZERO, Vector2(3.0, -14.5), 0.0, 0.0, 5.2, 4.8, 0.0, 1.0, 0.0, 0.0, 6.8, "9c5b3e", "c77d5c", "633622", "d9c6a3", {
			"step": "wing",
			"wings": {"root": Vector2(1.0, -21.0), "span": 24.5, "chord": 8.0, "col2": Color("6e3b26"), "style": "membrane"},
		}),
		"cave_bat": _make_rig("flyer", Vector2.ZERO, Vector2(0.0, -10.0), 0.0, 0.0, 4.0, 3.6, 0.0, 0.9, 0.0, 0.0, 10.5, "4a3c59", "6d5b80", "2c2236", "8c7b9e", {
			"step": "wing",
			"wings": {"root": Vector2(0.0, -15.5), "span": 18.0, "chord": 7.2, "col2": Color("2a2036"), "style": "membrane"},
		}),
	}
	return _rigs_cache


func setup(p_species: String, back_layer: bool) -> void:
	species = p_species
	is_back_layer = back_layer
	var rig := get_rig(species)
	step_sound_kind = String(rig.get("step", "paw"))
	is_flying = (String(rig.get("kind", "")) == "flyer")
	idle_t = fmod(absf(float(species.hash())) * 0.13, TAU)


func copy_pose_from(other: CreatureLimbs) -> void:
	species = other.species
	flip_h = other.flip_h
	gait_phase = other.gait_phase
	move_blend = other.move_blend
	fast_blend = other.fast_blend
	idle_t = other.idle_t
	peck_dip = other.peck_dip
	call_pulse = other.call_pulse
	is_flying = other.is_flying
	torso_bob = other.torso_bob
	torso_pitch = other.torso_pitch

	_f_sh_n = other._f_sh_n
	_f_kn_n = other._f_kn_n
	_f_ft_n = other._f_ft_n
	_f_lf_n = other._f_lf_n
	_f_sh_f = other._f_sh_f
	_f_kn_f = other._f_kn_f
	_f_ft_f = other._f_ft_f
	_f_lf_f = other._f_lf_f

	_h_hp_n = other._h_hp_n
	_h_kn_n = other._h_kn_n
	_h_ft_n = other._h_ft_n
	_h_lf_n = other._h_lf_n
	_h_hp_f = other._h_hp_f
	_h_kn_f = other._h_kn_f
	_h_ft_f = other._h_ft_f
	_h_lf_f = other._h_lf_f

	_tail_pts = other._tail_pts
	_trunk_pts = other._trunk_pts
	_wing_n_pts = other._wing_n_pts
	_wing_f_pts = other._wing_f_pts
	queue_redraw()


static func _solve_2bone(root: Vector2, target: Vector2, len1: float, len2: float, bend_sign: float) -> Vector2:
	var diff := target - root
	var dist := diff.length()
	var max_reach := (len1 + len2) * 0.995
	var min_reach := absf(len1 - len2) + 0.35
	if dist < 0.001:
		return root + Vector2(bend_sign * len1 * 0.45, len1 * 0.75)
	var d := clampf(dist, min_reach, max_reach)
	var dir := diff / dist
	var cos_a := clampf((len1 * len1 + d * d - len2 * len2) / (2.0 * len1 * d), -1.0, 1.0)
	var sin_a := sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var perp := Vector2(-dir.y, dir.x) * bend_sign
	return root + (dir * cos_a + perp * sin_a) * len1


func update_kinematics(delta: float, vel: Vector2, p_flip_h: bool, is_fast: bool = false, p_peck: float = 0.0, p_call: float = 0.0) -> void:
	var rig := get_rig(species)
	if rig.is_empty():
		return

	flip_h = p_flip_h
	peck_dip = p_peck
	call_pulse = p_call
	step_triggered = false

	var kind := String(rig["kind"])
	var spd := vel.length()
	var flip_sign := -1.0 if flip_h else 1.0   # +1 khi quay trái (gốc), -1 khi quay phải
	var fwd_x := -flip_sign                     # -1 khi quay trái, +1 khi quay phải

	idle_t += delta
	var target_move := clampf(spd / 42.0, 0.0, 1.45)
	move_blend = lerpf(move_blend, target_move, clampf(delta * 12.0, 0.0, 1.0))
	fast_blend = lerpf(fast_blend, 1.0 if (is_fast or spd > 56.0) else 0.0, clampf(delta * 9.0, 0.0, 1.0))

	var base_cad := float(rig["cad"])
	if kind == "flyer":
		gait_phase = fmod(gait_phase + delta * (base_cad + spd * 0.04), TAU)
	elif spd > 4.5:
		var spd_rate := base_cad * (0.72 + clampf(spd / 48.0, 0.0, 1.55) * 0.65)
		gait_phase = fmod(gait_phase + delta * spd_rate, TAU)
	else:
		# Êm ái trả bước chân về thế đứng nghỉ vững vàng trên mặt đất
		var sg := sin(gait_phase)
		if absf(sg) > 0.03:
			gait_phase += delta * 5.2 * (-1.0 if sg > 0.0 else 1.0)

	# Phát sự kiện chạm đất / đập cánh 1 lần mỗi nửa chu kỳ khi đang chạy nhanh hoặc bay
	var cur_half := int(floor(gait_phase / PI)) % 2
	if cur_half != _prev_step_half:
		_prev_step_half = cur_half
		if kind == "flyer" or spd > 22.0:
			step_triggered = true

	var mb := minf(1.3, move_blend)
	var stride := float(rig["stride"]) * mb
	var lift := float(rig["lift"]) * minf(1.15, mb)

	# Nhún thân & nghiêng sống lưng tự nhiên theo dáng từng loài
	if kind == "flyer":
		torso_bob = -5.5 - sin(gait_phase) * 2.8
		torso_pitch = sin(gait_phase - 0.5) * 0.055 * fwd_x
	elif kind == "hopper":
		var hop_arc := maxf(0.0, sin(gait_phase)) * mb
		torso_bob = -hop_arc * (4.6 if species == "kangaroo" else 3.4)
		torso_pitch = (-cos(gait_phase) * 0.14 * mb) * fwd_x
	elif kind == "pachyderm" or kind == "quad_dino":
		torso_bob = -absf(sin(gait_phase)) * 1.15 * minf(1.0, mb)
		torso_pitch = sin(gait_phase) * 0.025 * minf(1.0, mb)
	elif kind == "sprawler":
		torso_bob = -absf(sin(gait_phase)) * 0.75 * minf(1.0, mb)
		torso_pitch = sin(gait_phase) * 0.032 * minf(1.0, mb)
	else:
		torso_bob = -absf(sin(gait_phase)) * (1.85 + 0.65 * fast_blend) * minf(1.0, mb)
		torso_pitch = sin(gait_phase) * (0.042 + 0.035 * fast_blend) * minf(1.0, mb)

	# Cúi ăn cỏ / mổ thóc hoặc ưỡn ngực khi kêu
	if peck_dip > 0.01:
		torso_pitch += fwd_x * peck_dip * (0.20 if kind == "bird" else 0.12)
	if call_pulse > 0.01:
		torso_pitch -= fwd_x * call_pulse * 0.07

	var body_off := Vector2(0.0, torso_bob)

	# --- 1) TÍNH 2 KHỚP CHÂN (IK) ---
	var sh_base: Vector2 = rig["sh"]
	var hip_base: Vector2 = rig["hip"]
	var lf1 := float(rig["lf1"])
	var lf2 := float(rig["lf2"])
	var lh1 := float(rig["lh1"])
	var lh2 := float(rig["lh2"])

	# Độ lệch ngang nhẹ giữa chân gần và chân xa để thấy rõ 4 chân tách bạch
	var depth_dx := 2.4 * flip_sign

	if kind in ["pachyderm", "ungulate", "carnivore", "quad_dino", "sprawler"]:
		# 4 chân: chọn góc pha theo dáng đi thật (4 nhịp cho thú nặng, phi nước đại khi chạy nhanh!)
		var ph_fn := gait_phase
		var ph_ff := gait_phase + (0.65 if (kind == "carnivore" and fast_blend > 0.45) else PI)
		var ph_hn := gait_phase + (PI * 0.52 if kind == "pachyderm" else (PI + 0.25 if kind == "carnivore" else PI))
		var ph_hf := ph_hn + (0.65 if (kind == "carnivore" and fast_blend > 0.45) else PI)

		_f_sh_n = Vector2(sh_base.x * flip_sign, sh_base.y) + body_off
		_f_sh_f = Vector2(sh_base.x * flip_sign + depth_dx, sh_base.y - 0.6) + body_off
		_h_hp_n = Vector2(hip_base.x * flip_sign, hip_base.y) + body_off
		_h_hp_f = Vector2(hip_base.x * flip_sign + depth_dx, hip_base.y - 0.6) + body_off

		# Bàn chân khoá sát mặt đất (y = -0.3) ở pha chống, nhấc vòng cung ở pha bước
		var fn_x := _f_sh_n.x + sin(ph_fn) * stride * fwd_x
		_f_lf_n = maxf(0.0, cos(ph_fn)) * minf(1.0, mb)
		_f_ft_n = Vector2(fn_x, -0.3 - _f_lf_n * lift)

		var ff_x := _f_sh_f.x + sin(ph_ff) * stride * fwd_x
		_f_lf_f = maxf(0.0, cos(ph_ff)) * minf(1.0, mb)
		_f_ft_f = Vector2(ff_x, -0.8 - _f_lf_f * lift)

		var hn_x := _h_hp_n.x + sin(ph_hn) * stride * fwd_x
		_h_lf_n = maxf(0.0, cos(ph_hn)) * minf(1.0, mb)
		_h_ft_n = Vector2(hn_x, -0.3 - _h_lf_n * lift)

		var hf_x := _h_hp_f.x + sin(ph_hf) * stride * fwd_x
		_h_lf_f = maxf(0.0, cos(ph_hf)) * minf(1.0, mb)
		_h_ft_f = Vector2(hf_x, -0.8 - _h_lf_f * lift)

		# Chiều gập khớp giải phẫu thật:
		# Trong hệ toạ độ Y hướng xuống, đường từ trên xuống dưới có perp(-dir.y, dir.x) hướng TRÁI (-1, 0).
		# Do đó bend_sign = +fwd_x gập về phía SAU; bend_sign = -fwd_x gập về phía TRƯỚC!
		var bend_front := -fwd_x if kind == "ungulate" else fwd_x
		var bend_hind := fwd_x if kind in ["ungulate", "carnivore"] else -fwd_x
		if kind == "sprawler":
			bend_front = -fwd_x
			bend_hind = fwd_x

		_f_kn_n = _solve_2bone(_f_sh_n, _f_ft_n, lf1, lf2, bend_front)
		_f_kn_f = _solve_2bone(_f_sh_f, _f_ft_f, lf1, lf2, bend_front)
		_h_kn_n = _solve_2bone(_h_hp_n, _h_ft_n, lh1, lh2, bend_hind)
		_h_kn_f = _solve_2bone(_h_hp_f, _h_ft_f, lh1, lh2, bend_hind)

	elif kind == "hopper":
		# Kangaroo & Thỏ: 2 chân sau chữ Z cùng bật nhịp + 2 tay trước nhỏ
		var hop_s := sin(gait_phase)
		var hop_lift := maxf(0.0, hop_s) * minf(1.0, mb)
		_h_hp_n = Vector2(hip_base.x * flip_sign, hip_base.y) + body_off
		_h_hp_f = Vector2(hip_base.x * flip_sign + depth_dx * 0.8, hip_base.y - 0.5) + body_off
		_h_lf_n = hop_lift
		_h_lf_f = hop_lift
		var tuck_x := (-cos(gait_phase) * stride * 0.65) * fwd_x
		_h_ft_n = Vector2(_h_hp_n.x + tuck_x, -0.3 - hop_lift * lift)
		_h_ft_f = Vector2(_h_hp_f.x + tuck_x * 0.9, -0.8 - hop_lift * lift)
		# Khớp hock chân sau gập rõ về phía sau (+fwd_x)
		_h_kn_n = _solve_2bone(_h_hp_n, _h_ft_n, lh1, lh2, fwd_x)
		_h_kn_f = _solve_2bone(_h_hp_f, _h_ft_f, lh1, lh2, fwd_x)

		# 2 tay trước ngắn co tự nhiên trước ngực
		_f_sh_n = Vector2(sh_base.x * flip_sign, sh_base.y) + body_off
		_f_sh_f = Vector2(sh_base.x * flip_sign + depth_dx * 0.6, sh_base.y - 0.5) + body_off
		var arm_sw := sin(gait_phase) * 2.2 * mb
		if species == "kangaroo":
			_f_ft_n = _f_sh_n + Vector2(fwd_x * (4.2 + arm_sw * 0.5), 4.6 - hop_lift * 1.4)
			_f_ft_f = _f_sh_f + Vector2(fwd_x * (3.6 - arm_sw * 0.5), 4.2 - hop_lift * 1.4)
		else:
			_f_ft_n = Vector2(_f_sh_n.x + fwd_x * (1.2 + arm_sw), -0.3 - hop_lift * lift * 0.85)
			_f_ft_f = Vector2(_f_sh_f.x + fwd_x * (0.8 - arm_sw * 0.5), -0.7 - hop_lift * lift * 0.85)
		_f_kn_n = _solve_2bone(_f_sh_n, _f_ft_n, lf1, lf2, fwd_x)
		_f_kn_f = _solve_2bone(_f_sh_f, _f_ft_f, lf1, lf2, fwd_x)

	elif kind == "biped_dino":
		# Raptor, Parasaur, T-Rex: 2 chân sau cơ bắp gập hock ngược + 2 tay vuốt trước ngực
		_h_hp_n = Vector2(hip_base.x * flip_sign, hip_base.y) + body_off
		_h_hp_f = Vector2(hip_base.x * flip_sign + depth_dx, hip_base.y - 0.6) + body_off

		var hn_x := _h_hp_n.x + sin(gait_phase) * stride * fwd_x
		_h_lf_n = maxf(0.0, cos(gait_phase)) * minf(1.0, mb)
		_h_ft_n = Vector2(hn_x, -0.3 - _h_lf_n * lift)

		var hf_x := _h_hp_f.x + sin(gait_phase + PI) * stride * fwd_x
		_h_lf_f = maxf(0.0, cos(gait_phase + PI)) * minf(1.0, mb)
		_h_ft_f = Vector2(hf_x, -0.8 - _h_lf_f * lift)

		_h_kn_n = _solve_2bone(_h_hp_n, _h_ft_n, lh1, lh2, fwd_x)
		_h_kn_f = _solve_2bone(_h_hp_f, _h_ft_f, lh1, lh2, fwd_x)

		# 2 tay vuốt nhỏ đung đưa theo bước chạy
		_f_sh_n = Vector2(sh_base.x * flip_sign, sh_base.y) + body_off
		_f_sh_f = Vector2(sh_base.x * flip_sign + depth_dx * 0.7, sh_base.y - 0.5) + body_off
		var claw_sw := sin(gait_phase) * 2.4 * mb
		var reach_f := 4.5 if species == "boss_rex" else 5.2
		_f_ft_n = _f_sh_n + Vector2(fwd_x * (reach_f + claw_sw * 0.5), 4.2 + claw_sw * 0.4)
		_f_ft_f = _f_sh_f + Vector2(fwd_x * (reach_f - claw_sw * 0.5), 3.8 - claw_sw * 0.4)
		_f_kn_n = _solve_2bone(_f_sh_n, _f_ft_n, lf1, lf2, fwd_x)
		_f_kn_f = _solve_2bone(_f_sh_f, _f_ft_f, lf1, lf2, fwd_x)

	elif kind == "bird":
		# 2 chân chim gập khớp cổ chân về phía sau (+fwd_x)
		_h_hp_n = Vector2(hip_base.x * flip_sign, hip_base.y) + body_off
		_h_hp_f = Vector2(hip_base.x * flip_sign + 2.0 * flip_sign, hip_base.y - 0.4) + body_off

		var hn_x := _h_hp_n.x + sin(gait_phase) * stride * fwd_x
		_h_lf_n = maxf(0.0, cos(gait_phase)) * minf(1.0, mb)
		_h_ft_n = Vector2(hn_x, -0.3 - _h_lf_n * lift)

		var hf_x := _h_hp_f.x + sin(gait_phase + PI) * stride * fwd_x
		_h_lf_f = maxf(0.0, cos(gait_phase + PI)) * minf(1.0, mb)
		_h_ft_f = Vector2(hf_x, -0.7 - _h_lf_f * lift)

		_h_kn_n = _solve_2bone(_h_hp_n, _h_ft_n, lh1, lh2, fwd_x)
		_h_kn_f = _solve_2bone(_h_hp_f, _h_ft_f, lh1, lh2, fwd_x)

	elif kind == "flyer":
		# Chân vuốt co gọn dưới bụng khi bay
		_h_hp_n = Vector2(hip_base.x * flip_sign, hip_base.y) + body_off
		_h_hp_f = Vector2(hip_base.x * flip_sign + 2.2 * flip_sign, hip_base.y - 0.3) + body_off
		var tuck_sw := sin(gait_phase) * 1.4
		_h_ft_n = _h_hp_n + Vector2(-fwd_x * 2.2, 5.2 + tuck_sw)
		_h_ft_f = _h_hp_f + Vector2(-fwd_x * 1.8, 4.8 + tuck_sw)
		_h_kn_n = _solve_2bone(_h_hp_n, _h_ft_n, lh1, lh2, fwd_x)
		_h_kn_f = _solve_2bone(_h_hp_f, _h_ft_f, lh1, lh2, fwd_x)

	# --- 2) ĐUÔI 3 KHỚP UỐN SÓNG ---
	_tail_pts.clear()
	if rig.has("tail"):
		var tcfg: Dictionary = rig["tail"]
		var troot: Vector2 = tcfg["root"]
		var tlen := float(tcfg["len"])
		var tstyle := String(tcfg["style"])
		var p0 := Vector2(troot.x * flip_sign, troot.y) + body_off
		var wave_spd := 3.4 + mb * 4.5
		var w1 := sin(idle_t * wave_spd + gait_phase * 0.6)
		var w2 := sin(idle_t * wave_spd + gait_phase * 0.6 - 1.1)
		var base_ang := 0.0
		match tstyle:
			"feline":
				base_ang = -0.35 + w1 * (0.28 + 0.14 * mb)
			"tuft", "horse":
				base_ang = 0.72 + w1 * (0.22 + 0.18 * mb)
			"bushy":
				base_ang = -0.15 + w1 * (0.22 + 0.15 * mb)
			"dino", "club", "spikes":
				base_ang = 0.08 + w1 * (0.14 + 0.12 * mb)
			"croc":
				base_ang = 0.12 + w1 * (0.24 + 0.22 * mb)
			_:
				base_ang = -0.25 + w1 * 0.25
		var seg := tlen / 3.0
		var dir1 := Vector2(cos(base_ang) * flip_sign, sin(base_ang))
		var p1 := p0 + dir1 * seg
		var ang2 := base_ang + (w2 * 0.35 if tstyle in ["feline", "croc"] else w2 * 0.22)
		var dir2 := Vector2(cos(ang2) * flip_sign, sin(ang2))
		var p2 := p1 + dir2 * seg
		var ang3 := ang2 + (w2 * 0.42 - (0.35 if tstyle == "feline" else 0.0))
		var dir3 := Vector2(cos(ang3) * flip_sign, sin(ang3))
		var p3 := p2 + dir3 * seg
		_tail_pts = PackedVector2Array([p0, p1, p2, p3])

	# --- 3) VÒI VOI / MA MÚT 3 KHỚP MỀM MẠI ---
	_trunk_pts.clear()
	if rig.has("trunk"):
		var tr: Dictionary = rig["trunk"]
		var r0: Vector2 = tr["root"]
		var tr_len := float(tr["len"])
		var p0 := Vector2(r0.x * flip_sign, r0.y) + body_off
		var sway := sin(idle_t * 2.1 + gait_phase * 0.4) * (0.18 + 0.12 * mb)
		var lift_curl := clampf(call_pulse * 1.15, 0.0, 1.0)
		var graze := clampf(peck_dip, 0.0, 1.0)
		var seg := tr_len / 3.0
		var a1 := 1.25 - lift_curl * 0.95 + graze * 0.22 + sway * 0.5
		var p1 := p0 + Vector2(cos(a1) * fwd_x, sin(a1)) * seg
		var a2 := a1 - 0.18 - lift_curl * 0.72 + sway * 0.8
		var p2 := p1 + Vector2(cos(a2) * fwd_x, sin(a2)) * seg
		var a3 := a2 - 0.42 - lift_curl * 0.85 + sway * 1.1
		var p3 := p2 + Vector2(cos(a3) * fwd_x, sin(a3)) * (seg * 0.88)
		_trunk_pts = PackedVector2Array([p0, p1, p2, p3])

	# --- 4) CÁNH 2 KHỚP (Đại bàng, Cú mèo, Dực long, Dơi, Vây Cánh cụt) ---
	_wing_n_pts.clear()
	_wing_f_pts.clear()
	if rig.has("wings"):
		var wcfg: Dictionary = rig["wings"]
		var wroot: Vector2 = wcfg["root"]
		var span := float(wcfg["span"])
		var wstyle := String(wcfg["style"])
		var wr_n := Vector2(wroot.x * flip_sign, wroot.y) + body_off
		var wr_f := Vector2(-wroot.x * flip_sign, wroot.y - 1.0) + body_off
		if wstyle == "flipper":
			var fl_sw := sin(gait_phase) * 0.35 * mb + sin(idle_t * 2.4) * 0.08
			var mid_n := wr_n + Vector2(flip_sign * (2.5 + fl_sw * 4.0), span * 0.55)
			var tip_n := mid_n + Vector2(flip_sign * (1.8 + fl_sw * 5.0), span * 0.48)
			_wing_n_pts = PackedVector2Array([wr_n, mid_n, tip_n])
			var mid_f := wr_f + Vector2(-flip_sign * (3.2 - fl_sw * 3.0), span * 0.52)
			var tip_f := mid_f + Vector2(-flip_sign * (2.2 - fl_sw * 4.0), span * 0.45)
			_wing_f_pts = PackedVector2Array([wr_f, mid_f, tip_f])
		else:
			# Cánh bay 2 khớp (Vai -> Cổ cánh -> Chóp cánh): gập cổ cánh mềm ở pha nâng lên, duỗi rộng ở pha quạt xuống!
			var flap := sin(gait_phase)
			var wrist_lag := sin(gait_phase - 0.65)
			# Cánh gần (kéo về bên phải/trái tùy hướng)
			var w1_n := wr_n + Vector2(flip_sign * span * 0.46, -flap * span * 0.42 - 1.5)
			var tip_n := w1_n + Vector2(flip_sign * span * 0.54, -wrist_lag * span * 0.46 + 1.0)
			_wing_n_pts = PackedVector2Array([wr_n, w1_n, tip_n])
			# Cánh xa (vươn sang phía ngược lại tạo sải cánh 3D ấn tượng)
			var w1_f := wr_f + Vector2(-flip_sign * span * 0.44, -flap * span * 0.44 - 2.0)
			var tip_f := w1_f + Vector2(-flip_sign * span * 0.50, -wrist_lag * span * 0.48 + 0.8)
			_wing_f_pts = PackedVector2Array([wr_f, w1_f, tip_f])

	queue_redraw()


func _draw() -> void:
	var rig := get_rig(species)
	if rig.is_empty():
		return

	var kind := String(rig["kind"])
	var c_main: Color = rig["c_main"]
	var c_hi: Color = rig["c_hi"]
	var c_dark: Color = rig["c_dark"]
	var c_foot: Color = rig["c_foot"]
	var rf := float(rig["rf"])
	var rh := float(rig["rh"])
	var flip_sign := -1.0 if flip_h else 1.0
	var fwd_x := -flip_sign

	# Lớp xa (Back) tối hơn 20% tạo chiều sâu tách bạch khỏi chân gần (nhu-that Prompt 6 & 8)
	var col_f := c_dark if is_back_layer else c_main
	var col_h := c_main if is_back_layer else c_hi
	var foot_col := c_foot.darkened(0.22) if is_back_layer else c_foot

	if is_back_layer:
		# Vẽ đuôi phía sau thân cho thú 4 chân / khủng long
		if _tail_pts.size() >= 4 and rig.has("tail"):
			_draw_tail(rig["tail"], c_main, c_hi, c_dark)
		# Vẽ cánh xa (Bay / Chim cánh cụt)
		if _wing_f_pts.size() >= 3 and rig.has("wings"):
			_draw_wing(_wing_f_pts, rig["wings"], c_dark, c_main, true)
		# Vẽ chân xa
		if kind in ["pachyderm", "ungulate", "carnivore", "quad_dino", "sprawler", "hopper"]:
			_draw_limb(_f_sh_f, _f_kn_f, _f_ft_f, rf * 0.92, col_f, col_h, foot_col, kind, fwd_x, rig, true)
			_draw_limb(_h_hp_f, _h_kn_f, _h_ft_f, rh * 0.92, col_f, col_h, foot_col, kind, fwd_x, rig, false)
		elif kind == "biped_dino":
			_draw_limb(_f_sh_f, _f_kn_f, _f_ft_f, rf * 0.90, col_f, col_h, foot_col, "carnivore", fwd_x, rig, true)
			_draw_limb(_h_hp_f, _h_kn_f, _h_ft_f, rh * 0.92, col_f, col_h, foot_col, "biped_dino", fwd_x, rig, false)
		elif kind == "bird" or kind == "flyer":
			_draw_bird_leg(_h_hp_f, _h_kn_f, _h_ft_f, rh * 0.92, col_f, col_h, foot_col, fwd_x, rig, _h_lf_f)
	else:
		# Vẽ vòi voi / ma mút 3 khớp ở lớp trước đầu
		if _trunk_pts.size() >= 4 and rig.has("trunk"):
			_draw_trunk(float(rig["trunk"]["thick"]), c_main, c_hi, c_dark)
		# Vẽ chân gần
		if kind in ["pachyderm", "ungulate", "carnivore", "quad_dino", "sprawler", "hopper"]:
			_draw_limb(_f_sh_n, _f_kn_n, _f_ft_n, rf, col_f, col_h, foot_col, kind, fwd_x, rig, true)
			_draw_limb(_h_hp_n, _h_kn_n, _h_ft_n, rh, col_f, col_h, foot_col, kind, fwd_x, rig, false)
		elif kind == "biped_dino":
			_draw_limb(_f_sh_n, _f_kn_n, _f_ft_n, rf, col_f, col_h, foot_col, "carnivore", fwd_x, rig, true)
			_draw_limb(_h_hp_n, _h_kn_n, _h_ft_n, rh, col_f, col_h, foot_col, "biped_dino", fwd_x, rig, false)
		elif kind == "bird" or kind == "flyer":
			_draw_bird_leg(_h_hp_n, _h_kn_n, _h_ft_n, rh, col_f, col_h, foot_col, fwd_x, rig, _h_lf_n)
		# Vẽ cánh gần (Bay / Chim cánh cụt)
		if _wing_n_pts.size() >= 3 and rig.has("wings"):
			_draw_wing(_wing_n_pts, rig["wings"], c_main, c_hi, false)


func _draw_seg(a: Vector2, b: Vector2, r1: float, r2: float, fill: Color, hi: Color) -> void:
	var r_avg := (r1 + r2) * 0.5
	var orad := r_avg + 0.90
	draw_line(a, b, C_OUTLINE, orad * 2.0, true)
	draw_circle(a, r1 + 0.90, C_OUTLINE)
	draw_circle(b, r2 + 0.90, C_OUTLINE)
	draw_line(a, b, fill, r_avg * 2.0, true)
	draw_circle(a, r1, fill)
	draw_circle(b, r2, fill)
	var off := Vector2(-0.35, -0.35)
	draw_line(a + off, b + off, hi, maxf(0.8, r_avg * 0.65), true)


## Vẽ trọn 1 chân 2 xương liền mạch: toàn bộ viền ngoài vẽ trước, toàn bộ khối thịt+lông vẽ đè lên sau
## -> KHÔNG còn đường viền đen cắt ngang đầu gối/vai (nhìn như cơ bắp thật, không như khớp gỗ!)
func _draw_2seg_organic(root: Vector2, mid: Vector2, foot: Vector2, r1: float, r2: float, r3: float, fill: Color, hi: Color, blend_root: bool) -> void:
	var r_up := (r1 + r2) * 0.5
	var r_lo := (r2 + r3) * 0.5
	var out_start := root.lerp(mid, 0.28) if blend_root else root
	# 1) Pass viền ngoài thống nhất
	draw_line(out_start, mid, C_OUTLINE, (r_up + 0.92) * 2.0, true)
	draw_line(mid, foot, C_OUTLINE, (r_lo + 0.92) * 2.0, true)
	if not blend_root:
		draw_circle(root, r1 + 0.92, C_OUTLINE)
	draw_circle(mid, r2 + 0.92, C_OUTLINE)
	draw_circle(foot, r3 + 0.92, C_OUTLINE)
	# 2) Pass khối màu chính liền mạch qua khớp gối
	draw_line(root, mid, fill, r_up * 2.0, true)
	draw_line(mid, foot, fill, r_lo * 2.0, true)
	draw_circle(root, r1, fill)
	draw_circle(mid, r2, fill)
	draw_circle(foot, r3, fill)
	# 3) Pass vệt nắng ấm phía trước-trên liên tục dọc chân
	var off := Vector2(-0.35, -0.35)
	draw_line(root + off, mid + off, hi, maxf(0.8, r_up * 0.62), true)
	draw_line(mid + off, foot + off, hi, maxf(0.7, r_lo * 0.58), true)


func _draw_chain_organic(pts: PackedVector2Array, radii: Array[float], fill: Color, hi: Color, blend_root: bool) -> void:
	var n := pts.size()
	if n < 2:
		return
	# 1) Viền ngoài liền mạch
	for i: int in range(n - 1):
		var ra := (radii[i] + radii[i + 1]) * 0.5
		var p_a := pts[i].lerp(pts[i + 1], 0.25) if (blend_root and i == 0) else pts[i]
		draw_line(p_a, pts[i + 1], C_OUTLINE, (ra + 0.9) * 2.0, true)
		draw_circle(pts[i + 1], radii[i + 1] + 0.9, C_OUTLINE)
	if not blend_root:
		draw_circle(pts[0], radii[0] + 0.9, C_OUTLINE)
	# 2) Khối màu chính liền mạch
	for i: int in range(n - 1):
		var ra := (radii[i] + radii[i + 1]) * 0.5
		draw_line(pts[i], pts[i + 1], fill, ra * 2.0, true)
		draw_circle(pts[i], radii[i], fill)
		draw_circle(pts[i + 1], radii[i + 1], fill)
	# 3) Vệt sáng trên thân đuôi / vòi
	var off := Vector2(-0.35, -0.35)
	for i: int in range(n - 1):
		var ra := (radii[i] + radii[i + 1]) * 0.5
		draw_line(pts[i] + off, pts[i + 1] + off, hi, maxf(0.7, ra * 0.55), true)


func _draw_limb(root: Vector2, mid: Vector2, foot: Vector2, r: float, col: Color, hi: Color, foot_col: Color, kind: String, fwd_x: float, rig: Dictionary, is_front: bool) -> void:
	var r_upper := r * (1.12 if not is_front else 1.05)
	var r_mid := r * 0.88
	var r_low := r * (0.95 if kind == "pachyderm" else 0.76)

	_draw_2seg_organic(root, mid, foot, r_upper, r_mid, r_low, col, hi, not is_back_layer)

	# Hoạ tiết vằn / đốm trên chân (Hổ, Ngựa vằn, Hươu cao cổ, Báo tuyết)
	if rig.has("stripes"):
		var scol: Color = rig["stripes"]
		for t: float in [0.35, 0.72]:
			var p := root.lerp(mid, t)
			draw_line(p + Vector2(-r * 0.75, 0), p + Vector2(r * 0.75, 0), scol, 1.3, true)
			var p2 := mid.lerp(foot, t)
			draw_line(p2 + Vector2(-r * 0.65, 0), p2 + Vector2(r * 0.65, 0), scol, 1.2, true)
	elif rig.has("spots"):
		var spc: Color = rig["spots"]
		draw_circle(root.lerp(mid, 0.5), maxf(1.0, r * 0.45), spc)
		draw_circle(mid.lerp(foot, 0.45), maxf(0.9, r * 0.38), spc)

	# Bàn chân / móng guốc / móng vuốt đặc trưng theo họ
	match kind:
		"pachyderm":
			# Bàn chân voi/ma mút/tê giác tròn đệm dày + 2 móng ngà sáng
			draw_circle(foot + Vector2(fwd_x * 0.6, 0.2), r_low + 1.1, C_OUTLINE)
			draw_circle(foot + Vector2(fwd_x * 0.6, 0.2), r_low + 0.15, col)
			draw_circle(foot + Vector2(fwd_x * (r_low * 0.75), 0.3), maxf(1.1, r_low * 0.38), foot_col)
			draw_circle(foot + Vector2(fwd_x * (r_low * 0.15), 0.6), maxf(1.0, r_low * 0.35), foot_col)
		"ungulate":
			# Móng guốc sẫm vát nhọn về phía trước
			var h_tip := foot + Vector2(fwd_x * (r * 1.15), 0.4)
			_draw_seg(foot + Vector2(0.0, -0.4), h_tip, maxf(1.1, r_low), maxf(1.0, r_low * 0.9), foot_col, foot_col.lightened(0.18))
		"quad_dino", "biped_dino", "sprawler":
			# Bàn chân bò sát có 2-3 ngón vuốt bám đất
			var toe_l := maxf(2.2, r * 1.35)
			var p_toe := foot + Vector2(fwd_x * toe_l, 0.3)
			_draw_seg(foot, p_toe, maxf(1.0, r_low * 0.85), maxf(0.85, r_low * 0.65), col, hi)
			draw_circle(p_toe + Vector2(fwd_x * 0.8, 0.1), maxf(1.0, r_low * 0.48), foot_col)
			if bool(rig.get("sickle", false)) and not is_front:
				# Móng liềm đặc trưng của Velociraptor!
				var sc_tip := foot + Vector2(fwd_x * 3.8, -1.6)
				draw_line(foot + Vector2(fwd_x * 1.2, -0.4), sc_tip, C_OUTLINE, 2.6, true)
				draw_line(foot + Vector2(fwd_x * 1.2, -0.4), sc_tip, foot_col, 1.3, true)
		_:
			# Đệm bàn chân thú ăn thịt / chuột túi / thỏ
			var paw_len := (r * 1.85) if (kind == "hopper" and not is_front) else maxf(1.8, r * 1.15)
			var p_paw := foot + Vector2(fwd_x * paw_len, 0.25)
			_draw_seg(foot, p_paw, maxf(1.0, r_low * 0.88), maxf(0.9, r_low * 0.78), foot_col, foot_col.lightened(0.15))


func _draw_bird_leg(root: Vector2, mid: Vector2, foot: Vector2, r: float, col: Color, hi: Color, foot_col: Color, fwd_x: float, rig: Dictionary, lift: float) -> void:
	_draw_2seg_organic(root, mid, foot, r * 1.15, r * 0.85, r * 0.78, col, hi, not is_back_layer)
	var spread := lerpf(1.0, 0.55, clampf(lift, 0.0, 1.0))
	var toe_len := maxf(2.6, r * 2.5) * spread
	var f_toe := foot + Vector2(fwd_x * toe_len, 0.3)
	var b_toe := foot + Vector2(-fwd_x * toe_len * 0.55, 0.2)
	draw_line(b_toe, f_toe, C_OUTLINE, r * 2.0 + 1.5, true)
	draw_line(b_toe, f_toe, foot_col, r * 1.4, true)
	if bool(rig.get("webbed", false)):
		var web := PackedVector2Array([foot + Vector2(0, -0.4), f_toe, foot + Vector2(fwd_x * toe_len * 0.5, 1.4)])
		draw_colored_polygon(web, foot_col)


func _draw_tail(tcfg: Dictionary, c_main: Color, c_hi: Color, c_dark: Color) -> void:
	var thick := float(tcfg["thick"])
	var style := String(tcfg["style"])
	var tc: Color = tcfg.get("col", c_main)
	var tc_hi := tc.lightened(0.18) if tc != c_main else c_hi
	var n := _tail_pts.size()
	var radii: Array[float] = []
	for i: int in range(n):
		var t0 := float(i) / float(maxi(1, n - 1))
		var r0 := thick * lerpf(1.05, 0.42 if style in ["dino", "croc"] else 0.72, t0)
		if style == "bushy":
			r0 = thick * lerpf(0.75, 1.25, sin(t0 * PI))
		radii.append(r0)
	_draw_chain_organic(_tail_pts, radii, tc, tc_hi, true)

	var tip := _tail_pts[n - 1]
	match style:
		"tuft":
			var tuft_c: Color = tcfg.get("col", c_dark)
			draw_circle(tip, thick * 1.45 + 0.9, C_OUTLINE)
			draw_circle(tip, thick * 1.45, tuft_c)
		"bushy":
			if tcfg.has("tip"):
				var tip_c: Color = tcfg["tip"]
				draw_circle(tip, thick * 0.95 + 0.9, C_OUTLINE)
				draw_circle(tip, thick * 0.95, tip_c)
		"club":
			# Chùy xương cứng ở chóp đuôi Ankylosaurus!
			draw_circle(tip, thick * 1.75 + 1.0, C_OUTLINE)
			draw_circle(tip, thick * 1.75, c_dark)
			draw_circle(tip + Vector2(-0.6, -0.6), thick * 1.1, c_hi)
		"spikes":
			# 4 gai nhọn Thagomizer trên đuôi Stegosaurus!
			for k: int in [1, 2]:
				var p := _tail_pts[k].lerp(_tail_pts[k + 1], 0.55)
				var sp_tip := p + Vector2(0.0, -5.2)
				draw_line(p, sp_tip, C_OUTLINE, 3.0, true)
				draw_line(p, sp_tip, Color("ebe4cc"), 1.4, true)
		"croc":
			# Sống vảy răng cưa dọc đuôi Cá Sấu
			for k: int in range(n - 1):
				var p := _tail_pts[k].lerp(_tail_pts[k + 1], 0.5)
				draw_circle(p + Vector2(0, -1.6), 1.5, c_dark)
		"feline":
			if tcfg.has("stripes"):
				var sc: Color = tcfg["stripes"]
				for k: int in range(n - 1):
					var p := _tail_pts[k].lerp(_tail_pts[k + 1], 0.5)
					draw_circle(p, thick * 0.72, sc)


func _draw_trunk(thick: float, c_main: Color, c_hi: Color, _c_dark: Color) -> void:
	var n := _trunk_pts.size()
	var radii: Array[float] = []
	for i: int in range(n):
		var t0 := float(i) / float(maxi(1, n - 1))
		radii.append(thick * lerpf(1.06, 0.46, t0))
	_draw_chain_organic(_trunk_pts, radii, c_main, c_hi, true)


func _draw_wing(pts: PackedVector2Array, wcfg: Dictionary, c_main: Color, c_hi: Color, is_far: bool) -> void:
	var wstyle := String(wcfg["style"])
	var chord := float(wcfg["chord"])
	var c2: Color = wcfg["col2"]
	if is_far:
		c2 = c2.darkened(0.18)
	var p0 := pts[0]
	var p1 := pts[1]
	var p2 := pts[2]

	if wstyle == "flipper":
		_draw_seg(p0, p1, 2.2, 1.9, c2, c_main)
		_draw_seg(p1, p2, 1.9, 1.2, c2, c_main)
		return

	# Cánh 2 khớp có diện tích màng/lông vũ rõ rệt nối giữa Vai -> Cổ cánh -> Chóp cánh
	var back0 := p0 + Vector2(0.0, chord * 0.72)
	var back1 := p1 + Vector2(0.0, chord * 0.88)
	var poly := PackedVector2Array([p0, p1, p2, back1, back0])
	draw_colored_polygon(poly, c2)
	var inner := PackedVector2Array([p0, p1, p1.lerp(p2, 0.65), p1 + Vector2(0.0, chord * 0.46), p0 + Vector2(0.0, chord * 0.40)])
	draw_colored_polygon(inner, c_main)
	# Viền xương cánh & đường lông vũ chính
	draw_polyline(PackedVector2Array([p0, p1, p2, back1, back0, p0]), C_OUTLINE, 1.8, true)
	draw_line(p0, p1, c_hi, 1.6, true)
	draw_line(p1, p2, c_hi, 1.2, true)
	if wstyle == "feathered":
		# 3 lông vũ xoè ở đầu chóp cánh
		for k: int in range(3):
			var ft := 0.55 + float(k) * 0.20
			var f_base := p1.lerp(p2, ft)
			var f_end := f_base + Vector2((p2.x - p1.x) * 0.24, chord * (0.55 - float(k) * 0.12))
			draw_line(f_base, f_end, C_OUTLINE, 2.2, true)
			draw_line(f_base, f_end, c_hi, 1.0, true)
