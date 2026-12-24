# Nhật ký thay đổi

## 0.4.0 (2026-12-24): Boss, tiền và xưởng, dễ hơn khi chơi một mình

### Thêm
- **Boss Mutated Brute** ở Round 5, thay cho Round tiêu diệt cuối.
  - Có giáp che lõi: phá giáp thì Boss choáng và lộ lõi 7 giây, lúc đó mới mất HP. Hết giờ thì giáp mọc lại và Boss gọi thêm zombie.
  - 3 giai đoạn, càng ít HP càng nhanh. Đòn đánh: đập đất, lao tới, ném đá. Đòn nào cũng có vùng đỏ báo trước.
  - Dụ Boss lao vào tường thì nó choáng và mất giáp. Khiên của Fort chặn được cú lao và làm Boss mất nửa giáp.
- **Tiền PC và quỹ TF:** hạ zombie thì cả đội nhận PC như nhau, cuối Round có thưởng riêng theo đóng góp (tối đa 40 PC). Qua Round thì đội nhận TF.
- **Xưởng ở khu nghỉ (phím B):**
  - Dùng PC mua Medkit, áo giáp, lựu đạn. Kenza trả ít hơn 15%.
  - Dùng TF nâng cấp súng cả đội, máy phát điện, túi cứu thương. Phải bỏ phiếu: 4 người cần 3 phiếu, 3 hoặc 2 người cần 2 phiếu.
  - Cả đội bấm Sẵn sàng thì vào Round ngay.
- **Lựu đạn (phím G)** ném tới chỗ con trỏ chuột, không làm hỏng khiên và máy phát điện.
- **Áo giáp** đỡ thay 50 sát thương.
- **Tiếp tế đạn:** khi có người sắp hết đạn trong Round, 2 hộp đạn xuất hiện ở giữa sân.
- Hình Boss, biểu tượng xưởng, 9 âm thanh mới, kiểm tra tự động `tests/boss.tscn`.

### Sửa
- **Round phòng thủ dễ hơn khi ít người.** Chơi một mình: khoảng 1/4 số zombie so với đội 4 người, ít zombie nổ hơn, giữ máy ngắn hơn 25%, máy chịu nửa sát thương và sửa nhanh hơn 70%.
- Khu nghỉ dài 40 giây để kịp mua đồ.
- File lưu ghi thêm tiền, đồ và nâng cấp. File lưu của bản 0.3 vẫn dùng được.
- `project.godot` được lưu theo đúng thứ tự của Godot, để Pull không bị báo trùng thay đổi.

### Xóa
- Round 5 không còn là Round tiêu diệt.

### Lưu ý
- Không chơi chung được với bản 0.3. Cả nhóm cần cập nhật.

## 0.3.0 (2026-12-24): Round phòng thủ, Phoenix Core và file lưu

### Thêm
- **Round phòng thủ** (Round 2 và Round 4): giữ máy phát điện giữa sân trong 60 và 80 giây.
  - Một phần zombie nhắm vào máy, zombie nổ luôn nhắm vào máy. Đứng sát thì chúng bỏ máy để đánh bạn.
  - Giữ E cạnh máy để sửa. Kenza sửa nhanh hơn 80%.
  - Giữ đủ giờ thì máy phóng điện quét sạch zombie.
  - Máy bị phá thì chỉ chơi lại Round đó, HP, đạn và Medkit trở về như trước Round.
- **Phoenix Core:** 1 viên mỗi Region, xuất hiện ở khu nghỉ sau Round 3, giữ E để nhận.
  - Hết giờ chờ cứu thì tự đứng dậy với 35% HP. Cả đội cùng gục thì kích hoạt ngay.
  - Đã dùng là mất, kể cả khi chơi lại Round hoặc chơi tiếp từ file lưu.
- **File lưu của host:** lưu khi vào khu nghỉ và khi bắt đầu Round.
  - Phòng chờ có nút **Chơi tiếp Round ...**. Chơi đơn có file lưu riêng, nút nằm ở menu chính.
  - Ai vào lại cũng nhận đúng HP, đạn, Medkit và Phoenix Core của mình.
- Thanh máu máy phát điện, mũi tên chỉ về máy, còi báo khi máy sắp hỏng, 6 âm thanh mới.
- Kiểm tra tự động `tests/defend.tscn`.

### Sửa
- Zombie chọn lại mục tiêu sau mỗi đòn. Trước đây chúng có thể đánh mãi một mục tiêu dù có người đứng ngay cạnh.
- Đèn của 4 người đứng gần nhau không còn cộng dồn làm hình cháy trắng.
- Medkit ở khu nghỉ nằm phía dưới máy phát điện.
- Người chơi và zombie đi vòng qua máy phát điện, đạn vẫn bay qua.

### Xóa
- Round 2 và Round 4 không còn là Round tiêu diệt.

### Lưu ý
- Không chơi chung được với bản 0.2. Cả nhóm cần cập nhật.
- Cả đội gục hết hoặc thắng thì file lưu bị xóa. Bấm **Chơi mới từ đầu** cũng xóa trận đang lưu.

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
