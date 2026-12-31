# BẢN GIAO VIỆC ĐỒ HOẠ & GIAO DIỆN — PRIMAL LANDS

**Ngày:** 08/12/2026 · **Engine:** Godot 4.7 (GL Compatibility)
**Trạng thái code:** toàn bộ lỗi logic/UI đã sửa, 360 assert PASS. Phần dưới đây là **những gì còn lại, cố ý để trống cho người làm đồ hoạ**.

---

## 0. ĐOẠN BRIEF GỬI THẲNG CHO HOẠ SĨ

> Game sinh tồn 2D pixel-art top-down, Godot 4.7, tile **64×64**, texture filter **Nearest** (không khử răng cưa), khung hình chuẩn **1280×720**.
> Cần: **14 icon vật phẩm** (64×64, nền trong suốt), **1 font pixel có dấu tiếng Việt**, và **thiết kế lại banner mục tiêu** đang chiếm 480×135px giữa đỉnh màn hình.
> **Tuyệt đối giữ nguyên** 14 tượng ảnh chụp người thật ở quảng trường — đó là đặc trưng nhận diện của game, không vẽ lại, không pixel hoá, không thay thế.
> Phong cách: tả thực tối giản, viền tối 1px, tô phẳng 3–4 tông màu mỗi vật, không gradient mịn, không đổ bóng mờ. Bảng màu UI bắt buộc bám theo mục 1.4.
> Bàn giao: PNG-24 có alpha, đúng tên file trong bảng, pivot theo mục 3.

---

## 1. BỐI CẢNH KỸ THUẬT (bắt buộc đọc trước khi vẽ)

### 1.1 Thông số hiển thị

| Hạng mục | Giá trị | Ghi chú |
|---|---|---|
| Độ phân giải gốc | 1280×720 | `window/stretch/mode = canvas_items`, `aspect = expand` → UI phải chịu được 16:9, 16:10 và 21:9 |
| Kích thước tile | **64×64 px** | mọi sprite trong thế giới neo theo lưới này |
| Lọc texture | **Nearest** | vẽ ở đúng kích thước, **không** vẽ 100px rồi thu nhỏ |
| Sprite nhân vật | 384×384 sheet | `player.png` — 4 hướng × nhiều frame, **không cần làm lại** |
| Font hiện tại | Font mặc định của Godot | chưa có font riêng → xem việc **B3** |

### 1.2 Tỉ lệ sprite đang dùng (để vẽ đồng bộ)

| Nhóm | Kích thước điển hình |
|---|---|
| Cây lớn | 68×86 → 74×92 |
| Thú nhỏ (gà, thỏ, cáo) | 32×30 → 42×32 |
| Thú lớn / khủng long | 52×42 → 76×62 |
| Công trình (tường, rương, lò) | 50×54 → 64×96 |
| Vật phẩm rơi (icon) | 32×32 |

### 1.3 Quy ước vẽ

- Viền tối **1px** màu gần đen (không dùng đen tuyệt đối `#000000`, dùng `#141018`–`#1e1a22`).
- Mỗi vật **3–4 tông** cùng họ màu (tối / trung / sáng / điểm nhấn), **không gradient mịn**.
- Nguồn sáng **từ trên-trái**, bóng đổ **dưới-phải**, bóng đổ là hình elip mờ dần (xem `assets/enemy_shadow.png` 48×48 làm mẫu).
- Không dùng hiệu ứng mờ (blur), không anti-alias, không texture photo.

### 1.4 Bảng màu giao diện (đang dùng trong code — **không tự đổi**)

| Vai trò | Mã | Dùng ở đâu |
|---|---|---|
| Chữ chính | `#f2ece1` | mọi nhãn |
| Chữ phụ | `#b9b2a6` | mô tả, gợi ý |
| Vàng nhấn | `#ffd166` | tiêu đề, mục tiêu, nút "Đặt" |
| Đỏ cảnh báo | `#ff6b6b` | thiếu nguyên liệu, máu thấp |
| Xanh "đủ/ổn" | `#8ee88e` | đủ nguyên liệu, trạng thái tốt |
| Nền panel | `rgba(20,23,28,0.95)` | mọi bảng |
| Viền panel | `rgba(140,115,71,0.9)` · dày 2px · bo góc 10px | mọi bảng |
| Nền ô hotbar | `rgba(18,20,26,0.90)` · bo 6px · viền đen 2px | 10 ô |
| Máu / Đói / ẤM | `#d84a4a` / `#e0913c` / `#59b6e0` | 3 thanh chỉ số (xem **B1**) |

