# BÁO CÁO QA — PRIMAL LANDS

> ## ✅ TRẠNG THÁI: ĐÃ SỬA (08/12/2026)
> Toàn bộ lỗi **logic / UI** trong báo cáo này đã được sửa và có test hồi quy.
> **368 assert PASS / 0 FAIL.** Phần **mỹ thuật** (icon 32px, màu thanh "ẤM", banner, font) **cố ý chưa đụng** — để dành cho người làm đồ hoạ.
> **Lưu ý:** 14 tượng ảnh chụp người thật ở quảng trường **KHÔNG phải lỗi** — đó là đặc trưng nhận diện của game, phải giữ nguyên. Đã có test bảo vệ `qa_signature_test` (8/8).
>
> | Lỗi | Trạng thái | Test chứng minh |
> |---|---|---|
> | 🔴 Save/load làm hỏng sàn gỗ | ✅ đã sửa `_restore_structure()` | `qa_floor_test` 8/8 |
> | 🟠 ESC không đóng được pause | ✅ đã sửa (chuyển sang HUD) | `qa_input_test` 15/15 |
> | 🟠 Đóng cửa sổ không lưu | ✅ đã sửa `main._notification` | `qa_input_test` |
> | 🟡 Alt-Tab vẫn chạy game | ✅ tự tạm dừng khi mất focus | `qa_input_test` |
> | 🟡 `_place_at_player` ghi sai `_occupied` | ✅ đã sửa | — |
> | 🟡 Code chết trong `_update_target` | ✅ đã sửa (lửa trại so được khoảng cách) | — |
> | 🟡 Toast không dedupe | ✅ đã sửa | `qa_ui_test` |
> | 🟡 `produce_timer` không giảm khi đói | ✅ mất dần tiến độ | `animal_test` 49/49 |
> | 🟡 14 item dùng icon tự sinh | ⛔ **để lại cho đồ hoạ** | — |
> | ⛔ Bộ 14 tượng ảnh thật | 🔒 **giữ nguyên — đặc trưng game** | `qa_signature_test` 8/8 |
>
> Chi tiết UI/UX đã sửa: xem `UI_UX_AUDIT.md`.
> **Phần đồ hoạ còn lại đã được viết thành bản giao việc riêng: `ART_HANDOFF.md`.**

**Người thực hiện:** QA Lead (test thực tế + rà soát mã nguồn)
**Ngày:** 07/12/2026
**Bản test:** `D:\primal-lands` (Godot 4.7, GL Compatibility)
**Phương pháp:** chạy toàn bộ test suite headless → chụp ảnh 12 trạng thái UI → đo hiệu năng thực → rà soát tĩnh các module lõi → viết test mới để chứng minh nghi vấn.

---

## 1. KẾT QUẢ TỔNG QUAN

| Hạng mục | Kết quả |
|---|---|
| Test suite hiện có | **314 / 314 assert PASS** (smoke 27, flow 12, save 17, combat 16, farm_build 48, animal 49, upgrade 127, menu_switch 12, disconnect 6) |
| Test QA viết thêm | `qa_floor_test` → **4 FAIL** (phát hiện lỗi thật), `qa_perf_test` → đạt |
| Hiệu năng | **141.5 FPS** trung bình, thấp nhất 130 · 1.433 node · 145 draw call · 101 MB RAM |
| Lỗi phát hiện | **1 cao · 2 trung bình · 5 thấp** |

**Kết luận nhanh:** Nền code rất chắc — test thật, chạy headless, phủ cả save/load, multiplayer, combat, nông trại. Không có lỗi crash nào. Nhưng có **một lỗi logic save/load làm hỏng hệ thống nhà ở** (đã chứng minh bằng test), và **hai lỗi UX nghiêm trọng** (ESC không tắt được pause, thoát game không lưu).

---

## 2. LỖI PHÁT HIỆN

### 🔴 CAO — Save/Load làm hỏng Sàn gỗ ⇒ mất buff "Trong nhà ấm áp"

**File:** `scripts/world.gd:964-977` (`_restore_structure`)

