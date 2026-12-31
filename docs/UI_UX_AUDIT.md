# AUDIT UI / UX — PRIMAL LANDS

> ## ✅ ĐÃ SỬA (08/12/2026)
> Các mục dưới đây là bản gốc lúc audit. Những gì **đã sửa**:
>
> | Mục | Trước | Sau |
> |---|---|---|
> | A1 panel chế tạo tràn 17px | 444→481px, mép phải 1297 | ghim offset, mép phải **1266** (14px), không đè banner |
> | A2 mất vị trí cuộn | cuộn về đầu mỗi lần chế | giữ nguyên `scroll_vertical` |
> | A3 nguyên liệu cùng màu | tất cả `#e5ded2` | **đỏ `#ff6b6b`** khi thiếu, **xanh `#8ee88e`** khi đủ |
> | A4 nút "Làm" không nhất quán | thiếu NL vẫn sáng | disable + xám khi thiếu NL |
> | A5 toast xếp 5 dòng trùng | 3 dòng "Đã gieo hạt" | gộp 1 dòng, làm mới thời gian |
> | B intro đè banner + HUD sáng | HUD hiện sau lớp phủ | **ẩn toàn bộ HUD** khi ở intro |
> | B phím B/M/F3 không được nhắc | chỉ 7 phím trên 1 dòng | dòng gợi ý gọn + **bảng phím đầy đủ trong pause** |
> | B ESC không đóng pause | chỉ mở được | ESC đóng pause/túi/chế tạo/xây dựng |
> | B chết không nói mất save | "Thử lại từ đầu" | thêm cảnh báo đỏ "file lưu bị xoá" |
> | C menu LAN không có "Đang quét…" | nút xám im lặng 1.8s | nút nhấp nháy "Đang quét..." |
>
> **Còn để lại cho đồ hoạ:** 14 icon 32px tự sinh, màu thanh "ẤM" (xanh dương → cam/đỏ), kích thước banner mục tiêu, font riêng.
> **KHÔNG đụng:** 14 tượng ảnh chụp người thật ở quảng trường — đặc trưng nhận diện của game.

**Phạm vi:** toàn bộ lớp giao diện (HUD, chế tạo, túi đồ, rương, tạm dừng, intro, chết/thắng, menu chính, menu multiplayer, minimap, toast, banner).
**Phương pháp:** chụp 12 trạng thái màn hình ở 1280×720 + đo rect thật của từng control bằng `tests/qa_ui_test.tscn` (không suy đoán từ ảnh).
**Viewport chuẩn:** 1280 × 720.

---

## A. LỖI UI ĐO ĐƯỢC (bằng số)

### A1. 🟠 Bảng CHẾ TẠO tràn ra ngoài mép phải màn hình 17px

Số đo thật:

```
craft_panel rect: P(816, 105)  S(481, 522)   → mép phải = 1297  (viewport 1280)
scroll rect:      x = 834..1279               → rộng 445
tab 'Nấu ăn'      x = 1193..1279
```

- Thiết kế: `custom_minimum_size = (444, 510)`, đặt `position = (-464, -255)` ⇒ lẽ ra mép phải ở **1260** (chừa 20px lề).
- Thực tế: panel phình lên **481px** vì hàng 5 tab cần **445px** (5 nút × ~86px + 4 khoảng cách), vượt vùng nội dung 408px.
- Kết quả: **viền phải + lề trong của panel bị cắt mất**, tab "Nấu ăn" dính sát mép màn hình, scrollbar nằm đè lên viền.

**Sửa:** giảm font tab xuống 12 và `separation` xuống 2, hoặc đổi 5 tab thành 1 hàng cuộn ngang / dropdown. Nếu giữ 5 tab: đặt `tab_row` trong `ScrollContainer` bật cuộn ngang, hoặc bỏ `SIZE_EXPAND_FILL` để nút co theo nội dung.

---

### A2. 🟠 Danh sách chế tạo nhảy về đầu sau MỖI lần chế tạo

