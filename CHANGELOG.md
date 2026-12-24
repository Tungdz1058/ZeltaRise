# Nhật ký thay đổi

## 0.2.0 (2026-12-24): kỹ năng, zombie mới và bảng cài đặt

### Thêm
- **Kỹ năng cho cả 4 nhân vật** (phím Q), mỗi người thêm một nội tại:
  - Fort: dựng khiên chặn zombie, đồng đội bắn xuyên qua được. Bất khuất: còn dưới 35% HP thì 4 giây chỉ nhận nửa sát thương.
  - Kenza: đặt thiết bị, mang tối đa 2. Chọn trước trận: bẫy kẹp (làm chậm), mồi âm thanh (kéo zombie), bẫy xung điện (làm choáng).
  - Bucker: bắn trúng để đầy thanh cuồng nộ, kích hoạt thì bắn nhanh và mạnh hơn 6 giây, sau đó kiệt sức 4 giây.
  - Renna: chạy nhanh 5 giây, sau đó 4 giây nhận nhiều sát thương hơn. Phản xạ: né đúng lúc bị đánh thì hồi thể lực.
- **Chỉ số riêng từng nhân vật:** HP 140 / 100 / 110 / 80, tốc độ và thể lực cũng khác nhau.
- **2 loại zombie:** zombie nhanh từ Round 2, zombie nổ từ Round 3. Zombie nổ gây nổ dây chuyền, bắn chết từ xa thì làm hại cả bầy.
- **Bảng cài đặt**, mở từ menu chính hoặc Esc trong trận:
  - Âm thanh: tổng, nhạc nền, hiệu ứng.
  - Điều khiển: đổi 9 phím, gán trùng thì hai việc tự đổi phím cho nhau.
  - Hình ảnh: toàn màn hình, V-Sync, giới hạn FPS, độ sáng, cỡ chữ, rung màn hình.
  - Trợ giúp: cứu đồng đội bằng một lần bấm, màu và cỡ tâm ngắm.
- **Nhạc nền:** một bản yên tĩnh, một bản chiến đấu, tự chuyển theo Round.
- **Kiểm tra lệch phiên bản:** khác phiên bản hoặc khác `tuning.gd` với host thì báo rõ lý do, không cho vào phòng.
- Kiểm tra tự động cho kỹ năng, cài đặt và giao diện; thư mục `tools/` chứa mã tạo hình và âm thanh.

### Sửa
- Zombie biết đánh khiên và mồi, không chỉ đánh người.
- Thanh máu tính theo HP tối đa của từng nhân vật.
- Dòng hướng dẫn trong trận hiện đúng phím bạn đã đổi.
- Menu chính và phòng chờ gọn hơn, có mô tả kỹ năng.
- `tuning.gd`: chỉ số zombie đổi thành danh sách theo loại `[thường, nhanh, nổ]`.

### Xóa
- `HP_MAX`, `STAMINA_MAX` không còn dùng chung cho mọi nhân vật, thay bằng `CHAR_HP`, `CHAR_STAMINA`.
- Số phiên bản mạng `PROTO` và bước chào hỏi cũ trong `net.gd`, thay bằng `door.gd`.

### Lưu ý
- Không chơi chung được với bản 0.1. Cả nhóm cần cập nhật.
- Khi đánh trận online, mở menu không làm trận dừng lại.

## 0.1.0 (2026-12-24): mốc 1

- 4 người chơi chung qua IP (Radmin VPN), phòng chờ, tự vào lại khi rớt mạng, chơi đơn.
- Bắn, nạp đạn, né, Downed, cứu bằng Medkit, Eliminated, 5 Round và khu nghỉ.