Khi dựng công trình bình thường, sàn gỗ được đăng ký vào `_floor_occupied` (`world.gd:1561`, `1618`). Nhưng khi **nạp lại từ file lưu**, hàm `_restore_structure()` đăng ký **mọi** công trình vào `_occupied`:

```gdscript
node.set("tile_pos", tile)
_occupied[tile] = node      # ← sàn gỗ cũng vào đây
```

**Hệ quả (đã kiểm chứng bằng `tests/qa_floor_test.tscn`):**

| Trước khi lưu | Sau khi nạp |
|---|---|
| `in_shelter = true` (mất ấm 0.61/s) | `in_shelter = false` (mất ấm **2.45/s — nhanh gấp 4**) |
| `_floor_occupied` có 1 ô | `_floor_occupied` **rỗng** |
| Không cho lát đè sàn | **Cho lát đè** (mất nguyên liệu oan) |
| Đặt được tường lên ô sàn | **Bị chặn** vì `_occupied` đã giữ ô |

→ Người chơi xây nhà (sàn + 3 tường), thoát ra vào lại: **ngôi nhà mất tác dụng chắn lạnh**. Vì đêm dài 90s mà thân nhiệt chỉ trụ được 41s, đây là lỗi chí mạng về gameplay chứ không chỉ là lỗi hiển thị.

**Test tái hiện:**
```
PASS  craft sàn -> _floor_occupied có 1 ô
PASS  trong nhà (sàn + 3 tường) -> in_shelter = true
FAIL  sau khi NẠP: sàn nằm trong _floor_occupied (thực tế 0)
FAIL  sau khi NẠP: vẫn được tính là trong nhà
```

**Hướng sửa:** trong `_restore_structure()` (và `_place_at_player()` dòng 1669 — cùng lỗi tiềm ẩn), phân nhánh theo `item_id == "wood_floor"` để ghi vào `_floor_occupied` thay vì `_occupied`.

---

### 🟠 TRUNG BÌNH — ESC mở được menu Tạm dừng nhưng KHÔNG đóng được

**File:** `scripts/player.gd:821-825`, `scripts/hud.gd:1374-1388`, `project.godot` (`pause` = ESC)

Luồng hiện tại:
1. ESC → `Input.is_action_just_pressed("pause")` trong `_handle_actions()` (chạy từ `_physics_process`) → `_toggle_pause()`.
2. `_toggle_pause()` đặt `get_tree().paused = true`.
3. Player là `PROCESS_MODE_INHERIT` → **dừng xử lý** ⇒ ESC lần 2 không tới được `_handle_actions()`.
4. HUD có `PROCESS_MODE_ALWAYS` nhưng `_unhandled_input()` **không xử lý ESC** (chỉ xử lý ESC khi đang gõ chat, `hud.gd:105`).

→ Người chơi buộc phải **rời tay khỏi bàn phím, dùng chuột bấm "Tiếp tục"**. Trái với phản xạ chung của mọi game.

**Hướng sửa:** thêm nhánh `KEY_ESCAPE` trong `hud.gd::_unhandled_input()` → nếu `_paused` thì `_toggle_pause()`.

---

### 🟠 TRUNG BÌNH — Thoát game bằng X / Alt+F4 KHÔNG lưu tiến trình

**File:** `scripts/main.gd` (không có handler), `scripts/world.gd:212` (`_exit_tree` chỉ reset)

Không có `NOTIFICATION_WM_CLOSE_REQUEST` nào trong toàn bộ dự án. Autosave 30s một lần (`world.gd:457`), nên đóng cửa sổ đột ngột **mất tới 30 giây tiến trình**. Đây là cách thoát game phổ biến nhất.

Đối chiếu: bấm "Về menu chính" thì **có** lưu (`hud.gd:1509-1513`).

---

### 🟡 THẤP — Alt-Tab vẫn chạy game (chết đói/chết cóng khi đang ở cửa sổ khác)

Không có handler `NOTIFICATION_APPLICATION_FOCUS_OUT`. `TimeManager` và `GameState._process` vẫn tick khi mất focus → treo máy 2 phút giữa đêm là chết.

