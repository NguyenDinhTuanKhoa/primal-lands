PRIMAL LANDS — GÓI GIAO VIỆC ĐỒ HOẠ / GIAO DIỆN
================================================
Ngày: 08/12/2026

Gói này gồm 3 phần:

  1. ART_HANDOFF.md      <- ĐỌC FILE NÀY TRƯỚC. Bản giao việc đầy đủ: số đo,
                            danh sách file cần vẽ, tiêu chí nghiệm thu.
  2. screenshots/        <- 14 ảnh chụp màn hình thật của game (1280x720).
                            Dùng để biết hiện trạng và đối chiếu sau khi sửa.
  3. style-reference/    <- 110 file PNG đang dùng trong game. Đây là bộ mẫu
                            để bám phong cách (viền tối 1px, 3-4 tông màu,
                            sáng trên-trái) và là danh sách file gốc cần thay.

------------------------------------------------
TÓM TẮT 4 VIỆC ƯU TIÊN (chi tiết trong ART_HANDOFF.md)
------------------------------------------------
1. 14 icon vật phẩm còn thiếu  -> 64x64, nền trong suốt.
   Tên file: item_veg.png, item_veg_seed.png, item_fish.png, item_cooked_fish.png,
   item_warm_meal.png, item_fishing_rod.png, item_fish_pond.png, item_wood_floor.png,
   item_house_wall.png, item_door.png, item_bed.png, item_torch_post.png,
   item_fence_gate.png, item_chest.png
   (xem bảng đầy đủ + tên tiếng Việt ở mục A1)

2. Màu thanh "ẤM"              -> chỉ cần chọn mã màu (mục B1).
   Hiện là xanh dương #59b6e0, đang truyền tín hiệu ngược nghĩa.

3. Banner mục tiêu             -> thiết kế lại còn 1 dòng ~420x34 khi thu gọn,
   bung ra khi bấm (mục B2). Cần file thiết kế + toạ độ.

4. Font pixel có dấu tiếng Việt -> .ttf hoặc bitmap, phải đọc rõ ở 10px / 15px / 34px
   (mục B3). Chuỗi test: "ĐƯỜNG LÊN ĐỈNH NÚI — ẤM ÁP, KHỎE MẠNH"

Việc tiếp theo (không gấp): nâng 58 icon lên 64x64 (B4), sửa baseline 6 sprite
thế giới (A3), minh hoạ màn chết/thắng (B5), khung minimap (B7), bản đồ thế giới (B6).

------------------------------------------------
ĐỊNH DẠNG BÀN GIAO
------------------------------------------------
- PNG-24, CÓ alpha, không nền.
- Đặt tên đúng như bảng trong ART_HANDOFF.md, chữ thường, không dấu cách.
- Icon: 64x64, vật nằm trong vùng an toàn 56x56, căn giữa.
- Sprite thế giới: giữ khung như file gốc, pivot đáy-giữa (chân vật ở tâm ngang).
- Gửi kèm file nguồn .aseprite / .psd để sau này sửa.

------------------------------------------------
⚠️ CẤM SỬA — ĐẶC TRƯNG NHẬN DIỆN CỦA GAME
------------------------------------------------
Bộ 14 "tượng đài" ảnh chụp người thật ở Quảng Trường Làng Bồ Câu là điểm riêng
của Primal Lands. KHÔNG được vẽ lại, pixel hoá, cắt, thu nhỏ, dời đi hoặc thay thế.

Các file statue_*.png đã được CỐ Ý BỎ RA KHỎI gói này (là ảnh cá nhân, không
phát tán). Nếu làm việc trực tiếp trong project thì tuyệt đối không mở/sửa nhóm
file đó.

Ngoài danh sách việc ở trên, không sửa file nào khác trong style-reference/.

------------------------------------------------
GỬI LẠI
------------------------------------------------
Gửi lại: file PNG đã vẽ + file nguồn, đặt trong thư mục cùng tên file gốc.
Bên nhận sẽ chạy 2 test tự động để kiểm tra:
  - qa_ui_test         : layout không tràn mép / đè nhau
  - qa_signature_test  : bộ 14 tượng ảnh thật còn nguyên