Cỡ chữ đang dùng: **10, 12, 13, 14, 15, 16, 17, 20, 23, 34** — nếu làm font riêng thì phải đọc tốt ở **cả 10px và 34px**.

---

## 2. VIỆC CẦN LÀM

## A. ĐỒ HOẠ TRONG THẾ GIỚI

### 🔴 A1 — 14 icon vật phẩm còn thiếu file (ưu tiên cao nhất)

Hiện 14 vật phẩm này **không có file PNG**, game tự vẽ bằng code (`ItemDB._get_procedural_icon()`, khối pixel 2×2) nên nhìn như ô màu, gần như không phân biệt được trên hotbar.

| # | ID | Tên hiển thị | File cần bàn giao |
|---|---|---|---|
| 1 | `veg` | Rau xanh | `assets/item_veg.png` |
| 2 | `veg_seed` | Hạt rau | `assets/item_veg_seed.png` |
| 3 | `fish` | Cá tươi | `assets/item_fish.png` |
| 4 | `cooked_fish` | Cá nướng | `assets/item_cooked_fish.png` |
| 5 | `warm_meal` | Súp nóng | `assets/item_warm_meal.png` |
| 6 | `fishing_rod` | Cần câu | `assets/item_fishing_rod.png` |
| 7 | `fish_pond` | Ao nuôi cá | `assets/item_fish_pond.png` |
| 8 | `wood_floor` | Sàn gỗ | `assets/item_wood_floor.png` |
| 9 | `house_wall` | Tường nhà | `assets/item_house_wall.png` |
| 10 | `door` | Cửa gỗ | `assets/item_door.png` |
| 11 | `bed` | Giường gỗ | `assets/item_bed.png` |
| 12 | `torch_post` | Cột đuốc | `assets/item_torch_post.png` |
| 13 | `fence_gate` | Cổng rào | `assets/item_fence_gate.png` |
| 14 | `chest` | Rương gỗ | `assets/item_chest.png` |

**Yêu cầu kỹ thuật**
- Canvas **64×64**, nền trong suốt, vật thể nằm trong **vùng an toàn 56×56** (cách mép 4px) để không bị cắt khi hiển thị.
- Hiển thị thực tế ở 3 chỗ: hotbar **40×34**, danh sách chế tạo **46×46**, túi đồ **36×36** → vẽ sao cho **đọc được cả khi thu về 36px**.
- Cùng một "trọng lượng thị giác": hiện `item_seed.png` chỉ 14×14 còn `item_spear.png` 22×48 nên hạt giống trông tí xíu, giáo trông khổng lồ trong cùng một ô → **vẽ lại theo khung 64×64, vật chiếm 70–85% khung**.

**Nghiệm thu:** đặt 14 icon vào hotbar cạnh 10 icon cũ, nhìn ở 100% và 150% zoom vẫn phân biệt được từng món trong 2 giây.

**Việc của dev sau khi có file:** thêm `"icon": "res://assets/item_xxx.png"` vào `ItemDB.ITEMS` (mỗi món 1 dòng) — **không cần sửa gì khác**, hàm `item_icon()` tự nạp.

---

### ⛔ A2 — 14 tượng ảnh chụp người thật: **GIỮ NGUYÊN — ĐẶC TRƯNG CỦA GAME**

**Đây KHÔNG phải việc cần làm, và cũng không phải lỗi.** Chủ dự án xác nhận (08/12/2026): bộ 14 tượng ảnh chụp thật ở Quảng Trường Làng Bồ Câu là **điểm nhận diện riêng** của Primal Lands — thứ khiến game khác mọi game sinh tồn pixel-art khác. **Không được thay đổi.**