`hud.gd:987` — `_refresh_craft_list()` xoá sạch và dựng lại toàn bộ hàng:

```gdscript
for child in _craft_list.get_children():
    _craft_list.remove_child(child)
    child.queue_free()
```

`ScrollContainer.scroll_vertical` không được lưu → **mất vị trí cuộn**.

Trải nghiệm thực tế: danh sách 38 công thức, mỗi màn chỉ thấy ~4 dòng. Muốn chế 5 mũi tên: cuộn xuống → bấm Làm → **nhảy về đầu** → cuộn lại → bấm... lặp 5 lần.

**Sửa:** lưu `scroll.scroll_vertical` trước khi refresh, gán lại sau `await get_tree().process_frame`. Hoặc cập nhật tại chỗ chỉ số lượng thay vì dựng lại.

---

### A3. 🟡 Giá nguyên liệu không phân biệt đủ / thiếu

`hud.gd:1023-1029`: mọi vật liệu đều tô cùng màu `#e5ded2`.

```
Gỗ 0/3  ·  Đá 0/2        ← tất cả xám như nhau
```

Người chơi phải tự đọc từng cặp "có/cần" rồi tự so sánh. Trong khi đó trạng thái khoá (`locked`) lại đổi màu — không nhất quán.

**Sửa:** vật liệu thiếu tô `C_BAD` (đỏ), đủ tô `C_GOOD` (xanh). Một dòng code trong vòng lặp `cost_parts`.

---

### A4. 🟡 Nút "Làm" vẫn bấm được khi thiếu nguyên liệu, nhưng bị vô hiệu khi thiếu điều kiện khác

`hud.gd:1046`: `btn.disabled = locked or (unique and đã có)` — **không** xét `can_afford`.
Affordance không nhất quán: cùng là "không làm được" nhưng một loại thì nút xám, một loại thì nút vẫn sáng và chỉ báo lỗi sau khi bấm.

**Sửa:** hoặc disable cả hai (và hiện lý do bằng tooltip), hoặc để cả hai bấm được kèm phản hồi rõ. Đừng trộn.

---

### A5. 🟡 Vùng toast che góc trái trên, tối đa 5 dòng, không chống trùng

`hud.gd:868-881`, `_toast_box` tại `(18, 168)`, `separation 4`, font 15 → 5 toast chiếm ~115px chiều cao ngay dưới thanh chỉ số, đè lên vùng chơi.

Ảnh `09_farm_wall.png`: 3 dòng "Đã gieo hạt giống. Cây lớn nhanh vào ban ngày." giống hệt nhau xếp chồng.

**Sửa:** nếu text trùng toast đang hiện → reset timer thay vì thêm mới; giảm còn 3 dòng; dời xuống dưới thanh chỉ số hoặc dùng 1 dòng đơn.

---

## B. VẤN ĐỀ UX THEO LUỒNG

### B1. Onboarding
| Vấn đề | Chi tiết |
|---|---|
| Hai panel tối chồng nhau | Card intro (y≈120-495) đè lên banner mục tiêu (y≈10-120) → viền trên của card cắt ngang banner, nhìn như lỗi render |
| HUD vẫn hiện sau intro | Thanh MÁU/ĐÓI/ẤM, hotbar, dòng gợi ý vẫn sáng trong khi chưa bắt đầu chơi → rối mắt, gợi ý "cầm rìu" khi người chơi chưa có rìu |
| Chỉ 1 bức tường chữ | 4 đoạn văn + 5 dòng phím. Không có bước "làm thử" nào |

**Sửa:** khi intro mở → ẩn banner + hotbar + hint (`visible = false`), chỉ giữ nền mờ. Thêm 3 dòng "Việc cần làm ngay: ① chặt 3 gỗ ② chế rìu ③ dựng lửa trại".