### 🟡 THẤP — `_place_at_player()` đăng ký mọi thứ vào `_occupied`

`world.gd:1669`. Hiện chỉ dùng cho lửa trại/beacon nên chưa gây hại, nhưng là bẫy: thêm bất kỳ công trình "đặt tại chân" nào sau này (sàn, bẫy) sẽ lặp lại đúng lỗi 🔴.

### 🟡 THẤP — Nhánh chết trong `_update_target()`

`player.gd:641`: `if 2 < best_pri or (2 == best_pri and d2 < best_dist)` nằm trong khối `if best_pri > 2`, nên vế `2 == best_pri` **không bao giờ đúng**. Code thừa, gây khó đọc.

### 🟡 THẤP — Toast không chống trùng, xếp 5 cái che góc trái

`hud.gd:868-881`. Tối đa 5 toast, không dedupe. Bấm gieo hạt 3 lần liên tiếp → 3 dòng giống hệt nhau chồng lên vùng chơi.

### 🟡 THẤP — `produce_timer` không reset khi thú bị đói

`animal.gd:292-301`: timer chỉ cộng khi `hunger >= 42`, nhưng **không reset** khi tụt dưới ngưỡng. Cho ăn 1 lần sau thời gian dài = nhận sản phẩm gần như tức thì. Exploit nhỏ.

### 🟡 THẤP — 14 vật phẩm dùng icon sinh tự động 32px

`item_db.gd:512-516, 519+`: `veg, veg_seed, fish, cooked_fish, warm_meal, fishing_rod, fish_pond, wood_floor, house_wall, door, bed, torch_post, fence_gate, chest`. Trên hotbar 52px, các icon công trình (tường nhà / cửa / rương / hàng rào) gần như **giống nhau** → người chơi phải rê chuột đọc tooltip mới biết.

---

## 3. ĐIỂM MẠNH

1. **Kỹ thuật test rất tốt so với quy mô dự án:** 314 assert, chạy headless, dùng scene thật, có test 2 tiến trình Godot thật cho multiplayer, có soak test 12.000 frame.
2. **Hiệu năng xuất sắc:** 141 FPS, 145 draw call, 101 MB RAM. Y-sort qua `EntityContainer`, chunk streaming có kiểm soát.
3. **Độ sâu hệ thống đáng nể:** 58 vật phẩm · 38 công thức · 7 vùng sinh thái · 6 loại địch + boss · nông trại · chăn nuôi (thuần hoá, sinh sản, máng ăn) · xây dựng (sàn/tường/cửa/cổng/rương/lò/bẫy/ao) · cưỡi khủng long · LAN + Radmin.
4. **Vòng chơi rõ ràng:** 3 đêm → đốt tín hiệu lửa → thắng; hạ T-Rex → kết thúc huyền thoại. Mục tiêu hiển thị theo ngữ cảnh.
5. **Onboarding tốt:** màn intro có cốt truyện + bảng phím, không cần đọc README.
6. **Save/load phủ rộng:** công trình, vật nuôi, ô đã khai thác, thời gian, độ khó, ngoại hình.
7. **Menu multiplayer thực dụng:** liệt kê IP từng adapter (LAN/Radmin), nút Chép, nút mở firewall có UAC — xử lý đúng vấn đề thực tế của người chơi Việt.

---

## 4. ĐIỂM YẾU

1. ~~**Xung đột mỹ thuật:** ảnh chân dung người thật trong thế giới pixel-art.~~ → **KHÔNG PHẢI LỖI.** Chủ dự án xác nhận 14 tượng ảnh thật ở quảng trường là **đặc trưng nhận diện của game**, giữ nguyên. Xem `ART_HANDOFF.md` mục A2.
2. **Banner mục tiêu chiếm vĩnh viễn 1/3 chiều ngang phía trên** — không tự thu gọn, che vùng chơi.
3. **Không có menu Cài đặt thật:** không âm lượng, không đổi phím, không fullscreen, không ngôn ngữ. Menu Tạm dừng chỉ có 3 nút.
4. **Chết là mất trắng** (`_on_run_ended` → `SaveGame.erase()`) mà không cảnh báo trước.
5. **Không có phím vứt đồ.** Q = ăn (khác chuẩn Minecraft), không có cách bỏ vật phẩm → túi chỉ tăng.
6. **`world.gd` 2.127 dòng** — monolith, gánh 20+ loại công trình, mạng, save, spawn. Rủi ro bảo trì cao.
7. **Không có gamepad**, không có tuỳ chọn trợ năng (cỡ chữ, màu cho người mù màu).
8. **Thanh "ẤM" màu xanh dương** — đọc như thanh nước/nhiệt độ lạnh, ngược trực giác "đang ấm".