**Cấm làm:**
- ❌ Không vẽ lại thành tượng đá / pixel-art.
- ❌ Không pixel hoá, không làm mờ, không giảm bão hoà, không thêm filter "cho hợp tông".
- ❌ Không cắt, không thu nhỏ, không dời khỏi quảng trường.
- ❌ Không đóng khung che mất chi tiết ảnh.
- ❌ Không xoá file trong `assets/statue_*.png`.

**Được phép (tuỳ chọn, không bắt buộc):** chỉ **thêm bóng đổ dưới chân** để tượng "đứng" trên mặt đất thay vì lơ lửng — file bóng dùng chung `assets/enemy_shadow.png`, dev đã có sẵn cơ chế `"shadow"` trong `STATUE_CONFIGS`.

**Nếu sau này muốn thêm tượng mới** (ví dụ ảnh kỷ niệm khác), theo đúng spec hiện tại để không lệch bộ:

| Thông số | Giá trị |
|---|---|
| Định dạng | PNG-24, cắt nền trong suốt, **giữ nguyên độ phân giải gốc của ảnh** (không upscale) |
| Chiều cao | **112–132 px** (bộ hiện tại: 112→132) |
| Chiều rộng | 45–233 px tuỳ số người trong ảnh |
| Đặt file | `assets/statue_<tên_ngắn>.png` |
| Khai báo | thêm 1 khối vào `STATUE_CONFIGS` (`src/scripts/memorial_statue.gd`) + 1 dòng vào `ZoneDB.STATUE_TILES` |
| Bắt buộc kèm | `tag` (nhãn ngắn có emoji), `prompt` (dòng gợi ý khi bấm E), `banner_title`, `banner_body` (2–3 câu giới thiệu) |
| Collision | `col_size` ≈ 55–85% chiều rộng ảnh, cao 22–28 px; `shadow` ≈ rộng hơn `col_size` 12–20 px |
| Neo | `offset_y` = −50 → −58, `label_y` = −122 → −138 (để nhãn không đè ảnh) |

Bộ hiện tại (14 tượng, toạ độ trong `ZoneDB.STATUE_TILES`):

| File | Kích thước | Vị trí (ô) |
|---|---|---|
| `statue_tvu_group7.png` | 227×126 | (0, −2) |
| `statue_tvu_group8.png` | 233×132 | (−6, −2) |
| `statue_classroom_group.png` | 167×120 | (−3, 5) |
| `statue_xiangqi_chess.png` | 155×118 | (3, 6) |
| `statue_yellow_polo_duo.png` | 152×118 | (−3, −5) |
| `statue_trio.png` | 130×122 | (6, −2) |
| `statue_moto_trio.png` | 96×123 | (−7, −5) |
| `statue_red_chair.png` | 96×123 | (7, −5) |
| `statue_portrait.png` | 66×114 | (3, 3) |
| `statue_seated.png` | 67×112 | (5, 2) |
| `statue_cool_mask.png` | 67×116 | (3, −5) |
| `statue_masked_duo.png` | 63×120 | (−6, 2) |
| `statue_tvu_duo.png` | 67×120 | (3, −1) |
| `statue_tvu_solo.png` | 45×116 | (−3, −1) |

**Nghiệm thu:** sau khi làm xong mọi việc khác, 14 file `statue_*.png` phải **giống byte-for-byte** bản gốc, và ở quảng trường vẫn đủ 14 tượng đúng toạ độ trên.

**Đã có chốt tự động:** `src/tests/qa_signature_test.tscn` (8 assert) — fail ngay nếu thiếu file ảnh, đổi chiều cao ảnh, dời toạ độ, mất tượng khi sinh chunk, hoặc ảnh bị thay bằng hình vẽ phẳng. Chạy trước mỗi lần build.

---

### 🟠 A3 — Tỉ lệ / đường chân đế một số sprite thế giới chưa khớp lưới

Các cặp file dưới đây **lệch nhau về chiều cao và baseline** (số liệu lấy từ kích thước file thật, cần hoạ sĩ mở game đối chiếu rồi thống nhất):