### B2. Trong lúc chơi
| Vấn đề | Chi tiết |
|---|---|
| Banner mục tiêu chiếm vĩnh viễn | Panel 480×~110px ở giữa-trên, không tự thu gọn, luôn đè lên thế giới |
| Phím không được nhắc | `B` (đổi khối xây), `M` (ẩn/hiện minimap), `F3` (máy yếu) không xuất hiện ở bất kỳ đâu |
| Dòng gợi ý 14px | Ở 720p, dòng "Chuột/E đánh·phá · …" rất nhỏ, lại nằm sát đáy (11px) |
| Thanh "ẤM" màu xanh dương | Xanh dương đọc là "nước / lạnh", ngược nghĩa với "đang ấm". Khi đầy là xanh, khi cạn cũng xanh → không có tín hiệu nguy hiểm |
| Không có phản hồi khi cạn thân nhiệt | Chỉ có toast lặp lại mỗi 4s; không có vignette/âm thanh răng run |

**Sửa:** banner thu còn 1 dòng sau 5s; thêm tooltip phím; đổi thanh ẤM sang dải cam→đỏ, nhấp nháy khi < 25%.

### B3. Túi đồ (Tab)
- Không có **vứt bỏ** vật phẩm → túi chỉ tăng, không bao giờ dọn được.
- Không có **sắp xếp / lọc**; 58 loại vật phẩm dàn theo thứ tự chèn.
- **Bấm vào đồ ăn là ăn ngay**, không xác nhận → misclick mất củ mì cuối cùng.
- Không hiện khối lượng/tồn kho tối đa.

**Sửa:** thêm nút "Vứt" (hoặc phím X khi rê chuột), nút "Sắp xếp", và đổi click-thức-ăn thành click-chọn + nút "Ăn".

### B4. Chế tạo (C)
- 5 tab tràn viền (A1).
- Mỗi dòng cao ~110px (icon 46 + tên 17 + giá 14 + mô tả 13 wrap 228px) → chỉ thấy 4/38 công thức.
- Cuộn nhảy về đầu sau mỗi lần chế (A2).
- Không có ô tìm kiếm.
- Không có chỉ báo "đã chế tối đa" (công thức `unique`).

**Sửa:** thu gọn mô tả thành tooltip (hover), giảm chiều cao dòng còn ~64px → thấy 7-8 dòng; thêm ô tìm kiếm.

### B5. Tạm dừng (ESC)
- **ESC mở được nhưng không đóng được** — phải dùng chuột bấm "Tiếp tục" (đã nêu trong báo cáo QA, nhưng đây là lỗi UX nặng nhất về phím).
- Chỉ có 3 nút: Tiếp tục / Máy yếu / Về menu. **Không có âm lượng, độ phân giải, đổi phím.**
- Nút "Chế độ Máy yếu (F3): TẮT" là một nút bật/tắt độc lập, không nằm trong mục Cài đặt → khó tìm.

### B6. Chết / Thắng
- Panel chết nói "Thử lại từ đầu" nhưng **không nói rõ file lưu đã bị xoá** (`_on_run_ended` → `SaveGame.erase()`).
- Panel thắng không có nút "Chơi tiếp tự do" — chỉ về menu.
- Không có bảng thống kê chi tiết (số cây đã chặt, số đêm, quãng đường).

### B7. Menu Multiplayer (ảnh `11`, `12`)
| Vấn đề | Chi tiết |
|---|---|
| Không có chỉ báo đang tìm | Bấm "Tìm phòng trong LAN" → 2.4s không có gì thay đổi, không spinner, không "Đang quét…" |
| Thông báo lỗi cách xa hành động | Lỗi đỏ nằm sát đáy (y≈494), nút bấm ở y≈186 → mắt phải nhảy nửa màn hình |
| Ô "Cổng" trông như chữ tĩnh | Số 7000 không có viền/nền input, không phân biệt được là sửa được |
| Placeholder giống nội dung thật | "192.168.1.10 hoặc 26.x.x.x (Radmin)" màu sáng, dễ tưởng đã điền sẵn |
| Không phân cấp nút | "Tạo phòng" / "Vào phòng" / "Quay lại" cùng một style, cùng kích thước |
| Nút "Chép" quá nhỏ | 2 nút 40×22px, không icon, khó thấy |