---

## 5. ĐỀ XUẤT CẢI TIẾN (ưu tiên giảm dần)

### P0 — Sửa ngay
1. Sửa `_restore_structure()` + `_place_at_player()` để sàn gỗ vào `_floor_occupied` (lỗi 🔴).
2. Cho ESC đóng menu Tạm dừng.
3. Lưu khi nhận `WM_CLOSE_REQUEST`.
4. Tự pause khi mất focus cửa sổ.

### P1 — Cảm giác chơi
5. **Menu Cài đặt:** âm lượng (nhạc/SFX), fullscreen, đổi phím, cỡ chữ.
6. **Phím vứt đồ** (X hoặc Ctrl+Q) + giới hạn tồn kho theo loại.
7. **Banner mục tiêu thu gọn** sau 5s, chỉ còn 1 dòng.
8. **Tooltip + phím tắt ngay trên hotbar** (B đổi khối xây hiện không được nhắc ở đâu).
9. **Cảnh báo trước khi chết mất save**, hoặc cho 1 "mạng" ở độ khó Bình yên.

### P2 — Nội dung
10. **Nhiệm vụ từng bước** thay vì 1 bức tường chữ: "Chặt 3 gỗ → chế rìu → dựng lửa trại → sống qua đêm 1".
11. **Chuồng thú thực thụ:** UI quản lý đàn, còi gọi thú về, chỉ số no/sản phẩm từng con.
12. **Boss có telegraph** (báo trước đòn) thay vì chỉ tăng máu/sát thương.
13. **Sự kiện thời tiết có hệ quả:** giông bão đánh sập hàng rào, mưa tưới cây (đã có) → thêm sét đánh gây cháy.
14. **Bảng thành tích / thống kê cuối ván** chi tiết hơn (số cây đã chặt, km đã đi).

### P3 — Kỹ thuật / dài hạn
15. Tách `world.gd` thành `StructureManager`, `SaveService`, `SpawnDirector`, `NetSync`.
16. Đưa icon procedural 32px lên 64px có viền sáng để phân biệt trên hotbar.
17. i18n (VI/EN) — hiện toàn bộ chuỗi hard-code trong script.
18. Thêm test cho: pause/resume, đóng cửa sổ, focus loss, save với túi rỗng, save khi đang ở biome băng.

---

## 6. GHI CHÚ VỀ ĐỘ KHÓ (số liệu thật)

| Chỉ số | Giá trị | Nhận xét |
|---|---|---|
| Ngày / Đêm | 150s / 90s | Chu kỳ 4 phút, nhịp tốt |
| Đói | 80 điểm, tụt 0.6/s → **133s** | Đói trước khi hết ngày 1 (150s) — hơi gắt cho người mới |
| Thân nhiệt ban đêm | 100 điểm, tụt 2.45/s → **41s** | Đêm 90s ⇒ **không lửa, không đuốc = chết chắc** |
| Có đuốc | ×0.55 → 74s | Vẫn không đủ 90s nếu đứng ngoài trời |
| Trong nhà | ×0.25 → 163s | Đây là lý do lỗi 🔴 ở mục 2 đặc biệt nghiêm trọng |

Thiết kế "đêm 1 phải có lửa" là chủ ý và hợp lý, nhưng khoảng đệm cho người mới bằng 0. Đề xuất: độ khó Bình yên giảm `WARMTH_DRAIN_NIGHT` xuống ~1.8 và tăng đói ban đầu lên 100.