| Cặp | Kích thước | Vấn đề |
|---|---|---|
| `wall.png` / `house_wall` | 64×56 | thấp hơn tile 64px → ghép liền nhau dễ thấy khe hở dọc |
| `farm_soil.png` / `crop_sprout.png` | 64×40 / 32×32 | cây non 32px nằm trên luống 64px → trông lọt thỏm |
| `trough.png` | 64×36 | cùng nhóm công trình nhưng thấp hơn `furnace.png` (56×58) nhiều |
| `tree.png` / `oak_tree.png` | 40×93 / 68×86 | hai cây "cùng loại" nhưng khác cỡ rõ rệt |

**Cần:** thống nhất **đường chân đế** (đáy sprite luôn trùng đáy ô) và **2 cỡ cây** (nhỏ 56×86, lớn 72×92) để rừng không bị so le.

---

## B. GIAO DIỆN (UI)

### 🟠 B1 — Thanh "ẤM" đang màu xanh dương (1 dòng code, nhưng là quyết định thiết kế)

```
src/scripts/hud.gd:239
_bars["warmth"] = _make_bar(box, "ẤM", Color("59b6e0"))   ← xanh dương = "lạnh"
```
Thanh này đo **thân nhiệt**: đầy = đang ấm, vơi = sắp chết cóng. Màu xanh dương truyền tín hiệu **ngược** (lạnh), và trùng màu với thanh "Đói" (`#e0913c` cam) về độ sáng.

**Cần:** chọn màu theo thang nhiệt — ví dụ đầy `#ffb347` (cam ấm) → vơi `#ff5a3c` (đỏ). **Chỉ cần đưa mã màu**, dev sửa 1 dòng. Nếu muốn thanh đổi màu theo giá trị thì cần dev thêm 3 dòng (nêu rõ trong brief).

---

### 🟠 B2 — Banner mục tiêu chiếm vĩnh viễn 480×135px giữa đỉnh màn hình

**Hiện trạng:** một panel tối 508×135 (đo thật) luôn hiện ở đỉnh giữa, chứa: `NGÀY 1` (20px) + giờ (13px) + tên vùng (14px) + **mục tiêu 2 dòng chữ 16px** + dòng trạng thái phụ. Ở 1280×720 nó chiếm **~10% chiều cao** và che vùng trời phía trên nhân vật.

**Cần thiết kế lại (chỉ cần file thiết kế + toạ độ, dev dựng):**
1. **Thu gọn mặc định:** còn **1 dòng** ~420×34 (`NGÀY 1 · 06:12 · 📍 Làng Bồ Câu`), mục tiêu chuyển thành **dòng chữ nhỏ chạy dưới** hoặc icon ▸ bấm để mở rộng.
2. **Trạng thái mở rộng:** khi bấm Tab/▸ thì bung ra 3–4 dòng như hiện tại.
3. Vùng an toàn: **không vượt quá 40% chiều rộng màn hình**, chừa 8px mép trên.

**Nghiệm thu:** ở 1280×720, banner mặc định **không cao quá 48px**; không đè lên panel chế tạo (đang ở x=774..1266) hay minimap (x=1130..1266).

---

### 🟠 B3 — Chưa có font riêng (đang dùng font mặc định của engine)

Toàn bộ UI dùng font mặc định Godot. Hệ quả: không đồng bộ với pixel-art, và **dấu tiếng Việt ở cỡ 10–12px bị mảnh**, khó đọc (mục tiêu dài, nhãn túi đồ 10px).

**Cần:** 1 font **pixel/bitmap hỗ trợ đầy đủ tiếng Việt** (ă â đ ê ô ơ ư + toàn bộ dấu thanh, kể cả chữ hoa: Ế Ộ Ữ Ặ).
**Bắt buộc kiểm tra ở 3 cỡ:** **10px** (nhãn túi đồ), **15px** (mô tả), **34px** (tiêu đề màn).
**Định dạng:** `.ttf` hoặc bitmap `.fnt`; nếu bitmap thì cần 3 cỡ riêng.
**Nghiệm thu:** chuỗi test `"ĐƯỜNG LÊN ĐỈNH NÚI — ẤM ÁP, KHỎE MẠNH"` đọc rõ ở 10px, không chồng dấu.

---

### 🟡 B4 — Icon 32px bị phóng to bằng Nearest