**Sửa:** thêm `Label` "Đang quét…" + animation; đặt thông báo lỗi ngay dưới nút; cho ô cổng + ô IP có `StyleBoxFlat` viền; nút hành động chính tô màu gold, "Quay lại" để dạng text.

### B8. Minimap — **KHÔNG lỗi** (đã kiểm chứng)
```
minimap rect: x=1130..1266, y=14..150  → cách mép phải 14px
```
Nhìn ảnh tưởng bị cắt, nhưng đo thật thì lề 14px đều với panel chỉ số bên trái. Bỏ qua.

---

## C. NHẤT QUÁN THỊ GIÁC

1. ~~**Xung đột art:** ảnh chân dung người thật trong thế giới pixel-art.~~ → **KHÔNG PHẢI LỖI.** 14 tượng ảnh thật ở quảng trường là **đặc trưng nhận diện** của game (chủ dự án xác nhận) — giữ nguyên, không vẽ lại, không thay bằng tranh pixel.
2. **Icon hotbar không phân biệt được:** 14/58 vật phẩm dùng icon sinh tự động 32px (`item_db.gd:519+`). Trên slot 52px, các icon tường nhà / cửa / rương / hàng rào gần như giống nhau — phải rê chuột đọc tooltip.
3. **Bảng màu:** panel `#14171c` (0.95 alpha) + viền nâu vàng `#8c7347` + chữ `#f2ece1` — nhất quán và dễ đọc. Điểm cộng.
4. **Font:** không nhúng font riêng, dùng font mặc định của Godot → chữ Việt hiển thị đúng dấu, nhưng thiếu cá tính; số "0" và "O" dễ lẫn trong ô đếm.

---

## D. ĐỀ XUẤT ƯU TIÊN

### Làm ngay (sửa nhỏ, hiệu quả rõ)
| # | Việc | File | Công |
|---|---|---|---|
| 1 | Cho ESC đóng được menu tạm dừng | `hud.gd:102` | 3 dòng |
| 2 | Sửa panel chế tạo tràn 17px | `hud.gd:904-925` | 2 dòng |
| 3 | Giữ vị trí cuộn khi chế tạo | `hud.gd:987` | 4 dòng |
| 4 | Tô đỏ vật liệu thiếu | `hud.gd:1023` | 3 dòng |
| 5 | Chống trùng toast | `hud.gd:868` | 5 dòng |
| 6 | Ẩn HUD + banner khi mở intro | `hud.gd:1416` | 3 dòng |
| 7 | Thêm "Đang quét…" ở menu LAN | `multiplayer_menu.gd` | 6 dòng |
| 8 | Đổi thanh ẤM sang cam→đỏ | `hud.gd:193` | 1 dòng |

### Nên làm (1-2 ngày)
9. **Menu Cài đặt thật:** âm lượng nhạc/SFX, fullscreen, cỡ chữ UI, đổi phím.
10. **Vứt vật phẩm** + sắp xếp túi.
11. **Thu gọn banner mục tiêu** sau 5s, hover để xem lại.
12. **Tooltip phím** trên hotbar (B/M/F3).
13. **Nút chính có phân cấp** trong menu multiplayer.

### Nên làm (dài hơi)
14. Vẽ lại icon 64px cho 14 vật phẩm đang dùng icon procedural.
15. ~~Thay ảnh chân dung thật bằng tranh pixel-art~~ → **HUỶ.** Đây là đặc trưng nhận diện của game, giữ nguyên 100%.
16. Bảng thống kê cuối ván.
17. Ô tìm kiếm trong bảng chế tạo.
18. Chế độ trợ năng: cỡ chữ lớn, ký hiệu thay màu cho người mù màu.