Icon hiện tại phần lớn là **32×32**, hiển thị trong ô **40×34 / 46×46 / 36×36** → phóng với tỉ lệ lẻ (1.25×, 1.44×, 1.125×) nên **pixel không đều, viền bị răng cưa lệch**.

**Cần:** vẽ lại **toàn bộ 58 icon ở 64×64** (không chỉ 14 cái thiếu) theo khung chuẩn mục A1.
**Nếu không làm được hết:** ưu tiên 20 icon xuất hiện trên hotbar thường xuyên — `wood, stone, berry, crop, seed, axe, spear, torch, campfire, wall, farm, trough, egg, milk, fish, cooked_fish, iron_ore, iron_bar, bow, arrow`.

---

### 🟡 B5 — Màn chết / màn thắng chưa có hình minh hoạ

Hai màn này hiện **chỉ có chữ** trên nền tối: "BẠN ĐÃ GỤC NGÃ" và "KẾT THÚC SINH TỒN — ĐƯỢC CỨU".
**Cần:** 1 minh hoạ ngang **520×240** cho mỗi màn (chết: nhân vật gục bên lửa tàn trong mưa; thắng: tàu tuần tra tiến vào bờ lúc bình minh, lửa tín hiệu cháy). Phong cách pixel-art, cùng bảng màu cảnh đêm/hoàng hôn trong game.
**Nghiệm thu:** đặt phía trên tiêu đề, không làm panel vượt quá 600px chiều rộng.

---

### 🟡 B6 — Bản đồ thế giới (phím G) đang là danh sách chữ

`_world_map_panel` 590×520 chỉ liệt kê tên 7 vùng dạng text. Nếu muốn thành **bản đồ thật**: cần 1 ảnh bản đồ **560×400** vẽ tay (7 vùng: Làng Bồ Câu, Rừng, Mỏ, Đảo Tàn Tích, Rừng Ngập Mặn, Kỷ Băng Hà, Đỉnh Núi) + toạ độ 7 chấm đánh dấu. **Không bắt buộc** — hiện tại vẫn dùng được.

---

### 🟡 B7 — Minimap chỉ có viền mảnh 1.5px

Minimap **136×136** vẽ bằng code (mỗi ô tile → 1 điểm ảnh màu theo biome), viền hiện tại chỉ là **1 đường kẻ 1.5px màu `rgba(191,184,166,0.45)`** nên gần như chìm vào nền đất.
**Cần:** 1 khung trang trí **136×136** (viền gỗ/da, 4 góc nhấn, chừa lòng trong 132×132 để không che bản đồ) — dev chèn làm `TextureRect` phía sau lớp vẽ.
**Không cần:** vẽ lại bản đồ, màu biome do code sinh theo địa hình thật.

---

## 3. ĐỊNH DẠNG BÀN GIAO

| Hạng mục | Yêu cầu |
|---|---|
| Định dạng | PNG-24, **có alpha**, không nền |
| Đặt tên | đúng như bảng (`item_fish.png`, `statue_*.png`), **chữ thường**, không dấu cách |
| Icon | 64×64, vật trong vùng an toàn 56×56, **căn giữa** |
| Sprite thế giới | giữ nguyên khung như bảng A2, **pivot đáy-giữa** (chân vật nằm đúng tâm ngang) |
| Sprite nhiều frame | dải ngang, mỗi frame bằng nhau, kèm file `.txt` ghi `frame_w × frame_h × số_frame` |
| Nguồn | gửi kèm file `.aseprite` / `.psd` để sau này sửa |
| Nghiệm thu chung | mở game ở 1280×720 và 1600×900, **không** thấy viền răng cưa lệch, **không** thấy vật bị cắt mép |

---

## 4. NHỮNG THỨ **KHÔNG** CẦN LÀM (đã có, đừng vẽ lại)

- **14 tượng ảnh chụp thật ở quảng trường (`statue_*.png`)** — **đặc trưng nhận diện của game, giữ nguyên tuyệt đối.** Xem mục A2.
- Nhân vật chính (`player.png` 384×384) — đủ 4 hướng, có animation đi/chặt/đâm.
- 6 loại địch + boss (`enemy_shadow`, `raptor`, `boss_rex`, `crocodile`, `cave_bat`, `polar_bear`) — đã có sprite riêng.
- 44/58 icon vật phẩm đã có file (chỉ cần nâng cấp độ phân giải theo B4).
- Toàn bộ khung UI: panel, nút, thanh chỉ số, hotbar, ô chế tạo — **đã có style thống nhất trong code**, không cần file thiết kế.
- Hiệu ứng: vignette cảnh báo máu thấp, mưa, tuyết, đom đóm — đã chạy bằng shader/particle.
- Âm thanh: 100% sinh bằng code (`ProceduralAudio`), không cần file.

---

## 5. BẢNG THEO DÕI

| ID | Việc | Ưu tiên | Công ước tính | Đã giao | Đã nhận | Đã tích hợp |
|---|---|---|---|---|---|---|
| A1 | 14 icon vật phẩm thiếu | 🔴 cao | 4–6h | ☐ | ☐ | ☐ |
| A2 | 14 tượng ảnh thật | ⛔ **GIỮ NGUYÊN** | 0h — không giao | — | — | — |
| B1 | Màu thanh "ẤM" | 🟠 TB | 15 phút | ☐ | ☐ | ☐ |
| B2 | Thiết kế lại banner mục tiêu | 🟠 TB | 2–3h | ☐ | ☐ | ☐ |
| B3 | Font pixel có dấu tiếng Việt | 🟠 TB | 1–2h (tìm + kiểm) | ☐ | ☐ | ☐ |
| B4 | Nâng 58 icon lên 64×64 | 🟡 thấp | 12–16h | ☐ | ☐ | ☐ |
| A3 | Sửa baseline 6 sprite thế giới | 🟡 thấp | 3h | ☐ | ☐ | ☐ |
| B5 | Minh hoạ màn chết / thắng | 🟡 thấp | 4h | ☐ | ☐ | ☐ |
| B6 | Bản đồ thế giới dạng ảnh | 🟡 thấp | 6h | ☐ | ☐ | ☐ |
| B7 | Khung minimap | 🟡 thấp | 1h | ☐ | ☐ | ☐ |

**Thứ tự đề xuất:** A1 → B1 → B2 → B3 → A3 → B4 → B5 → B7 → B6.
(A1 + B1 + B2 làm xong là game đã "trông hoàn chỉnh" ở mức chấp nhận được. **A2 không nằm trong lộ trình — giữ nguyên.**)

---

## 6. GHI CHÚ TÍCH HỢP CHO DEV

| Asset nhận được | Cần sửa ở đâu | Số dòng |
|---|---|---|
| 14 icon mới | `src/scripts/item_db.gd` — thêm `"icon": "res://assets/..."` vào từng mục `ITEMS` | 14 |
| Màu thanh ẤM | `src/scripts/hud.gd:239` — đổi `Color("59b6e0")` | 1 |
| Font | `project.godot` → `gui/theme/custom_font` + kiểm tra lại 3 cỡ 10/15/34 | 3–5 |
| ~~Tượng đài~~ | **Không sửa gì** — `memorial_statue.gd` giữ nguyên | 0 |
| Banner mới | `src/scripts/hud.gd::_build_info()` (dòng 315) + `_refresh_objective()` (dòng 746) | ~40 |
| Minh hoạ chết/thắng | `src/scripts/hud.gd::_build_death_panel()` / `_build_win_panel()` | ~6 |

Sau mỗi lần tích hợp, chạy lại bộ test để chắc không vỡ layout:

```bash
"/d/Godot_v4.7-stable_win64_console.exe" --headless --path src "res://tests/qa_ui_test.tscn"
"/d/Godot_v4.7-stable_win64_console.exe" --headless --path src "res://tests/qa_signature_test.tscn"
"/d/Godot_v4.7-stable_win64_console.exe" --headless --path src "res://tests/smoke_test.tscn"
```
`qa_ui_test` sẽ **fail ngay** nếu panel/banner/hotbar tràn mép hoặc đè nhau.
`qa_signature_test` sẽ **fail ngay** nếu bộ 14 tượng ảnh thật bị sửa/xoá/mất.
